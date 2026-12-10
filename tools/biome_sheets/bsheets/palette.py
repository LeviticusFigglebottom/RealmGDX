"""Palette group resolution: biome-local -> shared (_shared_palette.json) -> reference voxel_palette.gd.

The reference palette is GDScript, so it is parsed from source the same way tools/config_lint.py does:
every `_add(&"name", [hexes], sway, glow)` call, tracked per kit (`if kit == &"overworld":` blocks).
Biomes are overworld content, so a name defined in several kits resolves in KIT_ORDER.
"""
from __future__ import annotations

import json
import re
from dataclasses import dataclass, field

from .colour import hex_to_lab

KIT_ORDER = ("common", "overworld", "matter", "dungeon", "people", "critters")
SURFACES = ("MATTE", "LEAF", "STONE", "WOOD", "METAL", "GLASS", "SOIL", "CLOTH", "SKIN", "MUD", "GRASS", "HANG", "SEEP")

_ADD = re.compile(r'_add\(&"(\w+)",\s*\[([^\]]*)\](?:,\s*([\w.]+))?(?:,\s*(true|false))?\)')
_KIT = re.compile(r'^\s*if\s+(.*kit\s*==.*):\s*$')
_KITNAME = re.compile(r'&"(\w+)"')
_SURF = re.compile(r'&"(\w+)":\s*Surface\.(\w+)')
_CONST = re.compile(r'^const\s+(\w+)\s*:?=\s*([0-9.]+)', re.M)


@dataclass
class Group:
    name: str
    hex: list[str]
    sway: float = 0.0
    glow: bool = False
    surface: str = "MATTE"
    source: str = "local"          # local | shared | ref:<kit> | missing
    labs: list = field(default_factory=list)

    def __post_init__(self):
        if not self.labs:
            self.labs = [hex_to_lab(h) for h in self.hex]


def parse_reference(src: str) -> dict[str, dict[str, Group]]:
    """Returns {kit: {group: Group}}; groups added before the first kit block are kit "common"."""
    consts = {k: float(v) for k, v in _CONST.findall(src)}
    surf = dict(_SURF.findall(src))
    kits: dict[str, dict[str, Group]] = {k: {} for k in KIT_ORDER}
    current: list[str] = ["common"]
    in_init = False
    for line in src.splitlines():
        if line.startswith("func "):
            in_init = line.startswith("func _init")
            current = ["common"]
            continue
        if not in_init:
            continue
        m = _KIT.match(line)
        if m:
            current = _KITNAME.findall(m.group(1)) or ["common"]
            continue
        for a in _ADD.finditer(line):
            name, hexes, sway, glow = a.groups()
            hl = re.findall(r'"(#[0-9a-fA-F]{6})"', hexes)
            sw = 0.0
            if sway:
                sw = consts[sway] if sway in consts else float(sway)
            for kit in current:
                kits.setdefault(kit, {})[name] = Group(name, hl, sw, glow == "true", surf.get(name, "MATTE"),
                                                       f"ref:{kit}")
    return kits


def load_reference(path: str) -> dict[str, dict[str, Group]]:
    with open(path, encoding="utf-8") as f:
        return parse_reference(f.read())


def load_shared(path: str) -> dict[str, Group]:
    with open(path, encoding="utf-8") as f:
        d = json.load(f)
    return {n: Group(n, g["hex"], g.get("sway", 0.0), bool(g.get("glow")), g.get("surface", "MATTE"), "shared")
            for n, g in d["groups"].items()}


class Resolver:
    def __init__(self, ref_kits: dict[str, dict[str, Group]], shared: dict[str, Group]):
        self.ref = ref_kits
        self.shared = shared

    def ref_group(self, name: str) -> Group | None:
        for kit in KIT_ORDER:
            g = self.ref.get(kit, {}).get(name)
            if g:
                return g
        return None

    def resolve(self, biome: dict, name: str) -> Group:
        """Local groups win (they may override a reference name); then shared, then reference."""
        local = biome["palette"]["groups"]
        if name in local:
            g = local[name]
            return Group(name, g["hex"], g.get("sway", 0.0), bool(g.get("glow")), g.get("surface", "MATTE"), "local")
        if name in self.shared:
            return self.shared[name]
        g = self.ref_group(name)
        if g:
            return g
        return Group(name, [], 0.0, False, "MATTE", "missing")

    def inherited(self, biome: dict) -> list[Group]:
        return [self.resolve(biome, n) for n in biome["palette"]["inherit"]]
