# `SUMMARY.md` / `*.slice.md`

The one deliberate exception to "this plugin's output lives in its own directory": `SUMMARY.md`
(project root) and every `<dir>.slice.md` (written by `/kerrigan:slice`) live in the *project's*
own tree, get committed to the project's own history, and are meant to be read directly by name —
same category as `docs/README.md` (written by `/kerrigan:summarize`), not the same category as
`ROLE_MATRIX.yaml`/`TASK_MAP.yaml`/etc. (see `reference/roster-management.md`). `/kerrigan:init`'s
"never writes to, nor overwrites, any project documentation" rule doesn't apply to
`/kerrigan:slice` — writing real, committed project documentation is `slice`'s entire job, the
same way it's already `/kerrigan:research`'s job for `docs/vision/`, `docs/design/`,
`docs/research/`.
