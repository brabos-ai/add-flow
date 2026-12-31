# Plugin: video

Optional skill for producing videos, **off by default**. It applies to a card only when the Intent lists `video` in `Skills:`. It can be combined with another skill on the same card, for example `Skills: landing-pages/vsl, video`. It is applied by the execution specialist the Tech Lead chose for the card (`development`, `front-end` or one of the user's own), called the Worker below, with the same rules for all of them.

## Activation

```markdown
## Skills (optional)

Skills: video
```

The PM states in the Intent the subject, audience, language, approximate duration, format (aspect ratio), whether the video has narration, and where it will be used.

## Engine

The engine is [Anything as Video](https://github.com/brabos-ai/anything-as-video) (aav), driven by its `aav-explain` skill. This plugin is a thin instruction layer: [`skills/video/SKILL.md`](skills/video/SKILL.md). It does not copy aav code or skills. aav is installed globally (`~/.aav` by default; `aav doctor --global` reports the install root), never with `--project`.

## Where the skill lives

The installers copy this folder to `~/.add-flow/plugins/video/`. The Worker reads it from there through the same `Skills:` lookup as the landing plugin, so nothing is installed in the target repository.

## Output

The Worker produces the video in a folder outside the repository, granted by the Tech Lead like the screenshot folder, and returns the absolute paths of the MP4, poster and captions in `criteria[].evidence`. The video file does not go into git by default: it is hosted externally and the page references its URL. It goes into the repository only when the Intent explicitly allows it.

A card that only produces a video, with no code change, returns its result without a PR. The Tech Lead validates it, does the [critical review](../../roles/tech-lead/SKILL.md#your-own-review) and hands it to the PM, who reviews and accepts the video.
