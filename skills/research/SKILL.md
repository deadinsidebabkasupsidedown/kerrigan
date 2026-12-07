---
description: Spawns a small swarm of research angles on one topic and writes the result up as a vision, concept, or research doc. Use when the user wants a topic researched.
user-invocable: true
argument-hint: "<topic>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Spawns a small swarm of research angles on one topic and writes the result up as a vision,
concept, or research doc — matching the conventions already used in `docs/vision/`, `docs/design/`,
and `docs/research/`.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Clarify if the topic is unclear.** If it's too broad, multi-directional, or it's ambiguous
   what decision the research is meant to inform, ask leading questions before spawning anything
   — `AskUserQuestion` if it boils down to ≤4 questions with ≤4 options each, conversationally
   otherwise. Don't guess scope for a vague topic; a swarm run is expensive to waste on the wrong
   question.

2. **Pick the doc type and target path up front** — this frames every researcher's brief:
   - **Vision** — product-direction/principles/non-goals level, not already covered by an existing
     `docs/vision/*.md` → target `docs/vision/<slug>.md`; add a row to `docs/vision/README.md`'s
     "Карта документов" table once written.
   - **Concept** — one feature's shape, concrete enough to specify but not yet ADR-worthy →
     target `docs/design/<slug>.md`.
   - **Research** — open questions/option-space to investigate before any decision can be made
     (the common case — see the existing files under `docs/research/`) → target
     `docs/research/<slug>.md`.
   If genuinely unsure which bucket fits, fold that into step 1's questions rather than guessing.
   Match the header convention already used across `docs/research/*.md`: `# Title`, then
   `**Дата:**`, `**Статус:**`, `**Vision:**` (link the relevant vision doc if one exists),
   `**Смежные:**` (related doc links), a `---`, then sectioned body content, and a sources list
   for anything pulled from the web.

3. **Spawn only the research angles this topic actually needs** — not a fixed roster:
   - Technical feasibility / prior art → `project-researcher` (or `dev-rnd` if it's more
     "can this be built" than "what exists")
   - Market/competitor landscape → `project-researcher`
   - Legal/regulatory/compliance → `project-researcher`
   - UX/user-need angle → `ux-designer`
   - Business/monetization/prioritization angle → `product-manager`
   A narrow technical topic might need one agent; a phase-9-scale topic might need four. One
   message, one `Agent` call per angle, `run_in_background: true`. Instruct every one of them
   explicitly: **return findings as your final message text — do not write any files.** The swarm
   investigates; it doesn't author the doc. That's what keeps multiple angles from racing to edit
   the same file.

4. **Wait for every angle, then synthesize once.** Do not fabricate or predict any angle's
   findings before its completion notification actually arrives. Once all have reported back,
   write the single target doc yourself, following the header convention from step 2 and citing
   sources the way existing research docs do. If angles genuinely contradict each other, that's
   real judgment work — dispatch one more `product-manager` pass to reconcile rather than silently
   picking one.

5. **Wire it into navigation.** Vision docs get their row added to `docs/vision/README.md` (see
   step 2). Everything else: leave cross-doc navigation to `/kerrigan:summarize` — don't
   hand-maintain a second index.

6. **Log tersely, via script.** Call
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-log.sh research "<topic>" "<doc type + path>" "<angles
   used>" "<duration>"` — same mechanical-append discipline as `delegate` step 6, no prose, no
   reasoning dump, and no fabricated token/cost figures.
