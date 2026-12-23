"""The lord of the warded shrine: the hierophant of the cult, and the mask of three faces that he turns by hand."""
import copy

from lord_kit import *                                              # noqa: F401,F403
from monster_kit import staff
from monsters_lords import end_of, leaves, lord_clips, own_shape, ring_of
from monsters_lords2 import hung
from odd_kit import fairface

SPECIES = {}
H = 38.0
FIRST, SECOND, THIRD = 120, 240, 0                                   # how far the mask is turned when that face looks ahead
MASK_JOINTS = ("mask", "lids", "wick_mask")
HOME = (FIRST, SECOND, 360)                                          # the face each of the three masks wears, and how far its lids stand open there
LIDS = (0, 0, .38)
STAFF, BACK = 41.5, .395                                              # how long, and how much of it stands under the fist


def _mask(k, my, mz):
    """Three faces of beaten gilt round one drum. The third is made looking ahead; the first is at its left hand behind,
    the second at its right: so a turn to his left, by a third of the round, brings the next."""
    k.bone("mask", [0, my, mz], "head")
    k.bone("lids", [0, my + 2.2, mz + 3.0], "mask")
    k.bone("wick_mask", [0, my, mz], "mask")

    def put(kind, name, mat, rows, a, bone="mask", **kw):
        if kind == "tube":                                            # `up` is turned with the face
            u = kw.pop("up", [0, 0, 1])
        else:
            u = None
        d = getattr(k, kind)("mask" + name, mat, bone, rows, at=[0, r(my), r(mz)], rot=[0, a, 0], mirror=False, lopsided=True, **kw)
        q = k.parts[-1]
        if u:
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            q["up"] = [r(u[0] * c + u[2] * s), u[1], r(-u[0] * s + u[2] * c)]
        return d

    def pair(kind, name, mat, rows, a, bone="mask", **kw):
        """The two sides of one face."""
        for sg, sd in ((1, "a"), (-1, "b")):
            put(kind, name + sd, mat, [([sg * q[0]] + list(q[1:])) if kind == "tube" else (q[0], sg * q[1]) + tuple(q[2:]) for q in rows], a, bone, **kw)
    plate = [(4.1, 0, 2.05, 1.5, .35), (3.1, 0, 2.55, 2.45, .42), (1.3, 0, 2.72, 2.75, .45), (-.8, 0, 2.70, 2.6, .45), (-2.5, 0, 2.62, 1.95, .45), (-4.0, 0, 2.6, .95, .42)]
    # the first: mercy. Lids shut in two bows, a long smooth nose, a mouth that smiles at nothing
    a = -FIRST
    put("slices", "1", "gilt", plate, a, c=.28, two_sided=True)
    pair("along", "1lid", "gilt", [(2.9, 1.2, .55, .92, .62), (3.35, 1.2, .52, .80, .50), (3.62, 1.2, .45, .42, .22)], a, c=.2)
    pair("tube", "1slit", "pit", [[.32, .30, 3.24, .10, .13], [.85, -.12, 3.42, .13, .15], [1.55, -.12, 3.40, .13, .15], [2.10, .30, 3.20, .10, .13]], a)
    pair("tube", "1brow", "gilt", [[.30, 1.15, 3.15, .16, .20], [.75, 1.95, 3.25, .20, .26], [1.55, 2.10, 3.15, .20, .24], [2.35, 1.45, 3.0, .10, .12]], a)
    put("tube", "1nose", "gilt", [[0, 1.55, 3.05, .24, .22], [0, .2, 3.45, .28, .36], [0, -.95, 3.80, .42, .40], [0, -1.25, 3.45, .34, .20]], a)
    put("tube", "1smile", "pit", [[-1.15, -1.72, 3.14, .10, .12], [-.55, -2.18, 3.22, .15, .14], [.55, -2.18, 3.22, .15, .14], [1.15, -1.72, 3.14, .10, .12]], a)
    put("tube", "1lip", "gilt", [[-.62, -2.52, 3.12, .12, .16], [0, -2.62, 3.25, .22, .24], [.62, -2.52, 3.12, .12, .16]], a)
    pair("along", "1cheek", "gilt", [(2.9, 1.65, -.85, .70, .55), (3.38, 1.55, -.85, .36, .28)], a, c=.2)
    # the second: judgement. The brows meet like a blade, pits under them, a broken nose, the teeth
    a = -SECOND
    put("slices", "2", "gilt", plate[:-1] + [(-3.7, 0, 2.75, 1.45, .55)], a, c=.28, two_sided=True)
    pair("tube", "2brow", "gilt", [[.22, .62, 3.72, .32, .34], [1.1, 1.35, 3.72, .40, .42], [2.1, 2.35, 3.25, .34, .36], [2.75, 3.35, 2.75, .10, .12]], a)
    pair("tube", "2pit", "pit", [[.50, .10, 3.15, .30, .22], [1.25, .52, 3.17, .46, .22], [2.05, 1.10, 3.05, .24, .18]], a)
    put("tube", "2nose", "gilt", [[0, .7, 3.45, .34, .30], [.14, -.05, 4.05, .42, .34], [-.10, -.95, 3.95, .62, .36], [0, -1.25, 3.45, .5, .2]], a)
    put("along", "2maw", "pit", [(2.7, 0, -2.35, 1.35, .82), (3.18, 0, -2.35, 1.30, .78)], a)
    for i in range(5):
        x = -1.0 + .5 * i
        put("tube", "2up%d" % i, "tusk", [[x, -1.62, 3.18, .19, .13], [x * .97, -2.22 - .12 * (i % 2), 3.27, .13, .08]], a)
        if i != 3:
            put("tube", "2low%d" % i, "tusk", [[x * .96, -3.08, 3.18, .19, .13], [x * .95, -2.55 + .10 * (i % 2), 3.27, .13, .08]], a)
    pair("tube", "2fold", "gilt", [[.70, -.95, 3.25, .20, .22], [1.62, -1.75, 3.15, .24, .24], [1.68, -3.0, 2.95, .16, .16]], a)
    put("along", "2jut", "gilt", [(2.9, 0, -3.42, 1.35, .40), (3.62, 0, -3.35, .85, .32)], a, c=.15)
    # the third: it only looks. While its lids are down there is nothing to it but two bosses and a line
    a = 0
    k.slices("mask3", "gilt", "mask", [(my + y, x, mz + z, w, d) for y, x, z, w, d in plate[:4]] + [(my - 1.5, 0, mz + 2.66, 2.3, .45)], c=.28, two_sided=True)
    k.slices("mask3chin", "gilt", "mask", [(my - 1.45, 0, mz + 2.70, 2.28, .44), (my - 2.9, 0, mz + 2.72, 1.55, .45), (my - 4.5, 0, mz + 2.66, .75, .40)], c=.25, two_sided=True)
    # it has no mouth: there is a strap over the place, and it is nailed
    k.tube("mask3strap", "bronze", "mask", [[-2.35, my - 1.75, mz + 2.72, .42, .22], [-1.1, my - 2.02, mz + 3.18, .52, .20], [1.1, my - 2.02, mz + 3.18, .52, .20], [2.35, my - 1.75, mz + 2.72, .42, .22]], up=[0, 0, 1], lopsided=True)
    for i, x in enumerate((.42, 1.42)):
        k.block("mask3nail%d_l" % i, "pit", "mask", [x, my - 2.0 + .06 * i, mz + 3.42 - .16 * i], (.17, .17, .12))
    k.tube("mask3gaunt_l", "gilt", "mask", [[2.05, my - .15, mz + 3.0, .22, .26], [1.72, my - .95, mz + 3.10, .24, .26], [1.75, my - 1.7, mz + 2.98, .14, .18]], up=[0, 0, 1])
    k.tube("mask3nose", "gilt", "mask", [[0, my + 2.3, mz + 2.95, .16, .16], [0, my + .9, mz + 3.18, .17, .24], [0, my - .75, mz + 3.50, .26, .28], [0, my - 1.0, mz + 3.15, .22, .14]], up=[0, 0, 1])
    # two wells, taller than eyes are, leaning in at the top; and far down in each a light
    k.tube("mask3well_l", "pit", "mask", [[1.42, my + 2.25, mz + 2.98, .34, .24], [1.34, my + 1.45, mz + 3.08, .74, .22], [1.24, my + .45, mz + 3.10, .78, .22], [1.12, my - .30, mz + 3.04, .40, .22]], up=[0, 0, 1])
    k.tube("mask3light_l", "look", "mask", [[1.24, my + .98, mz + 3.18, .11, .14], [1.21, my + .75, mz + 3.20, .20, .16], [1.18, my + .50, mz + 3.18, .11, .14]], up=[0, 0, 1])
    k.tube("mask3lid_l", "gilt", "lids", [[1.42, my + 2.45, mz + 3.1, .46, .34], [1.34, my + 1.50, mz + 3.35, .98, .42], [1.24, my + .45, mz + 3.42, 1.0, .42], [1.12, my - .55, mz + 3.1, .52, .30]], up=[0, 0, 1])
    k.tube("mask3seam_l", "bronze", "lids", [[.42, my - .05, mz + 3.68, .12, .16], [1.2, my - .28, mz + 3.70, .12, .16], [2.0, my + .12, mz + 3.62, .12, .14]])
    # what holds the three together: ribs of darker metal, a circlet, and a stump of candle over every rib
    for i, a in enumerate((60, 180, -60)):
        put("slices", "rib%d" % i, "bronze", [(4.0, 0, 2.55, .95, .35), (2.6, 0, 3.35, 1.2, .42), (.4, 0, 3.62, 1.32, .42), (-2.3, 0, 3.05, 1.1, .40)], a, c=.2, two_sided=True)
        put("tube", "seam%d" % i, "gilt", [[0, 3.6, 3.25, .22, .22], [0, .4, 4.12, .24, .24], [0, -2.5, 3.5, .20, .20]], a)
        n = (1.9, .9, 1.4)[i]
        put("slices", "stub%d" % i, "wax", [(4.6 + n, 0, 2.5, .46, .46), (4.5, 0, 2.5, .52, .52), (4.0, 0, 2.7, .95, .80)], a, c=.18)
        for j, (x, l) in enumerate(((-.5, 2.6 + i * .5), (.45, 1.5 + (i % 2) * 1.3))):
            put("tube", "drip%d%d" % (i, j), "wax", [[x, 4.2, 3.05, .34, .28], [x * 1.1, 4.0 - l * .55, 3.95, .27, .24], [x * 1.15, 3.7 - l, 4.10, .15, .15]], a)
        if i != 1:
            put("tube", "flame%d" % i, "flame", [[0, 4.5 + n, 2.5, .10, .10], [0, 4.95 + n, 2.5, .27, .27], [0, 5.8 + n, 2.5, .03, .03]], a, "wick_mask")
    k.slices("maskcap", "bronze", "mask", [(my + 4.75, 0, mz, 1.5, 1.5), (my + 4.15, 0, mz, 2.6, 2.6)], c=1.0, lopsided=True)
    k.slices("maskband", "gilt", "mask", [(my + 4.35, 0, mz, 2.85, 2.85), (my + 3.65, 0, mz, 3.0, 3.0)], c=1.1, two_sided=True, caps=[False, False], lopsided=True)


def _three_masks(k):
    """One mask for each part of the fight, all alike and all in the one place: which of them is worn is the coat's to say, and
    each has joints of its own, so that in every clip it can look with its own face. What was called mask* is now
    mask_a*, mask_b* and mask_c* (mercy, judgement, the third), and so are its joints."""
    at_ = {b["name"]: b for b in k.bones}
    for n in MASK_JOINTS:
        b = at_[n]
        i = k.bones.index(b)
        k.bones[i:i + 1] = [dict(b, name=n + "_" + x, parent=(b["parent"] + "_" + x if b["parent"] in MASK_JOINTS else b["parent"])) for x in "abc"]
        for x in "abc":
            k.at[n + "_" + x] = k.at[n]
        del k.at[n]
    out = []
    for q in k.parts:
        if not q["name"].startswith("mask"):
            out.append(q)
            continue
        for x in "abc":
            c = copy.deepcopy(q)
            c["name"] = "mask_" + x + q["name"][4:]
            c["bone"] = q["bone"] + "_" + x
            out.append(c)
    k.parts = out
    for o in k.paint:
        if o.get("parts"):
            o["parts"] = [n for q in o["parts"] for n in ([q] if not q.startswith("mask") or q == "mask*" else ["mask_" + x + q[4:] for x in "abc"])]


def _halo(k, cy, cz):
    """A sun of beaten metal carried on two rods behind the head, like the saints' in the old church he took it from."""
    k.bone("sway_halo", [0, cy - 6.5, cz + .8], "chest")
    R = 7.4
    pts = []
    for i in range(15):
        a = math.radians(-148 + 296 * i / 14)
        pts.append([math.sin(a) * R, cy + math.cos(a) * R, cz, .26, .62])
    for i in range(14):                                               # in lengths, so that it can be worn in one place and whole in the next
        if i == 9:
            continue
        k.tube("halo%d" % i, "gilt", "sway_halo", [pts[i], pts[i + 1]], up=[0, 0, 1], lopsided=True)
    rays = ((-122, 2.0), (-96, 3.0), (-72, 2.2), (-48, 3.2), (-24, 2.3), (0, 3.6), (24, 2.3), (48, 1.1), (72, 2.2), (96, 3.0), (122, 2.0))
    for i, (a, n) in enumerate(rays):
        t = math.radians(a)
        bent = .5 if i == 8 else 0
        k.tube("ray%d" % i, "gilt", "sway_halo", [[math.sin(t) * (R + .3), cy + math.cos(t) * (R + .3), cz, .20, .55], [math.sin(t) * (R + n * .6), cy + math.cos(t) * (R + n * .6), cz + bent, .16, .36], [math.sin(t + bent * .15) * (R + n), cy + math.cos(t + bent * .15) * (R + n), cz + bent * 2.4, .05, .05 if i != 7 else .3]], up=[0, 0, 1], lopsided=True)
    for sg, sd in ((1, "a"), (-1, "b")):
        k.tube("rod_" + sd, "bronze", "sway_halo", [[sg * 1.7, cy - 8.8, cz + 1.7, .28, .28], [sg * 2.4, cy - 5.6, cz + .2, .26, .26], [sg * R * .72, cy + R * .70, cz - .1, .20, .20]], lopsided=True)
    k.tube("rodbar", "bronze", "sway_halo", [[-R * .97, cy + .2, cz - .15, .2, .2], [0, cy - .3, cz - .5, .26, .26], [R * .97, cy + .2, cz - .15, .2, .2]], lopsided=True)


def _relic(k, i, kind, at, bone, l, cord="cord"):
    """Something holy on a cord, on a joint of its own."""
    x, y, z = at
    b = "sway_r%d" % i
    k.bone(b, at, bone)
    o = dict(lopsided=True)
    k.tube("relic%dcord" % i, cord, b, [[x, y + .2, z, .12, .12], [x, y - l, z, .10, .10]], **o)
    q = y - l
    if kind == "box":                                                 # a little house for a tooth
        k.slices("relic%dbox" % i, "bronze", b, [(q + .1, x, z, .18, .18), (q - .7, x, z, .85, .60), (q - .75, x, z, .72, .5), (q - 2.2, x, z, .78, .55)], **o)
        k.block("relic%dpane" % i, "pit", b, [x, q - 1.45, z], (.42, .48, .62), **o)
    elif kind == "bones":
        for j, (dx, n) in enumerate(((-.3, 2.3), (.05, 2.9), (.36, 1.9))):
            k.tube("relic%dbone%d" % (i, j), "bone", b, [[x + dx * .5, q + .25, z + .1 * j, .22, .22], [x + dx, q - n * .5, z, .13, .13], [x + dx * 1.3, q - n, z, .21, .21]], **o)
        k.block("relic%dtie" % i, "cord", b, [x, q - .2, z], (.42, .22, .32), **o)
    elif kind == "hand":                                              # a hand of wax, for a hand that was to heal
        k.slices("relic%dpalm" % i, "wax", b, [(q + .1, x, z, .32, .28), (q - .6, x, z, .42, .28), (q - 1.5, x, z, .60, .26)], c=.1, **o)
        for j in range(4):
            u = x - .45 + .3 * j
            k.tube("relic%dfin%d" % (i, j), "wax", b, [[u, q - 1.4, z, .13, .16], [u * 1.0 + (j - 1.5) * .05, q - 2.4 - (.25 if j in (1, 2) else 0), z, .09, .11]], **o)
    elif kind == "key":
        k.tube("relic%dring" % i, "gilt", b, ring_of(x, q - .5, z, .55, .13, "xy", 6), **o)
        k.tube("relic%dstem" % i, "gilt", b, [[x, q - 1.0, z, .15, .15], [x, q - 3.0, z, .15, .15]], **o)
        k.block("relic%dbit" % i, "gilt", b, [x + .4, q - 2.6, z], (.42, .34, .12), **o)
    elif kind == "disc":
        k.along("relic%ddisc" % i, "gilt", b, [(z - .12, x, q - .8, .85, .85), (z + .12, x, q - .8, .85, .85)], c=.4, **o)
        k.block("relic%deye" % i, "pit", b, [x, q - .8, z], (.45, .16, .17), **o)


def boss_cult_hierophant():
    k = Kit("boss_cult_hierophant", "The hierophant: an old man, very tall and very thin, under four coats of other people's holiness. His mask has three faces and he turns it with his hand: the first forgives, the second judges, and the third only looks. While the hand is on the mask it is not on the staff.", .22, 1.0)
    biped(k, H=H, hip=.475, sh=3.75, shy=.775, fore=(.9, 1.5), chest=(3.1, 1.9), waist=(2.2, 1.5), hips=(2.4, 1.6), hipx=1.6, arm=.365, thick=.82, splay=.6, hand=1.22, claw=0, fingers=4, foot=(1.0, 2.5, .6), toes=4, round=.45,
          head=(1.72, 2.25, 1.85), neck_y=30.6, head_y=34.0, arm_r=(.98, .70, .78, .50))
    std_mats(k, skin="#98866e", deep="#665543", light="#b5a58b", hair="#b3ab9b", hair_deep="#7c7568", linen="#877a5e", linen_deep="#524833", linen_pale="#aa9d7b", madder="#552a24", madder_deep="#2e1817", madder_pale="#735045", wine="#33262a", wine_deep="#1b1416", wine_pale="#4d3c3b",
             gilt="#806537", gilt_deep="#45331d", gilt_pale="#a89058", bronze="#54411f", verdigris="#5d7463", pit="#120d0a", tusk="#b9a272", wax="#c4b38b", wax_deep="#94805a", cord="#75654a", bone="#a3967a", wood="#43301f", wood_deep="#271b12", leather="#3a2a1d", flame="#ffd48a", look="#ffe9b8", lash="#5a4436", lips="#86604f")
    for m, kd, f in (("linen", "cloth", dict(grain=.12, streak=4)), ("madder", "cloth", dict(grain=.13, streak=4)), ("wine", "cloth", dict(grain=.12, streak=4)), ("gilt", "metal", dict(grain=.10)), ("bronze", "metal", dict(grain=.14)), ("tusk", "matte", {}), ("wax", "matte", dict(grain=.05)), ("cord", "matte", {}),
                     ("bone", "matte", {}), ("wood", "matte", dict(grain=.16)), ("leather", "leather", {}), ("hair", "hair", {})):
        k.mat(m, kd, **f)
    for m, kd in (("pit", "matte"), ("flame", "ember"), ("look", "ember")):
        k.mat(m, kd, grain=0, top=0, under=0, edge=0)
    g = k.geo
    hip, wy, cy, sy, fs, hy, hz, hw, hh, hd, sh = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "hw", "hh", "hd", "sh")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    one_hand(k, ["finger*", "palm_l", "thumb_l"])
    fingers_that_open(k, "l")
    # beneath it all: an old man with his eyes shut
    _old_face(k)
    k.bone("sway", [0, hip, 0], "body")
    k.bone("sway1", [0, hip - 7.5, -.4], "sway")
    k.bone("sway2", [0, 5.0, -.7], "sway1")                          # the hem of the alb; see _pooled
    # the alb: linen that was white, down to the floor
    k.slices("alb", "linen", "body", [(wy + 1, 0, 0, 2.7, 2.2, {"bone": "spine"}), (hip, 0, -.1, 3.0, 2.5, {"bone": "body"}), (hip - 7.5, 0, -.3, 3.7, 3.2, {"bone": "sway"}), (5.0, 0, -.7, 4.2, 3.8, {"bone": "sway1"}), (.5, 0, -1.1, 4.6, 4.2, {"bone": "sway1"})], c=1.3, two_sided=True, caps=[False, False])
    for i, (x0, z0, x1, z1) in enumerate(((-3.2, -4.0, -3.6, -4.7), (-1.5, -4.45, -1.9, -5.3), (.35, -4.5, .2, -5.35), (2.0, -4.45, 2.2, -5.3), (3.4, -3.9, 3.8, -4.6), (-4.2, -1.7, -4.7, -2.2), (4.2, -1.4, 4.65, -1.9))):      # folds
        k.tube("pleat%d" % i, "linen", None, [[x0 * .86, 8.4, z0 * .74, .30, .30], [x0, 5.0, z0, .46, .44], [x1, .75, z1, .62, .50]], bones=["sway", "sway1", "sway1"], up=[0, 0, 1], lopsided=True)
    k.fringe(["alb"], 2.4, .45)
    k.slices("legcloth_l", "madder", "leg_l0", [(hip - 1, 1.5, 0, 1.6, 1.8, {"bone": "leg_l0"}), (g["knee"] + .4, 1.75, .2, 1.7, 1.9, {"bone": "leg_l0"}), (g["knee"] - .6, 1.75, .2, 1.7, 1.9, {"bone": "leg_l1"}), (3.2, 1.8, -.2, 1.9, 2.2, {"bone": "leg_l1"})], c=.6, two_sided=True, caps=[False, False])
    # the dalmatic over it: madder gone brown, to the shin, slit at the sides
    k.slices("dalmatic", "madder", "chest", [(sy + .9, 0, fs * .9, 2.5, 1.8, {"bone": "chest"}), (sy - .5, 0, fs * .8, sh * 1.0, 2.5, {"bone": "chest"}), (cy, 0, fs * .5, 3.5, 2.5, {"bone": "chest"}), (wy, 0, .05, 2.95, 2.4, {"bone": "spine"}), (hip, 0, 0, 3.3, 2.75, {"bone": "body"}), (hip - 7.5, 0, -.25, 4.05, 3.5, {"bone": "sway"}), (6.4, 0, -.45, 4.3, 3.85, {"bone": "sway1"})], c=1.2, two_sided=True, caps=[False, False])
    k.fringe(["dalmatic"], 7.6, 6.3)
    k.cut(["dalmatic"], y=[0, hip - 5.5], z=[-1.0, .5])
    # wide sleeves, and tight ones of linen in them
    k.slices("sleeve_l", "madder", "upper_arm_l", [(ay + .95, ax - .2, az, 1.0, 1.2, {"bone": "upper_arm_l"}), (ay - 1.2, ax + .05, az, 1.35, 1.5, {"bone": "upper_arm_l"}), (ey, ex, ez, 1.35, 1.6, {"bone": "upper_arm_l"}), (lerp(ey, wyy, .55), lerp(ex, wx, .5), ez - .7, 1.45, 2.6, {"bone": "lower_arm_l"}), (wyy + .9, wx, wz - 2.2, 1.35, 3.9, {"bone": "lower_arm_l"})], c=.55, two_sided=True, caps=[True, False])
    k.fringe(["sleeve_*"], wyy + 1.9, wyy + .8)
    k.slices("cuff_l", "linen", "lower_arm_l", [(ey - .6, ex, lerp(ez, wz, .1), .95, 1.05), (wyy + .3, wx, wz, .72, .85)], c=.25, two_sided=True)
    # the mantle: short, stiff, black once; the wax of forty years on it
    k.slices("mantle", "wine", "chest", [(sy + 2.3, 0, fs + .1, 1.75, 1.7), (sy + 1.0, 0, fs * .95, 3.3, 2.5), (sy - .6, 0, fs * .85, 4.85, 3.0), (sy - 4.6, 0, fs * .6, 5.25, 3.4)], c=1.35, two_sided=True, caps=[False, False])
    k.fringe(["mantle"], sy - 4.0, sy - 4.7)
    k.cut(["mantle"], z=[1.0, 99], ax=[0, .55])
    k.slices("collar", "gilt", "neck", [(sy + 3.1, 0, fs + .3, 2.0, 1.95), (sy + 1.7, 0, fs + .2, 2.3, 2.15)], c=.8, two_sided=True, caps=[False, False])
    for i, (x, z, l) in enumerate(((3.1, 2.0, 2.6), (4.2, 1.2, 3.6), (-3.7, 1.7, 3.2), (-2.6, 2.3, 1.7), (4.5, -.6, 2.4), (-4.6, -.2, 3.4))):
        y = sy + .95 - .42 * max(0, abs(x) - 2.6)
        k.tube("waxrun%d" % i, "wax", "chest", [[x * .92, y + .35, fs + z * .85, .55, .40], [x * 1.08, y - l * .45, fs + z * 1.24, .38, .28], [x * 1.13, y - l, fs + z * 1.32, .16, .14]], lopsided=True)
    # the stole: two long bands of dead gold, down over everything
    zf = [(sy + 1.2, 2.3, fs + 1.9, "chest"), (sy - .8, 2.0, fs + 3.0, "chest"), (sy - 4.8, 1.65, fs + 3.0, "chest"), (wy, 1.45, 2.75, "spine"), (hip, 1.45, 3.05, "body"), (hip - 7.5, 1.55, 3.55, "sway"), (5.6, 1.6, 3.75, "sway1")]
    k.tube("stole_l", "stole", None, [[x, y, z, .78 if i < 5 else (.92 if i == 5 else 1.1), .14] for i, (y, x, z, b) in enumerate(zf)], bones=[b for *_, b in zf], up=[0, 0, 1])
    k.mat("stole", "cloth", grain=.14, streak=2)
    k.colors["stole"] = "#6a5733"
    zb = [(sy - 4.0, fs * .6 - 3.45, "chest"), (wy + 1.4, -2.55, "spine"), (wy - 2.4, -3.05, "body"), (hip, -3.0, "body"), (hip - 7.5, -4.0, "sway"), (7.0, -4.55, "sway1")]
    k.tube("pall", "stole", None, [[0, y, z, 1.15 if i < 4 else 1.5, .14] for i, (y, z, b) in enumerate(zb)], bones=[b for *_, b in zb], up=[0, 0, 1])
    for i, (y, z, b) in enumerate(((sy - 6.3, -2.95, "chest"), (hip + .1, -3.20, "body"), (hip - 2.3, -3.50, "body"))):      # the three faces, sewn on; the lowest has lost its thread
        k.block("pallface%d" % i, "gilt", b, [0, y, z], (.80, 1.0, .10), c=.3)
        k.block("palleyes%d_l" % i, "pit", b, [.36, y + .18, z - .08], (.17, (.05, .11, .24)[i], .07))
        if i < 2:
            k.block("pallmouth%d" % i, "pit", b, [0, y - .5, z - .08], (.34, (.05, .14)[i], .07))
    for i, y in enumerate((sy - 3.0, hip + 1.2, hip - 6.8, 6.6)):
        b = ("chest", "body", "sway", "sway1")[i]
        z = (fs + 3.22, 3.18, 3.70, 3.92)[i]
        k.block("sigil%d_l" % i, "gilt", b, [(1.8, 1.45, 1.55, 1.6)[i], y, z], (.62, .62, .10), rot=[0, 0, 45])
        k.block("sigileye%d_l" % i, "pit", b, [(1.8, 1.45, 1.55, 1.6)[i], y, z + .1], (.34, .12, .06))
    # cords about the waist, knotted, and what hangs on them
    k.slices("girdle", "cord", "spine", [(wy - .2, 0, .05, 3.15, 2.95), (wy - 1.0, 0, .05, 3.2, 3.0)], c=1.2, two_sided=True, caps=[False, False])
    k.slices("girdle2", "cord", "body", [(wy - 1.35, 0, .05, 3.25, 3.0), (wy - 1.9, 0, .05, 3.3, 3.05)], c=1.2, two_sided=True, caps=[False, False])
    k.bone("sway_cord", [.4, wy - 1.2, 3.2], "body")
    for i, (x, l) in enumerate(((.05, 10.5), (.55, 8.4))):
        k.tube("cordend%d" % i, "cord", "sway_cord", [[.35, wy - 1.0, 3.3, .24, .22], [x, wy - 1.4 - l * .5, 3.75, .20, .20], [x, wy - 1.4 - l, 4.05, .22, .22]], lopsided=True)
        for j in range(3):
            q = .45 + .24 * j
            k.block("knot%d%d" % (i, j), "cord", "sway_cord", [x, wy - 1.4 - l * q, lerp(3.6, 4.05, q)], (.36, .34, .34), c=.1, lopsided=True)
    _halo(k, hy + 1.3, fs - 4.4)
    _mask(k, hy + .25, hz + .15)
    _relic(k, 0, "box", (3.1, wy - 1.4, 1.9), "body", 2.6)
    _relic(k, 1, "bones", (-3.2, wy - 1.4, 1.5), "body", 1.9)
    _relic(k, 2, "hand", (-2.5, wy - 1.6, 2.7), "body", 4.4)
    R = 7.4
    for i, (kind, a, l) in enumerate((("box", 124, 1.6), ("key", 84, 3.2), ("hand", -120, 1.7), ("bones", -98, 3.6))):
        t = math.radians(a)
        _relic(k, 3 + i, kind, (r(math.sin(t) * R), r(hy + 1.3 + math.cos(t) * R), r(fs - 4.3)), "sway_halo", l)
    _staff(k)
    k.armed = False                                                  # settle() would lay it flat when he kneels
    # sandals
    k.block("sole_l", "leather", k.foot_bone, [g["foot"][0], .18, 1.0], (1.12, .18, 2.7), c=.1)
    k.along("strap_l", "leather", k.foot_bone, [(.9, g["foot"][0], .75, 1.08, .72), (1.7, g["foot"][0], .70, 1.10, .62)], c=.3)
    # what years, smoke and hands did to it
    k.tint("linen", 1, ["legcloth_*"], y=[-9, 6.4])
    k.tint("linen_deep", .65, ["alb", "cuff_*", "pleat*"], spots={"scale": 1.6, "min": .5, "seed": 11, "stretch": [1, .25, 1]})
    k.tint("linen_pale", .5, ["alb", "cuff_*"], spots={"scale": 1.0, "min": .66, "seed": 5, "stretch": [1, .35, 1]})
    k.tint("linen_deep", .85, ["alb", "legcloth_*", "pleat*"], y=[-9, 3.6], soft=3.5)
    k.tint("madder_deep", .75, ["dalmatic", "sleeve_*", "legcloth_*"], spots={"scale": 1.7, "min": .48, "seed": 3, "stretch": [1, .24, 1]})
    k.tint("madder_pale", .55, ["dalmatic", "sleeve_*", "legcloth_*"], spots={"scale": 1.0, "min": .68, "seed": 8, "stretch": [1, .3, 1]})
    k.tint("stole", .9, ["dalmatic", "legcloth_*"], y=[8.1, 9.2])
    k.tint("stole", .75, ["dalmatic"], y=[9.7, 10.0])
    k.tint("stole", .85, ["sleeve_*"], y=[wyy + 1.7, wyy + 2.6])
    k.tint("wine_deep", .8, ["mantle"], spots={"scale": 1.4, "min": .5, "seed": 6, "stretch": [1, .3, 1]})
    k.tint("wine_pale", .5, ["mantle"], spots={"scale": .9, "min": .68, "seed": 16, "stretch": [1, .35, 1]})
    k.tint("stole", .9, ["mantle"], y=[sy - 3.9, sy - 3.1])
    k.tint("gilt_deep", .6, ["mantle"], y=[0, sy - 3.0], spots={"scale": .7, "min": .60, "seed": 4})
    k.tint("gilt_deep", .5, ["stole_*", "pall"], spots={"scale": 1.4, "min": .52, "seed": 24, "stretch": [1, .22, 1]})
    metal = ["halo*", "ray*", "collar", "sigil*", "relic*", "staffring", "staffspike*"]
    k.paint.append({"color": "gilt_deep", "a": .65, "mats": ["gilt"], "parts": metal, "spots": {"scale": 1.3, "min": .54, "seed": 21, "stretch": [1, .55, 1]}})
    k.paint.append({"color": "gilt_pale", "a": .5, "mats": ["gilt"], "parts": metal, "spots": {"scale": .8, "min": .66, "seed": 13}})
    # the faces are worn by hands and smoke, not spotted: dark from below and in streaks, rubbed bright where they stand out
    k.paint.append({"color": "gilt_deep", "a": .42, "mats": ["gilt"], "parts": ["mask*"], "spots": {"scale": 1.5, "min": .56, "seed": 21, "stretch": [1.6, .3, 1.6]}})
    k.paint.append({"color": "gilt_deep", "a": .55, "mats": ["gilt"], "parts": ["mask*"], "y": [0, g["hy"] - 2.2], "soft": 3.0})
    k.paint.append({"color": "gilt_pale", "a": .5, "mats": ["gilt"], "parts": ["mask*nose", "mask*browa", "mask*browb", "mask*lida", "mask*lidb", "mask1nose", "mask2nose", "mask3nose", "mask1brow*", "mask2brow*", "mask3lid*", "mask1lid*", "mask1cheek*", "mask2jut"], "spots": {"scale": .9, "min": .45, "seed": 13}})
    k.paint.append({"color": "pit", "a": .55, "mats": ["gilt"], "parts": ["mask1", "mask2", "mask3", "mask3chin"], "spots": {"scale": .9, "min": .75, "seed": 41, "stretch": [2.4, .28, 2.4]}})
    k.tint("linen_deep", .7, ["dalmatic", "sleeve_*"], spots={"scale": 3.4, "min": .86, "seed": 77, "kind": "cells"})      # patched with what there was
    k.tint("wax_deep", .5, ["dalmatic", "mantle", "stole_*"], spots={"scale": .55, "min": .80, "seed": 19, "stretch": [1, .4, 1]})
    k.paint.append({"color": "verdigris", "a": .55, "mats": ["gilt", "bronze"], "parts": ["halo*", "ray*", "rod*", "maskrib*", "maskcap", "maskband", "collar", "relic*"], "spots": {"scale": .9, "min": .68, "seed": 31}})
    k.paint.append({"color": "wax_deep", "a": .55, "mats": ["wax"], "spots": {"scale": .8, "min": .56, "seed": 9, "stretch": [1, .5, 1]}})
    k.tint("wood_deep", .7, ["staff_haft"], spots={"scale": .8, "min": .5, "seed": 2})
    k.tint("deep", .5, ["skull", "neck", "jowl_*", "palm_*", "rgt_palm", "finger*", "rgt_*", "open*", "tip*", "foot_*", "toe*"], spots={"scale": .7, "min": .56, "seed": 5})
    k.tint("linen_deep", .6, ["foot_*", "toe*"], y=[0, 1.6], soft=1.6)
    _three_masks(k)
    k.coats = {n: {"paint": [{"mode": "cut", "parts": ["mask_%s*" % y for y in "abc" if y != x]}]} for n, x in (("vested", "a"), ("second", "b"), ("third", "c"))}
    k.look = {"rim": .36, "glow_energy": 2.2, "hot_peak": .9}
    k.extra.update(grand=True, hot=["gaze", "signature"])
    leaves(k, ["mask_a*"], "mask_a", [0, g["hy"] + .25, g["hz"] + .15])      # whichever he wore, they end alike and in the one place
    k.coats["taken"] = {"paint": [{"mode": "cut", "parts": ["mask_*"]}]}
    k.life["points"]["weapon_l"] = {"bone": "hand_l", "at": [r(g["grip"][0]), r(g["grip"][1]), r(g["grip"][2])]}
    _clips(k)
    return k


def _old_face(k):
    """Nobody one would know again: a bald old man, asleep or not."""
    g = k.geo
    hy, hz, hw, hh, hd = [g[q] for q in ("hy", "hz", "hw", "hh", "hd")]
    fz = hz + hd
    k.slices("skull", "skin", "head", [(hy + hh, 0, hz - hd * .14, hw * .58, hd * .58), (hy + hh * .70, 0, hz - hd * .06, hw * .92, hd * .90), (hy + hh * .30, 0, hz, hw * 1.0, hd * .96), (hy - hh * .10, 0, hz, hw * .95, hd * .93), (hy - hh * .45, 0, hz + hd * .02, hw * .76, hd * .88), (hy - hh * .82, 0, hz + hd * .08, hw * .60, hd * .82), (hy - hh, 0, hz + hd * .12, hw * .40, hd * .62)], c=hw * .4, top=.80)
    k.tube("nose", "skin", "head", [[0, hy + hh * .16, fz - hd * .08, .16, .14], [0, hy - hh * .10, fz + hd * .12, .22, .2], [0, hy - hh * .26, fz + hd * .20, .30, .2], [0, hy - hh * .32, fz, .2, .1]], up=[0, 0, 1])
    k.along("brow_l", "skin", "head", [(fz - hd * .25, hw * .45, hy + hh * .20, hw * .40, .20), (fz + hd * .05, hw * .43, hy + hh * .18, hw * .34, .15)])
    k.along("hollow_l", "lash", "head", [(fz - hd * .3, hw * .44, hy + hh * .01, hw * .27, .30), (fz - hd * .035, hw * .44, hy + hh * .01, hw * .25, .27)])
    k.along("lid_l", "skin", "head", [(fz - hd * .3, hw * .44, hy + hh * .035, hw * .25, .22), (fz + hd * .02, hw * .44, hy + hh * .03, hw * .20, .15)], c=.06)
    k.along("bag_l", "skin", "head", [(fz - hd * .3, hw * .44, hy - hh * .16, hw * .26, .16), (fz + hd * .01, hw * .42, hy - hh * .15, hw * .20, .10)])
    k.tube("mouthline", "lash", "head", [[-hw * .36, hy - hh * .60, fz - hd * .10, .08, .09], [0, hy - hh * .55, fz + hd * .0, .08, .10], [hw * .36, hy - hh * .60, fz - hd * .10, .08, .09]])
    k.along("underlip", "skin", "head", [(fz - hd * .3, 0, hy - hh * .68, hw * .28, .17), (fz + hd * .03, 0, hy - hh * .67, hw * .22, .12)])
    k.tube("jowl_l", "skin", "head", [[hw * .34, hy - hh * .26, fz - hd * .04, .14, .14], [hw * .56, hy - hh * .50, fz - hd * .10, .17, .16], [hw * .54, hy - hh * .78, fz - hd * .18, .12, .1]], up=[0, 0, 1])
    k.along("ear_l", "skin", "head", [(hz - hd * .34, hw * 1.04, hy - hh * .02, .16, .52), (hz + hd * .02, hw * .98, hy - hh * .06, .14, .42)], c=.08)
    k.slices("fringehair", "hair", "head", [(hy + hh * .34, 0, hz - hd * .16, hw * 1.05, hd * .94), (hy - hh * .42, 0, hz - hd * .22, hw * .92, hd * .82)], c=hw * .4, two_sided=True, caps=[False, False])
    k.cut(["fringehair"], z=[hz + .1, 99])
    k.fringe(["fringehair"], hy - hh * .05, hy - hh * .45)
    k.mat("lash", "matte", grain=0, top=0, under=0, edge=0)
    k.tint("deep", .5, ["skull"], z=[hz + hd * .5, 99], y=[hy - hh * .50, hy - hh * .18], ax=[hw * .5, 99], soft=.5)
    k.tint("deep", .45, ["skull"], z=[hz + hd * .5, 99], y=[hy + hh * .40, hy + hh * .46])
    k.tint("deep", .45, ["skull"], z=[hz + hd * .5, 99], y=[hy + hh * .56, hy + hh * .62], ax=[0, hw * .6])


def _staff(k):
    """Taller than he is: a haft of dark wood bound in cord, at its end a ring with three pricks and one thick candle in it."""
    x, y, z = staff(k, "staff", length=STAFF, back=BACK)
    o = dict(lopsided=True)
    k.tube("staffwrap", "cord", "hand_r", [[x, y + .05, z - STAFF * .60, .30, .30], [x, y, z - STAFF * .54, .30, .30]], **o)
    k.tube("staffwrap2", "cord", "hand_r", [[x, y, z - 5.6, .33, .33], [x, y, z - 3.4, .33, .33]], **o)
    k.along("staffknop", "bronze", "hand_r", [(z - 3.4, x, y, .30, .30), (z - 2.6, x, y, .72, .72), (z - 1.8, x, y, .34, .34)], c=.2, **o)
    k.tube("staffring", "gilt", "hand_r", [[x + math.sin(math.radians(a)) * 2.5, y, z + .3 - math.cos(math.radians(a)) * 2.5, .20, .42] for a in range(0, 361, 36)], up=[0, 1, 0], **o)
    for i in range(7):                                                # rays, short and hammered; the one is lost
        t = math.radians(60 + 40 * i)
        if i != 5:
            k.tube("staffspike%d" % i, "gilt", "hand_r", [[x + math.sin(t) * 2.7, y, z + .3 - math.cos(t) * 2.7, .16, .40], [x + math.sin(t) * 3.7, y, z + .3 - math.cos(t) * 3.7, .05, .10]], up=[0, 1, 0], **o)
    k.along("staffcandle", "wax", "hand_r", [(z - 1.7, x, y, .55, .55), (z - 1.0, x, y, .80, .80), (z + 1.6, x, y, .58, .58)], c=.2, **o)
    k.tube("staffdrip", "wax", "hand_r", [[x + .3, y + .3, z - 1.2, .42, .42], [x + .22, y + .3, z - 3.2, .40, .34], [x + .12, y + .28, z - 6.2, .16, .16]], **o)
    k.bone("wick_staff", [x, y, z], "hand_r")
    k.tube("staffflame", "flame", "wick_staff", [[x, y, z + 1.5, .10, .10], [x, y, z + 2.1, .32, .32], [x, y, z + 3.3, .04, .04]], **o)


# ------------------------------------------------------------------ how he moves

OPEN_LIDS = -118                                                     # rx of a pair of lids drawn all the way up


def _clips(k):
    P = Poser(k)
    L_REACH = BACK * STAFF
    held_, flat_ = fist("l", 1.0), fist("l", .06)
    soft_ = fist("l", .22)

    def on_staff(m, s, e=None):
        """The left fist on the staff, `s` towards its head from the right one."""
        d = np.array(m["blade"][0], float)
        d /= np.linalg.norm(d)
        q = dict(m, L=tuple(np.array(m["R"], float) + d * s), palm=(tuple(d), e or m["blade"][1]))
        q["pose"] = mix({b: v for b, v in m["pose"].items() if not b.startswith("fist")}, held_)
        return q

    def on_mask(m, phi, up=.2, far=4.75, lean=0.0):
        """The left palm on the mask, `phi` degrees round it from his nose to his left."""
        a = math.radians(phi)
        n = np.array([math.sin(a), 0, math.cos(a)])
        e = np.array([0, 1.0, 0]) * math.cos(math.radians(lean)) + np.cross([0, 1.0, 0], n) * math.sin(math.radians(lean))
        d = np.cross(e, n)
        M = P.M(both(m["pose"]), m.get("feet"))
        R, o = M[P.names.index("head")][:, :3], M[P.names.index("mask_a")][:, 3] * 16
        q = dict(m, L=tuple(o + R @ (n * far + np.array([0, up, 0]))), palm=(tuple(R @ d), tuple(R @ e)))
        q["pose"] = mix({b: v for b, v in m["pose"].items() if not b.startswith("fist")}, flat_)
        return q

    def more(m, pose, **kw):
        return dict(m, pose=mix(m["pose"], pose), **kw)
    stage = P.keys

    def keys(name, moments):
        """As Poser.keys; which way the three masks look is `mask` (on, past the full round), how far their lids are drawn up `open`:
        one number for all, or one for each; else each wears its own face."""
        out = stage(name, [{q: v for q, v in m.items() if q not in ("mask", "open", "tilt")} for m in moments])
        three = lambda v: v if isinstance(v, tuple) else (v, v, v)    # noqa: E731
        for m, q in zip(moments, out):
            tilt = m.get("tilt", (0, 0))
            for x, yaw, o in zip("abc", three(m.get("mask", HOME)), three(m.get("open", LIDS))):
                q["pose"]["mask_" + x] = [tilt[0], yaw, tilt[1]]
                q["pose"]["lids_" + x] = [r(OPEN_LIDS * o, 2), 0, 0]
        return out
    P.keys = keys
    gf = {"leg_l": [.3, 0, .9], "leg_r": [-.3, 0, -.6]}
    up = ((.03, .995, .06), (0, -.06, .998))
    bless = ((-.98, 0, .20), (-.05, .97, -.10))
    stand = {"pose": mix({"body": [1, 0, 0], "spine": [2, 0, 0], "chest": [3, 0, 0], "head": [-2, 0, 0]}, soft_), "feet": gf, "R": (-8.2, L_REACH + .35, 6.0), "blade": up, "L": (4.6, 24.5, 9.0), "palm": bless}
    k.hold_y = L_REACH
    slow = [{"bone": "chest", "ch": "rx", "amp": .8, "at": .1}, {"bone": "head", "ch": "rz", "amp": 1.6, "at": .4}, {"bone": "upper_arm_l", "ch": "rx", "amp": 1.6, "at": .3}, {"bone": "sway_halo", "ch": "rz", "amp": .8, "at": .2}, {"bone": "sway_cord", "ch": "rx", "amp": 1.4, "at": .5}]
    slow += [{"bone": "sway_r%d" % i, "ch": "rz", "amp": r(2.4 + .5 * (i % 3), 1), "at": r(.13 * i % 1, 2)} for i in range(7)]
    walk = dict({q: v for q, v in stand.items() if q != "feet"}, R=(-8.2, L_REACH + 2.2, 7.5))
    lord_clips(k, P, stand, walk, slow, 6.4, stride=.92, run=1.7)
    for n in ("walk", "run"):                                         # he does not swing: he is carried past, and what hangs on him swings
        c = k.clips[n]
        c["osc"] = [dict(o, amp=r(o["amp"] * (.45 if not o["bone"].startswith("sway") else 2.4), 2)) for o in c["osc"]]
        c["legs"]["lift"] = r(c["legs"]["lift"] * .7, 2)
    s0, end = dict(stand, t=0), dict(stand, t=1)
    # PARRY: a touch at the mask; then the hand lets go of it and both are on the staff, and the staff stands over him
    lift = {"pose": mix({"body": [-3, 0, 0, 0, .3, -.6], "chest": [-6, 0, 0], "head": [2, 0, 0]}, flat_), "feet": {"leg_l": [.4, 0, 1.6], "leg_r": [-.5, 0, -1.6]}, "R": (-8.0, 26.0, 7.0), "blade": ((-.10, .97, -.10), (0, .10, .99))}
    high = {"pose": {"body": [-5, 0, 0, 0, .9, -1.2], "spine": [-4, 0, 0], "chest": [-9, -6, 0], "head": [12, 6, 0]}, "feet": {"leg_l": [.4, 0, 2.6], "leg_r": [-.6, 0, -2.8]}, "R": (-5.4, 35.5, 5.0), "blade": ((-.20, .84, -.50), (0, .51, .86))}
    high = on_staff(high, -7.5)
    high1 = dict(on_staff(more(high, {"chest": [-3, 0, 0], "body": [-1.5, 0, 0]}, R=(-5.2, 35.5, 3.6)), -7.5))
    P.once("rear", [s0, dict(on_mask(lift, 82), t=.24), dict(high, t=.60), dict(high, t=.82), dict(high1, t=1)], 1.2)
    down = {"pose": {"body": [16, 0, 0, 0, -2.6, 2.6], "spine": [8, 0, 0], "chest": [14, 4, 0], "head": [-26, -4, 0]}, "feet": {"leg_l": [.5, 0, 1.4], "leg_r": [-.5, 0, 4.6]}, "R": (-2.6, 14.5, 16.0), "blade": ((.03, -.16, .985), (0, -.985, -.16))}
    down = on_staff(down, -7.0)
    over = on_staff(more(down, {"body": [-10, 0, 0, 0, 1.8, 0], "chest": [-12, 0, 0]}, R=(-4.2, 32.0, 14.0), blade=((-.04, .62, .78), (0, -.78, .62))), -7.0)
    P.once("strike", [dict(high1, t=0), dict(over, t=.32), dict(down, t=LAND + .01), dict(down, t=.80), end], .52)
    # NO PARRY: he goes down on his knees like one who prays, and the staff lies across him from wall to wall
    kneel = {"leg_l": [.7, 4.0, -7.0, 66], "leg_r": [-.7, 4.0, -7.6, 66]}
    wide = {"pose": mix({"body": [8, 0, 0, 0, -8.5, 0], "spine": [6, 0, 0], "chest": [8, 0, 0], "head": [-20, 0, 0]}, held_), "feet": kneel, "R": (-9.6, 19.0, 9.0), "blade": ((.998, .05, .02), (0, .1, .995))}
    wide = on_staff(wide, 18.0)
    wide1 = on_staff(more(wide, {"body": [2, 8, 0, 0, -.2, 0], "chest": [0, 6, 0], "head": [0, -12, 0]}, R=(-8.6, 18.4, 10.0), blade=((.995, .04, -.09), (.05, .1, .99))), 17.0)
    P.once("rear2", [s0, dict(wide, t=.58), dict(wide, t=.82), dict(wide1, t=1)], 1.2)
    out_ = fist("l", .1)
    loose_ = lambda p: mix({b: v for b, v in p.items() if not b.startswith("fist")}, out_)      # noqa: E731
    sweep0 = {"pose": loose_({"body": [10, 26, 0, 0, -8.4, .6], "spine": [6, 10, 0], "chest": [8, 14, 0], "head": [-20, -36, 0]}), "feet": kneel, "R": (3.0, 17.0, 13.0), "blade": ((.90, -.02, .43), (.43, .05, -.90)), "L": (14.0, 17.0, 1.0)}
    sweep0["blade"] = ((.90, -.02, .43), (-.40, -.40, .82))
    sweep1 = {"pose": loose_({"body": [14, -2, 0, 0, -8.0, 1.8], "spine": [8, 0, 0], "chest": [12, -6, 0], "head": [-28, 6, 0]}), "feet": kneel, "R": (-4.6, 15.0, 15.5), "blade": ((.02, -.03, .999), (0, -.999, -.03)), "L": (13.0, 19.0, -3.0)}
    sweep2 = {"pose": loose_({"body": [10, -34, 0, 0, -7.6, 1.0], "spine": [6, -10, 0], "chest": [8, -16, 0], "head": [-18, 40, 0]}), "feet": kneel, "R": (-14.5, 16.0, 6.0), "blade": ((-.93, .02, .36), (-.36, -.40, -.84)), "L": (6.0, 17.0, 11.0)}
    def beside(m):                                                    # the arm bent as it is at the blow, so that no elbow goes over between
        q = keys("strike2", [dict(sweep1, t=0), dict(m, t=1)])[1]
        return dict({n: v for n, v in m.items() if n not in ("R", "L", "blade")}, pose=q["pose"])
    sweep0, sweep2, sweep1 = beside(sweep0), beside(sweep2), beside(sweep1)
    P.once("strike2", [dict(wide1, t=0), dict(sweep0, t=.30), dict(sweep1, t=LAND), dict(sweep2, t=.74), dict(sweep2, t=.78), end], .76)
    # the false one: up goes the staff, in one hand. The other has turned the third face to you and stays on it
    lie = dict(high, pose={b: v for b, v in high["pose"].items() if not b.startswith("fist")}, mask=360, open=1)
    lie, bare = on_mask(lie, 50, up=-1.9, lean=-24), lie
    low = dict(wide, pose={b: v for b, v in wide["pose"].items() if not b.startswith("fist")}, mask=360, open=1)
    low = on_mask(low, 56, up=-1.9, lean=-24)
    back = (360 + FIRST, SECOND, 360)                                 # the short way home from the third face
    P.once("feint", [s0, dict(on_mask(lift, 12, up=-1.0, lean=-10), t=.12), dict(on_mask(lift, 56, up=-1.5, lean=-20), t=.33, mask=360, open=.5), dict(lie, t=.42), dict(lie, t=.50), dict(low, t=.78), dict(low, t=.86), dict(wide1, t=1, mask=back)], 1.8)
    # and one sees it in his outline: the staff goes up aside, at the end of the one arm, and he bends away from it
    lie = on_mask(more(bare, {"body": [0, 0, 4], "chest": [0, 0, 5], "head": [0, 0, 6]}, R=(-10.5, 34.0, 4.0), blade=((-.42, .86, -.30), (0, .33, .94))), 50, up=-1.9, lean=-24)
    aside_ = more(lift, {"body": [0, 0, 3], "chest": [0, 0, 4], "head": [0, 0, 4]}, R=(-11.5, 26.5, 5.5), blade=((-.32, .94, -.10), (0, .10, .99)))
    own_shape(P, k, [dict(on_mask(more(lift, {"body": [0, 0, 1], "chest": [0, 0, 2]}), 12, up=-1.0, lean=-10), t=.17), dict(on_mask(aside_, 56, up=-1.5, lean=-20), t=.33, mask=360, open=.5), dict(lie, t=.42), dict(lie, t=.50)], .78, dict(low, t=.78))
    k.extra["feint"] = {"turn": .50, "end": 1.0, "hit": "strike2"}
    # LOOK AWAY: everything about him goes shut and straight. Only the mask turns, under his hand; the hand is taken away
    shut = {"pose": mix({"body": [0, 0, 0, 0, .3, 0], "chest": [0, 0, 0], "head": [6, 0, 0]}, flat_), "feet": {"leg_l": [-.2, 0, .3], "leg_r": [.2, 0, -.2]}, "R": (-5.6, L_REACH + 1.4, 8.4), "blade": ((.01, .999, .03), (0, -.03, .999))}
    look = {"pose": mix({"body": [5, 0, 0, 0, -.6, 1.6], "spine": [6, 0, 0], "chest": [10, 0, 0], "neck": [10, 0, 0], "head": [-28, 0, 0], "sway_halo": [-10, 0, 0, 0, 1.6, 0]}, fist("l", -.05)), "feet": {"leg_l": [.3, 0, .8], "leg_r": [-.3, 0, -.6]}, "R": (-10.6, L_REACH + 1.5, 7.5), "blade": ((-.06, .995, .06), (0, -.06, .998)), "L": (9.5, 23.0, 9.0), "palm": ((-.98, .1, .2), (.1, .99, 0)), "mask": 360, "open": 1}
    look1 = more(look, {"body": [2, 0, 0, 0, 0, .6], "neck": [5, 0, 0], "head": [-6, 0, 0]})
    P.once("gaze", [s0, dict(on_mask(shut, 24), t=.16, open=0), dict(on_mask(shut, 24), t=.24, open=0), dict(on_mask(shut, 100), t=.50, mask=360, open=0), dict(on_mask(shut, 100), t=.60, mask=360, open=0), dict(look, t=.72), dict(look1, t=.84), dict(look1, t=.86), dict(on_mask(more(stand, {}), 84), t=.91, mask=(378, 342, 360), open=(.3, .3, .38)), dict(on_mask(more(stand, {}), 70), t=.955, mask=(430, 290, 360), open=(0, 0, .38)), dict(on_mask(more(stand, {}), 56), t=1, mask=back)], 2.7)
    # the plain one: the staff drawn back along him, and thrust
    cock = on_staff({"pose": {"body": [-1, -24, 0, 0, -.8, -1.4], "chest": [0, -20, 0], "head": [-2, 42, 0]}, "feet": {"leg_l": [.3, 0, 2.6], "leg_r": [-.4, 0, -2.6]}, "R": (-7.5, 22.5, -5.0), "blade": ((.14, -.03, .99), (0, -.99, -.03))}, 11.0)
    jab = on_staff({"pose": {"body": [9, -8, 0, 0, -2.0, 3.4], "chest": [10, -6, 0], "head": [-16, 14, 0]}, "feet": {"leg_l": [.4, 0, 5.6], "leg_r": [-.4, 0, -1.6]}, "R": (-4.4, 21.0, 11.0), "blade": ((.07, -.05, .996), (0, -.996, -.05))}, 6.5)
    P.once("blow", [s0, dict(cock, t=.32), dict(cock, t=.5), dict(jab, t=.5 + LAND / 2), dict(jab, t=.84), end], 1.35)
    P.once("hurt", [s0, dict(more(stand, {"body": [-6, 8, 4, 0, -.4, -1.4], "chest": [-10, 10, 5], "head": [-12, -14, 10], "sway_halo": [6, 0, -7]}), t=.35, tilt=(0, 5), mask=tuple(v + 16 for v in HOME), L=(9.0, 25.0, 8.5)), end], .42)
    # staggered: the mask is knocked round between two faces. He is on one knee, hangs on the staff, and feels for it
    knock = {"pose": mix({"body": [-12, 10, 6, 0, -.6, -2.8], "chest": [-14, 10, 8], "head": [-18, -10, 14], "sway_halo": [10, 0, -12]}, fist("l", 0)), "feet": {"leg_l": [.6, 0, 1.0], "leg_r": [-1.0, 0, -5.4]}, "R": (-13.5, 25.0, 6.0), "blade": ((-.45, .86, .22), (0, -.25, .97)), "L": (13.0, 27.0, 6.0), "tilt": (0, 10), "mask": tuple(v + 70 for v in HOME), "open": (0, 0, .1)}
    sunk = {"pose": mix({"body": [16, 0, -4, 0, -8.6, 0], "spine": [12, 0, -4], "chest": [14, -8, -6], "neck": [8, 0, 0], "head": [10, 6, -12], "sway_halo": [12, 0, -16]}, flat_), "feet": {"leg_l": [1.2, 0, 3.4], "leg_r": [-1.0, 4.0, -8.2, 64]}, "R": (-6.0, 24.5, 13.0), "blade": ((.16, .985, .06), (0, -.06, .99)), "tilt": (8, -9), "mask": tuple(v + 70 for v in HOME), "open": (0, 0, .1)}
    seek = more(sunk, {"chest": [4, 0, 0], "head": [4, -8, 6]})
    sunkL, seekL = dict(sunk, L=(7.0, 3.6, 13.0)), on_mask(seek, 60)
    P.once("reel", [s0, dict(knock, t=.13), dict(sunkL, t=.34), dict(sunkL, t=.46), dict(seekL, t=.62), dict(seekL, t=.74), end], 2.1)
    # at rest: on both knees before his own candles, and nothing of it is prayer
    pray = {"pose": mix({"body": [4, 0, 0, 0, -9.0, 0], "spine": [6, 0, 0], "chest": [8, 0, 0], "neck": [4, 0, 0], "head": [14, 0, 0]}, flat_), "feet": kneel, "R": (-5.4, L_REACH + .35, 11.0), "blade": ((.01, .999, .03), (0, -.03, .999))}
    pray_ = on_mask(pray, 60, lean=10)
    p, f = P.held(pray_)
    k.loop("rest", p, [{"bone": "chest", "ch": "rx", "amp": .7, "at": .1}, {"bone": "sway_halo", "ch": "rz", "amp": .5, "at": .3}], 7.5, feet=f)
    # seen: up out of his knees; and he shows you all three, one after the other, before he begins
    tall = {"pose": mix({"body": [-1, 0, 0, 0, .4, 0], "chest": [-2, 0, 0], "head": [2, 0, 0]}, flat_), "feet": gf, "R": (-8.6, L_REACH + .35, 6.5), "blade": up}
    lean_ = more(tall, {"body": [4, 0, 0, 0, 0, .8], "chest": [6, 0, 0], "head": [-8, 0, 0]})
    # and again when a part of the fight begins: then it is the next face only, and the old mask is stiff: with the first pull
    # it stands between two of them, with the second it is there (.66). The hand does the same each time
    M0, M1, M2 = (FIRST, FIRST, SECOND), (SECOND, 180, 300), (360, SECOND, 360)
    P.once("signature", [dict(pray_, t=0, mask=M0, open=0), dict(on_mask(more(pray, {"head": [-16, 0, 0]}), 60), t=.10, mask=M0, open=0), dict(on_mask(tall, 12), t=.28, mask=M0, open=0), dict(on_mask(tall, 104), t=.40, mask=M1, open=0), dict(on_mask(tall, 104), t=.47, mask=M1, open=0),
                         dict(on_mask(tall, 12, far=6.0), t=.54, mask=M1, open=0), dict(on_mask(tall, 104), t=.66, mask=M2, open=0), dict(on_mask(lean_, 104), t=.74, mask=M2, open=(1, 0, 1)), dict(on_mask(lean_, 104), t=.82, mask=M2, open=(1, 0, 1)), dict(on_mask(tall, 60), t=.89, mask=(400, SECOND, 360)), dict(stand, t=1, mask=(360 + FIRST, SECOND, 360))], 4.0)
    P.once("notice", [s0, dict(on_mask(more(stand, {"head": [2, 14, 0]}), 80), t=.4), dict(on_mask(more(stand, {"head": [0, -10, 0]}), 80), t=.72), end], 1.6)
    hung(k, "sway", "sway1")
    _pooled(k, P)
    k.once("dead", [(0, k.clips["stand"]["pose"], gf), (1, {"body": [-80, 0, 0, 0, -10, 0]})], 1.0)
    k.reach_bad = P.bad


def _pooled(k, P):
    """On his knees the skirts do not fly out behind him: they come down where they are and lie in folds round him, shorter by
    as much as he has sunk."""
    for q in k.parts:                                                 # hung() knows of two joints; from here on the hem has its own
        if q["name"] == "alb":
            q["rings"][-1]["bone"] = "sway2"
        elif q["name"].startswith("pleat"):
            q["bones"][-1] = "sway2"
    g = mk_ground(k)
    w = np.isin(g.b, [P.names.index("sway1"), P.names.index("sway2")])
    b, v = g.b[w], g.v[w]
    for n, c in k.clips.items():
        if n == "dead":
            continue
        for q in c.get("keys", [c]):
            p = q["pose"]
            down = (list(p.get("body", [])) + [0] * 6)[4]
            if down > -5:
                continue
            tip, roll = p["body"][0], p["body"][2]
            s = 0.0
            for _ in range(5):
                p["sway"] = [r(-tip * .9 + 8), 0, r(-roll * .9), 0, r(s * .54, 2), -1.2]
                p["sway1"] = [6, 0, 0, 0, r(s * .36, 2), -3.2]
                p["sway2"] = [10, 0, 0, 0, r(s * .10, 2), -1.5]
                M = P.M(p, q.get("feet"), q.get("attach", 0))
                low = float((np.einsum("nj,nj->n", M[b][:, 1, :3], v) + M[b][:, 1, 3]).min()) * 16
                s += -low - .15
    # and between two such moments the cloth keeps count of the same six numbers
        ks = c.get("keys", [c])
        for x in ("sway", "sway1", "sway2"):
            if any(len(q["pose"].get(x, [])) > 3 for q in ks):
                for q in ks:
                    q["pose"][x] = (list(q["pose"].get(x, [])) + [0] * 6)[:6]


SPECIES["boss_cult_hierophant"] = boss_cult_hierophant


def _skirts_down(spec, clip, A):
    """The skirts go where his legs go, as long as those are at that moment, and in the end they lie along him."""
    import monster_kit as mk
    g = mk._Ground(spec)
    k16 = 16 / A.size
    ix = A.names.index
    cloth = np.isin(g.b, [ix("sway1"), ix("sway2")])
    b, v = g.b[cloth], g.v[cloth]
    bi, feet = ix("body"), [ix("leg_l2"), ix("leg_r2")]
    whole = None
    for q in clip["keys"]:
        def at_(turn=0.0, up=0.0):
            q["pose"]["sway"] = [r(a + turn, 2), 0, r(c, 2), 0, r(d[1] * -s * .42, 2), r(d[2] * -s * .42, 2)]
            q["pose"]["sway1"] = [0, 0, 0, 0, r(s * .58, 2), 0]
            A.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
            M = A.mo.pose("_", 0)
            return float((np.einsum("nj,nj->n", M[b][:, 1, :3], v) + M[b][:, 1, 3]).min())
        A.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
        M = A.mo.pose("_", 0)
        d = M[bi][:, :3].T @ ((M[feet[0]][:, 3] + M[feet[1]][:, 3]) / 2 - M[bi][:, 3]) / A.size * k16
        far = float(np.linalg.norm(d))
        whole = whole or far
        s, d = max(0.0, whole - far), d / far
        a, c = math.degrees(math.atan2(-d[2], -d[1])), math.degrees(math.asin(max(-1, min(1, d[0]))))
        low, turn = at_(), 0.0
        while low < -.09 and turn > -40:                              # its hem comes up out of the ground, over his feet
            turn -= 4
            now = at_(turn)
            if now < low + .002:
                turn += 4
                break
            low = now
        while at_(turn) < -.09 and s < whole * .8:
            s += .6
    A.mo.spec["clips"]["_"] = clip
    A.last = clip["keys"][-1]
    A.M = A.mo.pose("_", 1.0)


@end_of("boss_cult_hierophant")
def _the_last_face(spec, clip, A):
    """He sits down, he lies on his back upon the gold he carried. The mask comes off his head and rolls, and each face looks
    up once; it stays lying on the third. And there is an old man."""
    import falls
    import monster_kit as mk
    straight = {"leg_l": (.5, .3, 0, 24), "leg_r": (-.3, .2, .4, 12)}   # laid out like the stone ones on the tombs
    for q in clip["keys"]:
        for x, yaw, o in zip("abc", HOME, LIDS):
            q["pose"]["lids_" + x] = [r(OPEN_LIDS * o * falls.at([(.05, 1), (.3, 0)], q["t"]), 2), 0, 0]
            q["pose"]["mask_" + x] = [0, yaw, 0]
        o = q.get("attach", 0)
        q["feet"] = {n: [r(x + (y - x) * o * o, 2) for x, y in zip((list(q.get("feet", {}).get(n, [])) + [0] * 4)[:4], straight[n])] for n in sorted(straight)}
    A.last = clip["keys"][-1]
    A.M = A.mo.pose("_", 1.0)
    # the staff falls beside him, not over his face
    hr, la = A.names.index("hand_r"), A.names.index("lower_arm_r")
    crown = A.flat(A.axis("chest", (0, 1, 0)))
    lies = A.flat(A.M[hr][:, 2])
    side = A.flat(A.axis("chest", (-1, 0, 0)))
    to = A.flat(crown + side * .30)
    phi = math.atan2(to[0], to[2]) - math.atan2(lies[0], lies[2])
    phi = (phi + math.pi) % math.tau - math.pi
    was = None
    for q in clip["keys"]:
        w = falls.at([(.25, 0), (.60, 1)], q["t"])
        if w > 0:
            A.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
            M = A.mo.pose("_", 0) / A.size
            was = falls.eul(M[la][:, :3].T @ pm.euler([0, phi * w, 0]) @ M[hr][:, :3], was or q["pose"]["hand_r"][:3])
            q["pose"]["hand_r"] = [r(x, 1) for x in was]
    A.mo.spec["clips"]["_"] = clip
    A.last = clip["keys"][-1]
    A.M = A.mo.pose("_", 1.0)
    _skirts_down(spec, clip, A)
    A.scene(3.2)
    g = mk._Ground(spec)
    A.turn(.0, .10, dict({"wick_mask_" + x: [0, 0, 0] for x in "abc"}, wick_staff=[0, 0, 0]))
    for u, q in A.keys:                                               # the candles go out
        w = falls.at([(.04, 0), (.14, 1)], u)
        for x in "abc":
            q["pose"]["wick_mask_" + x] = [0, 0, 0, 0, r(-1.7 * w, 2), 0]
        q["pose"]["wick_staff"] = [0, 0, 0, 0, 0, r(-2.4 * w, 2)]
    i = A.names.index("mask_a")
    of = [i, A.names.index("lids_a")]
    shape = g.v[g.b == i]
    lids = g.v[g.b == of[1]] + np.array(A.mo.loc[of[1]]) * A.size / 16
    shape = np.concatenate([shape, lids])

    def stands(yaw, spin):                                            # how high its middle is when it lies on its side, turned so far
        R = pm.euler([0, yaw, 0]) @ pm.euler([spin, 0, 0]) @ pm.euler([0, 0, math.pi / 2])
        return -float((shape @ R.T)[:, 1].min())
    p0 = A.at("mask_a")
    yaw = math.atan2(crown[2], -crown[0])
    go = np.array([math.sin(yaw), 0, math.cos(yaw)])
    path, n, turn0, whole = [(.10, None, None)], 20, 100.0, -370.0
    p = p0 * [1, 0, 1] + crown * .42
    for j in range(n + 1):
        q = j / n
        e = 1 - (1 - q) ** 2.0
        spin = turn0 + whole * e + 7 * math.sin(max(0.0, q - .8) * 5 * math.pi) * (1 - q) * -4
        h = stands(yaw, math.radians(spin))
        if j == 0:
            h = max(h, p0[1] * .9)
        path.append((.24 + .62 * q, p + go * (3.55 / 16 * A.size * math.radians(whole) * .80 * e) + crown * .30 * e + [0, h + .004, 0], dict(roll=spin, lean=0, yaw=math.degrees(yaw), lying=1)))
    for x in "abc":
        A.roll("mask_" + x, path)
    # without it his head has a little further to go, and it turns up
    skull = g.v[g.b == A.names.index("head")]

    def low(q):
        A.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
        M = A.mo.pose("_", 0)[A.names.index("head")]
        return float((skull @ M[1, :3] + M[1, 3]).min())
    last = copy.deepcopy(A.keys[-1][1])
    head = last["pose"].get("head", [0, 0, 0])[:3]
    neck = last["pose"].get("neck", [0, 0, 0])[:3]
    want = np.array([0, .84, 0]) - crown * .54                        # up, and a little to whoever stands at his feet
    best = None
    for a in range(-48, 49, 4):
        for b in range(-60, 61, 5):
            last["pose"]["neck"], last["pose"]["head"] = [a, 0, 0], [b, 8, 0]
            v = abs(low(last) - .15) * 12
            M = A.mo.pose("_", 0)[A.names.index("head")][:, :3] / A.size
            v += float(np.linalg.norm(M @ np.array([0, 0, 1.0]) - want)) + .004 * abs(a - b)
            if best is None or v < best[0]:
                best = (v, a, b)
    for u, q in A.keys:
        w = falls.at([(.14, 0), (.34, 1)], u)
        q["pose"]["neck"] = [r(x + (y - x) * w, 1) for x, y in zip(neck, (best[1], 0, 0))]
        q["pose"]["head"] = [r(x + (y - x) * w, 1) for x, y in zip(head, (best[2], 8, 0))]
    for x in "abc":
        A.roll("mask_" + x, path)
    # the gold is on the ground, not in it
    c, hb = A.names.index("chest"), A.names.index("sway_halo")
    ring = g.v[g.b == hb]
    for q in clip["keys"] + A.done:
        q["pose"]["sway_halo"] = [0, 0, 0, 0, 0, 0]
        A.mo.spec["clips"]["_"] = {"keys": [dict(q, t=0), dict(q, t=1)]}
        M = A.mo.pose("_", 0)
        dy = -.01 - float((ring @ M[hb][1, :3] + M[hb][1, 3]).min())
        if dy > 0:
            v = M[c][:, :3].T @ np.array([0, dy, 0]) / A.size / A.size * 16
            q["pose"]["sway_halo"] = [0, 0, 0] + [r(x, 2) for x in v]
