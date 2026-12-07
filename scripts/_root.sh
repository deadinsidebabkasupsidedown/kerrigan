# Sourced by every kerrigan script — not run directly.
# KERRIGAN_HOME: this plugin's own folder, where all its state files live.
# Working root: $KERRIGAN_ROOT if set, otherwise the folder kerrigan is installed
# under (<root>/.claude/skills/kerrigan). When that root holds several git
# projects, it is a workspace — see reference/workspace.md.
KERRIGAN_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${KERRIGAN_ROOT:-$KERRIGAN_HOME/../../..}"
