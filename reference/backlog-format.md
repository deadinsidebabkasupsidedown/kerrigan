# Maintaining `BACKLOG.md`

This file is a hand-curated distillation of two sources: `docs/ROADMAP.md` (phase tables,
Deferred/Spec markers, non-goals) and `PROJECT_PLAN.md`'s `## Next` section (active follow-ups).
It intentionally omits everything marked `Done` — this is a backlog, not a changelog.

**Format:** one line per item, no sub-bullets, grouped under the four buckets. Every
`NOW`/`BLOCKED`/`SPEC` line is prefixed `[AGENT]` or `[OPERATOR]` right after the `- ` (see
`/kerrigan:audit`); `DEFERRED` lines are untagged since they're non-goals, not queued work. The
file ends with a `## Operator Summary` section — one line per distinct decision/action only the
user can take, kept in sync with every `[OPERATOR]` tag in the file.

Refresh it (don't just append) whenever:
- A `NOW`/`BLOCKED` item ships or gets picked up — remove it.
- `PROJECT_PLAN.md`'s `## Next` section changes.
- A ROADMAP.md phase's Deferred/Spec status flips (e.g. an ADR lands for phase 9, a non-goal
  gets reversed).
- Run `/kerrigan:audit` periodically (see cadence note below) to re-check ordering, tags, and
  the Operator Summary as a whole, not just line-by-line as changes land.

If a bucket grows past ~8 lines, that's a signal the roadmap has drifted further than a one-line
summary can carry — flag it to the user rather than padding the format.

**Review cadence:** there is deliberately no cron/scheduled job for this yet — refresh happens
only when `/kerrigan:orchestrate` or `/kerrigan:audit` executes, triggered by a live invocation,
not wall-clock time. A future upgrade to a real recurring schedule (cron calling into Claude on an
interval) is tracked as a NOW backlog item — see `BACKLOG.md`.
