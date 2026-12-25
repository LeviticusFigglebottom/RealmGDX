"""Nothing personal in a public repository: no tracked file may hold a home folder with somebody's name in it, and no
compiled Python file is tracked (it holds the path of the PC that made it).

    python -I -B tools/public_lint/public_lint.py [--root .]      exit 1 and one line a finding

`analysis/ghidra/` and `reference/` are the owner's to decide (docs/PC_HANDOFF.md section 6) and are only counted.
"""
import argparse
import os
import re
import subprocess
import sys

HOME = re.compile(rb"(?:[Uu]sers[\\/]+|/home/)([A-Za-z0-9][A-Za-z0-9._-]*)[\\/]")
NOBODY = {b"public", b"default", b"user", b"you", b"me", b"name", b"username", b"runner", b"runneradmin", b"root", b"claude", b"ubuntu", b"build", b"someone", b"dev"}
HELD = ("analysis/ghidra/", "reference/")


def names_in(data: bytes) -> set:
    if b"sers" not in data and b"/home/" not in data:        # most files, at the speed of a memory search
        return set()
    return {m for m in HOME.findall(data) if m.lower() not in NOBODY}


def tracked(root: str) -> list:
    out = subprocess.run(["git", "-C", root, "ls-files", "-z"], capture_output=True, check=True).stdout
    return [p for p in out.decode("utf-8").split("\0") if p]


def scan(root: str, files: list) -> tuple:
    bad, held = [], 0
    for rel in files:
        path = os.path.join(root, rel)
        if not os.path.isfile(path):
            continue
        with open(path, "rb") as f:
            data = f.read()
        found = names_in(data) or (names_in(data.replace(b"\0", b"")) if b"s\0e\0r\0s" in data else set())      # UTF-16 text as well
        if rel.startswith(HELD):
            held += bool(found)
        elif rel.endswith(".pyc"):
            bad.append(f"{rel}: a compiled Python file is tracked")
        elif found:
            line = next((i for i, l in enumerate(data.split(b"\n"), 1) if names_in(l)), 0)
            bad.append(f"{rel}:{line}: a home folder with a name in it; write ~, an environment variable or <user>")
    return bad, held


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    root = ap.parse_args().root
    files = tracked(root)
    bad, held = scan(root, files)
    for b in bad:
        print("ERROR " + b)
    print(f"public_lint: {len(files)} tracked files, {len(bad)} findings ({held} files in the owner's held folders, not judged)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
