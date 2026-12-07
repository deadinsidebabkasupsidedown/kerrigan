---
description: Rebuilds the agent roster from its actual competencies (not its current names) via a tag cloud extracted mechanically across every current agent. Use when the user wants the roster rebuilt from scratch based on real competencies rather than nudged.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Rebuilds the agent roster from its actual competencies rather than its current names — the
aggressive sibling of `/kerrigan:regroup` (which only nudges descriptions; this can restructure
the roster itself).

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Extract tags mechanically first, no model call.** Run `Grep`/`Bash` (e.g. `grep -A2
   '^description:' .claude/agents/*.md`) over the roster to pull each file's `name` and
   `description` frontmatter line — that's the only part with real tag content, and it's a
   mechanical extraction, not a judgment call. Pass just that compact per-role tag list (not the
   full file bodies) into step 2's clustering pass.
2. Cluster tags across the whole roster: two or more roles sharing a dense cluster flag a merge
   candidate; one role whose tags span clearly disjoint clusters flags a split candidate (hand
   that one straight to `/kerrigan:divide`'s fission format rather than duplicating its logic).
3. Propose the restructuring plan. Same rule as `regroup` step 3: apply pure wording/scope fixes
   directly; anything that removes, merges, or renames a role is surfaced to the user, never
   applied unilaterally.
4. Refresh `ROLE_MATRIX.yaml` if the user approves changes.
5. Report tersely: tag clusters found, merge/split candidates, what got applied vs. flagged.
