#!/usr/bin/env python3
"""Voxel models for the AI track: animals, carts, seat furniture and held tools.

Source of data/ai/voxel_props.json, which game/ai/models/ai_voxel_models.gd turns into meshes with the same
pieces the gear uses (VoxelVolume -> VoxelGear._volume_mesh -> RigBake.merge, one surface, rig_voxel.gdshader).
1 voxel = 1/16 m (docs/STYLE_RULES.md). Every model is sculpted here from voxel primitives (boxes, rounded
bodies, limb lines) in whole voxels; animals come as a few pose frames (stand, walk_a, walk_b, ...) that the
game swaps, the way the bow swaps its three draw frames.

    python -I -B tools/ai_props/ai_props.py export            # writes data/ai/voxel_props.json
    python -I -B tools/ai_props/ai_props.py export --check    # CI: fails if the file is stale
    python -I -B tools/ai_props/ai_props.py check             # size, connectivity and palette rules
    python -I -B tools/ai_props/ai_props.py render OUT_DIR    # contact sheet (needs Pillow)

Frames: animals stand on y = 0, face +z, origin under the middle of the body. Held tools: origin = the fist,
+z out of the top of the fist (VoxelRig weapon frame). Furniture: origin on the ground under the middle.
"""
import json
import math
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "data", "ai", "voxel_props.json")
SURFACES = ("MATTE", "LEAF", "STONE", "WOOD", "METAL", "GLASS", "SOIL", "CLOTH", "SKIN")
MAX_SIZE = (40, 48, 64)


def _hash(x, y, z, salt=0):
    h = (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (salt * 2654435761)
    h &= 0xFFFFFFFF
    h ^= h >> 13
    h = (h * 0x5BD1E995) & 0xFFFFFFFF
    h ^= h >> 15
    return h


class Sculpt:
    """A sparse voxel sculpt: {(x, y, z): material name}. Later strokes overwrite earlier ones."""

    def __init__(self, palette):
        self.palette = palette          # name -> (hex, surface[, glow])
        self.cells = {}
        self.markers = {}

    def put(self, x, y, z, mat):
        if mat is None:
            self.cells.pop((int(x), int(y), int(z)), None)
        else:
            self.cells[(int(x), int(y), int(z))] = mat

    def box(self, x0, y0, z0, x1, y1, z1, mat):
        for x in range(int(min(x0, x1)), int(max(x0, x1)) + 1):
            for y in range(int(min(y0, y1)), int(max(y0, y1)) + 1):
                for z in range(int(min(z0, z1)), int(max(z0, z1)) + 1):
                    self.put(x, y, z, mat)

    def rounded(self, x0, y0, z0, x1, y1, z1, mat, cut=1):
        """A box with its twelve edges knocked off by `cut` voxels: the soft block every body is made of."""
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    ex = min(x - x0, x1 - x)
                    ey = min(y - y0, y1 - y)
                    ez = min(z - z0, z1 - z)
                    near = sorted((ex, ey, ez))
                    if near[0] + near[1] < cut:
                        continue
                    self.put(x, y, z, mat)

    def ellipsoid(self, cx, cy, cz, rx, ry, rz, mat):
        for x in range(int(math.floor(cx - rx)), int(math.ceil(cx + rx)) + 1):
            for y in range(int(math.floor(cy - ry)), int(math.ceil(cy + ry)) + 1):
                for z in range(int(math.floor(cz - rz)), int(math.ceil(cz + rz)) + 1):
                    dx = (x + 0.5 - cx) / rx
                    dy = (y + 0.5 - cy) / ry
                    dz = (z + 0.5 - cz) / rz
                    if dx * dx + dy * dy + dz * dz <= 1.0:
                        self.put(x, y, z, mat)

    def line(self, a, b, mat, w=1, wy=None):
        """A limb from a to b (voxel centres), w voxels wide in x and z (wy in y when given)."""
        ax, ay, az = a
        bx, by, bz = b
        n = int(max(abs(bx - ax), abs(by - ay), abs(bz - az)) * 2) + 1
        for i in range(n + 1):
            t = i / float(n)
            x = ax + (bx - ax) * t
            y = ay + (by - ay) * t
            z = az + (bz - az) * t
            for dx in range(w):
                for dz in range(w):
                    for dy in range(wy or 1):
                        self.put(math.floor(x - (w - 1) * 0.5 + dx), math.floor(y + dy), math.floor(z - (w - 1) * 0.5 + dz), mat)

    def speckle(self, a, b, percent, salt=0):
        """Turns `percent` of the voxels of material a into b (a worn, hand-laid look instead of flat fills)."""
        for k, m in list(self.cells.items()):
            if m == a and _hash(k[0], k[1], k[2], salt) % 100 < percent:
                self.cells[k] = b

    def recolor_where(self, mat_from, mat_to, pred):
        for k, m in list(self.cells.items()):
            if m == mat_from and pred(*k):
                self.cells[k] = mat_to

    def mirror_x(self):
        """Sculpts are drawn on x >= 0 where that is easier; this copies them to the other side (x -> -1 - x)."""
        for (x, y, z), m in list(self.cells.items()):
            self.cells[(-1 - x, y, z)] = m

    def export(self, origin_mode="ground"):
        xs = [k[0] for k in self.cells]
        ys = [k[1] for k in self.cells]
        zs = [k[2] for k in self.cells]
        x0, y0, z0 = min(xs), min(ys), min(zs)
        size = [max(xs) - x0 + 1, max(ys) - y0 + 1, max(zs) - z0 + 1]
        names = sorted({m for m in self.cells.values()})
        index = {n: i for i, n in enumerate(names)}
        vox = sorted([[k[0] - x0, k[1] - y0, k[2] - z0, index[m]] for k, m in self.cells.items()])
        mats = []
        for n in names:
            ent = self.palette[n]
            mats.append({"name": n, "color": ent[0], "surface": ent[1], "glow": bool(len(ent) > 2 and ent[2])})
        # The sculpt's own (0, 0, 0) in volume coordinates: the loader moves it to the mesh origin.
        out = {"size": size, "origin": [-x0, -y0, -z0], "materials": mats, "voxels": vox}
        if self.markers:
            out["markers"] = {k: [v[0], v[1], v[2]] for k, v in self.markers.items()}
        return out


# ------------------------------------------------------------------ palettes (sRGB hex)

FUR_WOLF = {"coat": ("#3b3a3c", "MATTE"), "back": ("#232226", "MATTE"), "belly": ("#5a5754", "MATTE"),
            "leg": ("#2c2b2e", "MATTE"), "nose": ("#121214", "MATTE"), "eye": ("#d8a83a", "MATTE", True),
            "tooth": ("#d9d4c4", "MATTE")}
FUR_DEER = {"coat": ("#8a5a34", "MATTE"), "back": ("#6e4426", "MATTE"), "belly": ("#c9b48e", "MATTE"),
            "leg": ("#5a3a22", "MATTE"), "nose": ("#1c1614", "MATTE"), "eye": ("#16120f", "MATTE"),
            "antler": ("#c8b89a", "STONE"), "tail": ("#e6dcc6", "MATTE")}
FUR_STAG = dict(FUR_DEER, coat=("#7a4526", "MATTE"), back=("#5c3119", "MATTE"), mane=("#4a2a18", "MATTE"))
FUR_BOAR = {"coat": ("#3f342c", "MATTE"), "back": ("#27201b", "MATTE"), "belly": ("#54463a", "MATTE"),
            "leg": ("#241d19", "MATTE"), "nose": ("#5a403b", "MATTE"), "eye": ("#0e0c0b", "MATTE"),
            "tusk": ("#e2dccb", "STONE")}
FUR_FOX = {"coat": ("#b3541e", "MATTE"), "back": ("#8f3f14", "MATTE"), "belly": ("#e8dfcf", "MATTE"),
           "leg": ("#2a1d16", "MATTE"), "nose": ("#141110", "MATTE"), "eye": ("#16120f", "MATTE"),
           "tip": ("#efe8da", "MATTE")}
FUR_RABBIT = {"coat": ("#8c7a64", "MATTE"), "back": ("#6f5f4c", "MATTE"), "belly": ("#cfc3ae", "MATTE"),
              "ear": ("#a08a74", "MATTE"), "eye": ("#16120f", "MATTE"), "tail": ("#f0ebe0", "MATTE")}
FEATHER = {"body": ("#3a3d44", "MATTE"), "wing": ("#25272c", "MATTE"), "breast": ("#8a6a4a", "MATTE"),
           "beak": ("#c9962e", "STONE"), "eye": ("#0e0c0b", "MATTE")}
FUR_MULE = {"coat": ("#6b5644", "MATTE"), "back": ("#4e3d30", "MATTE"), "belly": ("#a39480", "MATTE"),
            "leg": ("#3a2d24", "MATTE"), "nose": ("#2a2420", "MATTE"), "muzzle": ("#b8ab98", "MATTE"),
            "eye": ("#16120f", "MATTE"), "mane": ("#2a211b", "MATTE"), "leather": ("#5a3a22", "WOOD"), "canvas": ("#b9a57c", "CLOTH"),
            "canvas_d": ("#9a8862", "CLOTH"), "rope": ("#c8b68a", "CLOTH"), "iron": ("#3a3c40", "METAL")}
WOODS = {"wood": ("#6e4c2c", "WOOD"), "wood_d": ("#4a321d", "WOOD"), "wood_l": ("#93744a", "WOOD"),
         "iron": ("#3a3c40", "METAL"), "steel": ("#868a90", "METAL"), "canvas": ("#c2b08a", "CLOTH"),
         "canvas_d": ("#a08e66", "CLOTH"), "rope": ("#c8b68a", "CLOTH"), "straw": ("#bfa257", "LEAF"),
         "leather": ("#5c3924", "WOOD"), "foam": ("#e6dfca", "MATTE"), "page": ("#d6c9a8", "CLOTH"),
         "glow": ("#ffb84d", "MATTE", True), "glass": ("#d9b060", "GLASS"), "wicker": ("#a5803e", "WOOD"),
         "wicker_d": ("#7d5f2c", "WOOD"), "apple": ("#a3312a", "MATTE"), "green": ("#5d7a36", "LEAF"),
         "sack": ("#a89674", "CLOTH"), "sack_d": ("#86765a", "CLOTH"), "barrel": ("#7a5632", "WOOD"),
         "tin": ("#9a9c9e", "METAL"), "soup": ("#b4803a", "MATTE"), "red": ("#7a2a22", "CLOTH")}


# ------------------------------------------------------------------ quadrupeds

def quadruped(pal, p, pose):
    """One four-legged animal in one pose. p = proportions in voxels, pose = joint angles in degrees."""
    s = Sculpt(pal)
    bw, bh, bl = p["body"]                       # width (x), height (y), length (z)
    leg = p["leg"]
    lw = p.get("leg_w", 1)
    crouch = pose.get("crouch", 0)
    pitch = pose.get("pitch", 0)                 # + = front end up (rearing, howling)
    y0 = leg - crouch                            # underside of the body
    x0 = -(bw // 2)
    x1 = x0 + bw - 1
    z0 = -(bl // 2)
    z1 = z0 + bl - 1

    def rise(z):
        return int(round((z - z0) / float(max(bl - 1, 1)) * pitch - pitch * 0.5))

    # Body: a rounded block with a deeper chest and a tucked flank.
    chest = p.get("chest", 1)
    for z in range(z0, z1 + 1):
        t = (z - z0) / float(max(bl - 1, 1))
        deep = chest if t > 0.55 else (0 if t > 0.3 else -p.get("tuck", 0))
        hump = p.get("hump", 0) if 0.55 < t < 0.9 else 0
        ya = y0 - deep + rise(z)
        yb = y0 + bh - 1 + hump + rise(z)
        for y in range(ya, yb + 1):
            for x in range(x0, x1 + 1):
                ex = min(x - x0, x1 - x)
                ey = min(y - ya, yb - y)
                ez = min(z - z0, z1 - z)
                near = sorted((ex, ey, ez))
                if near[0] + near[1] < 1:
                    continue
                mat = "coat"
                if y >= yb - p.get("back_rows", 1) + 1 and ex >= 1:
                    mat = "back"
                elif y <= ya + p.get("belly_rows", 1) - 1:
                    mat = "belly"
                s.put(x, y, z, mat)

    # Legs: hip to hoof, swung by the pose; a knee half way for the long-legged.
    hips = [(x1 - lw + 1, z1 - p.get("front_in", 1)), (x0, z1 - p.get("front_in", 1)),
            (x1 - lw + 1, z0 + p.get("rear_in", 1)), (x0, z0 + p.get("rear_in", 1))]
    angs = pose.get("legs", [0, 0, 0, 0])
    knees = pose.get("knees", [0, 0, 0, 0])
    for i, (hx, hz) in enumerate(hips):
        a = math.radians(angs[i])
        k = math.radians(knees[i])
        top_y = y0 + rise(hz)
        length = top_y                           # down to the ground (y = 0) when straight
        half = length * 0.5
        kx, ky, kz = hx, top_y - math.cos(a) * half, hz + math.sin(a) * half
        fy = max(0.0, ky - math.cos(a + k) * half)
        fz = kz + math.sin(a + k) * half
        if pose.get("tuck_legs"):
            fy = max(fy, top_y - half * 1.1)
        for dx in range(lw):
            s.line((hx + dx + 0.5, top_y, hz + 0.5), (hx + dx + 0.5, ky, kz + 0.5), "leg" if p.get("dark_legs") else "coat", 1)
            s.line((hx + dx + 0.5, ky, kz + 0.5), (hx + dx + 0.5, fy, fz + 0.5), "leg", 1)
        if p.get("leg_d", 1) > 1:
            for dx in range(lw):
                s.line((hx + dx + 0.5, top_y, hz - 0.5), (hx + dx + 0.5, ky, kz - 0.5), "leg" if p.get("dark_legs") else "coat", 1)
                s.line((hx + dx + 0.5, ky, kz - 0.5), (hx + dx + 0.5, fy, fz - 0.5), "leg", 1)

    # Neck and head.
    nl = p.get("neck", 3)
    na = math.radians(pose.get("neck_ang", p.get("neck_ang", 45)))
    nw = p.get("neck_w", max(2, bw - 2))
    base = (0.0, y0 + bh - 2 + rise(z1), z1 - 0.5)
    tip = (0.0, base[1] + math.sin(na) * nl, base[2] + math.cos(na) * nl)
    n = int(nl * 2) + 1
    for i in range(n + 1):
        t = i / float(n)
        cy = base[1] + (tip[1] - base[1]) * t
        cz = base[2] + (tip[2] - base[2]) * t
        for x in range(-(nw // 2), -(nw // 2) + nw):
            for dy in range(p.get("neck_h", 3)):
                s.put(x, math.floor(cy - 1 + dy), math.floor(cz), "mane" if ("mane" in pal and dy == p.get("neck_h", 3) - 1) else "coat")
    hl, hw, hh = p["head"]
    hp = pose.get("head_drop", 0)
    hx0 = -(hw // 2)
    hy0 = int(round(tip[1])) - 1 - hp
    hz0 = int(round(tip[2])) - 1
    s.rounded(hx0, hy0, hz0, hx0 + hw - 1, hy0 + hh - 1, hz0 + hl - 1, "coat", 1)
    for x in range(hx0 + 1, hx0 + hw - 1):
        for z in range(hz0, hz0 + hl):
            if (x, hy0 + hh - 1, z) in s.cells:
                s.put(x, hy0 + hh - 1, z, "back")
    sl, sw, sh = p.get("snout", (2, 2, 2))
    sx0 = -(sw // 2)
    sy0 = hy0 + p.get("snout_y", 0)
    sz0 = hz0 + hl
    s.box(sx0, sy0, sz0, sx0 + sw - 1, sy0 + sh - 1, sz0 + sl - 1, "coat")
    if p.get("snout_mat") == "muzzle_tip":
        s.box(sx0, sy0, sz0 + sl - 2, sx0 + sw - 1, sy0 + sh - 1, sz0 + sl - 1, "muzzle")      # a mule's pale muzzle
        s.put(sx0, sy0 + sh - 2, sz0 + sl - 1, "nose")
        s.put(sx0 + sw - 1, sy0 + sh - 2, sz0 + sl - 1, "nose")
    elif p.get("tusks"):
        s.box(sx0, sy0, sz0 + sl - 1, sx0 + sw - 1, sy0 + sh - 1, sz0 + sl - 1, "nose")       # a boar's flat disc
    else:
        s.box(sx0, sy0 + sh - 1, sz0 + sl - 1, sx0 + sw - 1, sy0 + sh - 1, sz0 + sl - 1, "nose")
    if pose.get("jaw"):
        # Open jaw for the bite and the howl: a lower jaw dropped a voxel, teeth showing.
        s.box(sx0, sy0 - 2, sz0, sx0 + sw - 1, sy0 - 2, sz0 + sl - 2, "coat")
        if "tooth" in pal:
            s.put(sx0, sy0 - 1, sz0 + sl - 2, "tooth")
            s.put(sx0 + sw - 1, sy0 - 1, sz0 + sl - 2, "tooth")
    if "belly" in pal and p.get("chin", True):
        for x in range(sx0, sx0 + sw):
            for z in range(sz0, sz0 + sl - 1):
                s.put(x, sy0, z, "belly")
    # Eyes on the sides of the head, forward third.
    ey = hy0 + hh - 2
    s.put(hx0, ey, hz0 + hl - 1, "eye")
    s.put(hx0 + hw - 1, ey, hz0 + hl - 1, "eye")
    # Ears.
    eh = p.get("ear", 2)
    ear_mat = "ear" if "ear" in pal else "back"
    lay = pose.get("ears_back", False)
    for side in (hx0, hx0 + hw - 1):
        for i in range(eh):
            if lay:
                s.put(side, hy0 + hh - 1 + (1 if i == 0 else 0), hz0 - i, ear_mat)
            else:
                s.put(side, hy0 + hh + i, hz0 + (0 if i < 2 else -1), ear_mat)
    if p.get("ear_w", 1) > 1 and not lay:
        for side, d in ((hx0, -1), (hx0 + hw - 1, 1)):
            for i in range(1, eh):
                s.put(side + d, hy0 + hh + i - 1, hz0, ear_mat)
    # Antlers: a beam up and back from each side with three tines.
    if p.get("antlers"):
        for side, d in ((hx0, -1), (hx0 + hw - 1, 1)):
            bx, by, bz = side, hy0 + hh, hz0 + 1
            beam = [(0, 0, 0), (d, 1, 0), (d, 2, -1), (2 * d, 3, -1), (2 * d, 4, -2), (3 * d, 5, -2), (3 * d, 6, -3), (3 * d, 7, -3)]
            for (ax, ay, az) in beam:
                s.put(bx + ax, by + ay, bz + az, "antler")
            for (ax, ay, az) in [(d, 2, 0), (d, 3, 1), (2 * d, 4, 0), (2 * d, 5, 1), (3 * d, 6, -1), (4 * d, 7, -1), (4 * d, 8, -2), (2 * d, 6, -3), (2 * d, 7, -4)]:
                s.put(bx + ax, by + ay, bz + az, "antler")
    if p.get("tusks"):
        s.put(sx0 - 1, sy0 + 1, sz0 + sl - 2, "tusk")
        s.put(sx0 + sw, sy0 + 1, sz0 + sl - 2, "tusk")
        s.put(sx0 - 1, sy0 + 2, sz0 + sl - 2, "tusk")
        s.put(sx0 + sw, sy0 + 2, sz0 + sl - 2, "tusk")
    # Tail.
    tl = p.get("tail", 4)
    ta = math.radians(pose.get("tail_ang", p.get("tail_ang", -40)))
    tw = p.get("tail_w", 1)
    tb = (0.0, y0 + bh - 2 + rise(z0), z0 + 0.5)
    for i in range(tl * 2 + 1):
        t = i / float(tl * 2)
        cy = tb[1] + math.sin(ta) * tl * t
        cz = tb[2] - math.cos(ta) * tl * t
        fat = tw if (t < 0.85 or tw < 3) else tw - 1
        for dx in range(fat):
            for dy in range(fat):
                mat = p.get("tail_mat", "coat")
                if "tip" in pal and t > 0.75:
                    mat = "tip"
                if "tail" in pal and p.get("tail_flag") and (pose.get("flag") or dy == 0):
                    mat = "tail"
                s.put(math.floor(-(fat / 2.0) + dx + 0.5), math.floor(cy + dy), math.floor(cz), mat)
    if p.get("mane_ridge") and "mane" in pal:
        for z in range(z0 + bl // 2, z1 + 1):
            s.put(-1, y0 + bh + rise(z) + (p.get("hump", 0) if z < z1 - 1 else 0), z, "mane")
            s.put(0, y0 + bh + rise(z) + (p.get("hump", 0) if z < z1 - 1 else 0), z, "mane")
    s.speckle("coat", "back", p.get("speckle", 8), 1)
    s.speckle("coat", "belly", p.get("speckle_light", 3), 2)
    return s


WOLF = {"body": (5, 6, 15), "leg": 7, "leg_w": 1, "leg_d": 2, "neck": 3, "neck_ang": 28, "neck_w": 3, "neck_h": 4,
        "head": (4, 5, 4), "snout": (4, 3, 2), "ear": 2, "tail": 7, "tail_ang": -55, "tail_w": 2, "chest": 1, "tuck": 1,
        "back_rows": 2, "dark_legs": False, "speckle": 14, "hump": 1, "tail_mat": "back"}
DEER = {"body": (5, 6, 15), "leg": 12, "leg_w": 1, "neck": 7, "neck_ang": 62, "neck_w": 3, "neck_h": 3,
        "head": (4, 3, 3), "snout": (3, 2, 2), "ear": 3, "tail": 2, "tail_ang": -20, "tail_w": 2, "chest": 1, "tuck": 1,
        "tail_flag": True, "speckle": 6, "speckle_light": 4}
STAG = dict(DEER, body=(6, 7, 17), leg=13, neck=8, neck_w=4, neck_h=4, head=(4, 4, 4), antlers=True, hump=1)
BOAR = {"body": (7, 8, 14), "leg": 5, "leg_w": 2, "neck": 2, "neck_ang": 5, "neck_w": 5, "neck_h": 5,
        "head": (5, 5, 5), "snout": (3, 3, 3), "ear": 2, "tail": 3, "tail_ang": 20, "tail_w": 1,
        "chest": 1, "hump": 2, "back_rows": 2, "tusks": True, "chin": False, "speckle": 18, "mane_ridge": False}
FOX = {"body": (3, 4, 10), "leg": 5, "leg_w": 1, "neck": 2, "neck_ang": 40, "neck_w": 3, "neck_h": 3,
       "head": (3, 3, 3), "snout": (3, 1, 1), "ear": 3, "tail": 8, "tail_ang": -25, "tail_w": 3, "chest": 0,
       "dark_legs": False, "speckle": 5, "snout_y": 0}
MULE = {"body": (6, 8, 19), "leg": 13, "leg_w": 2, "leg_d": 2, "neck": 7, "neck_ang": 48, "neck_w": 4, "neck_h": 5,
        "head": (6, 4, 5), "snout": (4, 3, 4), "snout_mat": "muzzle_tip", "ear": 5, "tail": 8, "tail_ang": -78, "tail_w": 1,
        "chest": 1, "back_rows": 1, "speckle": 7, "tail_mat": "mane", "chin": False}

WALK_A = {"legs": [22, -18, -20, 20], "knees": [-10, 6, 8, -12]}
WALK_B = {"legs": [-18, 22, 20, -20], "knees": [6, -10, -12, 8]}
RUN_A = {"legs": [48, 38, -46, -36], "knees": [-22, -14, 20, 12]}
RUN_B = {"legs": [-34, -24, 40, 30], "knees": [50, 40, -44, -34], "crouch": 1}


def add_pack_saddle(s, p):
    """A mule's load: a girthed saddle frame with a canvas pannier each side and a roll on top."""
    bw, bh, bl = p["body"]
    top = p["leg"] + bh
    x0 = -(bw // 2)
    x1 = x0 + bw - 1
    s.box(x0, top, -4, x1, top, 3, "leather")
    s.box(x0 - 1, top - 5, -1, x1 + 1, top - 5, 0, "leather")             # girth
    for z in (-1, 0):
        for y in range(top - 5, top + 1):
            s.put(x0 - 1, y, z, "leather")
            s.put(x1 + 1, y, z, "leather")
    for side, d in ((x0 - 1, -1), (x1 + 1, 1)):
        xa, xb = (side + d * 3, side) if d < 0 else (side, side + d * 3)
        s.rounded(min(xa, xb), top - 6, -5, max(xa, xb), top - 1, 3, "canvas", 1)
        s.box(min(xa, xb), top - 3, -5, max(xa, xb), top - 3, 3, "canvas_d")
        s.box(min(xa, xb), top - 1, -2, max(xa, xb), top - 1, -2, "rope")
        s.box(min(xa, xb), top - 1, 1, max(xa, xb), top - 1, 1, "rope")
    s.rounded(x0, top + 1, -5, x1, top + 3, 3, "canvas_d", 1)                 # bedroll
    s.box(x0, top + 1, -3, x1, top + 3, -3, "rope")
    s.box(x0, top + 1, 1, x1, top + 3, 1, "rope")
    # Halter.
    return s


def animals():
    out = {}
    for name, pal, p, frames in [
        ("wolf", FUR_WOLF, WOLF, {
            "stand": {}, "walk_a": WALK_A, "walk_b": WALK_B,
            "run_a": dict(RUN_A, ears_back=True), "run_b": dict(RUN_B, ears_back=True),
            "crouch": {"crouch": 3, "legs": [28, 28, -24, -24], "knees": [-58, -58, 62, 62], "neck_ang": 8, "head_drop": 0,
                       "ears_back": True, "tail_ang": -10, "jaw": True},
            "lunge": {"legs": [62, 56, -58, -50], "knees": [-10, -6, 12, 8], "neck_ang": 14, "pitch": 3, "jaw": True,
                      "ears_back": True, "tail_ang": 0},
            "howl": {"neck_ang": 80, "pitch": 2, "jaw": True, "tail_ang": -70}}),
        ("deer", FUR_DEER, DEER, {
            "stand": {}, "graze": {"neck_ang": -42, "head_drop": 1, "legs": [8, 2, 0, 0]},
            "run_a": dict(RUN_A, flag=True, tail_ang=70, neck_ang=48), "run_b": dict(RUN_B, flag=True, tail_ang=70, neck_ang=48)}),
        ("stag", FUR_STAG, STAG, {
            "stand": {}, "graze": {"neck_ang": -38, "head_drop": 1, "legs": [8, 2, 0, 0]},
            "run_a": dict(RUN_A, flag=True, tail_ang=70, neck_ang=50), "run_b": dict(RUN_B, flag=True, tail_ang=70, neck_ang=50)}),
        ("boar", FUR_BOAR, BOAR, {"stand": {}, "root": {"neck_ang": -30, "head_drop": 1},
                                  "run_a": {"legs": [38, 30, -36, -28]}, "run_b": {"legs": [-28, -20, 30, 24], "crouch": 1}}),
        ("fox", FUR_FOX, FOX, {"stand": {}, "run_a": dict(RUN_A, tail_ang=5), "run_b": dict(RUN_B, tail_ang=-5),
                               "sit": {"pitch": 4, "legs": [0, 0, 60, 60], "knees": [0, 0, -110, -110], "tail_ang": -5, "neck_ang": 70}}),
        ("mule", FUR_MULE, MULE, {"stand": {}, "walk_a": WALK_A, "walk_b": WALK_B, "graze": {"neck_ang": -40, "head_drop": 1}}),
    ]:
        for fname, pose in frames.items():
            out["%s_%s" % (name, fname)] = quadruped(pal, p, pose)
    for fname, pose in {"stand": {}, "walk_a": WALK_A, "walk_b": WALK_B}.items():
        out["mule_pack_%s" % fname] = add_pack_saddle(quadruped(FUR_MULE, MULE, pose), MULE)
    out.update(rabbits())
    out.update(birds())
    return out


def rabbits():
    out = {}
    for fname in ("sit", "hop"):
        s = Sculpt(FUR_RABBIT)
        hop = fname == "hop"
        y = 2 if hop else 0
        s.rounded(-2, y, -3, 1, y + 3, 2, "coat", 1)
        s.box(-1, y, -2, 0, y, 1, "belly")
        s.box(-1, y + 3, -2, 0, y + 3, 1, "back")
        s.rounded(-2, y + 2, 2, 1, y + 4, 4, "coat", 1)                # head
        s.put(-2, y + 3, 4, "eye")
        s.put(1, y + 3, 4, "eye")
        for i in range(3):                                             # ears: up when sitting, laid back in the hop
            if hop:
                s.put(-2, y + 5, 2 - i, "ear")
                s.put(1, y + 5, 2 - i, "ear")
            else:
                s.put(-2, y + 5 + i, 2, "ear")
                s.put(1, y + 5 + i, 2, "ear")
        s.box(-1, y + 1, -4, 0, y + 2, -4, "tail")
        if hop:
            s.box(-2, 1, -5, -2, 1, -3, "coat")                        # hind legs kicked out
            s.box(1, 1, -5, 1, 1, -3, "coat")
            s.box(-2, 1, 2, -2, 1, 4, "coat")
            s.box(1, 1, 2, 1, 1, 4, "coat")
        else:
            s.box(-2, 0, -3, -2, 1, -1, "back")                        # haunches
            s.box(1, 0, -3, 1, 1, -1, "back")
        out["rabbit_%s" % fname] = s
    return out


def birds():
    out = {}
    for fname in ("perch", "fly_a", "fly_b"):
        s = Sculpt(FEATHER)
        s.rounded(-1, 1, -2, 0, 3, 1, "body", 1)
        s.box(-1, 1, -1, 0, 1, 1, "breast")
        s.box(-1, 3, 1, 0, 4, 2, "body")                               # head
        s.box(-1, 3, 3, 0, 3, 3, "beak")
        s.put(-1, 4, 2, "eye")
        s.put(0, 4, 2, "eye")
        s.box(-1, 2, -4, 0, 2, -3, "wing")                             # tail
        if fname == "perch":
            s.box(-2, 1, -2, -2, 3, 0, "wing")
            s.box(1, 1, -2, 1, 3, 0, "wing")
            s.put(-1, 0, 0, "beak")                                    # feet
            s.put(0, 0, 0, "beak")
        else:
            up = fname == "fly_a"
            for i in range(1, 5):
                y = 3 + (i // 2 if up else -(i // 2))
                s.box(-1 - i, y, -2 + (1 if i > 2 else 0), -1 - i, y, 0, "wing")
                s.box(i, y, -2 + (1 if i > 2 else 0), i, y, 0, "wing")
        out["bird_%s" % fname] = s
    return out


# ------------------------------------------------------------------ carts

def cart_body():
    """A two-wheeled covered trade cart: plank bed, staved sides, three hoops under a canvas tilt, a load, shafts."""
    s = Sculpt(WOODS)
    y = 11                                                             # bed height: the axle is at wheel radius 8
    s.box(-10, y, -22, 9, y + 1, 21, "wood")                           # bed planks
    for z in range(-22, 22):
        if z % 4 == 0:
            s.box(-10, y + 1, z, 9, y + 1, z, "wood_d")                # plank seams
    s.box(-10, y - 1, -20, -9, y - 1, 19, "wood_d")                    # sills
    s.box(8, y - 1, -20, 9, y - 1, 19, "wood_d")
    s.box(-12, y - 3, -1, 11, y - 2, 0, "wood_d")                      # axle
    for x in (-10, 9):                                                 # side boards with staves
        s.box(x, y + 2, -22, x, y + 7, 21, "wood")
        s.box(x, y + 5, -22, x, y + 5, 21, "wood_l")
        for z in (-22, -11, 0, 10, 21):
            s.box(x, y + 2, z, x, y + 9, z, "wood_d")
    s.box(-9, y + 2, -22, 8, y + 7, -22, "wood")                       # tailboard
    s.box(-9, y + 2, 21, 8, y + 5, 21, "wood")                         # low front board
    s.box(-7, y + 6, 20, 6, y + 6, 22, "wood_d")                       # the box seat
    # Hoops and the canvas tilt (open at the front so the load shows).
    for z in (-21, -8, 6):
        for i, (dx, dy) in enumerate([(10, 8), (10, 12), (9, 15), (7, 17), (4, 18), (0, 19)]):
            s.put(-dx, y + dy, z, "wood_d")
            s.put(dx - 1, y + dy, z, "wood_d")
    prof = [(10, 9), (10, 10), (10, 11), (10, 12), (10, 13), (9, 14), (9, 15), (8, 16), (7, 17), (6, 17), (5, 18), (4, 18), (3, 19), (2, 19), (1, 19), (0, 19)]
    for z in range(-22, 8):
        for (dx, dy) in prof:
            mat = "canvas_d" if (z in (-21, -8, 6) or (dy in (12, 16) and z % 3 == 0)) else "canvas"
            s.put(-dx - 1, y + dy, z, mat)
            s.put(dx, y + dy, z, mat)
    for (dx, dy) in prof:                                              # back curtain, tied
        for x in range(-dx, dx):
            if (x + dy) % 5 != 0:
                s.put(x, y + dy, -22, "canvas_d")
    s.speckle("canvas", "canvas_d", 7, 3)
    # Load at the open front: two barrels, sacks, a crate.
    for (cx, cz) in ((-5, 13), (4, 14)):
        s.rounded(cx - 3, y + 2, cz - 3, cx + 2, y + 9, cz + 2, "barrel", 1)
        s.box(cx - 3, y + 4, cz - 3, cx + 2, y + 4, cz + 2, "iron")
        s.box(cx - 3, y + 7, cz - 3, cx + 2, y + 7, cz + 2, "iron")
    s.rounded(-8, y + 2, 2, -2, y + 6, 8, "sack", 1)
    s.rounded(0, y + 2, 3, 7, y + 5, 9, "sack_d", 1)
    s.rounded(-4, y + 6, 4, 3, y + 9, 9, "sack", 1)
    s.box(-3, y + 10, 5, -1, y + 10, 7, "apple")
    s.put(0, y + 10, 6, "green")
    # Shafts forward to the mule, and a prop leg under the front.
    for x in (-8, 7):
        s.box(x, y - 1, 22, x, y, 46, "wood_l")
        s.box(x, y - 1, 44, x, y, 46, "iron")
    s.box(-8, y - 1, 30, 7, y - 1, 30, "wood_d")
    s.box(-1, y - 8, -21, 0, y - 1, -21, "wood_d")                     # lantern post at the tail
    s.put(0, y - 9, -21, "iron")
    return s


def cart_wheel():
    """A 16-voxel spoked wheel, origin at the hub; the axle runs along x."""
    s = Sculpt(WOODS)
    r = 8.0
    for y in range(-8, 8):
        for z in range(-8, 8):
            d = math.hypot(y + 0.5, z + 0.5)
            if 6.4 <= d <= r:
                s.box(0, y, z, 1, y, z, "wood_d")                      # felloe
                if d > 7.3:
                    s.box(0, y, z, 1, y, z, "iron")                    # iron tyre
            elif d <= 1.9:
                s.box(-1, y, z, 2, y, z, "wood")                       # nave
    for k in range(8):                                                 # spokes
        a = k * math.pi / 4.0
        for t in range(2, 7):
            s.put(0, math.floor(math.sin(a) * t), math.floor(math.cos(a) * t), "wood_l")
    s.box(-1, -1, -1, 2, 0, 0, "iron")
    return s


# ------------------------------------------------------------------ furniture

def furniture():
    out = {}
    s = Sculpt(WOODS)                                                  # bench: seat top at 7 voxels
    s.box(-9, 6, -3, 8, 6, 2, "wood")
    s.box(-9, 6, -1, 8, 6, -1, "wood_l")
    for x in (-8, 6):
        s.box(x, 0, -2, x + 1, 5, -2, "wood_d")
        s.box(x, 0, 1, x + 1, 5, 1, "wood_d")
        s.box(x, 3, -1, x + 1, 3, 0, "wood_d")
    s.box(-6, 3, 0, 5, 3, 0, "wood_d")
    out["bench"] = s
    s = Sculpt(WOODS)                                                  # three-legged stool
    s.rounded(-3, 6, -3, 2, 6, 2, "wood", 1)
    for (x, z) in ((-2, -2), (1, -2), (-1, 1)):
        s.box(x, 0, z, x, 5, z, "wood_d")
    out["stool"] = s
    s = Sculpt(WOODS)                                                  # trestle table, 12 voxels high
    s.box(-14, 11, -7, 13, 11, 6, "wood_l")
    s.box(-14, 11, -3, 13, 11, -3, "wood")
    s.box(-14, 11, 2, 13, 11, 2, "wood")
    for x in (-11, 10):
        s.box(x, 0, -6, x, 0, 5, "wood_d")
        s.line((x + 0.5, 0, -5.5), (x + 0.5, 10, -0.5), "wood_d")
        s.line((x + 0.5, 0, 4.5), (x + 0.5, 10, -0.5), "wood_d")
    s.box(-11, 10, -1, 10, 10, -1, "wood_d")
    out["table"] = s
    return out


# ------------------------------------------------------------------ held tools (origin = fist, +z out of the fist)

def tools():
    out = {}
    s = Sculpt(WOODS)                                                  # smith's hammer
    s.box(0, 0, -2, 0, 0, 7, "wood_l")
    s.box(-1, -2, 6, 1, 1, 8, "iron")
    s.box(-1, -3, 6, 1, -3, 8, "steel")
    out["hammer"] = s
    s = Sculpt(WOODS)                                                  # ladle
    s.box(0, 0, -2, 0, 0, 9, "tin")
    s.box(-1, -2, 9, 1, -1, 11, "tin")
    s.put(0, -1, 10, "soup")
    out["ladle"] = s
    s = Sculpt(WOODS)                                                  # besom broom
    s.box(0, 0, -6, 0, 0, 16, "wood_l")
    s.box(-1, -1, 16, 1, 1, 17, "rope")
    s.rounded(-2, -2, 18, 2, 2, 24, "straw", 1)
    s.speckle("straw", "wicker_d", 22, 4)
    out["broom"] = s
    s = Sculpt(WOODS)                                                  # market basket, hung from the fist by its handle
    s.rounded(-3, -9, -3, 3, -5, 3, "wicker", 1)
    s.box(-2, -6, -2, 2, -5, 2, None)
    s.box(-3, -7, -3, 3, -7, 3, "wicker_d")
    for (x, y) in ((-3, -5), (-3, -4), (-3, -3), (-2, -2), (-1, -1), (0, -1), (1, -1), (2, -2), (3, -3), (3, -4), (3, -5)):
        s.put(x, y, 0, "wicker_d")
    s.put(-1, -6, -1, "apple")
    s.put(1, -6, 0, "apple")
    s.put(0, -6, 1, "green")
    s.put(-2, -6, 1, "green")
    out["basket"] = s
    s = Sculpt(WOODS)                                                  # watchman's lantern
    s.box(0, -1, 0, 0, 0, 0, "iron")
    s.box(-1, -2, -1, 1, -2, 1, "iron")
    s.box(-2, -3, -2, 2, -3, 2, "iron")
    s.box(-2, -9, -2, 2, -9, 2, "iron")
    for (x, z) in ((-2, -2), (2, -2), (-2, 2), (2, 2)):
        s.box(x, -8, z, x, -4, z, "iron")
    s.box(-1, -8, -1, 1, -4, 1, "glass")
    s.box(0, -8, 0, 0, -5, 0, "glow")
    s.put(-1, -6, 0, "glow")
    s.put(1, -6, 0, "glow")
    s.put(0, -6, -1, "glow")
    s.put(0, -6, 1, "glow")
    out["lantern"] = s
    s = Sculpt(WOODS)                                                  # tankard
    s.rounded(-1, -1, 0, 1, 3, 2, "wood_d", 0)
    s.box(-1, 0, 0, 1, 0, 2, "iron")
    s.box(-1, 3, 0, 1, 3, 2, "foam")
    s.box(0, 0, 3, 0, 2, 3, "iron")
    out["tankard"] = s
    s = Sculpt(WOODS)                                                  # fire poker
    s.box(0, 0, -2, 0, 0, 13, "iron")
    s.box(0, -2, 13, 0, -1, 13, "iron")
    out["poker"] = s
    s = Sculpt(WOODS)                                                  # hoe
    s.box(0, 0, -8, 0, 0, 16, "wood_l")
    s.box(-2, -3, 16, 2, -1, 16, "iron")
    out["hoe"] = s
    s = Sculpt(WOODS)                                                  # shoulder sack
    s.rounded(-3, -6, 1, 3, 1, 7, "sack", 1)
    s.box(-1, 2, 3, 1, 3, 5, "sack_d")
    s.box(-1, 2, 4, 1, 2, 4, "rope")
    s.speckle("sack", "sack_d", 10, 5)
    out["sack"] = s
    s = Sculpt(WOODS)                                                  # wooden waster (practice sword)
    s.box(0, -1, -2, 0, 0, 0, "leather")
    s.box(-2, -1, 1, 2, 0, 1, "wood_d")
    s.box(0, -1, 2, 0, 0, 14, "wood_l")
    s.put(0, 0, 15, "wood_l")
    out["waster"] = s
    s = Sculpt(WOODS)                                                  # watch spear
    s.box(0, 0, -11, 0, 0, 20, "wood")
    s.box(0, -1, 20, 0, 1, 20, "iron")
    s.box(0, 0, 21, 0, 0, 24, "steel")
    s.box(0, -1, 21, 0, 1, 22, "steel")
    out["spear"] = s
    s = Sculpt(WOODS)                                                  # ledger
    s.box(-2, 1, 0, 2, 1, 5, "leather")
    s.box(-2, 2, 0, 1, 2, 5, "page")
    s.box(2, 2, 0, 2, 2, 5, "leather")
    s.put(0, 2, 2, "red")
    out["ledger"] = s
    s = Sculpt(WOODS)                                                  # water pail
    s.rounded(-2, -8, -2, 2, -4, 2, "wood", 1)
    s.box(-1, -5, -1, 1, -4, 1, None)
    s.box(-2, -7, -2, 2, -7, 2, "iron")
    s.box(-2, -5, -2, 2, -5, 2, "iron")
    for (x, y) in ((-2, -4), (-2, -3), (-2, -2), (-1, -1), (0, -1), (1, -1), (2, -2), (2, -3), (2, -4)):
        s.put(x, y, 0, "rope")
    out["pail"] = s
    s = Sculpt(WOODS)                                                  # pilgrim's staff
    s.box(0, 0, -12, 0, 0, 14, "wood")
    s.box(0, -1, 14, 0, 0, 15, "wood_d")
    s.put(0, 1, 13, "wood_d")
    out["staff"] = s
    s = Sculpt(WOODS)                                                  # bedroll for a traveller's back or a camp
    s.rounded(-5, 0, -2, 4, 3, 1, "canvas_d", 1)
    s.box(-3, 0, -2, -3, 3, 1, "rope")
    s.box(2, 0, -2, 2, 3, 1, "rope")
    out["bedroll"] = s
    return out


def build_all():
    models = {}
    models.update(animals())
    models["cart_body"] = cart_body()
    models["cart_wheel"] = cart_wheel()
    models.update(furniture())
    models.update(tools())
    return models


def export_doc():
    models = build_all()
    return {
        "schema": "realm-ai/1",
        "id": "voxel_props",
        "version": 1,
        "doc": "Generated by tools/ai_props/ai_props.py (never edit by hand): animals in pose frames, the trade cart and its wheel, seat furniture and held tools as voxel lists at 1/16 m. game/ai/models/ai_voxel_models.gd meshes them with VoxelGear's volume mesher and RigBake (one surface, rig_voxel.gdshader). voxels = [x, y, z, material index]; origin = the model's own zero in volume coordinates.",
        "voxel_m": 0.0625,
        "surfaces": list(SURFACES),
        "models": {k: models[k].export() for k in sorted(models)},
    }


def dump(doc):
    lines = ["{"]
    keys = [k for k in doc if k != "models"]
    for k in keys:
        lines.append("  %s: %s," % (json.dumps(k), json.dumps(doc[k])))
    lines.append('  "models": {')
    names = list(doc["models"])
    for i, n in enumerate(names):
        lines.append("    %s: %s%s" % (json.dumps(n), json.dumps(doc["models"][n], separators=(",", ":")), "," if i < len(names) - 1 else ""))
    lines.append("  }")
    lines.append("}")
    return "\n".join(lines) + "\n"


def _floating(cells):
    """Voxels not joined to the largest piece by a face, an edge or a corner."""
    left = set(cells)
    parts = []
    while left:
        seed = left.pop()
        comp = {seed}
        stack = [seed]
        while stack:
            x, y, z = stack.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    for dz in (-1, 0, 1):
                        nb = (x + dx, y + dy, z + dz)
                        if nb in left:
                            left.discard(nb)
                            comp.add(nb)
                            stack.append(nb)
        parts.append(comp)
    parts.sort(key=len, reverse=True)
    return sum(len(p) for p in parts[1:])


def check(doc=None):
    doc = doc or export_doc()
    errors = []
    for name, m in doc["models"].items():
        sz = m["size"]
        if any(sz[i] > MAX_SIZE[i] for i in range(3)) and not name.startswith("cart_body"):
            errors.append("%s: size %s over %s" % (name, sz, list(MAX_SIZE)))
        if not m["voxels"]:
            errors.append("%s: empty" % name)
        for mat in m["materials"]:
            if mat["surface"] not in SURFACES:
                errors.append("%s: surface %s" % (name, mat["surface"]))
            c = mat["color"]
            if not (len(c) == 7 and c[0] == "#"):
                errors.append("%s: colour %s" % (name, c))
        if len(m["materials"]) > 16:
            errors.append("%s: %d materials (16 at most)" % (name, len(m["materials"])))
        cells = {(v[0], v[1], v[2]) for v in m["voxels"]}
        loose = _floating(cells)
        if loose:
            errors.append("%s: %d voxels float free of the model" % (name, loose))
        glow = sum(1 for v in m["voxels"] if m["materials"][v[3]]["glow"])
        if glow > 12:
            errors.append("%s: %d glow voxels (12 at most)" % (name, glow))
    return errors


def render(out_dir):
    from PIL import Image, ImageDraw
    sys.path.insert(0, os.path.join(ROOT, "tools", "gear_grids"))
    import gear_grids
    os.makedirs(out_dir, exist_ok=True)
    doc = export_doc()
    tiles = []
    for name, m in doc["models"].items():
        colors = {i: mat["color"] for i, mat in enumerate(m["materials"])}
        glow = {i for i, mat in enumerate(m["materials"]) if mat["glow"]}
        cells = {(v[2], v[0], v[1]): v[3] for v in m["voxels"]}
        img = gear_grids.render_iso(cells, colors, 6, glow)
        tiles.append((name, img))
    pad = 12
    label = 14
    width = 1900
    x = pad
    y = pad
    row_h = 0
    places = []
    for name, img in tiles:
        w = max(img.width, 8 * len(name))
        if x + w + pad > width:
            x = pad
            y += row_h + label + pad
            row_h = 0
        places.append((name, img, x, y))
        x += w + pad
        row_h = max(row_h, img.height)
    sheet = Image.new("RGBA", (width, y + row_h + label + pad), (52, 58, 50, 255))
    dr = ImageDraw.Draw(sheet)
    for name, img, px, py in places:
        sheet.alpha_composite(img, (px, py))
        dr.text((px, py + img.height + 1), name, fill=(230, 226, 214, 255))
    path = os.path.join(out_dir, "ai_props_contact_sheet.png")
    sheet.convert("RGB").save(path)
    return path


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    cmd = argv[0] if argv else "check"
    if cmd == "export":
        text = dump(export_doc())
        if "--check" in argv:
            cur = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
            if cur.replace("\r\n", "\n") != text:
                print("ai_props: %s is stale; run `ai_props.py export`" % os.path.relpath(OUT, ROOT))
                return 1
            print("ai_props: export up to date (%d models)" % len(json.loads(text)["models"]))
            return 0
        with open(OUT, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print("ai_props: wrote %s (%d models)" % (os.path.relpath(OUT, ROOT), len(json.loads(text)["models"])))
        return 0
    if cmd == "check":
        errs = check()
        for e in errs:
            print("ERROR " + e)
        print("ai_props: %d errors" % len(errs))
        return 1 if errs else 0
    if cmd == "render":
        print(render(argv[1] if len(argv) > 1 else "."))
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
