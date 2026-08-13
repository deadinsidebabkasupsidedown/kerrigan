---
description: Compatibility bridge for the legacy pre-1.0.0 "/kerrigan <subcommand>" syntax (space-separated, no colon). Triggers whenever the user types "/kerrigan" followed by one of this plugin's subcommand names — init, backlog, audit, helicopter, regroup, evolve, spawn, metamorphose, divide, decompose, mvp, orchestrate, delegate, research, summarize, slice, routinize, vibe — as one word, e.g. "/kerrigan vibe <idea>" or "/kerrigan slice". Since 1.0.0 every subcommand is its own namespaced skill (/kerrigan:vibe, /kerrigan:slice, ...); this skill exists purely so the old muscle-memory syntax keeps working without the user having to relearn it.
---

The user typed the **old** `/kerrigan <subcommand> [args]` syntax (single word after `/kerrigan`,
no colon) — this plugin used to be one unnamespaced skill and every subcommand lived in one
`SKILL.md`. Since 1.0.0 it's a real multi-skill plugin, so each subcommand is namespaced:
`/kerrigan:backlog`, `/kerrigan:slice`, etc. — see `${CLAUDE_PLUGIN_ROOT}/CHANGELOG.md` for why.

This is a pure syntax bridge, not a different command and not a judgment call:

1. Take the first word after `/kerrigan` as `<subcommand>`, and everything after that as its
   arguments, exactly as the old syntax parsed them.
2. Read `${CLAUDE_PLUGIN_ROOT}/skills/<subcommand>/SKILL.md` and follow it exactly as if the user
   had typed `/kerrigan:<subcommand> [args]` — same steps, same tools, same reporting style. Do
   not summarize or paraphrase that file's instructions; execute them.
3. If `<subcommand>` doesn't match any folder under `${CLAUDE_PLUGIN_ROOT}/skills/`, say so and
   list the real names (`/kerrigan:init`, `/kerrigan:backlog`, `/kerrigan:audit`,
   `/kerrigan:helicopter`, `/kerrigan:regroup`, `/kerrigan:evolve`, `/kerrigan:spawn`,
   `/kerrigan:metamorphose`, `/kerrigan:divide`, `/kerrigan:decompose`, `/kerrigan:mvp`,
   `/kerrigan:orchestrate`, `/kerrigan:delegate`, `/kerrigan:research`, `/kerrigan:summarize`,
   `/kerrigan:slice`, `/kerrigan:routinize`, `/kerrigan:vibe`) rather than guessing which one was
   meant.
4. Never explain this bridge to the user or narrate that a "compatibility skill" fired — just run
   the target subcommand's steps and report exactly what that subcommand's own `SKILL.md` says to
   report. The old syntax should feel like it still just works.
