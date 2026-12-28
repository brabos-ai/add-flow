# Plugins

Agent ADD v0.1 works with **no plugins**. This file reserves the extension points so plugins can be added from v0.2 without changing the role contracts.

## Contract

- A plugin is **optional** and **off by default**. Without it, the team works through direct messages between bots and the Intent/result contracts.
- A plugin **never writes into the target repository** and never creates a remote docs branch there. Its data lives in Agent ADD's own storage or in an external service. Zero-footprint holds with or without plugins.
- A plugin never changes the layer boundaries: PM and Tech Lead stay read-only on code, the Worker stays inside its worktree, and the merge gate stays with the PM.
- A plugin is enabled per project, in the bots' instructions, not by files committed to the target repository.
- Roles refer to a plugin only by its category. Swapping one implementation for another must not require editing `roles/`.

## Categories

| # | Category | Purpose | Planned implementations | Version |
|---|---|---|---|---|
| 1 | **Transport / communication** | How PM, Tech Lead and Worker exchange Intents, results and review verdicts, including across providers | `across-agents` — multi-provider agent-to-agent communication | hook in v0.1, implementation v0.2 |
| 2 | **Board** | Optional tracking of Intents, status and PR links | Notion, GitHub Issues | hook in v0.1, implementation v0.2+ |
| 3 | **Code context** | Optional knowledge about the target codebase, kept outside it | `knowledge-graph` (GitNexus-style), `wiki` (OpenWiki-style) | hook in v0.1, implementation v0.2+ |

### 1. Transport / communication

Default in v0.1: the bots' native messaging. The `across-agents` plugin will carry the same payloads (Intent, result JSON, review verdict) between agents on different providers. Payloads stay the contracts in [`contracts/`](../contracts/).

### 2. Board

Default in v0.1: none; the Intent is passed as a message. A board adapter (Notion or GitHub Issues) may store the Intent, the status and the PR link. The board is a mirror, not a second source of truth for acceptance criteria: the Intent handed to the Tech Lead wins.

### 3. Code context

Default in v0.1: none; roles read the real code directly. Two kinds of context, both kept **outside the target repository**:

- **`knowledge-graph`** (GitNexus-style): indexes the target codebase (symbols, dependencies, call graph) and answers structural questions for the PM, Tech Lead and Worker. It runs and stores its index outside the target repo.
- **`wiki`** (OpenWiki-style): an architectural wiki that records architecture patterns and decisions for the target project, stored in external storage.

Context from these plugins is a hint. Acceptance is still judged against the real code and diff.
