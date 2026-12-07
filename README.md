# kerrigan

A [Claude Code](https://claude.com/claude-code) plugin for kanban-style backlog management, swarm
orchestration across specialized subagents, agent-roster management, documentation research, and
light automation on a single project.

It is a separately versioned, independently installable and updatable plugin — the same
relationship the [`impeccable`](https://www.npmjs.com/package/impeccable) design skill has to the
projects that use it, rather than something hand-copied into one project's `.claude/skills/`.

## How to use it

Open Claude Code in the project and write what you want, in any language:

> add a CSV export for orders, cover it with tests, push and open a PR

`/kerrigan:go` picks it up (its description routes plain requests to it; `init` can also add a
two-line note to `CLAUDE.md`). In that one session it:

1. asks at most one round of questions, only what the code and docs cannot answer;
2. plans, journals every task (`kerrigan-run.sh`), and runs parallel `haiku`/`sonnet` agents in
   isolated worktrees, wave after wave, until everything is done or needs you;
3. checks every result (`kerrigan-verify.sh`), retries a failure once on a stronger model in the
   same worktree;
4. merges the task branches into `kerrigan/<run>`, checks again, and delivers as far as you
   allowed: local commit, push, PR, or merge after green CI (`kerrigan-ship.sh`);
5. reports in your language: result, what was checked, what is blocked and why, real tokens.

**What it may do with git** is up to you. The standing level is `git_permissions` in the config
(`commit` on its own branches by default; `push`, `pr`, `merge`, or `none`). To allow more for
one job, just say it in the request: "push it", "open a PR", "merge when the tests are green". That
grant lasts for that job only. It never force-pushes, never commits to your branch directly, and
never merges a red or unchecked result.

"continue" resumes an unfinished run from its journal. For runs with nobody at the keyboard
(CI, cron), see [Autonomous runs](#autonomous-runs).

## What it does

`kerrigan` turns a `BACKLOG.md` file and a roster of specialized subagents into a working
orchestration loop: it reads what's actually pending, decides who (which agent role) should do
each piece, and either hands work off one task at a time or spins up a concurrent swarm — each
agent isolated in its own git worktree so unattended runs stay reversible. It also manages its
own roster over time — adding, splitting, and rebalancing agent roles as the project's real needs
change — reconciles its own behavior against whatever other skills are installed alongside it, and
maintains a standing architecture map (`SUMMARY.md` + per-directory `*.slice.md`) so any coding
task, `/kerrigan`-driven or not, orients from a compact map instead of an open-ended tree walk.

Every command is built to spend as little model reasoning as it can get away with: mechanical
scanning/extraction/logging is pushed into small local scripts under `scripts/`, machine-consulted
snapshots are written as flat YAML instead of prose Markdown, subagent dispatches carry only the
slice of a doc that's actually needed (headers, diffs, a single section) instead of full files,
cheap routing/synthesis steps run on the `haiku` model tier rather than the default, symbol lookups
go through a mechanical skeleton extraction (`kerrigan-skeleton.sh`) before ever reading a whole
file, oversized search/command output is condensed by `kerrigan-search-compress.sh`/
`kerrigan-bash-compress.sh` instead of dumped raw, an opt-in `PreToolUse` hook can enforce the
skeleton-before-read rule automatically instead of relying on a model remembering it, swarm
dispatches pre-resolve shared context once instead of letting every agent re-derive it, and —
because this is a real multi-skill plugin — invoking one command only ever loads that command's own
`SKILL.md`, not the other twenty-two. `reference/context-economy.md` and
`reference/writing-style.md` state these as standing rules, not habits repeated per command;
`reference/token-economy-prior-art.md` records what was surveyed from comparable tools and why a
DB/vector-index approach was deliberately not adopted; `/kerrigan:savings` reports what this
tooling has actually measured, not just what it's designed to do.

Every command except `init`, `config`, and `compat` refuses to guess on a project it hasn't been
told about: it checks for `init` having run first (`reference/init-gate.md`) and asks before
proceeding on an unmapped project. Git actions go only as far as the user allowed: `git_permissions` in `KERRIGAN_CONFIG.yaml`
(`none`, `commit` on kerrigan's own branches by default, `push`, `pr`, `merge`), or a grant said
in the request itself for that one job (`reference/commit-policy.md`).

Twenty-two commands, in ten groups. Every command is a separate skill, invoked as
`/kerrigan:<name>` (see [Command namespacing](#command-namespacing) below for why):

| Group | Command | What it does |
|---|---|---|
| Front door | `go <what you want>` | Takes a plain-language request to done in one session: one round of questions at most, plan, parallel agents in worktrees, checks, one retry on a stronger model, integration, and delivery (commit / push / PR / merge) as far as `git_permissions` or the request itself allows. Picked up automatically from plain requests. |
| Setup | `init` | First-run bootstrap — maps the project's docs/roster/history without overwriting any of it. Scanning runs via `kerrigan-init.sh`; synthesis runs on `haiku`. Offers to run `config` immediately after, if it hasn't run yet. |
| | `config` | Interviews the user once about task source (internal backlog / external tracker / none) and whether commits are ever allowed without asking — writes `KERRIGAN_CONFIG.yaml`, which every other command checks before assuming either. Exempt from the init gate; must work on a project `init` hasn't touched yet. |
| Request quality | `clarify` | Turns a vague change/build request ("paint the button") into a concrete, checkable acceptance criterion before any action, per Claude Code's own best-practices guidance. Caches question templates per task shape (`kerrigan-ac-lookup.sh`/`kerrigan-ac-save.sh`, no model call for the cache check) so a recurring task type doesn't re-derive its question set from scratch. Skips entirely for requests that are already concrete, or exploratory. |
| Integrations | `mcp <what you want connected>` | Interviews the user about an external tool/service to connect (reusing the same AC cache as `clarify`), verifies a real MCP server exists for it (never guesses a package/URL from memory), gets explicit commitment before configuring anything, writes it via the real `claude mcp add` CLI at the right scope, and leaves a `docs/mcp-setup.md` TODO for whatever only the human can do (a token, an OAuth sign-in). |
| Status / analysis | `backlog` | Prints the current backlog as-is — a status check, not a report, no model call. |
| | `audit` | Re-sorts and re-tags `BACKLOG.md`: flags weak/stale/underspecified items, splits every line into agent-doable vs. operator-only. Dispatches ADR/vision doc headers and a `git diff` since the last audit, not full files. |
| | `helicopter` | Birds-eye snapshot — synthesizes the backlog and recent project activity into a role-workload matrix and a task-relationship model, written as YAML. |
| | `regroup` | Rebalances the agent-roster's competency matrix against the latest `helicopter` snapshot. Only opens the competency graph if a split candidate actually surfaces. |
| | `savings` | Prints `TOKEN_SAVINGS_LOG.md` as an aggregated report — measured before/after token estimates, not a projection. No model call; backed by `kerrigan-savings-report.sh`. |
| Self-management | `evolve` | Reconciles this plugin's own behavior against every other installed skill, marking capability that's redundant with one of them. Reads only their frontmatter. |
| Roster management | `spawn <description>` | Adds a new, clearly-scoped agent to the roster from a text description — infers its tool grants and model tier from precedent, templated via `kerrigan-spawn.sh`. |
| | `metamorphose` | Rebuilds the whole roster from a tag cloud extracted mechanically (`Grep`/`Bash`) across every current agent's description before any model pass. |
| | `divide [role]` | Writes a YAML role-fission graph: narrower or cheaper sub-roles a broad role could split into. Deliberately **not** consulted on every routing decision — only when the roster genuinely doesn't fit a task, or economizing is worth it. |
| Task planning | `decompose <item>` | Breaks one large or ambiguous task into a strict JSON pool of atomic, agent-ready steps — or, if it's actually a business decision, a questionnaire for the human. |
| | `mvp <feature description>` | Scopes a minimal viable configuration and a brief post-MVP roadmap from a fed-in feature description. Dispatched with only the Non-goals table and `## Next`, not the full doc set. |
| Execution & knowledge | `orchestrate [description]` | Spawns a swarm of specialized agents to work multiple tasks concurrently, each in an isolated worktree. Reconciles via `kerrigan-reconcile.sh` first, escalating to a model pass only on actual drift. |
| | `delegate <task>` | Routes, files, and executes one task end to end via the cheapest good route. Routing runs on `haiku`; the log line is appended via `kerrigan-log.sh`. |
| | `research <topic>` | Spawns a small swarm of research angles and synthesizes a vision/concept/research doc. Subagents are forbidden from writing files; one synthesis pass. |
| | `summarize` | Rebuilds the project's documentation navigation index from what's actually on disk, by grepping titles/status lines rather than reading full files. |
| Context & architecture | `slice` | Refreshes `SUMMARY.md` (project root) and a `*.slice.md` per key code directory — the standing architecture map any coding task orients from before exploring cold. Scanning and retrieval are plain scripts (`kerrigan-slice-scan.sh`, `kerrigan-slice-get.sh`), callable directly without invoking this skill at all. Three more standalone scripts round out this plugin's no-DB substitute for AST/vector code search and search/output compression — none require invoking a skill: `kerrigan-skeleton.sh <file-or-dir> [symbol]` extracts declaration-level signatures and line numbers (real parsing via `ctags` when installed, regex fallback otherwise) so a task can `Read` just the relevant lines instead of a whole file; `kerrigan-search-compress.sh <path> <pattern> [max]` condenses a recursive grep/`rg` past a match-count threshold to a per-file breakdown plus the first N hits; `kerrigan-bash-compress.sh -- <command...>` condenses any command's output past a line threshold to a head/tail plus error/fail/warn lines. See `reference/token-economy-prior-art.md` for what these adapt from (and decline from) the surveyed tools, and `/kerrigan:savings` for measured impact. |
| Automation | `routinize <description>` | Auto-generates a local script for a repeated mechanical operation — takes the model fully out of the loop for it going forward. |
| Meta-orchestration | `vibe <idea>` | Autonomous chain — `research → mvp → decompose → spawn → audit` — taking an abstract idea to 100% build-ready without spawning the execution swarm itself. |

Full command semantics — exact algorithms, file formats, and the reasoning behind each step —
live in each command's own `skills/<name>/SKILL.md`. This README is the map; the individual skill
files are the territory. Standing rules that apply across every command live in `reference/`.

## Requirements

- [Claude Code](https://claude.com/claude-code) v2.1.221 or later (for plugin manifest support),
  with Skill, Agent, and Task-tool support.
- `git`.
- A project with its own `.claude/agents/*.md` custom subagent definitions. `kerrigan` routes
  work to named roles — `dev-linear`, `dev-rnd`, `ux-designer`, `project-researcher`,
  `product-manager` are the concrete example roster the skills ship with; see
  [Adapting to a new project](#adapting-to-a-new-project) below.

## Install

From the marketplace in this repository (once per machine; available in every project):

```
/plugin marketplace add deadinsidebabkasupsidedown/kerrigan
/plugin install kerrigan@kerrigan
```

or from a shell: `claude plugin marketplace add deadinsidebabkasupsidedown/kerrigan && claude
plugin install kerrigan@kerrigan`. Add `--scope project` to the install to share it with your
team through `.claude/settings.json`. Then, in each project, run `/kerrigan:init` once. State
files live in `<project>/.claude/kerrigan/`, which ignores itself in git.

Alternative, one project only: clone it into the project and Claude Code loads it as a
skills-directory plugin (`kerrigan@skills-dir`) after you trust the folder (`/reload-plugins` if
Claude Code is already running). State files then live in the clone.

```bash
git clone https://github.com/deadinsidebabkasupsidedown/kerrigan.git .claude/skills/kerrigan
echo ".claude/skills/kerrigan/" >> .gitignore
```

Measured with `claude plugin details kerrigan@kerrigan`: ~1.8k tokens always on (the 25 skill
descriptions), 0.3k–3k more when a skill runs.

## Standards, workspaces and language

- **Workspace mode.** Clone kerrigan into `<parent>/.claude/skills/kerrigan`, where `<parent>`
  holds several project repos, and run `/kerrigan:init` from `<parent>`. It maps every project's
  own harness (`CLAUDE.md`, skills, agents, standards), generates the agents they need and offers
  to fill missing config. See `reference/workspace.md`.
- **Standards.** If a project has written standards (`docs/standards/`, `CLAUDE.md` deviations),
  every command and agent follows them. See `reference/standards.md`.
- **Language.** Kerrigan answers in your language and works in English under the hood. See
  `reference/language.md`.
- **Large projects.** Done means the project's check is green (`kerrigan-verify.sh`); real token
  usage per task (`kerrigan-usage.sh`); workers on haiku/sonnet (`reference/model-tiers.md`); a
  role catalog that scales to 1000+ roles (`reference/role-catalog.md`); `/kerrigan:port` with a
  port registry; a code index over MCP (`reference/code-index.md`).
- **Plain or kanban.** Backlog upkeep and the slice map are optional (`reference/modes.md`).
- **After every task** kerrigan ends with a short critical review of what could be cheaper or
  faster, the request included (`reference/after-task.md`).

## Autonomous runs

For headless use only (CI, cron); day to day, just ask in a session (above). Kerrigan can run with nobody at the keyboard (`reference/autonomy.md`):

```bash
# once, attended: /kerrigan:init and /kerrigan:config (git_permissions, run_budget_tokens)
.claude/skills/kerrigan/scripts/kerrigan-loop.sh --budget 3000000 --sessions 10 -- \
  --permission-mode acceptEdits --allowedTools "Bash(.claude/skills/kerrigan/scripts/*) Bash(make check) Bash(git status) Bash(git diff *) Bash(git add *) Bash(git commit *) Read Edit Write Grep Glob Agent"
```

- Each session runs `claude -p` with `KERRIGAN_AUTONOMY=unattended`: no questions; what needs a
  human (vague task, business decision, spec approval, operator step) is journaled `blocked`,
  the rest is done, checked and delivered as far as `git_permissions` allows.
- **Run journal** (`kerrigan-run.sh`): every task's status, tier, attempts, worktree, branch and
  verdict, in `<state>/runs/`. A new session resumes the open run; a failed task is retried once
  on the next tier in its own worktree.
- **Stops** on done, blocked, the token budget, a `STOP` file in the state folder, two sessions
  without a newly done task, two failed sessions, or the session limit. Logs and a summary go to
  `<state>/loop/<start>/`.
- **Limits:** `max_parallel` agents per wave, `max_waves` per session, `run_budget_tokens`,
  `KERRIGAN_VERIFY_TIMEOUT` per check, `setup_command` before the first check in a fresh worktree.
  Any config field can be overridden for one run as `KERRIGAN_<FIELD>` (not `git_permissions`).
- Pick the permissions yourself: `--allowedTools` is the safe default; the loop never adds
  `--dangerously-skip-permissions`.

## Command namespacing

Every skill a Claude Code plugin ships is namespaced `plugin-name:skill-name`, to prevent name
collisions between plugins — this is enforced by the platform, not a choice this plugin makes.
Before this plugin had a `.claude-plugin/plugin.json` manifest, it shipped as a single unnamespaced
skill (`/kerrigan <subcommand>`, everything dispatched through one `SKILL.md`'s argument parsing).
Adding the manifest — required for `claude plugin validate`, proper versioning, and eventual
marketplace distribution — means Claude Code now loads it as a real plugin, and a real plugin's
skills are always namespaced. Since each subcommand is now its own skill (`skills/backlog/SKILL.md`,
`skills/slice/SKILL.md`, etc.) rather than one skill named `kerrigan`, the result is the close
`/kerrigan:backlog`, `/kerrigan:slice` — not the redundant `/kerrigan:kerrigan backlog` a
single-skill-at-root layout would have produced.

## Update

Marketplace install: `/plugin marketplace update kerrigan`, then `/plugin update kerrigan@kerrigan`
(or `claude plugin marketplace update kerrigan && claude plugin update kerrigan@kerrigan`).

Clone install: `.claude/skills/kerrigan/scripts/update.sh` (a `git pull --ff-only` of the clone;
state files are untracked and never touched).

## jcode support

[jcode](https://github.com/1jehuang/jcode) is a separate harness with its own Claude Code
compatibility shim, but that shim only walks `.claude/skills/<skill-name>/SKILL.md` one directory
deep — it has no concept of a plugin manifest, so none of kerrigan's 22 subcommands (which live two
levels down, at `.claude/skills/kerrigan/skills/<name>/SKILL.md`) are ever discovered. jcode does
have a first-class project-local skill path though: `.jcode/skills/<name>/SKILL.md`.

```bash
.claude/skills/kerrigan/scripts/kerrigan-jcode-sync.sh
```

generates one flat wrapper per subcommand at `.jcode/skills/kerrigan-<name>/SKILL.md` — the same
`SKILL.md` content with `${CLAUDE_PLUGIN_ROOT}` rewritten to the literal path
`.claude/skills/kerrigan` (jcode never sets that env var) and `/kerrigan:<name>` rewritten to
`/kerrigan-<name>` (jcode has no plugin-namespaced `:` slash syntax, only flat skill names).
Reference docs, scripts, and state files stay canonical under `.claude/skills/kerrigan/` — only the
thin per-command dispatcher is mirrored, so there's one source of truth. In jcode, activate a
mirrored skill with `/kerrigan-vibe`, `/kerrigan-audit`, etc.

Run the sync script once to opt a project in. After that, `scripts/update.sh` detects the mirrors
and re-syncs them automatically on every future pull, so they don't go stale.

Native multi-agent dispatch (`/kerrigan:orchestrate`, `/kerrigan:spawn`) still assumes Claude Code's
`Agent`/Task tool and `.claude/agents/*.md` roster — jcode's own swarm tool is a different API and
isn't wired up by this sync; those commands work under jcode for single-agent work but won't spawn
jcode's native swarm yet.

## Hooks (opt-in — not installed by default)

`scripts/hooks/kerrigan-read-skeleton-nudge.sh` is a `PreToolUse` hook for the `Read` tool: when
`Read` is about to pull a file past a line-count threshold (default 300, override via
`KERRIGAN_SKELETON_HINT_LINES`) in full — no `offset`/`limit` given — it injects a non-blocking
note pointing at `kerrigan-skeleton.sh`. It never blocks or denies the read; it only adds context,
same posture as the "quality nudges" surveyed in `reference/token-economy-prior-art.md`. This turns
the "locate before you read" rule in `reference/context-economy.md` from something a model has to
remember into something enforced automatically — but it's genuinely opt-in, not part of a plain
plugin install, because wiring a global tool-use hook is a bigger footprint than this plugin takes
on by default (see `reference/token-economy-prior-art.md`'s "declined" section for the same
reasoning applied to hooks generally). Requires `python3` (no `jq` dependency).

To opt a project in, add to its `.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Read",
        "hooks": [
          { "type": "command", "command": ".claude/skills/kerrigan/scripts/hooks/kerrigan-read-skeleton-nudge.sh" }
        ]
      }
    ]
  }
}
```

## Code vs. state

This repository is the **source of truth for the plugin's code** — `.claude-plugin/plugin.json`,
`skills/`, `reference/`, and `scripts/`. Everything an update touches lives here and only here.

It intentionally contains none of the plugin's generated output. These files/paths are read and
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
- `AC_INDEX.md`, `ac/` — the acceptance-criteria cache written by `clarify`: one routing line per
  recognized task shape plus its question-template file.
- `TOKEN_SAVINGS_LOG.md` — appended by `kerrigan-skeleton.sh`, `kerrigan-search-compress.sh`, and
  `kerrigan-bash-compress.sh` each time one of them actually compresses something (measured
  before/after token estimate, never a projection). `/kerrigan:savings` reads it back as a report.
- `KERRIGAN_CONFIG.yaml` — written by `/kerrigan:config`: task source, and whether commits are
  ever allowed without asking (default `false` until the user explicitly says otherwise). Every
  other command checks this before assuming either — see `reference/commit-policy.md`.

These live in the install folder for the clone layout above. A marketplace or `--plugin-dir`
install keeps them in `<project>/.claude/kerrigan/` instead (`KERRIGAN_STATE` overrides either);
`kerrigan-config-check.sh state_dir` prints the folder in use.

An `update` is a `git pull` against tracked files only, so none of the above are ever at risk of
being overwritten, reset, or leaked into this repository's history.

`SUMMARY.md` and every `*.slice.md` that `slice` writes are the one deliberate exception to this
whole split: they live in the *installing project's* own tree (project root, and inside its own
code directories), not in `.claude/skills/kerrigan/`, and they're meant to be committed to that
project's own history like any other doc — the same category `docs/README.md` (written by
`summarize`) is already in.

## Adapting to a new project

Every `skills/<name>/SKILL.md` names one concrete example roster (`dev-linear`, `dev-rnd`,
`ux-designer`, `project-researcher`, `product-manager`) throughout — that's deliberate; skill files
full of placeholders route worse than ones with a real, working example. Adapting the plugin to a
new project means swapping those names and roles for the new project's own, not stripping them out.
`/kerrigan:spawn` is the intended way to grow the roster from there without hand-editing skill
files each time a new role is needed; `/kerrigan:init` is the intended way to orient the plugin to
a project it has never seen before.

## Validating and testing changes

From this repository:

```bash
claude plugin validate .
```

To try changes locally before pushing, from inside a project that has this plugin installed:

```bash
claude --plugin-dir /path/to/this/kerrigan/checkout
```

This loads the local checkout for that session only, taking precedence over the installed copy —
useful for testing an in-progress change to a skill or script without pushing first.
