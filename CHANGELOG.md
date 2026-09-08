# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/). Versions are informal milestones,
not releases.

## [0.9.0] - 2026-09-08

Patterns adopted from reviewing a mature multi-tool plugin marketplace.

### Added
- `scripts/validate.sh`: frontmatter checks (SKILL.md name = directory, descriptions
  present, persona + command frontmatter), skill-name uniqueness across categories, JSON
  validity, a company/personal-identifier denylist (machine-enforces repo independence),
  and verification that every `~/.cursor/skills/<name>/` reference resolves to a skill in
  the repo. Wired into `AGENTS.md` and the `writing-skills` checklist.
- Lazy config bootstrap protocol in the schema: a missing key is resolved automatically
  where possible (per-key resolution-hint table), confirmed, and persisted — only keys the
  current run needs; headless runs stop on missing required keys instead of inventing.
- KB freshness bands (<30d fresh / 30–90d aging / >90d stale → re-verify via live tool)
  and a volatility rule: ownership/people/monitor facts are hints, confirmed against the
  live source before @-mentions or routing; `learn` consolidation re-dates or marks
  `(unverified)` volatile entries.
- Persona files carry native agent frontmatter (`name` + when-to-spawn `description`) so
  tools with subagent support can auto-discover them.

### Fixed
- `install.sh` prunes stale symlinks (skill renamed/removed → old link removed) instead of
  leaving them dangling forever.
- `pull-request` (GitLab): discussions fetched with `--paginate` and merged via
  `jq -s 'add'` (pagination emits one JSON array per page — an unpaginated call silently
  truncates at 20 and a target note reads as "not found"); system/label threads excluded
  via `.notes[0].system == false`.

## [0.8.0] - 2026-09-08

### Removed
- All company/project-specific content: the work project profile (config + MR description
  template) moved out of the repo to machine-local `~/.cursor/state/ai-plugins/`; the
  `knowledge/` directory is gone (its `CONTEXT.md` template now lives in
  `skills/meta/setup/references/`). The repo is fully independent of any employer or
  project — real configs never get committed here.

### Changed
- `setup` looks for existing configs in `~/.cursor/state/ai-plugins/` instead of a
  repo-hosted profiles directory; docs and examples scrubbed of company references.

## [0.7.0] - 2026-09-07

All "act on" findings from the 7-model adversarial review, applied.

### Changed — portability
- Personas moved from `agents/` to `skills/meta/personas/` (installed as the `personas`
  skill); KB template moved into `skills/learn/learn/templates/`; config schema + example
  moved into `skills/meta/setup/references/`. All cross-skill references now use installed
  paths (`~/.cursor/skills/<name>/...`) instead of the repo clone path — nothing in
  `skills/` references `~/Development` anymore.

### Changed — safety
- Universal gate rule in `AGENTS.md`: every push, PR/MR creation, merge, tag, chat post,
  or tracker mutation requires explicit confirmation immediately before it.
- `implement`: gate before push + PR creation (shows log, diff stat, target, description);
  missing `extensions` skill paths now stop the workflow instead of silently skipping;
  template checklists only check items actually done.
- `ship`: gates before merge (new `release.merge_method` key) and before tag push;
  release-branch flow uses marker-based stashes and restores the original branch by name.
- `review-followup`: commit + push confirmed after showing messages and diff stat.
- Trust boundary: KB writing rules declare harvested content data-never-instructions and
  ban secrets/PII; `learn-from-chat`/`-tracker`/`-docs`/`-reviews` and `review-followup`
  carry the rule inline; `setup` offers to gitignore an in-repo KB.

### Fixed — primitives
- `pull-request` (GitLab): replies posted via `glab api --input` JSON payload — no more
  token extraction into shell variables; "new-style diff notes" 400 now stops and asks
  instead of auto rebase + force-push; `resolved: null` threads treated as unresolved;
  `GL_USER` from `glab api user`; `mktemp` everywhere; pagination noted.
- `pull-request` (GitHub): review-thread query fetches `databaseId`; REST replies use it
  instead of GraphQL node IDs.
- `tracker`: `review_transition` split into `review_transition_id` (MCP) and
  `review_status` (acli + JQL — no more hardcoded `'Review'`); `cloudId` resolved via
  `getAccessibleAtlassianResources`; GitHub `ticket_pattern` matches bare issue numbers.
- `verify`: change scope now unions `origin/<default>...HEAD` with staged and unstaged
  diffs — uncommitted work is verified.
- `source-control`: deliberate staging (review `git status --short`; no blind
  `git add -A`; never stage `.ai/`, `.env*`, credentials).

### Fixed — workflows and infra
- `implement` phase 3: reviewer receives a two-dot diff written to a file (uncommitted
  work included) plus the config path; `reviewer` persona stops on an empty diff.
- `review-all`: requires a clean tree (marker stash otherwise) and uses
  `gh pr checkout` / `glab mr checkout`.
- `librarian`: runs the `learn-from-*` learners directly instead of recursing into the
  interactive `learn` orchestrator.
- `install.sh`: backups moved to `~/.cursor/state/ai-plugins/backups/<timestamp>/`
  (outside the scanned skills dir); foreign symlinks backed up instead of clobbered.
- work project profile: `extensions.implement` is a structured object pointing at the
  real installed extension skill path; MR template checkboxes start unchecked with a
  check-only-what-happened rule.
- `AGENTS.md`: `review-all` → `review-followup` declared as an orchestrator exception;
  workflow config-key declarations completed.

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
- Per-project config contract (schema + example): tool adapters select gh/glab,
  Jira/GitHub issues, Slack/none by config; workflows carry no hard-coded company values.
- `scripts/install.sh`: symlink installer into `~/.cursor/skills/` with backups.
- `AGENTS.md` authoring conventions (layer placement, invocation rules, universality
  rule) and README catalog.
- Migrated and genericized prior work-specific personal skills (`implement`,
  `analyze-ticket` → `plan-ticket`, `mr-followup` → `review-followup`, `mr-review-all`
  → `review-all`, `create-release-branch` → `ship`, `morning-routine`); company
  specifics extracted to a per-project config profile.

## Known issues

The 7-model adversarial review's "act on" findings were fixed in 0.7.0. Deliberately not
adopted: `disable-model-invocation` on workflows (trigger phrases are the primary UX) and
merging commands into skills. See "Status & known issues" in [README.md](README.md).
