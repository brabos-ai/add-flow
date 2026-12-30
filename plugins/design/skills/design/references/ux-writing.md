# UX writing

Write in the product's language and tone. The examples are in English; keep the idea, not the words.

## Principles

| Principle | Yes | No |
|---|---|---|
| Concise | Save | Click here to save your changes |
| Active | Email sent | Your email has been sent |
| Human | We couldn't load the page | Error 500 |
| Specific | Create project | Submit |

Use the present tense and sentence case. Avoid jargon, double negatives, all caps and exclamation marks. Use one name for each thing across the product.

## Buttons and links

- A verb plus the object when the context is not obvious: "Create project", "Send invite".
- The confirmation button repeats the action: "Delete project", never "OK" or "Yes".
- Link text says where it goes, never "click here".
- While working: "Saving…", "Uploading 3 of 5 files…".

## Errors

What happened, why when it helps, and what to do.

| No | Yes |
|---|---|
| Invalid input | Enter an email like name@example.com |
| Request failed | We couldn't save your changes. Check your connection and try again |
| Forbidden | You don't have access to this project. Ask its owner |

Never blame the user, show internal codes as the message, or reveal private information, such as whether an account exists in a sign-in flow.

## Empty states

Say what is missing, why it matters and the next step.

| Situation | Example |
|---|---|
| First use | "Create your first project" · "Projects keep your team's work in one place." · **Create project** |
| No results | "No results for 'invoice'" · "Try another word or clear the filters." · **Clear filters** |
| No permission | "You can't view this page" · "Ask the workspace owner for access." · **Go back** |

## Confirmations

Title with the action and the object, then the real consequence: "Delete 'Website'? Its 12 files will be deleted. This can't be undone." Buttons: "Delete project" and "Cancel". When the action itself is a cancellation, use "Keep plan" instead of "Cancel".

## Forms

- **Label:** short noun, "Full name". **Placeholder:** an example, never essential information. **Help:** the rule before the error, "At least 8 characters".
- Tooltips only for extra context. Nothing essential, because they do not work well on touch.

## Success

Say what happened: "Changes saved", "Invite sent to ana@example.com". Celebrate only real milestones.

## Accessibility

- Icon-only buttons need a name that says the action. Decorative images have empty alternative text; informative ones say what they show.
- Errors are linked to their field and announced. Never depend only on color.

## Translation

- Use complete sentences with variables; never join pieces of text. Handle plurals, dates, numbers and currency by locale.
- No idioms and no text inside images.
- Leave room: a translation can be 30% longer or more. Check buttons, tabs, badges and table headers in every language.
