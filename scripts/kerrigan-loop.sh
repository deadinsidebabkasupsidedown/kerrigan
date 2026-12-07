#!/usr/bin/env bash
set -uo pipefail

# Unattended loop driver — runs headless Claude Code sessions back to back
# until the work is done, blocked, or a limit is hit. Each session runs with
# KERRIGAN_AUTONOMY=unattended (reference/autonomy.md): it never asks, it
# journals what needs a human as blocked, resumes the open run, and ends its
# reply with KERRIGAN_DONE / KERRIGAN_CONTINUE / KERRIGAN_BLOCKED: <why>.
#
# Usage: kerrigan-loop.sh --budget <tokens> [--sessions N] [--prompt "<text>"]
#                         [--session-timeout S] [-- <extra claude args>]
#   --budget           total tokens for the whole loop (input + cache_write + output,
#                      from kerrigan-usage.sh). Required, here or as run_budget_tokens.
#   --sessions         max headless sessions (default 10).
#   --prompt           what each session runs (default "/kerrigan:orchestrate").
#   --session-timeout  seconds per session (default 3600).
#   after --            passed to `claude -p` as is, e.g. --model opus,
#                      --permission-mode acceptEdits, --allowedTools "Bash(make check) Edit Write".
#
# Stops on: KERRIGAN_DONE, KERRIGAN_BLOCKED, budget, STOP file in the state folder
# (touch it to stop after the current session), 2 sessions in a row with no task
# newly done, 2 failed sessions in a row, or --sessions. Exit: 0 done, 2 blocked or
# not initialized, 3 budget, 4 no progress / errors / limits, 5 stopped by STOP file.
# Session outputs and a summary go to <state>/loop/<start>/.

here="$(cd "$(dirname "$0")" && pwd)"
budget=""; sessions=10; prompt="/kerrigan:orchestrate"; stimeout=3600; extra=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --budget) budget="$2"; shift 2 ;;
    --sessions) sessions="$2"; shift 2 ;;
    --prompt) prompt="$2"; shift 2 ;;
    --session-timeout) stimeout="$2"; shift 2 ;;
    --) shift; extra=("$@"); break ;;
    *) echo "unknown arg: $1" >&2; exit 1 ;;
  esac
done

. "$here/_root.sh"
export KERRIGAN_AUTONOMY=unattended
[[ -n "$budget" ]] || budget="$("$here/kerrigan-config-check.sh" run_budget_tokens)"
if ! [[ "$budget" =~ ^[0-9]+$ ]] || [[ "$budget" -eq 0 ]]; then
  echo "kerrigan-loop: a token budget is required (--budget N or run_budget_tokens in KERRIGAN_CONFIG.yaml)" >&2; exit 1
fi
export KERRIGAN_RUN_BUDGET_TOKENS="$budget"
command -v claude >/dev/null || { echo "kerrigan-loop: claude CLI not found" >&2; exit 1; }
command -v python3 >/dev/null || { echo "kerrigan-loop: python3 is required" >&2; exit 1; }
if ! "$here/kerrigan-init-check.sh" >/dev/null; then
  echo "KERRIGAN_BLOCKED: not initialized — run /kerrigan:init in an attended session first"; exit 2
fi

start="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
out="$KERRIGAN_STATE/loop/${start//:/}"; mkdir -p "$out"
done_count() { "$here/kerrigan-run.sh" counts 2>/dev/null | sed -nE 's/.*done=([0-9]+).*/\1/p' || true; }
log() { echo "$(date -u +%H:%M:%S) $*" | tee -a "$out/summary.txt"; }

reason="session limit ($sessions)"; code=4; stale=0; errors=0
log "loop start $start budget=$budget sessions=$sessions prompt=$prompt"
for ((i = 1; i <= sessions; i++)); do
  if [[ -f "$KERRIGAN_STATE/STOP" ]]; then reason="STOP file"; code=5; break; fi
  if ! "$here/kerrigan-usage.sh" --since "$start" --limit "$budget" > "$out/usage-before-$i.txt" 2>&1; then
    if grep -q BUDGET_EXCEEDED "$out/usage-before-$i.txt"; then reason="budget"; code=3; break; fi
  fi
  # A new run starts at 0 done; only an open run carries its count into this session.
  if "$here/kerrigan-run.sh" resume >/dev/null 2>&1; then before="$(done_count)"; else before=0; fi; before="${before:-0}"
  log "session $i start (done so far: $before)"
  if command -v timeout >/dev/null; then t=(timeout -k 30 "$stimeout"); else t=(); fi
  "${t[@]}" claude -p "$prompt" --output-format json "${extra[@]}" > "$out/session-$i.json" 2> "$out/session-$i.err"
  rc=$?
  verdict="$(python3 -I - "$out/session-$i.json" <<'PY'
import json, sys
try: d = json.load(open(sys.argv[1]))
except Exception: print("ERROR unreadable output"); sys.exit()
if d.get("is_error"): print("ERROR " + str(d.get("result", ""))[:200].replace("\n", " ")); sys.exit()
lines = [l.strip() for l in str(d.get("result", "")).strip().splitlines() if l.strip()]
last = next((l for l in reversed(lines) if l.startswith("KERRIGAN_")), "")
print(last or "NONE")
PY
)"
  after="$(done_count)"; after="${after:-0}"
  log "session $i end rc=$rc verdict=$verdict done=$after"
  case "$verdict" in
    KERRIGAN_DONE*) reason="done"; code=0; break ;;
    KERRIGAN_BLOCKED*) reason="${verdict#KERRIGAN_BLOCKED}"; reason="blocked${reason}"; code=2; break ;;
    ERROR*) errors=$((errors + 1)); [[ $rc -eq 124 ]] && log "session $i timed out after ${stimeout}s" ;;
    *) errors=0 ;;
  esac
  if [[ $errors -ge 2 ]]; then reason="2 failed sessions in a row"; code=4; break; fi
  if [[ "$after" -gt "$before" ]]; then stale=0; else stale=$((stale + 1)); fi
  if [[ $stale -ge 2 ]]; then reason="no task newly done in 2 sessions"; code=4; break; fi
done

log "loop end: $reason"
"$here/kerrigan-run.sh" status 2>/dev/null | tee -a "$out/summary.txt"
"$here/kerrigan-usage.sh" --since "$start" --log "loop: $reason" 2>/dev/null | tee -a "$out/summary.txt"
echo "logs: $out"
exit $code
