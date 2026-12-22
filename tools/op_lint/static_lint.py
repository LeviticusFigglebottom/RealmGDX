"""Static variables that workers fill without a lock (called by op_lint.py, which knows what workers reach).

Why: a script's `static var _cache` is one variable for all threads. Two workers that fill it at once free the same String or
Dictionary twice, or one reads it half written. DataRoot.dir() kept its path that way: every plant worker was its first
caller at the same moment, and 3 of 6 loads of the home valley's ground died there (2026-12-22).

The rule: when a function that workers reach writes a static of its script, every function they reach takes a lock
(`some_mutex.lock()`) before its first word about that static. Two ways out, both to be read by the next one who comes by:
  * a function named `..._locked` is called with the lock held (every caller must hold it);
  * `# op_lint: static ok, <why>` at the end of the declaration's line: filled on the main thread before any worker starts, a
    number that is always the same, or a worker that only seems to reach it (a call followed by its name alone).

Do not ask the renderer or the resource loader for anything new while the lock is held: a worker there may wait for the main
thread, and the main thread for the lock. RigBake.material() shows the way: make it, then lock and see who was first.
"""
import os
import re
from collections import defaultdict

CHANGE = (r"(?:append|append_array|push_back|push_front|clear|erase|merge|pop_back|pop_front|remove_at|resize|insert|assign|"
          r"get_or_add|sort|sort_custom|fill|set)")
OK = re.compile(r"#\s*op_lint: static ok, \S")


def code(line):
    """The line without its strings and its comment."""
    line = re.sub(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', '""', line)
    return line.split("#")[0]


def functions(src):
    """name -> [(line number, text)] of the script's own functions (inner classes have their own statics, not looked at)."""
    out, cur = {}, None
    for i, line in enumerate(src, 1):
        m = re.match(r"(?:static )?func (\w+)", line)
        if m:
            cur = out.setdefault(m[1], [])
        elif re.match(r"[^\s#)\]}]", line):
            cur = None
        if cur is not None:
            cur.append((i, code(line)))
    return out


def writes(name, text):
    n = r"(?<![\w.])%s" % name
    return bool(re.match(r"\s*(?!var |const |for ).*?%s\s*(?:\[.*?\]\s*)*(?:[-+*/|&%%]|\*\*|<<|>>)?=(?!=)" % n, text)
                or re.search(r"%s(?:\[.*?\])*\.%s\(" % (n, CHANGE), text))


def judge(src, reached):
    """[(line, function, static, what)] for one script; `reached`: the names of its functions that workers reach."""
    statics = []
    for line in src:
        m = re.match(r"static var (\w+)", line)
        if m and "Mutex" not in line and not OK.search(line):
            statics.append(m[1])
    if not statics:
        return []
    funcs, out = functions(src), []
    held = {n for n in funcs if n.endswith("_locked")}
    filled = {s for s in statics for n, body in funcs.items() if n in reached for _, t in body[1:] if writes(s, t)}
    for n, body in funcs.items():
        if n not in reached:
            continue
        locked, told = n in held, set()
        for i, t in body[1:]:
            if locked:
                break
            for h in held:
                if re.search(r"(?<![\w.])%s\(" % h, t):
                    out.append((i, n, h + "()", "is called without the lock"))
            for s in sorted(filled - told):
                if re.search(r"(?<![\w.])%s\b" % s, t):
                    told.add(s)
                    out.append((i, n, s, "is written" if writes(s, t) else "is read"))
            locked = ".lock()" in t
    return out


def unlocked(root, reached):
    """`reached`: op_lint's functions. ["path:line  function  static ..."]"""
    names = defaultdict(set)
    for f in reached:
        names[f.cls.path].add(re.split(r"[:@.]", f.name)[0])
    out = []
    for path in sorted(names):
        with open(os.path.join(root, path), encoding="utf-8") as fh:
            for i, n, s, what in judge(fh.read().split("\n"), names[path]):
                out.append("%s:%d  %s: %s %s" % (path, i, n, s, what))
    return out
