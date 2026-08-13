---
description: Hands off one task end to end — finds the cheapest good route, files it in BACKLOG.md, executes via that route, and logs it in one line. Use when the user wants one task handed off/executed without a swarm.
user-invocable: true
argument-hint: "<task>"
---

Hands off **one** task end to end: figures out the cheapest good route to do it, files it in
`BACKLOG.md`, executes via that route, and logs it in one line. Unlike `/kerrigan:orchestrate`,
this is single-task and not a swarm — no user pick-list, it just goes, but it still asks before
doing anything `[OPERATOR]`.

1. **Capture the task.** Free text after `delegate` is the task. If empty, take the first
   `[AGENT]`-tagged item in `BACKLOG.md`'s `NOW` section (run `/kerrigan:audit` first if items
   aren't tagged yet). If `NOW` has no `[AGENT]` item, say so and stop.

2. **Route-find cheaply, under supervision.** This step exists to save tokens: don't burn your own
   (larger) context matching skills/agents by hand. Dispatch an `Agent` call with `model: "haiku"`
   (foreground, junior instance, you supervise its output) carrying: the task text, the list of
   available skills, and the list of available agent types (the full current `.claude/agents/*.md`
   roster, not just the base five). Ask it to recommend exactly one route — an existing skill
   (e.g. `impeccable` for UI work), a specific agent role, or, if neither obviously fits, a
   `WebSearch` query to find the standard/efficient approach first — plus one sentence why, under
   80 words. If it recommends a websearch, run that `WebSearch` yourself and fold the result into
   the plan; don't hand the junior agent open-ended research on its own token budget. If the task
   is narrow/high-volume enough that a `COMPETENCY_GRAPH.yaml` split beats the closest broad role,
   that's also a valid recommendation for the junior to make.

3. **Confirm the route yourself.** Sanity-check the junior's pick against what you actually know
   about the project (e.g. never route anything toward payments/escrow — permanent non-goal, see
   `BACKLOG.md`'s `DEFERRED` bucket). Overrule it if wrong; note the override when you log (step 6).

4. **File it in the backlog.** Add one line to `BACKLOG.md`'s `NOW` section, tagged `[AGENT]` or
   `[OPERATOR]` per `audit`'s criteria, with the chosen route noted in parentheses (e.g. "(via
   impeccable)"). If it turns out `[OPERATOR]`-only, stop here and surface it to the user instead
   of executing — delegate never makes a call that isn't yours to make.

5. **Execute via the confirmed route.**
   - Route is an existing skill → invoke it directly (`Skill` tool) with the task as its argument.
   - Route is an agent role → dispatch it (`Agent` tool, normal model tier — the junior/haiku
     instance was only for routing, not for doing the work). Use `isolation: "worktree"` for
     code-writing roles so an unattended change stays reversible; skip isolation for roles that
     need the live dev server (e.g. `ux-designer` iterating in a browser) or that only produce a
     standalone doc (e.g. a research-only role writing to `docs/`, nothing tracked at risk).

6. **Log — one line, nothing else, via script.** Call
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-log.sh delegate "<task, ≤10 words>" "<route used>"
   "<duration>" "<tokens>"` — the script owns the timestamp and separator formatting, so this step
   is a mechanical call, not a model-authored line. No prose recap, no reasoning dump — this is a
   cost ledger, not a report. Token figures are best-effort: no tool in this environment exposes
   exact per-agent usage, so pass a figure only if an agent actually self-reports one, otherwise
   pass `n/a` — never invent a number. Duration is real: note the wall-clock time between step 2
   starting and step 5 finishing.

7. **Close the loop.** Once execution finishes (or a branch is ready for review), update/remove
   the `BACKLOG.md` line — don't leave a stale entry claiming something is still `NOW`.
