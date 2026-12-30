# knowledge-graph plugin (engine: GitNexus or Graphify)

Optional **code context** plugin, off by default. It indexes the target codebase into a knowledge graph (symbols, calls, dependencies, execution flows) with [GitNexus](https://github.com/abhigyanpatwari/GitNexus) or [Graphify](https://github.com/Graphify-Labs/graphify), and lets the Tech Lead and the Worker look up dependency and impact maps before editing. The index lives **outside** the target repository.

Neither tool is bundled or installed by Add Flow. Each project uses one at a time, saved in `pm.preferences.context_plugins`:

| Tool | Saved value | License | Instructions |
|---|---|---|---|
| GitNexus | `knowledge-graph-and-wiki` | PolyForm Noncommercial; commercial use needs a license from its authors | the sections from here to [Graphify](#graphify) |
| Graphify | `graphify-and-wiki` | [Apache-2.0](https://github.com/Graphify-Labs/graphify/blob/ceb04c798b4043608bfa890b1eb2483cd0abc16f/LICENSE); commercial use allowed | only [Graphify](#graphify) |

The PM recommends one of them or `wiki-only` in the [plugin proposal](../../roles/pm/SKILL.md#project-onboarding-first-setup).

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

## Graphify

Only when the project saved `graphify-and-wiki`. The `graphify` commands below were tested with version **0.9.139** on Linux; Windows and macOS were not tested.

The user installs it if they want it, from the official `graphifyy` package (Python 3.11.5 to 3.14), for example with `uv tool install graphifyy`.

### Rules

- **Local CLI, code only.** Always set `GRAPHIFY_BACKEND=none` and pass `--code-only`: otherwise `extract` can pick an AI provider from the API keys on the machine. Never use the hosted Graphify (`api.graphify.com`) or an MCP server.
- **Index outside the repository.** Always set `GRAPHIFY_OUT` to an absolute path in the cache. Without it, Graphify writes `graphify-out/` inside the repository.
- **No integration.** Never run `graphify install` or `graphify hook install` unless the user asks: they set up the assistant integration and the hooks.

### Build and refresh (Tech Lead only)

The same command builds and refreshes, including new and deleted symbols. It reads the files in the checkout, so first bring the checkout to the merged base: `git fetch` alone does not update them.

```bash
export GRAPHIFY_BACKEND=none
export GRAPHIFY_OUT="$HOME/.add-flow/cache/<repo>/graphify"
mkdir -p "$GRAPHIFY_OUT"
graphify extract <target-repo> --code-only &&
  git -C <target-repo> rev-parse HEAD > "$GRAPHIFY_OUT/add-flow-commit"
git -C <target-repo> status --porcelain --ignored   # must show nothing new
```

1. **Onboarding:** build the index once, from the target checkout on the base branch.
2. **Before launching the Worker:** Graphify has no direct equivalent of `gitnexus status`, so compare the saved commit with the updated checkout: `git -C <target-repo> diff --name-status "$(cat "$GRAPHIFY_OUT/add-flow-commit")" HEAD`. Refresh when there is no index or saved commit, or when that diff touched code structure (new, moved or removed files, modules, symbols or dependencies). Skip the refresh for docs-only or trivial changes. Update the base index with work from the `epic/<slug>` branch only after the final merge.
3. **Optional, per worktree:** to index the Worker's own branch, run the same commands on the worktree path with its own folder, never the base one: `GRAPHIFY_OUT="$HOME/.add-flow/cache/<repo>/wt-<id>-<slug>-graphify"`. Set `GRAPHIFY_OUT` back to the base folder afterwards. When the Worker should use this index, give its `graph.json` path in the `Context plugins:` line and set `GRAPHIFY_OUT` to its folder before the Worker command, instead of the base ones.
4. **Cleanup:** when starting the next item, for a PR confirmed as merged on GitHub, or immediately when the item is canceled, delete only that worktree folder: `rm -rf "$HOME/.add-flow/cache/<repo>/wt-<id>-<slug>-graphify"`. The base index stays.

### Queries (Tech Lead and Worker)

Query it when the change touches several files or shared symbols; skip it for trivial fixes. Keep `GRAPHIFY_OUT` and `GRAPHIFY_BACKEND` set, and pass the absolute path of the graph as `<graph>`, for example `/home/acme/.add-flow/cache/shop/graphify/graph.json`.

| Question | Command |
|---|---|
| Which code relates to a concept? | `graphify query "<concept>" --graph <graph>` |
| Who calls this symbol? | `graphify callers <symbol> --graph <graph> --depth 2` |
| What does this symbol depend on? | `graphify callees <symbol> --graph <graph>` |
| What breaks if I change this symbol? | `graphify affected <symbol> --graph <graph>` |
| What is this symbol? | `graphify explain "<symbol>" --graph <graph>` |
| How are two symbols connected? | `graphify path "<from>" "<to>" --graph <graph>` |

- **Tech Lead:** before launching the Worker, query the symbols and files named in the Intent and add a short impact note to the Worker prompt, for example `Active graph: Graphify. Changing save_order affects create_order (orders.py:8) and, through it, checkout (api.py:4). Check in the code.` Graphify has no direct equivalent of `gitnexus detect-changes`: to validate a diff, read the real diff and query the symbols it changes.
- **Worker:** when the prompt lists Graphify, before editing check `callers`, `callees` and `affected` for the symbols it will change. Run only the queries above, never `extract`, `update` or any other command that writes. The base index does not have symbols that exist only on the branch.
- Graph answers are hints. Acceptance is still judged against the real code, diff and CI.

### Fallback when Graphify is missing or fails

```bash
command -v graphify >/dev/null 2>&1 || echo "add-flow: graphify not installed; continuing without the knowledge-graph plugin" >&2
```

Warn once per item, leave the graph out of the Worker prompt and read the code directly. Do not switch to GitNexus and do not install anything. A missing or failing index never blocks an item.
