# wiki plugin (architectural memory, OpenWiki-style)

Optional **code context** plugin, off by default. It keeps a small architectural memory of the target project **outside** the target repository, so the PM, the Tech Lead and the Worker share the same picture of architecture, modules, conventions and decisions.

## Storage

Default: lean Markdown in an external local folder, one per target repository:

```
~/.agent-add/wikis/<repo>/
  architecture.md   system shape, layers, boundaries, data and integration flow
  modules.md        modules/packages, responsibilities, dependencies between them
  conventions.md    naming, structure, testing, commit and PR conventions
  decisions.md      dated architecture decisions and their reasons
```

`<repo>` is the target repository's directory name. Start each file from its template in [`templates/`](templates/):

```bash
mkdir -p ~/.agent-add/wikis/<repo>
for f in architecture modules conventions decisions; do
  [ -f ~/.agent-add/wikis/<repo>/$f.md ] || cp <agent-add>/plugins/wiki/templates/$f.md ~/.agent-add/wikis/<repo>/$f.md
done
```

Keep each file short. Link to code paths instead of copying code. Never store secrets.

### Optional Notion mirror

When the project uses Notion, the same four documents may be mirrored to Notion pages (one page per file, or one page with four sections) under a parent page recorded in the project's settings (optional `pm.wiki.notion_parent_page`). The local folder stays the working copy. Sync after each wiki update, and never write the wiki into the target repository.

## When to update

- **Onboarding:** generate the four files once, when the project starts using Agent ADD.
- **After merge, only when a PR changed architecture, modules or conventions.** Never on every small PR. Bug fixes, copy changes, tests and local refactors that keep the structure do not trigger an update.
- The Tech Lead owns the update. When starting the next item, the Tech Lead checks only its PRs whose worktrees are still in place and, before removing those worktrees, updates the wiki from the merged `main` only if a merged PR changed architecture, modules or conventions. For work merged into an `epic/<slug>` branch, skip the individual cards and update the wiki once, from the final PR after it is merged. It is a documentation change outside the target repository, so it needs no Worker run.

## `wiki_update_needed` in the result

[`contracts/result.schema.json`](../../contracts/result.schema.json) has an optional boolean `wiki_update_needed`. It is **not** in `required`, so results without it stay valid.

- The Worker sets `"wiki_update_needed": true` when its change altered architecture, modules or conventions, and `false` otherwise. It may omit the field.
- In that pre-cleanup update, the Tech Lead updates the wiki when the field is `true`, or when the merged diff changed architecture, modules or conventions even if the field is absent or `false`. The diff decides; the field is a hint.
- A missing field means "not reported", not "no update needed".

## Reading the wiki

When the plugin is enabled, the Tech Lead reads the wiki while planning the worktree and the Worker prompt, and the Worker reads it before editing. The wiki is context, not a source of truth: the real code and the Intent win when they disagree, and the disagreement is worth fixing in the wiki.
