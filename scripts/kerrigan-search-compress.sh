#!/usr/bin/env bash
set -euo pipefail

# Mechanical search-result compression — no model call. Runs a recursive
# text search (ripgrep if present, grep -r otherwise) and, only when the
# match count would otherwise dump a wall of text into context, replaces the
# full dump with: a total count, a per-file breakdown, and the first
# <max-matches> actual hits. Below the threshold it just prints every match
# — compression only kicks in when it would actually help.
#
# Usage: kerrigan-search-compress.sh <path> <pattern> [max-matches=20]
#
# This is the "search compression" surface from reference/token-economy-prior-art.md,
# built as an actual script (not just a "prefer -l/-c" habit) per
# reference/context-economy.md.

path="${1:?usage: kerrigan-search-compress.sh <path> <pattern> [max-matches=20]}"
pattern="${2:?usage: kerrigan-search-compress.sh <path> <pattern> [max-matches=20]}"
max_matches="${3:-20}"

run_search() {
  if command -v rg >/dev/null 2>&1; then
    rg -n --no-heading -- "$pattern" "$path" 2>/dev/null || true
  else
    grep -rn -- "$pattern" "$path" 2>/dev/null || true
  fi
}

matches="$(run_search)"
total="$(printf '%s' "$matches" | grep -c . || true)"

if [[ "$total" -eq 0 ]]; then
  echo "(no matches for '$pattern' under $path)"
  exit 0
fi

if [[ "$total" -le "$max_matches" ]]; then
  printf '%s\n' "$matches"
  exit 0
fi

final="$(
  echo "## $total matches for '$pattern' under $path"
  echo
  echo "### by file"
  printf '%s\n' "$matches" | cut -d: -f1 | sort | uniq -c | sort -rn | head -15 \
    | awk '{count=$1; $1=""; sub(/^ /,""); printf "%5d  %s\n", count, $0}'
  echo
  echo "### first $max_matches matches"
  printf '%s\n' "$matches" | head -n "$max_matches"
  remaining=$(( total - max_matches ))
  [[ "$remaining" -gt 0 ]] && echo "... $remaining more (re-run with a larger max-matches, or a narrower pattern/path, to see more)"
)"

printf '%s\n' "$final"

script_dir="$(dirname "$0")"
before_tok=$(( ( $(printf '%s' "$matches" | wc -c) + 3) / 4 ))
after_tok=$(( ( $(printf '%s' "$final" | wc -c) + 3) / 4 ))
if [[ "$before_tok" -gt "$after_tok" ]]; then
  "$script_dir/kerrigan-savings-log.sh" search-compress "$before_tok" "$after_tok" "'$pattern' under $path" 2>/dev/null || true
fi
