#!/usr/bin/env bash
set -euo pipefail

# Mechanical writer for the AC (acceptance-criteria) engine behind
# `/kerrigan:clarify`. Two modes:
#
#   new <slug> <keywords-csv> <body-file|->
#     First time this task type is seen: writes ac/<slug>.md (marker + the
#     question template / AC shape piped in — no History section yet) and
#     appends one line to AC_INDEX.md with use_count=0.
#
#   log <slug> "<one-line AC summary for this instance>"
#     Every time a template is actually used (including right after `new`):
#     appends one History bullet to ac/<slug>.md and bumps AC_INDEX.md's
#     last_used/use_count for that slug — the model only ever supplies the
#     content, never hand-formats the index line or does the date math.

cd "$(dirname "$0")/../../../.."
state_dir=".claude/skills/kerrigan"
index="$state_dir/AC_INDEX.md"
ac_dir="$state_dir/ac"
today="$(date +%Y-%m-%d)"

mode="${1:-}"

case "$mode" in
  new)
    if [[ $# -ne 4 ]]; then
      echo "usage: kerrigan-ac-save.sh new <slug> <keywords-csv> <body-file|->" >&2
      exit 1
    fi
    slug="$2"; keywords="$3"; body_file="$4"
    if [[ ! "$slug" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
      echo "error: slug must be kebab-case, got: $slug" >&2
      exit 1
    fi
    mkdir -p "$ac_dir"
    out="$ac_dir/$slug.md"
    if [[ -f "$out" ]]; then
      echo "error: $out already exists — use 'log' to add to it, not 'new'." >&2
      exit 1
    fi
    if [[ "$body_file" == "-" ]]; then
      body="$(cat)"
    else
      body="$(cat "$body_file")"
    fi
    {
      echo "<!-- kerrigan-ac: slug=$slug created=$today -->"
      echo "$body"
      echo
      echo "## History"
    } > "$out"
    if [[ ! -s "$index" ]]; then
      echo "# slug | keywords | path | created | last_used | use_count" > "$index"
    fi
    echo "$slug | $keywords | ac/$slug.md | $today | $today | 0" >> "$index"
    echo "wrote $out, registered in $index"
    ;;

  log)
    if [[ $# -ne 3 ]]; then
      echo "usage: kerrigan-ac-save.sh log <slug> \"<summary>\"" >&2
      exit 1
    fi
    slug="$2"; summary="$3"
    out="$ac_dir/$slug.md"
    if [[ ! -f "$out" ]]; then
      echo "error: $out doesn't exist — call 'new' first." >&2
      exit 1
    fi
    echo "- $today: $summary" >> "$out"
    if grep -q "^$slug | " "$index" 2>/dev/null; then
      awk -F' \\| ' -v s="$slug" -v d="$today" 'BEGIN{OFS=" | "}
        $1==s {$5=d; $6=$6+1} {print}' "$index" > "$index.tmp" && mv "$index.tmp" "$index"
    else
      echo "warning: $slug not found in $index — history logged but count not bumped." >&2
    fi
    echo "logged to $out, bumped $index"
    ;;

  *)
    echo "usage: kerrigan-ac-save.sh new <slug> <keywords-csv> <body-file|-> | log <slug> \"<summary>\"" >&2
    exit 1
    ;;
esac
