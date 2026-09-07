---
name: verify
description: >-
  Verification primitive: run the project's test, lint, and typecheck commands from config
  against changed files, plus any conditional extra checks. Model-invoked by workflows
  (implement, review-followup). Triggers on: run tests, lint changed files, verify changes,
  typecheck, run project checks.
---

# Verify

Runs the project's own quality gates. Reads config keys: `verify.{test,test_frontend,lint,lint_frontend,typecheck,extra_checks}`.

Placeholders in command templates: `{files}` = space-separated changed files matching the
command's stack, `{name}` = test-name pattern derived from changed files.

## Scope to the change

Include **uncommitted work** — the three-dot diff alone misses staged/unstaged changes:

```bash
{ git diff --name-only --diff-filter=d origin/<default_branch>...HEAD
  git diff --name-only --diff-filter=d HEAD
  git diff --name-only --diff-filter=d --cached; } | sort -u
```

Split changed files by stack (e.g. `.rb` vs `.ts/.tsx/.js`) and run only the matching
commands. A config value of `null` means that gate doesn't exist in this project — skip it.

## Order

1. **Lint** — `verify.lint` / `verify.lint_frontend` with `{files}` substituted. Fix issues
   before moving on.
2. **Typecheck** — `verify.typecheck` if set.
3. **Tests** — `verify.test` / `verify.test_frontend`, scoped to specs/tests covering the
   changed code (the spec files touched, plus specs for changed source files). If tests
   fail: fix code or tests and re-run. **Do not proceed with failing tests.**
4. **Extra checks** — for each `verify.extra_checks` entry, evaluate its `when` condition
   against the diff; if it applies, run `run` and treat failure as blocking.

## Reporting

Report each gate as pass/fail with the failing output verbatim (trimmed to the relevant
lines). Never claim green without having run the command.
