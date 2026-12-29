#!/usr/bin/env bash
# Agent ADD user-level installer (Linux/macOS).
# Installs the kit into ~/.agent-add/ and links the Worker skill and the 3 core subagents into the provider.
# Never touches a target project repository. Never removes ~/.agent-add/cache, ~/.agent-add/wikis or ~/.agent-add/projects.
set -euo pipefail

DEFAULT_REPO="https://github.com/brabos-ai/agent-add.git"
KIT_ITEMS=(README.md LICENSE roles contracts harnesses plugins bot-factory install.sh install.ps1 subagents)
SUBAGENTS=(explorer reviewer implementer)
SKILL_NAME="agent-add-worker"

DEST="$HOME/.agent-add"
FROM=""
PROVIDER="claude"
REPO="${AGENT_ADD_REPO:-$DEFAULT_REPO}"
REPO_EXPLICIT=0
if [ -n "${AGENT_ADD_REPO:-}" ]; then REPO_EXPLICIT=1; fi
REF="${AGENT_ADD_REF:-}"
UNINSTALL=0
CHECK_UPDATE=0
UPDATE=0
TMP=""

usage() {
  cat <<'EOF'
Usage: install.sh [--from <dir>] [--repo <url>] [--ref <ref>] [--provider <name>] [--uninstall] [--check-update] [--update]

  --from <dir>        Install from a local checkout (default: clone latest release tag, fallback to main)
  --repo <url>        Repository to clone (default: https://github.com/brabos-ai/agent-add.git, env AGENT_ADD_REPO)
  --ref <ref>         Tag, branch or commit SHA to install (default: latest vX.Y.Z release tag or main, env AGENT_ADD_REF)
  --provider <name>   Provider: claude, codex, antigravity, cursor, opencode, zcode (default: claude)
  --uninstall         Remove this provider's links (and the kit files if no other provider remains); keeps cache/, wikis/ and projects/
  --check-update      Report whether a newer release exists (changes nothing)
  --update            Update the kit and every installed provider to the latest release
  -h, --help          Show this help
EOF
}

die() { echo "install.sh: $*" >&2; exit 1; }

need_value() { [ $# -ge 2 ] && [ -n "$2" ] || die "$1 requires a value"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --from) need_value "$@"; FROM="$2"; shift 2 ;;
    --from=*) FROM="${1#*=}"; shift ;;
    --repo) need_value "$@"; REPO="$2"; REPO_EXPLICIT=1; shift 2 ;;
    --repo=*) REPO="${1#*=}"; REPO_EXPLICIT=1; shift ;;
    --ref) need_value "$@"; REF="$2"; shift 2 ;;
    --ref=*) REF="${1#*=}"; shift ;;
    --provider) need_value "$@"; PROVIDER="$2"; shift 2 ;;
    --provider=*) PROVIDER="${1#*=}"; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    --check-update) CHECK_UPDATE=1; shift ;;
    --update) UPDATE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
done

[ -n "$HOME" ] || die "HOME is not set"

AGENT_EXT="md"
case "$PROVIDER" in
  claude)
    LINK="$HOME/.claude/skills/$SKILL_NAME"
    AGENTS_DIR="$HOME/.claude/agents"
    ;;
  codex)
    LINK="$HOME/.agents/skills/$SKILL_NAME"
    AGENTS_DIR="$HOME/.codex/agents"
    AGENT_EXT="toml"
    ;;
  antigravity)
    LINK="$HOME/.gemini/config/skills/$SKILL_NAME"
    AGENTS_DIR="$HOME/.gemini/config/agents"
    ;;
  cursor)
    LINK="$HOME/.cursor/skills/$SKILL_NAME"
    AGENTS_DIR="$HOME/.cursor/agents"
    ;;
  opencode)
    LINK="$HOME/.config/opencode/skills/$SKILL_NAME"
    AGENTS_DIR="$HOME/.config/opencode/agents"
    ;;
  zcode)
    LINK="$HOME/.agents/skills/$SKILL_NAME"
    AGENTS_DIR="$HOME/.zcode/agents"
    ;;
  *)
    die "unknown provider '$PROVIDER'. Supported providers: claude, codex, antigravity, cursor, opencode, zcode"
    ;;
esac

TARGET="$DEST/roles/worker"

cleanup() { [ -n "$TMP" ] && rm -rf "$TMP"; return 0; }
trap cleanup EXIT

# Remove the provider link only if agent-add created it (a symlink to our Worker dir).
remove_link() {
  if [ -L "$LINK" ]; then
    if [ "$(readlink "$LINK")" = "$TARGET" ]; then
      rm -f "$LINK"
      echo "removed link $LINK"
    else
      echo "kept $LINK: symlink not created by agent-add (points to $(readlink "$LINK"))"
    fi
  elif [ -e "$LINK" ]; then
    echo "kept $LINK: not a symlink created by agent-add"
  fi
}

agent_link() { printf '%s' "$AGENTS_DIR/agent-add-$1.$AGENT_EXT"; }
agent_target() {
  if [ "$PROVIDER" = "claude" ]; then
    printf '%s' "$DEST/subagents/$1.md"
  else
    printf '%s' "$DEST/subagents/.rendered/$PROVIDER/agent-add-$1.$AGENT_EXT"
  fi
}

# Remove a subagent file only if agent-add created it (a symlink to our subagents dir).
remove_agent() {
  local link target
  link="$(agent_link "$1")"
  target="$(agent_target "$1")"
  if [ -L "$link" ]; then
    if [ "$(readlink "$link")" = "$target" ]; then
      rm -f "$link"
      echo "removed link $link"
    else
      echo "kept $link: symlink not created by agent-add (points to $(readlink "$link"))"
    fi
  elif [ -e "$link" ]; then
    echo "kept $link: not a symlink created by agent-add"
  fi
}

# Refuse before changing anything if a subagent path belongs to someone else.
check_agent() {
  local link target
  link="$(agent_link "$1")"
  target="$(agent_target "$1")"
  if [ -L "$link" ]; then
    if [ "$(readlink "$link")" != "$target" ]; then
      die "$link is a symlink to $(readlink "$link"), not created by agent-add; move it away and re-run"
    fi
  elif [ -e "$link" ]; then
    die "$link exists and is not a symlink; move it away and re-run"
  fi
}

# Translate canonical subagents/<name>.md into the native format for non-claude providers.
render_agent() {
  local name="$1"
  local provider="${2:-$PROVIDER}"
  local src="$DEST/subagents/$name.md"
  local out
  out="$(provider_agent_target "$provider" "$name")"
  mkdir -p "$(dirname "$out")"
  awk -v provider="$provider" '
    function unquote(s) {
      if (length(s) >= 2 && substr(s, 1, 1) == "\"" && substr(s, length(s), 1) == "\"") {
        s = substr(s, 2, length(s) - 2)
        gsub(/\\"/, "\"", s)
        gsub(/\\\\/, "\\", s)
      }
      return s
    }
    function esc_dq(s) {
      gsub(/\\/, "\\\\", s)
      gsub(/"/, "\\\"", s)
      return s
    }
    function esc_toml_ml(s) {
      gsub(/\\/, "\\\\", s)
      gsub(/"""/, "\\\"\\\"\\\"", s)
      if (length(s) > 0 && substr(s, length(s), 1) == "\"") {
        s = substr(s, 1, length(s) - 1) "\\\""
      }
      return s
    }
    BEGIN { state = 0; body = ""; body_started = 0; name = ""; desc = ""; tools = ""; ro_field = "" }
    {
      sub(/\r$/, "")
      if (NR == 1 && $0 == "---") { state = 1; next }
      if (state == 1) {
        if ($0 == "---") { state = 2; next }
        if ($0 ~ /^name:[ \t]*/) {
          v = $0; sub(/^name:[ \t]*/, "", v); name = unquote(v)
        } else if ($0 ~ /^description:[ \t]*/) {
          v = $0; sub(/^description:[ \t]*/, "", v); desc = unquote(v)
        } else if ($0 ~ /^tools:[ \t]*/) {
          v = $0; sub(/^tools:[ \t]*/, "", v); tools = v
        } else if ($0 ~ /^readonly:[ \t]*/) {
          v = $0; sub(/^readonly:[ \t]*/, "", v); ro_field = v
        }
        next
      }
      if (!body_started) {
        if ($0 == "") next
        body_started = 1
        body = $0
      } else {
        body = body "\n" $0
      }
    }
    END {
      is_ro = 0
      if (ro_field == "true") {
        is_ro = 1
      } else if (tools != "" && tools !~ /(^|[ ,])(Write|Edit|NotebookEdit|Bash)([ ,]|$)/) {
        is_ro = 1
      }
      declares_bash = (tools ~ /(^|[ ,])Bash([ ,]|$)/) ? 1 : 0

      if (provider == "codex") {
        printf "name = \"%s\"\n", esc_dq(name)
        printf "description = \"%s\"\n", esc_dq(desc)
        printf "developer_instructions = \"\"\"\n%s\n\"\"\"\n", esc_toml_ml(body)
      } else if (provider == "antigravity") {
        printf "---\nname: %s\ndescription: \"%s\"\n---\n\n%s\n", name, esc_dq(desc), body
      } else if (provider == "cursor") {
        printf "---\nname: %s\ndescription: \"%s\"\n", name, esc_dq(desc)
        if (is_ro) printf "readonly: true\n"
        printf "---\n\n%s\n", body
      } else if (provider == "opencode") {
        printf "---\ndescription: \"%s\"\nmode: subagent\n", esc_dq(desc)
        if (is_ro) {
          printf "permission:\n  edit: deny\n"
          if (!declares_bash) printf "  bash: deny\n"
          printf "  webfetch: allow\n"
        }
        printf "---\n\n%s\n", body
      } else if (provider == "zcode") {
        printf "---\nname: %s\ndescription: \"%s\"\n", name, esc_dq(desc)
        if (tools != "") printf "tools: %s\n", tools
        if (is_ro) printf "disallowedTools: Write, Edit, NotebookEdit\n"
        printf "---\n\n%s\n", body
      }
    }
  ' "$src" > "$out"
}

resolve_latest_tag() {
  local tags
  tags="$(git ls-remote --tags --refs "$REPO" 'v*' 2>/dev/null     | awk '{print $2}'     | sed 's|^refs/tags/||'     | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true)"
  if [ -n "$tags" ]; then
    printf '%s\n' "$tags" | sed 's/^v//' | sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1 | sed 's/^/v/'
  fi
}


ALL_PROVIDERS=(claude codex antigravity cursor opencode zcode)

provider_agents_dir() {
  case "$1" in
    claude) printf '%s' "$HOME/.claude/agents" ;;
    codex) printf '%s' "$HOME/.codex/agents" ;;
    antigravity) printf '%s' "$HOME/.gemini/config/agents" ;;
    cursor) printf '%s' "$HOME/.cursor/agents" ;;
    opencode) printf '%s' "$HOME/.config/opencode/agents" ;;
    zcode) printf '%s' "$HOME/.zcode/agents" ;;
  esac
}

provider_agent_ext() { if [ "$1" = "codex" ]; then printf 'toml'; else printf 'md'; fi; }

provider_agent_target() {
  if [ "$1" = "claude" ]; then
    printf '%s' "$DEST/subagents/$2.md"
  else
    printf '%s' "$DEST/subagents/.rendered/$1/agent-add-$2.$(provider_agent_ext "$1")"
  fi
}

# True if provider $1 still has at least one subagent link created by agent-add.
provider_installed() {
  local dir ext name link
  dir="$(provider_agents_dir "$1")"
  ext="$(provider_agent_ext "$1")"
  for name in "${SUBAGENTS[@]}"; do
    link="$dir/agent-add-$name.$ext"
    if [ -L "$link" ] && [ "$(readlink "$link")" = "$(provider_agent_target "$1" "$name")" ]; then
      return 0
    fi
  done
  return 1
}

# codex and zcode share ~/.agents/skills/agent-add-worker.
shared_skill_sibling() {
  case "$1" in
    codex) printf 'zcode' ;;
    zcode) printf 'codex' ;;
    *) printf '' ;;
  esac
}



# Local paths become absolute so a later check from another directory still finds them.
# scheme:// and scp-like git@host:path are left unchanged.
normalize_repo() {
  local r="$1" prefix
  case "$r" in
    *://*) printf '%s' "$r"; return ;;
    [A-Za-z]:[\\/]*) printf '%s' "$r"; return ;;
  esac
  # Git treats the URL as scp-like when a colon appears before the first slash.
  prefix="${r%%/*}"
  case "$prefix" in
    *:*) printf '%s' "$r"; return ;;
  esac
  case "$r" in
    /*) printf '%s' "$r" ;;
    *)
      if [ -d "$r" ]; then
        (cd "$r" && pwd)
      else
        printf '%s/%s' "$(pwd)" "$r"
      fi
      ;;
  esac
}

# Strip userinfo from non-ssh scheme URLs, including a token-only user.
# For ssh:// and git+ssh://, keep a bare user and drop only user:password.
sanitize_repo() {
  local r="$1" scheme rest authority userinfo hostpart path scheme_lc
  case "$r" in
    *://*) ;;
    *) printf '%s' "$r"; return ;;
  esac
  scheme="${r%%://*}"
  rest="${r#*://}"
  authority="${rest%%/*}"
  case "$authority" in
    *@*) ;;
    *) printf '%s' "$r"; return ;;
  esac
  userinfo="${authority%@*}"
  hostpart="${authority##*@}"
  path=""
  if [ "$rest" != "$authority" ]; then
    path="/${rest#*/}"
  fi
  scheme_lc="$(printf '%s' "$scheme" | tr 'A-Z' 'a-z')"
  case "$scheme_lc" in
    ssh|git+ssh)
      case "$userinfo" in
        *:*) printf '%s://%s%s' "$scheme" "$hostpart" "$path" ;;
        *) printf '%s' "$r" ;;
      esac
      ;;
    *)
      printf '%s://%s%s' "$scheme" "$hostpart" "$path"
      ;;
  esac
}

stored_repo() {
  local f="$DEST/REPO" line
  [ -f "$f" ] || return 0
  line="$(head -n 1 "$f" | tr -d '\r')"
  [ -n "$line" ] || return 0
  sanitize_repo "$line"
}

save_repo() {
  local saved
  if [ -n "$FROM" ]; then
    rm -f "$DEST/REPO"
    return 0
  fi
  saved="$(sanitize_repo "$(normalize_repo "$REPO")")"
  printf '%s\n' "$saved" > "$DEST/REPO"
}

# ---- Update check and update -------------------------------------------------

# Latest vX.Y.Z tag. Returns 2 when the remote cannot be reached (network failure).
latest_release_tag() {
  local raw tags
  if ! raw="$(git ls-remote --tags --refs "$REPO" 'v*' 2>/dev/null)"; then
    return 2
  fi
  tags="$(printf '%s\n' "$raw" | awk '{print $2}' | sed 's|^refs/tags/||' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' || true)"
  if [ -n "$tags" ]; then
    printf '%s\n' "$tags" | sed 's/^v//' | sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1 | sed 's/^/v/'
  fi
}

# True when version $1 (vX.Y.Z) is strictly newer than $2.
version_gt() {
  [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "${1#v}" "${2#v}" | sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1)" = "${1#v}" ]
}

installed_version_label() {
  [ -f "$DEST/VERSION" ] || die "no agent-add installation found ($DEST/VERSION is missing)"
  head -n 1 "$DEST/VERSION" | tr -d '\r'
}

# Prints the installed release tag, or nothing when the install is not from a release.
installed_release() {
  local first="${1%% *}"
  if printf '%s' "$first" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
    printf '%s' "$first"
  fi
}

set_provider_paths() {
  PROVIDER="$1"
  AGENT_EXT="md"
  case "$PROVIDER" in
    claude) LINK="$HOME/.claude/skills/$SKILL_NAME"; AGENTS_DIR="$HOME/.claude/agents" ;;
    codex) LINK="$HOME/.agents/skills/$SKILL_NAME"; AGENTS_DIR="$HOME/.codex/agents"; AGENT_EXT="toml" ;;
    antigravity) LINK="$HOME/.gemini/config/skills/$SKILL_NAME"; AGENTS_DIR="$HOME/.gemini/config/agents" ;;
    cursor) LINK="$HOME/.cursor/skills/$SKILL_NAME"; AGENTS_DIR="$HOME/.cursor/agents" ;;
    opencode) LINK="$HOME/.config/opencode/skills/$SKILL_NAME"; AGENTS_DIR="$HOME/.config/opencode/agents" ;;
    zcode) LINK="$HOME/.agents/skills/$SKILL_NAME"; AGENTS_DIR="$HOME/.zcode/agents" ;;
  esac
}

# Same third-party pre-check as install, for every installed provider, before changing anything.
precheck_providers() {
  local p saved_provider="$PROVIDER" name
  for p in "$@"; do
    set_provider_paths "$p"
    if [ -L "$LINK" ]; then
      if [ "$(readlink "$LINK")" != "$TARGET" ]; then
        die "$LINK is a symlink to $(readlink "$LINK"), not created by agent-add; move it away and re-run"
      fi
    elif [ -e "$LINK" ]; then
      die "$LINK exists and is not a symlink; move it away and re-run"
    fi
    for name in "${SUBAGENTS[@]}"; do
      check_agent "$name"
    done
  done
  set_provider_paths "$saved_provider"
}

if [ "$CHECK_UPDATE" -eq 1 ] || [ "$UPDATE" -eq 1 ]; then
  command -v git >/dev/null 2>&1 || die "git is required to check releases"
  if [ "$REPO_EXPLICIT" -eq 0 ]; then
    saved_repo="$(stored_repo)"
    if [ -n "$saved_repo" ]; then REPO="$saved_repo"; fi
  fi
  REPO="$(normalize_repo "$REPO")"
  label="$(installed_version_label)"
  current="$(installed_release "$label")"
  latest=""
  rc=0
  latest="$(latest_release_tag)" || rc=$?
  if [ "$rc" -ne 0 ]; then
    die "could not reach $REPO to check the latest release (network?)"
  fi

  if [ "$CHECK_UPDATE" -eq 1 ]; then
    echo "installed: $label"
    if [ -z "$latest" ]; then
      echo "no release published yet"
    elif [ -z "$current" ]; then
      echo "latest release: $latest"
      echo "installed from a non-release source; --update will not switch automatically"
    elif version_gt "$latest" "$current"; then
      echo "latest release: $latest"
      echo "update available: $current -> $latest (run: ~/.agent-add/install.sh --update)"
    else
      echo "latest release: $latest"
      echo "up to date"
    fi
    exit 0
  fi

  if [ -z "$current" ]; then
    die "installed from a non-release source ($label); not updating automatically. Reinstall explicitly, e.g. ./install.sh --ref <tag> or ./install.sh --from <dir>"
  fi
  if [ -z "$latest" ] || ! version_gt "$latest" "$current"; then
    echo "already on the latest release ($label); nothing changed"
    exit 0
  fi

  providers=()
  for p in "${ALL_PROVIDERS[@]}"; do
    if provider_installed "$p"; then
      providers[${#providers[@]}]="$p"
    fi
  done
  if [ "${#providers[@]}" -eq 0 ]; then
    die "no installed provider found in $DEST; reinstall explicitly"
  fi
  precheck_providers "${providers[@]}"

  # Fetch the latest release and run that release's own installer, so kit items
  # or subagents added by the new release are installed. --ref keeps VERSION as the tag.
  # The fetched copy is outside ~/.agent-add, so replacing the kit cannot break this run.
  TMP="$(mktemp -d)"
  src="$TMP/repo"
  if ! git clone --quiet --depth 1 --branch "$latest" "$REPO" "$src" 2>"$TMP/clone.err"; then
    cat "$TMP/clone.err" >&2
    die "could not fetch release $latest from $REPO"
  fi
  [ -f "$src/install.sh" ] || die "release $latest does not contain install.sh"
  for p in "${providers[@]}"; do
    rc=0
    bash "$src/install.sh" --repo "$REPO" --ref "$latest" --provider "$p" >"$TMP/install.out" 2>&1 || rc=$?
    if [ "$rc" -ne 0 ]; then
      cat "$TMP/install.out" >&2
      die "update failed for provider $p (exit $rc)"
    fi
  done
  echo "updated agent-add: $label -> $(head -n 1 "$DEST/VERSION") (providers: ${providers[*]})"
  exit 0
fi

if [ "$UNINSTALL" -eq 1 ]; then
  # Provider-scoped: remove only this provider's managed links and rendered files.
  sibling="$(shared_skill_sibling "$PROVIDER")"
  if [ -n "$sibling" ] && provider_installed "$sibling"; then
    echo "kept $LINK: still used by $sibling"
  else
    remove_link
  fi
  for name in "${SUBAGENTS[@]}"; do
    remove_agent "$name"
  done
  if [ "$PROVIDER" != "claude" ] && [ -d "$DEST/subagents/.rendered/$PROVIDER" ]; then
    rm -rf "$DEST/subagents/.rendered/$PROVIDER"
    echo "removed $DEST/subagents/.rendered/$PROVIDER"
  fi
  remaining=""
  for p in "${ALL_PROVIDERS[@]}"; do
    if [ "$p" != "$PROVIDER" ] && provider_installed "$p"; then
      remaining="$remaining $p"
    fi
  done
  if [ -n "$remaining" ]; then
    echo "kept kit files in $DEST: still used by$remaining"
  elif [ -d "$DEST" ]; then
    for item in "${KIT_ITEMS[@]}"; do
      rm -rf "$DEST/$item"
    done
    rm -f "$DEST/VERSION" "$DEST/REPO"
    echo "removed kit files from $DEST (kept cache/, wikis/ and projects/ if present)"
  fi
  exit 0
fi

# Pre-flight: refuse before changing anything if any target path belongs to someone else.
if [ -L "$LINK" ]; then
  if [ "$(readlink "$LINK")" != "$TARGET" ]; then
    die "$LINK is a symlink to $(readlink "$LINK"), not created by agent-add; move it away and re-run"
  fi
elif [ -e "$LINK" ]; then
  die "$LINK exists and is not a symlink; move it away and re-run"
fi
for name in "${SUBAGENTS[@]}"; do
  check_agent "$name"
done

VERSION_LABEL=""
if [ -n "$FROM" ]; then
  [ -d "$FROM" ] || die "--from directory does not exist: $FROM"
  SRC="$FROM"
  sha="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || true)"
  if [ -n "$sha" ]; then
    VERSION_LABEL="local ($sha)"
  else
    VERSION_LABEL="local"
  fi
else
  command -v git >/dev/null 2>&1 || die "git is required to clone $REPO (or pass --from <dir>)"
  TMP="$(mktemp -d)"
  SRC="$TMP/repo"
  RESOLVED_REF="$REF"
  if [ -z "$RESOLVED_REF" ]; then
    RESOLVED_REF="$(resolve_latest_tag)"
    if [ -z "$RESOLVED_REF" ]; then
      RESOLVED_REF="main"
    fi
  fi
  if ! git clone --quiet --depth 1 --branch "$RESOLVED_REF" "$REPO" "$SRC" 2>/dev/null; then
    rm -rf "$SRC"
    git clone --quiet "$REPO" "$SRC"
    git -C "$SRC" checkout --quiet "$RESOLVED_REF"
  fi
  sha="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || true)"
  if [ -n "$sha" ]; then
    VERSION_LABEL="$RESOLVED_REF ($sha)"
  else
    VERSION_LABEL="$RESOLVED_REF"
  fi
fi

[ -f "$SRC/roles/worker/SKILL.md" ] || die "$SRC does not look like an agent-add checkout (missing roles/worker/SKILL.md)"
for name in "${SUBAGENTS[@]}"; do
  [ -f "$SRC/subagents/$name.md" ] || die "$SRC does not look like an agent-add checkout (missing subagents/$name.md)"
done

mkdir -p "$DEST"
for item in "${KIT_ITEMS[@]}"; do
  if [ -e "$SRC/$item" ]; then
    if [ "$item" = "subagents" ] && [ -d "$DEST/subagents" ]; then
      # Keep subagents/.rendered/<other-provider>/ so other installed providers keep working.
      for entry in "$DEST/subagents"/* "$DEST/subagents"/.[!.]*; do
        if [ -e "$entry" ] || [ -L "$entry" ]; then
          if [ "$(basename "$entry")" != ".rendered" ]; then rm -rf "$entry"; fi
        fi
      done
      for entry in "$SRC/subagents"/* "$SRC/subagents"/.[!.]*; do
        if [ -e "$entry" ] || [ -L "$entry" ]; then cp -R "$entry" "$DEST/subagents/"; fi
      done
    else
      rm -rf "$DEST/$item"
      cp -R "$SRC/$item" "$DEST/$item"
    fi
  fi
done
printf '%s\n' "$VERSION_LABEL" > "$DEST/VERSION"
save_repo

mkdir -p "$(dirname "$LINK")"
ln -sfn "$TARGET" "$LINK"
echo "linked $LINK -> $TARGET"

mkdir -p "$AGENTS_DIR"
for name in "${SUBAGENTS[@]}"; do
  if [ "$PROVIDER" != "claude" ]; then
    render_agent "$name"
  fi
  link="$(agent_link "$name")"
  target="$(agent_target "$name")"
  ln -sfn "$target" "$link"
  echo "linked $link -> $target"
done

# Refresh other providers' rendered files from the updated canonical subagents.
if [ -d "$DEST/subagents/.rendered" ]; then
  for p in "${ALL_PROVIDERS[@]}"; do
    if [ "$p" != "$PROVIDER" ] && [ "$p" != "claude" ] && [ -d "$DEST/subagents/.rendered/$p" ]; then
      for name in "${SUBAGENTS[@]}"; do
        render_agent "$name" "$p"
      done
    fi
  done
fi

echo "installed agent-add ($VERSION_LABEL) in $DEST for provider $PROVIDER"
