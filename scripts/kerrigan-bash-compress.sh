#!/usr/bin/env bash
set -uo pipefail

# Mechanical command-output compression — no model call. Runs the given
# command and, only when its output exceeds a line threshold, replaces the
# full dump with: a head, a tail, and any lines matching common
# error/fail/warn keywords (the lines actually worth seeing are often buried
# in the middle of a long build/test/log dump). Below the threshold it just
# prints the output untouched.
#
# Usage: kerrigan-bash-compress.sh [--max-lines N] -- <command...>
#   e.g. kerrigan-bash-compress.sh -- cargo test --workspace
#        kerrigan-bash-compress.sh --max-lines 30 -- git log --stat -20
#
# Exit code is the wrapped command's own exit code, always — compression
# never hides whether the command succeeded. This is the "bash output
# compression" surface from reference/token-economy-prior-art.md, built as
# an actual script rather than a per-call habit.

max_lines=60
if [[ "${1:-}" == "--max-lines" ]]; then
  max_lines="${2:?--max-lines needs a number}"
  shift 2
fi
[[ "${1:-}" == "--" ]] && shift

if [[ $# -eq 0 ]]; then
  echo "usage: kerrigan-bash-compress.sh [--max-lines N] -- <command...>" >&2
  exit 1
fi

output="$("$@" 2>&1)"
status=$?

total_lines="$(printf '%s\n' "$output" | wc -l)"

if [[ "$total_lines" -le "$max_lines" ]]; then
  printf '%s\n' "$output"
  exit "$status"
fi

head_n=15
tail_n=10
head_block="$(printf '%s\n' "$output" | head -n "$head_n")"
tail_block="$(printf '%s\n' "$output" | tail -n "$tail_n")"
key_lines="$(printf '%s\n' "$output" | grep -inE 'error|fail|warn|panic|exception' | head -20 || true)"
omitted=$(( total_lines - head_n - tail_n ))

final="$(
  echo "## \`$*\` produced $total_lines lines (compressed — exit code $status)"
  echo "### first $head_n"
  printf '%s\n' "$head_block"
  [[ "$omitted" -gt 0 ]] && echo "... $omitted lines omitted ..."
  if [[ -n "$key_lines" ]]; then
    echo "### lines matching error/fail/warn/panic/exception"
    printf '%s\n' "$key_lines"
  fi
  echo "### last $tail_n"
  printf '%s\n' "$tail_block"
)"

printf '%s\n' "$final"

script_dir="$(dirname "$0")"
before_tok=$(( ( $(printf '%s' "$output" | wc -c) + 3) / 4 ))
after_tok=$(( ( $(printf '%s' "$final" | wc -c) + 3) / 4 ))
if [[ "$before_tok" -gt "$after_tok" ]]; then
  "$script_dir/kerrigan-savings-log.sh" bash-compress "$before_tok" "$after_tok" "$1" 2>/dev/null || true
fi

exit "$status"
