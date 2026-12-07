---
description: Auto-generates a local script for a repeated mechanical operation, removing the model from the loop for it going forward. Use when the user wants a repeated manual operation turned into a script, or the same mechanical thing has been asked for 2+ times.
user-invocable: true
argument-hint: "<description of a repeated operation>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Auto-generates a local script for a mechanical, deterministic operation that keeps getting asked
for by hand — the point being to fully remove the model from the loop for that operation going
forward, not just to make one invocation cheaper.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Take the operation.** Either an explicit call (`/kerrigan:routinize <description>`) or a
   self-noticed pattern — `delegate`/`audit`/the user asking the same mechanical thing 2+ times is
   a candidate worth flagging even without an explicit invocation.

2. **Confirm it's genuinely mechanical before writing anything.** Routinize is for typing, not
   thinking: no judgment calls, no natural-language synthesis, no "it depends" branches that need a
   model to resolve. If the operation actually needs reasoning (picking between options, writing
   prose, deciding scope), say so and decline — that belongs to a real `/kerrigan` skill, not a
   static script. A quick test: could this be written once and run unattended forever without ever
   needing to "understand" anything new? If not, it isn't a routinize candidate.

3. **Write the script** to `${CLAUDE_PLUGIN_ROOT}/scripts/local/<slug>.sh` (or `.py` if the
   operation is more natural in Python — e.g. structured data munging). This directory is
   gitignored like every other state file: it's project-specific automation, not plugin code, and
   isn't touched by an update.

4. **Register it** in `<state>/ROUTINES.md` (gitignored): one line — name, one-line
   purpose, invocation (`bash ${CLAUDE_PLUGIN_ROOT}/scripts/local/<slug>.sh [args]`).

5. Report tersely: script path, exactly what it replaces, and the direct invocation for next time
   — the whole point is that the *next* time this comes up, it's a shell command, not a
   `/kerrigan` call at all.
