#!/usr/bin/env bash
set -euo pipefail

# Port registry reader — no model call. The registry is the single record of a
# port: which old module maps to which new one, its status, what it depends on,
# and which parity test proves the behavior did not change (SPEC-7).
# Format (one module per line, flow-style YAML, so grep/sed can read it):
#
#   modules:
#     - {id: billing.invoice, src: legacy/billing/invoice.php, dst: backend/app/Billing/Invoice.php, status: todo, deps: [billing.core], parity: tests/Parity/InvoiceTest.php, owner: ""}
#
# Statuses: todo -> spec -> in_progress -> parity_red -> done   (or: skipped)
#
# Usage: kerrigan-port.sh <status|ready|set> [registry]
#   status               counts per status + progress
#   ready [N]            next N todo modules whose deps are all done (default 10)
#   set <id> <status>    change one module's status in place
# Registry path: KERRIGAN_PORT_REGISTRY, else port_registry from KERRIGAN_CONFIG.yaml,
# relative to the working root.

here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_root.sh"
reg="${KERRIGAN_PORT_REGISTRY:-$("$here/kerrigan-config-check.sh" port_registry)}"
[[ -f "$reg" ]] || { echo "no port registry at $reg — run /kerrigan:port to create one"; exit 1; }

field() { sed -nE "s/.*[{ ,]$1: *(\[[^]]*\]|[^,}]*).*/\1/p" <<<"$2" | xargs; }

case "${1:-status}" in
  status)
    total=0; declare -A n=()
    while IFS= read -r l; do
      s="$(field status "$l")"; n[$s]=$(( ${n[$s]:-0} + 1 )); total=$((total + 1))
    done < <(grep -E '^\s*- \{.*id:' "$reg")
    for s in todo spec in_progress parity_red done skipped; do
      printf '%-12s %s\n' "$s" "${n[$s]:-0}"
    done
    done_n=$(( ${n[done]:-0} + ${n[skipped]:-0} ))
    echo "progress     $done_n/$total"
    ;;
  ready)
    max="${2:-10}"
    done_ids=" $(grep -E 'status: *(done|skipped)' "$reg" | sed -nE 's/.*id: *([^,}]*).*/\1/p' | xargs) "
    c=0
    while IFS= read -r l; do
      [[ "$(field status "$l")" == todo ]] || continue
      deps="$(field deps "$l" | tr -d '[]' | tr ',' ' ')"
      ok=1; for d in $deps; do [[ "$done_ids" == *" $d "* ]] || { ok=0; break; }; done
      [[ $ok -eq 1 ]] || continue
      echo "$(field id "$l") | $(field src "$l") -> $(field dst "$l") | parity: $(field parity "$l")"
      c=$((c + 1)); [[ $c -ge $max ]] && break
    done < <(grep -E '^\s*- \{.*id:' "$reg")
    [[ $c -gt 0 ]] || echo "(nothing ready — every todo module waits on an unfinished dependency)"
    ;;
  set)
    id="${2:?id}"; st="${3:?status}"
    case "$st" in todo|spec|in_progress|parity_red|done|skipped) ;; *) echo "bad status: $st" >&2; exit 1 ;; esac
    grep -qE "id: *$id[,}]" "$reg" || { echo "no module $id" >&2; exit 1; }
    sed -i.bak -E "/id: *$id[,}]/ s/status: *[a-z_]+/status: $st/" "$reg" && rm -f "$reg.bak"
    echo "$id -> $st"
    ;;
  *) echo "usage: kerrigan-port.sh <status|ready [N]|set <id> <status>>" >&2; exit 1 ;;
esac
