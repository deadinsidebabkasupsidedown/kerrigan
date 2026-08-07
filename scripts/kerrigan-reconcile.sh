#!/usr/bin/env bash
set -euo pipefail

# Mechanical drift check for `/kerrigan orchestrate` step 1. Catches the
# common no-drift case without a model call at all: if nothing here looks
# off, orchestrate skips the product-manager reconcile dispatch entirely.
# Exits 0 with "no drift detected" when clean, exits 1 and prints findings
# when a full reconcile pass is actually warranted.

cd "$(dirname "$0")/../../../.."

state_dir=".claude/skills/kerrigan"
backlog="$state_dir/BACKLOG.md"
plan="PROJECT_PLAN.md"

findings=()

if [[ ! -f "$backlog" ]]; then
  echo "no BACKLOG.md yet — nothing to reconcile"
  exit 0
fi

# Flag NOW items whose exact text also appears in recent commit subjects —
# a cheap signal that the item may have already shipped and wasn't removed.
while IFS= read -r line; do
  [[ "$line" =~ ^-\ (\[AGENT\]|\[OPERATOR\])?\ *(.+)$ ]] || continue
  item="${BASH_REMATCH[2]}"
  short="$(echo "$item" | cut -c1-40)"
  if git log --oneline -30 2>/dev/null | grep -qiF "$short"; then
    findings+=("possibly-shipped: $item")
  fi
done < <(awk '/^## NOW/{flag=1;next}/^## /{flag=0}flag' "$backlog")

# Flag PROJECT_PLAN.md's ## Next entries that don't appear anywhere in BACKLOG.md.
if [[ -f "$plan" ]]; then
  while IFS= read -r line; do
    [[ "$line" =~ ^-\ *(.+)$ ]] || continue
    item="${BASH_REMATCH[1]}"
    short="$(echo "$item" | cut -c1-40)"
    if ! grep -qiF "$short" "$backlog"; then
      findings+=("missing-from-backlog: $item")
    fi
  done < <(awk '/^## Next/{flag=1;next}/^## /{flag=0}flag' "$plan")
fi

if [[ ${#findings[@]} -eq 0 ]]; then
  echo "no drift detected"
  exit 0
else
  printf '%s\n' "${findings[@]}"
  exit 1
fi
