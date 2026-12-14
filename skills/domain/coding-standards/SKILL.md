---
name: coding-standards
description: >-
  Universal coding and design standards applied when the project's own rules don't cover
  a decision: naming, function/module design, OOP boundaries, error handling, dependencies.
  Model-invoked by implement, or directly. Triggers on: coding standards, design patterns,
  OOP standards, how should I structure this, clean code check.
---

# Coding Standards

Precedence: **project rules first** (`knowledge.rules_dir` — AGENTS.md, .cursor/rules,
lint configs), then neighboring code's established patterns, then this skill for whatever
remains undecided. Never "improve" a codebase's conventions mid-task.

## Naming

- Names come from the domain language (`knowledge.context_doc` when the project has one),
  used consistently: same concept = same word everywhere
- Functions are verbs, values are nouns, booleans read as predicates (`archived?`, `isStale`)
- No abbreviations the domain doesn't use; no `data`, `info`, `manager`, `helper` names

## Functions & modules

- Deep modules: a lot of behavior behind a small interface. Prefer one clear entry point
  over five knobs.
- A function does one thing at one level of abstraction; extract when you need a comment
  to separate phases
- No premature abstraction: duplicate once is fine, extract on the third occurrence with
  a real name
- Dependencies point inward: domain logic doesn't import delivery/framework details

## OOP boundaries

- Tell, don't ask: put behavior where the data lives instead of pulling state out
- Cross module/domain boundaries only through their public API; never reach into another
  module's internals or persist state you don't own
- Composition over inheritance; inheritance only for true is-a with stable contracts
- Value objects for concepts that travel together (money+currency, range endpoints)

## Do not guess or assume

- No assumptions. A fallback, guard, default, or invented caller is a new requirement. It needs a
  ticket line, a written decision, or a schema/call site you just read.
- If you do not know which identifier to send to a vendor, stop. Do not pick one
  and fall back to another.
- Do not add "just in case" branches for cases you have not proven exist.
- Do not work around your own dependencies. If a shared library lacks a field, change the
  library or stop using the field. No `respond_to?`, `typeof x.foo`, or version sniffing
  against code your team owns: that branch never runs, or runs only by accident.

## Adding a path next to existing code

- A new engine, vendor, or strategy next to an old one gets its own method or class.
  Choose it once at the top (`if new_path then new_results else old_results`), then let
  each path read straight through.
- Leave the old path as it was. If you have to change it, the diff against the base
  branch should show why.
- If a function gains a second `if new_path` or `x ? new : old` on the same condition,
  split it.

## Errors

- Fail fast at boundaries; validate input where it enters the system, then trust it
- Raise/return the contract callers expect (result objects where the project uses them;
  exceptions for the exceptional)
- Never swallow errors; never log-and-continue when the operation actually failed

## Dependencies & state

- No new third-party dependency without checking what the project already has for the job
- Isolate side effects (IO, time, randomness) at the edges — pure core, imperative shell
- Global/mutable shared state is a last resort and needs a comment justifying it

## Comments

- Comments explain WHY (constraints, gotchas, links to decisions), never narrate WHAT
- Delete commented-out code; version control remembers
- Keep existing comments unless they became wrong. Edit the words that changed; do not
  rewrite a comment someone else wrote into your own phrasing
- A comment about an edge case names the real caller or input that hits it. A comment
  about a case you only imagined goes, together with the code it explains
