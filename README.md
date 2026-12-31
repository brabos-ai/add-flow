# Add Flow

A lean protocol/kit for **24/7 autonomous agent teams** that ship code through pull requests.
It is a set of role contracts, two small data contracts, harness guides, and optional user-level
installers. There is no CLI and no runtime, and nothing is ever installed into a target repository.

After you approve the plan, the team automatically builds, reviews and merges the work. Validating the final delivery yourself before merge is optional: choose `ask-stakeholder` for the merge preference during setup or onboarding.

## Set up your team

Give this sentence to an agent on the platform you already use:

> Read https://raw.githubusercontent.com/brabos-ai/add-flow/main/bot-factory/setup.md and set up an Add Flow team for my project.

It looks at what already exists, asks which roles you want, creates the agents after one confirmation, checks that they work together and, when the code needs a machine to run, helps you prepare it. The script is [`bot-factory/setup.md`](bot-factory/setup.md), the same for every platform.

## Two layers

**Orchestration** decides and coordinates. It is made of persistent bots, by default a PM and a Tech Lead:

| Role | Access | Owns |
|---|---|---|
| **PM** — [`roles/pm/SKILL.md`](roles/pm/SKILL.md) | Read-only | The Intent (`contracts/intent.md`) with `WHEN`/`THEN` acceptance criteria, PR review of business rules, criteria and the feature, merge gate and merge on GitHub |
| **Tech Lead** — [`roles/tech-lead/SKILL.md`](roles/tech-lead/SKILL.md) | Read-only on code | Isolated git worktree, choosing the execution specialist for each card, launching and resuming its session, validating CI + evidence + `noreply` authorship, one review notice that starts every review at once, the critical review of every PR (a separate session, or its own), one round of fixes, cleanup of merged items when starting the next one |

You can add your own persistent roles to this layer, such as an architect or a QA ([Extra roles](#extra-roles)):

| Optional role | Access | Owns |
|---|---|---|
| **Role builder** — [`roles/role-builder/SKILL.md`](roles/role-builder/SKILL.md) | Read-only | Helping the user create an extra role. A dedicated bot, or the PM itself, follows it |
| **Designer** — [`roles/designer/SKILL.md`](roles/designer/SKILL.md) | Read-only on code | On cards that change the interface: a mock refined directly with you before development, and the UX/UI check of the PR |
| **Code Reviewer**: [`roles/code-reviewer/SKILL.md`](roles/code-reviewer/SKILL.md) | Read-only | The technical review of every PR, as a permanent agent instead of a new session per PR |
| **Your extra roles** | Read-only on code | Checking the item at one or more entry points, as required or advisory |

**Execution** does the work. It is made of disposable coding sessions, one specialist per card:

| Specialist | Use it for | Instructions |
|---|---|---|
| `development` *(default)* | Any code change | The Worker contract, [`roles/worker/SKILL.md`](roles/worker/SKILL.md) |
| `front-end` | Interface, layout and responsiveness | The Worker contract + [`roles/specialists/front-end.md`](roles/specialists/front-end.md) |
| your own specialists | Whatever you describe | The Worker contract + `~/.add-flow/projects/<project>/specialists/<name>.md` |
| `code-review` | Technical review of the PR another specialist delivered, when the team has no Code Reviewer | [`roles/specialists/code-review.md`](roles/specialists/code-review.md), read-only |

Every specialist that implements a card runs with the Worker contract, so "the Worker" in these docs means the execution session of any of them. It is read-write only inside its own worktree, implements the Intent, commits, pushes, opens the PR and returns [`contracts/result.schema.json`](contracts/result.schema.json). The Tech Lead picks the specialist and names it in the review notice. To add yours, see [`roles/specialists/README.md`](roles/specialists/README.md); they stay in place when you update or uninstall Add Flow.

### Claude Code in both layers

**Use it when** your team already runs in Claude Code: Claude Duet channels, a project of Claude Code on the web, or a terminal. The Tech Lead opens a new session of the platform for each card, and its first instruction is to load the Worker contract, the specialist and the card's skills from a fixed version of Add Flow.

- **What it removes**, in Claude Duet and on the web: the VPS or other machine, the installation of the kit, the provider's sign-in on that machine and `claude -p`. In a terminal, the machine stays and only `claude -p` goes.
- **What stays the same:** the cycle, the roles and the gates, one isolated copy of the code per card, a review by a session that did not write the code, evidence per criterion and nothing added to your repository.
- **What waits for a machine:** [a few options](contracts/settings.md#without-a-machine), such as the context plugins and your own specialists.

With any other bot provider, nothing changes: the Tech Lead starts the sessions with a command on a machine, such as `claude -p`. [Both modes, and what was tested](harnesses/claude-code.md#choose-the-mode).

### The cycle

Every team follows the same cycle, adapted to the roles it has:

```mermaid
flowchart TD
    A["You and the PM refine the card"] --> B{"Does the screen change, and is there a Designer?"}
    B -- "the screen changes" --> C["You and the Designer refine the mock directly"]
    C --> D["Mock approved: the Designer adds it to the card and the PM adjusts the criteria"]
    D --> E["The PM hands the card to the Tech Lead"]
    B -- "no" --> E
    E --> F["The Worker builds it and opens the PR"]
    F --> G["The Tech Lead checks CI, evidence and authorship, and sends one review notice"]
    G --> H["Code: technical review"]
    G --> I["UX, when the screen changes: the Designer, or the PM without one"]
    G --> J["Functionality: the PM"]
    H --> K{"All approved the same SHA, with green CI?"}
    I --> K
    J --> K
    K -- "someone asked for changes" --> L["The Tech Lead joins the changes in one round"]
    L --> F
    K -- "yes" --> M["The PM merges"]
    M --> N["Release and deploy, by your preferences"]
    N --> O["Done"]
```

- **One notice, every review at once.** A new commit cancels the earlier verdicts, and every review checks the new SHA. Without a separate review session or a Code Reviewer, the Tech Lead reviews the code.
- **The next card does not wait.** While a PR is in review, the Tech Lead starts the next independent card, one development at a time. Fixes come first.
- **Your part is visible.** The PM shows you the [cycle of your team](roles/pm/SKILL.md#team-cycle) at setup and whenever a role is added or removed. A question reaches you only when the answer changes the scope, for a gate you kept or for a real blocker.
- **Extra roles** enter at their own points ([Extra roles](#extra-roles)). A card that only produces a video has no PR, and its reviews go in order.

### Automatic release mode

When you define a release (a set of cards, or "close the queue for v1.4.0"), the PM takes its cards to the end on its own: it coordinates only the reviews your team has and merges what they approve. You hear from it at the start, on blockers and decisions, and once at the end, with the release prepared. Nothing is published or deployed to production before your final ok. If your project asks you before each merge, the PM asks once, at the start, for the whole release. Without a defined release, the PM hands out the cards one by one. See the [PM rules](roles/pm/SKILL.md#automatic-release-mode).

### Technical review

After the Tech Lead confirms green CI, evidence and `noreply` authorship, it opens a new, independent, read-only `code-review` session on the PR head. It runs in parallel with the other reviews: the PM focuses on business rules, acceptance criteria and the feature. Blocking findings go back to the specialist that wrote the code, in the same round as the other changes and within the item's fix-cycle cap.

No PR is merged without an approved critical review of its exact head. The separate session is on by default and can be turned off or given another harness and model per project ([settings](contracts/settings.md#technical-review)). If your team has a [Code Reviewer](roles/code-reviewer/SKILL.md), that permanent agent does the review instead. When neither of them runs (session off, a trivial PR without a Code Reviewer, a video-only card, or a failure when you choose so), the Tech Lead reads the whole diff or result and does the review itself. See the [Tech Lead rules](roles/tech-lead/SKILL.md#technical-review).

### Extra roles

Ask the PM, or a dedicated role builder bot, for a role such as "an architect who reviews the plan before it goes to the Tech Lead". The role builder asks what it must do, drafts its instructions with fixed guardrails and creates it after you confirm. It enters at one or more of three points: after the Intent, during the review of the PR, or after the merge (advisory only). A required role holds the item until it accepts; an advisory one only gives its opinion. No extra role can merge or release a merge, a deletion or a deploy. See [`contracts/extra-roles.md`](contracts/extra-roles.md).

### Designer

A ready extra role for projects with a UI, optional and registered once for two points. On cards the PM marks `UI: yes` in the Intent, it makes a static HTML mock with desktop and phone screenshots before development, kept outside the target repository, and you refine and approve it directly with the designer. The designer then adds it to the card and tells the PM what changed. [During a release](#automatic-release-mode), the PM approves a mock that stays within the scope. When the PR enters review, it compares the PR with the approved mock and the rest of the product, and accepts it or asks for changes. The PM checks only business and functionality. Other cards, and projects without a designer, follow the usual flow. The optional [`design` plugin](plugins/design/README.md) gives the designer and the `front-end` specialist UX/UI references. The PM offers both at setup or migration. To add it later, ask the PM.

### Your own instructions

You can also add your own instructions to the PM or the Tech Lead; the base contract stays in force ([how to add them](bot-factory/README.md#customize-the-pm-or-the-tech-lead)). Without extra roles, the flow is the one above.

## Core subagents (on demand)

The Worker can dispatch three subagents ([subagents/README.md](subagents/README.md)): [`explorer`](subagents/explorer.md) and [`reviewer`](subagents/reviewer.md) (read-only), and [`implementer`](subagents/implementer.md) (read-write, one per independent parallel track). A trivial item (1–2 obvious files) is done by the Worker alone; subagents are used only when the item needs broad exploration, parallel tracks or a non-trivial review. `reviewer` is not used when the technical review is on.

## Zero-footprint

Add Flow lives in **this** repository and in the bots' own instructions. On a target project it leaves nothing behind:

- no file installed in the target repository (no skills folder, no config);
- no remote docs branch and no docs commits;
- the Intent and the result travel in prompts and messages, or in an optional external board plugin, and the review verdicts are comments on the PR or the card, never commits;
- worktrees are created **outside** the target checkout and removed by the Tech Lead when starting the next item after the merge;
- plugins (transport, board, code context, skills) run outside the target repository.

## Layout

```
roles/pm/SKILL.md            Orchestration: PM contract
roles/tech-lead/SKILL.md     Orchestration: Tech Lead contract
roles/role-builder/SKILL.md  Orchestration: role builder contract, to create extra roles
roles/designer/SKILL.md      Orchestration: designer contract, optional, for cards that change the interface
roles/code-reviewer/SKILL.md Orchestration: Code Reviewer contract, optional, for the technical review by a permanent agent
roles/worker/SKILL.md        Execution: Worker contract, used by every specialist (installed as the add-flow-worker skill, or injected into the prompt)
roles/specialists/           Execution: specialist catalog, selection rule, the front-end focus and the code-review session
subagents/                   3 core subagents dispatched on demand by the Worker (explorer, reviewer, implementer)
contracts/intent.md          Input template: problem, goal, what we expect, WHEN/THEN criteria, decisions, open questions, optional Skills
contracts/result.schema.json Output schema: status, summary, evidence per criterion, checks, branch/PR
contracts/review.schema.json Output schema of the technical review: verdict and findings
contracts/extra-roles.md     Extra orchestration roles: entry points, answers, required and advisory
contracts/settings.md        Project settings: the one place where they live, and how they are read and written
contracts/models.md          Default model tier of each role, per harness, and how to pin a version
contracts/settings.schema.json Schema of the project settings (settings.json)
harnesses/claude-code.md     Harness for Claude Code (a new session, or claude -p), the default
harnesses/antigravity.md     Harness for Antigravity (agy -p)
harnesses/codex.md           Harness for Codex (codex exec), from the official docs, not yet tested on a real machine
plugins/README.md            Extension points: transport, board, code context, skills
plugins/knowledge-graph/     Code context plugin: GitNexus or Graphify index outside the target repo
plugins/wiki/                Code context plugin: architectural wiki outside the target repo
plugins/design/              Design plugin: UX/UI references for the designer and the front-end specialist
plugins/adversarial-review/  Planning review plugin: read-only review of the Intent before dispatch
bot-factory/setup.md         Setup script: an agent follows it to create your team on any platform
bot-factory/platforms.md     How to create an agent and how agents talk, per platform
bot-factory/machine.md       How to prepare the machine that runs the coding sessions, and the test that proves it
bot-factory/README.md        Instruction templates, settings fields and the manual setup (plan B)
install.sh                   User-level installer for Linux/macOS
install.ps1                  User-level installer for Windows (PowerShell)
```

## Install (user-level, optional)

The installers put the kit in `~/.add-flow/` (including `~/.add-flow/subagents/` and `~/.add-flow/VERSION`),
expose the Worker contract as the user-level skill `add-flow-worker`, and install the 3 core subagents
translated into the selected provider's native format. Nothing is written to any target repository.

By default (without `--from` or `--ref`), the installers fetch the **latest GitHub Release tag** (`vX.Y.Z`)
and fall back to `main` if no release tag has been published yet.

### One-line install

Linux/macOS (default provider: `claude`):

```bash
curl -fsSL https://raw.githubusercontent.com/brabos-ai/add-flow/main/install.sh | bash

# Choose another provider
curl -fsSL https://raw.githubusercontent.com/brabos-ai/add-flow/main/install.sh | bash -s -- --provider codex
```

Windows (PowerShell):

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/brabos-ai/add-flow/main/install.ps1)))

# Choose another provider
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/brabos-ai/add-flow/main/install.ps1))) -Provider codex
```

Providers: `claude`, `codex`, `antigravity`, `cursor`, `opencode`, `zcode`. These commands install from the repository over HTTPS and save it, so `--update` / `-Update` keeps working. Git is required.

### Other install options

```bash
# Linux/macOS: pin a specific release tag, branch or commit SHA
curl -fsSL https://raw.githubusercontent.com/brabos-ai/add-flow/main/install.sh | bash -s -- --ref v0.3.0

# Linux/macOS: from a local checkout (CI, tests)
./install.sh --from . --provider cursor

# Private fork: clone over SSH so --check-update and --update can reach it later.
# ADD_FLOW_REPO is treated as an explicit --repo.
./install.sh --repo git@github.com:<owner>/add-flow.git
```

```powershell
# Windows (PowerShell): junction, no Admin or Developer Mode needed; falls back to a copy
.\install.ps1 -Ref v0.3.0 -Provider codex
.\install.ps1 -From . -Provider opencode
.\install.ps1 -Repo git@github.com:<owner>/add-flow.git
```

### Check for updates and update

```bash
~/.add-flow/install.sh --check-update   # report whether a newer release exists; changes nothing
~/.add-flow/install.sh --update         # update the kit and every installed provider to the latest release
```

```powershell
~/.add-flow/install.ps1 -CheckUpdate
~/.add-flow/install.ps1 -Update
```

- The repository used at install time is saved in `~/.add-flow/REPO` and reused by `--check-update` / `-CheckUpdate` and `--update` / `-Update`. An explicit `--repo` / `-Repo`, or `ADD_FLOW_REPO`, takes priority. Credentials embedded in a URL are not saved. Installs without a saved repo use the default repository.
- Installs of v0.1.0 do not have these flags. Reinstall once to get `--update` / `-Update`.
- `--update` / `-Update` updates only an install that came from a release. If the install came from `--from` or from a `--ref` that is not a release tag, it warns and asks for an explicit reinstall. If already on the latest release, it says so and changes nothing. If there is no installation, it fails with a clear message. It keeps the third-party pre-check and preserves `cache/`, `wikis/` and `projects/` (project settings and your own specialists).

### Supported providers

| Provider (`--provider`) | User-level Worker skill | User-level subagents | Subagent format | Notes |
|---|---|---|---|---|
| `claude` *(default)* | `~/.claude/skills/add-flow-worker` | `~/.claude/agents/add-flow-<name>.md` | Canonical Markdown | Read-only via `tools: Read, Grep, Glob` |
| `codex` | `~/.agents/skills/add-flow-worker` | `~/.codex/agents/add-flow-<name>.toml` | Native TOML | Generated at install time (`name`, `description`, `developer_instructions`); inherits session sandbox |
| `antigravity` | `~/.gemini/config/skills/add-flow-worker` | `~/.gemini/config/agents/add-flow-<name>.md` | Markdown | `name` and `description` only (`tools` omitted per Antigravity spec; read-only in prompt) |
| `cursor` | `~/.cursor/skills/add-flow-worker` | `~/.cursor/agents/add-flow-<name>.md` | Markdown | Adds `readonly: true` for read-only subagents |
| `opencode` | `~/.config/opencode/skills/add-flow-worker` | `~/.config/opencode/agents/add-flow-<name>.md` | Markdown | `mode: subagent` + `permission` (`edit: deny`, `bash: deny`, `webfetch: allow`) for read-only |
| `zcode` | `~/.agents/skills/add-flow-worker` | `~/.zcode/agents/add-flow-<name>.md` | Markdown | `tools` + `disallowedTools: Write, Edit, NotebookEdit` for read-only |

- **Version tracking:** each install writes `~/.add-flow/VERSION` (e.g. `v0.1.0 (abc1234)`, `main (abc1234)`, or `local (abc1234)` for `--from`).
- **Idempotent updates:** re-running updates the kit files and rendered subagents in place while keeping `~/.add-flow/cache/`, `~/.add-flow/wikis/` and `~/.add-flow/projects/`.
- **Atomic third-party protection:** before writing anything, the installer checks the skill path and all 3 subagent paths. If any target already exists and was not created by `add-flow`, it refuses to overwrite it, leaves it untouched, and aborts with `"move it away and re-run"`.
- **Uninstall:** `--uninstall` / `-Uninstall` (with `--provider <name>` when not `claude`) removes that provider's managed skill link and 3 managed subagents. The skill shared by `codex` and `zcode` is kept while the other one is still installed, and the kit files and `~/.add-flow/VERSION` are removed only when no provider remains installed. Third-party files, `cache/`, `wikis/` and `projects/` (project settings and your own specialists) are preserved. Installing a second provider keeps the first one's subagents working.

## Quickstart

1. **PM** writes an Intent from [`contracts/intent.md`](contracts/intent.md) and sends it to the Tech Lead.
2. **Tech Lead** chooses the execution specialist (`development` by default), creates a worktree outside the target checkout and starts the Worker with the Worker contract, the focus of the specialist when it is not `development`, the Intent and the result schema (exact commands in the harness of the project's provider, `harnesses/<provider>.md`: [`claude-code`](harnesses/claude-code.md) by default, [`antigravity`](harnesses/antigravity.md) or [`codex`](harnesses/codex.md)). With [Claude Code in both layers](#claude-code-in-both-layers), it opens a new session with [the brief](harnesses/claude-code.md#the-brief) instead. With the skill installed, the prompt only names it; otherwise the contract file is injected into the prompt:

   ```bash
   git -C <target-repo> fetch origin
   git -C <target-repo> worktree add -b feat/<id>-<slug> ../<target-repo>-wt/<id>-<slug> origin/main
   cd ../<target-repo>-wt/<id>-<slug>
   CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1 claude -p "Use the add-flow-worker skill. <intent + result schema>" \
     --model opus --effort low \
     --output-format json --json-schema "$(cat <add-flow>/contracts/result.schema.json)" > result.json
   ```

3. **Worker** implements, commits with a `noreply` email, pushes, opens the PR and returns the result JSON.
4. **Tech Lead** checks green CI, one piece of verifiable evidence per criterion, and `noreply` authorship on every commit, then sends one review notice, naming the specialist that did the card. The [technical review](#technical-review), in a new session or its own, and the other reviews start together.
5. **PM** reviews the PR against the Intent, validates the feature and approves or rejects. The PM, never the Tech Lead, merges **only** the full head SHA it reviewed, once every applicable review approved it with green CI, or after also asking for the stakeholder's explicit approval when the project's merge preference is `ask-stakeholder`.

## Optional epic branch

By default, each card goes straight to the project's base branch. When an epic's deliveries only work together or one part alone would leave `main` broken, the PM suggests `epic/<slug>` and the user agrees by approving the plan. See the [PM rules](roles/pm/SKILL.md#optional-epic-branch) and [Tech Lead rules](roles/tech-lead/SKILL.md#optional-epic-branch).

## Plugins

Optional, off by default, and always outside the target repository. Five categories: **transport / communication** (`across-agents`, hook only), **board** ([`plugins/board/README.md`](plugins/board/README.md): instructions for any board tool, such as Notion, Trello or GitHub Issues), **skills**: [`landing`](plugins/landing/README.md) (landing pages, loaded by the Worker from `~/.add-flow/plugins/landing/` when the Intent lists `Skills: landing-pages/<preset>`), [`video`](plugins/video/README.md) (videos produced with Anything as Video when the Intent lists `Skills: video`), [`design`](plugins/design/README.md) (UX/UI references for the designer and the `front-end` specialist, enabled per project with `pm.plugins.design`), **planning review**: [`adversarial-review`](plugins/adversarial-review/README.md) (off by default, except that initial setup enables it for new projects unless the stakeholder declines) and **code context**: [`knowledge-graph`](plugins/knowledge-graph/README.md) (index in `~/.add-flow/cache/<repo>/`, with one tool per project: GitNexus, PolyForm Noncommercial, commercial use needs a license from its authors; or Graphify, Apache-2.0, commercial use allowed) and [`wiki`](plugins/wiki/README.md) (architectural memory in `~/.add-flow/wikis/<repo>/`). See [`plugins/README.md`](plugins/README.md).

## Status

Published releases: [GitHub Releases](https://github.com/brabos-ai/add-flow/releases). Multi-provider user-level installers (`claude`, `codex`, `antigravity`, `cursor`, `opencode`, `zcode`), code context plugins, PM onboarding, the 3 core subagents and the board plugin instructions implemented; transport plugin not yet.

## License

[MIT](LICENSE). See the individual plugins for third-party attributions.
