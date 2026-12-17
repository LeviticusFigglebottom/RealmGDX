#!/usr/bin/env python3
"""Voxel gear: validate, cut, export and preview the weapons, shields, arrow and quiver of
docs/VOXEL_GEAR_SPEC.md section 4 from their parametric forms (data/combat/voxel_gear_forms.json).

gear_forge.py holds the ops and the mesher; game/rig/gear/voxel_gear.gd reads the exported file
(data/combat/voxel_gear_volumes.json: merged quads per item and material tier).

Usage (from anywhere):
  python3 tools/gear_grids/gear_grids.py check            validate the forms (exit 1 on errors)
  python3 tools/gear_grids/gear_grids.py export           write data/combat/voxel_gear_volumes.json
  python3 tools/gear_grids/gear_grids.py export --check   exit 1 if that file is stale
  python3 tools/gear_grids/gear_grids.py export --per-metre 64 --out FILE   every item on another grid (comparisons)
  python3 tools/gear_grids/gear_grids.py render OUT_DIR [--tier steel] [--scale 5]   contact sheet, no Godot
"""
from __future__ import annotations

import argparse
import base64
import json
import math
import os
import re
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gear_forge as forge  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FORMS = os.path.join(ROOT, "data", "combat", "voxel_gear_forms.json")
VOLUMES = os.path.join(ROOT, "data", "combat", "voxel_gear_volumes.json")
WEAPONS = os.path.join(ROOT, "data", "combat", "weapons.json")
SHIELDS = os.path.join(ROOT, "data", "combat", "shields.json")
PALETTES = os.path.join(ROOT, "data", "crafting", "palettes.json")
VILLAGER_PALETTE = os.path.join(ROOT, "game", "people", "villagers", "villager_palette.gd")
VOXEL_PALETTE = os.path.join(ROOT, "game", "world", "voxel_palette.gd")

VOX = 6.25                        # cm: the 1/16 m world voxel the length rule counts in
REACH_FACTOR = 0.95               # data/crafting/parts.json conventions.length_from_reach
POLEARM_FACTOR = 0.8
CELL_RANGE = (1 / 128.0, 1 / 48.0)
MAX_QUADS = 2600                  # one mesh: 5,200 triangles
MAX_HOLD = (5.2, 6.0)             # cm, x and y: what a hand closes on, wrapping included
MAX_BLADE_THICK = 1.7             # cm, where a blade is a blade
MAX_BLADE_WIDE = 9.5              # cm
MAX_BOARD = 22.0                  # cm, a shield from its straps to its boss
# VoxelPalette groups stored dark to light; every other source ramp is lit to dark.
WORLD_DARK_TO_LIGHT = {"brass"}


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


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
            if ramp_id.startswith("#"):           # a ramp written out, lit to dark: "#8b95ab #5d6780 ..."
                hexes = ramp_id.split()
            elif ramp_id.startswith("people:"):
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
    """The ramp id a role takes on an item at a tier."""
    rr = data["role_ramps"]
    ov = item.get("role_overrides", {})
    if role in ov:
        return ov[role]
    if role in rr["tiers"][tier]:
        return rr["tiers"][tier][role]
    return rr["fixed"][role]


def color_of(data, item, role, shade, tier, resolve):
    """'#rrggbb' of a role at a shade; a fraction mixes its two neighbours on the ramp."""
    h = resolve(role_ramp(data, item, role, tier))
    s = min(max(float(shade), 0.0), len(h) - 1)
    i = int(s)
    j, t = min(i + 1, len(h) - 1), s - i
    ch = [round(int(h[i][k:k + 2], 16) * (1 - t) + int(h[j][k:k + 2], 16) * t) for k in (1, 3, 5)]
    return "#%02x%02x%02x" % tuple(ch)


def draws(item):
    """The draw amounts of an item's frames (one, 0, for everything but the bow)."""
    n = int(item["bow"]["steps"]) if "bow" in item else 1
    return [k / (n - 1.0) for k in range(n)] if n > 1 else [0.0]


def cut_item(item, tier, draw=0.0, per_metre=None, facets=True):
    """One mesh and its cell (cm). An item with `"facets": false`, or any item on request, is cut in voxels only."""
    g = 100.0 / per_metre if per_metre else item["cell_m"] * 100.0
    return forge.cut(item, tier, g, item["bounds"], draw, facets and item.get("facets", True)), g


def rgb_table(data, item, tier, mats, resolve):
    """{material number of a cut: (r, g, b, glows)} for the preview."""
    out = {}
    for i, (role, shade) in enumerate(mats):
        h = color_of(data, item, role, shade, tier, resolve)
        out[i + 1] = tuple(int(h[k:k + 2], 16) / 255.0 for k in (1, 3, 5)) + (role in data["glow_roles"],)
    return out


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


def _solid_at(mesh, g, p, pad=0):
    """Is the point (cm) inside a voxel (or within `pad` cells of one)?"""
    v, o = mesh["cells"], mesh["origin"]
    k = [int(math.floor((p[a] - o[a]) / g + 1e-6)) for a in range(3)]
    sl = []
    for a in range(3):
        lo, hi = max(k[a] - pad, 0), min(k[a] + pad + 1, v.shape[a])
        if lo >= hi:
            return False
        sl.append(slice(lo, hi))
    return bool((v[tuple(sl)] != 0).any())


def point3(m):
    """A marker as [x, y, z]: weapons write [y, z]."""
    return [0.0, float(m[0]), float(m[1])] if len(m) == 2 else [float(k) for k in m]


def validate(data, weapons=None, shields=None):
    """Return a list of (level, item_id, message); level is 'error' or 'warn'."""
    out = []
    weapons = weapons if weapons is not None else load_json(WEAPONS)
    shields = shields if shields is not None else load_json(SHIELDS)
    tiers = list(data["role_ramps"]["tiers"])
    resolve = load_palettes()
    for iid, item in data["items"].items():
        def err(msg, level="error"):
            out.append((level, iid, msg))
        kind = item["kind"]
        cell = float(item["cell_m"])
        if not CELL_RANGE[0] - 1e-9 <= cell <= CELL_RANGE[1] + 1e-9:
            err("cell_m %.5f is outside 1/128..1/48 m" % cell)
            continue
        unknown = {p["op"] for p in item["parts"]} - set(forge.OPS)
        if unknown:
            err("unknown ops %s" % sorted(unknown))
            continue
        mk = {k: point3(v) for k, v in item.get("markers", {}).items()}
        if "pivot" not in mk:
            err("no pivot")
            continue
        src = shields if kind == "shield" else weapons
        drow = _find_row(src, item.get("data_row")) if item.get("data_row") else None
        if drow is None and kind not in ("arrow", "quiver"):
            err("data row %s not found" % item.get("data_row"), "warn")
        if kind in ("weapon", "bow"):
            reach = (drow or {}).get("reach_m", item.get("proposed_reach_m"))
            if kind == "weapon" and reach:
                want = round(float(reach) * 16 * (POLEARM_FACTOR if item.get("polearm") else REACH_FACTOR))
                if want != item["length_vox"]:
                    err("length_vox %d, but reach %.2f m asks for %d" % (item["length_vox"], reach, want))
        looks = {}
        for tier in tiers:
            try:
                m, g = cut_item(item, tier, facets=False)      # the voxel cut stands in for the solid
                fm, _ = cut_item(item, tier)
            except (ValueError, KeyError) as e:
                err("%s: %s" % (tier, e))
                continue
            v = m["cells"]
            try:
                cols = [color_of(data, item, r, s, tier, resolve) for r, s in m["mats"]]
            except KeyError as e:
                err("%s: no ramp for %s" % (tier, e))
                continue
            for r, _ in m["mats"]:
                if r not in data["roles"]:
                    err("role %s has no surface" % r)
            looks[tier] = (cols, len(m["quads"]), v.shape)
            total = len(fm["quads"]) + len(fm["facets"])
            if max(v.shape) > 255:
                err("%s: %s cells; an axis must stay under 256" % (tier, v.shape))
            if total > MAX_QUADS:
                err("%s: %d faces (limit %d)" % (tier, total, MAX_QUADS))
            loose = forge.floating(v)
            glow = {i + 1 for i, (r, _) in enumerate(m["mats"]) if r in data["glow_roles"]}
            loose = [k for k in loose if v[k] not in glow]
            if loose:
                err("%s: %d voxels touch nothing (first at %s cm)" % (tier, len(loose), [round(m["origin"][a] + loose[0][a] * g, 1) for a in range(3)]))
            if kind in ("weapon", "bow"):
                size = [v.shape[a] * g for a in range(3)]
                if not _solid_at(m, g, mk["pivot"]):
                    err("%s: the pivot is in the air" % tier)
                if "GripL" in mk and not _solid_at(m, g, mk["GripL"]):
                    err("%s: GripL is in the air" % tier)
                if kind == "weapon":
                    top = m["origin"][2] + size[2]
                    if abs(top - item["length_vox"] * VOX) > 2.2 and not item.get("trim_tip"):
                        err("%s: the top is at %.1f cm, length_vox says %.1f" % (tier, top, item["length_vox"] * VOX))
                    if not _solid_at(m, g, [mk["Tip"][0], mk["Tip"][1], mk["Tip"][2] - 0.5 * g], 2):
                        err("%s: Tip is more than two cells from the steel" % tier)
                for hold in ["pivot"] + (["GripL"] if "GripL" in mk else []):
                    k = int((mk[hold][2] - m["origin"][2]) / g)
                    sl = np.argwhere(v[:, :, k] != 0)
                    ext = (sl.max(0) - sl.min(0) + 1) * g if len(sl) else [0, 0]
                    if ext[0] > MAX_HOLD[0] or ext[1] > MAX_HOLD[1]:
                        err("%s: %s is %.1f x %.1f cm; a hand closes on %.1f x %.1f" % (tier, hold, ext[0], ext[1], *MAX_HOLD))
                if item.get("blade_at"):
                    for zc in item["blade_at"]:
                        sl = np.argwhere(v[:, :, int((zc - m["origin"][2]) / g)] != 0)
                        ext = (sl.max(0) - sl.min(0) + 1) * g if len(sl) else [99, 99]
                        if ext[0] > MAX_BLADE_THICK or ext[1] > MAX_BLADE_WIDE:
                            err("%s: the blade at z %.0f is %.1f cm thick and %.1f wide (limits %.1f, %.1f)" % (tier, zc, ext[0], ext[1], MAX_BLADE_THICK, MAX_BLADE_WIDE))
            if kind == "shield":
                if "ShieldCenter" not in mk:
                    err("no ShieldCenter")
                if v.shape[2] * g > MAX_BOARD:
                    err("%s: %.1f cm deep (limit %.1f)" % (tier, v.shape[2] * g, MAX_BOARD))
        seen = {}
        for tier, look in looks.items():
            if kind in ("arrow", "quiver"):
                continue
            key = json.dumps(look[0]) + str(look[1:])
            if key in seen:
                err("%s looks exactly like %s" % (tier, seen[key]))
            seen[key] = tier
    return out


# ---------------------------------------------------------------------------
# Export
# ---------------------------------------------------------------------------

def _m(p, pivot, k=1.0):
    return [round((p[a] - pivot[a]) * k / 100.0, 6) + 0.0 for a in range(3)]


def crisp(facet):
    """A bent quad as its two triangles, each shaded flat; a (nearly) plane one as it is."""
    p, m = np.array(facet[0], float), facet[1]
    if np.allclose(p[2], p[3]):
        return [facet]
    a, b = np.cross(p[1] - p[0], p[2] - p[0]), np.cross(p[2] - p[0], p[3] - p[0])
    la, lb = np.linalg.norm(a), np.linalg.norm(b)
    if la < 1e-6 or lb < 1e-6 or float(a @ b) / (la * lb) > 0.985:           # 10 degrees
        return [facet]
    return [([p[0], p[1], p[2], p[2]], m), ([p[0], p[2], p[3], p[3]], m)]


def pack_facets(facets, pivot, remap, k=1.0):
    """base64 of 26 bytes a face: four points as 12 little-endian int16 (tenths of a millimetre from the pivot), then the
    material as uint16."""
    if not facets:
        return ""
    facets = [t for f in facets for t in crisp(f)]
    out = np.zeros((len(facets), 13), "<i2")
    for i, (pts, m) in enumerate(facets):
        out[i, :12] = np.round((np.array(pts) - np.array(pivot)) * 100.0 * k).reshape(-1)
        out[i, 12] = remap[m]
    return base64.b64encode(out.tobytes()).decode("ascii")


def export_volumes(data, per_metre=None, facets=True):
    resolve = load_palettes()
    tiers = list(data["role_ramps"]["tiers"])
    items = {}
    for iid, item in data["items"].items():
        mk = {k: point3(v) for k, v in item["markers"].items()}
        pivot = mk["pivot"]
        k = float(item.get("scale", data.get("scale", 1.0)))      # drawn at life size, carried this much larger (the hands do not grow: GripL stays)
        table, index, meshes, by_body, use = [], {}, {}, {}, {}

        def mat(role, shade):
            key = (role, shade)
            if key not in index:
                index[key] = len(table)
                table.append({"role": role, "shade": shade, "glow": role in data["glow_roles"], "surface": data["roles"][role],
                              "colors": {t: color_of(data, item, role, shade, t, resolve) for t in tiers}})
            return index[key]
        g = 0.0
        for tier in tiers:
            keys = []
            for dr in draws(item):
                m, g = cut_item(item, tier, dr, per_metre, facets)
                remap = [0] + [mat(r, s) for r, s in m["mats"]]
                rows = [q[:6] + [remap[q[6]], q[7]] for q in m["quads"]]
                body = (tuple(_m(m["origin"], pivot, k)), forge.pack(rows) if rows else "", pack_facets(m["facets"], pivot, remap, k))
                if body not in by_body:
                    by_body[body] = "m%d" % len(meshes)
                    meshes[by_body[body]] = {"origin": list(body[0]), "count": len(rows), "quads": body[1], "facet_count": sum(len(crisp(f)) for f in m["facets"]), "facets": body[2]}
                keys.append(by_body[body])
            use[tier] = keys
        entry = {"kind": item["kind"], "doc": item.get("doc", ""), "socket": item.get("socket"), "cell_m": round(g * k / 100.0, 8),
                 "markers": {n: _m(p, pivot, 1.0 if n == "GripL" else k) for n, p in mk.items() if n != "pivot"}, "tiers": use}
        if "bow" in item:
            entry["string_material"] = mat("trim", 1)
            entry["strings"], entry["nocks"] = [], []
            for dr in draws(item):
                rods, pt = forge.bow_string(item, dr)
                entry["strings"].append([[_m(a, pivot, k), _m(b, pivot, k), round(r * k / 100.0, 6)] for a, b, r in rods])
                entry["nocks"].append(_m(pt, pivot, k))
        if item.get("role_overrides"):
            entry["role_overrides"] = item["role_overrides"]
        entry["materials"] = table
        entry["meshes"] = meshes
        items[iid] = entry
    return {
        "schema": "realm-combat/1",
        "id": "voxel_gear_volumes",
        "version": 3,
        "status": "GENERATED by tools/gear_grids/gear_grids.py export from data/combat/voxel_gear_forms.json. Do not edit by hand. Read by game/rig/gear/voxel_gear.gd.",
        "doc": ("Merged voxel quads of the gear, per item and material tier. All lengths are metres from the item's pivot (the middle of the fist that holds it; a shield's "
                "strap point), as drawn: weapons z up the item, -y the striking edge, x the thickness (voxel_gear.gd FORM_TO_ITEM stands them up into item space); shields x across, y up, z out of the face. "
                "Sizes are the forms' times their scale. "
                "cell_m: the item's voxel. tiers[tier]: the mesh keys of its frames (one; the bow has one per draw step, rest to full). "
                "meshes[key]: origin (the low corner of cell 0, 0, 0), count, quads (base64, 8 bytes a quad: cell x, y, z, width, height, face 0..5 = +x -x +y -y +z -z, "
                "index into materials, corner occlusion 4 x 2 bits), facet_count and facets (base64, 26 bytes a face: four points as 12 int16, tenths of a "
                "millimetre from the pivot, anticlockwise seen from outside, a triangle repeats its last; the material as uint16). Width and height of a "
                "quad run along the face's two other axes in x, y, z order. "
                "materials[i]: role, shade, glow, surface (a VoxelPalette.Surface name) and the resolved sRGB colour per tier. "
                "strings / nocks (the bow): per draw step, the string's rods [from, to, half thickness] and the nock point."),
        "tiers": tiers,
        "role_ramps": data["role_ramps"],
        "items": items,
    }


def dump(obj):
    """Compact but diffable: one line per item field, one per mesh and material."""
    out = ["{"]
    top = [k for k in obj if k != "items"]
    for k in top:
        out.append(" %s: %s," % (json.dumps(k), json.dumps(obj[k], ensure_ascii=False)))
    out.append(' "items": {')
    names = list(obj["items"])
    for n, name in enumerate(names):
        it = obj["items"][name]
        out.append("  %s: {" % json.dumps(name))
        fields = list(it)
        for i, f in enumerate(fields):
            end = "," if i < len(fields) - 1 else ""
            v = it[f]
            if f == "materials":
                out.append("   %s: [" % json.dumps(f))
                out += ["    %s%s" % (json.dumps(r), "," if j < len(v) - 1 else "") for j, r in enumerate(v)]
                out.append("   ]" + end)
            elif f == "meshes":
                out.append("   %s: {" % json.dumps(f))
                ks = list(v)
                out += ["    %s: %s%s" % (json.dumps(k), json.dumps(v[k]), "," if j < len(ks) - 1 else "") for j, k in enumerate(ks)]
                out.append("   }" + end)
            else:
                out.append("   %s: %s%s" % (json.dumps(f), json.dumps(v, ensure_ascii=False), end))
        out.append("  }" + ("," if n < len(names) - 1 else ""))
    out += [" }", "}"]
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------------------
# Render (no Godot: proportions, silhouettes and colours, not the in-game light)
# ---------------------------------------------------------------------------

def _shade(hexcol, f):
    r, g, b = (int(hexcol[i:i + 2], 16) for i in (1, 3, 5))
    return (min(255, int(r * f)), min(255, int(g * f)), min(255, int(b * f)), 255)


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


WEAPON_VIEWS = [((0.35, 1, 0), (0, 0, 1)), ((1, -0.15, 0), (0, 0, 1))]          # the flat, then the edge
SHIELD_VIEWS = [((1, 0, -0.45), (0.12, 1, 0.1)), ((-1, 0, -0.35), (0.1, 1, -0.1))]   # the face, then the back


def item_images(data, iid, tier, px, resolve, draw=0.0, per_metre=None, facets=True):
    from PIL import Image
    item = data["items"][iid]
    m, g = cut_item(item, tier, draw, per_metre, facets)
    cols = rgb_table(data, item, tier, m["mats"], resolve)
    views = SHIELD_VIEWS if item["kind"] == "shield" else WEAPON_VIEWS
    return [Image.fromarray(forge.render_mesh(m, cols, g, forge.view_basis(*v), px)) for v in views]


def render_all(data, out_dir, tier="steel", scale=5, sheet_name="contact_sheet.png", only=None, per_metre=None):
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    resolve = load_palettes()
    rows = [[], []]
    for iid, item in data["items"].items():
        if only and iid not in only:
            continue
        row = rows[0 if item["kind"] == "weapon" else 1]
        for dr in ([0.0, 0.5, 1.0] if "bow" in item else [0.0]):
            name = iid if dr == 0.0 else "%s at %d %%" % (iid, round(dr * 100))
            ims = item_images(data, iid, tier, scale, resolve, dr, per_metre)
            if dr > 0:
                ims = ims[:1]
            w = sum(i.width for i in ims)
            im = Image.new("RGBA", (w, max(i.height for i in ims)), (0, 0, 0, 0))
            x = 0
            for i in ims:
                im.alpha_composite(i, (x, im.height - i.height))
                x += i.width
            row.append((name, im))
    rows = [r for r in rows if r]
    pad, label = 10, 18
    dr = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    cw = [[max(i.width, int(dr.textlength(n))) + pad for n, i in r] for r in rows]
    hs = [max(i.height for _, i in r) + label + pad for r in rows]
    sheet = Image.new("RGB", (max(map(sum, cw)) + pad, sum(hs) + pad), (104, 112, 120))
    dr = ImageDraw.Draw(sheet)
    y = pad
    for r, ws, h in zip(rows, cw, hs):
        x = pad
        for (name, im), w in zip(r, ws):
            sheet.paste(im, (x + (w - im.width) // 2, y + h - label - pad - im.height), im)
            dr.text((x + (w - dr.textlength(name)) // 2, y + h - label - pad // 2), name, fill=(250, 246, 236))
            x += w
        y += h
    path = os.path.join(out_dir, sheet_name)
    sheet.save(path)
    return path


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check", help="validate the forms")
    ex = sub.add_parser("export", help="cut the forms and write the merged quads")
    ex.add_argument("--check", action="store_true", help="exit 1 if the exported file is stale")
    ex.add_argument("--out", default=VOLUMES)
    ex.add_argument("--per-metre", type=float, default=None, help="cut every item at this many voxels a metre instead of its own cell_m")
    ex.add_argument("--voxels", action="store_true", help="no faceted parts: the all-voxel cut (comparisons)")
    rd = sub.add_parser("render", help="previews without Godot")
    rd.add_argument("out_dir")
    rd.add_argument("--tier", default="steel")
    rd.add_argument("--scale", type=float, default=5, help="pixels per centimetre")
    rd.add_argument("--sheet", default="contact_sheet.png", help="file name of the contact sheet in OUT_DIR")
    rd.add_argument("--only", default="", help="item names, comma separated")
    rd.add_argument("--per-metre", type=float, default=None)
    args = ap.parse_args(argv)
    data = load_json(FORMS)

    if args.cmd == "check":
        res = validate(data)
        errs = [r for r in res if r[0] == "error"]
        for lvl, iid, msg in res:
            print(f"{lvl.upper():5} {iid}: {msg}")
        print(f"{len(data['items'])} items, {len(errs)} errors, {len(res) - len(errs)} warnings")
        return 1 if errs else 0
    if args.cmd == "export":
        try:
            txt = dump(export_volumes(data, args.per_metre, not args.voxels))
        except (OSError, KeyError, ValueError) as e:
            print(f"EXPORT FAILED: {e}", file=sys.stderr)
            return 1
        if args.check:
            cur = open(args.out, encoding="utf-8").read() if os.path.exists(args.out) else ""
            if cur != txt:
                print(f"STALE: {args.out} differs; run: python3 tools/gear_grids/gear_grids.py export")
                import re, struct
                a_l, b_l = cur.splitlines(), txt.splitlines()
                print(f"DEBUG lines file={len(a_l)} ci={len(b_l)}")
                item = "?"
                for ln, (x, y) in enumerate(zip(a_l, b_l)):
                    m_ = re.match(r'^  "([a-z_]+)": \{$', y)
                    if m_:
                        item = m_.group(1)
                    if x == y:
                        continue
                    print(f"DEBUG line {ln} item {item}: file[:100]={x[:100]!r}")
                    print(f"DEBUG line {ln} item {item}:   ci[:100]={y[:100]!r}")
                    for key, size in (("facets", 26), ("quads", 8)):
                        ma, mb = re.search(r'"%s": "([^"]*)"' % key, x), re.search(r'"%s": "([^"]*)"' % key, y)
                        if not (ma and mb):
                            continue
                        ra, rb = base64.b64decode(ma.group(1)), base64.b64decode(mb.group(1))
                        print(f"DEBUG   {key}: file {len(ra) // size} ci {len(rb) // size}")
                        shown = 0
                        for r in range(min(len(ra), len(rb)) // size):
                            pa, pb = ra[r * size:(r + 1) * size], rb[r * size:(r + 1) * size]
                            if pa != pb and shown < 6:
                                fmt = "<12hH" if size == 26 else "<8B"
                                print(f"DEBUG   {key} #{r}: file {struct.unpack(fmt, pa)} ci {struct.unpack(fmt, pb)}")
                                shown += 1
                    for f_, (xa, ya) in enumerate(zip(re.split(r'(?<=,) ', x), re.split(r'(?<=,) ', y))):
                        if xa != ya and len(xa) < 300:
                            print(f"DEBUG   part {f_}: file {xa!r} ci {ya!r}")
                            break
                return 1
            print(f"OK: {os.path.relpath(args.out, ROOT)} is current")
            return 0
        with open(args.out, "w", encoding="utf-8", newline="\n") as f:
            f.write(txt)
        print(f"wrote {args.out} ({len(txt) // 1024} KB)")
        return 0
    if args.cmd == "render":
        path = render_all(data, args.out_dir, args.tier, args.scale, args.sheet, set(filter(None, args.only.split(","))), args.per_metre)
        print(f"wrote {path}")
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
