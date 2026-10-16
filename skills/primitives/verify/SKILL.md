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
command's stack, `{name}` = test-name pattern for the changed code.

**No guessing.** A gate is green only when you ran its command in this session and it
exited 0. Everything else is reported as what it is: skipped, not configured, not run, or
failed.

- `{name}`: build it from test names you read in the test files that cover the change
  (grep the test file for the names). If you cannot point to the tests it selects, run
  the test files directly or ask; never invent a pattern and report it as coverage.
- **Which tests cover a file:** only tests you found (a test file you changed, a test that
  references the changed class/function, or the project's documented mapping). No test
  found for a changed source file → report "no test found for X", not "covered".

## Scope to the change

Include **uncommitted work** — the three-dot diff alone misses staged/unstaged changes:

```bash
{ git diff --name-only --diff-filter=d <remote>/<default_branch>...HEAD
  git diff --name-only --diff-filter=d HEAD
  git diff --name-only --diff-filter=d --cached
  git ls-files --others --exclude-standard; } | sort -u   # new files git does not track yet
```

`<remote>/<default_branch>` must exist (`git rev-parse --verify`); if it does not, stop
and report it rather than diffing against something else.

Split changed files by stack (e.g. `.rb` vs `.ts/.tsx/.js`) and run only the matching
commands. A config value of `null` means that gate doesn't exist in this project — skip it
and list it as "not configured". If every gate is null, say "no checks configured";
never "verified".

## Order

1. **Lint** — `verify.lint` / `verify.lint_frontend` with `{files}` substituted. Fix issues
   before moving on.
2. **Typecheck** — `verify.typecheck` if set.
3. **Tests** — `verify.test` / `verify.test_frontend`, scoped to specs/tests covering the
   changed code (the spec files touched, plus specs for changed source files). If tests
   fail: fix code or tests and re-run. **Do not proceed with failing tests.**
4. **Extra checks** — for each `verify.extra_checks` entry, evaluate its `when` condition
   against the diff; if it applies, run `run` and treat failure as blocking. If you cannot
   tell from the diff whether `when` applies, ask; never skip it silently.

## Reporting

Report each gate with the exact command run, its exit code, and pass/fail, with the
failing output verbatim (trimmed to the relevant lines). Never claim green without having
run the command.

- A test that failed and passed on re-run is reported as flaky with both outputs, not as
  green.
- A command that could not start (missing tool, missing env, wrong directory) is
  "not run", with the error, not a pass or a failure of the code.

```
lint:      pass  (rubocop app/x.rb, exit 0)
typecheck: not configured
tests:     FAIL  (bin/test test/x_test.rb, exit 1) <failing lines>
extra:     not run: <check> (when unclear, asked)
```
