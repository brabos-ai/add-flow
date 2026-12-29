# Preset: `immersive-showcase`

**Use when:** the page itself must impress and demonstrate the product, through scroll animations, visual effects, interactive scenes, or video. Fits product launches, events, games, hardware, portfolios, and brands. Theme, visual identity, and effect intensity come from the Intent.

**Copy spine:** a short narrative arc that follows the scroll: hook, reveal, demonstration, proof, action.

## Section Sequence

1. **Minimal Header:** brand mark + one primary CTA. Keep it out of the way of the opening scene.
2. **Opening Scene (Above the Fold):** `<h1>` with the core promise, one line of context, the primary CTA, and the signature visual (animation, 3D/canvas scene, or video). The headline and CTA are readable and usable before any effect finishes loading.
3. **Scroll Story (2–5 scenes):** each scene makes one point and shows the product doing it (feature reveal, exploded view, before/after, gameplay or event moment). Tie motion to scroll progress or to entering the viewport.
4. **Interactive Demonstration (optional):** a scene the visitor can manipulate (rotate, scrub, switch modes). Provide pointer, touch, and keyboard controls.
5. **Proof / Details:** verifiable facts, specifications, credits, or testimonials (`[PROOF_SLOT]` if pending).
6. **Final CTA + Footer:** restate the promise + primary CTA + legal links.

## Effect Rules

- **Decorative effects are allowed** here: the general rule against decorative effects does not apply to this preset. Effects still serve the story and never hide the message or the CTA.
- **Non-blocking loading:** render text and the CTA first; lazy-load heavy scenes, 3D libraries, and video after the first paint; show a poster or static fallback meanwhile.
- **Reduced motion:** with `prefers-reduced-motion`, replace motion with static frames or simple fades, and never autoplay motion.
- **Lighter version on phones:** fewer or simpler effects, lower-resolution media, no heavy 3D when the device is small or low-powered; the content and CTA stay the same.
- **Readable text over effects:** keep >= 4.5:1 contrast (>= 3:1 for large text) with overlays, scrims, or solid text panels; text never depends on a moving background.
- **Visual identity:** use the project's identity when it exists. When it does not, the Worker creates one (palette, typography, motion style) from the visual direction in the Intent and states it in the plan.
- **Video:** reserve the container (aspect ratio, poster) and state the video's purpose. When a video needs to be produced, the Intent also lists `video` (video plugin).

## Tracking & Preset Checklist

- **Events:** `lp_view`, `scene_view`, `interaction_start`, `video_play`, `cta_click`.
- [ ] Headline, context, and primary CTA visible and readable above the fold on desktop and phone
- [ ] Page usable before heavy effects or video load
- [ ] `prefers-reduced-motion` gives a static or simplified experience
- [ ] Phone version is lighter and keeps the same content and CTA
- [ ] Text over effects meets contrast requirements
- [ ] Effects follow the theme, identity, and intensity in the Intent
