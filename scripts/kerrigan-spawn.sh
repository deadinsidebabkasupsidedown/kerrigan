#!/usr/bin/env bash
set -euo pipefail

# Mechanical templater for `/kerrigan spawn`. Takes the fields the LLM step
# already inferred (name, description, tools, model) and writes
# .claude/agents/<name>.md with correct frontmatter formatting — YAML
# quoting/indentation is a mechanical concern, not something worth spending
# model output tokens re-deriving correctly every time.
#
# Usage:
#   kerrigan-spawn.sh <name> <model> <tools-csv> <body-file>
#
# <body-file> must contain the description as its first line, a blank line,
# then the system-prompt body — i.e. exactly what goes after the frontmatter
# fence. Reads from stdin if <body-file> is "-".

if [[ $# -ne 4 ]]; then
  echo "usage: kerrigan-spawn.sh <name> <model> <tools-csv> <body-file|->" >&2
  exit 1
fi

name="$1"
model="$2"
tools="$3"
body_file="$4"

if [[ ! "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
  echo "error: name must be kebab-case (e.g. 'billing-linter'), got: $name" >&2
  exit 1
fi

. "$(dirname "$0")/_root.sh"
# KERRIGAN_SPAWN_DIR: write into a role catalog folder instead of .claude/agents
# (reference/role-catalog.md). KERRIGAN_SPAWN_TAGS: "a, b, c" -> tags: [a, b, c].
dir="${KERRIGAN_SPAWN_DIR:-.claude/agents}"
out="$dir/${name}.md"

if [[ -f "$out" ]]; then
  echo "error: $out already exists — this script never overwrites an existing role." >&2
  exit 1
fi

if [[ "$body_file" == "-" ]]; then
  content="$(cat)"
else
  content="$(cat "$body_file")"
fi

description="$(head -n1 <<<"$content")"
body="$(tail -n +3 <<<"$content")"

mkdir -p "$dir"
{
  echo "---"
  echo "name: $name"
  echo "description: $description"
  [[ -n "${KERRIGAN_SPAWN_TAGS:-}" ]] && echo "tags: [${KERRIGAN_SPAWN_TAGS}]"
  echo "tools: $tools"
  echo "model: $model"
  echo "---"
  echo
  echo "$body"
} > "$out"

echo "wrote $out"
