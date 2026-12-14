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

**No guessing.** Config values are claims: check them against the repo before acting. When
a value is missing, ambiguous, or contradicts the repo, stop and report it; never fall
back to a default such as `main`, `master`, or `origin`.

## Preflight

Run before any branch, commit, or push:

```bash
git rev-parse --show-toplevel        # the repo you are actually in
git remote -v                        # the remote you will push to exists
git branch --show-current
git status --short
```

- In a multi-repo workspace, confirm the repo root is the one the task targets.
- `$REMOTE` = the remote the current branch tracks (`git rev-parse --abbrev-ref @{upstream}`,
  the part before `/`); for a new branch, the remote whose URL matches the config's
  `source_control.host` and `project`. No match or more than one → ask.

## Create a work branch

Resolve and check the default branch:

```bash
DEFAULT=$(jq -r '.source_control.default_branch // empty' <config>)
REMOTE_HEAD=$(git symbolic-ref --short "refs/remotes/$REMOTE/HEAD" 2>/dev/null)  # e.g. origin/main
git fetch "$REMOTE"
git rev-parse --verify --quiet "$REMOTE/$DEFAULT" >/dev/null || echo "$REMOTE/$DEFAULT missing"
```

- Config empty → use the remote's HEAD, and show which value you used.
- Config and remote HEAD disagree, or `$REMOTE/$DEFAULT` does not exist → stop and ask.
- Uncommitted changes in the working tree → stop and ask; never stash or carry them silently.

```bash
git checkout -b "$BRANCH_NAME" "$REMOTE/$DEFAULT"
```

Before creating, check that the name is free (`git rev-parse --verify --quiet "$BRANCH_NAME"`,
`git ls-remote --heads "$REMOTE" "$BRANCH_NAME"`). Taken → ask whether to reuse it.

Branch name from `source_control.branch_format`:

- `{TICKET}-{Kebab-Summary}` → `ACT-3852-Metrics-And-Alerting` (ticket ID + kebab-case summary,
  capitalized words)
- `{type}/{kebab-summary}` → `feat/metrics-and-alerting`, `fix/s3-md5-mismatch`
  (types: `feat`, `fix`, `chore`, `refactor`)

The ticket ID and summary come from the ticket the calling workflow fetched or from the user, never
from memory. Show the name before creating the branch.

## Commit messages

Format depends on whether the project has a tracker:

- Tracker ticket in scope: `TICKET-ID: concise change description`
- No ticket: `type: concise change description` (conventional-commit style)

Rules (always):

- Sentence case, no trailing period, under 72 characters
- Imperative mood: add, fix, update, remove, refactor
- Describe WHAT and WHY, never file or method names
- Every claim in the message matches the staged diff (`git diff --cached`). The WHY comes
  from the ticket or the user; if neither gives one, describe only the WHAT.

Good: `ACT-3852: add metrics and alerting for archival pipeline` / `fix: handle empty
webhook payloads`. Bad: `update archival_alert_publisher.rb`.

Review-fix commits may append context on a second line: `Addresses review from @reviewer`.

## Commit and push

Stage deliberately — review before blanket-adding:

```bash
git status --short          # review what would ship; watch for untracked strays
git add <files the task touched>   # git add -A only after confirming the untracked list
git commit -m "<message>"
git push -u "$REMOTE" HEAD
```

Never stage local-only artifacts: `.ai/` state, editor configs, `.env*`, credentials,
scratch files. When `git status` shows untracked files you didn't create, ask.

- Multiple commits are fine when work is logically separable; unrelated fixes get separate commits.
- Force pushes only with `--force-with-lease`, only after a rebase the user asked for.
- Extracting a ticket ID from the current branch: `git branch --show-current | grep -oE "<tracker.ticket_pattern>"`.
  Exactly one match → use it. Zero or several → ask; never pick one.
- After pushing, confirm the remote has the commit: `git rev-parse HEAD` equals
  `git rev-parse @{upstream}`. A rejected or partial push is reported verbatim, never
  retried with force.

## Tag and push a tag

The version and the commit come from the calling workflow, confirmed by the user.

```bash
git rev-parse --verify --quiet "refs/tags/$TAG" && echo "$TAG exists locally"
git ls-remote --tags "$REMOTE" "refs/tags/$TAG"   # any output = taken on the remote
git tag -a "$TAG" -m "$TAG" "$COMMIT"
git push "$REMOTE" "refs/tags/$TAG"
git ls-remote --tags "$REMOTE" "refs/tags/$TAG^{}"   # read back: must print $COMMIT
```

A tag that already exists → stop and ask; never move or overwrite a tag.

## Diff base for review

Review diffs compare against `$REMOTE/$DEFAULT`, resolved as in "Create a work branch":

```bash
git fetch "$REMOTE"
git diff "$REMOTE/$DEFAULT"   # two-dot form: includes staged and unstaged work
```
