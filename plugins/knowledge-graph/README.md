# knowledge-graph plugin (engine: GitNexus)

Optional **code context** plugin, off by default. It indexes the target codebase into a knowledge graph (symbols, calls, dependencies, execution flows) with [GitNexus](https://github.com/abhigyanpatwari/GitNexus), and lets the Tech Lead and the Worker look up dependency and impact maps before editing. The index lives **outside** the target repository.

GitNexus is not bundled or installed by Add Flow. License note: GitNexus is PolyForm Noncommercial; commercial use needs a license from its authors. When it is not installed, or its license does not fit the project's use, the recommended choice is `wiki-only`.

## Zero-footprint storage

Verified with GitNexus **1.6.12** on Linux:

- By default, `gitnexus analyze` stores the index in `.gitnexus/` **inside** the repository. Without `--index-only` it also writes `AGENTS.md`, `CLAUDE.md` and skills under `.claude/skills/`. Never run it that way on a target repository.
- `GITNEXUS_STORAGE_PATH=<dir>` puts the whole index in one external directory. With `--index-only`, nothing is written into the working tree: `git status --porcelain --ignored` stays empty.
- GitNexus records the resolved storage path in its global registry (`~/.gitnexus/registry.json`), so later `status` and query commands find the external index without the variable.
- **Caveat:** every `analyze` appends the line `.gitnexus/` to the repository's local exclude file, `.git/info/exclude` (shared by all worktrees of the repository). It is never committed and never shows in `git status`, but it is a change inside the target's `.git`. Save that file before `analyze` and restore it after, as below. Queries and `status` do not touch it.

`<repo>` is the target repository's directory name. `<target-repo>` is the main checkout of the target.

```bash
CACHE="$HOME/.add-flow/cache/<repo>"
EX="$(git -C <target-repo> rev-parse --path-format=absolute --git-path info/exclude)"
mkdir -p "$CACHE"
[ -f "$EX" ] && cp "$EX" "$EX.add-flow.bak"
GITNEXUS_STORAGE_PATH="$CACHE" gitnexus analyze --index-only <target-repo>
if [ -f "$EX.add-flow.bak" ]; then mv "$EX.add-flow.bak" "$EX"; fi
git -C <target-repo> status --porcelain --ignored   # must be empty
```

Use an absolute path for `GITNEXUS_STORAGE_PATH`. Do not use `gitnexus setup`, `--skills`, `--self-commit` or `analyze --watch` on a target repository.

## When the Tech Lead builds or refreshes the index

Only when the plugin is enabled for the project and `gitnexus` is installed:

1. **Onboarding:** build the index once, from the target checkout on the base branch.
2. **Before launching the Worker:** run `gitnexus status` in the target checkout. Refresh (same command as above, after `git fetch`) when there is no index, or when the status is not up to date because merged changes touched code structure (new, moved or removed files, modules, symbols or dependencies). Skip the refresh for docs-only or trivial changes. Update the base index with work from the `epic/<slug>` branch only after the final merge.
3. **Optional, per worktree:** a linked worktree is a separate repository path to GitNexus. To index the Worker's own branch, give it its own slot, never the base slot (reusing the base slot fails with `Storage path is in state "foreign"`):

   ```bash
   GITNEXUS_STORAGE_PATH="$HOME/.add-flow/cache/<repo>/wt-<id>-<slug>" gitnexus analyze --index-only ../<target-repo>-wt/<id>-<slug>
   ```

   Apply the same exclude save/restore, then restore the exclude file.
4. **Cleanup:** when starting the next item, for a PR confirmed as merged on GitHub, or immediately when the item is canceled, drop the worktree slot: `gitnexus remove <absolute worktree path> --force`. This deletes that slot and its registry entry and leaves the base index alone.

## How the Tech Lead and the Worker query it

Query it when the change touches several files or shared symbols (used by other modules). Skip it for trivial fixes, such as copy, styling or a local fix in one file.

Run from the target checkout, or from the worktree with `-r` pointing at the indexed path. Pass `-r <absolute path>`: a worktree index is registered under the same name as the base repository, so `-r <name>` can be ambiguous.

| Question | Command |
|---|---|
| Is the index fresh? | `gitnexus status` |
| Which flows relate to a concept? | `gitnexus query "<concept>" -r <indexed-path>` |
| Who calls this symbol, and what does it call? | `gitnexus context <symbol> -r <indexed-path>` |
| What breaks if I change this symbol? | `gitnexus impact <symbol> --direction upstream -r <indexed-path>` |
| What does this symbol depend on? | `gitnexus impact <symbol> --direction downstream -r <indexed-path>` |
| Which symbols and flows does a diff touch? | `gitnexus detect-changes --scope compare --base-ref origin/main -r <indexed-path>` |

- **Tech Lead:** before launching the Worker, query the symbols and files named in the Intent and add a short impact note (affected callers, flows, modules) to the Worker prompt. Use the same map when validating the diff.
- **Worker:** when the prompt lists the graph as active, before editing check `context` / `impact` for the symbols it will change. `detect-changes` on the worktree's own diff needs the worktree slot from step 3; against the base index it does not see symbols that exist only on the branch.
- Graph answers are hints. Acceptance is still judged against the real code, diff and CI.
- If the LadybugDB full-text extension is unavailable, keyword `query` returns no matches while `context`, `impact` and `detect-changes` still work. Prefer symbol lookups in that case.

The same tools are available over MCP (`gitnexus mcp`) when the project's agent is configured for it. The CLI is enough for this plugin.

## Fallback when GitNexus is not installed

```bash
command -v gitnexus >/dev/null 2>&1 || echo "add-flow: gitnexus not installed; continuing without the knowledge-graph plugin" >&2
```

Warn once per item, then continue with the normal flow: read the code directly. A missing or failing index never blocks an item, and the plugin never installs GitNexus into the target repository.
