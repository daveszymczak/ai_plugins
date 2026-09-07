---
name: morning-routine
description: >-
  Agent: Morning Routine. Daily kickoff that scans chat for mentions and alerts, checks
  all open PRs/MRs for new review comments, checks the tracker for assigned work, and
  presents a prioritized summary with suggested next actions. Triggers on: morning routine,
  good morning, start my day, daily standup, what's on my plate, morning agent, daily check.
---

# Morning Routine

Daily kickoff. Gathers chat, PRs/MRs, and tracker state in parallel, then presents a
prioritized briefing.

## Config

Resolve the project config first (`.ai/config.json`, else
`~/.cursor/state/ai-plugins/<project-dir-name>.json`; else run `setup`). Keys used:
`chat.*`, `source_control.*`, `tracker.*`, `knowledge.base_dir`. Sources with
`type: "none"` are skipped — the briefing covers whatever the project has.

---

## Step 1: Gather everything (in parallel)

### 1.1 Chat — mentions and alerts

Use the `chat` skill's scanning mode over `chat.monitor_channels`: direct mentions of me,
production errors/alerts, unanswered questions to the team, announcements.

When triaging a production alert, check the knowledge base (`knowledge.base_dir`) —
`operations.md` and `history.md` often already name the failure pattern and response.

### 1.2 PRs/MRs — review state

Use the `pull-request` skill: list my open PRs/MRs, and for each count unresolved review
threads and **new** ones (no reply from me yet).

### 1.3 Tracker — my assigned work

Use the `tracker` skill: my tickets in the current sprint/iteration (by priority and
status), plus my tickets sitting in review.

---

## Step 2: Present the briefing

```
Good morning! Here's what needs attention:

## Reviews on my PRs
  !99627 — TICKET-123 Retry dead transactions (2 new comments)
  !99586 — TICKET-140 Fix S3 MD5 mismatch (0 new) ✓

## My tickets
  In Progress:  TICKET-133 — ... [High]
  To Do:        TICKET-200 — ... [Medium]
  In Review:    TICKET-111 — ...

## Chat
  🔴 1 prod error in #alerts (4h ago)
  💬 Question about retry threshold in #team-channel

## Suggested priority
  1. Respond to PR reviews (2 with new comments)
  2. Check the prod error
  3. Continue TICKET-133
```

Presentation rules:

- Scannable, short lines; highlight what needs action (new comments, unanswered mentions)
- Urgency order: production errors > review responses > sprint work
- Surface what matters, skip details
- All clear → say so: "All caught up! No new reviews, no alerts."

---

## Step 3: Offer next actions

```
What would you like to tackle first?
  1. Respond to reviews (review-all)
  2. Check the prod error
  3. Start a ticket (implement)
  4. Plan a ticket (plan-ticket)
```

Wait for the user's choice, then hand off to the chosen workflow.
