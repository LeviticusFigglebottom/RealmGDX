#!/usr/bin/env python3
"""The Windows voxel libraries in game/bin are built from this tree's gdx/src.

Why: a join brought new kernel sources and kept the old library, "the branch's own, as committed". On Windows it laid false ground and wrote
340,000 lines of errors, while every headless run elsewhere built its own library and was green.

game/bin/BUILT_FROM.json holds, for each library, the sum of the sources it was built from and its own sum. Red when
  D1  the sources are others than those the library was built from (it is older than they are, or of another branch);
  D2  the library is another than the one that was noted (put there without a note);
  D3  a library or its note is missing.

  python tools/dll_lint/dll_lint.py            check (exit 1 on any)
  python tools/dll_lint/dll_lint.py stamp      note what lies in game/bin now as built from this tree: right after a build of this very tree
"""
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LIBS = ("realm_voxel.windows.template_debug.x86_64.dll", "realm_voxel.windows.template_release.x86_64.dll")
SOURCES = ("gdx/src", "gdx/SConstruct")
NOTE = "game/bin/BUILT_FROM.json"


def sources_sum(root: Path) -> str:
    files = []
    for s in SOURCES:
        p = root / s
        files += [p] if p.is_file() else [f for f in p.rglob("*") if f.is_file()]
    h = hashlib.sha256()
    for rel, f in sorted((f.relative_to(root).as_posix(), f) for f in files):
        h.update(rel.encode() + b"\0" + f.read_bytes().replace(b"\r", b"") + b"\0")
    return h.hexdigest()


def file_sum(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def check(root: Path) -> list[str]:
    note = root / NOTE
    if not note.is_file():
        return [f"D3 {NOTE} is missing: build the libraries from this tree and run dll_lint.py stamp"]
    told = json.loads(note.read_text(encoding="utf-8"))["libraries"]
    now = sources_sum(root)
    out = []
    for lib in LIBS:
        p = root / "game/bin" / lib
        if lib not in told or not p.is_file():
            out.append(f"D3 {lib}: {'no note of it' if p.is_file() else 'not there'}")
            continue
        if told[lib]["library"] != file_sum(p):
            out.append(f"D2 {lib} is not the one that was noted: who put it there has not said what it was built from")
        if told[lib]["sources"] != now:
            out.append(f"D1 {lib} was built from other sources than this tree's gdx/src ({told[lib]['sources'][:10]}, here {now[:10]}): build it anew")
    return out


def stamp(root: Path) -> None:
    now = sources_sum(root)
    libs = {lib: {"sources": now, "library": file_sum(root / "game/bin" / lib)} for lib in LIBS}
    text = json.dumps({"doc": "What the Windows voxel libraries were built from (tools/dll_lint).", "libraries": libs}, indent=1) + "\n"
    (root / NOTE).write_text(text, encoding="utf-8", newline="\n")


def main() -> int:
    if sys.argv[1:] == ["stamp"]:
        stamp(ROOT)
    found = check(ROOT)
    for f in found:
        print(f)
    print("dll_lint: %s" % (f"{len(found)} findings" if found else "ok, the Windows voxel libraries are of this tree's sources"))
    return int(bool(found))


if __name__ == "__main__":
    sys.exit(main())
