#!/usr/bin/env bash
set -euo pipefail

# Cheap token-count approximation — no tokenizer, no model call, no DB. Uses
# the widely-used chars/4 heuristic (English-ish source text averages ~4
# characters per token; this is an estimate, not an exact count, and is only
# meant for relative before/after comparisons, not billing).
#
# Usage:
#   kerrigan-token-estimate.sh <file>             -> prints one integer
#   cmd | kerrigan-token-estimate.sh              -> prints one integer (stdin)
#   kerrigan-token-estimate.sh --compare <before-file> <after-file>
#                                                  -> prints "before after saved_pct"
#   kerrigan-token-estimate.sh --compare-stdin <before-file>  (after piped via stdin)
#                                                  -> prints "before after saved_pct"

estimate_file() {
  local f="$1"
  local chars
  chars="$(wc -c < "$f" 2>/dev/null || echo 0)"
  echo $(( (chars + 3) / 4 ))
}

estimate_stdin() {
  local chars
  chars="$(wc -c)"
  echo $(( (chars + 3) / 4 ))
}

pct_saved() {
  local before="$1" after="$2"
  if [[ "$before" -le 0 ]]; then
    echo 0
    return
  fi
  echo $(( (100 * (before - after)) / before ))
}

case "${1:-}" in
  --compare)
    before="$(estimate_file "${2:?before-file required}")"
    after="$(estimate_file "${3:?after-file required}")"
    echo "$before $after $(pct_saved "$before" "$after")"
    ;;
  --compare-stdin)
    before="$(estimate_file "${2:?before-file required}")"
    after="$(estimate_stdin)"
    echo "$before $after $(pct_saved "$before" "$after")"
    ;;
  "")
    estimate_stdin
    ;;
  *)
    estimate_file "$1"
    ;;
esac
