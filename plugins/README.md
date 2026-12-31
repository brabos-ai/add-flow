# Plugins

Add Flow works with **no plugins**. This file defines the extension points and lists the plugins. The **code context** and **skills** plugins are implemented and the **board** plugin is a set of tool-agnostic instructions; transport stays reserved.

## Contract

- A plugin is **optional** and **off by default**, with one exception: initial setup turns on [`adversarial-review`](adversarial-review/README.md) for new projects unless the stakeholder declines. Without any plugins, the team works through direct messages between bots and the Intent/result contracts.
- A plugin **never writes into the target repository** and never creates a remote docs branch there. Its data lives in Add Flow's own storage or in an external service. Zero-footprint holds with or without plugins.
- A plugin never changes the boundaries of the two layers: orchestration (PM, Tech Lead and any extra role) stays read-only on code, execution (the Worker session of any specialist) stays inside its worktree, and the merge gate stays with the PM.
- A plugin is enabled per project, in the project's settings, not by files committed to the target repository. The board plugin is enabled by `pm.preferences.task_board` (`board`) and the context plugins by `pm.preferences.context_plugins`; `pm.plugins` is a map of booleans for the plugins those preferences do not cover, for example `{"across-agents": false, "design": true}`.
- Roles refer to a plugin only by its category. Swapping one implementation for another must not require editing `roles/`.

## Categories

| # | Category | Purpose | Planned implementations | Status |
|---|---|---|---|---|
| 1 | **Transport / communication** | How PM, Tech Lead and Worker exchange Intents, results and review verdicts, including across providers | `across-agents` — multi-provider agent-to-agent communication | hook only, not implemented yet |
| 2 | **Board** | Optional tracking of Intents, status and PR links | Any board: Notion, Trello, GitHub Issues or another ([`board`](board/README.md)) | instructions |
| 3 | **Code context** | Optional knowledge about the target codebase, kept outside it | [`knowledge-graph`](knowledge-graph/README.md) (GitNexus or Graphify), [`wiki`](wiki/README.md) (OpenWiki-style) | implemented |
| 4 | **Skills** | Optional skills the Worker loads from the Add Flow installation when the Intent lists them in `Skills:` | [`landing`](landing/README.md) (landing pages), [`video`](video/README.md) (videos); [`design`](design/README.md) (UX/UI, enabled per project instead) | implemented |
| 5 | **Planning review** | Optional second look at the Intent before dispatch to the Tech Lead | [`adversarial-review`](adversarial-review/README.md) | instructions |

### 1. Transport / communication

Default: the bots' native messaging. The `across-agents` plugin will carry the same payloads (Intent, result JSON, review verdict) between agents on different providers. Payloads stay the contracts in [`contracts/`](../contracts/).

When the agents also share a hub between platforms, it gets only the milestones, each as a short message with the link: card handoff, PR opened, verdict, merge and release. The content stays on the card or the PR ([messages between bots](../roles/tech-lead/SKILL.md#lean-bot-to-bot-communication)).

### 2. Board

Default: none; the Intent is passed as a message. When a board is used, the **card body is the Intent** ([`contracts/intent.md`](../contracts/intent.md)), and fields hold only metadata (status, priority, owner, release, next step, PR link). See [`board/README.md`](board/README.md).

### 3. Code context

Default: none; roles read the real code directly. Two plugins, both implemented and both kept **outside the target repository**:

- **[`knowledge-graph`](knowledge-graph/README.md)** (engine: GitNexus or Graphify, one per project): indexes the target codebase (symbols, dependencies, call graph) into `~/.add-flow/cache/<repo>/` and answers dependency and impact questions for the Tech Lead and the Worker. GitNexus is PolyForm Noncommercial (commercial use needs a license from its authors); Graphify is Apache-2.0 (commercial use allowed). Falls back cleanly when the chosen tool is not installed.
- **[`wiki`](wiki/README.md)** (OpenWiki-style): architectural memory in `~/.add-flow/wikis/<repo>/` with four fixed files (`architecture.md`, `modules.md`, `conventions.md`, `decisions.md`). Generated at onboarding and updated after merge only when a PR changed architecture, modules or conventions. The optional result field `wiki_update_needed` signals that update.

Context from these plugins is a hint. Acceptance is still judged against the real code and diff.

### 4. Skills

Default: none. A skills plugin ships skill folders under `plugins/<name>/skills/<skill>/`, copied by the installers to `~/.add-flow/plugins/<name>/skills/<skill>/`. The Worker resolves a `Skills:` entry `<skill>` or `<skill>/<option>` to that `SKILL.md`, so nothing is installed in the target repository. The skill is applied by the execution specialist the Tech Lead chose for the card ([`roles/specialists/README.md`](../roles/specialists/README.md)). See [`landing`](landing/README.md) and [`video`](video/README.md). Skills from different plugins can be combined on the same card.

[`design`](design/README.md) is the exception to the `Skills:` field: it is a project setting, `pm.plugins.design`, and is read from `~/.add-flow/plugins/design/` by the optional [designer](../roles/designer/SKILL.md) and by the `front-end` specialist. The PM offers both at setup or migration when the project has a UI. When it is off, the designer works from its role contract alone.

### 5. Planning review

Enabled by `pm.plugins` `"adversarial-review"`. The PM runs one read-only review of the Intent through the harness configured in `pm.adversarial_review`. See [`adversarial-review`](adversarial-review/README.md).
