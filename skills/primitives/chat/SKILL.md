---
name: chat
description: >-
  Team chat primitive: post messages and read/scan channels on Slack (slack-cli or Slack
  MCP) per project config, or no-op when the project has no chat. Model-invoked by
  workflows (implement, morning-routine, ship). Triggers on: post to slack, review request
  message, scan channels, check mentions, announce on chat.
---

# Chat

Adapter over Slack. Reads config keys: `chat.{type,post_tool,channel,monitor_channels,mention_user_id,language_note,writing_doc}`.

If `chat.type` is `"none"`, skip chat steps silently — don't ask the user about them.

**No guessing.**

- **Channel:** resolve the target to exactly one channel (name and ID) and show both at
  the confirmation gate. Pass it in whichever form the tool's help says it accepts. A name
  that resolves to nothing or to several channels → ask.
- **People:** attribute a message, mention someone, or say who owns something only from
  a user ID resolved to a profile. Never infer identity from a display name or from
  context.
- **Tool:** use only the tool `chat.post_tool` names. If it is not installed or not
  configured (missing directory, env var, or auth), stop and say what is missing; never
  switch to another tool silently.
- **Coverage:** say what was actually read (channels, time span, message count). A scan
  that did not reach the start of its lookback window is incomplete, and "nothing new" is
  only said after a complete scan.

**Posting always requires a confirmation gate**: show the exact message text and target
channel, wait for explicit approval. **DO NOT post without confirmation.**

The text arrives finished from the calling workflow, which owns voice and fact-checking.
This skill does not rewrite it. It refuses to post text that still has placeholders
(`<...>`, `{{...}}`, `TODO`), Markdown links instead of Slack `<url|text>` links, or a
channel it could not resolve.

## Posting (`chat.post_tool: "slack-cli"`)

Use `bin/slack_message` from `$SLACK_CLI_DIR`. Do not use Slack MCP send tools when the
config says slack-cli — posts must go through the CLI. If `$SLACK_CLI_DIR` is unset or the
script is missing, stop and report it.

```bash
test -x "$SLACK_CLI_DIR/bin/slack_message" || echo "slack-cli not available"
cd "$SLACK_CLI_DIR" && bin/slack_message "<channel>" "MESSAGE"
```

After posting, report the message permalink or timestamp the tool returned. No permalink
or timestamp = not confirmed as posted; say so.

## Reading / scanning

Prefer `bin/slack_fetch` (slack-cli) when available; Slack MCP read/search tools otherwise.

For each entry in `chat.monitor_channels` (`{name, id, lookback_hours}`), fetch messages
back to the start of the lookback window, paging until the oldest fetched message is older
than the window (a fixed count such as 30 can stop short on a busy channel). Surface:

- Direct mentions of `chat.mention_user_id` (match the ID, not the name)
- Messages that look like errors/alerts: quote them and label them "looks like an alert";
  do not state that an incident happened
- Questions addressed to the team: say "no replies" only after fetching the thread
- Announcements

Each item carries its permalink so the user can check it.

## Thread replies (`slack-cli`)

Read a thread and reply in it with `slack_cli.rb` in `$SLACK_CLI_DIR` (same credentials
as `bin/slack_message`):

```bash
cd "$SLACK_CLI_DIR"
bundle exec ruby slack_cli.rb thread '<slack_thread_url>'
bundle exec ruby slack_cli.rb reply '<slack_thread_url>' 'MESSAGE'
```

Same confirmation gate and checks as posting. Report the reply's timestamp or permalink.
