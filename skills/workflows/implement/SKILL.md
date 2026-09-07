---
name: implement
description: >-
  Agent: Implementation. Full implementation lifecycle in any project: create branch,
  implement changes, self-review, verify (lint/tests), commit, push, create a PR/MR, and
  announce for review. Use when implementing a ticket, feature, bug fix, or any coding
  task end-to-end. Triggers on: implement, build, develop, work on, start ticket,
  implement ticket, implementation agent, create branch and PR, create branch and MR.
---

# Implement

End-to-end implementation workflow: branch → code → review → verify → commit → push → PR → talk.

## Config

Resolve the project config first (`.ai/config.json`, else
`~/.cursor/state/ai-plugins/<project-dir-name>.json`; if neither exists, run the `setup`
skill). Keys used: `source_control.*`, `review.*`, `tracker.*`, `chat.*`, `verify.*`,
`knowledge.*`, `extensions.implement`.

If `extensions.implement` lists any skills, load them now — they add mandatory
project/company steps (e.g. production-change prereview) on top of this flow. If a listed
skill path does not exist, **stop and tell the user** — never silently skip a mandatory
extension.

**Headless mode**: when this workflow runs as a background/parallel subagent (no user to
answer gates), apply the autonomy contract in `~/.cursor/skills/personas/builder.md`
— it replaces the confirmation gates and stops before push/PR/chat/tracker.

---

## Phase 1: Setup

### 1.1 Get the ticket (if the project has a tracker)

Use the `tracker` skill: extract the ticket ID from user input or ask, fetch summary,
description, and acceptance criteria; keep them for the implementation and PR description.
If `tracker.type` is `none`, take the task description from the user instead.

### 1.2 Create the branch

Use the `source-control` skill: branch from the up-to-date default branch, named per
`source_control.branch_format`.

### 1.3 Confirm the target branch

Default: `source_control.default_branch`. Ask only if the project uses release branches
(`release.strategy: "release-branch"`) — the target may be a team release branch instead.
Store for PR creation.

---

## Phase 2: Implement

### 2.1 Plan

Read the ticket/task and analyze the codebase to understand the relevant domain, existing
patterns, and where changes belong. Before coding, read the project's own guidance:

- `knowledge.rules_dir` (project rules / AGENTS.md) — mandatory when set
- `knowledge.context_doc` (shared language) and `knowledge.boundaries_doc` when set
- `knowledge.base_dir` knowledge base when it exists: read `INDEX.md`, then the files
  relevant to this change (usually `codebase.md`, `domain.md`, and `conventions.md` —
  the review-enforced standards; `operations.md` for anything touching alerts/pipelines).
  Built by the `learn` skill.

Follow the `coding-standards` skill for anything the project rules don't cover.

### 2.2 Code

Implement the changes following the project's conventions. Match neighboring code patterns.

---

## Phase 3: Review-Verify Loop

Repeat until everything passes.

1. **Self-review** the diff (`git diff --stat && git diff`) using the `code-review` skill's
   self-review checklist.
2. **Verify** using the `verify` skill: lint → typecheck → tests → extra checks, scoped to
   changed files. Fix and re-run until green. **Do not proceed with failing checks.**
3. **Independent review** (recommended for non-trivial changes): spawn a subagent with
   `~/.cursor/skills/personas/reviewer.md` as its persona. Write the full diff —
   **including uncommitted work** — to a file first
   (`git diff "origin/<default_branch>" > "$(mktemp -t review-diff)"`; two-dot form diffs
   against the working tree, so staged and unstaged changes are covered). Give the subagent
   only: that diff file, the ticket, the project config path, and paths to
   `knowledge.rules_dir` + the KB's `conventions.md` and `codebase.md` — NOT this
   conversation. Address blocking findings, loop back to step 2.

---

## Phase 4: Commit

Use the `source-control` skill: stage, generate the commit message per its format rules,
then show the message and **ask the user to confirm or edit before committing**.
Multiple commits are fine when work is logically separable.

---

## Phase 5: Push & Create PR/MR

### 5.1 Generate the description

Template: `review.pr_template` if set, else [templates/pr-description.md](templates/pr-description.md).
Fill every variable; testing steps follow the format below. If the template contains
checklists, check only items actually done in this session (e.g. tests written/run) —
never pre-check the rest.

### 5.2 Gate: confirm push + PR

Show the user: `git log --oneline <base>..HEAD`, `git diff --stat <base>..HEAD`, the
target branch, the PR/MR title, and the description. Ask to confirm pushing and creating
the PR/MR. **DO NOT proceed without confirmation.**

### 5.3 Push and create

Push via the `source-control` skill (`git push -u origin HEAD`), then use the
`pull-request` skill: create against the target branch with `review.reviewers`,
`review.labels`, and `review.assignee` from config, then apply the full description.

### 5.4 Extension steps

Run any steps required by the loaded `extensions.implement` skills (e.g. CAB/production-change
prereview) before announcing.

### 5.5 Transition the ticket

If the tracker supports it (`tracker.review_transition_id` or `tracker.review_status`
set), use the `tracker` skill to move the ticket to review. Failure here is logged,
never blocking.

### 5.6 Summary

```
Implementation Complete!

Branch:    <branch>
Commit(s): <messages>
PR/MR:     <url>
Target:    <target branch>
Reviewers: <from config>
Labels:    <from config>
Ticket:    <tracker url, if any>
```

---

## Phase 6: Announce for review

If `chat.type` is not `none`: use the `chat` skill to post a review request (PR URL + title,
composed per `chat.language_note`) to `chat.channel`. **Confirm the message before sending.**
If the project has no chat, the workflow ends at the summary.

---

## Testing Steps Format

Testing steps in the PR description should let a reviewer verify the change quickly.

**Backend changes** — a runnable console/REPL script (numbered steps, copy-pasteable):

```markdown
1. Find a test record
` ` `
record = Model.where(...).first
puts record.id
` ` `
2. Run the new behavior
` ` `
result = SomeService.new(record).call
puts result.inspect
` ` `
3. Verify side effects (logs, DB state)
```

**Frontend changes** — numbered manual steps: navigate, act, expected result.

Rules: print intermediate values; comment out destructive operations with
`# uncomment to execute`; number each step with a short title.
