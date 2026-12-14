# Project Config Contract

Every workflow and primitive in this repo reads a per-project JSON config instead of
hard-coding values. This document is the schema.

## Resolution order

1. `.ai/config.json` in the project root.
2. `~/.cursor/state/ai-plugins/<project-dir-name>.json` (machine-local, keeps the project repo clean).
3. Neither found → run the `setup` skill to interview the user and write one.

A workflow resolves config **once, at the start**, and passes values along.

## Lazy bootstrap — never fail on a missing key

A missing key is not an error. When a step actually needs a key that's absent:

1. **Resolve it automatically** where possible (hints below).
2. **Show the value and confirm** with the user.
3. **Persist it** back to the config file (create nested objects as needed).

Only ask for keys the *current run* needs — a review-followup run never prompts for
release config. In headless mode (no user to confirm) a missing required key is a hard
stop, reported as such — never invent a value.

### Resolution hints

| Key | How to resolve |
|-----|----------------|
| `source_control.host/cli/project/base_url` | `git remote get-url origin` |
| `source_control.default_branch` | `git symbolic-ref refs/remotes/origin/HEAD` |
| `source_control.project_id` | `glab api "projects/<url-encoded-path>" \| jq .id` |
| `review.reviewer_ids` / `assignee_id` | `glab api "/users?username=<name>" \| jq '.[0].id'` |
| `tracker.ticket_pattern` | infer from recent branch names (`git branch -a`) |
| `tracker.review_transition_id` | list the issue's transitions, match target status |
| `verify.test/lint/typecheck` | `package.json` scripts, `Gemfile`, `Makefile` |
| `verify.static_analysis` | the tools' own config in the repo: `.semgrep.yml`/`.semgrep/` (semgrep), `config/brakeman.yml` or a Rails app plus `brakeman` in `Gemfile.lock`, `.bandit`/`[tool.bandit]` in `pyproject.toml`, `.golangci.yml`, `eslint` security plugins in the eslint config, a `static`/`security` script in `package.json` or `Makefile`. Only tools the repo already configures |
| `chat.monitor_channels[].id` | slack-cli channel search by name |

## Schema

```jsonc
{
  // Human name, used in summaries.
  "project_name": "my-app",

  "source_control": {
    "host": "github",              // "github" | "gitlab"
    "cli": "gh",                   // "gh" | "glab" — the authenticated CLI to use
    "project": "org/my-app",       // full path / slug used by the host's API
    "project_id": null,            // numeric ID if the host API needs it (GitLab), else null
    "base_url": "https://github.com",  // host base URL (self-hosted GitLab etc.)
    "default_branch": "main",      // branch new work branches from and PRs target
    "branch_format": "{TICKET}-{Kebab-Summary}"  // or "{type}/{kebab-summary}" when no tracker
  },

  "review": {
    "assignee": null,              // username to assign PRs/MRs to (null = self/auto)
    "assignee_id": null,           // numeric ID when the API needs it
    "reviewers": [],               // usernames to request review from
    "reviewer_ids": [],            // numeric IDs when the API needs them
    "labels": [],                  // labels applied to every PR/MR
    "pr_template": null            // path to a project PR-description template; null = use the
                                   // generic one in skills/workflows/implement/templates/
  },

  "tracker": {
    "type": "none",                // "jira" | "github" | "none"
    // jira only:
    "site": null,                  // e.g. "mycorp.atlassian.net" (used as MCP cloudId)
    "project_key": null,           // e.g. "ABC"
    "tool": "mcp",                 // "mcp" (Atlassian MCP) | "acli"
    "review_transition_id": null,  // numeric Jira transition ID to review (MCP path)
    "review_status": null,         // review status NAME, e.g. "Review" (acli + JQL queries)
    // github: issues live in source_control.project; no extra keys needed
    "ticket_pattern": "[A-Z]+-[0-9]+"  // regex extracting ticket IDs from branches/input;
                                       // github: bare issue number, e.g. "[0-9]+"
  },

  "chat": {
    "type": "none",                // "slack" | "none"
    "post_tool": "slack-cli",      // "slack-cli" | "mcp" — posting mechanism
    "channel": null,               // default channel for review requests / announcements
    "monitor_channels": [],        // [{ "name": "#alerts", "id": "C123", "lookback_hours": 12 }]
    "mention_user_id": null,       // your member ID, for finding mentions
    "language_note": null,         // free-text tone/lingo note (e.g. greeting conventions)
    "writing_doc": null            // optional path to a project markdown file: this person's
                                   // voice and worked examples. Read by ghostwriter and
                                   // plain-writing when set. Null everywhere else. Never
                                   // put that file in the universal skills repo.
  },

  "verify": {
    "test": null,                  // command or template, e.g. "bundle exec rspec {files}"
    "test_frontend": null,         // optional second stack, e.g. "npx jest --testPathPattern={name}"
    "lint": null,                  // e.g. "bundle exec rubocop --force-exclusion {files}"
    "lint_frontend": null,
    "typecheck": null,             // e.g. "yarn check-types"
    "extra_checks": [],            // [{ "when": "cross-domain changes", "run": "./scripts/check.sh" }]
    "static_analysis": null        // run on request (deliver's whole-branch phase), e.g.
                                   // [{ "name": "semgrep", "run": "semgrep --config .semgrep.yml {files}" },
                                   //  { "name": "brakeman", "run": "bundle exec brakeman -q --no-pager" }]
                                   // null = not configured yet (bootstrapped on first need)
  },

  "knowledge": {
    "context_doc": null,           // project's shared-language doc, e.g. "CONTEXT.md"
    "rules_dir": null,             // project rules the agent must read before coding,
                                   // e.g. ".cursor/rules" or "AGENTS.md"
    "boundaries_doc": null,        // architecture/boundaries doc if the project has one
    "plans_dir": null,             // where plan-ticket saves plans and reads prior ones,
                                   // e.g. "docs/plans"; null = plans are not saved

    // Gathered knowledge base (built by the `learn` skills, read by all workflows).
    // Format: ~/.cursor/skills/learn/templates/knowledge-base.md (installed path).
    "base_dir": ".ai/knowledge",   // where the KB lives (gitignore it in shared repos);
                                   // null = no KB in this project

    // Which sources the `learn` skills may harvest. Omit/null a source to skip it.
    "sources": {
      "code": true,                // learn-from-code: architecture, patterns, glossary
      "chat": {                    // learn-from-chat (Slack via chat.post_tool)
        "channels": null,          // [{name, id}] to harvest; null = chat.monitor_channels
        "lookback_days": 90
      },
      "tracker": {                 // learn-from-tracker (Jira/GitHub issues via tracker.*)
        "lookback_days": 180
      },
      "commits": {                 // learn-from-commits (local git history)
        "lookback_months": 12
      },
      "reviews": {                 // learn-from-reviews (merged PR/MR review threads)
        "lookback_prs": 50,        // how many recent merged PRs/MRs to mine
        "include_authors": null    // usernames to restrict to; null = whole team
      },
      "docs": {                    // learn-from-docs
        "type": "confluence",      // "confluence" | "wiki-in-repo" | "none"
        "site": null,              // confluence site (defaults to tracker.site)
        "spaces": [],              // confluence space keys to search
        "seed_pages": []           // known canonical page URLs/titles to start from
      },
      "observability": {           // learn-from-observability
        "datadog": null,           // { "service": "...", "env": "production" } via Datadog MCP
        "sentry": null             // { "tool": "sentry-cli" | "mcp", "org": "...", "projects": [] }
      }
    }
  },

  "release": {
    "strategy": "merge",           // "merge" (PR merge = ship) | "release-branch" | "tag"
    "merge_method": null,          // "merge" | "squash" | "rebase" (merge strategy only)
    // release-branch strategy only:
    "branch_format": null,         // e.g. "team-release/{date}-{train}-{squad}"
    "script": null,                // project script that creates the release branch, if any
    "defaults": {},                // free-form defaults for the script (squad, train, ...)
    "announce_channel": null,      // chat channel for release notifications
    "announce_method": null        // "webhook" | "message" | "manual"
  },

  // Extra skills a workflow must load in THIS project (company process hooks, team
  // review bar). Key = workflow or skill name (implement, deliver, plan-ticket, review-followup,
  // review-pr, code-review), value = list of { skill, path, when }. `path` must exist —
  // workflows stop and report when it doesn't (mandatory steps never silently skip).
  "extensions": {
    // "implement": [{ "skill": "compliance-review",
    //                 "path": "~/.cursor/skills/compliance-review/SKILL.md",
    //                 "when": "change ships to production" }]
  }
}
```

## Conventions

- `null` / empty means "not applicable" — skills must degrade gracefully (e.g. `chat.type:
  "none"` → skip the Slack step, don't ask about it).
- Command templates use `{files}`, `{name}`, `{date}` placeholders; the skill substitutes them.
- Numeric IDs (`assignee_id`, `reviewer_ids`, `project_id`) are only needed when the chosen
  CLI/API requires them; username-based CLIs (`gh`) can leave them null.
- See `config.example.json` for a minimal generic example. Real configs live machine-local
  in `~/.cursor/state/ai-plugins/` — private IDs never belong in this repo.
