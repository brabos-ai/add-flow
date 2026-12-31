# Harness: Antigravity (`agy -p`)

**Needs a machine:** yes. **State:** tested. **Installer provider:** `antigravity`.

How the Tech Lead starts and resumes a disposable Worker session with Antigravity. The Worker contract itself is [`roles/worker/SKILL.md`](../roles/worker/SKILL.md), used by every execution specialist that implements a card. The read-only technical review session has its own command in [`roles/specialists/code-review.md`](../roles/specialists/code-review.md#run). Nothing is installed into the target repository.

## Rules

- Always run the Worker in a **dedicated git worktree**, outside the target checkout. One worktree per task.
- One conversation per task. Always resume with `--conversation <conversation_id>`, using the `conversation_id` from the JSON envelope the run returned.
- **Never** use `agy -c` or `--continue`: they pick the most recent conversation in the directory, which may belong to another agent. Never guess a conversation ID.
- Never switch branches in a checkout shared with other agents.
- Long sessions run in a **named `tmux` session**, one per task.
- **Gemini models only.** Always pass `--model <gemini-id>` (list them with `agy models`). Never select a Claude model inside Antigravity.
- Run the unmodified `agy` binary and use the machine's existing `agy login`. Never extract or print tokens, and do not use `GEMINI_API_KEY`.

## Check the machine

Used by the [setup](../bot-factory/machine.md) when it prepares the machine.

- **Requirements:** [Get started](https://antigravity.google/docs/getting-started/?tab=cli) lists the systems. On 2026-12-31 it gave no memory or disk.
- **Sign-in:** the user runs `agy login`, or `agy login --no-browser` on a machine without a browser. `agy login --status` exits 0 when signed in ([Authenticate](https://antigravity.google/docs/install/?tab=cli)).
- **Proof:** one real session, with `$CHECK` prepared as in [Proof](../bot-factory/machine.md#5-proof):

```bash
cat "${CHECK:?}/prepared" && cd "$CHECK/wt" && {
  agy -p "Answer with exactly this text and nothing else: add-flow-ready" \
    --model gemini-helium-xhigh \
    --output-format json \
    --json-schema "$CHECK/schema.json" \
    --mode accept-edits > "$CHECK/result.json" 2> "$CHECK/result.err"
  jq -e '.structured_output.answer == "add-flow-ready"' "$CHECK/result.json" > /dev/null &&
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

`agy -p` accepts the schema as a **file path** or as JSON text in `--json-schema`. `<add-flow>` below is `~/.add-flow`.

### With the installed skill (default)

After [`install.sh`](../install.sh) / [`install.ps1`](../install.ps1) with `--provider antigravity`, Antigravity loads the Worker contract as the user-level skill `add-flow-worker` from `~/.gemini/config/skills/add-flow-worker/`. The prompt only tells the Worker to use that skill, followed by the Intent and the result schema.

```bash
PROMPT="Use the add-flow-worker skill: follow it as your Worker contract for this task.

---
$(cat intent.md)

---
Return your final result as structured output matching this JSON Schema:
$(cat <add-flow>/contracts/result.schema.json)"

agy -p "$PROMPT" \
  --model gemini-helium-xhigh \
  --output-format json \
  --json-schema <add-flow>/contracts/result.schema.json \
  --mode accept-edits > result.json 2> result.err
```

### Fallback: inject the contract into the prompt

When the skill is not installed, put the Worker contract itself in the prompt:

```bash
PROMPT="$(cat <add-flow>/roles/worker/SKILL.md)

---
$(cat intent.md)

---
Return your final result as structured output matching this JSON Schema:
$(cat <add-flow>/contracts/result.schema.json)"

agy -p "$PROMPT" \
  --model gemini-helium-xhigh \
  --output-format json \
  --json-schema <add-flow>/contracts/result.schema.json \
  --mode accept-edits > result.json 2> result.err
```

- **Technical review:** right before the Intent, add the line `Technical review: on. Do not dispatch the add-flow-reviewer subagent.` or `Technical review: off.`, as set for the project ([Technical review](../roles/tech-lead/SKILL.md#technical-review)). For the tmux prompt file, add it with `printf` right before `cat intent.md;`.
- **Repository language:** when `pm.preferences.repo_language` is set, add the line `Repository language: <tag>.` in the same place, after `Technical review:` ([Languages](../contracts/settings.md#languages)).
- When the Intent lists a plugin skill in `Skills:`, add `--add-dir "$HOME/.add-flow/plugins"` so the Worker can read it, including on resume.
- When the Intent lists `video`, also add `--add-dir` for the video folder and for the aav install root reported by `aav doctor --global` (the absolute path), including on resume. aav installs skills only for Claude Code and Codex, so Antigravity reads `<install-root>/skills/aav-explain/SKILL.md`.
- Grant only the permissions the Intent needs. Pre-authorize them in `~/.gemini/antigravity-cli/settings.json` when needed. Do not default to `--dangerously-skip-permissions`.
- The Intent file lives outside the target repository (for example next to the worktree), so nothing is added to the target.
- **Model:** `gemini-helium-xhigh` is the default of the cost-effective tier, for every specialist ([`contracts/models.md`](../contracts/models.md)). Antigravity has no alias without a version, so that table is updated in each Add Flow release. When `tech-lead.models` has an entry for the specialist, use its `model`. The effort is part of the model name: do not pass `--effort`.

### Context plugins

When the project has active context plugins, add this line right before the Intent (after the `Technical review:` line), with absolute paths and only the plugins that are active; for the tmux prompt file, add it with `printf` in the same place:

```text
Context plugins: wiki at /home/<user>/.add-flow/wikis/<repo>/; knowledge-graph indexed at <absolute target-repo path> (query with gitnexus -r).
```

Grant only those locations, by adding these flags to every run, including the tmux and resume commands. For the wiki, add the folder and deny writes to it for this session (in the tmux command, write the absolute path instead of `$WIKI`, which is not set there):

```bash
WIKI="$HOME/.add-flow/wikis/<repo>"
# add to the agy command:
  --add-dir "$WIKI" \
  --settings "{\"permissions\":{\"deny\":[\"write_file($WIKI)\"]}}"
```

For the knowledge graph, add an `allow` list to the same `permissions` object: `"allow":["command(gitnexus status)","command(gitnexus query)","command(gitnexus context)","command(gitnexus impact)","command(gitnexus detect-changes)"]`. The graph is read through the `gitnexus` command, so its index folder needs no file access.

When the project uses `graphify-and-wiki`, the graph part of the line is `knowledge-graph (Graphify) at /home/<user>/.add-flow/cache/<repo>/graphify/graph.json (query with graphify --graph).` Use this `allow` list instead, which only queries; never allow `command(graphify)`, `extract`, `update`, `install` or `hook`: `"allow":["command(graphify query)","command(graphify callers)","command(graphify callees)","command(graphify affected)","command(graphify explain)","command(graphify path)"]`. Put `GRAPHIFY_BACKEND=none GRAPHIFY_OUT="$HOME/.add-flow/cache/<repo>/graphify"` before `agy` on every run, inside the quoted command for tmux, so the Worker runs plain `graphify` commands that match the rules.

- `--add-dir` alone is **not** read-only: in Antigravity 1.6.4 it also let the session write there. The `deny` rule blocked the write and the run continued. `--settings` applies to this session only and is never saved. If the machine's `settings.json` already has permission rules, repeat the needed ones in this JSON: whether the two lists are merged was not verified.
- Without a grant, reading a folder under the home directory ends the run with no result. Folders under `/tmp` were readable and writable without any grant, so never keep private files there.
- The rules cover the file tools. They do not limit what an allowed shell command can read or write.
- Never grant the home directory, the whole `~/.add-flow` or `~/.add-flow/projects`, which holds the project settings.

### Design plugin and approved mock

When the project has `pm.plugins.design: true` and the specialist is `front-end`, add the first line. When the Intent has `Approved mock:`, add the second, for any specialist. Put them right before the Intent, after the `Context plugins:` line if there is one, with absolute paths; for the tmux prompt file, use `printf` in the same place:

```text
Design plugin: /home/<user>/.add-flow/plugins/design/skills/design/SKILL.md
Approved mock: /home/<user>/.add-flow/projects/<project>/design/<card>/v1/index.html
```

Grant read access to those folders only, on every run, including tmux and resume: one `--add-dir` for each (`$HOME/.add-flow/plugins/design` and `$HOME/.add-flow/projects/<project>/design/<card>`, or the place the project defines), each with its `write_file(<folder>)` entry in the `deny` list of the same `--settings` JSON, as for the wiki above. The card's design folder and the [evidence screenshots](#evidence-screenshots) named in the prompt are the only parts of `~/.add-flow/projects` a Worker may read.

### Evidence screenshots

When the Worker needs to open screenshots cited as evidence in the Intent, name each file right before the Intent, after the lines above, with absolute paths:

```text
Evidence screenshots: /home/<user>/.add-flow/projects/<project>/evidence/<slug>/<file>.png
```

`--add-dir` grants a whole folder, so the folder must hold only the named screenshots. **WHEN** it holds anything else, **THEN** copy just those files to a folder of their own, such as `$HOME/.add-flow/projects/<project>/evidence/<slug>/worker`, and name the copies in the prompt. Grant that folder on every run, including tmux and resume, with its `write_file(<folder>)` entry in the `deny` list of the same `--settings` JSON, as for the wiki above:

```bash
EVIDENCE="$HOME/.add-flow/projects/<project>/evidence/<slug>"
# add to the agy command:
  --add-dir "$EVIDENCE" \
  --settings "{\"permissions\":{\"deny\":[\"write_file($EVIDENCE)\"]}}"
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

Write the prompt to a file **outside** the target repository and the worktree (for example `/tmp/add-<id>-prompt.md`), and have the session read it from there. Do not pass a shell variable such as `$PROMPT`: it is not set inside the new tmux session.

```bash
PROMPT_FILE="/tmp/add-<id>-prompt.md"
{ printf 'Use the add-flow-worker skill: follow it as your Worker contract for this task.\n'; printf '\n---\n'; cat intent.md; printf '\n---\nReturn your final result as structured output matching this JSON Schema:\n'; cat <add-flow>/contracts/result.schema.json; } > "$PROMPT_FILE"

cd ../<target-repo>-wt/<id>-<slug>
tmux new-session -d -s "add-<id>-<slug>" \
  'agy -p "$(cat /tmp/add-<id>-prompt.md)" --model gemini-helium-xhigh --output-format json --json-schema <add-flow>/contracts/result.schema.json --mode accept-edits > /tmp/add-<id>-result.json 2> /tmp/add-<id>-result.err'
tmux capture-pane -p -t "add-<id>-<slug>"   # inspect without attaching
```

- Without the installed skill, replace the `printf 'Use the add-flow-worker skill...'` part with `cat <add-flow>/roles/worker/SKILL.md`.
- The single quotes keep `$(cat /tmp/add-<id>-prompt.md)` for the shell inside the tmux session.
- Envelope and stderr go to `/tmp`, outside the worktree (zero-footprint). Delete them, and the prompt file, after reading.

## Subagents

The Worker dispatches the core subagents on demand, following [roles/worker/SKILL.md](../roles/worker/SKILL.md#subagents-on-demand).

### After install (default)

The installer renders the three canonical definitions into Antigravity's Markdown format and installs them as user-level subagents:

```
~/.gemini/config/agents/add-flow-explorer.md
~/.gemini/config/agents/add-flow-reviewer.md
~/.gemini/config/agents/add-flow-implementer.md
```

Nothing is written to the target repository.

### Fallback: subagents not installed

Without the install, Antigravity does not know these subagents. The Worker then explores, implements and reviews itself. Do not copy the definitions into the target repository.

## 3. Read the result

Stdout is one JSON envelope. Save it, and stderr, to files: you need the `conversation_id`.

```bash
jq -r '.conversation_id' result.json
jq '.structured_output' result.json > worker-result.json
jq -e '.structured_output.status == "done"' result.json > /dev/null || echo "not done: $(jq -r '.structured_output.status + " — " + (.structured_output.reason // "")' result.json)"
cat result.err
```

Judge by `structured_output.status` (`done`, `stopped`, `needs-approval`, `blocked`, `failed`), not by the exit code.

**Silent-deny guard:** in headless print mode, a denied action does not stop the run, and `agy -p` can still exit `0`. Before accepting `done`, check `result.err` for permission denials or tool errors, and check that the expected artifacts (commits, test output, changed files) exist. If either check fails, treat the run as failed. If the cause is an unavailable model, hold the item and tell the PM. Never switch models silently.

Record the `conversation_id` with the task (`<id>-<slug>`) so later follow-ups resume the right conversation.

## 4. Resume

```bash
agy -p "<answer or follow-up>" --conversation <conversation_id> \
  --model gemini-helium-xhigh \
  --output-format json \
  --json-schema <add-flow>/contracts/result.schema.json \
  --mode accept-edits > result-2.json 2> result-2.err
```

- `<conversation_id>` is `.conversation_id` from the envelope of the previous run of **this** task.
- Pass `--json-schema` and `--model` again on every call, and the same [context plugin](#context-plugins) flags (`--add-dir` always with its `deny` rule).
- Run the resumed call from the same worktree.

## 5. Clean up

When starting the next item, for each of your own PRs confirmed as merged on GitHub, **and** immediately when the item is canceled or abandoned, from the target checkout:

```bash
tmux kill-session -t "add-<id>-<slug>"   # only if it is still running
git -C <target-repo> worktree remove ../<target-repo>-wt/<id>-<slug>
git -C <target-repo> branch -d feat/<id>-<slug>    # after merge
# canceled/abandoned (branch not merged):
git -C <target-repo> worktree remove --force ../<target-repo>-wt/<id>-<slug>   # only if it has leftover uncommitted work
git -C <target-repo> branch -D feat/<id>-<slug>
rm -f /tmp/add-<id>-prompt.md /tmp/add-<id>-result.json /tmp/add-<id>-result.err
```

For an epic branch, clean up card worktrees and card branches as usual (`git branch -D feat/<id>-<slug>` is allowed once GitHub confirms that card PR is merged into `epic/<slug>`), but clean up `epic/<slug>` and its worktree only after its final PR is merged.

For a video-only card the PM accepted, remove its empty worktree and local branch the same way when starting the next item, and keep its video folder.

Deleting the item's own local branch as part of this cleanup is expected. Deleting a remote branch outside normal post-merge cleanup needs explicit approval.
