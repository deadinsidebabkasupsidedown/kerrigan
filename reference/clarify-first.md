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
