# Clarify before building

Standing rule, grounded in Claude Code's own best-practices guidance (not a special kerrigan
opinion): a vague request that describes a *change* or a *build* costs real rework once acted on
without a concrete target, because "looks done" is the only signal available without one. A vague
request that's *exploratory* ("what would you improve here?", "how does auth work?") costs
nothing extra — vagueness there is a feature, not a gap. This rule targets the first case only.

**The gate**: before starting a change/build task, ask whether the request already states a
concrete, checkable "done" — a specific target, value, or example. If yes, proceed; asking
anyway just adds friction. If no, get that concreteness from the user first via `/kerrigan:clarify`
(or the same judgment call inline, for a plugin/skill that doesn't want to dispatch a whole
separate skill for it) rather than guessing and hoping.

| Vague (don't act on this as-is) | Concrete (act on this) |
|---|---|
| "make the dashboard better" | "implement this design [screenshot]. screenshot the result and compare; list and fix differences" |
| "paint the button" | "SubmitButton on the checkout page → #2563eb. screenshot before/after" |
| "add tests for foo.py" | "test foo.py's logged-out edge case; no mocking" |
| "fix the login bug" | "users report login fails after session expiry — check token refresh in src/auth/, write a failing test that reproduces it, then fix" |

Every "concrete" example above names a target, a value, and — where it matters — a way to verify
the result (a test case, a screenshot diff, a reproducing test). That's the shape a good
acceptance criterion has: specific enough to check, not just specific enough to sound finished.

**What this is not**: a mandate to interrogate every request. A request that already names its
target and its done-state doesn't need this gate at all — the fast path is doing nothing. A
request that's genuinely exploratory doesn't need it either. The gate exists for the middle case:
"paint the button" where nothing downstream of that sentence is actually determined yet.

**Reuse, not just recognition**: for a task shape that recurs (color changes, adding a test,
scoping a small UI tweak), the *question* is stable even though the *answer* changes each time —
"paint the button" always needs to know which button and what color, whoever's asking. That's what
`/kerrigan:clarify`'s AC cache is for: skip re-deriving the same small question set from scratch on
the tenth occurrence of a task shape that's been seen nine times before, without skipping the
actual question — the user still answers every time, just against a template that's already right.

## Where this gate applies

This is not a skill that fires on its own and hopes the right moment lines up — every skill in
this plugin whose primary input is a free-text task/idea/description applies this gate itself,
before the step that actually spends real work on that input (an agent dispatch, a swarm launch,
a routing call), not after:

- **`/kerrigan:delegate`** — before its routing dispatch. A `haiku` call is still a real dispatch;
  routing a vague task just produces a vague route.
- **`/kerrigan:orchestrate`** — before handing a free-text description to `decompose`.
  `decompose`'s own product-manager dispatch shouldn't be the first thing that discovers the
  description was too thin to use — and a swarm launched from it is much more expensive to have
  gotten wrong.
- **`/kerrigan:vibe`** — before its grounding check. Vagueness and lack of grounding are different
  problems; vagueness is the cheaper one to catch first, before `research`/`mvp` spend anything on
  an idea that isn't concrete yet regardless of how well-grounded it is.
- **`/kerrigan:mvp`** — before its product-manager dispatch.
- **`/kerrigan:research`** and **`/kerrigan:spawn`** already open with their own version of this
  same check (clarify-if-topic-unclear, ask-if-description-too-thin) — that's this gate applied
  inline because their kind of "vague" is domain-specific enough not to benefit from the AC
  cache's reuse (a research topic or a role description rarely repeats in the same shape twice).
  No double-gating needed there.
- **`/kerrigan:decompose`**'s own questionnaire branch is a *different* gate — business-blocked,
  not vague-worded — see its own file for the distinction.

Applying the gate means running `/kerrigan:clarify` on the free-text input — or, for a skill that
already has its own inline version, applying the same judgment call directly — before the
expensive step. Skip it, same as `clarify` itself does, whenever the input already names a
concrete target and done-state.
