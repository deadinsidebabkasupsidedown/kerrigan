---
description: Refreshes SUMMARY.md at the project root plus a *.slice.md per key code directory — the standing architecture map any coding task orients from before exploring cold. Use when starting a coding task and the map looks stale/missing, or whenever the user asks directly.
user-invocable: true
argument-hint: ""
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

**Optional.** With `slices: off` (the default, `${CLAUDE_PLUGIN_ROOT}/reference/modes.md`) this runs only when the user asks for it directly; no other skill triggers it. On a very large codebase suggest a code index instead (`${CLAUDE_PLUGIN_ROOT}/reference/code-index.md`).

Refreshes the project's standing architecture map: `SUMMARY.md` at the project root, and one
`<dir>.slice.md` per key code directory. This is what lets any coding task — this plugin's own
skills, or a plain Claude Code session with no `/kerrigan` invocation at all — orient in one
script call plus a couple of short file reads instead of an open-ended tree walk. Unlike every
other file this plugin writes, `SUMMARY.md` and `*.slice.md` live in the *project's* tree, not
`${CLAUDE_PLUGIN_ROOT}` — they're meant to be committed like any other project doc (see
`${CLAUDE_PLUGIN_ROOT}/reference/slice-docs.md` for why that's different from everything else this
plugin generates). See `${CLAUDE_PLUGIN_ROOT}/reference/context-economy.md` for how these are
meant to be consumed day to day, not just produced here.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Scan mechanically, no model call.** Run
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-slice-scan.sh` — it finds every "key" directory
   (three or more recognized source files directly inside, or a crate/package manifest), and for
   each one plus the root reports `MISSING` / `STALE` / `CURRENT` by comparing the `sha=` marker
   embedded in the existing slice's first line against the last commit that actually touched that
   directory (plus any uncommitted changes there, minus the slice file's own not-yet-committed
   presence). Directories already `CURRENT` cost nothing beyond this scan — they're never
   re-dispatched.

2. **Skip straight to step 5 if everything reports `CURRENT`.** The common case (nothing changed
   since the last `/kerrigan:slice` run) should cost exactly one script call and no model dispatch
   at all — same discipline as `/kerrigan:orchestrate` step 1's reconcile-first pattern.

3. **Batch by cluster, not by leaf.** Group `MISSING`/`STALE` directories by their immediate parent
   (e.g. every `apps/web/src/pages/*` child that needs work goes in one batch) rather than
   dispatching one `Agent` call per directory — one comprehension pass over a parent's structure
   already covers what its children need, the same one-agent-per-leaf waste `orchestrate` step 4
   already avoids for task assignment. Dispatch one `Agent` call per batch (default model tier —
   this needs real code comprehension, not naming/digest work, so it isn't a `haiku` candidate the
   way `init`'s synthesis is), `run_in_background: true`, no worktree isolation needed (doc-only
   writes, same reasoning as `delegate` step 5's isolation-skip for standalone docs). Each dispatch
   gets: the batch's file listing (from the scan), the `sha=` value the scan already computed per
   directory (embed it verbatim — computing shas is a mechanical concern, not something to
   re-derive per file), and this format for every slice it writes:
   ```
   <!-- kerrigan-slice: sha=<sha> generated=<ISO date> -->
   # <path>

   <one-sentence purpose>

   ## Files
   - <file> — <one-line purpose>
   ...

   ## Depends on / used by
   - depends on: <paths>
   - used by: <paths>

   ## Conventions
   - <only if genuinely non-obvious — omit the whole section otherwise>
   ```
   Terse throughout (see `${CLAUDE_PLUGIN_ROOT}/reference/writing-style.md`) — a slice is a map,
   not an essay; well under 200 words unless the directory is genuinely large.

4. **Wait for every batch**, then write/refresh `SUMMARY.md` at the project root yourself — cheap
   aggregation over slices that now exist, so this doesn't need its own `Agent` dispatch: stack
   (from the scan's stack markers), top-level layout (one line per top-level dir, pointing at its
   slice or sub-slices), key entry points, a build/run pointer (to `README.md`, not duplicated
   here), and a flat table of every key directory → one-line purpose (pulled from each slice's own
   first content line, not re-synthesized). First line is the marker:
   `<!-- kerrigan-slice: sha=<HEAD sha from the scan> generated=<ISO date> -->`.

5. Report tersely: how many directories were `CURRENT`/`STALE`/`MISSING`, how many batches
   dispatched, whether `SUMMARY.md` was refreshed.

Natural trigger points: whenever `kerrigan-slice-scan.sh` or `kerrigan-slice-get.sh` reports
drift, after an `orchestrate` swarm touches new directories, or whenever the user asks directly.
Not on a schedule — same reasoning as the backlog review cadence note in
`${CLAUDE_PLUGIN_ROOT}/reference/backlog-format.md`.
