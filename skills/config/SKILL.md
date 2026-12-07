---
description: Interviews the user once about where tasks come from and whether kerrigan (or any agent it dispatches) may ever run `git commit` on its own — writes KERRIGAN_CONFIG.yaml, the file every other command checks before assuming a backlog source or committing anything. Use once per project (init offers it on a fresh project), or whenever the policy should change.
user-invocable: true
argument-hint: ""
---

**Rules.** Read `${CLAUDE_PLUGIN_ROOT}/reference/rules.md` once per session and follow it: the user's language outside, English inside, the project's standards, an explicit worker `model:`, the state folder, unattended mode (never ask), and the after-task review.

Writes `KERRIGAN_CONFIG.yaml` — the short, machine-checked policy file every other command in this
plugin consults before assuming a task source or running `git commit`. Two questions, not a full
interview; this is policy, not project mapping (`/kerrigan:init` does that). Exempt from the
`${CLAUDE_PLUGIN_ROOT}/reference/init-gate.md` gate — it must be runnable on a project `init`
hasn't touched yet.

1. **Check for an existing config first.** Run
   `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-config-check.sh git_permissions` and
   `... task_source`. If `KERRIGAN_CONFIG.yaml` already exists, print its current settings and ask
   whether the user wants to change anything — don't re-run the full interview against an
   already-answered project.

2. **Ask, via `AskUserQuestion`:**
   - **Task source** — where does this project's work come from: an internal backlog this plugin
     maintains (`BACKLOG.md`), an external tracker (name it — Linear, Trello, GitHub Issues, Jira,
     etc.), or no persistent backlog at all (work is defined ad hoc per task/session, nothing
     tracked between them)?
   - If external tracker: should `BACKLOG.md` still exist as a local mirror/log, or should this
     plugin defer to the external tracker entirely and never write `BACKLOG.md`?
   - **Git permissions** — how far may kerrigan take finished, checked work on its own:
     `commit` (local commits on its own branches; the default), `push`, `pr` (open a pull
     request), `merge` (merge the PR once checks are green), or `none`? Say that the user can
     also grant more for a single job just by saying so in the request ("запушь и смержи"),
     without changing this (`reference/commit-policy.md`). Record a scope note if they give one.
   - **Workflow** — plain (work on what's asked, no backlog upkeep; default) or kanban
     (`BACKLOG.md` as the task pool)? And should the slice map be kept up automatically
     (`slices: on`) or only on demand (`off`, default)? See `reference/modes.md`.
   - **Workers' models** — default `haiku,sonnet`; the main thread orchestrates
     (`reference/model-tiers.md`). Ask only if the user wants something else.
   - **Role catalog** — any folder(s) of extra roles to include (`roles_path`,
     `reference/role-catalog.md`)? Empty if none.
   - **Unattended runs** — will kerrigan run with nobody watching (`claude -p`,
     `scripts/kerrigan-loop.sh`)? If yes: `git_permissions: commit` or higher (so work survives
     between sessions), a `run_budget_tokens` (required by the loop), `setup_command` for fresh worktrees
     (e.g. `npm ci`), and leave `autonomy: attended`: the loop sets `KERRIGAN_AUTONOMY=unattended`
     itself (`reference/autonomy.md`).
   - **Standards** — is there a shared standards repo checked out locally (e.g.
     `nls-kz/standards`)? Ask for its path; empty if none. Projects with their own
     `docs/standards/` copy use that copy first (`reference/standards.md`).

3. **Write `<state>/KERRIGAN_CONFIG.yaml`** (gitignored, same family as
   `ROLE_MATRIX.yaml` — machine-checked, not a human-curated doc):
   ```yaml
   # kerrigan project config — written by /kerrigan:config.
   # git_permissions: how far kerrigan delivers on its own; a request can grant more for one run.
   task_source: internal_backlog   # internal_backlog | external_tracker | none
   external_tracker_name: ""       # set when task_source is external_tracker
   backlog_mirror: true            # keep BACKLOG.md as a local mirror even when task_source is external_tracker
   git_permissions: commit         # none | commit | push | pr | merge (reference/commit-policy.md)
   merge_method: squash            # squash | merge | rebase
   commits_note: ""                # optional scope note
   standards_path: ""              # local checkout of the shared standards repo, if any
   workflow: plain                 # plain | kanban
   slices: off                     # on | off
   worker_models: haiku,sonnet     # tiers dispatched workers may use
   roles_path: ""                  # extra role catalog folders, colon-separated
   port_registry: docs/port/registry.yaml
   run_budget_tokens: 0            # runaway guard per run (input+cache_write+output); 0 = off
   autonomy: attended              # attended | unattended (reference/autonomy.md); KERRIGAN_AUTONOMY env wins
   max_parallel: 4                 # agents per wave
   max_waves: 3                    # waves per session
   setup_command: ""               # run once per fresh worktree before its check, e.g. npm ci
   ```

4. Report tersely: what got set, and — if `git_permissions` is `push` or higher — restate it and
   the scope note back so the user can catch a mistake now rather than after a push.

See `${CLAUDE_PLUGIN_ROOT}/reference/commit-policy.md` for how every other command consumes this.
