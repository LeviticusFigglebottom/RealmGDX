#!/usr/bin/env python3
"""Raw randomness lint (handoff engineering rule; AI spec docs/AI_BEHAVIOR_AUDIT_SPEC.md 6.3, PR #31).

The overhaul's rule is deterministic `RealmRng` streams or integer hashes, never raw `randf()`/`randi()`.
Today `game/` has hundreds of raw calls. This lint sorts them by how far from deterministic they are,
holds today's count per file in a baseline, and fails when a file gains a nondeterministic call.

    python3 -I -B tools/determinism_lint/raw_rng_lint.py check
    python3 -I -B tools/determinism_lint/raw_rng_lint.py report --out docs/determinism/RAW_RNG.md
    python3 -I -B tools/determinism_lint/raw_rng_lint.py shrink

Kinds:
  global    randf(), randi(), randf_range(), randi_range(), randfn(), randomize(), seed(), and
            Array.shuffle() / pick_random(): Godot's global generator, different every run
  unseeded  RandomNumberGenerator.new() whose variable is never given .seed or .state in the file
            (Godot seeds it from the clock)
  seeded    calls on a RandomNumberGenerator the file does seed: repeatable, but outside RealmRng
            streams, so two systems can still share or reorder draws (reported, never an error)

Codes: R01 error, a file has more global or unseeded uses than its baseline; R02 info, fewer (run shrink).
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASELINE = Path(__file__).resolve().parent / "baseline.json"
SKIP_DIRS = {".godot", "bin", "results", ".git", "__pycache__"}
GLOBAL = re.compile(r"(?<![\w.])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\s*\(")
ARRAY_GLOBAL = re.compile(r"\.\s*(shuffle|pick_random)\s*\(\s*\)")
NEW_RNG = re.compile(r"(?:var\s+)?(\w+)\s*(?::\s*RandomNumberGenerator\s*)?:?=\s*RandomNumberGenerator\s*\.\s*new\s*\(")
RNG_METHOD = re.compile(r"\b(\w+)\s*\.\s*(randf|randi|randf_range|randi_range|randfn)\s*\(")
FUNC = re.compile(r"^\s*(?:static\s+)?func\s+(\w+)")
KINDS = ("global", "unseeded", "seeded")
FAIL_KINDS = ("global", "unseeded")


def is_test(rel: str) -> bool:
    parts = rel.split("/")
    return "tests" in parts or parts[-1].startswith("test_")


def strip(line: str) -> str:
    out, q = [], None
    for ch in line:
        if q:
            out.append(" ")
            if ch == q:
                q = None
        elif ch in "\"'":
            q = ch
            out.append(" ")
        elif ch == "#":
            break
        else:
            out.append(ch)
    return "".join(out)


def scan_text(text: str) -> list[tuple[int, str, str, str]]:
    """(line, kind, function, snippet) for each use."""
    lines = [strip(l) for l in text.splitlines()]
    joined = "\n".join(lines)
    rngs = {m.group(1) for m in NEW_RNG.finditer(joined)}
    seeded = {v for v in rngs if re.search(rf"\b{re.escape(v)}\s*\.\s*(seed|state)\s*=", joined)}
    hits, func = [], "<top>"
    for n, code in enumerate(lines, 1):
        m = FUNC.match(code)
        if m:
            func = m.group(1)
        for g in GLOBAL.finditer(code):
            if re.search(r"\bfunc\s+$", code[:g.start()]):
                continue  # a method named seed()/randf() being declared
            hits.append((n, "global", func, g.group(0).strip()))
        for a in ARRAY_GLOBAL.finditer(code):
            hits.append((n, "global", func, a.group(0).strip()))
        for r in NEW_RNG.finditer(code):
            if r.group(1) not in seeded:
                hits.append((n, "unseeded", func, f"{r.group(1)} = RandomNumberGenerator.new()"))
        for c in RNG_METHOD.finditer(code):
            if c.group(1) in seeded:
                hits.append((n, "seeded", func, c.group(0).strip()))
    return hits


def scan(root: Path = ROOT) -> dict:
    out = {}
    base = root / "game"
    for p in sorted(base.rglob("*.gd")) if base.exists() else []:
        rel = p.relative_to(root).as_posix()
        if SKIP_DIRS.intersection(p.relative_to(root).parts) or is_test(rel):
            continue
        hits = scan_text(p.read_text(encoding="utf-8", errors="replace"))
        if hits:
            out[rel] = hits
    return out


def counts(found: dict) -> dict:
    res = {}
    for rel, hits in found.items():
        c = {k: 0 for k in FAIL_KINDS}
        for _, kind, _, _ in hits:
            if kind in c:
                c[kind] += 1
        c = {k: v for k, v in c.items() if v}
        if c:
            res[rel] = c
    return res


def compare(now: dict, base: dict):
    grew, shrank = [], []
    for rel in sorted(set(now) | set(base)):
        for k in FAIL_KINDS:
            n, b = now.get(rel, {}).get(k, 0), base.get(rel, {}).get(k, 0)
            if n > b:
                grew.append((rel, k, b, n))
            elif n < b:
                shrank.append((rel, k, b, n))
    return grew, shrank


def area(rel: str) -> str:
    parts = rel.split("/")
    return "/".join(parts[:3]) if len(parts) > 3 else "/".join(parts[:2])


def report_md(found: dict) -> str:
    tot = {k: sum(1 for h in found.values() for x in h if x[1] == k) for k in KINDS}
    by_area: dict[str, dict[str, int]] = {}
    for rel, hits in found.items():
        a = by_area.setdefault(area(rel), {k: 0 for k in KINDS})
        for x in hits:
            a[x[1]] += 1
    L = ["# Raw randomness in game code", "",
         "Generated by `tools/determinism_lint/raw_rng_lint.py report`. Do not edit by hand.", "",
         f"{tot['global']} calls to Godot's global generator and {tot['unseeded']} clock-seeded generators in "
         f"{sum(1 for h in found.values() if any(x[1] in FAIL_KINDS for x in h))} files, plus {tot['seeded']} draws from "
         "generators the file seeds itself. The overhaul rule is RealmRng streams or integer hashes "
         "(AI spec 6.3 lists the streams). Global and clock-seeded draws differ every run, so a golden test or "
         "a replay can't match them.", "",
         "## By area", "", "| Area | Global | Unseeded | Seeded |", "|---|---|---|---|"]
    for a, c in sorted(by_area.items(), key=lambda kv: -(kv[1]["global"] + kv[1]["unseeded"])):
        L.append(f"| `{a}` | {c['global']} | {c['unseeded']} | {c['seeded']} |")
    L += ["", "## Every global and unseeded use", "", "| File | Line | Function | Kind | Call |", "|---|---|---|---|---|"]
    for rel, hits in found.items():
        for n, kind, func, snip in hits:
            if kind in FAIL_KINDS:
                L.append(f"| `{rel}` | {n} | `{func}` | {kind} | `{snip}` |")
    L.append("")
    return "\n".join(L)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", type=Path, default=ROOT)
    ap.add_argument("--baseline", type=Path, default=BASELINE)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    r = sub.add_parser("report"); r.add_argument("--out", type=Path)
    sub.add_parser("shrink")
    args = ap.parse_args(argv)
    found = scan(args.root)
    now = counts(found)
    if args.cmd == "report":
        md = report_md(found)
        if args.out:
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(md)
        else:
            print(md)
        return 0
    data = json.loads(args.baseline.read_text())
    grew, shrank = compare(now, data["files"])
    if args.cmd == "shrink":
        if grew:
            print("refusing to shrink: fix the R01 errors first")
            return 1
        data["files"] = now
        args.baseline.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
        print(f"baseline now {sum(sum(c.values()) for c in now.values())} uses in {len(now)} files")
        return 0
    for rel, k, b, n in grew:
        print(f"ERROR   R01 {rel}: {n} {k} RNG uses, baseline {b}; use RealmRng (see AI spec 6.3)")
    for rel, k, b, n in shrank:
        print(f"INFO    R02 {rel}: {n} {k} RNG uses, baseline {b}; run `shrink` to lock it in")
    total = sum(sum(c.values()) for c in now.values())
    print(f"{len(grew)} errors; {total} global or unseeded uses in {len(now)} files")
    return 1 if grew else 0


if __name__ == "__main__":
    sys.exit(main())
