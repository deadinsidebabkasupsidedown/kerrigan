#!/usr/bin/env bash
set -euo pipefail

# Run journal — no model call. The durable record of one orchestrate/delegate
# run: which tasks are in it, their status, tier, attempts, worktree, branch
# and done-gate verdict. A run survives the session that started it, so an
# unattended loop (or a human) can resume it. See reference/autonomy.md.
#
# Usage:
#   kerrigan-run.sh start ["<label>"]          open a run (fails if one is open); prints run id + since
#   kerrigan-run.sh add <task> "<title>" [role] [tier]
#   kerrigan-run.sh set <task> <status> [key=value ...]
#        status: queued | dispatched | done | failed | blocked | skipped
#        keys:   tier, branch, worktree, verdict, role, note
#        `dispatched` counts an attempt.
#   kerrigan-run.sh status [run id]            the whole table
#   kerrigan-run.sh resume                     open run's unfinished tasks; exit 1 if no open run
#   kerrigan-run.sh counts [run id]            one line: done=N failed=N blocked=N ...
#   kerrigan-run.sh end "<reason>"             close the open run, print counts
#   kerrigan-run.sh grant <none|commit|push|pr|merge> [specs]
#        the user's one-time permission for this run, said in the conversation
#        ("можешь пушить и мержить", "merge it when green"); `specs` = the user
#        also approved specs without a stop. Lives in the run, not the config.
#   kerrigan-run.sh perms                      effective permissions: the higher of
#        git_permissions (config) and the open run's grant; prints "git: <level>"
#        and "specs: ask|approved"
# Files: <state>/runs/<id>.json, <state>/runs/OPEN (id of the open run).

. "$(dirname "$0")/_root.sh"
dir="$KERRIGAN_STATE/runs"
mkdir -p "$dir"
lock="$dir/.lock"
for _ in $(seq 1 100); do mkdir "$lock" 2>/dev/null && break; sleep 0.1; done
[[ -d "$lock" ]] || { echo "kerrigan-run: could not take $lock" >&2; exit 1; }
trap 'rmdir "$lock" 2>/dev/null || true' EXIT

cfg_git="$("$KERRIGAN_HOME/scripts/kerrigan-config-check.sh" git_permissions | cut -d' ' -f1)"
python3 -I - "$dir" "$cfg_git" "$@" <<'PY'
import json, os, sys, datetime
d, cfg_git, cmd, *args = sys.argv[1:] + ([] if len(sys.argv) > 3 else ["status"])
LEVELS = ["none", "commit", "push", "pr", "merge"]
now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
openf = os.path.join(d, "OPEN")
TERMINAL = {"done", "blocked", "skipped"}
STATUSES = {"queued", "dispatched", "done", "failed", "blocked", "skipped"}

def open_id():
    return open(openf).read().strip() if os.path.exists(openf) else ""
def path(rid): return os.path.join(d, rid + ".json")
def load(rid):
    with open(path(rid)) as f: return json.load(f)
def save(run):
    tmp = path(run["id"]) + ".tmp"
    with open(tmp, "w") as f: json.dump(run, f, indent=1, ensure_ascii=False)
    os.replace(tmp, path(run["id"]))
def need_open():
    rid = open_id()
    if not rid: print("no open run — kerrigan-run.sh start first"); sys.exit(1)
    return load(rid)
def counts(run):
    c = {s: 0 for s in ["done", "failed", "blocked", "queued", "dispatched", "skipped"]}
    for t in run["tasks"].values(): c[t["status"]] = c.get(t["status"], 0) + 1
    return " ".join(f"{k}={v}" for k, v in c.items())
def row(tid, t):
    return " | ".join([tid, t["status"], t.get("tier", ""), str(t.get("attempts", 0)), t.get("verdict", ""),
                       t.get("branch", ""), t.get("worktree", ""), t.get("title", ""), t.get("note", "")])
HEAD = "task | status | tier | attempts | verdict | branch | worktree | title | note"

if cmd == "start":
    if open_id():
        print(f"run {open_id()} is still open — resume it or end it first"); sys.exit(1)
    rid = now.replace(":", "").replace("-", "")
    run = {"id": rid, "since": now, "label": args[0] if args else "", "ended": "", "end_reason": "", "tasks": {}}
    save(run); open(openf, "w").write(rid)
    print(f"run: {rid}\nsince: {now}")
elif cmd == "add":
    run = need_open()
    tid, title = args[0], (args[1] if len(args) > 1 else "")
    if tid not in run["tasks"]:
        run["tasks"][tid] = {"status": "queued", "title": title, "role": args[2] if len(args) > 2 else "",
                             "tier": args[3] if len(args) > 3 else "", "attempts": 0, "updated": now}
        save(run)
    print(row(tid, run["tasks"][tid]))
elif cmd == "set":
    run = need_open()
    tid, status = args[0], args[1]
    if status not in STATUSES: print(f"unknown status {status}: {sorted(STATUSES)}"); sys.exit(1)
    t = run["tasks"].setdefault(tid, {"status": "queued", "title": "", "attempts": 0})
    t["status"] = status; t["updated"] = now
    if status == "dispatched": t["attempts"] = t.get("attempts", 0) + 1
    for kv in args[2:]:
        k, _, v = kv.partition("=")
        if k not in {"tier", "branch", "worktree", "verdict", "role", "note", "title"}:
            print(f"unknown key {k}"); sys.exit(1)
        t[k] = v
    save(run); print(row(tid, t))
elif cmd in ("status", "counts"):
    runs = sorted(f[:-5] for f in os.listdir(d) if f.endswith(".json"))
    rid = args[0] if args else (open_id() or (runs[-1] if runs else ""))
    if not rid: print("no runs yet"); sys.exit(1)
    run = load(rid)
    if cmd == "counts": print(counts(run)); sys.exit(0)
    print(f"run: {rid} since {run['since']} {'open' if not run['ended'] else 'ended ' + run['ended'] + ' (' + run['end_reason'] + ')'} — {run['label']}")
    print(HEAD)
    for tid, t in run["tasks"].items(): print(row(tid, t))
    print(counts(run))
elif cmd == "resume":
    rid = open_id()
    if not rid: print("no open run"); sys.exit(1)
    run = load(rid)
    print(f"run: {rid}\nsince: {run['since']}\nlabel: {run['label']}")
    todo = [(k, t) for k, t in run["tasks"].items()
            if t["status"] in ("queued", "dispatched") or (t["status"] == "failed" and t.get("attempts", 0) < 2)]
    print(HEAD)
    for tid, t in todo: print(row(tid, t))
    print(counts(run))
elif cmd == "end":
    run = need_open()
    run["ended"] = now; run["end_reason"] = args[0] if args else ""
    save(run); os.remove(openf)
    print(f"run {run['id']} ended: {run['end_reason']}\n{counts(run)}")
elif cmd == "grant":
    run = need_open()
    if not args or args[0] not in LEVELS: print(f"grant needs one of {LEVELS}"); sys.exit(1)
    run["grant"] = args[0]; run["approve_specs"] = "specs" in args[1:]
    save(run); print(f"run {run['id']}: granted git {args[0]}" + (", specs approved" if run["approve_specs"] else ""))
elif cmd == "perms":
    rid = open_id(); run = load(rid) if rid else {}
    lvl = max(cfg_git if cfg_git in LEVELS else "none", run.get("grant", "none"), key=LEVELS.index)
    print(f"git: {lvl}\nspecs: {'approved' if run.get('approve_specs') else 'ask'}")
else:
    print(f"unknown command {cmd}"); sys.exit(1)
PY
