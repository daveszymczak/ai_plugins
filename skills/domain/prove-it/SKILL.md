---
name: prove-it
description: >-
  Evidence discipline: no code hunk, review finding, reply sentence, or PR claim without
  proof you gathered this session. Necessity and validity gates for code, a severity gate
  for findings, and a gather-draft-double-check-present pass for any text the user might
  post. Model-invoked by implement, review-followup, review-pr, and code-review, or
  directly. Triggers on: prove it, double check, verify claims, are you sure, proof table,
  verify before posting, verify before commit.
---

# Prove It

A claim without evidence is a guess. Do not commit, push, post, or present findings until
every claim has proof or is explicitly marked uncertain (and not presented as fact).

**If the user has to ask "did you double check?", this skill was skipped. Re-run it from
the gather step.**

## Evidence

Use the strongest that applies:

| Evidence | Proves | Example |
|----------|--------|---------|
| Read (full file at HEAD) | Current behavior, symbols, line numbers | Read `path/file` L40-90 at the PR head |
| Grep | Usage, absence, call chain | Grep the symbol across the repo |
| `git show <sha>` / `git rev-parse --verify` | "Fixed in X", "SHA exists" | `git show abc123 --stat` contains the change |
| `git log -S` | "Never shipped", "removed in" | `git log -S'<string>' -- path` |
| Upstream read | Cross-repo or cross-service contract | Read the producer on its default branch |
| Branch table | Which `if`/`else` arms can run | One row per condition and the input shape that reaches it |
| Command output | "Tests pass", "lint clean" | Only commands you actually ran this session |
| Tracker / PR CLI | Ticket scope, PR state, merged upstream | `pull-request` / `tracker` skills |

**Not evidence on its own:** memory, earlier conversation, a bot's comment text, a diff
hunk read without the full file, "probably", "should", "I think the other service does".

## A. Code: necessary and valid

**Necessity, before writing or keeping each hunk:**

1. Which acceptance criterion, decision, or reviewer thread requires it? None → don't add.
2. Every identifier, fallback, guard, default, or "this never happens" story cites a
   ticket, a decision, or a caller/schema you just read. No citation → you invented it;
   delete it and ask. Never pick a preferred key "plus a fallback".
3. Can this branch run, given the upstream contract and the callers? No input reaches it
   → delete it, don't defend it.
4. Does sibling code already do this? Yes → reuse.
5. If the diagnosis or upstream changed, grep for the old workaround and delete it.
   Partial cleanup is a bug.

**Validity, after writing:**

```
- [ ] Read every changed file in full at HEAD, not hunks
- [ ] Trace each new or changed method: every return value (including nil) to every caller
- [ ] Grep changed symbols: no dead callers, orphaned tests, or stubs of shapes nobody produces
- [ ] Consuming another service's result: read the producer on its default branch, fill a branch table
- [ ] Lint / typecheck / tests: cite only commands you ran
```

**Implementation proof table** (show before commit when a workflow asks for it):

| Change | Why necessary | Reachable / valid | Verified by |
|--------|---------------|-------------------|-------------|
| `<hunk>` | ticket AC / thread | ✅ or ❌ | Read / grep / branch table / test run |

Any ❌ → fix or delete before committing.

## B. Findings: proof per finding

Applies to self-review and to reviewing someone else's change.

```
- [ ] Read the full file at the reviewed HEAD for each cited location; line numbers match
- [ ] Concrete failure mode for every blocker (data loss, double charge, infinite retry, security hole, CI break)
- [ ] "Missing X" / "no test for X" proven by grep and read, not assumed
- [ ] "Dead code" proven by a branch table or by grep showing no caller
- [ ] Parity or history claims backed by grep or git log, else Open question
```

**Severity gate:** a blocker or must-fix without proof becomes an Open question or is
dropped. Uncertain is never a blocker.

```markdown
### Finding verification
| ID | Severity | Claim | Proof |
|----|----------|-------|-------|
| F1 | P0 | <claim> | <read/grep/branch table> |
| Q1 | Open | <claim> | ⚠️ <what would settle it> |
```

## C. Prepared text: gather, draft, double-check, present

For anything the user might post or act on: review replies, review comments, triage
summaries, commit messages, PR descriptions, chat messages, "you should reply with...".

1. **Gather.** Read the cited code at the relevant HEAD (`git show "<remote>/<branch>:path"`
   after a fetch, with the remote the branch tracks; not the default branch, not memory). Grep every symbol you will name. Open any link the
   other person sent and confirm it describes the same thing. Read the ticket for scope.
2. **Draft.** One draft per thread or item. Only the claims the item needs.
3. **Double-check.** Split each draft into sentences and give each factual sentence a
   proof row. For each one ask: does it exist at HEAD? Is "always/never/only/same as"
   proven, or should it be softened? Is runtime truth kept apart from a schema choice? If
   the other person is right, does the reply say so first? Redraft anything that fails.
4. **Present in this order:** the verification table first, the drafts second. Never the
   other way round.

```markdown
### Reply verification
| Item | Sentence / claim | Proof | Pass? |
|------|------------------|-------|-------|

### Reply drafts
- <item>: ...
```

Any ❌ → rewrite the sentence or fix the code before the user sees it. ⚠️ = qualified
wording the user must approve. Posting still requires explicit confirmation of the exact
text.

## D. When you cannot prove it

1. Do not state it as fact. Use an Open question or "I haven't confirmed ...".
2. Do not commit "defensive, just in case" code without a ticket, reviewer ask, or repro.
3. Do not argue an unproven contract in prose; read upstream and simplify the code instead.
4. Tell the user what you couldn't verify and which read, grep, or command would settle it.
