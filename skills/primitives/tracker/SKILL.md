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

Resolving a ticket ID: user input first, else current branch —
`git branch --show-current | grep -oE "<tracker.ticket_pattern>"` — else ask.

---

## Jira, `tracker.tool: "mcp"` (Atlassian MCP)

`tracker.site` is the site hostname (e.g. `company.atlassian.net`). Resolve the `cloudId`
once per session via `getAccessibleAtlassianResources` (match on the site URL), then use
it in every call. Passing the hostname directly also works in current MCP versions — the
lookup is the reliable path.

- **Read a ticket**: `Atlassian-getJiraIssue` — summary, description, acceptance criteria,
  issue type, parent/epic. Fetch linked tickets too when they add context.
- **Search my sprint**: `Atlassian-searchJiraIssuesUsingJql` with
  `assignee = currentUser() AND sprint in openSprints() ORDER BY priority DESC, status ASC`
  (fields: summary, status, priority, issuetype).
- **My tickets in review**: same tool,
  `assignee = currentUser() AND status = '<tracker.review_status>' ORDER BY updated DESC`.
- **Comment**: `Atlassian-addCommentToJiraIssue` (contentFormat: markdown).
- **Transition to review**: `Atlassian-transitionJiraIssue` with
  `transition: { id: "<tracker.review_transition_id>" }` (numeric transition ID; if only
  `review_status` is configured, list the issue's transitions first and pick the one whose
  target status matches). If the transition fails (already in review), log it and continue
  — never block the calling workflow on this.

## Jira, `tracker.tool: "acli"`

Same operations via the Atlassian CLI when the MCP is unavailable:

```bash
acli jira workitem view TICKET-ID --fields summary,description,status
acli jira workitem search --jql "assignee = currentUser() AND sprint in openSprints()"
acli jira workitem comment TICKET-ID --body "..."
acli jira workitem transition TICKET-ID --status "<tracker.review_status>"
```

(Flags vary by acli version — check `acli jira workitem --help` on first use.)

## GitHub issues (`tracker.type: "github"`)

Ticket IDs are issue numbers. Branch names can't contain `#`, so `tracker.ticket_pattern`
matches the bare number as embedded in branches (e.g. `[0-9]+` against `feat/123-add-x`);
display as `#123`.

```bash
gh issue view $NUM --repo <project> --json title,body,labels,assignees,milestone
gh issue list --repo <project> --assignee "@me" --state open --json number,title,labels
gh issue comment $NUM --repo <project> --body "..."
```

GitHub has no review transition — linking the PR (`Closes #123` in the description) is the
status signal; skip transition steps.
