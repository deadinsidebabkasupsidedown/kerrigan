---
description: Autonomous meta-orchestrator chaining research -> mvp -> decompose -> spawn -> audit to take an abstract idea to 100% build-ready, without spawning the execution swarm itself. Use when the user wants a raw idea driven end to end to buildable.
user-invocable: true
argument-hint: "<idea>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

The autonomous meta-orchestrator: takes an abstract idea all the way to 100% build-ready, chaining
`research → mvp → decompose → spawn → audit` under the hood so the user doesn't have to invoke each
stage by hand. Stops at build-ready — it does not spawn the execution swarm itself; that's still
`/kerrigan:orchestrate`'s explicit, confirmed-before-spawning job (see its step 3), kept separate
on purpose since swarms are expensive and touch real code.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Clarify, then ground, if either is needed — two different problems.** First: is the idea
   itself concrete, independent of whether it's grounded in existing vision? Per
   `${CLAUDE_PLUGIN_ROOT}/reference/clarify-first.md`, an idea can be perfectly well-grounded and
   still be vaguely worded — "improve the marketplace" fits an existing vision doc without saying
   what to actually build. Run `/kerrigan:clarify` on it first if so; skip when the idea already
   names something concrete enough for `mvp` to scope. Second, separately: if the (now-concrete)
   idea isn't already anchored in existing vision/prior art, run `/kerrigan:research` on it. This
   inherits `research`'s own step 1 clarify-if-unclear gate — vibe doesn't skip that just because
   it's chaining commands; a swarm run further down the chain is still expensive to have started
   from the wrong question. Skip this second stage if the idea is already well-grounded (a clear
   extension of something in `docs/vision/` or `docs/ROADMAP.md`).

2. **Scope it.** Run `/kerrigan:mvp` on the (now-grounded) idea to produce a minimal viable
   configuration and a short post-MVP roadmap.

3. **Break it down.** Run `/kerrigan:decompose` on the MVP scope. If it returns atomic JSON steps,
   continue. If it returns a questionnaire (business-blocked), **stop and surface it to the user** —
   vibe cannot manufacture a decision that isn't its to make, same constraint `decompose` itself
   states in its step 3.

4. **Fill roster gaps.** If any atomic step's `role` doesn't match a current `.claude/agents/*.md`
   entry (and no `COMPETENCY_GRAPH.yaml` split covers it either), run `/kerrigan:spawn` for that
   role before finalizing the step list.

5. **Fold it into the backlog.** Add the atomic steps to `BACKLOG.md`'s `NOW` section (tagged
   `[AGENT]`/`[OPERATOR]` per `audit`'s criteria), then run `/kerrigan:audit` once to normalize
   ordering, tags, and the Operator Summary — this is the "100% ready to build" checkpoint: from
   here, `/kerrigan:orchestrate` (or `delegate`, for a single step) can execute directly.

6. Report tersely: the chain actually executed (skipped stages named as skipped, not silently
   omitted), what got written at each stage, and that the result is now visible to `orchestrate`.
   Do not execute the build — that confirmation is `orchestrate`'s to ask for, not vibe's to assume.
