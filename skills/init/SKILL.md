---
description: First-run bootstrap that maps a project — or every project in a workspace one directory up — including each project's own harness (CLAUDE.md, skills, agents, standards), generates the agents they need, and offers to fill missing config. Never overwrites existing files. Use when the user wants the project mapped for the first time, or before any other /kerrigan command on a project that has never used this plugin before.
user-invocable: true
argument-hint: ""
---

First-run bootstrap: gathers the project's existing structure and relationships so every other
command has real grounding instead of guessing on its first invocation. Never overwrites
existing project files. Its map lives in kerrigan's state folder (`<state>` below: the `state:` line of `kerrigan-init-check.sh`, normally `${CLAUDE_PLUGIN_ROOT}`); the only files it creates
outside it (agents, missing config) are created after the user says yes.

Every other command in this plugin (except `config` and `compat`) now gates on `init` having run —
see `${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md` — so this is the thing that should run first on
a project that's never used this plugin before, not just a nice-to-have.

**Rules.** Read `${CLAUDE_PLUGIN_ROOT}/reference/rules.md` once per session and follow it. `init` needs a human: under `autonomy: unattended` (`KERRIGAN_AUTONOMY`) print `KERRIGAN_BLOCKED: init needs a human` and stop.

Language: reply in the user's language, work in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Synthesis runs on `haiku` (`reference/model-tiers.md`); end the report with the review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`.

1. **Scan mechanically, no model call.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init.sh`. It
   detects the mode itself: `single` (the root is one git project) or `workspace` (kerrigan sits
   one directory above several projects, `${CLAUDE_PLUGIN_ROOT}/reference/workspace.md`). For each
   project it lists the internal harness: `CLAUDE.md` and its `@` imports, deviations section,
   `.claude/skills`, `.claude/agents`, settings, `docs/standards` version, specs, ADRs, make
   targets, stack markers, docs, recent history. Paths only, no file contents.
2. **Synthesize on the cheap tier.** Dispatch a single `Agent` call with `model: "haiku"`
   (foreground) carrying the script's output, in English. Ask it to produce the
   `PROJECT_MAP.yaml` content. For each project it also reads that project's `CLAUDE.md` (only
   that file, not its imports) to fill: one-line purpose, check command, ticket key if written
   there, and the list of deviations. Ask it for the agent roles each project needs, derived from
   the stack markers and the `CLAUDE.md` folder table (e.g. backend, frontend, mobile), minus
   roles the project already has.
3. Where the digest leaves something a later command will need genuinely missing or ambiguous (no
   clear backlog source, more than one file that could be "the roadmap", no check command) ask
   the user rather than letting the haiku pass guess. `AskUserQuestion` for ≤4 questions/≤4
   options, conversationally otherwise.
4. Write `<state>/PROJECT_MAP.yaml` (gitignored) as plain YAML:
   ```yaml
   mode: workspace            # single | workspace
   projects:
     - path: ad
       purpose: "..."
       stack: [laravel, react, flutter]
       instructions: [ad/CLAUDE.md]
       imports: [ad/docs/standards/rules/git.md, ...]
       deviations: ["GIT-9: main branch is master"]
       standards: {source: local, path: ad/docs/standards, version: v1.4.0}
       skills: [{name: nls-spec, path: ad/.claude/skills/nls-spec/SKILL.md}]
       agents: [ad-backend, ad-frontend]
       check: make check
       missing: [settings]
       docs: [{path, purpose}]
   sources: {backlog: ..., roadmap: ...}
   ```
   In `single` mode, `projects:` has one entry with `path: .`. This is what every other command
   orients from: where to look, never a copy of any doc's content.
5. **Generate the agents the projects need.** For every role from step 2 that has no agent yet,
   create it the `/kerrigan:spawn` way (`kerrigan-spawn.sh`), in English, named `<project>-<role>`
   in workspace mode. Its body names the project path, says to read the project's `CLAUDE.md`
   first, lists its rule IDs and check command, and carries the dispatch block from
   `${CLAUDE_PLUGIN_ROOT}/reference/standards.md`. A project agent that already exists inside
   the project is copied up under the prefixed name rather than regenerated. Show the list of
   agents to create and ask once before writing them.
6. **Offer to fill in missing config** per `${CLAUDE_PLUGIN_ROOT}/reference/workspace.md`
   ("Filling in missing config"): standards copy via `bin/sync`, `CLAUDE.md` from the template,
   `.claude/settings.json`. One list, one question, never overwrite, never invent values.
7. **Plain or kanban start.** Ask once whether the user wants a plain start (kerrigan works on
   what it's asked, no backlog) or a kanban start (`BACKLOG.md` as the task pool), and record it
   via `/kerrigan:config` (`${CLAUDE_PLUGIN_ROOT}/reference/modes.md`). Only for kanban, offer to
   scaffold `<state>/BACKLOG.md` empty. Also record `code_index:` in the map (a code
   index MCP server's name if one is configured in `.mcp.json`, else `none`); on a large repo with
   none, suggest one (`${CLAUDE_PLUGIN_ROOT}/reference/code-index.md`).
8. Report tersely, in the user's language: mode, projects mapped, agents created, config filled,
   what was asked, the path written.
9. **Offer `/kerrigan:config` immediately after, if it hasn't run yet.** Check
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-config-check.sh task_source`. A "no config yet"
   result means the project has never answered the task-source/commit-permission/standards
   questions. Ask whether to run `/kerrigan:config` now, in the same turn.

10. **Route plain requests to kerrigan.** Unless the project's `CLAUDE.md` already mentions
    `/kerrigan:go`, offer (in the same question round as step 9) to append two lines to it —
    create the file if missing — so every future session hands work to kerrigan without the
    user naming it:
    ```
    ## Kerrigan
    For any request to build, add, fix, change, port or ship something here, use the `/kerrigan:go` skill.
    ```
    Skip when the user declines; the skill's own description still routes most requests.
