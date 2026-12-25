#!/usr/bin/env python3
"""Keeps the CI test lists trustworthy: a listed test that runs nothing must not count as a pass.

Checks (each a finding, exit 1 if any):
  G1  every Godot suite script in tools/ci/run_godot_headless_ci.ps1 exists under game/, is non-empty and can end
      the run (calls quit( or extends a runner that does) - an empty or missing script "passes" or hangs.
  G2  every suite name in the .ps1 is unique (a duplicate name hides one log behind the other).
  G3  every chronicle/tests/<name>_test.cpp has a non-empty chronicle/tests/<name>.sh with a command in it
      (chronicle/tests/world_sites.sh was emptied by 44465a7c and ran nothing for three days).
  G4  every python check path in the .ps1 exists.
  G5  every Godot test script (game/**/test_*.gd that is a SceneTree) stands in a list of the .ps1, or in
      tools/ci/test_list_guard/unlisted.json with the reason. A test in no list is run by nobody: on 23 December 2026
      305 of 823 stood in none, and nobody could see which of them had gone red.
  G6  every entry of unlisted.json names a script that is there, is in no list, and gives a reason.

Usage: test_list_guard.py [--root DIR]
"""
import argparse, json, os, re, sys

ROW = re.compile(r'@\{\s*Name\s*=\s*"([^"]+)"\s*;\s*(Script|Args)\s*=\s*(.*?)\s*\}\s*,?\s*$')


def ps1_rows(text):
    rows = []
    for line in text.replace("\r\n", "\n").split("\n"):
        m = ROW.search(line.strip())
        if m:
            rows.append((m.group(1), m.group(2), m.group(3)))
    return rows


def can_quit(path, game, seen=None):
    seen = seen or set()
    if path in seen:
        return False
    seen.add(path)
    try:
        src = open(path, encoding="utf-8-sig").read()
    except OSError:
        return False
    if re.search(r"\bquit\s*\(", src):
        return True
    m = re.search(r'^extends\s+"(res://[^"]+)"', src, re.M)
    if m:
        return can_quit(os.path.join(game, m.group(1)[len("res://"):]), game, seen)
    m = re.search(r"^extends\s+(\w+)", src, re.M)
    if m and m.group(1) not in ("SceneTree", "MainLoop", "Node", "RefCounted", "Object"):
        cls = m.group(1)
        for dirpath, _, files in os.walk(game):
            if "/." in dirpath:
                continue
            for f in files:
                if f.endswith(".gd"):
                    p = os.path.join(dirpath, f)
                    try:
                        head = open(p, encoding="utf-8-sig").read(4000)
                    except OSError:
                        continue
                    if re.search(r"^class_name\s+%s\b" % re.escape(cls), head, re.M):
                        return can_quit(p, game, seen)
    return False


def unlisted(root, game, rows):
    out = []
    listed = set()
    for _, kind, payload in rows:
        if kind == "Script":
            listed.update(m[len("res://"):] for m in re.findall(r'"(res://[^"]+)"', payload))
    p = os.path.join(root, "tools/ci/test_list_guard/unlisted.json")
    why = json.load(open(p, encoding="utf-8"))["scripts"] if os.path.isfile(p) else {}
    there = set()
    for dirpath, dirs, files in os.walk(game):
        dirs[:] = [d for d in dirs if not d.startswith(".")]
        for f in files:
            if not (f.startswith("test_") and f.endswith(".gd")):
                continue
            full = os.path.join(dirpath, f)
            rel = os.path.relpath(full, game).replace(os.sep, "/")
            if re.search(r"^extends\s+(SceneTree\b|\"res://)", open(full, encoding="utf-8-sig").read(), re.M):
                there.add(rel)
    for rel in sorted(there - listed - set(why)):
        out.append("G5 %s stands in no list, so nobody runs it: list it, or give the reason in unlisted.json" % rel)
    for rel, r in sorted(why.items()):
        if rel in listed:
            out.append("G6 unlisted.json: %s is listed now; take it out" % rel)
        elif rel not in there:
            out.append("G6 unlisted.json: %s is no test script" % rel)
        elif len(str(r).strip()) < 10:
            out.append("G6 unlisted.json: %s without a reason" % rel)
    return out


def check(root):
    out = []
    ps1 = os.path.join(root, "tools/ci/run_godot_headless_ci.ps1")
    game = os.path.join(root, "game")
    rows = ps1_rows(open(ps1, encoding="utf-8-sig").read())
    if not rows:
        out.append("G1 no suite rows parsed from run_godot_headless_ci.ps1")
    names = {}
    for name, kind, payload in rows:
        names[name] = names.get(name, 0) + 1
        if kind == "Script":
            m = re.search(r'"(res://[^"]+)"', payload)
            if not m:
                out.append("G1 %s: no res:// script" % name)
                continue
            p = os.path.join(game, m.group(1)[len("res://"):])
            if not os.path.isfile(p):
                out.append("G1 %s: %s missing" % (name, m.group(1)))
            elif os.path.getsize(p) == 0:
                out.append("G1 %s: %s is empty" % (name, m.group(1)))
            elif not can_quit(p, game):
                out.append("G1 %s: %s never calls quit() (it would hang or pass vacuously)" % (name, m.group(1)))
        else:
            for a in re.findall(r'"([^"]+)"', payload):
                if a.endswith(".py") and not os.path.isfile(os.path.join(root, a)):
                    out.append("G4 %s: %s missing" % (name, a))
    for n, c in names.items():
        if c > 1:
            out.append("G2 suite name %s listed %d times" % (n, c))
    out += unlisted(root, game, rows)
    tdir = os.path.join(root, "chronicle/tests")
    for f in sorted(os.listdir(tdir)) if os.path.isdir(tdir) else []:
        if f.endswith("_test.cpp"):
            n = f[: -len("_test.cpp")]
            sh = os.path.join(tdir, n + ".sh")
            body = open(sh, encoding="utf-8").read() if os.path.isfile(sh) else ""
            cmds = [l for l in body.splitlines() if l.strip() and not l.strip().startswith("#")]
            if not cmds:
                out.append("G3 chronicle/tests/%s.sh missing, empty or without commands (for %s)" % (n, f))
    return out, len(rows)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=os.path.normpath(os.path.join(os.path.dirname(__file__), "../../..")))
    a = ap.parse_args()
    findings, n = check(a.root)
    for f in findings:
        print(f)
    print("test_list_guard: %d rows, %d findings" % (n, len(findings)))
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
