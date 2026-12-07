---
description: Prints the current pending-work backlog as-is — a status check, no model call. Use when the user asks "what's left" or wants the backlog reviewed.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`).

**Kanban only.** If `kerrigan-config-check.sh workflow` says `plain` (`${CLAUDE_PLUGIN_ROOT}/reference/modes.md`), say kanban is off and offer to turn it on via `/kerrigan:config`; stop unless the user says to go ahead.

1. Read `<state>/BACKLOG.md`, where `<state>` is what `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-config-check.sh state_dir` prints.
2. Print it to the user as-is (it's already the summary — don't re-expand it into prose, don't
   re-fetch ROADMAP.md/PROJECT_PLAN.md to cross-check unless the user asks for detail on a
   specific line).
3. If the user asks for more on one item, only then pull the relevant section from
   `docs/ROADMAP.md`, `PROJECT_PLAN.md`, or the referenced ADR/vision doc.

Keep responses terse (see `${CLAUDE_PLUGIN_ROOT}/reference/writing-style.md`) — this is a
status-check command, not a report.
