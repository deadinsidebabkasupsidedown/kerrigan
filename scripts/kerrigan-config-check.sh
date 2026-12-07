#!/usr/bin/env bash
set -euo pipefail

# Mechanical config lookup — no model call. Every skill that would otherwise run `git commit`, or
# that assumes a backlog source, checks this first (see reference/commit-policy.md). Missing
# config is always the safe default (never commit, unknown task source), never an error.
#
# Usage: kerrigan-config-check.sh <state_dir|commits_allowed|task_source|external_tracker_name|backlog_mirror|commits_note|standards_path|workflow|slices|worker_models|orchestrator_model|roles_path|port_registry|run_budget_tokens|autonomy|max_parallel|max_waves|setup_command|git_permissions|merge_method>

. "$(dirname "$0")/_root.sh"
config="$KERRIGAN_STATE/KERRIGAN_CONFIG.yaml"
field="${1:?usage: kerrigan-config-check.sh <field>}"

# Where kerrigan's state files live (see _root.sh) — not a config field.
if [[ "$field" == "state_dir" ]]; then echo "$KERRIGAN_STATE"; exit 0; fi
# KERRIGAN_<FIELD> in the environment wins (KERRIGAN_AUTONOMY, KERRIGAN_RUN_BUDGET_TOKENS,
# KERRIGAN_MAX_PARALLEL, ...), so a loop driver can run unattended without changing the
# project's config for interactive sessions. Not for commits_allowed: that one stays a
# decision written down in the config (reference/commit-policy.md).
if [[ "$field" != "commits_allowed" && "$field" != "git_permissions" ]]; then
  env_name="KERRIGAN_$(tr '[:lower:]' '[:upper:]' <<<"$field")"
  if [[ -n "${!env_name:-}" ]]; then echo "${!env_name}"; exit 0; fi
fi

# git_permissions: none | commit | push | pr | merge (each includes the ones before it).
# commit = local commits on kerrigan's own branches only. A one-time grant in the
# conversation raises it for one run (kerrigan-run.sh grant). Older configs that only
# set commits_allowed map onto it: true/branch -> commit, anything else -> none.
if [[ "$field" == "git_permissions" ]]; then
  v=""
  if [[ -f "$config" ]]; then
    v="$(grep -E '^git_permissions:' "$config" | head -1 | cut -d: -f2- | sed 's/#.*//' | xargs || true)"
    if [[ -z "$v" ]]; then
      ca="$(grep -E '^commits_allowed:' "$config" | head -1 | cut -d: -f2- | sed 's/#.*//' | xargs || true)"
      case "$ca" in true|branch) v=commit ;; "") v=commit ;; *) v=none ;; esac
    fi
  fi
  case "${v:-commit}" in none|commit|push|pr|merge) echo "${v:-commit}" ;; *) echo "none (bad value '$v')" ;; esac
  exit 0
fi

# Defaults for optional fields, used when the config or the field is missing.
default_for() {
  case "$1" in
    workflow) echo "plain" ;;          # plain | kanban — kanban turns on BACKLOG.md upkeep
    slices) echo "off" ;;              # on | off — off: SUMMARY.md/*.slice.md only on demand
    worker_models) echo "haiku,sonnet" ;;
    orchestrator_model) echo "inherit" ;;
    roles_path) echo "" ;;
    port_registry) echo "docs/port/registry.yaml" ;;
    run_budget_tokens) echo "0" ;;   # runaway guard per orchestrate/delegate run; 0 = off
    autonomy) echo "attended" ;;     # attended | unattended — see reference/autonomy.md
    max_parallel) echo "4" ;;        # agents per wave
    max_waves) echo "8" ;;           # waves per run before kerrigan stops and reports
    setup_command) echo "" ;;        # run once per fresh worktree before its check
    merge_method) echo "squash" ;;   # squash | merge | rebase, for kerrigan-ship.sh
    *) return 1 ;;
  esac
}

if [[ ! -f "$config" ]]; then
  if default_for "$field" >/dev/null; then default_for "$field"; exit 0; fi
  case "$field" in
    commits_allowed) echo "false (no config yet — /kerrigan:config has not been run; default is never commit)" ;;
    task_source) echo "unknown (no config yet — /kerrigan:config has not been run)" ;;
    *) echo "unset (no config yet)" ;;
  esac
  exit 0
fi

value="$(grep -E "^${field}:" "$config" | head -1 | cut -d: -f2- | sed 's/#.*//' | xargs || true)"
if [[ -z "$value" ]] && default_for "$field" >/dev/null; then value="$(default_for "$field")"; fi
echo "${value:-unset}"
