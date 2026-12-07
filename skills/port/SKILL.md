---
description: Plans and drives a port of a large codebase (old stack to new, monolith to services, one framework to another) through a port registry — old module to new module, status, dependencies, parity test — so a swarm can move it piece by piece without changing behavior. Use when the user wants to port, migrate or rewrite a project or a large part of one.
user-invocable: true
argument-hint: "<what is ported from where to where> | status | next"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

A port fails in two ways: nobody knows what has been moved, and moved code quietly behaves
differently. This skill fixes both with one file, the **port registry**, and one rule: a module is
`done` only when its parity test is green (SPEC-7 in NLS standards: porting is no reason to change
behavior).

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first. On
`NOT_INITIALIZED`, ask whether to run `/kerrigan:init` first (`reference/init-gate.md`).

Registry path: `kerrigan-config-check.sh port_registry` (default `docs/port/registry.yaml` in the
project, committed with the project so the whole team sees it). Format and statuses:
`${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-port.sh` header.

## `status` / `next`

Run `kerrigan-port.sh status` or `kerrigan-port.sh ready 10` and print the result as is.

## New port: `<what, from, to>`

1. **Map, mechanically first.** List the source side with `kerrigan-skeleton.sh` (depth as
   needed) or the code index (`reference/code-index.md`), plus each source folder's imports
   (`grep` for `use`/`import`/`require`). No model reads whole files at this step.
2. **Draft the registry on `haiku`.** Hand it the listing; ask for one line per module: `id`
   (dotted, stable), `src`, `dst` (following the target project's layout from its `CLAUDE.md`),
   `deps` (from the imports), `status: todo`, `parity: ""`. Modules sized for one agent in one
   pass (roughly one file or one small folder).
3. **Show the user** the module count, the dependency roots (modules with no deps), and anything
   ambiguous (a module with no obvious target, a cycle). Ask once; write the registry only after
   a yes. Never overwrite an existing registry: add only missing modules.

## Moving modules

`/kerrigan:orchestrate port` (or this skill with `next`) takes the pool from
`kerrigan-port.sh ready N`. For each module, the order is fixed:

1. **Parity test first** (`status: spec`): a test that pins the old module's behavior (inputs →
   outputs, side effects, errors), runnable against the new module. Written by a `sonnet` worker.
   If the behavior cannot be pinned without a human decision, stop and ask (AI-6, SPEC-3).
2. **Port** (`status: in_progress`): a worker on the cheapest tier that fits
   (`reference/model-tiers.md`: `haiku` for a straight translation with the parity test ready),
   in its own worktree, with the standards dispatch block and the rule "do not change behavior;
   if the old behavior looks like a bug, keep it and report it".
3. **Gate**: `kerrigan-verify.sh <worktree> "<parity test command>"`, then the project's own
   check. Red → `kerrigan-port.sh set <id> parity_red`, escalate once per `model-tiers.md`, then
   report. Green → `kerrigan-port.sh set <id> done`.
4. Old-behavior bugs found along the way go to a list for the user, not into the port.

Report after each batch: progress line from `status`, modules done, modules red with the reason,
bugs found, and the after-task review (`${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`).
