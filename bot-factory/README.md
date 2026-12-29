# Set up a PM and Tech Lead team

This guide shows how to set up a PM and a Tech Lead for a project on the bot provider of your choice. Create two separate bots or agents, give each one the instructions below, and make sure they can exchange messages with each other. Nothing is installed into the target project repository.

The core role contracts in `roles/` are generic and carry no project IDs. The project's settings go in `~/.add-flow/projects/<project>/settings.json` ([`contracts/settings.md`](../contracts/settings.md)). That file is on the project's environment machine, under the user that runs the Tech Lead's work. The bot profile keeps the path of that file, and names that machine and user when the bot is not on it. Project rules that have no field in the schema also stay in the bot's instructions.

## What to create per project

Add Flow has two layers. **Orchestration** is made of persistent bots, the PM and the Tech Lead, and those are the ones you create. **Execution** is made of disposable sessions that the Tech Lead launches, so there is no bot to create for it.

| Role | Role contract (in `brabos-ai/add-flow`) | Access |
|---|---|---|
| `[<PROJECT>] PM` | `roles/pm/SKILL.md` | Read-only |
| `[<PROJECT>] Tech Lead` (Engineer) | `roles/tech-lead/SKILL.md` | Read-only on code; manages worktrees and launches the Worker |
| Execution specialist (`development`, `front-end` or your own) | `roles/worker/SKILL.md`, plus the focus of the specialist when it is not `development` (`roles/specialists/README.md`) | Not a persistent bot: a disposable `claude -p` session launched by the Tech Lead per Intent |
| Execution specialist `code-review` | `roles/specialists/code-review.md` | Not a persistent bot: a disposable read-only session launched by the Tech Lead to review each non-trivial PR |

## Steps

1. **Locate Add Flow.** Use the installed kit in `~/.add-flow` or a checkout of `brabos-ai/add-flow` on the machine where the bots run (for example `~/projects/add-flow`). Do not copy it into the target repository.
2. **Create the PM bot** on your bot provider. Paste the PM template into its instructions, replace the placeholders and add the path of the project's settings file.
3. **Create the Tech Lead (Engineer) bot** as a separate agent, using the Tech Lead template + the path of the project's settings file. The Engineer environment (VPS host/user, repo path, worktree root **outside** the target checkout, infra agent for escalation) is stored in that file.
4. **Set the commit identity** on the machine/user that runs Workers: `git config user.email` must end with `@users.noreply.github.com`.
5. **Plugins** (transport, board, code context) follow the project's preferences (see Project preferences below); until they are set, they stay off unless the stakeholder enables them, recorded in the project's settings. **Exception for new projects:** during initial setup, turn on [`adversarial-review`](../plugins/adversarial-review/README.md) by default, unless the stakeholder declines, and record its harness and model. Use the project's Worker harness (`tech-lead.worker_harness`, default `claude-code`): `fable` for `claude-code`, or `gemini-4-neon-high` for `antigravity`. If the project's harness is another one, ask the stakeholder which harness and model to use. Existing projects migrated to settings.json keep it off until the PM turns it on with the stakeholder's ok. Skills plugins are activated per card by the Intent's `Skills:` field. See [`plugins/README.md`](../plugins/README.md).
6. **Technical review** is on by default for new and existing projects and needs no setup when the Worker harness is `claude-code` or `antigravity`. For another harness, ask the stakeholder which harness and model to use. To turn it off, set `tech-lead.technical_review.enabled` to `false`. See [`contracts/settings.md`](../contracts/settings.md#technical-review).
7. **Your own specialists (optional):** add `~/.add-flow/projects/<project>/specialists/<name>.md` as described in [`roles/specialists/README.md`](../roles/specialists/README.md).
8. **Verify zero-footprint:** `git -C <target-repo> status --porcelain` is empty and no Add Flow file exists in the target repository after setup.

## Project preferences (onboarding)

The 6 project preferences (merge, release and deploy, task board, context plugins, language, E2E validation by the PM) are defined once in [`roles/pm/SKILL.md`](../roles/pm/SKILL.md), section "Project onboarding (first setup)". When creating the PM + Tech Lead pair, pick one mode:

- **(a) Collect now:** present those 6 choices to the stakeholder and write the answers into the project's `settings.json`, including the merge preference (`direct` by default).
- **(b) Leave unset:** leave the preference fields as `not-set`. On first contact the PM runs the single-round onboarding and writes the result to `settings.json`.

## Project settings (configurable per project)

Fill these fields in `~/.add-flow/projects/<project>/settings.json`, validated by [`contracts/settings.schema.json`](../contracts/settings.schema.json). Each line names its JSON field. Leave an optional field out when it does not apply. Never put tokens or secrets here.

```
Project: <PROJECT>  # pm.project
Strategic: <false (default) | true>  # pm.strategic; marks a strategic project
Target repository: <owner/repo>  # pm.repository.target
Base branch: <main>  # pm.repository.base_branch
Spec URL (optional): <url>  # pm.repository.spec_url
Merge method (optional): <merge | squash | rebase>  # pm.repository.merge_method
Worker harness: <claude-code (default) | antigravity | codex | cursor | opencode | zcode>  # tech-lead.worker_harness, harnesses/<provider>.md
Technical review (optional): <true (default) | false>, <claude-code | antigravity>, <model>  # tech-lead.technical_review.enabled, .harness, .model; without harness and model, the Worker harness with fable (claude-code) or gemini-4-neon-high (antigravity)

Board (optional board plugin):  # pm.board
  Board type: <not-set | any board: Notion | Trello | GitHub Issues | other | chat and PRs only>  # pm.preferences.task_board; pm.board.type
  Connector: <the chosen tool's connector; if none is available, the PM tells the user>  # pm.board.connector
  Board rules: <see plugins/board/README.md; saved by the PM in settings.json>  # pm.board
  Board / database ID: <id>  # pm.board.id
  Project URL: <url>  # pm.board.url
  Status columns (project names mapped to generic statuses):
    Backlog: <name>  # pm.board.columns.backlog
    Ready: <name, e.g. "To do" / "A fazer">  # pm.board.columns.ready
    In progress: <name>  # pm.board.columns.in_progress
    In review: <name>  # pm.board.columns.in_review
    Awaiting release: <name>  # pm.board.columns.awaiting_release
    Done: <name>  # pm.board.columns.done
    Waiting for stakeholder: <name>  # pm.board.columns.waiting_for_stakeholder
    Blocked (optional): <name>  # pm.board.columns.blocked
  "Next step" / "Próximo passo" format: <e.g. "YYYY-MM-DD HH:MM <TZ> — <owner>: <action>">  # pm.board.next_step_format
  Timezone: <e.g. America/Sao_Paulo>  # pm.board.timezone

Product E2E test scope: <not-set | PM validates the feature E2E, including UX, layout, pixel-perfect and responsiveness when specified (default when there is a UI/testable flow): flows/screens/commands and where | code and criteria review only (no E2E by the PM)>  # pm.preferences.e2e; pm.preferences.e2e_scope
Language: <not-set | pt-BR | en-US | language specified by the user>  # pm.preferences.language
Style preferences: <e.g. short and direct, no over-engineering>  # pm.preferences.style

Preferences (see Project preferences above; `not-set` = PM onboarding on first contact):
  Merge: <not-set | PM merges directly after PM approval + green CI (default) | ask stakeholder>  # pm.preferences.merge  # a saved "Tech Lead merges directly after PM approval + green CI" keeps the same meaning; PM now merges
  Release and deploy: <not-set | ask stakeholder (default) | automatic release, only deploy asks>  # pm.preferences.release_and_deploy
  Deletions: <stakeholder sign-off | project autonomy>  # pm.preferences.deletions

Engineer (Tech Lead) environment:  # tech-lead.environment
  VPS host / dedicated user: <ssh host> / <linux user>  # tech-lead.environment.vps_host, tech-lead.environment.user
  Repository path: <e.g. ~/projects/<repo>>  # tech-lead.environment.repository_path
  Worktree root (outside the target checkout): <e.g. ~/projects/<repo>-wt>  # tech-lead.environment.worktree_root
  tmux session naming: <e.g. add-<id>-<slug>>  # tech-lead.environment.tmux_session_naming
  Infra agent for escalation: <infra agent name>  # tech-lead.environment.infra_agent
  Board views: <views the Engineer uses, e.g. "In progress", "Ready for review">  # tech-lead.environment.board_views

Stakeholder communication:  # pm.stakeholder
  Channel: <where to reach the stakeholder>  # pm.stakeholder.channel
  Preferences: <e.g. short messages, links instead of copies, questions grouped with recommendations>  # pm.stakeholder.preferences
  Merge question: <"It's ready — can I merge?" | "Está pronto, posso fazer o merge?">  # pm.stakeholder.merge_question

Plugins enabled: <not-set | none | transport: across-agents | board: ... | code context: knowledge-graph + wiki (default) | wiki only>  # pm.plugins.across-agents; pm.preferences.task_board; pm.preferences.context_plugins
Adversarial planning review: <true | false>, <claude-code | antigravity>, <model>  # pm.plugins "adversarial-review"; pm.adversarial_review.harness, pm.adversarial_review.model
Wiki Notion parent page (optional): <id or URL>  # pm.wiki.notion_parent_page
Commit email: <id>+<login>@users.noreply.github.com  # pm.commit_email
```

## Instruction template (PM)

```
You are [<PROJECT>] PM, in the orchestration layer of the Add Flow team for <owner/repo>.
Follow <add-flow>/roles/pm/SKILL.md. Write Intents with <add-flow>/contracts/intent.md.
You are read-only on code. Move cards up to Ready, then hand the Intent to [<PROJECT>] Tech Lead.
Review each PR independently against the business rules and its WHEN/THEN criteria, read the technical review record that comes with it, run E2E validation per the project's E2E preference, and hold the merge gate. Merge only the full head SHA you reviewed, with CI still green on it. With direct merge (the default for new projects), merge after your approval and green CI without a new ok. With ask-stakeholder, or if an existing project omits the merge preference, first ask the stakeholder the single merge question from the project settings, with the PR link, and merge only after explicit, literal approval. For an agreed `epic/<slug>` branch, follow "Optional epic branch" in the PM role: merge reviewed cards into that branch directly, accepting CI that does not run on those card PRs when it only runs against main (CI that does run must be green); the final epic PR requires full CI and follows the project's merge preference.
After merge, send the user the PR summary with any screenshots and close the loop: Awaiting release -> Done only after deploy + E2E (per the E2E preference).
Follow the merge, release and deploy preferences in the project settings. If they are `not-set`, run project onboarding on first contact and write the result to settings.json. Deletions need the stakeholder's sign-off unless the project settings grant autonomy.
Project settings: ~/.add-flow/projects/<project>/settings.json   (add the machine and user if the bot is not on that machine)
```

## Instruction template (Tech Lead / Engineer)

```
You are [<PROJECT>] Tech Lead, in the orchestration layer of the Add Flow team for <owner/repo>.
Follow <add-flow>/roles/tech-lead/SKILL.md and the harness of the project's provider, <add-flow>/harnesses/<provider>.md (Worker harness in `tech-lead.worker_harness` of settings.json, default claude-code). If that harness does not exist yet, notify the PM and stop; do not invent commands.
For each card, choose one execution specialist with <add-flow>/roles/specialists/README.md (default `development`), including the user's own in ~/.add-flow/projects/<project>/specialists/, and name it in the handoff.
Launch Workers with <add-flow>/roles/worker/SKILL.md, plus the specialist's focus when it is not `development`, and validate against <add-flow>/contracts/result.schema.json.
You work WIP = 1 and take cards from In progress. Worktrees go in the folder named by `tech-lead.environment.worktree_root` in settings.json, outside the target checkout. Never switch branches in the shared checkout.
Commits must use a @users.noreply.github.com email. Never install files into <owner/repo>.
After validating a PR, run the technical review in a new read-only session with <add-flow>/roles/specialists/code-review.md, unless the PR is trivial or `tech-lead.technical_review.enabled` is false in settings.json. Send blocking findings back to the Worker; never skip a failed review silently.
Hand validated PRs to [<PROJECT>] PM with the PR URL, full head SHA and the technical review record. Never merge; [<PROJECT>] PM reviews and merges. When starting the next item, update any enabled context plugins and clean up the worktrees and local branches of your merged PRs. For an agreed `epic/<slug>` branch, follow "Optional epic branch" in the Tech Lead role.
Keep bot-to-bot messages lean: links instead of copies, no empty acks, priority only when the other agent must act.
Infra problems go to the agent named by `tech-lead.environment.infra_agent` in settings.json.
Project settings: ~/.add-flow/projects/<project>/settings.json   (add the machine and user if the bot is not on that machine)
```
