# kerrigan

A [Claude Code](https://claude.com/claude-code) skill for kanban-style backlog management, swarm
orchestration across specialized subagents, agent-roster management, documentation research, and
light automation on a single project.

It is a separately versioned, independently installable and updatable skill — the same
relationship the [`impeccable`](https://www.npmjs.com/package/impeccable) design skill has to the
projects that use it, rather than something hand-copied into one project's `.claude/skills/`.

## What it does

`kerrigan` turns a `BACKLOG.md` file and a roster of specialized subagents into a working
orchestration loop: it reads what's actually pending, decides who (which agent role) should do
each piece, and either hands work off one task at a time or spins up a concurrent swarm — each
agent isolated in its own git worktree so unattended runs stay reversible. It also manages its
own roster over time — adding, splitting, and rebalancing agent roles as the project's real needs
change — and reconciles its own behavior against whatever other skills are installed alongside it.

Every command is built to spend as little model reasoning as it can get away with: mechanical
scanning/extraction/logging is pushed into small local scripts under `scripts/`, machine-consulted
snapshots are written as flat YAML instead of prose Markdown, subagent dispatches carry only the
slice of a doc that's actually needed (headers, diffs, a single section) instead of full files, and
cheap routing/synthesis steps run on the `haiku` model tier rather than the default.

Eighteen commands, in eight groups:

| Group | Command | What it does |
|---|---|---|
| Setup | `init` | First-run bootstrap — maps the project's docs/roster/history without overwriting any of it. Scanning runs via `kerrigan-init.sh`; synthesis runs on `haiku`. |
| Status / analysis | `backlog` | Prints the current backlog as-is — a status check, not a report, no model call. |
| | `audit` | Re-sorts and re-tags `BACKLOG.md`: flags weak/stale/underspecified items, splits every line into agent-doable vs. operator-only. Dispatches ADR/vision doc headers and a `git diff` since the last audit, not full files. |
| | `helicopter` | Birds-eye snapshot — synthesizes the backlog and recent project activity into a role-workload matrix and a task-relationship model, written as YAML. |
| | `regroup` | Rebalances the agent-roster's competency matrix against the latest `helicopter` snapshot. Only opens the competency graph if a split candidate actually surfaces. |
| Self-management | `evolve` | Reconciles this skill's own behavior against every other installed skill, marking capability that's redundant with one of them. Reads only their frontmatter. |
| Roster management | `spawn <description>` | Adds a new, clearly-scoped agent to the roster from a text description — infers its tool grants and model tier from precedent, templated via `kerrigan-spawn.sh`. |
| | `metamorphose` | Rebuilds the whole roster from a tag cloud extracted mechanically (`Grep`/`Bash`) across every current agent's description before any model pass. |
| | `divide [role]` | Writes a YAML role-fission graph: narrower or cheaper sub-roles a broad role could split into. Deliberately **not** consulted on every routing decision — only when the roster genuinely doesn't fit a task, or economizing is worth it. |
| Task planning | `decompose <item>` | Breaks one large or ambiguous task into a strict JSON pool of atomic, agent-ready steps — or, if it's actually a business decision, a questionnaire for the human. |
| | `mvp <feature description>` | Scopes a minimal viable configuration and a brief post-MVP roadmap from a fed-in feature description. Dispatched with only the Non-goals table and `## Next`, not the full doc set. |
| Execution & knowledge | `orchestrate [description]` | Spawns a swarm of specialized agents to work multiple tasks concurrently, each in an isolated worktree. Reconciles via `kerrigan-reconcile.sh` first, escalating to a model pass only on actual drift. |
| | `delegate <task>` | Routes, files, and executes one task end to end via the cheapest good route. Routing runs on `haiku`; the log line is appended via `kerrigan-log.sh`. |
| | `research <topic>` | Spawns a small swarm of research angles and synthesizes a vision/concept/research doc. Subagents are forbidden from writing files; one synthesis pass. |
| | `summarize` | Rebuilds the project's documentation navigation index from what's actually on disk, by grepping titles/status lines rather than reading full files. |
| Context & architecture | `slice` | Refreshes `SUMMARY.md` (project root) and a `*.slice.md` per key code directory — the standing architecture map any coding task, `/kerrigan`-driven or not, orients from before exploring cold. Scanning and retrieval are plain scripts (`kerrigan-slice-scan.sh`, `kerrigan-slice-get.sh`), callable directly without invoking this skill at all. |
| Automation | `routinize <description>` | Auto-generates a local script for a repeated mechanical operation — takes the model fully out of the loop for it going forward. |
| Meta-orchestration | `vibe <idea>` | Autonomous chain — `research → mvp → decompose → spawn → audit` — taking an abstract idea to 100% build-ready without spawning the execution swarm itself. |

Full command semantics — exact algorithms, file formats, and the reasoning behind each step —
live in [`SKILL.md`](SKILL.md). This README is the map; `SKILL.md` is the territory.

## Requirements

- [Claude Code](https://claude.com/claude-code), with Skill, Agent, and Task-tool support.
- `git`.
- A project with its own `.claude/agents/*.md` custom subagent definitions. `kerrigan` routes
  work to named roles — `dev-linear`, `dev-rnd`, `ux-designer`, `project-researcher`,
  `product-manager` are the concrete example roster `SKILL.md` ships with; see
  [Adapting to a new project](#adapting-to-a-new-project) below.

## Install

```bash
git clone git@github.com:deadinsidebabkasupsidedown/kerrigan.git /path/to/your-project/.claude/skills/kerrigan
```

Then run `/kerrigan init` from inside that project, or create the state files by hand (empty is
fine — every command that reads one handles "doesn't exist yet" gracefully):

```bash
cd /path/to/your-project/.claude/skills/kerrigan
touch BACKLOG.md DELEGATE_LOG.md RESEARCH_LOG.md
```

## Update

```bash
.claude/skills/kerrigan/scripts/update.sh
```

This runs a real `git pull --ff-only` against whatever remote the installed copy was cloned from
— the credential-free equivalent of `npx impeccable update`. A real npm-published `npx kerrigan
update` would need a published package and isn't set up (yet).

## Code vs. state

This repository is the **source of truth for the skill's code** — `SKILL.md` and `scripts/`.
Everything an update touches lives here and only here.

It intentionally contains none of the skill's generated output. Ten files/paths are read and
written by various commands, are `.gitignore`d in this repo, and live **only** inside each
installed copy — one accumulated history per project, never synced anywhere, never part of this
repository's history:

- `BACKLOG.md`, `DELEGATE_LOG.md`, `RESEARCH_LOG.md` — the original three logs.
- `PROJECT_MAP.yaml` — written once by `init`.
- `ROLE_MATRIX.yaml`, `TASK_MAP.yaml` — written by `helicopter`, refreshed by `regroup`/`metamorphose`.
- `COMPETENCY_GRAPH.yaml` — written by `divide`.
- `SKILL_TRAITS.md` — written by `evolve`.
- `.last_audit_sha` — written by `audit`, so the next run can diff instead of re-reading whole.
- `ROUTINES.md` — an index of scripts written by `routinize`.
- `scripts/local/` — the actual scripts `routinize` generates, per project.

An `update` is a `git pull` against tracked files only, so none of the above are ever at risk of
being overwritten, reset, or leaked into this repository's history.

`SUMMARY.md` and every `*.slice.md` that `slice` writes are the one deliberate exception to this
whole split: they live in the *installing project's* own tree (project root, and inside its own
code directories), not in `.claude/skills/kerrigan/`, and they're meant to be committed to that
project's own history like any other doc — the same category `docs/README.md` (written by
`summarize`) is already in.

## Adapting to a new project

`SKILL.md` names one concrete example roster (`dev-linear`, `dev-rnd`, `ux-designer`,
`project-researcher`, `product-manager`) throughout — that's deliberate; a skill file full of
placeholders routes worse than one with a real, working example. Adapting it to a new project
means swapping those names and roles for the new project's own, not stripping them out. `spawn`
is the intended way to grow the roster from there without hand-editing `SKILL.md`'s prose each
time a new role is needed; `init` is the intended way to orient the skill to a project it has
never seen before.
