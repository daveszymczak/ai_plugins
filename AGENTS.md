# Authoring Conventions

This repo is a personal, universal set of AI skills. Skills here must work in **any project** —
never hard-code a company, repo, tracker site, chat channel, or user name into a skill.
All project-specific values come from the per-project config
(see `skills/meta/setup/references/config.schema.md`).

**Portability rule:** skills must never reference this repo's clone path. Shared assets
(personas, templates, references) live *inside* a skill directory and are referenced either
relatively or via the installed path `~/.cursor/skills/<name>/...`, which is stable on any
machine after `install.sh`. Claude Code installs (`install.sh --target all`) keep that path
too, so the same reference works in both tools.

## Layer model

| Layer | Directory | What lives there |
|-------|-----------|------------------|
| L5/L4 Workflows + composed skills | `skills/workflows/` | User-invoked orchestrators (ticket → plan → build → ship → talk) |
| L5→L1 Learners | `skills/learn/` | Knowledge-gathering workflows that build each project's L1 knowledge base |
| L3 Domain skills | `skills/domain/` | Universal engineering discipline (review, testing, standards) |
| L2 Primitive skills | `skills/primitives/` | Model-invoked tool adapters (git, PR, tracker, chat, verify) |
| L1 Knowledge | `skills/meta/setup/references/`, `skills/learn/learn/templates/` | Config contract and doc templates. Per-project knowledge bases live in each project (`knowledge.base_dir`), built by the learners; real configs stay machine-local (`~/.cursor/state/ai-plugins/`) |
| L0 Runtime | documented in `README.md` | CLIs/MCPs each primitive needs (`gh`, `glab`, `acli`, `slack-cli`) |

`skills/meta/` holds skills about this system itself (`setup`, `writing-skills`).

`commands/` holds thin slash-command launchers (`commands/<name>.md` → `/<name>` in Cursor):
one per user-invoked skill, frontmatter `description` (quote it — YAML), body = "load skill X,
trailing text is the input". No logic in commands; logic lives in skills. Adding a
user-invoked skill → add its command.

`skills/meta/personas/` holds persona definitions (`reviewer`, `ghostwriter`, `librarian`,
`builder`) — markdown contracts loaded into a subagent's context (or, for `ghostwriter`,
into the current one), installed at `~/.cursor/skills/personas/<name>.md`. **A persona earns
its existence only when it changes context isolation, tool limits, voice, or autonomy** —
never as a character wrapper around an existing skill. Personas named as roles a human team
would recognize. Each defines: inputs it receives, its contract (what it may/may not do),
and its output format. Skills reference personas by installed path; personas may reference
skills but never duplicate their logic.

## Invocation rules

- **Workflows** are user-invoked. They orchestrate: they may invoke domain skills and
  primitives (by name: "use the `pull-request` skill"), but never another workflow —
  they may only *hand off* to one as a suggested next action. Declared orchestrator
  exceptions: `learn` invokes the `learn-from-*` learners; `review-all` runs the
  `review-followup` flow per PR/MR; `deliver` runs the `plan-ticket` flow when no plan
  exists.
- **Learners** (`skills/learn/`) follow workflow rules. All learners are read-only toward
  external systems and write only into the project's knowledge base
  (format: `skills/learn/learn/templates/knowledge-base.md`).
- **Domain skills and primitives** are model-invoked. The agent reaches for them when the
  task fits, or a workflow references them.
- **Primitives never invoke other skills.** They read config, run their tool, return results.
- **Primitives never guess.** Each one opens with a "No guessing" block. Config values are
  checked against the live source before use (remote, branch, channel, ticket). A
  missing, ambiguous, or contradictory value stops the step and is reported; there are
  no fallback defaults. An empty, capped, or failed read is reported as incomplete, never
  as "nothing there". Every write is read back and the actual result reported. Tool
  commands written into a primitive are run once against a real target before they ship.

## SKILL.md format

Every skill is `skills/<category>/<name>/SKILL.md`. Frontmatter:

```yaml
---
name: <kebab-case, matches directory name>
description: >-
  <One-sentence purpose. When to use it. Triggers on: <comma-separated trigger phrases>.>
---
```

Body conventions:

- Start with a one-line summary of the flow.
- Workflows that touch config start with a **Config** section: which keys they read and the
  instruction to resolve config first (see below).
- Keep confirmation gates explicit and mandatory (`**DO NOT proceed without confirmation.**`).
- **Universal gate rule:** any push, PR/MR creation, merge, tag, chat post, or tracker
  mutation requires an explicit user confirmation immediately before it. Every skill that
  performs one inherits this rule; only a declared headless contract
  (`~/.cursor/skills/personas/builder.md`) may replace gates — and it forbids those actions
  entirely.
- Supporting files (templates, references) live next to the SKILL.md and are linked relatively.
- Be technical and concise. No filler.

## The universality rule

A skill is universal when the same SKILL.md text works in a large company monolith, a
personal side project, and a brand-new repo. Test every edit against that bar:

- Tool choice (`glab` vs `gh`, Jira vs GitHub issues, Slack vs nothing) → config, handled by primitives.
- Names, IDs, channels, URLs, labels, commands → config.
- Company process steps (e.g. CAB prereview) → `extensions` config key pointing at external
  skills; never inline in a universal workflow.

## Config resolution (referenced by all workflows)

1. `.ai/config.json` in the project root (committed or gitignored, project's choice).
2. `~/.cursor/state/ai-plugins/<project-dir-name>.json` (machine-local).
3. Neither exists → run the `setup` skill (`skills/meta/setup/SKILL.md`) to create one.

Missing individual keys never fail a run: resolve automatically where possible, confirm,
persist back (lazy bootstrap — protocol and resolution hints in the schema). Only ask for
keys the current run needs. Headless: missing required key = stop, never invent.

Schema: `skills/meta/setup/references/config.schema.md`. Example:
`skills/meta/setup/references/config.example.json`.

## Do not

- Do not commit machine-local state, secrets, or any company/project-specific data. Real
  configs with private IDs live only in `~/.cursor/state/ai-plugins/` — this repo stays
  independent of any employer or project.
- Do not add plugin.json / marketplace machinery. This repo is a plain skills.sh-compatible
  tree (`skills/**/SKILL.md`) plus `scripts/install.sh`.

## Verify before committing

Run `scripts/validate.sh` after any skill/command/persona edit. It checks SKILL.md
frontmatter (name = directory, description present), name uniqueness across categories,
persona and command frontmatter, JSON validity, the company/personal-identifier denylist,
and that every `~/.cursor/skills/<name>/` reference points at a skill that exists in this
repo. All checks must pass before a commit.
