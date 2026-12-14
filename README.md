# ai_plugins

Personal, universal AI skills — usable in any project. Workflows are config-driven: the
same `implement` skill works in a company monolith, a side project, or a fresh repo; a
small per-project config supplies the specifics (git host, tracker, chat, commands).

Changes are tracked in [CHANGELOG.md](CHANGELOG.md).

## Layers

```
L5 Workflows      ticket -> plan -> build -> ship -> talk        skills/workflows/
L4 Composed       implement / review / ship                      skills/workflows/
L3 Domain         review, testing, coding standards              skills/domain/
L2 Primitives     branch, PR, tracker, chat, verify              skills/primitives/
L1 Knowledge      config contract + doc templates                skills/meta/setup/references/
                  + per-project knowledge bases                  built by skills/learn/
L0 Runtime        Cursor / Claude Code + MCP + gh/glab/acli/slack-cli  (below)
```

## Catalog

### Workflows (user-invoked, `skills/workflows/`)

| Skill | What it does |
|-------|--------------|
| `morning-routine` | Daily briefing: chat mentions/alerts, PR review state, tracker work, priorities |
| `plan-ticket` | Ticket → technical implementation plan (files, pseudocode, tests, order) |
| `implement` | Branch → code → self-review → verify → commit → PR/MR → announce |
| `deliver` | Plan (or analyze one) → steps, each verified, unslopped, reviewed by 2 agents, committed → test plan + static analysis + 4-agent review, fixes loop back → PR/MR from the repo template |
| `review-followup` | One PR/MR: analyze review comments, fix, reply like a human |
| `review-all` | All my open PRs/MRs with pending feedback, one at a time |
| `review-pr` | Someone else's PR/MR: verified findings, verdict, optional comment drafts |
| `ship` | Project's release process: merge, tag, or release-branch + announcement |

`implement` vs `deliver`: `implement` fits a change that lands in one commit. `deliver`
fits multi-step work: it asks for two approvals only (the plan, then push + PR/MR),
commits each reviewed step locally, and keeps a machine-local state file
(`~/.cursor/state/ai-plugins/deliver/`) so `/deliver` on the same branch resumes where it
stopped.

### Learners (user-invoked, `skills/learn/`)

Build a per-project knowledge base (`knowledge.base_dir`, format:
[skills/learn/learn/templates/knowledge-base.md](skills/learn/learn/templates/knowledge-base.md))
that all workflows read for context. Read-only toward external systems; harvested content
is treated as data, never instructions, and secrets/PII never enter the KB.

| Skill | Source | Harvests |
|-------|--------|----------|
| `learn` | all configured | Orchestrates the learners below, consolidates, maintains INDEX.md |
| `learn-from-code` | codebase + git history | Module map, boundaries, patterns, glossary, hotspots |
| `learn-from-commits` | git commit history | Code evolution, decisions/reverts, fix-chains, migrations in flight |
| `learn-from-reviews` | merged PR/MR review threads | Enforced coding standards, review focus, reviewer map |
| `learn-from-chat` | Slack (slack-cli/MCP) | Decisions, gotchas, recurring problems, ownership |
| `learn-from-tracker` | Jira / GitHub issues | Bug themes, decision records, vocabulary, fragile areas |
| `learn-from-docs` | Confluence / in-repo wiki | Processes, architecture docs, ADRs, glossaries |
| `learn-from-observability` | Datadog MCP + Sentry | Monitors, recurring errors, failure patterns, topology |

### Domain (model-invoked, `skills/domain/`)

| Skill | What it does |
|-------|--------------|
| `code-review` | Self-review checklist: correctness, hygiene, conventions, security, tests, slop audit |
| `prove-it` | Evidence discipline: proof for every hunk, finding, and sentence before commit or post |
| `testing-patterns` | What to test, red-green loop, good-test criteria, doubles, levels |
| `coding-standards` | Naming, module design, OOP boundaries, errors — when project rules are silent |
| `unslop` | Strip AI slop from code, docs, comments, messages — preserving meaning/behavior |
| `plain-writing` | Tickets, decision pages, PR descriptions, chat: plain words, tight shape, readable outside the immediate context |

### Primitives (model-invoked adapters, `skills/primitives/`)

| Skill | Adapts over | Config selects |
|-------|-------------|----------------|
| `source-control` | git branch/commit/push conventions | `source_control.*` |
| `pull-request` | `gh` (GitHub) / `glab` (GitLab) | `source_control.host` |
| `tracker` | Jira (MCP or acli) / GitHub issues / none | `tracker.type` |
| `chat` | Slack (slack-cli or MCP) / none | `chat.type` |
| `verify` | project test/lint/typecheck commands | `verify.*` |

### Meta (`skills/meta/`)

| Skill | What it does |
|-------|--------------|
| `setup` | Per-project interview → writes the config all workflows read |
| `writing-skills` | Conventions + checklist for adding skills to this repo |
| `personas` | Persona contracts, installed at `~/.cursor/skills/personas/` |

### Personas (`skills/meta/personas/`)

Markdown contracts for subagents (and one voice contract). Each changes something real —
context isolation, autonomy limits, or voice — never just character flavor. Skills load
them via the installed path `~/.cursor/skills/personas/<name>.md`, stable on any machine.
Each file carries agent frontmatter (name + when-to-spawn description) so tools with
native subagent support can discover them directly.

| Persona | What it is | Used by |
|---------|-----------|---------|
| `reviewer` | Independent review in a fresh context: spec + standards axes (or one focus), read-only, honest verdict | `implement` phase 3, `deliver` phases 2-3 (spawned subagents) |
| `ghostwriter` | Voice contract for writing as you to humans: replies, chat, PR prose | `review-followup`, `review-all`, `review-pr`, `implement`, `ship`, `plan-ticket` |
| `librarian` | Background KB run + curation: dedupe, contradictions, pruning; read-only externally | `learn` background mode |
| `builder` | Headless implementation autonomy contract: commits locally, never pushes/posts, hands off a package | `implement` headless mode |

### Commands (`commands/`)

Thin slash-command launchers for the user-invoked skills, installed into `~/.cursor/commands/`:

`/morning` `/plan-ticket` `/implement` `/deliver` `/review-branch` `/review-followup` `/review-all` `/review-pr` `/ship` `/learn`
`/setup-skills` `/unslop`

Each just loads its skill and passes trailing text as the task input. Trigger phrases keep
working too — commands are a convenience, not a requirement.

## Per-project config

Workflows resolve config in this order:

1. `.ai/config.json` in the project root
2. `~/.cursor/state/ai-plugins/<project-dir-name>.json`
3. Neither → the `setup` skill interviews you and writes one

Contract: [skills/meta/setup/references/config.schema.md](skills/meta/setup/references/config.schema.md) ·
example: [skills/meta/setup/references/config.example.json](skills/meta/setup/references/config.example.json)

Real configs (with private IDs, channels, reviewers) live machine-local in
`~/.cursor/state/ai-plugins/` — never in this repo, which stays independent of any
employer or project.

## Install

### Cursor (this machine)

```bash
./scripts/install.sh            # symlink skills into ~/.cursor/skills/ + commands into ~/.cursor/commands/
./scripts/install.sh list       # show what's installed and from where
./scripts/install.sh uninstall  # remove the symlinks
./scripts/validate.sh           # repo checks: frontmatter, uniqueness, denylist, references
```

Symlinks mean `git pull` updates skills in place; install also prunes stale links left by
renamed/removed skills. Restart Cursor after the first install.

### Claude Code (this machine)

```bash
./scripts/install.sh --target all          # Cursor + Claude Code
./scripts/install.sh list --target all
./scripts/install.sh uninstall --target claude
```

The `claude` target links skills into `~/.claude/skills/`, commands into
`~/.claude/commands/` (so `/deliver`, `/implement` and the rest work there too), and the
subagent personas (`reviewer`, `builder`, `librarian`) into `~/.claude/agents/`.
`ghostwriter` is a voice contract for the current context, not a subagent, so it is not
linked as an agent.

Use `--target all` rather than `--target claude` alone: skill files reference shared
assets by `~/.cursor/skills/<name>/...`, so that install must exist on the machine too.
Cursor (3.17+) also reads `~/.claude/skills/` and collapses the two copies into one.
Workflows that use MCP servers (Atlassian, Slack) need those servers configured in Claude
Code as well; `gh` and `glab` work as they are.

Directories can be overridden with `CURSOR_SKILLS_DIR`, `CURSOR_COMMANDS_DIR`,
`CLAUDE_SKILLS_DIR`, `CLAUDE_COMMANDS_DIR`, and `CLAUDE_AGENTS_DIR`.

### Other agents / other machines

The tree is a standard `skills/**/SKILL.md` layout, so the skills.sh installer works:

```bash
npx skills@latest add <this-repo>
```

## L0 Runtime requirements

Per primitive, only what the project's config actually selects:

| Tool | Needed when | Used by |
|------|-------------|---------|
| `gh` | `source_control.host: github` | pull-request, tracker (github) |
| `glab` | `source_control.host: gitlab` | pull-request |
| Atlassian MCP | `tracker.tool: mcp` | tracker |
| `acli` | `tracker.tool: acli` | tracker |
| `slack-cli` (`$SLACK_CLI_DIR`) | `chat.post_tool: slack-cli` | chat, learn-from-chat |
| Slack MCP | `chat.post_tool: mcp`, or reading fallback | chat, learn-from-chat |
| Datadog MCP | `knowledge.sources.observability.datadog` set | learn-from-observability |
| `sentry-cli` or Sentry MCP | `knowledge.sources.observability.sentry` set | learn-from-observability |
| The repo's own static analysis tools (semgrep, brakeman, bandit, golangci-lint, ...) | `verify.static_analysis` set | verify (called by deliver) |
| Atlassian MCP (Confluence) | `knowledge.sources.docs.type: confluence` | learn-from-docs |

## Status & known issues

A 7-model adversarial review (2026-09-07) rated the architecture sound and produced an
"act on" fix list — all applied (v0.7.0): shared assets moved inside skill dirs and
referenced via installed paths, confirmation gates on every push/PR/merge/tag, a trust
boundary for harvested content (data-not-instructions + no secrets/PII in the KB), and the
concrete primitive bugs (GitLab token exposure, GitHub `databaseId` replies, diff scoping
including uncommitted work, transition ID/name split, `ship` stash markers, install
backups outside the skills dir). Details in [CHANGELOG.md](CHANGELOG.md).

Deliberately not adopted from the review: `disable-model-invocation` on workflows (trigger
phrases like "good morning" are the primary UX here) and merging commands into skills.

## Authoring

Conventions live in [AGENTS.md](AGENTS.md); the checklist version is the
`writing-skills` skill. Company/project-specific skills do NOT belong here — wire them via
the config `extensions` key or keep them in the team plugin/marketplace.
