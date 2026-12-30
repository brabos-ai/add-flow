---
name: landing-pages
description: High-converting landing pages — CRO, direct-response copy, offer architecture, 5 presets (saas-modern, minimal, vsl, infoproduct-launch, immersive-showcase), technical/CWV/SEO/a11y/tracking checks, and audit rubric.
---

# Landing Pages (`landing-pages`)

Skill of the optional `landing` plugin for planning, writing, building, and auditing conversion-focused landing pages. It is off by default and applies to a card only when the Intent lists `Skills: landing-pages/<preset>`. It is read from the Add Flow installation (`~/.add-flow/plugins/landing/`); nothing is installed in the target repository.

## Preset Router

Use the preset named in `Skills: landing-pages/<preset>`. If the Intent names an unknown preset, stop with `status: "needs-approval"` and name it in `reason`. If the Intent names none, pick by offer and traffic context and say which one in the result:

| Preset | Best For | Primary Mechanism | File |
|---|---|---|---|
| `saas-modern` | B2B/B2C SaaS, dev tools, AI products | Interactive proof, pricing tiers, integration trust | [saas-modern.md](references/presets/saas-modern.md) |
| `minimal` | Single clear offer, early launch, high-intent search | Tight 4-5 block flow, zero-bloat copy, fast LCP | [minimal.md](references/presets/minimal.md) |
| `vsl` | Video-first persuasion, demo/training/coaching | Hook + video player + timed CTA reveal + FAQ | [vsl.md](references/presets/vsl.md) |
| `infoproduct-launch` | Courses, cohorts, workshops, flagship launches | Long-form RMBC/StoryBrand narrative + value stack | [infoproduct-launch.md](references/presets/infoproduct-launch.md) |
| `immersive-showcase` | Pages that must impress and demonstrate the product: product launches, events, games, hardware, portfolios, brands | Scroll animations, visual effects, interactive scenes, video | [immersive-showcase.md](references/presets/immersive-showcase.md) |

Load ONLY the selected preset file alongside this skill.

## Roles and Workflow

The PM defines in the Intent the preset, the audience, the goal, the visual direction, and the message: the visitor's pain, the outcome they want, the differentiator and the main message. Build the copy from that message. Leave technical details to the documentation and link to it. The Worker plans and builds. The PM reviews with the Audit Rubric below.

1. **Plan (Worker)**: Read the selected preset and the Intent. Before building, draft a short plan with the structure below, and lock section order, copy draft, offer stack, proof slots, and tracking events. Include this plan in the PR body (never as a file in the target repository):

   ```markdown
   ## Landing Page — Structure & Copy (preset: <name>)
   - Target visitor / traffic source: ...
   - Primary conversion goal: ...
   - Core promise: ...
   1. **Hero** — Headline: "..." | Subheadline: "..." | Primary CTA: "..." | Visual: ...
   2. **<Section>** — Key message: ... | Proof/Offer element: ...
   - Conversion events: ...
   - CWV & SEO targets: ...
   ```

2. **Build (Worker)**: Build the planned section hierarchy and copy while honoring project tokens and existing components. Wire conversion events, semantic landmarks, structured metadata, and media sizing. Always capture the screenshots of the [visual check](../../README.md#visual-check) (every language, at 320, 375, 768 px and desktop) in the screenshot folder given by the Tech Lead, regardless of the E2E preference or whether the project is marked responsive, and fix what they show before delivering.
3. **Review (PM)**: Audit the implementation against the Audit Rubric below and the preset's checklist, opening every screenshot.

## Visual & Conversion Precedence

This skill owns **conversion structure, message hierarchy, copy, offer framing, and proof placement**. It NEVER overrides existing visual identity:

1. **Inspected project tokens & components** (always win — existing CSS variables, Tailwind config, typography, spacing, component library).
2. **The project's existing design system or style guide** (when present).
3. **The visual direction in the Intent** (when the project has no visual identity yet).
4. **Preset conversion geometry**: apply above-the-fold framing, CTA contrast, section rhythm, and whitespace strictly through the active token system.

Rules for visual hierarchy:
- **One primary conversion goal per page.** Secondary links in hero/footer must not compete with the primary CTA button.
- **Above-the-fold 5-second test:** headline + subheadline + primary CTA + visual anchor must fit the initial mobile and desktop viewports without requiring scroll to understand what is offered and what to do next.
- **Contrast & focal separation:** primary CTA uses the highest-contrast accent token; destructive or muted styles never sit on primary conversion actions.
- **No decorative bloat:** reject gratuitous 3D/particles/autoplay loops that delay Largest Contentful Paint or distract from the offer. This rule does not apply to `immersive-showcase`, which follows its own effect rules instead.

## Conversion Rate Optimization (CRO)

Apply these invariants regardless of preset:

- **Message Match:** headline mirrors the ad, email, or link promise that sent the visitor. Never greet paid or targeted traffic with generic brand slogans.
- **Value Clarity First:** answer *what it is, who it is for, and the concrete outcome* before asking for a click or scroll.
- **Friction Matching:** ask only for the minimum fields or commitment justified by the CTA step (e.g., email-only or single-click checkout start before multi-field profiling).
- **Objection Sequencing:** place proof, guarantees, and FAQs right after the claim or price moment that triggers skepticism — never dump all objections at the bottom only.
- **Repeated CTA Rhythm:** place a CTA above the fold, after major proof/value blocks, and in the closing section with consistent action wording.

## Copywriting Standards

Choose the narrative spine that matches the visitor's awareness:
- **PAS (Problem → Agitate → Solution):** best for problem-aware traffic (`minimal`, `vsl`, `infoproduct-launch`).
- **AIDA (Attention → Interest → Desire → Action):** best for cold or launch offers (`infoproduct-launch`, `vsl`).
- **StoryBrand (SB7):** customer is the hero, product is the guide with a 3-step plan (`saas-modern`, `minimal`).

**Anti-AI-Tells & Specificity:**
- Replace vague superlatives ("revolutionary", "seamless", "game-changer", "supercharge", "unlock your potential") with specific numbers, mechanisms, time-to-value, or observable before/after states.
- Vary sentence rhythm; cut throat-clearing openers ("In today's fast-paced world…").
- Name the concrete audience and concrete failure mode in the first two lines.

**Seven Sweeps Check (before finalizing copy):**
1. Clarity (understandable in one pass) · 2. Voice & Tone (consistent persona) · 3. So-What (every feature states user benefit) · 4. Prove-It (claims paired with evidence) · 5. Specificity (numbers/examples over adjectives) · 6. Emotion (stakes felt, not melodramatic) · 7. Zero-Risk (clear next step and reversal).

**Mandatory Integrity Rules (NON-NEGOTIABLE):**
- **Honest Scarcity & Urgency:** ONLY state deadlines, cohort caps, or stock limits backed by real system rules or actual calendar dates. Never fabricate countdown timers, fake "2 seats left" badges, or synthetic price-hike threats.
- **Verifiable Proof:** ONLY use real testimonials, real customer metrics, real partner logos, and documented case studies. For unlaunched features/placeholders, mark slots explicitly as `[PROOF_SLOT: <needed evidence>]` — never invent fake names, ratings, or revenue numbers.

## Offer Architecture

When the page sells a product, plan, or launch offer:
- **Core Promise:** one specific outcome, one timeframe or mechanism, one clear qualifier (who it is for / not for).
- **Value Stack:** present deliverables as concrete, separately understandable components with plain utility rather than inflated arbitrary dollar values.
- **Targeted Bonuses:** each bonus removes one specific friction or objection to adopting the main offer (e.g., templates, migration help, setup checklist).
- **Risk Reversal:** state the exact guarantee terms (duration, condition, refund process) in plain language near the price and CTA.
- **Tier Anchoring (when multi-tier):** highlight one recommended tier with clear differentiation by usage/need; limit visible tiers to 2–3 (plus enterprise contact if applicable).

## Technical, Performance, SEO, A11y & Tracking

- **Core Web Vitals:** reserve explicit `width`/`height` or `aspect-ratio` on images/video embeds (CLS <= 0.1); preload hero font/LCP image and avoid render-blocking scripts above the fold (LCP <= 2.5s); keep interactive handlers lightweight and avoid heavy client hydration on static copy sections (INP <= 200ms).
- **Mobile-First Layout:** 320px and 375px viewports checked first; tap targets >= 44×44px; no horizontal overflow; sticky mobile CTA only if it never obscures form inputs or cookie banners.
- **SEO & Shareability:** unique `<title>` and `<meta name="description">`, single `<h1>`, canonical URL, Open Graph / Twitter tags, and valid JSON-LD (`Product`, `SoftwareApplication`, `Course`, or `FAQPage` matching visible content).
- **Accessibility (WCAG AA):** semantic landmarks (`header`, `main`, `section`, `footer`), logical heading hierarchy, >= 4.5:1 text contrast (>= 3:1 large text/UI), keyboard-accessible FAQ/tabs/modals, `prefers-reduced-motion` respected on all reveal/scroll animations, descriptive `alt` text.
- **Conversion Tracking:** define a typed event map (e.g., `lp_view`, `cta_click`, `video_start` / `video_progress` for VSL, `checkout_start`, `lead_submit` / `purchase`) with section/CTA identifiers; guard third-party pixels behind consent configuration and load analytics scripts non-blocking (`defer`/async).
- **Video:** reserve each video's place (container with aspect ratio and poster) and state its purpose in the plan. When a video needs to be produced, the Intent also lists `video`; follow the [video skill](../../../video/skills/video/SKILL.md).

## Review & Audit Rubric

In review, verify every item and report failures as findings:
1. **Above-the-Fold Clarity:** value prop, target audience, and primary CTA visible without scrolling on mobile and desktop.
2. **Message & Preset Fidelity:** section order, copy, and offer stack match the Worker's plan in the PR body, the Intent, and the chosen preset.
3. **Integrity Gate:** zero fabricated scarcity, zero fake testimonials/logos/metrics, zero unverified superlatives or AI-tell filler.
4. **Visual Token Respect:** uses the project's tokens or the visual direction in the Intent; primary CTA stands out cleanly.
5. **Technical / CWV / A11y:** proper image dimensions, semantic headings, contrast, keyboard focus, reduced-motion, no horizontal overflow, clipped text, broken badges or misalignment in any language or width.
6. **SEO & Tracking:** metadata, canonical, OG tags, and conversion event triggers wired cleanly without blocking LCP.

## Attributions (MIT License)

Adapted from the following MIT-licensed repositories (full MIT terms apply per upstream repository):
- [coreyhaines31/marketingskills](https://github.com/coreyhaines31/marketingskills) (`cro`, `copywriting`, `copy-editing`, `offers`, `conversion-tracking`) — MIT
- [mbfinotti/advertising-skills](https://github.com/mbfinotti/advertising-skills) (`paid-landing-page-audit`) — MIT
- [mengto/skills](https://github.com/mengto/skills) (`landing-page`) — MIT
- [onewave-ai/claude-skills](https://github.com/onewave-ai/claude-skills) (`landing-page-copywriter`, `claude-landing-composer`) — MIT
- [wondelai/skills](https://github.com/wondelai/skills) (`conversion-optimization`, `storybrand-messaging`) — MIT
- [yashaiguy-dev/sales-page-copywriting-skill](https://github.com/yashaiguy-dev/sales-page-copywriting-skill) (`sales-page-copywriting`) — MIT
- [coleschaffer/copywritingskills-rmbc](https://github.com/coleschaffer/copywritingskills-rmbc) (`lander-copy`, `vsl-script`, `offer-stack`) — MIT
- [dmend3z/tribo-skills](https://github.com/dmend3z/tribo-skills) (`vsl-script-writing`, `constructing-landing-pages`) — MIT
- [nutlope/hallmark](https://github.com/nutlope/hallmark) (`hallmark`) — MIT
- [addyosmani/web-quality-skills](https://github.com/addyosmani/web-quality-skills) (`core-web-vitals`, `seo`, `accessibility`) — MIT
