# Plugin: landing

Optional skill for landing pages, **off by default**. It applies to a card only when the Intent lists it in `Skills:`. It is applied by the execution specialist the Tech Lead chose for the card (`development`, `front-end` or one of the user's own), called the Worker below, with the same rules for all of them.

## Activation

```markdown
## Skills (optional)

Skills: landing-pages/<preset>
```

`<preset>` is one of `saas-modern`, `minimal`, `vsl`, `infoproduct-launch`, `immersive-showcase`. The PM also states in the Intent the audience, the goal, the visual direction, and the message: the visitor's pain, the outcome they want, the differentiator and the main message. Technical details stay in the documentation, not in the page copy.

## Visual check

It applies to every card that delivers a landing page **or a translation of one**, even when the Intent does not list `landing-pages`. The Tech Lead always requests the screenshots through the existing screenshot folder mechanism.

- **Capture (Worker):** the changed sections, or the whole page when it is new, in **every language it has**, at **320, 375 and 768 px** wide and on **desktop** (for example 1440 px). Take viewport-height images, one per section or scroll step, never one long full-page image: it is scaled down when opened and hides the defects. Name them `<language>-<width>-<section>.png`, with the page in `<section>` when there is more than one (`pricing-hero`), and prefix the `before` ones with `before-`. A brand-new page has no `before`.
- **Open and check (Tech Lead, then PM, or the [designer](../../contracts/extra-roles.md#designer) in the PM's place on a `UI: yes` card):** open every image; the file existing is not enough. Look for clipped or overflowing text, broken badges (wrapped, cut or overlapping) and misalignment. Longer translations break first.
- The [technical review](../../roles/specialists/code-review.md) also checks them when they exist.

## Where the skill lives

The installers copy this folder to `~/.add-flow/plugins/landing/`. The Worker reads [`skills/landing-pages/SKILL.md`](skills/landing-pages/SKILL.md) and the selected preset from there, so nothing is installed in the target repository. The Tech Lead gives the Worker read access to `~/.add-flow/plugins/` (see the Worker contract, "Skills").

The same lookup works for any plugin that ships skills under `plugins/<name>/skills/<skill>/SKILL.md`.

## Scope

The skill plans, builds, and audits the page. It only reserves the place and purpose of videos. When a video needs to be produced, the Intent also lists `video` ([video plugin](../video/README.md)).
