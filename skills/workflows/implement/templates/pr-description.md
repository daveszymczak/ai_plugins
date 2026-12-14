# Generic PR Description Template

Used when the project config has no `review.pr_template` and the repo has no PR/MR
template of its own (see the `pull-request` skill). Replace all `{{VARIABLES}}`.

## Template

```markdown
### Description

{{TICKET_LINK}}

{{ONE_SENTENCE_DESCRIPTION}}

### Rollout

{{FEATURE_FLAG_INFO}}

{{MIGRATION_INFO}}

### Testing

{{TESTING_STEPS}}

{{CLOSES_LINE}}
```

## Variables

### {{TICKET_LINK}}
Markdown link to the ticket/issue. Omit the line when the project has no tracker.

### {{ONE_SENTENCE_DESCRIPTION}}
Synthesized from the ticket/task + commit messages.
- Format: "This PR [verb] X to [achieve] Y"
- 1-2 sentences max, business value only
- NO file lists, NO code details
- Verbs: adds, fixes, updates, implements, refactors, removes

### {{FEATURE_FLAG_INFO}}
Flag name + how to toggle, and the rollback story. Scan the diff for the project's flag
mechanisms. None: omit the Rollout section entirely if migrations are also N/A.

### {{MIGRATION_INFO}}
Migration command / coordination notes if the diff touches migrations. None: omit.

### {{TESTING_STEPS}}
Runnable console script (backend) or numbered manual steps (frontend). See the `implement`
skill "Testing Steps Format" section.

### {{CLOSES_LINE}}
`Closes {{TICKET_ID}}` / `Closes #123` when the tracker auto-links; omit otherwise.
