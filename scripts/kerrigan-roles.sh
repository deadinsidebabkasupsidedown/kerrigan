#!/usr/bin/env bash
set -euo pipefail

# Role catalog — no model call. Lets the roster grow to hundreds or thousands
# of roles without loading them into every context: roles live as plain files
# in a catalog folder (NOT .claude/agents/, whose descriptions Claude Code
# injects into every session), get indexed mechanically, and a task is matched
# to a short list of candidates by BM25 over name + tags + description.
# Only that short list ever reaches a model. See reference/role-catalog.md.
#
# Usage:
#   kerrigan-roles.sh index                 rebuild ROLES_INDEX.tsv (auto-run by match when stale)
#   kerrigan-roles.sh match "<task>" [N]    top N candidates (default 12)
#   kerrigan-roles.sh show <name>           print one role's file path
#   kerrigan-roles.sh install <name>        copy a catalog role into .claude/agents/ so it runs
#                                           as a real agent type (its tools: enforced) from the
#                                           next session on
#   kerrigan-roles.sh count                 roles per source folder
#
# Sources, all scanned: roles_path from KERRIGAN_CONFIG.yaml (any number of
# folders, colon-separated), ${KERRIGAN_STATE}/roles/, .claude/agents/ and, in a
# workspace, */.claude/agents/. A role file is an agent file: frontmatter with
# name, description, optional tags, model, tools; body = system prompt.

here="$(cd "$(dirname "$0")" && pwd)"
. "$here/_root.sh"
cmd="${1:-match}"; shift || true
index="$KERRIGAN_STATE/ROLES_INDEX.tsv"
extra="$("$here/kerrigan-config-check.sh" roles_path)"
[[ "$extra" == unset* ]] && extra=""

command -v python3 >/dev/null || { echo "kerrigan-roles: python3 is required" >&2; exit 1; }

python3 -I - "$cmd" "$index" "$KERRIGAN_STATE/roles" "$extra" "$@" <<'PY'
import sys, os, glob, re, math
cmd, index, home_roles, extra, *args = sys.argv[1:]
srcs = [p for p in extra.split(":") if p] + [home_roles, ".claude/agents"] + glob.glob("*/.claude/agents")
files = []
for s in srcs:
    files += glob.glob(os.path.join(s, "**", "*.md"), recursive=True)

def parse(path):
    txt = open(path, errors="replace").read()
    m = re.match(r"---\n(.*?)\n---", txt, re.S)
    meta = {}
    if m:
        for line in m.group(1).splitlines():
            if ":" in line and not line.startswith(" "):
                k, v = line.split(":", 1); meta[k.strip()] = v.strip().strip('"')
    name = meta.get("name") or os.path.splitext(os.path.basename(path))[0]
    tags = meta.get("tags", "").strip("[]").replace(",", " ")
    desc = " ".join(meta.get("description", "").split())
    return [name, meta.get("model", "sonnet"), meta.get("tools", ""), tags, desc, path]

def build():
    rows = [parse(f) for f in sorted(files)]
    with open(index, "w") as fh:
        for r in rows: fh.write("\t".join(x.replace("\t", " ") for x in r) + "\n")
    return rows

def load():
    stale = not os.path.exists(index) or any(os.path.getmtime(f) > os.path.getmtime(index) for f in files)
    if stale or (os.path.exists(index) and sum(1 for _ in open(index)) != len(files)):
        return build()
    return [l.rstrip("\n").split("\t") for l in open(index) if l.strip()]

STOP = set("the a an and or of to for in on with by is are be this that it as at from into not no do does use when task should".split())
def stem(t): return t[:-1] if len(t) > 4 and t.endswith("s") and not t.endswith("ss") else t
def toks(s): return [stem(t) for t in re.findall(r"[a-zа-яё0-9]+", s.lower()) if len(t) > 2 and t not in STOP]

if cmd == "index":
    print(f"indexed {len(build())} roles -> {index}")
elif cmd == "count":
    from collections import Counter
    c = Counter(os.path.dirname(f) for f in files)
    for k, v in c.most_common(): print(f"{v}\t{k}")
    print(f"{len(files)}\ttotal")
elif cmd == "show":
    for r in load():
        if r[0] == args[0]: print(r[5]); break
    else: sys.exit(f"no role named {args[0]}")
elif cmd == "install":
    import shutil
    for r in load():
        if r[0] == args[0]:
            dst = os.path.join(".claude", "agents", r[0] + ".md")
            if os.path.abspath(r[5]) == os.path.abspath(dst) or os.path.exists(dst):
                print(f"{dst} already exists"); break
            os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copyfile(r[5], dst)
            print(f"installed {dst}: subagent_type {r[0]} from the next session, with its own model and tools")
            break
    else: sys.exit(f"no role named {args[0]}")
elif cmd == "match":
    q = toks(args[0] if args else ""); n = int(args[1]) if len(args) > 1 else 12
    rows = load()
    if not rows: print("(no roles in catalog)"); sys.exit(0)
    docs = [toks(f"{r[0].replace('-', ' ')} {r[3]} {r[3]} {r[4]}") for r in rows]  # tags weighted x2
    N = len(docs); avg = sum(map(len, docs)) / N or 1
    df = {}
    for d in docs:
        for t in set(d): df[t] = df.get(t, 0) + 1
    scored = []
    for r, d in zip(rows, docs):
        s = 0.0
        for t in set(q):
            tf = d.count(t)
            if not tf: continue
            idf = math.log(1 + (N - df[t] + .5) / (df[t] + .5))
            s += idf * tf * 2.2 / (tf + 1.2 * (.25 + .75 * len(d) / avg))
        if s > 0: scored.append((s, r))
    scored.sort(key=lambda x: -x[0])
    print("score | name | model | description")
    for s, r in scored[:n]:
        print(f"{s:.2f} | {r[0]} | {r[1]} | {r[4][:140]}")
    if not scored: print("(no match — closest broad role or /kerrigan:spawn)")
else:
    sys.exit("usage: kerrigan-roles.sh <index|match|show|count> ...")
PY
