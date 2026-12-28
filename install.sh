#!/usr/bin/env bash
# Agent ADD user-level installer (Linux/macOS).
# Installs the kit into ~/.agent-add/ and links the Worker skill and the 3 core subagents into the provider.
# Never touches a target project repository. Never removes ~/.agent-add/cache or ~/.agent-add/wikis.
set -euo pipefail

DEFAULT_REPO="https://github.com/brabos-ai/agent-add.git"
KIT_ITEMS=(README.md roles contracts harnesses plugins bot-factory install.sh install.ps1 subagents)
SUBAGENTS=(explorer reviewer implementer)
SKILL_NAME="agent-add-worker"

DEST="$HOME/.agent-add"
FROM=""
PROVIDER="claude"
REPO="${AGENT_ADD_REPO:-$DEFAULT_REPO}"
REF="${AGENT_ADD_REF:-}"
UNINSTALL=0
TMP=""

usage() {
  cat <<'EOF'
Usage: install.sh [--from <dir>] [--repo <url>] [--ref <ref>] [--provider <name>] [--uninstall]

  --from <dir>        Install from a local checkout (default: clone latest release tag, fallback to main)
  --repo <url>        Repository to clone (default: https://github.com/brabos-ai/agent-add.git, env AGENT_ADD_REPO)
  --ref <ref>         Tag, branch or commit SHA to install (default: latest vX.Y.Z release tag or main, env AGENT_ADD_REF)
  --provider <name>   Provider: claude, codex, antigravity, cursor, opencode, zcode (default: claude)
  --uninstall         Remove the provider links and the installed kit files; keeps ~/.agent-add/cache and ~/.agent-add/wikis
  -h, --help          Show this help
EOF
}

die() { echo "install.sh: $*" >&2; exit 1; }

need_value() { [ $# -ge 2 ] && [ -n "$2" ] || die "$1 requires a value"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --from) need_value "$@"; FROM="$2"; shift 2 ;;
    --from=*) FROM="${1#*=}"; shift ;;
    --repo) need_value "$@"; REPO="$2"; shift 2 ;;
    --repo=*) REPO="${1#*=}"; shift ;;
    --ref) need_value "$@"; REF="$2"; shift 2 ;;
    --ref=*) REF="${1#*=}"; shift ;;
    --provider) need_value "$@"; PROVIDER="$2"; shift 2 ;;
    --provider=*) PROVIDER="${1#*=}"; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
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
  local src="$DEST/subagents/$name.md"
  local out
  out="$(agent_target "$name")"
  mkdir -p "$(dirname "$out")"
  awk -v provider="$PROVIDER" '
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

if [ "$UNINSTALL" -eq 1 ]; then
  remove_link
  for name in "${SUBAGENTS[@]}"; do
    remove_agent "$name"
  done
  if [ -d "$DEST" ]; then
    for item in "${KIT_ITEMS[@]}"; do
      rm -rf "$DEST/$item"
    done
    rm -f "$DEST/VERSION"
    echo "removed kit files from $DEST (kept cache/ and wikis/ if present)"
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
    rm -rf "$DEST/$item"
    cp -R "$SRC/$item" "$DEST/$item"
  fi
done
printf '%s\n' "$VERSION_LABEL" > "$DEST/VERSION"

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

echo "installed agent-add ($VERSION_LABEL) in $DEST for provider $PROVIDER"
