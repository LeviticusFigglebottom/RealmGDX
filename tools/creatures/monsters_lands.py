"""The beasts that one land has of its own (data/world/region_biomes: matter_hooks)."""
import math
import random

from beast_kit import beast_clips, on_head, wings
from monster_kit import *                                           # noqa: F401,F403
from monsters_beasts import bird, hound
from monsters_made import glow
from monsters_folk import axe, beard, belt, mask, person, finish, shorthair, tunic
from odd_kit import stipple, tresses

SPECIES = {}


def monster(f):
    SPECIES[f.__name__] = f
    return f


# ------------------------------------------------------------------ olive terraces: the snatchers

@monster
def harpy_flock():
    """Not the filthy woman with wings for arms (harpy): a bird, as the old pots have her. She goes on two talons with her back level, and
    where a vulture has its head she has a face."""
    k = bird("harpy_flock", "One of a flock of snatchers from the olive terraces: a great pale vulture, back level, black-fingered wings, and at the end of its bare neck a woman's face, white as chalk, that does not go with what the beak-less mouth says. Her hair is oiled and bound, for she remembers something. Looks: ivory, slate, rust.",
             {"coat": "#cdbf9f", "deep": "#8c7a58", "light": "#ece3cb", "feather": "#2b2623", "feather_deep": "#141110", "covert": "#a48a5f", "shank": "#7d7668", "points": "#7d7668", "ruff": "#f1ead8", "ruff_deep": "#c9bd9f",
              "bare": "#a9705f", "bare_deep": "#74443c", "skin": "#ddd0bc", "socket": "#4a3a38", "inner": "#a8695c", "hair": "#241a1c", "hair_deep": "#0f0a0c", "bronze": "#a9772f", "tooth": "#d8cda8", "eye": "#e0a526", "eye_lit": "#fff3c4", "pupil": "#120c06", "maw": "#3c1013"},
             {"ivory": {}, "slate": {"colors": {"coat": "#8b8d90", "deep": "#55585e", "light": "#b9bcbd", "covert": "#6a6f77", "ruff": "#dcdcd6", "ruff_deep": "#a5a7a5", "bare": "#8c7077", "bare_deep": "#5b454e", "hair": "#5d2a1c", "hair_deep": "#35150e"}},
              "rust": {"colors": {"coat": "#a56b3f", "deep": "#69401f", "light": "#cf9a68", "covert": "#7e4c28", "ruff": "#e3cfae", "ruff_deep": "#b2946b", "hair": "#8d8576", "hair_deep": "#5c5549"}}},
             texel=.1875, size=.95, hind=(2.1, -1.2, 11.0), paw=(1.75, .8, 5.2),
             page={"torso": [(-11.4, 11.0, .8, .8), (-8.6, 11.3, 1.7, 1.6), (-4.6, 12.2, 2.5, 2.7), (-.4, 13.6, 3.0, 3.5), (3.6, 15.2, 3.1, 3.7), (6.6, 16.2, 2.5, 2.9), (8.6, 16.0, 1.6, 1.9)],
                   "neck": ((16.4, 7.4), (19.8, 14.2), [(-.2, 0, 1.9, 2.2), (.22, .5, 1.25, 1.4), (.62, .1, .92, 1.0), (1.0, 0, .88, .92)]), "head_at": (20.9, 15.2, 0), "shoulder": (1.2, 2.2), "thigh": (1.15, 2.2),
                   "tail": [(11.2, -10.6, .9, .4), (10.2, -14.0, 1.1, .35), (9.2, -18.0, .5, .2)]})
    # its bird's head is taken off, and a face set there
    k.parts = [q for q in k.parts if not (q["name"] in ("head", "chin", "jaw", "tongue", "maw") or q["name"].startswith(("ear", "eye", "nose", "muzzle", "lid")))]
    k.paint = [q for q in k.paint if not any(str(p).startswith(("ear", "eye", "nose", "muzzle", "head", "jaw")) for p in q.get("parts", [])) and q.get("mats") != ["eye"]]
    for m, kd in (("skin", "matte"), ("bare", "matte"), ("socket", "matte"), ("eye", "eye"), ("hair", "hair"), ("bronze", "metal"), ("ruff", "coat"), ("maw", "matte"), ("tooth", "matte")):
        k.mat(m, kd)
    hy, hz, hw, hh, hd = 21.6, 15.8, 1.62, 2.45, 1.70
    k.bones = [b for b in k.bones if b["name"] != "ear_l"]
    next(b for b in k.bones if b["name"] == "jaw").update(at=[0, r(hy - hh * .5), r(hz - hd * .2)])
    next(b for b in k.bones if b["name"] == "jaw").pop("on")
    k.geo.update(hy=hy, hz=hz, hw=hw, hh=hh, hd=hd)
    face(k, crown=1.0, nose="hook", nose_size=(.42, .50), ear=None, eye=(.40, .06, .165, .055), jaw=(.54, .27, .80), brow=(.76, .07, .06), cheek=.88, round=.46, teeth=False, cheekbone=True)
    k.tint("inner", .75, ["skull", "jaw"], z=[r(hz + hd * .5), 99], y=[r(hy - hh * .72), r(hy - hh * .60)], ax=[0, r(hw * .40)])          # thin lips, shut
    for (x0, x1, y0, y1), q in (((.10, .16, -.46, -.12), .5), ((.46, .56, -.62, -.20), .55), ((.0, .5, .42, .47), .35), ((.0, .42, .56, .60), .3)):       # what the years left: beside the nose, down the cheeks, across the brow
        k.tint("socket", q, ["skull"], z=[r(hz + hd * .3), 99], ax=[r(hw * x0), r(hw * x1)], y=[r(hy + hh * y0), r(hy + hh * y1)])
    k.tint("socket", .75, ["skull"], z=[r(hz + hd * .4), 99], y=[r(hy + hh * .10), r(hy + hh * .20)], ax=[r(hw * .2), r(hw * .82)])       # and lids
    # hair parted, bound with a bronze band, rolled at the nape, one long plait down her back
    k.slices("scalp", "hair", "head", [(hy + hh * 1.10, 0, hz - .45, hw * .62, hd * .62), (hy + hh * .78, 0, hz - .5, hw * 1.04, hd * .96), (hy + hh * .25, 0, hz - .95, hw * 1.12, hd * .78), (hy - hh * .42, 0, hz - 1.15, hw * .92, hd * .52)], c=.6)
    for i in range(4):
        a = i / 3
        k.tube("curl%d_l" % i, "hair", "head", [[hw * (.18 + .30 * i), hy + hh * (.86 - .13 * i * i / 2), hz + hd * (.86 - .22 * a * a * 2), .34, .30], [hw * (.34 + .30 * i), hy + hh * (.74 - .15 * i * i / 2), hz + hd * (.84 - .3 * a * a * 2), .34, .30]])
    k.along("band", "bronze", "head", [(hz - hd * .95, 0, hy + hh * .80, hw * .80, .17), (hz - hd * .2, 0, hy + hh * .84, hw * 1.10, .17), (hz + hd * .66, 0, hy + hh * .80, hw * .90, .17)])
    k.block("bandleaf", "bronze", "head", [0, hy + hh * 1.0, hz + hd * .80], (.26, .52, .12), rot=[-12, 0, 0], c=.1)
    k.tube("earring_l", "bronze", "head", [[hw * .98, hy - hh * .16, hz + .1, .10, .10], [hw * 1.04, hy - hh * .42, hz + .15, .20, .20], [hw * 1.02, hy - hh * .60, hz + .1, .05, .05]])
    pl = [[0, hy + hh * .1, hz - hd * 1.05, .72, .62], [0, hy - hh * .9, hz - hd * 1.7, .60, .52], [.1, hy - hh * 1.35, hz - hd * 3.0, .54, .46], [.4, hy - hh * 1.20, hz - hd * 4.6, .46, .40], [1.0, hy - hh * 1.10, hz - hd * 6.3, .40, .34], [1.6, hy - hh * 1.30, hz - hd * 7.8, .10, .10]]
    k.tube("plait", "hair", None, pl, bones=["head", "neck2", "neck2", "neck1", "chest", "chest"])
    k.tube("plaitring", "bronze", "chest", [[.95, hy - hh * 1.10, hz - hd * 6.1, .50, .44], [1.1, hy - hh * 1.12, hz - hd * 6.45, .50, .44]])
    k.tint("hair_deep", .8, ["scalp", "curl*", "plait"], spots={"scale": .42, "min": .5, "seed": 3, "stretch": [1, 1.6, 1]})
    # the bare neck, well up into the skull, and out of what it rises
    k.tube("throat", "bare", "neck2", [[0, 18.6, 12.2, .96, 1.0], [0, 19.8, 14.0, .92, .96], [0, 20.6, 15.2, .80, .80]])
    k.block("nape", "bare", "head", [0, hy - hh * .72, hz - hd * .30], (.92, .85, .9), c=.4)
    k.tint("bare", 1, ["neck"])
    k.tint("bare_deep", .7, ["neck", "throat", "nape"], spots={"scale": .8, "min": .55, "seed": 5, "stretch": [1.6, .6, 1.6]})
    for tier, (n, h, w, out) in enumerate(((13, 0.0, 1.0, 1.0), (11, 1.0, .85, .72))):      # a ruff of narrow feathers standing round the foot of the neck
        for i in range(n):
            a = math.radians(-180 + 360 * (i + .5 * tier) / n)
            sx, cz = math.sin(a), math.cos(a)
            up = 1.15 - .45 * cz                          # higher behind her head than before the breast
            b = [sx * 2.0 * out, 16.0 + h * .5 - 1.5 * cz, 7.4 + h * .9 + 1.0 * cz * out]
            k.tube("ruff%d_%d" % (tier, i), "ruff", "chest" if cz < 0 else "neck1", [[b[0], b[1], b[2], .62 * w, .30], [b[0] + sx * .9, b[1] + 1.1 * up, b[2] + cz * .8, .74 * w, .24], [b[0] + sx * 1.6, b[1] + 1.9 * up, b[2] + cz * 1.4, .50 * w, .16], [b[0] + sx * 2.3, b[1] + 2.2 * up, b[2] + cz * 2.0, .10, .06]], up=[r(sx, 2), .4, r(cz, 2)])
    for row in range(5):                                  # and her breast and flanks laid with feathers, each over the next
        z0 = 7.6 - 2.9 * row
        for i in range(4):
            a = math.radians(28 + 34 * i + (14 if row % 2 else 0))        # from under the breast up the flank
            wx, hy2, cy = [2.55, 2.95, 2.95, 2.6, 2.1][row], [2.95, 3.35, 3.25, 2.75, 2.1][row], [16.1, 15.3, 14.0, 12.9, 11.9][row]
            px, py = math.sin(a) * wx, cy - math.cos(a) * hy2
            nx, ny = math.sin(a), -math.cos(a)
            k.tube("scale%d_%d_l" % (row, i), "ruff" if i == 0 else "coat", "chest" if row < 2 else "body", [[px, py, z0 + .6, .55, .10], [px + nx * .42, py + ny * .42 - .1, z0 - 1.0, .82, .12], [px + nx * .55, py + ny * .55 - .3, z0 - 2.4, .55, .09], [px + nx * .4, py + ny * .4 - .4, z0 - 3.0, .12, .05]], up=[r(nx, 2), r(ny, 2), 0])
    k.tint("deep", .45, ["scale*"], spots={"scale": .8, "min": .56, "seed": 12, "stretch": [.6, .6, 2]})
    for i in range(5):                                    # feathered to the shank, ragged there
        a = math.radians(-120 + 60 * i)
        lx, lz = 2.1 + math.sin(a) * 1.05, -.8 + math.cos(a) * 1.7
        k.tube("breech%d_l" % i, "coat", "hind_l1", [[lx, 9.4, lz, .6, .22], [lx + math.sin(a) * .15, 7.6, lz + math.cos(a) * .1 - .4, .62, .20], [lx, 5.7 - .8 * (i % 2), lz - 1.1, .10, .06]], up=[r(math.sin(a), 2), 0, r(math.cos(a), 2)])
    k.tint("ruff_deep", .7, ["ruff*"], spots={"scale": .7, "min": .56, "seed": 9, "stretch": [.5, 1.6, .5]})
    k.tint("light", .55, ["torso"], y=[0, 13.4], soft=1.4)
    k.tint("deep", .5, ["torso"], y=[16.4, 99], spots={"scale": 1.0, "max": .30, "min": -1, "kind": "cells", "seed": 6})
    # what she took: a strip of somebody's red-bordered cloth knotted at one shank
    k.mat("cloth", "cloth")
    k.colors.update({"cloth": "#e2dac6", "border": "#8e2f25"})
    q = next(q for q in k.legs if q["name"] == "hind_l")
    x, y, z = q["joints"][-1]
    k.tube("rag", "cloth", "hind_l2", [[x - .2, y + 3.0, z + .1, .85, .85], [x - .2, y + 2.5, z + .1, .85, .85]], mirror=False)
    k.tube("ragend", "cloth", "hind_l2", [[x + .7, y + 2.8, z - .5, .5, .12], [x + 1.2, y + 1.2, z - 1.5, .7, .10], [x + 1.0, y - .2, z - 1.8, .5, .08]], mirror=False)
    k.tint("border", 1, ["ragend"], y=[-9, r(y + .5)])
    for f in ("hind",):                                   # talons as long as her face
        x, _, z = next(q for q in k.legs if q["name"] == "hind_l")["joints"][-1]
        k.parts = [q for q in k.parts if not q["name"].startswith(("hindclaw", "hallux"))]
        for i in range(3):
            cx, dx = x + (-1.25 + 1.25 * i), (-.55 + .55 * i)
            k.tube("hindclaw%d_l" % i, "claw", "hind_l3", [[cx, .85, z + 2.4, .46, .46], [cx + dx * .6, 1.25, z + 3.9, .40, .42], [cx + dx, .80, z + 5.3, .26, .28], [cx + dx * 1.1, .06, z + 5.9, .05, .05]])
        k.tube("hallux_l", "claw", "hind_l3", [[x, .9, z - 1.0, .46, .46], [x, 1.3, z - 2.5, .38, .40], [x, .1, z - 3.9, .05, .05]])
        k.mat("oil", "matte")                             # in her left one an olive bough she has torn off, with what hangs on it
        k.colors.update({"oil": "#5d6a3c", "olive": "#2f2a3a", "bough": "#6d5a42"})
        k.mat("olive", "matte"), k.mat("bough", "matte")
        k.tube("bough", "bough", "hind_l3", [[x - 5.2, 1.3, z + 2.2, .30, .30], [x, .9, z + 3.0, .34, .34], [x + 5.0, 1.2, z + 2.0, .22, .22], [x + 8.0, 1.7, z + .8, .06, .06]], mirror=False)
        for i in range(12):
            t = -4.6 + i * 1.08
            up2 = 1 if i % 2 else -1
            k.tube("oleaf%d" % i, "oil", "hind_l3", [[x + t, 1.1, z + 2.5, .10, .06], [x + t + .7, 1.7 + .3 * (i % 3), z + 2.5 + 1.0 * up2, .42, .06], [x + t + 1.3, 1.4 + .4 * (i % 3), z + 2.5 + 2.1 * up2, .05, .04]], up=[0, 1, .2], two_sided=True, mirror=False)
            if i % 4 == 1:
                k.block("olive%d" % i, "olive", "hind_l3", [x + t, 1.1, z + 2.5 - .7 * up2], (.30, .36, .30), c=.15, mirror=False)
    wings(k, [2.5, 17.6, 4.4], 9.4, 11.0, [22, 23, 19, 14], [2.2, 13.4, -6.0], "feather", bone_mat="covert", thick=.62, fold=(104, -34, 116))
    beast_clips(k, ("stoop", "bite"), fly=True, rest_curl=.4)
    # she runs as a vulture does, by leaps, both wings half open; and it is by the wings that one sees her coming
    show, up, down = k.wing["show"], k.wing["up"], k.wing["down"]
    run = k.clips["run"]
    run["pose"] = {b: v for b, v in run["pose"].items() if not b.startswith("wing")}
    run["pose"].update(show)
    run["pose"] = mix(run["pose"], {"body": [-4, 0, 0], "neck1": [16, 0, 0], "neck2": [4, 0, 0], "head": [-14, 0, 0]})
    # stalking: the neck bent down and then out, the face below her own shoulders and level, and it does not move while she does
    walk = k.clips["walk"]
    walk["pose"] = mix(walk["pose"], {"body": [6, 0, 0, 0, -1.6, 0], "neck1": [44, 0, 0], "neck2": [-18, 0, 0], "head": [-32, 0, 0]})
    walk["osc"] = [o for o in walk["osc"] if o.get("bone") not in ("neck1", "head")] + [{"bone": "neck2", "ch": "ry", "amp": 5}, {"bone": "head", "ch": "ry", "amp": -5}]
    run["legs"]["contact"] = {"hind_l": 0, "hind_r": .16}
    run["legs"]["duty"] = .30
    run["osc"] = [o for o in run["osc"] if not (o.get("bone") == "body" and o["ch"] in ("rz", "ry", "y"))] + [{"bone": "body", "ch": "y", "amp": -2.4, "k": 1, "at": .15}, {"bone": "body", "ch": "rx", "amp": 5, "k": 1, "at": .3}]
    for w, v in (("wing0", 16), ("wing1", 7)):
        run["osc"] += [{"bone": w + "_l", "ch": "rz", "amp": v, "at": .65}, {"bone": w + "_r", "ch": "rz", "amp": -v, "at": .65}]
    # who comes near is shown the wings, and under them the face, low, and it alone does not move
    low = mix(k.clips["walk"]["pose"], {"neck1": [4, 0, 0]})
    low = {b: v for b, v in low.items() if not b.startswith("wing")}
    low.update(up)
    k.clips["threat"] = {"cycle_s": 1.9, "pose": low, "osc": [{"bone": "wing0_l", "ch": "rz", "amp": 7}, {"bone": "wing0_r", "ch": "rz", "amp": -7}, {"bone": "wing1_l", "ch": "rz", "amp": 5, "at": .15}, {"bone": "wing1_r", "ch": "rz", "amp": -5, "at": .15}, {"bone": "chest", "ch": "rx", "amp": 1.6, "k": 2}]}
    # she listens with her head on one side, further than a neck should go
    k.clips["stand"]["osc"] += [{"bone": "head", "ch": "rz", "amp": 13, "at": .1}, {"bone": "neck2", "ch": "ry", "amp": 8, "at": .35}]
    n = k.clips["notice"]["keys"]
    n[1]["pose"] = mix(n[1]["pose"], {"head": [0, 0, 34]})
    n[2]["pose"] = {b: v for b, v in n[2]["pose"].items() if not b.startswith("wing")}
    n[2]["pose"].update(up)
    # asleep she lays her neck back between her shoulders and her face on her own back, looking behind her
    k.extra["tucked"] = {"neck1": [-30, 84, 0], "neck2": [0, 78, 0], "head": [10, 14, 0]}
    k.look = {"rim": .3, "eye_shine": .8}
    return k


# ------------------------------------------------------------------ cactus scrub: a whirl of grit

@monster
def dust_devil():
    """Not a person of wind (wind_elemental): a spout of grit, thin at the foot and torn open at the top, with what it has picked up going round in it.
    One of the things is a steer's skull, and when it means somebody the skull stops going round."""
    H = 52.0
    k = Kit("dust_devil", "A dust devil of the cactus scrub: a spout of red grit taller than a door, thin where it stands and torn open at the top, leaning as it walks. In it go round a tumbleweed, thorns, a hat, a boot and a steer's skull, and when it means you the skull stops going round. Looks: red, pale, ash.", .25)
    k.colors.update({"grit": "#b8794a", "grit_deep": "#7f4a2a", "grit_pale": "#dcae7c", "pale": "#dcae7c", "stone": "#6f5442", "stone_deep": "#463327", "bone": "#d9cba9", "bone_deep": "#94815c", "horn": "#5a4a38", "void": "#1c1310", "weed": "#a08a4e", "weed_deep": "#64542b", "felt": "#4a3527", "band": "#8e3a26", "hide": "#5a3a26", "thorn": "#7d8a4a"})
    for m, kd in (("grit", "coat"), ("pale", "coat"), ("stone", "matte"), ("bone", "matte"), ("horn", "matte"), ("void", "matte"), ("weed", "matte"), ("felt", "leather"), ("hide", "leather"), ("thorn", "matte")):
        k.mat(m, kd)
    rng = random.Random(11)
    k.u, k.geo = 1.6, {}
    k.bone("body", [0, 1, 0])
    N = 5
    ys = [1.0, 11.0, 21.0, 31.0, 41.0, H]
    rad = lambda y: 1.5 + 11.0 * (max(0.0, y) / H) ** 1.75      # noqa: E731
    prev = "body"
    segs = []
    for i in range(N):
        s = "seg%d" % i
        k.bone(s, [0, ys[i], 0], prev)
        k.bone("whirl%d" % i, [0, ys[i], 0], s)
        k.bone("drift%d" % i, [0, ys[i], 0], s)               # what it carries goes round more slowly than the grit
        prev = s
        segs.append(s)
    k.bone("head", [0, 34, 0], "seg3")
    k.bone("stir", [0, .5, 0], "body")                        # the ground round its foot: it does not lean when the rest does

    def ribbon(name, bone, y0, y1, turns, w, at, out=1.0, n=16):
        k.tube(name, "grit", bone, [[math.sin(at + turns * math.tau * i / n) * rad(lerp(y0, y1, i / n)) * out, lerp(y0, y1, i / n), math.cos(at + turns * math.tau * i / n) * rad(lerp(y0, y1, i / n)) * out, .14 if 0 < i < n else .05, w * (.55 + .45 * math.sin(math.pi * i / n)) if 0 < i < n else .06] for i in range(n + 1)], up=[0, 1, 0], two_sided=True)
    for i in range(N):
        b, y0, y1 = "whirl%d" % i, ys[i], ys[i + 1]
        m = 2 + (i > 1) + (i > 3)
        for j in range(m):                                    # two sheets, one within the other, that do not end where the next begins
            ribbon("sheet%d_%d" % (i, j), b, y0 - 3.0, y1 + 3.5, .62 + .05 * i, 1.15 + .30 * i, math.tau * j / m + i * .9)
            ribbon("veil%d_%d" % (i, j), b, y0 - 2.0, y1 + 2.5, .5 + .05 * i, .75 + .16 * i, math.tau * (j + .5) / m + i * .9, out=1.24)
        if i < 4:
            ribbon("core%d" % i, b, y0 - 1.5, y1 + 2.0, 1.1, 1.2, i * 1.7, out=.5)
        for j in range(24 + 9 * i):                           # grit and gravel, the most of it outside, the finest farthest out
            q = rng.uniform(0, 1)
            a = rng.uniform(0, math.tau)
            far = rng.uniform(0, 1) ** 1.6
            rr = rad(lerp(y0, y1, q)) * lerp(.9, 1.75, far) + .5 * far
            s = lerp(.30, .09, far) * rng.uniform(.8, 1.2)
            k.block("chip%d_%d" % (i, j), ("stone", "grit", "grit", "pale")[j % 4], b, [math.sin(a) * rr, lerp(y0, y1, q), math.cos(a) * rr], (s, s * .8, s), rot=[rng.uniform(-60, 60), rng.uniform(0, 180), rng.uniform(-60, 60)])
    for i in range(7):                                        # torn off at the top
        a = math.tau * i / 7
        R = rad(H)
        k.tube("torn%d" % i, "grit", "whirl4", [[math.sin(a) * R * .9, H - 2.0, math.cos(a) * R * .9, .12, 1.5], [math.sin(a + .5) * R * 1.15, H + 1.6 + (i % 3), math.cos(a + .5) * R * 1.15, .10, 1.1], [math.sin(a + 1.0) * R * 1.5, H + 2.4 + 1.6 * (i % 3), math.cos(a + 1.0) * R * 1.5, .04, .08]], up=[0, 1, 0], two_sided=True)
    for i in range(9):                                        # the ground stirred round where it stands: low arms of dust, wound outward
        a, R = math.tau * i / 9, 9.5 + 3.0 * (i % 3)
        k.tube("skirt%d" % i, "grit" if i % 2 else "pale", "stir", [[math.sin(a + t * 1.5) * lerp(1.6, R, t), .35 + 1.5 * math.sin(math.pi * t) * (1.2 - .3 * (i % 3)), math.cos(a + t * 1.5) * lerp(1.6, R, t), lerp(.5, .9, t) if t < 1 else .06, .16 if t < 1 else .05] for t in (0, .25, .5, .75, 1)], up=[0, 1, 0], two_sided=True)
    for i in range(34):                                       # and what is too heavy to rise and only hops
        a, R = rng.uniform(0, math.tau), rng.uniform(2.0, 12.0)
        s = rng.uniform(.10, .30)
        k.block("hop%d" % i, "stone" if i % 3 else "grit", "stir", [math.sin(a) * R, .3 + rng.uniform(0, 1) ** 2 * 2.4, math.cos(a) * R], (s, s * .8, s), rot=[rng.uniform(-60, 60), rng.uniform(0, 180), 0])
    for y0, y1, much in ((-4, 4, .62), (4, 12, .44), (12, 34, .34), (34, 44, .46), (44, 50, .60), (50, 70, .74)):      # one sees through it, most of all at the foot and where it thins into the air
        k.cut(["sheet*", "core*", "torn*"], y=[y0, y1], chance=much)
        k.cut(["veil*"], y=[y0, y1], chance=min(.86, much + .26))
    k.cut(["skirt*"], chance=.60)
    k.tint("grit_pale", .6, ["sheet*", "torn*"], spots={"scale": 1.5, "min": .56, "seed": 4, "stretch": [2.2, .5, 2.2]})
    k.tint("grit_deep", .75, ["sheet*", "core*", "skirt*"], spots={"scale": 1.2, "min": .58, "seed": 8, "stretch": [2.2, .5, 2.2]})
    k.tint("grit_deep", .5, ["core*"])
    k.tint("stone_deep", .6, ["chip*"], spots={"scale": .5, "min": .5, "seed": 2})
    # the steer's skull: it rides at a man's height, in front
    sy, sz = 34.0, rad(34) + 1.0
    k.along("skull", "bone", "head", [(sz - 1.6, 0, sy + 1.0, 1.7, 1.35), (sz - .2, 0, sy + 1.0, 2.15, 1.6), (sz + 1.2, 0, sy + .5, 1.75, 1.45), (sz + 3.0, 0, sy - .6, 1.05, 1.05), (sz + 5.0, 0, sy - 1.8, .85, .75), (sz + 5.8, 0, sy - 2.2, .95, .5)], c=.45)
    k.block("orbit_l", "void", "head", [1.52, sy + .75, sz + 1.0], (.55, .62, .75), rot=[14, 26, 0], c=.2)
    k.block("nares_l", "void", "head", [.38, sy - 1.55, sz + 5.45], (.26, .30, .55), rot=[24, 8, 0], c=.1)
    k.tube("horn_l", "horn", "head", [[1.6, sy + 1.9, sz - .3, .62, .62], [4.4, sy + 2.3, sz - .1, .55, .55], [6.6, sy + 3.6, sz + .7, .38, .38], [7.4, sy + 5.6, sz + 1.3, .06, .06]])
    k.tint("bone_deep", .7, ["skull"], spots={"scale": .7, "min": .57, "seed": 6, "stretch": [.6, .6, 2]})
    k.tint("void", .8, ["skull"], z=[r(sz + 4.6), 99], y=[-9, r(sy - 2.45)])
    k.tint("bone", .8, ["horn_*"], ax=[0, 2.4])
    # a tumbleweed, a hat, a boot, a prickly-pear pad: each its own way round
    def at(i, y, a, out=1.0):
        return [math.sin(a) * rad(y) * out, y, math.cos(a) * rad(y) * out]
    x, y, z = at(2, 25.0, 2.5, 1.12)
    for i in range(11):
        a, b2 = rng.uniform(0, math.tau), rng.uniform(-1.1, 1.1)
        p = [[x + math.cos(a + t) * math.cos(b2) * R, y + math.sin(b2) * R + t * .3, z + math.sin(a + t) * math.cos(b2) * R, .13, .13] for t, R in ((0, 2.7), (.7, 2.9), (1.4, 2.7), (2.1, 2.9), (2.8, 2.5))]
        k.tube("weed%d" % i, "weed" if i % 3 else "thorn", "drift2", p)
    k.tint("weed_deep", .7, ["weed*"], spots={"scale": .6, "min": .5, "seed": 3})
    x, y, z = at(4, 45.0, 4.0, .95)
    k.slices("hatbrim", "felt", "drift4", [(y + .15, x, z, 2.9, 3.4), (y - .15, x, z, 2.9, 3.4)], c=1.2, rot=[18, 20, -24])
    k.slices("hatcrown", "felt", "drift4", [(y + 2.0, x + .6, z + .4, 1.0, 1.35), (y + 1.4, x + .5, z + .3, 1.35, 1.7), (y + .1, x, z, 1.45, 1.85)], c=.7)
    k.colors["felt_deep"] = "#2c1f17"
    k.tint("band", 1, ["hatcrown"], y=[r(y + .1), r(y + .65)])
    x, y, z = at(1, 16.0, 1.2, 1.35)
    k.slices("bootleg", "hide", "drift1", [(y + 2.4, x, z, .95, .95), (y, x, z, .8, .85), (y - .8, x, z, .85, .95)], c=.4)
    k.along("bootfoot", "hide", "drift1", [(z - .95, x, y - 1.1, .75, .6), (z + 1.0, x, y - 1.2, .8, .55), (z + 2.5, x, y - 1.4, .5, .32)], c=.25)
    x, y, z = at(3, 37.0, 3.3, 1.1)
    k.slices("pad", "thorn", "drift3", [(y + 2.2, x, z, .9, .35), (y + 1.2, x, z, 1.55, .5), (y - .4, x, z, 1.5, .5), (y - 1.6, x, z, .6, .35)], c=.5)
    for i in range(6):
        k.tube("spine%d" % i, "bone", "drift3", [[x + rng.uniform(-1, 1), y + rng.uniform(-1, 1.6), z + .4, .07, .07], [x + rng.uniform(-1.4, 1.4), y + rng.uniform(-1.2, 2.0), z + 1.6, .02, .02]])
    k.coats = {"red": {}, "pale": {"colors": {"grit": "#cdb48a", "grit_deep": "#93794f", "grit_pale": "#ecdcb8", "pale": "#ecdcb8", "stone": "#8a7a60", "stone_deep": "#5d503d"}}, "ash": {"colors": {"grit": "#7d7670", "grit_deep": "#4c4743", "grit_pale": "#aca59c", "pale": "#aca59c", "stone": "#4a4440", "stone_deep": "#2c2826", "weed": "#5b5140", "felt": "#26211e"}}}
    k.life = {"body": "body", "head": "head"}
    k.hovers = True
    k.unsettled = True

    def bent(*leans, **more):
        """Each joint leans by its own; (x, z) degrees."""
        p = {"seg%d" % i: [v[0], 0, v[1]] for i, v in enumerate(leans)}
        p.update(more)
        return p

    def round_(p, a, skull=0.0):
        """Everything in it turned by `a` degrees, the skull by `skull`."""
        p = dict(p)
        for i in range(N):
            p["whirl%d" % i] = [0, r(a * (1.0 + .0 * i)), 0]
            p["drift%d" % i] = [0, r(a * (.5 if i % 2 else 1.0)), 0]
        p["stir"] = [0, r(a), 0]
        p["head"] = [0, r(skull), 0]
        return p

    def whirls(name, pose, turns, cycle, sway, **kw):
        """A loop: the grit goes round `turns` times in it, what it carries once, and the whole of it writhes."""
        osc = [{"bone": "seg%d" % i, "ch": "rz", "amp": sway * (1.0 + .25 * i), "at": r(.13 * i)} for i in range(N)] + [{"bone": "seg%d" % i, "ch": "rx", "amp": sway * (1.0 + .25 * i), "at": r(.13 * i + .25)} for i in range(N)]
        keys = []
        for i in range(9):
            p = dict(pose)
            for j in range(N):
                p["whirl%d" % j] = [0, r(360 * (turns + (j < 2)) * i / 8), 0]
                p["drift%d" % j] = [0, r(360 * i / 8), 0]
            p["stir"] = [0, r(360 * i / 8), 0]
            p["head"] = [0, r(360 * i / 8), 0]
            keys.append({"t": i / 8, "pose": p})
        k.clips[name] = dict({"cycle_s": cycle, "even": True, "keys": keys, "osc": osc}, **kw)
    lean = bent((5, 0), (4, 0), (3, 0), (-3, 0), (-6, 0))
    whirls("stand", {}, 3, 3.2, 3.0)
    whirls("feed", bent((0, 4), (0, 3), (0, 0), (0, -5), (0, -6)), 3, 3.4, 4.5)
    whirls("walk", lean, 3, 2.4, 4.0, stride=3.4)
    whirls("threat", bent((-4, 0), (-3, 0), (2, 0), (5, 0), (7, 0)), 4, 2.2, 1.6)      # it means him: the skull has stopped going round
    for q in k.clips["threat"]["keys"]:
        q["pose"]["head"] = [0, 0, 0]
    whirls("run", bent((13, 0), (8, 0), (4, 0), (-7, 0), (-14, 0)), 3, 1.7, 5.0, stride=6.4)
    low = {"seg1": [0, 0, 0, 0, -8.4, 0], "seg2": [0, 0, 0, 0, -8.6, 0], "seg3": [0, 0, 0, 0, -8.4, 0], "seg4": [0, 0, 0, 0, -8.2, 0]}
    whirls("rest", mix(low, {"head": [0, 0, 0]}), 1, 6.0, .8)
    tall = {"seg%d" % i: [0, 0, 0, 0, 2.2, 0] for i in range(1, N)}
    squat = {"seg%d" % i: [0, 0, 0, 0, -4.6, 0] for i in range(1, N)}
    stood = round_({}, 0)
    k.once("notice", [(0, stood), (.35, round_(mix(squat, bent((0, 0), (0, 0), (0, 0), (0, 0), (0, 0))), 180, 0)), (.7, round_(mix(tall, bent((-3, 0), (-3, 0), (-2, 0), (2, 0), (6, 0))), 420, 0)), (1, round_({}, 540, 0))], 1.1)
    # first: it draws itself up thin and tall, leans away with the skull fixed on him, and comes down like a whip
    back = mix(tall, bent((-10, 0), (-9, 0), (-8, 0), (-4, 0), (8, 0)))
    k.once("rear", [(0, stood), (.6, round_(back, 330, 0)), (1, round_(mix(back, bent((-1.5, 0), (-1, 0), (-1, 0))), 540, 0))], .6)
    over = bent((22, 0), (22, 0), (20, 0), (18, 0), (14, 0))
    k.once("strike", [(0, round_(mix(back, bent((-1.5, 0), (-1, 0), (-1, 0))), 180, 0)), (LAND, round_(over, 360, 0)), (.72, round_(mix(over, {"seg1": [3, 0, 0], "seg2": [3, 0, 0]}), 420, 0)), (1, round_({}, 540, 0))], .5)
    # second: it sinks into itself, wide and low, then tips over nearly flat and goes once all the way round
    sunk = mix(low, bent((0, 0), (0, 5), (0, -5), (0, 5), (0, -4)), {"seg1": [0, 0, 0, 0, 1.0, 0]})
    k.once("rear2", [(0, stood), (.6, round_(sunk, 400, 0)), (1, round_(mix(sunk, {"seg1": [0, 0, 0, 0, -.6, 0]}), 700, 0))], .7)
    flat = lambda a: mix(bent((34, 0), (20, 0), (14, 0), (6, 0), (-4, 0)), {"body": [0, a, 0]})      # noqa: E731  low, and once all the way round
    k.once("strike2", [(0, round_(mix(sunk, {"seg1": [0, 0, 0, 0, -.6, 0]}), 340, 0)), (.25, round_(flat(-150), 480, 0)), (LAND, round_(flat(20), 640, 0)), (.78, round_(flat(170), 800, 0)), (1, round_({"body": [0, 360, 0]}, 1080, 0))], .6)
    k.once("hurt", [(0, stood), (.35, round_(bent((-6, 5), (-9, 9), (-6, 10), (6, -6), (12, -12)), 60, 24)), (1, round_({}, 180, 0))], .34)
    # and when it is done it only stops: what it carried comes down, the grit after it
    fall = {"seg%d" % i: [0, 0, 0, 0, -9.4, 0] for i in range(1, N)}
    k.once("dead", [(0, stood), (.18, round_(mix(tall, bent((0, 6), (0, -9), (0, 8), (0, 12), (0, -16))), 90, 0)), (.55, round_(mix(fall, {"head": [30, 0, 14, 0, -3, 0]}), 260, 0)), (.75, round_(mix(fall, {"body": [0, 0, 0, 0, -8, 0], "head": [0, 0, 0]}), 300, 0)), (1, round_(mix(fall, {"body": [0, 0, 0, 0, -26, 0]}), 320, 0))], 1.6)
    k.sinks = True
    k.look = {"rim": .4}
    return k


# ------------------------------------------------------------------ cactus scrub: the garden that gets up

@monster
def giant_scorpion():
    """By day she lies in the ground with a cactus patch growing out of her; at night the patch gets up. Ridged plates as heavy as slates, one
    claw a crusher and one a pair of shears, and a tail as thick as a man's thigh. The young ride where the garden leaves room."""
    k = Kit("giant_scorpion", "A great scorpion of the cactus scrub, longer than a cart. She has lain so long in the ground that a garden grows on her back, prickly pear, barrel cactus and all; one claw is a crusher, the other a pair of shears. In the moon her seams glow the blue of old glass. Looks: garden, brood, old.", .2, .92)
    k.colors.update(dict(shell="#5a3524", shell_deep="#2c1811", light="#8d5b3a", belly="#a5825a", seam="#58b8a6", leg="#8a6038", leg_deep="#4e311d", claw="#43241a", sting="#17100d", eye="#0b0808", eye_lit="#b9e6d8", pupil="#050404",
                         sand="#bd9263", sand_deep="#8a643f", cactus="#5c7a45", cactus_deep="#35502f", cactus_light="#8fa860", spine="#e6dcb4", fruit="#b03a3a", bloom="#e8b33c", young="#d9cda9", young_deep="#a8946a"))
    for m, kd in (("shell", "coat"), ("belly", "matte"), ("leg", "coat"), ("claw", "coat"), ("sting", "metal"), ("sand", "matte"), ("cactus", "matte"), ("spine", "matte"), ("fruit", "matte"), ("bloom", "matte"), ("young", "matte")):
        k.mat(m, kd)
    k.mat("eye", "eye", grain=0, top=0, under=0, edge=0)
    glow(k, "seam")
    k.u, k.geo = 1.0, {}
    HY = 5.6
    k.bone("body", [0, HY, 3.0])
    k.bone("belly", [0, HY, -1.0], "body")
    k.bone("belly2", [0, HY, -8.0], "belly")
    T = [(6.0, -14.0), (6.6, -20.4), (6.6, -26.8), (6.4, -33.0), (6.2, -38.8)]
    for i, q in enumerate(T):
        k.bone("tail%d" % i, [0, *q], "tail%d" % (i - 1) if i else "belly2")
    k.bone("arm_l", [4.0, 5.2, 11.0], "body", True)
    k.bone("fore_l", [9.6, 6.0, 13.6], "arm_l", True)
    k.bone("claw_l", [8.8, 5.6, 21.4], "fore_l", True)
    k.bone("nip_l", [11.2, 5.6, 28.0], "claw_l")
    k.bone("nip_r", [-11.6, 5.6, 29.0], "claw_r")
    k.bone("chel_l", [1.3, 4.8, 12.0], "body", True)
    # the shield over the head, notched in front, and seven plates like slates, each a little over the next
    k.along("shield", "shell", "body", [(-.6, 0, 5.8, 5.7, 2.5, {"top": .72}), (4.0, 0, 6.0, 5.6, 2.7, {"top": .66}), (8.6, 0, 5.8, 4.6, 2.3, {"top": .62}), (12.4, 0, 5.3, 3.2, 1.5, {"top": .7})], c=.9)
    k.along("lobe_l", "shell", "body", [(10.6, 1.7, 5.7, 1.5, 1.5), (13.6, 1.9, 5.2, 1.1, .9)], c=.5)
    k.along("hump", "shell", "body", [(3.4, 0, 8.2, .8, .7), (5.0, 0, 8.6, 1.3, .9), (6.8, 0, 8.0, .7, .5)], c=.4)
    k.block("eye_l", "eye", "body", [.95, 8.7, 5.4], (.42, .42, .5), c=.2)
    for i in range(3):
        k.block("side%d_l" % i, "eye", "body", [2.9 - i * .32, 6.7 - i * .08, 11.0 + i * .75], (.24, .24, .26), c=.1)
    k.along("under", "belly", "body", [(-1.0, 0, 3.9, 4.6, 1.1), (6.0, 0, 3.7, 4.2, 1.2), (11.4, 0, 3.9, 2.6, 1.0)], c=.6)
    k.along("under2", "belly", "belly", [(-9.0, 0, 3.9, 4.8, 1.1), (-.8, 0, 3.8, 4.9, 1.2)], c=.6)
    P = [(-.8, 6.2), (-3.1, 6.7), (-5.5, 6.9), (-7.9, 6.7), (-10.2, 5.9), (-12.4, 4.7)]
    rng = random.Random(41)
    for i, (z, w) in enumerate(P):
        b = "belly" if i < 3 else "belly2"
        y = 5.7 + .25 * math.sin((i + 1) / 7 * math.pi)
        k.along("plate%d" % i, "shell", b, [(z - 2.75, 0, y + .32, w, 2.75 - .1 * i, {"top": .70}), (z - 1.2, 0, y + .1, w * 1.0, 2.62 - .1 * i, {"top": .70}), (z + .4, 0, y - .1, w * .92, 2.2 - .1 * i, {"top": .70})], c=.7)
        k.along("glint%d" % i, "seam", b, [(z - 3.05, 0, y - .15, w * .90, 2.3 - .1 * i, {"top": .70}), (z - 2.2, 0, y - .15, w * .90, 2.3 - .1 * i, {"top": .70})], c=.6)
        for x in (.22, .56):                                         # the keels: worn knobs in rows
            for j in range(3):
                q = .26 - .05 * j
                k.block("knob%d%d%d_l" % (i, int(x * 100), j), "shell", b, [w * x, y + (2.72 - .1 * i) * (1.0 - .16 * (x > .3)), z - 2.4 + j * .95], (q, q * 1.2, .34), c=.12)
        k.tube("tooth%d_l" % i, "shell", b, [[w * .90, y - .5, z - 1.7, .55, .8], [w * 1.12, y - .8, z - 3.4, .05, .1]])
    # the tail: five ringed joints with saw keels, a swollen bulb with bristles, the sting
    for i in range(5):
        (y, z), (y1, z1) = T[i], (T[i + 1] if i < 4 else (6.0, -43.4))
        w = (2.35, 2.2, 2.1, 2.0, 1.8)[i]
        if i < 4:
            k.tube("ring%d" % i, "shell", "tail%d" % i, [[0, y, z + .9, w * .62, w * .62], [0, y, z - .2, w * .84, w * .88], [0, (y + y1) / 2 + .1, (z + z1) / 2 - .6, w, w * 1.08], [0, y1, z1 + .5, w * .84, w * .9]])
            k.tube("gleam%d" % i, "seam", "tail%d" % i, [[0, y, z + 1.0, w * .74, w * .76], [0, y, z + .3, w * .74, w * .76]])
            for j in range(4):
                a = (j + .6) / 4
                k.block("saw%d%d_l" % (i, j), "shell", "tail%d" % i, [w * .52, lerp(y, y1, a) + w * (.80 + .22 * math.sin(a * 3.1)), lerp(z, z1, a)], (.24, .42, .5), rot=[24, 0, 0], c=.1, taper=.5)
        else:
            k.tube("bulb", "claw", "tail4", [[0, y, z + .8, 1.1, 1.1], [0, y - .3, z - 1.8, 2.3, 2.5], [0, y - .2, z - 4.2, 1.8, 2.0], [0, y + .5, z - 6.0, .9, 1.0]])
            k.tube("sting", "sting", "tail4", [[0, y + .5, z - 5.7, .85, .9], [0, y + 1.8, z - 8.2, .55, .6], [0, y + 4.0, z - 9.6, .28, .3], [0, y + 6.0, z - 9.5, .03, .03]])
            for j in range(9):
                a = j * 2.4
                k.tube("hair%d" % j, "spine", "tail4", [[1.7 * math.cos(a), y - .3 + 1.9 * math.sin(a), z - 1.0 - j * .4, .07, .07], [3.2 * math.cos(a), y - .3 + 3.5 * math.sin(a), z - 2.2 - j * .4, .02, .02]])
    # the arms; the left claw is a crusher, the right one shears
    k.tube("arma_l", "claw", "arm_l", [[3.4, 5.0, 10.2, 1.2, 1.2], [6.6, 5.6, 11.6, 1.5, 1.6], [9.8, 6.0, 13.8, 1.3, 1.3]])
    k.tube("armb_l", "claw", "fore_l", [[9.6, 6.0, 13.2, 1.2, 1.3], [10.2, 6.2, 17.0, 1.9, 2.0], [8.8, 5.7, 21.4, 1.1, 1.1]])
    for j in range(3):
        k.tube("spur%d_l" % j, "claw", "fore_l", [[8.6, 6.2, 14.6 + j * 2.0, .5, .5], [7.2, 6.6, 15.4 + j * 2.0, .05, .05]])
    k.along("palm_l", "claw", "claw_l", [(20.8, 8.8, 5.6, 1.2, 1.2), (22.2, 9.3, 5.7, 2.7, 2.2), (24.4, 9.8, 5.8, 3.7, 2.9), (26.8, 10.0, 5.7, 3.8, 2.9), (28.8, 10.0, 5.6, 3.0, 2.2)], c=1.3, mirror=False)
    k.along("fing_l", "claw", "claw_l", [(27.6, 7.9, 5.6, 1.6, 1.8), (30.0, 7.3, 5.6, 1.4, 1.6), (32.4, 7.5, 5.6, 1.0, 1.2), (34.6, 8.6, 5.6, .15, .25)], c=.6, mirror=False)
    k.along("nip_l", "claw", "nip_l", [(27.2, 11.6, 5.6, 1.5, 1.7), (29.8, 12.6, 5.6, 1.3, 1.5), (32.6, 11.9, 5.6, .9, 1.1), (35.2, 9.7, 5.6, .15, .25)], c=.6, mirror=False)
    for j in range(3):
        k.block("grind%da_l" % j, "sting", "claw_l", [8.45, 5.6, 29.2 + j * 1.6], (.42, .8, .5), c=.15, mirror=False)
        k.block("grind%db_l" % j, "sting", "nip_l", [10.9, 5.6, 29.4 + j * 1.6], (.42, .8, .5), c=.15, mirror=False)
    k.along("palm_r", "claw", "claw_r", [(20.8, -8.8, 5.6, 1.1, 1.1), (22.4, -9.3, 5.7, 1.9, 1.7), (25.2, -9.9, 5.7, 2.3, 1.9), (29.4, -10.4, 5.6, 1.9, 1.5)], c=.8)
    k.along("fing_r", "claw", "claw_r", [(28.6, -9.4, 5.6, .95, 1.1), (32.0, -8.7, 5.6, .8, .9), (36.0, -8.8, 5.6, .55, .65), (39.8, -10.0, 5.6, .06, .12)], c=.4)
    k.along("nip_r", "claw", "nip_r", [(28.4, -11.5, 5.6, .95, 1.1), (32.0, -12.5, 5.6, .8, .85), (36.0, -12.2, 5.6, .5, .6), (40.0, -10.6, 5.6, .06, .12)], c=.4)
    for j in range(6):                                              # the shears are toothed
        k.block("bite%da_r" % j, "sting", "claw_r", [-9.35 - (.0, -.1, -.15, -.12, .0, .2)[j], 5.6, 30.6 + j * 1.35], (.3, .5, .4), c=.1, taper=.5)
        k.block("bite%db_r" % j, "sting", "nip_r", [-11.7 - (.1, .2, .15, .0, -.2, -.5)[j], 5.6, 30.6 + j * 1.35], (.3, .5, .4), c=.1, taper=.5)
    for j in range(10):                                             # and the crusher knobbed on top
        k.block("wart%d" % j, "claw", "claw_l", [8.1 + (j * 1.37) % 4.0, 8.25 - .25 * abs((j * 1.37) % 4.0 - 1.9), 22.8 + j * .56], (.32, .42, .36), c=.12, taper=.7)
    k.tube("chel_l", "claw", "chel_l", [[1.3, 4.9, 11.6, 1.0, .9], [1.3, 4.7, 14.2, .8, .7], [.8, 4.4, 15.6, .1, .2]])
    # eight legs, high-kneed
    k.gait = {}
    REST = {}
    for n, x, z, h, R, ph in (("la", 4.2, 9.4, 52, 13.0, 0), ("lb", 4.8, 6.2, 80, 14.0, .5), ("lc", 5.0, 3.0, 106, 15.2, .25), ("ld", 4.8, .2, 134, 17.0, .75)):
        a = math.radians(h)
        dx, dz = math.sin(a), math.cos(a)
        Q = lambda t, y: [x + dx * R * t, y, z + dz * R * t]                                       # noqa: E731
        k.leg(n + "_l", "body", [Q(0, 4.8), Q(.36, 9.6), Q(.72, 4.2), Q(.97, .3), Q(1, 0)], [16, -44, -22], .05, axis=[r(-dz, 2), 0, r(dx, 2)])
        k.tube(n + "h_l", "claw", n + "_l0", [Q(-.05, 4.6) + [1.0, 1.15], Q(.07, 5.9) + [.95, 1.1]])
        k.tube(n + "a_l", "leg", n + "_l0", [Q(.05, 5.5) + [.62, .8], Q(.20, 7.9) + [.8, 1.15], Q(.32, 9.2) + [.66, .85], Q(.385, 9.8) + [.44, .52]])
        k.tube(n + "b_l", "leg", n + "_l1", [Q(.335, 9.9) + [.5, .58], Q(.44, 8.7) + [.62, .74], Q(.60, 6.4) + [.5, .6], Q(.735, 4.0) + [.3, .34]])
        k.tube(n + "c_l", "leg", n + "_l2", [Q(.70, 4.5) + [.36, .4], Q(.80, 2.9) + [.32, .35], Q(.93, 1.0) + [.2, .22], Q(1.0, .02) + [.06, .06]])
        for j in range(4):
            for f in (.35, -.35):
                p, q = Q(.42 + j * .08, 8.9 - j * 1.35), Q(.47 + j * .08, 9.7 - j * 1.35)
                k.tube("%sthorn%d%d_l" % (n, j, f > 0), "spine", n + "_l1", [[p[0] - dz * f, p[1], p[2] + dx * f, .08, .08], [q[0] - dz * f * 2.6, q[1], q[2] + dx * f * 2.6, .015, .015]])
        REST[n] = (dx * R, dz * R)
        k.gait[n + "_l"], k.gait[n + "_r"] = ph, (ph + .5) % 1
    # ---- what grows on her: sand in the lee of the plates, and out of it the patch
    k.along("bed", "sand", "belly", [(-7.6, .4, 8.2, 3.6, .7), (-5.0, .3, 8.6, 4.6, .8), (-1.2, -.2, 8.5, 4.3, .7), (1.2, -.4, 8.1, 2.8, .5)], c=.6)

    def pad(n, b, x, y, z, w, h, lean, turn_, fruit=0):
        """One pad of a prickly pear, standing on (x, y, z)."""
        a, t = math.radians(lean), math.radians(turn_)
        up = (math.sin(a) * math.cos(t), math.cos(a), math.sin(a) * math.sin(t))
        at = lambda s: [x + up[0] * h * s, y + up[1] * h * s, z + up[2] * h * s]                      # noqa: E731
        side = [math.cos(t + 1.57) * 1.0, 0, math.sin(t + 1.57)]
        k.tube(n, "cactus", b, [at(0) + [w * .35, w * .16], at(.25) + [w * .85, w * .22], at(.62) + [w, w * .22], at(.9) + [w * .66, w * .18], at(1) + [w * .2, w * .08]], up=[r(up[2] if abs(lean) < 1 else math.cos(t)), 0, r(math.sin(t) if abs(lean) >= 1 else 1)])
        for j in range(7):
            s, c = .2 + .11 * j, (-.6, .5, -.1, .7, -.5, .3, 0)[j]
            p = at(s)
            for f in (1, -1):
                q = [p[0] + side[0] * w * c * .8 + math.cos(t) * f * w * .2, p[1], p[2] + side[2] * w * c * .8 + math.sin(t) * f * w * .2]
                k.tube("%s_n%d%d" % (n, j, f > 0), "spine", b, [q + [.07, .07], [q[0] + math.cos(t) * f * .9, q[1] + .3, q[2] + math.sin(t) * f * .9, .015, .015]])
        for j in range(fruit):
            c = (j - (fruit - 1) / 2) * .75
            p = at(1 - .14 * c * c)
            k.tube("%s_f%d" % (n, j), "fruit", b, [[p[0] + side[0] * w * c * .7, p[1] - .1, p[2] + side[2] * w * c * .7, .28, .28], [p[0] + side[0] * w * c * .85, p[1] + .7, p[2] + side[2] * w * c * .85, .42, .42], [p[0] + side[0] * w * c * .92, p[1] + 1.25, p[2] + side[2] * w * c * .92, .26, .26]])
        return at

    A = pad("pearA", "belly", -.6, 8.3, -4.4, 2.5, 5.0, 12, 60)
    C = pad("pearB", "belly", *A(.93), 2.0, 4.0, -26, 75, 1)
    pad("pearC", "belly", *A(.70), 1.8, 4.0, 52, 40, 3)
    pad("pearG", "belly", *C(.80), 1.4, 2.9, 64, 95, 3)
    B = pad("pearD", "belly", -2.6, 8.4, -6.6, 2.2, 4.6, -22, 20)
    pad("pearE", "belly", *B(.9), 1.8, 4.2, 16, 40, 3)
    pad("pearF", "belly", 4.0, 8.0, -2.0, 1.6, 3.6, 34, 10, 2)
    pad("pearH", "belly2", -3.0, 7.9, -8.8, 1.4, 3.0, -38, 15, 2)

    def barrel(n, b, x, y, z, w, h, bloom=True):
        k.slices(n, "cactus", b, [(y - .5, x, z, w * .7, w * .7), (y + h * .3, x, z, w, w), (y + h * .7, x, z, w * .92, w * .92), (y + h, x, z, w * .45, w * .45)], c=w * .3)
        for j in range(10):
            a = j / 10 * math.tau
            c, s = math.cos(a), math.sin(a)
            k.tube("%s_r%d" % (n, j), "cactus", b, [[x + c * w * .85, y - .2, z + s * w * .85, .22, .3], [x + c * w * 1.06, y + h * .45, z + s * w * 1.06, .24, .34], [x + c * w * .5, y + h * 1.02, z + s * w * .5, .16, .2]])
            for q in range(3):
                e = y + h * (.15 + .3 * q)
                g = w * (1.12, 1.2, .98)[q]
                k.tube("%s_n%d%d" % (n, j, q), "spine", b, [[x + c * g, e, z + s * g, .07, .07], [x + c * (g + .75), e + .35, z + s * (g + .75), .015, .015]])
        if bloom:
            for j in range(5):
                a = j / 5 * math.tau
                k.tube("%s_b%d" % (n, j), "bloom", b, [[x + .2 * math.cos(a), y + h, z + .2 * math.sin(a), .2, .2], [x + .75 * math.cos(a), y + h + .75, z + .75 * math.sin(a), .26, .12]])

    barrel("tubA", "belly", -2.5, 8.3, -2.0, 2.1, 3.5)
    barrel("tubB", "belly2", 2.7, 8.0, -8.6, 1.4, 2.2)
    barrel("tubC", "belly", .8, 8.5, -.6, 1.0, 1.5, False)
    for j in range(11):                                              # dry grass in the cracks
        x, z = rng.uniform(-4.2, 4.2), rng.uniform(-9.4, .6)
        k.tube("grass%d" % j, "spine", "belly2" if z < -6.6 else "belly", [[x, 7.6, z, .1, .1], [x + rng.uniform(-.7, .7), 9.8 + rng.uniform(0, 1), z + rng.uniform(-.7, .7), .07, .07], [x + rng.uniform(-1.8, 1.8), 11.0 + rng.uniform(0, 1.2), z + rng.uniform(-1.8, 1.8), .02, .02]])
    # ---- the young: pale, soft, each a hand long, all facing outward
    for j in range(17):
        a, d = j * 2.399, .55 + 3.5 * math.sqrt((j + .5) / 17)
        x, z = d * math.cos(a) * 1.05, -3.6 + d * math.sin(a) * 1.7
        c, s = math.cos(a), math.sin(a)
        b = "belly2" if z < -6.6 else "belly"
        y = 8.45 - .045 * x * x + (.35 if j % 3 == 0 else 0)
        k.tube("kid%d" % j, "young", b, [[x - c * .9, y, z - s * .9, .22, .2], [x, y + .1, z, .52, .34], [x + c * 1.0, y, z + s * 1.0, .34, .26]])
        k.tube("kidt%d" % j, "young", b, [[x - c * .8, y + .1, z - s * .8, .2, .2], [x - c * 1.5, y + .7, z - s * 1.5, .17, .17], [x - c * 1.2, y + 1.5, z - s * 1.2, .12, .12], [x - c * .6, y + 1.5, z - s * .6, .03, .03]])
        for f in (1, -1):
            k.tube("kidc%d%d" % (j, f > 0), "young", b, [[x + c * .9 - s * f * .2, y, z + s * .9 + c * f * .2, .12, .12], [x + c * 1.4 - s * f * .75, y + .05, z + s * 1.4 + c * f * .75, .12, .12], [x + c * 2.1 - s * f * .5, y + .05, z + s * 2.1 + c * f * .5, .16, .1]])
            k.tube("kidl%d%d" % (j, f > 0), "young", b, [[x - s * f * .3, y, z + c * f * .3, .08, .08], [x - s * f * 1.0, y + .35, z + c * f * 1.0, .06, .06], [x - s * f * 1.3, y - .4, z + c * f * 1.3, .03, .03]])
    # ---- colour
    k.tint("shell_deep", .5, ["plate*", "shield", "ring*"], spots={"scale": .6, "min": .55, "seed": 14})
    k.tint("light", .4, ["plate*", "shield", "ring*", "hump"], n=[0, 1, 0], nmin=.55, spots={"scale": .35, "min": .5, "seed": 31})
    k.tint("light", .7, ["knob*", "saw*", "tooth*"])
    k.tint("sand", .7, ["plate*", "shield"], y=[7.4, 99], spots={"scale": .9, "min": .56, "seed": 6})
    k.tint("shell_deep", .8, ["plate*"], z=[-99, 99], n=[0, 0, -1], nmin=.4)
    k.tint("light", .4, ["palm_*", "arma_*", "armb_*", "fing_*", "nip_*", "wart*"], n=[0, 1, 0], nmin=.45, spots={"scale": .35, "min": .5, "seed": 7})
    k.tint("sting", .75, ["fing_*", "nip_*"], z=[32.5, 99], soft=1.5)
    k.tint("leg_deep", .8, ["l?b_*", "l?c_*"], y=[-9, 3.2], soft=1.2)
    k.tint("leg_deep", .45, ["l?a_*", "l?b_*"], spots={"scale": .3, "min": .54, "seed": 5})
    k.tint("leg_deep", .85, ["l?a_*", "l?b_*"], y=[9.2, 99], soft=.5)
    k.tint("sand_deep", .6, ["bed"], spots={"scale": .5, "min": .52, "seed": 3})
    k.tint("cactus_deep", .7, ["pear*", "tub*"], mats=["cactus"], spots={"scale": .6, "min": .56, "seed": 9})
    k.tint("cactus_light", .6, ["pear*", "tub*"], mats=["cactus"], n=[0, 1, 0], nmin=.4)
    k.tint("young_deep", .6, ["kid*"], spots={"scale": .35, "min": .55, "seed": 2})
    garden = ["bed", "grass*", "tubA*", "tubB*", "tubC*"] + ["pear%s*" % q for q in "ABCDEFGH"]
    k.looks({"garden": {"parts": garden},
             "brood": {"parts": ["kid*"], "colors": {"shell": "#33272a", "shell_deep": "#181214", "light": "#5a484a", "claw": "#241a1d", "leg": "#5d4a41", "leg_deep": "#30241f", "belly": "#7b6656", "seam": "#6fd0d8"}},
             "old": {"parts": ["bed", "tubA*", "pearA*", "pearD*", "grass*"], "colors": {"shell": "#8a6a45", "shell_deep": "#56401f", "light": "#c09c6a", "claw": "#6a4a2c", "leg": "#b08a58", "leg_deep": "#6e5230", "cactus": "#8c8458", "cactus_deep": "#5c5434", "cactus_light": "#b5a878", "seam": "#7ac08a"}}})
    k.life = {"body": "body", "head": "body"}
    k.look = {"rim": .4}
    # ---- how she moves
    osc = lambda b, ch, a, at=0, kk=1: {"bone": b, "ch": ch, "amp": a, "at": at, "k": kk}             # noqa: E731
    curl = lambda *a: {"tail%d" % i: [v, 0, 0] for i, v in enumerate(a)}                              # noqa: E731

    def arms(sh, el, wr, nip, lift=0):
        """sh out from the middle, el and wr bend outward, nip opens, lift raises."""
        return {"arm_l": [-lift, sh, 0], "arm_r": [-lift, -sh, 0], "fore_l": [0, el, 0], "fore_r": [0, -el, 0], "claw_l": [0, wr, 0], "claw_r": [0, -wr, 0], "nip_l": [0, nip, 0], "nip_r": [0, -nip * 1.2, 0]}
    over = curl(44, 40, 42, 44, 36)
    chew = [osc("chel_l", "rx", 8, 0, 4), osc("chel_r", "rx", 8, .5, 4)]
    sway = lambda q: [osc("body", "ry", 2.0 * q, .1), osc("body", "rz", 1.5 * q, .3), osc("body", "y", .25 * q, .05, 2), osc("belly", "ry", -2 * q, .2), osc("belly2", "ry", -2.6 * q, .3), osc("tail0", "ry", 4 * q, .35), osc("tail2", "ry", 3 * q, .45), osc("tail0", "rx", 2 * q, .1, 2), osc("arm_l", "rx", 3 * q, 0, 2), osc("arm_r", "rx", 3 * q, .25, 2)]      # noqa: E731
    low = {"body": [0, 0, 0, 0, -.8, 0], **arms(4, 0, 2, 4), **over}
    k.loop("stand", low, [osc("tail0", "rx", 2), osc("tail2", "rx", 3, .15), osc("tail1", "ry", 3, .3), osc("body", "y", .15, .1), osc("nip_l", "ry", 4, 0, 2), osc("nip_r", "ry", -5, .3, 2)] + chew, 4.2)
    legs = lambda du, li: {"duty": du, "lift": li, "tuck": 12, "contact": k.gait}                     # noqa: E731
    k.loop("walk", {"body": [-1, 0, 0, 0, -.3, 0], **arms(2, 0, 4, 3, 4), **over}, sway(1), 1.5, legs=legs(.66, 2.0), stride=1.0)
    k.loop("run", {"body": [-2, 0, 0, 0, .3, 0], **arms(-4, -4, -4, 2, 6), **curl(30, 28, 32, 36, 32)}, sway(1.4), .8, legs=legs(.6, 2.6), stride=1.5)
    high = {"body": [-13, 0, 0, 0, 1.6, 0], "belly": [6, 0, 0], "belly2": [8, 0, 0], **arms(26, -18, -12, 26, 18), **curl(62, 26, 24, 40, 46)}
    k.loop("threat", high, [osc("tail3", "rx", 5, 0, 12), osc("tail0", "rx", 3, .1, 2), osc("body", "ry", 4), osc("arm_l", "ry", 6), osc("arm_r", "ry", -6, .4), osc("nip_l", "ry", 9, 0, 3), osc("nip_r", "ry", -11, .3, 3)] + chew, 1.7)
    # heavy: everything spreads, the tail goes up and back to its full height, then comes down over her head into the ground before her
    wind = {**high, "body": [-19, 0, 0, 0, 2.2, -2.0], **curl(26, 10, 16, 34, 52), **arms(34, -20, -14, 30, 24)}
    stab = {"body": [15, 0, 0, 0, 3.4, 5.0], "belly": [6, 0, 0], "belly2": [8, 0, 0], **curl(112, 46, 20, 12, 36), **arms(30, 14, 4, 14, 14), "tail0": [112, -13, 0], "tail1": [46, 4, 0], "tail3": [12, 8, 0]}
    k.attack(1, wind, None, stab, None, .7, .36)
    # sweep: the crusher drawn far out behind her side, and round
    out = {**low, "body": [-3, 34, 6, 0, .4, -1.5], "belly": [0, -14, 0], "belly2": [0, -16, 0], **arms(6, -10, -6, 10, 6), "arm_l": [-12, 44, 0], "fore_l": [0, 40, 0], "claw_l": [0, 14, 0], "nip_l": [0, 40, 0]}
    hit = {**low, "body": [3, -30, -5, 0, -.6, 3.5], "belly": [0, 14, 0], "belly2": [0, 16, 0], **arms(4, -4, 0, 4, 2), "arm_l": [0, -22, 0], "fore_l": [0, -26, 0], "claw_l": [0, -12, 0], "nip_l": [0, -6, 0]}
    k.attack(2, out, None, hit, None, .62, .36)
    k.once("hurt", [(0, low), (.35, mix(low, {"body": [-7, 8, 9, 0, -1.4, -1.4], "tail0": [-12, 8, 0], **arms(-12, -14, -8, -2)})), (1, low)], .34)
    # by day only the garden shows
    drawn = lambda t, y=0.0: {n + e: [r(-m * REST[n][0] * t, 2), y, r(-REST[n][1] * t, 2)] for n in REST for e, m in (("_l", 1), ("_r", -1))}      # noqa: E731
    grave, curled = drawn(.22, -17.0), drawn(.46, 1.2)
    buried = {"body": [0, 0, 0, 0, -8.6, 0], **arms(20, -66, -40, 0, 0), "tail0": [-2, 30, 0], "tail1": [0, 42, 0], "tail2": [0, 46, 0], "tail3": [0, 44, 0], "tail4": [0, 30, 0]}
    k.burrows = True
    k.loop("rest", buried, [osc("belly", "rx", .5)], 7.0, feet=grave)
    k.once("notice", [(0, buried, grave), (.22, mix(buried, {"body": [-3, 5, 3, 0, 1.6, 0]}), grave), (.34, mix(buried, {"body": [-2, -5, -3, 0, 2.4, 0]}), drawn(.1, -6.0)), (.66, high), (.82, high), (1, low)], 1.5)
    k.loop("feed", {**low, **arms(8, -56, -36, 4, 0), **curl(36, 34, 40, 44, 34)}, [osc("fore_l", "ry", 10, 0, 2), osc("fore_r", "ry", 10, 0, 2), osc("arm_l", "rx", 4, .2, 2), osc("arm_r", "rx", 4, .7, 2)] + chew, 2.6)
    k.unsettled = True
    down = {"body": [0, 6, 7, 0, -3.0, 0], "belly": [0, 8, 0], "belly2": [2, 10, 0], **arms(16, -26, -22, 8, -4), "tail0": [4, 16, 0], "tail1": [2, 22, 0], "tail2": [0, 26, 0], "tail3": [0, 26, 0], "tail4": [0, 18, 0]}
    k.once("dead", [(0, low), (.2, mix(high, {"body": [-6, 0, 0]})), (.42, mix(high, {"body": [-4, 8, 20, 0, -2.0, 0]})), (.7, down, drawn(.3, .8)), (.8, mix(down, {"body": [0, 0, -2, 0, .3, 0]}), curled), (.88, down, curled), (1, down, curled)], 1.7)
    return k


# ------------------------------------------------------------------ laurel forest: the men who burn charcoal

def leaf_cape(k, name, mat, rows, spread=1.0, n=13, long=4.6, seed=3):
    """A rain cape of whole laurel twigs laid like tiles, row over row, from the shoulders down: (height, half width, half depth, bone)."""
    rng = random.Random(seed)
    for i, (y, w, d, b) in enumerate(rows):
        top = b == "chest" and i == len(rows) - 1                         # the row that lies over the shoulders starts at the neck
        a0 = .50 if top else .94
        k.slices("%s_under%d" % (name, i), mat, b, [(y + (1.0 if top else .3), 0, .1, w * a0 * .98, d * a0 * .98), (y - .4, 0, .1, w * .97, d * .99), (y - long * .62, 0, .1, w * 1.03 * spread, d * 1.05 * spread)], c=.9, two_sided=True, caps=[False, False])
        for j in range(n):
            a = (j + .5 * (i % 2)) / n * math.tau
            c, s = math.sin(a), math.cos(a)
            L = long * rng.uniform(.85, 1.2)
            tip = 1.14 * spread * rng.uniform(.96, 1.12)
            f = rng.uniform(.70, 1.0)
            lift = rng.uniform(.0, .22)
            k.tube("%s_leaf%d_%d" % (name, i, j), mat if rng.random() < .74 else mat + "_old", b,
                   [[c * w * a0, y + (1.15 if top else .5), s * d * a0 + .1, f * .45, .07], [c * (w * 1.03 + lift), y - (.35 if top else L * .22), s * (d * 1.05 + lift) + .1, f, .07],
                    [c * (w * tip + lift), y - L * .66, s * (d * tip + lift) + .1, f * .8, .06], [c * (w * tip * 1.08 + lift), y - L, s * (d * tip * 1.1 + lift) + .1, .06, .03]], up=[r(c), .25, r(s)], two_sided=True)
    return [name + "_*"]


@monster
def charcoal_outlaws():
    """Soot in every line of their faces and in their hands for good. They wear the forest against the drip and carry the fire with them."""
    k = person("charcoal_outlaws", "Charcoal burners who stopped paying for the wood, and then for everything else. Ash and soot in every line of their faces, wet cloths over the mouth, capes of whole laurel twigs: a raker with his long rake, a hodman with a hod of coal still alight on his back, one who swings a smoke pot on a chain, and the old Collier under her bark hat, with tongs.",
               skin="#a98468", deep="#6e5140", light="#c9a88c", inner="#9a5a48", lips="#86584a", hair="#2a2421", hair_deep="#12100f", eye="#6b5a3a", shirt="#5c564b", shirt_deep="#2f2b26", hose="#37322c", hose_deep="#1c1917", tunic="#4a4038", tunic_deep="#262019", scarf="#8b9287", scarf_deep="#565c54",
               leather="#4c382a", leather_deep="#271b13", wood="#6b573f", glow="#ff8a3a")
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    k.colors.update(leaf="#35582f", leaf_deep="#1b3219", leaf_light="#6f9250", leaf_old="#6e5a30", straw="#a8925c", straw_deep="#6b5a34", straw_old="#7a6638", bark="#5b4a3a", bark_deep="#322820", moss="#93a56c", soot="#171412", coal="#1a1716", wicker="#7d6440", wicker_deep="#473622", ash="#6f6a63")
    for m in ("leaf", "leaf_old", "straw", "straw_old", "bark", "coal", "wicker"):
        k.mat(m, "matte")
    crop, brd = shorthair(k), beard(k, 1.5)
    tu, bl, mk = tunic(k, hem=.3), belt(k, "ropebelt", "wrap"), mask(k, "wetcloth")
    ap = tunic(k, "apron", "leather", g["hip"] - 6.6, 0, 1.06, False, .04)
    k.cut("apron", z=[-99, .5], y=[0, g["waist_y"]])
    sh = g["sy"]
    cape = leaf_cape(k, "cape", "leaf", [(g["hip"] + 4.2, 3.7, 2.9, "spine"), (g["chest_y"] + 1.0, 4.4, 2.9, "chest"), (sh + .7, 4.5, 2.5, "chest")], n=15)
    shaw = leaf_cape(k, "shoulder", "leaf", [(sh + .7, 4.5, 2.5, "chest")], n=15, long=3.6, seed=8)
    robe = leaf_cape(k, "straw", "straw", [(g["hip"] - 1.6, 3.4, 3.0, "sway"), (g["hip"] + 3.2, 3.6, 2.8, "spine"), (g["chest_y"] + .8, 4.4, 2.9, "chest"), (sh + .7, 4.5, 2.5, "chest")], n=19, long=5.6, seed=5)
    # a hood of leaves for the raker
    k.slices("leafhood", "leaf", "head", [(hy + hh * 1.38, 0, hz - hd * .5, hw * .5, hd * .5), (hy + hh * .95, 0, hz - .15, hw * 1.12, hd * 1.08), (hy + hh * .3, 0, hz - .1, hw * 1.30, hd * 1.2), (hy - hh * .95, 0, hz - .3, hw * 1.3, hd * 1.1)], c=.6, two_sided=True, caps=[True, False])
    k.cut("leafhood", z=[hz + hd * .36, 99], y=[hy - hh * 1.2, hy + hh * .66], ax=[0, hw * 1.02])
    for j in range(34):
        a = j * 2.399
        t = .05 + .9 * ((j * .618) % 1)
        c, s = math.sin(a), math.cos(a)
        y = hy + hh * (1.35 - 1.7 * t)
        R = .62 + .80 * min(1, t * 1.8)
        if s > .3 and y < hy + hh * .72:
            continue
        k.tube("leafhood_l%d" % j, "leaf" if j % 4 else "leaf_old", "head", [[c * hw * R, y, hz - .2 + s * hd * R, .28, .06], [c * hw * (R + .24), y - .8, hz - .2 + s * hd * (R + .22), .62, .06], [c * hw * (R + .30), y - 2.2, hz - .2 + s * hd * (R + .26), .05, .03]], up=[r(c), .3, r(s)], two_sided=True)
    # the bark hat: one roll of bark sewn to a cone, moss on it
    k.slices("barkhat", "bark", "head", [(hy + hh * 2.7, 0, hz - .5, .12, .12), (hy + hh * 1.7, 0, hz - .3, hw * .95, hd * .9), (hy + hh * .62, 0, hz - .1, hw * 2.25, hd * 2.05), (hy + hh * .50, 0, hz - .1, hw * 2.2, hd * 2.0)], c=.9, two_sided=True)
    k.tube("barkhat_seam", "wrap", "head", [[.3, hy + hh * 2.5, hz - .1, .12, .1], [.8, hy + hh * 1.6, hz + hd * .72, .14, .1], [1.3, hy + hh * .64, hz + hd * 1.86, .14, .1]])
    for j in range(5):
        a = 1.1 + j * 1.2
        k.tube("barkhat_beard%d" % j, "moss", "head", [[math.sin(a) * hw * 2.1, hy + hh * .55, hz + math.cos(a) * hd * 1.9, .3, .07], [math.sin(a) * hw * 2.2, hy - hh * .1 - .3 * j, hz + math.cos(a) * hd * 2.0, .22, .06], [math.sin(a) * hw * 2.15, hy - hh * .7 - .4 * j, hz + math.cos(a) * hd * 1.95, .04, .03]], two_sided=True)
    k.mat("moss", "matte")
    tresses(k, hy - 6.0, name="grey")
    # the hod: a wicker basket of coal that never went out
    k.slices("hod", "wicker", "chest", [(sh + 3.4, 0, -4.2, 3.0, 2.0), (sh - 1.0, 0, -4.0, 2.6, 1.8), (g["waist_y"] - .6, 0, -3.5, 1.8, 1.3)], c=.7, two_sided=True, caps=[False, True])
    for i in range(3):
        y, q = sh + 3.3 - i * 2.4, 1 - .07 * i
        k.slices("hod_rim%d" % i, "wicker", "chest", [(y + .25, 0, -4.2 + .1 * i, 3.14 * q, 2.14 * q), (y - .25, 0, -4.2 + .1 * i, 3.14 * q, 2.14 * q)], c=.72)
    rng = random.Random(12)
    for j in range(20):
        x, z = rng.uniform(-2.3, 2.3), -4.2 + rng.uniform(-1.4, 1.4)
        q = rng.uniform(.38, .7)
        k.block("hod_coal%d" % j, "glow" if j % 4 == 1 else "coal", "chest", [x, sh + 3.2 + rng.uniform(-.1, .9) - .12 * x * x, z], (q, q * .8, q * 1.1), rot=[rng.randint(-40, 40), rng.randint(0, 90), rng.randint(-40, 40)], c=.12)
    k.tube("hod_strap_l", "wrap", "chest", [[1.5, sh + .2, -2.3, .34, .1], [1.8, sh + 1.0, -.4, .34, .1], [1.8, sh - .8, 2.2, .34, .1], [2.1, g["waist_y"] + 1, 1.3, .34, .1]], two_sided=True)
    # what they work and fight with
    x, y, z = staff(k, "rake", length=33, back=.45, mat="wood")
    k.tube("rake_head", "wood", "hand_r", [[x - 3.0, y, z - .6, .32, .36], [x + 3.0, y, z - .6, .32, .36]])
    for i in range(7):
        k.tube("rake_tine%d" % i, "iron", "hand_r", [[x - 2.7 + i * .9, y, z - .6, .16, .18], [x - 2.7 + i * .9, y - 1.4, z - .2, .12, .13], [x - 2.7 + i * .9, y - 2.5, z + .5, .03, .03]])
    ax = axe(k, "felling", length=10.5, big=1.15)
    lx, ly, lz = grip_r(k)
    k.bone("pot0", [lx, ly, lz + 1.6], "hand_r")
    k.bone("pot1", [lx, ly, lz + 5.4], "pot0")
    k.tube("pot_grip", "wood", "hand_r", [[lx, ly, lz - 1.6, .3, .3], [lx, ly, lz + 1.7, .3, .3]])
    for i in range(7):
        k.block("pot_link%d" % i, "iron", "pot0" if i < 4 else "pot1", [lx, ly, lz + 2.0 + i * .95], (.28 if i % 2 else .11, .11 if i % 2 else .28, .56), lopsided=True)
    k.along("pot_shell", "iron", "pot1", [(lz + 8.4, lx, ly, .6, .6), (lz + 9.2, lx, ly, 1.45, 1.45), (lz + 10.8, lx, ly, 1.75, 1.75), (lz + 12.4, lx, ly, 1.3, 1.3), (lz + 13.0, lx, ly, .6, .6)], c=.75, lopsided=True)
    for i in range(6):
        a = math.tau * i / 6
        k.block("pot_hole%d" % i, "glow", "pot1", [lx + 1.55 * math.cos(a), ly + 1.55 * math.sin(a), lz + 10.6], (.34, .34, .5), rot=[0, 0, r(math.degrees(a))], c=.1, lopsided=True)
    k.tube("tongs_a", "iron", "hand_r", [[lx + .3, ly, lz - 6, .16, .16], [lx - .25, ly, lz + 5, .18, .18], [lx - .9, ly, lz + 11, .17, .17], [lx - .2, ly, lz + 13.6, .2, .2]])
    k.tube("tongs_b", "iron", "hand_r", [[lx - .3, ly, lz - 6, .16, .16], [lx + .25, ly, lz + 5, .18, .18], [lx + .9, ly, lz + 11, .17, .17], [lx + .2, ly, lz + 13.6, .2, .2]])
    k.block("tongs_coal", "glow", "hand_r", [lx, ly, lz + 13.4], (.62, .55, .8), rot=[10, 20, 30], c=.15)
    # soot, and where the sweat and the wet cloth have washed it off
    k.tint("soot", .8, ["palm_*", "finger*", "thumb*"], spots={"scale": .9, "min": .36, "seed": 4})
    k.tint("ash", .55, ["skull", "neck", "neck_base"], spots={"scale": .7, "min": .56, "seed": 4, "stretch": [1.6, .6, 1]})
    k.tint("ash", .5, ["arm_*", "forearm_*"], spots={"scale": .8, "min": .52, "seed": 8})
    k.tint("soot", .5, ["skull"], y=[r(hy + hh * .40), r(hy + hh * .54)], z=[r(hz + hd * .3), 99], spots={"scale": .9, "min": .40, "seed": 9})          # where the back of a hand has wiped the brow
    k.tint("soot", .6, ["tunic*", "apron", "hose*", "leg*", "bootleg*"], spots={"scale": 1.1, "min": .52, "seed": 21})
    k.tint("leaf_light", .55, ["cape_leaf*", "shoulder_leaf*", "leafhood_l*"], mats=["leaf"], spots={"scale": 2.2, "min": .5, "seed": 5})
    k.tint("leaf_deep", .85, ["*_under*", "leafhood"], mats=["leaf"])
    k.tint("straw_deep", .75, ["straw_under*"])
    k.tint("straw_deep", .45, mats=["straw", "straw_old"], spots={"scale": .35, "min": .55, "seed": 5, "stretch": [.4, 2, .4]})
    k.tint("bark_deep", .7, ["barkhat"], spots={"scale": .6, "min": .52, "seed": 6, "stretch": [2, .4, 2]})
    k.tint("moss", .6, ["barkhat"], n=[-.4, .8, -.4], nmin=.6, spots={"scale": .6, "min": .5, "seed": 9})
    k.tint("wicker_deep", .8, ["hod", "hod_rim*"], spots={"scale": 1.6, "max": .3, "min": -1, "kind": "weave"})
    finish(k, {"raker": {"parts": tu + bl + mk + cape + ["leafhood", "leafhood_*", "rake", "rake_*"]},
               "hodman": {"parts": tu[:1] + bl + ap + mk + crop + ["hod", "hod_*"] + ax, "colors": {"skin": "#8a6148", "deep": "#563a29", "light": "#aa7f62", "tunic": "#5b4a38", "tunic_deep": "#30261b"}},
               "smoker": {"parts": tu + bl + ap + mk + shaw + crop + brd + ["pot_*"], "colors": {"scarf": "#a59a80", "scarf_deep": "#6b6350", "hair": "#54291a", "hair_deep": "#2b140c"}},
               "leader": {"parts": tu + bl + robe + ["barkhat", "barkhat_*", "grey*", "tongs_*"], "colors": {"hair": "#a7a196", "hair_deep": "#6b665e", "eye": "#7d9a94", "skin": "#bd9a80", "deep": "#86644f", "light": "#d9bca4"}}}, attacks=("chop", "sweep"), feed="work")
    # the pot hangs, and flies out when he swings
    for n, c in k.clips.items():
        flung = n in ("strike", "strike2")
        for q in (c["keys"] if "keys" in c else [c]):
            p = q.setdefault("pose", {})
            out = flung and q.get("t", 0) > .1
            p["pot0"], p["pot1"] = ([8, 0, 0], [6, 0, 0]) if out else ([62, 0, 0], [20, 0, 0])
        if "osc" in c:
            c["osc"] += [{"bone": "pot0", "ch": "rz", "amp": 7, "at": .3}, {"bone": "pot0", "ch": "rx", "amp": 5, "at": .1}]
    return k


# ------------------------------------------------------------------ cactus scrub: the one that calls you by name

@monster
def bone_coyote():
    """Bones, and nothing that holds them but red yarn and habit. The jaw is a man's, and so are the forefeet. In its ribs hang the things of those
    whose voices it has: it wants yours too."""
    k = hound("bone_coyote", "A bone coyote: a coyote's bleached bones going about by themselves, tied here and there with red yarn. The lower jaw is a man's, and the forefeet are hands. In the cage of its ribs hang keepsakes of the people whose voices it speaks with, and a little cold light goes among them when it talks. Looks: bleached, red-dust, burnt.", 1.12,
              {"bone": "#ddd1b0", "bone_deep": "#927f5c", "bone_light": "#f3ebd2", "dust": "#b5774a", "void": "#17110f", "yarn": "#a62f2a", "yarn_deep": "#651a18", "voice": "#8fd6e8", "brass": "#b08a3c", "tin": "#8b9196", "cloth": "#4c6f86", "cloth_deep": "#2c4354", "quill": "#e6dfcf", "quill_dark": "#38302b", "lens": "#a9c4c4"},
              {"bleached": {}, "dust": {"colors": {"bone": "#c08e64", "bone_deep": "#6f4328", "bone_light": "#deb78e", "yarn": "#3f6f74", "yarn_deep": "#234246"}}, "burnt": {"colors": {"bone": "#4c4744", "bone_deep": "#1f1c1b", "bone_light": "#a59d92", "dust": "#6b655e", "voice": "#ffa04a"}}}, look={"rim": .45})
    k.parts, k.paint = [], []
    k.bones = [b for b in k.bones if not b["name"].startswith(("hackle", "ear"))]
    k.texel = .2
    k.mats = {}
    for m, kd in (("bone", "bone"), ("void", "matte"), ("yarn", "matte"), ("brass", "metal"), ("tin", "metal"), ("cloth", "matte"), ("quill", "matte"), ("lens", "metal")):
        k.mat(m, kd)
    glow(k, "voice")
    for b, p, at in (("keep0", "chest", [.5, 13.9, 3.0]), ("keep1", "chest", [-.6, 13.9, 1.2]), ("keep2", "body", [.4, 14.0, -.8]), ("keep3", "chest", [-.2, 13.6, 4.8])):
        k.bone(b, at, p)

    def shaft(n, b, p, q, w, knob=1.6, mirror=True):
        """One long bone from p to q: thin in the middle, knuckled at the ends, a gap left at each."""
        at = lambda t: [lerp(p[i], q[i], t) for i in range(3)]                                         # noqa: E731
        k.tube(n, "bone", b, [at(.04) + [w * knob * .7, w * knob * .7], at(.10) + [w * knob, w * knob], at(.24) + [w * .82, w * .82], at(.55) + [w * .7, w * .7], at(.78) + [w * .85, w * .85], at(.90) + [w * knob * .95, w * knob * .95], at(.95) + [w * knob * .6, w * knob * .6]], mirror=mirror)
    # the back: every joint by itself, with its spur
    line = [(7.4, 13.6, "chest"), (6.0, 13.9, "chest"), (4.6, 14.0, "chest"), (3.2, 14.0, "chest"), (1.8, 13.9, "chest"), (.4, 13.8, "body"), (-1.0, 13.8, "body"), (-2.4, 13.8, "body"), (-3.8, 13.8, "hind"), (-5.2, 13.7, "hind")]
    for i, (z, y, b) in enumerate(line):
        w = .5 + .10 * math.sin(i / 9 * math.pi)
        k.along("vert%d" % i, "bone", b, [(z - .52, 0, y, w * .9, .46), (z, 0, y, w * .72, .38), (z + .52, 0, y, w * .9, .46)], c=.2)
        h = 1.5 if i < 4 else .95
        k.tube("spur%d" % i, "bone", b, [[0, y + .3, z - .05, .14, .34], [0, y + h, z - .45, .11, .26], [0, y + h + .25, z - .6, .08, .16]], up=[0, 0, 1])
        k.tube("wing%d_l" % i, "bone", b, [[.4, y, z, .2, .13], [1.15 if i > 4 else .8, y - .1, z + .15, .12, .09]])
    # ribs, sprung; one of them is not its own
    for i in range(7):
        z = 6.4 - i * 1.12
        w = (1.35, 1.75, 2.0, 2.15, 2.15, 2.0, 1.7)[i]
        low = (9.9, 9.2, 8.9, 8.9, 9.3, 10.0, 11.0)[i]
        k.tube("rib%d_l" % i, "bone", "chest", [[.35, 13.75, z, .16, .20], [w * .78, 13.5, z - .1, .16, .22], [w * 1.04, 12.1, z - .3, .13, .24], [w * .92, lerp(13.5, low, .72), z - .2, .12, .22], [w * .42, low, z + .3, .09, .16]], up=[0, 0, 1])
    k.along("breast", "bone", "chest", [(1.2, 0, 9.0, .22, .16), (3.4, 0, 8.7, .34, .2), (6.2, 0, 9.6, .30, .22)], c=.1)
    # hips and shoulder blades
    k.tube("hip_l", "bone", "hind", [[.35, 13.6, -4.6, .30, .26], [1.35, 14.5, -4.2, .52, .16], [1.45, 13.0, -5.4, .36, .26], [.9, 12.2, -7.0, .34, .2], [.3, 12.0, -7.5, .16, .14]])
    k.tube("blade_l", "bone", "chest", [[1.75, 14.6, 3.6, .10, .9], [1.75, 13.2, 4.4, .12, .85], [1.55, 11.5, 5.2, .22, .34]], up=[0, 0, 1])
    k.tube("bladeridge_l", "bone", "chest", [[1.95, 14.4, 3.7, .10, .12], [2.0, 12.2, 4.9, .14, .14]])
    # neck and tail
    N = [(13.8, 7.9, "neck1"), (14.1, 8.5, "neck1"), (14.45, 9.15, "neck2"), (14.8, 9.8, "neck2")]
    for i, (y, z, b) in enumerate(N):
        k.block("neck%d" % i, "bone", b, [0, y, z], (.55, .42, .34), dir=-28, c=.16)
        k.tube("neckwing%d_l" % i, "bone", b, [[.4, y, z, .2, .16], [.98, y - .15, z - .3, .1, .1]])
    for i in range(9):
        t = i / 8
        y, z = lerp(13.2, 6.2, t ** 1.15), -8.0 - 3.6 * math.sin(t * 1.5)
        k.block("tailbone%d" % i, "bone", "tail0" if i < 3 else "tail1" if i < 6 else "tail2", [0, y, z], (.34 - .02 * i, .32 - .02 * i, .42 - .02 * i), dir=r(125 + 38 * t), c=.1)
    # legs: long bones with nothing between; before, a man's two hands
    F, Hd = [[q for q in next(x for x in k.legs if x["name"] == n)["joints"]] for n in ("fore_l", "hind_l")]
    shaft("foreupper_l", "fore_l0", F[0], F[1], .30)
    shaft("foreulna_l", "fore_l1", F[1], F[2], .22)
    shaft("foreradius_l", "fore_l1", [F[1][0] + .36, F[1][1] - .3, F[1][2] + .1], [F[2][0] + .3, F[2][1], F[2][2] + .1], .16)
    k.block("wristbones_l", "bone", "fore_l2", [1.45, 2.1, 5.0], (.46, .42, .3), c=.12)
    for j in range(5):
        a = (-30, -12, 2, 15, 30)[j]
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        L = (1.5, 2.3, 2.5, 2.35, 1.9)[j]
        at = lambda t, y: [1.45 + s * L * t + s * .45, y, 5.4 + c * L * t]                              # noqa: E731
        k.tube("palmbone%d_l" % j, "bone", "fore_l2", [[1.45 + s * .5, 1.8, 5.1, .13, .13], at(.05, .62) + [.17, .17], at(.12, .5) + [.15, .15]])
        k.tube("fingera%d_l" % j, "bone", "fore_l3", [at(.18, .48) + [.15, .15], at(.34, .62) + [.10, .10], at(.52, .46) + [.14, .14]])
        k.tube("fingerb%d_l" % j, "bone", "fore_l3", [at(.58, .42) + [.13, .13], at(.76, .30) + [.09, .09], at(.98, .10) + [.05, .06]])
    shaft("thigh_l", "hind_l0", [1.42, 12.0, -5.2], Hd[1], .34)
    k.block("kneecap_l", "bone", "hind_l1", [1.5, 7.1, -2.9], (.28, .34, .2), c=.1)
    shaft("shin_l", "hind_l1", Hd[1], Hd[2], .26)
    k.tube("heel_l", "bone", "hind_l2", [[1.5, 3.9, -8.4, .2, .24], [1.5, 3.2, -7.7, .28, .3]])
    shaft("hock_l", "hind_l2", Hd[2], Hd[3], .20)
    for j in range(4):
        x = 1.5 + (j - 1.5) * .42
        k.tube("toe%d_l" % j, "bone", "hind_l3", [[x, .55, -6.2, .15, .15], [x * 1.02, .42, -5.2, .12, .12], [x * 1.04, .06, -4.3, .04, .04]])
    # the skull: a coyote's, long and thin
    k.part({"name": "head", "mat": "bone", "bone": "head", "at": [0, 15.2, 10.4], "dir": -10, "c": .5, "rings": [{"s": -1.3, "v": .45, "w": .5, "h": .5}, {"s": -.6, "v": .35, "w": 1.12, "h": 1.0}, {"s": .7, "v": .35, "w": 1.32, "h": 1.12}, {"s": 1.7, "v": .22, "w": 1.0, "h": .9},
            {"s": 2.6, "v": -.05, "w": .84, "h": .66}, {"s": 3.6, "v": -.30, "w": .56, "h": .50}, {"s": 5.2, "v": -.45, "w": .44, "h": .40}, {"s": 6.5, "v": -.55, "w": .36, "h": .30}]})
    on_head(k, "crest", "bone", [[0, 1.1, -1.7, .09, .3], [0, 1.65, -.4, .09, .28], [0, 1.45, 1.0, .07, .12]])
    on_head(k, "cheek_l", "bone", [[.95, .15, .1, .16, .2], [1.52, -.22, 1.1, .16, .24], [1.42, -.28, 2.2, .15, .24], [.84, -.28, 3.0, .2, .22]])
    on_head(k, "socket_l", "void", [[.52, .34, 2.0, .36, .40], [1.02, .34, 2.16, .34, .40]])
    on_head(k, "gleam_l", "voice", [[.92, .32, 2.12, .13, .13], [1.09, .32, 2.20, .12, .12]])
    on_head(k, "nosehole", "void", [[0, -.38, 6.0, .20, .22], [0, -.44, 6.62, .18, .20]])
    for i in range(6):
        on_head(k, "upper%d_l" % i, "bone", [[.40 + .05 * i * .6, -.72 + .04 * i, 6.1 - i * .62, .11, .13], [.42 + .05 * i * .6, -1.15 - (.55 if i == 1 else 0), 6.1 - i * .62, .03, .04]])
    # a man's jaw, hung on yarn: too short and too broad for it
    for i, (x, z) in enumerate(((1.32, .7), (1.30, 2.0), (1.02, 3.1), (.50, 3.75))):
        x1, z1 = ((1.30, 2.0), (1.02, 3.1), (.50, 3.75), (0, 3.9))[i]
        on_head(k, "jawbone%d_l" % i, "bone", [[x, -1.75, z, .20, .42], [x1, -1.78, z1, .20, .42 if i < 3 else .5]], bone="jaw")
    on_head(k, "jawhorn_l", "bone", [[1.34, -.35, .35, .12, .26], [1.36, -1.2, .5, .14, .34], [1.32, -1.9, .85, .18, .36]], bone="jaw")
    for i in range(7):
        a = -80 + i * 26.7
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        on_head(k, "mantooth%d" % i, "bone", [[1.14 * s, -1.45, 2.05 + 1.72 * c, .15, .13], [1.14 * s, -1.08, 2.05 + 1.72 * c, .14, .10]], bone="jaw")
    on_head(k, "jawyarn_l", "yarn", [[1.42, -.1, .5, .22, .22], [1.46, -.42, .45, .24, .24], [1.40, -.75, .5, .2, .2]])
    # yarn at the joints, with ends that blow
    for n, b, p in (("a", "fore_l1", F[1]), ("b", "hind_l1", Hd[2]), ("c", "fore_l2", F[2])):
        k.tube("knot%s_l" % n, "yarn", b, [[p[0], p[1] + .3, p[2], .34, .34], [p[0], p[1] - .25, p[2], .34, .34]], mirror=False)
        k.tube("knotend%s_l" % n, "yarn", b, [[p[0] + .3, p[1], p[2] - .2, .09, .09], [p[0] + .7, p[1] - .8, p[2] - .7, .08, .08], [p[0] + .6, p[1] - 1.9, p[2] - .9, .03, .03]], mirror=False)
    k.tube("necktie", "yarn", "neck1", [[-.55, 14.3, 7.6, .16, .16], [0, 14.75, 7.8, .16, .16], [.55, 14.3, 7.6, .16, .16], [.5, 13.5, 8.1, .16, .16], [0, 13.2, 8.3, .18, .18], [-.5, 13.5, 8.1, .16, .16], [-.55, 14.3, 7.6, .16, .16]])
    for i, x in enumerate((-.3, .2)):
        k.tube("plume%d" % i, "quill", "neck1", [[x, 14.6, 7.6, .06, .06], [x * 2.4, 16.0 + .3 * i, 6.3, .34, .05], [x * 3.4, 17.0 + .5 * i, 4.6, .30, .05], [x * 3.6, 17.2 + .5 * i, 3.6, .03, .03]], two_sided=True)
    # what it keeps: a cowbell, a pair of spectacles, a child's shoe, a locket open; each on its thread
    for b, x, y, z in (("keep0", .5, 13.9, 3.0), ("keep1", -.6, 13.9, 1.2), ("keep2", .4, 14.0, -.8), ("keep3", -.2, 13.6, 4.8)):
        k.tube(b + "_thread", "yarn", b, [[x, y, z, .06, .06], [x, y - 1.7, z, .06, .06]])
    k.slices("bell", "brass", "keep0", [(12.3, .5, 3.0, .24, .24), (12.0, .5, 3.0, .40, .40), (11.2, .5, 3.0, .56, .56), (11.0, .5, 3.0, .64, .64)], c=.25)
    k.block("bell_tongue", "tin", "keep0", [.5, 10.85, 3.0], (.13, .2, .13))
    for s in (-1, 1):
        for j in range(6):
            a, q = j / 6 * math.tau, (j + 1) / 6 * math.tau
            k.tube("glasses%d%d" % (j, s > 0), "brass", "keep1", [[-.6 + math.cos(a) * .4, 11.8 + math.sin(a) * .4, 1.2 + s * .5, .06, .06], [-.6 + math.cos(q) * .4, 11.8 + math.sin(q) * .4, 1.2 + s * .5, .06, .06]])
    k.block("shoe", "cloth", "keep2", [.4, 11.9, -.7], (.34, .30, .75), c=.15, taper=.8)
    k.block("shoe_top", "cloth", "keep2", [.4, 12.3, -1.1], (.30, .30, .34), c=.12)
    k.block("locket", "brass", "keep3", [-.35, 11.5, 4.8], (.26, .32, .07), c=.1, rot=[0, 25, 0])
    k.block("locket_lid", "brass", "keep3", [.12, 11.5, 4.95], (.26, .32, .07), c=.1, rot=[0, -45, 0])
    # and the voice itself, small, among them
    k.bone("voice", [0, 11.6, 3.4], "chest")
    k.block("voicelight", "voice", "voice", [0, 11.6, 3.4], (.30, .30, .30), rot=[20, 40, 10], c=.12)
    k.block("voicelight2", "voice", "voice", [.3, 12.4, 2.2], (.16, .16, .16), rot=[40, 10, 30], c=.06)
    # ---- colour
    k.tint("bone_deep", .55, mats=["bone"], spots={"scale": .5, "min": .54, "seed": 5})
    k.tint("bone_light", .5, mats=["bone"], n=[0, 1, 0], nmin=.5, spots={"scale": .4, "min": .5, "seed": 8})
    k.tint("dust", .55, ["fore*", "finger*", "palmbone*", "wrist*", "toe*", "hock*", "heel*", "shin*"], y=[-9, 4.0], soft=2.4)
    k.tint("bone_deep", .7, ["rib4_l"])
    k.tint("bone_deep", .6, ["jawbone*", "jawhorn*", "mantooth*"], spots={"scale": .4, "min": .4, "seed": 3})
    k.tint("yarn_deep", .6, mats=["yarn"], spots={"scale": .3, "min": .5, "seed": 5})
    k.tint("quill_dark", .85, ["plume*"], z=[-9, 5.0])
    k.tint("cloth_deep", .6, ["shoe"], y=[-9, 11.75])
    beast_clips(k, ("slam", "bite"), notice="howl")
    # it gets up on its hind legs like a man, puts its head on one side and beckons
    u = k.u
    up = {"body": [-62, 0, 0, 0, 3.0 * u, -4.0 * u], "hind": [14, 0, 0], "chest": [-4, 0, 0], "neck1": [26, 0, 0], "neck2": [18, 0, 0], "head": [22, 0, 0], "jaw": [4, 0, 0], "tail0": [-20, 0, 0]}
    feet = {"fore_l": [r(.6 * u), r(10.5 * u), r(-1.6 * u), 50], "fore_r": [r(-.6 * u), r(10.0 * u), r(-1.2 * u), 50], "hind_l": [r(.3 * u), 0, 0], "hind_r": [r(-.3 * u), 0, r(-1.0 * u)]}
    call = dict(feet, fore_l=[r(.9 * u), r(14.5 * u), r(1.4 * u), 10])
    come = dict(feet, fore_l=[r(.6 * u), r(13.6 * u), r(-.8 * u), 70])
    tilt = mix(up, {"head": [0, 0, 34], "neck2": [0, 0, 12], "jaw": [16, 0, 0]})
    k.once("notice", [(0,), (.26, up, feet), (.42, tilt, call), (.54, mix(tilt, {"jaw": [-10, 0, 0]}), come), (.66, tilt, call), (.78, mix(tilt, {"jaw": [-10, 0, 0]}), come), (1,)], 2.2)
    k.loop("threat", dict(tilt), [{"bone": "jaw", "ch": "rx", "amp": 9, "k": 5}, {"bone": "head", "ch": "rz", "amp": 4, "k": 1}, {"bone": "body", "ch": "ry", "amp": 3, "k": 1, "at": .2}], 2.4, feet={n: v[:3] for n, v in call.items()})
    sit = {"body": [-34, 0, 0, 0, r(-2.6 * u), r(-1.0 * u)], "neck1": [-20, 0, 0], "neck2": [-14, 0, 0], "head": [-16, 0, 0], "jaw": [16, 0, 0], "tail0": [30, 0, 0]}
    for c, a in (("stand", 1), ("walk", 1.6), ("run", 2.4), ("rest", .3), ("feed", 1), ("threat", 2)):
        k.clips[c].setdefault("osc", []).extend([{"bone": "keep%d" % i, "ch": ch, "amp": r(q * a), "k": 2 if a > 1.2 else 1, "at": r(.21 * i + s)} for i in range(4) for ch, q, s in (("rx", 9, 0), ("rz", 6, .3))]
                                                + [{"bone": "voice", "ch": "y", "amp": .7, "k": 1}, {"bone": "voice", "ch": "z", "amp": 1.0, "k": 1, "at": .25}, {"bone": "voice", "ch": "x", "amp": .4, "k": 2, "at": .1}])
    return k


# ------------------------------------------------------------------ olive terraces: the dead man at the door

@monster
def vrykolakas():
    """Not dry and not bones: he has swollen, his skin is as tight as a drum and as red, and he goes home at night in what they buried him in. He
    carries his own door knocker and knocks once at each house. Who opens at the first knock is the next."""
    k = Kit("vrykolakas", "A vrykolakas: a dead man who would not go to dust. He is swollen tight as a wineskin, livid and plum-dark where the blood has sunk, barefoot, his jaw still tied up with the burial cloth and his nails grown long, in the good clothes they buried him in. In his fist he has the bronze hand off his own front door. Looks: a shepherd in a shag cloak, a captain in a white pleated kilt, a bridegroom in a braided waistcoat, with the withered olive wreath still on his brow.", .22, 1.06)
    biped(k, H=28.5, hip=.43, sh=4.7, shy=.755, fore=(.9, 2.3), chest=(4.1, 3.2), waist=(4.7, 4.3), hips=(4.0, 3.2), belly=(5.5, 5.2, 1.9), head=(1.95, 2.05, 1.9), neck_y=22.0, head_y=24.2, arm=.36, thick=1.32, splay=1.6, hand=1.45, claw=1.0, round=.5, toes=4, toe_claw=.5, hipx=2.2,
          foot=(1.2, 2.7, .8), arm_r=(1.25, 1.02, 1.0, .72), leg_r=(1.5, 1.12, 1.05, .8))
    std_mats(k, skin="#7f6a66", deep="#4a3338", light="#ab978c", inner="#4a1622", socket="#24141c", hair="#17120f", hair_deep="#080605", eye="#cfd3c4", pupil="#8e9a92", maw="#240809", tooth="#d9c9a0", claw="#b9a582")
    k.colors.update(linen="#cfc4a8", linen_deep="#93866a", shag="#4d3f33", shag_deep="#2a211a", shag_light="#7c6a55", felt="#7d1f22", felt_deep="#45100f", vest="#22304a", vest_deep="#121a2a", braid="#b8923e", sash="#8a2b25", sash_deep="#4d1512", kilt="#ded6c2", kilt_deep="#9d927a", bronze="#8f7436", bronze_light="#cfae5e", verd="#5d8a72", earth="#6d5238", vein="#3a1c38", soot="#1d141b", leaf="#7c7a4c", leaf_dry="#4f4327", berry="#2c2030", coin="#c9a64a")
    for m, kd in (("linen", "matte"), ("shag", "hair"), ("leaf", "matte"), ("berry", "matte"), ("vest", "matte"), ("braid", "metal"), ("sash", "matte"), ("kilt", "matte"), ("bronze", "metal")):
        k.mat(m, kd)
    g = k.geo
    face(k, crown=1.0, nose="broad", nose_size=(.8, 1.0), ear="round", eye=(.44, .08, .19, .13), jaw=(.98, .40, 1.0), brow=(.80, .16, .10), cheek=1.16, round=.62)
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    hip, sy, fs, wy, cy = g["hip"], g["sy"], g["fs"], g["waist_y"], g["chest_y"]
    for i in range(8):
        x = (i - 3.5) * hw * .17
        k.tube("grin%d" % i, "tooth", "head", [[x, hy - hh * .40, hz + hd * (1.12 - .10 * abs(i - 3.5) / 3.5), .15, .09], [x, hy - hh * .66, hz + hd * (1.14 - .10 * abs(i - 3.5) / 3.5), .12, .07]])
    k.block("eyecoin", "braid", "head", [-hw * .44, hy + hh * .08, hz + hd * 1.04], (.46, .46, .08), dir=0, rot=[0, 0, 22], c=.2)       # one of the two coins has stayed
    # the drum: he has no waist
    k.slices("drum", "skin", "spine", [(cy + 1.2, 0, .9, 3.5, 3.0), (cy - 1.0, 0, 1.6, 4.9, 4.7), (wy + .4, 0, 2.0, 5.6, 5.6), (hip + .6, 0, 1.6, 5.0, 4.9), (hip - 1.0, 0, 1.0, 3.8, 3.6)], c=2.3)
    k.block("navel", "socket", "spine", [0, wy + .1, 7.55], (.24, .34, .14), c=.1)
    # the burial cloth round his jaw, knotted on the crown
    k.tube("jawband_l", "linen", "head", [[.2, hy + hh * 1.10, hz - .1, .34, .10], [hw * .82, hy + hh * .72, hz - .1, .42, .10], [hw * 1.16, hy - hh * .1, hz, .46, .10], [hw * 1.05, hy - hh * .8, hz + .15, .46, .10], [0, hy - hh * 1.10, hz + .5, .5, .12]], up=[0, 0, 1], two_sided=True)
    k.block("jawknot", "linen", "head", [.1, hy + hh * 1.16, hz], (.5, .34, .4), c=.15)
    for i, (x, a) in enumerate(((.9, .5), (-1.0, -.2))):
        k.tube("jawend%d" % i, "linen", "head", [[x * .3, hy + hh * 1.2, hz, .34, .08], [x, hy + hh * 1.42, hz + a, .4, .08], [x * 1.9, hy + hh * 1.1, hz + a * 1.8, .26, .05]], two_sided=True)
    k.tube("whisker_l", "hair", "head", [[.1, hy - hh * .40, hz + hd * 1.16, .22, .26], [hw * .55, hy - hh * .46, hz + hd * 1.10, .26, .26], [hw * 1.05, hy - hh * .36, hz + hd * .92, .16, .18], [hw * 1.35, hy - hh * .16, hz + hd * .86, .03, .04]])
    k.slices("crop", "hair", "head", [(hy + hh * 1.06, 0, hz - .3, hw * .66, hd * .66), (hy + hh * .62, 0, hz - .25, hw * 1.06, hd * .98), (hy - hh * .2, 0, hz - .75, hw * 1.06, hd * .66), (hy - hh * 1.2, 0, hz - 1.1, hw * .9, hd * .4)], c=.6)
    k.cut("crop", z=[hz + hd * .34, 99], y=[0, hy + hh * .64])
    # a grave shirt that no longer meets
    k.slices("shirt", "linen", "chest", [(sy + 1.0, 0, fs, 3.0, 2.3, {"bone": "chest"}), (sy - .8, 0, fs, 4.7, 3.5, {"bone": "chest"}), (cy - .6, 0, 1.4, 5.1, 4.7, {"bone": "chest"}), (wy + .9, 0, 1.7, 6.0, 6.0, {"bone": "spine"}), (hip + .4, 0, 1.5, 5.9, 5.8, {"bone": "spine"}), (hip - 3.4, 0, .6, 5.3, 4.8, {"bone": "sway"})], c=1.9, two_sided=True, caps=[False, False])
    k.bone("sway", [0, hip, 0], "body")
    k.cut("shirt", z=[1.8, 99], ax=[0, 2.5], y=[hip - 9, cy + .6])
    k.cut("shirt", z=[1.8, 99], ax=[0, 1.2], y=[cy, 99])
    k.fringe("shirt", hip - 1.8, hip - 3.5)
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    ua, wz, wy1 = g["ua"], g["wrist"][2], g["wrist"][1]
    k.slices("shirt_sleeve_l", "linen", "upper_arm_l", [(ay + ua * .72, ax - .35, az, ua * .62, ua * .8, {"bone": "upper_arm_l"}), (ay - ua * .5, ax, az, ua * 1.06, ua * 1.12, {"bone": "upper_arm_l"}), (ey + .4, ex, ez, ua * 1.0, ua * 1.06, {"bone": "upper_arm_l"}),
             (lerp(ey, wy1, .55), ex + .05, lerp(ez, wz, .55), ua * 1.08, ua * 1.12, {"bone": "lower_arm_l"})], c=.6, two_sided=True, caps=[True, False])
    k.fringe(["shirt_sleeve_*"], lerp(ey, wy1, .40), lerp(ey, wy1, .56))
    k.slices("breeches_l", "vest", "leg_l0", [(hip + .6, 2.1, .1, 2.0, 2.4), (g["knee"] + 1.6, 2.4, .1, 1.9, 2.0), (g["knee"] - .6, 2.45, .1, 1.4, 1.5)], c=.5, two_sided=True)
    # the shepherd's shag cloak, all goat hair, with a hood thrown back
    rows = [(hip - 2.4, 5.6, 5.0, "sway"), (hip + 1.8, 6.0, 5.2, "spine"), (cy + .2, 6.0, 4.6, "chest"), (sy + 1.2, 5.2, 3.6, "chest")]
    rng = random.Random(6)
    for i, (y, w, d, b) in enumerate(rows):
        k.slices("cape%d" % i, "shag", b, [(y + 1.4, 0, .5, w * (.62 if i == 3 else .94), d * (.62 if i == 3 else .94)), (y - .6, 0, .5, w, d), (y - 4.2, 0, .5, w * 1.06, d * 1.06)], c=1.8, two_sided=True, caps=[False, False])
        k.cut("cape%d" % i, z=[1.0, 99], ax=[0, 3.0 if i < 3 else 1.3])
        k.fringe("cape%d" % i, y - 2.2, y - 4.3)
        for j in range(16):
            a = (j + .5 * (i % 2)) / 16 * math.tau
            c, s = math.sin(a), math.cos(a)
            if s > .55:
                continue
            L = rng.uniform(3.6, 5.6)
            k.tube("capelock%d_%d" % (i, j), "shag", b, [[c * w * .98, y + .2, .5 + s * d * .98, .5, .18], [c * w * 1.08, y - L * .5, .5 + s * d * 1.08, .42, .16], [c * w * (1.12 + rng.uniform(0, .05)), y - L, .5 + s * d * 1.14, .06, .05]], up=[r(c), .2, r(s)], two_sided=True)
    k.slices("capehood", "shag", "chest", [(sy + 3.0, 0, fs - 2.6, 1.8, 1.3), (sy + 1.4, 0, fs - 2.9, 2.6, 1.9), (sy - .8, 0, fs - 3.2, 1.2, 1.0)], c=.9)
    # the captain's kilt: forty pleats and a sash
    k.slices("kiltband", "sash", "body", [(hip + 1.4, 0, 1.4, 5.35, 5.1), (hip - .9, 0, 1.2, 5.1, 4.8)], c=2.0, two_sided=True, caps=[False, False])
    for j in range(26):
        a = j / 26 * math.tau
        c, s = math.sin(a), math.cos(a)
        k.tube("pleat%d" % j, "kilt", "sway", [[c * 4.8, hip - .6, .9 + s * 4.5, .34, .62], [c * 5.9, hip - 3.0, .7 + s * 5.4, .42, .8], [c * 6.8, hip - 5.6 + .25 * (j % 3), .6 + s * 6.2, .5, .92]], up=[r(c), 0, r(s)], two_sided=True)
    k.tube("sashend", "sash", "body", [[3.9, hip + .4, 4.1, .8, .14], [4.5, hip - 2.6, 4.7, .8, .12], [4.6, hip - 5.2, 4.8, .7, .08]], two_sided=True)
    # waistcoat with braid, sprung open; and the red cap
    k.slices("vest", "vest", "chest", [(sy + .9, 0, fs, 3.4, 2.5, {"bone": "chest"}), (sy - .8, 0, fs, 5.0, 3.75, {"bone": "chest"}), (cy - .6, 0, 1.3, 5.35, 4.95, {"bone": "chest"}), (wy, 0, 1.4, 6.2, 5.9, {"bone": "spine"})], c=1.9, two_sided=True, caps=[False, False])
    k.cut("vest", z=[1.6, 99], ax=[0, 3.0], y=[0, sy - 2.6])
    k.cut("vest", z=[1.6, 99], ax=[0, 1.7])
    k.tint("braid", .9, ["vest"], z=[1.6, 99], ax=[3.0, 3.35])
    k.tint("braid", .8, ["vest"], z=[1.2, 99], ax=[3.7, 5.0], spots={"scale": 1.1, "max": .2, "min": -1, "kind": "weave"})
    for i in range(4):
        k.block("button%d_l" % i, "braid", "chest", [3.25 - .1 * i, sy - 3.0 - i * 1.15, 3.9 + .3 * i], (.2, .2, .2), c=.08)
    for j in range(22):
        a = j / 22 * math.tau
        c, s = math.sin(a), math.cos(a)
        y = hy + hh * .62 + .3 * math.sin(a * 3)
        p = [c * hw * 1.16, y, hz - .15 + s * hd * 1.12]
        q = [p[0] + c * .5 + s * .9, y + (.75 if j % 2 else -.45), p[2] + s * .5 - c * .9]
        k.tube("wreath_leaf%d" % j, "leaf", "head", [p + [.12, .08], [lerp(p[n], q[n], .55) for n in range(3)] + [.34, .06], q + [.03, .03]], up=[r(c), .3, r(s)], two_sided=True)
        k.tube("wreath_twig%d" % j, "wood", "head", [p + [.12, .12], [math.sin(a + math.tau / 22) * hw * 1.16, y, hz - .15 + math.cos(a + math.tau / 22) * hd * 1.12, .12, .12]])
        if j % 5 == 1:
            k.block("wreath_olive%d" % j, "berry", "head", [p[0] + c * .3, y - .3, p[2] + s * .3], (.2, .27, .2), c=.1)
    # the knocker: a woman's hand of bronze with an apple in it, and a piece of the door
    x, y, z = grip_r(k)
    k.tube("knock_ring", "bronze", "hand_r", [[x, y - 1.0, z - .2, .22, .22], [x, y, z + 1.6, .26, .26], [x, y + .3, z + 3.2, .42, .36]])
    k.block("knock_palm", "bronze", "hand_r", [x, y + .3, z + 4.0], (.68, .42, .8), c=.2)
    for i in range(4):
        q = -.51 + i * .34
        k.tube("knock_finger%d" % i, "bronze", "hand_r", [[x + q, y + .4, z + 4.7, .17, .17], [x + q, y + .3, z + 5.8, .16, .16], [x + q * .8, y - .5, z + 6.2, .12, .12]])
    k.block("knock_apple", "bronze", "hand_r", [x, y - .75, z + 5.2], (.66, .62, .66), c=.32)
    k.block("knock_plate", "wood", "hand_r", [x, y - 1.6, z - .4], (1.5, .35, 1.3), rot=[8, 14, 0], c=.05)
    k.tube("knock_nail", "iron", "hand_r", [[x + .8, y - 1.3, z - .9, .16, .16], [x + .8, y - 2.8, z - 1.1, .05, .05]])
    k.colors.setdefault("wood", "#5a4430")
    k.colors.setdefault("iron", "#6e6a63")
    k.mat("wood", "matte")
    k.mat("iron", "metal")
    # colour: taut, dark in the veins, grave earth on his feet and hems
    k.tint("light", .55, ["drum", "skull", "cheek_*"], n=[0, .4, .9], nmin=.6, spots={"scale": 2.4, "min": .42, "seed": 4})
    k.tint("deep", .6, mats=["skin"], spots={"scale": 1.5, "min": .56, "seed": 9})
    k.tint("vein", .65, ["drum", "arm_*", "forearm_*", "skull", "leg_*"], spots={"scale": 1.5, "max": .09, "min": -1, "kind": "cells", "seed": 4})
    k.tint("soot", .85, ["finger*", "claw*"], spots={"scale": .7, "min": .3, "seed": 3})
    k.tint("vein", .7, ["skull"], ball={"at": [0, hy + hh * .05, hz + hd], "r": [hw * .95, hh * .42, hd * .6]}, soft=.4)
    k.tint("leaf_dry", .6, ["wreath_leaf*"], spots={"scale": .5, "min": .5, "seed": 3})
    k.tint("earth", .75, ["foot*", "toe*", "leg_*", "breeches_*"], y=[-9, 3.0], soft=2.2)
    for m in ("linen", "shag", "vest", "sash", "kilt"):
        k.tint(m + "_deep", .55, mats=[m], spots={"scale": .8, "min": .55, "seed": 5, "stretch": [1, .5, 1]})
    k.tint("shag_light", .5, ["capelock*"], spots={"scale": 1.2, "min": .55, "seed": 8})
    k.tint("earth", .6, ["shirt", "pleat*", "cape0", "capelock0*", "sashend"], y=[-9, hip - 2.0], soft=2.4, spots={"scale": .9, "min": .4, "seed": 2})
    k.tint("bronze_light", .6, ["knock_*"], n=[0, 1, 0], nmin=.5)
    k.tint("verd", .55, ["knock_*"], mats=["bronze"], spots={"scale": .5, "min": .58, "seed": 6})
    k.looks({"shepherd": {"parts": ["cape*", "capelock*", "capehood", "breeches_*"], "colors": {"vest": "#4a4034", "vest_deep": "#2a241c"}},
             "captain": {"parts": ["kiltband", "pleat*", "sashend", "vest", "button*", "whisker_*"], "colors": {"skin": "#6c6066", "deep": "#3a2c37", "light": "#968a8c"}},
             "bridegroom": {"parts": ["vest", "button*", "wreath_*", "kiltband", "breeches_*"], "colors": {"skin": "#8a7570", "deep": "#553a42", "light": "#b7a59a", "vest": "#5a2030", "vest_deep": "#32101a", "hair": "#8d877c", "hair_deep": "#59544c"}}})
    k.armed = True
    biped_clips(k, "stiff", {"upper_arm_*": [4, 0, 20], "lower_arm_l": [-22, 0, 0], "lower_arm_r": [-50, 0, 0], "hand_r": [-20, 0, 0], "chest": [-7, 0, 0], "head": [6, 0, 0]}, ("slam", "sweep"), rest="tomb", feed="still", dead="back", roar=20)
    # he stands before a door, and knocks: once. Then he waits, his head on one side.
    u = k.u
    base = k.clips["stand"]["pose"]
    lift = mix(base, {"upper_arm_r": [-62, 0, 0], "lower_arm_r": [-58, 0, 0], "hand_r": [-20, 0, 0], "chest": [0, -10, 0]})
    rap = mix(base, {"upper_arm_r": [-70, 0, 4], "lower_arm_r": [-6, 0, 0], "hand_r": [26, 0, 0], "chest": [3, 8, 0]})
    wait = mix(base, {"head": [4, 6, 20], "chest": [2, 0, 0]})
    k.once("knock", [(0, base), (.18, lift), (.26, rap), (.32, lift), (.5, wait), (.94, wait), (1, base)], 4.5)
    belly = mix(base, {"body": [-12, 0, 0, 0, 0, -.6 * u], "chest": [-12, 0, 0], "head": [16, 0, 0], "upper_arm_*": [14, 0, 44], "lower_arm_*": [-20, 0, 0]})
    k.loop("threat", belly, [{"bone": "spine", "ch": "rx", "amp": 3, "k": 4}, {"bone": "body", "ch": "ry", "amp": 6}, {"bone": "head", "ch": "rz", "amp": 5, "at": .2}, {"bone": "jaw", "ch": "rx", "amp": 6, "k": 2}], 2.6)
    k.look = {"rim": .3, "eye_shine": .7}
    # on fire: his arms before his face, beating at himself; standing, and going back before the one who lit him (LightTemper)
    held = {"upper_arm_l": [-88.0, 0.0, 14.0], "upper_arm_r": [-78.0, 0.0, -18.0], "lower_arm_l": [-88.0, 0.0, 0.0], "lower_arm_r": [-96.0, 0.0, 0.0], "hand_r": [-20.0, 0.0, 0.0], "chest": [-18.0, 12.0, 0.0], "head": [-4.0, 34.0, 8.0], "jaw": [20.0, 0.0, 0.0], "body": [-7.0, 0.0, 0.0]}
    flail = [{"bone": "upper_arm_l", "ch": "rx", "amp": 24, "k": 2}, {"bone": "upper_arm_r", "ch": "rx", "amp": -26, "k": 2, "at": 0.1}, {"bone": "lower_arm_l", "ch": "rx", "amp": 18, "k": 2, "at": 0.2}, {"bone": "lower_arm_r", "ch": "rx", "amp": -18, "k": 2, "at": 0.3}, {"bone": "chest", "ch": "ry", "amp": 13}, {"bone": "head", "ch": "ry", "amp": 14, "at": 0.3}, {"bone": "head", "ch": "rz", "amp": 7, "k": 2}, {"bones": ["sway"], "ch": "rx", "amp": 5, "k": 2, "at": 0.35}]
    k.clips["burns"] = {"cycle_s": .95, "pose": held, "osc": flail + [{"bone": "body", "ch": "ry", "amp": 9, "at": 0.1}, {"bone": "body", "ch": "y", "amp": 0.3, "k": 2}]}
    k.clips["burns_back"] = {"stride": .8, "legs": k.clips["walk"]["legs"], "pose": held, "osc": flail + [{"bone": "body", "ch": "y", "amp": .207, "k": 2, "at": .2}]}
    return k


# ------------------------------------------------------------------ olive terraces: the ones who come for the wine

@monster
def satyr_band():
    """A revel that never went home. Goat to the hip, and above it a fat-bellied, snub-nosed fellow stained with must. One pipes, one bears the skin,
    one dances in somebody else's laughing face; none of them walks straight, and that is what makes them hard to hit."""
    k = Kit("satyr_band", "One of a satyr band: shaggy goat's legs and hoofs, a wine-stained belly, a snub nose, curled horns in a wreath of vine and grapes, and a fennel staff with a pine cone on it. Looks: the piper with his double pipes, the bearer with a whole goat's skin of wine on his back, the dancer behind a laughing mask.", .22, .96)
    biped(k, H=27.0, hip=.47, sh=3.5, shy=.755, fore=(.9, 2.2), chest=(2.7, 2.0), waist=(2.5, 2.1), hips=(2.7, 2.2), belly=(3.5, 3.3, 1.2), head=(1.75, 1.95, 1.8), arm=.335, thick=.94, splay=.8, hand=1.1, round=.46, toes=0, beast_legs=True, trouser="fur", foot_mat="hoof",
          foot=(.8, 1.35, .95), leg_r=(1.62, 1.0, .82, .60), arm_r=(1.0, .78, .86, .6))
    std_mats(k, skin="#b98a63", deep="#7f5639", light="#d9b189", inner="#9a4a44", hair="#3a271b", hair_deep="#1d130d", eye="#d9b04a", pupil="#1a120c", tooth="#d8c9a2", fur="#5b3f2a", fur_deep="#2f1f14", fur_light="#8a6847", hoof="#2c241f", hoof_light="#6e6052", horn="#b7a27a", horn_deep="#5f4e36", vine="#6f8f3a", vine_deep="#3f5a24",
             grape="#4a2350", grape_light="#8a5a94", must="#5a1c38", staff="#a98f58", staff_deep="#6b5630", cone="#7a5230", cone_light="#b58a56", ribbon="#a8322e", reed="#cdb272", reed_deep="#8a6f3c", hide="#7d5a3c", hide_deep="#48301e", mask="#e4d3ae", mask_deep="#a07c50", paint="#a8322e", void="#160d0c")
    for m, kd in (("hair", "hair"), ("fur", "hair"), ("hoof", "leather"), ("horn", "matte"), ("vine", "matte"), ("grape", "leather"), ("staff", "matte"), ("cone", "matte"), ("ribbon", "matte"), ("reed", "matte"), ("hide", "leather"), ("mask", "matte"), ("void", "matte")):
        k.mat(m, kd)
    g = k.geo
    face(k, crown=.94, nose="broad", nose_size=(1.25, 1.3), ear=None, eye=(.44, .10, .19, .12), jaw=(.84, .38, 1.0), brow=(.88, .26, .22), cheek=1.12, round=.5)
    hw, hh, hd, hy, hz, hip, sy, fs = (g[n] for n in ("hw", "hh", "hd", "hy", "hz", "hip", "sy", "fs"))
    # goat's ears, let hang, and horns that go back and round
    k.bone("ear_l", [hw * .95, hy + hh * .1, hz - .2], "head", True)
    k.tube("ear_l", "skin", "ear_l", [[hw * .9, hy + hh * .12, hz - .2, .36, .18], [hw * 1.5, hy + hh * .05, hz - .35, .55, .16], [hw * 2.05, hy - hh * .28, hz - .4, .42, .12], [hw * 2.35, hy - hh * .62, hz - .3, .05, .05]], up=[0, 0, 1], two_sided=True)
    H = [[.62, .78, .25, .50], [.80, 1.35, .10, .47], [1.02, 1.72, -.45, .42], [1.28, 1.66, -1.05, .36], [1.50, 1.28, -1.36, .29], [1.62, .84, -1.22, .22], [1.72, .60, -.80, .14], [1.82, .62, -.42, .05]]
    k.tube("horn_l", "horn", "head", [[hw * a, hy + hh * b, hz + hd * c, w, w * 1.15] for a, b, c, w in H])
    for i in range(6):
        a, b = H[i], H[i + 1]
        m = [(a[n] + b[n]) / 2 for n in range(4)]
        k.tube("hornring%d_l" % i, "horn", "head", [[hw * lerp(m[0], a[0], .14), hy + hh * lerp(m[1], a[1], .14), hz + hd * lerp(m[2], a[2], .14), m[3] * 1.16, m[3] * 1.32], [hw * lerp(m[0], b[0], .14), hy + hh * lerp(m[1], b[1], .14), hz + hd * lerp(m[2], b[2], .14), m[3] * 1.16, m[3] * 1.32]])
    # curls, a beard in locks, a snub-nosed moustache
    rng = random.Random(4)
    k.slices("scalp", "hair", "head", [(hy + hh * .98, 0, hz - .35, hw * .7, hd * .7), (hy + hh * .5, 0, hz - .4, hw * 1.06, hd * .94), (hy - hh * .45, 0, hz - .95, hw * 1.02, hd * .6)], c=.6)
    for i in range(20):
        a = rng.uniform(-2.5, 2.5)
        y = rng.uniform(-.5, .85)
        w = math.sqrt(max(.1, 1 - (y * .8) ** 2))
        if abs(a) < .75 and y < .6:
            continue
        k.block("curl%d" % i, "hair", "head", [math.sin(a) * hw * w * 1.08, hy + hh * y, hz - .25 + math.cos(a) * hd * w * .98], (.42, .38, .42), rot=[rng.uniform(0, 80), rng.uniform(0, 80), 20], c=.18)
    for i in range(9):
        x = (i - 4) / 4
        L = 2.7 - 1.3 * abs(x) + rng.uniform(-.2, .3)
        y, z = hy - hh * (.80 - .42 * abs(x) ** 2), hz + hd * (1.0 - .78 * abs(x) ** 2)
        k.tube("beard%d" % i, "hair", "jaw", [[x * hw * .98, y, z, .36, .32], [x * hw * .84, y - L * .5, z + .28, .32, .28], [x * hw * .62 + .15, y - L * .82, z + .12, .20, .18], [x * hw * .55 + .3, y - L, z + .3, .04, .04]])
    k.tube("tache_l", "hair", "head", [[.12, hy - hh * .38, hz + hd * 1.10, .22, .2], [hw * .5, hy - hh * .5, hz + hd * 1.06, .24, .2], [hw * .82, hy - hh * .74, hz + hd * .92, .07, .07]])
    # the wreath: vine leaves and, over each ear, a bunch
    for j in range(16):
        a = j / 16 * math.tau
        c, s = math.sin(a), math.cos(a)
        p = [c * hw * 1.12, hy + hh * (.62 + .05 * (j % 2)), hz - .1 + s * hd * 1.06]
        for q, dx in enumerate((-.42, 0, .42)):
            k.tube("vineleaf%d%d" % (j, q), "vine", "head", [p + [.10, .07], [p[0] + c * .4 + s * dx, p[1] + (.3 if j % 2 else -.1) + .15 * (q == 1), p[2] + s * .4 - c * dx, .28, .06], [p[0] + c * .55 + s * dx * 1.9, p[1] + (.7 if j % 2 else -.45) + .25 * (q == 1), p[2] + s * .55 - c * dx * 1.9, .03, .03]], up=[r(c), .4, r(s)], two_sided=True)
    for i in range(9):
        q, n = divmod(i, 3)
        k.block("grape%d_l" % i, "grape", "head", [hw * 1.28 + (.3 * (n - 1) if q < 2 else 0), hy + hh * .42 - q * .46 - (n == 1) * .2, hz + .35 + .3 * (n % 2) - .1 * q], (.27, .27, .27), c=.12)
    # shag of the hips and shanks, hoofs cloven, a scut
    for i in range(3):
        for j in range(9):
            a = j / 9 * math.tau + i * .35
            c, s = math.sin(a), math.cos(a)
            y = hip + .9 - i * 1.1
            k.tube("hiplock%d%d" % (i, j), "fur", "body", [[c * 2.5, y + .2, .1 + s * 2.05, .62, .22], [c * 2.95, y - 1.3, .1 + s * 2.4, .52, .2], [c * 2.85, y - 2.7 - .4 * (j % 2), .1 + s * 2.4, .05, .05]], up=[r(c), .2, r(s)], two_sided=True)
    J = k.joints
    for b, p, q, w, n in (("leg_l0", J[0], J[1], 1.42, 3), ("leg_l1", J[1], J[2], .95, 3), ("leg_l2", J[2], J[3], .72, 2)):
        for i in range(n):
            t = (i + .15) / n
            m = [lerp(p[v], q[v], t) for v in range(3)]
            for j in range(6):
                a = j / 6 * math.tau + i * .5
                c, s = math.sin(a), math.cos(a)
                k.tube("shag_%s_%d%d_l" % (b, i, j), "fur", b, [[m[0] + c * w * .82, m[1] + .3, m[2] + s * w * .9, .48, .18], [m[0] + c * w * 1.16, m[1] - .9, m[2] + s * w * 1.25 - .15, .38, .16], [m[0] + c * w * 1.1, m[1] - 2.1, m[2] + s * w * 1.2 - .45, .05, .05]], up=[r(c), .2, r(s)], two_sided=True, mirror=True)
    fx, fw, fl, fh = g["foot"]
    k.parts = [q for q in k.parts if q["name"] != "foot_l"]
    for i, x in enumerate((-.42, .42)):
        k.slices("cloot%d_l" % i, "hoof", "leg_l3", [(1.75, fx + x * .7, -.15, .36, .62), (.8, fx + x, .2, .40, .82), (0, fx + x * 1.1, .45, .44, .98)], c=.18)
    k.tube("scut", "fur", "body", [[0, hip + 1.2, -2.2, .5, .4], [0, hip + 2.0, -3.2, .72, .5], [0, hip + 1.6, -4.3, .5, .4], [0, hip + .8, -4.9, .05, .05]])
    # the staff: a fennel stalk, a pine cone, a ribbon and ivy
    x, y, z = grip_r(k)
    k.tube("staff", "staff", "hand_r", [[x, y, z - 8.0, .26, .26], [x + .1, y, z, .30, .30], [x, y + .1, z + 8.6, .26, .26]])
    for i in range(5):
        k.tube("staffknot%d" % i, "staff", "hand_r", [[x, y, z - 6.0 + i * 3.1, .37, .37], [x, y, z - 5.7 + i * 3.1, .37, .37]])
    k.along("cone", "cone", "hand_r", [(z + 8.4, x, y, .55, .55), (z + 9.4, x, y, .98, .98), (z + 10.8, x, y, .80, .80), (z + 12.2, x, y, .22, .22)], c=.3)
    for i in range(24):
        a, t = i * 2.4, i / 24
        w = 1.0 * math.sin((.18 + .72 * t) * math.pi) ** .6
        zz = z + 8.7 + 3.1 * t
        k.tube("scale%d" % i, "cone", "hand_r", [[x + math.sin(a) * w * .8, y + math.cos(a) * w * .8, zz, .28, .16], [x + math.sin(a) * w * 1.22, y + math.cos(a) * w * 1.22, zz + .55, .16, .10]], up=[r(math.sin(a)), r(math.cos(a)), 0])
    k.bone("ribbon", [x, y, z + 7.8], "hand_r")
    for i, s in enumerate((-1, 1)):
        k.tube("ribbon%d" % i, "ribbon", "ribbon", [[x, y, z + 7.8, .34, .08], [x + s * .9, y - .5, z + 6.6, .36, .06], [x + s * .8, y - .7, z + 4.6, .34, .06], [x + s * 1.5, y - .9, z + 3.0, .10, .04]], two_sided=True)
    # the piper's two pipes, at his lips on their own band
    lx, ly, lz = g["grip"]
    for i, s in enumerate((-1, 1)):
        k.tube("pipe%d" % i, "reed", "head", [[s * .18, hy - hh * .52, hz + hd * 1.05, .14, .14], [s * .46, hy - hh * 1.10, hz + hd * 1.05 + 2.0, .21, .21], [s * .80, hy - hh * 1.70, hz + hd * 1.05 + 4.1, .27, .27], [s * .84, hy - hh * 1.80, hz + hd * 1.05 + 4.5, .40, .40]])
        for j in range(4):
            t = .32 + .14 * j
            k.tube("pipering%d%d" % (i, j), "reed", "head", [[s * lerp(.18, .80, t), hy - hh * lerp(.52, 1.70, t), hz + hd * 1.05 + 4.1 * t, .29, .29], [s * lerp(.18, .80, t + .02), hy - hh * lerp(.52, 1.70, t + .02), hz + hd * 1.05 + 4.1 * t + .15, .29, .29]])
    # the bearer's skin: a goat entire, tied at the feet and neck, and full
    k.bone("skin", [0, sy, fs - 2.2], "chest")
    k.along("wineskin", "hide", "skin", [(-7.0, 0, sy - 2.6, 1.2, 1.7), (-5.6, 0, sy - 2.8, 2.6, 3.4), (-3.6, 0, sy - 2.6, 2.9, 3.6), (-1.7, 0, sy - 1.8, 1.7, 2.4)], c=1.4)
    k.tube("skinneck", "hide", "skin", [[.2, sy + .4, -3.6, 1.1, 1.0], [.6, sy + 2.4, -3.9, .62, .6], [.9, sy + 3.2, -3.7, .30, .30], [1.0, sy + 3.9, -3.5, .46, .46]])
    for n, (px, py, pz) in enumerate(((2.3, sy - .4, -3.6), (-2.3, sy - .4, -3.6), (2.2, sy - 5.6, -4.4), (-2.2, sy - 5.6, -4.4))):
        s = 1 if px > 0 else -1
        k.tube("skinleg%d" % n, "hide", "skin", [[px, py, pz, .7, .7], [px + s * 1.1, py - (.6 if n < 2 else 1.3), pz, .40, .40], [px + s * 1.7, py - (1.5 if n < 2 else 2.4), pz + .1, .30, .30]])
        k.tube("skintie%d" % n, "ribbon", "skin", [[px + s * .95, py - (.5 if n < 2 else 1.1), pz, .48, .48], [px + s * 1.2, py - (.7 if n < 2 else 1.5), pz, .46, .46]])
    k.tube("skinstrap_l", "hide", "chest", [[1.6, sy - 5.0, -1.9, .35, .1], [2.9, sy - 3.8, .2, .35, .1], [2.5, sy - .6, 2.4, .35, .1], [1.9, sy + 1.2, .8, .35, .1], [1.5, sy + .7, -1.8, .35, .1]], two_sided=True)
    # the dancer's mask, off some stage: a round mouth laughing wide, and holes
    mz = hz + hd * 1.42
    k.slices("maskface", "mask", "head", [(hy + hh * 1.0, 0, mz - 1.0, hw * .8, hd * .40), (hy + hh * .5, 0, mz - .55, hw * 1.18, hd * .50), (hy - hh * .3, 0, mz - .45, hw * 1.22, hd * .52), (hy - hh * 1.0, 0, mz - .6, hw * .85, hd * .42)], c=.9)
    k.block("maskmouth", "void", "head", [0, hy - hh * .46, mz + .42], (.92, .52, .2), c=.45)
    k.tube("masklip_t", "paint", "head", [[-1.15, hy - hh * .22, mz + .42, .15, .2], [0, hy - hh * .16, mz + .58, .16, .22], [1.15, hy - hh * .22, mz + .42, .15, .2]])
    k.tube("masklip_b", "paint", "head", [[-1.15, hy - hh * .25, mz + .42, .15, .2], [-.75, hy - hh * .74, mz + .5, .16, .2], [0, hy - hh * .86, mz + .54, .16, .2], [.75, hy - hh * .74, mz + .5, .16, .2], [1.15, hy - hh * .25, mz + .42, .15, .2]])
    k.mat("paint", "matte")
    k.block("maskeye_l", "void", "head", [.72, hy + hh * .24, mz + .46], (.34, .24, .16), rot=[0, 0, -18], c=.15)
    k.tube("maskbrow_l", "mask", "head", [[.25, hy + hh * .50, mz + .34, .15, .24], [.85, hy + hh * .66, mz + .30, .17, .26], [1.45, hy + hh * .40, mz + .1, .10, .14]])
    k.block("masknose", "mask", "head", [0, hy + hh * .06, mz + .55], (.34, .34, .36), c=.18)
    k.block("maskcheek_l", "paint", "head", [1.22, hy - hh * .12, mz + .16], (.32, .28, .12), c=.18)
    # colour
    k.tint("must", .8, ["jaw", "maw", "tache_*"], y=[-9, hy - hh * .4], soft=.4)
    k.tint("must", .62, ["torso"], z=[.5, 99], ax=[0, 1.7], spots={"scale": 1.0, "min": .46, "seed": 7, "stretch": [1, .25, 1]})
    k.tint("must", .6, ["palm_*", "finger*", "beard*"], spots={"scale": .6, "min": .5, "seed": 2})
    k.tint("inner", .5, ["nose", "cheek_*", "ear_*"], spots={"scale": .5, "min": .35, "seed": 8})
    k.tint("deep", .5, mats=["skin"], spots={"scale": 1.2, "min": .57, "seed": 5})
    k.tint("light", .4, ["torso", "arm_*"], n=[0, .5, .8], nmin=.6)
    k.tint("fur", .42, ["torso"], z=[.8, 99], ax=[0, 1.7], y=[g["chest_y"] - .6, sy - .2], spots={"scale": .28, "min": .5, "seed": 3})
    for m, a, b in (("fur", "fur_deep", "fur_light"), ("hair", "hair_deep", "fur")):
        k.tint(a, .6, mats=[m], spots={"scale": .55, "min": .52, "seed": 5, "stretch": [1, .4, 1]})
        k.tint(b, .45, mats=[m], spots={"scale": .5, "min": .58, "seed": 9, "stretch": [1, .4, 1]})
    k.tint("horn_deep", .75, ["hornring*"])
    k.tint("horn_deep", .5, ["horn_l"], spots={"scale": .4, "min": .5, "seed": 3})
    k.tint("hoof_light", .5, ["cloot*"], y=[1.0, 2])
    k.tint("vine_deep", .6, ["vineleaf*"], spots={"scale": .5, "min": .5, "seed": 3})
    k.tint("must", .4, ["vineleaf*"], spots={"scale": .7, "min": .62, "seed": 6})
    k.tint("grape_light", .6, ["grape*"], n=[.2, 1, .2], nmin=.6)
    k.tint("staff_deep", .6, ["staffknot*"])
    k.tint("cone_light", .6, ["scale*"], n=[0, 0, 1], nmin=.3)
    k.tint("reed_deep", .7, ["pipering*"])
    k.tint("hide_deep", .55, mats=["hide"], spots={"scale": 1.3, "min": .5, "seed": 4})
    k.tint("must", .6, ["skinneck"], y=[sy + 2.2, 99])
    k.tint("mask_deep", .5, ["mask*"], mats=["mask"], spots={"scale": .7, "min": .57, "seed": 3})
    k.looks({"piper": {"parts": ["pipe*"], "colors": {"fur": "#4a3a30", "fur_deep": "#231a14", "fur_light": "#77604c"}},
             "bearer": {"parts": ["wineskin", "skin*"], "colors": {"skin": "#a87650", "deep": "#6f482e", "light": "#c99a70", "fur": "#8d7a60", "fur_deep": "#54452f", "fur_light": "#bba884", "hair": "#8d8472", "hair_deep": "#544d40"}},
             "dancer": {"parts": ["mask*"], "colors": {"skin": "#cda07a", "deep": "#93674a", "light": "#e8c7a2", "fur": "#7c4526", "fur_deep": "#472412", "fur_light": "#ab6d42", "hair": "#6b3218", "hair_deep": "#3a190b"}}})
    k.armed = True
    hold = {"upper_arm_l": [-12, 0, 26], "lower_arm_l": [-46, 0, 0], "upper_arm_r": [-14, 0, 16], "lower_arm_r": [-52, 0, 0], "hand_r": [-20, 0, 0], "chest": [-4, 0, 0], "head": [2, 0, 6]}
    biped_clips(k, "beast", hold, ("slam", "sweep"), rest="sit", feed="work", dead="back", roar=26, look=12)
    u = k.u
    base = k.clips["stand"]["pose"]
    # they sway where they stand, and no two steps go the same way
    for c, a in (("stand", 1.0), ("walk", 1.7), ("run", 1.2)):
        k.clips[c]["osc"] += [{"bone": "body", "ch": "rz", "amp": r(4.0 * a), "at": .1}, {"bone": "body", "ch": "x", "amp": r(.55 * a * u), "at": .1}, {"bone": "chest", "ch": "ry", "amp": r(7 * a), "at": .35}, {"bone": "head", "ch": "rz", "amp": r(7 * a), "at": .55}, {"bone": "ear_l", "ch": "rz", "amp": 8, "k": 2}, {"bone": "ear_r", "ch": "rz", "amp": 8, "k": 2, "at": .3},
                              {"bone": "ribbon", "ch": "rx", "amp": 16, "k": 2}, {"bone": "skin", "ch": "rz", "amp": r(4 * a), "at": .2}]
    # he drinks it off, staff planted, before he puts his head down
    drink = mix(base, {"body": [-8, 0, 0, 0, 0, -.6 * u], "chest": [-22, 0, 0], "head": [-34, 0, -4], "jaw": [26, 0, 0], "upper_arm_l": [-112, 0, -16], "lower_arm_l": [-78, 0, 0], "hand_l": [-30, 0, 0]})
    butt = {"body": [26, 0, 0, 0, r(-1.9 * u), r(3.0 * u)], "chest": [26, 0, 0], "neck": [16, 0, 0], "head": [22, 0, 0], "upper_arm_l": [36, 0, 30], "lower_arm_l": [-30, 0, 0], "upper_arm_r": [34, 0, 24], "lower_arm_r": [-40, 0, 0], "hand_r": [30, 0, 0]}
    k.attack(1, drink, {"leg_l": [r(.6 * u), 0, r(1.0 * u)], "leg_r": [r(-.6 * u), 0, r(-1.0 * u)]}, butt, {"leg_l": [r(.5 * u), 0, r(2.6 * u)], "leg_r": [r(-.5 * u), 0, r(-1.8 * u)]}, .75, .4)
    # the dance: round upon one hoof, the other knee high
    a = mix(base, {"body": [0, 0, -8, 0, .6 * u, 0], "chest": [-8, -20, 0], "head": [-8, 14, 12], "upper_arm_l": [-140, 0, 34], "lower_arm_l": [-30, 0, 0]})
    b = mix(base, {"body": [0, 0, 8, 0, .6 * u, 0], "chest": [-8, 20, 0], "head": [-8, -14, -12], "upper_arm_r": [-100, 0, 30], "lower_arm_r": [-30, 0, 0], "hand_r": [30, 0, 0]})
    k.once("notice", [(0, base), (.2, a, {"leg_l": [0, r(3.6 * u), r(2.6 * u)]}), (.4, b, {"leg_r": [0, r(3.6 * u), r(2.6 * u)]}), (.6, a, {"leg_l": [0, r(3.6 * u), r(2.6 * u)]}), (.8, b, {"leg_r": [0, r(3.6 * u), r(2.6 * u)]}), (1, base)], 1.6)
    k.look = {"rim": .35, "eye_shine": .3}
    return k
