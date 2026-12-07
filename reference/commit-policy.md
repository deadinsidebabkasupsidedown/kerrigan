# Commit policy

Standing rule, not a per-skill habit: no skill in this plugin, and no agent it dispatches, runs
`git commit` (or `git push`) on its own judgment. This isn't Claude Code's own "only commit when
asked" default restated — it exists because a skill's own instructions, or a prompt written for a
dispatched agent, count as that agent being "asked" the moment they mention committing, even
without the actual human saying so for this specific run. This is the harder rule this plugin holds
itself to: **commits happen only when the user has explicitly said, in `KERRIGAN_CONFIG.yaml`, that
they're allowed.**

- Before any step that would otherwise commit, run
  `${CLAUDE_PLUGIN_ROOT}/scripts/kerrigan-config-check.sh commits_allowed`. `true`: commit.
  `branch`: commit only on the agent's own non-default branch (its worktree branch), never on
  `main`/`master`/the default branch: the setting for unattended loops, so a later session can
  pick the work up from the branch. Anything else — including "no config yet" — means: do not commit. Leave changes staged or
  sitting uncommitted on whatever branch/worktree they're in, and say so explicitly in the report
  ("N files changed, uncommitted, awaiting your go-ahead — run `/kerrigan:config` to change this").
- **This has to be told to the agent, not assumed.** A dispatched `Agent` has no way to read this
  project's config unless it's handed the answer directly — it has no memory of this conversation
  and no reason to go looking for a config file it doesn't know exists.
  `/kerrigan:orchestrate` and `/kerrigan:delegate` — the two skills that dispatch code-writing
  agents — must run the check themselves and paste the literal result into every dispatched
  agent's prompt (e.g. "Commits are not allowed for this task — leave your changes uncommitted and
  describe what you changed" or, only when the check says `true`, "Commits are allowed for this
  task — commit with a clear message when done"). Never leave a dispatched agent to default to its
  own judgment on this.
- No config yet is not silence to fill with a guess — it's treated identically to an explicit "no."
  `/kerrigan:config` exists precisely so that silence stops being the thing this policy runs on.
- **Project rules for the commit itself.** When a commit is allowed, its message follows the
  project's format (`reference/standards.md`), e.g. NLS GIT-1: `type(module): english description
  #KEY-####`, in English (LANG-2). No ticket key known: ask, never invent one (AI-6). A project
  rule that is stricter than `commits_allowed` wins: `git push`, `merge` and `rebase` still need
  an explicit yes every time (GIT-5, AI-4), and `--no-verify` / `--force` are never used (AI-5).
