#!/usr/bin/env bash
set -euo pipefail

# Pulls the latest kerrigan skill code (SKILL.md, scripts/, reference/) into this
# installed copy. State files (BACKLOG.md, DELEGATE_LOG.md, RESEARCH_LOG.md,
# PROJECT_MAP.yaml, ROLE_MATRIX.yaml, TASK_MAP.yaml, COMPETENCY_GRAPH.yaml,
# SKILL_TRAITS.md, ROUTINES.md, .last_audit_sha, scripts/local/) are gitignored
# in the source repo and are never touched by this — same contract as
# `npx impeccable update` leaving `.impeccable/config.json` alone.
#
# This is the credential-free equivalent of `npx kerrigan update`: a real git
# pull against whatever remote this installed copy was cloned from. Publishing
# an actual npm package (so `npx kerrigan update` works verbatim) is a separate,
# later step that needs an npm account/publish decision — this script is what
# works today.

cd "$(dirname "$0")/.."

if [[ ! -d .git ]]; then
  echo "error: $(pwd) is not a git checkout of the kerrigan-skill repo — cannot update." >&2
  echo "Re-install with: git clone <kerrigan-skill-repo-url> $(pwd)" >&2
  exit 1
fi

echo "Updating kerrigan skill in $(pwd)..."
git fetch origin
before="$(git rev-parse HEAD)"
if ! git pull --ff-only origin "$(git rev-parse --abbrev-ref HEAD)"; then
  echo "error: fast-forward failed — local commits or edits to a tracked file exist." >&2
  echo "This should only happen if SKILL.md/scripts/reference were hand-edited locally." >&2
  echo "Resolve manually (git status / git log) before retrying." >&2
  exit 1
fi
after="$(git rev-parse HEAD)"

if [[ "$before" == "$after" ]]; then
  echo "Already up to date ($before)."
else
  echo "Updated $before -> $after."
  git log --oneline "$before..$after"
fi

# If this project has already opted into jcode support (../../../.jcode/skills
# has at least one kerrigan-* mirror from a prior scripts/kerrigan-jcode-sync.sh
# run), keep those flat mirrors in sync on every update — they're generated,
# not hand-maintained, so silently going stale after a pull would be a bug.
jcode_skills_dir="../../../.jcode/skills"
if compgen -G "$jcode_skills_dir/kerrigan-*" > /dev/null 2>&1; then
  echo "jcode skill mirrors detected — re-syncing..."
  ./scripts/kerrigan-jcode-sync.sh
fi
