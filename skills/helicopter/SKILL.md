---
description: Birds-eye snapshot of what's actually happening on the project right now — role-workload matrix + task-relationship model, written as YAML. Use before a big planning conversation, or when the user wants a birds-eye snapshot.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

**Kanban only.** If `kerrigan-config-check.sh workflow` says `plain` (`${CLAUDE_PLUGIN_ROOT}/reference/modes.md`), say kanban is off and offer to turn it on via `/kerrigan:config`; stop unless the user says to go ahead.

A birds-eye snapshot: what's actually happening on the project right now, not what the docs
claim. Feeds `/kerrigan:regroup`; also the thing to run before a big planning conversation when
nobody's sure what state things are actually in.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. Dispatch `product-manager` (foreground) with: `BACKLOG.md`, `docs/ROADMAP.md`,
   `PROJECT_PLAN.md`, pointers to `docs/vision/` and `docs/adr/`, the current agent roster
   (`.claude/agents/*.md` — name + description of each), `ROLE_MATRIX.yaml` if it already exists
   (for continuity — what did the last snapshot say), and the last ~20 entries of `git log
   --oneline` (real current state, not just what the docs say the state is). Ask it to produce
   three things:
   - **State summary**: 3-5 sentences, genuinely synthesized — what's actually moving, what's
     stalled, what phase the project is really in. Not a re-dump of `BACKLOG.md`.
   - **Role matrix**: for each current roster role (base five + anything `spawn` added), what
     share/category of the *actual current* `BACKLOG.md` contents falls to it — grounded in what
     the backlog says today, not aspirational. Flag any role with nothing currently assigned to
     it, and any backlog item that doesn't clearly belong to any current role.
   - **Task relationship model**: which `NOW`/`BLOCKED`/`SPEC` items actually depend on or relate
     to each other — a plain adjacency list is enough, this doesn't need a diagram. For each
     cluster of related items, name the minimal set of docs actually needed to execute them
     (pointers, not copies — e.g. "artel-conversion cluster: `organizations.md`,
     `reputation-and-consensus.md`, ADR 0003" — nothing more).

2. **Write the result as YAML, not prose Markdown** — this is a machine-oriented snapshot that
   `regroup`/`spawn`/`decompose`/`orchestrate` re-read on every run; a heavy Markdown document with
   tables and sectioned prose costs far more to re-parse on each of those reads than a flat
   structure does. Two files in `${CLAUDE_PLUGIN_ROOT}`, both fully overwritten each run (snapshots,
   not logs):
   - `ROLE_MATRIX.yaml`:
     ```yaml
     snapshot_date: 2026-08-07
     state_summary: >
       2-5 sentences, genuinely synthesized — what's moving, what's stalled, what phase
       the project is really in.
     roles:
       - name: dev-linear
         workload_share: "primary: NOW items N3, N7; secondary: N9"
         flagged: false
       - name: ux-designer
         workload_share: "none currently assigned"
         flagged: true   # true whenever a role has nothing assigned, or a backlog item
                          # doesn't clearly belong to any current role
     unassigned_items: ["N12"]   # backlog items with no clear owning role
     ```
   - `TASK_MAP.yaml`:
     ```yaml
     snapshot_date: 2026-08-07
     clusters:
       - id: artel-conversion
         items: ["N3", "N7", "N9"]
         docs: ["organizations.md", "reputation-and-consensus.md", "ADR 0003"]
     ```
   Keep values short and factual — this file is read by the next command, not by a human skimming
   prose, so terseness here is the whole point.

3. Report tersely: snapshot date, the state summary (1-2 sentences), how many roles got an entry,
   how many task clusters. Point at the two files rather than reprinting them.
