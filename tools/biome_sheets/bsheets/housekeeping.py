"""Palette housekeeping findings that fall out of the same data: biome-local groups nothing uses, and
local ramps that are the same (or indistinguishable) in two biomes, which BIOMES.md art rule 7 says to
promote to _shared_palette.json."""
from __future__ import annotations

from .colour import set_distance
from .model import ROLES, Biome

RAMP_DUP_DE = 1.0  # below ~1 CIEDE2000 two ramps are indistinguishable side by side


def used_names(b: Biome) -> set[str]:
    raw = b.raw
    used = {raw["palette"]["roles"].get(r) for r in ROLES}
    used |= {s["group"] for s in raw.get("terrain", {}).get("strata", [])}
    used |= {g["group"] for g in raw.get("ground_cover", [])}
    for gs in b.flora_groups.values():
        used |= set(gs)
    m = raw.get("settlement", {}).get("materials", {})
    used |= set(m.get("walls", [])) | {m.get("frame"), m.get("roof")}
    used.discard(None)
    return used


def unused_local(biomes: list[Biome]) -> dict[str, list[str]]:
    out = {}
    for b in biomes:
        u = used_names(b)
        dead = [n for n in b.raw["palette"]["groups"] if n not in u]
        if dead:
            out[b.id] = dead
    return out


def ramp_duplicates(biomes: list[Biome]) -> list[dict]:
    items = [(b.id, n, b.groups[n]) for b in biomes for n in b.raw["palette"]["groups"] if n in b.groups]
    out = []
    for i in range(len(items)):
        for j in range(i + 1, len(items)):
            (ba, na, ga), (bb, nb, gb) = items[i], items[j]
            if ba == bb or not ga.labs or not gb.labs:
                continue
            same = [h.lower() for h in ga.hex] == [h.lower() for h in gb.hex]
            d = 0.0 if same else set_distance(ga.labs, gb.labs)
            if d < RAMP_DUP_DE:
                out.append({"a": f"{ba}.{na}", "b": f"{bb}.{nb}", "de": round(d, 2), "identical": same})
    out.sort(key=lambda x: (x["de"], x["a"], x["b"]))
    return out
