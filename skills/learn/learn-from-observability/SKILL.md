---
name: learn-from-observability
description: >-
  Harvest operational knowledge from observability tools (Datadog via MCP, Sentry via
  sentry-cli or MCP): monitors and what they mean, recurring errors, failure patterns,
  service topology — written into the project knowledge base. Use directly or via the
  learn orchestrator. Triggers on: learn from datadog, learn from sentry, learn from
  observability, mine sentry issues, monitor knowledge, error patterns.
---

# Learn From Observability

Mine Datadog and Sentry for durable operational knowledge; write it into the knowledge
base (`knowledge.base_dir`, format per
`~/Development/ai_plugins/knowledge/templates/knowledge-base.md`). Read-only: never mutate
monitors, dashboards, or issue states.

## Config

`knowledge.sources.observability.datadog`: `{ service, env }` — null to skip Datadog.
`knowledge.sources.observability.sentry`: `{ tool: "sentry-cli" | "mcp", org, projects }`
— null to skip Sentry. Both null → report not applicable and stop.

## Datadog (Datadog MCP)

Load the relevant Datadog MCP skills first (`list_datadog_skills` / `load_datadog_skill`
per the MCP's own instructions), then harvest for the configured service/env:

- **Monitors** (`search_datadog_monitors`, scoped to the service) → `operations.md`:
  per monitor — what it watches, what firing actually means, and the response if the
  monitor message/runbook says. Skip muted/test monitors.
- **Dashboards** (`search_datadog_dashboards`) → `operations.md`: the 1-3 dashboards a
  responder should open first, with links.
- **Recurring alert patterns** (events/monitor history over ~90 days) → `history.md`:
  monitors that fire repeatedly, typical cause if discoverable.
- **Service topology** (traces/entities if available) → `codebase.md`: upstream/downstream
  dependencies observed in production, tagged `(inferred)`.

## Sentry

Via the `sentry-cli` skill when `tool: "sentry-cli"` (check auth: `sentry-cli info`), else
Sentry MCP. For each configured project:

- **Top recurring issues** (by event count, last ~90 days) → `operations.md`: error class,
  where it originates, whether it's accepted noise or actionable — check issue comments/
  status for the team's stance.
- **Chronic offenders** (old, high-count, unresolved) → `history.md`: long-lived error
  patterns and what keeps them alive.
- **Fragility signals** → `codebase.md`: files/transactions that dominate error volume —
  cross-reference the code hotspots from `learn-from-code`, tag `(inferred)`.

## Filtering discipline

Observability data is volume; knowledge is shape. No raw counts that rot ("1,243 events") —
record the pattern ("fires weekly during the nightly archival window"). One-off spikes are
not knowledge unless they produced a decision or a fix. Provenance:
`[source: datadog monitor "name"]`, `[source: sentry PROJECT-123]`. Update `INDEX.md` with
services/projects covered. If a tool is unreachable (unauthenticated, no MCP), report the
blocker and continue with the other.
