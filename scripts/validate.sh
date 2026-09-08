#!/usr/bin/env bash
# validate.sh — repo consistency checks. Run before committing skill edits; CI-friendly.
#
# Checks:
#   1. Every skills/<category>/<name>/ has a SKILL.md
#   2. SKILL.md frontmatter: opens with ---, name: matches the directory, description: present
#   3. Skill directory names are unique across categories (installs are flattened)
#   4. Persona files carry frontmatter (name + description)
#   5. commands/*.md have frontmatter with a description
#   6. JSON reference files parse
#   7. Denylist: no company/personal identifiers, no repo-clone paths
#   8. `~/.cursor/skills/<name>/...` references point at skills that exist in this repo
#
# Exit 0 = clean, 1 = findings (each printed as "FAIL: ...").

set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

failures=0
fail() { echo "FAIL: $*"; failures=$((failures + 1)); }

# ── 1+2: SKILL.md presence and frontmatter ──
names_file=$(mktemp)
for dir in skills/*/*/; do
  name="$(basename "$dir")"
  skill="$dir/SKILL.md"
  echo "$name" >> "$names_file"
  if [[ ! -f "$skill" ]]; then
    fail "$dir has no SKILL.md"
    continue
  fi
  [[ "$(head -1 "$skill")" == "---" ]] || fail "$skill: frontmatter must start with ---"
  fm_name="$(awk '/^---$/{c++;next} c==1 && /^name:/{sub(/^name:[[:space:]]*/,"");print;exit}' "$skill")"
  [[ "$fm_name" == "$name" ]] || fail "$skill: frontmatter name '$fm_name' != directory '$name'"
  awk '/^---$/{c++;next} c==1 && /^description:/{found=1} END{exit !found}' "$skill" \
    || fail "$skill: frontmatter has no description"
done

# ── 3: unique names across categories ──
dups="$(sort "$names_file" | uniq -d)"
[[ -z "$dups" ]] || fail "duplicate skill names across categories: $dups"
rm -f "$names_file"

# ── 4: persona frontmatter ──
for p in skills/meta/personas/*.md; do
  [[ "$(basename "$p")" == "SKILL.md" ]] && continue
  [[ "$(head -1 "$p")" == "---" ]] || { fail "$p: persona needs frontmatter"; continue; }
  awk '/^---$/{c++;next} c==1 && /^name:/{n=1} c==1 && /^description:/{d=1} END{exit !(n&&d)}' "$p" \
    || fail "$p: persona frontmatter needs name and description"
done

# ── 5: command frontmatter ──
for c in commands/*.md; do
  [[ "$(head -1 "$c")" == "---" ]] || { fail "$c: command needs frontmatter"; continue; }
  awk '/^---$/{c++;next} c==1 && /^description:/{found=1} END{exit !found}' "$c" \
    || fail "$c: command frontmatter has no description"
done

# ── 6: JSON parses ──
while IFS= read -r j; do
  jq -e . "$j" > /dev/null 2>&1 || fail "$j: invalid JSON"
done < <(find skills commands -name "*.json" -not -path "*/node_modules/*" 2>/dev/null)

# ── 7: denylist — this repo stays independent and free of personal identifiers ──
# (validate.sh itself is excluded: it contains the patterns.)
DENYLIST='housecall|hcp-ai|dawid|szymczak|pl-squad|fin_accounting|gitlab\.housecalldev|~/Development/ai_plugins|Development/ai_plugins/(skills|agents|knowledge|commands)'
deny_hits="$(grep -rniE "$DENYLIST" . \
  --exclude-dir=.git --exclude="validate.sh" 2>/dev/null || true)"
if [[ -n "$deny_hits" ]]; then
  fail "denylist hits (company/personal identifiers or clone paths):"
  echo "$deny_hits" | sed 's/^/      /'
fi

# ── 8: installed-path references resolve to skills in this repo ──
# (references/ dirs excluded: schema docs contain hypothetical external-skill examples)
refs="$(grep -rhoE '~/\.cursor/skills/[a-z0-9-]+' skills commands --include="*.md" --exclude-dir=references | sort -u)"
for ref in $refs; do
  name="${ref##*/}"
  [[ -d skills/workflows/$name || -d skills/learn/$name || -d skills/domain/$name \
     || -d skills/primitives/$name || -d skills/meta/$name ]] \
    || fail "reference '$ref' points at a skill not in this repo (renamed or removed?)"
done

if [[ $failures -eq 0 ]]; then
  echo "OK: all checks passed."
else
  echo
  echo "$failures finding(s)."
  exit 1
fi
