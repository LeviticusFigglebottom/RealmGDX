#!/usr/bin/env python3
"""StringName order lint: finds sorts and comparisons that order StringName values.

Godot 4.8-beta5 orders two StringNames by the address of their interned data, not by text
(measured: docs/slice/determinism/README.md). `Array.sort()`, `sort_custom(func(a, b): return a < b)`,
`bsearch()` and `Dictionary.sort()` on StringNames therefore give an order that depends on which code
interned each name first: it can differ between runs, tools and platforms. Ordering on `String(x)`
is the cure.

    python3 -I -B tools/determinism_lint/stringname_order_lint.py check
    python3 -I -B tools/determinism_lint/stringname_order_lint.py report [--all] [--out FILE]
    python3 -I -B tools/determinism_lint/stringname_order_lint.py shrink

The scanner is a light type inference over each GDScript file (game/, tests excluded):
  - declared types (`var x: Array[StringName]`, parameters, `for k: StringName in`), function return
    types indexed over all of game/, `&"..."` and `StringName(...)` literals, `.keys()` of
    dictionaries whose key type it can see (typed `Dictionary[StringName, T]`, `d[k] = ...` with a
    StringName `k`, `{&"a": ...}` literals), and the element type of untyped arrays from their
    `append`/`push_back` calls;
  - for `sort_custom`, the comparator's `<`/`>` operands (lambda or named method): an operand wrapped
    in `String(...)`/`str(...)` or numeric is safe.

Verdicts: `stringname` (the sort orders StringNames: a finding), `safe` (String or number), `unknown`
(the scanner could not tell; `report --all` lists them). Only `stringname` sites count against the
baseline: S01 error when a file gains one, S02 info when one went (run shrink).
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASELINE = Path(__file__).resolve().parent / "stringname_baseline.json"
SKIP_DIRS = {".godot", "bin", "results", ".git", "__pycache__", "addons"}

SN, S, NUM, UNK = "SN", "S", "NUM", "?"

FUNC_RE = re.compile(r"^(\s*)(?:static\s+)?func\s+(\w+)\s*\((.*?)\)\s*(?:->\s*([\w\[\], .]+?))?\s*:")
CLASS_NAME_RE = re.compile(r"^class_name\s+(\w+)")
VAR_RE = re.compile(r"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?(?:var|const)\s+(\w+)\s*(?::\s*([\w\[\], .]+?))?\s*(:?=)\s*(.*)$")
VAR_DECL_RE = re.compile(r"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?var\s+(\w+)\s*:\s*([\w\[\], .]+?)\s*$")
FOR_RE = re.compile(r"^\s*for\s+(\w+)\s*(?::\s*([\w\[\], .]+?))?\s+in\s+(.+?):\s*$")
SORT_RE = re.compile(r"((?:[\w.]|\[[^\]]*\]|\([^()]*\))+?)\s*\.\s*(sort|sort_custom|bsearch|bsearch_custom)\s*\(")
APPEND_RE = re.compile(r"\b(\w+)\s*\.\s*(?:append|push_back|push_front|insert\s*\(\s*[^,]+,)\s*\(?\s*(.+?)\s*\)\s*$")
APPEND_ARRAY_RE = re.compile(r"\b(\w+)\s*\.\s*append_array\s*\(\s*(.+?)\s*\)\s*$")
DICT_SET_RE = re.compile(r"\b(\w+)\s*\[(.+?)\]\s*=[^=]")
DICT_LIT_KEY_RE = re.compile(r"[{,]\s*(&?STR)\s*:")
STR_FUNCS = ("String(", "str(", "STR", "String.num", "String.chr", ".to_lower()", ".to_upper()", ".capitalize()",
             ".strip_edges(", ".substr(", ".left(", ".right(", ".get_basename()", ".get_file()", ".replace(",
             ".trim_suffix(", ".trim_prefix(", ".join(", ".to_snake_case()", ".to_pascal_case()", "%")
NUM_HINTS = re.compile(r"^(?:-?\d[\d_.e]*|int\(|float\(|absi?\(|absf\(|len\(|clamp[if]?\(|min[if]?\(|max[if]?\(|"
                       r"roundi?\(|floori?\(|ceili?\(|hash\(|randi|randf|true|false|bool\()")
NUM_SUFFIX = re.compile(r"\.(size|length|hash|count|find|rfind|x|y|z|w|distance_to|distance_squared_to|length_squared|"
                        r"get_instance_id|get_index|to_int|to_float|dot|angle_to|manhattan_distance|get_ticks_msec|"
                        r"get_ticks_usec|abs)\b(\((?:[^()]|\([^()]*\))*\))?$")


def is_test(rel: str) -> bool:
    parts = rel.split("/")
    return "tests" in parts or parts[-1].startswith("test_")


def mask(line: str, keep: bool = False) -> str:
    """Comments removed; "..." -> STR, &"..." -> &STR, ^"..." -> ^STR. With keep, a string that is one word
    becomes STR_word, so dictionary fields like st["items"] stay recognisable."""
    if '"' not in line and "'" not in line:
        h = line.find("#")
        return line if h < 0 else line[:h]
    out, i, n = [], 0, len(line)
    while i < n:
        ch = line[i]
        if ch == "#":
            break
        if ch in "\"'":
            q = ch
            triple = line[i:i + 3] == q * 3
            end = i + (3 if triple else 1)
            while end < n:
                if line[end] == "\\":
                    end += 2
                    continue
                if (triple and line[end:end + 3] == q * 3) or (not triple and line[end] == q):
                    end += 3 if triple else 1
                    break
                end += 1
            word = line[i + 1:end - 1]
            out.append("STR_" + word if keep and re.fullmatch(r"\w+", word) else "STR")
            i = end
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def norm_type(t: str | None) -> str:
    """GDScript type annotation -> SN | S | NUM | Array[X] | Dict[K] | ?"""
    if not t:
        return UNK
    t = t.replace(" ", "")
    if t == "StringName":
        return SN
    if t == "String":
        return S
    if t in ("int", "float", "bool"):
        return NUM
    if t == "PackedStringArray":
        return "Array[S]"
    if t.startswith("Packed") and t.endswith("Array"):
        return "Array[NUM]"
    m = re.fullmatch(r"Array\[(\w+)\]", t)
    if m:
        return f"Array[{norm_type(m.group(1))}]"
    m = re.fullmatch(r"Dictionary\[(\w+),\w+(?:\[.*\])?\]", t)
    if m:
        return f"Dict[{norm_type(m.group(1))}]"
    if t == "Array":
        return "Array[?]"
    if t == "Dictionary":
        return "Dict[?]"
    return UNK


def elem_of(t: str) -> str:
    m = re.fullmatch(r"(?:Array|Dict)\[(.+)\]", t)
    return m.group(1) if m else UNK


def split_args(s: str) -> list[str]:
    out, depth, cur = [], 0, []
    for ch in s:
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        if ch == "," and depth == 0:
            out.append("".join(cur).strip())
            cur = []
        else:
            cur.append(ch)
    if "".join(cur).strip():
        out.append("".join(cur).strip())
    return out


class FileInfo:
    def __init__(self, rel: str, text: str):
        self.rel = rel
        self.raw = text.splitlines()
        self.lines = [mask(l) for l in self.raw]
        self.klines = [mask(l, keep=True) for l in self.raw]
        self.class_name = None
        for l in self.lines[:40]:
            m = CLASS_NAME_RE.match(l)
            if m:
                self.class_name = m.group(1)
                break
        # functions: name -> (start, end, params, ret)
        self.funcs: dict[str, tuple[int, int, str, str]] = {}
        starts = []
        for i, l in enumerate(self.lines):
            m = FUNC_RE.match(l)
            sig_end = i
            if not m and re.match(r"^\s*(?:static\s+)?func\s+\w+\s*\(", l):
                joined = l
                for j in range(i + 1, min(i + 20, len(self.lines))):
                    joined += " " + self.lines[j].strip()
                    m = FUNC_RE.match(joined)
                    if m:
                        sig_end = j
                        break
            if m and l.lstrip().startswith(("func", "static")):
                starts.append((i, len(m.group(1)), m.group(2), m.group(3), m.group(4), sig_end))
        for k, (i, ind, name, params, ret, sig_end) in enumerate(starts):
            end = len(self.lines)
            for j in range(sig_end + 1, len(self.lines)):
                s = self.lines[j]
                if s.strip() and (len(s) - len(s.lstrip())) <= ind:
                    end = j
                    break
            self.funcs.setdefault(name, (i, end, params, norm_type(ret)))

    def top_lines(self):
        if not hasattr(self, "_top"):
            inside = set()
            for (a, b, _, _) in self.funcs.values():
                inside.update(range(a, b))
            self._top = [l for i, l in enumerate(self.lines) if i not in inside]
        return self._top

    def func_at(self, idx: int):
        best = None
        for name, (a, b, params, ret) in self.funcs.items():
            if a <= idx < b and (best is None or a > best[1]):
                best = (name, a, b, params, ret)
        return best


class Index:
    """Return types of functions and types of class members over all scanned files."""

    def __init__(self, files: list[FileInfo]):
        self.ret: dict[str, set[str]] = {}
        self.qret: dict[str, str] = {}
        self.member: dict[str, set[str]] = {}
        self.by_class: dict[str, FileInfo] = {}
        self.member_files: dict[str, list] = {}
        self._scopes: dict[tuple[str, str], "Scope"] = {}
        self._retkey: dict[tuple[str, str], str] = {}
        self._busy: set = set()
        for f in files:
            if f.class_name:
                self.by_class[f.class_name] = f
            for name, (_, _, _, ret) in f.funcs.items():
                self.ret.setdefault(name, set()).add(ret)
                if f.class_name:
                    self.qret[f"{f.class_name}.{name}"] = ret
            for l in f.lines:
                if l.lstrip().startswith(("var ", "const ", "static var ", "@")):
                    m = VAR_RE.match(l) or VAR_DECL_RE.match(l)
                    if m and m.group(2):
                        self.member.setdefault(m.group(1), set()).add(norm_type(m.group(2)))
                    if m and l.startswith(("var ", "static var ", "@")):
                        self.member_files.setdefault(m.group(1), []).append(f)

    def scope(self, fi: "FileInfo", func) -> "Scope":
        key = (fi.rel, func[0] if func else "<top>")
        if key not in self._scopes:
            self._scopes[key] = Scope(fi, self, func)
        return self._scopes[key]

    def member_type(self, name: str) -> str:
        ms = self.member.get(name, set())
        return next(iter(ms)) if len(ms) == 1 else UNK

    def ret_key(self, fi: "FileInfo", name: str) -> str:
        """Key type of the Dictionary a function returns (from its `return x` lines)."""
        key = (fi.rel, name)
        if key in self._retkey:
            return self._retkey[key]
        if key in self._busy or name not in fi.funcs:
            return UNK
        self._busy.add(key)
        a, b, params, _ = fi.funcs[name]
        sc = self.scope(fi, (name, a, b, params, fi.funcs[name][3]))
        kinds = set()
        for l in fi.lines[a + 1:b]:
            m = re.match(r"^\s*return\s+(\w+)\s*$", l)
            if m:
                kinds.add(sc.key_type(m.group(1)))
            elif re.match(r"^\s*return\s+\{", l):
                kinds.add(elem_of(sc.expr(l.strip()[7:])) if l.strip().endswith("}") else UNK)
        self._busy.discard(key)
        k = SN if SN in kinds else (next(iter(kinds)) if len(kinds) == 1 else UNK)
        self._retkey[key] = k
        return k

    def resolve_func(self, fi: "FileInfo", qual: str, name: str):
        """(FileInfo, name) for a call target, or None."""
        if not qual or qual == "self":
            if name in fi.funcs:
                return fi, name
            return None
        f = self.by_class.get(qual)
        if f and name in f.funcs:
            return f, name
        return None

    def call(self, qual: str, name: str) -> str:
        if qual and f"{qual}.{name}" in self.qret:
            return self.qret[f"{qual}.{name}"]
        r = self.ret.get(name, set())
        return next(iter(r)) if len(r) == 1 else UNK


BASE_SUB = r"((?:\w+|\(\s*[^()]*?\s+as\s+\w+\s*\))(?:\s*\[[^\[\]]*\])*)"
SUB_SET_RE = re.compile(BASE_SUB + r"\s*\[([^\[\]]+)\]\s*=(?!=)")
SUB_APPEND_RE = re.compile(BASE_SUB + r"\s*\.\s*(?:append|push_back|push_front)\s*\((.+)\)\s*$")


def plain(e: str) -> str:
    return re.sub(r"STR_\w+", "STR", e)


def container_name(fi: "FileInfo", func, base: str, depth: int = 0) -> str:
    """The field or member a container expression stands for: st["items"] -> items, a local alias of it -> items."""
    base = base.strip()
    m = re.fullmatch(r"\(\s*(.*?)\s+as\s+\w+\s*\)", base)
    if m:
        base = m.group(1).strip()
    base = re.sub(r"\s+as\s+\w+$", "", base).strip()
    m = re.search(r"\[\s*STR_(\w+)\s*\]$", base) or re.search(r"\.get\(\s*STR_(\w+)\s*(?:,.*)?\)$", base)
    if m:
        return m.group(1)
    m = re.fullmatch(r"(?:\w+\.)*(\w+)(?:\.duplicate\(\w*\))?", base)
    if not m:
        return ""
    name = m.group(1)
    if "." in base.replace(".duplicate", "") or depth > 4 or func is None:
        return name
    for j in range(func[2] - 1, func[1], -1):
        d = re.match(r"^\s*var\s+" + re.escape(name) + r"\b[^=]*?:?=\s*(.+?)\s*$", fi.klines[j])
        if d:
            rhs = re.sub(r"\s+as\s+\w+(\[\w+\])?$", "", d.group(1)).strip()
            k = re.fullmatch(r"(.+?)\.(?:keys|values)\(\)", rhs)
            if k:
                return container_name(fi, func, k.group(1), depth + 1)
            if rhs.startswith(("[", "{")) or rhs.endswith(")") and not re.search(r"\]\s*\)?$|\.get\(", rhs):
                return name  # a fresh container: it is its own name
            return container_name(fi, func, rhs, depth + 1) or name
    return name


def file_facts(fi: "FileInfo", idx: "Index") -> tuple[dict, dict]:
    """(keys, elems): types put into each named container anywhere in the file, by subscript or append."""
    if hasattr(fi, "_facts"):
        return fi._facts
    keys: dict[str, set[str]] = {}
    elems: dict[str, set[str]] = {}
    for name, (a, b, params, ret) in fi.funcs.items():
        func = (name, a, b, params, ret)
        sc = None
        for j in range(a + 1, b):
            l = fi.klines[j]
            for m in SUB_SET_RE.finditer(l):
                cn = container_name(fi, func, m.group(1))
                if cn:
                    sc = sc or idx.scope(fi, func)
                    keys.setdefault(cn, set()).add(sc.at(j).expr(plain(m.group(2))))
            m = SUB_APPEND_RE.search(l)
            if m:
                cn = container_name(fi, func, m.group(1))
                if cn:
                    sc = sc or idx.scope(fi, func)
                    elems.setdefault(cn, set()).add(sc.at(j).expr(plain(m.group(2))))
    fi._facts = (keys, elems)
    return fi._facts


def verdict_of(ts: set[str]) -> str:
    if not ts:
        return UNK
    if SN in ts:
        return SN
    if UNK in ts or len(ts) > 1 and not ts <= {S, NUM}:
        return UNK
    if ts == {S, NUM}:
        return "S|NUM"  # mixed keys: Variant order sorts by type first, then value: still repeatable
    return S if ts == {S} else (NUM if ts == {NUM} else UNK)


class Scope:
    def __init__(self, fi: FileInfo, idx: Index, func):
        self.fi, self.idx = fi, idx
        self.types: dict[str, str] = {}
        self.elem: dict[str, set[str]] = {}
        self.keys: dict[str, set[str]] = {}
        lo, hi = (func[1], func[2]) if func else (0, len(fi.lines))
        body = fi.lines[lo:hi]
        # class-level declarations (top-level, outside any function), and facts on members anywhere in the file
        if not hasattr(fi, "_class_scope"):
            for l in fi.top_lines():
                self._decl(l)
            members = set(self.types)
            for l in fi.lines:
                for m in DICT_SET_RE.finditer(l):
                    if m.group(1) in members and "[" not in m.group(2):
                        k = re.fullmatch(r"&STR|StringName\(.*\)", m.group(2).strip())
                        if k:
                            self.keys.setdefault(m.group(1), set()).add(SN)
                m = APPEND_RE.search(l)
                if m and m.group(1) in members and re.fullmatch(r"&STR|StringName\(.*\)", m.group(2).strip()):
                    self.elem.setdefault(m.group(1), set()).add(SN)
            fi._class_scope = (dict(self.types), {k: set(v) for k, v in self.elem.items()},
                               {k: set(v) for k, v in self.keys.items()})
        else:
            t, e, k = fi._class_scope
            self.types = dict(t)
            self.elem = {a: set(b) for a, b in e.items()}
            self.keys = {a: set(b) for a, b in k.items()}
        if func:
            for p in split_args(func[3]):
                m = re.match(r"(\w+)\s*(?::\s*([\w\[\], .]+?))?\s*(?:[:=].*)?$", p)
                if m:
                    self.types[m.group(1)] = norm_type(m.group(2))
        self._base = dict(self.types)
        self._lo = lo
        self._body = body
        for _ in range(2):  # the second pass lets later facts (appends, key sets) reach earlier lines
            self.types = dict(self._base)
            for l in body:
                self._decl(l)
                self._facts(l)
        self._final = dict(self.types)

    def at(self, line_idx: int) -> "Scope":
        """This scope with variable types as declared up to line_idx (a name can be declared twice)."""
        upto = max(0, line_idx - self._lo + 1)
        start = getattr(self, "_at", -1)
        if start < 0 or upto < start:
            self.types = dict(self._base)
            start = 0
        for l in self._body[start:upto]:
            self._decl(l)
        self._at = max(upto, start)
        return self

    def _decl(self, l: str):
        m = VAR_RE.match(l)
        if m:
            name, ann, op, rhs = m.groups()
            t = norm_type(ann)
            if t in (UNK, "Array[?]", "Dict[?]"):
                rt = self.expr(rhs)
                if rt != UNK and (t == UNK or rt.startswith(t[:4])):
                    t = rt
            self.types[name] = t
            if rhs.strip().startswith("{"):
                for k in DICT_LIT_KEY_RE.findall(rhs):
                    self.keys.setdefault(name, set()).add(SN if k.startswith("&") else S)
            if rhs.strip().startswith("[") and not t.startswith("Array[") or t == "Array[?]":
                for e in split_args(rhs.strip()[1:-1]) if rhs.strip().endswith("]") else []:
                    self.elem.setdefault(name, set()).add(self.expr(e))
            return
        m = VAR_DECL_RE.match(l)
        if m:
            self.types.setdefault(m.group(1), norm_type(m.group(2)))
            return
        m = FOR_RE.match(l)
        if m:
            var, ann, it = m.groups()
            t = norm_type(ann)
            if t == UNK:
                it_t = self.expr(it)
                t = self.elem_type(it.strip(), it_t)
            self.types[var] = t

    def _facts(self, l: str):
        m = APPEND_RE.search(l)
        if m:
            self.elem.setdefault(m.group(1), set()).add(self.expr(m.group(2)))
        m = APPEND_ARRAY_RE.search(l)
        if m:
            src = m.group(2)
            self.elem.setdefault(m.group(1), set()).add(self.elem_type(src, self.expr(src)))
        for m in DICT_SET_RE.finditer(l):
            if "[" in m.group(2):
                continue
            self.keys.setdefault(m.group(1), set()).add(self.expr(m.group(2)))

    def elem_type(self, src: str, t: str) -> str:
        src = src.strip()
        if t.startswith("Array["):
            e = elem_of(t)
            if e != UNK:
                return e
        if t.startswith("Dict["):
            e = elem_of(t)
            if e != UNK:
                return e
        base = re.match(r"^(\w+)(?:\.duplicate\(\w*\))?$", src)
        if base:
            v = base.group(1)
            ks = self.elem.get(v) if not self.types.get(v, "").startswith("Dict") else self.keys.get(v)
            if ks:
                ks2 = ks - {UNK}
                if len(ks2) == 1 and UNK not in ks:
                    return next(iter(ks2))
                if SN in ks2:
                    return SN
        m = re.match(r"^(\w+)\.keys\(\)$", src)
        if m:
            return self.key_type(m.group(1))
        return UNK

    def key_type(self, v: str) -> str:
        t = self.types.get(v, UNK)
        if t.startswith("Dict[") and elem_of(t) != UNK:
            return elem_of(t)
        ks = self.keys.get(v, set())
        ks2 = ks - {UNK}
        if SN in ks2:
            return SN
        if len(ks2) == 1 and UNK not in ks:
            return next(iter(ks2))
        return UNK

    def expr(self, e: str) -> str:
        e = e.strip().rstrip(",").strip()
        if not e:
            return UNK
        while e.startswith("(") and e.endswith(")") and self._balanced(e[1:-1]):
            e = e[1:-1].strip()
        m = re.search(r"\bas\s+([\w\[\]]+)\s*$", e)
        if m:
            return norm_type(m.group(1))
        if e.startswith("&STR") and len(e) == 4:
            return SN
        if e.startswith("StringName(") and e.endswith(")"):
            return SN
        if e.startswith("PackedStringArray(") or re.search(r"\.split\(", e):
            return "Array[S]"
        if re.match(r"^Array\(\s*\[?.*\]?\s*,\s*TYPE_STRING_NAME", e) or e.startswith("Array[StringName]("):
            return "Array[SN]"
        if e.startswith("Array[String]("):
            return "Array[S]"
        if e == "STR" or e.startswith(("String(", "str(", "STR %", "STR+", "STR +")) or e.endswith((".to_lower()", ".to_upper()", ".capitalize()", ".get_basename()")):
            return S
        if NUM_HINTS.match(e) or NUM_SUFFIX.search(e):
            return NUM
        if STR_METHOD.search(e) and self._balanced(e):
            return S
        if re.match(r"^STR\s*%", e):
            return S
        if e.startswith("["):
            inner = e[1:-1] if e.endswith("]") else ""
            ts = {self.expr(x) for x in split_args(inner)}
            if ts == {SN}:
                return "Array[SN]"
            if ts == {S}:
                return "Array[S]"
            return "Array[?]"
        if e.startswith("{"):
            ks = DICT_LIT_KEY_RE.findall(e)
            if ks and all(k == "&STR" for k in ks):
                return "Dict[SN]"
            if ks and all(k == "STR" for k in ks):
                return "Dict[S]"
            return "Dict[?]"
        m = re.fullmatch(r"(\w+)\.(keys|values)\(\)", e)
        if m and m.group(2) == "keys":
            k = self.key_type(m.group(1))
            return f"Array[{k}]"
        m = re.fullmatch(r"(\w+)\.duplicate\(\w*\)", e)
        if m:
            return self.types.get(m.group(1), UNK)
        m = re.fullmatch(r"(\w+)", e)
        if m:
            v = m.group(1)
            if v in self.types:
                return self.types[v]
            ms = self.idx.member.get(v, set())
            return next(iter(ms)) if len(ms) == 1 else UNK
        m = re.fullmatch(r"(?:(\w+)\.)?(\w+)\((.*)\)", e)
        if m and self._balanced(m.group(3)):
            qual, name = m.group(1), m.group(2)
            if qual and qual[0].islower() and qual != "self":
                return UNK
            tgt = self.idx.resolve_func(self.fi, qual or "", name)
            if tgt:
                rt = tgt[0].funcs[name][3]
                if rt == "Dict[?]":
                    k = self.idx.ret_key(tgt[0], name)
                    return f"Dict[{k}]"
                return rt
            return self.idx.call(qual or "", name)
        m = re.fullmatch(r"(\w+)\.(\w+)", e)
        if m and m.group(1) in self.types and not m.group(1)[0].isupper():
            return self.idx.member_type(m.group(2))
        return UNK

    @staticmethod
    def _balanced(s: str) -> bool:
        d = 0
        for ch in s:
            d += ch in "([{"
            d -= ch in ")]}"
            if d < 0:
                return False
        return d == 0


STR_METHOD = re.compile(r"\.(strip_edges|to_lower|to_upper|capitalize|substr|left|right|replace|replacen|trim_prefix|trim_suffix|"
                        r"get_slice|get_basename|get_file|get_extension|get_base_dir|lstrip|rstrip|repeat|md5_text|"
                        r"sha256_text|c_escape|validate_node_name|path_join|to_snake_case|to_camel_case|to_pascal_case|"
                        r"pad_zeros|pad_decimals|xml_escape|json_escape|uri_encode|uri_decode|simplify_path|to_hex64|"
                        r"hex_encode|join)\((?:[^()]|\([^()]*\))*\)$")
COMPARE_RE = re.compile(r"(?<![<>=!])(<|>|<=|>=)(?![<>=])")


def comparator_text(fi: FileInfo, line_idx: int, arg: str, idx: "Index" = None) -> tuple[str, list[str]]:
    """The comparator's parameter list and body lines for sort_custom(arg)."""
    arg = arg.strip()
    q = re.fullmatch(r"([A-Z]\w*)\.(\w+)", arg)
    if q and idx:
        tgt = idx.resolve_func(fi, q.group(1), q.group(2))
        if tgt:
            a, b, params, _ = tgt[0].funcs[q.group(2)]
            return params, tgt[0].lines[a + 1:b]
    if re.fullmatch(r"\w+", arg) and arg not in fi.funcs:
        func = fi.func_at(line_idx)
        lo = func[1] if func else 0
        for j in range(line_idx - 1, lo - 1, -1):
            vm = re.match(r"^\s*var\s+" + arg + r"\s*(?::\s*Callable\s*)?:?=\s*(func.*)$", fi.lines[j])
            if vm:
                return comparator_text(fi, j, vm.group(1), idx)
    m = re.match(r"func\s*\((.*?)\)\s*(?:->\s*\w+)?\s*:(.*)$", arg)
    if m:
        params, rest = m.group(1), m.group(2).strip()
        body = [rest] if rest else []
        if not rest or rest.endswith(("(", "[", ",", "and", "or")):
            base = len(fi.lines[line_idx]) - len(fi.lines[line_idx].lstrip())
            for j in range(line_idx + 1, min(line_idx + 40, len(fi.lines))):
                s = fi.lines[j]
                if s.strip() and (len(s) - len(s.lstrip())) <= base:
                    break
                body.append(s)
        return params, body
    m = re.match(r"(?:Callable\(\s*self\s*,\s*STR\s*\)|(?:self\.)?(\w+))$", arg)
    name = m.group(1) if m else None
    if arg.startswith("Callable("):
        q = re.search(r'Callable\(\s*self\s*,\s*"(\w+)"', fi.raw[line_idx])
        name = q.group(1) if q else None
    if name and name in fi.funcs:
        a, b, params, _ = fi.funcs[name]
        return params, fi.lines[a + 1:b]
    return "", []


def operand_type(op: str, scope: Scope, params: dict[str, str], elem: str) -> str:
    op = op.strip()
    op = re.sub(r"^(?:not\s+|return\s+|if\s+|elif\s+|and\s+|or\s+)+", "", op).strip()
    if not op:
        return UNK
    if op.startswith(("String(", "str(", "STR")) or op.endswith((".to_lower()", ".to_upper()")):
        return S
    if NUM_HINTS.match(op) or NUM_SUFFIX.search(op):
        return NUM
    if op in params:
        return params[op] if params[op] != UNK else elem
    m = re.fullmatch(r"(\w+)\.(\w+)", op)
    if m and m.group(1) in params:
        return scope.idx.member_type(m.group(2))
    t = scope.expr(op)
    return t


def split_compare(text: str) -> list[tuple[str, str]]:
    """(left, right) operand texts for each < or > in text, cut at boolean operators and brackets."""
    out = []
    for m in COMPARE_RE.finditer(text):
        i, j = m.start(), m.end()
        left = _grab(text, i - 1, -1)
        right = _grab(text, j, 1)
        out.append((left, right))
    return out


def _grab(text: str, i: int, step: int) -> str:
    depth, k = 0, i
    stops = {",", ":", ";"}
    while 0 <= k < len(text):
        ch = text[k]
        if ch in ("([{" if step < 0 else ")]}"):
            if depth == 0:
                break
            depth -= 1
        elif ch in (")]}" if step < 0 else "([{"):
            depth += 1
        elif depth == 0 and (ch in stops or ch in "<>="):
            break
        k += step
    seg = text[k + 1:i + 1] if step < 0 else text[i:k]
    for kw in (" and ", " or ", " if ", " else ", "return ", " not "):
        parts = seg.split(kw)
        seg = parts[-1] if step < 0 else parts[0]
    return seg.strip()


def classify(fi: FileInfo, idx: Index, i: int, m: re.Match) -> tuple[str, str, str]:
    """(verdict, what, why) for one sort site."""
    target, kind = m.group(1), m.group(2)
    func = fi.func_at(i)
    stmt_end = i
    ind = len(fi.lines[i]) - len(fi.lines[i].lstrip())
    while stmt_end + 1 < len(fi.lines) and (not fi.lines[stmt_end + 1].strip() or
                                            len(fi.lines[stmt_end + 1]) - len(fi.lines[stmt_end + 1].lstrip()) > ind):
        stmt_end += 1
    scope = idx.scope(fi, func).at(stmt_end)
    t = scope.expr(target)
    elem = scope.elem_type(target, t)
    if t.startswith("Dict[") and kind == "sort":
        elem = scope.key_type(target) if elem == UNK else elem
    if elem == UNK and re.fullmatch(r"\w+", target):
        # a loop over the sorted array right after it that declares its element type
        for j in range(i + 1, min(i + 25, len(fi.lines))):
            fm = FOR_RE.match(fi.lines[j])
            if fm and fm.group(3).strip() == target and fm.group(2):
                elem = norm_type(fm.group(2))
                break
    how = ""
    if elem == UNK:
        # what the file puts into the container the target stands for (keys if it came from .keys())
        keys_f, elems_f = file_facts(fi, idx)
        ktarget = re.sub(r"\.duplicate\(\w*\)$", "", fi.klines[i][m.start(1):m.end(1)])
        from_keys, src = False, ktarget
        km = re.fullmatch(r"(.+?)\.keys\(\)", ktarget)
        if km:
            from_keys, src = True, km.group(1)
        elif re.fullmatch(r"\w+", ktarget) and func:
            for j in range(min(stmt_end, func[2] - 1), func[1], -1):
                d = re.match(r"^\s*var\s+" + re.escape(ktarget) + r"\b[^=]*?:?=\s*(.+?)\s*$", fi.klines[j])
                if d:
                    rhs = re.sub(r"\s+as\s+\w+(\[\w+\])?$", "", d.group(1)).strip()
                    k2 = re.fullmatch(r"\(?(.+?)\)?\.keys\(\)", rhs)
                    if k2:
                        from_keys, src = True, k2.group(1)
                    break
        cn = container_name(fi, func, src)
        if cn:
            ts = set((keys_f if from_keys else elems_f).get(cn, set()))
            if re.fullmatch(r"\(?\s*\w+\.\w+(?:\s+as\s+\w+)?\s*\)?", src.strip()) and not src.strip().startswith("self.") \
                    or not ts:
                # obj.member: what every file declaring that member puts in it
                for other in idx.member_files.get(cn, [])[:8]:
                    if other is not fi:
                        ok, oe = file_facts(other, idx)
                        ts |= (ok if from_keys else oe).get(cn, set())
            v = verdict_of(ts)
            if v != UNK:
                elem, how = v, f" (what the file puts in {cn}{' keys' if from_keys else ''})"
    what = f"{target} ({t if t != UNK else 'type ?'}, elements {elem}{how})"
    if kind in ("sort", "bsearch"):
        if elem == SN:
            return "stringname", what, f"{kind}() on StringName elements"
        if elem in (S, NUM, "S|NUM"):
            return "safe", what, f"{kind}() on {elem}"
        return "unknown", what, f"{kind}() on elements of unknown type"
    # sort_custom / bsearch_custom: read the comparator
    line = fi.lines[i]
    start = m.end()
    depth, k = 1, start
    while k < len(line) and depth:
        depth += line[k] in "([{"
        depth -= line[k] in ")]}"
        k += 1
    arg = line[start:k - 1] if depth == 0 else line[start:]
    if kind == "bsearch_custom":
        arg = split_args(arg)[1] if len(split_args(arg)) > 1 else arg
    params_s, body = comparator_text(fi, i, arg, idx)
    params = {}
    for p in split_args(params_s):
        pm = re.match(r"(\w+)\s*(?::\s*([\w\[\]]+))?", p)
        if pm:
            params[pm.group(1)] = norm_type(pm.group(2))
    if not body:
        return "unknown", what, "comparator not found"
    verdicts = []
    for b in body:
        for left, right in split_compare(b):
            lt, rt = operand_type(left, scope, params, elem), operand_type(right, scope, params, elem)
            if SN in (lt, rt) and S not in (lt, rt) and NUM not in (lt, rt):
                return "stringname", what, f"comparator compares StringName: {left} vs {right}"
            if lt in (S, NUM) or rt in (S, NUM):
                verdicts.append("safe")
            else:
                verdicts.append(f"unknown:{left} vs {right}")
    if not verdicts:
        return "unknown", what, "comparator has no < or >"
    unk = [v for v in verdicts if v.startswith("unknown")]
    if unk:
        return "unknown", what, "comparator operands of unknown type: " + "; ".join(v[8:] for v in unk[:3])
    return "safe", what, "comparator orders String/number operands"


def load_files(root: Path) -> list[FileInfo]:
    out = []
    base = root / "game"
    for p in sorted(base.rglob("*.gd")) if base.exists() else []:
        rel = p.relative_to(root).as_posix()
        if SKIP_DIRS.intersection(p.relative_to(root).parts):
            continue
        out.append(FileInfo(rel, p.read_text(encoding="utf-8", errors="replace")))
    return out


def scan(root: Path = ROOT, include_tests: bool = False) -> list[dict]:
    files = load_files(root)
    idx = Index(files)
    res = []
    for fi in files:
        if is_test(fi.rel) and not include_tests:
            continue
        for i, l in enumerate(fi.lines):
            if "sort" not in l and "bsearch" not in l:
                continue
            for m in SORT_RE.finditer(l):
                v, what, why = classify(fi, idx, i, m)
                func = fi.func_at(i)
                res.append({"file": fi.rel, "line": i + 1, "func": func[0] if func else "<top>",
                            "kind": m.group(2), "verdict": v, "what": what, "why": why,
                            "code": fi.raw[i].strip()[:140]})
    return res


def counts(found: list[dict]) -> dict:
    c: dict[str, int] = {}
    for h in found:
        if h["verdict"] == "stringname":
            c[h["file"]] = c.get(h["file"], 0) + 1
    return c


def load_baseline() -> dict:
    if BASELINE.exists():
        return json.loads(BASELINE.read_text(encoding="utf-8")).get("files", {})
    return {}


def write_baseline(c: dict):
    BASELINE.write_text(json.dumps({
        "doc": "StringName sorts per file in game/ outside tests (stringname_order_lint.py). Godot orders StringNames by address, "
               "not text. The lint fails when a file gains one. Only shrink it: order on String(x), then run shrink.",
        "files": dict(sorted(c.items()))}, indent=2) + "\n", encoding="utf-8")


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    r = sub.add_parser("report")
    r.add_argument("--all", action="store_true", help="also list unknown sites")
    r.add_argument("--tests", action="store_true", help="include test files")
    r.add_argument("--json", action="store_true")
    r.add_argument("--out")
    sub.add_parser("shrink")
    a = ap.parse_args(argv)
    found = scan(include_tests=getattr(a, "tests", False))
    now, base = counts(found), load_baseline()
    if a.cmd == "report":
        rows = [h for h in found if h["verdict"] == "stringname" or (a.all and h["verdict"] == "unknown")]
        if a.json:
            text = json.dumps(rows, indent=1)
        else:
            tally = {k: sum(1 for h in found if h["verdict"] == k) for k in ("stringname", "unknown", "safe")}
            text = f"sites {len(found)}: " + ", ".join(f"{k} {v}" for k, v in tally.items()) + "\n"
            text += "\n".join(f"{h['verdict']:10s} {h['file']}:{h['line']} [{h['func']}] {h['why']} | {h['code']}" for h in rows) + "\n"
        if a.out:
            Path(a.out).write_text(text, encoding="utf-8")
        else:
            sys.stdout.write(text)
        return 0
    if a.cmd == "shrink":
        merged = {f: min(n, now.get(f, 0)) for f, n in base.items() if now.get(f, 0)}
        write_baseline(merged)
        print(f"baseline: {sum(merged.values())} in {len(merged)} files")
        return 0
    errors = 0
    for f in sorted(set(now) | set(base)):
        n, b = now.get(f, 0), base.get(f, 0)
        if n > b:
            errors += 1
            for h in found:
                if h["file"] == f and h["verdict"] == "stringname":
                    print(f"S01 {f}:{h['line']}: {h['why']} (order on String(x); file has {n}, baseline {b})")
        elif n < b:
            print(f"S02 {f}: {b} -> {n} StringName sorts; run stringname_order_lint.py shrink")
    print(f"stringname_order_lint: {sum(now.values())} StringName sorts in {len(now)} files, baseline {sum(base.values())}; "
          f"{'FAIL' if errors else 'OK'}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
