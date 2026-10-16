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

Base branch: the one the user named, otherwise the PR's base (`gh pr view --json
baseRefName`), otherwise `$REMOTE/<default>` from `git symbolic-ref
refs/remotes/$REMOTE/HEAD`, where `$REMOTE` is the branch's upstream remote, or the only
remote when the branch has no upstream and the repo has exactly one. If none of
these resolves to exactly one existing ref, ask. Do not assume `origin` or `main`.

```bash
git fetch "$REMOTE" -q
git diff --stat "$BASE"...HEAD                   # committed branch work
git diff --stat HEAD                             # plus staged and unstaged edits
git ls-files --others --exclude-standard         # plus new untracked files (not in git diff)
```

State the base you used at the top of the review.

Review the full effective diff (committed and uncommitted, against the base branch), not
just the files you remember touching. Read every changed file in full, not hunks. If the
project defines standards (`knowledge.rules_dir` in the project config, e.g. AGENTS.md or
.cursor/rules), they are the baseline — check against them first. If the knowledge base has
`conventions.md` (standards the team enforces in review, mined by `learn-from-reviews`),
check against it too — it catches what reviewers will flag before they do. If
`extensions.code-review` lists skills, load them: they hold the project's review bar.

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
- No invented requirements: fallbacks, guards, and identifier choices must cite a
  ticket, decision, or a caller/schema in the diff's repo — otherwise they are guesses
- Name the input: for every guard, fallback, nil check, or compat shim in the diff, name
  the caller or response that reaches it. If you can't, delete it
- One path per method: if a new path was added next to an old one, check that it lives
  in its own method or class and that the old path's diff against the base branch is
  empty or explained. Repeated `new ? a : b` on the same condition means split it
- Comments: compare every edited comment with the original. The new one must be clearer
  to someone who did not write the change; otherwise restore the original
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

## Slop audit

Walk the diff hunk by hunk and ask: *if I deleted this, what would break?* "Nothing" means
it goes. Watch for setup copied from a sibling test that the new code never reaches, guards
for inputs no producer sends, over-general helpers, comments that restate code, tests that
cannot fail, and churn unrelated to the task. Never skip this because the diff is small.

| Hunk | Verdict | Proof / reason |
|------|---------|----------------|
| `<hunk>` | Cut | Removed, test still green |
| `<hunk>` | Keep | Names what breaks without it |

Unneeded code is a must-fix, not a nit.

## Output

For each finding: file:line, what's wrong, and the concrete fix, with a proof row per the
`prove-it` skill (section B). Fix findings before proceeding; do not rationalize them away.
If everything is clean, say so in one line.
