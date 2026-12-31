# Execution specialists

The execution layer is made of disposable coding sessions. Each card is done by **one** execution specialist, chosen by the Tech Lead. Every specialist that implements a card runs with the Worker contract ([`roles/worker/SKILL.md`](../worker/SKILL.md)); a specialist other than `development` only adds a focus on top of it. The exception is `code-review`: it does not implement cards, and reviews the delivered PR in a separate read-only session.

## Built-in specialists

| Specialist | Description | Instructions |
|---|---|---|
| `development` *(default)* | Any code change: features, fixes, refactors, scripts, docs and infrastructure. Use it when there is no reason to pick another | The Worker contract alone: [`roles/worker/SKILL.md`](../worker/SKILL.md) |
| `front-end` | Cards whose main work is the interface: screens, components, layout, styling and responsiveness | The Worker contract + [`front-end.md`](front-end.md) |
| `code-review` | Independent [technical review](../tech-lead/SKILL.md#technical-review) of the PR another specialist delivered. Never chosen for a card, and not used when the team has a [Code Reviewer](../code-reviewer/SKILL.md) | [`code-review.md`](code-review.md) alone, without the Worker contract |

## Your own specialists

Add one Markdown file per specialist on the machine and user that run the Tech Lead's work, in the project's folder ([`contracts/settings.md`](../../contracts/settings.md#where-the-settings-live)):

```text
~/.add-flow/projects/<project>/specialists/<name>.md
```

```markdown
---
name: backend
description: "Cards whose main work is the API, the database schema or background jobs"
---

What this specialist pays attention to, in a few lines.
```

- The file name is the specialist's name. The Tech Lead chooses by `description`; without one, it uses the first paragraph of the file.
- `<name>` matches `^[a-z0-9][a-z0-9-]*$`. The names `development`, `front-end` and `code-review` are reserved.
- **WHEN** a file has an invalid or reserved name, **THEN** the Tech Lead ignores it and tells the PM.
- The files belong to the user: installing again, updating and uninstalling Add Flow keep them. Never put them in the target repository, and never put tokens or secrets in them.
- No folder or no files means only the built-in specialists are available, and nothing else changes.

One way to list them, applying the naming rule:

```bash
for f in "$HOME/.add-flow/projects/<project>/specialists"/*; do
  [ -e "$f" ] || continue
  file="$(basename "$f")"
  if [ -f "$f" ] && printf '%s\n' "$file" | LC_ALL=C grep -Eq '^[a-z0-9][a-z0-9-]*\.md$' &&
    ! printf '%s\n' "$file" | grep -Eq '^(development|front-end|code-review)\.md$'; then
    echo "available: ${file%.md}"
  else
    echo "ignored: $file"
  fi
done
```

## Selection rule

1. Compare the card's Intent with the description of each available specialist, built-in (except `code-review`) and user.
2. Pick the single one that best fits the card's main work. With no clear reason for another, pick `development`.
3. Keep the same specialist for the whole card, including fix cycles and new sessions.
4. Name it in the review notice, with the harness and the model used, for example `Specialist: front-end · harness claude-code · model opus, effort low (cost-effective tier)`.

## Model

Every specialist that implements a card, built-in or yours, uses the cost-effective tier of the Worker harness, unless the user asked for another model for it (`tech-lead.models`). `code-review` uses the strong tier. See [`contracts/models.md`](../../contracts/models.md).

## Focus rule

- `development`: the session receives the Worker contract, as always, and nothing else.
- `code-review`: not a focus. Its session receives only its own reviewer instructions.
- Any other specialist: the session receives the Worker contract **and** the specialist's file as a focus complement, placed in the prompt as described in the harness ([`claude-code`](../../harnesses/claude-code.md#specialist-focus), [`antigravity`](../../harnesses/antigravity.md#specialist-focus), [`codex`](../../harnesses/codex.md#what-to-add-to-the-prompt-and-the-permissions)).
- On any conflict, the Worker contract wins: its guardrails, the `noreply` rule, the evidence rules, the fix-cycle cap and the result format are the same for every specialist that implements a card.
- Plugin skills listed in the Intent's `Skills:` field (for example `landing-pages/<preset>` or `video`) are applied by the chosen specialist, whichever it is, with the same rules. They are not specialists.
