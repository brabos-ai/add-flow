# Harness: Claude Code (`claude -p`)

The only harness in v0.1. It covers how the Tech Lead starts and resumes a disposable Worker session.
The Worker contract itself is [`roles/worker/SKILL.md`](../roles/worker/SKILL.md).

## Rules

- Always run the Worker in a **dedicated git worktree**, outside the target checkout.
- Always resume with `--resume <session_id>`, using the `session_id` from the JSON envelope the run returned.
- **Never** use `claude -c` or `--continue`: they pick the most recent session in the directory, which may belong to another agent.
- Never pick a session by the newest `.jsonl` file, for the same reason.
- Never switch branches in a checkout shared with other agents.
- Never print or commit tokens. Use the machine's existing Claude Code login.

## 1. Create the worktree

```bash
git -C <target-repo> fetch origin
git -C <target-repo> worktree add -b feat/<slug> ../<target-repo>-wt/<slug> origin/main
cd ../<target-repo>-wt/<slug>
git config user.email   # must end with @users.noreply.github.com
```

## 2. Start the Worker

Put the Worker contract, the Intent and the result schema in the prompt. Pass the schema as **JSON text**, not as a path (`--json-schema` with a path fails with `--json-schema is not valid JSON`).

```bash
PROMPT="$(cat <agent-add>/roles/worker/SKILL.md)

---
$(cat intent.md)

---
Return your final result as structured output matching this JSON Schema:
$(cat <agent-add>/contracts/result.schema.json)"

CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 claude -p "$PROMPT" \
  --output-format json \
  --json-schema "$(cat <agent-add>/contracts/result.schema.json)" \
  --permission-mode acceptEdits \
  --allowedTools "Bash(git:*)" "Bash(gh:*)" "Bash(npm:*)" > result.json
```

- `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`: in a `-p` run the end of the turn ends the run, so background work could be cut off half done.
- Grant only the permissions the Intent needs. Adjust `--allowedTools` to the project's toolchain. Do not default to `bypassPermissions`.
- The Intent file lives outside the target repository (for example next to the worktree), so nothing is added to the target.

## 3. Read the result

Stdout is one JSON envelope. Save it to a file: you need its `session_id`.

```bash
jq -r '.session_id' result.json
jq '.structured_output' result.json > worker-result.json
jq -e '.structured_output.status == "done"' result.json > /dev/null || echo "not done: $(jq -r '.structured_output.status + " — " + (.structured_output.reason // "")' result.json)"
```

`claude -p` exits 0 whenever the model finishes, so judge by `structured_output.status` (`done`, `stopped`, `needs-approval`, `failed`), not by the exit code. With `--output-format stream-json`, the last result event is the run's result.

## 4. Resume

```bash
claude -p "<answer or follow-up>" --resume <session_id> \
  --output-format json \
  --json-schema "$(cat <agent-add>/contracts/result.schema.json)" \
  --permission-mode acceptEdits > result-2.json
```

- `<session_id>` is `.session_id` from the envelope of the previous run.
- Pass `--json-schema` again on every call. It applies to one call, not to the session.
- Run the resumed call from the same worktree.

## 5. Clean up

After the PR is merged (or abandoned), from the target checkout:

```bash
git -C <target-repo> worktree remove ../<target-repo>-wt/<slug>
```
