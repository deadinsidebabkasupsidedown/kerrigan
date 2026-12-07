---
description: Legacy syntax bridge. Use when the user types "/kerrigan <subcommand>" with a space (e.g. "/kerrigan vibe <idea>"): run /kerrigan:<subcommand> instead.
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
