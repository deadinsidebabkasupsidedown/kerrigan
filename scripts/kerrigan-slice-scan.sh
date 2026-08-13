#!/usr/bin/env bash
set -euo pipefail

# Mechanical scan for `/kerrigan slice`. Finds "key" code directories (three or
# more recognized source files directly inside, or a package/crate manifest),
# and — for each one plus the root SUMMARY.md — reports MISSING / STALE /
# CURRENT by comparing the sha= marker embedded in the existing slice's first
# line against the last commit that actually touched that directory (plus any
# uncommitted changes there). No model call: this is the whole cost of deciding
# what needs regenerating, so `/kerrigan slice` never re-summarizes a
# directory that hasn't changed since its last slice.

cd "$(dirname "$0")/../../../.."
root="$(pwd)"
min_files="${KERRIGAN_SLICE_MIN_FILES:-3}"

echo "# kerrigan slice scan — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "root: $root"
head_sha="$(git rev-parse HEAD 2>/dev/null || echo unknown)"
echo "HEAD: $head_sha"

echo
echo "## stack markers"
if [[ -f Cargo.toml ]]; then
  echo "Cargo.toml workspace members:"
  awk '/^members/{flag=1} flag{print} /\]/{if(flag)exit}' Cargo.toml | grep -oE '"[^"]+"' | tr -d '"' || true
fi
find . -maxdepth 3 -name package.json -not -path '*/node_modules/*' 2>/dev/null | sort
find . -maxdepth 3 -name go.mod 2>/dev/null | sort
find . -maxdepth 3 \( -name pyproject.toml -o -name requirements.txt \) 2>/dev/null | sort

echo
echo "## top-level layout"
find . -mindepth 1 -maxdepth 1 -type d \
  \( -name .git -o -name target -o -name node_modules -o -name dist -o -name build -o -name out \
     -o -name .next -o -name .turbo -o -name .cache -o -name coverage -o -name .idea -o -name .cargo \
     -o -name .claude -o -name .cursor -o -name .impeccable -o -name archive \) -prune -o \
  -type d -print | sed 's|^\./||' | sort

echo
echo "## key directories (>= $min_files source files, or a package/crate manifest)"
echo "# path | files=N manifest=yes/no sha=<last-touching-commit> slice=<path|none> status=MISSING/STALE/CURRENT"

src_ext='\.(rs|ts|tsx|js|jsx|mjs|cjs|py|go|rb|java|kt|swift|c|cc|cpp|h|hpp|cs|php|vue|svelte)$'

while IFS= read -r dir; do
  rel="${dir#./}"
  [[ -z "$rel" || "$rel" == "." ]] && continue

  nfiles="$(find "$dir" -maxdepth 1 -type f 2>/dev/null | grep -cE "$src_ext" || true)"
  has_manifest="no"
  for m in Cargo.toml package.json go.mod pyproject.toml; do
    [[ -f "$dir/$m" ]] && has_manifest="yes"
  done
  if (( nfiles < min_files )) && [[ "$has_manifest" == "no" ]]; then
    continue
  fi

  slice_file="$(find "$dir" -maxdepth 1 -name '*.slice.md' 2>/dev/null | head -1)"
  current_sha="$(git log -1 --format=%H -- "$dir" 2>/dev/null || echo none)"
  # A freshly-written, not-yet-committed *.slice.md is not itself drift — exclude it.
  dirty="$(git status --porcelain -- "$dir" 2>/dev/null | grep -v '\.slice\.md$' || true)"

  status="MISSING"
  if [[ -n "$slice_file" ]]; then
    existing_sha="$(head -1 "$slice_file" | grep -oE 'sha=[0-9a-f]+' | cut -d= -f2 || true)"
    if [[ -n "$dirty" ]]; then
      status="STALE(uncommitted)"
    elif [[ "$existing_sha" == "$current_sha" ]]; then
      status="CURRENT"
    else
      status="STALE"
    fi
  fi

  echo "$rel | files=$nfiles manifest=$has_manifest sha=$current_sha slice=${slice_file:-none} status=$status"
done < <(find . \( -name .git -o -name target -o -name node_modules -o -name dist -o -name build \
    -o -name out -o -name .next -o -name .turbo -o -name .cache -o -name coverage -o -name .idea \
    -o -name .cargo -o -name .claude -o -name .cursor -o -name .impeccable -o -name archive \) -prune -o \
  -type d -print | sort)

echo
echo "## SUMMARY.md"
if [[ -f SUMMARY.md ]]; then
  existing_root_sha="$(head -1 SUMMARY.md | grep -oE 'sha=[0-9a-f]+' | cut -d= -f2 || true)"
  if [[ "$existing_root_sha" == "$head_sha" ]]; then
    echo "SUMMARY.md | sha=$existing_root_sha status=CURRENT"
  else
    echo "SUMMARY.md | sha=${existing_root_sha:-none} status=STALE (HEAD is $head_sha)"
  fi
else
  echo "SUMMARY.md | status=MISSING"
fi
