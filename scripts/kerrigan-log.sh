#!/usr/bin/env bash
set -euo pipefail

# Deterministic log-line appender for `/kerrigan delegate` and `/kerrigan
# research`. Log-line formatting (timestamp, field order, separators) is
# mechanical — writing it with a script instead of asking the model to
# reproduce the exact format every time avoids drift between entries.
#
# Usage:
#   kerrigan-log.sh delegate "<task, <=10 words>" "<route>" "<duration>" "<tokens>"
#   kerrigan-log.sh research "<topic>" "<doc type + path>" "<angles used>" "<duration>"

if [[ $# -ne 5 ]]; then
  echo "usage: kerrigan-log.sh <delegate|research> <field1> <field2> <field3> <field4>" >&2
  exit 1
fi

kind="$1"; f1="$2"; f2="$3"; f3="$4"; f4="$5"
cd "$(dirname "$0")/../../../.."
state_dir=".claude/skills/kerrigan"
ts="$(date '+%Y-%m-%d %H:%M')"

case "$kind" in
  delegate)
    echo "$ts | $f1 | $f2 | $f3 | tokens: $f4" >> "$state_dir/DELEGATE_LOG.md"
    ;;
  research)
    echo "$ts | $f1 | $f2 | $f3 | $f4" >> "$state_dir/RESEARCH_LOG.md"
    ;;
  *)
    echo "error: first arg must be 'delegate' or 'research', got: $kind" >&2
    exit 1
    ;;
esac
