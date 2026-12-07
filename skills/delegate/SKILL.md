---
description: Hands off one task end to end — finds the cheapest good route, files it in BACKLOG.md, executes via that route, and logs it in one line. Use when the user wants one task handed off/executed without a swarm.
user-invocable: true
argument-hint: "<task>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Hands off **one** task end to end: figures out the cheapest good route to do it, files it in
`BACKLOG.md`, executes via that route, and logs it in one line. Unlike `/kerrigan:orchestrate`,
this is single-task and not a swarm — no user pick-list, it just goes, but it still asks before
doing anything `[OPERATOR]`.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Capture the task.** Note the start time (`date -u +%Y-%m-%dT%H:%M:%SZ`). Free text after
   `delegate` is the task. If empty and `workflow` is `kanban` (`reference/modes.md`), take the first
   `[AGENT]`-tagged item in `BACKLOG.md`'s `NOW` section (run `/kerrigan:audit` first if items
   aren't tagged yet). If `NOW` has no `[AGENT]` item, say so and stop.

2. **Apply the clarify gate before routing anything.** Per
   `${CLAUDE_PLUGIN_ROOT}/reference/clarify-first.md`: if the captured task doesn't already name a
   concrete target and done-state — "fix the thing", "improve X", anything a routing agent would
   have to guess the specifics of — run `/kerrigan:clarify` on it first and use its resulting
   concrete AC as the task text for every step below. Skip this entirely when the task is already
   concrete (a specific file/element/value and a way to tell it worked) — step 3's `haiku` dispatch
   is still a real dispatch, and routing a vague task just produces a vague route.

3. **Route-find cheaply, under supervision.** This step exists to save tokens: don't burn your own
   (larger) context matching skills/agents by hand. Dispatch an `Agent` call with `model: "haiku"`
   (foreground, junior instance, you supervise its output) carrying: the task text (in English), the list of
   available skills (including the project's own skills from `PROJECT_MAP.yaml`), and the list of available agent types (the full current `.claude/agents/*.md`
   roster, not just the base five; with a role catalog, the `kerrigan-roles.sh match` shortlist
   instead, `reference/role-catalog.md`). Ask it to recommend exactly one route — an existing skill
   (e.g. `impeccable` for UI work), a specific agent role, or, if neither obviously fits, a
   `WebSearch` query to find the standard/efficient approach first — plus one sentence why, under
   80 words. If it recommends a websearch, run that `WebSearch` yourself and fold the result into
   the plan; don't hand the junior agent open-ended research on its own token budget. If the task
   is narrow/high-volume enough that a `COMPETENCY_GRAPH.yaml` split beats the closest broad role,
   that's also a valid recommendation for the junior to make.

4. **Confirm the route yourself.** Sanity-check the junior's pick against what you actually know
   about the project (e.g. never route anything toward a permanent non-goal listed in
   `BACKLOG.md`'s `DEFERRED` bucket or the project's standards). Overrule it if wrong; note the override when you log (step 7).

5. **File it in the backlog (kanban mode only; skip in `plain`).** Add one line to `BACKLOG.md`'s `NOW` section, tagged `[AGENT]` or
   `[OPERATOR]` per `audit`'s criteria, with the chosen route noted in parentheses (e.g. "(via
   impeccable)"). If it turns out `[OPERATOR]`-only, stop here and surface it to the user instead
   of executing — delegate never makes a call that isn't yours to make.

6. **Execute via the confirmed route.**
   - Route is an existing skill → invoke it directly (`Skill` tool) with the task as its argument.
   - Route is an agent role → dispatch it (`Agent` tool, explicit `model:`: the role's tier,
     `haiku` or `sonnet`, per `${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`; never inherit the
     main thread's model). When it finishes, run the done gate:
     `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-verify.sh <worktree> "<check command>" "<task>"`. Only
     `VERIFIED` is done; `FAILED` gets one re-dispatch on the next tier up, unless
     `kerrigan-usage.sh --since <start> --limit <run_budget_tokens>` reports `BUDGET_EXCEEDED`. Use `isolation: "worktree"` for
     code-writing roles so an unattended change stays reversible; skip isolation for roles that
     need the live dev server (e.g. `ux-designer` iterating in a browser) or that only produce a
     standalone doc (e.g. a research-only role writing to `docs/`, nothing tracked at risk). Before
     dispatching, run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-config-check.sh commits_allowed` and
     carry its result verbatim into the prompt — per
     `${CLAUDE_PLUGIN_ROOT}/reference/commit-policy.md`, the agent has no other way to know whether
     it may commit, and the default (no config, or `false`) is always "leave changes uncommitted
     and describe what you changed." Also carry the standards dispatch block for the task's project
     (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). If the project has its own skill for the step
     (e.g. `nls-spec`, `nls-commit`, `nls-review`), that skill is the route.

7. **Log — one line, nothing else, via script.** Call
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-log.sh delegate "<task, ≤10 words>" "<route used>"
   "<duration>" "<tokens>"`, with `<tokens>` taken from
   `kerrigan-usage.sh --since <start> --log "<task>"` (real usage from the transcripts) — the script owns the timestamp and separator formatting, so this step
   is a mechanical call, not a model-authored line. No prose recap, no reasoning dump — this is a
   cost ledger, not a report. Pass the total `kerrigan-usage.sh` printed; if it found no
   transcripts, pass `n/a` — never invent a number. Duration is real: note the wall-clock time between step 3
   starting and step 6 finishing.

8. **Close the loop (kanban mode only).** Once execution finishes (or a branch is ready for review), update/remove
   the `BACKLOG.md` line — don't leave a stale entry claiming something is still `NOW`.
