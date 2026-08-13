#!/usr/bin/env bash
set -euo pipefail

# Mechanical retrieval — no model call, no /kerrigan invocation needed. Any
# coding task, kerrigan-driven or not, can run this directly via Bash to pull
# exactly the architecture context it needs: the root SUMMARY.md plus every
# *.slice.md from the project root down to the given path's directory,
# root-to-leaf. Each is flagged (current) / (stale) / (no sha marker) by
# comparing its embedded sha= against the last commit that touched its
# directory. Missing pieces print a note instead of failing — a missing slice
# just means `/kerrigan slice` hasn't covered that directory yet.
#
# Usage: kerrigan-slice-get.sh [path]
#   no path -> just SUMMARY.md
#   path    -> SUMMARY.md + every *.slice.md from root down to path's directory

cd "$(dirname "$0")/../../../.."
root="$(pwd)"

status_of() {
  local f="$1" is_root="$2"
  local sha
  sha="$(head -1 "$f" 2>/dev/null | grep -oE 'sha=[0-9a-f]+' | cut -d= -f2 || true)"
  if [[ -z "$sha" ]]; then
    echo "(no sha marker)"
    return
  fi
  local current dirty=""
  if [[ "$is_root" == "yes" ]]; then
    current="$(git rev-parse HEAD 2>/dev/null || echo unknown)"
  else
    local dir; dir="$(dirname "$f")"
    current="$(git log -1 --format=%H -- "$dir" 2>/dev/null || echo unknown)"
    # A freshly-written, not-yet-committed *.slice.md is not itself drift — exclude it.
    dirty="$(git status --porcelain -- "$dir" 2>/dev/null | grep -v '\.slice\.md$' || true)"
  fi
  if [[ -n "$dirty" ]]; then
    echo "(stale: uncommitted changes)"
  elif [[ "$sha" == "$current" ]]; then
    echo "(current)"
  else
    echo "(stale — regenerate with /kerrigan slice)"
  fi
}

if [[ -f SUMMARY.md ]]; then
  echo "=== SUMMARY.md $(status_of SUMMARY.md yes) ==="
  cat SUMMARY.md
else
  echo "=== SUMMARY.md (missing — run /kerrigan slice to generate) ==="
fi

target="${1:-}"
[[ -z "$target" ]] && exit 0

if [[ -d "$target" ]]; then
  dir="$target"
elif [[ -e "$target" ]]; then
  dir="$(dirname "$target")"
else
  dir="$(dirname "$target")"
fi
dir="$(cd "$dir" 2>/dev/null && pwd || echo "$root")"

rel="${dir#"$root"}"
rel="${rel#/}"
path="."
found_any="no"
if [[ -n "$rel" ]]; then
  IFS='/' read -ra parts <<< "$rel"
  for part in "${parts[@]}"; do
    [[ -z "$part" ]] && continue
    path="$path/$part"
    slice="$(find "$path" -maxdepth 1 -name '*.slice.md' 2>/dev/null | head -1)"
    if [[ -n "$slice" ]]; then
      found_any="yes"
      echo
      echo "=== $slice $(status_of "$slice" no) ==="
      cat "$slice"
    fi
  done
fi

if [[ "$found_any" == "no" ]]; then
  echo
  echo "(no slice covers $dir yet — run /kerrigan slice to generate one)"
fi
