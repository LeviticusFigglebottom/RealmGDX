#!/usr/bin/env python3
"""doccounts: check that tagged numeric claims in the design docs still match the data.

A count in a doc is tagged with an HTML comment pair, which Markdown does not render:

    **<!-- count: structures.types -->132<!-- /count --> building types**

The key names a count this tool knows how to compute from data/ (run with --list to see them all). The value is
a whole number in digits, or a number word such as "nine". A value that differs from the data is stale.

Key families whose last part names something in the data (a name the data lacks is an unknown key, not a 0):
  structures.types.<group>        building types in structures/types/<group>.json
  dialogue.file.<stem>.symbols    symbols / fragments in themes/fantasy/dialogue/<stem>.json
  dialogue.file.<stem>.fragments  (a fragment is one alternative line of a symbol)
  dialogue.children.<prefix>      symbols named <prefix>.<leaf>; catch-all leaves generic/any/default don't count
  dialogue.cases.<symbol>         distinct `path == value` / `has:path:value` cases in the symbol's `when` lists
  dialogue.symbol.<symbol>        fragments in one symbol
  cultures.kind.<kind>            registry cultures (cultures/_index.json) of that kind / rollout
  cultures.rollout.<rollout>
The two per-symbol families run to hundreds of keys, so --list shows them only with --all.

Usage:
  python3 tools/doccounts/doccounts.py [--docs docs] [--data data] [--list [--all]] [--verbose]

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
_LOADED = {}


def _load(data, rel):
    """Parsed JSON, re-read whenever the file's size or mtime changes (the dialogue keys read the same files often)."""
    path = os.path.abspath(os.path.join(data, rel))
    st = os.stat(path)
    stamp = (st.st_mtime_ns, st.st_size)
    hit = _LOADED.get(path)
    if hit is None or hit[0] != stamp:
        with open(path, encoding="utf-8") as f:
            hit = _LOADED[path] = (stamp, json.load(f))
    return hit[1]


def _type_groups(data):
    folder = os.path.join(data, "structures", "types")
    return sorted(fn[:-5] for fn in os.listdir(folder) if fn.endswith(".json") and not fn.startswith("_"))


def _types(data, group):
    return len(_load(data, f"structures/types/{group}.json").get("types") or [])


def _pois(data):
    return [p for p in _load(data, "biomes/_pois.json").get("pois") or [] if isinstance(p, dict)]


def _templates(data, rel):
    return len(_load(data, rel).get("templates") or [])


# ---- dialogue (docs/DIALOGUE.md). The theme pack is data/themes/fantasy/dialogue; core files are data/dialogue.
DIALOGUE_THEME = "themes/fantasy/dialogue"
FALLBACK_LEAVES = {"generic", "any", "default"}   # catch-all children that are not a kind of their own
CASE_RE = re.compile(r"^\s*(?:[A-Za-z0-9_.]+\s*==\s*\S+|has:[A-Za-z0-9_.]+:\S+)\s*$")


def _dialogue_files(data):
    """Theme dialogue files that hold symbols (lexicon.json has none), by stem."""
    folder = os.path.join(data, DIALOGUE_THEME)
    out = []
    for fn in sorted(os.listdir(folder)):
        if fn.endswith(".json") and not fn.startswith("_"):
            if isinstance(_load(data, f"{DIALOGUE_THEME}/{fn}").get("symbols"), dict):
                out.append(fn[:-5])
    return out


def _symbols(data, stem):
    return _load(data, f"{DIALOGUE_THEME}/{stem}.json").get("symbols") or {}


def _all_symbols(data):
    """Every symbol in the pack. All theme dialogue files share one namespace (DIALOGUE.md §3)."""
    out = {}
    for stem in _dialogue_files(data):
        out.update(_symbols(data, stem))
    return out


def _fragments(sym):
    return len(sym) if isinstance(sym, list) else 1


def _child_counts(symbols):
    """{prefix: number of symbols <prefix>.<leaf>} (one more segment), not counting the catch-all leaves
    generic, any and default."""
    out = {}
    for k in symbols:
        prefix, dot, leaf = k.rpartition(".")
        if dot and leaf not in FALLBACK_LEAVES:
            out[prefix] = out.get(prefix, 0) + 1
    return out


def _children(data, prefix):
    return _child_counts(_all_symbols(data)).get(prefix, 0)


def _cases(sym):
    """Distinct case predicates in a symbol's fragments: `path == value` or `has:path:value` in a when list."""
    seen = set()
    for f in sym if isinstance(sym, list) else [sym]:
        if isinstance(f, dict):
            for p in f.get("when") or []:
                if isinstance(p, str) and CASE_RE.match(p):
                    seen.add(re.sub(r"\s+", "", p))
    return len(seen)


def _refusal_reasons(data):
    """refusal.<reason>_why: every refusal reason has a "Why?" line."""
    return sum(1 for k in _all_symbols(data) if re.fullmatch(r"refusal\.[a-z_]+_why", k))


# ---- cultures (docs/CULTURES.md)
def _culture_registry(data):
    return [c for c in _load(data, "cultures/_index.json").get("cultures") or [] if isinstance(c, dict)]


def _culture_files(data):
    folder = os.path.join(data, "cultures")
    return sorted(fn[:-5] for fn in os.listdir(folder) if fn.endswith(".json") and not fn.startswith("_"))


def _shared(data, key):
    return _load(data, "cultures/_shared.json").get(key)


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
    # dialogue
    "dialogue.symbols": ("symbols across the fantasy dialogue pack",
                         lambda d: sum(len(_symbols(d, s)) for s in _dialogue_files(d))),
    "dialogue.fragments": ("fragments (alternative lines) across the fantasy dialogue pack",
                           lambda d: sum(_fragments(v) for s in _dialogue_files(d) for v in _symbols(d, s).values())),
    "dialogue.refusal_reasons": ("refusal reasons (refusal.<reason>_why symbols)", _refusal_reasons),
    "dialogue.core.bark_triggers": ("bark triggers in dialogue/barks.json",
                                    lambda d: len(_load(d, "dialogue/barks.json").get("triggers") or [])),
    "dialogue.core.idle_roles": ("roles with an idle bark in dialogue/barks.json",
                                 lambda d: len(_load(d, "dialogue/barks.json").get("idle_roles") or [])),
    "dialogue.core.document_generators": ("text generators in dialogue/documents.json",
                                          lambda d: len(_load(d, "dialogue/documents.json").get("generators") or [])),
    "dialogue.core.judged_deeds": ("deed kinds in the judgement table of dialogue/deed_surfacing.json",
                                   lambda d: len(_load(d, "dialogue/deed_surfacing.json")["judgement"]["deeds"])),
    "dialogue.core.offer_bands": ("haggling offer bands in dialogue/attitudes.json",
                                  lambda d: len(_load(d, "dialogue/attitudes.json")["haggle"]["offer_bands"])),
    # cultures
    "cultures.files": ("culture files cultures/<id>.json", lambda d: len(_culture_files(d))),
    "cultures.traits": ("person traits (cultures/_shared.json trait_order)", lambda d: len(_shared(d, "trait_order"))),
    "cultures.values": ("value tokens in cultures/_shared.json", lambda d: len(_shared(d, "values"))),
    "cultures.policy_tags": ("policy tags in cultures/_shared.json", lambda d: len(_shared(d, "policy_tags"))),
    "cultures.epithet_tags": ("distinct epithet tags in cultures/_shared.json epithet_triggers",
                              lambda d: len({t.get("tag") for t in _shared(d, "epithet_triggers")
                                             if isinstance(t, dict)})),
    "cultures.religion.domains": ("deity domains in cultures/_religion.json",
                                  lambda d: len(_load(d, "cultures/_religion.json")["domains"])),
    "cultures.myth.beats": ("myth beats in cultures/_myth.json",
                            lambda d: len(_load(d, "cultures/_myth.json")["beats"])),
    "cultures.myth.samples": ("sample myths in themes/fantasy/cultures/_myth.json",
                              lambda d: len(_load(d, "themes/fantasy/cultures/_myth.json")["samples"])),
}
GROUP_PREFIX = "structures.types."   # structures.types.<group> = the types in structures/types/<group>.json
FILE_PREFIX = "dialogue.file."       # dialogue.file.<stem>.symbols / .fragments: themes/fantasy/dialogue/<stem>.json
CHILDREN_PREFIX = "dialogue.children."   # dialogue.children.<prefix> = symbols <prefix>.<leaf>, catch-alls excluded
CASES_PREFIX = "dialogue.cases."     # dialogue.cases.<symbol> = distinct `x == v` / `has:x:v` cases in its fragments
SYMBOL_PREFIX = "dialogue.symbol."   # dialogue.symbol.<symbol> = fragments in that one symbol
KIND_PREFIX = "cultures.kind."       # cultures.kind.<kind> = registry cultures of that kind
ROLLOUT_PREFIX = "cultures.rollout."   # cultures.rollout.<rollout> = registry cultures with that rollout


def count_spec(key, data):
    """(description, function) for a key, or None. Per-group structure keys follow the files that exist."""
    if key in COUNTS:
        return COUNTS[key]
    if key.startswith(GROUP_PREFIX):
        g = key[len(GROUP_PREFIX):]
        if os.path.isfile(os.path.join(data, "structures", "types", f"{g}.json")):
            return (f"building types in structures/types/{g}.json", lambda d: _types(d, g))
        return None
    try:
        return _dynamic_spec(key, data)
    except (OSError, ValueError, AttributeError, TypeError, KeyError):
        return None


def _dynamic_spec(key, data):
    """Keys whose last part names something in the data. A name the data does not have is an unknown key, so a
    typo in a marker is an error rather than a silent zero."""
    if key.startswith(FILE_PREFIX):
        stem, _, what = key[len(FILE_PREFIX):].rpartition(".")
        if stem in _dialogue_files(data):
            if what == "symbols":
                return (f"symbols in {DIALOGUE_THEME}/{stem}.json", lambda d: len(_symbols(d, stem)))
            if what == "fragments":
                return (f"fragments in {DIALOGUE_THEME}/{stem}.json",
                        lambda d: sum(_fragments(v) for v in _symbols(d, stem).values()))
        return None
    if key.startswith(CHILDREN_PREFIX):
        prefix = key[len(CHILDREN_PREFIX):]
        if prefix and _children(data, prefix):
            return (f"dialogue symbols {prefix}.<leaf> (not generic/any/default)", lambda d: _children(d, prefix))
        return None
    if key.startswith(CASES_PREFIX):
        sym = key[len(CASES_PREFIX):]
        if sym in _all_symbols(data) and _cases(_all_symbols(data)[sym]):
            return (f"distinct when-cases in dialogue symbol {sym}", lambda d: _cases(_all_symbols(d)[sym]))
        return None
    if key.startswith(SYMBOL_PREFIX):
        sym = key[len(SYMBOL_PREFIX):]
        if sym in _all_symbols(data):
            return (f"fragments in dialogue symbol {sym}", lambda d: _fragments(_all_symbols(d)[sym]))
        return None
    for prefix, field in ((KIND_PREFIX, "kind"), (ROLLOUT_PREFIX, "rollout")):
        if key.startswith(prefix):
            v = key[len(prefix):]
            if any(c.get(field) == v for c in _culture_registry(data)):
                return (f"cultures in cultures/_index.json with {field} {v}",
                        lambda d: sum(1 for c in _culture_registry(d) if c.get(field) == v))
            return None
    return None


def all_keys(data, everything=False):
    """Every key the data supports. Per-symbol keys (dialogue.cases.*, dialogue.symbol.*) run to hundreds, so they
    are listed only with everything=True (--list --all)."""
    keys = set(COUNTS)
    families = [
        lambda: {GROUP_PREFIX + g for g in _type_groups(data)},
        lambda: {f"{FILE_PREFIX}{s}.{w}" for s in _dialogue_files(data) for w in ("symbols", "fragments")},
        lambda: {CHILDREN_PREFIX + p for p in _child_counts(_all_symbols(data))},
        lambda: {KIND_PREFIX + c["kind"] for c in _culture_registry(data) if isinstance(c.get("kind"), str)},
        lambda: {ROLLOUT_PREFIX + c["rollout"] for c in _culture_registry(data) if isinstance(c.get("rollout"), str)},
    ]
    if everything:
        families += [
            lambda: {CASES_PREFIX + k for k, v in _all_symbols(data).items() if _cases(v)},
            lambda: {SYMBOL_PREFIX + k for k in _all_symbols(data)},
        ]
    for fam in families:
        try:
            keys |= fam()
        except (OSError, ValueError, AttributeError, TypeError, KeyError):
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
            except (OSError, ValueError, AttributeError, TypeError, KeyError) as e:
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
    ap.add_argument("--all", action="store_true", help="with --list, also list the per-symbol dialogue keys")
    ap.add_argument("--verbose", "-v", action="store_true", help="also print the counts that match")
    a = ap.parse_args(argv)
    for p, what in ((a.docs, "docs folder"), (a.data, "data root")):
        if not os.path.isdir(p):
            print(f"doccounts: {what} not found: {p}", file=sys.stderr)
            return 2
    if a.list:
        for key in all_keys(a.data, a.all):
            desc, fn = count_spec(key, a.data)
            try:
                val = fn(a.data)
            except (OSError, ValueError, AttributeError, TypeError, KeyError) as e:
                val = f"error: {e}"
            print(f"{key:34} {val!s:>6}  {desc}")
        return 0
    text, stale, bad = render(check(scan_docs(a.docs), a.data), a.verbose)
    print(text)
    return 1 if stale or bad else 0


if __name__ == "__main__":
    sys.exit(main())
