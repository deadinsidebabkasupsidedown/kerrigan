# Modes: plain or kanban, slices on or off

Kanban upkeep and the slice map are optional. Both are set in `KERRIGAN_CONFIG.yaml` by
`/kerrigan:config` and read with `kerrigan-config-check.sh workflow` / `... slices`.

## `workflow: plain` (default)

Kerrigan works on the task in front of it. No `BACKLOG.md` is created, read or updated:

- `orchestrate` builds its pool only from the description given (via `decompose`) or from the
  port registry (`/kerrigan:port`), skips its reconcile step 1 and close-the-loop step.
- `delegate` skips filing the task in `BACKLOG.md` and closing it there.
- `audit`, `backlog`, `helicopter`, `regroup` say kanban is off and offer to turn it on.

## `workflow: kanban`

The original behavior: `BACKLOG.md` is the task pool, kept honest by `orchestrate`'s reconcile
step, `audit` and `helicopter`. `init` asks which start the user wants on a fresh project.

## `slices: off` (default)

`SUMMARY.md` and `*.slice.md` are written only when the user runs `/kerrigan:slice`. Skills do
not ask to refresh them. If slices already exist, they are still read (cheaply, via
`kerrigan-slice-get.sh`), and a stale flag is ignored rather than acted on.

## `slices: on`

The original behavior: skills orient from slices first and offer `/kerrigan:slice` when they are
missing or stale.

On a very large codebase prefer a code index (`reference/code-index.md`) over slices: the first
slice build there is expensive and goes stale quickly.
