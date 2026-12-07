---
description: Reconciles this plugin's own behavior against every other installed skill, marking capability that's redundant with one of them. Use when the user wants the roster or this plugin's routing reconciled against other installed skills.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Reconciles this plugin's own behavior against the *other* skills installed in the project, so it
stops covering ground something else already owns more specifically.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. Enumerate other installed skills (everything under `.claude/skills/` and every other installed
   plugin besides this one) — read each one's own frontmatter `description` only, not its full
   body; that's their scope, not this command's business.
2. For each of this plugin's own routing behaviors (e.g. UI/design work routing to a generic role),
   check whether another skill already claims that ground more specifically (e.g. a dedicated
   design skill). Where one does, that's redundant capability to route around, not a gap to fill.
3. Write `<state>/SKILL_TRAITS.md` (gitignored): one line per trait/behavior, status
   `active` / `redundant-with-<skill>` / `dormant`, one-line reason.
4. `decompose`/`orchestrate`/`delegate` consult this the same way they consult
   `COMPETENCY_GRAPH.yaml` (see `${CLAUDE_PLUGIN_ROOT}/reference/roster-management.md`): before
   routing a task to a generic role, check for a `redundant-with-X` entry and prefer invoking that
   skill directly.
5. Report tersely: what's marked redundant and with what, what's active.
