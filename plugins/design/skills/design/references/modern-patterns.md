# Modern patterns

## Choosing an interaction

| Need | Pattern |
|---|---|
| Quick, reversible toggle | Optimistic update |
| Many actions in the product | Command palette |
| Frequent edit of one short field | Inline editing |
| Reorder or move | Drag and drop |
| Act on several items | Multiple selection with an action bar |
| Explore a feed | Continuous loading |
| Find a specific item | Pagination |
| Browse a gallery | "Load more" button |

- **Optimistic update:** the screen changes at once and goes back, with a message, if the request fails. Never for payments, uploads or forms that need confirmation.
- **Command palette:** worth it from about 10 actions. Tolerant search, recent items, groups, visible shortcuts, full keyboard use. It never replaces the navigation.
- **Inline editing:** show that the text is editable, on touch too. Enter saves, Esc cancels, and the saving state is visible.
- **Drag and drop:** clear drop areas, and always a keyboard and touch alternative.
- **Multiple selection:** number of selected items, actions in a bar that stays visible, and a clear way to cancel.
- **Continuous loading:** keep the position when the user comes back, and keep the footer reachable.

## Visual treatments

Use them only when they serve the product's direction.

- **Bento grid:** cells of up to 4 sizes, where size follows importance. One column on mobile.
- **Glass effect:** overlays and highlights over images. Never under small or long text.
- **Mesh gradient:** brand colors at low opacity, behind the content.
- **Shadows:** soft and tinted with the surface color, instead of pure black.
- **Dark theme:** when the product has one, design both themes and check the contrast in each. It is not an inversion of the light theme.

## Response times

| Duration | Feedback |
|---|---|
| Up to 100 ms | None: it feels instant |
| 100 to 500 ms | Subtle: pressed or disabled button |
| 500 ms to 2 s | Skeleton or indicator |
| 2 to 10 s | Progress with a message |
| More than 10 s | Work in the background and a notice at the end |

## Perceived performance

- Show the page structure first, then the main content, then the rest. Load content below the fold and heavy media later.
- The skeleton has the shape of the final content, so nothing moves when it arrives. Reserve the space of images.
- Load the next likely screen early when it is cheap.
- Buttons have visible states: normal, hover, focus, pressed, loading, disabled, success and error.
