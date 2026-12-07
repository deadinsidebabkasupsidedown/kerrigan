#!/usr/bin/env bash
set -uo pipefail

# The "done" gate — no model call. Runs a project's check command in a given
# directory (usually an agent's worktree) and prints one verdict line:
#   VERIFIED   — the check ran and exited 0
#   FAILED     — the check ran and failed (compressed output follows)
#   UNVERIFIED — no check command could be found; the task is NOT done-by-check
# and appends the verdict to VERIFY_LOG.md. Exit code: 0 VERIFIED, 1 FAILED,
# 2 UNVERIFIED. See reference/standards.md ("Done means checked").
#
# Usage: kerrigan-verify.sh <dir> ["<check command>"] ["<task label>"]
#   Without a command: `make check` if the Makefile has a check target, else
#   `npm test` / `go test ./...` / `composer test` / `flutter test` by marker.
# The check is killed after KERRIGAN_VERIFY_TIMEOUT seconds (default 900) and
# reported FAILED(124), so a hung test run cannot stall an unattended loop.

dir="${1:?usage: kerrigan-verify.sh <dir> [\"<check command>\"] [\"<task label>\"]}"
cmd="${2:-}"
label="${3:-}"
here="$(cd "$(dirname "$0")" && pwd)"
abs="$(cd "$dir" 2>/dev/null && pwd)" || { echo "UNVERIFIED (no such dir: $dir)"; exit 2; }
. "$here/_root.sh"
dir="$abs"; cd "$dir"

if [[ -z "$cmd" ]]; then
  if [[ -f Makefile ]] && grep -qE '^check:' Makefile; then cmd="make check"
  elif [[ -f package.json ]] && grep -q '"test"' package.json; then cmd="npm test --silent"
  elif [[ -f go.mod ]]; then cmd="go test ./..."
  elif [[ -f composer.json ]] && grep -q '"test"' composer.json; then cmd="composer test"
  elif [[ -f pubspec.yaml ]]; then cmd="flutter test"
  fi
fi

log="$KERRIGAN_STATE/VERIFY_LOG.md"
ts="$(date '+%Y-%m-%d %H:%M')"

if [[ -z "$cmd" ]]; then
  echo "UNVERIFIED — no check command found in $dir (pass one explicitly, or add a 'check' make target)"
  echo "$ts | UNVERIFIED | $dir | - | $label" >> "$log"
  exit 2
fi

limit="${KERRIGAN_VERIFY_TIMEOUT:-900}"
if command -v timeout >/dev/null; then run=(timeout -k 10 "$limit" bash -c "$cmd"); else run=(bash -c "$cmd"); fi
out="$("$here/kerrigan-bash-compress.sh" --max-lines 40 -- "${run[@]}" 2>&1)"
code=$?
if [[ $code -eq 0 ]]; then
  echo "VERIFIED — \`$cmd\` exited 0 in $dir"
  echo "$ts | VERIFIED | $dir | $cmd | $label" >> "$log"
  exit 0
fi
[[ $code -eq 124 ]] && echo "FAILED — \`$cmd\` timed out after ${limit}s in $dir" || echo "FAILED — \`$cmd\` exited $code in $dir"
echo "$out"
echo "$ts | FAILED($code) | $dir | $cmd | $label" >> "$log"
exit 1
