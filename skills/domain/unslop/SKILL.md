---
name: unslop
description: >-
  Remove AI slop from code, documents, comments, commit messages, PR descriptions, or chat
  drafts: filler prose, LLM tells, over-commenting, defensive bloat, premature abstraction.
  Rewrites minimally while preserving meaning and behavior. Use on any AI-generated or
  AI-flavored content. Triggers on: unslop, un-slop, deslop, remove slop, humanize this,
  make this sound human, clean up AI code, this reads like AI.
---

# Unslop

Strip AI slop from a target while preserving its meaning (prose) or behavior (code).
The output should read like a competent, slightly busy human wrote it.

## Scope

Target = whatever the user points at: a selection, file(s), the current diff
(`git diff` / branch diff), a doc, a comment thread draft, a commit message. If ambiguous,
ask which. For code, prefer unslopping **the diff**, not the whole file — don't rewrite
code the task didn't touch.

## Slop catalog — prose (docs, READMEs, PR descriptions, comments, messages)

Delete or rewrite on sight:

- **LLM tells**: em/en dashes as connectors, "delve", "leverage", "robust", "seamless",
  "comprehensive", "crucial", "utilize", "streamline", "It's important to note",
  "In today's fast-paced world", "Moreover/Furthermore" chains, "not just X, but Y",
  rule-of-three adjective triads ("clear, concise, and effective")
- **Filler openers/closers**: "Great question", "Certainly!", "In conclusion", "Overall,",
  summary paragraphs that restate the section above
- **Formatting theater**: headers on 3-line documents, bullets where a sentence works,
  bold on every other phrase, emoji unless the venue uses them, tables for two facts
- **Hedging and inflation**: "may potentially", "arguably", "very", "quite", claims of
  thoroughness ("carefully", "rigorously") instead of shown work
- **Restating**: paraphrasing the reviewer/question back, describing what the reader can
  already see ("This function takes X and returns Y" above the signature)

Rewrite rules: shorter sentences, active voice, concrete verbs, keep the author's actual
facts and terminology, one idea per sentence, delete anything that adds no information.
Replace em/en dashes with a comma, period, or two sentences; where a dash truly belongs,
use a regular hyphen-dash (`-`), never `—` or `–`.

## Slop catalog — code

Remove while keeping behavior identical:

- **Comment noise**: comments narrating WHAT (`// increment counter`), section dividers
  (`// ===== Helpers =====`), docstrings on trivial/private functions, "Helper function
  to...", TODO/NOTE left by generation, emoji in comments and log messages
- **Defensive bloat**: try/catch that logs and rethrows (or swallows), null checks on
  values that can't be null, validation of internal callers, fallbacks for impossible
  states (`?? "default"` on a required config), redundant type assertions
- **Premature structure**: single-use helpers/wrappers, interfaces with one implementation,
  options objects with one option, config for values that never vary, layers that only
  delegate
- **Naming inflation**: `handleProcessData`, `Manager`/`Helper`/`Util` classes,
  `dataObject`, `result2`; rename to what the thing IS in domain language
- **Compat shims for your own code**: `respond_to?`/feature checks against a library the
  team owns, "accept either shape" parsing of an internal contract
- **Braided paths**: a new mode threaded through an old loop as `x ? new : old` on every
  line; split into two methods chosen once
- **Imagined-case comments**: comments that justify code with a scenario nobody showed
  exists ("in case an ID-less request arrives"); cut the comment and the branch together
- **Leftovers**: debug prints, commented-out code, unused imports/variables, dead branches
- **Test slop**: asserts that can't fail (`expect(x).toBeDefined()` after constructing x),
  mocking the class under test, test names like "should work correctly"

After code changes, run the `verify` skill scoped to touched files when the project has
checks configured — unslopping must never change behavior. Public API renames need the
user's OK; flag instead of renaming when the symbol is exported.

## Method

1. Read the whole target first; list the slop findings grouped by type (one line each).
2. Rewrite in place, minimally — this is subtraction, not a rewrite. When deleting >30%
   of a document or touching a public code surface, show the findings and get a nod first.
3. Re-read the result for meaning drift: every fact/behavior of the original must survive
   (unless it was itself filler).
4. Report: what was cut and why, in 2-4 lines. Don't celebrate.

## Calibration

Not everything terse is good and not every list is slop — keep structure that carries real
information (tables of real options, numbered steps someone follows). The test: would a
senior engineer writing quickly have produced this line? If yes, keep it.

The opposite failure — text so compressed only its author can read it — is not slop and
this skill will not fix it. Use `plain-writing` for that.
