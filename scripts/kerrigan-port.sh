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
#   ready [N] [--claim <owner>]
#                        next N todo modules whose deps are all done (default 10);
#                        --claim marks them in_progress with that owner under a lock,
#                        so parallel runs never take the same module
#   set <id> <status> [owner]   change one module's status (and owner), under a lock
# Registry path: KERRIGAN_PORT_REGISTRY, else port_registry from KERRIGAN_CONFIG.yaml,
# relative to the working root.

here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_root.sh"
reg="${KERRIGAN_PORT_REGISTRY:-$("$here/kerrigan-config-check.sh" port_registry)}"
[[ -f "$reg" ]] || { echo "no port registry at $reg — run /kerrigan:port to create one"; exit 1; }


# Writers take a lock: mkdir is atomic everywhere, flock is not on macOS.
lockdir="$reg.lock"
lock() {
  for _ in $(seq 1 100); do
    if mkdir "$lockdir" 2>/dev/null; then trap 'rmdir "$lockdir" 2>/dev/null || true' EXIT; return 0; fi
    sleep 0.1
  done
  echo "kerrigan-port: could not take $lockdir" >&2; exit 1
}
re_id() { printf '%s' "$1" | sed 's/[.[*^$/]/\\&/g'; }
set_status() {  # <id> <status> [owner]
  local rid; rid="$(re_id "$1")"
  sed -i.bak -E "/id: *$rid[,}]/ s/status: *[a-z_]+/status: $2/" "$reg"
  if [[ -n "${3:-}" ]]; then
    sed -i.bak -E "/id: *$rid[,}]/ s/owner: *(\"[^\"]*\"|[^,}]*)/owner: \"$3\"/" "$reg"
  fi
  rm -f "$reg.bak"
}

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
    shift; max=10; claim=""
    while [[ $# -gt 0 ]]; do
      case "$1" in --claim) claim="${2:?--claim needs an owner}"; shift 2 ;; *) max="$1"; shift ;; esac
    done
    [[ -n "$claim" ]] && lock
    done_ids=" $(grep -E 'status: *(done|skipped)' "$reg" | sed -nE 's/.*id: *([^,}]*).*/\1/p' | xargs) "
    c=0; picked=()
    while IFS= read -r l; do
      [[ "$(field status "$l")" == todo ]] || continue
      deps="$(field deps "$l" | tr -d '[]' | tr ',' ' ')"
      ok=1; for d in $deps; do [[ "$done_ids" == *" $d "* ]] || { ok=0; break; }; done
      [[ $ok -eq 1 ]] || continue
      echo "$(field id "$l") | $(field src "$l") -> $(field dst "$l") | parity: $(field parity "$l")"
      picked+=("$(field id "$l")")
      c=$((c + 1)); [[ $c -ge $max ]] && break
    done < <(grep -E '^\s*- \{.*id:' "$reg")
    if [[ -n "$claim" ]]; then for id in "${picked[@]}"; do set_status "$id" in_progress "$claim"; done; fi
    [[ $c -gt 0 ]] || echo "(nothing ready — every todo module waits on an unfinished dependency)"
    ;;
  set)
    id="${2:?id}"; st="${3:?status}"; owner="${4:-}"
    case "$st" in todo|spec|in_progress|parity_red|done|skipped) ;; *) echo "bad status: $st" >&2; exit 1 ;; esac
    grep -qE "id: *$(re_id "$id")[,}]" "$reg" || { echo "no module $id" >&2; exit 1; }
    lock
    set_status "$id" "$st" "$owner"
    echo "$id -> $st${owner:+ (owner $owner)}"
    ;;
  *) echo "usage: kerrigan-port.sh <status|ready [N] [--claim owner]|set <id> <status> [owner]>" >&2; exit 1 ;;
esac
