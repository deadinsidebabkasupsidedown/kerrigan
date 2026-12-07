---
description: Default way to get work done in this project. Use whenever the user asks, in any language and in plain words, to build, add, fix, change, refactor, port, migrate or ship something here, e.g. "добавь экспорт в CSV и залей", "fix the login bug", "переведи модуль на Go". Takes it from the request to done without further prompting: plan, parallel agents, checks, retries, then commit, push, PR or merge as far as the user allowed. Not for questions, explanations or reviews.
user-invocable: true
argument-hint: "<what you want, in your own words>"
---

**Rules.** Read `${CLAUDE_PLUGIN_ROOT}/reference/rules.md` once per session and follow it.

The front door. The user says what they want; this skill does the rest in this session, start to
finish, and comes back with the result. Scripts below are yours to run, never the user's. Work
in English, report in the user's language. `S` = `${CLAUDE_PLUGIN_ROOT}/scripts`.

## 0. Set up (no questions yet)

- `S/kerrigan-init-check.sh`. `NOT_INITIALIZED`: run `/kerrigan:init` inline now (its questions
  go into step 1's single round), then continue. Do not ask whether to.
- `S/kerrigan-run.sh resume`. Open run that matches this request: continue it from its journal.
  Open run for something else: `kerrigan-run.sh end "superseded"`. Then
  `S/kerrigan-run.sh start "<request, ≤10 words>"`; keep its `since` as the start time.
- **Permissions said in the request.** If the user's words grant git actions for this job
  ("запушь", "открой PR", "мержи, когда зелёное", "push and merge", "можно без подтверждений"),
  record the highest one: `S/kerrigan-run.sh grant <commit|push|pr|merge> [specs]` (`specs`
  when they also waived spec approval). It lasts for this run only. "Always" / "впредь" →
  also write `git_permissions:` into `KERRIGAN_CONFIG.yaml` (state folder). Then
  `S/kerrigan-run.sh perms` is the permission for everything below.

## 1. Intake: at most one round of questions

Decide what "done" means. Ask only what would change the result and cannot be found in the code,
the docs or `PROJECT_MAP.yaml`: one `AskUserQuestion` call, ≤4 questions, each with a
recommended option first. Everything else: pick the sensible default and state it in the final
report as an assumption. If nothing needs asking, ask nothing. After this step, never ask again
in this run, except the spec approval below when the project requires it and `perms` says
`specs: ask`.

## 2. Plan

- Small, one-area change: one task, no `decompose`.
- Otherwise `/kerrigan:decompose` inline (port requests: `/kerrigan:port`, pool from
  `S/kerrigan-port.sh ready N --claim <run id>`).
- Show the plan in 3–8 lines (task, role, tier) and go on without waiting for a reply.
- Journal each task: `S/kerrigan-run.sh add <id> "<title>" <role> <tier>`.
- Spec-first projects (`reference/standards.md`): behavior-changing tasks get a spec task first.
  When the specs are written: `specs: approved` → continue; `specs: ask` → one question with all
  specs listed (approve / changes), then continue.

## 3. Execute in waves until done

Repeat until no task is `queued` or retryable, or `max_waves` waves ran:

1. Take up to `max_parallel` ready tasks (dependencies done). For each:
   `kerrigan-run.sh set <id> dispatched tier=<tier>`.
2. Dispatch them in one message, one `Agent` call each, `model:` set, `isolation: "worktree"`,
   `run_in_background: false`. Each prompt is self-contained: goal, done-state, pre-resolved
   context (`S/kerrigan-slice-get.sh` / `kerrigan-skeleton.sh` output for the dirs it touches),
   the standards dispatch block, and the commit line: "Commit your work on your own branch with a
   clear message" when `perms` git ≥ `commit`, otherwise "Leave changes uncommitted". Ask the
   agent to end with its branch and worktree path.
3. Done gate per task: `S/kerrigan-verify.sh <worktree> "<check>" "<id>"`, then
   `kerrigan-run.sh set <id> done|failed verdict=<…> branch=<…> worktree=<…>`.
4. `failed` with 1 attempt: re-dispatch once on the next tier **in the same worktree** (no
   `isolation`; "work only in <worktree> on <branch>; the last attempt's changes are there; the
   check failed with: <output>"). Before it: `S/kerrigan-usage.sh --since <start> --limit
   <run_budget_tokens>` when a budget is set; `BUDGET_EXCEEDED` ends the waves.
5. A task that needs a human (a business decision, an operator step, AI-4 actions):
   `set <id> blocked note=<what is needed>` and carry on with the rest.

## 4. Deliver

- Nothing `done`: skip to the report.
- More than one `done` task branch: `S/kerrigan-ship.sh integrate <run id> <base> <branches…>`
  (base = the branch the user is on). A conflicting branch: one `sonnet` agent resolves it in the
  integration worktree, then the gate again.
- One task: its own worktree is the delivery dir.
- `S/kerrigan-ship.sh ship <dir> <base> "<title in project's commit format>" <body file>
  "<check>"`. It verifies, then goes exactly as far as `perms` allows: local branch, push, PR, or
  merge after green checks. It never force-pushes, never pushes the base branch, never merges a
  red or unchecked result. Write the PR body to a temp file first (what, why, how checked).
- If `perms` is below what the request needed ("залей" with `git: commit`), say in the report
  which one line grants it ("скажи «можно пушить»" or `git_permissions: push` in the config).

## 5. Report and close

`S/kerrigan-run.sh end "<done|blocked|partial>"` when nothing runnable remains (leave it open
otherwise, so "продолжай" resumes it). Then `S/kerrigan-usage.sh --since <start> --log
"<request>"`. Reply in the user's language, short:

- the outcome first: merged / PR link / pushed branch / local branch, and what changed;
- what was checked (the verify verdicts), what was not;
- blocked items with what each needs from the user, and assumptions made in step 1;
- real token use, and the after-task review (`reference/after-task.md`).
