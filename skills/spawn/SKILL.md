---
description: Adds a new, clearly-scoped agent to the roster from a free-text description. Use when the user wants a new agent added to the roster.
user-invocable: true
argument-hint: "<description>"
---

**Language & standards.** Reply in the user's language; prompts, agent hand-offs and state files in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). Follow the project's standards where they exist (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`). Workers run on `haiku`/`sonnet` with `model:` set explicitly (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`). End every report with the short critical review from `${CLAUDE_PLUGIN_ROOT}/reference/after-task.md`. Kerrigan's own state files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`, logs) live in the `state:` folder `kerrigan-init-check.sh` prints (or `kerrigan-config-check.sh state_dir`), never in the project root.

Adds a new, clearly-scoped agent to the roster from a free-text description — the standing way to
grow the team without hand-editing agent files from scratch each time.

**Init gate.** Run `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-init-check.sh` first — no model call. If
it reports `NOT_INITIALIZED`, stop here and ask the user whether to run `/kerrigan:init` now
(recommended) or proceed without it just this once; only continue once they've answered. See
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md`.

1. **Parse the description** into the same shape every existing `.claude/agents/*.md` file uses:
   a kebab-case `name`, a one-paragraph `description` that states what the role is *for*, what it
   explicitly does **not** do, and how it relates to the existing roster (mirror the voice of
   `product-manager.md`/`dev-linear.md` — concrete, not marketing copy), a `tools` allowlist,
   and a `model` tier.
   - If the description doesn't give you enough to write a real, non-vague competency pool —
     genuinely ambiguous domain, no sense of what it should *not* do — ask one round of
     clarifying questions rather than inventing scope. A well-specified description (most of
     them) doesn't need this.

2. **Infer tools conservatively**, from what the role actually needs to do, following the
   existing roster's own pattern as precedent (don't invent a new convention):
   - Pure analysis/planning, no code, no file writes → `Read, Grep, Glob, WebSearch, WebFetch,
     TaskCreate, TaskUpdate, TaskList, TaskGet` (the `product-manager` pattern).
   - Research that should produce written findings/docs → `WebSearch, WebFetch, Read, Grep, Glob,
     Write` (the `project-researcher` pattern).
   - Code-writing, no external research needed → `Read, Edit, Write, Bash, Grep, Glob` (the
     `dev-linear`/`ux-designer` pattern).
   - Code-writing that also needs to evaluate external libraries/approaches → add `WebSearch,
     WebFetch` to the above (the `dev-rnd` pattern).
   Never grant `Agent`, `Artifact`, `ExitPlanMode`, or `NotebookEdit` to a spawned role unless the
   description explicitly calls for it (none of the base five have them). When genuinely unsure,
   grant less and note in your report that the user may want to widen it.

3. **Infer the model tier**: `sonnet` is the default (four of the five base roles use it).
   Workers do not get `opus` (`${CLAUDE_PLUGIN_ROOT}/reference/model-tiers.md`): deep open-ended
   reasoning stays with the orchestrator in the main thread. `haiku` only for roles explicitly described as
   narrow, mechanical, high-volume, or cost-sensitive — this is also the tier `/kerrigan:divide`'s
   fission graph reaches for, so a spawned role that's clearly a *narrow specialist* rather than a
   generalist is a candidate for `haiku` from the start.

4. **Template it via script, don't hand-format frontmatter.** With `name`/`description`/`tools`/
   `model` decided (steps 1-3) and the system-prompt body drafted (source-of-truth docs and
   standing constraints, matching the existing roster's structure), call
   Write the description and body in English (`${CLAUDE_PLUGIN_ROOT}/reference/language.md`). If the
   role belongs to a project with standards, the body starts with the standards dispatch block
   (`${CLAUDE_PLUGIN_ROOT}/reference/standards.md`); in workspace mode the name is
   `<project>-<role>`. Call
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-spawn.sh <name> <model> "<tools-csv>" -` piping in the
   description line, a blank line, then the body. YAML frontmatter quoting/indentation is a
   mechanical concern — the script gets it right every time instead of spending output tokens
   re-deriving correct formatting per spawn.

4b. **Where it goes.** If `.claude/agents/` already has 20 or more roles, or `roles_path` is set,
   write the role to the catalog instead (`${CLAUDE_PLUGIN_ROOT}/reference/role-catalog.md`):
   `KERRIGAN_SPAWN_DIR=<catalog folder> kerrigan-spawn.sh ...`, and add 3-6 lowercase `tags`
   (domain, stack, action) to the description line's frontmatter via `KERRIGAN_SPAWN_TAGS`. Model
   tier for a spawned worker is `haiku` or `sonnet` only (`reference/model-tiers.md`); `opus` only
   if the user asks.

5. **Register it** so routing actually finds it: add one line to `ROLE_MATRIX.yaml` (create the
   file with just this entry if `helicopter` hasn't run yet) recording the name, one-line
   competency summary, spawn date, and what prompted the spawn. `orchestrate`/`decompose`'s role-
   mapping lists already say to check `.claude/agents/*.md` for the full current roster rather than
   assuming a fixed five — a spawned role needs no further wiring to become selectable.

6. Report tersely: name, one-line competency summary, tools granted, model tier, file path.
