#!/usr/bin/env python3
"""One voice for the land: code that names a land or a climate to the player asks LandOf (game/world/region/land_of.gd).

Why: the player met five lands at one place (the Chronicle's class, the country's plan, the climate's weather, the atlas's own noise,
the road encounters' own draw), each true to itself. So a script of the game may not
  chronicle  read a land (`"biome"`, `"biome_id"`, `"biome_class"`) in a file that asks the Chronicle for its places or its map,
             without asking LandOf in that file;
  climate    turn a climate into a land by itself (`CLIMATE_WEATHER`, `weather_biome(`, the rule `world.climate`);
  meadow     write the home meadow's name as if every place were it (`"temperate_meadow"`);
and data of the livelihoods and beasts (data/ai) may not
  fixed      name one land for every journey (`"biome": "..."`).

A line that is right as it stands says why: `# land: ok, <reason>` (GDScript). What stood before the rule is counted per file in
baseline.json and may only shrink. Builders of models, tests and tools are not asked: a material is not a place.

  python tools/land_lint/land_lint.py            compare with the baseline (exit 1 when a file has more than it had)
  python tools/land_lint/land_lint.py --list     every finding, file:line
  python tools/land_lint/land_lint.py --update   write the baseline again; refused when any count would grow
"""
import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASELINE = Path(__file__).resolve().parent / "baseline.json"
OWN = {"game/world/region/land_of.gd", "game/world/region/home_land.gd"}
SKIP = re.compile(r"/tests/|/tools/|voxel_builder|structure_builder|_mesh\.gd$|/structures/|/grammar/|/interiors/|/streaming/")
ASKS = re.compile(r"get_site_descriptor|get_provinces|biome_raster")
LAND = re.compile(r'&?"biome(_id|_class)?"')
CLIMATE = re.compile(r"CLIMATE_WEATHER|\bweather_biome\(|world\.climate")
MEADOW = re.compile(r'"temperate_meadow"')
TOLD = re.compile(r"\bLandOf\b|\bland_of\b")
OK = re.compile(r"#\s*land: ok, \S+")


def code_of(line: str) -> str:
    """The line without its comment (a # inside a string stays)."""
    q = ""
    for i, c in enumerate(line):
        if q:
            if c == q and line[i - 1] != "\\":
                q = ""
        elif c in "\"'":
            q = c
        elif c == "#":
            return line[:i]
    return line


def scan_gd(text: str) -> list[tuple[int, str]]:
    lines = text.split("\n")
    code = [code_of(x) for x in lines]
    body = "\n".join(code)
    asks = bool(ASKS.search(body)) and not TOLD.search(body)
    out = []
    for n, (raw, c) in enumerate(zip(lines, code), 1):
        if OK.search(raw):
            continue
        if asks and LAND.search(c):
            out.append((n, "chronicle"))
        if CLIMATE.search(c):
            out.append((n, "climate"))
        if MEADOW.search(c):
            out.append((n, "meadow"))
    return out


def scan_json(text: str) -> list[tuple[int, str]]:
    return [(n, "fixed") for n, x in enumerate(text.split("\n"), 1) if re.search(r'"biome"\s*:\s*"', x)]


def scan(root: Path = ROOT) -> dict[str, list[tuple[int, str]]]:
    found = {}
    for p in sorted((root / "game").rglob("*.gd")):
        rel = p.relative_to(root).as_posix()
        if rel in OWN or SKIP.search(rel):
            continue
        hits = scan_gd(p.read_text(encoding="utf-8"))
        if hits:
            found[rel] = hits
    for p in sorted((root / "data" / "ai").glob("*.json")):
        hits = scan_json(p.read_text(encoding="utf-8"))
        if hits:
            found[p.relative_to(root).as_posix()] = hits
    return found


def counts(found: dict) -> dict[str, dict[str, int]]:
    out = {}
    for rel, hits in found.items():
        row = {}
        for _, kind in hits:
            row[kind] = row.get(kind, 0) + 1
        out[rel] = dict(sorted(row.items()))
    return out


def grown(now: dict, base: dict) -> list[str]:
    return [f"{rel}: {kind} {n}, was {base.get(rel, {}).get(kind, 0)}"
            for rel, row in sorted(now.items()) for kind, n in row.items() if n > base.get(rel, {}).get(kind, 0)]


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--update", action="store_true")
    a = ap.parse_args(argv)
    found = scan()
    now = counts(found)
    if a.list:
        for rel, hits in found.items():
            for n, kind in hits:
                print(f"{rel}:{n}: {kind}")
        return 0
    base = json.loads(BASELINE.read_text(encoding="utf-8")) if BASELINE.exists() else None
    more = grown(now, base) if base is not None else []
    if more:
        print("land_lint: a land is named without asking LandOf:")
        for m in more:
            rel, kind = m.split(": ")[0], m.split(": ")[1].split(" ")[0]
            print("  " + m + "  lines " + ", ".join(str(n) for n, k in found[rel] if k == kind))
        print("land_lint: FAIL. The head of tools/land_lint/land_lint.py says why, and what to write instead.")
        return 1
    if a.update or base is None:
        BASELINE.write_text(json.dumps(now, indent=1, sort_keys=True) + "\n", encoding="utf-8", newline="\n")
    print(f"land_lint: ok ({sum(sum(r.values()) for r in now.values())} from before the rule, in {len(now)} files)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
