#!/usr/bin/env python3
"""Script operators that crash or lie when worker threads run them for the first time together.

Why: Godot (a661dfdbc, modules/gdscript/gdscript_vm.cpp, OPCODE_OPERATOR) keeps a cache in the bytecode of every operator
the compiler could not settle. Its first run writes the operands' types before the function's address, and other threads
read both without the lock: two threads at the same new operator jump to address 0, or read a wrong result.
tools/perf/operator_race crashes the engine that way in seconds. Which operators have that cache is the compiler's rule
(GDScriptByteCodeGenerator::write_binary_operator), and this is it, followed to the letter:
  * an operand with no known type: untyped names, items of a Dictionary or plain Array, max() and other untyped results;
  * a `match` with a pattern that is a name (`F.Mat.MEADOW`, a constant, -1) and no plain literal, whatever is matched: write
    if and elif. It killed the home valley's _cover_task in 2 loads of 8 (editor build, 2026-12-22);
  * an operand that is an object: `o == null`, `not o`, `k in o`;
  * / and % of whole numbers, typed or not. A debug build never fills their cache, a release build does: no test of ours
    can see it. They are counted, not listed (--whole lists them): the patched template (tools/engine) closes them.

So code that workers run gives a value a type before it computes with it (`var n: int = d["n"]`, `int(d["n"]) + 1`,
`Array[int]`, `Dictionary[String, int]`), asks `is_instance_valid(o)` or `if o:`, `typeof(v) == TYPE_NIL`, `[..].has(x)`,
and formats `str(v)`.

It also fails on a task whose id nobody keeps (unclaimed()), and on a worker that asks the renderer for something back
(READS_BACK: a mesh's arrays, a texture's image, a multimesh's rows, RenderingServer.*_get_*). Only the main thread answers
that, between its frames: a worker that asks stands still until then, and for ever when the main thread is waiting for the
worker. It hung every foe let go while his body was being made (2026-12-22). Work with the arrays before they become a mesh,
or read them on the main thread and hand them over. ANSWERED names the few that may ask, and who answers them.
And it fails on a static variable that workers fill without a lock (static_lint.py), on a dictionary or an array of an object
made on the main thread that workers write without one (member_lint.py, with a list of its own), and on a lambda that uses its owner and is
kept by something that may outlive it (lambda_lint.py, with a baseline of its own).

What it does: parses every script under game/ (gdparse.py), infers types (the engine's from gdx/extension_api.json, our own
native classes' from extension_classes.json), starts at each WorkerThreadPool.add_task / add_group_task / Thread.start
callable, follows the calls, and lists what is open. Where it cannot tell, it lists.

  python tools/op_lint/op_lint.py               compare with the baseline (exit 1 when a function has more than it had)
  python tools/op_lint/op_lint.py --list [part] the functions, or every operator (file:line) of those whose name holds `part`
  python tools/op_lint/op_lint.py --files       totals by file
  python tools/op_lint/op_lint.py --why part    how a worker comes to the functions whose name holds `part`, call by call
  python tools/op_lint/op_lint.py --cold        the places that start tasks which meet whole-number / or % (open in the official release engine)
                                                and are not marked `# op_lint: warmed <where>`: run once on one thread before many do
  python tools/op_lint/op_lint.py --update      write the baseline again; refused when any count would grow
"""
import argparse
import json
import os
import re
import sys
from collections import defaultdict

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gdparse import Cls, Func, Parser  # noqa: E402
import lambda_lint  # noqa: E402
import member_lint  # noqa: E402
import static_lint  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
BASE = os.path.join(HERE, "baseline.json")
EXTENSIONS = os.path.join(HERE, "extension_classes.json")       # our own native classes (dump_extensions.gd)
SKIP = ("/tests/", "/tools/", "/addons/")
# call("_f_" + id) is followed to every method of the caller's folder whose name begins so (cloud Y, 2026-12-23: 733 functions nobody had
# looked at). Not yet for callers in these folders: they hold 7 open operators and 5 first reads without a lock, for their own lanes to close
# (interior_kit_assembler.gd, culture_forms.gd, structure_registry.gd). Take a folder off when it is clean; the list may only shrink.
BUILT_NAMES_LEFT = ("world/interiors", "world/structures")
FEW = 3                       # a call on a value of no known type is followed when this many script methods or fewer have the name

# Methods that wait for the renderer's answer, by the class that has them; "=x" is a property whose reading does.
READS_BACK = {
    "Mesh": {"surface_get_arrays", "surface_get_blend_shape_arrays", "get_faces", "create_trimesh_shape", "create_convex_shape", "create_outline",
             "generate_triangle_mesh"},
    "ArrayMesh": {"lightmap_unwrap", "regen_normal_maps"},
    "PrimitiveMesh": {"get_mesh_arrays"},
    "MeshInstance3D": {"create_trimesh_collision", "create_convex_collision", "create_multiple_convex_collisions", "bake_mesh_from_current_blend_shape_mix",
                       "bake_mesh_from_current_skeleton_pose"},
    "SurfaceTool": {"create_from", "append_from", "create_from_blend_shape"},
    "MeshDataTool": {"create_from_surface"},
    "MultiMesh": {"get_instance_transform", "get_instance_transform_2d", "get_instance_color", "get_instance_custom_data", "get_aabb", "=buffer"},
    "Texture2D": {"get_image"}, "Texture3D": {"get_data"}, "TextureLayered": {"get_layer_data"},
    "Shader": {"get_shader_uniform_list", "get_default_texture_parameter"},
    "RenderingServer": {"force_draw", "force_sync", "bake_render_uv2"},       # and every *_get_* (reads_back)
}
RS_LOCAL = re.compile(r"mesh_surface_get_format_|get_rendering_device$|get_video_adapter_|get_current_rendering_|get_default_clear_color$")
# Functions a worker may ask in, and why nobody stands still for it. A new one needs whoever waits for its task to wait as
# VoxelCraftJob.serve_growth does (RenderingServer.force_sync until it is done), never with a bare wait_for_task_completion.
ANSWERED = {
    "scenes/inn/inn_matter_view.gd::clone_matches": "only with REALM_VERIFY_CLONE set, a developer's check",
}

PACKED = {"PackedByteArray": "int", "PackedInt32Array": "int", "PackedInt64Array": "int", "PackedFloat32Array": "float",
          "PackedFloat64Array": "float", "PackedStringArray": "String", "PackedVector2Array": "Vector2",
          "PackedVector3Array": "Vector3", "PackedColorArray": "Color", "PackedVector4Array": "Vector4"}
V = "Variant"
COMPARE = {"==", "!=", "<", ">", "<=", ">="}
VARIANT_UTIL = {"abs", "clamp", "max", "min", "round", "floor", "ceil", "sign", "lerp", "snapped", "wrap"}

# Types: "int", "Array", "null", "Callable"...; ("gen", "Array" | "Dictionary", [types]); ("obj", Cls or engine class name);
# ("meta", the same or a builtin's name) for the class itself; ("meta-enum", name).


class World:
    def __init__(self, root, api):
        self.b = {c["name"]: c for c in api["builtin_classes"]}
        self.e = {c["name"]: c for c in api["classes"]}
        self.util = {u["name"]: u.get("return_type", "void") for u in api["utility_functions"]}
        self.util.update({"range": "Array", "len": "int", "load": "Resource", "preload": "Resource", "char": "String", "ord": "int",
                          "type_exists": "bool", "is_instance_of": "bool", "print_debug": "void", "Color8": "Color", "convert": V,
                          "dict_to_inst": "Object", "inst_to_dict": "Dictionary", "get_stack": "Array", "assert": "void"})
        self.singletons = {s["name"]: s["type"] for s in api["singletons"]}
        self.enums = {en["name"] for en in api["global_enums"]}
        self.enum_values = {v["name"] for en in api["global_enums"] for v in en["values"]}
        self.ops = defaultdict(dict)
        for c in api["builtin_classes"]:
            for o in c.get("operators", []):
                self.ops[(c["name"], o["name"])][o.get("right_type")] = o["return_type"]
        self.classes, self.by_path, self.errors = {}, {}, []
        self.methods, self.kids = defaultdict(list), defaultdict(list)
        self.births = []                              # (class, the function an object of it is made in)
        for d, dirs, files in os.walk(root):
            dirs[:] = [x for x in dirs if x not in (".godot", "addons")]
            for fn in files:
                if fn.endswith(".gd"):
                    p = os.path.join(d, fn)
                    rel = os.path.relpath(p, root).replace("\\", "/")
                    try:
                        with open(p, encoding="utf-8-sig") as fh:
                            c = Parser(rel, fh.read()).file()
                    except (SyntaxError, IndexError) as x:
                        self.errors.append("%s: %s" % (rel, x))
                        continue
                    self.by_path["res://" + rel] = c
                    if c.global_name:
                        self.classes[c.global_name] = c
        self.supers = {}
        for c in list(self.by_path.values()):
            self.index(c)

    def index(self, c):
        sup = self.super_of(c)
        if isinstance(sup, Cls):
            self.kids[sup].append(c)
        for f in c.funcs.values():
            self.methods[f.name].append(f)
        for i in c.inner.values():
            self.index(i)

    def super_of(self, c):
        if c not in self.supers:
            self.supers[c] = "Object"                 # while it is being worked out
            x = c.extends or "RefCounted"
            if x.startswith("path:"):
                self.supers[c] = self.by_path.get(x[5:], "Object")
            else:
                t = self.resolve(x, c.outer or c, skip=c)
                self.supers[c] = t[1] if isinstance(t, tuple) and t[0] == "obj" else "Object"
        return self.supers[c]

    def resolve(self, name, c, skip=None):
        """A written type as a type."""
        if name is None or isinstance(name, tuple) or name in (V, "void"):
            return V
        m = re.match(r"(Array|Dictionary)\[(.*)\]$", name)
        if m:
            parts, d, cur = [], 0, ""
            for ch in m[2]:
                d += (ch == "[") - (ch == "]")
                if ch == "," and d == 0:
                    parts.append(cur.strip())
                    cur = ""
                else:
                    cur += ch
            parts.append(cur.strip())
            return ("gen", m[1], [self.resolve(p, c) for p in parts])
        if name in self.b:
            return name
        if name in self.enums or name.startswith("Variant."):
            return "int"
        head, *rest = name.split(".")
        cur, s = None, c
        while s is not None and cur is None:
            cur = self.member_type(s, head, skip)
            s = s.outer
        if cur is None:
            if head in self.classes:
                cur = ("obj", self.classes[head])
            elif head in self.e:
                cur = ("obj", head)
            elif head in self.b:
                cur = "int"                           # Vector3.Axis
        for r in rest:
            if cur is None or cur == "int":
                return cur or V
            if isinstance(cur[1], Cls):
                cur = self.member_type(cur[1], r)
            else:
                cur = "int" if any(en["name"] == r for en in self.chain_enums(cur[1])) else None
        return cur or V

    def chain_enums(self, cn):
        while cn in self.e:
            yield from self.e[cn].get("enums", [])
            cn = self.e[cn].get("inherits")

    def member_type(self, c, name, skip=None):
        seen = set()
        while isinstance(c, Cls) and c not in seen:
            seen.add(c)
            if name in c.inner:
                return ("obj", c.inner[name])
            if name in c.enums:
                return "int"
            if name in c.consts:
                m = self.meta(c.consts[name][4], c, name)
                if m is not None:
                    return ("obj", m)
            if c is skip:
                return None
            c = self.super_of(c)
        if isinstance(c, str) and any(en["name"] == name for en in self.chain_enums(c)):
            return "int"
        return None

    def meta(self, e, c, own=None):
        """The class an expression names: a preload, a class's name, a const that stands for one."""
        if e is None:
            return None
        if e[0] == "as":
            return self.meta(e[1], c, own)
        if e[0] == "call" and e[1][0] == "id" and e[1][1] in ("preload", "load") and e[2] and e[2][0][0] == "lit":
            p = e[2][0][2].strip("&\"'")
            if not p.startswith("res://"):
                p = "res://" + os.path.normpath(os.path.dirname(c.path) + "/" + p).replace("\\", "/")
            return self.by_path.get(p)
        parts, x = [], e
        while x[0] == "attr":
            parts.append(x[2])
            x = x[1]
        if x[0] != "id" or (x[1] == own and not parts):
            return None
        parts.append(x[1])
        if x[1] in self.b:
            return None
        t = self.resolve(".".join(reversed(parts)), c)
        return t[1] if isinstance(t, tuple) and t[0] == "obj" else None


class Walk:
    """One function: the types of its locals, its open operators, what it calls."""

    def __init__(self, w, f, outer_scopes=None, outer_lambdas=None):
        self.w, self.f, self.c = w, f, f.cls
        self.scopes = list(outer_scopes or []) + [{}]
        self.found, self.calls, self.loose, self.entries, self.asks = [], [], [], [], []
        self.lambdas = dict(outer_lambdas or {})
        self.busy = set()
        for name, typ, default in f.params:
            self.scopes[-1][name] = self.type(default) if isinstance(typ, tuple) else w.resolve(typ, self.c)
        self.block(f.body)

    def reads_back(self, t, name, line):
        """Notes a question to the renderer: `name` on a value of type `t` (V: by its name, when no other class has it)."""
        w = self.w
        if t == V:
            owners = {c for c, ns in READS_BACK.items() if name in ns}
            if owners and not any(m["name"] == name for cn, c in w.e.items() if cn not in owners for m in c.get("methods", [])) \
                    and not any(m["name"] == name for c in w.b.values() for m in c.get("methods", [])) and name not in w.methods:
                self.asks.append((line, name))
            return
        cn = self.find_func(t[1], name) if isinstance(t, tuple) and t[0] == "obj" else None
        if cn == "RenderingServer" and re.match(r"(\w+_)?get(_|$)", name) and not RS_LOCAL.match(name):
            self.asks.append((line, "RenderingServer." + name))
        while isinstance(cn, str) and cn in w.e:
            if name in READS_BACK.get(cn, ()):
                self.asks.append((line, "%s.%s" % (cn, name.lstrip("="))))
                return
            cn = w.e[cn].get("inherits")

    # ---- names
    def look(self, name):
        for s in reversed(self.scopes):
            if name in s:
                return s[name]
        c = self.c
        while c is not None:
            t = self.member(c, name)
            if t is not None:
                return t
            c = c.outer
        return None

    def member(self, c, name):
        w, seen = self.w, set()
        while isinstance(c, Cls) and c not in seen:
            seen.add(c)
            s = c.vars.get(name) or c.consts.get(name)
            if s:
                if s[2]:
                    return w.resolve(s[2], c)
                if name in c.consts:
                    m = w.meta(s[4], c, name)
                    if m is not None:
                        return ("meta", m)
                    if s[4] is not None and s[4][0] == "dict":       # the compiler works out D.lo.x of a constant by itself
                        return ("const", c, s[4])
                if s[3] or name in c.consts:
                    return self.type_in(s[4], c, name)
                return V
            if name in c.enum_values:
                return "int"
            if name in c.enums:
                return ("meta-enum", name)
            if name in c.inner:
                return ("meta", c.inner[name])
            if name in c.funcs:
                return "Callable"
            if name in c.signals:
                return "Signal"
            c = w.super_of(c)
        return self.engine_member(c, name) if isinstance(c, str) else None

    def engine_member(self, cn, name):
        w = self.w
        while cn in w.e:
            k = w.e[cn]
            for p in k.get("properties", []):
                if p["name"] == name:
                    for m in k.get("methods", []):
                        if m["name"] == p.get("getter"):
                            return self.api_type(m.get("return_value", {}).get("type"))
                    return self.api_type(p["type"])
            for en in k.get("enums", []):
                if any(v["name"] == name for v in en["values"]):
                    return "int"
                if en["name"] == name:
                    return ("meta-enum", name)
            if any(x["name"] == name for x in k.get("constants", [])):
                return "int"
            if any(x["name"] == name for x in k.get("methods", [])):
                return "Callable"
            if any(x["name"] == name for x in k.get("signals", [])):
                return "Signal"
            cn = k.get("inherits")
        return None

    def api_type(self, t):
        if t is None or t == "void":
            return "void"
        if t.startswith(("enum::", "bitfield::")):
            return "int"
        if t.startswith("typedarray::"):
            return ("gen", "Array", [self.api_type(t[12:].split(":")[-1])])
        if t.startswith("typeddictionary::"):
            return ("gen", "Dictionary", [self.api_type(x) for x in t[17:].split(";")])
        if t.endswith("*"):
            return "int"
        t = t.split(",")[0]
        return t if t in self.w.b or t == V else ("obj", t)

    def type_in(self, e, c, name):
        """A member's initialiser, in its own class: only its type; nothing in it is this function's."""
        if e is None or (c, name) in self.busy:
            return V
        self.busy.add((c, name))
        keep = self.c, self.scopes, self.found, self.calls, self.loose, self.entries, self.asks
        self.c, self.scopes, self.found, self.calls, self.loose, self.entries, self.asks = c, [{}], [], [], [], [], []
        try:
            return self.type(e)
        finally:
            self.c, self.scopes, self.found, self.calls, self.loose, self.entries, self.asks = keep
            self.busy.discard((c, name))

    # ---- statements
    def block(self, b):
        self.scopes.append({})
        for s in b:
            self.stmt(s)
        self.scopes.pop()

    def stmt(self, s):
        k = s[0]
        if k == "var":
            t = self.type(s[4]) if s[4] is not None else V
            if s[4] is not None and s[4][0] == "lambda":
                self.lambdas[s[1]] = s[4][1]
            self.scopes[-1][s[1]] = self.w.resolve(s[2], self.c) if s[2] else (t if s[3] else V)
        elif k == "assign":
            n = len(self.asks)
            a = self.type(s[2])
            if not s[1] and s[2][0] == "attr" and len(self.asks) > n:      # mm.buffer = x writes
                self.asks.pop()
            b = self.type(s[3])
            if s[1]:
                self.op(s[1] + "=", a, b, s[4])
        elif k in ("if", "while"):
            self.type(s[1])
            self.block(s[2])
            if s[3]:
                self.block(s[3])
        elif k == "for":
            t = self.type(s[3])
            self.scopes.append({s[1]: self.w.resolve(s[2], self.c) if s[2] else self.item(t, s[3])})
            self.block(s[4])
            self.scopes.pop()
        elif k == "match":
            if self.type(s[1]) == V:
                self.found.append((s[3], "match"))
            for pats, binds, guard, body in s[2]:
                for p in pats:
                    self.type(p)
                    if self.named(p):
                        self.found.append((s[3], "match on a name"))
                self.scopes.append({b: V for b in binds})
                if guard:
                    self.type(guard)
                self.block(body)
                self.scopes.pop()
        elif k in ("expr", "return") and s[1] is not None:
            self.type(s[1])

    @staticmethod
    def named(p):
        """A pattern that is neither a plain literal nor a binding nor `_`: the compiler keeps the type of its value in a
        temporary of no type and compares with that (gdscript_compiler.cpp, PT_EXPRESSION), whatever is matched."""
        return p[0] not in ("lit", "bind", "any") and not (p[0] == "id" and p[1] == "_")

    def item(self, t, e):
        if e[0] == "call" and e[1][0] == "id" and e[1][1] == "range":
            return "int"
        if isinstance(t, tuple) and t[0] == "gen":
            return t[2][0]
        return PACKED.get(t) or {"int": "int", "float": "float", "String": "String", "Vector2i": "int", "Vector3i": "int",
                                 "Vector2": "float", "Vector3": "float"}.get(t, V)

    def builtin(self, t):
        """The compiler's HAS_BUILTIN_TYPE: anything it knows that is not an object. (null is one: NIL.)"""
        return t[0] in ("gen", "const", "meta-enum") if isinstance(t, tuple) else t in self.w.b or t == "null"

    def op(self, what, a, b, line):
        """GDScriptByteCodeGenerator::write_binary_operator: which operators get the cached, racing opcode."""
        if not (self.builtin(a) and self.builtin(b)):
            self.found.append((line, what + ("" if a == V or b == V else " object")))
        elif what in ("/", "%", "/=", "%="):                 # typed, but whole numbers may be divided by zero: not the checked opcode
            v2 = ("Vector2i", "Vector3i", "Vector4i")
            if a == "int" and (b == "int" or what[0] == "%") or a in v2 and b in ("int", a):
                self.found.append((line, what + " whole"))

    # ---- expressions
    def type(self, e):
        k, w = e[0], self.w
        if k == "lit":
            return ("obj", "Node") if e[1] == "Node" else e[1]
        if k == "id":
            return self.name_type(e[1])
        if k == "attr":
            t = self.type(e[1])
            if e[2] == "buffer" and isinstance(t, tuple) and t[0] == "obj":
                self.reads_back(t, "=buffer", 0)
            return self.attr(t, e[2])
        if k == "index":
            t = self.type(e[1])
            self.type(e[2])
            if isinstance(t, tuple) and t[0] == "const":
                return self.entry(t, e[2][2].strip("&\"'")) if e[2][0] == "lit" else V
            if isinstance(t, tuple):
                return t[2][-1] if t[0] == "gen" else V
            if t in PACKED:
                return PACKED[t]
            return w.b[t].get("indexing_return_type", V) if t in w.b and t not in ("Array", "Dictionary") else V
        if k == "call":
            return self.call(e)
        if k == "bin":
            a, b = self.type(e[2]), self.type(e[3])
            if e[1] in ("and", "or"):
                return "bool"
            self.op(e[1], a, b, e[4])
            return "bool" if e[1] in COMPARE or e[1] == "in" else self.result(a, e[1], b)
        if k == "un":
            a = self.type(e[2])
            self.op(e[1], a, "int", e[3])
            return "bool" if e[1] == "not" else a
        if k == "tern":
            a, _, b = self.type(e[1]), self.type(e[2]), self.type(e[3])
            if a == b:
                return a
            if isinstance(a, tuple) and isinstance(b, tuple) and a[0] == b[0] == "obj":
                return ("obj", "Object")
            if "null" in (a, b):
                o = b if a == "null" else a
                return o if isinstance(o, tuple) and o[0] == "obj" else V
            return V
        if k == "as":
            self.type(e[1])
            return w.resolve(e[2], self.c)
        if k == "is":
            self.type(e[1])
            return "bool"
        if k == "lambda":
            f = e[1]
            if f.cls is None:
                f.cls, f.outer, f.name = self.c, self.f, "%s:lambda@%d" % (self.f.name, f.line)
                f.walk = Walk(w, f, self.scopes, self.lambdas)
            self.calls.append(f)
            return "Callable"
        if k == "array":
            for x in e[1]:
                self.type(x)
            return "Array"
        if k == "dict":
            for a, b in e[1]:
                self.type(a)
                self.type(b)
            return "Dictionary"
        if k == "await":
            t = self.type(e[1])
            return V if t == "Signal" else t
        raise ValueError(k)

    def name_type(self, n):
        w = self.w
        if n == "self":
            return ("obj", self.c)
        t = self.look(n)
        if t is not None:
            return t
        if n in w.classes:
            return ("meta", w.classes[n])
        if n in w.singletons:
            return ("obj", w.singletons[n])
        if n in w.e or n in w.b:
            return ("meta", n)
        if n in w.enum_values:
            return "int"
        return ("meta-enum", n) if n in w.enums else V

    def result(self, a, op, b):
        if a == V or b == V:
            return V
        a, b = [x[1] if isinstance(x, tuple) and x[0] == "gen" else "Dictionary" if isinstance(x, tuple) and x[0] == "const" else x for x in (a, b)]
        if a == "String" and op == "%":
            return "String"
        if isinstance(a, tuple) or isinstance(b, tuple):
            return V
        return self.w.ops.get((a, op), {}).get(b, V)

    def entry(self, t, key):
        """What a constant dictionary holds under a literal key."""
        for k, v in t[2][1]:
            if k[0] == "lit" and k[2].strip("&\"'") == key:
                return ("const", t[1], v) if v[0] == "dict" else self.type_in(v, t[1], (id(v), key))
        return V

    def attr(self, t, name):
        w = self.w
        if isinstance(t, tuple) and t[0] == "const":
            return self.entry(t, name)
        if isinstance(t, tuple):
            if t[0] == "meta-enum":
                return "int"
            if t[0] in ("obj", "meta"):
                if isinstance(t[1], Cls):
                    return self.member(t[1], name) or V
                if t[1] in w.b:
                    for x in w.b[t[1]].get("constants", []):
                        if x["name"] == name:
                            return x["type"]
                    return "int" if any(v["name"] == name for en in w.b[t[1]].get("enums", []) for v in en["values"]) else "Callable"
                return self.engine_member(t[1], name) or V
            t = t[1]
        if t in w.b and t != "Dictionary":
            for m in w.b[t].get("members", []):
                if m["name"] == name:
                    return m["type"]
            if any(m["name"] == name for m in w.b[t].get("methods", [])):
                return "Callable"
        return V

    # ---- calls
    def find_func(self, c, name):
        """The script function, or the engine class the search ends at."""
        seen = set()
        while isinstance(c, Cls) and c not in seen:
            seen.add(c)
            if name in c.funcs:
                return c.funcs[name]
            c = self.w.super_of(c)
        return c

    def ret(self, f, name):
        """What calling it gives; None when there is no such function. A script's is noted, with whoever overrides it."""
        w = self.w
        if isinstance(f, Func):
            self.calls.append(f)
            todo = list(w.kids.get(f.cls, []))
            while todo:
                k = todo.pop()
                if f.name in k.funcs:
                    self.calls.append(k.funcs[f.name])
                todo += w.kids.get(k, [])
            return ("void" if f.ret == "void" else w.resolve(f.ret, f.cls)) if f.ret else V
        while f in w.e:
            for m in w.e[f].get("methods", []):
                if m["name"] == name:
                    return self.api_type(m.get("return_value", {}).get("type"))
            f = w.e[f].get("inherits")
        return None

    def handed(self, e):
        """The function a callable expression names, or None."""
        while e[0] == "call" and e[1][0] == "attr" and e[1][2] in ("bind", "bindv", "unbind"):
            e = e[1][1]
        f = None
        if e[0] == "lambda":
            return e[1]
        if e[0] == "id":
            if e[1] in self.lambdas:
                return self.lambdas[e[1]]
            c = self.c
            while c is not None and not isinstance(f, Func):
                f = self.find_func(c, e[1])
                c = c.outer
        elif e[0] == "attr":
            t = self.type(e[1])
            if isinstance(t, tuple) and t[0] in ("obj", "meta") and isinstance(t[1], Cls):
                f = self.find_func(t[1], e[2])
            else:
                c = self.w.methods.get(e[2], [])
                f = c[0] if len(c) == 1 else None
        elif e[0] == "call" and e[1][0] == "id" and e[1][1] == "Callable" and len(e[2]) == 2 and e[2][1][0] == "lit":
            f = self.find_func(self.c, e[2][1][2].strip("&\"'"))
        return f if isinstance(f, Func) else None

    def by_word(self, args):
        """call("name", ...): the method a literal names."""
        if args and args[0][0] == "lit":
            self.loose.append((args[0][2].strip("&\"'"), None))
        elif args:                                          # call("_f_" + id): every method of the caller's folder whose name begins so
            e = args[0]
            while e[0] == "call" and e[1][0] == "id" and e[1][1] in ("StringName", "String") and e[2]:
                e = e[2][0]
            while e[0] == "bin" and e[1] == "+":
                e = e[2]
            here = os.path.dirname(self.c.path)
            word = e[2].strip("&\"'") if e[0] == "lit" and e is not args[0] and isinstance(e[2], str) else ""
            if word and here not in BUILT_NAMES_LEFT:
                self.calls += [f for n, fs in self.w.methods.items() if n.startswith(word) for f in fs if os.path.dirname(f.cls.path) == here]

    def call(self, e):
        fn, args, line = e[1], e[2], e[3]
        w = self.w
        ts = [self.type(a) for a in args]
        if fn[0] == "attr" and fn[2] in ("add_task", "add_group_task") and fn[1][0] == "id" and fn[1][1] == "WorkerThreadPool":
            self.entries.append((self.handed(args[0]), line, "group" if fn[2] == "add_group_task" else "task"))
            return "int"
        for a, t in zip(args, ts):                          # a method handed on as a value may be called from here
            if t == "Callable" and a[0] in ("id", "attr"):
                f = self.handed(a)
                if f is not None:
                    self.calls.append(f)
        if fn[0] == "id":
            return self.call_name(fn[1], args)
        if fn[0] != "attr":
            self.type(fn)
            return V
        name = fn[2]
        if fn[1][0] == "id" and fn[1][1] == "super":
            r = self.ret(self.find_func(w.super_of(self.c), name), name)
            return V if r is None else r
        t = self.type(fn[1])
        self.reads_back(t, name, line)
        if name in ("call", "callv", "call_deferred") and tuple(fn[1][:2]) != ("id", "emit_signal"):   # that word is a signal's
            self.by_word(args)
        if isinstance(t, tuple) and t[0] in ("obj", "meta"):
            if name == "new" and t[0] == "meta":
                f = self.find_func(t[1], "_init")
                if isinstance(t[1], Cls):
                    w.births.append((t[1], self.f))
                if isinstance(f, Func):
                    self.calls.append(f)
                return ("obj", t[1])
            if name == "start" and t == ("obj", "Thread") and args:
                self.entries.append((self.handed(args[0]), line, "thread"))
            if t[1] in w.b:
                return next((self.api_type(m.get("return_type")) for m in w.b[t[1]].get("methods", []) if m["name"] == name), V)
            r = self.ret(self.find_func(t[1], name), name)
            if r is None:
                self.loose.append((name, len(args)))
                return V
            return r
        if isinstance(t, tuple) and t[0] == "const":
            t = "Dictionary"
        if isinstance(t, tuple) and t[0] == "gen":
            if name in ("back", "front", "pop_back", "pop_front", "pop_at", "pick_random", "get", "get_or_add"):
                return V                              # the compiler gives these no type, typed list or not
            t = t[1]
        if t in w.b:
            for m in w.b[t].get("methods", []):
                if m["name"] == name:
                    return self.api_type(m.get("return_type"))
            if t != "Dictionary":
                return V
        self.loose.append((name, len(args)))
        return V

    def call_name(self, n, args):
        w = self.w
        if n == "super":
            r = self.ret(self.find_func(w.super_of(self.c), self.f.name), self.f.name)
            return V if r is None else r
        c = self.c
        while c is not None:
            r = self.ret(self.find_func(c, n), n)
            if r is not None:
                if n in ("call", "callv", "call_deferred"):
                    self.by_word(args)
                return r
            c = c.outer
        if n in w.b:
            return n
        if n in w.util:
            return V if n in VARIANT_UTIL else self.api_type(w.util[n])
        return V


def skipped(f):
    return any(s in "/" + f.cls.path for s in SKIP)


def takes(g, n):
    """Whether `g` can be called with n values (None: nobody counted them): a namesake that cannot is not who is meant."""
    return n is None or sum(1 for p in g.params if p[2] is None) - (1 if g.rest else 0) <= n and (g.rest or n <= len(g.params))


def label(f):
    return "%s::%s" % (f.cls.label(), re.sub(r"@\d+", "", f.name))


def scan(root, api_path):
    sys.setrecursionlimit(20000)
    with open(api_path, encoding="utf-8") as fh:
        api = json.load(fh)
    with open(EXTENSIONS, encoding="utf-8") as fh:
        api["classes"] = api["classes"] + json.load(fh)["classes"]
    w = World(root, api)
    walks, todo, blind, starts = {}, [], [], []

    def walk(f):
        if f not in walks:
            walks[f] = f.walk if f.outer is not None else Walk(w, f)
        return walks[f]

    for fs in list(w.methods.values()):
        for f in fs:
            stack = [] if skipped(f) else [f]
            seen_l = set()
            while stack:                           # its lambdas start tasks too
                g = stack.pop()
                if g in seen_l:
                    continue
                seen_l.add(g)
                x = walk(g)
                stack += [h for h in x.calls if h.outer is not None]
                for h, line, kind in x.entries:
                    if h is None:
                        blind.append("%s:%d" % (f.cls.path, line))
                    else:
                        todo.append(h)
                        starts.append((h, f.cls.path, line, kind))
    n_entries, reached = len(set(todo)), {}

    def next_of(f):
        x = walk(f)
        out = list(x.calls)
        for n, given in x.loose:
            c = [g for g in w.methods.get(n, []) if not skipped(g) and takes(g, given)]
            out += c if 0 < len(c) <= FEW else []
        return out

    def cold():
        """Every place a task starts, with the whole-number / and % its first run may meet: [kind, path, line, function, how many, mark]."""
        rows = []
        for h, path, line, kind in starts:
            seen, more, ops = set(), [h], set()
            while more:
                f = more.pop()
                if f in seen or skipped(f):
                    continue
                seen.add(f)
                ops |= {(f.cls.path, x[0]) for x in walk(f).found if x[1].endswith(" whole")}
                more += next_of(f)
            with open(os.path.join(root, path), encoding="utf-8-sig") as fh:
                src = fh.read().split("\n")
            m = next((m for m in (re.search(r"#\s*op_lint: warmed (.+)", t) for t in src[max(line - 2, 0):line]) if m), None)
            rows.append([kind, path, line, label(h), len(ops), m[1].strip() if m else ""])
        return sorted(rows, key=lambda r: (bool(r[5]), {"group": 0, "task": 1, "thread": 2}[r[0]], -r[4], r[1], r[2]))

    w.cold = cold
    for f in list(todo):                             # j.run of a Job may be a run() of any job made from it
        kids = list(w.kids.get(f.cls, []))
        while kids:
            k = kids.pop()
            if f.name in k.funcs:
                todo.append(k.funcs[f.name])
            kids += w.kids.get(k, [])
    todo = [(f, "task") for f in todo]
    starters = list(todo)
    while todo:
        f, why = todo.pop(0)
        if f in reached or skipped(f):
            continue
        reached[f] = why
        x = walk(f)
        me = label(f)
        todo += [(g, me) for g in x.calls]
        for n, given in x.loose:
            c = [g for g in w.methods.get(n, []) if not skipped(g) and takes(g, given)]
            if 0 < len(c) <= FEW:
                todo += [(g, me + " (by its name alone)") for g in c]
    # Questions to the renderer: [path, line, function, what, who runs it]. A name that a builtin or an engine class has too
    # (merge, bake) leads nowhere here: a crash needs only a doubt to be typed away, this needs the call to be real.
    theirs = {m["name"] for c in list(w.b.values()) + list(w.e.values()) for m in c.get("methods", [])}
    sure, todo, w.asks = {}, starters, []
    while todo:
        f, why = todo.pop(0)
        if f in sure or skipped(f):
            continue
        sure[f] = why
        x = walk(f)
        todo += [(g, label(f)) for g in x.calls]
        for n, given in x.loose:
            c = [g for g in w.methods.get(n, []) if not skipped(g) and takes(g, given)]
            if 0 < len(c) <= FEW and n not in theirs:
                todo += [(g, label(f) + " (by its name alone)") for g in c]
    for f in sure:
        if label(f) not in ANSWERED:
            w.asks += [[f.cls.path, line, label(f), what, sure[f]] for line, what in set(walk(f).asks)]
    w.asks.sort(key=str)
    hits = defaultdict(list)
    for f in reached:
        for h in walk(f).found:
            hits[label(f)].append((f.cls.path, h[0], h[1], reached[f]))
    return w, hits, reached, n_entries, blind


def unclaimed(root):
    """Tasks whose id is thrown away, tools included. Nobody can wait for them: the pool frees them when the engine shuts down,
    and the task's function then locks the mutex of a script that is gone already (exit 139 after the last line)."""
    out = []
    for d, _, files in os.walk(root):
        rel = os.path.relpath(d, root).replace(os.sep, "/") + "/"
        if "/tests/" in "/" + rel or "/addons/" in "/" + rel or rel.startswith(".godot"):
            continue
        for f in sorted(files):
            if f.endswith(".gd"):
                with open(os.path.join(d, f), encoding="utf-8-sig") as fh:
                    for i, line in enumerate(fh, 1):
                        if re.match(r"\s*WorkerThreadPool\.add_(group_)?task\(", line):
                            out.append("%s%s:%d" % ("" if rel == "./" else rel, f, i))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=os.path.join(ROOT, "game"))
    ap.add_argument("--api", default=os.path.join(ROOT, "gdx", "extension_api.json"))
    ap.add_argument("--baseline", default=BASE)
    ap.add_argument("--list", nargs="?", const="", default=None)
    ap.add_argument("--why", metavar="PART", help="how a worker comes to the functions whose name holds PART")
    ap.add_argument("--files", action="store_true")
    ap.add_argument("--whole", action="store_true", help="list / and %% of whole numbers too")
    ap.add_argument("--cold", action="store_true", help="the places that start a task whose first run nobody warmed")
    ap.add_argument("--update", action="store_true")
    ap.add_argument("--first", action="store_true", help="write a first baseline")
    a = ap.parse_args()
    w, hits, reached, n_entries, blind = scan(a.root, a.api)
    whole = sum(1 for v in hits.values() for h in v if h[2].endswith(" whole"))
    if not a.whole:                                  # / and % of whole numbers: only told
        hits = {k: [h for h in v if not h[2].endswith(" whole")] for k, v in hits.items()}
    now = {k: len(v) for k, v in sorted(hits.items()) if v}
    total = sum(now.values())
    print("op_lint: %d worker entries, %d functions reached, %d open operators in %d of them (and %d whole-number / and %%)" % (
        n_entries, len(reached), total, len(now), whole))
    for x in w.errors:
        print("op_lint: NOT READ %s" % x)
    for x in sorted(set(blind)):
        print("op_lint: a task whose function I cannot name: %s" % x)
    if a.cold:
        rows = [r for r in w.cold() if r[4]]
        left = [r for r in rows if not r[5]]
        print("op_lint: %d places start a task that meets whole-number / or %% on its first run; %d of them are not warmed (%d are group tasks: all threads at the same line at once)" % (
            len(rows), len(left), sum(1 for r in left if r[0] == "group")))
        for r in rows:
            print("%-6s %4d  %s:%d  %s%s" % (r[0], r[4], r[1], r[2], r[3], "   warmed " + r[5] if r[5] else ""))
        return 0
    if a.why:
        by = {label(f): v for f, v in reached.items()}
        for k in sorted(k for k in by if a.why in k):
            print(k)
            while by.get(k, "task") != "task":
                print("    <- %s" % by[k])
                k = by[k].replace(" (by its name alone)", "")
        return 0
    if a.files:
        by = defaultdict(int)
        for v in hits.values():
            for h in v:
                by[h[0]] += 1
        for k in sorted(by, key=lambda k: (-by[k], k)):
            print("%5d  %s" % (by[k], k))
        return 0
    if a.list is not None:
        for k in sorted(hits, key=lambda k: (-len(hits[k]), k)):
            if a.list in k and hits[k]:
                print("%4d  %s   <- %s" % (len(hits[k]), k, hits[k][0][3]))
                for h in sorted(hits[k]) if a.list else []:
                    print("        %s:%d  %s" % h[:3])
        return 0
    base = {}
    if os.path.exists(a.baseline):
        with open(a.baseline, encoding="utf-8") as fh:
            base = json.load(fh)["functions"]
    worse = [(k, base.get(k, 0), n) for k, n in now.items() if n > base.get(k, 0)]
    if a.first or (a.update and not worse):
        with open(a.baseline, "w", encoding="utf-8", newline="\n") as fh:
            json.dump({"total": total, "functions": now}, fh, indent=1, sort_keys=True)
            fh.write("\n")
        print("op_lint: baseline written, %d" % total)
        return 0
    for k, b, n in worse:
        print("op_lint: MORE  %s: %d, was %d" % (k, n, b))
        for h in sorted(hits[k])[:12]:
            print("            %s:%d  %s" % h[:3])
    lost = unclaimed(a.root)
    for x in lost:
        print("op_lint: UNCLAIMED %s: keep the task's id and wait for it before the game ends" % x)
    for path, line, me, what, why in w.asks:
        print("op_lint: READS BACK  %s:%d  %s in %s   <- %s: only the main thread answers that; a worker must not ask" % (path, line, what, me, why))
    bare = static_lint.unlocked(a.root, reached)
    for x in bare:
        print("op_lint: NO LOCK %s before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)" % x)
    open_to_all, unread = member_lint.check(a.root, w, reached, w.births)
    if unread:
        print("op_lint: %d writes to an object's lists by workers that nobody has read yet (\"unread\" in tools/op_lint/members.json)" % unread)
    for x in open_to_all:
        print("op_lint: SHARED  %s: a worker changes it without a lock (the head of tools/op_lint/member_lint.py)" % x)
    kept = lambda_lint.check(a.root, a.api)
    for x in kept:
        print("op_lint: OUTLIVES %s: give a method's name (the head of tools/op_lint/lambda_lint.py)" % x)
    if worse or lost or bare or open_to_all or kept or w.asks or any(not any(k in "/" + x for k in SKIP) for x in w.errors):
        print("op_lint: FAIL. The head of tools/op_lint/op_lint.py says why, and what to write instead.")
        return 1
    print("op_lint: ok (baseline %d)" % sum(base.values()))
    return 0


if __name__ == "__main__":
    sys.exit(main())
