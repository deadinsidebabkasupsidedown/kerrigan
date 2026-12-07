# Context economy

Standing operating rules — every skill in this plugin, and any plain coding task in a project this
plugin is installed in, follows these:

- **Lookup order on a big repo:** code index MCP if configured, then skeleton, then compressed
  search, then slices (`reference/code-index.md`). Slices are optional (`reference/modes.md`):
  with `slices: off`, use them only if they already exist.
- **Orient from slices first (when slices are on), escalate to full reads only when a slice can't answer the
  question.** Before exploring a directory cold, run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-slice-get.sh
  <path>` directly via `Bash` — no need to invoke `/kerrigan:slice` for that, it's a standalone
  script with no model cost of its own. It prints `SUMMARY.md` plus every `*.slice.md` from the
  project root down to `<path>`'s directory, each flagged `(current)` / `(stale)` / missing. If
  what it printed already answers "what does this directory do and how does it fit," stop there —
  don't also `Read` every file in the directory to double-check what the slice already said. A
  `(stale)`/missing flag is a signal to run `/kerrigan:slice`, not a reason to fall back to a full
  manual tree walk instead.
- **Pull only what a step actually needs.** A header, a diff, a single section — not a whole file
  — whenever that settles the question. Every command with a "dispatched with X, not the full
  file" note (`audit`, `helicopter`, `mvp`, `summarize`, `slice`) is this rule applied once
  already; treat it as the default posture, not a list of exceptions. A full read is for when a
  slice/header/diff genuinely can't answer the question — not the opening move.
- **Write down what would otherwise be re-derived.** `PROJECT_MAP.yaml`, `ROLE_MATRIX.yaml`,
  `TASK_MAP.yaml`, `.last_audit_sha`, and `SUMMARY.md`/`*.slice.md` all exist so a later step reads
  one compact fact instead of re-scanning the whole project to re-learn something already on
  record. If a task is about to re-derive something already written down somewhere in this list,
  read that instead of re-deriving it.
- **Keep working context proportional to the task, not maximal.** A one-file bug fix doesn't need
  the whole architecture loaded; a cross-cutting change does. Pull in exactly the slice(s) covering
  the directories actually touched — once `SUMMARY.md`'s top section has answered "where does this
  live," it doesn't also need re-reading for a single-line fix.
- **Phase a genuinely large task**: get oriented, then plan, then execute, as separate passes
  rather than one thread accumulating everything at once. `/kerrigan:orchestrate`'s
  reconcile-then-dispatch split and `/kerrigan:vibe`'s staged chain are this same rule already
  applied at the command level — it holds for a single large coding task too, not only for this
  plugin's own multi-step commands.
- **Locate before you read.** Before `Read`-ing a whole file to find one symbol, run
  `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-skeleton.sh <file-or-dir> [symbol]` — a mechanical,
  no-model-call structural extraction (real parsing via `ctags` when installed, regex fallback
  otherwise) that prints line numbers for declarations. Then `Read` with `offset`/`limit` around
  just that line, not the file end to end. This is this plugin's substitute for an AST/vector code
  index — see `reference/token-economy-prior-art.md` for why no such index is kept as persisted
  state.
- **Diff before you re-read.** If a file was already read earlier in the same task and the only
  question is "did it change since," run `git diff -- <path>` or `git status --porcelain -- <path>`
  instead of a full re-`Read` — the diff (or "no output" for unchanged) answers it directly.
- **Compress search and command output before it lands in context.** For a recursive text search
  expected to have many hits, run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-search-compress.sh <path>
  <pattern> [max-matches]` instead of a raw `Grep`/`rg` call — below the threshold it prints every
  match unchanged, above it a per-file breakdown plus the first N hits instead of a wall of text.
  For a command expected to produce a long dump (a full test run, a verbose build, a large `git
  log`), wrap it: `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-bash-compress.sh -- <command...>` —
  same threshold behavior, condensing to a head/tail plus any error/fail/warn lines when the output
  is long, passing through untouched (and the wrapped command's real exit code, always) when it
  isn't. Both log actual measured savings to `TOKEN_SAVINGS_LOG.md` — see `/kerrigan:savings`.
- **Pre-resolve context for dispatched agents; don't make each one re-derive it.** When a step is
  about to hand work to one or more agents that already-known context would answer (a slice, a
  skeleton, a specific diff), fetch it once in the dispatching turn and paste it into the prompt(s)
  directly. Each spawned agent starts with no memory of this conversation, so if it's left to
  re-run `slice`/`skeleton`/`Explore` itself, an *n*-agent swarm re-derives the same shared context
  *n* times over. `/kerrigan:orchestrate` step 5 applies this explicitly; it holds for any
  multi-agent dispatch, not just that command.
- **Batch small, related tasks into one agent, not one agent per task.** If several pool items
  share a directory and a role and are individually small, dispatching one agent to do all of them
  costs one agent's context-priming overhead instead of *n*. Split into separate agents when tasks
  touch unrelated areas, need different roles, or are large enough that one agent doing all of them
  would itself blow past a reasonable context budget.
- **These are standing rules for a model to follow, not a guarantee.** A project that wants the
  locate-before-you-read rule enforced automatically rather than relied on can opt into
  `scripts/hooks/kerrigan-read-skeleton-nudge.sh` (a `PreToolUse` hook, not installed by default —
  see `README.md`'s Hooks section). It never blocks a read; it only nudges.
- **Measure, don't assume.** `kerrigan-skeleton.sh`, `kerrigan-search-compress.sh`, and
  `kerrigan-bash-compress.sh` each log an actual before/after token estimate to
  `TOKEN_SAVINGS_LOG.md` whenever they compress something — `/kerrigan:savings` reports the
  aggregate. When judging whether this plugin's economy tooling is pulling its weight on a given
  project, read that report instead of assuming these techniques help in the abstract.
