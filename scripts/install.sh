#!/usr/bin/env bash
# install.sh — symlink skills from this repo into ~/.cursor/skills/
#
# Usage:
#   ./scripts/install.sh              install/refresh all skills (symlinks)
#   ./scripts/install.sh list         show installed skills and their sources
#   ./scripts/install.sh uninstall    remove symlinks pointing into this repo
#
# Skills are flattened: skills/<category>/<name>/ -> ~/.cursor/skills/<name>
# Existing real directories with the same name are backed up, never deleted.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_SRC="$REPO_DIR/skills"
TARGET_DIR="${CURSOR_SKILLS_DIR:-$HOME/.cursor/skills}"
BACKUP_DIR="$TARGET_DIR/.backup-pre-ai-plugins"

cmd="${1:-install}"

collect_skills() {
  find "$SKILLS_SRC" -mindepth 2 -maxdepth 2 -type d | sort
}

case "$cmd" in
  install)
    mkdir -p "$TARGET_DIR"
    declare -a names=()
    while IFS= read -r src; do
      name="$(basename "$src")"
      # collision check across categories
      for n in "${names[@]:-}"; do
        if [[ "$n" == "$name" ]]; then
          echo "ERROR: duplicate skill name '$name' in repo — fix before installing." >&2
          exit 1
        fi
      done
      names+=("$name")

      dest="$TARGET_DIR/$name"
      if [[ -L "$dest" ]]; then
        rm "$dest"                       # refresh existing symlink
      elif [[ -e "$dest" ]]; then
        mkdir -p "$BACKUP_DIR"
        echo "backup: $dest -> $BACKUP_DIR/$name"
        rm -rf "$BACKUP_DIR/$name"
        mv "$dest" "$BACKUP_DIR/$name"   # back up real dir, never delete
      fi
      ln -s "$src" "$dest"
      echo "linked: $name -> ${src#$REPO_DIR/}"
    done < <(collect_skills)
    echo
    echo "Installed ${#names[@]} skills into $TARGET_DIR. Restart Cursor to load changes."
    ;;

  list)
    found=0
    for link in "$TARGET_DIR"/*; do
      [[ -L "$link" ]] || continue
      target="$(readlink "$link")"
      [[ "$target" == "$SKILLS_SRC"* ]] || continue
      printf "%-24s -> %s\n" "$(basename "$link")" "${target#$REPO_DIR/}"
      found=$((found + 1))
    done
    echo
    echo "$found skills installed from $REPO_DIR"
    ;;

  uninstall)
    removed=0
    for link in "$TARGET_DIR"/*; do
      [[ -L "$link" ]] || continue
      target="$(readlink "$link")"
      [[ "$target" == "$SKILLS_SRC"* ]] || continue
      rm "$link"
      echo "removed: $(basename "$link")"
      removed=$((removed + 1))
    done
    echo "$removed symlinks removed. Backups (if any) remain in $BACKUP_DIR."
    ;;

  *)
    echo "Unknown command: $cmd (use: install | list | uninstall)" >&2
    exit 1
    ;;
esac
