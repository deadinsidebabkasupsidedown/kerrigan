---
description: Scopes a fed-in feature description down to a minimal viable configuration plus a brief post-MVP roadmap. Use when the user wants a feature scoped to its minimal shippable core.
user-invocable: true
argument-hint: "<feature description>"
---

Takes a fed-in text description of a feature and scopes it down to a minimal viable
configuration, plus a brief roadmap for what comes after. Not a full decompose — the output is a
scope decision and a short staged outline, not an atomic task list (run `/kerrigan:decompose`
afterward on whatever the MVP scope turns out to be, if it's ready to build).

1. **Filter the context before dispatching — mvp needs less than `decompose`/`audit` do.** Scoping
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

2. Check the cut against standing non-goals (`docs/ROADMAP.md`'s Non-goals table, `PRODUCT.md` if
   the project has one) the same way `audit`/`decompose` do — an MVP that quietly assumes a
   permanent non-goal (e.g. payments) is a plan for something that isn't happening, not an MVP.

3. Write the result to `docs/design/<slug>-mvp.md`, matching the project's concept-doc convention
   (see `/kerrigan:research` step 2's doc-type framework): `# <Feature> — MVP`, `**Дата:**`,
   `**Статус:** MVP scope, не начато`, `## Минимальная жизнеспособная конфигурация` (in/out,
   explicit), `## Роадмап после MVP` (staged, terse).

4. Report tersely: path written, one-line MVP summary, stage count in the roadmap.
