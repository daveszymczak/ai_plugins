#!/usr/bin/env bash
# install.sh — symlink skills from this repo into ~/.cursor/skills/
#
# Usage:
#   ./scripts/install.sh              install/refresh all skills + commands (symlinks)
#   ./scripts/install.sh list         show installed skills/commands and their sources
#   ./scripts/install.sh uninstall    remove symlinks pointing into this repo
#
# Skills are flattened: skills/<category>/<name>/ -> ~/.cursor/skills/<name>
# Commands: commands/<name>.md -> ~/.cursor/commands/<name>.md
# Existing real files/directories with the same name are backed up, never deleted.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_SRC="$REPO_DIR/skills"
COMMANDS_SRC="$REPO_DIR/commands"
TARGET_DIR="${CURSOR_SKILLS_DIR:-$HOME/.cursor/skills}"
COMMANDS_TARGET="${CURSOR_COMMANDS_DIR:-$HOME/.cursor/commands}"
# Backups live OUTSIDE the skills dir so Cursor never scans them as skills.
BACKUP_DIR="$HOME/.cursor/state/ai-plugins/backups/$(date +%Y%m%d-%H%M%S)"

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
        if [[ "$(readlink "$dest")" == "$SKILLS_SRC"* ]]; then
          rm "$dest"                     # refresh our own symlink
        else
          mkdir -p "$BACKUP_DIR"         # foreign symlink: back up, don't clobber
          echo "backup (foreign symlink): $dest -> $BACKUP_DIR/$name"
          mv "$dest" "$BACKUP_DIR/$name"
        fi
      elif [[ -e "$dest" ]]; then
        mkdir -p "$BACKUP_DIR"
        echo "backup: $dest -> $BACKUP_DIR/$name"
        mv "$dest" "$BACKUP_DIR/$name"   # back up real dir, never delete
      fi
      ln -s "$src" "$dest"
      echo "linked: $name -> ${src#$REPO_DIR/}"
    done < <(collect_skills)

    ncmd=0
    if [[ -d "$COMMANDS_SRC" ]]; then
      mkdir -p "$COMMANDS_TARGET"
      for src in "$COMMANDS_SRC"/*.md; do
        [[ -e "$src" ]] || continue
        name="$(basename "$src")"
        dest="$COMMANDS_TARGET/$name"
        if [[ -L "$dest" && "$(readlink "$dest")" == "$COMMANDS_SRC"* ]]; then
          rm "$dest"
        elif [[ -L "$dest" || -e "$dest" ]]; then
          mkdir -p "$BACKUP_DIR/commands"
          echo "backup: $dest -> $BACKUP_DIR/commands/$name"
          mv "$dest" "$BACKUP_DIR/commands/$name"
        fi
        ln -s "$src" "$dest"
        echo "linked: /$( basename "$name" .md) -> commands/$name"
        ncmd=$((ncmd + 1))
      done
    fi

    # Prune stale symlinks: links pointing into this repo whose target no longer
    # exists (skill renamed or removed) would otherwise linger forever.
    pruned=0
    for link in "$TARGET_DIR"/* "$COMMANDS_TARGET"/*; do
      [[ -L "$link" ]] || continue
      target="$(readlink "$link")"
      [[ "$target" == "$REPO_DIR/"* ]] || continue   # only prune our own links
      [[ -e "$link" ]] && continue                   # target still exists
      rm "$link"
      echo "pruned: $(basename "$link") (target gone: ${target#$REPO_DIR/})"
      pruned=$((pruned + 1))
    done

    echo
    echo "Installed ${#names[@]} skills into $TARGET_DIR and $ncmd commands into $COMMANDS_TARGET (pruned $pruned stale)."
    echo "Restart Cursor to load changes."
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
    cmds=0
    for link in "$COMMANDS_TARGET"/*; do
      [[ -L "$link" ]] || continue
      target="$(readlink "$link")"
      [[ "$target" == "$COMMANDS_SRC"* ]] || continue
      printf "%-24s -> %s\n" "/$(basename "$link" .md)" "${target#$REPO_DIR/}"
      cmds=$((cmds + 1))
    done
    echo
    echo "$found skills, $cmds commands installed from $REPO_DIR"
    ;;

  uninstall)
    removed=0
    for link in "$TARGET_DIR"/* "$COMMANDS_TARGET"/*; do
      [[ -L "$link" ]] || continue
      target="$(readlink "$link")"
      [[ "$target" == "$SKILLS_SRC"* || "$target" == "$COMMANDS_SRC"* ]] || continue
      rm "$link"
      echo "removed: $(basename "$link")"
      removed=$((removed + 1))
    done
    echo "$removed symlinks removed. Backups (if any) remain in ~/.cursor/state/ai-plugins/backups/."
    ;;

  *)
    echo "Unknown command: $cmd (use: install | list | uninstall)" >&2
    exit 1
    ;;
esac
