---
description: Rebalances the agent-roster competency matrix against the latest helicopter snapshot — catches roles that drifted out of sync with what the project actually needs. Use when the user wants the roster reconciled/rebalanced. Requires helicopter to have run at least once.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

**Kanban only.** If `kerrigan-config-check.sh workflow` says `plain` (`${CLAUDE_PLUGIN_ROOT}/reference/modes.md`), say kanban is off and offer to turn it on via `/kerrigan:config`; stop unless the user says to go ahead.

Rebalances the agent-roster competency matrix against the latest `/kerrigan:helicopter` snapshot —
catches roles that drifted out of sync with what the project actually needs right now.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Precondition.** Requires `ROLE_MATRIX.yaml` and `TASK_MAP.yaml` to exist. If either is missing
   or looks stale (check its snapshot date against recent `BACKLOG.md`/git activity — more than a
   handful of shipped/changed items since the last snapshot is stale), say so and offer to run
   `/kerrigan:helicopter` first rather than regrouping against outdated data.

2. **Dispatch without `COMPETENCY_GRAPH.yaml` — read it lazily, not up front.** Send
   `product-manager` (foreground) `ROLE_MATRIX.yaml`, `TASK_MAP.yaml`, and every
   `.claude/agents/*.md` description in full. `COMPETENCY_GRAPH.yaml` is deliberately left out of
   this initial payload — same discipline as the consultation rule in
   `${CLAUDE_PLUGIN_ROOT}/reference/roster-management.md`: it's only relevant to the specific
   mismatch it's for, not to every regroup pass. Ask it to identify concrete mismatches, not vague
   dissatisfaction:
   - A role is meaningfully over- or under-loaded relative to the current backlog reality.
   - A role's written description no longer matches what it's actually being asked to do (the
     project moved on, the description didn't).
   - A `spawn`d role turned out redundant with an existing one, or an existing role's scope grew
     to where it should be split (candidate for `/kerrigan:divide`).
   - A backlog cluster in `TASK_MAP.yaml` has no role that clearly owns it.

2a. **Only if step 2 actually surfaces a split candidate**, open `COMPETENCY_GRAPH.yaml` (if it
    exists) at that point to check whether a fission entry already covers the role in question —
    that determines whether the recommendation in step 3 is "run `/kerrigan:divide <role>`" (no
    entry yet) or "the split candidates are already written, ready to spawn from" (entry exists).
    Every other regroup run never touches this file at all.

2b. **Tiers from real usage.** If `TASK_USAGE.md` and `DELEGATE_LOG.md` exist, list roles whose
   tasks mostly escalated (`haiku->sonnet` in the route column) — raise their default tier — and
   `sonnet` roles that always passed the done gate first time — candidates for `haiku`
   (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). Flag, don't apply.

3. **Apply what's safe to apply automatically; flag the rest.** Wording/scope-drift fixes to an
   existing `.claude/agents/*.md` description (the role still exists, its written brief just
   needs updating to match reality) — apply directly. Anything that would **remove, merge, or
   fundamentally redefine** a role is not regroup's call to make unilaterally — surface it to the
   user as a recommendation instead of applying it. Refresh `ROLE_MATRIX.yaml` to reflect whatever
   was actually applied.

4. Report tersely: which agent files got updated and why (one line each), what got flagged for
   the user instead, and whether `ROLE_MATRIX.yaml` was refreshed.
