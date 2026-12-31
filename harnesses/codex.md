# Harness: Codex (`codex exec`)

**Needs a machine:** yes. **State:** written from the official docs, not yet tested on a real machine. **Installer provider:** `codex`.

How the Tech Lead starts and resumes a disposable Worker session with Codex. The Worker contract itself is [`roles/worker/SKILL.md`](../roles/worker/SKILL.md), used by every execution specialist that implements a card. Nothing is installed into the target repository.

> **Not yet tested on a real machine.** Written on 2026-12-30 from the official docs only: [non-interactive mode](https://developers.openai.com/codex/noninteractive), [CLI reference](https://developers.openai.com/codex/cli/reference) and [models](https://developers.openai.com/codex/models). Check the points in [To confirm on the first real run](#to-confirm-on-the-first-real-run). If a command fails, tell the PM instead of inventing another one.

There is no Codex command for the technical review or the adversarial planning review: those use `claude-code` or `antigravity`.

## Rules

- Always run the Worker in a **dedicated git worktree**, outside the target checkout, created by the Tech Lead. One worktree per task. Do not use Codex's own `--worktree` flag, which creates a worktree managed by Codex.
- One session per task. Always resume with `codex exec resume <SESSION_ID>`, using the ID from the run's own events.
- **Never** use `resume --last`: it picks the most recent session in the directory, which may belong to another agent. Do not use `--ephemeral`, which does not save the session.
- Never switch branches in a checkout shared with other agents.
- Long sessions run in a **named `tmux` session**, one per task.
- Always pass the model with `-m`.
- Use the machine's existing Codex login. Never print, copy or commit `~/.codex/auth.json` or an API key.

## Check the machine

Used by the [setup](../bot-factory/machine.md) when it prepares the machine. **Not yet tested**, like the rest of this file: say so to the user before the proof, and tell the PM how it went.

- **Requirements:** not confirmed here. The [CLI page](https://learn.chatgpt.com/docs/codex/cli) listed no system version, memory or disk on 2026-12-31: look for them in the official docs at that moment.
- **Sign-in:** the user runs `codex login`, or `codex login --device-auth` on a machine without a browser. `codex login status` exits 0 when signed in ([Authentication](https://learn.chatgpt.com/docs/auth)).
- **Proof:** one real session, with `$CHECK` prepared as in [Proof](../bot-factory/machine.md#5-proof):

```bash
cat "${CHECK:?}/prepared" && cd "$CHECK/wt" && {
  rm -f "$CHECK/result.json" &&
    printf '%s\n' "Answer with exactly this text and nothing else: add-flow-ready" | codex exec \
    -m gpt-6.2-sol \
    --sandbox workspace-write \
    -c sandbox_workspace_write.network_access=true \
    -c approval_policy=never \
    --output-schema "$CHECK/schema.json" \
    -o "$CHECK/result.json" \
    --json \
    - > "$CHECK/events.jsonl" 2> "$CHECK/result.err"
  jq -e 'select(.type == "turn.completed")' "$CHECK/events.jsonl" > /dev/null &&
    jq -e '.answer == "add-flow-ready"' "$CHECK/result.json" > /dev/null &&
    echo "proof passed" || cat "$CHECK/events.jsonl" "$CHECK/result.err"
}
```

## 1. Create the worktree

```bash
git -C <target-repo> fetch origin
git -C <target-repo> worktree add -b feat/<id>-<slug> ../<target-repo>-wt/<id>-<slug> origin/main
cd ../<target-repo>-wt/<id>-<slug>
git config user.email   # must end with @users.noreply.github.com
```

If the Intent's **Base branch** is `epic/<slug>`, use `origin/epic/<slug>` instead of `origin/main` ([Optional epic branch](../roles/tech-lead/SKILL.md#optional-epic-branch)).

## 2. Start the Worker

After [`install.sh`](../install.sh) / [`install.ps1`](../install.ps1) with `--provider codex`, the Worker contract is the user-level skill `add-flow-worker` in `~/.agents/skills/add-flow-worker/`. `<add-flow>` below is `~/.add-flow`. Keep the prompt, the schema and the outputs outside the target repository and the worktree. Run from the task's worktree:

```bash
RUN="/tmp/add-<id>"
# every field required: see "To confirm on the first real run"
jq '.required = (.properties | keys)' <add-flow>/contracts/result.schema.json > "$RUN-schema.json"
{ printf 'Use the add-flow-worker skill: follow it as your Worker contract for this task.\n'; printf '\n---\n'; cat intent.md; printf '\n---\nReturn your final result as structured output matching this JSON Schema:\n'; cat "$RUN-schema.json"; } > "$RUN-prompt.md"

rm -f "$RUN-result.json"   # a stale result must not survive a relaunch
codex exec \
  -m gpt-6.2-sol \
  --sandbox workspace-write \
  --add-dir "$(git rev-parse --path-format=absolute --git-common-dir)" \
  -c sandbox_workspace_write.network_access=true \
  -c approval_policy=never \
  --output-schema "$RUN-schema.json" \
  -o "$RUN-result.json" \
  --json \
  - < "$RUN-prompt.md" > "$RUN-events.jsonl" 2> "$RUN-result.err"
```

- **Model:** the command shows the default of the cost-effective tier, for every specialist ([`contracts/models.md`](../contracts/models.md)). When `tech-lead.models` has an entry for the specialist, use its `model`. Codex has no effort flag: when the saved entry has an `effort`, add `-c model_reasoning_effort=<effort>`; otherwise pass none.
- **Prompt:** `-` reads the whole prompt from stdin. Without the installed skill, replace the first `printf` with `cat <add-flow>/roles/worker/SKILL.md`.
- **Sandbox:** the default of `codex exec` is read-only, and edits need `workspace-write`. Never use `danger-full-access` or `--dangerously-bypass-approvals-and-sandbox`.
- **`--add-dir`:** a worktree keeps its commits in the `.git` folder of the target checkout, outside the worktree, so the Worker needs write access there to commit.
- **Network:** `network_access=true` lets the Worker push and use `gh`. Leave it out when the Intent does not need the network.
- **Approvals:** nobody can answer in this mode, so `never` makes a blocked action fail instead of waiting.

### What to add to the prompt and the permissions

The lines are the same as in the Claude Code harness, in the same places, right before the Intent: `Technical review:`, `Repository language:`, [`Context plugins:`](claude-code.md#context-plugins), [`Design plugin:` and `Approved mock:`](claude-code.md#design-plugin-and-approved-mock), [`Evidence screenshots:`](claude-code.md#evidence-screenshots) and the [specialist focus](claude-code.md#specialist-focus). Add them with `printf` right before `cat intent.md;`. Only the permissions differ:

- `--add-dir` gives **write** access. Use it only for folders the Worker writes to, such as the screenshot or video folder, on every run.
- Never use it for the wiki, the plugins, the approved mock or the evidence screenshots, which are read-only for the Worker. The docs above do not describe a read-only grant for one folder. If the Worker cannot read one of them, tell the PM; do not widen the sandbox.
- Never grant the home directory, the whole `~/.add-flow` or `~/.add-flow/projects`.

### Long sessions: named tmux

Write the schema and the prompt files as above, then, from the worktree:

```bash
tmux new-session -d -s "add-<id>-<slug>" \
  'rm -f /tmp/add-<id>-result.json; codex exec -m gpt-6.2-sol --sandbox workspace-write --add-dir "$(git rev-parse --path-format=absolute --git-common-dir)" -c sandbox_workspace_write.network_access=true -c approval_policy=never --output-schema /tmp/add-<id>-schema.json -o /tmp/add-<id>-result.json --json - < /tmp/add-<id>-prompt.md > /tmp/add-<id>-events.jsonl 2> /tmp/add-<id>-result.err'
tmux capture-pane -p -t "add-<id>-<slug>"   # inspect without attaching
```

## Subagents

The installer renders the three core subagents to `~/.codex/agents/add-flow-<name>.toml`, with no model of their own, so they follow the Worker's model. If the machine's Codex config sets `agents.default_subagent_model`, that value applies to them instead: tell the PM. Without the install, the Worker explores, implements and reviews itself.

## 3. Read the result

With `--json`, stdout is one JSON event per line. The session ID is the `thread_id` of the `thread.started` event, and the structured result is the file given to `-o`:

```bash
RUN="/tmp/add-<id>"
jq -r 'select(.type == "thread.started") | .thread_id' "$RUN-events.jsonl"   # SESSION_ID
jq -c 'select(.type == "turn.failed" or .type == "error")' "$RUN-events.jsonl"
jq -e 'select(.type == "turn.completed")' "$RUN-events.jsonl" > /dev/null || echo "run failed: no completed turn"
jq -e '.status == "done"' "$RUN-result.json" > /dev/null || echo "not done: $(jq -r '.status + " — " + (.reason // "")' "$RUN-result.json")"
cat "$RUN-result.err"
```

- Judge by `.status` (`done`, `stopped`, `needs-approval`, `blocked`, `failed`), not by the exit code. Before accepting `done`, check that the commits, the PR and the changed files exist.
- After a resume, read that run's numbered files instead.
- **WHEN** there is a `turn.failed` event, there is no `turn.completed` event, or the result file is missing, empty or not valid JSON, **THEN** treat the run as failed. If the cause is an unavailable model, hold the item and tell the PM. Never switch models silently.

Record the session ID with the task (`<id>-<slug>`) so later follow-ups resume the right session.

## 4. Resume

From the same worktree. The options go **before** `resume`:

```bash
RUN="/tmp/add-<id>"
printf '%s\n' "<answer or follow-up>" > "$RUN-prompt-2.md"
rm -f "$RUN-result-2.json"
codex exec \
  -m gpt-6.2-sol \
  --sandbox workspace-write \
  --add-dir "$(git rev-parse --path-format=absolute --git-common-dir)" \
  -c sandbox_workspace_write.network_access=true \
  -c approval_policy=never \
  --output-schema "$RUN-schema.json" \
  -o "$RUN-result-2.json" \
  --json \
  resume <SESSION_ID> - < "$RUN-prompt-2.md" > "$RUN-events-2.jsonl" 2> "$RUN-result-2.err"
```

- `<SESSION_ID>` is the `thread_id` of the first run of **this** task.
- `-2` is the first resume. Each further resume uses the next number (`-3`, `-4`) in the prompt, result, events and error files.
- Pass the same model, effort and other options as in the first run.

## 5. Clean up

Follow [Clean up in the Claude Code harness](claude-code.md#5-clean-up), with the same rules for when to do it, epic branches, video-only cards and deletions. The temporary files here are:

```bash
rm -f /tmp/add-<id>-schema.json /tmp/add-<id>-prompt*.md /tmp/add-<id>-result* /tmp/add-<id>-events*.jsonl
```

## To confirm on the first real run

The pages above do not settle these points:

1. **Commits:** that `--add-dir` on the git common directory is enough for `git commit` inside the `workspace-write` sandbox.
2. **Schema:** whether `--output-schema` accepts optional fields. The `jq` line makes every field required as a precaution, so a Codex Worker always returns `wiki_update_needed`; the result still matches `contracts/result.schema.json`.
3. **Resume:** the docs show `-C`, `--sandbox` and `--add-dir` before `resume`. That `-m`, `-c`, `--output-schema`, `-o`, `--json` and the `-` prompt work the same way there is assumed.
4. **Reads:** whether the Worker can read the wiki, the plugins, the approved mock and the evidence screenshots with no extra grant.

Report the outcome to the PM, so this file can be corrected.
