#!/usr/bin/env bash
# install.sh — symlink skills from this repo into Cursor and/or Claude Code
#
# Usage:
#   ./scripts/install.sh [install|list|uninstall] [--target cursor|claude|all]
#
#   install     install/refresh all skills + commands (symlinks); the default
#   list        show installed skills/commands/agents and their sources
#   uninstall   remove symlinks pointing into this repo
#   --target    cursor (default), claude, or all
#
# Cursor:      skills/<category>/<name>/ -> ~/.cursor/skills/<name>
#              commands/<name>.md       -> ~/.cursor/commands/<name>.md
# Claude Code: skills/<category>/<name>/ -> ~/.claude/skills/<name>
#              commands/<name>.md       -> ~/.claude/commands/<name>.md
#              subagent personas        -> ~/.claude/agents/<name>.md
# Skill files reference ~/.cursor/skills/<name>/..., so a Claude Code install still needs
# the Cursor install on the same machine (`--target all`).
# Existing real files/directories with the same name are backed up, never deleted.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_SRC="$REPO_DIR/skills"
COMMANDS_SRC="$REPO_DIR/commands"
PERSONAS_SRC="$SKILLS_SRC/meta/personas"
# Backups live OUTSIDE the skills dirs so no tool scans them as skills.
BACKUP_DIR="$HOME/.cursor/state/ai-plugins/backups/$(date +%Y%m%d-%H%M%S)"

usage="use: [install|list|uninstall] [--target cursor|claude|all]"
cmd="install"
target="cursor"
while [[ $# -gt 0 ]]; do
  case "$1" in
    install|list|uninstall) cmd="$1" ;;
    --target) target="${2:-}"; shift ;;
    --target=*) target="${1#--target=}" ;;
    *) echo "Unknown argument: $1 ($usage)" >&2; exit 1 ;;
  esac
  shift
done

case "$target" in
  cursor) targets=(cursor) ;;
  claude) targets=(claude) ;;
  all) targets=(cursor claude) ;;
  *) echo "Unknown target: '$target' ($usage)" >&2; exit 1 ;;
esac

set_target() {
  case "$1" in
    cursor)
      APP="Cursor"
      SKILLS_DST="${CURSOR_SKILLS_DIR:-$HOME/.cursor/skills}"
      COMMANDS_DST="${CURSOR_COMMANDS_DIR:-$HOME/.cursor/commands}"
      AGENTS_DST=""
      ;;
    claude)
      APP="Claude Code"
      SKILLS_DST="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
      COMMANDS_DST="${CLAUDE_COMMANDS_DIR:-$HOME/.claude/commands}"
      AGENTS_DST="${CLAUDE_AGENTS_DIR:-$HOME/.claude/agents}"
      ;;
  esac
  DST_DIRS=("$SKILLS_DST" "$COMMANDS_DST")
  [[ -n "$AGENTS_DST" ]] && DST_DIRS+=("$AGENTS_DST")
  return 0
}

collect_skills() {
  find "$SKILLS_SRC" -mindepth 2 -maxdepth 2 -type d | sort
}

# Personas that run as subagents; a voice contract loaded into the current context
# (its description says "not a subagent") is not an agent.
collect_agents() {
  for p in "$PERSONAS_SRC"/*.md; do
    [[ "$(basename "$p")" == "SKILL.md" ]] && continue
    grep -qi "not a subagent" "$p" && continue
    echo "$p"
  done
}

# link_one <src> <dest> <backup-subdir> <label>
link_one() {
  local src="$1" dest="$2" sub="$3" label="$4"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$REPO_DIR/"* ]]; then
    rm "$dest"                         # refresh our own symlink
  elif [[ -L "$dest" || -e "$dest" ]]; then
    mkdir -p "$BACKUP_DIR/$sub"        # foreign file or symlink: back up, never delete
    echo "backup: $dest -> $BACKUP_DIR/$sub/$(basename "$dest")"
    mv "$dest" "$BACKUP_DIR/$sub/"
  fi
  ln -s "$src" "$dest"
  echo "linked: $label"
}

install_target() {
  local t="$1" nskills=0 ncmd=0 nagents=0 pruned=0
  set_target "$t"

  mkdir -p "$SKILLS_DST"
  while IFS= read -r src; do
    name="$(basename "$src")"
    link_one "$src" "$SKILLS_DST/$name" "$t/skills" "$name -> ${src#$REPO_DIR/}"
    nskills=$((nskills + 1))
  done < <(collect_skills)

  if [[ -d "$COMMANDS_SRC" ]]; then
    mkdir -p "$COMMANDS_DST"
    for src in "$COMMANDS_SRC"/*.md; do
      [[ -e "$src" ]] || continue
      name="$(basename "$src")"
      link_one "$src" "$COMMANDS_DST/$name" "$t/commands" "/${name%.md} -> commands/$name"
      ncmd=$((ncmd + 1))
    done
  fi

  if [[ -n "$AGENTS_DST" ]]; then
    mkdir -p "$AGENTS_DST"
    while IFS= read -r src; do
      name="$(basename "$src")"
      link_one "$src" "$AGENTS_DST/$name" "$t/agents" "agent ${name%.md} -> ${src#$REPO_DIR/}"
      nagents=$((nagents + 1))
    done < <(collect_agents)
  fi

  # Prune stale symlinks: links pointing into this repo whose target no longer
  # exists (skill renamed or removed) would otherwise linger forever.
  for dir in "${DST_DIRS[@]}"; do
    for link in "$dir"/*; do
      [[ -L "$link" ]] || continue
      target_path="$(readlink "$link")"
      [[ "$target_path" == "$REPO_DIR/"* ]] || continue   # only prune our own links
      [[ -e "$link" ]] && continue                        # target still exists
      rm "$link"
      echo "pruned: $(basename "$link") (target gone: ${target_path#$REPO_DIR/})"
      pruned=$((pruned + 1))
    done
  done

  if [[ "$t" == "claude" && ! -L "$HOME/.cursor/skills/personas" ]]; then
    echo "WARNING: skills reference ~/.cursor/skills/<name>/..., which is not installed." >&2
    echo "         Run with --target all (or --target cursor) so those paths resolve." >&2
  fi

  echo
  echo "$APP: $nskills skills into $SKILLS_DST, $ncmd commands into $COMMANDS_DST${AGENTS_DST:+, $nagents agents into $AGENTS_DST} (pruned $pruned stale)."
  echo "Restart $APP to load changes."
  echo
}

list_target() {
  local found=0
  set_target "$1"
  echo "$APP:"
  for dir in "${DST_DIRS[@]}"; do
    for link in "$dir"/*; do
      [[ -L "$link" ]] || continue
      target_path="$(readlink "$link")"
      [[ "$target_path" == "$REPO_DIR/"* ]] || continue
      label="$(basename "$link")"
      [[ "$dir" == "$COMMANDS_DST" ]] && label="/${label%.md}"
      [[ "$dir" == "$AGENTS_DST" ]] && label="agent ${label%.md}"
      printf "  %-24s -> %s\n" "$label" "${target_path#$REPO_DIR/}"
      found=$((found + 1))
    done
  done
  echo "  $found links installed from $REPO_DIR"
  echo
}

uninstall_target() {
  local removed=0
  set_target "$1"
  for dir in "${DST_DIRS[@]}"; do
    for link in "$dir"/*; do
      [[ -L "$link" ]] || continue
      [[ "$(readlink "$link")" == "$REPO_DIR/"* ]] || continue
      rm "$link"
      echo "removed: $(basename "$link")"
      removed=$((removed + 1))
    done
  done
  echo "$APP: $removed symlinks removed. Backups (if any) remain in ~/.cursor/state/ai-plugins/backups/."
}

if [[ "$cmd" == "install" ]]; then
  dups="$(collect_skills | xargs -n1 basename | sort | uniq -d)"
  if [[ -n "$dups" ]]; then
    echo "ERROR: duplicate skill name(s) in repo: $dups — fix before installing." >&2
    exit 1
  fi
fi

for t in "${targets[@]}"; do
  "${cmd}_target" "$t"
done
