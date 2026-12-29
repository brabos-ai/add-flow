# Harness: Antigravity (`agy -p`)

How the Tech Lead starts and resumes a disposable Worker session with Antigravity. The Worker contract itself is [`roles/worker/SKILL.md`](../roles/worker/SKILL.md). Based on the code-addiction Antigravity harness, adapted to Agent ADD (nothing is installed into the target repository).

## Rules

- Always run the Worker in a **dedicated git worktree**, outside the target checkout. One worktree per task.
- One conversation per task. Always resume with `--conversation <conversation_id>`, using the `conversation_id` from the JSON envelope the run returned.
- **Never** use `agy -c` or `--continue`: they pick the most recent conversation in the directory, which may belong to another agent. Never guess a conversation ID.
- Never switch branches in a checkout shared with other agents.
- Long sessions run in a **named `tmux` session**, one per task.
- **Gemini models only.** Always pass `--model <gemini-id>` (list them with `agy models`). Never select a Claude model inside Antigravity.
- Run the unmodified `agy` binary and use the machine's existing `agy login`. Never extract or print tokens, and do not use `GEMINI_API_KEY`.

## 1. Create the worktree

```bash
git -C <target-repo> fetch origin
git -C <target-repo> worktree add -b feat/<id>-<slug> ../<target-repo>-wt/<id>-<slug> origin/main
cd ../<target-repo>-wt/<id>-<slug>
git config user.email   # must end with @users.noreply.github.com
```

If the Intent's **Base branch** is `epic/<slug>`, use `origin/epic/<slug>` instead of `origin/main` ([Optional epic branch](../roles/tech-lead/SKILL.md#optional-epic-branch)).

## 2. Start the Worker

`agy -p` accepts the schema as a **file path** or as JSON text in `--json-schema`. `<agent-add>` below is `~/.agent-add`.

### With the installed skill (default)

After [`install.sh`](../install.sh) / [`install.ps1`](../install.ps1) with `--provider antigravity`, Antigravity loads the Worker contract as the user-level skill `agent-add-worker` from `~/.gemini/config/skills/agent-add-worker/`. The prompt only tells the Worker to use that skill, followed by the Intent and the result schema.

```bash
PROMPT="Use the agent-add-worker skill: follow it as your Worker contract for this task.

---
$(cat intent.md)

---
Return your final result as structured output matching this JSON Schema:
$(cat <agent-add>/contracts/result.schema.json)"

agy -p "$PROMPT" \
  --model gemini-4-hydrogen-high \
  --output-format json \
  --json-schema <agent-add>/contracts/result.schema.json \
  --mode accept-edits > result.json 2> result.err
```

### Fallback: inject the contract into the prompt

When the skill is not installed, put the Worker contract itself in the prompt:

```bash
PROMPT="$(cat <agent-add>/roles/worker/SKILL.md)

---
$(cat intent.md)

---
Return your final result as structured output matching this JSON Schema:
$(cat <agent-add>/contracts/result.schema.json)"

agy -p "$PROMPT" \
  --model gemini-4-hydrogen-high \
  --output-format json \
  --json-schema <agent-add>/contracts/result.schema.json \
  --mode accept-edits > result.json 2> result.err
```

- When the Intent lists a plugin skill in `Skills:`, add `--add-dir "$HOME/.agent-add/plugins"` so the Worker can read it, including on resume.
- When the Intent lists `video`, also add `--add-dir` for the video folder and for the aav install root reported by `aav doctor --global` (the absolute path), including on resume. aav installs skills only for Claude Code and Codex, so Antigravity reads `<install-root>/skills/aav-explain/SKILL.md`.
- Grant only the permissions the Intent needs. Pre-authorize them in `~/.gemini/antigravity-cli/settings.json` when needed. Do not default to `--dangerously-skip-permissions`.
- The Intent file lives outside the target repository (for example next to the worktree), so nothing is added to the target.
- Model choice: `gemini-4-hydrogen-high` suits implementation. Use a stronger Gemini model (for example `gemini-4-neon-high`) for hard tasks.

### Long sessions: named tmux

Write the prompt to a file **outside** the target repository and the worktree (for example `/tmp/add-<id>-prompt.md`), and have the session read it from there. Do not pass a shell variable such as `$PROMPT`: it is not set inside the new tmux session.

```bash
PROMPT_FILE="/tmp/add-<id>-prompt.md"
{ printf 'Use the agent-add-worker skill: follow it as your Worker contract for this task.\n'; printf '\n---\n'; cat intent.md; printf '\n---\nReturn your final result as structured output matching this JSON Schema:\n'; cat <agent-add>/contracts/result.schema.json; } > "$PROMPT_FILE"

cd ../<target-repo>-wt/<id>-<slug>
tmux new-session -d -s "add-<id>-<slug>" \
  'agy -p "$(cat /tmp/add-<id>-prompt.md)" --model gemini-4-hydrogen-high --output-format json --json-schema <agent-add>/contracts/result.schema.json --mode accept-edits > /tmp/add-<id>-result.json 2> /tmp/add-<id>-result.err'
tmux capture-pane -p -t "add-<id>-<slug>"   # inspect without attaching
```

- Without the installed skill, replace the `printf 'Use the agent-add-worker skill...'` part with `cat <agent-add>/roles/worker/SKILL.md`.
- The single quotes keep `$(cat /tmp/add-<id>-prompt.md)` for the shell inside the tmux session.
- Envelope and stderr go to `/tmp`, outside the worktree (zero-footprint). Delete them, and the prompt file, after reading.

## Subagents

The Worker dispatches the core subagents on demand, following [roles/worker/SKILL.md](../roles/worker/SKILL.md#subagents-on-demand).

### After install (default)

The installer renders the three canonical definitions into Antigravity's Markdown format and installs them as user-level subagents:

```
~/.gemini/config/agents/agent-add-explorer.md
~/.gemini/config/agents/agent-add-reviewer.md
~/.gemini/config/agents/agent-add-implementer.md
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

**Silent-deny guard:** in headless print mode, a denied action does not stop the run, and `agy -p` can still exit `0`. Before accepting `done`, check `result.err` for permission denials or tool errors, and check that the expected artifacts (commits, test output, changed files) exist. If either check fails, treat the run as failed.

Record the `conversation_id` with the task (`<id>-<slug>`) so later follow-ups resume the right conversation.

## 4. Resume

```bash
agy -p "<answer or follow-up>" --conversation <conversation_id> \
  --model gemini-4-hydrogen-high \
  --output-format json \
  --json-schema <agent-add>/contracts/result.schema.json \
  --mode accept-edits > result-2.json 2> result-2.err
```

- `<conversation_id>` is `.conversation_id` from the envelope of the previous run of **this** task.
- Pass `--json-schema` and `--model` again on every call.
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
