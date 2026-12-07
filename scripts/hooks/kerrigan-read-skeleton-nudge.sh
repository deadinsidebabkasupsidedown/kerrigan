#!/usr/bin/env bash
set -euo pipefail

# Opt-in PreToolUse hook for the "Read" tool — NOT wired up by a plain plugin
# install. A project opts in explicitly via its own .claude/settings.json
# (see README.md "Hooks (opt-in" for the exact wiring and why this is opt-in
# rather than forced on every install).
#
# What it does: when Read is about to pull a file in full (no offset/limit)
# and that file is past a line-count threshold, it injects a non-blocking
# nudge pointing at kerrigan-skeleton.sh — the same "locate before you read"
# rule from reference/context-economy.md, except enforced automatically each
# time instead of relying on a model remembering a prose rule. It never
# blocks or denies the read: always "allow", sometimes with an added note.
# Requires python3 (for JSON in/out) — no jq dependency.
#
# Contract: reads the PreToolUse JSON payload on stdin, writes a
# hookSpecificOutput JSON decision on stdout. See Claude Code's hooks
# reference for the full schema.

threshold="${KERRIGAN_SKELETON_HINT_LINES:-300}"

allow_plain() {
  printf '%s' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow"}}'
  exit 0
}

allow_with_note() {
  python3 -c '
import json, sys
msg = sys.argv[1]
print(json.dumps({"hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "allow",
    "additionalContext": msg,
}}))
' "$1"
  exit 0
}

parsed="$(python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    print("\t\t0\t0")
    sys.exit(0)
tool_name = d.get("tool_name", "") or ""
ti = d.get("tool_input", {}) or {}
file_path = ti.get("file_path", "") or ""
has_offset = "1" if ti.get("offset") not in (None, "") else "0"
has_limit = "1" if ti.get("limit") not in (None, "") else "0"
print(f"{tool_name}\t{file_path}\t{has_offset}\t{has_limit}")
' 2>/dev/null || true)"

IFS=$'\t' read -r tool_name file_path has_offset has_limit <<< "$parsed"

[[ "$tool_name" != "Read" ]] && allow_plain
[[ -z "$file_path" || ! -f "$file_path" ]] && allow_plain
[[ "$has_offset" == "1" || "$has_limit" == "1" ]] && allow_plain

lines="$(wc -l < "$file_path" 2>/dev/null || echo 0)"
[[ "$lines" -le "$threshold" ]] && allow_plain

skeleton_script="$(cd "$(dirname "$0")/.." && pwd)/kerrigan-skeleton.sh"
msg="Note from kerrigan: $file_path is $lines lines and is about to be read in full. If you're looking for a specific symbol, running '$skeleton_script' \"$file_path\" [symbol] first (then Read with offset/limit around the hit) is usually cheaper. Proceeding with the full read now."

allow_with_note "$msg"
