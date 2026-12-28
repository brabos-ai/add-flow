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
- Read-only subagents use the `tools` allowlist `Read, Grep, Glob`. `Bash` is left out on purpose: a shell can still write files.
- This directory is the **single canonical source**. The repository never duplicates files per provider: [`install.sh`](../install.sh) and [`install.ps1`](../install.ps1) translate these files into each provider's native format at install time (storing rendered outputs under `~/.agent-add/subagents/.rendered/<provider>/`).

## Provider translation & installation

| Provider | Installed path | Native format | Read-only representation |
|---|---|---|---|
| `claude` | `~/.claude/agents/agent-add-<name>.md` | Canonical Markdown | `tools: Read, Grep, Glob` |
| `codex` | `~/.codex/agents/agent-add-<name>.toml` | TOML (`name`, `description`, `developer_instructions`) | Enforced in prompt body (Codex subagents inherit session sandbox) |
| `antigravity` | `~/.gemini/config/agents/agent-add-<name>.md` | Markdown (`name`, `description`) | Enforced in prompt body (`tools` omitted per Antigravity spec) |
| `cursor` | `~/.cursor/agents/agent-add-<name>.md` | Markdown (`name`, `description`, `readonly`) | `readonly: true` |
| `opencode` | `~/.config/opencode/agents/agent-add-<name>.md` | Markdown (`description`, `mode: subagent`, `permission`) | `permission: { edit: deny, bash: deny, webfetch: allow }` |
| `zcode` | `~/.zcode/agents/agent-add-<name>.md` | Markdown (`name`, `description`, `tools`, `disallowedTools`) | `tools: Read, Grep, Glob` + `disallowedTools: Write, Edit, NotebookEdit` |

Run `./install.sh --provider <name>` (or `.\install.ps1 -Provider <name>`) to install for any supported provider. For Claude Code harness details, see [harnesses/claude-code.md](../harnesses/claude-code.md).
