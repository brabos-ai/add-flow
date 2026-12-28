# Core subagents

Three optional subagents that the Worker ([roles/worker](../roles/worker/SKILL.md)) dispatches **on demand**. They are not a fourth layer: the Worker stays responsible for the Intent, the commits, the PR and the result JSON.

| Subagent | Access | Use it for |
|---|---|---|
| [`explorer`](explorer.md) (`agent-add-explorer`) | Read-only | Broad exploration: files, symbols, flows and conventions, using the [knowledge graph](../plugins/knowledge-graph/README.md) and [wiki](../plugins/wiki/README.md) when enabled. Returns a lean summary with real paths |
| [`reviewer`](reviewer.md) (`agent-add-reviewer`) | Read-only | Independent review of the diff against the Intent, the `WHEN`/`THEN` criteria, edge cases, security, and secret or non-`noreply` email leaks |
| [`implementer`](implementer.md) (`agent-add-implementer`) | Read-write | One independent parallel track (non-overlapping files or modules). Does not commit unless the Worker asks |

## On-demand policy

- **Trivial item** (1–2 obvious files): the Worker does everything itself and dispatches no subagent.
- **Non-trivial item:** the Worker dispatches `explorer` for broad exploration, one `implementer` per independent parallel track, and `reviewer` for a non-trivial review, only when each one helps.
- Subagents never commit, push or merge on their own, and never write into the target repository beyond the files of their track.

## Canonical format

Each subagent is one Markdown file with minimal YAML frontmatter, in the format Claude Code reads natively:

```markdown
---
name: agent-add-<name>
description: "When the Worker should dispatch this subagent"
tools: Read, Grep, Glob   # allowlist; omitted for the read-write implementer
---

System prompt.
```

- `name` and `description` are required. `name` is `agent-add-<name>`, so providers discover the subagent by that name.
- Read-only subagents use the `tools` allowlist `Read, Grep, Glob`. `Bash` is left out on purpose: a shell can still write files. `disallowedTools: Write, Edit` would keep `Bash` and other write-capable tools.
- This directory is the single source. Other providers (PR #5) translate these files at install time, for example to `.toml` for Codex. The repository does not keep per-provider copies.

## Installation (Claude Code)

[`install.sh`](../install.sh) / [`install.ps1`](../install.ps1) copy this directory to `~/.agent-add/subagents/` and install `agent-add-explorer.md`, `agent-add-reviewer.md` and `agent-add-implementer.md` in `~/.claude/agents/`. See [harnesses/claude-code.md](../harnesses/claude-code.md).
