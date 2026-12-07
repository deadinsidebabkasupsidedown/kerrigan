# Sourced by every kerrigan script — not run directly.
# KERRIGAN_HOME: this plugin's own folder (code: skills/, reference/, scripts/).
# Working root: $KERRIGAN_ROOT if set; else, when kerrigan is cloned into
# <root>/.claude/skills/kerrigan (the documented install), that <root>; else
# (a marketplace or --plugin-dir install, where the plugin folder sits in a
# shared, versioned cache) $CLAUDE_PROJECT_DIR or the current folder. When
# that root holds several git projects, it is a workspace — see
# reference/workspace.md.
# KERRIGAN_STATE: where kerrigan's own state files live (PROJECT_MAP.yaml,
# KERRIGAN_CONFIG.yaml, BACKLOG.md, logs). The install folder for the
# documented install (unchanged), <root>/.claude/kerrigan/ otherwise, so state
# is per project and survives a plugin update. Override with $KERRIGAN_STATE.
KERRIGAN_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -n "${KERRIGAN_ROOT:-}" ]]; then
  cd "$KERRIGAN_ROOT"
elif [[ "$KERRIGAN_HOME" == */.claude/skills/* ]]; then
  cd "$KERRIGAN_HOME/../../.."
else
  cd "${CLAUDE_PROJECT_DIR:-$PWD}"
fi
if [[ -z "${KERRIGAN_STATE:-}" ]]; then
  if [[ "$KERRIGAN_HOME" == */.claude/skills/* ]]; then
    KERRIGAN_STATE="$KERRIGAN_HOME"
  else
    KERRIGAN_STATE="$(pwd)/.claude/kerrigan"
  fi
fi
mkdir -p "$KERRIGAN_STATE" 2>/dev/null || true
# A state folder inside the project ignores itself, so it never lands in the project's git.
if [[ "$KERRIGAN_STATE" != "$KERRIGAN_HOME" && ! -e "$KERRIGAN_STATE/.gitignore" ]]; then
  printf '*\n' > "$KERRIGAN_STATE/.gitignore" 2>/dev/null || true
fi
