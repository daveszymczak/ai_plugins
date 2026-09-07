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

---

## GitHub (`gh`)

### Create

```bash
gh pr create --repo <project> --base <target_branch> --title "<title>" --body-file /tmp/pr_body.md \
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
      comments(first:50){ nodes{ id author{login} body createdAt } } } } } } }' \
  -f owner=<org> -f repo=<name> -F pr=$PR_NUMBER \
  | jq '[.data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved == false)]'
```

A thread is "new" (unanswered) when none of its comments are authored by the current user
(`gh api user --jq .login`).

### Reply to a thread

```bash
gh api "repos/<project>/pulls/$PR_NUMBER/comments/$COMMENT_ID/replies" -f body="REPLY_TEXT"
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
  -f "description=$(cat /tmp/pr_body.md)"
```

### List my open MRs

```bash
GL_USER=$(glab auth status 2>&1 | grep 'Logged in' | sed 's/.*as \([^ ]*\).*/\1/')
glab api "/projects/<pid>/merge_requests?author_username=$GL_USER&state=opened&per_page=100" \
  | jq '[.[] | { iid, title, branch: .source_branch, web_url }]'
```

### Unresolved review threads for an MR

```bash
glab api "/projects/<pid>/merge_requests/$MR_IID/discussions" > /tmp/mr_disc.json

# Unresolved threads (individual_note == true are standalone comments, not review threads)
jq '[.[] | select(.individual_note == false) | select(.notes[0].resolved == false) | {
  discussion_id: .id, note_id: .notes[0].id, author: .notes[0].author.username,
  body: .notes[0].body, file_path: (.notes[0].position.new_path // "N/A"),
  line: (.notes[0].position.new_line // "N/A"), created_at: .notes[0].created_at
}]' /tmp/mr_disc.json

# "New" = no reply from me yet
jq '[.[] | select(.individual_note == false) | select(.notes[0].resolved == false)
  | select([.notes[] | .author.username] | any(. == "'$GL_USER'") | not)] | length' /tmp/mr_disc.json
```

MR for the current branch: `glab mr view` (parse `number:`), or ask the user.

### Reply to a thread

Always post threaded discussion notes, never top-level comments. Use `curl` with
`--data-urlencode` — the `glab api -f body=` wrapper sometimes fails with "doesn't support
new-style diff notes" on diff discussions:

```bash
TOKEN=$(glab auth status -t 2>&1 | grep 'Token' | awk '{print $NF}')
curl -s --header "PRIVATE-TOKEN: $TOKEN" \
  "<base_url>/api/v4/projects/<pid>/merge_requests/$MR_IID/discussions/$DISCUSSION_ID/notes" \
  -X POST --data-urlencode "body=REPLY_TEXT"
```

If the endpoint returns 400 "doesn't support new-style diff notes", the MR diff state is
stale (usually merge conflicts): rebase (`git pull --rebase origin <default_branch> &&
git push --force-with-lease`), then retry. Do NOT fall back to top-level comments.

When posting several replies, add random 3-12s delays between them:

```bash
sleep $((RANDOM % 10 + 3))
```
