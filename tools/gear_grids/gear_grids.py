#!/usr/bin/env python3
"""Voxel gear grids: validate, expand, export and preview the 15 items of
docs/VOXEL_GEAR_SPEC.md section 4.4 (data/combat/voxel_gear_grids.json).

Nothing in game/ reads these files yet. The Gear track loads the exported
volumes (data/combat/voxel_gear_volumes.json) into VoxelVolumes.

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
MAX_GLOW = 3
MAX_RAMPS = 4                     # + 1 accent group
REACH_FACTOR = 0.95
POLEARM_FACTOR = 0.8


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


def expand_weapon(item, legend):
    """Return (voxels, trims): voxels {(x, y, z): char}; trims [(y, z)] in grid units."""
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
    for x, y, z, ch in item.get("extra_voxels", []):
        vox[(x, y, z)] = ch
    return vox, trims


def expand_shield(item):
    """Return voxels {(x, y, d): char}; d 0 = board, +d front relief, -1 grips behind."""
    rows = item["rows"]
    n = len(rows)
    dp = item.get("depth", {})
    default_d = dp.get("default", 1)
    rules = dp.get("rules", [])
    vox = {}
    for i, row in enumerate(rows):
        y = n - 1 - i
        for x, ch in enumerate(row):
            if ch == ".":
                continue
            depth = default_d
            for r in rules:
                if _in(r.get("x"), x) and _in(r.get("y"), y) and (
                        "chars" not in r or ch in r["chars"]):
                    depth = r["depth"]
            for d in range(depth):
                vox[(x, y, d)] = ch
    for x, y, ch in item.get("back_voxels", []):
        vox[(x, y, -1)] = ch
    return vox


def expand(item, legend):
    if item["kind"] == "shield":
        return expand_shield(item), []
    return expand_weapon(item, legend)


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
                # VoxelPalette stores brass dark -> light; flip to lit -> dark.
                world[m.group(1)] = list(reversed(_hexes(m.group(2))))

    def resolve(ramp_id):
        if ramp_id.startswith("people:"):
            return people[ramp_id[7:]]
        if ramp_id.startswith("world:"):
            return world[ramp_id[6:]]
        base, _, variant = ramp_id.partition("/")
        r = ramps[base]
        return r["variants"][variant] if variant else r["hex"]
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

        # data row
        row_id = item.get("data_row")
        src = shields if kind == "shield" else weapons
        drow = _find_row(src, row_id) if row_id else None
        if drow is None:
            lvl = "warn" if item.get("data_row_status") else "error"
            err(f"data row {row_id or '(none)'} not found" + (f": {item['data_row_status']}" if lvl == "warn" else ""), lvl)

        vox, trims = expand(item, legend)

        if kind == "shield":
            w, h = item["size_wh"]
            if (len(rows[0]), len(rows)) != (w, h):
                err(f"grid is {len(rows[0])} x {len(rows)}, size_wh says {w} x {h}")
        else:
            trim_rows = item.get("trim_rows", 0)
            if len(rows) - trim_rows != item["length_vox"]:
                err(f"{len(rows) - trim_rows} voxel rows, length_vox says {item['length_vox']}")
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
            # bounds
            if vox:
                ext = [max(k[a] for k in vox) - min(k[a] for k in vox) + 1 for a in range(3)]
                for a, name in enumerate("xyz"):
                    if ext[a] > MAX_VOLUME[a]:
                        err(f"volume {name} extent {ext[a]} over the cap {MAX_VOLUME[a]}")
                for a, name in enumerate("xyz"):
                    lo = min(k[a] for k in vox)
                    hi = max(k[a] for k in vox)
                    lim = item["x_size"] if a == 0 else (len(rows[0]) if a == 1 else len(rows))
                    if lo < 0 or hi >= lim:
                        err(f"voxels outside the grid on {name}: {lo}..{hi}")
            # one-handed blade width
            if item.get("hands") == 1 and "head_rows" not in item:
                for z in range(len(rows)):
                    row = rows[len(rows) - 1 - z]
                    blade = sum(1 for c in row if legend[c].get("role") == "blade")
                    guard = any(legend[c].get("role") == "fitting" for c in row)
                    if not guard and blade > MAX_ONE_HAND_BLADE:
                        err(f"z{z}: blade {blade} wide, one-handed cap {MAX_ONE_HAND_BLADE}")
            # head cross-section
            if "head_rows" in item:
                lo, hi = item["head_rows"]
                head = [k for k in vox if lo <= k[2] <= hi]
                if head:
                    ye = max(k[1] for k in head) - min(k[1] for k in head) + 1
                    xe = max(k[0] for k in head) - min(k[0] for k in head) + 1
                    if ye > MAX_HEAD[0] or xe > MAX_HEAD[1]:
                        err(f"head cross-section {ye} x {xe}, cap {MAX_HEAD[0]} x {MAX_HEAD[1]}")
            # markers
            m = item.get("markers", {})
            for name in ("pivot", "GripL"):
                if name not in m:
                    continue
                col, zf = m[name]
                zc = int(math.floor(zf))
                hits = [vox.get((x, int(col), zz)) for zz in (zc, zc - 1 if zf == zc else zc)
                        for x in range(item["x_size"])]
                if not any(hits):
                    err(f"{name} at (y {col}, z {zf}) is in air")
            for name, val in m.items():
                if val[-1] < 0 or val[-1] > len(rows):
                    err(f"marker {name} z {val[-1]} outside 0..{len(rows)}")
            if trims and ":" not in "".join(rows):
                err("trim cells without ':' rows")

        # glow
        glow = sum(1 for c in vox.values() if legend[c].get("glow"))
        if glow > MAX_GLOW:
            err(f"{glow} glow voxels, cap {MAX_GLOW}")

        # palette budget, per tier
        if resolve is not None:
            for tier in tiers:
                try:
                    used = set()
                    accents = set()
                    for c in set(vox.values()):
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

def export_volumes(data):
    legend = data["legend"]
    items = {}
    for iid, item in data["items"].items():
        vox, trims = expand(item, legend)
        if item["kind"] == "shield":
            # store d as z, shifted so the grips (d -1) sit at z 0
            dmin = min(k[2] for k in vox)
            coords = {(x, y, d - dmin): c for (x, y, d), c in vox.items()}
            axes = "x across the face, y up, z = depth + %d (z %d is the board's back layer)" % (-dmin, -dmin)
        else:
            coords = vox
            axes = "x thickness, y edge axis (y 0 = striking edge), z along the item (z 0 = pommel or butt)"
        size = [max(k[a] for k in coords) + 1 for a in range(3)]
        size[0] = max(size[0], item.get("x_size", 0))
        chars = sorted(set(coords.values()))
        index = {c: i for i, c in enumerate(chars)}
        entry = {
            "kind": item["kind"],
            "axes": axes,
            "size": size,
            "markers": item.get("markers", {}),
            "socket": item.get("socket"),
            "materials": [{"char": c, "role": legend[c]["role"], "shade": legend[c].get("shade", 0),
                           "glow": bool(legend[c].get("glow"))} for c in chars],
            "voxels": [[x, y, z, index[c]] for (x, y, z), c in sorted(coords.items(), key=lambda kv: (kv[0][2], kv[0][1], kv[0][0]))],
        }
        if item.get("role_overrides"):
            entry["role_overrides"] = item["role_overrides"]
        if trims:
            entry["trim_1_32"] = [[y, z] for y, z in sorted(trims, key=lambda t: (t[1], t[0]))]
        items[iid] = entry
    return {
        "schema": "realm-combat/1",
        "id": "voxel_gear_volumes",
        "version": 1,
        "status": "GENERATED by tools/gear_grids/gear_grids.py export from data/combat/voxel_gear_grids.json. Do not edit by hand. Not read by any game code yet.",
        "doc": "Expanded 1/16 m voxel lists for the 15 overhaul gear items. Each voxel is [x, y, z, material_index]; materials name the legend role and shade, which data/combat/voxel_gear_grids.json role_ramps map to a ramp per material tier. Markers are in grid units (weapons: [y, z]; shields: [x, y] or [x, y, d]). Pad one empty layer below when meshing (VOXEL_GEAR_SPEC 1.3).",
        "voxel_m": data["voxel_m"],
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


def display_cells(item, vox):
    """Map item voxels to display (a across, b depth, up)."""
    if item["kind"] == "shield":
        return {(x, d, y): c for (x, y, d), c in vox.items()}  # front (+d) faces the viewer
    # weapons and bows stand upright, edge (-y) to the left, thickness as depth
    return {(y, x, z): c for (x, y, z), c in vox.items()}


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


def render_all(data, out_dir, tier="steel", scale=10):
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    resolve = load_palettes()
    legend = data["legend"]
    tiles = []
    for iid, item in data["items"].items():
        vox, _ = expand(item, legend)
        cells = display_cells(item, vox)
        colors = {c: color_of(data, item, c, tier, resolve) for c in set(vox.values())}
        glow = {c for c in colors if legend[c].get("glow")}
        img = render_iso(cells, colors, scale, glow)
        img.save(os.path.join(out_dir, f"{iid}.png"))
        tiles.append((iid, img))
    bcells, bcol = reference_body()
    body = render_iso(bcells, bcol, scale)
    tiles.insert(0, ("body, 26 vox", body))
    pad = 14
    label_h = 18
    # two rows: weapons (with the body) then bow and shields (with the body again)
    order_a = [t for t in tiles if not t[0].endswith("shield") and t[0] not in ("buckler", "recurve_bow")]
    order_b = [tiles[0]] + [t for t in tiles if t[0] in ("recurve_bow", "buckler", "heater_shield", "kite_shield")]
    rows = [order_a, order_b]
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
    sheet.convert("RGB").save(os.path.join(out_dir, "contact_sheet.png"))
    return os.path.join(out_dir, "contact_sheet.png")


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
        txt = dump(export_volumes(data))
        if args.check:
            cur = open(args.out, encoding="utf-8").read() if os.path.exists(args.out) else ""
            if cur != txt:
                print(f"STALE: {os.path.relpath(args.out, ROOT)} differs; run: python3 tools/gear_grids/gear_grids.py export")
                return 1
            print(f"OK: {os.path.relpath(args.out, ROOT)} is current")
            return 0
        with open(args.out, "w", encoding="utf-8") as f:
            f.write(txt)
        print(f"wrote {os.path.relpath(args.out, ROOT)}")
        return 0
    if args.cmd == "render":
        path = render_all(data, args.out_dir, args.tier, args.scale)
        print(f"wrote {path}")
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
