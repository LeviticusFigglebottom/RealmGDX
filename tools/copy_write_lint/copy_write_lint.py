"""No script may write through a cast to a packed array: it writes into a copy, and nothing says so.

Why: in Godot 4.8-beta5 `(d["x"] as PackedInt32Array).append(1)` leaves d["x"] as it was, for a dictionary's value, an
array's element and a typed array's element alike, while `d["x"].append(1)` works. The townsfolk's street net was built that
way and had no edges at all (QA, 2026-12-23).

What it looks for: a value cast with `as Packed...Array` in brackets, and then a method that changes it, or an assignment to
one of its elements. Reading through a cast is fine.

  python tools/copy_write_lint/copy_write_lint.py [--root DIR]      exit 1 and a line for each write that is lost
"""
import argparse, pathlib, re, sys

CHANGES = ("append", "append_array", "push_back", "insert", "remove_at", "erase", "resize", "clear", "fill", "set", "sort", "reverse",
           "encode_u8", "encode_s8", "encode_u16", "encode_s16", "encode_u32", "encode_s32", "encode_u64", "encode_s64",
           "encode_half", "encode_float", "encode_double", "encode_var")
CAST = r"\bas\s+Packed\w+Array\s*\)\s*"
CALL = re.compile(CAST + r"\.\s*(%s)\s*\(" % "|".join(CHANGES))
ITEM = re.compile(CAST + r"\[[^\]]*(?:\[[^\]]*\][^\]]*)*\]\s*(?:\*\*|<<|>>|[-+*/%&|^])?=(?!=)")


def code_of(line):
    """The line without its strings' insides and without its comment."""
    line = re.sub(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'', '""', line)
    return line.split("#")[0]


def findings(root):
    root = pathlib.Path(root)
    out = []
    for path in sorted((root / "game").rglob("*.gd")):
        if ".godot" in path.parts:
            continue
        for n, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            code = code_of(line)
            m = CALL.search(code)
            if m or ITEM.search(code):
                out.append("%s:%d  %s through a cast fills a copy that is thrown away: write without the `as`" % (
                    path.relative_to(root).as_posix(), n, m.group(1) if m else "a write to an element"))
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", default=pathlib.Path(__file__).resolve().parents[2])
    bad = findings(ap.parse_args(argv).root)
    print("\n".join(bad + ["copy_write_lint: %s" % ("FAIL, %d" % len(bad) if bad else "ok, no write is lost in a cast")]))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
