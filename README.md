# kerrigan

A [Claude Code](https://claude.com/claude-code) skill for kanban-style backlog management, swarm
orchestration across specialized subagents, agent-roster management, and documentation research
on a single project.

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

Fifteen commands, in five groups:

| Group | Command | What it does |
|---|---|---|
| Setup | `init` | First-run bootstrap — maps the project's docs/roster/history without overwriting any of it. |
| Status / analysis | `backlog` | Prints the current backlog as-is — a status check, not a report. |
| | `audit` | Re-sorts and re-tags `BACKLOG.md`: flags weak/stale/underspecified items, splits every line into agent-doable vs. operator-only. |
| | `helicopter` | Birds-eye snapshot — synthesizes the backlog and recent project activity into a role-workload matrix and a task-relationship model. |
| | `regroup` | Rebalances the agent-roster's competency matrix against the latest `helicopter` snapshot. |
| Self-management | `evolve` | Reconciles this skill's own behavior against every other installed skill, marking capability that's redundant with one of them. |
| Roster management | `spawn <description>` | Adds a new, clearly-scoped agent to the roster from a text description — infers its tool grants and model tier from precedent. |
| | `metamorphose` | Rebuilds the whole roster from a tag cloud extracted across every current agent's description. |
| | `divide [role]` | Writes a role-fission graph: narrower or cheaper sub-roles a broad role could split into. Deliberately **not** consulted on every routing decision — only when the roster genuinely doesn't fit a task, or economizing is worth it. |
| Task planning | `decompose <item>` | Breaks one large or ambiguous task into atomic, agent-ready steps — or, if it's actually a business decision, a questionnaire for the human. |
| | `mvp <feature description>` | Scopes a minimal viable configuration and a brief post-MVP roadmap from a fed-in feature description. |
| Execution & knowledge | `orchestrate [description]` | Spawns a swarm of specialized agents to work multiple tasks concurrently, each in an isolated worktree. |
| | `delegate <task>` | Routes, files, and executes one task end to end via the cheapest good route. |
| | `research <topic>` | Spawns a small swarm of research angles and synthesizes a vision/concept/research doc. |
| | `summarize` | Rebuilds the project's documentation navigation index from what's actually on disk. |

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

It intentionally contains none of the skill's generated output. Eight files are read and written
by various commands, are `.gitignore`d in this repo, and live **only** inside each installed
copy — one accumulated history per project, never synced anywhere, never part of this
repository's history:

- `BACKLOG.md`, `DELEGATE_LOG.md`, `RESEARCH_LOG.md` — the original three logs.
- `PROJECT_MAP.md` — written once by `init`.
- `ROLE_MATRIX.md`, `TASK_MAP.md` — written by `helicopter`, refreshed by `regroup`/`metamorphose`.
- `COMPETENCY_GRAPH.md` — written by `divide`.
- `SKILL_TRAITS.md` — written by `evolve`.

An `update` is a `git pull` against tracked files only, so none of the above are ever at risk of
being overwritten, reset, or leaked into this repository's history.

## Adapting to a new project

`SKILL.md` names one concrete example roster (`dev-linear`, `dev-rnd`, `ux-designer`,
`project-researcher`, `product-manager`) throughout — that's deliberate; a skill file full of
placeholders routes worse than one with a real, working example. Adapting it to a new project
means swapping those names and roles for the new project's own, not stripping them out. `spawn`
is the intended way to grow the roster from there without hand-editing `SKILL.md`'s prose each
time a new role is needed; `init` is the intended way to orient the skill to a project it has
never seen before.
