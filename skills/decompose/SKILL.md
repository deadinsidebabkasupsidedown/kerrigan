---
description: Breaks one large/ambiguous task into a strict JSON pool of atomic agent-ready steps, or — if it's a business decision — a questionnaire for the user. Use when the user wants a big task broken down, or a single backlog line clarified into concrete steps.
user-invocable: true
argument-hint: "<item or free-text task>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Turns one large/ambiguous task into either a set of short atomic agent-ready steps, or — if it's
actually a business decision rather than an engineering one — a questionnaire for the user.
`/kerrigan:orchestrate` calls this internally for free-text descriptions (its step 2); it's also
usable standalone against any single backlog line or ad-hoc idea.

This is not `/kerrigan:clarify`. That skill is for a request whose *specifics* are unstated
("paint the button" — which button, what color); this step's questionnaire is for a task whose
specifics are clear but whose *direction* hinges on a decision only the user can make (a
product/priority/scope call). A vague ad-hoc task should usually pass through `clarify` before it
ever reaches `decompose`.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. Dispatch `product-manager` (foreground) with the task text plus the same doc set `/kerrigan:audit`
   step 1 uses (`ROADMAP.md`, `PROJECT_PLAN.md`, `docs/vision/`, relevant ADRs). Ask it to decide: is
   there enough grounding (product vision + prior decisions already on record) to break this into
   concrete engineering steps, or does it hinge on a call only the user can make?

2. **If decomposable** → produce a strict JSON array of atomic subtasks, not free prose — this is
   exactly what feeds `orchestrate`'s task pool (its step 2), so a fixed machine-parseable shape
   means `orchestrate` never has to re-parse loose numbered-list prose to find the fields it needs:
   ```json
   [
     {"id": "T1", "title": "short imperative title", "role": "dev-linear",
      "description": "what X actually is, self-contained, no 'per the backlog'",
      "files_hint": ["apps/web/src/pages/messenger/thread.rs"],
      "project": "ad", "rules": ["SPEC", "BE", "API"]}
   ]
   ```
   `project` is the `PROJECT_MAP.yaml` path (`.` in single mode); `rules` are the rule prefixes or
   IDs the step must follow (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). When the project
   works spec-first, the first steps of a behavior change are "write spec" and "human approves
   spec" (role `[OPERATOR]` for the approval), and tests come before code.
   Each entry should be completable by a single agent in one pass — roughly one file/module, one
   clear behavior, independently verifiable. `role` is tagged from the current roster: it starts
   with `dev-linear` / `dev-rnd` / `ux-designer` / `project-researcher` / `product-manager` (see
   `orchestrate` step 4 for the selection heuristic) but is not capped at these five — check
   `.claude/agents/*.md` for what `spawn` has added since. If nothing in the current roster fits, or
   the task is narrow/high-volume enough that economizing is worth it, consult
   `COMPETENCY_GRAPH.yaml` (see `${CLAUDE_PLUGIN_ROOT}/reference/roster-management.md`) before
   defaulting to the closest broad role. This shape is fixed regardless of caller — standalone or
   via `orchestrate`.

3. **If business-blocked** → do not invent an engineering plan for a decision that hasn't been
   made. Produce a short questionnaire: the specific open questions, framed so the user can answer
   them (concrete options where they exist, not "what should we do about X" in the abstract). Ask
   via `AskUserQuestion` when it's ≤4 clear options across ≤4 questions; otherwise ask
   conversationally. If the task traces back to a `BACKLOG.md` line that isn't already tagged
   `[OPERATOR]`, tag it now (see `/kerrigan:audit`).

4. If the user answers the questionnaire with an actual decision, that's new grounding — offer to
   re-run step 1 immediately so the task can move from questionnaire to atomic steps in the same
   turn, rather than leaving it stuck.
