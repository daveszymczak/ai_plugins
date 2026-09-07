---
name: learn-from-code
description: >-
  Harvest project knowledge from the codebase: module map, boundaries, entry points,
  patterns, conventions, glossary terms, and change hotspots — written into the project
  knowledge base. Use directly or via the learn orchestrator. Triggers on: learn from code,
  learn the codebase, map the codebase, extract architecture, codebase knowledge.
---

# Learn From Code

Read the codebase and git history; write durable findings into the knowledge base
(`knowledge.base_dir`, format per `~/Development/ai_plugins/knowledge/templates/knowledge-base.md`).

## What to harvest

### → `codebase.md`

- **Module map** — top-level packages/domains, one line each: what it owns, its public
  entry points. Derive from directory structure, package manifests, and import graphs.
- **Boundaries** — how modules are allowed to talk (public APIs, events, direct calls?).
  Check enforcement: lint rules, boundary-check scripts, package visibility.
- **Entry points** — where requests/jobs/events enter: routers, consumers, schedulers, CLIs.
- **Patterns in force** — result objects, command/query split, repository pattern, state
  machines, feature-flag mechanism, error-reporting idiom. Cite one exemplar file per pattern.
- **Hotspots** — most-changed files (signal for fragility and for where work happens):

```bash
git log --since="12 months ago" --pretty=format: --name-only | grep -v '^$' \
  | sort | uniq -c | sort -rn | head -20
```

Filter to source files; note top ~5 with a guess at WHY they churn `(inferred)`.
(Hotspots only — deeper temporal analysis (evolution, reverts, fix-chains) belongs to
`learn-from-commits`.)

### → `domain.md`

- Glossary terms from model/class names, enum values, and domain comments — define each in
  one line, note synonyms and what the term is NOT when the code distinguishes.

### → `people.md`

- Ownership signals: CODEOWNERS, per-directory main committers
  (`git shortlog -sn --since="6 months ago" -- <dir>`), marked `(inferred)`.

## Method

1. Read the project's own docs first (README, AGENTS.md, `knowledge.rules_dir`,
   `knowledge.context_doc`) — don't re-derive what's already written; link to it.
2. Map top-down: directory tree → manifests → 2-3 representative files per module. Don't
   read everything; sample until patterns repeat.
3. Verify claimed architecture against reality (imports across boundaries, dead dirs) —
   note mismatches, they're the valuable part.
4. Write entries with `[source: <path>]` provenance; update `INDEX.md` (scope: commit hash).

## Scope guard

First run: whole repo, shallow. Refresh runs: `git diff --stat <last-run-commit>..HEAD`
to see what changed and only re-examine those areas.
