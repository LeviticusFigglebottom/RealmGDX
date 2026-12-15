#!/usr/bin/env python3
"""Voxel gear grids: validate, expand, export and preview the gear sculpts of
docs/VOXEL_GEAR_SPEC.md section 4.4 (data/combat/voxel_gear_grids.json):
12 weapons, 3 shields and the arrow.

game/rig/gear/voxel_gear.gd reads the exported volumes
(data/combat/voxel_gear_volumes.json) into VoxelVolumes.

Usage (from anywhere):
  python3 tools/gear_grids/gear_grids.py check            validate the grids (exit 1 on errors)
  python3 tools/gear_grids/gear_grids.py export           write data/combat/voxel_gear_volumes.json
  python3 tools/gear_grids/gear_grids.py export --check   exit 1 if that file is stale
  python3 tools/gear_grids/gear_grids.py render OUT_DIR [--tier steel] [--scale 10]
                                                          isometric PNG per item + contact_sheet.png
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GRIDS = os.path.join(ROOT, "data", "combat", "voxel_gear_grids.json")
VOLUMES = os.path.join(ROOT, "data", "combat", "voxel_gear_volumes.json")
WEAPONS = os.path.join(ROOT, "data", "combat", "weapons.json")
SHIELDS = os.path.join(ROOT, "data", "combat", "shields.json")
PALETTES = os.path.join(ROOT, "data", "crafting", "palettes.json")
VILLAGER_PALETTE = os.path.join(ROOT, "game", "people", "villagers", "villager_palette.gd")
VOXEL_PALETTE = os.path.join(ROOT, "game", "world", "voxel_palette.gd")

# Caps from data/crafting/parts.json conventions (fp_viewmodel, palette_budget).
MAX_VOLUME = (7, 12, 40)          # x (thickness), y (edge axis), z (length)
MAX_HEAD = (7, 5)                 # head cross-section: y extent, x extent
MAX_ONE_HAND_BLADE = 3            # blade width (y) per row on one-handed swords and daggers
MAX_ONE_HAND_BLADE_OVERRIDE = 4   # an item may set blade_cap up to this (falchion: the flared cleaver end is its silhouette)
MAX_GLOW = 3
MAX_RAMPS = 4                     # + 1 accent group
REACH_FACTOR = 0.95
POLEARM_FACTOR = 0.8
ERASE = "_"                       # in a layer grid: remove the voxel the base grid put there

# VoxelPalette.Surface per legend role (the project maps leather to WOOD).
SURFACE = {
    "blade": "METAL", "dark": "METAL", "fitting": "METAL",
    "wood": "WOOD", "yew": "WOOD", "oak": "WOOD", "leather": "WOOD",
    "cord": "CLOTH", "field": "CLOTH", "charge": "CLOTH", "trim": "CLOTH",
    "horn": "STONE", "crystal": "GLASS", "glow": "MATTE",
}
# VoxelPalette groups stored dark to light; every other source ramp is lit to dark.
WORLD_DARK_TO_LIGHT = {"brass"}
# Trim cells snap their low corner to the centre line; shift the trim mesh by this (voxels) to centre it.
TRIM_OFFSET_VOX = [-0.25, -0.25, 0.0]


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


# ---------------------------------------------------------------------------
# Expansion: 2D grid + thickness rules -> 3D voxels
# ---------------------------------------------------------------------------

def _in(rng, v):
    return rng is None or rng[0] <= v <= rng[1]


def _rule_matches(rule, y, z, ch):
    return _in(rule.get("z"), z) and _in(rule.get("y"), y) and (
        "chars" not in rule or ch in rule["chars"])


def _lit_rank(legend, ch):
    return legend.get(ch, {}).get("shade", 9)


def _xs(x_size, t):
    start = (x_size - t) // 2
    return list(range(start, start + t))


def frame_item(item, frame=None):
    """The item as authored for one frame (bow: 'half', 'full'); None = the rest pose."""
    if not frame:
        return item
    merged = dict(item)
    merged.update(item["frames"][frame])
    merged.pop("frames", None)
    return merged


def expand_weapon(item, legend):
    """Return (voxels, trims): voxels {(x, y, z): char}; trims [(y, z)] in grid units (':' cells)."""
    rows = item["rows"]
    n = len(rows)
    xs = item["x_size"]
    axis = item["axis_column"]
    th = item.get("thickness", {})
    default_t = th.get("default", 1)
    rules = th.get("rules", [])
    vox, trims = {}, []
    for i, row in enumerate(rows):
        z = n - 1 - i
        radial = [r for r in rules if r.get("mode") == "radial" and _in(r.get("z"), z)]
        for y, ch in enumerate(row):
            if ch == ".":
                continue
            if ch == ":":
                trims.append((y, z))
                continue
            if radial:
                xc = xs // 2
                for j, other in enumerate(row):
                    if other in ".:":
                        continue
                    x = j - axis + xc
                    if not 0 <= x < xs:
                        continue
                    if j == axis:
                        c = ch
                    elif y == axis:
                        c = other
                    else:
                        c = min(ch, other, key=lambda k: _lit_rank(legend, k))
                    vox[(x, y, z)] = c
                continue
            xs_here = _xs(xs, default_t)
            for r in rules:
                if r.get("mode") == "radial" or not _rule_matches(r, y, z, ch):
                    continue
                if "x" in r:
                    xs_here = list(r["x"])
                elif "thickness" in r:
                    xs_here = _xs(xs, r["thickness"])
            for x in xs_here:
                vox[(x, y, z)] = ch
    # layers: a side view for named x layers, laid over the base ('_' erases);
    # z_top is the z of the first row (default: the full grid)
    for layer in item.get("layers", []):
        lrows = layer["rows"]
        for i, row in enumerate(lrows):
            z = layer.get("z_top", len(lrows) - 1) - i
            for y, ch in enumerate(row):
                if ch == ".":
                    continue
                for x in layer["x"]:
                    if ch == ERASE:
                        vox.pop((x, y, z), None)
                    else:
                        vox[(x, y, z)] = ch
    # sections: a top view (rows = x from 0, columns = y) that IS the cross-section at those z
    for sec in item.get("sections", []):
        zr = sec["z"] if isinstance(sec["z"], list) else [sec["z"], sec["z"]]
        for z in range(zr[0], zr[1] + 1):
            for k in [k for k in vox if k[2] == z]:
                del vox[k]
            for x, row in enumerate(sec["rows"]):
                for y, ch in enumerate(row):
                    if ch != ".":
                        vox[(x, y, z)] = ch
    for x, y, z, ch in item.get("extra_voxels", []):
        vox[(x, y, z)] = ch
    return vox, trims


def shield_layers(item):
    """[(d, name, grid)] back to front. d -1 straps or grip, 0 .. board_depth-1 the board, then relief."""
    bd = item.get("board_depth", 1)
    lay = item.get("layers", {})
    out = []
    if "straps" in lay:
        out.append((-1, "straps", lay["straps"]))
    if bd == 2:
        out.append((0, "back", lay["back"]))
    out.append((bd - 1, "front", item["rows"]))
    for k, grid in enumerate(lay.get("relief", [])):
        out.append((bd + k, "relief" if k == 0 else "relief%d" % (k + 1), grid))
    return out


def expand_shield(item):
    """Return voxels {(x, y, d): char}; see shield_layers for d."""
    n = len(item["rows"])
    vox = {}
    for d, _, grid in shield_layers(item):
        for i, row in enumerate(grid):
            y = n - 1 - i
            for x, ch in enumerate(row):
                if ch != ".":
                    vox[(x, y, d)] = ch
    return vox


def expand(item, legend, frame=None):
    item = frame_item(item, frame)
    if item["kind"] == "shield":
        return expand_shield(item), []
    return expand_weapon(item, legend)


def _line(y0, z0, y1, z1):
    """Bresenham cells from (y0, z0) to (y1, z1), inclusive."""
    cells = []
    dy, dz = abs(y1 - y0), abs(z1 - z0)
    sy, sz = (1 if y1 >= y0 else -1), (1 if z1 >= z0 else -1)
    err = dy - dz
    y, z = y0, z0
    while True:
        cells.append((y, z))
        if (y, z) == (y1, z1):
            return cells
        e2 = 2 * err
        if e2 > -dz:
            err -= dz
            y += sy
        if e2 < dy:
            err += dy
            z += sz


def trim_cells(item, legend, frame=None):
    """Half-voxel (1/32 m) trim cells {(hx, hy, hz): char} in the volume frame.

    A cell (hx, hy, hz) fills [h/2, (h+1)/2) voxels on each axis. ':' grid cells give one
    half-cell at the bottom centre of their voxel; a 'string' block gives a bowstring, two
    straight segments from the nocks to the nock point, one half-cell thick.
    """
    item = frame_item(item, frame)
    if item["kind"] == "shield":
        return {}
    ch = item.get("trim_material", ":")
    hx = item["x_size"]            # low corner on the centre plane x = x_size / 2
    out = {}
    _, trims = expand_weapon(item, legend)
    for y, z in trims:
        out[(hx, 2 * y + 1, 2 * z)] = ch
    st = item.get("string")
    if st:
        (yt, zt), (yb, zb) = st["nocks"]
        yn, zn = st["nock_point"]
        hyn = int(round(2 * yn + 1))
        top = _line(int(round(2 * yt + 1)), int(round(2 * zt)) - 1, hyn, int(round(2 * zn)))
        bot = _line(int(round(2 * yb + 1)), int(round(2 * zb)), hyn, int(round(2 * zn)) - 1)
        for hy, hz in top + bot:
            out[(hx, hy, hz)] = ch
    return out


def frames_of(item):
    return [None] + list(item.get("frames", {}))


# ---------------------------------------------------------------------------
# Palettes
# ---------------------------------------------------------------------------

_GD_GROUP = re.compile(r'^\s*(\w+)\s*=\s*\[\[([^\]]*)\]')
_GD_ADD = re.compile(r'_add\(&"(\w+)",\s*\[([^\]]*)\]')


def _hexes(s):
    return re.findall(r'#[0-9a-fA-F]{6}', s)


def load_palettes():
    """Return a resolver ramp_id -> list of hex, lit to dark."""
    ramps = load_json(PALETTES)["ramps"]
    people, world = {}, {}
    if os.path.exists(VILLAGER_PALETTE):
        for line in open(VILLAGER_PALETTE, encoding="utf-8"):
            m = _GD_GROUP.match(line)
            if m:
                people[m.group(1)] = _hexes(m.group(2))
    if os.path.exists(VOXEL_PALETTE):
        for line in open(VOXEL_PALETTE, encoding="utf-8"):
            m = _GD_ADD.search(line)
            if m and m.group(1) not in world:
                hexes = _hexes(m.group(2))
                # VoxelPalette stores brass dark -> light; flip to lit -> dark.
                world[m.group(1)] = list(reversed(hexes)) if m.group(1) in WORLD_DARK_TO_LIGHT else hexes

    def resolve(ramp_id):
        try:
            if ramp_id.startswith("people:"):
                hexes = people[ramp_id[7:]]
            elif ramp_id.startswith("world:"):
                hexes = world[ramp_id[6:]]
            else:
                base, _, variant = ramp_id.partition("/")
                r = ramps[base]
                hexes = r["variants"][variant] if variant else r["hex"]
                if r.get("order", "lit_to_dark") != "lit_to_dark":
                    hexes = list(reversed(hexes))
        except KeyError:
            raise KeyError(f"ramp '{ramp_id}' not found in palettes.json / villager_palette.gd / voxel_palette.gd")
        if not hexes:
            raise KeyError(f"ramp '{ramp_id}' has no colours")
        return [h.lower() for h in hexes]
    return resolve


def role_ramp(data, item, role, tier):
    rr = data["role_ramps"]
    ov = item.get("role_overrides", {})
    if role in ov:
        target = ov[role]
        if target in rr["tiers"][tier] or target in rr["fixed"]:
            role = target
        else:
            return target
    if role in rr["tiers"][tier]:
        return rr["tiers"][tier][role]
    return rr["fixed"][role]


def color_of(data, item, ch, tier, resolve):
    leg = data["legend"][ch]
    hexes = resolve(role_ramp(data, item, leg["role"], tier))
    return hexes[min(leg.get("shade", 0), len(hexes) - 1)]


# ---------------------------------------------------------------------------
# Validation
# ---------------------------------------------------------------------------

def _find_row(obj, rid):
    if isinstance(obj, dict):
        if obj.get("id") == rid:
            return obj
        it = obj.values()
    elif isinstance(obj, list):
        it = obj
    else:
        return None
    for v in it:
        hit = _find_row(v, rid)
        if hit is not None:
            return hit
    return None


def _grid_problem(grid, legend, w, h, allow=""):
    """None, or what is wrong with a grid that must be w x h in legend characters."""
    if len(grid) != h or {len(r) for r in grid} != {w}:
        return f"is not {w} x {h}"
    bad = {c for r in grid for c in r if c not in legend and c not in allow}
    if bad:
        return f"has characters not in the legend: {''.join(sorted(bad))}"
    return None


def _floating(vox):
    """Voxels not face-connected to the largest piece."""
    todo = set(vox)
    parts = []
    while todo:
        seed = todo.pop()
        part, stack = {seed}, [seed]
        while stack:
            x, y, z = stack.pop()
            for nb in ((x + 1, y, z), (x - 1, y, z), (x, y + 1, z), (x, y - 1, z), (x, y, z + 1), (x, y, z - 1)):
                if nb in todo:
                    todo.discard(nb)
                    part.add(nb)
                    stack.append(nb)
        parts.append(part)
    parts.sort(key=len, reverse=True)
    return [k for p in parts[1:] for k in p]


def validate(data, weapons=None, shields=None):
    """Return a list of (level, item_id, message); level is 'error' or 'warn'."""
    out = []
    legend = data["legend"]
    weapons = weapons if weapons is not None else load_json(WEAPONS)
    shields = shields if shields is not None else load_json(SHIELDS)
    tiers = list(data["role_ramps"]["tiers"])
    try:
        resolve = load_palettes()
    except (OSError, KeyError) as e:
        resolve = None
        out.append(("warn", "-", f"palettes not readable, ramp checks skipped: {e}"))

    for iid, item in data["items"].items():
        def err(msg, level="error"):
            out.append((level, iid, msg))

        rows = item["rows"]
        widths = {len(r) for r in rows}
        if len(widths) != 1:
            err(f"rows have different widths {sorted(widths)}")
            continue
        bad = {c for r in rows for c in r if c not in legend}
        if bad:
            err(f"characters not in the legend: {''.join(sorted(bad))}")
            continue
        kind = item["kind"]
        w, h = len(rows[0]), len(rows)

        # the other authored grids
        broken = False
        if kind == "shield":
            if item.get("board_depth", 1) == 2 and "back" not in item.get("layers", {}):
                err("board_depth 2 needs layers.back (the oak back layer)")
                continue
            for d, name, grid in shield_layers(item):
                p = _grid_problem(grid, legend, w, h)
                if p:
                    err(f"layer {name} (d {d}) {p}")
                    broken = True
        else:
            for n, layer in enumerate(item.get("layers", [])):
                lh = len(layer["rows"])
                p = _grid_problem(layer["rows"], legend, w, lh, ERASE)
                if not p and not lh - 1 <= layer.get("z_top", lh - 1) < h:
                    p = f"rows z {layer.get('z_top', lh - 1) - lh + 1}..{layer.get('z_top', lh - 1)} outside the grid"
                if p:
                    err(f"layers[{n}] {p}")
                    broken = True
                if any(not 0 <= x < item["x_size"] for x in layer["x"]):
                    err(f"layers[{n}] x {layer['x']} outside x_size {item['x_size']}")
                    broken = True
            for n, sec in enumerate(item.get("sections", [])):
                p = _grid_problem(sec["rows"], legend, w, item["x_size"])
                if p:
                    err(f"sections[{n}] {p} (rows = x, columns = y)")
                    broken = True
            for fname, fr in item.get("frames", {}).items():
                p = _grid_problem(fr["rows"], legend, w, h)
                if p:
                    err(f"frame {fname} {p}")
                    broken = True
        if broken:
            continue

        # data row
        row_id = item.get("data_row")
        src = shields if kind == "shield" else weapons
        drow = _find_row(src, row_id) if row_id else None
        if drow is None and kind != "arrow":
            lvl = "warn" if item.get("data_row_status") else "error"
            err(f"data row {row_id or '(none)'} not found" + (f": {item['data_row_status']}" if lvl == "warn" else ""), lvl)

        vox, trims = expand(item, legend)

        if kind == "shield":
            sw, sh = item["size_wh"]
            if (w, h) != (sw, sh):
                err(f"grid is {w} x {h}, size_wh says {sw} x {sh}")
            m = item.get("markers", {})
            if "ShieldCenter" not in m:
                err("no ShieldCenter marker")
            if item.get("socket") == "shield_l" and "StrapCenter" not in m:
                err("forearm shield without a StrapCenter marker")
            if "pivot" in m and tuple(int(v) for v in m["pivot"]) not in vox:
                err(f"pivot {m['pivot']} is in air")
            ds = sorted({k[2] for k in vox})
            if ds != list(range(ds[0], ds[-1] + 1)):
                err(f"depth layers {ds} have a gap")
            for (x, y, d) in vox:
                if d > 0 and (x, y, d - 1) not in vox:
                    err(f"voxel ({x}, {y}, d {d}) has nothing behind it")
                if d < 0 and (x, y, d + 1) not in vox:
                    err(f"strap voxel ({x}, {y}, d {d}) has no board in front of it")
        else:
            trim_rows = item.get("trim_rows", 0)
            if h - trim_rows != item["length_vox"]:
                err(f"{h - trim_rows} voxel rows, length_vox says {item['length_vox']}")
            # length from reach
            reach = (drow or {}).get("reach_m", item.get("proposed_reach_m"))
            if kind == "weapon" and reach is not None:
                f = POLEARM_FACTOR if item.get("polearm") else REACH_FACTOR
                want = round(reach * 16 * f)
                if want != item["length_vox"]:
                    err(f"length {item['length_vox']} vox, reach rule gives {want} "
                        f"(reach {reach} m x 16 x {f})")
            elif kind == "weapon":
                err("no reach_m to check the length against", "warn")
            # one-handed blade width
            if item.get("hands") == 1 and "head_rows" not in item:
                cap = item.get("blade_cap", MAX_ONE_HAND_BLADE)
                if cap > MAX_ONE_HAND_BLADE_OVERRIDE:
                    err(f"blade_cap {cap} over the limit {MAX_ONE_HAND_BLADE_OVERRIDE}")
                for z in range(h):
                    row = rows[h - 1 - z]
                    blade = sum(1 for c in row if legend[c].get("role") == "blade")
                    guard = any(legend[c].get("role") == "fitting" for c in row)
                    if not guard and blade > cap:
                        err(f"z{z}: blade {blade} wide, one-handed cap {cap}")
            # every frame: bounds, markers, trims
            for frame in frames_of(item):
                fitem = frame_item(item, frame)
                tag = f"frame {frame}: " if frame else ""
                fvox, ftrims = expand(item, legend, frame)
                if not fvox:
                    err(tag + "no voxels")
                    continue
                ext = [max(k[a] for k in fvox) - min(k[a] for k in fvox) + 1 for a in range(3)]
                for a, name in enumerate("xyz"):
                    if ext[a] > MAX_VOLUME[a]:
                        err(tag + f"volume {name} extent {ext[a]} over the cap {MAX_VOLUME[a]}")
                    lo = min(k[a] for k in fvox)
                    hi = max(k[a] for k in fvox)
                    lim = item["x_size"] if a == 0 else (w if a == 1 else h)
                    if lo < 0 or hi >= lim:
                        err(tag + f"voxels outside the grid on {name}: {lo}..{hi}")
                loose = _floating(fvox)
                if loose:
                    err(tag + f"{len(loose)} voxels not face-connected to the rest, e.g. {sorted(loose)[0]}")
                # head cross-section
                if "head_rows" in item:
                    lo, hi = item["head_rows"]
                    head = [k for k in fvox if lo <= k[2] <= hi]
                    if head:
                        ye = max(k[1] for k in head) - min(k[1] for k in head) + 1
                        xe = max(k[0] for k in head) - min(k[0] for k in head) + 1
                        if ye > MAX_HEAD[0] or xe > MAX_HEAD[1]:
                            err(tag + f"head cross-section {ye} x {xe}, cap {MAX_HEAD[0]} x {MAX_HEAD[1]}")
                m = fitem.get("markers", {})
                if "pivot" not in m:
                    err(tag + "no pivot marker")
                for name in ("pivot", "GripL"):
                    if name not in m:
                        continue
                    col, zf = m[name]
                    zc = int(math.floor(zf))
                    hits = [fvox.get((x, int(col), zz)) for zz in (zc, zc - 1 if zf == zc else zc)
                            for x in range(item["x_size"])]
                    if not any(hits):
                        err(tag + f"{name} at (y {col}, z {zf}) is in air")
                for name, val in m.items():
                    if val[-1] < 0 or val[-1] > h:
                        err(tag + f"marker {name} z {val[-1]} outside 0..{h}")
                if ftrims and ":" not in "".join(fitem["rows"]):
                    err(tag + "trim cells without ':' rows")
                tcells = trim_cells(item, legend, frame)
                for (hx, hy, hz), c in tcells.items():
                    if c not in legend:
                        err(tag + f"trim_material '{c}' not in the legend")
                        break
                    if min(hx, hy, hz) < 0:
                        err(tag + f"trim cell {(hx, hy, hz)} below 0")
                        break
                    if (hx // 2, hy // 2, hz // 2) in fvox:
                        err(tag + f"trim cell {(hx, hy, hz)} is inside voxel {(hx // 2, hy // 2, hz // 2)}")
                        break
                if kind == "bow":
                    if "StringNock" not in m:
                        err(tag + "no StringNock marker")
                    elif fitem.get("string") and list(m["StringNock"]) != list(fitem["string"]["nock_point"]):
                        err(tag + f"StringNock {m['StringNock']} is not the string's nock_point {fitem['string']['nock_point']}")

        # glow
        glow = sum(1 for c in vox.values() if legend[c].get("glow"))
        if glow > MAX_GLOW:
            err(f"{glow} glow voxels, cap {MAX_GLOW}")

        # every material has a surface, and a ramp per tier within the palette budget
        used_chars = set(vox.values()) | set(trim_cells(item, legend).values())
        for c in sorted(used_chars):
            if legend[c].get("role") not in SURFACE:
                err(f"role {legend[c].get('role')} of '{c}' has no surface")
        if resolve is not None:
            for tier in tiers:
                try:
                    used = set()
                    accents = set()
                    for c in used_chars:
                        leg = legend[c]
                        rid = role_ramp(data, item, leg["role"], tier)
                        resolve(rid)
                        if leg.get("glow") or leg.get("accent"):
                            accents.add(rid.split("/")[0])
                        else:
                            used.add(rid.split("/")[0])
                except KeyError as e:
                    err(f"tier {tier}: ramp not found: {e}")
                    continue
                extra = accents - used
                groups = len(used) + len(extra)
                if len(used) > MAX_RAMPS + 1 or groups > MAX_RAMPS + 2:
                    err(f"tier {tier}: ramps {sorted(used)} + accents {sorted(extra)}, "
                        f"budget {MAX_RAMPS} + 1 accent group")
                elif groups > MAX_RAMPS + 1:
                    err(f"tier {tier}: ramps {sorted(used)} + accents {sorted(extra)} is one group "
                        f"over {MAX_RAMPS} + 1 accent group: drop one or count it as the accent", "warn")
    return out


# ---------------------------------------------------------------------------
# Export
# ---------------------------------------------------------------------------

SHIELD_LAYER_DOC = {
    "straps": "leather straps behind the board (enarmes; the buckler's grip bar)",
    "back": "the board's back layer (oak planks; the rim binding wraps it)",
    "front": "the board's painted front layer (field, charge, rim binding, flush rivets)",
    "relief": "proud relief (rolled rim, boss)",
    "relief2": "the boss's dome, one further",
}
WEAPON_AXES = ("x thickness, y edge axis (y 0 = striking edge), z along the item (z 0 = pommel or butt). "
               "Markers [y, z]: y is a column index (that column's centre is y + 0.5 in volume units), z is a volume coordinate")
BOW_AXES = ("x thickness, y toward the archer (the string side), z up the limb (z 0 = lower tip). "
            "Markers [y, z]: y is a column index (that column's centre is y + 0.5 in volume units), z is a volume coordinate")
ARROW_AXES = ("x thickness, y across the fletching, z along the shaft (z 0 = nock, head at high z). "
              "Markers [y, z]: y is a column index (that column's centre is y + 0.5 in volume units), z is a volume coordinate")


def _voxel_list(coords, index):
    return [[x, y, z, index[c]] for (x, y, z), c in
            sorted(coords.items(), key=lambda kv: (kv[0][2], kv[0][1], kv[0][0]))]


def export_volumes(data):
    """Build the exported document. Raises KeyError when a ramp or palette group is missing."""
    legend = data["legend"]
    tiers = list(data["role_ramps"]["tiers"])
    resolve = load_palettes()
    items = {}
    for iid, item in data["items"].items():
        kind = item["kind"]
        dmin = 0
        per_frame = {}
        for frame in frames_of(item):
            vox, _ = expand(item, legend, frame)
            trim = trim_cells(item, legend, frame)
            if kind == "shield":
                # store d as z, shifted so the straps (d -1) sit at z 0
                dmin = min(k[2] for k in vox)
                vox = {(x, y, d - dmin): c for (x, y, d), c in vox.items()}
            per_frame[frame] = (vox, trim)
        chars = sorted({c for vox, trim in per_frame.values() for c in list(vox.values()) + list(trim.values())})
        index = {c: i for i, c in enumerate(chars)}

        def size_of(vox, trim):
            size = [max(k[a] for k in vox) + 1 for a in range(3)]
            for k in trim:
                size = [max(size[a], k[a] // 2 + 1) for a in range(3)]
            size[0] = max(size[0], item.get("x_size", 0))
            return size

        if kind == "shield":
            axes = ("x across the face as drawn from the front (x 0 = the viewer's left), y up (y 0 = the bottom or point), "
                    "z = depth + %d: " % -dmin) + "; ".join(
                "z %d = %s" % (d - dmin, item.get("layer_docs", {}).get(name, SHIELD_LAYER_DOC[name]))
                for d, name, _ in shield_layers(item)) + ". Markers [x, y] or [x, y, depth] are in grid units (depth, not z)"
        else:
            axes = {"bow": BOW_AXES, "arrow": ARROW_AXES}.get(kind, WEAPON_AXES)

        materials = []
        for c in chars:
            leg = legend[c]
            materials.append({
                "char": c, "role": leg["role"], "shade": leg.get("shade", 0), "glow": bool(leg.get("glow")),
                "surface": SURFACE[leg["role"]],
                "colors": {t: color_of(data, item, c, t, resolve) for t in tiers},
            })
        vox, trim = per_frame[None]
        entry = {
            "kind": kind,
            "axes": axes,
            "size": size_of(vox, trim),
            "markers": item.get("markers", {}),
            "socket": item.get("socket"),
            "materials": materials,
            "voxels": _voxel_list(vox, index),
            "trim": _voxel_list(trim, index),
        }
        if item.get("role_overrides"):
            entry["role_overrides"] = item["role_overrides"]
        if item.get("frames"):
            entry["frames"] = {}
            for frame in item["frames"]:
                fvox, ftrim = per_frame[frame]
                entry["frames"][frame] = {
                    "size": size_of(fvox, ftrim),
                    "markers": frame_item(item, frame).get("markers", {}),
                    "voxels": _voxel_list(fvox, index),
                    "trim": _voxel_list(ftrim, index),
                }
        items[iid] = entry
    return {
        "schema": "realm-combat/1",
        "id": "voxel_gear_volumes",
        "version": 2,
        "status": "GENERATED by tools/gear_grids/gear_grids.py export from data/combat/voxel_gear_grids.json. Do not edit by hand. Read by game/rig/gear/voxel_gear.gd.",
        "doc": ("Expanded 1/16 m voxel lists for the overhaul gear (12 weapons, 3 shields, the arrow); game/rig/gear/voxel_gear.gd builds a VoxelVolume per item from it. "
                "voxels: [x, y, z, material_index] in voxel units. "
                "materials[i]: char, role, shade, glow, surface (a VoxelPalette.Surface name: METAL, WOOD, CLOTH, STONE, GLASS, MATTE) and colors, the resolved sRGB '#rrggbb' per material tier (tiers lists them). "
                "trim: [x, y, z, material_index] cells in HALF-voxel units (1/32 m) in the same volume frame: cell (x, y, z) fills [x/2, (x+1)/2) voxels on each axis; an empty list when the item has none (only the bowstring and the dagger's point have any). "
                "Trim cells sit with their low x and y corner on the centre line they follow; add trim_offset_vox (voxels) to the trim mesh to centre it exactly (optional, a quarter voxel). "
                "frames (the bow only): 'half' and 'full' draw, each with its own size, markers, voxels and trim, in the same volume frame and with the same materials list as the rest pose. "
                "size bounds the voxels and the trim cells of that frame. "
                "Markers are in grid units, not shifted or scaled: weapons, the bow and the arrow [y, z], where y is a grid column index (the column's centre is y + 0.5 in volume units) and z is a volume coordinate along the item; shields [x, y] or [x, y, depth], where x and y are column and row indices from the bottom left and depth is the layer (volume z = depth + 1). "
                "Each item's axes string names its axes; a shield's also names every z layer. "
                "role_ramps is the source map the colors were resolved from. Pad one empty layer below when meshing (VOXEL_GEAR_SPEC 1.3)."),
        "voxel_m": data["voxel_m"],
        "trim_voxel_m": data["trim_voxel_m"],
        "trim_offset_vox": TRIM_OFFSET_VOX,
        "tiers": tiers,
        "surfaces": sorted(set(SURFACE.values())),
        "role_ramps": data["role_ramps"],
        "items": items,
    }


def dump(obj):
    # one voxel per line keeps diffs readable without bloating the file
    txt = json.dumps(obj, indent=2, ensure_ascii=False)
    txt = re.sub(r"\[\n\s+(-?\d+),\n\s+(-?\d+),\n\s+(-?\d+),\n\s+(-?\d+)\n\s+\]",
                 r"[\1, \2, \3, \4]", txt)
    txt = re.sub(r"\[\n\s+(-?[\d.]+),\n\s+(-?[\d.]+)\n\s+\]", r"[\1, \2]", txt)
    txt = re.sub(r"\[\n\s+(-?[\d.]+),\n\s+(-?[\d.]+),\n\s+(-?[\d.]+)\n\s+\]", r"[\1, \2, \3]", txt)
    return txt + "\n"


# ---------------------------------------------------------------------------
# Render (isometric preview)
# ---------------------------------------------------------------------------

def _shade(hexcol, f):
    r, g, b = (int(hexcol[i:i + 2], 16) for i in (1, 3, 5))
    return (min(255, int(r * f)), min(255, int(g * f)), min(255, int(b * f)), 255)


def display_cells(item, vox, back=False):
    """Map item voxels to display (a across, b depth, up)."""
    if item["kind"] == "shield":
        if back:    # turned round: the straps face the viewer
            w = len(item["rows"][0])
            return {(w - 1 - x, -d, y): c for (x, y, d), c in vox.items()}
        return {(x, d, y): c for (x, y, d), c in vox.items()}  # front (+d) faces the viewer
    # weapons and bows stand upright, edge (-y) to the left, thickness as depth
    return {(y, x, z): c for (x, y, z), c in vox.items()}


def half_cells(cells, trim=None):
    """Voxel cells -> half-voxel cells, plus the trim cells (weapon display order)."""
    out = {}
    for (a, b, u), c in cells.items():
        for i in (0, 1):
            for j in (0, 1):
                for k in (0, 1):
                    out[(2 * a + i, 2 * b + j, 2 * u + k)] = c
    for (hx, hy, hz), c in (trim or {}).items():
        out[(hy, hx, hz)] = c
    return out


def render_iso(cells, colors, scale=10, glow=None):
    """cells {(a, b, up): key}; colors {key: hex}. Returns a PIL image (RGBA)."""
    from PIL import Image, ImageDraw
    if not cells:
        return Image.new("RGBA", (1, 1), (0, 0, 0, 0))
    cx = math.cos(math.radians(30)) * scale
    cy = math.sin(math.radians(30)) * scale

    def proj(a, b, u):
        return ((a - b) * cx, (a + b) * cy - u * scale)

    pts = []
    for (a, b, u) in cells:
        for da in (0, 1):
            for db in (0, 1):
                for du in (0, 1):
                    pts.append(proj(a + da, b + db, u + du))
    minx = min(p[0] for p in pts)
    miny = min(p[1] for p in pts)
    w = int(max(p[0] for p in pts) - minx) + 3
    h = int(max(p[1] for p in pts) - miny) + 3
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)

    def P(a, b, u):
        x, y = proj(a, b, u)
        return (x - minx + 1, y - miny + 1)

    occupied = set(cells)
    for (a, b, u) in sorted(cells, key=lambda k: (k[0] + k[1], k[2], k[0])):
        col = colors[cells[(a, b, u)]]
        lit = 1.25 if glow and cells[(a, b, u)] in glow else 1.0
        if (a, b, u + 1) not in occupied:
            dr.polygon([P(a, b, u + 1), P(a + 1, b, u + 1), P(a + 1, b + 1, u + 1), P(a, b + 1, u + 1)],
                       fill=_shade(col, 1.0 * lit))
        if (a, b + 1, u) not in occupied:   # left-facing (toward +b)
            dr.polygon([P(a, b + 1, u), P(a + 1, b + 1, u), P(a + 1, b + 1, u + 1), P(a, b + 1, u + 1)],
                       fill=_shade(col, 0.78 * lit))
        if (a + 1, b, u) not in occupied:   # right-facing (toward +a)
            dr.polygon([P(a + 1, b, u), P(a + 1, b + 1, u), P(a + 1, b + 1, u + 1), P(a + 1, b, u + 1)],
                       fill=_shade(col, 0.6 * lit))
    return img


def reference_body():
    """A plain 26-vox villager block-out (8 wide, 4 deep) for scale; not the real body."""
    cells = {}
    for u in range(26):
        if u < 11:      # legs, 1 apart
            cols = [0, 1, 2, 5, 6, 7] if u < 10 else range(8)
            depth = range(4)
        elif u < 18:    # torso
            cols, depth = range(8), range(4)
        else:           # head
            cols, depth = range(1, 7), range(4)
        for a in cols:
            for b in depth:
                cells[(a, b, u)] = "skin" if u >= 18 else ("cloth" if u >= 10 else "leg")
    return cells, {"skin": "#c8a080", "cloth": "#7a6a58", "leg": "#5a4e40"}


def render_item(data, item, tier, scale, resolve, frame=None, back=False):
    """One item (one frame; a shield's back when asked) as a PIL image, trims included."""
    legend = data["legend"]
    vox, _ = expand(item, legend, frame)
    trim = trim_cells(item, legend, frame)
    chars = set(vox.values()) | set(trim.values())
    colors = {c: color_of(data, item, c, tier, resolve) for c in chars}
    glow = {c for c in colors if legend[c].get("glow")}
    cells = half_cells(display_cells(item, vox, back), trim)
    return render_iso(cells, colors, scale / 2.0, glow)


def render_all(data, out_dir, tier="steel", scale=10, sheet_name="contact_sheet.png"):
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    resolve = load_palettes()
    row_a, row_b = [], []
    for iid, item in data["items"].items():
        views = [(iid, None, False)]
        views += [(f"{iid} {f}", f, False) for f in item.get("frames", {})]
        if item["kind"] == "shield":
            views.append((f"{iid} back", None, True))
        for name, frame, back in views:
            img = render_item(data, item, tier, scale, resolve, frame, back)
            img.save(os.path.join(out_dir, name.replace(" ", "_") + ".png"))
            (row_a if item["kind"] == "weapon" else row_b).append((name, img))
    bcells, bcol = reference_body()
    body = ("body, 26 vox", render_iso(bcells, bcol, scale))
    pad = 14
    label_h = 18
    # two rows: weapons (with the body), then bow frames, arrow and shields (with the body again)
    rows = [[body] + row_a, [body] + row_b]
    row_h = [max(t[1].height for t in r) + label_h + pad for r in rows]
    dr = ImageDraw.Draw(Image.new("RGBA", (1, 1)))
    width = max(sum(max(t[1].width, int(dr.textlength(t[0]))) + pad for t in r) for r in rows) + pad
    sheet = Image.new("RGBA", (width, sum(row_h) + pad), (32, 30, 34, 255))
    dr = ImageDraw.Draw(sheet)
    y0 = pad
    for r, rh in zip(rows, row_h):
        x = pad
        base = y0 + rh - label_h - pad // 2
        for name, img in r:
            tw = int(dr.textlength(name))
            cw = max(img.width, tw)
            sheet.alpha_composite(img, (x + (cw - img.width) // 2, base - img.height))
            dr.text((x + (cw - tw) // 2, base + 3), name, fill=(220, 214, 200, 255))
            x += cw + pad
        y0 += rh
    path = os.path.join(out_dir, sheet_name)
    sheet.convert("RGB").save(path)
    return path


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check", help="validate the grids")
    ex = sub.add_parser("export", help="write the expanded volumes")
    ex.add_argument("--check", action="store_true", help="exit 1 if the exported file is stale")
    ex.add_argument("--out", default=VOLUMES)
    rd = sub.add_parser("render", help="isometric previews")
    rd.add_argument("out_dir")
    rd.add_argument("--tier", default="steel")
    rd.add_argument("--scale", type=int, default=10)
    rd.add_argument("--sheet", default="contact_sheet.png", help="file name of the contact sheet in OUT_DIR")
    args = ap.parse_args(argv)
    data = load_json(GRIDS)

    if args.cmd == "check":
        res = validate(data)
        errs = [r for r in res if r[0] == "error"]
        for lvl, iid, msg in res:
            print(f"{lvl.upper():5} {iid}: {msg}")
        print(f"{len(data['items'])} items, {len(errs)} errors, {len(res) - len(errs)} warnings")
        return 1 if errs else 0
    if args.cmd == "export":
        try:
            txt = dump(export_volumes(data))
        except (OSError, KeyError) as e:
            print(f"EXPORT FAILED: {e}", file=sys.stderr)
            return 1
        if args.check:
            cur = open(args.out, encoding="utf-8").read() if os.path.exists(args.out) else ""
            if cur != txt:
                print(f"STALE: {os.path.relpath(args.out, ROOT)} differs; run: python3 tools/gear_grids/gear_grids.py export")
                return 1
            print(f"OK: {os.path.relpath(args.out, ROOT)} is current")
            return 0
        with open(args.out, "w", encoding="utf-8", newline="\n") as f:
            f.write(txt)
        print(f"wrote {os.path.relpath(args.out, ROOT)}")
        return 0
    if args.cmd == "render":
        path = render_all(data, args.out_dir, args.tier, args.scale, args.sheet)
        print(f"wrote {path}")
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
