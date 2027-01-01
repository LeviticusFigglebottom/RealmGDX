#!/usr/bin/env python3
"""The Windows libraries in game/bin (realm_voxel, chronicle, realm_figure) are built from this tree's own sources.

Why: a join brought new kernel sources and kept the old library, "the branch's own, as committed". On Windows it laid false ground and wrote
340,000 lines of errors, while every headless run elsewhere built its own library and was green.

game/bin/BUILT_FROM.json holds, for each library, the sum of the sources it was built from and its own sum. Red when
  D1  the sources are others than those the library was built from (it is older than they are, or of another branch);
  D2  the library is another than the one that was noted (put there without a note);
  D3  a library or its note is missing.

  python tools/dll_lint/dll_lint.py            check (exit 1 on any)
  python tools/dll_lint/dll_lint.py stamp NAME...   note what lies in game/bin now as built from this tree: right after a build of this very tree,
                                                 and only for the libraries that were built (realm_voxel, chronicle, realm_figure)
"""
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KINDS = ("template_debug", "template_release")
# Each library and what its own build.sh compiles (the headers of godot-cpp and the API file are the machine's, not the tree's).
SOURCES = {
    "realm_voxel": ("gdx/src", "gdx/SConstruct"),
    "chronicle": ("chronicle/src", "chronicle/theme", "chronicle/gdx/src", "chronicle/gdx/SConstruct", "chronicle/cli/pool.h"),
    "realm_figure": ("gdx_figure/src", "gdx_figure/SConstruct"),
}
NOTE = "game/bin/BUILT_FROM.json"


def files_of(name: str) -> list[str]:
    return [f"{name}.windows.{k}.x86_64.dll" for k in KINDS]


def sources_sum(root: Path, name: str) -> str:
    files = []
    for s in SOURCES[name]:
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
    out = []
    for name in SOURCES:
        now = sources_sum(root, name)
        for lib in files_of(name):
            p = root / "game/bin" / lib
            if lib not in told or not p.is_file():
                out.append(f"D3 {lib}: {'no note of it' if p.is_file() else 'not there'}")
                continue
            if told[lib]["library"] != file_sum(p):
                out.append(f"D2 {lib} is not the one that was noted: who put it there has not said what it was built from")
            if told[lib]["sources"] != now:
                out.append(f"D1 {lib} was built from other sources than this tree's {SOURCES[name][0]} ({told[lib]['sources'][:10]}, here {now[:10]}): build it anew")
    return out


def stamp(root: Path, names: list[str]) -> None:
    note = root / NOTE
    libs = json.loads(note.read_text(encoding="utf-8"))["libraries"] if note.is_file() else {}
    for name in names:
        now = sources_sum(root, name)
        for lib in files_of(name):
            libs[lib] = {"sources": now, "library": file_sum(root / "game/bin" / lib)}
    text = json.dumps({"doc": "What the Windows libraries were built from (tools/dll_lint).", "libraries": dict(sorted(libs.items()))}, indent=1) + "\n"
    note.write_text(text, encoding="utf-8", newline="\n")


def main() -> int:
    if sys.argv[1:2] == ["stamp"]:
        names = sys.argv[2:]
        if not names or set(names) - set(SOURCES):
            print("dll_lint: stamp needs the libraries that were just built: " + ", ".join(SOURCES))
            return 2
        stamp(ROOT, names)
    found = check(ROOT)
    for f in found:
        print(f)
    print("dll_lint: %s" % (f"{len(found)} findings" if found else "ok, the Windows libraries are of this tree's sources"))
    return int(bool(found))


if __name__ == "__main__":
    sys.exit(main())
