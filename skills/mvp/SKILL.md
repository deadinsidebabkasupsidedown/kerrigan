---
description: Scopes a fed-in feature description down to a minimal viable configuration plus a brief post-MVP roadmap. Use when the user wants a feature scoped to its minimal shippable core.
user-invocable: true
argument-hint: "<feature description>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Takes a fed-in text description of a feature and scopes it down to a minimal viable
configuration, plus a brief roadmap for what comes after. Not a full decompose — the output is a
scope decision and a short staged outline, not an atomic task list (run `/kerrigan:decompose`
afterward on whatever the MVP scope turns out to be, if it's ready to build).

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Apply the clarify gate before dispatching anything.** Per
   `${CLAUDE_PLUGIN_ROOT}/reference/clarify-first.md`: a feature description like "make the
   marketplace better" doesn't give `product-manager` a real target to cut down to a minimal
   slice — it'll either invent a scope or produce something too vague to build against. Run
   `/kerrigan:clarify` on the description first if it doesn't already name a concrete feature/
   outcome; skip when it does (naming the feature is enough here — `mvp`'s own job is scoping it,
   not further clarifying it).

2. **Filter the context before dispatching — mvp needs less than `decompose`/`audit` do.** Scoping
   a feature down only needs to know what's permanently off the table and what's already
   committed next, not the whole roadmap/vision corpus:
   - `docs/ROADMAP.md`'s **Non-goals table only** (not the phase tables, not the full file).
   - `PROJECT_PLAN.md`'s **`## Next` section only**.
   - `docs/vision/` and relevant ADRs: pointers (paths + one-line purpose), not content — read a
     specific one in full only if the feature description explicitly names or clearly intersects
     it (e.g. the feature is squarely inside an existing vision doc's territory).
   Dispatch `product-manager` (foreground) with the feature description plus that filtered set. Ask
   it for two things, held to a hard line between them:
   - **Minimal viable configuration**: the smallest slice that's actually coherent and useful on
     its own — not "everything except the hard part," a real shippable core. State explicitly what
     is *in* and what is deliberately cut, and why each cut thing is safe to defer (not just
     "later").
   - **Roadmap after MVP**: a short staged outline, 3-5 stages, terse — each stage is what the MVP
     grows into next, not a full spec. This is direction, not a commitment; `decompose` is what
     turns an approved stage into real engineering steps when its turn comes.

3. Check the cut against standing non-goals (`docs/ROADMAP.md`'s Non-goals table, `PRODUCT.md` if
   the project has one) the same way `audit`/`decompose` do — an MVP that quietly assumes a
   permanent non-goal (e.g. payments) is a plan for something that isn't happening, not an MVP.

4. Write the result to `docs/design/<slug>-mvp.md`, matching the project's concept-doc convention
   (see `/kerrigan:research` step 2's doc-type framework): `# <Feature> — MVP`, `**Дата:**`,
   `**Статус:** MVP scope, не начато`, `## Минимальная жизнеспособная конфигурация` (in/out,
   explicit), `## Роадмап после MVP` (staged, terse).

5. Report tersely: path written, one-line MVP summary, stage count in the roadmap.
