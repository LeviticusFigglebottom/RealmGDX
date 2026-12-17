"""The rider's horse and the Belorgard stable (lane prod-mount, docs/slice/prod-mount/README.md), 1 voxel = 1/16 m.

Bramble is a bay riding mare with black points, a white blaze, a dark mane and a long tail, saddled and bridled:
a wine saddle cloth under a brown leather saddle with a raised pommel and cantle, a girth, stirrups and reins from
the bit to the pommel. She comes as pose frames the game swaps by gait (stand, walk_a/b, trot_a/b, canter_a/b,
run_a/b for the gallop, graze), built with the four-legged builder the valley's deer and mules use
(aip_quadruped.py). Each frame carries a `saddle` marker: the top of the seat, where the rider's hips sit.

Harrow's Stable is a lean-to on a frame of 16-voxel bays (STYLE_RULES R2.1): two stalls open to the front (+z)
under a shingled roof that falls toward the yard, boarded sides and back, a stall partition, a hay rack and a
manger, straw on a trodden floor, a water trough and a hitching rail before it, a hay bale, a saddle on its rack
and a pitchfork against a post. Its use point is the hitching rail's middle. One `stable` model: the game places it
with the grounded-props rules (ValleyGroundedProps) and draws it as ONE merged mesh."""
import math

from aip_quadruped import gait, gallop, quadruped
from aip_sculpt import Sculpt, hash3, rot2
from aip_stations import PAL as ST_PAL, post
from aip_things import boards

# ------------------------------------------------------------------ the horse

FUR_BAY = {"coat": ("#6b3d22", "MATTE"), "back": ("#58321c", "MATTE"), "belly": ("#7d5236", "MATTE"),
           "leg": ("#2a211c", "MATTE"), "hoof": ("#1e1815", "STONE"), "mane": ("#1f1814", "MATTE"),
           "nose": ("#2a211d", "MATTE"), "muzzle": ("#3d2e25", "MATTE"), "eye": ("#120e0c", "MATTE"),
           "blaze": ("#cdc4b0", "MATTE"), "ear": ("#58321c", "MATTE"),
           "leather": ("#553824", "WOOD"), "leather_d": ("#3c2718", "WOOD"), "blanket": ("#5c2a2c", "CLOTH"),
           "blanket_d": ("#4a2124", "CLOTH"), "iron": ("#3a3c40", "METAL")}

HORSE = {
    "torso": [(-13.0, 21.0, 2.3, 3.1), (-10.0, 21.2, 3.5, 4.5), (-4.0, 20.8, 3.5, 4.4), (2.5, 20.6, 3.6, 4.7),
              (8.0, 21.2, 3.4, 4.8), (11.0, 22.4, 2.5, 3.8)],
    "muscles": [(-9.8, 19.4, 2.2, 1.7, 3.4, 3.1, "coat"), (8.4, 19.4, 2.2, 1.6, 3.0, 2.8, "coat")],
    "halter": [(5.6, 6.6), (-1.3, -0.3)],
    "power": 2.3, "back_at": 0.62, "belly_at": -0.62,
    "tail_from": (-13.8, 23.4), "tail": -76, "tail_len": 12.0, "tail_r": (1.1, 1.5), "tail_mat": "mane",
    "front": {"hip": (8.8, 17.8), "x": 3, "chain": [(0, 0, 4, 2), (0.2, -5.4, 3, 2), (0.3, -9.0, 3, 2), (0.2, -10.6, 2, 2), (0.2, -15.6, 2, 2), (0.7, -17.3, 3, 2)],
              "bend": [0, 0.3, 1.0, 1.0, 0.25, 0], "mats": ["coat", "coat", "leg", "leg", "leg"], "hoof_rows": 2},
    "hind": {"hip": (-9.6, 19.0), "x": 3, "chain": [(0, 0, 5, 2), (1.8, -5.6, 4, 2), (-2.0, -10.4, 3, 2), (-1.6, -12.0, 2, 2), (-1.1, -16.8, 2, 2), (-0.6, -18.5, 3, 2)],
             "bend": [0, 1.0, -1.0, -1.0, -0.2, 0], "mats": ["coat", "coat", "leg", "leg", "leg"], "hoof_rows": 2},
    "neck_from": (10.6, 23.4), "neck": 52, "neck_len": 10.6, "neck_r0": (2.6, 4.0), "neck_r1": (1.8, 2.6), "crest": 1.4,
    "head": -46, "skull": (1.8, 2.5), "skull_long": 1.15, "muzzle": (7.2, 1.4, 1.5), "muzzle_low": 0.15,
    "muzzle_tip": "muzzle", "muzzle_tip_len": 2.2, "eye": (0.8, 1.0), "nose_len": 1.0, "nose_w": 1,
    "ears": [[(-1.4, 1.6, 1.0), (-1.9, 4.6, 1.4)], [(-2.2, 1.8, 1.0), (-2.6, 4.0, 1.2)]],
    "ears_back": [[(-1.4, 1.6, 1.0), (-3.6, 3.0, 1.4)], [(-2.2, 1.6, 1.0), (-3.6, 2.4, 1.2)]],
}

SADDLE_Z = (-5, 4)               # the saddle cloth's span along the back (voxels from the body's middle)


def _head_frame(sp, pose):
    """The head's centre and axes for this pose, as aip_quadruped.quadruped computes them."""
    pitch = pose.get("pitch", 0.0)
    drop = pose.get("crouch", 0.0)
    pivot = sp.get("pivot", sp["hind"]["hip"])

    def xf(p):
        q = rot2(p, pivot, pitch)
        return (q[0], q[1] - drop)
    n0 = xf(sp["neck_from"])
    na = math.radians(pose.get("neck", sp["neck"]))
    nl = sp["neck_len"] * pose.get("neck_stretch", 1.0)
    n1 = (n0[0] + math.cos(na) * nl, n0[1] + math.sin(na) * nl)
    ha = math.radians(pose.get("head", sp["head"]))
    hd = (math.cos(ha), math.sin(ha))
    hu = (-math.sin(ha), math.cos(ha))
    hc = (n1[0] + hd[0] * sp.get("head_fwd", 0.6), n1[1] + hd[1] * sp.get("head_fwd", 0.6))
    return hc, hd, hu


def _blaze(s, sp, pose, y_shift):
    """A white blaze down the face: the middle column's top layer along the head, from the brow to the nose."""
    hc, hd, hu = _head_frame(sp, pose)
    hc = (hc[0], hc[1] - y_shift)
    by_line = {}
    for (x, y, z), m in s.cells.items():
        if x != 0 or m not in ("coat", "back", "muzzle"):
            continue
        u = (z + 0.5 - hc[0]) * hd[0] + (y + 0.5 - hc[1]) * hd[1]
        v = (z + 0.5 - hc[0]) * hu[0] + (y + 0.5 - hc[1]) * hu[1]
        if -0.6 <= u <= sp["muzzle"][0] - 1.6 and v > -0.5:
            k = int(math.floor(u * 1.5))
            if k not in by_line or v > by_line[k][0]:
                by_line[k] = (v, (x, y, z))
    for _v, cell in by_line.values():
        s.cells[cell] = "blaze"


def _tack(s, sp, pose):
    """Saddle cloth, saddle, girth, stirrups, bridle and reins. Returns the saddle marker (x, y, z)."""
    body = {k for k, m in s.cells.items() if m in ("coat", "back", "belly", "muzzle")}
    z0, z1 = SADDLE_Z
    tops = [k[1] for k in body if z0 <= k[2] <= z1 and k[0] == 0]
    top = max(tops)
    # The cloth: one voxel over the back and down the flanks, a darker hem.
    for z in range(z0, z1 + 1):
        col = [k for k in body if k[2] == z and k[1] >= top - 6]
        for (x, y, _) in col:
            for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0)):
                nb = (x + d[0], y + d[1], z)
                if nb not in body:
                    s.cells[nb] = "blanket_d" if (y <= top - 5 or z in (z0, z1)) else "blanket"
    # The girth, all the way round behind the elbow.
    for z in (2, 3):
        for (x, y, _) in [k for k in body if k[2] == z]:
            for d in ((1, 0, 0), (-1, 0, 0), (0, -1, 0)):
                nb = (x + d[0], y + d[1], z)
                if nb not in body and s.cells.get(nb) not in ("blanket", "blanket_d"):
                    s.cells[nb] = "leather_d"
    # The saddle: a seat two voxels deep, the pommel high at the front, the cantle behind, skirts down the sides.
    seat_y = top + 2
    s.box(-3, top + 1, z0 + 1, 3, top + 2, z1 - 1, "leather")
    for (x, z) in ((-3, z0 + 1), (3, z0 + 1), (-3, z1 - 1), (3, z1 - 1)):
        s.put(x, top + 2, z, "blanket")                                   # the seat's corners knocked off
        s.put(x, top + 2, z, None)
    s.box(-3, top + 3, z1 - 2, 3, top + 3, z1 - 1, "leather")             # pommel
    s.box(-1, top + 4, z1 - 2, 1, top + 4, z1 - 2, "leather_d")
    s.put(0, top + 4, z1 - 1, "iron")
    s.box(-3, top + 3, z0 + 1, 3, top + 4, z0 + 1, "leather")             # cantle
    s.box(-2, top + 5, z0 + 1, 2, top + 5, z0 + 1, "leather_d")
    # Skirts: the flap under the seat down each side, on the cloth (widths measured before either side is drawn).
    edge = max(abs(k[0]) for k in s.cells if k[1] == top - 1 and z0 <= k[2] <= z1)
    widths = {y: max([abs(k[0]) for k in s.cells if k[1] == y and z0 <= k[2] <= z1] or [edge]) for y in range(top - 3, top + 1)}
    for side in (1, -1):
        for y in range(top - 3, top + 1):
            for z in range(z0 + 2, z1 - 1):
                s.put(side * (widths[y] + 1), y, z, "leather")
        # Stirrup leather and iron hanging from the skirt, short (combat-anim round two): the rider's legs are
        # Barony-short, so the irons hang where his feet are when he sits astride (heels in the irons).
        # The irons ride just outside the skirt, level with its hem (game/tools/combat_anim/ride_fit.gd).
        x = side * (widths[top - 3] + 2)
        s.put(x, top, 1, "leather_d")
        s.box(x, top - 2, 0, x, top - 2, 2, "iron")
        s.put(x, top - 1, 0, "iron")
        s.put(x, top - 1, 2, "iron")
    # Reins: from the bit at each corner of the mouth back to the pommel.
    bands = [k for k, m in s.cells.items() if m == "leather" and k[2] > z1 + 4]
    if bands:
        bz = max(k[2] for k in bands)
        front = [k for k in bands if k[2] >= bz - 1]
        for side in (1, -1):
            sidek = [k for k in front if (k[0] > 0 if side > 0 else k[0] < 0)] or front
            bit = min(sidek, key=lambda k: k[1])
            s.put(bit[0], bit[1], bit[2], "iron")
            s.line((bit[0] + 0.5, bit[1] + 0.5, bit[2] - 0.5), (side * 2.0 + 0.5, top + 3.5, z1 - 2.5), "leather_d")
    return (0, seat_y + 1, (z0 + z1) // 2)


def horse_frames(pal=FUR_BAY, sp=HORSE):
    wa, wb = gait(3.5)
    ta, tb = gait(5.5, 3)
    ca, cb = gallop(4.5, 1)
    ra, rb = gallop(5.5, 2)
    frames = {
        "stand": {},
        "walk_a": dict(wa, neck=50), "walk_b": dict(wb, neck=50),
        "trot_a": dict(ta, neck=56, head=-42), "trot_b": dict(tb, neck=56, head=-42),
        "canter_a": dict(ca, neck=44, head=-36, tail=-48), "canter_b": dict(cb, neck=46, head=-38, tail=-52),
        "run_a": dict(ra, neck=36, head=-24, tail=-40, ears="back"),
        "run_b": dict(rb, neck=40, head=-28, tail=-46, ears="back"),
        "graze": {"neck": -40, "head": -70, "neck_stretch": 1.12, "feet": [(2, 0), (-1, 0), (0, 0), (0, 0)]},
    }
    out = {}
    for name, pose in frames.items():
        s = quadruped(pal, sp, pose)
        # quadruped() grounds the sculpt; the head maths needs the shift it applied (none unless a hoof was lifted).
        y_shift = 0
        _blaze(s, sp, pose, y_shift)
        seat = _tack(s, sp, pose)
        s.drop_crumbs()
        s.markers = {"saddle": seat}
        s.meta["kind"] = "mount"
        out[name] = s
    return out


# ------------------------------------------------------------------ the stable

PAL = dict(ST_PAL)
PAL.update({
    "shingle": ("#5b4c3f", "WOOD"), "shingle_d": ("#493c31", "WOOD"),     "hay": ("#a8934f", "LEAF"), "hay_d": ("#86733a", "LEAF"), "water": ("#3f5560", "GLASS"),
})
BAY = 16                 # overworld frame bay: 2-voxel post + 14-voxel bay (STYLE_RULES 1.1)
W_BAYS = 4               # 64 voxels across + the last post: two stalls of two bays
D_BAYS = 3               # 48 deep
FRONT_PLATE = 38         # the low (front) wall plate
BACK_PLATE = 50          # the high (back) wall plate: the roof falls toward the yard


def _station():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    return s


def _roof_y(z, zb, zf):
    """The roof's underside over depth z: BACK_PLATE at the back wall zb, FRONT_PLATE at the front posts zf."""
    t = (z - zb) / float(zf - zb)
    return int(round(BACK_PLATE + (FRONT_PLATE - BACK_PLATE) * t))


def stable():
    """Harrow's Stable: a lean-to of two stalls open to the front (+z). Origin on the ground under the middle of
    its front edge line; use point (the hitching rail's middle) in front of it."""
    s = _station()
    x0 = -(W_BAYS * BAY) // 2            # -32
    x1 = x0 + W_BAYS * BAY + 1           # 33: the last post's far side
    zb = -D_BAYS * BAY                   # -48: the back wall
    zf = 0                               # the front posts' line
    # Floor: trodden earth with straw in the stalls, a strip of mud where the horses stand at the rail.
    for x in range(x0 - 13, x1 + 15):
        for z in range(zb - 1, zf + 18):
            m = "mud" if hash3(x // 3, 0, z // 3, 5) % 3 else "mud_d"
            if zb + 2 < z < zf - 1 and hash3(x // 2, 1, z // 2, 9) % 5 < 3:
                m = "hay" if hash3(x, 2, z, 4) % 3 else "hay_d"
            s.put(x, 0, z, m)
    # Frame: posts every bay along the front and the back, corner posts, sill beams on the sides.
    for i in range(W_BAYS + 1):
        x = x0 + i * BAY
        post(s, x, zf - 1, FRONT_PLATE, "wood_d", 2, 1)
        post(s, x, zb, BACK_PLATE, "wood_d", 2, 1)
    for z in range(zb, zf, BAY):
        post(s, x0, z, _roof_y(z, zb, zf), "wood_d", 2, 1)
        post(s, x1 - 1, z, _roof_y(z, zb, zf), "wood_d", 2, 1)
    # Back wall and the two sides: upright boards between the posts, each board its own tone, one dark seam.
    boards(s, x0 + 2, 1, zb, x1 - 2, BACK_PLATE - 1, zb + 1, 0, 3, 11, seams=True)
    for (xa, xb) in ((x0, x0 + 1), (x1 - 1, x1)):
        for z in range(zb + 2, zf - 1):
            top = _roof_y(z, zb, zf) - 1
            for x in range(xa, xb + 1):
                for y in range(1, top + 1):
                    b = (z - zb) // 3
                    tone = ("wood", "wood_d", "wood_l", "wood")[hash3(b, x, 3, 2) % 4]
                    if (z - zb) % 3 == 2:
                        tone = "seam"
                    if 18 <= y <= 24 and abs(z - (zb + zf) // 2) <= 4 and x == (xa if xa == x0 else xb):
                        tone = "seam"          # a small shuttered window, shut
                    s.put(x, y, z, tone)
    # Wall plates and the front beam.
    s.box(x0, FRONT_PLATE + 1, zf - 1, x1, FRONT_PLATE + 2, zf, "wood_d")
    s.box(x0, BACK_PLATE + 1, zb, x1, BACK_PLATE + 2, zb + 1, "wood_d")
    # Rafters every bay, then shingles in courses over them, with an overhang at the front and the sides.
    for i in range(W_BAYS + 1):
        x = x0 + i * BAY
        for z in range(zb - 2, zf + 7):
            y = _roof_y(z, zb, zf) + 3
            s.box(x, y - 1, z, x + 1, y, z, "wood")
    for z in range(zb - 3, zf + 8):
        y = _roof_y(z, zb, zf) + 5
        course = (z - zb + 3) // 4
        for x in range(x0 - 3, x1 + 4):
            m = ("shingle", "shingle_d", "wood_l")[hash3(x // 3 + course, course, 1, 17) % 3]
            if (z - zb + 3) % 4 == 3:
                m = "shingle_d"
            s.put(x, y, z, m)
            s.put(x, y - 1, z, "shingle_d" if (x in (x0 - 3, x1 + 3) or z in (zb - 3, zf + 7)) else m)
    # The stall partition (half height) down the middle, with a top rail.
    xm = x0 + 2 * BAY
    boards(s, xm, 1, zb + 2, xm + 1, 22, zf - 6, 2, 4, 3, seams=True)
    s.box(xm, 23, zb + 2, xm + 1, 24, zf - 6, "wood_d")
    # Hay racks and mangers against the back wall, one per stall.
    for cx in (x0 + BAY, x0 + 3 * BAY):
        s.box(cx - 8, 14, zb + 2, cx + 8, 17, zb + 6, "wood_d")                # manger
        s.box(cx - 7, 15, zb + 3, cx + 7, 17, zb + 5, "hay")
        for x in range(cx - 8, cx + 9, 3):                                   # rack bars over it, leaning out
            s.line((x + 0.5, 22.5, zb + 2.5), (x + 0.5, 32.5, zb + 7.5), "wood")
        s.box(cx - 8, 32, zb + 7, cx + 8, 33, zb + 8, "wood_d")
        s.box(cx - 7, 23, zb + 3, cx + 7, 30, zb + 5, "hay_d")
    # The water trough outside the left front post, the hitching rail in front, a hay bale, a saddle on its rack,
    # a pitchfork against the right front post, and a lantern bracket on the middle post.
    boards(s, x0 - 12, 1, zf + 3, x0 - 2, 8, zf + 9, 0, 3, 6)
    s.box(x0 - 11, 6, zf + 4, x0 - 3, 8, zf + 8, "water")
    s.box(x0 - 12, 1, zf + 3, x0 - 12, 1, zf + 9, "wood_d")
    for x in (x0 - 4, x1 + 3):                                                # rail posts on stone pads
        s.box(x - 1, 0, zf + 13, x + 1, 1, zf + 15, "stone")
        post(s, x, zf + 14, 17, "wood_d", 2, 1)
    s.box(x0 - 4, 16, zf + 14, x1 + 4, 17, zf + 15, "wood_l")
    s.box(x0 - 4, 0, zf + 12, x1 + 4, 0, zf + 17, "mud_d")
    for x in (x0 + 10, x1 - 14):
        s.box(x, 15, zf + 14, x + 1, 15, zf + 15, "rope")                     # tether rings
    s.box(x1 + 6, 1, zf - 10, x1 + 13, 9, zf - 2, "hay")                     # a bale against the side wall
    s.box(x1 + 6, 5, zf - 10, x1 + 13, 5, zf - 2, "rope")
    s.box(x1 + 2, 1, zf - 9, x1 + 5, 2, zf - 3, "hay_d")
    s.box(x1 + 2, 1, zf - 13, x1 + 13, 1, zf - 11, "mud")
    for z in (zb + 12, zb + 20):                                             # saddle rack on the right side wall
        s.box(x1 + 1, 18, z, x1 + 4, 19, z + 1, "wood_d")
    s.box(x1 + 2, 20, zb + 11, x1 + 4, 21, zb + 22, "leather")
    s.box(x1 + 2, 22, zb + 19, x1 + 4, 22, zb + 21, "leather")
    s.box(x1 + 3, 13, zb + 15, x1 + 3, 19, zb + 15, "leather")
    s.line((x1 + 2.5, 1.5, zf + 2.5), (x1 + 2.5, 30.5, zf - 0.5), "wood_l")   # pitchfork shaft
    for dz in (-1, 0, 1):
        s.box(x1 + 2, 31, zf - 1 + dz, x1 + 2, 34, zf - 1 + dz, "iron")
    s.box(x0 + 2 * BAY, 30, zf + 1, x0 + 2 * BAY + 1, 30, zf + 3, "iron")     # lantern bracket (the lamp is WS9's)
    s.box(x0 + 2 * BAY, 26, zf + 3, x0 + 2 * BAY + 1, 29, zf + 3, "iron")
    s.markers = {"use": (0, 0, zf + 18), "stall_l": (x0 + BAY, 0, (zb + zf) // 2), "stall_r": (x0 + 3 * BAY, 0, (zb + zf) // 2),
                 "master": (x1 + 6, 0, zf + 6)}
    s.drop_crumbs()
    return s




def build():
    out = {"stable": stable()}
    for name, s in horse_frames().items():
        out["horse_" + name] = s
    return out


PLACED = {
    "belorgard_stable": [("stable", (0, 0, 0), 0)],
}
