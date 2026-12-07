---
description: Writes the lazily-consulted role-fission graph — for a role whose competency is too broad or too expensive for a narrow task, what finer-grained sub-roles it could split into. Use when the user asks to split a role, or another command flags a split candidate.
user-invocable: true
argument-hint: "[role]"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Writes the **lazily-consulted** role-fission graph: for a role whose stated competency is too
broad or too expensive for a specific narrow task, what finer-grained (and often cheaper) sub-
roles it could split into. This is not part of normal routing — `decompose`/`orchestrate` only
open `COMPETENCY_GRAPH.yaml` when the current roster genuinely doesn't fit, or when economizing is
explicitly worth it (see `${CLAUDE_PLUGIN_ROOT}/reference/roster-management.md` for the exact
trigger). Keeping it separate is the point: routing stays cheap and fast for the common case, and
this detail exists without being loaded into every decision.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Target**: one named existing role (base or spawned), or — if none given — every role currently
   in `.claude/agents/*.md`.

2. For each targeted role, reason about real fission candidates, not padding: narrower
   competencies genuinely nested inside its current scope that would be worth splitting off as an
   independent sub-agent for a specific narrow task — either because the broad role is
   over-qualified (a cheaper model could do this narrow slice) or because running two narrow
   specialists in parallel beats one generalist serializing the work. A role with no honest
   fission candidates gets no entry — don't invent one to fill space.

3. **Write/update `<state>/COMPETENCY_GRAPH.yaml`** (create if missing) as flat YAML,
   not Markdown sections — this file is only ever machine-consulted (step 2a of `regroup`, the
   consultation rule in `reference/roster-management.md`), never read by a human as a report, so
   there's no reason to pay Markdown's prose/table overhead on either the write or the lazy re-read:
   ```yaml
   dev-linear:
     - id: messenger-css
       competency: "narrow CSS/layout fixes confined to apps/web/src/pages/messenger/"
       model: haiku
       trigger: "task touches only apps/web/src/pages/messenger/ and nothing else in the frontend"
     - id: parallel-linear-batch
       competency: "same narrow well-specified pattern repeated across independent files"
       model: sonnet
       trigger: "three or more narrow dev-linear tasks could run in parallel instead of one
         serialized pass"
   ```
   One top-level key per role with a fission entry; a role with no honest fission candidates gets
   no key at all. Each candidate split: a short `id`, the narrower `competency` in one sentence, a
   suggested `model` tier, and a `trigger` restated concretely for this specific split.

4. Report tersely: which roles got fission entries, how many candidate splits each.
