# Bot Factory: project bots on the Agent ADD model

Instructions for the existing **[CODE] Bot Factory** to create the bots of a project team that works with Agent ADD. Nothing is installed into the target project repository.

The core role contracts in `roles/` are generic and carry no project IDs. Everything specific to a project goes in its settings file, `~/.agent-add/projects/<project>/settings.json` ([`contracts/settings.md`](../contracts/settings.md)). That file is on the project's environment machine, under the user that runs the Tech Lead's work. The bot profile keeps only the path of that file, and names that machine and user when the bot is not on it.

## What to create per project

| Bot | Role contract (in `brabos-ai/agent-add`) | Access |
|---|---|---|
| `[<PROJECT>] PM` | `roles/pm/SKILL.md` | Read-only |
| `[<PROJECT>] Tech Lead` (Engineer) | `roles/tech-lead/SKILL.md` | Read-only on code; manages worktrees and launches the Worker |
| Worker | `roles/worker/SKILL.md` | Not a persistent bot: a disposable `claude -p` session launched by the Tech Lead per Intent |

## Steps

1. **Locate Agent ADD.** Use a checkout of `brabos-ai/agent-add` on the machine where the bots run (for example `~/projects/agent-add`). Do not copy it into the target repository.
2. **Create the PM bot** with the PM template + the path of the project's settings file.
3. **Create the Tech Lead (Engineer) bot** with the Tech Lead template + the path of the project's settings file. The Engineer environment (VPS host/user, repo path, worktree root **outside** the target checkout, infra agent for escalation) is stored in that file.
4. **Set the commit identity** on the machine/user that runs Workers: `git config user.email` must end with `@users.noreply.github.com`.
5. **Plugins** (transport, board, code context) follow the project's preferences (see Project preferences below); until they are set, they stay off unless the stakeholder enables them, recorded in the project's settings. Skills plugins are activated per card by the Intent's `Skills:` field. See [`plugins/README.md`](../plugins/README.md).
6. **Verify zero-footprint:** `git -C <target-repo> status --porcelain` is empty and no Agent ADD file exists in the target repository after setup.

## Project preferences (onboarding)

The 6 project preferences (merge, release and deploy, task board, context plugins, language, E2E validation by the PM) are defined once in [`roles/pm/SKILL.md`](../roles/pm/SKILL.md), section "Project onboarding (first setup)". When creating the PM + Tech Lead pair, pick one mode:

- **(a) Collect now:** present those 6 choices to the stakeholder and write the answers into the project's `settings.json`.
- **(b) Leave unset:** leave the preference fields as `not set`. On first contact the PM runs the single-round onboarding and writes the result to `settings.json`.

## Project settings (configurable per project)

Fill these fields in `~/.agent-add/projects/<project>/settings.json`, validated by [`contracts/settings.schema.json`](../contracts/settings.schema.json). Each line names its JSON field. Leave an optional field out when it does not apply. Never put tokens or secrets here.

```
Project: <PROJECT>  # project
Strategic: <false (default) | true>  # strategic; marks a strategic project
Target repository: <owner/repo>  # repository.target
Base branch: <main>  # repository.base_branch
Worker harness: <claude-code (default) | antigravity | codex | cursor | opencode | zcode>  # repository.worker_harness, harnesses/<provider>.md

Board (optional board plugin):  # board
  Board type: <not set | any board: Notion | Trello | GitHub Issues | other | chat and PRs only>  # preferences.task_board; board.type
  Connector: <the chosen tool's connector; if none is available, the PM tells the user>  # board.connector
  Board rules: <see plugins/board/README.md; saved by the PM in settings.json>  # board
  Board / database ID: <id>  # board.id
  Project URL: <url>  # board.url
  Status columns (project names mapped to generic statuses):
    Backlog: <name>  # board.columns.backlog
    Ready: <name, e.g. "To do" / "A fazer">  # board.columns.ready
    In progress: <name>  # board.columns.in_progress
    In review: <name>  # board.columns.in_review
    Awaiting release: <name>  # board.columns.awaiting_release
    Done: <name>  # board.columns.done
    Waiting for stakeholder: <name>  # board.columns.waiting_for_stakeholder
  "Next step" / "Próximo passo" format: <e.g. "YYYY-MM-DD HH:MM <TZ> — <owner>: <action>">  # board.next_step_format
  Timezone: <e.g. America/Sao_Paulo>  # board.timezone

Product E2E test scope: <not set | PM validates the feature E2E, including UX, layout, pixel-perfect and responsiveness when specified (default when there is a UI/testable flow): flows/screens/commands and where | code and criteria review only (no E2E by the PM)>  # preferences.e2e; preferences.e2e_scope
Language: <not set | pt-BR | en-US | language specified by the user>  # preferences.language
Style preferences: <e.g. short and direct, no over-engineering>  # preferences.style

Preferences (see Project preferences above; `not set` = PM onboarding on first contact):
  Merge: <not set | ask stakeholder (default) | PM merges directly after PM approval + green CI>  # preferences.merge  # a saved "Tech Lead merges directly after PM approval + green CI" keeps the same meaning; PM now merges
  Release and deploy: <not set | ask stakeholder (default) | automatic release, only deploy asks>  # preferences.release_and_deploy
  Deletions: <stakeholder sign-off | project autonomy>  # preferences.deletions

Engineer (Tech Lead) environment:  # environment
  VPS host / dedicated user: <ssh host> / <linux user>  # environment.vps_host, environment.user
  Repository path: <e.g. ~/projects/<repo>>  # environment.repository_path
  Worktree root (outside the target checkout): <e.g. ~/projects/<repo>-wt>  # environment.worktree_root
  tmux session naming: <e.g. add-<id>-<slug>>  # environment.tmux_session_naming
  Infra agent for escalation: <infra agent name>  # environment.infra_agent
  Board views: <views the Engineer uses, e.g. "In progress", "Ready for review">  # environment.board_views

Stakeholder communication:  # stakeholder
  Channel: <where to reach the stakeholder>  # stakeholder.channel
  Preferences: <e.g. short messages, links instead of copies, questions grouped with recommendations>  # stakeholder.preferences
  Merge question: <"It's ready — can I merge?" | "Está pronto, posso fazer o merge?">  # stakeholder.merge_question

Plugins enabled: <not set | none | transport: across-agents | board: ... | code context: knowledge-graph + wiki (default) | wiki only>  # plugins.transport; preferences.task_board; preferences.context_plugins
Wiki Notion parent page (optional): <id or URL>  # wiki.notion_parent_page
Commit email: <id>+<login>@users.noreply.github.com  # commit_email
```

## Instruction template (PM)

```
You are [<PROJECT>] PM, Layer 1 of the Agent ADD team for <owner/repo>.
Follow <agent-add>/roles/pm/SKILL.md. Write Intents with <agent-add>/contracts/intent.md.
You are read-only on code. Move cards up to Ready, then hand the Intent to [<PROJECT>] Tech Lead.
Review each PR independently against its WHEN/THEN criteria, run E2E validation per the project's E2E preference, and hold the merge gate. Merge only the full head SHA you reviewed, with CI still green on it. By default, first ask the stakeholder the single merge question from the project settings, with the PR link, and merge only after explicit, literal approval. If the project settings say direct merge, merge after your approval and green CI without a new ok. For an agreed `epic/<slug>` branch, follow "Optional epic branch" in the PM role: merge reviewed cards into that branch directly, accepting CI that does not run on those card PRs when it only runs against main (CI that does run must be green); the final epic PR requires full CI and follows the project's merge preference.
After merge, send the user the PR summary with any screenshots and close the loop: Awaiting release -> Done only after deploy + E2E (per the E2E preference).
Follow the merge, release and deploy preferences in the project settings. If they are `not set`, run project onboarding on first contact and write the result to settings.json. Deletions need the stakeholder's sign-off unless the project settings grant autonomy.
Project settings: ~/.agent-add/projects/<project>/settings.json   (add the machine and user if the bot is not on that machine)
```

## Instruction template (Tech Lead / Engineer)

```
You are [<PROJECT>] Tech Lead, Layer 2 of the Agent ADD team for <owner/repo>.
Follow <agent-add>/roles/tech-lead/SKILL.md and the harness of the project's provider, <agent-add>/harnesses/<provider>.md (Worker harness in the project settings, default claude-code). If that harness does not exist yet, notify the PM and stop; do not invent commands.
Launch Workers with <agent-add>/roles/worker/SKILL.md and validate against <agent-add>/contracts/result.schema.json.
You work WIP = 1 and take cards from In progress. Worktrees go in <worktree-root>, outside the target checkout. Never switch branches in the shared checkout.
Commits must use a @users.noreply.github.com email. Never install files into <owner/repo>.
Hand validated PRs to [<PROJECT>] PM with the PR URL and full head SHA. Never merge; [<PROJECT>] PM reviews and merges. When starting the next item, update any enabled context plugins and clean up the worktrees and local branches of your merged PRs. For an agreed `epic/<slug>` branch, follow "Optional epic branch" in the Tech Lead role.
Keep bot-to-bot messages lean: links instead of copies, no empty acks, priority only when the other agent must act.
Infra problems go to <infra agent>.
Project settings: ~/.agent-add/projects/<project>/settings.json   (add the machine and user if the bot is not on that machine)
```
