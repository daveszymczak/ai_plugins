---
name: tracker
description: >-
  Issue tracker primitive: read tickets, search assigned work, comment, and transition
  status on Jira (Atlassian MCP or acli) or GitHub issues, per project config. Model-invoked
  by workflows (plan-ticket, implement, morning-routine). Triggers on: fetch ticket, read
  Jira issue, my sprint tickets, transition ticket, comment on ticket, get issue details.
---

# Tracker

Adapter over Jira and GitHub issues. Reads config keys: `tracker.{type,site,project_key,tool,review_transition,ticket_pattern}`,
`source_control.project`.

If `tracker.type` is `"none"`, report that the step doesn't apply and let the calling
workflow continue without ticket context (branch names fall back to `{type}/{kebab-summary}`).

Resolving a ticket ID: user input first, else current branch —
`git branch --show-current | grep -oE "<tracker.ticket_pattern>"` — else ask.

---

## Jira, `tracker.tool: "mcp"` (Atlassian MCP)

Use `tracker.site` as the `cloudId` in every call.

- **Read a ticket**: `Atlassian-getJiraIssue` — summary, description, acceptance criteria,
  issue type, parent/epic. Fetch linked tickets too when they add context.
- **Search my sprint**: `Atlassian-searchJiraIssuesUsingJql` with
  `assignee = currentUser() AND sprint in openSprints() ORDER BY priority DESC, status ASC`
  (fields: summary, status, priority, issuetype).
- **My tickets in review**: same tool,
  `assignee = currentUser() AND status = 'Review' ORDER BY updated DESC`.
- **Comment**: `Atlassian-addCommentToJiraIssue` (contentFormat: markdown).
- **Transition to review**: `Atlassian-transitionJiraIssue` with
  `transition: { id: "<tracker.review_transition>" }`. If the transition fails (already in
  review), log it and continue — never block the calling workflow on this.

## Jira, `tracker.tool: "acli"`

Same operations via the Atlassian CLI when the MCP is unavailable:

```bash
acli jira workitem view TICKET-ID --fields summary,description,status
acli jira workitem search --jql "assignee = currentUser() AND sprint in openSprints()"
acli jira workitem comment TICKET-ID --body "..."
acli jira workitem transition TICKET-ID --status "<tracker.review_transition>"
```

(Flags vary by acli version — check `acli jira workitem --help` on first use.)

## GitHub issues (`tracker.type: "github"`)

Ticket IDs look like `#123`; `tracker.ticket_pattern` should match them.

```bash
gh issue view $NUM --repo <project> --json title,body,labels,assignees,milestone
gh issue list --repo <project> --assignee "@me" --state open --json number,title,labels
gh issue comment $NUM --repo <project> --body "..."
```

GitHub has no review transition — linking the PR (`Closes #123` in the description) is the
status signal; skip transition steps.
