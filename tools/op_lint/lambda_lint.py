"""Lambdas that use their owner and are kept by something that may outlive it (called by op_lint.py; also runs alone).

Why: a lambda that names `self`, or silently a member or a method, holds its owner's bare address when the owner is a Node or
another Object that is not RefCounted. Once the owner is freed, even Callable.is_valid() reads freed memory: that printed
`slot >= slot_max` in LockOnTargeter (2026-12-22; tools/perf/freed_lambda_hammer.gd shows it: a lambda 3 runs of 3, a named
method 0 of 3). A named method holds the owner's id and is safe.

The rule: do not hand such a lambda to another object's field (`thing.fn = func() ...`, `thing.handlers[op] = func() ...`), to another object's list or register
(`thing.list.append(func ...)`, `thing.add_provider(func ...)`, `thing.register_x(func ...)`) or to a static variable. Write a
method and give its name (`thing.fn = _my_method`), and take it back in _exit_tree.

Many of the places there were are harmless (the thing is the owner's own child and goes with it), so they are counted by
script in lambda_baseline.json and only more than that fails. Not seen: a lambda that is first put into a local variable or list,
returned, or put into a Dictionary that is handed on. `signal.connect(func ...)` is let be: the engine takes the connection off
when the owner goes (tried with a script's own signal and an owner freed with free(): 6 runs of 400 rounds, no error).

  python tools/op_lint/lambda_lint.py             compare with the baseline
  python tools/op_lint/lambda_lint.py --list      every place
  python tools/op_lint/lambda_lint.py --update    write the baseline again; refused when any count would grow
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
BASE = os.path.join(HERE, "lambda_baseline.json")
SKIP = ("/tests/", "/tools/", "/addons/")

KEEPS = r"(?:append|push_back|push_front|insert|add_provider|add_\w*(?:hook|listener|callback|handler|judge|source)|register\w*)"
# what comes before `func (` when the lambda is handed on for keeps: a field of something else, or a call that keeps it
FIELD = re.compile(r"^\s*(?P<to>.+?)\.\w+(?:\[[^\]]*\])*\s*=\s*$")
CALL = re.compile(r"(?P<to>[\w.)\]]+)\.%s\((?:[^()]*,)?\s*$" % KEEPS)
LIST = re.compile(r"\.(?:append|push_back|push_front|insert)\([^()]*$")
NAME = re.compile(r"(?<![\w.$%&])([A-Za-z_]\w*)")


def blank(src):
    """The script with its strings' insides and its comments made blank, every line and column where it was."""
    pat = re.compile(r'"""[\s\S]*?"""|\'\'\'[\s\S]*?\'\'\'|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|#[^\n]*')

    def put(m):
        s = m[0]
        if s[0] == "#":
            return " " * len(s)
        return s[0] + re.sub(r"[^\n]", " ", s[1:-1]) + s[-1]
    return pat.sub(put, src)


def scopes(text):
    """[(first line, last line, base, own names, statics)]: the script, then its inner classes (one level)."""
    lines = text.split("\n")
    inner = []
    for i, l in enumerate(lines):
        m = re.match(r"class (\w+)(?:\s+extends\s+([\w.]+))?", l)
        if m:
            j = i + 1
            while j < len(lines) and (not lines[j].strip() or lines[j][0] in "\t "):
                j += 1
            base = m[2]
            for k in range(i + 1, j):
                e = re.match(r"\s+extends\s+([\w.]+)", lines[k])
                base = base or (e[1] if e else None)
            inner.append((i, j, base or "RefCounted"))
    held = {k for a, b, _ in inner for k in range(a, b)}

    def names(rows, pad):
        own, stat = set(), set()
        for r in rows:
            m = re.match(pad + r"(?:@\w+(?:\([^)]*\))?\s+)*(static )?(var|func|signal) (\w+)", r)
            if m:
                (stat if m[1] and m[2] == "var" else set() if m[1] else own).add(m[3])
        return own, stat
    return [(0, len(lines), None) + names([l for k, l in enumerate(lines) if k not in held], "")] + \
        [(a, b, base) + names(lines[a + 1:b], "\t") for a, b, base in inner]


class Tree:
    """What every script is and has, and what the engine's classes have."""

    def __init__(self, root, api):
        self.root, self.text, self.byname = root, {}, {}
        with open(api, encoding="utf-8") as fh:
            self.api = {c["name"]: c for c in json.load(fh)["classes"]}
        for d, ds, fs in os.walk(root):
            ds[:] = [x for x in ds if x != ".godot"]
            for f in fs:
                if f.endswith(".gd"):
                    p = os.path.relpath(os.path.join(d, f), root).replace("\\", "/")
                    with open(os.path.join(d, f), encoding="utf-8-sig") as fh:      # some begin with a byte order mark
                        raw = fh.read().replace("\r\n", "\n")
                    self.text[p] = (raw, blank(raw))
                    m = re.search(r"^class_name (\w+)", raw, re.M)
                    if m:
                        self.byname[m[1]] = p

    def base_of(self, path):
        m = re.search(r'^(?:class_name \w+\s+)?extends\s+(?:"([^"]+)"|([\w.]+))', self.text[path][0], re.M)
        if not m:
            return "RefCounted"
        if not m[1]:
            return m[2]
        p = m[1]
        return p[6:] if p.startswith("res://") else os.path.normpath(os.path.join(os.path.dirname(path), p)).replace("\\", "/")

    def line_up(self, base):
        """(is it counted by references, every name a member has there and above); None for a base it cannot find: judged as a Node."""
        names, seen = set(), set()
        while base and base not in seen:
            seen.add(base)
            p = base if base in self.text else self.byname.get(base)
            if p:
                names |= scopes(self.text[p][1])[0][3]
                base = self.base_of(p)
                continue
            c = self.api.get(base)
            if c is None:
                return False, names
            while c:
                if c["name"] == "RefCounted":
                    return True, names
                names |= {m["name"] for m in c.get("methods", []) if not m.get("is_static")}
                names |= {m["name"] for k in ("properties", "signals") for m in c.get(k, [])}
                c = self.api.get(c.get("inherits"))
            return False, names
        return False, names


def lambda_text(text, at):
    """The lambda that begins at `at` (its `func`): to the bracket that closes round it, or by the indentation of its lines."""
    deep, i = 0, at
    start = text.rfind("\n", 0, at) + 1
    pad = len(re.match(r"\t*", text[start:])[0])
    while i < len(text):
        c = text[i]
        if c in "([{":
            deep += 1
        elif c in ")]}":
            deep -= 1
            if deep < 0:
                break
        elif c == "," and deep == 0:
            break
        elif c == "\n" and deep == 0:
            j = i + 1
            rest = re.match(r"(?:[ \t]*\n)*(\t*)", text[j:])
            if text[i - 1] != "\\" and len(rest[1]) <= pad:
                break
        i += 1
    return text[at:i]


def uses_owner(body, members):
    """Which of its owner's names a lambda uses ("" for none)."""
    mine = set(re.findall(r"\b(?:var|const|for)\s+(\w+)", body))
    for args in re.findall(r"\bfunc\s*\w*\s*\(([^)]*)\)", body):
        mine |= {a.split(":")[0].split("=")[0].strip() for a in args.split(",")}
    for m in NAME.finditer(body):
        n = m[1]
        if n in ("self", "super") or (n in members and n not in mine and not re.match(r"\s*(?::(?!=)|=(?!=))\s*\S", body[m.end():]) ):
            return n
        if n in members and n not in mine and re.match(r"\s*=(?!=)", body[m.end():]) and re.search(r"(?:^|[\n;:])\s*$", body[:m.start()]):
            return n                          # `member = x` as a statement, not `{member = x}`
    return ""


def places(tree, path):
    """[(line, what keeps it, the owner's name it uses)] of one script."""
    raw, text = tree.text[path]
    if "func" not in text:
        return []
    out, parts, known = [], scopes(text), {}
    for m in re.finditer(r"\bfunc\s*\(", text):
        start = text.rfind("\n", 0, m.start()) + 1
        before = text[start:m.start()]
        line = text.count("\n", 0, m.start())
        k = max(i for i, p in enumerate(parts) if p[0] <= line < p[1])
        _, _, base, own, statics = parts[k]
        stat = re.match(r"\s*(\w+)\s*(?:=|\.%s\()\s*$" % KEEPS, before)
        hit = FIELD.match(before) or CALL.search(before)
        to = hit["to"].strip() if hit else ""
        if stat and stat[1] in statics:
            to = "static " + stat[1]
        elif not hit or to == "self" or (not FIELD.match(before) and "." not in to and to in own):
            continue                          # its own field or its own list goes with it
        elif "." not in to and LIST.search(before):
            continue                          # a list of the function itself
        if k not in known:
            counted, above = tree.line_up(base or tree.base_of(path))
            known[k] = (counted, above | own)
        counted, members = known[k]
        if counted:
            continue
        used = uses_owner(lambda_text(text, m.start()), members)
        if used:
            out.append((line + 1, to, used))
    return out


def sweep(root, api):
    tree = Tree(root, api)
    return {p: r for p in sorted(tree.text) if not any(k in "/" + p for k in SKIP) for r in [places(tree, p)] if r}


def grown(found, base):
    return {p: r for p, r in found.items() if len(r) > base.get(p, 0)}


def check(root, api, baseline=BASE):
    """Lines to print; none when no script has more than its baseline."""
    with open(baseline, encoding="utf-8") as fh:
        base = json.load(fh)
    return ["%s:%d  a lambda that uses `%s` is kept by %s (this script: %d, baseline %d)" % (p, i, used, to, len(r), base.get(p, 0))
            for p, r in grown(sweep(root, api), base).items() for i, to, used in r]


def main():
    root, api = os.path.join(ROOT, "game"), os.path.join(ROOT, "gdx", "extension_api.json")
    if "--list" in sys.argv or "--update" in sys.argv:
        found = sweep(root, api)
        if "--list" in sys.argv:
            for p, r in found.items():
                for i, to, used in r:
                    print("%s:%d  kept by %s, uses %s" % (p, i, to, used))
        else:
            if os.path.exists(BASE):
                with open(BASE, encoding="utf-8") as fh:
                    more = grown(found, json.load(fh))
                if more:
                    print("lambda_lint: refused, these grew: %s" % ", ".join(more))
                    return 1
            with open(BASE, "w", encoding="utf-8", newline="\n") as fh:
                json.dump({p: len(r) for p, r in found.items()}, fh, indent=1, sort_keys=True)
                fh.write("\n")
        print("lambda_lint: %d places in %d scripts" % (sum(map(len, found.values())), len(found)))
        return 0
    bad = check(root, api)
    for x in bad:
        print("lambda_lint: " + x)
    print("lambda_lint: FAIL. Its head says why, and what to write instead." if bad else "lambda_lint: ok")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
