# Agent ADD

A lean protocol/kit for **24/7 autonomous agent teams** that ship code through pull requests.
It is a set of role contracts, two small data contracts, one harness guide, and optional user-level
installers. There is no CLI and no runtime, and nothing is ever installed into a target repository.

## The 3 layers

| Layer | Role | Access | Owns |
|---|---|---|---|
| 1 | **PM** — [`roles/pm/SKILL.md`](roles/pm/SKILL.md) | Read-only | The Intent (`contracts/intent.md`) with `WHEN`/`THEN` acceptance criteria, independent PR review, merge gate |
| 2 | **Tech Lead** — [`roles/tech-lead/SKILL.md`](roles/tech-lead/SKILL.md) | Read-only on code | Isolated git worktree, launching and resuming the Worker, validating CI + evidence + `noreply` authorship, handoff to the PM, merge only after approval |
| 3 | **Worker** — [`roles/worker/SKILL.md`](roles/worker/SKILL.md) | Read-write, only inside its own worktree | A disposable headless coding session (`claude -p`) that implements the Intent, commits, pushes, opens the PR and returns [`contracts/result.schema.json`](contracts/result.schema.json) |

```
PM ──intent──▶ Tech Lead ──worktree + claude -p──▶ Worker ──PR + result JSON──▶ Tech Lead ──validated PR──▶ PM ──approve──▶ Tech Lead merges
```

## Core subagents (on demand)

The Worker can dispatch three subagents ([subagents/README.md](subagents/README.md)): [`explorer`](subagents/explorer.md) and [`reviewer`](subagents/reviewer.md) (read-only), and [`implementer`](subagents/implementer.md) (read-write, one per independent parallel track). A trivial item (1–2 obvious files) is done by the Worker alone; subagents are used only when the item needs broad exploration, parallel tracks or a non-trivial review.

## Zero-footprint

Agent ADD lives in **this** repository and in the bots' own instructions. On a target project it leaves nothing behind:

- no file installed in the target repository (no `.codeadd/`, no skills folder, no config);
- no remote docs branch and no docs commits;
- the Intent and the result travel in prompts and messages, or in an optional external board plugin;
- worktrees are created **outside** the target checkout and removed after the merge;
- plugins (transport, board, code context) run outside the target repository.

## Layout

```
roles/pm/SKILL.md            Layer 1 contract
roles/tech-lead/SKILL.md     Layer 2 contract
roles/worker/SKILL.md        Layer 3 contract (installed as the agent-add-worker skill, or injected into the prompt)
subagents/                   3 core subagents dispatched on demand by the Worker (explorer, reviewer, implementer)
contracts/intent.md          Input template: goal, scope, WHEN/THEN criteria
contracts/result.schema.json Output schema: status, summary, evidence per criterion, checks, branch/PR
harnesses/claude-code.md     The only harness so far (claude -p)
plugins/README.md            Extension points: transport, board, code context
plugins/knowledge-graph/     Code context plugin: GitNexus index outside the target repo (v0.2)
plugins/wiki/                Code context plugin: architectural wiki outside the target repo (v0.2)
bot-factory/README.md        How [CODE] Bot Factory creates project bots on this model
install.sh                   User-level installer for Linux/macOS
install.ps1                  User-level installer for Windows (PowerShell)
```

## Install (user-level, optional)

The installers put the kit in `~/.agent-add/` (including `~/.agent-add/subagents/`) and expose the Worker
contract as the user-level skill `agent-add-worker` and the 3 core subagents as
`~/.claude/agents/agent-add-{explorer,reviewer,implementer}.md` in the provider (`claude` for now).
Nothing is written to any target repository.

```bash
# Linux/macOS, from a local checkout (private repo, CI, tests)
./install.sh --from .

# Linux/macOS, from the repository (needs read access; the repo is private during the MVP)
./install.sh                       # or: ./install.sh --repo <url> --ref <branch-or-tag>
```

```powershell
# Windows (PowerShell): junction, no Admin or Developer Mode needed; falls back to a copy
.\install.ps1 -From .
.\install.ps1
```

- `--provider claude` / `-Provider claude` is the default; other providers can be added later.
- Re-running updates the kit files in place and keeps `~/.agent-add/cache/` and `~/.agent-add/wikis/`.
- `--uninstall` / `-Uninstall` removes the provider link, the 3 installed subagents and the installed kit files, and keeps `cache/` and `wikis/`. Files in `~/.claude/agents/` not created by agent-add are left alone.
- Claude Code finds the skill at `~/.claude/skills/agent-add-worker/SKILL.md` (a symlink, or a junction on Windows) and the subagents at `~/.claude/agents/agent-add-{explorer,reviewer,implementer}.md` (symlinks; on Windows, symlinks or copies marked with `agent-add-<name>.md.agent-add-managed`).
- If `~/.claude/agents/agent-add-<name>.md` already exists and was not created by agent-add, the installer refuses to overwrite it and stops with "move it away and re-run".

## Quickstart

1. **PM** writes an Intent from [`contracts/intent.md`](contracts/intent.md) and sends it to the Tech Lead.
2. **Tech Lead** creates a worktree outside the target checkout and starts the Worker with the Worker contract, the Intent and the result schema (exact commands in [`harnesses/claude-code.md`](harnesses/claude-code.md)). With the skill installed, the prompt only names it; otherwise the contract file is injected into the prompt:

   ```bash
   git -C <target-repo> fetch origin
   git -C <target-repo> worktree add -b feat/<id>-<slug> ../<target-repo>-wt/<id>-<slug> origin/main
   cd ../<target-repo>-wt/<id>-<slug>
   CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 claude -p "Use the agent-add-worker skill. <intent + result schema>" \
     --output-format json --json-schema "$(cat <agent-add>/contracts/result.schema.json)" > result.json
   ```

3. **Worker** implements, commits with a `noreply` email, pushes, opens the PR and returns the result JSON.
4. **Tech Lead** checks green CI, one piece of verifiable evidence per criterion, and `noreply` authorship on every commit, then hands the PR to the PM.
5. **PM** reviews the PR against the Intent and approves or rejects. The Tech Lead merges **only** after approval.

## Plugins

Optional, off by default, and always outside the target repository. Three categories: **transport / communication** (`across-agents`, hook only), **board** (Notion / GitHub Issues, hook only) and **code context**, implemented in v0.2 as [`knowledge-graph`](plugins/knowledge-graph/README.md) (GitNexus index in `~/.agent-add/cache/<repo>/`) and [`wiki`](plugins/wiki/README.md) (architectural memory in `~/.agent-add/wikis/<repo>/`). See [`plugins/README.md`](plugins/README.md).

## Status

v0.3 — internal MVP. One harness (Claude Code). Code context plugins, user-level installers and the 3 core subagents implemented; transport and board plugins not yet.
