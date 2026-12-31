# Harness: Claude Code

**Needs a machine:** yes with `claude -p` or in a terminal; no in a [new session](#new-session) in Claude Duet or on the web. **State:** tested; new session in a terminal or on the web not tested yet. **Installer provider:** `claude`.

It covers how the Tech Lead starts and resumes a disposable Worker session.
The Worker contract itself is [`roles/worker/SKILL.md`](../roles/worker/SKILL.md), used by every execution specialist that implements a card. The read-only technical review session has its own command in [`roles/specialists/code-review.md`](../roles/specialists/code-review.md#run).

## New session

Use it when the Tech Lead itself runs in Claude Code: it opens a new session of the platform for each card, without `claude -p`. With any other bot provider, the sections from [Rules](#rules) on apply unchanged.

### In Claude Duet

The Tech Lead is a channel and opens a thread, with `<id>-<slug>` as the title and the first message below as its text. The thread is a session of its own, with its own clone, and its thread id is the identifier.

### In a terminal or on the web

From the [official docs](https://code.claude.com/docs/en/agent-view), not tested yet.

- **Terminal:** from the card's worktree, `claude --bg "<first message>" --model opus --effort low`. The identifier is the `sessionId` in `claude agents --json`, and `claude --resume <sessionId> --bg "<message>"` continues it. The permission flags of [2. Start the Worker](#2-start-the-worker) also apply: without them, the session stops at the first edit.
- **Web:** the conversation of a [project](https://code.claude.com/docs/en/claude-projects) starts a thread per card.

### First message

```text
Before anything else, read these files whole, from <add-flow>:
- roles/worker/SKILL.md: your contract
- roles/specialists/<specialist>.md: your focus, when it is not development
- plugins/<plugin>/skills/<skill>/SKILL.md: one line per skill in the Intent
- contracts/result.schema.json
Then, before writing any code, send one line with what you loaded: Loaded: add-flow-worker, <specialist>, <skills>

Repository: <owner/repo>. Base branch: <base>. Your branch: feat/<id>-<slug>. Commit email: <pm.commit_email>.
<the prompt lines of the project, as in "2. Start the Worker">
Intent: <text or link>
Your final message is the result JSON of contracts/result.schema.json. After it, push nothing until I write to you.
```

`<add-flow>` is the installed kit or `https://raw.githubusercontent.com/brabos-ai/add-flow/main/`.

### Follow up

- The Tech Lead [validates the result](../roles/tech-lead/SKILL.md#3-validate-before-the-reviews) as always, and sends changes to that card's session by its identifier, never to the most recent one.
- **WHEN** the platform cannot open a new session, **THEN** the Tech Lead uses a subagent with the same first message, in the card's worktree. **WHEN** that is not possible either, **THEN** it tells the PM.

## Rules

- Always run the Worker in a **dedicated git worktree**, outside the target checkout. One worktree per task.
- One `session_id` per task. Always resume with `--resume <session_id>`, using the `session_id` from the JSON envelope the run returned.
- **Never** use `claude -c` or `--continue`: they pick the most recent session in the directory, which may belong to another agent.
- Never pick a session by the newest `.jsonl` file, for the same reason.
- Never switch branches in a checkout shared with other agents.
- Long sessions run in a **named `tmux` session**, one per task, so they survive disconnects and can be inspected without interfering with other tasks.
- Never print or commit tokens. Use the machine's existing Claude Code login.

## Check the machine

Used by the [setup](../bot-factory/machine.md) when it prepares the machine.

- **Requirements:** [system requirements](https://code.claude.com/docs/en/setup#system-requirements) of Claude Code: systems, memory and processor.
- **Sign-in:** the user runs `claude auth login`. `claude auth status > /dev/null` exits 0 when signed in.
- **Proof:** one real session, with `$CHECK` prepared as in [Proof](../bot-factory/machine.md#5-proof):

```bash
cat "${CHECK:?}/prepared" && cd "$CHECK/wt" && {
  CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 claude -p "Answer with exactly this text and nothing else: add-flow-ready" \
    --model opus --effort low \
    --output-format json \
    --json-schema "$(cat "$CHECK/schema.json")" \
    --permission-mode acceptEdits > "$CHECK/result.json" 2> "$CHECK/result.err"
  jq -e '.is_error != true and .structured_output.answer == "add-flow-ready"' "$CHECK/result.json" > /dev/null &&
    echo "proof passed" || cat "$CHECK/result.json" "$CHECK/result.err"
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

Pass the schema as **JSON text**, not as a path (`--json-schema` with a path fails with `--json-schema is not valid JSON`).

### With the installed skill (default)

After [`install.sh`](../install.sh) / [`install.ps1`](../install.ps1), Claude Code loads the Worker contract as the user-level skill `add-flow-worker` from `~/.claude/skills/add-flow-worker/SKILL.md`. The prompt only tells the Worker to use that skill, followed by the Intent and the result schema. `<add-flow>` below is `~/.add-flow`.

```bash
PROMPT="Use the add-flow-worker skill: follow it as your Worker contract for this task.

---
$(cat intent.md)

---
Return your final result as structured output matching this JSON Schema:
$(cat <add-flow>/contracts/result.schema.json)"

CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 claude -p "$PROMPT" \
  --model opus --effort low \
  --output-format json \
  --json-schema "$(cat <add-flow>/contracts/result.schema.json)" \
  --permission-mode acceptEdits \
  --allowedTools "Bash(git:*)" "Bash(gh:*)" "Bash(npm:*)" > result.json
```

### Fallback: inject the contract into the prompt

For providers or machines without user-level skills, or when the skill is not installed, put the Worker contract itself in the prompt:

```bash
PROMPT="$(cat <add-flow>/roles/worker/SKILL.md)

---
$(cat intent.md)

---
Return your final result as structured output matching this JSON Schema:
$(cat <add-flow>/contracts/result.schema.json)"

CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 claude -p "$PROMPT" \
  --model opus --effort low \
  --output-format json \
  --json-schema "$(cat <add-flow>/contracts/result.schema.json)" \
  --permission-mode acceptEdits \
  --allowedTools "Bash(git:*)" "Bash(gh:*)" "Bash(npm:*)" > result.json
```

- **Model:** `--model opus --effort low` is the default of the cost-effective tier, for every specialist ([`contracts/models.md`](../contracts/models.md)). `opus` is an alias that Claude Code resolves to the newest version. When `tech-lead.models` has an entry for the specialist, use its `model`, and its `effort` if saved; with no saved `effort`, leave `--effort` out.
- `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`: in a `-p` run the end of the turn ends the run, so background work could be cut off half done.
- **Technical review:** right before the Intent, add the line `Technical review: on. Do not dispatch the add-flow-reviewer subagent.` or `Technical review: off.`, as set for the project ([Technical review](../roles/tech-lead/SKILL.md#technical-review)). For the tmux prompt file, add it with `printf` right before `cat intent.md;`.
- **Repository language:** when `pm.preferences.repo_language` is set, add the line `Repository language: <tag>.` in the same place, after `Technical review:` ([Languages](../contracts/settings.md#languages)).
- When the Intent lists a plugin skill in `Skills:`, add `--add-dir "$HOME/.add-flow/plugins"` so the Worker can read it, including on resume.
- When the Intent lists `video`, also add `--add-dir` for the video folder and for the aav install root reported by `aav doctor --global` (the absolute path), plus `"$HOME/.claude/skills"` if aav installed its skills there, and allow `Bash(aav:*)` and `Bash(ffmpeg:*)`, including on resume.
- Grant only the permissions the Intent needs. Adjust `--allowedTools` to the project's toolchain. Do not default to `bypassPermissions`.
- The Intent file lives outside the target repository (for example next to the worktree), so nothing is added to the target.

### Context plugins

When the project has active context plugins, add this line right before the Intent (after the `Technical review:` line), with absolute paths and only the plugins that are active; for the tmux prompt file, add it with `printf` in the same place:

```text
Context plugins: wiki at /home/<user>/.add-flow/wikis/<repo>/; knowledge-graph indexed at <absolute target-repo path> (query with gitnexus -r).
```

Grant only those locations, by adding these rules to `--allowedTools` on every run. The tmux and resume commands in this file show no `--allowedTools`: add it there too, with one list that has these rules and the other tools the Worker needs (such as `"Bash(git:*)"`):

```bash
"Read(~/.add-flow/wikis/<repo>/**)" \
"Bash(gitnexus status:*)" "Bash(gitnexus query:*)" "Bash(gitnexus context:*)" "Bash(gitnexus impact:*)" "Bash(gitnexus detect-changes:*)"
```

- The first line is for the wiki, the second for the knowledge graph. The graph is read through the `gitnexus` command, so its index folder needs no file access.
- **Graphify:** when the project uses `graphify-and-wiki`, the graph part of the line is `knowledge-graph (Graphify) at /home/<user>/.add-flow/cache/<repo>/graphify/graph.json (query with graphify --graph).` Replace the `gitnexus` rules with these, which only query; never allow `Bash(graphify:*)`, `extract`, `update`, `install` or `hook`:

  ```bash
  "Bash(graphify query:*)" "Bash(graphify callers:*)" "Bash(graphify callees:*)" "Bash(graphify affected:*)" "Bash(graphify explain:*)" "Bash(graphify path:*)"
  ```

  Put `GRAPHIFY_BACKEND=none GRAPHIFY_OUT="$HOME/.add-flow/cache/<repo>/graphify"` before `claude` on every run, inside the quoted command for tmux, so the Worker runs plain `graphify` commands that match the rules.
- Use the `Read(...)` rule, not `--add-dir`, for the wiki. In Claude Code 2.1.358 `--add-dir` also lets the session **write** there under `acceptEdits`, while the rule allowed reading, denied writing and left the sibling folders closed.
- The rule covers the file tools. It does not limit what an allowed shell command, such as `npm`, can read or write.
- Never grant the home directory, the whole `~/.add-flow` or `~/.add-flow/projects`, which holds the project settings.

### Design plugin and approved mock

When the project has `pm.plugins.design: true` and the specialist is `front-end`, add the first line. When the Intent has `Approved mock:`, add the second, for any specialist. Put them right before the Intent, after the `Context plugins:` line if there is one, with absolute paths; for the tmux prompt file, use `printf` in the same place:

```text
Design plugin: /home/<user>/.add-flow/plugins/design/skills/design/SKILL.md
Approved mock: /home/<user>/.add-flow/projects/<project>/design/<card>/v1/index.html
```

Grant read access to those folders only, with these rules in `--allowedTools` on every run, including tmux and resume:

```bash
"Read(~/.add-flow/plugins/design/**)" "Read(~/.add-flow/projects/<project>/design/<card>/**)"
```

The card's design folder and the [evidence screenshots](#evidence-screenshots) named in the prompt are the only parts of `~/.add-flow/projects` a Worker may read. If the project keeps its mocks elsewhere, use that folder, with an absolute path written as `Read(//absolute/path/**)`.

### Evidence screenshots

When the Worker needs to open screenshots cited as evidence in the Intent, name each file right before the Intent, after the lines above, with absolute paths:

```text
Evidence screenshots: /home/<user>/.add-flow/projects/<project>/evidence/<slug>/<file>.png
```

Grant read access to those files only, with one rule per file in `--allowedTools` on every run, including tmux and resume. For a file outside the home directory, write `Read(//absolute/path/<file>.png)`:

```bash
"Read(~/.add-flow/projects/<project>/evidence/<slug>/<file>.png)"
```

### Specialist focus

With the `development` specialist, use the prompts in this section as they are. With any other specialist ([`roles/specialists/README.md`](../roles/specialists/README.md)), add its file between the Worker contract (or the line that names the skill) and the Intent:

```bash
SPECIALIST="front-end"
SPECIALIST_FILE="<add-flow>/roles/specialists/front-end.md"
# a user specialist: SPECIALIST_FILE="$HOME/.add-flow/projects/<project>/specialists/$SPECIALIST.md"

FOCUS="Specialist focus: $SPECIALIST. It complements the Worker contract; on any conflict, the Worker contract wins.

$(cat "$SPECIALIST_FILE")"

PROMPT="Use the add-flow-worker skill: follow it as your Worker contract for this task.

---
$FOCUS

---
$(cat intent.md)

---
Return your final result as structured output matching this JSON Schema:
$(cat <add-flow>/contracts/result.schema.json)"
```

The command, flags and permissions do not change. For the tmux prompt file, add `printf '\n---\n%s\n' "$FOCUS";` right before the `printf '\n---\n'; cat intent.md;` part. A resumed session already has the focus; a new session for the same card needs it again.

### Long sessions: named tmux

For a run that may take long, start it inside a tmux session named after the task, from the task's worktree.

Write the prompt to a file **outside** the target repository and the worktree (for example `/tmp/add-<id>-prompt.md`), and have the session read it from there. Do not pass a shell variable such as `$PROMPT`: it is not set inside the new tmux session, so the Worker would start with an empty prompt.

```bash
PROMPT_FILE="/tmp/add-<id>-prompt.md"
{ printf 'Use the add-flow-worker skill: follow it as your Worker contract for this task.\n'; printf '\n---\n'; cat intent.md; printf '\n---\nReturn your final result as structured output matching this JSON Schema:\n'; cat <add-flow>/contracts/result.schema.json; } > "$PROMPT_FILE"

cd ../<target-repo>-wt/<id>-<slug>
tmux new-session -d -s "add-<id>-<slug>" \
  'CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 claude -p "$(cat /tmp/add-<id>-prompt.md)" --model opus --effort low --output-format json --json-schema "$(cat <add-flow>/contracts/result.schema.json)" --permission-mode acceptEdits > /tmp/add-<id>-result.json'
tmux ls                      # find the task session
tmux capture-pane -p -t "add-<id>-<slug>"   # inspect without attaching
```

- The example uses the installed skill. Without it, replace the `printf 'Use the add-flow-worker skill...'` part with `cat <add-flow>/roles/worker/SKILL.md`.
- The single quotes keep `$(cat /tmp/add-<id>-prompt.md)` for the shell inside the tmux session, which expands it there.
- The envelope goes to `/tmp/add-<id>-result.json`, outside the worktree, so no prompt or result file is left in the target repository (zero-footprint).
- When the session ends, read `/tmp/add-<id>-result.json` as below, then delete the prompt and result files from `/tmp`.

## Subagents

The Worker dispatches the core subagents on demand, following [roles/worker/SKILL.md](../roles/worker/SKILL.md#subagents-on-demand): none for a trivial item (1–2 obvious files); `add-flow-explorer`, `add-flow-implementer` and/or `add-flow-reviewer` when the item needs broad exploration, independent parallel tracks or a non-trivial review (`add-flow-reviewer` only when the technical review is not on).

### After install (default)

[`install.sh`](../install.sh) / [`install.ps1`](../install.ps1) copy `subagents/` to `~/.add-flow/subagents/` and install the three definitions as user-level subagents, so Claude Code loads them in every project:

```
~/.claude/agents/add-flow-explorer.md     -> ~/.add-flow/subagents/explorer.md
~/.claude/agents/add-flow-reviewer.md     -> ~/.add-flow/subagents/reviewer.md
~/.claude/agents/add-flow-implementer.md  -> ~/.add-flow/subagents/implementer.md
```

On Linux/macOS they are symlinks. On Windows they are file symlinks, or copies with a marker file `add-flow-<name>.md.add-flow-managed` beside them when symlinks are not allowed. Nothing is written to the target repository.

### Fallback: subagents not installed

Without the install, Claude Code does not know these subagents. The Worker then explores, implements and reviews itself. Do not copy the definitions into the target repository's `.claude/agents/` (zero-footprint). If subagents are still wanted, the Tech Lead can define them for that one session with `--agents`, built from the canonical files in `<add-flow>/subagents/`, without writing anything to disk in the target.

## 3. Read the result

Stdout is one JSON envelope. Save it to a file: you need its `session_id`.

```bash
jq -r '.session_id' result.json
jq '.structured_output' result.json > worker-result.json
jq -e '.structured_output.status == "done"' result.json > /dev/null || echo "not done: $(jq -r '.structured_output.status + \" — \" + (.structured_output.reason // \"\")' result.json)"
```

`claude -p` exits 0 whenever the model finishes, so judge by `structured_output.status` (`done`, `stopped`, `needs-approval`, `blocked`, `failed`), not by the exit code. `blocked` means the fix-cycle cap was reached; `reason` holds the diagnostic. With `--output-format stream-json`, the last result event is the run's result.

**WHEN** the envelope has `is_error: true` or no `structured_output`, **THEN** treat the run as failed. If the cause is an unavailable model, hold the item and tell the PM. Never switch models silently.

Record the `session_id` with the task (`<id>-<slug>`) so later follow-ups resume the right session.

## 4. Resume

```bash
claude -p "<answer or follow-up>" --resume <session_id> \
  --model opus --effort low \
  --output-format json \
  --json-schema "$(cat <add-flow>/contracts/result.schema.json)" \
  --permission-mode acceptEdits > result-2.json
```

- `<session_id>` is `.session_id` from the envelope of the previous run of **this** task.
- Pass `--json-schema` again on every call. It applies to one call, not to the session. Do the same with `--model` and `--effort`, with the values of the first run, and with `--allowedTools`, including the [context plugin](#context-plugins) rules.
- Run the resumed call from the same worktree (and the same named tmux session if it is long).

## 5. Clean up

When starting the next item, for each of your own PRs confirmed as merged on GitHub, **and** immediately when the item is canceled or abandoned, from the target checkout:

```bash
tmux kill-session -t "add-<id>-<slug>"   # only if it is still running
git -C <target-repo> worktree remove ../<target-repo>-wt/<id>-<slug>
git -C <target-repo> branch -d feat/<id>-<slug>    # after merge
# canceled/abandoned (branch not merged):
git -C <target-repo> worktree remove --force ../<target-repo>-wt/<id>-<slug>   # only if it has leftover uncommitted work
git -C <target-repo> branch -D feat/<id>-<slug>
rm -f /tmp/add-<id>-prompt.md /tmp/add-<id>-result.json
```

For an epic branch, clean up card worktrees and card branches as usual (`git branch -D feat/<id>-<slug>` is allowed once GitHub confirms that card PR is merged into `epic/<slug>`), but clean up `epic/<slug>` and its worktree only after its final PR is merged.

For a video-only card the PM accepted, remove its empty worktree and local branch the same way when starting the next item, and keep its video folder.

Deleting the item's own local branch as part of this cleanup is expected. Deleting a remote branch outside normal post-merge cleanup needs explicit approval.
