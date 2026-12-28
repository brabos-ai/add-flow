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
Usage: install.sh [--from <dir>] [--repo <url>] [--ref <ref>] [--provider claude] [--uninstall]

  --from <dir>        Install from a local checkout (default: clone the repository)
  --repo <url>        Repository to clone (default: https://github.com/brabos-ai/agent-add.git, env AGENT_ADD_REPO)
  --ref <ref>         Branch or tag to clone (default: the repository default branch, env AGENT_ADD_REF)
  --provider <name>   Provider to expose the Worker skill and subagents to (default: claude)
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

case "$PROVIDER" in
  claude)
    LINK="$HOME/.claude/skills/$SKILL_NAME"
    AGENTS_DIR="$HOME/.claude/agents"
    ;;
  *) die "unknown provider '$PROVIDER'. Supported providers: claude" ;;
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

# Subagent files: ~/.claude/agents/agent-add-<name>.md -> ~/.agent-add/subagents/<name>.md
agent_link() { printf '%s' "$AGENTS_DIR/agent-add-$1.md"; }
agent_target() { printf '%s' "$DEST/subagents/$1.md"; }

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

if [ "$UNINSTALL" -eq 1 ]; then
  remove_link
  for name in "${SUBAGENTS[@]}"; do
    remove_agent "$name"
  done
  if [ -d "$DEST" ]; then
    for item in "${KIT_ITEMS[@]}"; do
      rm -rf "${DEST:?}/$item"
    done
    if [ -z "$(ls -A "$DEST")" ]; then
      rmdir "$DEST"
      echo "removed empty $DEST"
    else
      echo "kept $DEST (preserved: $(ls -A "$DEST" | tr '\n' ' '))"
    fi
  fi
  echo "agent-add uninstalled"
  exit 0
fi

# Resolve the source: local checkout or shallow clone.
if [ -n "$FROM" ]; then
  [ -d "$FROM" ] || die "--from: directory not found: $FROM"
  SRC="$(cd "$FROM" && pwd)"
else
  command -v git >/dev/null 2>&1 || die "git is required to clone $REPO (or use --from <dir>)"
  TMP="$(mktemp -d)"
  echo "cloning $REPO${REF:+ ($REF)}"
  if [ -n "$REF" ]; then
    git clone --quiet --depth 1 --branch "$REF" "$REPO" "$TMP/src" \
      || die "clone failed (private repository? use --from <dir> with a local checkout)"
  else
    git clone --quiet --depth 1 "$REPO" "$TMP/src" \
      || die "clone failed (private repository? use --from <dir> with a local checkout)"
  fi
  SRC="$TMP/src"
fi

[ -f "$SRC/roles/worker/SKILL.md" ] || die "$SRC does not look like an agent-add checkout (roles/worker/SKILL.md missing)"
for name in "${SUBAGENTS[@]}"; do
  [ -f "$SRC/subagents/$name.md" ] || die "$SRC does not look like an agent-add checkout (subagents/$name.md missing)"
done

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

# Copy kit files. Only kit items are replaced, so cache/ and wikis/ are never touched.
mkdir -p "$DEST"
for item in "${KIT_ITEMS[@]}"; do
  [ -e "$SRC/$item" ] || continue
  if [ "$SRC" = "$DEST" ]; then continue; fi
  rm -rf "${DEST:?}/$item"
  cp -R "$SRC/$item" "$DEST/$item"
done

mkdir -p "$(dirname "$LINK")"
[ -L "$LINK" ] && rm -f "$LINK"
ln -s "$TARGET" "$LINK"

mkdir -p "$AGENTS_DIR"
for name in "${SUBAGENTS[@]}"; do
  link="$(agent_link "$name")"
  [ -L "$link" ] && rm -f "$link"
  ln -s "$(agent_target "$name")" "$link"
done

echo "installed agent-add in $DEST"
echo "linked $LINK -> $TARGET"
for name in "${SUBAGENTS[@]}"; do
  echo "linked $(agent_link "$name") -> $(agent_target "$name")"
done
