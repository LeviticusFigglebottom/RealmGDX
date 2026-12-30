#!/usr/bin/env python3
"""Reads what the thread sanitizer wrote, for tools/ci/sanitizer_run.sh --threads.

Prints every report that names one of our libraries, each kind once with its number, and exits 1 if there is any. The
official Godot is not instrumented: a lock or counter it makes without pthread is not seen, and it reports itself some
thousand times in one journey. Those are counted and said, not judged. No suppression by the engine's name: every stack of
ours passes through the engine, so that would hide our own faults too.

Usage: sanitizer_reports.py FILE...      last line: OURS <n> ENGINE <n>
"""
import re
import sys

OURS = re.compile(r"/?(realm_voxel|chronicle|realm_figure)\.linux\.")
HEAD = "WARNING: ThreadSanitizer:"
CREATED = re.compile(r"^  (Thread|Mutex) .*(created|destroyed)")


def reports(text):
    """The reports of one file, each as its lines."""
    out, cur = [], None
    for line in text.splitlines():
        if line.startswith(HEAD):
            cur = [line]
            out.append(cur)
        elif line.startswith("=================="):
            cur = None
        elif cur is not None:
            cur.append(line)
    return out


def is_ours(lines):
    """A frame of ours, where something was done. Who made a thread or a lock says nothing about the fault."""
    skip = False
    for line in lines:
        if line.startswith("  ") and not line.startswith("    "):
            skip = bool(CREATED.match(line))
        if not skip and line.lstrip().startswith("#") and OURS.search(line):
            return True
    return False


def kind(lines):
    """What makes two reports the same: their first two frames of ours."""
    frames = [re.sub(r"^\s*#\d+ ", "", x).split(" (BuildId")[0] for x in lines if x.lstrip().startswith("#") and OURS.search(x)]
    return (lines[0].split("(pid")[0],) + tuple(frames[:2])


def main(paths):
    ours, engine = {}, 0
    for p in paths:
        with open(p, encoding="utf-8", errors="replace") as f:
            for r in reports(f.read()):
                if is_ours(r):
                    ours.setdefault(kind(r), []).append(r)
                else:
                    engine += 1
    for rs in sorted(ours.values(), key=len, reverse=True):
        print("--- %d time(s)" % len(rs))
        print("\n".join(rs[0][:60]))
    print("OURS %d ENGINE %d" % (sum(map(len, ours.values())), engine))
    return 1 if ours else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
