---
description: Prints measured token savings from kerrigan's compression scripts as-is — a status check, no model call. Use when the user asks how much this plugin's economy tooling has actually saved, not just how it's designed to save tokens.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`).

1. Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-savings-report.sh` — it aggregates
   `TOKEN_SAVINGS_LOG.md` (appended automatically by `kerrigan-skeleton.sh`,
   `kerrigan-search-compress.sh`, and `kerrigan-bash-compress.sh` whenever one of them actually
   compresses something) into per-script and total before/after token estimates.
2. Print it to the user as-is — it's already the report. Don't re-narrate the numbers into prose,
   don't editorialize about whether the savings are "good."
3. If the log is empty, say so plainly (the script already prints why) — don't fabricate a number
   or claim savings that haven't happened yet on this project.

These are measured estimates (chars/4 heuristic against actual runs), not projections — see
`${CLAUDE_PLUGIN_ROOT}/reference/token-economy-prior-art.md` for the method and its limits. Keep
responses terse (see `${CLAUDE_PLUGIN_ROOT}/reference/writing-style.md`).
