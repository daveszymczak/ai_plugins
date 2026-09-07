---
name: source-control
description: >-
  Git primitive: create work branches, write commit messages, commit, and push, following
  the project config's branch and commit conventions. Model-invoked by workflows
  (implement, review-followup, ship). Use for branch creation, commit message generation,
  or push mechanics in any repo. Triggers on: create branch, commit changes, branch naming,
  commit message format, push branch.
---

# Source Control

Branch, commit, and push mechanics. Reads config keys: `source_control.default_branch`,
`source_control.branch_format`, `tracker.ticket_pattern`.

## Create a work branch

Always branch from the up-to-date default branch:

```bash
DEFAULT=$(jq -r '.source_control.default_branch' <config>)
git fetch origin "$DEFAULT"
git checkout -b "$BRANCH_NAME" "origin/$DEFAULT"
```

Branch name from `source_control.branch_format`:

- `{TICKET}-{Kebab-Summary}` → `ACT-3852-Metrics-And-Alerting` (ticket ID + kebab-case summary,
  capitalized words)
- `{type}/{kebab-summary}` → `feat/metrics-and-alerting`, `fix/s3-md5-mismatch`
  (types: `feat`, `fix`, `chore`, `refactor`)

## Commit messages

Format depends on whether the project has a tracker:

- Tracker ticket in scope: `TICKET-ID: concise change description`
- No ticket: `type: concise change description` (conventional-commit style)

Rules (always):

- Sentence case, no trailing period, under 72 characters
- Imperative mood: add, fix, update, remove, refactor
- Describe WHAT and WHY, never file or method names

Good: `ACT-3852: add metrics and alerting for archival pipeline` / `fix: handle empty
webhook payloads`. Bad: `update archival_alert_publisher.rb`.

Review-fix commits may append context on a second line: `Addresses review from @reviewer`.

## Commit and push

Stage deliberately — review before blanket-adding:

```bash
git status --short          # review what would ship; watch for untracked strays
git add <files the task touched>   # git add -A only after confirming the untracked list
git commit -m "<message>"
git push -u origin HEAD
```

Never stage local-only artifacts: `.ai/` state, editor configs, `.env*`, credentials,
scratch files. When `git status` shows untracked files you didn't create, ask.

- Multiple commits are fine when work is logically separable; unrelated fixes get separate commits.
- Force pushes only with `--force-with-lease`, only after a rebase the user asked for.
- Extracting a ticket ID from the current branch: `git branch --show-current | grep -oE "<tracker.ticket_pattern>"`.
