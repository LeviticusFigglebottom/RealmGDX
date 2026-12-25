#!/usr/bin/env python3
"""Handlers that do not fit what calls them.

Why: the map's travel button did nothing, in the published build too (2026-12-22). `travel_requested` gives three values, the
valley's handler took one. Godot finds that out when somebody presses the button ("Invalid call to function ..., expected 1
argument"), and every test called the handler directly.

What it does: reads every script under game/ (tools/op_lint's parser and types), and follows every callable from where it is
made (a method's name, Callable(obj, &"name"), a lambda; with bind, bindv, unbind and defaults counted) through variables,
members, parameters, return values and dictionary keys to where it is connected or called. Then it asks, of each pair: is
there such a function, does it take that many values, of those types? The same for `obj.call(&"name", ...)`, call_deferred
and callv with a literal name, for Object.connect(&"signal", ...), for engine calls that call back (sort_custom, tween_callback,
WorkerThreadPool.add_task...) and for the [connection] rows of scenes.

  signal(a, b).connect(h)    h gets what the emits give; where nobody emits, what the signal declares
  "key": h ... d["key"].call(x)    by the key: a fault only when no call under that key fits h; else on the list

What it cannot tell goes on a list, never into silence: a receiver of no known type whose name fits some functions and not
others, a callable put into an array or given to a function it cannot name, a call on a callable whose maker it cannot find.

  python tools/signal_fit/signal_fit.py               the faults (exit 1 when there is one)
  python tools/signal_fit/signal_fit.py --list [part] what it cannot tell, by reason (file:line of those that hold `part`)

A line that is right for a reason this cannot see says so: `# signal_fit: ok <why>` on it or the line above.
"""
import argparse
import gc
import hashlib
import json
import multiprocessing
import os
import pickle
import re
import sys
from collections import Counter, defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "op_lint"))
import gdparse  # noqa: E402
import op_lint  # noqa: E402
from gdparse import Cls, Func  # noqa: E402

V = "Variant"
# Engine calls that call back: the callable's place among the arguments, and the types it is given.
CALLS_BACK = {
    ("Array", "sort_custom"): (0, [V, V]), ("Array", "bsearch_custom"): (1, [V, V]), ("Array", "filter"): (0, [V]), ("Array", "map"): (0, [V]),
    ("Array", "any"): (0, [V]), ("Array", "all"): (0, [V]), ("Array", "reduce"): (0, [V, V]), ("Array", "find_custom"): (0, [V]),
    ("Array", "rfind_custom"): (0, [V]), ("Tween", "tween_callback"): (0, []), ("Tween", "tween_method"): (0, [V]),
    ("WorkerThreadPool", "add_task"): (0, []), ("WorkerThreadPool", "add_group_task"): (0, ["int"]), ("Thread", "start"): (0, []),
    ("RenderingServer", "call_on_render_thread"): (0, []), ("PropertyTweener", "set_custom_interpolator"): (0, ["float"]),
}
BACK_NAMES = {n: v for (_c, n), v in CALLS_BACK.items()}
# Engine calls that only ask about a callable or put it away.
ONLY_ASKS = {"is_connected", "disconnect", "has_connections", "is_same", "hash", "print", "str", "is_valid", "is_null", "erase", "has", "find", "typeof",
             "is_instance_valid", "assert"}
# Variant::can_convert_strict, what the engine lets into a typed parameter besides the type itself.
STRICT = {"bool": {"int", "float"}, "int": {"bool", "float"}, "float": {"bool", "int"}, "String": {"NodePath", "StringName"},
          "StringName": {"String"}, "NodePath": {"String"}, "Vector2": {"Vector2i"}, "Vector2i": {"Vector2"}, "Vector3": {"Vector3i"},
          "Vector3i": {"Vector3"}, "Vector4": {"Vector4i"}, "Vector4i": {"Vector4"}, "Rect2": {"Rect2i"}, "Rect2i": {"Rect2"},
          "Transform2D": {"Transform3D"}, "Transform3D": {"Transform2D", "Quaternion", "Basis", "Projection"}, "Quaternion": {"Basis"},
          "Basis": {"Quaternion"}, "Projection": {"Transform3D"}, "Color": {"String", "int"}, "Array": set(op_lint.PACKED)}
STRICT.update({p: {"Array"} for p in op_lint.PACKED})


# Faults somebody else repairs: (script, what the line says) -> who. A row whose fault is gone fails too: take it out.
KNOWN: dict = {}

SELF = ("id", "self", 0)      # one, for good: types are remembered by the expression itself


class Shape:
    """A callable: a function, with what bind and unbind did to it."""
    __slots__ = ("name", "low", "high", "types", "where", "bad")

    def __init__(self, name, low, high, types, where, bad=None):
        self.name, self.low, self.high, self.types, self.where, self.bad = name, low, high, types, where, bad


def base(t):
    if isinstance(t, tuple):
        return {"gen": t[1], "const": "Dictionary", "meta-enum": "Dictionary"}.get(t[0], t)
    return t


def show(t):
    if isinstance(t, tuple):
        if t[0] == "gen":
            return "%s[%s]" % (t[1], ", ".join(show(x) for x in t[2]))
        if t[0] in ("obj", "meta"):
            c = t[1]
            return (c.global_name or c.name or os.path.basename(c.path)) if isinstance(c, Cls) else str(c)
    return str(base(t))


class Fit:
    """What all the functions say together."""

    def __init__(self, w):
        self.w = w
        self.flows = defaultdict(list)        # slot -> [(source, bends)]
        self.uses = []                        # (source, bends, [types] or None, what, where)
        self.connects = []                    # ([signals], source, bends, where)
        self.emits = defaultdict(list)        # signal -> [([types] or None, where)]
        self.faults, self.unsure = [], []

    # ---- does a value fit
    def related(self, a, b):
        def up(c):
            while c is not None:
                if isinstance(c, Cls) and (c.extends or "").startswith("path:") and c.extends[5:] not in self.w.by_path:
                    yield b                                 # its parent could not be read: it may be anything
                yield c
                c = self.w.super_of(c) if isinstance(c, Cls) else self.w.e.get(c, {}).get("inherits")
        return b in up(a) or a in up(b)

    def type_fault(self, a, p):
        """Why a value of type `a` cannot go into a parameter of type `p`; None when it can or nobody knows; "?" for a doubt."""
        if p in (V, "void", None) or a in (V, "void", None) or isinstance(p, tuple) and p[0] in ("meta", "meta-enum"):
            return None
        pb, ab = base(p), base(a)
        if a == "null":
            return None if isinstance(pb, tuple) else "null into %s" % show(p)
        if isinstance(ab, tuple) and ab[0] == "meta":
            ab = ("obj", "Script")
        if isinstance(pb, tuple) or isinstance(ab, tuple):
            if isinstance(pb, tuple) and isinstance(ab, tuple):
                return None if ab[1] == "Script" or self.related(ab[1], pb[1]) else "%s into %s" % (show(a), show(p))
            return None if pb == "RID" else "%s into %s" % (show(a), show(p))
        if ab != pb:
            return None if ab in STRICT.get(pb, ()) else "%s into %s" % (show(a), show(p))
        if isinstance(p, tuple) and p[0] == "gen" and a != p:
            return "?" if not (isinstance(a, tuple) and a[0] == "gen") else "%s into %s" % (show(a), show(p))
        return None

    def fits(self, s, bends, given):
        """(fault, doubt) of calling shape `s`, bent by `bends` (inside first), with values of the types `given`."""
        if s.bad:
            return s.bad, None
        if given is None or s.high is None:
            return None, "how many values it is given cannot be told"
        args = list(given)
        for b in reversed(bends):
            if b[0] == "unbind":
                if len(args) < b[1]:
                    return "unbind(%d) of %d values" % (b[1], len(args)), None
                args = args[:len(args) - b[1]]
            elif b[1] is None:
                return None, "bindv of a list that is not written out"
            else:
                args += b[1]
        n = len(args)
        if n < s.low or n > s.high:
            want = str(s.low) if s.low == s.high else "%d to %s" % (s.low, s.high if s.high < 999 else "any number")
            return "%s takes %s, is given %d" % (s.name, want, n), None
        doubt = None
        for i, a in enumerate(args[:len(s.types)]):
            x = self.type_fault(a, s.types[i])
            if x == "?":
                doubt = "%s: value %d is a plain %s, the parameter a typed one" % (s.name, i + 1, base(a))
            elif x:
                return "%s: value %d is %s" % (s.name, i + 1, x), None
        return None, doubt

    # ---- which callables reach a place
    def reach(self, src, bends):
        """[(shape, bends, how sure: 2 followed all the way, 1 by a dictionary key or a member's name, 0 by a function's name alone)]"""
        out, seen, todo = [], set(), [(src, tuple(bends), 2)]
        while todo and len(seen) < 4000:
            s, b, sure = todo.pop()
            if isinstance(s, Shape):
                out.append((s, b, sure))
                continue
            sure = min(sure, {"key": 1, "any": 1, "guess": 0}.get(s[0], 2))
            k = (s, len(b), sure)
            if k in seen or len(b) > 6:
                continue
            seen.add(k)
            for s2, b2 in self.flows.get(s, ()):
                todo.append((s2, tuple(b2) + b, sure))
        return out

    def fault(self, where, text):
        self.faults.append((where, text))

    def doubt(self, where, why, text):
        self.unsure.append((where, why, text))

    def solve(self):
        for (sigs, src, bends, where) in self.connects:
            got = self.reach(src, bends)
            if not got:
                self.doubt(where, "connected: a callable whose maker I cannot find", self.slot(src))
            for s, b, sure in got:
                bad, unsure = {}, None
                rows = [(sg, given) for sg in sigs for given in self.given(sg)]
                for sg, given in rows:
                    f, d = self.fits(s, b, given)
                    if f:
                        bad[sg] = f
                    unsure = unsure or d
                names = "/".join(sorted({sg[1] for sg in sigs}))
                if bad and sure == 0:
                    self.doubt(where, "guessed by a function's name, and it does not fit", "signal %s: %s" % (names, next(iter(bad.values()))))
                elif bad and len(bad) == len(sigs):
                    self.fault(where, "signal %s: %s" % (names, next(iter(bad.values()))))
                elif bad:
                    self.doubt(where, "some signals of that name do not fit", "%s: %s" % (names, next(iter(bad.values()))))
                elif unsure:
                    self.doubt(where, "a type or a number that is only known in play", "signal %s: %s" % (names, unsure))
        keys = defaultdict(lambda: [0, [], None])  # (shape, bends) -> fits, misfits, the shape
        for (src, bends, given, what, where) in self.uses:
            got = self.reach(src, bends)
            if not got:
                self.doubt(where, "called: a callable whose maker I cannot find", what)
            for s, b, sure in got:
                f, d = self.fits(s, b, given)
                if sure == 0 or sure == 1 and is_test(s.where) and not is_test(where):      # a test's stand-in, or a guess
                    if f:
                        self.doubt(where, "guessed by a function's name, and it does not fit" if sure == 0 else "a test's callable does not fit",
                                   "%s: %s (made at %s)" % (what, f, s.where))
                elif sure == 1:
                    k = keys[(id(s), b if all(isinstance(x[1], int) for x in b) else len(b))]
                    k[2] = s
                    if f:
                        k[1].append((where, what, f))
                    else:
                        k[0] += 1
                elif f:
                    self.fault(where, "%s: %s (made at %s)" % (what, f, s.where))
                elif d:
                    self.doubt(where, "a type or a number that is only known in play", "%s: %s" % (what, d))
        for k in keys.values():
            s = k[2]
            for where, what, f in k[1]:
                if k[0]:
                    self.doubt(where, "some callables under that key do not fit", "%s: %s (made at %s)" % (what, f, s.where))
                else:
                    self.fault(where, "%s: %s (made at %s)" % (what, f, s.where))

    def given(self, sg):
        """What handlers of a signal are given: by its emits, else by its declaration."""
        kind, name, declared = sg
        rows = [g for g, _w in self.emits.get((kind, name), ())]
        return rows or [list(declared)]

    @staticmethod
    def slot(s):
        if isinstance(s, Shape):
            return s.name
        return {"key": 'the key "%s"', "member": "the member %s", "any": "a member %s", "local": "%s", "param": "the parameter %s",
                "ret": "what %s gives", "unknown": "%s", "guess": "%s"}[s[0]] % (s[-1],)


class FitWalk(op_lint.Walk):
    fit = None

    def __init__(self, w, f, outer_scopes=None, outer_lambdas=None):
        me = FitWalk.current
        self.env = dict(me.env) if me is not None and outer_scopes is not None else {}
        self.asked = set(me.asked) if me is not None and outer_scopes is not None else set()
        self.asked |= guards(f.body)
        for i, p in enumerate(f.params):
            self.env[p[0]] = ("param", id(f), i, p[0])
        self.line = f.line
        self.known = {}                      # the types of the expressions seen (each stands in one place)
        keep, FitWalk.current = FitWalk.current, self
        self.deaf = 0
        try:
            super().__init__(w, f, outer_scopes, outer_lambdas)
        finally:
            FitWalk.current = keep
        for p in f.params:
            if p[2] is not None:
                self.flow(self.env[p[0]], p[2])

    current = None

    # ---- where things are
    def at(self, line=None):
        return "%s:%d" % (self.c.path, line or self.line)

    def type_in(self, e, c, name):
        self.deaf += 1                      # another class's initialiser: only its type
        try:
            return super().type_in(e, c, name)
        finally:
            self.deaf -= 1

    # ---- what a callable expression is
    def of_func(self, f, line):
        w = self.w
        ps = f.params[:-1] if f.rest else f.params
        low = sum(1 for p in ps if p[2] is None)
        types = [V if isinstance(p[1], tuple) or p[1] is None else w.resolve(p[1], f.cls) for p in ps]
        for i, p in enumerate(ps):
            if isinstance(p[1], tuple):                    # a := 0.0
                types[i] = self.type_in(p[2], f.cls, (id(f), p[0])) if p[2] is not None else V
        name = f.name.split(":lambda")[0] + "'s lambda" if f.outer is not None or f.name == "lambda" else f.name
        return Shape(name, low, 999 if f.rest else len(ps), types, self.at(line))

    def of_engine(self, m, line):
        a = m.get("arguments")
        if a is None and "is_vararg" not in m:
            return Shape(m["name"], 0, None, [], self.at(line))        # our own native classes: their arguments are not written down
        a = a or []
        return Shape(m["name"], sum(1 for x in a if "default_value" not in x), 999 if m.get("is_vararg") else len(a),
                     [self.api_type(x["type"]) for x in a], self.at(line))

    def engine_method(self, cn, name):
        while cn in self.w.e:
            for m in self.w.e[cn].get("methods", []):
                if m["name"] == name:
                    return m
            cn = self.w.e[cn].get("inherits")
        return None

    def named_in(self, t, name, line):
        """The function `name` on a value of type `t`: [shapes], and what is wrong when there is none."""
        w = self.w
        if isinstance(t, tuple) and t[0] in ("obj", "meta"):
            f = self.find_func(t[1], name)
            if isinstance(f, Func):
                return [self.of_func(f, line)], None
            m = self.engine_method(f, name)
            if m is not None:
                return [self.of_engine(m, line)], None
            if self.in_play(name) == [] and name not in self.asked:
                return [], "no function %s anywhere" % name
            below, todo = [], list(w.kids.get(t[1], [])) if isinstance(t[1], Cls) else None
            while todo:
                k = todo.pop()
                if name in k.funcs:
                    below.append(self.of_func(k.funcs[name], line))
                todo += w.kids.get(k, [])
            if below:
                return below, None
            if isinstance(t[1], Cls) and name not in self.asked and t[0] == "obj":
                return [], "%s has no function %s" % (show(t), name)
        return None, None

    def in_play(self, name):
        """Every function of that name a script outside the tests, or the engine, has."""
        w = self.w
        test = self.test
        if (name, test) in w.in_play:
            return w.in_play[(name, test)]
        out = [self.of_func(f, None) for f in w.methods.get(name, []) if test or not is_test(f.cls.path)]
        w.in_play[(name, test)] = out + [self.of_engine(m, None) for m in w.engine_methods.get(name, [])]
        return w.in_play[(name, test)]

    @property
    def test(self):
        return is_test(self.c.path)

    def source(self, e):
        """Where a callable comes from: [(Shape or slot, bends)]; None when the expression is no callable that I know."""
        k = e[0]
        if k == "lambda":
            self.type(e)
            return [(self.of_func(e[1], e[1].line), ())]
        if k == "as":
            return self.source(e[1])
        if k == "tern":
            a, b = self.source(e[1]), self.source(e[3])
            return None if a is None and b is None else (a or []) + (b or [])
        if k == "id":
            if e[1] in self.env:
                return [(self.env[e[1]], ())]
            c = self.c
            while c is not None:
                got = self.member_source(c, e[1], e[2])
                if got is not None:
                    return got
                c = c.outer
            return None
        if k == "attr":
            t = self.quiet(e[1])
            if isinstance(t, tuple) and t[0] in ("obj", "meta"):
                got = self.member_source(t[1], e[2], None) if isinstance(t[1], Cls) else None
                if got is None:
                    m = self.engine_method(self.find_func(t[1], e[2]) if isinstance(t[1], Cls) else t[1], e[2])
                    got = [(self.of_engine(m, None), ())] if m is not None else None
                return got
            if t in ("Dictionary",) or isinstance(t, tuple) and base(t) == "Dictionary":
                return [(("key", e[2]), ())]
            return [(("any", e[2]), ())] if t == V else None
        if k == "index":
            if e[2][0] == "lit" and e[2][1] in ("String", "StringName"):
                return [(("key", e[2][2].strip("&\"'")), ())]
            return [(("unknown", "an item of a list"), ())] if self.quiet(e) in (V, "Callable") else None
        if k == "call":
            fn, args, line = e[1], e[2], e[3]
            if fn[0] == "id" and fn[1] == "Callable":
                return self.made(args, line)
            if fn[0] == "attr":
                if fn[2] == "create" and fn[1] == ("id", "Callable", fn[1][-1]):
                    return self.made(args, line)
                if fn[2] in ("bind", "bindv", "unbind"):
                    src = self.source(fn[1])
                    if src is None:
                        return None
                    if fn[2] == "bind":
                        b = ("bind", tuple(self.quiet(a) for a in args))
                    elif fn[2] == "bindv":
                        b = ("bind", tuple(self.quiet(a) for a in args[0][1]) if args and args[0][0] == "array" else None)
                    else:
                        b = ("unbind", int(args[0][2])) if args and args[0][0] == "lit" else ("bind", None)
                    b = ("bind", list(b[1])) if b[0] == "bind" and b[1] is not None else b
                    return [(s, tuple(x) + (b,)) for s, x in src]
                if fn[2] in ("get", "get_or_add") and args and args[0][0] == "lit" and args[0][1] in ("String", "StringName"):
                    t = self.quiet(fn[1])
                    key = args[0][2].strip("&\"'")
                    if isinstance(t, tuple) and t[0] == "obj":
                        got = self.member_source(t[1], key, line) if isinstance(t[1], Cls) else None
                        return got or [(("any", key), ())]
                    return [(("key", key), ())] + ((self.source(args[1]) or []) if len(args) > 1 else [])
            f = self.called(e)
            if f is not None and (f.ret in (None, "Callable", V)):
                return [(("ret", id(f), f.name), ())]
            return [(("unknown", "what a call gives"), ())] if self.quiet(e) == "Callable" else None
        return None

    def made(self, args, line):
        """Callable(obj, &"name")."""
        if len(args) < 2:
            return []
        if args[1][0] != "lit":
            return [(("unknown", "a method whose name is worked out"), ())]
        name = args[1][2].strip("&\"'")
        t = self.quiet(args[0])
        got, bad = self.named_in(t, name, line)
        if bad:
            return [(Shape(name, 0, 0, [], self.at(line), bad), ())]
        if got:
            return [(s, ()) for s in got]
        got = self.in_play(name)
        if not got and name not in self.asked:
            return [(Shape(name, 0, 0, [], self.at(line), "no function %s anywhere" % name), ())]
        if len(got) == 1:
            g = got[0]
            return [(Shape(g.name, g.low, g.high, g.types, self.at(line)), ())]
        self.note(line, "made of a value of no known type", "Callable(..., %s): %d functions have that name" % (name, len(got)))
        return [(("unknown", "a method of a value of no known type"), ())]

    def member_source(self, c, name, line):
        """`name` on class `c` as a callable: a member that holds one, or a function."""
        w, seen = self.w, set()
        while isinstance(c, Cls) and c not in seen:
            seen.add(c)
            if name in c.vars or name in c.consts:
                return [(("member", id(c), c.label() + "." + name), ())]
            if name in c.funcs:
                return [(self.of_func(c.funcs[name], line), ())]
            if name in c.signals:
                return None
            c = w.super_of(c)
        return None

    def quiet(self, e):
        """The type of an expression that is walked elsewhere too."""
        k = id(e)
        if k not in self.known:
            self.deaf += 1
            try:
                self.known[k] = self.type(e)
            finally:
                self.deaf -= 1
        return self.known[k]

    def called(self, e):
        """The script function a call names, or None."""
        fn = e[1]
        f = None
        if fn[0] == "id":
            c = self.c
            while c is not None and not isinstance(f, Func):
                f = self.find_func(c, self.f.name if fn[1] == "super" else fn[1]) if fn[1] != "super" else self.find_func(self.w.super_of(c), self.f.name)
                c = c.outer
        elif fn[0] == "attr":
            if fn[1][0] == "id" and fn[1][1] == "super":
                f = self.find_func(self.w.super_of(self.c), fn[2])
            else:
                t = self.quiet(fn[1])
                if isinstance(t, tuple) and t[0] in ("obj", "meta"):
                    f = self.find_func(t[1], "_init" if fn[2] == "new" and t[0] == "meta" else fn[2])
        return f if isinstance(f, Func) else None

    # ---- notes
    def note(self, line, why, text):
        if not self.deaf:
            self.fit.doubt(self.at(line), why, text)

    def flow(self, slot, e):
        src = self.source(e) if e is not None and not self.deaf else None
        for s, b in src or []:
            if s != slot:
                self.fit.flows[slot].append((s, b))
        return src

    def signals_of(self, e):
        """The signals an expression names: [(kind, name, declared types)], [] when it is one I cannot name, None when none."""
        w = self.w
        if e[0] == "id":
            if e[1] in self.env:
                return [] if self.quiet(e) == "Signal" else None
            c = self.c
            while c is not None:
                got = self.signal_in(c, e[1])
                if got:
                    return got
                c = c.outer
            return None
        if e[0] == "attr":
            t = self.quiet(e[1])
            if isinstance(t, tuple) and t[0] in ("obj", "meta"):
                got = self.signal_in(t[1], e[2])
                if got:
                    return got
                if isinstance(t[1], Cls) and self.quiet(e) not in (V, "Signal"):
                    return None
            elif t != V:
                return [] if self.quiet(e) == "Signal" else None
            return self.signals_named(e[2])
        return [] if self.quiet(e) == "Signal" else None

    def signals_named(self, name):
        w = self.w
        return [(id(c), name, tuple(self.declared(c, name))) for c in w.signal_owners.get(name, []) if self.test or not is_test(c.path)] + \
               [("engine", name, tuple(self.api_type(a["type"]) for a in s.get("arguments", []))) for s in w.engine_signals.get(name, [])]

    def declared(self, c, name):
        return [self.w.resolve(t, c) if isinstance(t, str) else V for _n, t in c.signal_params.get(name, [])]

    def signal_in(self, c, name):
        w, seen = self.w, set()
        while isinstance(c, Cls) and c not in seen:
            seen.add(c)
            if name in c.signals:
                return [(id(c), name, tuple(self.declared(c, name)))]
            if name in c.vars or name in c.funcs:
                return None
            c = w.super_of(c)
        while c in w.e:
            for s in w.e[c].get("signals", []):
                if s["name"] == name:
                    return [("engine", name, tuple(self.api_type(a["type"]) for a in s.get("arguments", [])))]
            c = w.e[c].get("inherits")
        return None

    # ---- walking
    def stmt(self, s):
        k = s[0]
        if k == "var":
            self.line = s[5]
        elif k == "assign":
            self.line = s[4]
        elif k == "for":
            self.line = s[5]
        super().stmt(s)
        if k == "var":
            self.env[s[1]] = ("local", id(s), s[1])
            if s[4] is not None:
                self.flow(self.env[s[1]], s[4])
        elif k == "assign" and not s[1]:
            self.assign(s[2], s[3])
        elif k == "return" and s[1] is not None:
            self.flow(("ret", id(self.f), self.f.name), s[1])
        elif k == "for":
            self.env.pop(s[1], None)

    def block(self, b):
        keep = dict(self.env)
        super().block(b)
        self.env = keep

    def assign(self, target, e):
        to = self.source(target)
        for s, _b in to or []:
            if not isinstance(s, Shape) and s[0] != "unknown":
                self.flow(s, e)
                return
        if any(isinstance(s, Shape) for s, _b in self.source(e) or []) and self.quiet(e) == "Callable":
            self.note(None, "put where I cannot follow it", "a callable")

    def type(self, e):
        if self.deaf and id(e) in self.known:
            return self.known[id(e)]
        if e[0] == "id":
            self.line = max(self.line, e[2]) if e[2] - self.line < 400 else self.line
        if e[0] == "dict" and not self.deaf:
            for a, b in e[1]:
                if a[0] == "lit" and a[1] in ("String", "StringName"):
                    self.flow(("key", a[2].strip("&\"'")), b)
                elif self.is_made(b):
                    self.note(None, "put into a dictionary under a key that is worked out", "a callable")
        if e[0] == "array" and not self.deaf:
            for x in e[1]:
                if self.is_made(x):
                    self.note(None, "put into a list", "a callable")
        t = super().type(e)
        self.known[id(e)] = t
        return t

    def is_made(self, e):
        return (e[0] == "lambda" or e[0] in ("id", "attr", "call") and self.quiet(e) == "Callable") and \
            any(isinstance(s, Shape) for s, _b in self.source(e) or [])

    def call(self, e):
        fn, args, line = e[1], e[2], e[3]
        self.line = line
        if not self.deaf:
            self.look_at(e, fn, args, line)
        r = super().call(e)
        self.line = line
        return r

    def given(self, args):
        return [self.quiet(a) for a in args]

    def look_at(self, e, fn, args, line):
        name = fn[2] if fn[0] == "attr" else fn[1] if fn[0] == "id" else None
        on = fn[1] if fn[0] == "attr" else SELF
        lit = args[0][2].strip("&\"'") if args and args[0][0] == "lit" and args[0][1] in ("String", "StringName") else None
        own = fn[0] == "id" and (self.called(e) is not None or name in self.env)
        if name == "connect" and not own:
            return self.connects(on, args, line, lit)
        if name in ("emit", "emit_signal") and not own:
            return self.emit(on, args, line, lit, name)
        if name == "has_method" and not own and lit is not None and not self.test and not self.in_play(lit):
            tests = sorted({f.cls.path for f in self.w.methods.get(lit, [])})     # asked, whatever way it is called after
            self.fit.fault(self.at(line), "asks has_method(%s), and %s: what stands behind it never runs" % (
                lit, "only a test has it (%s)" % tests[0] if tests else "nobody has it"))
            return None
        if name in ("call", "callv", "call_deferred") and not own:
            return self.call_by(on, args, line, lit, name)
        if name in ("set", "set_deferred") and fn[0] == "attr" and lit is not None and len(args) == 2:
            t = self.quiet(on)
            got = self.member_source(t[1], lit, line) if isinstance(t, tuple) and t[0] == "obj" and isinstance(t[1], Cls) else None
            self.flow(got[0][0] if got and not isinstance(got[0][0], Shape) else ("any", lit), args[1])
            return None
        if name in ("set", "set_deferred") and fn[0] == "attr" and lit is None and len(args) == 2:
            t = self.quiet(on)                   # for k in opts: x.set(k, opts[k]): a member gets what stands under its name
            m = t[1] if isinstance(t, tuple) and t[0] == "obj" else None
            if not isinstance(m, Cls):           # var nav: Node = load("res://...").new()
                m = next((self.w.meta(s[4][1][1], self.c) for s in walk_vars(self.f.body, on) if s[4] is not None and s[4][0] == "call"
                          and s[4][1][0] == "attr" and s[4][1][2] == "new"), None)
            if isinstance(m, Cls):
                for n in m.vars:
                    self.fit.flows[("member", id(m), m.label() + "." + n)].append((("key", n), ()))
            return None
        f = self.called(e)
        if f is not None:
            fs, todo = [f], list(self.w.kids.get(f.cls, []))
            while todo and name != "new":
                k = todo.pop()
                if f.name in k.funcs:
                    fs.append(k.funcs[f.name])
                todo += self.w.kids.get(k, [])
            for g in fs:
                for i, a in enumerate(args[:len(g.params)]):
                    if self.may_hold(a):
                        self.flow(("param", id(g), i, g.params[i][0]), a)
            return None
        made = [i for i, a in enumerate(args) if self.is_made(a) or a[0] in ("id", "attr", "call", "index") and self.quiet(a) == "Callable"]
        if not made or name in ONLY_ASKS or name in ("bind", "bindv", "unbind", "Callable", "create", "get", "get_or_add"):
            return None
        t = base(self.quiet(on)) if fn[0] == "attr" else None
        cn = t[1] if isinstance(t, tuple) else t
        back = None
        while cn is not None and back is None:
            back = CALLS_BACK.get((cn, name))
            cn = self.w.e.get(cn, {}).get("inherits") if isinstance(cn, str) else self.w.super_of(cn)
        if back is None and t == V and not [f for f in self.w.methods.get(name, []) if self.test or not is_test(f.cls.path)]:
            back = BACK_NAMES.get(name)
        if back and back[0] < len(args):
            for s, b in self.source(args[back[0]]) or []:
                self.fit.uses.append((s, b, list(back[1]), name, self.at(line)))
            return None
        few = [f for f in self.w.methods.get(name or "", []) if self.test or not is_test(f.cls.path)] if t == V else []
        if few:
            for g in few:
                for i, a in enumerate(args[:len(g.params)]):
                    if i in made:
                        guess = ("guess", id(a), name)
                        self.flow(guess, a)
                        self.fit.flows[("param", id(g), i, g.params[i][0])].append((guess, ()))
            return None
        self.note(line, "given to a function I cannot name or an engine call I do not know", str(name))
        return None

    def may_hold(self, a):
        return a[0] in ("lambda", "as", "tern") or a[0] in ("id", "attr", "call", "index") and self.quiet(a) in ("Callable", V)

    def connects(self, on, args, line, lit):
        if not args:
            return
        if len(args) > 1 and (lit is not None or args[0][0] != "lit") and self.quiet(on) != "Signal" and self.signals_of(on) in (None, []):
            # Object.connect(&"signal", callable)
            if lit is None:
                t = self.quiet(args[0])
                if t in ("String", "StringName", V):
                    self.note(line, "a signal whose name is worked out", "connect")
                return
            t = self.quiet(on)
            sigs = self.signal_in(t[1], lit) if isinstance(t, tuple) and t[0] == "obj" else None
            if sigs is None:
                sigs = self.signals_named(lit)
                if not sigs and lit not in self.asked:
                    self.fit.fault(self.at(line), "connect: no signal %s anywhere" % lit)
                    return
            cb = args[1]
        else:
            sigs, cb = self.signals_of(on), args[0]
            if sigs is None:
                return                          # something else that has a function connect
        if not sigs:
            self.note(line, "connected to a signal I cannot name", "connect")
            return
        src = self.source(cb)
        if not src:
            self.note(line, "connected: a callable whose maker I cannot find", "signal " + sigs[0][1])
        for s, b in src or []:
            self.fit.connects.append((sigs, s, b, self.at(line)))

    def emit(self, on, args, line, lit, name):
        if name == "emit_signal":
            if lit is None:
                self.note(line, "a signal whose name is worked out", "emit_signal")
                return
            t = self.quiet(on)
            sigs = self.signal_in(t[1], lit) if isinstance(t, tuple) and t[0] == "obj" else None
            if sigs is None:
                sigs = self.signals_named(lit)
                if not sigs and lit not in self.asked:
                    self.fit.fault(self.at(line), "emit_signal: no signal %s anywhere" % lit)
            args = args[1:]
        else:
            sigs = self.signals_of(on)
        if sigs and len(sigs) == 1:
            kind, n, declared = sigs[0]
            given = self.given(args)
            self.fit.emits[(kind, n)].append((given, self.at(line)))
            if len(given) != len(declared):
                if kind == "engine":
                    self.fit.doubt(self.at(line), "gives an engine signal another number of values than it has", "%s: %d, has %d" % (n, len(given), len(declared)))
                else:
                    self.fit.doubt(self.at(line), "gives a signal another number of values than it declares", "%s: %d, declares %d" % (n, len(given), len(declared)))
        elif sigs is not None and not self.deaf:
            self.note(line, "emits a signal I cannot name", lit or "emit")

    def call_by(self, on, args, line, lit, name):
        t = self.quiet(on)
        m = self.w.meta(on, self.c) if on[0] == "call" else None      # load("res://...").call(&"run")
        if isinstance(m, Cls):
            t = ("meta", m)
        src = self.source(on)
        callable_ = t == "Callable" or t == V and lit is None
        if t == V and lit is not None and args[0][1] == "String" and not self.in_play(lit) and lit not in self.asked:
            callable_ = True                                   # cb.call("a word")
        if callable_:
            given = self.given(args)
            if name == "callv":
                given = [self.quiet(a) for a in args[0][1]] if args and args[0][0] == "array" else None
            if t == V and lit is None and args and src is None:
                self.note(line, "a method whose name is worked out", name)
                return
            for s, b in src or [(("unknown", "what an expression gives"), ())]:
                self.fit.uses.append((s, b, given, self.fit.slot(s) + "." + name, self.at(line)))
            return
        if lit is None:
            if args:
                self.note(line, "a method whose name is worked out", name)
            return
        given = self.given(args[1:])
        if name == "callv":
            given = [self.quiet(a) for a in args[1][1]] if len(args) > 1 and args[1][0] == "array" else [] if len(args) == 1 else None
        got, bad = self.named_in(t, lit, line)
        known = bool(got)
        if bad:
            self.fit.fault(self.at(line), "%s(%s): %s" % (name, lit, bad))
            return
        if not got:
            got = self.in_play(lit)
        if not got:
            if lit in self.asked:
                self.note(line, "asked for with has_method, and nobody has it", lit)     # the fault stands where it asks (look_at)
            else:
                self.fit.fault(self.at(line), "%s(%s): no function of that name anywhere" % (name, lit))
            return
        rows = [self.fit.fits(s, (), given) for s in got]
        wrong = [f for f, _d in rows if f]
        if wrong and len(wrong) == len(rows) and not known and lit in self.asked:
            self.note(line, "asked for with has_method, and what I know of that name does not fit", "%s: %s" % (lit, wrong[0]))
        elif wrong and len(wrong) == len(rows):
            self.fit.fault(self.at(line), "%s(%s): %s" % (name, lit, wrong[0]))
        elif wrong:
            self.note(line, "by its name some functions fit and some do not", "%s: %d of %d do not: %s" % (lit, len(wrong), len(rows), wrong[0]))
        else:
            d = next((d for _f, d in rows if d), None)
            if d and known:
                self.note(line, "a type or a number that is only known in play", "%s: %s" % (lit, d))


def guards(x):
    """The names a function asks for with has_method or has_signal, anywhere in it."""
    out, todo = set(), [x]
    while todo:
        x = todo.pop()
        if isinstance(x, (list, tuple)):
            if len(x) == 4 and x[0] == "call" and x[1][0] in ("attr", "id") and x[1][2 if x[1][0] == "attr" else 1] in ("has_method", "has_signal") \
                    and x[2] and x[2][0][0] == "lit":
                out.add(x[2][0][2].strip("&\"'"))
            todo += [y for y in x if isinstance(y, (list, tuple))]
    return out


def walk_vars(body, on):
    """The declarations, in a function's body, of the variable an expression names."""
    out, todo = [], [body]
    while todo and on[0] == "id":
        x = todo.pop()
        if isinstance(x, tuple) and len(x) == 6 and x[0] == "var" and x[1] == on[1]:
            out.append(x)
        elif isinstance(x, (list, tuple)):
            todo += [y for y in x if isinstance(y, (list, tuple))]
    return out


def is_test(path):
    return "/tests/" in "/" + path or "/tools/" in "/" + path or "/addons/" in "/" + path


def scenes(root, fit, w):
    """The [connection] rows of scenes: is there such a method, does it take what the signal gives?"""
    for d, dirs, files in os.walk(root):
        dirs[:] = [x for x in dirs if x not in (".godot", "addons")]
        for fn in sorted(files):
            if not fn.endswith(".tscn"):
                continue
            rel = os.path.relpath(os.path.join(d, fn), root).replace("\\", "/")
            with open(os.path.join(d, fn), encoding="utf-8") as fh:
                src = fh.read()
            res = {}
            for m in re.finditer(r'\[ext_resource ([^\]]*)\]', src):
                a = dict(re.findall(r'(\w+)="([^"]*)"', m[1]))
                res[a.get("id")] = a.get("path")
            nodes = {}
            for m in re.finditer(r'\[node ([^\]]*)\]([^\[]*)', src):
                a = dict(re.findall(r'(\w+)="([^"]*)"', m[1]))
                p = "." if "parent" not in a else a["name"] if a["parent"] == "." else a["parent"] + "/" + a["name"]
                s = re.search(r'^script = ExtResource\("([^"]*)"\)', m[2], re.M)
                nodes[p] = (a.get("type"), w.by_path.get(res.get(s[1])) if s else None)
            for m in re.finditer(r'^\[connection (.*)\]\s*$', src, re.M):
                a = dict(re.findall(r'(\w+)="([^"]*)"', m[1]))
                where = "%s:%d" % (rel, src.count("\n", 0, m.start()) + 1)
                binds = re.search(r'binds= ?\[(.*?)\]', m[1])
                extra = len([x for x in binds[1].split(",") if x.strip()]) if binds else 0
                extra -= int((re.search(r'unbinds=(\d+)', m[1]) or [0, 0])[1])
                walk = FitWalk(w, Func(Cls(rel, ""), "@scene", 1))
                ftype, fscript = nodes.get(a["from"], (None, None))
                ttype, tscript = nodes.get(a["to"], (None, None))
                sig = walk.signal_in(fscript, a["signal"]) if fscript else walk.signal_in(ftype, a["signal"]) if ftype else None
                if (tscript or ttype) is None or sig is None:
                    fit.doubt(where, "a scene's connection I cannot follow", a["signal"])
                    continue
                got, bad = walk.named_in(("obj", tscript or ttype), a["method"], 1)
                if bad or not got:
                    fit.fault(where, "scene: %s" % (bad or "no function %s" % a["method"]))
                    continue
                given = list(sig[0][2]) + [V] * extra if extra >= 0 else list(sig[0][2])[:extra]
                f, _d = fit.fits(got[0], (), given)
                if f:
                    fit.fault(where, "scene: signal %s: %s" % (a["signal"], f))


def parse(job):
    """One script: its class, or what stopped the parser. With SIGNAL_FIT_CACHE set to a folder of your own, kept there."""
    root, rel = job
    sys.setrecursionlimit(20000)
    with open(os.path.join(root, rel), encoding="utf-8") as fh:
        src = fh.read()
    keep = os.environ.get("SIGNAL_FIT_CACHE")
    if keep:
        with open(gdparse.__file__, encoding="utf-8") as fh:
            keep = os.path.join(keep, hashlib.sha256((fh.read() + rel + src).encode()).hexdigest())
        if os.path.exists(keep):
            with open(keep, "rb") as fh:
                return rel, pickle.load(fh)
    try:
        out = gdparse.Parser(rel, src).file()
    except (SyntaxError, IndexError) as x:
        out = str(x)
    if keep:
        with open(keep, "wb") as fh:
            pickle.dump(out, fh)
    return rel, out


class Parsed:
    """Stands in for the parser in op_lint.World: the scripts were parsed by several processes before."""
    done = {}

    def __init__(self, rel, _src):
        self.rel = rel

    def file(self):
        c = Parsed.done.pop(self.rel)
        if isinstance(c, str):
            raise SyntaxError(c)
        return c


def world(root, api):
    jobs = []
    for d, dirs, files in os.walk(root):
        dirs[:] = [x for x in dirs if x not in (".godot", "addons")]
        jobs += [(root, os.path.relpath(os.path.join(d, f), root).replace("\\", "/")) for f in files if f.endswith(".gd")]
    if len(jobs) > 40:
        with multiprocessing.Pool() as pool:
            Parsed.done = dict(pool.imap_unordered(parse, jobs, 16))
    else:
        Parsed.done = dict(map(parse, jobs))
    keep, op_lint.Parser = op_lint.Parser, Parsed
    try:
        return op_lint.World(root, api)
    finally:
        op_lint.Parser = keep


def scan(root, api_path):
    sys.setrecursionlimit(20000)
    gc.disable()                                    # everything read stays to the end: collecting only looks at it again
    with open(api_path, encoding="utf-8") as fh:
        api = json.load(fh)
    with open(op_lint.EXTENSIONS, encoding="utf-8") as fh:
        api["classes"] = api["classes"] + json.load(fh)["classes"]
    w = world(root, api)
    w.engine_methods, w.engine_signals, w.signal_owners = defaultdict(list), defaultdict(list), defaultdict(list)
    for c in api["classes"]:
        for m in c.get("methods", []):
            w.engine_methods[m["name"]].append(m)
        for s in c.get("signals", []):
            w.engine_signals[s["name"]].append(s)
    w.in_play = {}
    fit = Fit(w)
    FitWalk.fit, FitWalk.current = fit, None
    keep, op_lint.Walk = op_lint.Walk, FitWalk
    try:
        todo = list(w.by_path.values())
        while todo:
            c = todo.pop()
            todo += c.inner.values()
            for s in c.signals:
                w.signal_owners[s].append(c)
        todo = list(w.by_path.values())
        while todo:
            c = todo.pop()
            todo += c.inner.values()
            init = Func(c, "@members", 1)
            init.body = [("assign", "", ("id", n, s[5]), s[4], s[5]) for n, s in list(c.vars.items()) + list(c.consts.items()) if s[4] is not None]
            for f in [init] + list(c.funcs.values()):
                FitWalk(w, f)
        scenes(root, fit, w)
        fit.solve()
    finally:
        op_lint.Walk = keep
    src = {}

    def excused(where):
        path, _, line = where.rpartition(":")
        if path not in src:
            with open(os.path.join(root, path), encoding="utf-8") as fh:
                src[path] = fh.read().split("\n")
        n = int(line)
        return any(re.search(r"#\s*signal_fit: ok \S", x) for x in src[path][max(n - 2, 0):n])

    faults = sorted({x for x in fit.faults if not excused(x[0])}, key=lambda x: (x[0].rpartition(":")[0], int(x[0].rpartition(":")[2]), x[1]))
    return w, fit, faults, sorted(set(fit.unsure))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=os.path.join(ROOT, "game"))
    ap.add_argument("--api", default=os.path.join(ROOT, "gdx", "extension_api.json"))
    ap.add_argument("--list", nargs="?", const="", default=None)
    a = ap.parse_args()
    w, fit, faults, unsure = scan(a.root, a.api)
    emits = sum(len(v) for v in fit.emits.values())
    print("signal_fit: %d scripts; %d connections, %d calls of a callable, %d emits looked at; %d faults, %d I cannot tell" % (
        len(w.by_path), len(fit.connects), len(fit.uses), emits, len(faults), len(unsure)))
    for x in w.errors:
        print("signal_fit: NOT READ %s" % x)
    if a.list is not None:
        for why, n in Counter(u[1] for u in unsure).most_common():
            print("%5d  %s" % (n, why))
            for where, y, text in unsure:
                if y == why and a.list and a.list in where + " " + why + " " + text:
                    print("         %s  %s" % (where, text))
        return 0
    left, seen = [], set()
    for where, text in faults:
        k = next((k for k in KNOWN if where.rpartition(":")[0] == k[0] and k[1] in text), None)
        seen.add(k)
        if k is None:
            left.append(where)
        print("signal_fit: %s  %s%s" % (where, text, "" if k is None else "   KNOWN: " + KNOWN[k]))
    gone = [k for k in KNOWN if k not in seen and "res://" + k[0] in w.by_path]
    for k in gone:
        print("signal_fit: KNOWN no more: %s, %s. Take its row out of KNOWN." % k)
    if left or gone or any(not is_test(x.split(":")[0]) for x in w.errors):
        print("signal_fit: FAIL. The head of tools/signal_fit/signal_fit.py says what it asks.")
        return 1
    print("signal_fit: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
