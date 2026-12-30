---
name: design
description: "UX/UI references for proposing, building and reviewing product screens: critique rubric, UX laws, UX writing, SaaS and modern patterns, design direction and design contract. Used by the designer and the front-end specialist when the project enables the design plugin."
---

# Design

Read only the references the card needs.

| Reference | Read it when |
|---|---|
| [`design-direction.md`](references/design-direction.md) | Setting the look of a new product or a new area |
| [`design-contract.md`](references/design-contract.md) | Stating what a screen commits to, so it can be checked later |
| [`saas-patterns.md`](references/saas-patterns.md) | The screen is a common surface: dashboard, settings, billing, table, form, sign-in |
| [`modern-patterns.md`](references/modern-patterns.md) | Choosing an interaction, a visual treatment or a loading strategy |
| [`ux-laws.md`](references/ux-laws.md) | Deciding hierarchy, grouping and how much to show |
| [`ux-writing.md`](references/ux-writing.md) | Writing labels, errors, empty states and confirmations |
| [`critique-rubric.md`](references/critique-rubric.md) | Critiquing a mock or a delivery, after it is done |

## Order of precedence

1. The role contract, the Intent and the approved mock.
2. The product's own design system, components and conventions.
3. These references. They suggest; they never justify a redesign the Intent does not ask for.

## Always

- **Mobile first:** design from the narrowest width up. No horizontal scroll; touch targets of at least 44 × 44 px, 8 px apart; input text of at least 16 px.
- **States:** loading, empty, error and success for every screen that can reach them.
- **Accessibility:** WCAG AA contrast (4.5:1 for text, 3:1 for large text and UI elements), visible focus, logical tab order, labeled inputs, full keyboard use, and respect for `prefers-reduced-motion`.
- **One primary action** per screen.
- **Realistic content:** long names, large numbers and the longest language, never lorem ipsum.
