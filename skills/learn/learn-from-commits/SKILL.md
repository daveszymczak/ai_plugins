---
name: learn-from-commits
description: >-
  Harvest project knowledge from git commit history: how the code evolved, decisions and
  reversals visible in commits, fix-chains, migration efforts and their state — written
  into the project knowledge base. Use directly or via the learn orchestrator. Triggers on:
  learn from commits, learn from git history, learn from commit history, code evolution,
  mine git log, commit knowledge.
---

# Learn From Commits

Mine git history for durable knowledge about implementation evolution and decisions; write
it into the knowledge base (`knowledge.base_dir`, format per
`~/Development/ai_plugins/knowledge/templates/knowledge-base.md`). Local and read-only —
no network needed.

## Config

`knowledge.sources.commits.lookback_months` (default 12), `tracker.ticket_pattern` (to link
commits to tickets).

## What to harvest (and where)

### → `codebase.md` (evolution)

- **Module trajectories** — which areas are growing, shrinking, or frozen:

```bash
git log --since="12 months ago" --pretty=format: --name-only | grep -v '^$' \
  | awk -F/ '{print $1"/"$2}' | sort | uniq -c | sort -rn | head -15
```

- **Migrations in flight** — long-running renames/rewrites visible as paired
  add/remove commits (old pattern shrinking while a new one grows). Record what's
  migrating to what, and roughly how far along `(inferred)`.
- **Past architectures** — deleted directories/patterns that old commits reference;
  knowing what was abandoned prevents re-proposing it.

### → `decisions.md`

- **Decisions stated in commit messages** — messages explaining WHY ("switch to X because
  Y", "remove Z, it caused..."): `git log --grep` for `because|instead of|revert|due to`.
- **Reverts and re-lands** — `git log --grep="Revert"`: what was tried, why it came back
  out, whether it re-landed changed. A revert + re-land pair is a decision with evidence.

### → `history.md`

- **Fix-chains** — the same file/area fixed repeatedly in short windows
  (`git log --follow --oneline <path>` on hotspot files): symptom of a fragile design or
  recurring external cause; name the pattern.
- **Bus-factor shifts** — areas whose main committer changed or left `(inferred)`,
  cross-check with `people.md`.

## Method

1. Start wide: `git log --since=<lookback> --oneline --stat | head -300` for shape, then
   drill into the signals above. Sample; don't read every commit.
2. Link commits to tickets via `tracker.ticket_pattern` in messages — a cluster of commits
   under one epic often marks a decision worth one entry, not thirty.
3. Weigh merge/squash style: on squash-heavy repos, PR titles carry the story — coordinate
   with `learn-from-reviews` rather than duplicating it.
4. Provenance: `[source: git <short-hash>]` or `[source: git <path> history]`. Update
   `INDEX.md` with the window + HEAD commit covered; refresh runs start from the last
   covered commit.

## Filtering discipline

Commit history is the highest-volume source. One commit is never knowledge. Patterns
(chains, reverts, trajectories) and explicitly stated WHYs are. Skip: dependency bumps,
formatting sweeps, generated-file churn.
