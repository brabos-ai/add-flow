# Harness: Claude Code

**Needs a machine:** no, in a new session in Claude Duet or on the web; yes, in a terminal and with `claude -p`. **State:** `claude -p` tested; new session being tested in Claude Duet, and written from the official docs for the web and the terminal. **Installer provider:** `claude`.

It covers how the Tech Lead starts and resumes a disposable Worker session.
The Worker contract itself is [`roles/worker/SKILL.md`](../roles/worker/SKILL.md), used by every execution specialist that implements a card. The read-only technical review session has its own command in [`roles/specialists/code-review.md`](../roles/specialists/code-review.md#run).

## Choose the mode

| Mode | Use it when the Tech Lead runs in | Needs a machine |
|---|---|---|
| **[New session](#new-session)** | Claude Code itself: a Claude Duet channel, a project of Claude Code on the web, or a terminal | Only in a terminal |
| **`claude -p`**: all the sections from [Rules](#rules) on | Any other bot provider | Yes |

The mode follows where the Tech Lead runs, so nothing is saved in the settings. **WHEN** the user prefers `claude -p` for a Tech Lead that runs in Claude Code, on a machine, **THEN** the Tech Lead records it in its project instructions.

## New session

The Tech Lead opens one session of the platform per card, tells it what to load and follows it by its identifier. The cycle, the roles and the gates are the same in both modes.

### Open the session

In all of them, the session gets [the brief](#the-brief) as its first message.

**Claude Duet.** The Tech Lead is a channel. It opens a thread with the title `<id>-<slug>` and the brief as its text. The thread is a session of its own, with its own container and clone, and answers in the channel when it finishes. Its thread id is the identifier: a message to that id continues it. A thread cannot open another thread, so the Tech Lead opens the review too. Observed in real use on 2026-12-31; the help page does not describe it.

**Claude Code on the web.** The Tech Lead is the conversation of a [project](https://code.claude.com/docs/en/claude-projects), which starts a thread per task: a separate cloud session, on its own branch. From the documentation, not tested yet. An ordinary cloud session outside a project has no Claude Code login in its container, so it cannot start another one with the `claude` command: use the [fallback](#fallback-a-subagent).

**Terminal.** From the card's worktree, made as in [Create the worktree](#1-create-the-worktree), with the brief in a file outside the repository. From the documentation of [background sessions](https://code.claude.com/docs/en/agent-view#from-your-shell), not tested yet beyond the errors named below:

```bash
claude --bg "$(cat /tmp/add-<id>-prompt.md)" --name "<id>-<slug>" \
  --model opus --effort low \
  --permission-mode acceptEdits \
  --allowedTools "Bash(git:*)" "Bash(gh:*)" "Bash(npm:*)" \
  "Read(~/.add-flow/roles/**)" "Read(~/.add-flow/contracts/**)" "Read(~/.add-flow/plugins/**)" \
  "Edit(//tmp/add-<id>-result.json)"
```

- It needs Claude Code signed in, the target checkout trusted once by the user (run `claude` there and accept; it covers its worktrees) and a computer that stays awake. Without trust, a script gets `Workspace not trusted` and exits 1. `--bg` does not combine with `-p`.
- It prints a short id. `claude agents --json --all` gives the `state` and the full `sessionId`, which is the identifier. **WHEN** `state` is `blocked`, **THEN** read `waitingFor`: a permission prompt means that a tool is missing in `--allowedTools`.
- The session writes its result JSON to the path given in the brief. Inside a linked worktree, it does not create another one.
- **In the cloud instead:** `claude --cloud "<brief>"` clones the pushed branch from GitHub and needs an interactive terminal (without one it exits 1) and a claude.ai [sign-in](https://code.claude.com/docs/en/claude-code-on-the-web#from-terminal-to-cloud).

**Model:** the default of the tier, or the saved one ([which model](../contracts/models.md#which-model-a-launch-uses)), where the platform lets you choose it. Where it does not, the session uses the platform's model: report the one it used, so that it is not a silent switch.

### The brief

Fill in the `<...>`, keep the order and leave out what does not apply:

```text
You are the execution session of one Add Flow card. Do these four steps first, before you read the repository or write any code:

1. Get the Add Flow kit, outside the repository, and note the SHA it prints:
   ADD_FLOW="/tmp/add-flow-<ref>"; REF="<ref>"
   git init -q "$ADD_FLOW" && git -C "$ADD_FLOW" fetch -q --depth 1 https://github.com/brabos-ai/add-flow "$REF" && git -C "$ADD_FLOW" checkout -q FETCH_HEAD && git -C "$ADD_FLOW" rev-parse HEAD
   If Git is refused, get each file with: curl -fsSL https://raw.githubusercontent.com/brabos-ai/add-flow/<ref>/<path>
   Never use a page reader that summarizes.
2. Read these files of the kit whole:
   - roles/worker/SKILL.md: your contract
   - roles/specialists/<specialist>.md: your focus. It complements the contract, which wins on any conflict
   - plugins/<plugin>/skills/<skill>/SKILL.md, and the option <option>: one line per skill of the Intent
   - contracts/result.schema.json
3. Send this line, with only what you really read, and go on without waiting for an answer. It is also the first line of `summary` in your result:
   Loaded: Add Flow <ref> (<the SHA, or "curl">) · add-flow-worker · <specialist> · <skills>
4. If any of them cannot be read whole, write no code: return the result with the status needs-approval and name what is missing in `reason`.

Repository: <owner/repo>. Base branch: <base>. Your branch: feat/<id>-<slug>, in your own clone.
Commit identity, set in that clone before the first commit: <pm.commit_email>, name <name>.
<the prompt lines of the project: Technical review, Repository language and the others>

Intent:
<the whole text, or a link that the session can open>

Result: your final message is only the JSON of contracts/result.schema.json, in one code block.
After it, push nothing, and do not watch or fix the PR until I write to you: a new commit cancels the reviews.
```

- **`<ref>`** is a release tag or a full commit SHA, never a branch: the latest [release](https://github.com/brabos-ai/add-flow/releases) or, **WHEN** that release does not have this section yet, the full SHA of `main`. Use the same one for the whole card, review included. The `Loaded:` line records it in the result.
- **Kit already installed** (a terminal): step 1 becomes `The kit is in ~/.add-flow: read ~/.add-flow/VERSION`, whose content goes in the line.
- **Skill from another place:** name a skill that the session itself lists by its name, instead of a file of the kit.
- **Prompt lines:** the ones in [With the installed skill](#with-the-installed-skill-default) and after it, with the same text. Without a machine, some [wait for one](../contracts/settings.md#without-a-machine), and the screenshots go where the project chose.
- **Identity:** always send it. The identity that comes with a cloud container is not a `@users.noreply.github.com` one. The name is the user's choice: ask once and keep it in your project instructions.
- **Terminal:** the branch line says `in the worktree you were started in`, and the result line gives the absolute path of the JSON file.
- **Last line:** by default, a cloud thread [watches its PR and pushes fixes](https://code.claude.com/docs/en/claude-projects) by itself.

### GitHub in a cloud session

`gh pr` and `gh issue` use GraphQL, which a cloud session [refuses](https://code.claude.com/docs/en/cloud-environments#github-proxy). The Worker and the Tech Lead use the REST API there:

```bash
gh api repos/<owner/repo>/pulls -f title="<title>" -f head="<branch>" -f base="<base>" -f body="<body>" --jq .html_url
gh api repos/<owner/repo>/pulls/<n> --jq '.head.sha, .changed_files, .mergeable_state'
gh api --paginate repos/<owner/repo>/pulls/<n>/files --jq '.[].filename'
gh api --paginate repos/<owner/repo>/pulls/<n>/commits --jq '.[] | "\(.sha) \(.commit.author.email) \(.commit.committer.email)"'
gh api --paginate repos/<owner/repo>/commits/<sha>/check-runs --jq '.check_runs[] | "\(.name) \(.status) \(.conclusion)"'
gh api repos/<owner/repo>/issues/<n>/comments -f body="<comment>" --jq .html_url
```

### Result

The result is the same JSON, but here the platform does not enforce the schema. The Tech Lead:

1. validates it against `contracts/result.schema.json` with a JSON Schema draft 2020-12 validator;
2. checks the `Loaded:` line against the brief: the version, the contract, the specialist and every skill;
3. goes on as in [Validate before the reviews](../roles/tech-lead/SKILL.md#3-validate-before-the-reviews).

**WHEN** the JSON is missing or invalid, or the line is missing, **THEN** ask the same session to send it again: no code changes, so it is not a fix cycle. **WHEN** the session wrote code without loading something, **THEN** have it load that and correct its work, which is a fix cycle.

### Continue the session

Record the identifier next to `<id>-<slug>`, on the card or in your notes, as soon as the session opens. Answers and rounds of changes go to that session, **only** by that identifier, never to the most recent one:

- **Claude Duet and the web:** a message to the thread.
- **Terminal:** `claude --resume <sessionId> --bg "<message>"`, from the same worktree. **WHEN** it prints a `note:` that it started a copy, **THEN** record the new id.
- **`claude --cloud`:** `claude -p "<message>" --cloud <session-id>`.

**WHEN** that session no longer exists or does not answer, **THEN** open a new one for the same card, with the same branch, specialist and `<ref>`, and add the previous result and the changes to the brief.

**Two cards at the same time:** each session has its own clone or worktree and its own branch. Never give two sessions the same one.

### Fallback: a subagent

**WHEN** the platform cannot open a new session, **THEN** the Tech Lead starts a subagent with the same brief, in the foreground, so that it ends in the same turn. The Tech Lead first makes its worktree with Git ([Create the worktree](#1-create-the-worktree)): the `isolation: worktree` option starts from the default branch, and was refused in a Claude Duet thread.

- Keep the `Loaded:` line. The `skills` field of a subagent [skips a missing skill in silence](https://code.claude.com/docs/en/sub-agents#preload-skills-into-subagents).
- Continue it by its agent id. Where the tool does not allow it, as observed in a Claude Duet thread, start a new subagent as for a session that no longer exists.
- Say in the delivery details that the fallback was used.

**WHEN** a subagent is not possible either, **THEN** start nothing and tell the PM.

### Check without a machine

Used by the [setup](../bot-factory/setup.md#7-choose-who-writes-the-code) in the place of the machine and its proof. The Tech Lead itself opens one real session, as above, with this brief:

```text
This is a check of the Add Flow setup. Write no code, commit nothing and open no PR.
<step 1 of the brief>
Read roles/worker/SKILL.md of the kit whole.
In your clone of <owner/repo>, set the commit identity: <pm.commit_email>, name <name>.
Run: git push --dry-run origin HEAD:refs/heads/add-flow-check
If everything worked, your final message is only this JSON, with the real values; otherwise, say what failed:
{"answer": "add-flow-ready", "kit": "<the SHA>", "loaded": ["add-flow-worker"], "commit_email": "<output of git config user.email>"}
```

Then the Tech Lead sends to that identifier: `Answer only: add-flow-resumed`. The check passes only when both answers came back right, from the same session. The push is a dry run and sends nothing. In a terminal, do it after the steps and the proof of [`machine.md`](../bot-factory/machine.md).

### Clean up the session

Follow [Clean up](#5-clean-up) for what exists. The clone of a cloud session goes away with it. In a terminal, first run `claude stop <short id>`. For a canceled card, first tell the session to stop. Never delete a conversation.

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
