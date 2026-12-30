"""The beasts that one land has of its own (data/world/region_biomes: matter_hooks)."""
import math
import random

from beast_kit import beast_clips, on_head, wings
from monster_kit import *                                           # noqa: F401,F403
from monsters_beasts import bird
from odd_kit import stipple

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
