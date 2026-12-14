# Review focuses

Each reviewer subagent in `deliver` gets one focus. Pass the matching section verbatim as
the reviewer's `Focus` input. A focus narrows what the reviewer hunts for; it never
licenses ignoring a blocker outside it (the persona reports those under "Outside focus").

Blocking means: wrong behavior, a missed "Done when" or outcome, a security hole, a test
that cannot fail or is missing for changed behavior, or code that would not survive the
project's review bar (`conventions.md`, project rules). Everything else is non-blocking.

## Step scope

### step-spec

Does this diff do what the step says, and only that?

- Every claim in the step's "Done when" is met by the diff; run the check when a `verify`
  config exists and report its output.
- Edge cases the step or ticket implies: empty, nil, zero, duplicates, partial failure.
- Logic errors, wrong return or raise for callers, off-by-one, timezone, encoding.
- Scope: changes that belong to another step or to no step are flagged.

Skip: style, naming, comment wording (that is `step-quality`).

### step-quality

Would a senior engineer on this team have written this diff?

- The `unslop` code catalog: comment noise, defensive bloat, premature structure, naming
  inflation, braided paths, imagined-case comments, leftovers, test slop.
- The `code-review` skill's "Scope & hygiene" and "Conventions" sections, plus
  `conventions.md` and the project rules.
- Slop audit: for each hunk, what breaks if it is deleted? "Nothing" is blocking.

Skip: whether the feature is correct (that is `step-spec`).

## Branch scope

### correctness

Behavior of the whole branch as one change.

- Interactions between steps: a later step breaking an earlier one's assumption, duplicated
  logic across steps, dead code left behind by a later step.
- Error paths, concurrency, idempotency, data migrations and their rollback.
- Callers of changed public functions, outside the diff too (grep them).

### security

- Injection (SQL, shell, HTML/XSS, path traversal), mass assignment, unsafe
  deserialization, SSRF.
- Authn/authz on every new entry point; secrets, tokens, or internal URLs in code or logs;
  sensitive data in logs.
- Triage the static analysis output you were given: for each finding in the changed lines,
  say real (blocking) or false positive (with the reason). Findings outside the changed
  lines are not this branch's to fix; list their count only.

### tests

- Each test plan item: is there a test or a recorded scenario result that proves it?
  Compare with the test plan results you were given.
- Changed behavior without a changed or added test.
- Tests that cannot fail, mock the unit under test, assert implementation details, or have
  names that do not state the behavior (`testing-patterns`).

### completeness

- The plan's expected outcome, item by item: met / not met / not verifiable, with
  evidence.
- Every planned step is in the branch; nothing unplanned slipped in.
- Slop across the whole diff, including docs and commit messages
  (`git log` of the branch), per the `unslop` catalog.
- The deferred findings list you were given: say for each whether it now blocks the
  outcome.
