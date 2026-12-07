# Changelog

## 1.9.1 — 2026-12-07

- **Marketplace.** `.claude-plugin/marketplace.json`: install with
  `/plugin marketplace add deadinsidebabkasupsidedown/kerrigan` and
  `/plugin install kerrigan@kerrigan`; update with `/plugin update`. README install/update rewritten.
- README is English only.


## 1.9.0 — 2026-12-07

Just ask: kerrigan does the rest in the same session.

- **`/kerrigan:go`**, the front door. Its description routes plain requests in any language
  ("добавь экспорт в CSV и залей") to it. In one session: at most one round of questions, plan,
  journaled waves of parallel agents until done, checks, one retry in the same worktree,
  integration of task branches, delivery, report. No scripts for the user to run. `init` offers
  a two-line `CLAUDE.md` note so every session routes work to it.
- **Git permission levels** `git_permissions: none | commit | push | pr | merge` (default
  `commit`, on kerrigan's own branches only). The user can grant more for one job in the request
  itself (`kerrigan-run.sh grant`). The grant is kept in the run journal and ends with the run.
  `kerrigan-run.sh perms` prints the effective level. Old `commits_allowed` configs map onto it.
- **`scripts/kerrigan-ship.sh`**: `integrate` merges task branches into `kerrigan/<run>` in its
  own worktree (conflicts listed, not forced). `ship` verifies, then commits, pushes, opens a PR
  and merges after green checks, only as far as allowed. It never force-pushes, never ships from
  the base branch, never merges red or unchecked work.
- `max_waves` default 8, `merge_method` (squash). `reference/commit-policy.md` rewritten around
  the levels; spec approval can be waived for one run (`grant … specs`).


## 1.8.0 — 2026-12-07

Ready for unattended agent loops.

- **Unattended mode** (`reference/autonomy.md`): `autonomy: unattended` or
  `KERRIGAN_AUTONOMY=unattended`. Never asks; every question in the skills has a written
  replacement (blocked with a reason, all runnable items instead of a pick list, spec approval
  and operator steps wait, never push or merge). Sessions end with `KERRIGAN_DONE` /
  `KERRIGAN_CONTINUE` / `KERRIGAN_BLOCKED: <why>`.
- **Run journal** (`scripts/kerrigan-run.sh`): start, add, set, status, resume, end; locked JSON
  per run in `<state>/runs/`. `orchestrate` and `delegate` journal every task and resume an open run.
- **Loop driver** (`scripts/kerrigan-loop.sh`): headless sessions back to back with a required
  token budget, `STOP` file, no-progress and error stops, per-session timeout, logs per loop.
- **Retry in place:** a failed task is re-dispatched on the next tier in its own worktree, so the
  first attempt's work is kept.
- `kerrigan-verify.sh` runs `setup_command` once per worktree before its first check.
- `commits_allowed: branch`: commit only on the agent's own branch (the loop setting).
- New config fields `max_parallel` (4), `max_waves` (3), `setup_command`; `KERRIGAN_<FIELD>`
  environment overrides (not for `commits_allowed`).
- `kerrigan-port.sh ready N --claim <owner>` and `set` take a lock, so parallel runs never take
  the same module; ids with dots are matched literally.
- `kerrigan-roles.sh install <name>` turns a catalog role into a real agent type, so its `tools:`
  and `model:` are enforced, not just requested.
- **Fewer tokens per command:** the four standing references in every skill header became one
  `reference/rules.md` (~580 tokens instead of ~2 150); `backlog`/`savings` load none.
  `compat`'s description is ~40 tokens instead of ~140.
- A state folder inside the project (`.claude/kerrigan/`) ignores itself in git.
- Fixed `kerrigan-init.sh` calling `kerrigan-config-check.sh` by a relative path after changing
  folder.


## 1.7.1 — 2026-12-07

Fixes from the autonomy/cost audit.

- **Works outside `.claude/skills/kerrigan`.** `_root.sh` used `<plugin>/../../..` as the project
  root, which pointed into the plugin cache for a marketplace or `--plugin-dir` install, and kept
  state there (shared by every project, lost on update). Now: `KERRIGAN_ROOT`, else the documented
  clone layout (unchanged), else `CLAUDE_PROJECT_DIR`/the current folder; state goes to
  `KERRIGAN_STATE` (the install folder for the clone layout, `<root>/.claude/kerrigan/` otherwise).
- **One place for state.** `kerrigan-init-check.sh` prints `state: <dir>`,
  `kerrigan-config-check.sh state_dir` too, and every skill says state files live there, not in the
  project root (scripts and skills could disagree on where `BACKLOG.md` is).
- **Runaway guards.** `kerrigan-verify.sh` kills a check after `KERRIGAN_VERIFY_TIMEOUT` seconds
  (default 900) and reports it FAILED. `kerrigan-usage.sh --limit N` exits 3 with
  `BUDGET_EXCEEDED`; `orchestrate`/`delegate` check it against `run_budget_tokens` (config, 0 = off)
  before any re-dispatch.
- `delegate`: dropped a stale "no tool exposes usage" note and a project-specific example; the
  hook script points at the README section that exists.

## 1.7.0 — 2026-12-07

- **Done = checked.** `scripts/kerrigan-verify.sh <dir> [cmd]` runs the project's check (`make
  check`, or npm/go/composer/flutter tests by marker) and prints VERIFIED / FAILED / UNVERIFIED.
  `orchestrate` and `delegate` count only VERIFIED as done.
- **Real token metering.** `scripts/kerrigan-usage.sh [--since] [--log]` sums API-reported usage
  per model and per subagent from Claude Code's own transcripts. `orchestrate`/`delegate` log
  every task's real cost to `TASK_USAGE.md`.
- **Model tiers** (`reference/model-tiers.md`): workers on `haiku`/`sonnet` with `model:` always
  explicit, the main thread orchestrates, one escalation step on failure, `regroup` adjusts tiers
  from real usage. `spawn` no longer gives workers `opus`.
- **Role catalog for 1000+ roles** (`reference/role-catalog.md`, `scripts/kerrigan-roles.sh`):
  roles live outside `.claude/agents/`, a BM25 match picks a shortlist in ~0.1 s, one `haiku`
  call picks the role, which runs as a general-purpose agent with its own prompt and model.
- **Port** (`/kerrigan:port`, `scripts/kerrigan-port.sh`): port registry (module → target,
  status, deps, parity test), parity test before code, a module is done only when parity is green.
- **Plain or kanban** (`reference/modes.md`): `workflow: plain` is the new default (no
  `BACKLOG.md` upkeep); `slices: off` by default (slice map only on demand).
- **After-task review** (`reference/after-task.md`): every report ends with a short critical
  review of the request, context, model choice, time and repeats.
- **Code index** (`reference/code-index.md`): use a tree-sitter MCP server on large repos; lookup
  order index → skeleton → search → slices. `kerrigan-skeleton.sh` takes
  `KERRIGAN_SKELETON_DEPTH` and understands Dart.

## 1.6.0 — 2026-12-07

- **Workspace mode.** Kerrigan can sit one directory above several projects. `kerrigan-init.sh`
  detects this (root is not a git repo, git repos below it) and lists each project's own harness:
  `CLAUDE.md` and its `@` imports, deviations section, `.claude/skills`, `.claude/agents`,
  settings, `docs/standards` version, specs, ADRs, make targets, stack. `init` writes a
  `projects:` list to `PROJECT_MAP.yaml`, generates the agents each project needs as
  `<project>-<role>` in the workspace's `.claude/agents/`, and offers to fill missing config
  (standards copy, `CLAUDE.md` from template, settings) after one yes. See
  `reference/workspace.md`.
- **Project standards.** New `reference/standards.md`: project deviations beat shared rules, shared
  rules beat kerrigan defaults; spec first, done means the check command is green, commit format,
  never invent, confirm push/merge. `orchestrate`, `delegate`, `decompose` and `spawn` carry a
  short standards block into every dispatched agent and route steps to the project's own skills
  (`nls-*`). `config` asks for `standards_path`.
- **Language.** New `reference/language.md`: replies in the user's language, everything under the
  hood (prompts, hand-offs, state files, generated agents) in English to save tokens; project
  deliverables follow the project's own language rules.
- All scripts now resolve paths through `scripts/_root.sh`: state lives next to the plugin
  (`KERRIGAN_HOME`), the working root can be overridden with `KERRIGAN_ROOT`.

## 1.5.0 — 2026-08-25

- Added an **init gate**: every command except `init`, `config`, `compat`, `backlog`, and `savings`
  now runs `kerrigan-init-check.sh` (no model call) before doing any of its own work, and stops to
  ask the user whether to run `/kerrigan:init` first if the project has never been mapped. This
  reverses `init`'s own original framing ("nothing else hard-depends on init having run") — see
  `reference/init-gate.md`. Wired into all 18 applicable skills.
- Added `/kerrigan:config`: a short, one-time interview (task source — internal backlog / external
  tracker / none — and whether commits are ever allowed without asking) that writes
  `KERRIGAN_CONFIG.yaml`. `commits_allowed` defaults to `false` and stays `false` until the user
  explicitly sets it. `init` now offers to run `config` immediately after itself on a fresh
  project.
- **Commits now require explicit, on-record permission.** Added `reference/commit-policy.md`: no
  skill, and no agent a skill dispatches, may run `git commit`/`git push` on its own judgment — a
  dispatched agent has no way to know a project's policy unless it's told directly, so
  `/kerrigan:orchestrate` and `/kerrigan:delegate` (the two skills that dispatch code-writing
  agents) now run `kerrigan-config-check.sh commits_allowed` and paste the literal result into
  every dispatched agent's prompt. Missing config is treated identically to an explicit "no."
- Added `scripts/kerrigan-init-check.sh` and `scripts/kerrigan-config-check.sh` — both mechanical,
  no model call, safe-default-on-missing-file.

## 1.4.0 — 2026-08-25

1.3.0 added one script and standing rules, which fell short of what the surveyed tools actually
are — this release adds the working tools those rules only described, plus a way to check whether
any of it is actually paying off.

- Added `scripts/kerrigan-search-compress.sh <path> <pattern> [max-matches]`: runs a recursive
  `rg`/`grep`, and only past a match-count threshold, replaces the raw dump with a per-file
  breakdown plus the first N hits — token-optimizer's "search compression" surface, as a real
  script instead of a "prefer `-l`" habit.
- Added `scripts/kerrigan-bash-compress.sh [--max-lines N] -- <command...>`: runs any command, and
  only past a line-count threshold, condenses its output to a head/tail plus any
  error/fail/warn/panic/exception lines — the wrapped command's real exit code always passes
  through. token-optimizer's "bash output compression," as a real script.
- Added `scripts/hooks/kerrigan-read-skeleton-nudge.sh`: an opt-in `PreToolUse` hook for `Read` —
  when a file past a line threshold is about to be read in full, it injects a non-blocking note
  pointing at `kerrigan-skeleton.sh`, enforcing the locate-before-you-read rule automatically
  instead of leaving it to a model to remember. Not wired up by a plain install; a project opts in
  via its own `.claude/settings.json` (see `README.md`'s new Hooks section for the exact config).
  Confirmed against the current Claude Code hooks contract that `PostToolUse` cannot rewrite output
  already returned to the model, which is why the compression scripts above are explicit scripts,
  not hooks.
- Added measured (not projected) savings tracking: `kerrigan-skeleton.sh`,
  `kerrigan-search-compress.sh`, and `kerrigan-bash-compress.sh` each log a before/after
  chars/4 token estimate to `TOKEN_SAVINGS_LOG.md` whenever they actually compress something.
  `scripts/kerrigan-savings-report.sh` aggregates it (per-script and total, no model call); the new
  `/kerrigan:savings` command prints that report. Flat log + script, same shape as
  `DELEGATE_LOG.md`/`RESEARCH_LOG.md`, not a database.
- `reference/token-economy-prior-art.md` and `reference/context-economy.md` updated to point at
  these as real tools to run, not habits to remember.

## 1.3.0 — 2026-08-25

- Added `scripts/kerrigan-skeleton.sh <file-or-dir> [symbol]`: mechanical, no-model-call
  declaration-level extraction (real parsing via `ctags` when installed, regex fallback otherwise)
  so a task can find a symbol's line number and jump straight to a `Read` with `offset`/`limit`
  instead of reading a whole file. This plugin's substitute for AST/vector-backed code search,
  surveyed against `ruvnet/ruflo`, `elara-labs/code-context-engine`, and
  `alexgreensh/token-optimizer` — see the new `reference/token-economy-prior-art.md` for what was
  adopted from each and why a persisted DB/vector index was deliberately not.
- `reference/context-economy.md` gained four standing rules distilled from that survey:
  locate-before-you-read (the skeleton script), diff-before-you-re-read (`git diff`/`git status`
  in place of a full re-`Read`), search/command output compression at the call site, and — the
  biggest lever for multi-agent token cost — pre-resolving shared context once per swarm dispatch
  instead of letting every agent re-derive it independently.
- `/kerrigan:orchestrate` now has explicit batch-before-you-launch (small same-directory,
  same-role tasks share one agent) and pre-resolve-context (slice/skeleton output pasted directly
  into each batch's prompt) steps, ahead of the actual swarm launch.

## 1.2.1 — 2026-08-22

- Fixed `kerrigan-jcode-sync.sh`: jcode's skill loader silently drops any `SKILL.md` whose
  frontmatter has no `name:` field (it doesn't fall back to the directory name the way Claude
  Code does) — the plugin-format sources never set `name:` for exactly that reason, so every
  generated `.jcode/skills/kerrigan-<name>/SKILL.md` was invisible to jcode despite matching its
  path convention. The script now injects `name: kerrigan-<name>` into each generated file's
  frontmatter. Verified against a running jcode instance: all 21 subcommands now list under `/`.

## 1.2.0 — 2026-08-21

- Added `scripts/kerrigan-jcode-sync.sh` and a "jcode support" README section: jcode's Claude Code
  compatibility shim only discovers flat `.claude/skills/<name>/SKILL.md`, one level deep, so none
  of this plugin's subcommands (nested at `skills/<name>/SKILL.md` under a plugin manifest) were
  ever visible to it. The sync script mirrors each subcommand to jcode's first-class project-local
  path (`.jcode/skills/kerrigan-<name>/SKILL.md`), rewriting `${CLAUDE_PLUGIN_ROOT}` to a literal
  path and `/kerrigan:<name>` to `/kerrigan-<name>` (jcode has no plugin-namespaced slash syntax).
  `scripts/update.sh` now re-runs the sync automatically after every pull, for any project that has
  already opted in. Native swarm dispatch under jcode's own multi-agent tool is not part of this —
  `orchestrate`/`spawn` still target Claude Code's `Agent`/Task tool.

## 1.1.0 — 2026-08-13

- Added `/kerrigan:clarify`: gates vague change/build requests behind a small, cached
  acceptance-criteria interview before any action, grounded in Claude Code's best-practices doc.
  Wired explicitly into `delegate`, `orchestrate`, `vibe`, and `mvp` — each now applies the gate
  before its own expensive dispatch, not just relying on `clarify`'s own autonomous trigger.
  `reference/clarify-first.md` documents where the gate applies and why.
- Added `/kerrigan:mcp`: interviews the user (via the same AC cache as `clarify`) about an
  external tool/service to connect, verifies a real MCP server exists for it before proposing
  anything, gets explicit commitment, configures it via the real `claude mcp add` CLI at the right
  scope, and writes a `docs/mcp-setup.md` TODO for whatever step only a human can do. Indexed by
  `summarize`.
- These three additions were developed across several commits without bumping `version`; this
  entry covers all of them as one release.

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
