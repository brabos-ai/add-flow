---
name: video
description: Produces a video requested by a card with Anything as Video (aav), driven by its aav-explain skill, outside the target repository.
---

# Video (`video`)

Skill of the optional `video` plugin. It is off by default and applies to a card only when the Intent lists `video` in `Skills:`. It can be combined with another skill, such as `landing-pages`. It is read from the Add Flow installation (`~/.add-flow/plugins/video/`); nothing is installed in the target repository.

The engine is Anything as Video (aav), installed globally outside the target repository (by default `~/.aav`). The `install` check of `aav doctor --global` reports its install root. Never install or use aav with `--project`, and pass `--global` to every aav command that accepts it (all production commands except `aav source`, which works on the run folder), so a project install is never picked up.

## Input from the Intent

The PM states the subject, audience, language, approximate duration, format (aspect ratio), whether the video has narration, and where it will be used. If something essential is missing, stop with `status: "needs-approval"` and name it in `reason`.

aav supports `en-US` and `pt-BR`. Formats are `16:9`, `9:16`, `4:5`, `1:1`, `3:4` or any `N:M`.

## Check aav

1. `command -v aav`. If aav is not installed, stop with `status: "needs-approval"` and say how to install it at user level:
   - Linux and macOS: `curl -fsSL https://raw.githubusercontent.com/brabos-ai/anything-as-video/main/install.sh | sh -s -- --providers claude`
   - Windows: `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/brabos-ai/anything-as-video/main/install.ps1))) -Providers claude`
   - Then `aav setup`, and `aav setup --voice` for narration.
2. `aav doctor --global`. If render dependencies are missing, stop with `status: "needs-approval"` and name the missing setup. Warnings about optional parts such as transcription and documents do not block unless the video needs them; voice is needed only with narration. `aav setup` downloads heavy dependencies (render engine, Chromium, voice models): never run it, or any other heavy install, and never use a paid service, without the user's ok.

## Produce

Run each command on its own, one per call, with absolute paths: no `cd`, no `&&` and no loops. Chained commands do not match the permissions the Worker was given, and relative paths can point to the wrong folder.

1. Follow the installed `aav-explain` skill from the provider's skill folder when present (`~/.claude/skills/aav-explain/SKILL.md` for Claude Code, `~/.agents/skills/aav-explain/SKILL.md` for Codex); otherwise read `<install-root>/skills/aav-explain/SKILL.md`, as on Antigravity. It leads the flow and calls the other aav skills when needed.
2. Create the run inside the video folder given by the Tech Lead, outside the repository: `aav plan <inputs> --global --out <video-folder>/<run-name> --title "..." --lang <en-US|pt-BR>`. `--out` is the run folder itself and must not exist or must be empty. Set the aspect ratio in `video.spec.json` as `"format": {"preset": "<aspect>"}`, or use `--draft --format <aspect>`: `--format` only applies with `--draft`.
3. Before the first full render, resolve these, so the video is not rendered again because of them:
   - **Spec:** run `aav spec validate <run>` and fix every error **and warning** until the output is clean. When a warning is a deliberate choice, say why in the result.
   - **Audio volume:** when the video has sound, make a quick draft with `aav render <run> --global --quality draft` and measure it with `ffmpeg -nostdin -i <run>/video.mp4 -af ebur128=peak=true -f null -`. Aim for about -16 LUFS integrated, with a true peak of at most -1 dBFS. aav's own `audio-level` check only catches near silence. If it is off, fix the source audio; when it is the narration, which has no volume setting in the spec, plan to normalize the audio of the final file with ffmpeg (`loudnorm`, with `-c:v copy`), which needs no new render.
4. The card already asks for the video, so do not wait for plan approval. If the `network-isolation` check of `aav doctor --global` is ok, render with `aav render <run> --global --offline`; otherwise render with `aav render <run> --global`, since rendering does not access the network by default. Then do the final review with `aav review <run> --global` and fix and render again the same way, as `aav-explain` describes.
5. Outputs in the run folder: `video.mp4` and `captions.srt`. aav has no poster file; export one frame as `poster.png` in the run folder, for example `ffmpeg -ss 1 -i <run>/video.mp4 -frames:v 1 <run>/poster.png`.
6. Without narration, the video still has captions. With narration, use a voice of the video language. Never use a voice with a non-commercial license in a public video: `piper_faber` is not for commercial use, so do not use it in a public video.

## Delivery

- Report the absolute paths of `video.mp4`, `poster.png` and `captions.srt` in the `evidence` of the matching criterion, labeled `mp4`, `poster` and `captions`, with the duration, format and language.
- Do not commit the video, poster or captions. The video is hosted externally and the page references its URL. Commit them only when the Intent explicitly allows it.
- If the card also changes code, open the PR as usual and reference the video URL, or keep the reserved video slot until the URL exists.
- If the card only produces a video, with no code change, do not commit, push or open a PR. Return the result with `pr: null`, `branch` set to the worktree branch and empty `commits`.
