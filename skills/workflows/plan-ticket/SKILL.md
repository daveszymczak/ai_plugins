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
`tracker.*`, `knowledge.*`, `chat.writing_doc`, `extensions.plan-ticket`.

If `extensions.plan-ticket` lists any skills, load them now: they hold the project's
domain rules and boundaries the plan must respect. If a listed skill path does not exist,
**stop and tell the user**; never silently skip an extension.

## Workflow

### 1. Get the ticket

Use the `tracker` skill: ID from user input, current branch, or ask; fetch summary,
description, acceptance criteria, issue type, parent/epic, and linked tickets for context.
If `tracker.type` is `none`, plan from the user's task description instead.

Context pass, before writing anything (batch the reads):

- **All comments** on the ticket, not just the latest: scope changes and decisions often
  live only in threads. Newer comments beat older description text.
- **Parent epic and siblings:** epic description and comments, every sibling's summary and
  status, comments on siblings that define architecture or ordering. Note the critical
  path: which siblings must land before or with this one.
- **Linked docs:** open every URL in the ticket, epic, and relevant siblings (decision
  pages, design docs, diagrams, linked commits). A ticket's paraphrase is not a substitute
  for the doc; if a doc is auth-blocked, ask the user for it.
- **Vendor docs:** fetch the public docs for the API objects, events, and test guides the
  ticket depends on. Summarize only what changes this ticket's implementation.
- **Prior plans:** if `knowledge.plans_dir` is set, read earlier plans for the same epic
  or feature.

A source you could not read goes under **Sources not reviewed** in the plan. Never skip
one silently.

### 2. Analyze the codebase

If a knowledge base exists (`knowledge.base_dir`), read its `INDEX.md` plus `codebase.md`
and `domain.md` first — module map, boundaries, and hotspots shortcut the search below.

Search for the relevant code (models, services, controllers, views, tests). Read key files
to understand:

- Current implementation and the patterns in use
- Module/domain boundaries — which package owns this (consult `knowledge.boundaries_doc`
  and `knowledge.context_doc` when set)
- Existing tests, to understand expected behavior
- Cross-boundary APIs if the change spans modules; for message-driven work, every
  producer and consumer of the message type
- Disabled, stubbed, or TODO paths: they often define rollout gates
- Legacy flows the ticket asks to match ("same as the old flow"): read at least one
  representative path before assuming parity
- Multi-repo: grep shared symbols in each repo; behavior that exists only in a linked
  commit and not on the default branch is a blocking prerequisite, not an assumption

### 3. Produce the plan

```markdown
# Plan: TICKET-ID

## Summary
[2-3 sentences: what needs to change and why]

## Expected outcome
- [Observable behavior when done, checkable by a reviewer: "POST /x with an empty body
  returns 422", not "validation is improved"]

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

Manual scenarios (only what automated tests cannot prove):
1. [Precondition] → [action] → [expected result]

## Migration
[If needed: table, columns, type, index. Otherwise "None."]

## Risks & Edge Cases
- [...]

## Order
Each step is one commit that leaves the build green, with its tests in the same step.
1. [First change, usually data/schema] | Done when: [test or command that proves it]
2. [Second, core logic] | Done when: [...]
3. [Third, interface/UI] | Done when: [...]

## Open questions
- [...]

## Sources reviewed / not reviewed
- Read: [ticket + N comments, epic + M siblings, docs]
- Not reviewed: [source, why, what it might change]
```

If `knowledge.plans_dir` is set, save the plan there as `<ticket-id>-<kebab-slug>.plan.md`
(confirm the filename first).

To build the plan step by step with reviews at every step, hand off to the `deliver`
workflow (suggest it; do not start it).

### 4. Post to the ticket (optional)

Show the plan, then ask if the user wants it posted as a ticket comment. If yes, use the
`tracker` skill, prefixed with `## Technical plan`; the tracker skill sets the format
the tool needs (markdown for the MCP, ADF for acli). Shape
the comment with the `plain-writing` skill ("Ticket or page comment") and run the "Before
sending" check from `~/.cursor/skills/personas/ghostwriter.md`: no assumptions, every fact
verified, names and links match the source. Do not post a comment that fails it.

If the run also produces or rewrites a ticket description, shape it with the
`plain-writing` skill (ticket shape: intro, scope, acceptance criteria, notes). If
`chat.writing_doc` is set, read it first and use its examples.

## Guidelines

- **Do not guess or assume.** Every identifier, fallback, guard, and default in the plan needs a citation: ticket AC, written decision, or a caller/schema you just read. If a required vendor field has no specified source, put it under Risks as an open question — do not pick a key and a fallback in the pseudocode.
- **Technical, not verbose** — assume a senior engineer reads it
- **Pseudocode over prose** — signatures and logic flow, not full implementations
- **Follow existing patterns** — read neighboring files to match conventions
- **Flag boundary crossings** — call out changes that span modules/domains
- **Flag blockers** — migrations needing their own PR, new dependencies needing approval
- **One screen** — the plan should fit on one screen, not be a novel
