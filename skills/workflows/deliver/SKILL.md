---
name: deliver
description: >-
  Agent: Delivery. Plan-driven implementation from plan to PR/MR: plan the work (or analyze
  an existing plan), build it in small committed steps where every step passes verify,
  unslop, and a two-agent independent review, then run the plan's test plan, static
  analysis, and a four-agent review of the whole branch; findings loop back as fix steps
  until clean; the PR/MR follows the repo's template. Use for multi-step features and any
  change big enough to deserve a plan. Triggers on: deliver, deliver ticket, plan and
  build, build from plan, implement the plan, step by step implementation, full delivery.
---

# Deliver

Plan → approve → (step → verify → unslop → 2 reviewers → commit)* → test plan → static
analysis → 4 reviewers → fix steps until clean → PR/MR from the repo template.

For a small, single-commit change use `implement` instead.

## Config

Resolve the project config first (`.ai/config.json`, else
`~/.cursor/state/ai-plugins/<project-dir-name>.json`; if neither exists, run the `setup`
skill). Keys used: `source_control.*`, `review.*`, `tracker.*`, `chat.*`, `verify.*`
(including `verify.static_analysis`), `knowledge.*`, `release.strategy`,
`extensions.deliver`.

If `extensions.deliver` lists any skills, load them now: they add mandatory project steps.
If a listed skill path does not exist, **stop and tell the user**; never silently skip a
mandatory extension.

This workflow is interactive. It has no headless mode; for background work use
`implement` with `~/.cursor/skills/personas/builder.md`.

## Gates

Exactly two user gates, both mandatory:

1. **Plan approval** (end of Phase 1). Approval covers creating the branch and every local
   step commit, including fix steps added later by the review loop. No per-commit prompt.
2. **Push + PR/MR** (Phase 4). **DO NOT push or create the PR/MR without confirmation.**

The workflow also stops and asks when: a review loop does not converge (limits below), the
plan turns out wrong for a design decision, a step needs something the plan did not
approve (migration, new dependency, area the project rules mark as sensitive), or a test
scenario is destructive or needs a shared environment.

## State file

One markdown file per delivery, always machine-local (never staged, never in the repo):
`~/.cursor/state/ai-plugins/deliver/<project-dir-name>/<slug>.md`, where `<slug>` is the
ticket ID plus a kebab summary, or a kebab summary when there is no ticket. Format:
[templates/delivery-plan.md](templates/delivery-plan.md).

It holds the approved plan (outcome, steps with "Done when", test plan), progress (commit
SHA per step), deferred non-blocking findings, and round counters. Update it after every
step, commit, and review round, so a new `/deliver` run can resume.

**Resume:** at start, list `~/.cursor/state/ai-plugins/deliver/<project-dir-name>/`. If a
state file names the current branch, show its progress and ask whether to resume from the
first unchecked step. Before resuming, check that each recorded SHA is in
`git log` of the branch; a missing SHA means the history changed, so stop and ask.

---

## Phase 1: Plan

### 1.1 Get the work

Input is a ticket ID, a path to a plan file, or a task description. With a ticket, use the
`tracker` skill to fetch summary, description, and acceptance criteria. Read the project
guidance the same way `implement` 2.1 does (`knowledge.rules_dir`, context and boundaries
docs, knowledge base `INDEX.md`, `codebase.md`, `domain.md`, `conventions.md`).

Look for an existing plan: the path the user gave, a file in `knowledge.plans_dir` matching
the ticket ID, or a resumable state file. Found → 1.3. None → 1.2.

### 1.2 No plan: create one

Run steps 1-3 of the `plan-ticket` flow (declared orchestrator exception: `deliver` runs
it, see `AGENTS.md`), including its context pass and its "Do not guess" rule. Save the plan
to `knowledge.plans_dir` when set, as `plan-ticket` does. Do not post it to the ticket
unless the user asks.

The plan must end up with all three of:

- **Expected outcome:** observable behavior when the work is done, in terms a reviewer can
  check, not a restated summary.
- **Steps:** ordered; each step is one logical commit that leaves the build green, with a
  **Done when** line naming the check that proves it (test, command output, behavior).
  Prefer 3-8 steps. A step that cannot be verified on its own is merged into its neighbor.
- **Test plan:** automated tests to add or run, plus manual scenarios (precondition,
  action, expected result) for anything tests cannot prove.

### 1.3 Plan exists: analyze it

Read the plan in full, then compare it to the code and the current branch:

- What is already done: cite the commit or file:line that shows it.
- What is left to build, and the expected outcome.
- Gaps: missing outcome, steps without "Done when", no test plan, steps that contradict
  the code you read, or references to files/APIs that do not exist. Fill each gap and mark
  it `(added)` so the user sees what you wrote versus what the plan said.

### 1.4 Gate: approve the plan

Show a one-screen brief: outcome, numbered steps with "Done when", test plan, what is
already done, gaps you filled, open questions, target branch. Target branch: as
`implement` 1.3. **DO NOT start Phase 2 without approval.** Edits from the user go into the
plan; show the changed parts again.

After approval: create the branch with the `source-control` skill (it stops on a dirty
tree), unless resuming on an existing branch. Write the state file.

---

## Phase 2: Step loop

For each unchecked step, in order. Before each step, post one progress line:
`Step N/M: <step title>`.

### 2.1 Build

Implement only this step. Follow `implement` 2.2: match neighboring code, the `coding-standards`
skill where project rules are silent, and the no-guessing rule (`prove-it` section A: every
hunk is necessary and valid). Tests named in the step's "Done when" are written in this
step, with the `testing-patterns` skill.

Out-of-scope problems found along the way go into the state file under "Deferred
findings", not into this step's diff.

### 2.2 Verify

Use the `verify` skill scoped to this step's changed files (uncommitted work included).
Fix and re-run until green. **Do not continue with a failing gate.** Run the step's "Done
when" check and keep its output as evidence.

### 2.3 Unslop

Apply the `unslop` skill to this step's diff: code, comments, docs, and test names. Then
re-run `verify` if unslop changed code.

### 2.4 Two-agent review

Write the step diff to a file. Mark new files first so the diff includes them:

```bash
git add -N <new files this step created>
STEP_DIFF=$(mktemp -t step-diff) && git diff HEAD > "$STEP_DIFF"
```

Spawn **two reviewer subagents in parallel** (same turn), each with
`~/.cursor/skills/personas/reviewer.md` as its persona, `Scope: step`, and one focus from
[references/review-focuses.md](references/review-focuses.md): `step-spec` and
`step-quality`. Give each only: the diff file path, the step text with its "Done when",
the plan's outcome, the project config path, the paths to `knowledge.rules_dir` and the
KB's `conventions.md` and `codebase.md`, and the focus definition. Never this
conversation.

Handle the verdicts:

- **Fail closed.** A reviewer that failed, timed out, or returned findings without
  file:line evidence counts as REQUEST CHANGES; re-spawn it once, then treat it as a
  blocker you report.
- Check every blocking finding against the code before acting (`prove-it` section B). A
  finding you can disprove is answered with the proof, not silently dropped.
- Real blockers: fix, then back to 2.2. Non-blocking findings: add to "Deferred findings"
  with file:line.
- **Limit:** 3 review rounds per step. Still blocked after round 3 → stop, show the open
  findings and what you tried, and ask.

### 2.5 Commit

Commit locally with the `source-control` skill (its staging and message rules; the
message describes the step's outcome). No confirmation prompt: plan approval covers it.
Check the step in the state file with the short SHA. Post one line:
`Step N/M committed <sha>: <message>`.

---

## Phase 3: Whole-branch verification

The working tree must be clean (all steps committed). Resolve `$REMOTE` and `$DEFAULT` with
the `source-control` skill.

### 3.1 Test plan

1. Run the `verify` skill on every file changed on the branch, not just the last step.
2. Execute each item of the plan's test plan. Automated: run it. Manual scenarios: run
   them with what the project offers (console script, local server plus curl, browser
   automation when available). Destructive scenarios or ones needing a shared environment:
   ask first.
3. Record each scenario in the state file as `pass`, `fail`, or `not verifiable` with the
   evidence (command plus output, or the reason it cannot be run here). A failure is a
   blocker.

### 3.2 Static analysis

Use the `verify` skill's static analysis gate on the branch's changed files
(`verify.static_analysis`). When it is not configured, the skill bootstraps it (detect,
confirm, persist); if the user declines, record "static analysis: not configured" for the
summary and the PR. Keep the full output in a file for the security reviewer.

### 3.3 Four-agent review

```bash
BRANCH_DIFF=$(mktemp -t branch-diff) && git diff "$REMOTE/$DEFAULT"...HEAD > "$BRANCH_DIFF"
```

Spawn **four reviewer subagents in parallel**, persona
`~/.cursor/skills/personas/reviewer.md`, `Scope: branch`, one focus each from
[references/review-focuses.md](references/review-focuses.md): `correctness`, `security`,
`tests`, `completeness`. Give each: the branch diff file, the plan (outcome, steps, test
plan), the project config path, the rules and KB paths as in 2.4, and the focus
definition. Additionally: `security` gets the static analysis output file; `tests` gets
the test plan results from 3.1; `completeness` gets the deferred findings list.

### 3.4 Merge findings

Deduplicate across reviewers (same file:line and same problem = one finding, keep the
strongest severity). Verify each one per `prove-it` section B and keep a proof row.
Classify:

- **Must fix:** blocking findings that survived verification, failed test scenarios,
  static analysis errors introduced by the branch.
- **Deferred:** non-blocking findings, kept for the user's decision at the PR gate.

Must-fix list empty → Phase 4. Otherwise append one **Fix N** step per finding (or per
tightly related group) to the state file, each with its own "Done when", then run Phase 2
for those steps and Phase 3 again in full.

**Limit:** 3 whole-branch rounds. Still must-fix findings after round 3 → stop, show them
with proof rows, and ask.

---

## Phase 4: PR/MR

### 4.1 Description

Template: the `pull-request` skill's "Description template" procedure (config template,
then the repo's own template, then the generic one). Fill every section from verified
facts: ticket, commits, the test plan results from 3.1, and static analysis status.
Untested or `not verifiable` scenarios go into the testing section as steps for the
reviewer (format: `implement` "Testing Steps Format"). Check template checkboxes only for
work actually done in this run; never pre-check the rest.

Shape it with the `plain-writing` skill, then apply the `unslop` skill to the text, then
run ghostwriter's "Before sending" check (`~/.cursor/skills/personas/ghostwriter.md`). Do
not present a description that fails.

### 4.2 Gate: confirm push + PR/MR

Show: `git log --oneline "$REMOTE/$DEFAULT"..HEAD`, `git diff --stat "$REMOTE/$DEFAULT"...HEAD`,
the target branch, the title, the description, the test plan results, static analysis
status, and the deferred findings (the user may turn any of them into a Fix step, which
reruns Phases 2-3). **DO NOT proceed without confirmation.**

### 4.3 Push, create, and follow-up

1. Push with the `source-control` skill and create the PR/MR with the `pull-request`
   skill (reviewers, labels, assignee from config); report what it reads back.
2. Run steps required by loaded `extensions.deliver` skills.
3. Tracker transition and chat announcement: exactly as `implement` 5.5 and Phase 6, each
   with its own confirmation. Skip when the project has no tracker or chat.
4. Mark the state file `Status: delivered` with the PR/MR URL.

### 4.4 Summary

```
Delivered

Branch:     <branch>
Steps:      <N planned + K fix steps>, <commit count> commits
Tests:      <pass>/<total> scenarios, <not verifiable count> left for the reviewer
Static:     <tool: result> | not configured
Reviews:    <step rounds total>, <branch rounds>
Deferred:   <count, or "none">
PR/MR:      <url>
Ticket:     <url, if any>
```
