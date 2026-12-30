---
name: front-end
description: "Cards whose main work is the interface: screens, components, layout, styling and responsiveness"
---

# Front-end focus

This complements the Worker contract and never replaces it. On any conflict, the Worker contract wins.

- **Interface:** reuse the project's existing components, design tokens and patterns before creating new ones. Cover the states the change can reach: loading, empty, error, disabled, hover and focus.
- **Layout:** check alignment, spacing, hierarchy and overflow with realistic content, including long text. Follow the design or spec referenced in the Intent.
- **Responsiveness:** check the affected screens at phone, tablet and desktop widths, with no horizontal scroll or clipped content, unless the Intent limits the sizes.
- **Accessibility basics:** semantic elements, labels, keyboard use and readable contrast.
- **Approved mock:** when the prompt names one, it is the reference for the screens. Report any difference and why.
- **Design plugin (optional):** when the prompt has a `Design plugin:` line (project setting `pm.plugins.design`), read `~/.add-flow/plugins/design/skills/design/SKILL.md` and the references the card needs ([`plugins/design`](../../plugins/design/README.md)). Without that line, this focus is enough.
- **Evidence:** say in the matching criteria which screens and widths you checked. Screenshots follow the Worker contract and the Tech Lead's prompt, with no extra rule here.

Stay within the Intent: do not redesign what it does not ask for.
