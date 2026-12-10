"""Checks the machine-checkable parts of each biome's `distinct_from` sentence against the data.

`distinct_from` is free text ("one sentence on what no other biome has", BIOMES.md section 4). Two kinds
of check run on it:

* colour words ("pink", "blue", "near-black", ...) must be present in the biome's resolved groups or
  water tint; a colour word next to "glow"/"glowing" must be present in a glow group;
* a table of phrase rules (superlatives, "no plants", "N tree species", "brighter than X", ...) compared
  with the numbers.

Each result is pass, fail (the numbers contradict the claim), or check (a uniqueness wording the data
can only partly confirm). Anything not covered is left to the reviewer, who reads it on the sheet.
"""
from __future__ import annotations

import re
import statistics
from dataclasses import dataclass

from .colour import lab_to_lch, set_distance
from .metrics import look_stats
from .model import Biome

TOL = 1.0  # L*/C* tolerance for "the most ..." rules: within this of the leader counts as a tie


def _in_hue(h, lo, hi):
    return lo <= h < hi if lo <= hi else (h >= lo or h < hi)


# Colour words -> predicate on (L, C, h) in CIELCh. Hue ranges were set from sample shades (see tests).
COLOURS = {
    "white": lambda L, C, h: L >= 88 and C <= 12,
    "black": lambda L, C, h: L <= 20,
    "grey": lambda L, C, h: C <= 12 and 20 < L < 88,
    "silver": lambda L, C, h: C <= 14 and L >= 55,
    "red": lambda L, C, h: _in_hue(h, 15, 50) and C >= 35,
    "rust": lambda L, C, h: _in_hue(h, 30, 65) and C >= 25 and L <= 60,
    "orange": lambda L, C, h: _in_hue(h, 40, 72) and C >= 40 and L >= 40,
    "gold": lambda L, C, h: _in_hue(h, 70, 108) and C >= 30 and L >= 50,
    "yellow": lambda L, C, h: _in_hue(h, 75, 110) and C >= 35 and L >= 55,
    "ochre": lambda L, C, h: _in_hue(h, 55, 95) and C >= 20 and 30 <= L <= 75,
    "green": lambda L, C, h: _in_hue(h, 100, 170) and C >= 12,
    "teal": lambda L, C, h: _in_hue(h, 165, 235) and C >= 12,
    "blue": lambda L, C, h: _in_hue(h, 230, 300) and C >= 12,
    "violet": lambda L, C, h: _in_hue(h, 285, 345) and C >= 10,
    "pink": lambda L, C, h: _in_hue(h, 330, 20) and C >= 8 and L >= 60,
    "rose": lambda L, C, h: _in_hue(h, 330, 20) and C >= 12 and L >= 45,
    "brown": lambda L, C, h: _in_hue(h, 30, 100) and 6 <= C <= 50 and L <= 50,
    "pastel": lambda L, C, h: L >= 62 and 6 <= C <= 40,
}
SYNONYMS = {"gray": "grey", "turquoise": "teal", "purple": "violet", "golden": "gold", "sulfur": "yellow",
            "sulphur": "yellow", "multicolour": None, "red-brown": "red"}
GLOW_WORDS = {"glow", "glowing", "glows"}
NUMBERS = {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6}


@dataclass
class ClaimResult:
    biome: str
    phrase: str
    status: str   # pass | fail | check
    detail: str


def _tokens(text):
    return [t for t in re.split(r"[^a-z]+", text.lower()) if t]


def _colour_of(tok):
    tok = SYNONYMS.get(tok, tok)
    return tok if tok in COLOURS else None


def _has_colour(labs, word):
    pred = COLOURS[word]
    return any(pred(*lab_to_lch(l)) for l in labs)


def _glow_bound(toks: list[str]) -> set[int]:
    """Indices of colour words that describe a glow: right before a glow word ("orange glow"), or in the
    run of colour words right after one ("glowing blue/rose crystal")."""
    bound = set()
    for i, t in enumerate(toks):
        if t not in GLOW_WORDS:
            continue
        if i > 0 and _colour_of(toks[i - 1]):
            bound.add(i - 1)
        j = i + 1
        while j < len(toks) and _colour_of(toks[j]):
            bound.add(j)
            j += 1
    return bound


def colour_claims(b: Biome) -> list[ClaimResult]:
    text = b.raw.get("distinct_from", "")
    all_labs = [l for g in b.groups.values() for l in g.labs] + (b.channels.get("water") or [])
    glow_labs = [l for g in b.groups.values() if g.glow for l in g.labs]
    out = []
    seen = set()
    # Hyphen compounds ("grey-white", "green-brown") name a blend: either word present is enough.
    compounds = []
    for m in re.finditer(r"[A-Za-z]+(?:-[A-Za-z]+)+", text):
        ws = [_colour_of(w) for w in m.group(0).lower().split("-")]
        ws = [w for w in ws if w]
        if len(ws) >= 2:
            compounds.append(ws)
    toks = _tokens(text)
    glow_idx = _glow_bound(toks)
    for ws in compounds:
        key = "-".join(ws)
        seen.update(ws)
        ok = any(_has_colour(all_labs, w) for w in ws)
        out.append(ClaimResult(b.id, key, "pass" if ok else "fail",
                               "present in the palette" if ok else f"no {' or '.join(ws)} shade anywhere"))
    for i, t in enumerate(toks):
        w = _colour_of(t)
        if not w:
            continue
        if i in glow_idx:
            if f"{w} glow" in seen:
                continue
            seen.add(f"{w} glow")
            ok = _has_colour(glow_labs, w)
            out.append(ClaimResult(b.id, f"{w} glow", "pass" if ok else "fail",
                                   "a glow group has it" if ok else f"no glow group has a {w} shade"))
        elif w not in seen:
            seen.add(w)
            ok = _has_colour(all_labs, w)
            out.append(ClaimResult(b.id, w, "pass" if ok else "fail",
                                   "present in the palette" if ok else f"no {w} shade in any group or the water tint"))
    if any(t in GLOW_WORDS for t in toks) and not any("glow" in r.phrase for r in out):
        ok = bool(glow_labs)
        out.append(ClaimResult(b.id, "glow", "pass" if ok else "fail",
                               "has a glow group" if ok else "no glow group"))
    return out


def _leader(biomes, key, pool=None, reverse=True):
    pool = [x for x in biomes if (pool is None or pool(x))]
    vals = sorted(((key(x), x.id) for x in pool), reverse=reverse)
    return vals


def rule_claims(b: Biome, biomes: list[Biome]) -> list[ClaimResult]:
    text = b.raw.get("distinct_from", "").lower()
    res: list[ClaimResult] = []
    by_id = {x.id: x for x in biomes}

    def add(phrase, ok, detail, status=None):
        res.append(ClaimResult(b.id, phrase, status or ("pass" if ok else "fail"), detail))

    if re.search(r"\bno plants\b", text):
        fl = [f["species"] for f in b.raw.get("flora", [])]
        add("no plants", not fl, "flora list is empty" if not fl else f"flora lists {', '.join(fl)}")
    if re.search(r"\b(zero|no) trees\b|\btreeless\b", text):
        t = b.tree_species(living_only=False)
        add("no trees", not t, "no tree flora" if not t else f"tree flora: {', '.join(t)}")
    if re.search(r"single-species", text):
        t = b.tree_species()
        add("single tree species", len(t) == 1, f"living tree species: {', '.join(t) or 'none'}")
    m = re.search(r"\b(one|two|three|four|five|six|\d) tree species\b", text)
    if m:
        n = NUMBERS.get(m.group(1)) or int(m.group(1))
        t = b.tree_species()
        add(f"{n} tree species", len(t) == n, f"living tree species ({len(t)}): {', '.join(t) or 'none'}")
    if re.search(r"tallest relief", text):
        vals = _leader(biomes, lambda x: x.raw["terrain"]["relief_m"])
        top_v, top_id = vals[0]
        mine = b.raw["terrain"]["relief_m"]
        add("tallest relief", mine >= top_v, f"relief_m {mine}; highest is {top_id} at {top_v}")
    if re.search(r"^flat\b|\bflat[ ,]", text):
        med = statistics.median(x.raw["terrain"]["relief_m"] for x in biomes)
        mine = b.raw["terrain"]["relief_m"]
        add("flat", mine <= med, f"relief_m {mine}; median of all biomes {med}")
    if re.search(r"nothing burns", text):
        f = b.raw.get("matter", {}).get("fire_spread_mult")
        add("nothing burns", f is not None and f <= 0.1, f"matter.fire_spread_mult = {f}")
    m = re.search(r"(\d+)x trees", text)
    if m:
        k = int(m.group(1))

        def tmax(x):
            s = [f["scale"][1] for f in x.raw.get("flora", []) if f["species"] in x.tree_species()]
            return max(s) if s else 0.0
        # Flora `scale` multiplies the op's normal size, so "3x trees" means a scale of about 3.
        others = [tmax(x) for x in biomes if x.id != b.id and tmax(x) > 0]
        med = statistics.median(others) if others else 0.0
        add(f"{k}x trees", tmax(b) >= k,
            f"largest tree scale {tmax(b)} (1.0 = normal size); other biomes' median largest {med}")
    if re.search(r"only painted-wall", text):
        def painted(x):
            return [w for w in x.raw.get("settlement", {}).get("materials", {}).get("walls", []) if "paint" in w]
        others = [x.id for x in biomes if x.id != b.id and painted(x)]
        add("only painted walls", bool(painted(b)) and not others,
            f"painted wall groups here: {painted(b) or 'none'}; elsewhere: {others or 'none'}")
    if re.search(r"only biome that spreads|only .*overlay", text):
        ov = [x.id for x in biomes if x.overlay]
        add("only overlay", ov == [b.id],
            f"_index.json marks {len(ov)} overlays: {', '.join(ov)}" + (
                ". The data cannot tell whether only this one spreads; check the wording" if len(ov) > 1 else ""),
            status="check" if len(ov) > 1 and b.overlay else None)
    m = re.search(r"brightest (\w+)", text)
    if m:
        cat = m.group(1)
        pool = (lambda x: bool(x.tree_species())) if cat in ("forest", "wood", "woodland") else None
        vals = _leader(biomes, lambda x: look_stats(x)["L"], pool)
        mine = look_stats(b)["L"]
        top_v, top_id = vals[0]
        add(f"brightest {cat}", mine >= top_v - TOL,
            f"mean L* {mine}; brightest {'tree biome' if pool else 'biome'} is {top_id} at {top_v}")
    m = re.search(r"brighter (?:and \w+ )?than (\w+)", text)
    if m and m.group(1) in by_id:
        o = by_id[m.group(1)]
        a, c = look_stats(b)["L"], look_stats(o)["L"]
        add(f"brighter than {o.id}", a > c, f"mean L* {a} vs {c}")
    m = re.search(r"gentler than (\w+)", text)
    if m and m.group(1) in by_id:
        o = by_id[m.group(1)]
        a, c = b.raw["tone"]["dread"], o.raw["tone"]["dread"]
        add(f"gentler than {o.id}", a < c, f"tone.dread {a} vs {c}")
    if re.search(r"maximum colou?r|most colou?rful", text):
        vals = _leader(biomes, lambda x: look_stats(x)["C"])
        mine = look_stats(b)["C"]
        top_v, top_id = vals[0]
        add("maximum colour", mine >= top_v - TOL, f"mean C* {mine} (glow left out); highest is {top_id} at {top_v}")
    if re.search(r"desaturated", text):
        vals = _leader(biomes, lambda x: look_stats(x)["C"], reverse=False)
        mine = look_stats(b)["C"]
        low_v, low_id = vals[0]
        rank = [v[1] for v in vals].index(b.id) + 1
        add("desaturated", mine <= low_v + TOL,
            f"mean C* {mine} (glow left out), rank {rank} of {len(vals)} from least saturated; lowest is "
            f"{low_id} at {low_v}")
    if re.search(r"most alien surface", text):
        def iso(x):
            mine_top = x.channels.get("top") or []
            ds = [(set_distance(mine_top, y.channels["top"]), y.id) for y in biomes
                  if y.id != x.id and y.channels.get("top")]
            return min(ds) if ds else (0.0, "")
        vals = _leader(biomes, lambda x: iso(x)[0])
        mine, near = iso(b)
        top_v, top_id = vals[0]
        add("most alien surface", mine >= top_v - TOL,
            f"top ground is {mine:.2f} from the nearest other top ground ({near}); the most isolated top "
            f"ground is {top_id} at {top_v:.2f}")
    return res


def check_all(biomes: list[Biome]) -> dict[str, list[ClaimResult]]:
    return {b.id: colour_claims(b) + rule_claims(b, biomes) for b in biomes}
