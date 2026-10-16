---
name: writing-skills
description: >-
  Conventions for authoring skills in the personal ai_plugins repo: layer placement
  (workflows/domain/primitives/meta), SKILL.md format, invocation rules, and the
  universality rule. Use when adding or editing a skill in the personal ai_plugins repo.
  Triggers on: write a skill, new personal skill, add skill to ai_plugins, edit my skills.
---

# Writing Skills for ai_plugins

Read the repo's `AGENTS.md` first — it is the authoritative convention doc (locate the
repo via `readlink ~/.cursor/skills/writing-skills`; the root is two directories up).
This skill is the checklist form of it.

## Placement decision

1. **Does the user type a phrase to start it, and does it orchestrate a multi-step flow?**
   → `skills/workflows/` (L5/L4).
2. **Does it gather knowledge from a source into the project knowledge base?**
   → `skills/learn/` (one learner per source; must follow the writing rules in
   `skills/learn/learn/templates/knowledge-base.md`, read-only toward external systems).
3. **Is it reusable engineering discipline with no tool calls of its own?**
   → `skills/domain/` (L3).
4. **Does it wrap one tool concern (git, PR, tracker, chat, verification)?**
   → `skills/primitives/` (L2). One primitive per concern — extend the existing one before
   creating a new one.
5. **Is it about this skills system itself?** → `skills/meta/`.
6. **Is it company/project-specific?** → It does NOT belong here. Put it in the project,
   a team/company plugin repo, or wire it via the config `extensions` key.

## Checklist for every new/edited skill

- [ ] Directory name = frontmatter `name` (kebab-case).
- [ ] Description states purpose, when to use, and `Triggers on:` phrases.
- [ ] No hard-coded company values (projects, URLs, channels, IDs, people, commands) —
      everything through config keys documented in
      `skills/meta/setup/references/config.schema.md`.
- [ ] Workflows: **Config** section up top listing keys read; primitives referenced by name,
      not by raw tool commands (tool commands live in the primitives).
- [ ] Primitives: handle every backend the config allows (`gh`/`glab`, `jira`/`github`/`none`,
      `slack`/`none`); never invoke other skills.
- [ ] Primitives: "No guessing" block (AGENTS.md); no fallback defaults; incomplete reads
      reported as incomplete; writes read back; every tool command run once for real
      before shipping.
- [ ] Confirmation gates marked mandatory where the skill posts, pushes, or mutates anything
      external.
- [ ] New config keys? Update the schema, `config.example.json`, and affected machine-local
      configs in `~/.cursor/state/ai-plugins/`.
- [ ] User-invoked skill? Add its `commands/<name>.md` launcher.
- [ ] Register the skill in the repo `README.md` catalog table.
- [ ] Run `scripts/validate.sh` — frontmatter, uniqueness, denylist, and reference checks
      must pass.
- [ ] Re-run `scripts/install.sh` so the symlink set picks it up (it also prunes stale
      links after renames).

## Personas (`skills/meta/personas/`)

Before adding one, pass the bar in `AGENTS.md`: it must change context isolation, tool
limits, voice, or autonomy — not wrap a skill in a character. Structure: inputs received,
contract (may / may not), output format. Reference skills, never duplicate their logic.
