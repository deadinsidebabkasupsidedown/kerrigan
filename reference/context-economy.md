# Context economy

Standing operating rules — every skill in this plugin, and any plain coding task in a project this
plugin is installed in, follows these:

- **Orient from slices first, escalate to full reads only when a slice can't answer the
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
