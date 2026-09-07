---
name: code-review
description: >-
  Self-review discipline for a diff before committing or opening a PR: correctness, edge
  cases, conventions, security, and leftover-junk checks. Model-invoked by implement and
  review-followup, or directly. Use when reviewing your own changes or another diff.
  Triggers on: self-review, review my changes, review this diff, pre-commit review.
---

# Code Review (self-review)

Review the diff as a skeptical senior colleague would, before anyone else sees it.

## Get the full picture

```bash
git diff --stat
git diff
```

Review the whole diff, not just the files you remember touching. If the project defines
standards (`knowledge.rules_dir` in the project config, e.g. AGENTS.md or .cursor/rules),
they are the baseline — check against them first. If the knowledge base has
`conventions.md` (standards the team enforces in review, mined by `learn-from-reviews`),
check against it too — it catches what reviewers will flag before they do.

## Checklist

**Correctness**
- Logic handles the happy path AND the edges: nil/empty, zero/negative, concurrent access,
  partial failure
- Error paths return/raise what callers expect; no swallowed exceptions
- Off-by-one, timezone, encoding traps in anything touching ranges, dates, or strings

**Scope & hygiene**
- No leftover debug code, commented-out blocks, stray TODOs, unused imports
- No drive-by changes unrelated to the task — split them out
- New code matches the naming and structure of its neighbors
- No AI slop: comment noise, defensive bloat, premature helpers — the `unslop` skill has
  the full catalog; apply it to the diff when generated code smells generated

**Conventions**
- Follows project patterns (read a neighboring file if unsure)
- Boundaries respected: no reaching into another module's internals when a public API exists

**Security**
- No injection vectors (SQL, shell, HTML/XSS), no mass assignment of untrusted params
- No hardcoded secrets, credentials, tokens, or internal URLs
- Sensitive data not logged

**Tests**
- Changed behavior is covered by a changed/added test (see the `testing-patterns` skill)
- Tests assert behavior, not implementation details

## Output

For each finding: file:line, what's wrong, and the concrete fix. Fix findings before
proceeding; do not rationalize them away. If everything is clean, say so in one line.
