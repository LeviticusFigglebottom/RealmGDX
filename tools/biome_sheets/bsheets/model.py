"""Loads biome files and derives what the sheets and metrics need: resolved groups, the visual
channels (ground, canopy, ...) and the feature sets."""
from __future__ import annotations

import json
import os
import re
from dataclasses import dataclass, field

from .colour import hex_to_lab
from .palette import Group, Resolver, load_reference, load_shared

# Groups each existing reference Flora op paints with (reference/game/world/flora.gd).
FLORA_OP_GROUPS = {
    "oak": ["bark", "oakleaf"],
    "birch": ["birch", "birchleaf"],
    "pine": ["pinebark", "pine"],
    "dead": ["deadwood"],
    "bush": ["bush"],
    "fern": ["fern"],
    "mushrooms": ["capred", "capbrown", "stem"],
    "stump": ["bark", "plank"],
    "fallen_log": ["bark", "deadwood", "moss"],
    "boulder": ["stone", "moss"],
}
# Ops that make a tree (a trunk taller than the player). Planned ops are trees when their name says so.
TREE_OPS = {"oak", "birch", "pine", "dead"}
PLANNED_TREES = {"fruit_tree", "rowan", "yew", "palm", "willow", "mangrove", "juniper", "flat_crown", "baobab",
                 "giant_cap", "hawthorn"}
DEAD_OPS = {"dead"}

# Visual channels and their weights in the palette distance (docs/BIOME_SHEETS.md, "Distinctness").
CHANNEL_WEIGHTS = {
    "top": 3.0,      # the ground you see most
    "canopy": 2.0,   # everything flora paints
    "cliff": 1.5,
    "accent": 1.0,
    "sub": 1.0,
    "cover": 0.75,   # single-voxel ground cover
    "water": 0.5,
    "path": 0.5,
    "shore": 0.5,
    "deep": 0.25,
}
ROLES = ("top", "sub", "deep", "cliff", "path", "shore", "accent")


@dataclass
class Biome:
    id: str
    raw: dict
    groups: dict[str, Group] = field(default_factory=dict)       # every group the biome uses, resolved
    channels: dict[str, list] = field(default_factory=dict)       # channel -> list of Lab shades
    flora_groups: dict[str, list[str]] = field(default_factory=dict)
    overlay: bool = False
    layer: str = "surface"
    missing: list[str] = field(default_factory=list)

    @property
    def name(self) -> str:
        return self.raw.get("name", self.id)

    def features(self) -> set[str]:
        b = self.raw
        f = {f"flora:{x['species']}" for x in b.get("flora", [])}
        f |= {f"poi:{p['poi']}" for p in b.get("pois", [])}
        f |= {f"bld:{s}" for s in b.get("settlement", {}).get("special_buildings", [])}
        return f

    def tree_species(self, living_only: bool = True) -> list[str]:
        out = []
        for fl in self.raw.get("flora", []):
            op = fl["op"]
            base = op.split(":", 1)[1] if op.startswith("planned:") else op
            if op in TREE_OPS or base in PLANNED_TREES:
                if living_only and op in DEAD_OPS:
                    continue
                out.append(fl["species"])
        return out

    def visible_groups(self) -> list[str]:
        """Group names you see in the landscape: ground, cliff, accent, flora and ground cover."""
        pal = self.raw["palette"]["roles"]
        names = [pal.get("top"), pal.get("cliff"), pal.get("accent")]
        for gs in self.flora_groups.values():
            names.extend(gs)
        names.extend(gc["group"] for gc in self.raw.get("ground_cover", []) if gc.get("density", 0) > 0)
        out = []
        for n in names:
            if n and n in self.groups and n not in out:
                out.append(n)
        return out

    def all_labs(self) -> list:
        out = []
        for v in self.channels.values():
            out.extend(v)
        return out


def _flora_groups(fl: dict, available: set[str]) -> list[str]:
    op = fl["op"]
    base = list(FLORA_OP_GROUPS.get(op, []))
    over = fl.get("palette", {})
    base = [over.get(g, g) for g in base]
    for v in over.values():
        if v not in base:
            base.append(v)
    if op.startswith("planned:") and fl.get("recipe"):
        # A planned op paints with whatever groups its recipe names.
        for tok in re.findall(r"[a-z_]+", fl["recipe"]):
            if tok in available and tok not in base:
                base.append(tok)
    return base


def build_biome(raw: dict, res: Resolver, index_row: dict | None = None) -> Biome:
    b = Biome(raw["id"], raw)
    pal = raw["palette"]
    if index_row:
        b.overlay = bool(index_row.get("overlay"))
        b.layer = index_row.get("layer", "surface")
    names: list[str] = []

    def use(n):
        if n and n not in names and n != "none":
            names.append(n)

    for r in ROLES:
        use(pal["roles"].get(r))
    for n in pal["groups"]:
        use(n)
    for n in pal["inherit"]:
        use(n)
    for st in raw.get("terrain", {}).get("strata", []):
        use(st["group"])
    for gc in raw.get("ground_cover", []):
        use(gc["group"])
    available = set(pal["groups"]) | set(pal["inherit"]) | set(res.shared)
    for fl in raw.get("flora", []):
        gs = _flora_groups(fl, available)
        b.flora_groups[fl["species"]] = gs
        for g in gs:
            use(g)
    mats = raw.get("settlement", {}).get("materials", {})
    for w in mats.get("walls", []):
        use(w)
    use(mats.get("frame"))
    use(mats.get("roof"))

    for n in names:
        g = res.resolve(raw, n)
        b.groups[n] = g
        if g.source == "missing":
            b.missing.append(n)

    def labs(ns):
        out = []
        for n in ns:
            g = b.groups.get(n)
            if g:
                out.extend(g.labs)
        return out

    for r in ROLES:
        n = pal["roles"].get(r)
        if n:
            b.channels[r] = labs([n])
    canopy = []
    for gs in b.flora_groups.values():
        for g in gs:
            if g not in canopy:
                canopy.append(g)
    b.channels["canopy"] = labs(canopy)
    b.channels["cover"] = labs([gc["group"] for gc in raw.get("ground_cover", []) if gc.get("density", 0) > 0])
    tint = raw.get("water", {}).get("tint")
    b.channels["water"] = [hex_to_lab(tint)] if tint else []
    return b


def load_biomes(data_dir: str, ref_path: str | None = None) -> tuple[list[Biome], Resolver]:
    """Loads every `<id>.json` in data_dir; files starting with `_` are shared tables, not biomes."""
    if ref_path is None:
        ref_path = os.path.normpath(os.path.join(data_dir, "..", "..", "reference", "game", "world",
                                                 "voxel_palette.gd"))
    ref = load_reference(ref_path) if os.path.exists(ref_path) else {}
    shared_path = os.path.join(data_dir, "_shared_palette.json")
    shared = load_shared(shared_path) if os.path.exists(shared_path) else {}
    res = Resolver(ref, shared)
    index = {}
    ip = os.path.join(data_dir, "_index.json")
    if os.path.exists(ip):
        with open(ip, encoding="utf-8") as f:
            index = {r["id"]: r for r in json.load(f).get("biomes", [])}
    out = []
    for fn in sorted(os.listdir(data_dir)):
        if fn.startswith("_") or not fn.endswith(".json"):
            continue
        with open(os.path.join(data_dir, fn), encoding="utf-8") as f:
            raw = json.load(f)
        out.append(build_biome(raw, res, index.get(raw["id"])))
    return out, res
