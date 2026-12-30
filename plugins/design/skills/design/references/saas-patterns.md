# SaaS patterns

Starting points for common surfaces. What the product already does comes first.

| Surface | Desktop | Mobile | Details |
|---|---|---|---|
| **Dashboard** | Key numbers, then charts, then activity | Numbers in 2 columns, full-width charts | At most 4 key numbers: value first, then label and trend. Lines for trends, bars for comparisons |
| **Settings** | Section navigation beside the forms | Accordion or tabs, sticky save bar | Warn about unsaved changes. Dangerous actions last, with confirmation |
| **Billing** | About 3 plans side by side, one highlighted | Stacked plans, invoices as cards | Monthly/annual switch. Usage as `current / limit`, with warnings near the limit. Flow: plan, payment, confirmation, success |
| **Onboarding** | Stepper or checklist | One step per screen | At most 5 steps, leading to a first useful action. At most 3 tooltips, easy to dismiss |
| **Data table** | Filters, table, pagination | Cards, or scroll inside the table with a fixed first column | Search, active filters as chips, bulk actions on selection, row actions on the right |
| **Sign-in and sign-up** | Short form, centered or split | Centered, logo on top | Password recovery and the link to the other form always visible. One-time code with resend |
| **Workspace** | Member list with role and actions | Cards | Invite by email and role, pending invites listed, current workspace clear in the switcher |
| **Navigation** | Collapsible sidebar, or a top bar | Up to 5 items at the bottom, or a menu | Active item visible, not only by color. Breadcrumbs in deep structures |

## Forms

- Label above the field; the placeholder is an example, never the label. Mark optional fields, or explain the required mark.
- Validate when leaving the field, then on each change after the first error. Show the error next to the field.
- One column by default. Split into steps beyond about 7 fields.
- Main action at the end of the form; on mobile, a sticky bar that respects the safe area. Show the draft status when a long form saves by itself.

## Dialogs

- For short, focused tasks. On mobile, prefer a bottom sheet.
- Title and close button, scrollable content, actions at the end.
- Close with Esc and with the close button, keep the focus inside, and return it to the trigger on close. Do not lose typed data on an outside click.

## Feedback

- Success messages leave after 3 to 5 seconds. Errors stay until dismissed and offer a way to retry.
- Content loads with a skeleton, actions with a disabled button and an indicator, uploads with progress.
- Ask for confirmation only when the action is destructive or hard to undo.
