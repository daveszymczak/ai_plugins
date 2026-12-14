---
name: tracker
description: >-
  Issue tracker primitive: read tickets, search assigned work, comment, and transition
  status on Jira (Atlassian MCP or acli) or GitHub issues, per project config. Model-invoked
  by workflows (plan-ticket, implement, morning-routine). Triggers on: fetch ticket, read
  Jira issue, my sprint tickets, transition ticket, comment on ticket, get issue details.
---

# Tracker

Adapter over Jira and GitHub issues. Reads config keys:
`tracker.{type,site,project_key,tool,review_transition_id,review_status,ticket_pattern}`,
`source_control.project`.

If `tracker.type` is `"none"`, report that the step doesn't apply and let the calling
workflow continue without ticket context (branch names fall back to `{type}/{kebab-summary}`).

Resolving a ticket ID: user input first, else current branch,
`git branch --show-current | grep -oE "<tracker.ticket_pattern>"`, else ask. Exactly one
match is used; zero or several → ask. After fetching, confirm the ticket exists and its
summary fits the task; a 404 or an unrelated summary → stop, don't try neighboring keys.

**No guessing.** Report what the tracker returned, and mark what it did not:

- **Read the whole ticket:** description, all comments (paginated), links, parent. A
  ticket read without its comments is incomplete; say so.
- **Acceptance criteria:** quote them from where they are (description section, custom
  field, checklist, comment). None found → report "no acceptance criteria on the ticket";
  never derive them from the summary.
- **Empty search ≠ no work:** an empty result, an error, or a capped page is reported
  with the query that produced it. JQL that relies on a feature the project may not use
  (sprints) → say so and ask before concluding.
- **After every write** (comment, transition) read the ticket back and report the actual
  comment id or new status.

Comment content, any tracker: outcomes only (what changed, link to PR or page). Never local
paths, draft or plan filenames, tool names, auth or publish problems, or agent process. No
outcome, no comment. The text arrives finished from the calling workflow, which owns
wording and fact-checking; this skill does not rewrite it. It still checks the ticket key
and links against the source and refuses to post text with placeholders or text that
breaks the rules above.

---

## Jira, `tracker.tool: "mcp"` (Atlassian MCP)

`tracker.site` is the site hostname (e.g. `company.atlassian.net`). Resolve the `cloudId`
once per session via `getAccessibleAtlassianResources` (match on the site URL), then use
it in every call. Passing the hostname directly also works in current MCP versions — the
lookup is the reliable path.

- **Read a ticket**: `getJiraIssue` — summary, description, acceptance criteria, issue
  type, parent/epic. It embeds at most 20 comments; read them all with
  `listJiraIssueComments` (`maxResults` ≤ 100, raise `startAt` until `isLast`) and check
  the count fetched against `total`. Fetch linked tickets too when they add context.
- **Search my sprint**: `searchJiraIssuesUsingJql` with
  `assignee = currentUser() AND sprint in openSprints() ORDER BY priority DESC, status ASC`
  (fields: summary, status, priority, issuetype). Follow `nextPageToken` until `isLast`.
- **My tickets in review**: same tool,
  `assignee = currentUser() AND status = '<tracker.review_status>' ORDER BY updated DESC`.
- **Comment**: `addOrEditJiraIssueComment` with `issueIdOrKey`, `commentBody`, and
  `contentFormat: "markdown"`. Report the returned comment id.
- **Transition to review**: list the transitions first with
  `executeRead({ name: "listJiraIssueTransitions", cloudId, inputs: { issueIdOrKey } })`.
  Use `tracker.review_transition_id` only if it is in that list; with only `review_status`
  configured, use the one transition whose `to.name` matches it exactly (none or
  several → ask). Then `transitionJiraIssue` with `transition: { id: "<id>" }` and report
  the status it returns. If the transition fails, read the ticket's current status and
  report the error and the status as they are (do not assume "already in review"). Never
  block the calling workflow on this.

## Jira, `tracker.tool: "acli"`

Same operations via the Atlassian CLI when the MCP is unavailable:

```bash
acli jira workitem view TICKET-ID --fields '*navigable,comment' --json   # '*navigable' alone omits comments
# --paginate prints one JSON object per page: merge, then compare with .total
acli jira workitem comment list --key TICKET-ID --paginate --json \
  | jq -s '{total: .[0].total, fetched: ([.[].comments[]] | length), comments: [.[].comments[]]}'
acli jira workitem search --jql "assignee = currentUser() AND sprint in openSprints()" --paginate --json
acli jira workitem comment create --key TICKET-ID --body-file "$COMMENT_FILE"
acli jira workitem transition --key TICKET-ID --status "<tracker.review_status>" --yes
```

- `--body` / `--body-file` take plain text or Atlassian Document Format (ADF). Markdown
  is not rendered: for formatting (bold, lists, links) write ADF JSON to the file.
- Flags differ between acli versions. Run `acli jira workitem <command> --help` before the
  first use in a session and follow it over this page.

## GitHub issues (`tracker.type: "github"`)

Ticket IDs are issue numbers. Branch names can't contain `#`, so `tracker.ticket_pattern`
matches the bare number as embedded in branches (e.g. `[0-9]+` against `feat/123-add-x`);
display as `#123`. A bare-number pattern also matches version numbers and dates in branch
names: confirm the issue with the user before using a number taken from a branch.

```bash
gh issue view $NUM --repo <project> --json title,body,labels,assignees,milestone,comments
gh issue list --repo <project> --assignee "@me" --state open --json number,title,labels
gh issue comment $NUM --repo <project> --body "..."
```

GitHub has no review transition — linking the PR (`Closes #123` in the description) is the
status signal; skip transition steps.
