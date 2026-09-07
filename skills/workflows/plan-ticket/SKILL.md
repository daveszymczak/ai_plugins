---
name: plan-ticket
description: >-
  Agent: Implementation Planning. Analyze a ticket (Jira or GitHub issue) and produce a
  technical implementation plan with file changes, pseudocode, testing strategy, and
  implementation order; optionally post it back to the ticket. Use when analyzing a ticket,
  planning implementation, breaking down work, or scoping a task. Triggers on: plan ticket,
  analyze ticket, plan implementation, planning agent, break down, scope, technical plan,
  what needs to change for.
---

# Plan Ticket

Analyze a ticket and produce a concise technical implementation plan.

## Config

Resolve the project config first (`.ai/config.json`, else
`~/.cursor/state/ai-plugins/<project-dir-name>.json`; else run `setup`). Keys used:
`tracker.*`, `knowledge.*`.

## Workflow

### 1. Get the ticket

Use the `tracker` skill: ID from user input, current branch, or ask; fetch summary,
description, acceptance criteria, issue type, parent/epic, and linked tickets for context.
If `tracker.type` is `none`, plan from the user's task description instead.

### 2. Analyze the codebase

If a knowledge base exists (`knowledge.base_dir`), read its `INDEX.md` plus `codebase.md`
and `domain.md` first — module map, boundaries, and hotspots shortcut the search below.

Search for the relevant code (models, services, controllers, views, tests). Read key files
to understand:

- Current implementation and the patterns in use
- Module/domain boundaries — which package owns this (consult `knowledge.boundaries_doc`
  and `knowledge.context_doc` when set)
- Existing tests, to understand expected behavior
- Cross-boundary APIs if the change spans modules

### 3. Produce the plan

```markdown
# Plan: TICKET-ID

## Summary
[2-3 sentences: what needs to change and why]

## Changes

### 1. `path/to/file`
**Why**: [what this accomplishes]

[pseudocode — key logic only, method signatures and flow]

### 2. `path/to/other_file`
...

## Tests

| Test file | Covers |
|-----------|--------|
| `...` | success, failure, edge cases |

Key scenarios: happy path, error case, edge case.

## Migration
[If needed: table, columns, type, index. Otherwise "None."]

## Risks & Edge Cases
- [...]

## Order
1. [First change — usually data/schema]
2. [Second — core logic]
3. [Third — interface/UI]
4. [Tests throughout]
```

### 4. Post to the ticket (optional)

Show the plan, then ask if the user wants it posted as a ticket comment. If yes, use the
`tracker` skill (markdown format), prefixed with `## Technical Plan (generated)`.

## Guidelines

- **Technical, not verbose** — assume a senior engineer reads it
- **Pseudocode over prose** — signatures and logic flow, not full implementations
- **Follow existing patterns** — read neighboring files to match conventions
- **Flag boundary crossings** — call out changes that span modules/domains
- **Flag blockers** — migrations needing their own PR, new dependencies needing approval
- **One screen** — the plan should fit on one screen, not be a novel
