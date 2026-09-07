---
name: chat
description: >-
  Team chat primitive: post messages and read/scan channels on Slack (slack-cli or Slack
  MCP) per project config, or no-op when the project has no chat. Model-invoked by
  workflows (implement, morning-routine, ship). Triggers on: post to slack, review request
  message, scan channels, check mentions, announce on chat.
---

# Chat

Adapter over Slack. Reads config keys: `chat.{type,post_tool,channel,monitor_channels,mention_user_id,language_note}`.

If `chat.type` is `"none"`, skip chat steps silently — don't ask the user about them.

**Posting always requires a confirmation gate**: show the exact message text and target
channel, wait for explicit approval. **DO NOT post without confirmation.**

## Posting (`chat.post_tool: "slack-cli"`)

Use the `slack-cli` skill / `bin/slack_message` from `$SLACK_CLI_DIR` (see the slack-cli
rule/skill for setup). Do not use Slack MCP send tools when the config says slack-cli —
posts must go through the CLI.

```bash
cd "$SLACK_CLI_DIR" && bin/slack_message "<channel>" "MESSAGE"
```

Message conventions:

- Slack mrkdwn: links as `<url|text>`, code in backticks.
- No em dashes.
- Honor `chat.language_note` (greeting style, language, tone) when composing. Vary
  greetings between posts; don't repeat the same opener every time.

## Reading / scanning

Prefer `bin/slack_fetch` (slack-cli) when available; Slack MCP read/search tools otherwise.

For each entry in `chat.monitor_channels` (`{name, id, lookback_hours}`), fetch recent
messages (~30) within the lookback window and surface:

- Direct mentions of `chat.mention_user_id`
- Errors/alerts (incident-looking messages)
- Questions addressed to the team that lack replies
- Announcements

## Common composed message: review request

Workflows ask for this after creating a PR/MR:

```
<greeting per language_note> please review <PR_URL|TICKET-ID Title-without-brackets>
```

Post to `chat.channel`. Confirm first, always.
