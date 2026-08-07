#!/usr/bin/env bash
set -euo pipefail

# Mechanical scan for `/kerrigan init`. Does the file-finding/listing work that
# needs no model judgment at all, so the LLM step that follows only has to
# reason over a compact digest instead of re-deriving it from a raw repo walk.
# Prints a compact digest to stdout; init dispatches that digest to a
# haiku-tier Agent for the actual PROJECT_MAP.yaml synthesis (the only part
# of this command that needs judgment: naming ambiguity, one-line purposes).

cd "$(dirname "$0")/../../../.."

echo "# kerrigan init scan — $(date -u +%Y-%m-%dT%H:%M:%SZ)"

echo
echo "## docs/ tree"
if [[ -d docs ]]; then
  find docs -type f \( -name '*.md' -o -name '*.yaml' -o -name '*.yml' \) | sort
else
  echo "(no docs/ directory)"
fi

echo
echo "## candidate top-level docs"
for f in README.md PRODUCT.md ROADMAP.md PROJECT_PLAN.md docs/ROADMAP.md docs/PROJECT_ANALYSIS.md docs/architecture.md; do
  [[ -f "$f" ]] && echo "$f"
done

echo
echo "## agent roster"
if [[ -d .claude/agents ]]; then
  for f in .claude/agents/*.md; do
    [[ -f "$f" ]] || continue
    name="$(grep -m1 '^name:' "$f" | cut -d: -f2- | xargs || true)"
    echo "$f | name: ${name:-?}"
  done
else
  echo "(no .claude/agents/ directory)"
fi

echo
echo "## recent history (last 30)"
git log --oneline -30 2>/dev/null || echo "(not a git repo, or no commits)"

echo
echo "## existing kerrigan state files"
state_dir=".claude/skills/kerrigan"
if [[ -d "$state_dir" ]]; then
  for f in BACKLOG.md DELEGATE_LOG.md RESEARCH_LOG.md RESEARCH_LOG.md PROJECT_MAP.yaml ROLE_MATRIX.yaml TASK_MAP.yaml COMPETENCY_GRAPH.yaml SKILL_TRAITS.md ROUTINES.md; do
    [[ -f "$state_dir/$f" ]] && echo "$f (exists)"
  done
fi
