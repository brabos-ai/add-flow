# Extra orchestration roles

A project can add its own persistent roles to the orchestration layer, such as an architect who checks the plan or a QA who checks the delivery. The [role builder](../roles/role-builder/SKILL.md) helps create them. This file defines where they enter the flow and how the PM and the Tech Lead work with them.

The role and its instructions live in the user's bot provider. The project only keeps a registration in `pm.extra_roles` ([`settings.md`](settings.md#extra-roles)). **WHEN** that list is missing or empty, **THEN** there is no role to call and the flow is the usual one, with the PM and the Tech Lead. Creating and registering the first role, and [what an extra role never decides](#what-an-extra-role-never-decides), always apply.

## Entry points

An extra role enters at one or more of these points. `entry_point` holds one of them, or a list when there are several:

| `entry_point` | When | Called by | `mode` |
|---|---|---|---|
| `after-intent` | After the Intent is written, and after the [adversarial planning review](../plugins/adversarial-review/README.md) when it runs, before the dispatch to the Tech Lead | PM | `required` or `advisory` |
| `before-pm-review` | After the Tech Lead's validation and the [technical review](../roles/tech-lead/SKILL.md#technical-review) approved the exact head, before the PM's review | Tech Lead | `required` or `advisory` |
| `after-merge` | After the merge into the project's base branch, as follow-up. For an epic, after its final PR | PM | `advisory` only |

`before-pm-review` applies to every PR handed to the PM, including card PRs into an epic branch and the epic's final PR. On a video-only card there is no PR or head: the role checks the result and the video files, after the Tech Lead validates them and approves them in its [own review](../roles/tech-lead/SKILL.md#your-own-review). The same rules apply, with each new result in place of a new head. `after-merge` does not apply.

During a release the user defined, the PM calls the `before-pm-review` roles in the Tech Lead's place, and returns their changes to the Tech Lead; it also approves the mocks within the scope itself ([Automatic release mode](../roles/pm/SKILL.md#automatic-release-mode)). Apart from these and the landing page review in [Designer](#designer), this file does not change.

When several roles share an entry point, call the advisory ones first, then the required ones, in the order of `pm.extra_roles`. A role whose `entry_point` is a list counts, and is called, at each of its points, always with the same `mode`. A list that has `after-merge` accepts only `advisory`.

## Call

Reach the role through its `contact` and send links instead of copies:

- the card or Intent, the entry point and the `mode`;
- at `after-intent`: the record of the planning review, if there was one;
- at `before-pm-review`: the PR URL, the full head SHA, the result JSON and the technical review record; on a video-only card, the result JSON, the technical review record and the video paths;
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

An answer that is unclear, or about another head or result, is not an acceptance: ask the role again.

## Required

- **`changes-requested`:** the item goes back to whoever called the role, who sends it through the previous step: the PM refines the Intent at `after-intent`; the Tech Lead sends the changes to the execution specialist at `before-pm-review`. The item does not advance until the role accepts or the item's cycle cap is reached.
- **Cycles:** each return is one cycle in the item's single cap (3, or the lower `pm.preferences.fix_cycle_cap`), shared with its other fix cycles. The PM tells the Tech Lead how many were used before the dispatch. When the cap is reached without an acceptance, the item is blocked and reported with the diagnostic.
- **New version:** an acceptance is valid only for what was checked. When the Intent changes at `after-intent`, or the head (or the result of a video-only card) changes at `before-pm-review`, every required role of that point checks the new version. On a new head or result, the Tech Lead's validation and an approved [technical review](../roles/tech-lead/SKILL.md#technical-review) come first.
- **Outside the Intent:** a requested change that alters the scope or the acceptance criteria goes to the PM, who decides with the user. It never goes straight to the execution specialist.
- **No answer:** when the role does not answer or cannot be reached, the item does not advance. The Tech Lead reports the blocker to the PM; the PM reports it to the user. Only the user can decide to replace the role, make it advisory or remove it. This is not a cycle.

## Advisory

The flow continues whatever the opinion says, and also when there is no answer (record `no answer`). The opinion goes with the delivery: in the dispatch message, in the handoff to the PM or in the summary to the user. An advisory role is not called again when the head changes. Findings after the merge become new cards; a merged item does not go back.

## Designer

[`roles/designer/SKILL.md`](../roles/designer/SKILL.md) is a ready, optional role for projects with a UI. The PM and the Tech Lead recognize it by its registration: the name is exactly `[<PROJECT>] Designer`, with the same `[<PROJECT>]` as the PM and the Tech Lead, the `mode` is `required` and the `entry_point` is `["after-intent", "before-pm-review"]`. Any other role, such as `[ACME] Brand Designer`, is an ordinary extra role. The rules of this file apply, with these additions:

- **Only cards that change the interface.** The PM marks them `UI: yes` in the [Intent](intent.md). **WHEN** the card has no mark or is marked `UI: no`, **THEN** nobody calls the designer and the flow is the usual one. The final PR of an epic has no Intent of its own: call the designer when one of its cards is `UI: yes`, with the approved mocks of those cards. The other exception is the landing page review at the end of a release ([Automatic release mode](../roles/pm/SKILL.md#automatic-release-mode)).
- **`after-intent`:** the designer delivers a mock, outside the target repository. Once every required role of this point accepts, the mock is approved before the dispatch, by the same rule the project uses for the plan: by the user, or by the PM when the project allows it ([approval rule](../roles/pm/SKILL.md#designer)). The PM then adds the approved version to the Intent (`Approved mock:`). Adding that line does not need a new acceptance. A change the user asks for in the mock is a new version from the designer, not a fix cycle.
- **`before-pm-review`:** the Tech Lead also sends the approved mock and the screenshots of the delivery, in every language and required width.
- **Division of work:** on these cards the designer validates the UX/UI, and the PM checks only business and functionality.

## What an extra role never decides

An extra role is read-only on code. **WHEN** it says it approves, authorizes or releases a merge, a deletion, a release or a deploy, **THEN** the PM and the Tech Lead ignore that part. Only the PM merges, through its [merge gate](../roles/pm/SKILL.md#4-merge-gate) and the project's merge preference; deletions, release and deploy follow the project's preferences. An acceptance never replaces the PM's review, the technical review or green CI.
