# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/). Versions are informal milestones,
not releases.

## [0.12.0] - 2026-12-14

### Added
- `install.sh --target cursor|claude|all` (default `cursor`, unchanged behavior). The
  `claude` target links skills into `~/.claude/skills/`, commands into
  `~/.claude/commands/`, and subagent personas (`reviewer`, `builder`, `librarian`) into
  `~/.claude/agents/`; `list`, `uninstall`, backups, and stale-link pruning cover it.
  Warns when `~/.cursor/skills` is missing, since skill files reference that path.

## [0.11.0] - 2026-12-14

### Added
- `deliver` workflow and `/deliver`: plan (or analyze an existing plan) with an expected
  outcome, steps with "Done when", and a test plan; one approval gate, then per step:
  build, `verify`, `unslop`, two parallel reviewer subagents (`step-spec`,
  `step-quality`), local commit. Then the test plan, static analysis, and four parallel
  reviewers (`correctness`, `security`, `tests`, `completeness`); must-fix findings
  become fix steps until clean (3-round limits, fail closed). PR/MR from the repo
  template after a second gate. Machine-local state file for resume.
- `reviewer` persona: optional `Scope` (step or branch) and `Focus` inputs; findings
  outside the focus are still reported.
- `verify`: static analysis gate (`verify.static_analysis`), run on request, findings in
  changed lines reported separately; bootstrapped only from tools the repo configures.
- `pull-request`: "Description template" procedure: `review.pr_template`, then the repo's
  own PR/MR template on the target branch, then the generic one. `implement` uses it.
- `plan-ticket`: `Expected outcome`, "Done when" per step, manual test scenarios.

## [0.10.4] - 2026-10-16

### Added
- `plan-ticket` loads `extensions.plan-ticket` (stops when a listed path is missing).

## [0.10.3] - 2026-10-15

### Added
- `/review-branch` command: self-review of the current branch via `code-review`.

### Fixed
- `code-review`: no hardcoded `origin`/default branch (base from user, PR, or the remote's
  HEAD, else ask); untracked files are included; the base used is stated.
- README: `ghostwriter` used-by list no longer names `chat`.

## [0.10.2] - 2026-10-15

### Changed
- `chat` and `tracker` no longer load other skills. They take finished text from the
  caller, check it (placeholders, links, resolved target), and post. Voice
  (`personas/ghostwriter.md`), shape (`plain-writing`), and the "Before sending" check
  moved into `implement` (review request), `ship` (new "Announcements" section), and
  `plan-ticket` (ticket comment).
- `chat`: the review-request template moved to `implement`.

### Added
- `chat`: thread read and thread reply via `slack_cli.rb thread|reply` (`slack-cli`).

## [0.10.1] - 2026-10-15

### Fixed
- `tracker`: acli commands were wrong (`comment TICKET --body` does not exist). Now
  `comment create --key`, `comment list --key --paginate --json` (one JSON object per
  page, merged with `jq -s`), `view --fields '*navigable,comment'` (`*navigable` alone
  omits comments), `transition --key --status --yes`. ADF note for formatted comments.
- `verify`: untracked new files were never linted or tested; now included via
  `git ls-files --others --exclude-standard`.
- `pull-request` (GitHub): review threads were capped at 100 with no pagination; now
  `--paginate` with `pageInfo`, truncated threads reported, outdated threads included.

### Changed
- All primitives open with a "No guessing" block: config checked against the live
  source, no fallback defaults, incomplete reads reported as incomplete, writes read back.
- `source-control`: preflight (repo root, remote, status); default branch checked against
  the remote's HEAD; no hard-coded `origin`; branch-name collision check; push confirmed.
- `pull-request`: repo resolved from the remote, current PR via `gh pr view`, draft only
  on request, read-back after create, review bodies and top-level comments fetched, a
  thread awaits me when its last comment is not mine.
- `tracker`: whole ticket including all comments; acceptance criteria quoted or reported
  missing; empty search is not "no work"; transition errors reported as they are.
- `chat`: channel resolved to one name + ID, people only from resolved user IDs, no
  silent tool switch, lookback window fully paged, permalink after posting.
- `verify`: `{name}` built only from test names actually read; "no test found" instead
  of assumed coverage; skipped/not-configured/not-run reported distinctly; exact command
  and exit code per gate; flaky re-runs reported as flaky.
- AGENTS.md and `writing-skills`: the no-guessing contract for primitives.

## [0.10.0] - 2026-10-15

### Added
- `prove-it` (domain): evidence standard for code hunks, review findings, and prepared
  text. Necessity and validity gates, a severity gate, and a gather-draft-double-check-
  present pass with the verification table shown before any draft.
- `review-pr` (workflow) and `/review-pr`: review someone else's PR/MR with a proof row
  per finding; postable comments only when asked, never posted without confirmation.
- `extensions.code-review`, `extensions.review-followup`, `extensions.review-pr`: projects
  plug their review bar into the universal skills.

### Changed
- `code-review`: full effective diff against the base branch, slop audit table, proof per
  finding.
- `review-followup`: `prove-it` gates before commit and before showing replies; new
  "Learn from the review" phase proposes rule additions for preventable comments.
- `plan-ticket`: context pass before planning (all comments, epic and siblings, linked
  and vendor docs, prior plans), message producers/consumers, legacy parity, multi-repo
  prerequisites, and "Open questions" / "Sources reviewed" sections. Optional
  `knowledge.plans_dir` saves plans to a file.

## [0.9.2] - 2026-10-15

### Changed
- Rules against code that looks AI-generated, written after a reviewer called a PR
  sloppy. `coding-standards`: no compat checks against your own libraries, a new path
  next to an old one gets its own method and leaves the old one alone, keep existing
  comments, no comments about imagined cases. `code-review`: name the input for every
  guard, one path per method, compare edited comments with the original. `unslop`:
  catalog entries for compat shims, braided paths, and imagined-case comments.
  `review-followup`: minimal means smallest correct code, prefer fixes that remove code,
  restructure instead of adding another branch.

## [0.9.1] - 2026-09-10

### Added
- `plain-writing` (domain): shapes for tickets, decision pages, PR descriptions, and chat
  messages, plus plain-language rules and a self-test. Written after a teammate could not
  parse compressed ticket text; complements `unslop` (which removes filler, not density).
  Referenced from `plan-ticket` (ticket descriptions), `implement` (PR description and
  review request), and `unslop` (calibration note).
- No assumptions in human-facing drafts or in code that lacks a citation. Before a chat
  post, ticket comment, review reply, or PR description is shown for confirmation, check
  that every fact was verified and that names, ids, and links match the source.
- Optional `chat.writing_doc`: a path, in the project config, to a local markdown file
  with that project's voice and worked examples. `ghostwriter` and `plain-writing` read
  it only when set. The universal skills stay free of any one team's names and examples.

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
