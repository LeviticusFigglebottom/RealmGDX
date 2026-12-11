#!/usr/bin/env python3
"""doccounts: check that tagged numeric claims in the design docs still match the data.

A count in a doc is tagged with an HTML comment pair, which Markdown does not render:

    **<!-- count: structures.types -->132<!-- /count --> building types**

The key names a count this tool knows how to compute from data/ (run with --list to see them all). The value is
a whole number in digits, or a number word such as "nine". A value that differs from the data is stale.

Usage:
  python3 tools/doccounts/doccounts.py [--docs docs] [--data data] [--list] [--verbose]

Exit 0 = every tagged count matches, 1 = stale counts or bad markers, 2 = bad usage. See docs/DATALINT.md.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from dataclasses import dataclass

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

OPEN_RE = re.compile(r"<!--\s*count:\s*([A-Za-z0-9_.\-]*)\s*-->")
PAIR_RE = re.compile(r"<!--\s*count:\s*([A-Za-z0-9_.\-]*)\s*-->(.*?)<!--\s*/count\s*-->")
CLOSE_RE = re.compile(r"<!--\s*/count\s*-->")

WORDS = {w: i for i, w in enumerate(
    "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen "
    "seventeen eighteen nineteen twenty".split())}

CODE_SPAN_RE = re.compile(r"(`+)(?:(?!\1).)+?\1")
FENCE_RE = re.compile(r"^\s*(```|~~~)")


# ------------------------------------------------------------------ counts computed from data/
def _load(data, rel):
    with open(os.path.join(data, rel), encoding="utf-8") as f:
        return json.load(f)


def _type_groups(data):
    folder = os.path.join(data, "structures", "types")
    return sorted(fn[:-5] for fn in os.listdir(folder) if fn.endswith(".json") and not fn.startswith("_"))


def _types(data, group):
    return len(_load(data, f"structures/types/{group}.json").get("types") or [])


def _pois(data):
    return [p for p in _load(data, "biomes/_pois.json").get("pois") or [] if isinstance(p, dict)]


def _templates(data, rel):
    return len(_load(data, rel).get("templates") or [])


COUNTS = {
    "structures.types": ("building types across every structures/types/*.json",
                         lambda d: sum(_types(d, g) for g in _type_groups(d))),
    "biomes": ("biomes listed in biomes/_index.json", lambda d: len(_load(d, "biomes/_index.json").get("biomes") or [])),
    "biomes.pois": ("POIs in biomes/_pois.json", lambda d: len(_pois(d))),
    "biomes.pois.dark": ("POIs in biomes/_pois.json with dark: true", lambda d: sum(1 for p in _pois(d) if p.get("dark") is True)),
    "quests.templates.story": ("templates in quests/story_templates.json",
                               lambda d: _templates(d, "quests/story_templates.json")),
    "quests.templates.dark": ("templates in quests/dark_templates.json",
                              lambda d: _templates(d, "quests/dark_templates.json")),
}
GROUP_PREFIX = "structures.types."   # structures.types.<group> = the types in structures/types/<group>.json


def count_spec(key, data):
    """(description, function) for a key, or None. Per-group structure keys follow the files that exist."""
    if key in COUNTS:
        return COUNTS[key]
    if key.startswith(GROUP_PREFIX):
        g = key[len(GROUP_PREFIX):]
        if os.path.isfile(os.path.join(data, "structures", "types", f"{g}.json")):
            return (f"building types in structures/types/{g}.json", lambda d: _types(d, g))
    return None


def all_keys(data):
    keys = set(COUNTS)
    try:
        keys |= {GROUP_PREFIX + g for g in _type_groups(data)}
    except OSError:
        pass
    return sorted(keys)


# ------------------------------------------------------------------ scanning the docs
@dataclass
class Claim:
    file: str
    line: int
    key: str
    text: str
    doc_value: int | None = None
    data_value: int | None = None
    problem: str = ""        # "" = ok, else why it fails

    @property
    def stale(self):
        return self.problem.startswith("stale")


def parse_value(text):
    t = text.strip().replace(",", "")
    if re.fullmatch(r"\d+", t):
        return int(t)
    return WORDS.get(t.lower())


def scan_text(text, rel):
    """Every tagged claim in one document, plus marker errors (open without close and the reverse).
    Fenced code blocks and inline code spans are skipped, so a doc can show the marker syntax."""
    claims = []
    fence = None
    for n, line in enumerate(text.splitlines(), 1):
        fm = FENCE_RE.match(line)
        if fence:
            if fm and fm.group(1) == fence:
                fence = None
            continue
        if fm:
            fence = fm.group(1)
            continue
        line = CODE_SPAN_RE.sub(lambda m: " " * len(m.group(0)), line)
        spans = []
        for m in PAIR_RE.finditer(line):
            spans.append(m.span())
            c = Claim(rel, n, m.group(1), m.group(2))
            c.doc_value = parse_value(m.group(2))
            if not c.key:
                c.problem = "marker has no count key"
            elif c.doc_value is None:
                c.problem = f"value {m.group(2)!r} is not a whole number"
            claims.append(c)
        rest = line
        for a, b in reversed(spans):
            rest = rest[:a] + rest[b:]
        for m in OPEN_RE.finditer(rest):
            claims.append(Claim(rel, n, m.group(1), "", problem="count marker is not closed on the same line"))
        for _m in CLOSE_RE.finditer(rest):
            claims.append(Claim(rel, n, "", "", problem="closing count marker without an opening one"))
    return claims


def scan_docs(docs_dir):
    claims = []
    for dirpath, dirnames, filenames in os.walk(docs_dir):
        dirnames.sort()
        for fn in sorted(filenames):
            if fn.endswith(".md"):
                full = os.path.join(dirpath, fn)
                with open(full, encoding="utf-8") as f:
                    rel = os.path.relpath(full, os.path.dirname(os.path.abspath(docs_dir))).replace(os.sep, "/")
                    claims += scan_text(f.read(), rel)
    return claims


def check(claims, data_dir):
    cache = {}
    for c in claims:
        if c.problem:
            continue
        spec = count_spec(c.key, data_dir)
        if spec is None:
            c.problem = f"unknown count key '{c.key}' (see --list)"
            continue
        if c.key not in cache:
            try:
                cache[c.key] = spec[1](data_dir)
            except (OSError, ValueError, AttributeError, TypeError) as e:
                cache[c.key] = e
        v = cache[c.key]
        if isinstance(v, Exception):
            c.problem = f"cannot compute '{c.key}' from the data: {v}"
            continue
        c.data_value = v
        if v != c.doc_value:
            c.problem = f"stale: the doc says {c.doc_value}, the data has {v}"
    return claims


def render(claims, verbose=False):
    lines = []
    for c in claims:
        if c.problem:
            lines.append(f"  {'STALE' if c.stale else 'ERROR'} {c.file}:{c.line} {c.key or '?'}: {c.problem}")
        elif verbose:
            lines.append(f"  ok    {c.file}:{c.line} {c.key} = {c.data_value}")
    stale = sum(1 for c in claims if c.stale)
    bad = sum(1 for c in claims if c.problem and not c.stale)
    files = len({c.file for c in claims})
    lines.append(f"doccounts: {len(claims)} tagged counts in {files} docs; {stale} stale, {bad} marker errors")
    return "\n".join(lines), stale, bad


def main(argv=None):
    ap = argparse.ArgumentParser(description="Check tagged counts in docs against the data.")
    ap.add_argument("--docs", default=os.path.join(REPO, "docs"), help="docs folder (default: the repo's docs/)")
    ap.add_argument("--data", default=os.path.join(REPO, "data"), help="data root (default: the repo's data/)")
    ap.add_argument("--list", action="store_true", help="list the count keys and their current values, then exit")
    ap.add_argument("--verbose", "-v", action="store_true", help="also print the counts that match")
    a = ap.parse_args(argv)
    for p, what in ((a.docs, "docs folder"), (a.data, "data root")):
        if not os.path.isdir(p):
            print(f"doccounts: {what} not found: {p}", file=sys.stderr)
            return 2
    if a.list:
        for key in all_keys(a.data):
            desc, fn = count_spec(key, a.data)
            try:
                val = fn(a.data)
            except (OSError, ValueError, AttributeError, TypeError) as e:
                val = f"error: {e}"
            print(f"{key:34} {val!s:>6}  {desc}")
        return 0
    text, stale, bad = render(check(scan_docs(a.docs), a.data), a.verbose)
    print(text)
    return 1 if stale or bad else 0


if __name__ == "__main__":
    sys.exit(main())
