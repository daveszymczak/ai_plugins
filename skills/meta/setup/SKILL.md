---
name: setup
description: >-
  One-time per-project setup for the personal AI skills. Interviews the user about the
  project's tooling (git host, tracker, chat, test/lint commands) and writes the config
  that all workflow skills read. Use when a workflow can't find a project config, when
  onboarding a new project, or when changing project defaults. Triggers on: setup skills,
  setup ai plugins, configure skills for this project, skills setup, new project config.
---

# Setup

Create or update the per-project config that makes the workflow skills (`implement`,
`plan-ticket`, `morning-routine`, `review-followup`, `review-all`, `ship`) work in this project.

Contract: `~/.cursor/skills/setup/references/config.schema.md`.
Example: `~/.cursor/skills/setup/references/config.example.json`.

This skill is the *bulk* path (full interview). Workflows also lazily bootstrap individual
missing keys mid-run per the schema's "Lazy bootstrap" protocol — setup does not need to
be complete for workflows to function.

## Step 1: Detect before asking

Infer as much as possible, confirm instead of interrogating:

```bash
git remote get-url origin        # host (github.com / gitlab.*) + project slug
git symbolic-ref refs/remotes/origin/HEAD 2>/dev/null | sed 's|.*/||'  # default branch
which gh glab acli               # available CLIs
ls package.json Gemfile go.mod pyproject.toml Makefile 2>/dev/null     # stack hints
ls AGENTS.md CLAUDE.md CONTEXT.md .cursor/rules 2>/dev/null            # knowledge docs
```

From `package.json` scripts / `Gemfile` / `Makefile`, propose `verify.test` and `verify.lint`
commands. From the remote, propose `source_control.host`, `cli`, `project`, `base_url`.

Check `~/.cursor/state/ai-plugins/` for an existing config matching the project name —
if found, offer to use it as the starting point.

## Step 2: Interview the gaps

Ask only what detection couldn't answer, in this order:

1. **Tracker**: Jira (site + project key + tool: MCP or acli), GitHub issues, or none?
   If Jira: what transition moves a ticket to review (name or ID)?
2. **Review**: default reviewers, labels, assignee? A PR/MR description template to follow?
   (GitLab needs numeric IDs: look them up via `glab api /users?username=X` and store them.)
3. **Chat**: Slack or nothing? If Slack: posting tool (slack-cli or MCP), review-request
   channel, channels to scan in the morning routine, the user's member ID, any tone/lingo notes.
   Optional `chat.writing_doc`: a path to a markdown file in this project with the person's
   voice and worked examples. Leave null when there is nothing project-specific to add.
4. **Verify**: confirm proposed test/lint/typecheck commands; any conditional extra checks?
5. **Release**: does merging = shipping, or is there a release-branch/tag process?
   If release-branch: format, script, defaults, announcement channel.
6. **Knowledge base**: where should gathered knowledge live (`knowledge.base_dir` — project
   `.ai/knowledge/` or machine-local; machine-local when the repo is shared and shouldn't
   carry personal files)? If in-repo, offer to gitignore it — the KB distills internal
   chat/tracker/review content that usually shouldn't be committed to a shared repo.
   Which sources may the `learn` skills harvest: code, chat channels,
   tracker, docs (Confluence site/spaces or in-repo wiki), observability (Datadog service,
   Sentry org/projects)?
7. **Extensions**: any company process skills a workflow must load (e.g. a CAB/prereview skill)?

Accept "skip" for anything — write `null`/`"none"` and the workflows will degrade gracefully.

## Step 3: Write the config

Ask where to store it:

- `.ai/config.json` in the project root (visible to the team; offer to gitignore it), or
- `~/.cursor/state/ai-plugins/<project-dir-name>.json` (machine-local, default).

Write valid JSON following the schema. Show the final file and confirm.

## Step 4: Verify

Dry-run the config: resolve it as a workflow would, and echo a one-line plan per workflow,
e.g. "implement will branch from `main`, PR via `gh` to `me/my-app`, no tracker, no chat step."
Fix anything the user flags.
