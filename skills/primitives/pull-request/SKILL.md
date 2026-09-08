---
name: pull-request
description: >-
  PR/MR primitive: create, update, list, and read review threads on pull/merge requests
  via the CLI the project config selects (gh for GitHub, glab for GitLab), including
  posting threaded reply notes. Model-invoked by workflows (implement, review-followup,
  review-all, morning-routine, ship). Triggers on: create PR, create MR, list my open MRs,
  fetch review comments, reply to review thread, unresolved discussions.
---

# Pull Request

Adapter over `gh` and `glab`. Reads config keys: `source_control.{host,cli,project,project_id,base_url,default_branch}`,
`review.{assignee,assignee_id,reviewers,reviewer_ids,labels}`.

Pick the section matching `source_control.host`. If the CLI is unauthenticated, say so and
provide the payload (title/description) for manual paste instead of failing silently.

Temp files: always `mktemp` (e.g. `BODY_FILE=$(mktemp)`), never fixed `/tmp` names.
Results >100 items: pass `per_page=100`/`--limit` and paginate if the count hits the cap.

---

## GitHub (`gh`)

### Create

```bash
gh pr create --repo <project> --base <target_branch> --title "<title>" --body-file "$BODY_FILE" \
  $(for r in <reviewers>; do echo --reviewer "$r"; done) \
  $(for l in <labels>; do echo --label "$l"; done) \
  ${assignee:+--assignee "$assignee"}
```

### List my open PRs

```bash
gh pr list --repo <project> --author "@me" --state open \
  --json number,title,headRefName,url
```

### Unresolved review threads for a PR

```bash
gh api graphql -f query='query($owner:String!,$repo:String!,$pr:Int!){
  repository(owner:$owner,name:$repo){ pullRequest(number:$pr){
    reviewThreads(first:100){ nodes{ id isResolved path line
      comments(first:50){ nodes{ id databaseId author{login} body createdAt } } } } } } }' \
  -f owner=<org> -f repo=<name> -F pr=$PR_NUMBER \
  | jq '[.data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved == false)]'
```

A thread is "new" (unanswered) when none of its comments are authored by the current user
(`gh api user --jq .login`).

### Reply to a thread

The REST replies endpoint needs the **numeric** `databaseId` of the thread's first comment —
not the GraphQL node `id`:

```bash
gh api "repos/<project>/pulls/$PR_NUMBER/comments/$COMMENT_DATABASE_ID/replies" -f body="REPLY_TEXT"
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

# "New" = no reply from me yet
jq '[.[] | select(.individual_note == false) | select(.notes[0].system == false)
  | select((.notes[0].resolved // false) | not)
  | select([.notes[] | .author.username] | any(. == "'$GL_USER'") | not)] | length' "$DISC_FILE"
```

To restrict to diff-anchored threads only, additionally filter
`select(.notes[0].type == "DiffNote")`.

MR for the current branch: `glab mr view` (parse `number:`), or ask the user.

### Reply to a thread

Always post threaded discussion notes, never top-level comments. Post via `glab api` with a
JSON payload file — never extract the token into a shell variable (it leaks into command
output and agent context):

```bash
PAYLOAD=$(mktemp)
jq -n --arg body "REPLY_TEXT" '{body: $body}' > "$PAYLOAD"
glab api --method POST --header 'Content-Type: application/json' --input "$PAYLOAD" \
  "projects/<pid>/merge_requests/$MR_IID/discussions/$DISCUSSION_ID/notes"
```

If the endpoint returns 400 "doesn't support new-style diff notes", the MR diff state is
stale (usually merge conflicts with the target branch). **Stop and tell the user** — a
rebase + force-push may fix it, but that rewrites the branch and must be their call. Do
NOT rebase or force-push automatically, and do NOT fall back to top-level comments.

When posting several replies, add random 3-12s delays between them:

```bash
sleep $((RANDOM % 10 + 3))
```
