---
description: Use before starting a change/build task whose "done" state isn't concrete yet — e.g. "paint the button", "make the dashboard better", "add tests for foo.py" with no specifics. Not for requests that already name a concrete target/value, and not for exploratory requests ("what would you improve here?", "how does X work?") — those proceed as-is. Runs a fast local cache check first (no model call) for a previously-clarified task shape and reuses its question set; otherwise derives a minimal (2-4 question) set, asks via AskUserQuestion, and saves it for reuse next time.
argument-hint: "<task text>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Turns a vague change/build request into a small, concrete, checkable acceptance criterion before
any action — see `${CLAUDE_PLUGIN_ROOT}/reference/clarify-first.md` for why this gate exists and
where it doesn't apply (exploratory requests, requests that already name a concrete target). This
is the single judgment call in this skill; everything after it is mechanical.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Decide if this even applies.** If the incoming request already names a concrete target and a
   checkable done-state (a specific file/element, a specific value, a test case, a screenshot to
   match), skip straight to doing the task — this skill's entire cost should be zero for the
   common well-specified case. If the request is exploratory rather than a change to make, also
   skip. Only continue past this point for a genuine change/build request that's still vague.

2. **Check the cache before deriving anything, no model call.** Run
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-ac-lookup.sh "<the request, verbatim>"` — it normalizes
   the request into significant words and compares against every task-type keyword set already
   recorded in `AC_INDEX.md`, printing `MATCH <slug> <path> score=N`, `NO_MATCH`, and always a
   final `COUNT=N` (total recorded task types — see step 5).

3. **On `MATCH`**: read `${CLAUDE_PLUGIN_ROOT}/<path>`'s `## Question template` section — this is
   the same *shape* of question a task like this always needs (e.g. "which element, what target
   value, what scope"), not last time's *answers*. Ask it again via `AskUserQuestion` (≤4
   questions/≤4 options where the shape allows; conversationally otherwise) — the point of the
   cache is skipping the derivation, not skipping the actual question; the user still answers
   fresh every time, just against a template that's already right. Once answered, call
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-ac-save.sh log <slug> "<one-line summary of this
   instance's concrete AC>"` — mechanical bookkeeping (bumps `use_count`/`last_used`), not a model
   concern.

4. **On `NO_MATCH`**: derive a **minimal** question set — 2-4 questions, not a full interview
   (that's for large features; this is for small recurring shapes, see
   `reference/clarify-first.md`'s table for what "concrete" looks like). Ask via
   `AskUserQuestion`. Then:
   - Pick a kebab-case `slug` naming the task *type*, not this instance (`ui-element-color-change`,
     not `submit-button-blue`).
   - Pick keywords describing the task *shape* — generic nouns/verbs a similarly-worded future
     request would also use (`color, button, style, element` — not the specific color/element this
     instance named; a value-specific keyword will never match a different instance of the same
     shape).
   - Call `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-ac-save.sh new <slug> <keywords-csv> -`, piping in
     a body with `# <task type>`, `## Question template` (the questions just asked, reusable
     as-is), and `## Acceptance criteria shape` (what "done" looks like for this task type in
     general, per the concrete-example table in `reference/clarify-first.md`).
   - Immediately call `kerrigan-ac-save.sh log <slug> "<this instance's concrete AC>"` — same as
     step 3's logging, so the brand-new entry isn't left at `use_count=0`.

5. **Compact only when it's actually gotten large.** `AC_INDEX.md`'s `COUNT` from step 2 is free —
   don't add a separate check for this. If `COUNT` crosses ~25, read `<state>/AC_INDEX.md`
   directly (it's small even at that size) and look for near-duplicate keyword sets or entries
   whose `last_used` is old and `use_count` is 0-1. If any exist, dispatch one `Agent` call
   (`model: "haiku"` — this is naming/dedup, not deep reasoning, same tier as `/kerrigan:init`'s
   synthesis) to propose merges/removals; apply directly (this file is pure routing state, not a
   human-curated doc — same treatment as `ROLE_MATRIX.yaml`). Below that threshold, do nothing —
   this step should cost a `wc -l`-equivalent glance, not a standing review habit.

6. **Hand off the result.** The concrete AC (from step 3 or step 4) is what the actual task now
   proceeds against — state it back in one line before acting ("painting SubmitButton on the
   checkout page #2563eb, verifying via before/after screenshot") so the user can correct it before
   work starts, not after.

7. Report tersely: whether it was a cache hit or a new template, the concrete AC landed on, and
   (only if step 5 fired) what got compacted.
