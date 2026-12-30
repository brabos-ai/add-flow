# Intent: <short title>

> Input from the PM to the Tech Lead (orchestration), and from the Tech Lead to the execution specialist that does the card (the Worker session).
> Keep it short and in product terms: say what must be true, not how to build it. On a small card, each section may be one line. Delete these notes when filling it in.
> When the project uses a board (board plugin such as Notion or GitHub Issues), the Intent lives in the **card body** itself, not in a subpage or a separate file.

## Problem

<The user pain or the current behavior, in product terms.>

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
