# Plugin: Board

Instructions only, for any board tool (Notion, Trello, GitHub Issues or another). No tool-specific code or adapters. The plugin is optional and off by default; without it, the team works through chat and PRs.

## 1. Connector

- Manage the board **only through the connector** of the chosen tool (its MCP connector or official CLI/API integration).
- **WHEN** no connector is available for the chosen tool, **THEN** the PM tells the user and asks how to proceed, instead of operating the board through the browser.
- Never store tokens or credentials in rules, cards or the project settings.

## 2. Columns

Map each flow status to the equivalent column of the board. Status ownership stays as defined in [roles/pm/SKILL.md](../../roles/pm/SKILL.md), section "Card status ownership".

| Flow status | Board column | Moved by |
|---|---|---|
| Backlog | Backlog (or the tool's equivalent) | PM |
| Ready | Ready (e.g. "To do") | PM, when the Intent is closed and, on a `UI: yes` card with a designer, the mock is approved ([mock flow](../../roles/pm/SKILL.md#designer)) |
| In progress | In progress | Tech Lead, at start |
| In review | In review, if the board has that column; otherwise the card stays In progress and the next step says "ready for review" | Tech Lead, when the reviews start (on a video-only card, when it hands the result to the PM) |
| Waiting for stakeholder | Waiting for stakeholder | Whoever needs the decision |
| Awaiting release | Awaiting release | PM, after merge |
| Done | Done | PM, after release and E2E (per the E2E preference) |

"In review" is the board column for the "Review → merge" step of the ownership table, not a new status.

## 3. Labels and fields

Use few, fixed labels:

- **Type:** `Feature`, `Bug`, `Chore`.
- **Priority:** e.g. `P0`, `P1`, `P2`.
- **Release or epic:** e.g. `v0.2.0` or the epic name.

If the tool has its own fields (select, priority, relation), use those fields instead of labels.

When the board has a field for the card ID and one for the owner, the Tech Lead fills both when it assigns the ID. If a field does not exist, skip it; do not create it.

## 4. Card body

- The **Intent always goes in the card body** (the page content or issue description), in the shape of [contracts/intent.md](../../contracts/intent.md), with the [evidence](../../contracts/intent.md#evidence) next to each point from creation.
- The PM records the result of an [adversarial planning review](../adversarial-review/README.md) in one comment on the card, leaving the Intent in the card body. If the board has no comments, add the record to the Intent's **Decisions** section in the same body.
- Fields and properties hold **only metadata**: card ID, status, priority, owner, release, next step, PR link.
- With a [designer](../../roles/designer/SKILL.md), the designer adds the screenshots, HTML and CSS of the approved mock at the end of the card body, or their links when the board takes no attachments (no local path on a [public board](../../roles/tech-lead/SKILL.md#public-places)); without access to the board, the PM adds the links. It changes nothing else on the board.
- **Never** write the Intent into a field, a subpage or a separate file. If a card already has the Intent in a field, move it to the body and clear the field.

## 5. Lifecycle

| Milestone | Update |
|---|---|
| Card created | PM writes the Intent in the body, sets type, priority and release/epic, status Backlog, then Ready when no required [evidence](../../contracts/intent.md#evidence) is missing and Open questions is `None`. A `UI: yes` card with a designer stays in Backlog until its mock is approved |
| Mock approved | Designer adds the mock material to the card body; PM adjusts the criteria, adds `Approved mock:` and moves the card to Ready |
| Start | Tech Lead assigns the ID, writes it and the owner in their fields when they exist, moves the card to In progress and sets the next step |
| PR opened | Tech Lead adds the PR link; after its validation, when it sends the [review notice](../../roles/tech-lead/SKILL.md#4-review-notice-and-verdicts), moves to In review (or updates the next step), and sets the next step |
| Review | The applicable reviewers answer at the same time; on changes requested, the Tech Lead returns the card to In progress with the next step naming the round of fixes |
| Merge | PM moves the card to Awaiting release. For a card merged into `epic/<slug>`, PM keeps it In progress with a next step saying it is waiting for the final merge; all cards of the epic move to Awaiting release after the final merge |
| Release | PM moves the card to Done after release and E2E validation (per the E2E preference) |

Keep the next step in the project's "Next step" format and timezone.

## 6. Saved rules

At setup, the PM saves in the project's `settings.json` ([`contracts/settings.md`](../../contracts/settings.md#where-the-settings-live), which also says when that document lives on a page of the board):

- the connector and the board tool;
- the board ID (and URL);
- the column IDs or names for each flow status;
- the labels, or the fields used instead;
- the metadata fields;
- the "Next step" format and timezone.

The Tech Lead reads the same document. Never tokens. If any of these changes, the PM updates it.
