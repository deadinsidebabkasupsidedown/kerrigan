# Changelog

## 1.0.0 — 2026-08-13

**Breaking:** restructured from a single root `SKILL.md` (invoked as `/kerrigan <subcommand>`)
into a proper multi-skill Claude Code plugin. Every subcommand is now its own skill under
`skills/<name>/SKILL.md`, invoked as `/kerrigan:<name>` — e.g. `/kerrigan backlog` is now
`/kerrigan:backlog`. This follows the namespacing every Claude Code plugin uses (`plugin:skill`),
which only applies once a `.claude-plugin/plugin.json` manifest is present — the single-skill
layout this replaces couldn't be namespaced without becoming the redundant `/kerrigan:kerrigan`.

- Added `.claude-plugin/plugin.json` manifest.
- Split the ~940-line `SKILL.md` into 18 per-command `skills/<name>/SKILL.md` files. Invoking one
  command now only loads that command's own body, not all eighteen — a real context-cost drop on
  every invocation, not just a reorganization.
- Extracted the standing cross-cutting sections into `reference/` (read on demand by the skills
  that cite them, not loaded automatically): `context-economy.md`, `writing-style.md`,
  `backlog-format.md`, `roster-management.md`, `slice-docs.md`.
- All internal path references now use `${CLAUDE_PLUGIN_ROOT}` instead of the hardcoded
  `.claude/skills/kerrigan/...`, so they resolve correctly regardless of where the plugin is
  actually installed from.
- Install/update mechanism is unchanged: still a git checkout at `.claude/skills/kerrigan/`,
  updated via `scripts/update.sh`. Adding the manifest to that same directory is what makes it
  auto-load as a plugin (`kerrigan@skills-dir`) instead of a plain skill — no change to the install
  step itself.

## Pre-1.0.0

Undocumented history as a single `SKILL.md` + `scripts/`, installed as a plain (unnamespaced)
skill. See git log for the incremental feature history (`init`, `backlog`/`audit`, `helicopter`/
`regroup`, roster management (`spawn`/`metamorphose`/`divide`), `decompose`/`mvp`, `orchestrate`/
`delegate`/`research`/`summarize`, `routinize`, `vibe`, `slice`).
