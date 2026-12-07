---
description: Spawns a swarm of specialized agents that work multiple tasks concurrently, each in its own isolated git worktree. Use when the user wants several tasks worked in parallel.
user-invocable: true
argument-hint: "[free-text description]"
---

**Rules.** Read `${CLAUDE_PLUGIN_ROOT}/reference/rules.md` once per session and follow it: the user's language outside, English inside, the project's standards, an explicit worker `model:`, the state folder, unattended mode (never ask), and the after-task review.

Spawns a swarm of specialized agents that work multiple tasks **concurrently**, each in its own
isolated git worktree. This is the only skill in this plugin that executes work — everything below
happens via delegated agents, never by editing project files directly in the main thread.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`. If it prints `autonomy: unattended`, nobody is
there to answer: follow `${CLAUDE_PLUGIN_ROOT}/reference/autonomy.md` at every step that would ask
(`NOT_INITIALIZED` → print `KERRIGAN_BLOCKED: not initialized` and stop).

0. **Mode and timing.** Read `kerrigan-config-check.sh workflow` (`${CLAUDE_PLUGIN_ROOT}/reference/modes.md`).
   Then `kerrigan-run.sh resume`: if a run is open, continue it from its journal (unfinished
   tasks, their worktrees and attempts; `reference/autonomy.md` "Resuming") and use its `since`
   as the start time. Otherwise `kerrigan-run.sh start "<label>"` and use the `since` it prints. In `plain` mode skip step 1
   and step 9: the pool comes only from the description, or from `kerrigan-port.sh ready N --claim <run id>` when the
   description is `port` (`/kerrigan:port`).

1. **Refresh the pool first (kanban mode only) — mechanically before ever reaching for a model.** Task execution is
   the trigger point for keeping `BACKLOG.md` honest (there is no cron for this — see
   `${CLAUDE_PLUGIN_ROOT}/reference/backlog-format.md`). Run
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-reconcile.sh` first: it diffs `BACKLOG.md`'s `NOW` items
   against recent commit subjects (possibly-shipped) and `PROJECT_PLAN.md`'s `## Next`
   (missing-from-backlog) with plain text matching, no model call. If it exits 0 ("no drift
   detected"), skip straight to step 2 — the common case costs nothing beyond the script. Only if
   it exits 1 with findings, dispatch a `product-manager` agent (foreground, brief — hand it the
   script's findings directly, ask it to confirm and apply, under 150 words) and wait for it. This
   is a lightweight reconcile either way, not a full pass — use `/kerrigan:audit` for the
   structural/ordering/operator-tagging rework. Skip this step entirely only if the user's
   description makes no reference to backlog items at all (a fully self-contained ad-hoc request).

2. **Build the task pool.** The pool is always the same shape: the JSON array `/kerrigan:decompose`
   step 2 defines (`id`/`title`/`role`/`description`/`files_hint`).
   - No description given → derive that array from `BACKLOG.md`'s `NOW` section, **`[AGENT]`-tagged
     items only** (one entry per line: `id` from the line's tag/index, `role` inferred same as step
     4 below). `[OPERATOR]` items can't be run by a swarm — list them to the user instead of
     silently dropping them (point at `## Operator Summary` for what's needed). If items aren't
     tagged yet (file predates an `audit` pass), run `/kerrigan:audit` first.
   - Description given → first apply the clarify gate (see
     `${CLAUDE_PLUGIN_ROOT}/reference/clarify-first.md`): if the description doesn't already name
     concrete targets, run `/kerrigan:clarify` on it before spending `decompose`'s own
     product-manager dispatch on discovering that later — a swarm launched from an ill-defined pool
     is far more expensive to have gotten wrong than a routing call. Skip when the description is
     already concrete. Then run `/kerrigan:decompose` on it. If decompose returns its atomic-steps
     JSON array, that's the pool directly. If decompose returns a questionnaire instead, stop here
     — ask the user before spawning anything; a swarm cannot execute a decision it hasn't been
     given.

   Journal every pool item once: `kerrigan-run.sh add <id> "<title>" <role> <tier>`.

3. **Let the user pick** (unattended: no pick — every runnable item, `reference/autonomy.md`). Render the JSON pool as a numbered list (`id`. `title` — `role`) for the
   chat and ask which items to run. Pools can exceed 4 items (AskUserQuestion caps at 4 options), so
   ask conversationally rather than forcing the AskUserQuestion tool — e.g. "which of these should
   I run concurrently? (numbers, or 'all')". Never auto-select and start burning agent runs without
   this confirmation — swarms are expensive and touch real code.

4. **Assign one agent role per selected task**, by task nature (already tagged as `role` in the
   JSON pool when it came from `decompose`; this is the heuristic for the `NOW`-section-derived
   case, and a sanity check on the tagged case):
   - Well-specified backend work following existing patterns → `dev-linear`
   - Exploratory/spike/new-dependency/unclear-architecture work → `dev-rnd`
   - Navigation, layout, interaction, design-system work → `ux-designer`
   - Needs external/market/legal/library research → `project-researcher`
   - Needs prioritization or "what/why", not "how" → `product-manager`
   That's the base five, not the ceiling — check `.claude/agents/*.md` for what `spawn` has added
   and route to a better-fitting spawned role when one exists. With a role catalog
   (`${CLAUDE_PLUGIN_ROOT}/reference/role-catalog.md`), run `kerrigan-roles.sh match "<task>" 12`
   per task and let one `haiku` call pick from the shortlists for the whole pool at once. Set each
   task's worker tier now, cheapest that fits (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). If a task doesn't clearly fit any
   current role, or it's narrow/high-volume enough that a cheaper split is worth it, consult
   `COMPETENCY_GRAPH.yaml` before forcing it into the closest broad role (see
   `${CLAUDE_PLUGIN_ROOT}/reference/roster-management.md` for the exact trigger and format). If
   nothing fits even after checking both, say so and ask rather than guessing.

5. **Batch before you launch.** Group selected tasks that share both a directory and a role and
   are each individually small into one agent dispatch instead of one agent per task — an
   *n*-task, one-agent-per-task swarm pays *n* context-priming overheads for work one agent could
   do in sequence within its own worktree. Keep tasks separate when they touch unrelated
   directories, need different roles, or are large enough that bundling them would itself blow
   past a reasonable context budget for one agent.

6. **Pre-resolve shared context — don't leave each agent to re-derive it.** For every directory a
   batch touches, run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-slice-get.sh <dir>` (and
   `kerrigan-skeleton.sh <dir>` when a specific symbol is already known to matter) once in this
   turn, and paste the result directly into that batch's prompt. An agent with no memory of this
   conversation that's left to look this up itself means every agent in the swarm re-runs the same
   `Explore`/`Grep`/slice lookups on the same shared code — the dominant, avoidable token cost of
   running agents concurrently rather than one at a time. See
   `${CLAUDE_PLUGIN_ROOT}/reference/context-economy.md`. Run
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-run.sh perms` in this same turn too —
   the result feeds step 7's commit-permission line, resolved once for the whole swarm rather than
   per agent.

7. **Launch the swarm.** At most `kerrigan-config-check.sh max_parallel` batches per wave; the
   rest wait for the next wave (at most `max_waves` per session). Journal each one
   `kerrigan-run.sh set <id> dispatched tier=<tier>` right before the call. One message, one
   `Agent` tool call per batch, all in parallel, each with
   an explicit `model:` from step 4, `isolation: "worktree"` and `run_in_background: true`
   (unattended: `false` — `claude -p` ends with the main turn; foreground calls in one message
   still run in parallel) (per-agent isolation is required —
   multiple agents editing the same working tree concurrently will corrupt each other's edits).
   Each prompt must be fully self-contained: state the goal(s), the pre-resolved context from step
   6, and why the task matters. Do not write "based on the backlog, fix X" — write what X actually
   is. **Every prompt must also carry step 6's commit-permission result verbatim** — per
   `${CLAUDE_PLUGIN_ROOT}/reference/commit-policy.md`, a fresh agent has no other way to know
   whether it may commit: git `none` → "leave your changes uncommitted and describe what you
   changed", `commit` or higher → "commit on your own branch", never silence for the agent to fill
   with its own judgment. **Every prompt also carries the standards dispatch block** from
   `${CLAUDE_PLUGIN_ROOT}/reference/standards.md` for the batch's project (from
   `PROJECT_MAP.yaml`; in workspace mode each batch works in one project only, and its worktree is
   that project's repo). Prompts are in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`).
   Behavior-changing tasks follow the project's spec-first order and stop for human approval of
   the spec before code.

8. **Report and don't fabricate.** Tell the user the swarm is running and roughly what each agent
   is doing. Do not predict or invent results — each agent's completion notification arrives later,
   in its own turn. When an agent isolated to a worktree finishes, it reports back a branch/path,
   and whether it committed (per step 7's instruction) or left changes uncommitted; surface those to the
   user for review, and deliver only through `kerrigan-ship.sh` as far as `kerrigan-run.sh perms`
   allows (`/kerrigan:go` step 4). Journal the outcome after the gate below:
   `kerrigan-run.sh set <id> <done|failed> verdict=<verdict> branch=<branch> worktree=<path>`. **Done gate:** for each finished agent run
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-verify.sh <worktree> "<check command from PROJECT_MAP.yaml>" "<task id>"`.
   Only `VERIFIED` counts as done. `FAILED` → re-dispatch once on the next tier up with the failure
   output (`reference/model-tiers.md`) **in the same worktree**: no `isolation`, and the prompt
   says "work only in <worktree> on branch <branch>; the previous attempt's changes are there;
   the check failed with: <output>". Then report it as failed. Before any re-dispatch, run
   `kerrigan-usage.sh --since <start> --limit <run_budget_tokens>` (from `kerrigan-config-check.sh
   run_budget_tokens`; skip when 0): on `BUDGET_EXCEEDED` (exit 3) dispatch nothing more and report. `UNVERIFIED` is reported as
   "not checked", never as done (journal it `failed`).

9. **Close the loop (kanban mode only).** Once the user has merged (or explicitly abandoned) a swarm member's branch,
   dispatch `product-manager` once more to update `BACKLOG.md`/`PROJECT_PLAN.md` for what shipped
   — same reasoning as step 1, applied to the outcome instead of the input.

10. **Measure and review.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-usage.sh --since <start>
    --log "<pool summary>"` once all agents finished: real tokens per model and per agent. Then
    the after-task review (`${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`), using those numbers.
    Close the journal when nothing runnable is left: `kerrigan-run.sh end "<reason>"` (leave it
    open when work remains, so the next session resumes it). Unattended: the reply's last line is
    `KERRIGAN_DONE`, `KERRIGAN_CONTINUE` or `KERRIGAN_BLOCKED: <why>` (`reference/autonomy.md`).
