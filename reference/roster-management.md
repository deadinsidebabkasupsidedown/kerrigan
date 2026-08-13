# Managing the agent roster & competency graph

Seven files, all in `${CLAUDE_PLUGIN_ROOT}`, all per-project state (gitignored from this plugin's
own repo — see the README's "Updating" section). `PROJECT_MAP.yaml`, `ROLE_MATRIX.yaml`,
`TASK_MAP.yaml`, and `COMPETENCY_GRAPH.yaml` are plain YAML, not Markdown — they're machine-
consulted snapshots/graphs re-read by later commands, not reports written for a human to skim, so
there's no reason to pay Markdown's prose/table overhead on either the write or the re-read:

- **`.claude/agents/*.md`** (not in `${CLAUDE_PLUGIN_ROOT}` — the project's actual agent
  definitions) is the roster itself. `/kerrigan:spawn` adds to it; `/kerrigan:regroup`/
  `/kerrigan:metamorphose` may edit an existing entry; nothing here ever removes or merges an
  entry unilaterally (`regroup` step 3, `metamorphose` step 3).
- **`PROJECT_MAP.yaml`** — written once by `/kerrigan:init`, not refreshed automatically after: doc
  inventory and source-of-truth pointers. Re-run `init` by hand if the project's structure changes
  enough to make it stale; nothing else overwrites it.
- **`ROLE_MATRIX.yaml`** — a snapshot, not a log: what each current role's actual current workload
  looks like, per the last `/kerrigan:helicopter` run. Overwritten each time `helicopter`,
  `regroup`, or `metamorphose` runs, never appended to. `spawn` adds a lightweight entry
  immediately (its step 5) so a newly spawned role is visible even before the next full
  `helicopter` pass.
- **`TASK_MAP.yaml`** — the task-relationship adjacency list + minimal-docs-per-cluster, written by
  `helicopter`. Also overwritten each run.
- **`COMPETENCY_GRAPH.yaml`** — the role-fission graph written by `/kerrigan:divide`. Deliberately
  **not** part of normal routing, and deliberately **not** part of `regroup`'s initial dispatch
  either (see its step 2a) — see the consultation rule below.
- **`SKILL_TRAITS.md`** — written by `/kerrigan:evolve`: which of this plugin's own behaviors are
  redundant with another installed skill. Same deliberately-separate treatment as
  `COMPETENCY_GRAPH.yaml`.
- **`.last_audit_sha`** — a single commit hash, written by `audit` step 3: lets the next `audit`
  diff `docs/ROADMAP.md` since that point instead of re-reading it whole.
- **`ROUTINES.md`** — written by `/kerrigan:routinize`: an index of the local scripts under
  `scripts/local/` and what each replaces.

**The consultation rule** (referenced from `decompose`, `orchestrate`, and `delegate`): normal
routing checks only `.claude/agents/*.md` — the current roster, full stop. `COMPETENCY_GRAPH.yaml`
gets opened only when one of two things is true:
1. **Insufficient competency** — the task genuinely doesn't fit any current role's stated scope,
   even the closest one, well enough to hand it over honestly.
2. **Economize** — the task is narrow/mechanical/high-volume enough, or the user explicitly asks
   to economize, that a cheaper/narrower split beats the closest broad (and likely more expensive)
   role.

`SKILL_TRAITS.md` gets checked on every routing decision, but it's a cheap glance, not a
consultation — a task only reroutes when it has a `redundant-with-X` entry naming a specific
installed skill for that exact ground.

If either file doesn't exist yet, or has no relevant entry, that's not an error: fall back to
normal roster routing, same as if `divide`/`evolve` had never run. Both populate lazily; they're
optimizations available when useful, never a hard dependency.
