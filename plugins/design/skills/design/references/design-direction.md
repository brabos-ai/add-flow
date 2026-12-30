# Design direction

For a new product or a new area. In an existing product, the direction is already set: follow it and use this file only to name it.

## Before drawing

| Question | It drives |
|---|---|
| What action must this interface enable? | Layout hierarchy |
| Is it persuasive, functional or exploratory? | Tone |
| What should the user feel? | Visual language |
| What must be noticed first? | Focus of the screen |

## Tone

Choose one dominant tone and blend at most two.

| Tone | Characteristics | Fits |
|---|---|---|
| Minimal clean | White space, subtle borders, muted palette | Productivity, enterprise |
| Editorial | Strong typography, asymmetry | Content, portfolios |
| Refined luxury | Rich contrast, serif accents, generous spacing | Premium products, finance |
| Industrial utilitarian | Functional, monospace accents | Developer tools, monitoring |
| Playful | Rounded corners, vivid accents, illustrations | Consumer apps, onboarding |
| Data-dense | Compact spacing, small type | Dashboards, admin, trading |

Good blends: minimal + data-dense, luxury + editorial, industrial + data-dense, playful + minimal. Avoid playful + industrial, luxury + data-dense and editorial + industrial.

## Anchor

One visual element that makes the product recognizable without its logo: a color signature, a typographic rhythm, a spatial pattern, an interaction or a layout motif. If there is none, the design is generic.

## Quality score

Score each dimension from 1 to 5:

- **Impact:** 1 template look, 3 intentional but conventional, 5 memorable.
- **Fit:** 1 wrong for the audience, 3 appropriate, 5 strengthens the product's identity.
- **Feasibility:** 1 needs a custom engine, 3 standard tools with effort, 5 natural for the product's stack.
- **Performance:** 1 heavy animation and assets, 3 acceptable with care, 5 fast by default.
- **Consistency risk:** 1 easy to repeat on many screens, 3 needs discipline, 5 a one-off.

`score = impact + fit + feasibility + performance − consistency risk`

12 or more: go ahead. 8 to 11: go ahead and watch consistency. 4 to 7: reduce the visual scope. 3 or less: rethink the direction.

## Execution

- **Typography:** one expressive display font and one restrained body font. Structure comes from scale, rhythm and contrast.
- **Color:** one dominant color story, one accent and one neutral system. About 60% neutral, 30% surfaces, 10% accent. Check every theme the product has.
- **Space:** one spacing scale, for example 4, 8, 12, 16, 24, 32, 48. White space is part of the design; break the grid only on purpose.
- **Motion:** few, purposeful movements of 200 to 400 ms. Always respect `prefers-reduced-motion`.

## Signs of a generic design

Untouched default components, purple gradients on white, identical symmetrical sections, decoration without a purpose, three or more tones mixed.
