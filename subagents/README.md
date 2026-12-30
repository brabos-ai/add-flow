# Core subagents

Three optional subagents that the Worker ([roles/worker](../roles/worker/SKILL.md)) dispatches **on demand**. They are helpers inside an execution session, not execution specialists ([roles/specialists](../roles/specialists/README.md)): the Worker stays responsible for the Intent, the commits, the PR and the result JSON.

| Subagent | Access | Use it for |
|---|---|---|
| [`explorer`](explorer.md) (`add-flow-explorer`) | Read-only | Broad exploration: files, symbols, flows and conventions, using the [wiki](../plugins/wiki/README.md) and the [knowledge graph](../plugins/knowledge-graph/README.md) impact notes the Worker passes, when enabled. Returns a lean summary with real paths |
| [`reviewer`](reviewer.md) (`add-flow-reviewer`) | Read-only | Independent review of the diff against the Intent, the `WHEN`/`THEN` criteria, edge cases, security, and secret or non-`noreply` email leaks. Not used when the project's [technical review](../roles/tech-lead/SKILL.md#technical-review) is on |
| [`implementer`](implementer.md) (`add-flow-implementer`) | Read-write | One independent parallel track (non-overlapping files or modules). Does not commit unless the Worker asks |

## On-demand policy

- **Trivial item** (1–2 obvious files): the Worker does everything itself and dispatches no subagent.
- **Non-trivial item:** the Worker dispatches `explorer` for broad exploration, one `implementer` per independent parallel track, and `reviewer` for a non-trivial review (only when the technical review is not on), only when each one helps.
- Subagents never commit, push or merge on their own, and never write into the target repository beyond the files of their track.

## Model

Subagents follow the model of the Worker that calls them ([`contracts/models.md`](../contracts/models.md)). The definitions name no model, on purpose.

## Canonical format

Each subagent is one Markdown file with minimal YAML frontmatter, in the format Claude Code reads natively:

```markdown
---
name: add-flow-<name>
description: "When the Worker should dispatch this subagent"
tools: Read, Grep, Glob   # allowlist; omitted for the read-write implementer
---

System prompt.
```

- `name` and `description` are required. `name` is `add-flow-<name>`, so providers discover the subagent by that name.
- Read-only subagents use the `tools` allowlist `Read, Grep, Glob`. `Bash` is left out on purpose: a shell can still write files.
- This directory is the **single canonical source**. The repository never duplicates files per provider: [`install.sh`](../install.sh) and [`install.ps1`](../install.ps1) translate these files into each provider's native format at install time (storing rendered outputs under `~/.add-flow/subagents/.rendered/<provider>/`).

## Provider translation & installation

| Provider | Installed path | Native format | Read-only representation |
|---|---|---|---|
| `claude` | `~/.claude/agents/add-flow-<name>.md` | Canonical Markdown | `tools: Read, Grep, Glob` |
| `codex` | `~/.codex/agents/add-flow-<name>.toml` | TOML (`name`, `description`, `developer_instructions`) | Enforced in prompt body (Codex subagents inherit session sandbox) |
| `antigravity` | `~/.gemini/config/agents/add-flow-<name>.md` | Markdown (`name`, `description`) | Enforced in prompt body (`tools` omitted per Antigravity spec) |
| `cursor` | `~/.cursor/agents/add-flow-<name>.md` | Markdown (`name`, `description`, `readonly`) | `readonly: true` |
| `opencode` | `~/.config/opencode/agents/add-flow-<name>.md` | Markdown (`description`, `mode: subagent`, `permission`) | `permission: { edit: deny, bash: deny, webfetch: allow }` |
| `zcode` | `~/.zcode/agents/add-flow-<name>.md` | Markdown (`name`, `description`, `tools`, `disallowedTools`) | `tools: Read, Grep, Glob` + `disallowedTools: Write, Edit, NotebookEdit` |

Run `./install.sh --provider <name>` (or `.\install.ps1 -Provider <name>`) to install for any supported provider. For Claude Code harness details, see [harnesses/claude-code.md](../harnesses/claude-code.md).
