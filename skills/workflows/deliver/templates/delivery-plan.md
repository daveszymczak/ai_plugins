# Delivery state file

Format of `~/.cursor/state/ai-plugins/deliver/<project-dir-name>/<slug>.md`. Machine-local;
never staged. `deliver` reads it to resume and updates it after every step, commit, and
review round.

```markdown
# Delivery: <TICKET-ID or summary>

Status: planning | approved | building | verifying | ready-for-pr | delivered | blocked (<reason>)
Branch: <branch>
Target: <target branch>
Plan source: <path to the plan file, or "this file">
Ticket: <url or "none">

## Expected outcome
- <observable behavior a reviewer can check>

## Steps
- [x] 1. <title> | Done when: <check> | <short sha>
- [ ] 2. <title> | Done when: <check>
- [ ] Fix 1. <finding, file:line> | Done when: <check>

## Test plan
| # | Scenario | Kind | Result | Evidence |
|---|----------|------|--------|----------|
| 1 | <precondition, action, expected> | automated / manual | pass / fail / not verifiable / pending | <command + output, or reason> |

## Static analysis
<tool: command, exit code, findings in changed lines> | not configured

## Deferred findings
- <file:line> <finding> (from <reviewer focus>, step N)

## Rounds
Step reviews: <step N: rounds>
Branch reviews: <count>/3

## Log
- <date time> <event: approved, step N committed, round result, stop reason>
```
