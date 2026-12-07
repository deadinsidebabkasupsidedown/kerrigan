#!/usr/bin/env bash
set -euo pipefail

# Mechanical structural extraction — no model call. Prints a compact skeleton
# (line, kind, name, signature) for a single source file, or for every
# recognized source file directly inside a directory (same non-recursive "key
# directory" convention as kerrigan-slice-scan.sh), so a task can find the
# right symbol and line number *before* ever running `Read` on the whole file.
#
# This is this plugin's substitute for AST-tree/vector-backed code search
# (see reference/context-economy.md and reference/token-economy-prior-art.md
# for why no DB/index is kept): real parsing via universal-ctags when it's
# installed, falling back to per-language regex on common declaration
# keywords when it isn't. Nothing here is persisted or cached — re-running
# this costs one script call, never a stored index to keep in sync or a
# staleness check to maintain.
#
# Usage: kerrigan-skeleton.sh <file-or-dir> [symbol-filter]
#   file-or-dir    a single source file, or a directory (non-recursive unless
#                  KERRIGAN_SKELETON_DEPTH=N is set)
#   symbol-filter  optional substring — only lines whose symbol name matches print
#
# Typical flow: run this on the file/dir a task needs, spot the symbol and its
# line number in the output, then `Read` with `offset`/`limit` around just
# that line — not the whole file.

target="${1:?usage: kerrigan-skeleton.sh <file-or-dir> [symbol-filter]}"
filter="${2:-}"

src_ext='rs|ts|tsx|js|jsx|mjs|cjs|py|go|rb|java|kt|swift|c|cc|cpp|h|hpp|cs|php|vue|svelte|dart'

collect_files() {
  if [[ -f "$target" ]]; then
    echo "$target"
  elif [[ -d "$target" ]]; then
    # KERRIGAN_SKELETON_DEPTH=N scans N levels down (default 1, the "key directory" convention).
    find "$target" -maxdepth "${KERRIGAN_SKELETON_DEPTH:-1}" -type f \
      -not -path '*/node_modules/*' -not -path '*/vendor/*' -not -path '*/.git/*' 2>/dev/null \
      | grep -E "\.($src_ext)\$" || true
  else
    echo "kerrigan-skeleton: no such file or directory: $target" >&2
    exit 1
  fi
}

have_ctags="no"
if command -v ctags >/dev/null 2>&1 && ctags --version 2>/dev/null | grep -qi universal; then
  have_ctags="yes"
fi

emit_ctags() {
  local f="$1"
  ctags -x --sort=yes "$f" 2>/dev/null | awk '{
    name=$1; kind=$2; line=$3; file=$4;
    pat=""; for (i = 5; i <= NF; i++) pat = pat (i > 5 ? " " : "") $i;
    printf "%s:%s: %s %s — %s\n", file, line, kind, name, pat
  }'
}

# Crude but dependency-free: matches common declaration keywords per broad
# language family. A locator, not a compiler — comment/string false positives
# are possible; confirm with Read if a hit looks off.
emit_regex() {
  local f="$1" ext="${f##*.}"
  case "$ext" in
    rs)
      grep -nE '^[[:space:]]*(pub(\([^)]*\))?[[:space:]]+)?(async[[:space:]]+)?(fn|struct|enum|trait|impl|const|static)[[:space:]]+[A-Za-z_]' "$f" ;;
    ts|tsx|js|jsx|mjs|cjs)
      # Top-level only (no leading whitespace) — indented hits are almost
      # always local variables/nested blocks, not symbols other files import.
      grep -nE '^(export[[:space:]]+)?(default[[:space:]]+)?(async[[:space:]]+)?(function|class|interface|type|const|enum)[[:space:]]+[A-Za-z_]' "$f" ;;
    py)
      grep -nE '^[[:space:]]*(async[[:space:]]+)?(def|class)[[:space:]]+[A-Za-z_]' "$f" ;;
    go)
      grep -nE '^[[:space:]]*(func([[:space:]]*\([^)]*\))?[[:space:]]+[A-Za-z_]|type[[:space:]]+[A-Za-z_].*(struct|interface))' "$f" ;;
    rb)
      grep -nE '^[[:space:]]*(class|module|def)[[:space:]]+[A-Za-z_]' "$f" ;;
    java|kt|cs|swift)
      grep -nE '^[[:space:]]*(public|private|protected|internal|fun|func)[[:space:]].*[A-Za-z_][[:space:]]*\(' "$f" ;;
    *)
      grep -nE '^[[:space:]]*(function|class|struct|interface|def|fn)[[:space:]]+[A-Za-z_]' "$f" ;;
  esac | sed "s|^|$f:|" || true
}

files="$(collect_files)"
[[ -z "$files" ]] && { echo "(no recognized source files in $target)"; exit 0; }

output="$(while IFS= read -r f; do
  [[ -z "$f" ]] && continue
  if [[ "$have_ctags" == "yes" ]]; then
    emit_ctags "$f"
  else
    emit_regex "$f"
  fi
done <<< "$files")"

if [[ -z "$output" ]]; then
  echo "(no symbols found — regex fallback has limited coverage; consider installing universal-ctags, or Read the file directly)"
  exit 0
fi

final="$output"
if [[ -n "$filter" ]]; then
  final="$(echo "$output" | grep -i -- "$filter" || true)"
  [[ -z "$final" ]] && final="(no symbol matching '$filter')"
fi
echo "$final"

# Log actual measured savings (chars/4 estimate) vs. reading the full
# file(s) instead — see reference/context-economy.md and `/kerrigan:savings`.
# Best-effort: never let logging failure affect the script's real output.
{
  script_dir="$(dirname "$0")"
  before_bytes=0
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    b="$(wc -c < "$f" 2>/dev/null || echo 0)"
    before_bytes=$(( before_bytes + b ))
  done <<< "$files"
  after_bytes="$(printf '%s' "$final" | wc -c)"
  before_tok=$(( (before_bytes + 3) / 4 ))
  after_tok=$(( (after_bytes + 3) / 4 ))
  if [[ "$before_tok" -gt "$after_tok" ]]; then
    "$script_dir/kerrigan-savings-log.sh" skeleton "$before_tok" "$after_tok" "$target"
  fi
} 2>/dev/null || true
