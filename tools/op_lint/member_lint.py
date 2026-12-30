"""Dictionaries and arrays of an OBJECT that workers write without a lock (called by op_lint.py, which knows what workers reach).

Why: static_lint.py looks at static variables only. VoxelPalette.made_of noted in the palette's own `_roles` what it had
looked up; one palette is shared by every worker of the craft, and two that note at once write into the same table while it
grows: memory is damaged and the game dies later, somewhere else (found 2026-12-30, with VoxelVolume.mark_cover).

The rule: a member that is a Dictionary, an Array or a Packed*Array is not changed by a function that workers reach, unless it
holds a lock (`some_mutex.lock()` before it in the same function; a function named `..._locked` is called with it held).
Not asked of `_init` (nobody else has the object yet), nor of a class all of whose objects are made in functions that workers
reach: those belong to the task that made them (what an object makes for itself goes with it). An object made on the main thread may be anybody's, a node always is.
What to do instead: fill it before the tasks start and only read in them (settle_roles), give each task its own object, or lock.

An object that one task has to itself is no fault, but this cannot see that. Say it at the end of the declaration's line:
`# op_lint: own ok, <why nobody else has it at that time>`. members.json holds those there were when the rule came:
"judged", each read and with its reason, and "unread", which nobody has looked at one by one: they pass, a new one does not.

What it does not see: a member written through another object (`pal.groups[x] = ...`), a list handed on and changed by who
got it, an object made by one worker and shared by others, numbers and strings (`n += 1` loses counts, it breaks no memory).
"""
import json
import os
import re
from collections import defaultdict

from gdparse import Cls
from static_lint import functions, lambdas, writes

HERE = os.path.dirname(os.path.abspath(__file__))
KNOWN = os.path.join(HERE, "members.json")
OK = re.compile(r"#\s*op_lint: own ok, \S")
MEMBER = re.compile(r"(?:@\w+(?:\([^)]*\))?\s+)*var (\w+)\s*(?::=\s*(?:\{|\[|Packed\w+Array\()|:\s*(?:Dictionary|Array|Packed\w+Array)\b)")


def source(c, whole):
    """[(line number, text)] of class `c` in its file's lines, an inner class moved to the margin."""
    names, x = [], c
    while x.outer is not None:
        names.append(x.name)
        x = x.outer
    out = list(enumerate(whole, 1))
    for n in reversed(names):
        at = next((k for k, (_, t) in enumerate(out) if re.match(r"class %s\b" % n, t)), None)
        if at is None:
            return []
        body = []
        for i, t in out[at + 1:]:
            if t.strip() and not t.startswith("\t") and not t.lstrip().startswith("#"):
                break
            body.append((i, t[1:] if t.startswith("\t") else t))
        out = body
    return out


def plain(t):
    """The line without what stands in braces: `{webs = rows}` names a key."""
    was = None
    while was != t:
        was, t = t, re.sub(r"\{[^{}]*\}", "()", t)
    return re.sub(r"\{[^{}]*$", "(", t)


def judge(src, reached):
    """[(line, function, member)] for one class; `src` as source() gives it, `reached` as in static_lint.judge."""
    members = [m[1] for _, t in src for m in [MEMBER.match(t)] if m and not OK.search(t)]
    out = []
    if not members:
        return out
    lines = [i for i, _ in src]
    for name, whole in functions([t for _, t in src]).items():
        body = whole if name in reached else lambdas(whole) if name + ":lambda" in reached else []
        if name == "_init" or name.endswith("_locked"):
            continue
        locked = False
        for k, t in body[1:]:
            on, off = t.rfind(".lock()"), t.rfind(".unlock()")
            if not locked and on < 0:
                out += [(lines[k - 1], name, m) for m in members if writes(m, plain(t))]
            if on >= 0 or off >= 0:
                # an unlock before an early `return` ends the lock for that branch only
                locked = on > off or (locked and _leaves(body, k))
    return out


def _leaves(body, k):
    """Whether the block in which line `k` stands goes out of the function (or round its loop) after it."""
    at = next(n for n, (i, _) in enumerate(body) if i == k)
    deep = len(body[at][1]) - len(body[at][1].lstrip("\t"))
    for _, t in body[at + 1:]:
        if not t.strip():
            continue
        if len(t) - len(t.lstrip("\t")) < deep:
            return False
        if re.match(r"\t*(return|continue|break)\b", t):
            return deep > 1
    return False


def is_node(w, c):
    while isinstance(c, Cls):
        c = w.super_of(c)
    while c in w.e:
        if c == "Node":
            return True
        c = w.e[c].get("inherits")
    return False


def with_the_object(w):
    """[(class, class whose objects make one of it in a member's declaration)]"""
    out = []

    def look(e, c):
        if not isinstance(e, (tuple, list)):
            return
        if len(e) > 2 and e[0] == "call" and isinstance(e[1], tuple) and e[1][0] == "attr" and e[1][2] == "new":
            m = w.meta(e[1][1], c)
            if isinstance(m, Cls):
                out.append((m, c))
        for x in e:
            look(x, c)

    todo = list(w.by_path.values())
    while todo:
        c = todo.pop()
        todo += c.inner.values()
        for v in c.vars.values():
            look(v[4], c)
    return out


def shared(w, reached, births):
    """Classes that have objects made where no worker comes. `births`: [(class, the function that makes one)]. What an object makes
    for itself, in its _init or beside a member's name, is made where the object is. A class nobody is seen to make an object of (a
    script loaded by its path) counts too."""
    out, later = set(), with_the_object(w)

    def add(c):
        while isinstance(c, Cls) and c not in out:
            out.add(c)
            c = w.super_of(c)

    made = set()
    for c in [c for c, _ in births] + [c for c, _ in later]:
        while isinstance(c, Cls) and c not in made:
            made.add(c)
            c = w.super_of(c)
    for f in reached:
        if f.cls not in made:
            add(f.cls)
    for c, f in births:
        if f.name == "_init":
            later.append((c, f.cls))
        elif f not in reached:
            add(c)
    more = True
    while more:
        more = False
        for c, by in later:
            if c not in out and (by in out or by not in made or is_node(w, by)):
                add(c)
                more = True
    return out


def found(root, w, reached, births):
    """{"path::function member": "path:line"} of all there are."""
    names = defaultdict(set)
    for f in reached:
        names[f.cls].add(re.split(r"[:@.]", f.name)[0] + (":lambda" if "lambda" in f.name else ""))
    many, texts, out = shared(w, reached, births), {}, {}
    for c in sorted(names, key=lambda c: c.label()):
        if c not in many and not is_node(w, c):
            continue
        if c.path not in texts:
            with open(os.path.join(root, c.path), encoding="utf-8-sig") as fh:
                texts[c.path] = fh.read().split("\n")
        for i, n, m in judge(source(c, texts[c.path]), names[c]):
            out.setdefault("%s::%s %s" % (c.label(), n, m), "%s:%d" % (c.path, i))
    return out


def check(root, w, reached, births, known=KNOWN):
    """["path:line  function member"] of those nobody has answered for, and how many are there that nobody has read."""
    old = {"judged": {}, "unread": []}
    if os.path.exists(known):
        with open(known, encoding="utf-8") as fh:
            old = json.load(fh)
    passes = set(old["judged"]) | set(old["unread"])
    now = found(root, w, reached, births)
    return ["%s  %s" % (at, k.split("::", 1)[1]) for k, at in sorted(now.items()) if k not in passes], sum(1 for k in old["unread"] if k in now)
