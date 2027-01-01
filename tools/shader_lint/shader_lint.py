#!/usr/bin/env python3
"""Every shader of the game with its includes opened: no function, uniform, varying, constant, struct or define twice in one unit.

Why: a run without a window compiles no shader, so no suite says when one does not. On 30 December 2026 a join kept
`by_a_way` in voxel_terrain.gdshader and in the include it had been moved to: git saw no conflict, every suite was green, and
the ground was drawn without its shader ("SHADER ERROR: Redefinition of 'by_a_way'").

On 31 December a local `bool bare_skin` hid the function bare_skin that the same body called further down: nothing stood twice, and the
land was white ("SHADER ERROR: Expected a function name").

What it does: reads each .gdshader under game/, and each shader written as a string in a script, opens its #include lines as the
engine does, and lists what is defined twice. Functions may share a name when their parameters' types differ. An include that is
not there, or that leads back to itself, fails too, and so does a body that calls a function by a name it has given to a value. It is no compiler: a window run still has to show no SHADER ERROR.

  python tools/shader_lint/shader_lint.py [root]      exit 1 when something stands twice
"""
import re
import sys
from pathlib import Path

QUAL = r"(?:(?:highp|mediump|lowp|flat|smooth|global|instance|group_uniforms)\s+)*"
FUNC = re.compile(r"^\s*(?:(?:highp|mediump|lowp)\s+)?[A-Za-z_]\w*(?:\s*\[\s*\w*\s*\])?\s+([A-Za-z_]\w*)\s*\(([^()]*)\)\s*$")
VALUE = re.compile(r"^\s*" + QUAL + r"(uniform|varying|const)\s+" + QUAL + r"[A-Za-z_]\w*(?:\s*\[[^\]]*\])?\s+(.*)$", re.S)
INCLUDE = re.compile(r'^[ \t]*#[ \t]*include[ \t]+"([^"\n]+)"[ \t]*$', re.M)
DEFINE = re.compile(r"^[ \t]*#[ \t]*define[ \t]+(\w+)", re.M)


def bare(text):
    """Without comments; strings (an include's path holds //) stay."""
    return re.sub(r'"[^"\n]*"|//[^\n]*|/\*.*?\*/', lambda m: m[0] if m[0][0] == '"' else " ", text, flags=re.S)


def own(text):
    """[(kind, name)] defined at the top level of this text alone."""
    out = [("define", n) for n in DEFINE.findall(text)]
    flat, depth, part = re.sub(r"^[ \t]*#[^\n]*$", "", text, flags=re.M), 0, ""
    for ch in flat:
        if ch == "{":
            if depth == 0:
                f = FUNC.match(part)
                s = re.match(r"^\s*struct\s+(\w+)\s*$", part)
                if f:
                    kinds = [" ".join(w for w in re.sub(r"\[[^\]]*\]", " [] ", p).split() if w not in ("in", "out", "inout", "const", "highp", "mediump", "lowp"))
                             for p in f[2].split(",") if p.strip() and p.strip() != "void"]
                    out.append(("function", "%s(%s)" % (f[1], ", ".join(re.sub(r"\s\w+(\s\[\])?$", r"\1", k) for k in kinds))))
                    part = ""
                elif s:
                    out.append(("struct", s[1]))
                    part = ""
            depth += 1
        elif ch == "}":
            depth -= 1
        elif depth == 0 and ch == ";":
            v = VALUE.match(part)
            if v:
                # several may stand after one type: `const float A = 1.0, B = 2.0;`
                rest, level, name = re.sub(r":.*$", "", v[2], flags=re.S) if v[1] == "uniform" else v[2], 0, ""
                for c in rest + ",":
                    level += (c in "([{") - (c in ")]}")
                    if c == "," and level == 0:
                        n = re.match(r"\s*(\w+)", name)
                        if n:
                            out.append((v[1], n[1]))
                        name = ""
                    else:
                        name += c
            part = ""
        elif depth == 0:
            part += ch
    return out


def unit(text, name, read, faults, chain=()):
    """[(kind, name, where)] of a shader with its includes opened, as often as they are named."""
    text = bare(text)
    out = [(k, n, name) for k, n in own(text)]
    for inc in INCLUDE.findall(text):
        path = inc[6:] if inc.startswith("res://") else str((Path(name).parent / inc).as_posix())
        if path in chain or path == name:
            faults.append("%s: the include %s leads back to itself" % (name, inc))
            continue
        more = read(path)
        if more is None:
            faults.append("%s: the include %s is not there" % (name, inc))
            continue
        out += unit(more, path, read, faults, chain + (name,))
    return out


def bodies(text):
    """[(head, body)] of what stands in braces at the top level."""
    out, depth, head, body = [], 0, "", ""
    for ch in re.sub(r"^[ \t]*#[^\n]*$", "", bare(text), flags=re.M):
        if ch == "{":
            depth += 1
        if depth:
            body += ch
        else:
            head = "" if ch == ";" else head + ch
        if ch == "}":
            depth -= 1
            if depth == 0:
                out.append((head, body))
                head, body = "", ""
    return out


def hidden(text, funcs):
    """Names of functions which a body gives to a value of its own and calls all the same where that value is known."""
    out = set()
    for head, body in bodies(text):
        whole = head + body
        for m in re.finditer(r"\b(?:float|int|uint|bool|[biu]?vec[234]|mat[234])\s+(\w+)\s*(?=[=;,)\[])", whole):
            if m[1] not in funcs:
                continue
            depth, end = 0, len(whole)
            for at in range(m.end(), len(whole)):
                depth += (whole[at] == "{") - (whole[at] == "}")
                if depth < 0:
                    end = at
                    break
            if re.search(r"(?<!\w)" + m[1] + r"\s*\(", whole[m.end():end]):
                out.add(m[1])
    return sorted(out)


def doubles(text, name, read):
    faults = []
    seen = {}
    whole = unit(text, name, read, faults)
    funcs = {w.split("(")[0] for k, w, _at in whole if k == "function"}
    for path in dict.fromkeys(at for _k, _w, at in whole):
        for n in hidden(text if path == name else read(path), funcs):
            faults.append("%s: %s is a value and a function called in one body (%s)" % (name, n, path))
    for kind, what, where in whole:
        # a value and another value of one name clash whatever they are; functions by their parameters
        seen.setdefault(what, []).append((kind, where))
    for what, at in seen.items():
        if len(at) > 1:
            faults.append("%s: %s %s stands %d times: %s" % (name, at[0][0], what, len(at), ", ".join(w for _k, w in at)))
    return faults


def main(argv):
    game = Path(argv[1] if len(argv) > 1 else Path(__file__).resolve().parents[2]) / "game"

    def read(path):
        p = game / path
        return p.read_text(encoding="utf-8", errors="replace") if p.is_file() else None

    faults, units, written = [], 0, 0
    for p in sorted(game.rglob("*.gdshader")):
        units += 1
        faults += doubles(p.read_text(encoding="utf-8", errors="replace"), p.relative_to(game).as_posix(), read)
    for p in sorted(game.rglob("*.gd")):
        text = p.read_text(encoding="utf-8", errors="replace")
        if "shader_type" in text:
            for m in re.finditer(r'"""(.*?)"""', text, re.S):
                if re.search(r"^\s*shader_type\s+\w+\s*;", m[1], re.M):
                    written += 1
                    faults += doubles(m[1], "%s:%d" % (p.relative_to(game).as_posix(), text.count("\n", 0, m.start()) + 1), read)
    for f in faults:
        print("shader_lint: " + f)
    print("shader_lint: %d shaders and %d written in scripts, their includes opened: %s" % (units, written, "%d FAULTS" % len(faults) if faults else "ok"))
    if units == 0:
        print("shader_lint: no shader found under %s" % game)
    return int(bool(faults) or units == 0)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
