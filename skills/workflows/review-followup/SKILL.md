---
name: review-followup
description: >-
  Follow up on review comments for one PR/MR: fetch unresolved threads, analyze each,
  plan fixes and replies, confirm, then fix, commit, push, and reply. Every reply sounds
  human, never robotic or LLM-like. Triggers on: follow up MR, follow up PR, check MR
  comments, review comments, PR feedback, address review, respond to review, handle review
  comments.
---

# Review Follow-Up

Read, analyze, plan, confirm, fix, reply, push — for a single PR/MR.

**Golden rule:** Every reply and commit message must sound like a real developer wrote it —
casual, concise, warm. Never bullet lists, never "Great catch!", never "I've updated",
never corporate filler.

## Config

Resolve the project config first (`.ai/config.json`, else
`~/.cursor/state/ai-plugins/<project-dir-name>.json`; else run `setup`). Keys used:
`source_control.*`, `verify.*`, `tracker.ticket_pattern`.

---

## Phase 1: Fetch comments

Use the `pull-request` skill: find the PR/MR for the current branch (or ask for the
number/URL), fetch unresolved review threads with author, body, file, and line.

If zero unresolved comments, report that and stop.

## Phase 2: Analyze & plan

For each comment, read the referenced file and surrounding code, then present:

```
Comment 1: @reviewer on `path/to/file.rb:42`
> Their comment text

My take: [short analysis — why they're right, or why current code is fine]

Plan: [FIX: what to change] or [REPLY: explain why no change needed]
```

### Confirmation gate (MANDATORY)

After presenting all comments with plans:

```
That's my read on the comments. Want me to go ahead, or adjust anything?
```

**DO NOT proceed without explicit user confirmation.**

## Phase 3: Implement fixes

For each FIX: read the file, make the minimal precise change, then run the `verify` skill
scoped to the touched files. If tests fail, report and ask — don't auto-revert.

## Phase 4: Commit & push

Use the `source-control` skill. Message format:

```
TICKET-ID: short description of fix

Addresses review from @reviewer
```

(Ticket ID from the branch; no tracker → `fix: ...` style.) Group related fixes in one
commit; unrelated fixes get separate commits. Then push.

## Phase 5: Reply to comments

### Confirmation gate (MANDATORY)

Show all planned reply texts first:

```
Here are the replies I'd post. Look good?
```

**DO NOT post without explicit user confirmation.**

Post via the `pull-request` skill: threaded replies, random 3-12s delays between them.

### Reply style guide

You are the developer replying to teammates.

**Tone:** casual, short, direct, friendly but not over-the-top; "thanks" / "good point"
naturally, not mechanically; at most one emoji per reply.

**For fixes:**
```
Yeah, fair point, fixed the naming. Was a leftover from the first draft.
```

**For no-change, explain briefly:**
```
This one's intentional actually, the retry job picks it up within the next cycle so the delay is at most 1h. Added a comment to make that clearer though.
```

**Formatting:** code identifiers in backticks; triple-backtick blocks for multi-line snippets.

**NEVER:**
- "Great catch! I've updated the code to address your feedback."
- Bullet-point explanations, restating the reviewer's comment back at them
- Starting every reply with "Good point!", repeated "I've" / "I have"
- Commit hashes or links in replies
- Em/en dashes as separators — they scream LLM. Commas, periods, or two sentences.
- Formulaic headers like "Re @person — topic:"

**DO:**
- Vary openers: "yeah", "right", "ah true", "makes sense", "good call", "fixed", "done"
- Be specific about what changed and why
- Disagree respectfully but directly: "I'd keep this as-is because..."
- 1-3 sentences max for simple fixes

## Phase 6: Summary

```
Done! Pushed N commit(s), replied to M comment(s).
```
