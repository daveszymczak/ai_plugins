---
name: pull-request
description: >-
  PR/MR primitive: create, update, list, read review threads, check merge readiness, merge,
  and create releases via the CLI the project config selects (gh for GitHub, glab for
  GitLab), including posting threaded reply notes and picking the description template.
  Model-invoked by workflows (implement, deliver, review-followup, review-all,
  morning-routine, ship). Triggers on: create PR, create MR, PR template,
  list my open MRs, fetch review comments, reply to review thread, unresolved discussions,
  merge PR, is PR ready to merge, create release.
---

# Pull Request

Adapter over `gh` and `glab`. Reads config keys: `source_control.{host,cli,project,project_id,base_url,default_branch}`,
`review.{assignee,assignee_id,reviewers,reviewer_ids,labels,pr_template}`.

Pick the section matching `source_control.host`. If the CLI is unauthenticated, say so and
provide the payload (title/description) for manual paste instead of failing silently.

**No guessing.** Every value you act on comes from config checked against the repo, from
the CLI's output, or from the user:

- **Which repo:** read it from the current remote (`gh repo view --json nameWithOwner -q
  .nameWithOwner` / `glab repo view`). If it differs from `source_control.project` (or the
  config holds only an org), use the remote's value only after saying so; if there is no
  remote or several, ask.
- **Which PR/MR:** the user's number/URL, else the one for the current branch (below).
  None, or more than one open → ask. Never pick the most recent one.
- **Target branch:** what the user or calling workflow says, else
  `source_control.default_branch` once `git ls-remote --heads <remote> <branch>` shows it
  exists. Missing → ask.
- **Empty is not "none":** a list or thread fetch that hit a page cap, errored, or was
  filtered is reported as incomplete, never as "no comments" / "no PRs".
- **After every write** (create, update, reply) read the object back and report what
  actually applied: reviewers, labels, assignee, the reply's URL. Anything the CLI ignored
  or rejected is reported, not assumed.

Temp files: always `mktemp` (e.g. `BODY_FILE=$(mktemp)`), never fixed `/tmp` names.
Results >100 items: pass `per_page=100`/`--limit` and paginate if the count hits the cap.

## Description template

Pick the template the description must follow, in this order, and report which one you
used:

1. `review.pr_template` from config. The path must exist; a missing file is reported,
   never replaced silently by the next option.
2. The repo's own template, committed on the target branch (matches are case-insensitive):

   ```bash
   git ls-tree -r --name-only "$REMOTE/<target_branch>" | grep -iE '^((\.github|docs)/)?pull_request_template\.md$|^\.github/pull_request_template/[^/]+\.md$|^\.gitlab/merge_request_templates/[^/]+\.md$'
   ```

   GitLab can also hold a default in project settings:
   `glab api "projects/<pid>" | jq -r '.merge_requests_template // empty'`.
   One match → use it. Several (a template directory, or files in more than one place) →
   list them and ask; a GitLab `Default.md` is the default only when the user confirms.
3. None of the above → the generic template at
   `~/.cursor/skills/implement/templates/pr-description.md`.

Keep the chosen template's headings, order, and checklists. Fill every section; a section
that does not apply gets the template's own "N/A" convention, or "N/A" when it has none,
instead of being deleted. Leave HTML comments that are instructions to the author out of
the final body.

---

## GitHub (`gh`)

### Auth and current PR

```bash
gh auth status
gh pr view --json number,url,state,headRefName,baseRefName   # PR for the current branch
```

### Create

Draft only when the user or the calling workflow asks for one.

```bash
gh pr create --repo <project> --base <target_branch> --title "<title>" --body-file "$BODY_FILE" \
  $(for r in <reviewers>; do echo --reviewer "$r"; done) \
  $(for l in <labels>; do echo --label "$l"; done) \
  ${assignee:+--assignee "$assignee"}
gh pr view --json url,reviewRequests,labels,assignees,isDraft   # read back
```

### List my open PRs

```bash
gh pr list --repo <project> --author "@me" --state open \
  --json number,title,headRefName,url
```

### Unresolved review threads for a PR

```bash
gh api graphql --paginate -f query='query($owner:String!,$repo:String!,$pr:Int!,$endCursor:String){
  repository(owner:$owner,name:$repo){ pullRequest(number:$pr){
    reviewThreads(first:100, after:$endCursor){ pageInfo{ hasNextPage endCursor }
      nodes{ id isResolved isOutdated path line
        comments(first:100){ totalCount nodes{ id databaseId author{login} body createdAt } } } } } } }' \
  -f owner=<org> -f repo=<name> -F pr=$PR_NUMBER \
  | jq -s '[.[].data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved == false)]'
```

If any thread's `comments.totalCount` exceeds the comments returned, say the thread was
truncated. Report `isOutdated` threads too: outdated is not resolved.

A thread awaits me when its **last** comment is not by the current user
(`gh api user --jq .login`). A reviewer's follow-up after my reply counts as new.

Feedback also lives outside threads. Fetch it and report it separately. These are not threads:

```bash
gh pr view $PR_NUMBER --json reviews,comments \
  --jq '{reviews: [.reviews[] | select(.body != "") | {author: .author.login, state, body}],
         comments: [.comments[] | {author: .author.login, body, createdAt}]}'
```

### Which comment can take a reply

Two different objects. Read the URL, or the endpoint that returned the id, before posting. If you cannot tell which one it is, stop. Do not guess.

- A **review thread** comment sits on the diff. Its URL contains `#discussion_r`, and `GET repos/<project>/pulls/comments/<id>` returns it. This is the only GitHub comment you may reply to, and only with the replies call below. Pass the numeric id of the thread's first comment, not the id of a reply.
- A **conversation** comment sits on the PR timeline. Its URL contains `#issuecomment-`, and `GET repos/<project>/issues/comments/<id>` returns it. The API cannot nest a reply under it. Do not `POST` a new issue comment, a quote, or any other timeline comment as a stand-in. Stop and give the user the exact text to paste with the Reply button on that comment.

### Reply to a review thread

The REST replies endpoint needs the **numeric** `databaseId` of the thread's first comment —
not the GraphQL node `id`:

```bash
gh api "repos/<project>/pulls/$PR_NUMBER/comments/$COMMENT_DATABASE_ID/replies" -f body="REPLY_TEXT" \
  --jq '{html_url, in_reply_to: .in_reply_to_id}'   # no html_url = not posted
```

Read that URL back. It must contain `#discussion_r`, and `in_reply_to` must be the thread's first comment id. A URL with `#issuecomment-` is a timeline comment, which this step forbids. Delete it, then hand the same text back for the Reply button. Do not post another timeline comment.

```bash
gh api --method DELETE "repos/<project>/issues/comments/$COMMENT_ID"
```

### Merge readiness

```bash
gh pr view $PR_NUMBER --repo <project> \
  --json state,isDraft,reviewDecision,mergeable,mergeStateStatus,headRefOid
gh pr checks $PR_NUMBER --repo <project> --required --json name,state,bucket   # exit 8 = pending
```

Ready only when `state` is `OPEN`, `isDraft` is false, `mergeStateStatus` is `CLEAN`, and
every required check has `bucket: "pass"`. `mergeable: MERGEABLE` alone is not enough:
branch protection can still report `BLOCKED`. `UNKNOWN` means GitHub is still computing;
read again, never treat it as ready. Report anything else (`BLOCKED`, `BEHIND`, `DIRTY`,
`UNSTABLE`, `REVIEW_REQUIRED`, pending or failed checks) as it is and stop. Keep
`headRefOid` for the merge.

### Merge

The method (`merge`, `squash`, `rebase`) comes from the calling workflow. Pin the head
read during the readiness check, so a push after it makes the merge fail instead of
merging unreviewed commits:

```bash
gh pr merge $PR_NUMBER --repo <project> --<method> --match-head-commit "$HEAD_SHA"
gh pr view $PR_NUMBER --repo <project> --json state,mergedAt,mergeCommit   # read back
```

Merged only when `state` is `MERGED`; report `mergeCommit.oid`. Do not pass `--admin` or
`--auto` unless the user asks for that exact flag.

### Release

The tag must already be pushed (`source-control` skill). Notes go through a `mktemp` file:

```bash
gh release create "$TAG" --repo <project> --verify-tag --title "$TAG" --notes-file "$NOTES_FILE"
gh release view "$TAG" --repo <project> --json url,tagName,isDraft,targetCommitish   # read back
```

---

## GitLab (`glab`)

`<pid>` below = `source_control.project_id` if set, else URL-encoded `source_control.project`.

### Create

Create minimal, then set details via API (numeric IDs from `review.assignee_id` / `review.reviewer_ids`):

```bash
glab mr create --repo <project> --source-branch "$(git branch --show-current)" \
  --target-branch <target_branch> --title "<title>" --description "placeholder" --yes

glab api --method PUT "projects/<pid>/merge_requests/$MR_IID" \
  -f "assignee_id=<assignee_id>" \
  $(for id in <reviewer_ids>; do echo -f "reviewer_ids[]=$id"; done) \
  -f "labels=<labels_csv>" \
  -f "description=$(cat "$BODY_FILE")"

glab api "projects/<pid>/merge_requests/$MR_IID" \
  | jq '{web_url, assignees: [.assignees[].username], reviewers: [.reviewers[].username], labels, draft}'   # read back
```

### List my open MRs

```bash
GL_USER=$(glab api user | jq -r .username)
glab api "/projects/<pid>/merge_requests?author_username=$GL_USER&state=opened&per_page=100" \
  | jq '[.[] | { iid, title, branch: .source_branch, web_url }]'
```

### Unresolved review threads for an MR

```bash
# --paginate is mandatory: the endpoint truncates at 20 per page, and a target note past
# the cutoff silently reads as "not found". Pagination emits one top-level JSON array PER
# PAGE (concatenated documents, not one array) — merge with `jq -s 'add'` before filtering.
DISC_FILE=$(mktemp)
glab api --paginate "/projects/<pid>/merge_requests/$MR_IID/discussions?per_page=100" \
  | jq -s 'add' > "$DISC_FILE"

# Unresolved review threads. Filters:
#   individual_note == false  — standalone comments are not review threads
#   .notes[0].system == false — excludes system/label/activity threads
#   resolved can be null on non-resolvable threads — treat null as unresolved
jq '[.[] | select(.individual_note == false) | select(.notes[0].system == false)
  | select((.notes[0].resolved // false) | not) | {
  discussion_id: .id, note_id: .notes[0].id, author: .notes[0].author.username,
  body: .notes[0].body, file_path: (.notes[0].position.new_path // "N/A"),
  line: (.notes[0].position.new_line // "N/A"), created_at: .notes[0].created_at
}]' "$DISC_FILE"

# Awaiting me = the last note is not mine (a reviewer's follow-up after my reply counts)
jq '[.[] | select(.individual_note == false) | select(.notes[0].system == false)
  | select((.notes[0].resolved // false) | not)
  | select(.notes[-1].author.username != "'$GL_USER'")] | length' "$DISC_FILE"

# Standalone (non-thread) comments are feedback too: report them separately
jq '[.[] | select(.individual_note == true) | select(.notes[0].system == false)
  | {author: .notes[0].author.username, body: .notes[0].body, created_at: .notes[0].created_at}]' "$DISC_FILE"
```

To restrict to diff-anchored threads only, additionally filter
`select(.notes[0].type == "DiffNote")`.

MR for the current branch: `glab mr view` (parse `number:`). No MR, or the output is
ambiguous → ask the user.

### Reply to a thread

Always post threaded discussion notes, never top-level comments. A standalone note
(`individual_note == true`) has no discussion to reply in. Do not create a new top-level
note as a stand-in. Hand that text to the user.

Post via `glab api` with a JSON payload file — never extract the token into a shell
variable (it leaks into command output and agent context):

```bash
PAYLOAD=$(mktemp)
jq -n --arg body "REPLY_TEXT" '{body: $body}' > "$PAYLOAD"
glab api --method POST --header 'Content-Type: application/json' --input "$PAYLOAD" \
  "projects/<pid>/merge_requests/$MR_IID/discussions/$DISCUSSION_ID/notes" \
  | jq '{id, author: .author.username}'   # no id = not posted
```

If the endpoint returns 400 "doesn't support new-style diff notes", the MR diff state is
stale (usually merge conflicts with the target branch). **Stop and tell the user** — a
rebase + force-push may fix it, but that rewrites the branch and must be their call. Do
NOT rebase or force-push automatically, and do NOT fall back to top-level comments.

When posting several replies, add random 3-12s delays between them:

```bash
sleep $((RANDOM % 10 + 3))
```

### Merge readiness, merge, release

Not yet run against a real GitLab project. Before the first use in a session, read
`glab api --help` and the GitLab API docs for these endpoints, and follow them over this
page.

```bash
# Readiness: ready only when state == "opened", draft == false,
# detailed_merge_status == "mergeable". Anything else → report as it is and stop.
glab api "projects/<pid>/merge_requests/$MR_IID" \
  | jq '{state, draft, detailed_merge_status, sha}'

# Merge, pinned to the sha read above. squash=true only for method "squash".
glab api --method PUT "projects/<pid>/merge_requests/$MR_IID/merge" -f "sha=$HEAD_SHA"
glab api "projects/<pid>/merge_requests/$MR_IID" | jq '{state, merge_commit_sha}'   # read back: "merged"

# Release for an already pushed tag
PAYLOAD=$(mktemp)
jq -n --arg tag "$TAG" --rawfile notes "$NOTES_FILE" '{tag_name: $tag, name: $tag, description: $notes}' > "$PAYLOAD"
glab api --method POST --header 'Content-Type: application/json' --input "$PAYLOAD" \
  "projects/<pid>/releases" | jq '{tag_name, _links}'   # no tag_name = not created
```
