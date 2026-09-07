# CONTEXT.md template

Copy this into a project root as `CONTEXT.md` and fill it in. It is the project's shared
language: agents read it to decode jargon, name things consistently, and stay concise.
Point the project config's `knowledge.context_doc` at it.

---

# Project Context

## What this is

[2-3 sentences: what the system does, for whom.]

## Glossary

Terms used in code, tickets, and conversation. Prefer these exact words everywhere.

| Term | Meaning |
|------|---------|
| [term] | [precise definition, incl. what it is NOT] |

## Boundaries

[Which modules/domains exist, what owns what, how they may talk to each other.
Link to a boundaries doc or diagram if one exists.]

## Decisions

Hard-to-rediscover decisions and their reasons (or link to ADRs).

- [decision]: [why]

## Gotchas

Things that surprise newcomers (human or agent).

- [gotcha]
