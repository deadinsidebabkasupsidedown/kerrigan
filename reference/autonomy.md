# Unattended mode

The normal way to use kerrigan is a regular Claude Code session: the user writes what they want
and `/kerrigan:go` takes it to done in that session, asking at most once at the start. This file
is for the other case: `autonomy: unattended` (in `KERRIGAN_CONFIG.yaml`, or
`KERRIGAN_AUTONOMY=unattended` in the environment, which wins) is for runs with nobody at the
keyboard: `claude -p`, a cron job, or `scripts/kerrigan-loop.sh`. `kerrigan-init-check.sh` prints `autonomy: <mode>`; default `attended`
keeps every question as written in the skills.

## The one rule

Never ask. No `AskUserQuestion`, no "which ones should I run?", no "shall I…?". Every point where a
skill would ask is replaced by the row below. A task that would need a human answer is not guessed:
it is recorded as `blocked` in the run journal with the reason, and the run moves on to the next
task.

| Where a skill would ask | Unattended behavior |
|---|---|
| Init gate: `NOT_INITIALIZED` | Stop the whole run. Print `KERRIGAN_BLOCKED: not initialized`. `init` needs a human. |
| `orchestrate` step 3: pick from the pool | Take every runnable item, at most `max_parallel` per wave. Runnable: `[AGENT]` items (kanban), `kerrigan-port.sh ready N --claim <run id>` (port), or the steps `decompose` returned. |
| Clarify gate (vague task) | Do not run `clarify`. Journal the task `blocked` with `needs_clarification` and the questions you would have asked. |
| `decompose` returns a questionnaire | Journal `blocked`, `business_decision`, with the questions. |
| Spec first: human approves the spec | The agent writes the spec and stops. Journal `blocked`, `spec_approval`, with the spec path. Code waits for the next attended run. |
| `[OPERATOR]` item, AI-4 action (infra, DB wipe, external system) | Journal `blocked`, `operator`. Never attempt it. |
| Commit, push, PR, merge | As `git_permissions` (config) allows, through `kerrigan-ship.sh`: nobody is there to grant more. |
| `spawn` / `divide` / `metamorphose` / `regroup` / `evolve` / `config` / `mcp` / `init` | Do not run them unattended. A missing role: use the closest existing one and note it. |

## How an unattended run works

1. `kerrigan-run.sh resume` first. If it prints an open run, continue it (below); otherwise
   `kerrigan-run.sh start "<label>"` and note the run id.
2. Build the pool, journal every task (`kerrigan-run.sh add`), journal the blocked ones as blocked.
3. Dispatch a wave: at most `max_parallel` tasks, all `Agent` calls in one message, with
   `run_in_background: false` (in `claude -p` the process ends with the main turn, so background
   agents would be cut off; foreground calls in one message still run in parallel).
   Before dispatch: `kerrigan-run.sh set <task> dispatched tier=<tier>`. After each agent
   returns: record its `branch=` and `worktree=`.
4. Done gate per task: `kerrigan-verify.sh <worktree> "<check>" "<task>"` →
   `kerrigan-run.sh set <task> done|failed verdict=<VERIFIED|FAILED|UNVERIFIED>`. `UNVERIFIED` is
   `failed`, never done.
5. A `failed` task with `attempts` < 2: re-dispatch once on the next tier **in the same
   worktree** (no `isolation`; the prompt says "work only in <worktree> on branch <branch>; the
   previous attempt's changes are there; the check failed with: <output>"). Run
   `kerrigan-usage.sh --since <run start> --limit <run_budget_tokens>` first; on
   `BUDGET_EXCEEDED` stop dispatching.
6. Next wave while runnable tasks remain and waves < `max_waves`.
7. `kerrigan-run.sh end <reason>`. Last line of the reply, exactly one of:
   `KERRIGAN_DONE` (nothing runnable left), `KERRIGAN_CONTINUE` (more runnable work, a limit
   stopped this session), `KERRIGAN_BLOCKED: <why>` (nothing runnable without a human).
   `kerrigan-loop.sh` reads it.

## Resuming

`kerrigan-run.sh resume` lists the open run's unfinished tasks with their worktree, branch, tier
and attempts. `dispatched` with a worktree and no verdict: the session died after the agent
started; run the done gate on that worktree first, re-dispatch only if it fails. `dispatched`
without a worktree: dispatch again. `queued`: dispatch as normal. `blocked` stays blocked until a
human answers in an attended run (`kerrigan-run.sh set <task> queued note=<answer>`).

## Limits (all in `KERRIGAN_CONFIG.yaml`, read with `kerrigan-config-check.sh`)

- `max_parallel` (default 4): agents per wave.
- `max_waves` (default 3): waves per session.
- `run_budget_tokens` (default 0 = off): tokens per run, input + cache_write + output. Set it for
  unattended runs; `kerrigan-loop.sh` refuses to start without a budget.
- `setup_command` (default empty): run once in each fresh worktree before its check (e.g.
  `npm ci`), so a missing install does not fail the done gate.
- `KERRIGAN_VERIFY_TIMEOUT` (env, default 900 s): per check.
- A `STOP` file in the state folder: `kerrigan-loop.sh` stops before the next session.
