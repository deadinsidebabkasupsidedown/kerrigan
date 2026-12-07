#!/usr/bin/env bash
set -euo pipefail

# Real token metering — no model call, no estimate. Reads Claude Code's own
# session transcripts (~/.claude/projects/<encoded-cwd>/*.jsonl, including
# subagent transcripts under <session>/subagents/) and sums the API-reported
# `usage` of every assistant message, per model and per transcript (main
# thread vs each subagent). Messages are de-duplicated by request id.
#
# Usage: kerrigan-usage.sh [--since <ISO time>] [--session <id>] [--all-projects]
#                          [--log "<task label>"]
#   --since         only messages at/after this time (e.g. the moment a task started:
#                   `date -u +%Y-%m-%dT%H:%M:%SZ`). Default: everything.
#   --session       only this session id (and its subagents).
#   --all-projects  every project folder, not just the one for the current root.
#   --log           also append a one-line summary to TASK_USAGE.md.
#   --limit N       runaway guard: exit 3 and print BUDGET_EXCEEDED when the
#                   billed-at-full-rate tokens (input + cache_write + output,
#                   cache reads excluded) since --since pass N. Orchestrators
#                   call it before every new dispatch or re-dispatch.
#
# `orchestrate`/`delegate` note the start time before dispatching and call this
# with --since and --log when the task ends: that line is the task's real cost.
# Set CLAUDE_CONFIG_DIR if transcripts live somewhere other than ~/.claude.

since=""; session=""; all="no"; label=""; limit="0"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --since) since="$2"; shift 2 ;;
    --session) session="$2"; shift 2 ;;
    --all-projects) all="yes"; shift ;;
    --log) label="$2"; shift 2 ;;
    --limit) limit="$2"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; exit 1 ;;
  esac
done

. "$(dirname "$0")/_root.sh"
base="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects"
if [[ "$all" == "yes" ]]; then
  dirs=("$base")
else
  enc="$(pwd | sed 's#[^A-Za-z0-9]#-#g')"
  dirs=("$base/$enc")
fi
command -v python3 >/dev/null || { echo "kerrigan-usage: python3 is required" >&2; exit 1; }

python3 -I - "$since" "$session" "$label" "$KERRIGAN_STATE/TASK_USAGE.md" "$limit" "${dirs[@]}" <<'PY'
import json, os, sys, glob, datetime
since, session, label, logpath, limit, *dirs = sys.argv[1:]
limit = int(limit or 0)
files = []
for d in dirs:
    files += glob.glob(os.path.join(d, "**", "*.jsonl"), recursive=True)
if session:
    files = [f for f in files if session in f]
if not files:
    print("no transcripts found in: " + ", ".join(dirs)); sys.exit(0)
seen = set(); by_model = {}; by_file = {}
F = ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens")
for f in files:
    for line in open(f, errors="replace"):
        try: d = json.loads(line)
        except Exception: continue
        if d.get("type") != "assistant": continue
        if since and d.get("timestamp", "") < since: continue
        m = d.get("message") or {}; u = m.get("usage")
        if not u: continue
        key = d.get("requestId") or m.get("id") or d.get("uuid")
        if key in seen: continue
        seen.add(key)
        model = m.get("model", "?")
        who = "subagent" if (d.get("isSidechain") or "/subagents/" in f) else "main"
        for bucket, k in ((by_model, model), (by_file, (who, os.path.basename(f), model))):
            row = bucket.setdefault(k, [0, 0, 0, 0, 0])
            for i, name in enumerate(F): row[i] += int(u.get(name) or 0)
            row[4] += 1
def fmt(n): return f"{n:,}".replace(",", " ")
print("model | calls | input | cache_write | cache_read | output")
tot = [0]*5
for k, r in sorted(by_model.items(), key=lambda x: -sum(x[1][:4])):
    print(f"{k} | {r[4]} | {fmt(r[0])} | {fmt(r[1])} | {fmt(r[2])} | {fmt(r[3])}")
    tot = [a+b for a, b in zip(tot, r)]
print(f"TOTAL | {tot[4]} | {fmt(tot[0])} | {fmt(tot[1])} | {fmt(tot[2])} | {fmt(tot[3])}")
if len(by_file) > 1:
    print("\nthread | transcript | model | calls | fresh input+cache_write | output")
    for (who, fn, model), r in sorted(by_file.items(), key=lambda x: -(x[1][0]+x[1][1]+x[1][3])):
        print(f"{who} | {fn} | {model} | {r[4]} | {fmt(r[0]+r[1])} | {fmt(r[3])}")
if label:
    ts = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    models = ", ".join(f"{k}: in {by_model[k][0]+by_model[k][1]} / cached {by_model[k][2]} / out {by_model[k][3]}" for k in by_model)
    with open(logpath, "a") as fh:
        fh.write(f"{ts} | {label} | since {since or 'start'} | {models}\n")
    print(f"\nlogged to {logpath}")
if limit:
    spent = tot[0] + tot[1] + tot[3]
    if spent > limit:
        print(f"\nBUDGET_EXCEEDED: {fmt(spent)} > {fmt(limit)} tokens (input+cache_write+output)"); sys.exit(3)
    print(f"\nbudget ok: {fmt(spent)} of {fmt(limit)} tokens")
PY
