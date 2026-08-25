#!/usr/bin/env bash
set -euo pipefail

# Mechanical init-state check — no model call. Every command in this plugin except
# init/config/compat/backlog/savings runs this first (see reference/init-gate.md) so none of them
# silently guesses on a project init has never touched.
#
# Usage: kerrigan-init-check.sh
# Prints INITIALIZED (exit 0) if PROJECT_MAP.yaml exists, NOT_INITIALIZED (exit 1) otherwise.

cd "$(dirname "$0")/../../../.."
state_dir=".claude/skills/kerrigan"

if [[ -f "$state_dir/PROJECT_MAP.yaml" ]]; then
  echo "INITIALIZED"
  exit 0
else
  echo "NOT_INITIALIZED"
  exit 1
fi
