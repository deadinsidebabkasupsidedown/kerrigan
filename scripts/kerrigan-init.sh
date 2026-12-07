#!/usr/bin/env bash
set -euo pipefail

# Mechanical scan for `/kerrigan:init`. Does the file-finding/listing work that
# needs no model judgment at all, so the LLM step that follows only has to
# reason over a compact digest instead of re-deriving it from a raw repo walk.
# Prints a compact digest to stdout; init dispatches that digest to a
# haiku-tier Agent for the actual PROJECT_MAP.yaml synthesis.
#
# Two modes, picked automatically:
#   - single project: the root is itself a git repo (the original behavior).
#   - workspace: the root is NOT a git repo but holds git repos one or two
#     levels down — kerrigan was installed one directory above several
#     projects. Each project's internal harness (CLAUDE.md + @imports,
#     .claude/skills, .claude/agents, settings, docs/standards, specs, ADRs)
#     is listed so init can pull it into context. See reference/workspace.md.
#
# Override the root with KERRIGAN_ROOT=<dir>.

. "$(dirname "$0")/_root.sh"
root="$(pwd)"

# Lists one project's harness — paths only, never file contents.
scan_harness() {
  local p="$1"
  echo "### harness: $p"
  local f
  [[ -f "$p/CLAUDE.md" ]] || echo "instructions: MISSING ($p/CLAUDE.md)"
  for f in CLAUDE.md CLAUDE.local.md AGENTS.md .claude/CLAUDE.md; do
    [[ -f "$p/$f" ]] || continue
    echo "instructions: $p/$f"
    # @imports pull rule files into Claude's context — list them, they are the project's rules.
    grep -oE '^@[^ ]+' "$p/$f" 2>/dev/null | sed "s#^@#  import: $p/#" || true
    grep -qE '^## (Отступления|Deviations)' "$p/$f" 2>/dev/null && echo "  deviations section: yes"
  done
  [[ -f "$p/.claude/settings.json" ]] && echo "settings: $p/.claude/settings.json" || echo "settings: MISSING"
  if [[ -d "$p/.claude/skills" ]]; then
    for f in "$p"/.claude/skills/*/SKILL.md; do
      [[ -f "$f" ]] || continue
      echo "skill: $(basename "$(dirname "$f")") | $f"
    done
  fi
  if [[ -d "$p/.claude/agents" ]]; then
    for f in "$p"/.claude/agents/*.md; do
      [[ -f "$f" ]] || continue
      echo "agent: $(grep -m1 '^name:' "$f" | cut -d: -f2- | xargs || true) | $f"
    done
  fi
  [[ -f "$p/.mcp.json" ]] && echo "mcp: $p/.mcp.json"
  if [[ -d "$p/docs/standards" ]]; then
    echo "standards: $p/docs/standards (version: $(cat "$p/docs/standards/VERSION" 2>/dev/null || echo unknown))"
  else
    echo "standards: MISSING"
  fi
  [[ -d "$p/specs" ]] && echo "specs: $(find "$p/specs" -maxdepth 1 -name '*.md' | wc -l | xargs) file(s) in $p/specs"
  [[ -d "$p/docs/adr" ]] && echo "adr: $(find "$p/docs/adr" -maxdepth 1 -name '*.md' | wc -l | xargs) file(s) in $p/docs/adr"
  for f in Makefile docker-compose.yml .env.example .githooks/commit-msg; do
    [[ -e "$p/$f" ]] && echo "tooling: $p/$f"
  done
  if [[ -f "$p/Makefile" ]]; then
    grep -oE '^(check|check-standards|lint|test|fmt)[a-z-]*:' "$p/Makefile" | tr -d ':' | sed 's/^/  make target: /' || true
  fi
  # Stack markers — what kind of agents this project needs.
  find "$p" -maxdepth 3 \( -name package.json -o -name go.mod -o -name composer.json -o -name pubspec.yaml \
    -o -name Cargo.toml -o -name pyproject.toml \) -not -path '*/node_modules/*' -not -path '*/vendor/*' 2>/dev/null \
    | sort | sed 's/^/stack: /'
  # Docs: titles only.
  if [[ -d "$p/docs" ]]; then
    find "$p/docs" -maxdepth 2 -type f -name '*.md' -not -path '*/standards/*' | sort | head -40 | sed 's/^/doc: /'
  fi
  for f in README.md PRODUCT.md ROADMAP.md; do
    [[ -f "$p/$f" ]] && echo "doc: $p/$f"
  done
  echo "recent history:"
  git -C "$p" log --oneline -10 2>/dev/null | sed 's/^/  /' || echo "  (no commits)"
  echo
}

echo "# kerrigan init scan — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "root: $root"

if git -C "$root" rev-parse --show-toplevel >/dev/null 2>&1 \
   && [[ "$(git -C "$root" rev-parse --show-toplevel)" == "$root" ]]; then
  echo "mode: single"
  echo
  scan_harness "."
else
  projects="$(find . -mindepth 2 -maxdepth 3 -name .git -not -path './.claude/*' 2>/dev/null \
    | sed 's#/\.git$##' | sort)"
  if [[ -z "$projects" ]]; then
    echo "mode: single (no git repo found at or below root)"
    echo
    scan_harness "."
  else
    echo "mode: workspace"
    echo "projects:"
    sed 's/^/  - /' <<<"$projects"
    echo
    echo "## workspace-level harness"
    [[ -f CLAUDE.md ]] && echo "instructions: ./CLAUDE.md" || echo "instructions: MISSING (./CLAUDE.md)"
    if [[ -d .claude/agents ]]; then
      for f in .claude/agents/*.md; do
        [[ -f "$f" ]] && echo "agent: $(grep -m1 '^name:' "$f" | cut -d: -f2- | xargs || true) | $f"
      done
    fi
    echo
    while IFS= read -r p; do scan_harness "$p"; done <<<"$projects"
  fi
fi

echo "## standards source"
std="$("$KERRIGAN_HOME/scripts/kerrigan-config-check.sh" standards_path)"
echo "standards_path: $std"

echo
echo "## existing kerrigan state files"
for f in BACKLOG.md DELEGATE_LOG.md RESEARCH_LOG.md PROJECT_MAP.yaml ROLE_MATRIX.yaml TASK_MAP.yaml COMPETENCY_GRAPH.yaml SKILL_TRAITS.md ROUTINES.md KERRIGAN_CONFIG.yaml; do
  [[ -f "$KERRIGAN_STATE/$f" ]] && echo "$f (exists)"
done
exit 0
