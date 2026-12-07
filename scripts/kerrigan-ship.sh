#!/usr/bin/env bash
set -uo pipefail

# Delivery — no model call. Brings a run's verified task branches together and
# delivers the result as far as the user allowed (kerrigan-run.sh perms):
#   commit  local branch kerrigan/<run>, nothing leaves the machine
#   push    + git push -u origin kerrigan/<run>
#   pr      + a pull request (gh) against the base branch
#   merge   + waits for the PR's checks, merges it, deletes the branch
# Never force-pushes, never pushes the base branch, never merges a red or
# unchecked result. See reference/commit-policy.md.
#
# Usage:
#   kerrigan-ship.sh integrate <run id> <base> <branch>...
#        new worktree .claude/worktrees/kerrigan-<run id> on branch kerrigan/<run id>
#        from <base>; merges each task branch (--no-ff). A conflicting branch is
#        skipped and listed, the rest go in. Prints worktree, branch, merged, conflicts.
#   kerrigan-ship.sh ship <dir> <base> "<title>" [body file] ["<check command>"]
#        verifies <dir>, then commits/pushes/opens a PR/merges per the permissions.
# Env: KERRIGAN_CHECKS_TIMEOUT (seconds to wait for PR checks, default 1800),
#      merge_method in KERRIGAN_CONFIG.yaml (squash | merge | rebase, default squash).

here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_root.sh"
cmd="${1:-}"; shift || true

case "$cmd" in
  integrate)
    run="${1:?run id}"; base="${2:?base branch}"; shift 2
    [[ $# -gt 0 ]] || { echo "integrate: no task branches given" >&2; exit 1; }
    br="kerrigan/$run"; wt="$(pwd)/.claude/worktrees/kerrigan-$run"
    if [[ ! -d "$wt" ]]; then
      git worktree add -q -b "$br" "$wt" "$base" 2>&1 || git worktree add -q "$wt" "$br" 2>&1 || { echo "integrate: cannot create $wt" >&2; exit 1; }
    fi
    merged=(); conflicts=()
    for b in "$@"; do
      if git -C "$wt" merge --no-ff --no-edit -q "$b" >/dev/null 2>&1; then merged+=("$b")
      else git -C "$wt" merge --abort >/dev/null 2>&1; conflicts+=("$b"); fi
    done
    echo "worktree: $wt"; echo "branch: $br"
    echo "merged: ${merged[*]:-none}"; echo "conflicts: ${conflicts[*]:-none}"
    [[ ${#conflicts[@]} -eq 0 ]] || exit 1
    ;;
  ship)
    dir="${1:?dir}"; base="${2:?base branch}"; title="${3:?title}"; body="${4:-}"; check="${5:-}"
    dir="$(cd "$dir" 2>/dev/null && pwd)" || { echo "ship: no such dir" >&2; exit 1; }
    cd "$dir" || exit 1
    branch="$(git rev-parse --abbrev-ref HEAD)"
    default="$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')"
    if [[ "$branch" == "$base" || "$branch" == "${default:-main}" || "$branch" == main || "$branch" == master ]]; then
      echo "ship: refusing to deliver from $branch — kerrigan ships only its own branches" >&2; exit 1
    fi
    level="$("$here/kerrigan-run.sh" perms | sed -n 's/^git: //p')"
    v="$("$here/kerrigan-verify.sh" "$dir" "$check" "ship $branch")"; vc=$?
    echo "$v"
    [[ $vc -eq 1 ]] && { echo "ship: check failed — nothing delivered"; exit 1; }
    if [[ -n "$(git status --porcelain)" ]]; then
      if [[ "$level" == none ]]; then echo "git permissions: none — changes left uncommitted in $dir"; exit 0; fi
      git add -A && git commit -q -m "$title" || { echo "ship: commit failed" >&2; exit 1; }
    fi
    case "$level" in none|commit) echo "delivered: local branch $branch in $dir (git permissions: $level)"; exit 0 ;; esac
    git push -u origin "$branch" 2>&1 | tail -3 || { echo "ship: push failed" >&2; exit 1; }
    [[ "$level" == push ]] && { echo "delivered: pushed $branch"; exit 0; }
    command -v gh >/dev/null || { echo "delivered: pushed $branch (gh CLI missing: open the PR by hand)"; exit 0; }
    url="$(gh pr view "$branch" --json url -q .url 2>/dev/null || true)"
    if [[ -z "$url" ]]; then
      if [[ -n "$body" && -f "$body" ]]; then url="$(gh pr create --base "$base" --head "$branch" --title "$title" --body-file "$body" 2>&1 | tail -1)"
      else url="$(gh pr create --base "$base" --head "$branch" --title "$title" --body "Opened by kerrigan." 2>&1 | tail -1)"; fi
    fi
    echo "pr: $url"
    [[ "$level" == pr ]] && { echo "delivered: PR $url"; exit 0; }
    if [[ $vc -eq 2 ]]; then echo "delivered: PR $url — not merged: no check command, the result is unchecked"; exit 0; fi
    limit="${KERRIGAN_CHECKS_TIMEOUT:-1800}"
    if command -v timeout >/dev/null; then t=(timeout "$limit"); else t=(); fi
    cout="$("${t[@]}" gh pr checks "$branch" --watch --interval 30 2>&1)"; cc=$?
    if [[ $cc -ne 0 ]] && ! grep -qi "no checks reported" <<<"$cout"; then
      echo "$cout" | tail -15
      echo "delivered: PR $url — not merged: checks red or not finished in ${limit}s"; exit 1
    fi
    method="$("$here/kerrigan-config-check.sh" merge_method)"; [[ "$method" == unset* || -z "$method" ]] && method=squash
    gh pr merge "$branch" "--$method" 2>&1 | tail -2 || { echo "ship: merge failed" >&2; exit 1; }
    git push -q origin --delete "$branch" 2>/dev/null || true
    echo "delivered: merged $url"
    ;;
  *) echo "usage: kerrigan-ship.sh integrate <run id> <base> <branch>... | ship <dir> <base> \"<title>\" [body file] [\"<check>\"]" >&2; exit 1 ;;
esac
