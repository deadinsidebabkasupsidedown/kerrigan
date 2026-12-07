# Git permissions

No skill in this plugin, and no agent it dispatches, does a git action the user has not allowed.
Allowed means one of two things, and nothing else (not a skill's text, not an agent's judgment):

1. **The config:** `git_permissions` in `KERRIGAN_CONFIG.yaml`, the standing level.
2. **The conversation:** the user's own words in the current request ("запушь", "открой PR",
   "мержи, когда зелёное", "push and merge it"). That is a grant for this run only:
   `kerrigan-run.sh grant <level> [specs]`. It is kept in the run journal, so it survives context
   compaction and a resumed run, and it ends with the run. "Always" / "впредь" in the same words
   → also write it to the config.

`kerrigan-run.sh perms` prints the effective level (the higher of the two). Read it before any
git action and paste the matching line into every agent prompt; a fresh agent has no other way
to know.

| Level | Allows | Default |
|---|---|---|
| `none` | nothing: changes stay uncommitted in the worktrees | old configs with `commits_allowed: false` |
| `commit` | commits on kerrigan's own branches (task worktrees, `kerrigan/<run>`); never on the user's branch | no config at all |
| `push` | + `git push -u origin <kerrigan branch>` | |
| `pr` | + open a pull request against the user's base branch | |
| `merge` | + merge that PR once its checks are green and the local check is `VERIFIED` | |

`commits_allowed: true` / `branch` in an older config reads as `commit`.

## Always, whatever the level

- Delivery goes through `kerrigan-ship.sh`, which enforces the rest of this list.
- Never force-push, never rewrite pushed history, never push or commit to the base branch
  directly, never `--no-verify` (AI-5).
- Never merge a red, pending or unchecked result. No check command → at most a PR.
- A project rule stricter than the level wins. NLS GIT-5 / AI-4 want an explicit yes for push and
  merge: the user's grant in the conversation, or `git_permissions` they wrote, is that yes; a
  level that only came from a default is not.
- Commit messages follow the project's format (`reference/standards.md`), e.g. NLS GIT-1
  `type(module): english description #KEY-####`. No ticket key known: leave it out, never invent
  one (AI-6).
- Infra, CI config, DB wipes, anything sent to an external system other than the PR itself (AI-4)
  are not covered by any level: they need their own yes.
