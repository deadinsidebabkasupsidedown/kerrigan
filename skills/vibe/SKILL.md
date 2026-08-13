---
description: Autonomous meta-orchestrator chaining research -> mvp -> decompose -> spawn -> audit to take an abstract idea to 100% build-ready, without spawning the execution swarm itself. Use when the user wants a raw idea driven end to end to buildable.
user-invocable: true
argument-hint: "<idea>"
---

The autonomous meta-orchestrator: takes an abstract idea all the way to 100% build-ready, chaining
`research → mvp → decompose → spawn → audit` under the hood so the user doesn't have to invoke each
stage by hand. Stops at build-ready — it does not spawn the execution swarm itself; that's still
`/kerrigan:orchestrate`'s explicit, confirmed-before-spawning job (see its step 3), kept separate
on purpose since swarms are expensive and touch real code.

1. **Ground it, if it needs grounding.** If the idea isn't already anchored in existing vision/prior
   art, run `/kerrigan:research` on it first. This inherits `research`'s own step 1 clarify-if-
   unclear gate — vibe doesn't skip that just because it's chaining commands; a swarm run is still
   expensive to waste on the wrong question. Skip this stage if the idea is already well-grounded
   (a clear extension of something in `docs/vision/` or `docs/ROADMAP.md`).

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
