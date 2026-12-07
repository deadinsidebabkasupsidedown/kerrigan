#!/usr/bin/env bash
set -euo pipefail

# Mechanical config lookup — no model call. Every skill that would otherwise run `git commit`, or
# that assumes a backlog source, checks this first (see reference/commit-policy.md). Missing
# config is always the safe default (never commit, unknown task source), never an error.
#
# Usage: kerrigan-config-check.sh <commits_allowed|task_source|external_tracker_name|backlog_mirror|commits_note|standards_path>

. "$(dirname "$0")/_root.sh"
config="$KERRIGAN_HOME/KERRIGAN_CONFIG.yaml"
field="${1:?usage: kerrigan-config-check.sh <field>}"

if [[ ! -f "$config" ]]; then
  case "$field" in
    commits_allowed) echo "false (no config yet — /kerrigan:config has not been run; default is never commit)" ;;
    task_source) echo "unknown (no config yet — /kerrigan:config has not been run)" ;;
    *) echo "unset (no config yet)" ;;
  esac
  exit 0
fi

value="$(grep -E "^${field}:" "$config" | head -1 | cut -d: -f2- | sed 's/#.*//' | xargs || true)"
echo "${value:-unset}"
