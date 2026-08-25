#!/usr/bin/env bash
set -euo pipefail

# Deterministic log-line appender for the token-savings scripts
# (kerrigan-skeleton.sh, kerrigan-search-compress.sh, kerrigan-bash-compress.sh).
# Same reasoning as kerrigan-log.sh: log-line formatting is mechanical, so a
# script writes it instead of asking a model to reproduce the exact format
# every time. Lives in the installed copy's own state dir, not the project
# tree — see README.md "Code vs. state" and .gitignore.
#
# Usage: kerrigan-savings-log.sh <script-name> <before-tokens> <after-tokens> <label>
# Only called when a script actually compressed something (before > after) —
# callers should skip logging the common case where output was already small
# enough to print as-is.

if [[ $# -ne 4 ]]; then
  echo "usage: kerrigan-savings-log.sh <script-name> <before-tokens> <after-tokens> <label>" >&2
  exit 1
fi

script_name="$1"; before="$2"; after="$3"; label="$4"
cd "$(dirname "$0")/../../../.."
state_dir=".claude/skills/kerrigan"
mkdir -p "$state_dir"
ts="$(date '+%Y-%m-%d %H:%M')"

pct=0
if [[ "$before" -gt 0 ]]; then
  pct=$(( (100 * (before - after)) / before ))
fi

echo "$ts | $script_name | before=$before after=$after saved=${pct}% | $label" >> "$state_dir/TOKEN_SAVINGS_LOG.md"
