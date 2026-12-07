# Kerrigan rules (read once per session)

The short form of the standing rules. Open the linked file only when a step needs the detail.

1. **Language.** Reply to the user in the language of their last message. Everything else is
   English: agent prompts and their reports, plans, task pools, state files. Translate once in,
   once out. Project deliverables (specs, docs, UI text, commits) follow the project's own language
   rules; say so in the agent's prompt. Identifiers, paths, rule IDs, error text stay verbatim.
   Detail: `reference/language.md`.
2. **Standards.** A project's written standards beat kerrigan's defaults (`CLAUDE.md`
   deviations > `docs/standards/rules/` > `standards_path`). Every code- or doc-writing agent gets
   the dispatch block: project path, rule IDs that fit the task, project skills to use, the check
   command. Behavior changes are spec first, and the spec waits for a human. Never invent ticket
   keys, hosts or business rules. Detail: `reference/standards.md`.
3. **Models.** The main thread orchestrates; every `Agent` call sets `model:` explicitly, `haiku`
   or `sonnet` (cheapest that fits), never inherited. A worker that fails the done gate gets one
   retry on the next tier. Detail: `reference/model-tiers.md`.
4. **Done = checked.** Work is done only when `kerrigan-verify.sh` says `VERIFIED`.
5. **Git.** `kerrigan-run.sh perms` says how far you may go: `none`, `commit` (own branches
   only), `push`, `pr`, `merge`. The user can raise it for one job in plain words; record that
   with `kerrigan-run.sh grant`. Tell every agent its commit line. Deliver only through
   `kerrigan-ship.sh`. Never force-push, never commit to the base branch, never merge unchecked.
   Detail: `reference/commit-policy.md`.
6. **State.** Kerrigan's own files (`PROJECT_MAP.yaml`, `KERRIGAN_CONFIG.yaml`, `BACKLOG.md`,
   logs, run journals) live in the `state:` folder `kerrigan-init-check.sh` prints, never in the
   project root.
7. **Unattended.** When `kerrigan-init-check.sh` prints `autonomy: unattended`, never ask the user
   anything (no `AskUserQuestion`, no "which ones?"): follow `reference/autonomy.md`, which says
   what replaces every question.
8. **After the task.** End a report of real work with at most 5 bullets on what could have been
   cheaper or faster (request, context, models, time, repeats), backed by this run's facts, or
   "nothing to optimize". Detail: `reference/after-task.md`.
