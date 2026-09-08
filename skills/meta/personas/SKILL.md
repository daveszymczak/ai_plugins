---
name: personas
description: >-
  Persona contracts for subagents and voice: reviewer (independent fresh-context code
  review), ghostwriter (writing as the user to humans), librarian (background knowledge-base
  run + curation), builder (headless implementation autonomy). Load the persona file when a
  workflow spawns a subagent or writes to people. Triggers on: reviewer persona, ghostwriter,
  librarian, builder persona, spawn reviewer, persona contract.
---

# Personas

Contracts loaded into a subagent's context (or, for `ghostwriter`, into the current one).
Each changes something real — context isolation, autonomy limits, or voice — never
character flavor. Files live next to this SKILL.md:

| File | Contract | Loaded by |
|------|----------|-----------|
| [reviewer.md](reviewer.md) | Independent review in a fresh context: spec + standards, read-only, honest verdict | `implement` phase 3 (spawned subagent) |
| [ghostwriter.md](ghostwriter.md) | Voice for writing as the user: replies, chat, PR prose | `review-followup`, `review-all`, `chat` |
| [librarian.md](librarian.md) | Background KB gather + curation; read-only externally, writes only in the KB | `learn` background mode |
| [builder.md](builder.md) | Headless implementation: commits locally, never pushes/posts, hands off a package | `implement` headless mode |

Installed path (stable across machines): `~/.cursor/skills/personas/<name>.md`.

Each persona file carries agent frontmatter (`name`, `description` with when-to-spawn
guidance) so tools with native subagent support can discover them directly; the body is
the contract/system prompt.

When spawning a subagent with a persona: paste the persona file into the subagent prompt
(or instruct it to read the installed path first), then provide the inputs the persona's
"Inputs" section lists — nothing more. Personas reference skills; they never duplicate
skill logic. The bar for adding one is in the repo `AGENTS.md`.
