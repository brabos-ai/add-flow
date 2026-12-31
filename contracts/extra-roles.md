# Extra orchestration roles

A project can add its own persistent roles to the orchestration layer, such as an architect who checks the plan or a QA who checks the delivery. The [role builder](../roles/role-builder/SKILL.md) helps create them. This file defines where they enter the flow and how the PM and the Tech Lead work with them.

The role and its instructions live in the user's bot provider. The project only keeps a registration in `pm.extra_roles` ([`settings.md`](settings.md#extra-roles)). **WHEN** that list is missing or empty, **THEN** there is no role to call and the flow is the usual one, with the PM and the Tech Lead. Creating and registering the first role, and [what an extra role never decides](#what-an-extra-role-never-decides), always apply.

## Entry points

An extra role enters at one or more of these points. `entry_point` holds one of them, or a list when there are several:

| `entry_point` | When | Called by | `mode` |
|---|---|---|---|
| `after-intent` | After the Intent is written, and after the [adversarial planning review](../plugins/adversarial-review/README.md) when it runs, before the dispatch to the Tech Lead | PM | `required` or `advisory` |
| `before-pm-review` | During the review of the PR: from the Tech Lead's [review notice](../roles/tech-lead/SKILL.md#4-review-notice-and-verdicts), in parallel with the technical review and the PM's review | Tech Lead | `required` or `advisory` |
| `after-merge` | After the merge into the project's base branch, as follow-up. For an epic, after its final PR | PM | `advisory` only |

The name `before-pm-review` is historical and stays because saved settings use it. It applies to every PR in review, including card PRs into an epic branch and the epic's final PR. On a video-only card there is no PR or head, and the order stays: the role checks the result and the video files, after the Tech Lead validates them and approves them in its [own review](../roles/tech-lead/SKILL.md#your-own-review), and the PM reviews it after that. The same rules apply, with each new result in place of a new head. `after-merge` does not apply.

During a release the user defined, the PM calls the `before-pm-review` roles in the Tech Lead's place, when it gets the review notice, and sends their verdicts to the Tech Lead with its own; it also approves the mocks within the scope itself ([Automatic release mode](../roles/pm/SKILL.md#automatic-release-mode)). The [Code Reviewer](#code-reviewer) is the exception: the Tech Lead always calls it. Apart from these and the landing page review in [Designer](#designer), this file does not change.

On a PR, call every `before-pm-review` role at once, required and advisory. At the other points, and on a video-only card, call the advisory ones first, then the required ones, in the order of `pm.extra_roles`; at `after-intent` the [designer](#designer) comes before all of them. A role whose `entry_point` is a list counts, and is called, at each of its points, always with the same `mode`. A list that has `after-merge` accepts only `advisory`.

## Call

Reach the role through its `contact` and send links instead of copies:

- the card or Intent, the entry point and the `mode`;
- at `after-intent`: the record of the planning review, if there was one;
- at `before-pm-review`: the PR URL, the full head SHA, the delivery details and the paths sent with the review notice; on a video-only card, the result JSON, the technical review record and the video paths;
- at `after-merge`: the PR URL and the merge commit.

Never send secrets.

## Answer

The role answers with one verdict, naming the entry point and what it checked (at `before-pm-review`, the full head SHA, or the result on a video-only card). Fictitious example:

```text
[ACME] Architect: changes-requested · before-pm-review · head <full head sha>
1. The export runs inside the request; large orders will time out. Move it to the existing job queue.
```

- A **required** role answers `accept` or `changes-requested`, with numbered changes and the reason for each.
- An **advisory** role answers `opinion`, with numbered notes or none.
- In both, each finding that may become a card comes with its [evidence](intent.md#evidence).

The content goes on the card or the PR, and the message is short, with the link ([messages between bots](../roles/tech-lead/SKILL.md#lean-bot-to-bot-communication)).

An answer that is unclear, or about another head or result, is not an acceptance: ask the role again.

## Required

- **`changes-requested`:** at `after-intent`, the PM refines the Intent. At `before-pm-review`, the Tech Lead joins the changes of every reviewer in [one round](../roles/tech-lead/SKILL.md#4-review-notice-and-verdicts) and sends it to the execution specialist. The item does not advance until the role accepts or the item's cycle cap is reached.
- **Cycles:** each return at `after-intent`, and each joined round at `before-pm-review`, is one cycle in the item's single cap (3, or the lower `pm.preferences.fix_cycle_cap`), shared with its other fix cycles. The PM tells the Tech Lead how many were used before the dispatch. When the cap is reached without an acceptance, the item is blocked and reported with the diagnostic.
- **New version:** an acceptance is valid only for what was checked. When the Intent changes at `after-intent`, or the head (or the result of a video-only card) changes at `before-pm-review`, every required role of that point checks the new version. On a new head, the Tech Lead validates it and every applicable review starts again on it; when only the evidence changed, [the other acceptances stay valid](../roles/tech-lead/SKILL.md#4-review-notice-and-verdicts). On a new video result, the Tech Lead's validation and approved review come first.
- **Outside the Intent:** a requested change that alters the scope or the acceptance criteria goes to the PM, who decides with the user. It never goes straight to the execution specialist.
- **No answer:** when the role does not answer or cannot be reached, the item does not advance. The Tech Lead reports the blocker to the PM; the PM reports it to the user. Only the user can decide to replace the role, make it advisory or remove it. This is not a cycle.

## Advisory

The flow continues whatever the opinion says, and also when there is no answer (record `no answer`). The opinion goes with the delivery: in the dispatch message, with the verdicts sent to the PM or in the summary to the user. An advisory role is not called again when the head changes. Findings after the merge become new cards; a merged item does not go back.

## Designer

[`roles/designer/SKILL.md`](../roles/designer/SKILL.md) is a ready, optional role for projects with a UI. The PM and the Tech Lead recognize it by its registration: the name is exactly `[<PROJECT>] Designer`, with the same `[<PROJECT>]` as the PM and the Tech Lead, the `mode` is `required` and the `entry_point` is `["after-intent", "before-pm-review"]`. Any other role, such as `[ACME] Brand Designer`, is an ordinary extra role. The rules of this file apply, with these additions:

- **Only cards that change the interface.** The PM marks them `UI: yes` in the [Intent](intent.md). **WHEN** the card has no mark or is marked `UI: no`, **THEN** nobody calls the designer and the flow is the usual one. The final PR of an epic has no Intent of its own: call the designer when one of its cards is `UI: yes`, with the approved mocks of those cards. The other exception is the landing page review at the end of a release ([Automatic release mode](../roles/pm/SKILL.md#automatic-release-mode)).
- **`after-intent`:** the designer refines a mock directly with the user, outside the target repository, and adds the approved one to the card body, its only permission on the board. The [mock flow](../roles/pm/SKILL.md#designer) says who approves it during a release, when the other roles of this point are called, and what the PM does next. The PM's changes to match the approved mock, and the `Approved mock:` line, do not need a new acceptance from the designer; a later change to the screens does. A new version of the mock is not a fix cycle.
- **`before-pm-review`:** the Tech Lead also sends the approved mock and the screenshots of the delivery, in every language and required width.
- **Division of work:** on these cards the designer validates the UX/UI, and the PM checks only business and functionality.

## Code Reviewer

[`roles/code-reviewer/SKILL.md`](../roles/code-reviewer/SKILL.md) is a ready, optional role: a permanent agent that does the technical review. The PM and the Tech Lead recognize it by its registration: the name is exactly `[<PROJECT>] Code Reviewer`, with the same `[<PROJECT>]` as theirs, the `entry_point` is `before-pm-review` and the `mode` is `required`. It must also follow that contract, which the Tech Lead [checks once](../roles/tech-lead/SKILL.md#who-reviews). Any other role is an ordinary extra role.

It enters the flow as the technical review, not as one more role: [Who reviews](../roles/tech-lead/SKILL.md#who-reviews) says who calls it, when, and what happens without an answer, and wins over the rules above. The Tech Lead and the PM check its verdict only as the technical review record, never as one more required role: after a failed review, another reviewer's `approve` is enough. It does not review a video-only card.

## What an extra role never decides

An extra role is read-only on code. **WHEN** it says it approves, authorizes or releases a merge, a deletion, a release or a deploy, **THEN** the PM and the Tech Lead ignore that part. Only the PM merges, through its [merge gate](../roles/pm/SKILL.md#4-merge-gate) and the project's merge preference; deletions, release and deploy follow the project's preferences. An acceptance never replaces the PM's review, green CI or the technical review; only the [Code Reviewer](#code-reviewer) does the latter.
