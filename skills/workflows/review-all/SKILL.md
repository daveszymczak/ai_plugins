---
name: review-all
description: >-
  Agent: Review All. Check all my open PRs/MRs for unresolved review comments; for each
  one with pending feedback, run the review-followup flow (analyze, plan, fix, reply)
  with confirmation before each. Triggers on: check all MRs, check all PRs, review all
  MRs, respond to all reviews, handle all review comments, check my PRs, open MRs review.
---

# Review All

Scan all my open PRs/MRs for unresolved review comments, then handle each with the
`review-followup` flow.

**Golden rule:** One PR/MR at a time. Confirm before acting on each. Never batch actions
across PRs without explicit approval.

## Config

Resolve the project config first (`.ai/config.json`, else
`~/.cursor/state/ai-plugins/<project-dir-name>.json`; else run `setup`). Keys used:
`source_control.*` (the rest is used by the followup flow).

---

## Phase 1: Discover

Use the `pull-request` skill: list my open PRs/MRs; for each, count unresolved review
threads and **new** ones (no reply from me yet). Present an overview:

```
Open PRs with unresolved comments:

  !99586 — TICKET-140 Fix S3 multipart upload MD5 mismatch (2 unresolved, 1 new)
  !99587 — TICKET-120 Guard subscription cancellation (1 unresolved, 1 new)
  !99591 — TICKET-111 Add per-step logging (0 unresolved)

PRs needing attention: 2
```

None need attention → report that and stop.

## Phase 2: Process each PR/MR

Prioritize ones with new/unanswered comments. For each:

1. **Announce**: `--- !99586: TICKET-140 Fix S3 multipart upload MD5 mismatch ---`
2. **Checkout** its branch — require a clean tree first. If `git status --porcelain` is
   not empty, **stop and ask** what to do with those changes. Stash only if the user says
   so, with a marker (`git stash push -u -m "ai-plugins-review-all"`), and pop it at
   session end, reporting whether it applied cleanly. Use `gh pr checkout <n>` /
   `glab mr checkout <n>` so remote branches resolve correctly.
3. **Run the `review-followup` flow** for this PR: fetch threads → analyze & plan →
   confirmation gate → fixes + verify → commit & push → confirm replies → post replies
4. **Announce completion**: `Done with !99586 (1 fix, 2 replies). Moving to !99587...`

## Confirmation rules

- **Per-PR confirmation** before implementing fixes/replies
- **"skip"** → next PR without acting; **"stop"** → end the session
- **"go ahead with all"** → skip the "work on this PR?" question for the remaining PRs.
  It does not approve any write: each PR's plan, commit, push, and reply texts still get
  their own confirmation, as in `review-followup`.

Reply style: `~/.cursor/skills/personas/ghostwriter.md` (same as `review-followup`).

## Phase 3: Session summary

```
All done! Processed N PR(s):
  !99586 — 1 fix, 2 replies
  !99587 — 0 fixes, 1 reply
  !99591 — skipped (no unresolved comments)
```
