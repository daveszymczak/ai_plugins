# housecall-web MR Description Template

Replace all `{{VARIABLES}}` before use.

## Template

```markdown
### Description

[Jira ticket](https://housecall.atlassian.net/browse/{{TICKET_ID}})

{{ONE_SENTENCE_DESCRIPTION}}

### Rollout

The current housecall-web [deployment process](https://housecall.atlassian.net/wiki/spaces/ENG/pages/1901822149/Housecall+Deployment+Procedure)

#### Feature flags and rollback strategy

{{FEATURE_FLAG_INFO}}

#### Monitoring

{{MONITORING_INFO}}

Include linked Datadog monitor/Sentry alert where applicable — required for CAB prereview
(not "we'll watch logs"). State abort condition and who monitors during rollout.

#### Migration details

{{MIGRATION_INFO}}

### Testing

- [ ] Unit tested (rspec or jest)
- [ ] Tested on [localhost](http://localhost:3000/app/dashboard)
- [ ] Tested on [staging](https://pro.housecallpro-staging.com/app/dashboard)
  - [ ] Cannot be tested on [staging](https://pro.housecallpro-staging.com/app/dashboard)

#### Preprod testing

- [ ] The MR does not require manual regression testing on preprod during release

#### Testing steps

{{TESTING_STEPS}}

### Author's Checklist

- [ ] I have performed a self-review of my own code
- [ ] This code was written for other people [#clean-code](https://gist.github.com/wojteklu/73c6914cc446146b8b533c0988cf8d29)
- [ ] I'm aware how to protect sensitive data (see the [guide](https://housecall.atlassian.net/wiki/spaces/FW/pages/2978513051/Identifying+and+Masking+Sensitive+Data+in+HousecallWeb+for+FullStory+Recordings))


Closes {{TICKET_ID}}
```

## Checkboxes

Check (`[x]`) only items actually true for this MR: "Unit tested" only if tests were
written/updated and ran green in this session; "Tested on localhost"/"staging" only if
that testing happened; self-review only after the `code-review` checklist actually ran.
Leave everything else unchecked — never pre-check.

## Variables

### {{TICKET_ID}}
Jira issue key extracted from branch name (e.g. `ACT-3852`).

### {{ONE_SENTENCE_DESCRIPTION}}
Synthesized from Jira ticket description + commit messages.
- Format: "This PR [verb] X to [achieve] Y"
- 1-2 sentences max
- NO file lists, NO code details, business value only
- Verbs: adds, fixes, updates, implements, refactors, removes

### {{FEATURE_FLAG_INFO}}
- Amplitude: `[Flag: \`flag_name\`](https://app.amplitude.com/analytics/housecall/search?query=flag_name&type=flag)`
- BetaFeature: `BetaFeature: \`FLAG_NAME\` — manual DB toggle or rake task required`
- None: `N/A`

### {{MONITORING_INFO}}
- Dashboard link or description of monitoring approach
- For backend-only with no specific dashboard: `Monitoring to be added based on implemented metrics.`
- None needed: `N/A`

### {{MIGRATION_INFO}}
- Schema: include `bundle exec rails db:migrate:up:writer VERSION=TIMESTAMP` command
- Data: `⚠️ Data migration — coordinate with Data Engineering`
- None: `N/A`

### {{TESTING_STEPS}}
Shell/IRB script (preferred) or bullet points. See the `implement` skill "Testing Steps" section.
