#!/usr/bin/env bash
set -euo pipefail

# Mechanical init-state check — no model call. Every command in this plugin except
# init/config/compat/backlog/savings runs this first (see reference/init-gate.md) so none of them
# silently guesses on a project init has never touched.
#
# Usage: kerrigan-init-check.sh
# Prints INITIALIZED (exit 0) if PROJECT_MAP.yaml exists, NOT_INITIALIZED (exit 1) otherwise,
# then "state: <dir>" — the folder that holds every kerrigan state file
# (PROJECT_MAP.yaml, KERRIGAN_CONFIG.yaml, BACKLOG.md, logs). Read and write them there.
# Last line: "autonomy: attended|unattended" (reference/autonomy.md).

. "$(dirname "$0")/_root.sh"
state_dir="$KERRIGAN_STATE"
auto="$("$KERRIGAN_HOME/scripts/kerrigan-config-check.sh" autonomy)"

if [[ -f "$state_dir/PROJECT_MAP.yaml" ]]; then
  echo "INITIALIZED"
  echo "state: $state_dir"
  echo "autonomy: $auto"
  exit 0
else
  echo "NOT_INITIALIZED"
  echo "state: $state_dir"
  echo "autonomy: $auto"
  exit 1
fi
