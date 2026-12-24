"""The second half of the depth gauge (depth.py --roles): what a bystander, a servant and a lord can do in each world
event, read from depth_roles.json, with every code anchor checked against this tree."""
import functools
import json
import os
import re
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATA = os.path.join(ROOT, "tools", "gauges", "depth_roles.json")
ROLES = ["bystander", "servant", "lord"]
EVENTS = ["wars", "sieges", "sacks", "famines", "plagues", "successions", "plots", "feuds", "festivals", "raids"]
NOT_PLAY = re.compile(r"(^|/)(tests?|tools|captures|results)/")
_cache = {}


def read(path):
    if path not in _cache:
        full = os.path.join(ROOT, path)
        _cache[path] = open(full, encoding="utf-8").read() if os.path.isfile(full) else None
    return _cache[path]


def play_files():
    """Every script the game itself can load: no tests, no tools."""
    if "files" not in _cache:
        names = subprocess.run(["git", "ls-files", "game/*.gd", "game/*.tscn", "chronicle/src/*"], cwd=ROOT, check=True,
                               capture_output=True, text=True).stdout.split("\n")
        _cache["files"] = [n for n in names if n and not NOT_PLAY.search(n)]
    return _cache["files"]


def find(anchor, planted=()):
    """(path, line, what) or (path, 0, what) when the text is not there."""
    path, _, what = anchor.partition("::")
    src = read(path)
    if src is None or anchor in planted:
        return path, 0, what
    if what.startswith("func "):
        m = re.search(r"^(static )?" + re.escape(what) + r"\(", src, re.M)
        at = m.start() if m else -1
    else:
        at = -1
        for m in re.finditer(re.escape(what), src):
            line = src[src.rfind("\n", 0, m.start()) + 1:m.start()].lstrip()
            if not line.startswith(("#", "//")):           # a comment is no anchor
                at = m.start()
                break
    return path, (src.count("\n", 0, at) + 1 if at >= 0 else 0), what


@functools.lru_cache(maxsize=None)
def callers(anchor, inside=True):
    """Where play calls the function, or names the file's class: [(file, line)]; [] when only tests do. A call in
    another file counts only when that file also names this one's class; `inside` also counts calls in its own file."""
    path, _, what = anchor.partition("::")
    if path.startswith("data/"):
        return []
    m = re.search(r"^class_name (\w+)", read(path) or "", re.M)
    names = re.compile((r"\b" + m.group(1) + r"\b|" if m else "") + re.escape(os.path.basename(path)))
    call = re.compile(r"(?<!\w)" + re.escape(what[5:]) + r"(\(|\b\"|\.bind)") if what.startswith("func ") else names
    out = []
    for f in play_files():
        src = read(f) or ""
        if (f == path and (not inside or call is names)) or (f != path and not names.search(src)):
            continue
        for n, line in enumerate(src.split("\n"), 1):
            code = line.split("#", 1)[0]
            if call.search(code) and not re.match(r"\s*(static )?func ", code):
                out.append((f, n))
                break
    return out


def check(planted=()):
    """(rows, faults). planted: anchors to treat as gone (the planted fault)."""
    doc = json.load(open(DATA, encoding="utf-8"))
    rows, faults = [], []
    for ev in EVENTS:
        cells = doc["events"].get(ev)
        if cells is None:
            faults.append(f"{ev}: no row")
            continue
        for role in ROLES:
            for e in cells.get(role, []):
                where = f"{ev}, {role}, \"{e['verb']}\""
                links = []
                for key in ("at", "reads"):
                    if key not in e:
                        continue
                    path, line, what = find(e[key], planted)
                    if not line:
                        faults.append(f"{where}: anchor gone: {path} has no `{what}`")
                    links.append(f"{path}:{line}")
                code = e.get("reads", e["at"])
                if "by" in e:                       # the caller is named by hand where names cannot find it
                    path, line, what = find(e["by"], planted)
                    who = [(path, line)] if line else []
                else:
                    who = callers(code)
                if find(code, planted)[1] and not who:
                    faults.append(f"{where}: nobody calls {code} outside tests")
                rows.append({"event": ev, "role": role, "verb": e["verb"], "links": links, "caller": who[0] if who else None})
    idle = []
    for e in doc.get("idle", []):
        path, line, what = find(e["at"], planted)
        who = callers(e["at"], inside=False)
        if not line:
            faults.append(f"built and idle, {e['event']}: anchor gone: {path} has no `{what}`")
        idle.append({**e, "line": line, "path": path, "caller": who[0] if who else None})
    return rows, idle, faults


def table(rows, idle):
    out = ["| Event | A bystander | A servant | A lord |", "| --- | --- | --- | --- |"]
    for ev in EVENTS:
        cells = []
        for role in ROLES:
            mine = [r for r in rows if r["event"] == ev and r["role"] == role]
            cells.append("<br>".join(f"{r['verb']} (`{r['links'][0]}`)" for r in mine) or "nothing")
        out.append(f"| {ev} | " + " | ".join(cells) + " |")
    empty = [f"{ev} ({role})" for ev in EVENTS for role in ROLES if not any(r["event"] == ev and r["role"] == role for r in rows)]
    out += ["", f"Empty cells: {len(empty)} of {len(EVENTS) * len(ROLES)}: " + (", ".join(empty) or "none") + "."]
    out += ["", "Built, but the game never calls it:", ""]
    for e in idle:
        out.append(f"- {e['event']}: {e['verb']}: `{e['path']}:{e['line']}`" + (f" (now called from `{e['caller'][0]}:{e['caller'][1]}`: move it into the table)" if e["caller"] else ""))
    return "\n".join(out)
