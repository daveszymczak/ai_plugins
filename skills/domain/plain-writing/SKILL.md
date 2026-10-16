---
name: plain-writing
description: >-
  Write tickets, decision pages, PR descriptions, and chat messages that a teammate outside
  the immediate context can act on: plain words, tight shape, no essay. Model-invoked by
  plan-ticket, implement, review-followup, and any skill that drafts prose for humans, or
  directly. Triggers on: plain language, rewrite for the team, make this understandable,
  ticket description, decision page, explain this ticket, too dense, too compressed.
---

# Plain Writing

Write so the reader with the least context can act without asking a question, in the fewest
words that still carry every fact. Plain words and tight shape are not in tension: the
shape is what keeps plain language from becoming an essay.

Relationship to `unslop`: `unslop` removes filler from text that already exists. This skill
is for producing the text in the first place, and for the opposite failure: prose so
compressed that only its author can read it. Run both when in doubt.

## Before writing

1. Name the readers. At least two: the engineer who will do the work, and the person who
   only needs to know what it means (a teammate from another area, product, finance).
   Write for the second; the first will not mind.
2. Decide the artifact type below and use its shape. Do not invent a shape.
3. List the terms the reader may not know. Each gets one of: a plain paraphrase on first
   use, a link to where it is defined, or removal.
4. If the project config sets `chat.writing_doc`, read it and use its examples and terms
   for this project's artifacts. The examples in this skill are the generic shape, for
   projects that have no such file.

## Shapes

### Ticket description

Fits on one screen. Four parts, in this order, nothing else:

- **Intro**: two or three sentences. What is wrong or missing today, what this ticket
  changes, and the one concept the reader must know to follow the rest. Plain words.
- **Scope**: numbered, one line each, verb first. Shorthand and identifiers are allowed
  here once the intro or a link has introduced them.
- **Acceptance criteria**: bullets. Each starts with a short name for the situation,
  then says what is set up, what happens, and what someone checks to call it done.
  "Dependency down during save. In staging, force a timeout. The save still finishes, the
  fallback value is stored, and the row records that the fallback was used." Not "errors
  injected: save completes" and not "behavioral parity".
  One situation per bullet: split paths that behave differently (error vs timeout, on vs
  off). Every scope item that changes behaviour gets a criterion; a criterion that says
  "queryable" or "alerts fire" also says what the query returns or which alerts.
- **Notes** (optional): dependencies and open questions only.

Not in a ticket: background paragraphs, restated epic goals, design rationale (link the
decision page), implementation steps that repeat the acceptance criteria, a "context"
section. If the description needs scrolling, move detail to a doc and link it.

### Decision page

Order: the decision in one paragraph; why, as bullets; what it replaces or supersedes;
what is still open; then detail (diagrams, tables, edge cases). A reader who stops after
the first screen knows what was decided and why.

### PR description

What changed and why in two or three sentences; how to verify it, as steps a reviewer
can follow in a few minutes; anything the reviewer should look at first. Link the ticket
instead of restating it.

### Ticket or page comment

One outcome per comment: what changed, where to see it (PR, page version, decision).
Never the process: no local files, draft paths, plan filenames, tools, auth problems,
review rounds, or agents. "Applied locally", "publish pending", "blocked on re-auth" are
notes for the author's machine, not for the ticket. If there is no outcome yet, do not
comment.

### Chat message (Slack or similar)

Answer or ask in the first two lines. Detail below, one idea per bullet or paragraph.
Links last, labelled. If explaining several items, keep the original numbering or wording
as a bold lead-in so the reader can match your answer to their question.

### Explaining an existing dense text

Quote or number the original line, then rewrite it as one to three plain sentences:
what it means, why it matters, what happens as a result. Keep the original terms in the
lead-in so the mapping is obvious. Add sources under each item when the reader is likely
to ask "how do we know".

## Plain-language rules

- Say what happens, not what it is called. "We store the last good value and flag the row
  for a human" beats "cold cache miss = last-good + flag".
- Expand compressed decision-speak. Phrases like "not a design pillar", "shared failure
  domain", "parity" need a sentence, not a noun phrase.
- Prefer the concrete: the person, the click, the request, the row.
- One idea per sentence. Short sentences. Active voice.
- Numbers and names over adjectives: "5 requests a minute", not "tightly capped".
- Acronyms and internal terms: paraphrase or link on first use. A glossary page, if the
  project has one, is the link target.
- Do not soften facts into hedges, and do not inflate them: "we cannot verify this from
  outside" and "this is the agreed design, not shipped" are both plain.
- Keep the author's facts and terminology; do not rename things the codebase names.
- No assumptions. Every fact comes from the user, the ticket, or something just read.
  If it is not verified, leave it out and ask.

## Self-test before posting

- Can the second reader say in one sentence what this is about, after the first paragraph?
- Can the first reader tell when they are done, from the acceptance criteria alone? Could
  a tester run each criterion without asking what "works" means?
- Is every term either common knowledge for both readers, paraphrased, or linked?
- Is anything here a decision record or background that belongs on a page instead?
- Would a busy senior engineer have written this line this way? If not, cut or simplify.
- Does any line mention a local file, a tool, or how the text was produced? Cut it.
- Does any sentence rest on an assumption? Verify it or cut it. Do not post it.
- Before posting: names, ids, links, and code identifiers match the source. If one is
  wrong, fix it first.

## Example: compressed vs plain

Compressed (one line from a closing comment):

> Fallback options: last-known response cache (key + region) fed by successful upstream
> calls; old code path as a time-boxed bridge during rollout. Rejected: keeping the old
> lookup forever, shipping the vendor's offline file as a second implementation.

Plain (same facts):

> **Fallback options.** When the upstream service is down, we use the last successful
> response we stored for that key. While the old code is still deployed so we can roll
> back, we use that instead. We looked at two other options and dropped them: keeping the
> old lookup forever (the point of the work is to remove it) and the vendor's offline data
> file (we would be running a second implementation of the same job).

Same length class, no lost facts, readable by someone outside the project.
