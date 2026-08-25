#!/usr/bin/env bash
set -euo pipefail

# Aggregates TOKEN_SAVINGS_LOG.md into a terse report — no model call.
# Answers "what has kerrigan's token-economy tooling actually saved on this
# project," measured, not just "these scripts are designed to save tokens."
# Backs /kerrigan:savings; also callable directly.

cd "$(dirname "$0")/../../../.."
log=".claude/skills/kerrigan/TOKEN_SAVINGS_LOG.md"

if [[ ! -f "$log" || ! -s "$log" ]]; then
  echo "No savings logged yet. kerrigan-skeleton.sh, kerrigan-search-compress.sh, and"
  echo "kerrigan-bash-compress.sh each append a line here automatically whenever they"
  echo "actually compress something (not on every call — only when before > after)."
  exit 0
fi

awk '
BEGIN { FS = " \\| " }
{
  script = $2
  n = split($3, kv, " ")
  before = 0; after = 0
  for (i = 1; i <= n; i++) {
    split(kv[i], p, "=")
    if (p[1] == "before") before = p[2] + 0
    else if (p[1] == "after") after = p[2] + 0
  }
  count[script]++
  sum_before[script] += before
  sum_after[script] += after
  total_before += before
  total_after += after
  total_count++
  diff = before - after
  if (diff > best_diff) { best_diff = diff; best_line = $0 }
}
END {
  printf "%d compression events logged\n\n", total_count
  printf "%-18s %8s %14s %14s %8s\n", "script", "calls", "before(tok)", "after(tok)", "saved"
  for (s in count) {
    pct = sum_before[s] > 0 ? int(100 * (sum_before[s] - sum_after[s]) / sum_before[s]) : 0
    printf "%-18s %8d %14d %14d %7d%%\n", s, count[s], sum_before[s], sum_after[s], pct
  }
  overall_pct = total_before > 0 ? int(100 * (total_before - total_after) / total_before) : 0
  printf "\ntotal: %d tokens -> %d tokens (%d%% saved, ~%d tokens avoided across %d events)\n", \
    total_before, total_after, overall_pct, total_before - total_after, total_count
  if (best_line != "") printf "\nbiggest single save: %s\n", best_line
}
' "$log"
