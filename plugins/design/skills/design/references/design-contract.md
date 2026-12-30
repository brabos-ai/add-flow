# Design contract

What a screen commits to, so that the delivery can be compared with it. Keep it next to the mock, only for the screens of the card.

## Screen structure

For each screen, list the regions in reading order. Structure only: appearance is in the mock.

| Region | Order | Width (mobile / desktop) | Component | Contains | Primary action |
|---|---|---|---|---|---|
| header | 1 | full / full | `PageHeader` | title, filter menu | |
| content | 2 | full / 8 columns | `NotificationList` | `NotificationCard` | mark all as read |

Name components that really exist in the product. Mark a component as `new` when it does not exist, and say what it is made of. Never invent a library.

## Dimensions

Include a line only when it can be checked with the method in this table.

| Dimension | Declares | How to check |
|---|---|---|
| Spacing scale | Permitted steps | Computed gap, margin and padding |
| Tokens | Permitted color and type tokens | Computed styles, never sampled pixels |
| Type scale | Size and weight per role | Computed font size and weight |
| Grid | Maximum width, gutters and columns per width | Computed container width and column count |
| Touch target | For example 44 px | Accessibility tool or measured size |
| Contrast | WCAG level | Accessibility tool |
| Responsive behavior | How each screen rearranges per width | Screenshot |
| Required states | Which of loading, empty, error and success exist | One screenshot per state |
| Primary actions | Normally 1 per screen | Screenshot |
| Visual hierarchy | Intended reading order | Screenshot |
| Optical alignment | Baselines, icon and label pairs | Screenshot |

**Inherit, do not invent.** Take the values from the product's design system and list only this card's commitments and justified deviations. When a value is not defined in the product, write `unknown: <why>`.
