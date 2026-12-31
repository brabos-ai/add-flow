# Project settings

Each project's settings are one JSON document, `settings.json`, kept in **one** place that the PM and the Tech Lead both read. Wherever a role, a harness or a plugin says `settings.json` or "the settings file", it means this document, in the place below.

## Where the settings live

| The project has | Place |
|---|---|
| A **fixed machine** that runs the Tech Lead's work | The file `~/.add-flow/projects/<project>/settings.json` on that machine, under the user that runs that work. It is the only place that counts: the project's page on the board has at most a link or a note, never the values |
| **No fixed machine**, and a board | The project's page on the board (or the card or issue kept for this), with one JSON code block that holds the whole document |
| **No fixed machine and no board**, or a board that is public or has no page for it | The place the user chooses when asked. The PM and the Tech Lead must be able to read and write it, and it is never in the target repository |

- The document is the same everywhere: same fields and values, validated against the same schema, same [owner of each section](#write), and no secrets. Only people the user trusts with these choices may edit the page.
- **WHEN** both the file and the page have values, **THEN** the file wins. Tell the user, and never merge the two in silence.
- **WHEN** a project without a machine gains one, **THEN** the PM, with the user's ok, moves the document to the file, checks it there and replaces the block on the page with a note that says where it is now. It then tells the Tech Lead.
- Projects that already have the file change nothing.

`<project>` is `<owner>-<repo>` in lowercase, for example `acme-shop` for `acme/shop`. [`settings.schema.json`](settings.schema.json) defines the format. `pm.schema_version` is `1`. Unknown fields are rejected. Never store tokens or secrets in it.

The user's own execution specialists live on the machine, in `~/.add-flow/projects/<project>/specialists/<name>.md` ([`roles/specialists/README.md`](../roles/specialists/README.md)). They are not part of `settings.json`.

### Without a machine

What runs or keeps files on the machine waits until there is one; the PM offers it then:

- the user's own specialists: only the built-in ones are available;
- the context plugins: save `none`;
- the adversarial planning review: keep it off;
- the separate technical review session, **WHEN** the review harness cannot open a new session without a machine: the Code Reviewer does the review or, with `tech-lead.technical_review.enabled` set to `false`, the Tech Lead. `claude-code` can, for a Tech Lead that runs in it ([In a new session](../roles/specialists/code-review.md#in-a-new-session)), so there the session stays on;
- cards with the `video` skill, which uses `aav` installed on the machine;
- mocks and screenshots: in the place the user chooses, as in the [design folder](../roles/designer/SKILL.md#design-folder);
- the update check: the agents read the current version of the kit.

This is the only description of how settings are read and written, so the storage can later move to a central service without changing the roles.

## Validation

- **Validate before every write** with any JSON Schema draft 2020-12 validator against the kit's `contracts/settings.schema.json` (`~/.add-flow/contracts/settings.schema.json` when it is installed). If no validator is available, check the document directly against the schema's required fields, enums and allowed keys.

## Read

At the start of each job, the PM and the Tech Lead read `settings.json` for the project and check the fields they use. On read, a full schema validation is not required. The bot profile keeps the place: the path of the file, with the machine and user when the bot is not on that machine, or the link of the page.

If the document is invalid, do not use it: report the error to the PM instead of guessing values.

## Write

- **Ownership:** the document has two sections. The PM writes `pm`; the Tech Lead writes `tech-lead`. On creation and migration, the PM may fill `tech-lead` once. At the [setup](../bot-factory/setup.md), the coordinator writes the whole document once, after the user confirms it.
- **Write atomically:** re-read the file just before writing, change only your own section and preserve the other section. Write the whole file to a temporary file in the same directory, then rename it over `settings.json`. On a page, read the block again just before writing, replace the whole block, then read it back and check it.
- **Migration:** if an existing project still has its preferences in the bot profile and has no `settings.json`, the PM writes the file once from that profile, without repeating onboarding. If the old profile has no merge preference, write `pm.preferences.merge` as `ask-stakeholder`, preserving the previous behavior. A saved **Tech Lead merges directly** becomes `pm.preferences.merge: "direct"`. After writing the file, the PM replaces the profile block covered by the schema in its own instructions with the path and tells the Tech Lead once to do the same. Project rules that have no field in the schema stay in each bot's instructions. Set `"adversarial-review"` in `pm.plugins` to `false` during migration; the PM turns it on later only with the stakeholder's ok. Right after migrating, the PM sends one message with the single [plugin proposal](../roles/pm/SKILL.md#project-onboarding-first-setup) and the two language questions, and writes only what the stakeholder accepts. Until the file exists, the Tech Lead keeps using its old profile.
- **Onboarding** runs if the preference fields are missing or `not-set` and there is no old profile to migrate. It fills the preference fields and keeps the other fields already in the file, which initial setup may have created. A missing `repo_language` alone does not start it. If the file does not exist, it creates it with the required project and repository fields.
- **Changing a preference** changes only that field, then validates the whole file against the schema.

Preferences are no longer copied between bot profiles.

## Onboarding answers

| Onboarding answer | Field | Value |
|---|---|---|
| PM merges directly (default) | `pm.preferences.merge` | `direct` |
| Always ask the user for confirmation before merging | `pm.preferences.merge` | `ask-stakeholder` |
| Always ask the user for confirmation (release and deploy) | `pm.preferences.release_and_deploy` | `ask-stakeholder` |
| Automatic release, only deploy asks for confirmation | `pm.preferences.release_and_deploy` | `automatic-release` |
| A board, any tool | `pm.preferences.task_board` | `board` |
| Chat and PRs only | `pm.preferences.task_board` | `chat-and-prs` |
| `knowledge-graph` with GitNexus + `wiki` | `pm.preferences.context_plugins` | `knowledge-graph-and-wiki` |
| `knowledge-graph` with Graphify + `wiki` | `pm.preferences.context_plugins` | `graphify-and-wiki` |
| `wiki` only | `pm.preferences.context_plugins` | `wiki-only` |
| None (context plugins) | `pm.preferences.context_plugins` | `none` |
| PM validates the feature E2E | `pm.preferences.e2e` | `pm-validates` |
| Code and criteria review only | `pm.preferences.e2e` | `review-only` |
| Conversation and cards: `pt-BR`, `en-US` or any language the user specifies | `pm.preferences.language` | that language tag |
| Repository: `en`, `pt-BR` or any language the user specifies | `pm.preferences.repo_language` | that language tag |

A preference left for later is `not-set`.

A project uses one graph tool at a time: `knowledge-graph-and-wiki` always means GitNexus, `graphify-and-wiki` means Graphify. The recommendation follows the [plugin proposal](../roles/pm/SKILL.md#project-onboarding-first-setup). Values already saved stay valid and do not change.

For new projects, initial setup and onboarding write `pm.preferences.merge` explicitly; the default is `direct`. Choose `ask-stakeholder` to validate the final delivery before merge. Already saved preferences do not change. An existing project that omits this field keeps the previous behavior, `ask-stakeholder`: the PM asks the stakeholder.

## Fields

The schema covers the former project profile: repository data, the onboarding preferences, deletions, enabled plugins, board, Tech Lead environment, stakeholder communication and commit email. `pm.strategic` is a boolean, default `false`, and marks a strategic project. When `adversarial-review` is enabled, every card of a strategic project goes through the planning reviewer ([`plugins/adversarial-review/README.md`](../plugins/adversarial-review/README.md)).

The board plugin is enabled by `pm.preferences.task_board` (`board`) and the context plugins by `pm.preferences.context_plugins`. `pm.plugins` holds only what those preferences do not cover, as a map of booleans, for example `{"across-agents": false, "adversarial-review": true}`. When `adversarial-review` is enabled, `pm.adversarial_review` sets its `harness` (`claude-code` or `antigravity`) and, only when the user chose one, its `model` and `effort` ([Models by role](#models-by-role)). If `pm.adversarial_review` is missing, the PM treats this as a failed review and tells the stakeholder. `design` (boolean, off when missing) lets the [designer](../roles/designer/SKILL.md) and the `front-end` specialist read the [design plugin](../plugins/design/README.md).

### Languages

`pm.preferences.language` is the language of the conversation with the user and of the cards. `pm.preferences.repo_language` is the language of what is written in the repository: code, identifiers, comments, tests, migrations, docs, README, AGENTS.md, role prompts kept there, commit messages and PR titles and descriptions. The Tech Lead passes it to every Worker, specialist and technical review.

- **WHEN** `repo_language` is missing or `not-set`, **THEN** nothing is passed and the work is done as before this field existed. No migration is needed.
- **WHEN** a file has text in another language, **THEN** only the text a card touches moves to `repo_language`. There is no mass translation.
- The languages of the product's interface are not covered: they follow each card's Intent.

### Models by role

Each role has a default model tier: top for the adversarial planning review, strong for the technical review, cost-effective for the specialists that implement cards. [`models.md`](models.md) has the default model of each tier per harness, how to pin a version, and the notice for models saved with a version. A project that saves no model uses those defaults. These optional fields are written only when the user asks for another model:

| Field | Role |
|---|---|
| `pm.adversarial_review.model`, `.effort` | Adversarial planning review |
| `tech-lead.technical_review.model`, `.effort` | Technical review |
| `tech-lead.models.<specialist>.model`, `.effort` | `development`, `front-end` or a specialist of the user, by name |

`effort` needs a `model` next to it, and does not apply to `antigravity`, where it is part of the model name. No migration is needed: existing files stay valid, and a `model` already saved keeps being used as it is.

### Extra roles

`pm.extra_roles` lists the extra orchestration roles of the project ([`extra-roles.md`](extra-roles.md)). The PM writes it, after the user confirms each role. If the [role builder](../roles/role-builder/SKILL.md) was followed by another agent, that agent sends the registration to the PM. The Tech Lead only reads it. The list is optional; missing or empty means no extra roles. Every item has these four fields:

| Field | Meaning |
|---|---|
| `name` | Name of the role in the user's bot provider. Use each name once |
| `contact` | How the PM or the Tech Lead reaches it there: a bot name, handle, channel or agent ID |
| `entry_point` | `after-intent`, `before-pm-review` or `after-merge`, or a non-empty list of distinct points when the role enters at more than one |
| `mode` | `required` (the item waits for its acceptance) or `advisory`. `after-merge`, alone or in a list, accepts only `advisory` |

```json
[
  {
    "name": "[ACME] Architect",
    "contact": "@acme-architect in the team chat",
    "entry_point": "after-intent",
    "mode": "required"
  },
  {
    "name": "[ACME] Designer",
    "contact": "@acme-designer in the team chat",
    "entry_point": ["after-intent", "before-pm-review"],
    "mode": "required"
  }
]
```

The second one is the ready [designer](extra-roles.md#designer), registered once for its two points and called only on cards marked `UI: yes`. The other ready role is the [Code Reviewer](extra-roles.md#code-reviewer).

`name` and `contact` are single lines. The role's instructions stay in the bot provider, never here. Never use a webhook URL, a token or an invite link as the contact. No migration is needed: a file without `extra_roles`, or with a single entry point per role, stays valid, and the file is kept when Add Flow is updated.

### Technical review

`tech-lead.technical_review` configures the separate session that reviews each non-trivial PR ([Technical review](../roles/tech-lead/SKILL.md#technical-review)). The Tech Lead writes it. It is not used while the project has a [Code Reviewer](../roles/tech-lead/SKILL.md#who-reviews), and applies again if that role is removed. The whole object and each field are optional:

| Field | Meaning | When missing |
|---|---|---|
| `enabled` | `false` turns the separate session off for the project: the Tech Lead does the critical review itself | on, also in existing projects |
| `harness` | `claude-code` or `antigravity` | the project's Worker harness |
| `model` | Model alias or ID accepted by that harness | the strong tier of that harness ([`models.md`](models.md)) |
| `effort` | Effort for the saved `model`, `claude-code` only | none is passed for a saved `model` |

A `model` needs its `harness` next to it; a `harness` alone uses its default model. If no `harness` is set, the Worker harness is another one and there is no Code Reviewer, the Tech Lead asks the PM once which harness to use and saves the answer here. No migration is needed: a file without these fields stays valid.

See [`settings.example.json`](settings.example.json) for a valid example.
