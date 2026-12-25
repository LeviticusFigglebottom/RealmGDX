"""Distinctness metrics: role-matched palette distance (CIEDE2000) and feature Jaccard."""
from __future__ import annotations

from dataclasses import dataclass, field
from itertools import combinations

from .colour import lab_to_lch, set_distance
from .model import CHANNEL_WEIGHTS, Biome

# A channel one biome has and the other lacks (no flora, no ground cover) counts as this far apart:
# roughly "a clearly different colour family" in CIEDE2000.
ABSENCE_DE = 40.0

# Flag thresholds (calibrated on the 37 biomes; see docs/BIOME_SHEETS.md).
LOOKALIKE_DE = 15.0    # palette distance below this AND ...
LOOKALIKE_J = 0.20     # ... feature overlap at or above this = look-alike pair
PALETTE_TWIN_DE = 8.0   # palette distance below this = near-identical palette, whatever the features
FEATURE_TWIN_J = 0.30   # feature overlap at or above this = same content, whatever the palette


@dataclass
class Pair:
    a: str
    b: str
    palette_de: float
    channel_de: dict[str, float]
    jaccard: float
    shared_features: list[str]
    flags: list[str] = field(default_factory=list)

    @property
    def score(self) -> float:
        """Similarity in 0..1 for ranking: 1 = identical palette and features."""
        pal = max(0.0, 1.0 - self.palette_de / ABSENCE_DE)
        return round(0.6 * pal + 0.4 * self.jaccard, 4)


def palette_distance(x: Biome, y: Biome) -> tuple[float, dict[str, float]]:
    per, tot, wsum = {}, 0.0, 0.0
    for ch, w in CHANNEL_WEIGHTS.items():
        a, b = x.channels.get(ch) or [], y.channels.get(ch) or []
        if not a and not b:
            continue
        d = set_distance(a, b) if (a and b) else ABSENCE_DE
        per[ch] = round(d, 2)
        tot += w * d
        wsum += w
    return (tot / wsum if wsum else 0.0), per


def jaccard(a: set, b: set) -> float:
    if not a and not b:
        return 0.0
    return len(a & b) / len(a | b)


def classify(p: Pair) -> list[str]:
    flags = []
    if p.palette_de < LOOKALIKE_DE and p.jaccard >= LOOKALIKE_J:
        flags.append("look-alike")
    if p.palette_de < PALETTE_TWIN_DE:
        flags.append("palette-twin")
    if p.jaccard >= FEATURE_TWIN_J:
        flags.append("feature-twin")
    return flags


def all_pairs(biomes: list[Biome]) -> list[Pair]:
    feats = {b.id: b.features() for b in biomes}
    out = []
    for x, y in combinations(biomes, 2):
        de, per = palette_distance(x, y)
        j = jaccard(feats[x.id], feats[y.id])
        p = Pair(x.id, y.id, round(de, 2), per, round(j, 3), sorted(feats[x.id] & feats[y.id]))
        p.flags = classify(p)
        out.append(p)
    out.sort(key=lambda p: (-p.score, p.a, p.b))
    return out


def nearest(pairs: list[Pair], bid: str) -> Pair | None:
    best = None
    for p in pairs:
        if bid in (p.a, p.b) and (best is None or p.score > best.score):
            best = p
    return best


def look_stats(b: Biome) -> dict[str, float]:
    """Mean lightness and chroma of what you see (ground, cliff, accent, flora, ground cover).

    Glow groups are left out: they are small night accents (BIOMES.md art rule 3), and one saturated
    glow ramp would otherwise decide a biome's "colourfulness".
    """
    labs = []
    for n in b.visible_groups():
        g = b.groups[n]
        if not g.glow:
            labs.extend(g.labs)
    if not labs:
        return {"L": 0.0, "C": 0.0}
    lch = [lab_to_lch(l) for l in labs]
    return {"L": round(sum(v[0] for v in lch) / len(lch), 2), "C": round(sum(v[1] for v in lch) / len(lch), 2)}
