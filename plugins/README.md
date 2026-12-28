# Plugins

Agent ADD works with **no plugins**. This file defines the extension points and lists the plugins. v0.2 implements the **code context** plugins; transport and board stay reserved.

## Contract

- A plugin is **optional** and **off by default**. Without it, the team works through direct messages between bots and the Intent/result contracts.
- A plugin **never writes into the target repository** and never creates a remote docs branch there. Its data lives in Agent ADD's own storage or in an external service. Zero-footprint holds with or without plugins.
- A plugin never changes the layer boundaries: PM and Tech Lead stay read-only on code, the Worker stays inside its worktree, and the merge gate stays with the PM.
- A plugin is enabled per project, in the bots' instructions, not by files committed to the target repository.
- Roles refer to a plugin only by its category. Swapping one implementation for another must not require editing `roles/`.

## Categories

| # | Category | Purpose | Planned implementations | Version |
|---|---|---|---|---|
| 1 | **Transport / communication** | How PM, Tech Lead and Worker exchange Intents, results and review verdicts, including across providers | `across-agents` — multi-provider agent-to-agent communication | hook only, not implemented yet |
| 2 | **Board** | Optional tracking of Intents, status and PR links | Notion, GitHub Issues | hook only, not implemented yet |
| 3 | **Code context** | Optional knowledge about the target codebase, kept outside it | [`knowledge-graph`](knowledge-graph/README.md) (GitNexus), [`wiki`](wiki/README.md) (OpenWiki-style) | implemented in v0.2 |

### 1. Transport / communication

Default in v0.1: the bots' native messaging. The `across-agents` plugin will carry the same payloads (Intent, result JSON, review verdict) between agents on different providers. Payloads stay the contracts in [`contracts/`](../contracts/).

### 2. Board

Default in v0.1: none; the Intent is passed as a message. A board adapter (Notion or GitHub Issues) may store the Intent, the status and the PR link. The board is a mirror, not a second source of truth for acceptance criteria: the Intent handed to the Tech Lead wins.

### 3. Code context

Default: none; roles read the real code directly. Two plugins, both implemented in v0.2 and both kept **outside the target repository**:

- **[`knowledge-graph`](knowledge-graph/README.md)** (engine: GitNexus): indexes the target codebase (symbols, dependencies, call graph) into `~/.agent-add/cache/<repo>/` and answers dependency and impact questions for the Tech Lead and the Worker. Falls back cleanly when GitNexus is not installed.
- **[`wiki`](wiki/README.md)** (OpenWiki-style): architectural memory in `~/.agent-add/wikis/<repo>/` with four fixed files (`architecture.md`, `modules.md`, `conventions.md`, `decisions.md`). Generated at onboarding and updated after merge only when a PR changed architecture, modules or conventions. The optional result field `wiki_update_needed` signals that update.

Context from these plugins is a hint. Acceptance is still judged against the real code and diff.
