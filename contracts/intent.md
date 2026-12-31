# Intent: <short title>

> Input from the PM to the Tech Lead (orchestration), and from the Tech Lead to the execution specialist that does the card (the Worker session).
> Keep it short and in product terms: say what must be true, not how to build it. On a small card, each section may be one line, but required [evidence](#evidence) is never left out. Delete these notes when filling it in.
> When the project uses a board (board plugin such as Notion or GitHub Issues), the Intent lives in the **card body** itself, not in a subpage or a separate file.

## Problem

<The user pain or the current behavior, in product terms, with the evidence right next to each point. Number the points when there are several.>

> <a id="evidence"></a>**Evidence rule** for whoever opens a card or hands over a finding that may become one. It is not a section of the card: each point cited anywhere in the card (in Problem, a note or an item) carries its evidence right next to it, in the same paragraph or item. Fictitious example:
>
> Lines checked on `main` at `abc1234`.
>
> 1. **"Export" button cut off** — orders screen, 390 px, pt-BR.
>    Screenshot attached here (also in `~/.add-flow/projects/acme-shop/evidence/orders-export/pt-BR-390.png`).
>    `src/orders.css:84`: `.export-button { width: 480px; }`
>    **Expected:** at 390 px the whole button is visible, with no horizontal scroll.
> 2. **Empty list shows no message** — orders screen with no orders, 1280 px, every language.
>    Screenshot attached here (also in `~/.add-flow/projects/acme-shop/evidence/orders-export/empty-1280.png`).
>    `src/OrdersList.tsx:42`: `if (!orders.length) return null;`
>    **Expected:** with no orders, the list shows "No orders yet".
>
> Already resolved, out of the list: the date column no longer wraps (`src/orders.css:31`: `white-space: nowrap;`).
>
> - **Format**, as in the example, where it applies: open with the commit the cited lines come from; in each item say where the problem appears (for UI: screen, width and language), with the screenshot right below, then `file:line` with a short excerpt, and end with a verifiable **Expected**. Items already resolved leave the list and go into a short note, also with `file:line`. This is the model to follow, not an extra reason to hold a card.
> - **When:** from the creation of every adjustment, bug (including a hotfix), maintenance, refactor or planning card, whoever creates it, and of a new feature that changes something existing (show what exists today). **WHEN** a feature or planning card touches nothing that exists, **THEN** it needs no evidence: record the user's request in Problem. A project without a board follows the same rules for the Intent sent in chat.
> - **What counts**, at least one per point:
>   - a screenshot, attached to the card or as a file path;
>   - a short excerpt of code or documentation with `file:line`;
>   - a link to a PR, commit, log or CI run that shows the point, saying where to look;
>   - a command and the relevant part of its output.
> - **UI items** always need a screenshot **and** `file:line`. Whoever found the problem but not the code hands over the screenshot and says so; whoever creates the card adds the `file:line`.
> - **It shows the point itself.** A general reference to a PR or a review file, a path that does not exist or "see the conversation" does not count.
> - **One item, one evidence:** in a card with several items, number them and give each its own, including items added later to an existing card. Items may share a screenshot when each says which part of it applies.
> - **Missing or invalid:** the card stays in Backlog and is not refined, moved to Ready, dispatched or started. Whoever receives it returns it to its creator (the Tech Lead, to the PM) in a single message saying what each item lacks. **WHEN** the user makes a request without evidence, **THEN** the PM finds it and does not demand it from the user.
> - **Where screenshots live:** outside the repository, where cleanup does not delete them: the [design folder](../roles/designer/SKILL.md#design-folder) for the designer's, `<worktree-root>/<id>-<slug>-screens/` for those reused from a delivery, and `~/.add-flow/projects/<project>/evidence/<slug>/`, or the place the project defines, for the others. Never a temporary folder or `<worktree-root>/<id>-<slug>-review/`. The card gives the path, and names the project's machine when its readers work on another one; on a [public board](../roles/tech-lead/SKILL.md#public-places), it attaches the screenshot or names the file instead. When the board accepts images, the screenshot also goes in the card body.
> - **No secrets, tokens or personal data** in screenshots, excerpts or logs. Whoever notices any removes or hides it before the card advances.
> - **Existing cards:** no mass migration. Cards in Backlog or Ready get their evidence before being refined or started; cards in progress or later stay as they are.

## Goal

<What will be true when this is done that is not true today. One to three sentences.>

## What we expect

- **Moment of use:** <when and why the user meets this>
- **Output example (fictitious):** <one concrete example of the output: a screen, a file or a CLI run, marked as fictitious. For a bug: the expected correct behavior, in one line>
- **Done when:** <a result the user can check>
- **Out of scope:** <what this card does not do>
- **Constraints (optional):** <limits the work must respect, such as stack, compatibility, performance or privacy>

## Acceptance criteria

Each line must be checkable by a command, a test, a diff or a screenshot.

- WHEN <action or condition> THEN <observable result>
- WHEN <action or condition> THEN <observable result>

## Decisions

Numbered, each with its reason.

1. <decision> — <reason>

## Open questions

Each open question with a recommendation, or `None` when everything is closed. **WHEN** this section is not `None`, **THEN** the PM does not dispatch the card.

- None

## Interface

`UI: <yes | no>` — `yes` when the card changes what the user sees or how they interact with it. Without this line, it is `no`. It decides whether the project's [designer](extra-roles.md#designer) is called; without a designer, nothing changes.

`Approved mock: <path or link>` — only with a designer, added by the PM once the mock is approved ([approval rule](../roles/pm/SKILL.md#designer)).

## Skills (optional)

`Skills: <skill>, <skill>` — skills the Worker must apply for this card, whichever execution specialist the Tech Lead chooses. Omit this section when no skill applies; then nothing changes.

A skill shipped by a plugin is named `<skill>` or `<skill>/<option>`. For the optional landing plugin: `Skills: landing-pages/<preset>`, with `<preset>` one of `saas-modern`, `minimal`, `vsl`, `infoproduct-launch`, `immersive-showcase`. For a landing page, also state the audience, the goal, the visual direction and the message: the visitor's pain, the outcome they want, the differentiator and the main message. Leave technical details to the documentation. For a landing page or a translation of one, ask for the screenshots of the [visual check](../plugins/landing/README.md#visual-check).

For the optional video plugin: `Skills: video`, alone or combined with another skill, for example `Skills: landing-pages/vsl, video`. For a video, state the subject, audience, language, approximate duration, format (aspect ratio), whether it has narration, and where it will be used. Say explicitly if the video file may be committed; otherwise it stays out of git.

## Context / references

- Target repository: <owner/repo>
- Base branch: <main, or epic/<slug> for a card of an epic with an agreed epic branch>
- Links / files / prior decisions: <...>
