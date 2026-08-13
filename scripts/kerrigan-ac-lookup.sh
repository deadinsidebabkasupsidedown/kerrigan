#!/usr/bin/env bash
set -euo pipefail

# Mechanical similarity lookup for the AC (acceptance-criteria) engine behind
# `/kerrigan:clarify`. No model call: normalizes the incoming task text into a
# bag of significant words and compares it against every keyword set already
# recorded in AC_INDEX.md, using word overlap as a cheap proxy for "have we
# clarified a task shaped like this before". Good enough to skip re-deriving
# the same small question set for a recurring task type — not a real
# similarity model, and doesn't need to be one. Unicode-aware (handles
# Cyrillic and other non-ASCII input) via `${var,,}` and PCRE `\p{L}`.
#
# Usage: kerrigan-ac-lookup.sh "<free-text task description>"
# Prints "MATCH <slug> <path> score=<0-100>" or "NO_MATCH", then always a
# final "COUNT=<n>" line so the caller can decide whether AC_INDEX.md has
# grown large enough to warrant a compaction pass.

if [[ $# -lt 1 ]]; then
  echo "usage: kerrigan-ac-lookup.sh \"<task text>\"" >&2
  exit 1
fi

cd "$(dirname "$0")/../../../.."
state_dir=".claude/skills/kerrigan"
index="$state_dir/AC_INDEX.md"

stopwords='^(the|a|an|to|of|in|on|for|with|and|or|is|it|this|that|please|can|you|make|do|need|want|для|на|по|и|в|во|что|как|нужно|надо|бы|ли|же|мне|меня|это|нам|его|её|мой|моя)$'

normalize() {
  local lower="${1,,}"
  grep -oP '[\p{L}\p{N}]+' <<<"$lower" | grep -vE "$stopwords" | sort -u
}

task_words="$(normalize "$1")"
task_count="$(grep -c . <<<"$task_words" || true)"

count=0
[[ -f "$index" ]] && count="$(grep -vc '^#' "$index" || true)"

if [[ ! -f "$index" || "$task_count" -eq 0 || "$count" -eq 0 ]]; then
  echo "NO_MATCH"
  echo "COUNT=$count"
  exit 0
fi

best_slug="" best_path="" best_score=0

while IFS='|' read -r slug keywords path _rest; do
  slug="$(echo "$slug" | xargs)"
  [[ -z "$slug" || "$slug" == \#* ]] && continue
  kw_lower="${keywords,,}"
  kw_words="$(tr ',' '\n' <<<"$kw_lower" | grep -oP '[\p{L}\p{N}]+' | sort -u)"
  kw_count="$(grep -c . <<<"$kw_words" || true)"
  (( kw_count == 0 )) && continue

  overlap="$(comm -12 <(echo "$task_words") <(echo "$kw_words") | grep -c . || true)"
  (( overlap == 0 )) && continue
  smaller=$(( task_count < kw_count ? task_count : kw_count ))
  (( smaller == 0 )) && continue
  score=$(( overlap * 100 / smaller ))

  if (( score > best_score )); then
    best_score=$score
    best_slug="$slug"
    best_path="$(echo "$path" | xargs)"
  fi
done < "$index"

# Threshold is deliberately low (not a strict majority): task descriptions
# are typically 2-6 words, so even a single strong shared word (e.g.
# "button") is a meaningful signal. False positives here just mean reusing a
# not-quite-perfect question template, which is still useful — not harmful.
if (( best_score >= 30 )); then
  echo "MATCH $best_slug $best_path score=$best_score"
else
  echo "NO_MATCH"
fi
echo "COUNT=$count"
