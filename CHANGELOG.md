# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/). Versions are informal milestones,
not releases.

## [0.6.0] - 2026-09-07

### Added
- `agents/` persona layer: `reviewer` (independent fresh-context review subagent),
  `ghostwriter` (voice contract for replies/chat/PR prose), `librarian` (background KB
  run + curation contract), `builder` (headless implementation autonomy contract).
- Persona bar documented in `AGENTS.md`: a persona must change context isolation, tool
  limits, voice, or autonomy — never a character wrapper.

### Changed
- `implement` phase 3 offers an independent `reviewer` subagent pass; headless mode
  defers to the `builder` contract.
- `review-followup` / `review-all` / `chat` reference `ghostwriter` instead of inlining
  the reply style guide.
- `learn` gained a background mode via `librarian`.

## [0.5.0] - 2026-09-07

### Added
- `learn-from-commits`: code evolution, decisions/reverts, fix-chains, migrations in
  flight — from local git history.
- `learn-from-reviews`: review-enforced coding standards, team review focus, reviewer
  map — from merged PR/MR threads.
- `conventions.md` file in the knowledge-base format (standards the team actually
  enforces); config keys `knowledge.sources.commits` and `knowledge.sources.reviews`.

### Changed
- `implement` reads `conventions.md` before coding; `code-review` checks the diff
  against it.

## [0.4.0] - 2026-09-07

### Added
- `unslop` domain skill + `/unslop` command: strip AI slop from code, docs, comments,
  and messages while preserving meaning/behavior.

### Changed
- `code-review` hygiene checklist references the unslop catalog.

## [0.3.0] - 2026-09-07

### Added
- `commands/`: thin slash-command launchers for user-invoked skills (`/morning`,
  `/plan-ticket`, `/implement`, `/review-followup`, `/review-all`, `/ship`, `/learn`,
  `/setup-skills`).
- `install.sh` installs/lists/uninstalls commands into `~/.cursor/commands/`.

## [0.2.0] - 2026-09-07

### Added
- `skills/learn/` knowledge-base builders: `learn` orchestrator + `learn-from-code`,
  `learn-from-chat`, `learn-from-tracker`, `learn-from-docs`, `learn-from-observability`.
- Knowledge-base format (`knowledge/templates/knowledge-base.md`): theme-based files,
  provenance tags, freshness index, "distill don't archive" writing rules.
- Config keys `knowledge.base_dir` + `knowledge.sources`.

### Changed
- `implement`, `plan-ticket`, `morning-routine` read the knowledge base when present;
  `setup` interviews for knowledge sources.

## [0.1.0] - 2026-09-07

### Added
- L0-L5 layered structure: `skills/workflows/` (`implement`, `plan-ticket`,
  `morning-routine`, `review-followup`, `review-all`, `ship`), `skills/domain/`
  (`code-review`, `testing-patterns`, `coding-standards`), `skills/primitives/`
  (`source-control`, `pull-request`, `tracker`, `chat`, `verify`), `skills/meta/`
  (`setup`, `writing-skills`).
- Per-project config contract (`knowledge/config.schema.md`, example, housecall-web
  profile): tool adapters select gh/glab, Jira/GitHub issues, Slack/none by config;
  workflows carry no hard-coded company values.
- `scripts/install.sh`: symlink installer into `~/.cursor/skills/` with backups.
- `AGENTS.md` authoring conventions (layer placement, invocation rules, universality
  rule) and README catalog.
- Migrated and genericized the personal Housecall skills (`implement`, `analyze-ticket`
  → `plan-ticket`, `mr-followup` → `review-followup`, `mr-review-all` → `review-all`,
  `create-release-branch` → `ship`, `morning-routine`); Housecall specifics extracted
  to `knowledge/profiles/housecall-web.json`.

## Known issues

See "Status & known issues" in [README.md](README.md) — findings from the 7-model
adversarial review on 2026-09-07, pending fixes (portability of `agents/`/`knowledge/`
references, push/merge confirmation gates, learner trust boundary, and several concrete
primitive bugs).
