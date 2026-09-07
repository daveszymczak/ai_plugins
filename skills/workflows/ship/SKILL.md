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

1. Confirm the PR is approved and checks are green (`pull-request` skill).
2. Merge with the project's preferred method (ask once, remember in config if stable).
3. If `release.announce_channel` is set, announce via the `chat` skill (confirm first).

## Strategy: `tag`

1. Determine the next version (semver from commit history, or ask).
2. Tag on the default branch and push: `git tag vX.Y.Z && git push origin vX.Y.Z`.
3. Create the release entry (`gh release create` / `glab release create`) with generated notes.
4. Announce if configured.

## Strategy: `release-branch`

Team release-branch process (dates, trains, squads from `release.defaults`).

### 1. Determine the date

User-provided, else the next allowed day: skip any weekday listed in
`release.defaults.no_release_days`.

### 2. Prepare

Work from a clean default branch; stash and restore around the operation:

```bash
if [ -n "$(git status --porcelain)" ]; then git stash --include-untracked; STASHED=1; fi
git checkout <default_branch> && git pull origin <default_branch>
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

```bash
git checkout -
[ -n "$STASHED" ] && git stash pop || true
```

## Confirmation gates

- Confirm release values (date, squad/train, branch name) before creating anything.
- Confirm before any announcement is sent; for manual announce, wait for the user's "posted".
