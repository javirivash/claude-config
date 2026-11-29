#!/bin/bash
# Installs this repo's user-level Claude Code config into ~/.claude.
#
#   bash install.sh          copy the files (cloud sessions: run from the environment's setup script)
#   bash install.sh --link   symlink them instead (a local machine, so this repo is the only source)
#
# Installs CLAUDE.md, hooks/ and skills/, and registers the guard hook in ~/.claude/settings.json
# (created if missing). Idempotent: running it twice changes nothing. Anything it would replace is
# moved to ~/.claude/.claude-config-backup/<timestamp>/ first (outside skills/, so a backup is never
# loaded as a second skill), unless it already matches or points at this repo.

set -euo pipefail

mode=copy
[ "${1:-}" = "--link" ] && mode=link

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dest="${CLAUDE_HOME:-$HOME/.claude}"
stamp="$(date +%Y%m%d%H%M%S)"

command -v jq >/dev/null 2>&1 || { echo "install.sh: jq is required" >&2; exit 1; }
mkdir -p "$dest/hooks" "$dest/skills"

place() { # place <source in repo> <target>
  local src="$repo/$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    if [ "$mode" = copy ] && [ ! -L "$dst" ] && diff -rq "$src" "$dst" >/dev/null 2>&1; then
      return
    fi
    local backup="$dest/.claude-config-backup/$stamp/${dst#"$dest"/}"
    mkdir -p "$(dirname "$backup")"
    mv "$dst" "$backup"
    echo "moved aside: $backup"
  fi
  if [ "$mode" = link ]; then
    ln -s "$src" "$dst"
  else
    cp -R "$src" "$dst"
  fi
  echo "$mode: $dst"
}

place CLAUDE.md "$dest/CLAUDE.md"
place hooks/ask-irreversible.sh "$dest/hooks/ask-irreversible.sh"
chmod +x "$repo/hooks/ask-irreversible.sh"
for skill in "$repo"/skills/*/; do
  name="$(basename "$skill")"
  place "skills/$name" "$dest/skills/$name"
done

# Register the hook once per settings file. An existing entry that already runs
# ask-irreversible.sh (with any path) is left alone.
register() { # register <settings file>
  local file="$1" tmp
  if jq -e '[.hooks.PreToolUse[]?.hooks[]?.command | select(test("ask-irreversible\\.sh"))] | length > 0' "$file" >/dev/null; then
    echo "hook already registered in $file"
    return
  fi
  tmp="$(mktemp)"
  jq --arg cmd "$dest/hooks/ask-irreversible.sh" '
    .hooks.PreToolUse = ((.hooks.PreToolUse // []) + [{
      matcher: "Bash|mcp__.*",
      hooks: [{ type: "command", command: $cmd, timeout: 10 }]
    }])' "$file" > "$tmp"
  cat "$tmp" > "$file" # keep the file's own permissions
  rm -f "$tmp"
  echo "hook registered in $file"
}

settings="$dest/settings.json"
[ -f "$settings" ] || echo '{}' > "$settings"
register "$settings"

# Cloud sessions (claude.ai/code) keep their hooks in launcher-settings.json and have no
# settings.json of their own, so register the hook there too when that file exists.
if [ -f "$dest/launcher-settings.json" ]; then
  register "$dest/launcher-settings.json"
fi

echo "claude-config installed ($mode) into $dest"
