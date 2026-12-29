# Plugin: landing

Optional skill for landing pages, **off by default**. It applies to a card only when the Intent lists it in `Skills:`. It is applied by the execution specialist the Tech Lead chose for the card (`development`, `front-end` or one of the user's own), called the Worker below, with the same rules for all of them.

## Activation

```markdown
## Skills (optional)

Skills: landing-pages/<preset>
```

`<preset>` is one of `saas-modern`, `minimal`, `vsl`, `infoproduct-launch`, `immersive-showcase`. The PM also states the audience, the goal, and the visual direction in the Intent. The Tech Lead always requests desktop and phone screenshots through the existing screenshot folder mechanism, and checks that both exist. For a brand-new page there is no `before` screenshot.

## Where the skill lives

The installers copy this folder to `~/.add-flow/plugins/landing/`. The Worker reads [`skills/landing-pages/SKILL.md`](skills/landing-pages/SKILL.md) and the selected preset from there, so nothing is installed in the target repository. The Tech Lead gives the Worker read access to `~/.add-flow/plugins/` (see the Worker contract, "Skills").

The same lookup works for any plugin that ships skills under `plugins/<name>/skills/<skill>/SKILL.md`.

## Scope

The skill plans, builds, and audits the page. It only reserves the place and purpose of videos. When a video needs to be produced, the Intent also lists `video` ([video plugin](../video/README.md)).
