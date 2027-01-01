"""The source of the blight: the physician who carried it down, and what he sets on the floor.

He told them to stay in their houses and went from door to door himself. The root has him by the back and by one leg; with the
other he still goes his round, in the waxed coat and the beaked mask, the bag over his shoulder. What he takes out of his sleeve
now he sets on the floor (`plant`), and that is a body of its own: `blight_pod`."""
from lord_kit import *                                              # noqa: F401,F403
from monster_kit import staff
from monsters_lords import end_of, leaves, lord_clips
from monsters_lords2 import hung

SPECIES = {}
mk_ground_of = lambda spec: __import__("monster_kit")._Ground(spec)     # noqa: E731
H = 36.0
STAFF, BACK = 36.0, .42                                              # how long the iron staff is, how much of it stands under the fist
ROOT = (11.0, 18.0, 25.5, 33.0, 39.0)                                # how far behind him the joints of the great root lie
SEED_IN = 4.6                                                        # the seed is up his sleeve until he takes it out


def _mask(k, hy, hz, hw, hh, hd):
    """Boiled leather with a beak, as they wore it against the air; one glass is whole. Out of the other it grows."""
    k.along("mask", "hide", "head", [(hz - .2, 0, hy - .1, hw * 1.12, hh * .98), (hz + hd * .75, 0, hy - .05, hw * 1.06, hh * .86), (hz + hd * 1.18, 0, hy - .25, hw * .66, hh * .56)], c=.5, two_sided=True)
    k.tube("beak", "hide", "head", [[0, hy - .35, hz + hd * .95, 1.05, 1.15], [0, hy - .55, hz + hd + 1.7, .78, .86], [0, hy - 1.35, hz + hd + 3.9, .48, .52], [0, hy - 2.55, hz + hd + 5.6, .12, .14]])
    k.tube("beakseam", "thread", "head", [[0, hy + .72, hz + hd * .95, .10, .12], [0, hy + .26, hz + hd + 1.7, .10, .12], [0, hy - .86, hz + hd + 3.9, .08, .10]])
    for i, (z, w) in enumerate(((1.15, 1.02), (2.5, .78))):
        k.along("beakband%d" % i, "brass", "head", [(hz + hd + z - .12, 0, hy - .42 - .30 * i, w, w * 1.05), (hz + hd + z + .12, 0, hy - .50 - .30 * i, w * .97, w * 1.02)], c=.3, two_sided=True)
    ex, ey, ez = .92, hy + .52, hz + hd * 1.02
    k.along("glass_l", "brass", "head", [(ez - .35, ex, ey, .74, .74), (ez + .22, ex * 1.02, ey, .66, .66)], c=.3, two_sided=True, lopsided=True)
    k.along("lens", "lens", "head", [(ez - .1, ex, ey, .5, .5), (ez + .16, ex, ey, .46, .46)], c=.25, lopsided=True)
    k.along("rim", "brass", "head", [(ez - .35, -ex, ey, .74, .74), (ez + .18, -ex * 1.02, ey, .68, .68)], c=.3, two_sided=True, lopsided=True)
    k.tube("shoot0", "root", "head", [[-ex, ey - .1, ez - .6, .44, .44], [-ex - .25, ey + .1, ez + .7, .36, .36], [-ex - 1.15, ey + 1.0, ez + 1.25, .27, .27], [-ex - 1.35, ey + 2.5, ez + .55, .16, .16], [-ex - .75, ey + 3.9, ez + .25, .05, .05]], lopsided=True)
    k.tube("shoot1", "root_lite", "head", [[-ex, ey, ez - .4, .3, .3], [-ex + .1, ey - .5, ez + .7, .24, .24], [-ex - .45, ey - 1.7, ez + 1.0, .15, .15], [-ex - .25, ey - 2.9, ez + .75, .05, .05]], lopsided=True)
    k.block("shootbud", "glow", "head", [-ex - .72, ey + 4.05, ez + .25], (.24, .34, .24), c=.1, lopsided=True)
    # the hood, and the broad hat on it; the brim is eaten on one side
    k.slices("hood", "coat", "head", [(hy + hh * 1.16, 0, hz - .3, hw * .7, hd * .75), (hy + hh * .6, 0, hz - .35, hw * 1.28, hd * 1.18), (hy - hh * .5, 0, hz - .5, hw * 1.34, hd * 1.14), (hy - hh * 1.35, 0, hz - .7, hw * 1.7, hd * 1.3)], c=.7, two_sided=True, caps=[True, False])
    k.cut(["hood"], z=[hz + hd * .55, 99], ax=[0, hw * 1.05], y=[hy - hh * 2, hy + hh * .7])
    k.slices("brim", "coat_deep", "head", [(hy + hh * .98, 0, hz + .1, 4.3, 4.1), (hy + hh * .84, 0, hz + .1, 4.5, 4.3)], c=1.7)
    k.cut(["brim"], x=[-99, -2.7], z=[-99, hz - 1.0])
    k.slices("crown", "coat_deep", "head", [(hy + hh * .98 + 2.9, -.2, hz - .35, 1.55, 1.6), (hy + hh * .96, 0, hz - .1, 2.15, 2.2)], c=.8)
    k.slices("hatband", "thread", "head", [(hy + hh * .98 + .75, 0, hz - .12, 2.14, 2.2), (hy + hh * .98 + .2, 0, hz - .1, 2.24, 2.3)], c=.8, two_sided=True, caps=[False, False])


def _root(k, hip):
    """It has him by the back, and lies behind him on the floor as long as a boat. All of it turns on `hub`, which stands in the middle of
    him, so that it can go round him without going through him."""
    k.bone("hub", [0, hip - 1.0, 0], "body")
    at = [(0, hip + 2.6, -2.6), (0, 11.5, -7.4)] + [(0, 2.3 - .25 * i, -z) for i, z in enumerate(ROOT)]
    for i, p in enumerate(at):
        k.bone("root%d" % i, p, "root%d" % (i - 1) if i else "hub")
    bones = ["root%d" % i for i in range(len(at))]
    fat = [1.7, 2.1, 2.55, 2.05, 1.5, 1.05, .62]
    k.tube("root", "root", None, [[p[0], p[1], p[2], f, f * .92] for p, f in zip(at, fat)] + [[0, .9, -46.0, .14, .14]], bones=bones + [bones[-1]], smooth=2)
    for i, (off, lift, f) in enumerate(((1.55, .9, .62), (-1.5, 1.2, .54), (.3, 2.0, .46))):       # the lesser ones, twisted round it
        pts = []
        for j, (p, q) in enumerate(zip(at, fat)):
            t = j * 1.25 + i * 2.1
            pts.append([p[0] + math.cos(t) * q * .92, max(f, p[1] + math.sin(t) * q * .88), p[2], f * (1 - .07 * j), f * (1 - .07 * j)])
        k.tube("strand%d" % i, "root_lite" if i == 1 else "root", None, pts, bones=bones, smooth=2, lopsided=True)
    for i, (j, sg, l) in enumerate(((2, 1, 4.6), (2, -1, 3.8), (3, -1, 5.0), (4, 1, 4.4), (5, -1, 3.2), (5, 1, 2.6))):      # what goes out from it over the floor
        x, y, z = at[j]
        k.tube("feeler%d" % i, "root", "root%d" % j, [[sg * fat[j] * .5, 1.5, z - .6, .62, .6], [sg * (fat[j] + l * .5), .95, z - 2.0, .42, .42], [sg * (fat[j] + l), .3, z - 3.0 - l * .3, .08, .1]], lopsided=True)
    for i, (j, x, y, z, s) in enumerate(((1, 1.2, 1.9, -.6, .85), (2, -.9, 1.7, -2.6, 1.0), (2, .5, 1.9, -5.0, .66), (3, .8, 1.3, -3.4, .8), (4, -.6, 1.0, -2.8, .55))):       # boils on it, that beat
        px, py, pz = at[j]
        k.block("rootboil%d" % i, "pus", "root%d" % j, [px + x, py + y * .8, pz + z], (s * 1.1, s * .8, s * 1.1), c=s * .45, taper=.72, lopsided=True)
        k.block("rootsore%d" % i, "glow", "root%d" % j, [px + x, py + y * .8 + s * .68, pz + z], (s * .5, s * .2, s * .5), c=s * .2, lopsided=True)
    # the girdle of it about his hips, out of which it goes to the back
    for i, (y, w, d, f) in enumerate(((hip + 2.5, 3.15, 2.75, .62), (hip + .9, 3.5, 3.05, .74), (hip - .8, 3.45, 3.1, .60))):
        pts = [[math.sin(a) * w, y + math.sin(a * 2 + i) * .5, math.cos(a) * d, f, f] for a in [math.tau * j / 12 for j in range(13)]]
        k.tube("girdle%d" % i, "root" if i != 1 else "root_lite", "body", pts, lopsided=True)


def boss_blight_source():
    k = Kit("boss_blight_source", "The source of the blight: the physician who carried it down. Still in the waxed coat and the beaked mask, the bag over his shoulder, he goes his round on one leg of his own and one of root; the great root has grown into his back and comes after him over the floor. Where his coat stands open there are ribs, and behind them what beats is not a heart any more. Two things he does alike in every fight: the iron staff goes up in both hands over his hat and the breast lies bare (a blade turns it), or he goes down low and the root draws in to one side before it goes round the whole floor (nothing turns that). Looks: as he is, and with the bag taken.")
    biped(k, H=H, hip=.475, sh=4.3, shy=.775, fore=(.9, 2.3), chest=(3.35, 2.15), waist=(2.25, 1.6), hips=(2.6, 1.8), hipx=1.75, arm=.36, thick=.86, splay=.65, hand=1.16, claw=0, fingers=4, foot=(1.1, 2.6, .8), round=.44,
          head=(1.75, 2.15, 1.9), neck_y=29.0, head_y=32.2, arm_r=(1.0, .74, .80, .55), foot_mat="boot", trouser="hose")
    std_mats(k, skin="#7f8064", deep="#565a44", light="#9a9a7c", coat="#31362c", coat_deep="#1a1d18", coat_pale="#565c49", linen="#8d866b", linen_deep="#575141", stain="#4b4a25", hide="#4d3826", hide_deep="#2b1e14", hide_pale="#775a3d", brass="#7d6233", brass_deep="#44351b",
             lens="#9fb27a", thread="#a39570", iron="#474b4c", iron_deep="#27292a", iron_lite="#7c8283", sap="#14120e", root="#4b3a29", root_deep="#291e15", root_lite="#705a40", moss="#56602f", pus="#a9a25c", glow="#a9d65e", bone="#a59c7e", boot="#2b241d", boot_pale="#574a3a", hose="#35332a", hose_deep="#201f19", bag="#5d3d26", bag_deep="#33210f", bag_pale="#8a6340")
    for m, kd, f in (("coat", "leather", dict(grain=.10, streak=3, edge=.10)), ("coat_deep", "leather", dict(grain=.10, edge=.10)), ("linen", "cloth", dict(grain=.13, streak=4)), ("hide", "leather", dict(grain=.13, edge=.12)), ("brass", "metal", dict(grain=.12)), ("iron", "metal", dict(grain=.12)),
                     ("root", "matte", dict(grain=.22, streak=4, edge=.10)), ("root_lite", "matte", dict(grain=.20, streak=4, edge=.10)), ("bone", "matte", dict(grain=.10)), ("boot", "leather", {}), ("hose", "cloth", {}), ("bag", "leather", dict(grain=.12, edge=.14)), ("pus", "skin", dict(grain=.12)), ("thread", "cloth", {})):
        k.mat(m, kd, **f)
    for m, kd in (("glow", "ember"), ("lens", "ember"), ("sap", "metal")):
        k.mat(m, kd, grain=.1 if m == "glow" else 0, top=0, under=0, edge=0)
    g = k.geo
    hip, wy, cy, sy, fs, hy, hz, hw, hh, hd, sh = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd", "sh")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    kn, hx = g["knee"], g["hx"]
    one_hand(k, ["finger*", "palm_l", "thumb_l", "leg_l", "foot_l"])
    fingers_that_open(k, "l")
    _root(k, hip)
    # ---- the breast: ribs, and what beats behind them
    k.bone("heart", [0, cy + .3, fs + 1.1], "chest")
    k.block("hollow", "sap", "chest", [0, cy + .2, fs * .6 + 1.95], (1.75, 2.9, .5), c=.7)
    k.slices("heart", "glow", "heart", [(cy + 2.1, .1, fs + 1.5, .55, .5), (cy + .9, 0, fs + 1.7, 1.25, .95), (cy - .6, -.1, fs + 1.65, 1.15, .9), (cy - 1.9, .1, fs + 1.4, .4, .4)], c=.4, lopsided=True)
    for i, (x0, y0, x1, y1) in enumerate(((.2, 2.0, 2.0, 3.0), (-.3, 2.0, -1.9, 2.8), (.5, -1.6, 2.0, -2.9), (-.5, -1.5, -1.8, -3.1))):        # the roots that go into it
        k.tube("vein%d" % i, "root", "chest", [[x0, cy + y0 * .7, fs + 2.1, .34, .34], [lerp(x0, x1, .6), cy + lerp(y0, y1, .5), fs + 2.5, .30, .30], [x1, cy + y1, fs + 1.9, .24, .24]], lopsided=True)
    for i in range(4):
        y = cy + 2.1 - 1.25 * i
        gone = i == 2
        k.tube("rib%d_l" % i, "bone", "chest", [[2.7, y + .6, fs + .5, .30, .28], [2.1, y + .15, fs + 2.25, .30, .26], [1.0 if not gone else 1.55, y - .25, fs + 2.9, .20, .20]])
    # ---- the coat: waxed, down to the shin, open before. It is cut away over the breast
    k.bone("sway", [0, hip, 0], "body")
    k.bone("sway1", [0, hip - 7.0, 0], "sway")
    k.slices("coat", "coat", "chest", [(sy + 1.3, 0, fs * .9, 2.4, 1.8, {"bone": "chest"}), (sy - .4, 0, fs * .8, sh * .98, 2.55, {"bone": "chest"}), (cy - .5, 0, fs * .5, 3.75, 2.65, {"bone": "chest"}), (wy, 0, 0, 2.95, 2.3, {"bone": "spine"})], c=1.0, two_sided=True, caps=[True, False])
    k.cut(["coat"], z=[fs * .5 + 1.0, 99], ax=[0, 2.05], y=[wy - 1, sy - .2])
    k.slices("skirts", "coat", "sway", [(hip + .2, 0, 0, 3.55, 3.1, {"bone": "body"}), (hip - 7.0, 0, -.2, 4.5, 4.0, {"bone": "sway"}), (3.4, 0, -.5, 5.3, 4.9, {"bone": "sway1"})], c=1.5, two_sided=True, caps=[False, False])
    k.cut(["skirts"], z=[.5, 99], ax=[0, 1.9])
    k.cut(["skirts"], z=[-99, -1.5], ax=[0, 1.5], y=[0, hip - 3.0])
    k.cut(["skirts"], x=[-99, -1.6], z=[.2, 99], y=[0, 9.5])          # torn off where the root came down that leg
    k.fringe(["skirts"], 6.2, 3.5)
    k.slices("cape", "coat_deep", "chest", [(sy + 2.2, 0, fs - .1, 1.9, 1.7), (sy + 1.0, 0, fs * .9, 3.6, 2.5), (sy - .8, 0, fs * .8, 5.3, 3.1), (sy - 4.4, 0, fs * .5, 5.8, 3.7)], c=1.4, two_sided=True, caps=[False, False])
    k.fringe(["cape"], sy - 3.4, sy - 4.5)
    k.cut(["cape"], z=[-99, -.6], ax=[0, 2.5], y=[0, sy - .6])              # torn open over the back, where it comes out
    k.cut(["cape"], z=[.6, 99], ax=[0, 2.4])
    k.slices("apron", "linen", "body", [(hip + .6, 0, 2.95, 1.75, .22, {"bone": "body"}), (hip - 5.0, .1, 3.5, 2.0, .20, {"bone": "sway"}), (6.5, .1, 4.1, 2.2, .18, {"bone": "sway1"})], c=.08, two_sided=True)
    k.fringe(["apron"], 8.6, 6.6)
    k.slices("sleeve_l", "coat", "upper_arm_l", [(ay + 1.0, ax - .2, az, 1.1, 1.3, {"bone": "upper_arm_l"}), (ay - 1.2, ax + .05, az, 1.45, 1.55, {"bone": "upper_arm_l"}), (ey, ex, ez, 1.35, 1.5, {"bone": "upper_arm_l"}), (ey - .5, ex, ez, 1.4, 1.55, {"bone": "lower_arm_l"}), (wyy + .6, wx, wz, 1.75, 1.95, {"bone": "lower_arm_l"})], c=.5, two_sided=True, caps=[True, False])
    k.fringe(["sleeve_*"], wyy + 1.6, wyy + .7)
    # ---- the seed he carries up his left sleeve. In every clip but `plant` it stays there
    k.bone("seed", [wx, wyy - 1.9, wz + .1], "lower_arm_l")
    k.slices("seed", "pus", "seed", [(wyy - 1.0, wx, wz + .1, .2, .2), (wyy - 1.8, wx, wz + .1, .95, .95), (wyy - 2.9, wx, wz + .1, .85, .85), (wyy - 3.6, wx, wz + .1, .15, .15)], c=.35, lopsided=True)
    k.slices("seedglow", "glow", "seed", [(wyy - 2.0, wx, wz + .1, .99, .5), (wyy - 2.5, wx, wz + .1, .97, .48)], c=.2, lopsided=True)
    # ---- the leg that is not his any more
    for i in range(4):
        pts = []
        for j in range(8):
            y = lerp(hip - .8, .7, j / 7)
            a = i * math.tau / 4 + j * .78
            w = lerp(1.75, 1.2, j / 7)
            pts.append([-(lerp(hx, g["foot"][0], j / 7)) + math.cos(a) * w, y, math.sin(a) * w + .1, .62 - .03 * j, .62 - .03 * j])
        k.tube("legroot%d" % i, "root" if i % 2 else "root_lite", None, pts, bones=["leg_r0" if p[1] > kn else ("leg_r1" if p[1] > 2.2 else k.foot_bone.replace("_l", "_r")) for p in pts], lopsided=True)
    for i, (dx, dz) in enumerate(((-1.9, 3.0), (-.4, 4.2), (1.3, 3.2), (-2.6, .2), (-.6, -3.4))):
        x = -g["foot"][0]
        k.tube("toeroot%d" % i, "root", k.foot_bone.replace("_l", "_r"), [[x + dx * .2, 1.1, dz * .2, .62, .6], [x + dx * .7, .75, dz * .7, .44, .42], [x + dx, .25, dz, .10, .12]], lopsided=True)
    # ---- the bag, over the right shoulder, on the left hip; and it is grown through too
    k.bone("sway_bag", [3.1, hip + 2.4, .2], "body")
    k.tube("strap", "bag", "chest", [[-2.6, sy + 1.3, fs + .6, .55, .18], [-1.0, cy + 2.8, fs + 3.0, .55, .18], [1.6, wy + 1.0, fs + 2.7, .55, .18], [4.6, hip + .2, .9, .5, .18]], up=[0, 0, 1], lopsided=True)
    bx, by = 5.35, hip - 2.2
    k.block("bagbody", "bag", "sway_bag", [bx, by, .2], (1.15, 1.9, 2.6), c=.35, lopsided=True)
    k.block("bagflap", "bag", "sway_bag", [bx + .25, by + .95, .2], (1.12, 1.1, 2.72), c=.3, lopsided=True)
    for z in (-1.1, 1.5):
        k.block("bagbuckle%d" % (z > 0), "brass", "sway_bag", [bx + 1.42, by + .25, z], (.12, .42, .34), lopsided=True)
    k.tube("bagroot0", "root", "sway_bag", [[bx - .2, by + 1.9, -1.6, .34, .34], [bx + 1.2, by + 1.6, -1.1, .30, .30], [bx + 1.45, by - .4, -.1, .24, .24], [bx + .9, by - 2.5, .7, .10, .10]], lopsided=True)
    k.tube("bagroot1", "root_lite", "sway_bag", [[bx, by + 1.9, 1.6, .26, .26], [bx + 1.25, by + 1.2, 2.2, .22, .22], [bx + 1.0, by - 1.9, 2.5, .07, .07]], lopsided=True)
    for i, (z, l) in enumerate(((-.4, 1.5), (.35, 1.9), (1.0, 1.3))):                        # the knives; they are clean
        k.block("knife%d" % i, "iron_lite", "sway_bag", [bx - .1, by + 2.0 + l * .5, z], (.09, l * .5, .22), lopsided=True)
    k.mat("iron_lite", "metal", grain=.04)
    # ---- shelves of fungus on the shoulder the root came out at
    for i, (x, y, z, s) in enumerate(((-3.6, sy + .9, -1.6, 1.5), (-4.6, sy - .6, -1.0, 1.2), (-2.5, sy + 1.9, -1.9, 1.0), (-4.3, sy + 1.6, .2, .8))):
        k.slices("shelf%d" % i, "fungus", "chest", [(y + .30, x, z, s, s * .9), (y - .16, x, z, s * .62, s * .55)], c=s * .35, lopsided=True)
    k.mat("fungus", "matte", grain=.16, streak=2)
    k.colors["fungus"] = "#8e7448"
    # the neck of the great root: it goes into the back as thick as it lies on the floor, and the coat is torn round it
    zb = fs * .4 - 2.5
    k.tube("neckroot", "root", None, [[0, hip - 1.2, -2.5, 1.7, 1.5], [0, hip + 1.9, -3.3, 1.75, 1.6], [-.1, wy + .6, zb - .8, 1.5, 1.4], [-.3, cy + .2, zb - .5, 1.2, 1.15], [-.5, cy + 1.6, zb + .3, .95, .9], [-.6, cy + 2.8, zb + 1.6, .6, .6]], bones=["body", "body", "spine", "chest", "chest", "chest"], smooth=2, lopsided=True)
    for i, (x0, w) in enumerate(((1.1, .6), (-1.3, .5))):                        # lesser ones twisted up it
        pts = [[math.cos(j * .9 + i * 2.6) * (1.7 - .16 * j) - .08 * j, lerp(hip, cy + 2.4, j / 5), zb - .8 - abs(math.sin(j * .9 + i * 2.6)) * (1.2 - .12 * j), w, w] for j in range(6)]
        k.tube("necktwist%d" % i, "root_lite" if i else "root", None, pts, bones=["body", "body", "spine", "chest", "chest", "chest"], smooth=2, lopsided=True)
    for i in range(11):                                                             # the torn edge of the coat, turned out
        a = math.tau * (i + .5) / 11
        x, y = -.3 + math.sin(a) * 1.75, cy + .5 + math.cos(a) * 2.5
        l = 1.5 + .7 * ((i * 7) % 3)
        b = "chest" if y > wy + 1.2 else "spine"
        k.tube("tear%d" % i, "coat_pale" if i % 3 == 1 else "coat", b, [[x * 1.05, y, zb + .5, .85, .22], [x + math.sin(a) * .9, y + math.cos(a) * .7, zb - .9, .62, .16], [x + math.sin(a) * 1.0, y + math.cos(a) * .6 - .5, zb - .9 - l, .10, .08]], up=[math.sin(a), math.cos(a), 0], lopsided=True)
    # what holds him: three of them come out of the tear beside the trunk and take him by both shoulders and by the flank, over the coat
    zc = fs * .8 - 2.55
    for i, (mat, pts) in enumerate((("root", [[-.9, cy + .6, zb - .2, .80, .7], [-2.4, cy + 2.2, zc - .75, .72, .62], [-3.9, sy + .7, zc + .2, .62, .55], [-4.3, sy + 1.9, fs * .8, .50, .45], [-3.9, sy + .6, fs + 2.5, .34, .32], [-3.0, sy - 1.8, fs + 3.0, .10, .1]]),
                                    ("root", [[.6, cy + .8, zb - .2, .72, .62], [2.2, cy + 2.5, zc - .7, .64, .55], [3.7, sy + .8, zc + .2, .55, .5], [4.2, sy + 1.8, fs * .8, .42, .4], [3.8, sy + .4, fs + 2.4, .28, .26], [3.2, sy - 1.4, fs + 2.8, .08, .08]]),
                                    ("root_lite", [[.7, cy - .6, zb - .3, .62, .55], [2.5, wy + 1.6, zb - .35, .54, .48], [3.9, wy + 1.0, zb + 1.9, .44, .4], [3.9, wy + 1.4, fs + 1.4, .28, .26], [3.0, wy + 2.4, fs + 2.6, .08, .08]]))):
        k.tube("grip%d" % i, mat, "chest", pts, smooth=2, lopsided=True)
    k.tube("backroot", "root", "chest", [[-.6, cy - 2.4, fs * .3 - 2.9, 1.35, 1.2], [-1.6, cy + 1.2, fs * .5 - 3.3, 1.15, 1.0], [-3.0, sy + .6, -1.9, .85, .8], [-3.9, sy + 1.3, .6, .55, .5], [-3.1, sy - .6, fs + 2.4, .36, .34], [-2.0, cy + 2.4, fs + 2.6, .20, .2]], lopsided=True)
    k.tube("backroot1", "root_lite", "chest", [[.8, cy - 2.6, fs * .3 - 2.8, 1.0, .9], [1.5, cy + 1.4, fs * .5 - 3.1, .8, .7], [2.7, sy + 1.0, -1.5, .52, .5], [3.3, sy + 1.6, .5, .30, .3], [2.9, sy + .2, fs + 2.0, .14, .14]], lopsided=True)
    _mask(k, hy, hz, hw, hh, hd)
    # ---- the iron staff, knotted at the head like a root, and wet
    x, y, top = staff(k, "staff", STAFF, 1.0, BACK, mat="iron")
    k.along("staffknot", "iron", "hand_r", [(top - 3.6, x, y, .32, .32), (top - 2.3, x, y, .95, .9), (top - .6, x + .1, y, 1.15, 1.1), (top + .9, x, y, .75, .7), (top + 1.6, x, y, .2, .2)], c=.45, lopsided=True)
    for i in range(3):
        a = i * math.tau / 3
        k.tube("prong%d" % i, "iron", "hand_r", [[x + math.cos(a) * .7, y + math.sin(a) * .7, top - .9, .36, .36], [x + math.cos(a) * 1.9, y + math.sin(a) * 1.9, top + .6, .28, .28], [x + math.cos(a) * 1.7, y + math.sin(a) * 1.7, top + 2.6, .06, .06]], lopsided=True)
    k.tube("sap0", "sap", "hand_r", [[x + .2, y + .2, top - .5, 1.0, 1.0], [x + .1, y + .15, top - 5.5, .36, .36], [x, y, top - 9.5, .30, .30]], lopsided=True)
    k.armed = False
    # ---- what it did to him
    k.tint("coat_pale", .55, ["coat", "skirts", "sleeve_*", "hood", "cape"], spots={"scale": 1.5, "min": .58, "seed": 4, "stretch": [1, .3, 1]})
    k.tint("coat_deep", .7, ["skirts"], y=[3, 7.5])
    k.tint("moss", .8, ["cape", "brim", "crown", "root", "strand*", "neckroot", "backroot*", "grip*"], spots={"scale": 1.3, "min": .62, "seed": 21}, n=[0, 1, 0], nmin=.25)
    k.tint("moss", .6, ["skirts"], y=[3, 6.5], spots={"scale": 1.0, "min": .5, "seed": 9})
    k.tint("stain", .85, ["apron"], spots={"scale": 1.8, "min": .48, "seed": 12, "stretch": [1, .4, 1]})
    k.tint("linen_deep", .6, ["apron"], y=[6, 9.5])
    k.tint("root_deep", .75, ["root", "strand*", "girdle*", "neckroot", "necktwist*", "legroot*", "feeler*", "backroot*", "grip*"], spots={"scale": .9, "min": .56, "seed": 3, "stretch": [1, .35, 1]})
    k.tint("hide_pale", .5, ["mask", "beak"], spots={"scale": 1.0, "min": .6, "seed": 6})
    k.tint("hide_deep", .7, ["beak"], spots={"scale": .8, "min": .66, "seed": 16})
    k.tint("bag_pale", .5, ["bag*"], spots={"scale": .9, "min": .6, "seed": 8})
    k.tint("iron_deep", .6, ["staff*", "prong*"], spots={"scale": .8, "min": .5, "seed": 2})
    k.look = {"rim": .34, "glow_energy": 1.3, "hot_peak": .8}
    k.extra.update(hot=["rear", "strike", "plant", "signature"])
    k.coats["asis"] = {}                                               # the first is how one meets him
    leaves(k, ["bag*", "knife*", "strap"], "sway_bag", [bx, by, .2])
    _clips(k)
    return k


SPECIES["boss_blight_source"] = boss_blight_source


def _level(k, P):
    """The great root lies on the floor and does not bend with him: fn(pose, M) turns its joints so. M: how his bones stand, in
    voxels / 16, without size."""
    names = P.names
    hub, body = names.index("hub"), names.index("body")
    at = {b[0]: np.array(b[2], float) for b in P.mo.bones}
    rest_y, way = at["hub"][1], at["root2"] - at["root0"]
    long_ = float(np.linalg.norm(way[1:]))
    steep = math.degrees(math.asin(-way[1] / long_))

    def level(p, M):
        a = p["hub"][1]
        R = M[body][:, :3].T @ pm.euler([0, math.radians(a), 0])
        e = euler_of(R)
        e[1] = r(e[1] + 360 * round((a - e[1]) / 360), 2)
        p["hub"] = e
        sunk = rest_y - float(M[hub][1, 3]) * 16
        f = math.radians(steep - math.degrees(math.asin(max(-.2, min(.99, (-way[1] - sunk) / long_)))))
        E = lambda b: pm.euler([math.radians(x) for x in (p.get(b) or [0, 0, 0])[:3]])      # noqa: E731
        was, r1 = E("root0"), E("root1")
        new = pm.euler([f, 0, 0]) @ was
        p["root0"] = euler_of(new)
        p["root2"] = euler_of((new @ r1).T @ was @ r1 @ E("root2"))
    return level


def _clips(k):
    P = Poser(k)
    U = BACK * STAFF                                                  # the fist's height when the staff stands on the floor
    shut, open_, soft = fist("l", 1.0), fist("l", .05), fist("l", .35)
    hide = {"seed": [0, 0, 0, 0, SEED_IN, 0]}

    def coil(a=0.0, lift=0.0, tight=1.0):
        """The root as it lies at his heels: a bend to his left. `a`: how far round him it has gone."""
        t = tight
        return {"hub": [0, a, 0], "root0": [-3 * lift, 0, 0], "root1": [3 * lift, 10 * t, 0], "root2": [0, 30 * t, 0], "root3": [0, 34 * t, 0], "root4": [0, 34 * t, 0], "root5": [0, 30 * t, 0], "root6": [0, 26 * t, 0]}

    def straight(a, lag=0.0):
        """Flung out over the floor; `lag`: how far its end is behind."""
        return {"hub": [0, a, 0], "root1": [0, lag * .5, 0], "root2": [0, lag, 0], "root3": [0, lag, 0], "root4": [0, lag, 0], "root5": [0, lag, 0], "root6": [0, lag, 0]}

    stage, level = P.keys, _level(k, P)

    def keys(name, moments):
        """As Poser.keys; `hub` is how far the root has gone round him as the floor sees it: however he bends, it stays level, and as he goes
        down its first length lies flatter."""
        out = stage(name, moments)
        for q in out:
            if "hub" in q["pose"]:
                level(q["pose"], P.M(q["pose"], q.get("feet"), q.get("attach", 0)))
        return out
    P.keys = keys

    def on_staff(m, s):
        d = np.array(m["blade"][0], float)
        d /= np.linalg.norm(d)
        return dict(m, pose=mix(m["pose"], shut), L=tuple(np.array(m["R"], float) + d * s), palm=(tuple(d), m["blade"][1]))

    def more(m, pose, **kw):
        return dict(m, pose=mix(m["pose"], pose), **kw)
    gf = {"leg_l": [.4, 0, 1.5], "leg_r": [-.3, 0, -1.2]}
    up = ((.05, .995, .05), (0, -.05, .998))
    base = mix(hide, soft)
    stand = {"pose": mix({"body": [3, 6, 0, 0, -.5, 0], "spine": [6, 0, 2], "chest": [9, -4, 3], "neck": [6, 0, 0], "head": [-10, -4, -4]}, base, coil()), "feet": gf, "R": (-7.8, U + .3, 7.0), "blade": up, "L": (6.6, 15.5, 4.5)}
    k.hold_y = U
    slow = [{"bone": "chest", "ch": "rx", "amp": 1.4, "at": .1}, {"bone": "heart", "ch": "z", "amp": .28, "k": 3, "at": 0}, {"bone": "head", "ch": "rz", "amp": 2.2, "at": .4}, {"bone": "sway_bag", "ch": "rz", "amp": 1.5, "at": .5},
            {"bone": "root4", "ch": "ry", "amp": 3.0, "at": .1}, {"bone": "root5", "ch": "ry", "amp": 5.0, "at": .25}, {"bone": "root6", "ch": "ry", "amp": 8.0, "at": .4}]
    trail = {"hub": [0, 0, 0], "root1": [0, 4, 0], "root2": [0, 6, 0], "root3": [0, -6, 0], "root4": [0, -9, 0], "root5": [0, 7, 0], "root6": [0, 10, 0]}
    walk = {"pose": mix({"body": [5, 0, 0, 0, -.4, 0], "spine": [6, 0, 0], "chest": [8, 0, 0], "neck": [5, 0, 0], "head": [-12, 0, 0]}, base, trail), "R": (-7.8, U + 2.2, 8.0), "blade": up, "L": (6.8, 15.5, 3.5)}
    lord_clips(k, P, stand, walk, slow, 5.2, stride=1.05, run=1.9)
    for n in ("walk", "run"):                                          # one leg is his and steps; the other is drawn after. And the root comes along in waves
        c = k.clips[n]
        c["osc"] += [{"bone": "root%d" % i, "ch": "ry", "amp": r(3.5 + 1.5 * i, 1), "at": r(-.14 * i % 1, 2)} for i in range(2, 7)] + [{"bone": "body", "ch": "rx", "amp": 2.0, "at": .1}]
    s0, end = dict(stand, t=0), dict(stand, t=1)
    # PARRY: the staff goes up in both hands over his hat; the coat falls open and what beats in there is bare. He stands as tall as he can
    lift = on_staff({"pose": mix({"body": [-3, 0, 0, 0, .1, -.5], "chest": [-4, 0, 0], "head": [2, 0, 0]}, hide, coil(0, 1)), "feet": {"leg_l": [.4, 0, 1.8], "leg_r": [-.5, 0, -1.8]}, "R": (-5.0, 26.0, 9.0), "blade": ((.35, .93, .05), (0, -.05, .998))}, -7.0)
    high = on_staff({"pose": mix({"body": [-5, 0, 0, 0, .7, -1.4], "spine": [-5, 0, 0], "chest": [-12, 0, 0], "neck": [-4, 0, 0], "head": [8, 0, 0]}, hide, coil(0, 2)), "feet": {"leg_l": [.5, 0, 2.6], "leg_r": [-.6, 0, -2.8]}, "R": (-4.6, 38.5, 4.0), "blade": ((.10, .90, -.42), (0, .42, .90))}, -6.5)
    high1 = on_staff(more(high, {"chest": [-3, 0, 0], "body": [-1.5, 0, 0]}, R=(-4.4, 38.6, 2.6), blade=((.10, .82, -.56), (0, .56, .82))), -6.5)
    P.once("rear", [s0, dict(lift, t=.26), dict(high, t=.60), dict(high, t=.82), dict(high1, t=1)], 1.25)
    down = on_staff({"pose": mix({"body": [18, 0, 0, 0, -2.8, 2.8], "spine": [10, 0, 0], "chest": [14, 0, 0], "head": [-28, 0, 0]}, hide, coil()), "feet": {"leg_l": [.5, 0, 4.8], "leg_r": [-.5, 0, -1.2]}, "R": (-1.8, 13.5, 15.0), "blade": ((.04, -.20, .98), (0, -.98, -.20))}, -6.5)
    over = on_staff(more(down, {"body": [-11, 0, 0, 0, 1.9, 0], "chest": [-12, 0, 0]}, R=(-3.0, 32.0, 14.0), blade=((.08, .64, .76), (0, -.76, .64))), -6.5)
    P.once("strike", [dict(high1, t=0), dict(over, t=.32), dict(down, t=LAND + .01), dict(down, t=.80), end], .54)
    # NO PARRY: down he goes on the knee of root, the staff laid along the floor behind him, and at his other side the root draws out to
    # its whole length. Then it goes round
    squat = {"leg_l": [1.8, 0, 3.4], "leg_r": [-1.6, 3.6, -6.0, 60]}
    low = {"pose": mix({"body": [12, -14, 0, 0, -7.6, 0], "spine": [12, -6, 0], "chest": [14, -8, 0], "head": [-34, 24, 0]}, hide, fist("l", .1), straight(-66)), "feet": squat, "R": (-13.5, 9.5, 3.0), "blade": ((-.93, -.13, -.34), (-.1, .99, -.1)), "L": (11.0, 11.0, 7.0)}
    low1 = more(low, {"body": [3, -6, 0, 0, -.5, 0], "hub": [0, 8, 0]})
    draw = more(stand, {"body": [6, -6, 0, 0, -3.0, 0], "chest": [8, 0, 0], "head": [-10, 8, 0], "hub": [0, -30, 0]}, R=(-10.5, 15.0, 6.0), blade=((-.45, .88, .0), (0, 0, 1)), L=(9.0, 13.0, 7.0))
    P.once("rear2", [s0, dict(draw, t=.25), dict(low, t=.60), dict(low, t=.82), dict(low1, t=1)], 1.25)
    def lash(a, body, lag):
        m = more(low, {}, feet=squat)
        m["pose"] = dict(m["pose"], body=[14, body, 0, 0, -7.9, 0], chest=[14, body * .4, 0], head=[-34, -body * .9, 0], **straight(a, lag))
        return m
    P.once("strike2", [dict(low1, t=0), dict(lash(-118, -6, -9), t=.22), dict(lash(-180, 6, -13), t=LAND), dict(lash(-262, 14, -10), t=.60), dict(lash(-318, 10, -4), t=.74), dict(more(stand, {"hub": [0, -360, 0]}), t=1)], .84)
    # the false one: the staff goes up in the one hand only, and he leans away from it; it comes down and the root goes round
    lie0 = {"pose": mix({"body": [-3, 0, 5, 0, .1, -.5], "chest": [-4, 0, 6], "head": [2, 0, 5]}, hide, open_, coil(-10)), "feet": lift["feet"], "R": (-11.0, 27.0, 5.5), "blade": ((-.34, .93, -.05), (0, .05, .99)), "L": (9.5, 17.0, 7.5)}
    lie = {"pose": mix({"body": [-4, 0, 7, 0, .5, -1.0], "spine": [-3, 0, 3], "chest": [-8, 0, 8], "head": [6, 0, 8]}, hide, open_, coil(-22, 1, .8)), "feet": high["feet"], "R": (-10.8, 34.8, 3.5), "blade": ((-.48, .83, -.26), (0, .28, .95)), "L": (11.0, 20.0, 8.0)}
    P.once("feint", [s0, dict(lie0, t=.24), dict(lie, t=.42), dict(lie, t=.50), dict(low, t=.80), dict(low, t=.88), dict(low1, t=1)], 1.8)
    k.extra["feint"] = {"turn": .50, "end": 1.0, "hit": "strike2"}
    # the plain one: the staff's foot, thrust out from the hip
    cock = {"pose": mix({"body": [2, -26, 0, 0, -1.0, -1.4], "chest": [4, -20, 0], "head": [-6, 42, 0]}, base, coil(20)), "feet": {"leg_l": [.3, 0, 2.8], "leg_r": [-.4, 0, -2.4]}, "R": (-9.0, 20.0, -4.0), "blade": ((.12, -.03, .99), (0, -.99, -.03)), "L": (6.0, 17.5, 6.5)}
    jab = {"pose": mix({"body": [10, 14, 0, 0, -2.0, 3.2], "chest": [10, 16, 0], "head": [-18, -24, 0]}, base, coil(-14)), "feet": {"leg_l": [.4, 0, 1.6], "leg_r": [-.4, 0, 4.8]}, "R": (-3.6, 21.5, 15.5), "blade": ((.05, -.05, .997), (0, -.997, -.05)), "L": (9.5, 16.0, 1.0)}
    P.once("blow", [s0, dict(cock, t=.32), dict(cock, t=.5), dict(jab, t=.5 + LAND / 2), dict(jab, t=.84), end], 1.35)
    P.once("hurt", [s0, dict(more(stand, {"body": [-7, 9, 4, 0, -.4, -1.4], "chest": [-12, 10, 5], "head": [-10, -14, 10], "sway_bag": [0, 0, 14]}, L=(9.0, 21.0, 8.0)), t=.35), end], .42)
    # staggered: down on the knee, hanging on the staff, the free hand pressed over what beats
    knock = {"pose": mix({"body": [-12, 10, 6, 0, -.6, -2.8], "chest": [-16, 10, 8], "head": [-14, -10, 14], "sway_bag": [0, 0, 18]}, hide, open_, coil(12, 1)), "feet": {"leg_l": [.6, 0, 1.0], "leg_r": [-1.0, 0, -5.4]}, "R": (-12.5, 24.0, 6.0), "blade": ((-.42, .87, .22), (0, -.25, .97)), "L": (10.5, 21.0, 4.5)}
    sunk = {"pose": mix({"body": [14, 0, -4, 0, -7.8, 0], "spine": [12, 0, -4], "chest": [12, -6, -5], "neck": [8, 0, 0], "head": [10, 4, -10]}, hide, open_, coil(6)), "feet": {"leg_l": [1.2, 0, 3.6], "leg_r": [-1.0, 3.6, -7.6, 62]}, "R": (-6.5, 22.0, 13.0), "blade": ((.14, .985, .06), (0, -.06, .99)), "L": (1.6, 18.6, 11.5)}
    sunk1 = more(sunk, {"chest": [5, 0, 0], "head": [4, -8, 5]}, L=(1.6, 18.0, 12.2))
    P.once("reel", [s0, dict(knock, t=.13), dict(sunk, t=.34), dict(sunk, t=.46), dict(sunk1, t=.60), dict(sunk, t=.76), end], 2.1)
    # he takes one out of his sleeve, bends, and sets it on the floor before him as one puts down a cup beside a bed
    look = {"pose": mix({"body": [3, -4, 0, 0, -.8, 0], "chest": [10, -8, 0], "neck": [8, 0, 0], "head": [6, -14, 0], "seed": [0, 0, 0, 0, 0, 0]}, open_, coil()), "feet": gf, "R": (-8.2, U + .3, 7.4), "blade": up, "L": (4.0, 21.5, 11.0), "palm": ((.9, .1, -.3), (0, 1, 0))}
    bend = {"pose": mix({"body": [26, -6, 0, 0, -7.4, 1.0], "spine": [16, 0, 0], "chest": [18, -6, 0], "neck": [4, 0, 0], "head": [-10, -6, 0], "seed": [0, 0, 0, 0, 0, 0]}, open_, coil()), "feet": {"leg_l": [1.0, 0, 5.0], "leg_r": [-1.0, 3.6, -5.0, 58]}, "R": (-9.0, U + .3, 9.5), "blade": up, "L": (3.0, 3.6, 17.5), "palm": ((.9, 0, -.3), (0, -1, 0))}
    left = more(bend, {"seed": [0, 0, 0, 0, SEED_IN, 0]}, L=(3.6, 6.4, 15.5))
    P.once("plant", [s0, dict(more(stand, {}, L=(4.6, 20.0, 9.5)), t=.16), dict(look, t=.30), dict(look, t=.40), dict(bend, t=.60), dict(bend, t=.68), dict(left, t=.76), end], 2.2)
    k.extra["sets"] = {"clip": "plant", "at": .66, "on": [r(3.0 / 16, 3), 0, r(18.0 / 16, 3)]}       # when the thing stands on the floor, and where before him
    # at rest: he sits by nobody's bed, both hands on the staff, and listens
    sit = on_staff({"pose": mix({"body": [6, 0, 0, 0, -8.6, 0], "spine": [10, 0, 0], "chest": [12, 0, 0], "neck": [8, 0, 0], "head": [10, 0, 0]}, hide, coil(0, 0, 1.15)), "feet": {"leg_l": [1.0, 0, 4.6], "leg_r": [-1.0, 3.6, -6.6, 62]}, "R": (-2.4, U - 1.0, 11.5), "blade": ((.02, .999, .03), (0, -.03, .999))}, -3.4)
    p, f = P.held(sit)
    k.loop("rest", p, [{"bone": "chest", "ch": "rx", "amp": 1.2, "at": .1}, {"bone": "heart", "ch": "z", "amp": .28, "k": 3}, {"bone": "root6", "ch": "ry", "amp": 7.0, "at": .3}], 6.0, feet=f)
    # seen: the beak comes round first, then he is up
    P.once("notice", [s0, dict(more(stand, {"neck": [4, 16, 0], "head": [4, 30, -8]}), t=.34), dict(more(stand, {"neck": [0, 0, 0], "head": [8, 4, 14]}), t=.58), dict(more(stand, {"head": [8, 4, 14]}), t=.72), end], 1.6)
    # a part of the fight begins: both arms wide, the coat open, the root rises behind him higher than his hat, and comes down
    rise = {"hub": [0, 0, 0], "root0": [20, 0, 0], "root1": [62, 0, 0], "root2": [58, 0, 0], "root3": [26, 6, 0], "root4": [-8, 8, 0], "root5": [-46, 8, 0], "root6": [-56, 0, 0]}
    wide = {"pose": mix({"body": [-3, 0, 0, 0, .5, -.6], "spine": [-4, 0, 0], "chest": [-12, 0, 0], "head": [4, 0, 0]}, hide, open_, rise), "feet": {"leg_l": [.6, 0, 1.2], "leg_r": [-.6, 0, -1.4]}, "R": (-15.5, 25.0, 4.0), "blade": ((-.20, .97, .05), (0, -.05, .99)), "L": (15.5, 25.0, 4.5)}
    P.once("signature", [dict(sit, t=0), dict(more(stand, {"chest": [8, 0, 0], "head": [10, 0, 0]}), t=.26), dict(wide, t=.50), dict(more(wide, {"chest": [-4, 0, 0], "head": [-10, 0, 0], "root5": [-8, 0, 0]}), t=.74), end], 2.6)
    hung(k, "sway", "sway1")
    _pooled(k, P)
    k.once("dead", [(0, k.clips["stand"]["pose"], gf), (1, {"body": [80, 0, 0, 0, -10, 0]})], 1.0)
    k.reach_bad = P.bad


def _pooled(k, P):
    """On his knee the coat does not go into the floor: it comes down in folds round him, shorter by as much as he has sunk."""
    g = mk_ground(k)
    w = np.isin(g.b, [P.names.index("sway"), P.names.index("sway1")])
    b, v = g.b[w], g.v[w]
    for n, c in k.clips.items():
        ks = c.get("keys", [c])
        for q in ks:
            p = q["pose"]
            if (list(p.get("body", [])) + [0] * 6)[4] > -5:
                continue
            s = 0.0
            for _ in range(6):
                p["sway"] = [r(-p["body"][0] * .9 + 4), 0, r(-p["body"][2] * .9), 0, r(s * .45, 2), -.8]
                p["sway1"] = [5, 0, 0, 0, r(s * .55, 2), -1.5]
                M = P.M(p, q.get("feet"), q.get("attach", 0))
                low = float((np.einsum("nj,nj->n", M[b][:, 1, :3], v) + M[b][:, 1, 3]).min()) * 16
                s += -low - .15
        for x in ("sway", "sway1"):
            if any(len(q["pose"].get(x, [])) > 3 for q in ks):
                for q in ks:
                    q["pose"][x] = (list(q["pose"].get(x, [])) + [0] * 6)[:6]


@end_of("boss_blight_source")
def _it_lets_go(spec, clip, A):
    """He goes down on his face, and it lets him: it only slackens, and lies behind him as it lay. The staff goes down beside him."""
    import falls
    P = Poser.__new__(Poser)
    P.mo, P.names = A.mo, A.names
    level = _level(None, P)
    g = mk_ground_of(spec)
    hr, la = A.names.index("hand_r"), A.names.index("lower_arm_r")
    was = None

    def now(q):
        A.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
        return A.mo.pose("_", 0) / A.size
    for q in clip["keys"]:
        p = q["pose"]
        w = falls.at([(.15, 0), (.8, 1)], q["t"])
        p["hub"] = [0, 0, 0]
        for i in range(7):
            p["root%d" % i] = [0, r((1 - w) * (A.spec_stand.get("root%d" % i) or [0, 0, 0])[1] + w * (0, 4, -7, 9, 12, -16, -22)[i], 2), 0]
        level(p, now(q))
        w = falls.at([(.25, 0), (.62, 1)], q["t"])
        if w > 0:
            M = now(q)
            d = M[hr][:, 2]
            f = np.array([d[0], 0, d[2]]) if abs(d[1]) < .97 else np.array([-.8, 0, .6])
            f = f / np.linalg.norm(f)
            d2 = d * (1 - w) + f * w
            d2 /= np.linalg.norm(d2)
            e = M[hr][:, 1] - d2 * (M[hr][:, 1] @ d2)
            e /= np.linalg.norm(e)
            W = np.stack([np.cross(e, d2), e, d2], 1)
            was = falls.eul(M[la][:, :3].T @ W, was or p["hand_r"][:3])
            p["hand_r"] = [r(x, 1) for x in was]
        for bones in (("sway", "sway1"), ("sway_bag",)):              # coat and bag lie on the floor, not in it
            b = np.isin(g.b, [A.names.index(n) for n in bones])
            up = 0.0
            for _ in range(5):
                M = now(q) * A.size
                low = float((np.einsum("nj,nj->n", M[g.b[b]][:, 1, :3], g.v[b]) + M[g.b[b]][:, 1, 3]).min())
                if low > -.05:
                    break
                up += (-.03 - low) * 16 / A.size
                o = now(q)[A.names.index("body")][:, :3].T @ np.array([0, up, 0])
                p[bones[0]] = (list(p.get(bones[0]) or []) + [0, 0, 0])[:3] + [r(x, 2) for x in o]
    A.mo.spec["clips"]["_"] = clip
    A.last = clip["keys"][-1]
    A.M = A.mo.pose("_", 1.0)


# ------------------------------------------------------------------ what he sets on the floor

def blight_pod():
    """One may do two things with it: break it, or be away when it is ripe. So it says plainly how far it is."""
    k = Kit("blight_pod", "What the source of the blight sets on the floor: shut, a thing like a fist of leather leaves; then it swells, and the light goes up in its seams; then it is open and empty, and the air is bad. Knee-high.")
    k.u = .6
    k.unsettled = True
    k.colors.update(leaf="#4f5230", leaf_deep="#2c2f1b", leaf_lite="#7d7d49", root="#4b3a29", root_deep="#291e15", pus="#a9a25c", glow="#a9d65e", pit="#17150d")
    for m, kd, f in (("leaf", "skin", dict(grain=.14, streak=3, edge=.10)), ("leaf_lite", "skin", dict(grain=.14, streak=3, edge=.12)), ("root", "matte", dict(grain=.2, streak=3)), ("pus", "skin", dict(grain=.1)), ("glow", "ember", dict(grain=.1, top=0, under=0, edge=0)), ("pit", "matte", {})):
        k.mat(m, kd, **f)
    k.bone("body", [0, 0, 0])
    k.bone("bag", [0, 1.2, 0], "body")
    k.slices("core", "pus", "bag", [(3.9, 0, 0, .5, .5), (3.2, 0, 0, 1.25, 1.25), (1.6, 0, 0, 1.5, 1.5), (.4, 0, 0, 1.0, 1.0)], c=.7)
    k.slices("corelight", "glow", "bag", [(3.5, 0, 0, .95, .95), (2.9, 0, 0, 1.36, 1.36), (2.2, 0, 0, 1.47, 1.47)], c=.7)
    k.slices("stalk", "glow", "bag", [(1.0, 0, 0, 1.15, 1.15, {"bone": "bag"}), (.5, 0, 0, .8, .8, {"bone": "body"})], c=.5)          # seen only when it has come up
    k.bone("bead", [0, 2.6, 0], "bag")                                     # inside, until it is ripe: then it stands over the leaves, all light
    k.slices("bead", "glow", "bead", [(3.7, 0, 0, .25, .25), (3.1, 0, 0, 1.0, 1.0), (2.2, 0, 0, 1.2, 1.2), (1.3, 0, 0, .85, .85), (.9, 0, 0, .4, .4)], c=.5)
    k.slices("beadneck", "glow", "bead", [(1.3, 0, 0, .5, .5, {"bone": "bead"}), (1.0, 0, 0, .6, .6, {"bone": "bag"})], c=.25)
    n = 6
    for i in range(n):
        a = math.tau * i / n
        s, c = math.sin(a), math.cos(a)
        b = "leaf%d" % i
        k.bone(b, [s * 1.7, .9, c * 1.7], "body")
        k.bone(b + "b", [s * 3.0, 4.2, c * 3.0], b)
        pts = [[s * 1.5, .5, c * 1.5, 1.05, .40], [s * 2.85, 2.1, c * 2.85, 1.55, .34], [s * 3.0, 4.2, c * 3.0, 1.45, .28], [s * 2.1, 6.4, c * 2.1, .95, .22], [s * .75, 8.4 + .5 * (i % 2), c * .75, .18, .12]]
        k.tube("leaf%d" % i, "leaf" if i % 2 else "leaf_lite", None, pts, bones=[b, b, b + "b", b + "b", b + "b"], up=[s, 0, c], lopsided=True, smooth=2)
        q = [[s * 1.1, .9, c * 1.1, .7, .45], [s * 2.15, 2.2, c * 2.15, 1.15, .50], [s * 2.3, 4.2, c * 2.3, 1.05, .46], [s * 1.5, 6.0, c * 1.5, .55, .30], [s * .8, 7.0, c * .8, .12, .10]]
        k.tube("lining%d" % i, "glow" if i % 2 else "pus", None, q, bones=[b, b, b + "b", b + "b", b + "b"], up=[s, 0, c], lopsided=True, smooth=2)     # the bag tears along the leaves and goes with them
        k.tube("foot%d" % i, "root", "body", [[s * 1.2 + c * .3, .7, c * 1.2 - s * .3, .55, .5], [s * 3.0 + c * .8, .5, c * 3.0 - s * .8, .36, .34], [s * (4.6 + i % 2) + c * 1.6, .15, c * (4.6 + i % 2) - s * 1.6, .08, .1]], lopsided=True)
    k.tint("leaf_deep", .7, ["leaf*"], y=[0, 2.4])
    k.tint("leaf_deep", .6, ["leaf*"], spots={"scale": .8, "min": .58, "seed": 7, "stretch": [1, .3, 1]})
    k.tint("root_deep", .6, ["foot*"], spots={"scale": .8, "min": .5, "seed": 3})
    k.coats["plain"] = {}
    k.look = {"rim": .3, "glow_energy": 1.2, "hot_peak": .9}
    k.life = {"body": "body", "head": "bag", "look": [], "points": {"head": {"bone": "bag", "at": [0, 6.0, 0]}}}
    k.extra.update(impact="leather", hot=["ripe"])

    def leaves_at(o, tip, **more):
        p = {}
        for i in range(n):
            a = math.tau * i / n
            s, c = math.sin(a), math.cos(a)
            p["leaf%d" % i] = [r(c * o, 2), 0, r(-s * o, 2)]
            p["leaf%db" % i] = [r(c * tip, 2), 0, r(-s * tip, 2)]
        p.update(more)
        return p
    shut, full, gone = leaves_at(-4, -3, bag=[0, 0, 0, 0, 0, 0]), leaves_at(20, 10, bag=[0, 0, 0, 0, 2.4, 0]), leaves_at(74, 20, bag=[0, 0, 0, 0, 0, 0])
    ripe = leaves_at(46, -6, bag=[0, 0, 0, 0, 4.4, 0], bead=[0, 0, 0, 0, 3.6, 0])
    k.loop("stand", shut, [{"bone": "bag", "ch": "y", "amp": .10, "k": 1, "at": .25}, {"bone": "leaf0", "ch": "rx", "amp": 1.0}], 3.0)
    k.clips["rest"] = dict(k.clips["stand"])
    k.once("grow", [(0, leaves_at(-6, -10, body=[0, 0, 0, 0, -8.5, 0], bag=[0, 0, 0, 0, 0, 0])), (.7, leaves_at(4, 2, bag=[0, 0, 0, 0, .2, 0])), (1, shut)], .6)
    k.once("swell", [(0, shut), (.25, leaves_at(7, 3, bag=[0, 0, 0, 0, .9, 0])), (.32, leaves_at(5, 2, bag=[0, 0, 0, 0, .6, 0])), (.6, leaves_at(14, 6, bag=[0, 0, 0, 0, 1.8, 0])), (.67, leaves_at(11, 5, bag=[0, 0, 0, 0, 1.5, 0])), (1, full)], 2.0)
    # the last moment: it stands up out of its leaves, all light, and shakes: another outline than while it swells
    k.loop("ripe", ripe, [{"bone": "bag", "ch": "y", "amp": .55, "k": 6}, {"bone": "body", "ch": "rz", "amp": 3.5, "k": 7}, {"bone": "bead", "ch": "rz", "amp": 9.0, "k": 9, "at": .5}, {"bone": "body", "ch": "rx", "amp": 2.5, "k": 5, "at": .2}] + [{"bone": "leaf%d" % i, "ch": "rx" if i in (0, 3) else "rz", "amp": 5.0, "k": 8, "at": r(i / 6, 2)} for i in range(n)], 1.0)
    k.once("burst", [(0, ripe), (.10, leaves_at(8, 2, bag=[0, 0, 0, 0, .6, 0], bead=[0] * 6)), (.28, leaves_at(84, 26, bag=[0, 0, 0, 0, 0, 0], bead=[0] * 6)), (1, gone)], .6)
    k.once("hurt", [(0, shut), (.4, leaves_at(-4, -8, bag=[0, 0, 0, 0, 0, 0])), (1, shut)], .3)
    k.once("dead", [(0, shut), (.5, leaves_at(40, 30, bag=[0, 0, 0, 0, 0, 0])), (1, gone)], .6)
    return k


SPECIES["blight_pod"] = blight_pod
