---
description: "Self-review the current branch before a PR: full diff vs base, proven findings, project review bar"
---

# /review-branch

Load and follow the skill at `~/.cursor/skills/code-review/SKILL.md` on the current
branch of the repo you are in.

Text after the command is optional: a base branch to diff against, or "uncommitted" to
review only uncommitted changes. Without it, resolve the base as the skill describes.

Report findings only. Do not fix, commit, or push unless the user asks after the review.
