---
name: ship
description: >-
  Agent: Ship. Run the project's release process: merge-based (merge the approved PR),
  release-branch (create/push the team release branch + MR), or tag-based — then announce
  it. Use when shipping, releasing, or creating a release branch. Triggers on: ship,
  release, create release branch, team release, release branch, cut a release.
---

# Ship

Run the project's release process, per `release.strategy` in config.

## Config

Resolve the project config first (`.ai/config.json`, else
`~/.cursor/state/ai-plugins/<project-dir-name>.json`; else run `setup`). Keys used:
`release.*`, `source_control.*`, `chat.*`.

---

## Strategy: `merge`

Shipping = merging the approved PR.

1. Check merge readiness with the `pull-request` skill. Not ready → report what it
   returned and stop.
2. Show the user PR title, target, head commit, and merge method (`release.merge_method`
   from config; ask once and offer to save it if unset). **Confirm before merging — DO NOT
   merge without confirmation.**
3. Merge with the `pull-request` skill, pinned to the head commit from step 1, and report
   the merge commit it reads back.
4. If `release.announce_channel` is set, announce via the `chat` skill (confirm first;
   compose it as in "Announcements" below).

## Strategy: `tag`

1. Determine the next version: ask, or propose one from the last tag and the commits
   since it (`git describe --tags --abbrev=0`, `git log <last-tag>..HEAD --oneline`) and
   say it is a proposal.
2. Show the version, the commit it will tag, and the release-notes draft. **Confirm before
   tagging — DO NOT proceed without confirmation.** Then tag and push it with the
   `source-control` skill.
3. Create the release entry with the `pull-request` skill and the confirmed notes, and
   report the URL it reads back.
4. Announce if configured.

## Strategy: `release-branch`

Team release-branch process (dates, trains, squads from `release.defaults`).

### 1. Determine the date

User-provided, else the next allowed day: skip any weekday listed in
`release.defaults.no_release_days`.

### 2. Prepare

Work from a clean default branch. First note the current branch name (`git branch
--show-current`) — you will return to it *by name* in step 5. Resolve `$REMOTE` and the
default branch with the `source-control` skill's preflight.

If `git status --porcelain` is not empty, **stop and ask** what to do with those
changes. Stash only if the user says so, with a marker so the stash is findable later
(shell variables do not survive across invocations):

```bash
git stash push --include-untracked -m "ai-plugins-ship"   # only after the user agreed
git checkout "$DEFAULT" && git pull --ff-only "$REMOTE" "$DEFAULT"
```

### 3. Create the branch

If `release.script` is set, run it with `{date}`/`{squad}`/`{train}` substituted from
`release.defaults` (confirm values with the user first). Otherwise do it manually:
branch per `release.branch_format`, push with an empty commit, open an MR/PR targeting the
default branch via the `pull-request` skill.

Capture the branch name and MR/PR URL (query by source branch if the script doesn't print it).

### 4. Announce

Per `release.announce_method`:

- **webhook** — fire the configured workflow webhook (tool noted in `release.defaults`),
  after confirming the values with the user. Variable names must match the workflow's.
- **message** — post branch + MR URL to `release.announce_channel` via the `chat` skill
  (confirm first).
- **manual** — present the values for the user to paste, and wait for their confirmation
  that it's posted:

  ```
  Branch name: <branch>
  MR URL:      <url>
  ```

### 5. Restore state

Check out the original branch **by the name noted in step 2** (not `git checkout -`,
which may point elsewhere after intermediate checkouts). If you stashed in step 2, pop
the marked stash and report whether it applied cleanly:

```bash
git checkout <original-branch>
git stash list | grep -q "ai-plugins-ship" && git stash pop "$(git stash list | grep "ai-plugins-ship" | head -1 | cut -d: -f1)"
```

## Confirmation gates

- Confirm release values (date, squad/train, branch name) before creating anything.
- Confirm before every push, merge, or tag (per the universal gate rule).
- Confirm before any announcement is sent; for manual announce, wait for the user's "posted".

## Announcements

Compose the text in the voice of `~/.cursor/skills/personas/ghostwriter.md` (plus
`chat.language_note`, and `chat.writing_doc` when set), shaped with the `plain-writing`
skill, and run ghostwriter's "Before sending" check on it. Only then hand the finished
text to the `chat` skill. Branch, MR/PR URL, and tag come from the
commands' own output in this run, not from memory.
