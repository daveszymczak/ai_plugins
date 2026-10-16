---
name: review-pr
description: >-
  Review someone else's PR/MR for correctness, regressions, risk, and missing tests.
  Returns verified findings (P0/P1/P2, open questions, verdict) to the user with a proof
  row per finding. Drafts postable comments only when asked, and posts nothing without
  confirmation. Triggers on: review PR, review this MR, review someone's PR, audit PR,
  is this PR ready to merge, merge-readiness.
---

# Review PR

Gather → read at PR head → find → verify → classify → present. Friendly in substance,
ruthless about accuracy. Read-only toward the author's branch.

## Config

Resolve the project config first (`.ai/config.json`, else
`~/.cursor/state/ai-plugins/<project-dir-name>.json`; else run `setup`). Keys used:
`source_control.*`, `tracker.*`, `knowledge.*`, `verify.*`, `chat.language_note`,
`chat.writing_doc`, `extensions.review-pr`.

If `extensions.review-pr` lists any skills, load them now: they carry the project's review
bar (team conventions, cross-service contracts, area checklists). If a listed path does
not exist, **stop and tell the user**.

## Inputs

PR/MR URL or number. Optional depth: quick triage or full review (default full).

## 1. Gather context

Use the `pull-request` skill: title, body, base and head branches, author, commits, changed
files, diff, existing review threads. Fetch the PR head locally for anything non-trivial
so you can read whole files.

Use the `tracker` skill for linked tickets: acceptance criteria and what is explicitly out
of scope. Do not raise must-fix findings for follow-ups the PR documents.

## 2. Read the change

Read every changed file in full at the PR head, not hunks. Trace new or changed methods
to their callers. When the change consumes another service's result or event, read the
producer on its default branch.

Check against, in order: project rules (`knowledge.rules_dir`), the knowledge base's
`conventions.md` when present, the loaded extensions, then the `code-review` checklist
(correctness, scope, conventions, security, tests). Also:

- Contract compatibility: API, message, payload, schema changes and their consumers
- Ordering, out-of-order delivery, retries, idempotency, partial failure and rollback
- Observability: can someone debug this in production
- Doc drift: PR body and README claims match the code

## 3. Verify every finding

Apply the `prove-it` skill, section B. Grep for existing tests before claiming one is
missing. Walk lock and retry paths step by step before claiming a race. No proof → Open
question, not a finding.

## 4. Classify

- **P0:** verified correctness, data, security, or CI break with a concrete failure mode
- **P1:** verified; you would request changes on a teammate's PR
- **P2:** nit or follow-up candidate
- **Open question:** plausible but unproven, or intentionally ambiguous

Prioritize correctness over style.

## 5. Present to the user

Findings are written to the user, pointing at files and symbols, not as copy-paste
comments.

```markdown
## PR review: <repo>#<number>

### Finding verification
| ID | Severity | Claim | Proof |
|----|----------|-------|-------|

### Findings
- [P0] F1 ... (file:line, suggested fix)

### Open questions
### Test gaps
### Verdict
<"No blocking issues found." | "Request changes: F1, F2">
```

If you declare tests missing or the PR ready to merge, run the `verify` skill on the PR
head when the project allows it, and cite only what you ran.

## 6. Postable comments (only when asked)

Only if the user asks for comment text: draft per finding in the voice from
`~/.cursor/skills/personas/ghostwriter.md` (plus `chat.language_note` and
`chat.writing_doc` when set), run `prove-it` section C, and show the verification table
before the drafts.

**DO NOT post comments, approve, or request changes without explicit confirmation of the
exact text.** Never resolve threads or push to the author's branch.
