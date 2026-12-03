#!/usr/bin/env bash
# Install the Alpha Cell skills for Claude Code on this machine.
#
#   ./install.sh           symlink each skill into ~/.claude/skills (default)
#   ./install.sh --copy    copy instead, for machines that do not follow symlinks
#
# Override the destination with CLAUDE_SKILLS_DIR.
# Existing real directories (e.g. mycolab-* skills) are never touched.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
MODE=link
[ "${1:-}" = "--copy" ] && MODE=copy

mkdir -p "$TARGET"
installed=0
skipped=0

for skill in "$REPO_DIR"/*/SKILL.md; do
  [ -e "$skill" ] || continue
  src="$(dirname "$skill")"
  name="$(basename "$src")"
  dest="$TARGET/$name"

  if [ -e "$dest" ] && [ ! -L "$dest" ] && [ "$MODE" = link ]; then
    echo "skip    $name  (real directory already there, leaving it alone)"
    skipped=$((skipped + 1))
    continue
  fi

  if [ "$MODE" = copy ]; then
    rm -rf "$dest"
    cp -R "$src" "$dest"
    echo "copied  $name"
  else
    ln -sfn "$src" "$dest"
    echo "linked  $name -> $src"
  fi
  installed=$((installed + 1))
done

echo
echo "$installed installed, $skipped skipped, in $TARGET"
echo "Start a new session to pick them up."
