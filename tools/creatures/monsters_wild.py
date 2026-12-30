"""The wild and the uncanny: serpents and wyrms, things of deep water, hags, fey, the green lords of the wood, ghosts."""
from monster_kit import *                                           # noqa: F401,F403
from odd_kit import *                                               # noqa: F401,F403
from monsters_dead import corpse, helm, longhair, ragged, sleeves

SPECIES = {}


def monster(f):
    SPECIES[f.__name__] = f
    return f


# ------------------------------------------------------------------ serpents

def snake_head(k, s, eye="eye", hood=False, horns=False, wide=1.0):
    g = k.geo
    y, z = g["hy"], g["hz"]
    k.along("skull", "skin", "head", [(z - .6 * s, 0, y, 1.3 * s * wide, 1.1 * s), (z + 1.2 * s, 0, y + .25 * s, 2.1 * s * wide, 1.2 * s), (z + 3.0 * s, 0, y + .15 * s, 1.75 * s * wide, .95 * s), (z + 5.0 * s, 0, y - .1 * s, 1.15 * s * wide, .65 * s), (z + 5.9 * s, 0, y - .2 * s, .8 * s * wide, .4 * s)], c=.4 * s)
    k.bone("jaw", [0, y - .5 * s, z + .4 * s], "head")
    k.along("jaw", "belly", "jaw", [(z + .2 * s, 0, y - .95 * s, 1.5 * s * wide, .35 * s), (z + 3.0 * s, 0, y - .95 * s, 1.5 * s * wide, .32 * s), (z + 5.5 * s, 0, y - .75 * s, .8 * s * wide, .24 * s)], c=.12 * s)
    k.along("maw", "maw", "head", [(z + .6 * s, 0, y - .62 * s, 1.3 * s * wide, .16 * s), (z + 5.2 * s, 0, y - .5 * s, .7 * s * wide, .14 * s)])
    k.along("eye_l", eye, "head", [(z + 2.2 * s, 1.62 * s * wide, y + .62 * s, .36 * s, .3 * s), (z + 3.1 * s, 1.36 * s * wide, y + .55 * s, .34 * s, .28 * s)])
    k.tint("pupil", 1, ["eye_*"], z=[r(z + 2.52 * s), r(z + 2.78 * s)])
    k.along("brow_l", "skin", "head", [(z + 1.4 * s, 1.5 * s * wide, y + 1.15 * s, .55 * s, .22 * s), (z + 3.4 * s, 1.15 * s * wide, y + .95 * s, .4 * s, .16 * s)])
    k.tube("fang_l", "tooth", "head", [[.75 * s * wide, y - .5 * s, z + 4.6 * s, .16 * s, .16 * s], [.78 * s * wide, y - 1.2 * s, z + 4.7 * s, .13 * s, .13 * s], [.76 * s * wide, y - 1.9 * s, z + 4.4 * s, .03, .03]])
    k.tube("tongue", "tongue", "jaw", [[0, y - .6 * s, z + 3.4 * s, .16 * s, .06 * s], [0, y - .65 * s, z + 6.6 * s, .14 * s, .05 * s], [0, y - .9 * s, z + 7.8 * s, .1 * s, .05 * s]])
    k.life["points"] = {"head": {"bone": "head", "at": [0, r(y), r(z + 2 * s)]}}


def scaled(k, belly=True, seed=4, scale=1.5):
    """Belly plates below, scales above, a darker saddle along the back."""
    for m, kd in (("skin", "coat"), ("belly", "coat"), ("maw", "matte"), ("tooth", "matte"), ("tongue", "matte"), ("fin", "leather"), ("horn", "matte")):
        k.mat(m, kd)
    k.mat("eye", "eye", grain=0, top=0, under=0, edge=0)
    for c, v in (("maw", "#5a1f22"), ("tooth", "#ddd3b4"), ("tongue", "#8a2f38"), ("pupil", "#0d0a06"), ("eye", "#e8c03a"), ("horn", "#6b5d48"), ("fin", "#4b6b60")):
        k.colors.setdefault(c, v)
    k.tint("deep", .5, mats=["skin"], spots={"scale": scale, "max": .28, "min": -1, "kind": "cells", "seed": seed})
    if belly:
        k.tint("belly", .95, ["trunk"], n=[0, -1, 0], nmin=.35)
        k.tint("deep", .4, ["trunk"], n=[0, -1, 0], nmin=.35, spots={"scale": scale * .9, "min": .5, "seed": 2, "stretch": [0, 0, 1]})


@monster
def giant_serpent():
    k = Kit("giant_serpent", "A giant serpent: ten metres of it, green and gold-banded, as thick as a man at the middle, blunt-headed and unhurried. Looks: emerald, mud.", .5)
    k.colors.update({"skin": "#4f6b36", "deep": "#2c3f20", "light": "#8b9a4c", "belly": "#c2b57a", "band": "#b08d36", "band_deep": "#2a2112"})
    serpent(k, 9.0, 4, 11, lambda t: 1.3 + 2.1 * math.sin(math.pi * min(1, max(0, (t + 1) / 2.0)) ** .8) if t < .55 else 2.3 - .9 * (t - .55) / .45)
    snake_head(k, 1.35)
    scaled(k)
    k.tint("band", .9, ["trunk"], n=[0, 1, 0], nmin=-.3, spots={"scale": 5.2, "min": .54, "seed": 3, "stretch": [0, 0, 1]})
    k.tint("band_deep", .8, ["trunk"], n=[0, 1, 0], nmin=-.3, spots={"scale": 5.2, "min": .50, "max": .54, "seed": 3, "stretch": [0, 0, 1]})
    k.tint("band_deep", .8, ["skull"], ax=[r(1.1 * 1.35), 99], y=[r(k.geo["hy"] - .2), r(k.geo["hy"] + .9)])
    k.coats = {"emerald": {}, "mud": {"colors": {"skin": "#6b5a3a", "deep": "#3f3421", "belly": "#cfc096", "band": "#3f3020", "band_deep": "#201810"}}}
    k.look = {"rim": .3, "eye_shine": .8}
    return serpent_clips(k, lift=(-46, -30, 12, 28), level=36, stride=2.0)


@monster
def sea_serpent():
    k = Kit("sea_serpent", "A sea serpent: blue-black and weed-hung, a horse's length of neck out of the water, a finned crest that stands when it is roused, a long toothed head. Looks: deep, grey swell.", .75, 1.35)
    k.colors.update({"skin": "#2f4a5b", "deep": "#182a36", "light": "#6b8b94", "belly": "#a9b39a", "fin": "#3f7a78", "eye": "#c9f27a", "weed": "#4b5d2c"})
    serpent(k, 9.0, 5, 9, lambda t: 1.0 + 2.6 * math.sin(math.pi * ((t + 1) / 2.0)) ** .9 if t < .4 else 3.1 - 1.4 * (t - .4) / .6)
    snake_head(k, 1.6, wide=.85)
    scaled(k)
    k.mat("weed", "hair")
    g = k.geo
    for i in range(16):
        z = g["zf"] - 1 - i * 7.0
        t = z / (g["zf"] if z > 0 else -g["zb"])
        w = g["rad"](z)
        b = ("neck%d" % min(5, max(1, int(z / g["L"] + .5))) if z > g["L"] * .5 else ("body" if z > -g["L"] * .5 else "tail%d" % min(8, int(-z / g["L"] - .5))))
        k.tube("crest%d" % i, "fin", b, [[0, w * 1.7, z, .16, 2.4], [0, w * 1.8 + 2.8 - .10 * i, z - 1.8, .12, 1.7], [0, w * 1.8 + 5.4 - .22 * i, z - 4.0, .06, .3]], up=[0, 0, 1], two_sided=True)
        if i % 4 == 1:
            k.tube("weed%d_l" % i, "weed", b, [[w * .9, w * 1.4, z, .8, .1], [w * 1.25, w * .6, z - 1, .7, .1], [w * 1.2, .3, z - 2, .1, .05]], two_sided=True)
    y, z = g["hy"], g["hz"]
    for i, (dy, n) in enumerate(((1.2, 6.5), (.2, 6.0), (-.8, 4.6))):
        k.tube("frill%d_l" % i, "fin", "head", [[1.9, y + dy * .6, z + .4, .2, .9], [4.0, y + dy * 1.6, z - n * .5, .12, .9], [5.4, y + dy * 2.6, z - n, .05, .1]], two_sided=True)
    for i in range(5):
        k.tube("tooth%d_l" % i, "tooth", "head", [[1.45 - .14 * i, y - .7, z + 4.4 + i * 1.0, .2, .2], [1.5 - .14 * i, y - 2.0 + .1 * i, z + 4.5 + i * 1.0, .04, .04]])
    k.coats = {"deep": {}, "swell": {"colors": {"skin": "#6b7a80", "deep": "#414e54", "belly": "#c4c6b4", "fin": "#8a9a94"}}}
    k.look = {"rim": .4, "eye_shine": .9}
    return serpent_clips(k, lift=(-52, -32, 0, 22, 26), level=36, stride=2.6, attacks=("lunge", "lash"))


def round_maw(k, s, rows=2, tooth="tooth"):
    """A worm's mouth: a ring of flesh with teeth all round it, opened by four lips."""
    g = k.geo
    y, z = g["hy"], g["hz"]
    k.along("snout", "skin", "head", [(z - 1 * s, 0, y, 2.6 * s, 2.4 * s), (z + 2.6 * s, 0, y, 2.9 * s, 2.7 * s), (z + 4.2 * s, 0, y, 2.5 * s, 2.3 * s)], c=1.1 * s, caps=[False, False], two_sided=True)
    k.along("gullet", "maw", "head", [(z + .6 * s, 0, y, .9 * s, .8 * s), (z + 4.1 * s, 0, y, 2.3 * s, 2.1 * s)], c=.9 * s, caps=[True, False], two_sided=True)
    k.bone("jaw", [0, y - 2.0 * s, z + 2.4 * s], "head")
    k.along("lip", "skin", "jaw", [(z + 2.4 * s, 0, y - 2.2 * s, 2.0 * s, .7 * s), (z + 5.4 * s, 0, y - 1.9 * s, 1.4 * s, .5 * s), (z + 6.4 * s, 0, y - 1.5 * s, .7 * s, .3 * s)], c=.25 * s)
    for i, (dx, dy) in enumerate(((0, 2.0), (1.8, .4), (-1.8, .4))):
        k.along("petal%d" % i, "skin", "head", [(z + 3.0 * s, dx * s, y + dy * s, 1.1 * s, .8 * s), (z + 5.6 * s, dx * .85 * s, y + dy * .85 * s, .8 * s, .55 * s), (z + 6.8 * s, dx * .5 * s, y + dy * .6 * s, .35 * s, .25 * s)], c=.25 * s, mirror=False)
    for q in range(rows):
        n = 11 - q * 2
        for i in range(n):
            a = math.tau * (i + .5 * q) / n
            k.tube("ring%d_%d" % (q, i), tooth, "head", [[math.sin(a) * (2.2 - .5 * q) * s, y + math.cos(a) * (2.0 - .45 * q) * s, z + (4.1 - 1.3 * q) * s, .24 * s, .24 * s], [math.sin(a) * (1.1 - .3 * q) * s, y + math.cos(a) * (1.0 - .3 * q) * s, z + (4.9 - 1.3 * q) * s, .04, .04]])


@monster
def sand_wyrm():
    k = Kit("sand_wyrm", "A sand wyrm: eyeless, ringed and dun, plated like a dry river bed, a mouth that is all throat. Looks: dune, red desert.", .75, 1.9)
    k.colors.update({"skin": "#b0925f", "deep": "#73593a", "light": "#d6bd8c", "belly": "#c9ad7c", "maw": "#5f1f1c", "horn": "#8a6d45"})
    serpent(k, 8.0, 4, 9, lambda t: 1.4 + 2.2 * (1 - abs(min(0, t)) ** 1.6) if t < 0 else 3.6 - .5 * t, flat=.92)
    round_maw(k, 1.25, 3)
    scaled(k, belly=False)
    k.colors["maw"] = "#5f1f1c"
    g = k.geo
    for i in range(13):                                   # ring on ring of plate
        z = g["zf"] - 2 - i * 7.6
        w = g["rad"](z / (g["zf"] if z > 0 else -g["zb"]))
        L = g["L"]
        b = ("neck%d" % min(4, max(1, int(z / L + .5))) if z > L * .5 else ("body" if z > -L * .5 else "tail%d" % min(8, int(-z / L - .5))))
        k.along("plate%d" % i, "horn", b, [(z - 2.4, 0, w * .92, w * 1.04, w * .96), (z + 1.6, 0, w * .92, w * 1.16, w * 1.08)], c=w * .45, caps=[True, True])
        k.tint("light", .6, ["plate%d" % i], z=[r(z + .4), 99])
    k.tint("deep", .5, ["plate*"], spots={"scale": 1.8, "min": .56, "seed": 5})
    k.coats = {"dune": {}, "red": {"colors": {"skin": "#a3603a", "deep": "#653420", "light": "#cf9264", "horn": "#7a4128"}}}
    k.look = {"rim": .2}
    return serpent_clips(k, lift=(-50, -34, 8, 34), level=34, stride=2.4, attacks=("lunge", "lash"), roar=40)


def wyrm(sid, doc, colors, coats, attacks=("spew", "lunge")):
    k = Kit(sid, doc, 1.0, 2.1)
    k.colors.update(colors)
    serpent(k, 8.5, 5, 11, lambda t: .7 + 2.7 * (1 - abs(min(0, t)) ** 1.5) if t < 0 else 3.4 - 1.2 * t)
    scaled(k, scale=1.9)
    g = k.geo
    y, z = g["hy"], g["hz"]
    k.along("skull", "skin", "head", [(z - 1.6, 0, y + .1, 2.1, 2.0), (z + 1.4, 0, y + .5, 2.9, 2.4), (z + 4.2, 0, y + .2, 2.3, 1.8), (z + 6.4, 0, y - .3, 1.6, 1.25), (z + 10.2, 0, y - .4, 1.4, 1.1), (z + 11.6, 0, y - .3, 1.0, .85)], c=.6)
    k.bone("jaw", [0, y - 1.2, z + .8], "head")
    k.along("jaw", "belly", "jaw", [(z + .6, 0, y - 1.9, 2.2, .7), (z + 5.0, 0, y - 1.9, 1.7, .6), (z + 10.8, 0, y - 1.7, 1.0, .45)], c=.25)
    k.along("maw", "maw", "head", [(z + 1.0, 0, y - 1.35, 1.9, .3), (z + 10.6, 0, y - 1.35, .9, .25)])
    k.along("eye_l", "eye", "head", [(z + 3.2, 2.25, y + 1.1, .55, .4), (z + 4.6, 1.95, y + 1.0, .5, .38)])
    k.tint("pupil", 1, ["eye_*"], z=[r(z + 3.75), r(z + 4.05)])
    k.along("brow_l", "horn", "head", [(z + 1.6, 2.2, y + 2.0, .8, .4), (z + 5.2, 1.7, y + 1.6, .5, .25)])
    for i in range(6):
        zz = z + 5.0 + i * 1.05
        n = 1.9 if i == 5 else 1.1 + .3 * (i % 2)
        k.tube("tooth%d_l" % i, "tooth", "head", [[1.55 - .08 * i, y - 1.2, zz, .26, .26], [1.6 - .08 * i, y - 1.2 - n, zz + .1, .04, .04]])
        k.tube("ltooth%d_l" % i, "tooth", "jaw", [[1.35 - .08 * i, y - 1.5, zz - .4, .24, .24], [1.42 - .08 * i, y - .5, zz - .4, .04, .04]])
    k.life["points"] = {"head": {"bone": "head", "at": [0, r(y), r(z + 4)]}}
    k.coats = coats
    k.look = {"rim": .35, "eye_shine": 1.0}
    k.after = lambda: serpent_clips(k, lift=(-46, -34, -8, 24, 34), level=34, stride=3.2, attacks=attacks, wave=15)
    return k


def spine_of(k, name, mat, n, h, w, every=1.0, lean=1.0, start=None):
    g = k.geo
    z0 = start if start is not None else g["zf"] - 1
    for i in range(n):
        z = lerp(z0, g["zb"] * .92, i / (n - 1))
        t = z / (g["zf"] if z > 0 else -g["zb"])
        rad = g["rad"](z)
        L = g["L"]
        b = ("neck%d" % min(len(k.fore), max(1, int(z / L + .5))) if z > L * .5 else ("body" if z > -L * .5 else "tail%d" % min(len(k.aft) - 1, int(-z / L - .5))))
        q = h * (1.0 - .55 * abs(t))
        k.tube("%s%d" % (name, i), mat, b, [[0, rad * 1.6, z, w, q * .5], [0, rad * 1.75 + q * .55, z - q * lean * .4, w * .7, q * .32], [0, rad * 1.75 + q, z - q * lean, .06, .06]], up=[0, 0, 1])


@monster
def frost_wyrm():
    k = wyrm("frost_wyrm", "A frost wyrm: legless, white as the glacier it came out of, blades of blue ice down its back and a breath that stops rivers. Looks: glacier, black ice.",
             {"skin": "#b9c9d2", "deep": "#7b95a5", "light": "#e6eff2", "belly": "#d3dfe2", "ice": "#9fd6ec", "ice_deep": "#5fa0c2", "eye": "#5fe0ff", "horn": "#dcebf0", "maw": "#2f5a73", "frost": "#f0f6f8"},
             {"glacier": {}, "black_ice": {"colors": {"skin": "#4b6272", "deep": "#2b3c49", "light": "#8aa5b3", "belly": "#8fa5ae", "ice": "#7fc6e6"}}})
    k.mat("ice", "metal", grain=.05, top=.14)
    spine_of(k, "blade", "ice", 24, 6.4, .55, lean=.7)
    y, z = k.geo["hy"], k.geo["hz"]
    for i, (dx, dy, n) in enumerate(((1.0, 1.6, 8.0), (2.2, .6, 7.0), (2.4, -.6, 5.4))):
        k.tube("icehorn%d_l" % i, "ice", "head", [[1.4 + dx * .4, y + 1.4 * dy, z + .2, .8, .8], [1.8 + dx * 1.2, y + dy * 2.4 + 1.0, z - n * .5, .55, .55], [2.0 + dx * 1.6, y + dy * 3.4 + 1.8, z - n, .05, .05]])
    for i in range(3):
        k.tube("beard%d" % i, "ice", "jaw", [[(i - 1) * .8, y - 2.4, z + 7.6 - abs(i - 1), .35, .35], [(i - 1) * .9, y - 5.4 + abs(i - 1), z + 7.0, .04, .04]])
    k.tint("ice_deep", .55, mats=["ice"], spots={"scale": 1.4, "min": .55, "seed": 4})
    k.tint("frost", .7, mats=["skin"], n=[0, 1, 0], nmin=.3, spots={"scale": 2.2, "min": .5, "seed": 12})
    return k.after()


@monster
def magma_wyrm():
    k = wyrm("magma_wyrm", "A magma wyrm: basalt plates riding on a body of slow fire, brighter where it bends, a crown of black horn. Looks: black, rust.",
             {"skin": "#2f2826", "deep": "#171312", "light": "#5a463c", "belly": "#e0682a", "glowin": "#ff8a2e", "eye": "#ffe07a", "horn": "#1f1a19", "maw": "#ff7a22", "plate": "#3a312e", "fin": "#1f1a19"},
             {"black": {}, "rust": {"colors": {"skin": "#5a3226", "deep": "#2f1813", "plate": "#6b3b2b", "light": "#8f5a42"}}})
    k.mats["belly"] = {"kind": "glow", "color": "glowin"}
    k.mats["maw"] = {"kind": "glow", "color": "glowin"}
    k.mat("glowin", "glow", grain=.25, top=0, under=0, edge=0)
    k.mat("plate", "matte")
    k.paint = [q for q in k.paint if q.get("color") != "belly"]
    g = k.geo
    for i in range(17):                                   # basalt rides on fire: a bright band shows between plates
        z = lerp(g["zf"] - 2, g["zb"] * .9, i / 16)
        t = z / (g["zf"] if z > 0 else -g["zb"])
        w = g["rad"](z)
        L = g["L"]
        b = ("neck%d" % min(5, max(1, int(z / L + .5))) if z > L * .5 else ("body" if z > -L * .5 else "tail%d" % min(10, int(-z / L - .5))))
        k.along("slab%d" % i, "plate", b, [(z - 2.6, 0, w * 1.0, w * 1.12, w * .92), (z + 2.2, 0, w * 1.02, w * 1.24, w * 1.04)], c=w * .5)
        k.along("seam%d" % i, "glowin", b, [(z - 3.6, 0, w * .9, w * 1.03, w * .9), (z - 2.4, 0, w * .9, w * 1.05, w * .92)], c=w * .45)
    spine_of(k, "crag", "horn", 18, 5.0, .8, lean=.5)
    y, z = g["hy"], g["hz"]
    for i, (dx, dy, n) in enumerate(((.8, 1.8, 9.0), (2.0, 1.0, 8.0), (2.8, -.2, 6.0), (2.4, -1.4, 4.4))):
        k.tube("horn%d_l" % i, "horn", "head", [[1.4 + dx * .4, y + 1.2 * dy, z, .95, .95], [2.0 + dx * 1.2, y + dy * 2.2 + 1.0, z - n * .5, .65, .65], [2.0 + dx * 1.5, y + dy * 2.6 + 2.8, z - n, .06, .06]])
    k.tint("glowin", .9, ["skull"], spots={"scale": 2.0, "max": .08, "min": -1, "kind": "cells", "seed": 12})
    k.tint("deep", .6, ["slab*"], spots={"scale": 1.8, "min": .5, "seed": 3})
    return k.after()


@monster
def naga():
    k = Kit("naga", "A naga: a grave gold-collared woman to the hips and a green-and-gold serpent below them, a cobra's hood spread behind her head, a curved blade in her hand. Looks: jade, sunset, ivory.", .3, 1.12)
    H = 33.0
    biped(k, H=H, hip=.50, sh=3.7, shy=.785, fore=(.3, .8), chest=(2.6, 1.7), waist=(1.75, 1.25), hips=(2.3, 1.7), head=(1.6, 2.0, 1.75), head_y=30.6, neck_y=26.8, arm=.28, thick=.72, splay=.5, claw=.5)
    no_legs(k)
    std_mats(k, skin="#8f7a4e", deep="#5f4f30", light="#b8a06c", inner="#8a5a40", hair="#1c1a16", hair_deep="#0d0c0a", scale="#3f6b4a", scale_deep="#22402b", belly="#cdb878", band="#b08d36", gold="#c29a42", gem="#3fa08a", eye="#f0c22c", lips="#7a3f38", iron="#a8a69a", wrap="#2c221a", silk="#6b2a3a", silk_deep="#3d1520")
    for m, kd in (("scale", "coat"), ("gold", "metal"), ("gem", "glow"), ("hair", "hair"), ("iron", "metal"), ("wrap", "leather"), ("silk", "matte"), ("belly", "coat")):
        k.mat(m, kd)
    fairface(k, stern=1.0)
    g = k.geo
    hy, hz, hw, hh, hd, hip = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"], g["hip"]
    # below the hips: down in a curve, then away along the ground
    path = [(hip + 1.5, 0, 2.5, "body"), (hip - 3, -.6, 2.9, "body"), (hip * .52, -2.2, 3.2, "tail0"), (hip * .24, -6.0, 3.3, "tail1"), (3.1, -12, 3.2, "tail2"), (2.8, -19, 2.9, "tail3"), (2.4, -27, 2.4, "tail4"), (1.9, -35, 1.9, "tail5"), (1.4, -43, 1.4, "tail6"), (.9, -51, .9, "tail7"), (.4, -59, .12, "tail7")]
    k.bone("tail0", [0, hip * .62, -1.2], "body")
    for i, (y, z) in enumerate(((hip * .30, -4.6), (3.6, -9.5), (2.9, -16), (2.6, -23), (2.1, -31), (1.6, -39), (1.1, -47))):
        k.bone("tail%d" % (i + 1), [0, y, z], "tail%d" % i)
    k.tube("coil", "scale", None, [[0, y, z, w, w * .92] for y, z, w, _ in path], bones=[q[3] for q in path], up=[0, 0, 1])
    for sx in (.55, .8):                                  # rounded: the same skin again, turned
        k.tube("coil%d" % int(sx * 100), "scale", None, [[0, y, z, w * (1.22 if sx < .7 else .72), w * (.62 if sx < .7 else 1.16)] for y, z, w, _ in path], bones=[q[3] for q in path], up=[0, 0, 1])
    k.tint("scale_deep", .7, ["coil*"], spots={"scale": 1.3, "max": .28, "min": -1, "kind": "cells", "seed": 4})
    k.tint("band", .9, ["coil*"], spots={"scale": 4.2, "min": .58, "seed": 3, "stretch": [0, .6, 1]})
    k.tint("belly", .95, ["coil*"], ax=[0, 1.1], y=[2.0, 99], z=[-1.0, 99])
    for i, (dy, w) in enumerate(((2.2, 2.8), (.4, 3.9), (-1.8, 3.9), (-3.8, 2.6))):          # the hood
        k.tube("hood%d_l" % i, "scale", "head", [[.4, hy + dy, hz - 1.6, 1.15, .22], [w * .6, hy + dy, hz - 1.3, 1.2, .18], [w, hy + dy - .3, hz - .5, .8, .1]], up=[0, 0, 1], two_sided=True)
    k.tint("band", .9, ["hood1_*", "hood2_*"], ball={"at": [2.3, r(hy - .6), r(hz - 1)], "r": [1.0, 1.1, 2]})
    k.tint("scale_deep", .6, ["hood*"], spots={"scale": .8, "max": .28, "min": -1, "kind": "cells", "seed": 4})
    k.slices("cap", "hair", "head", [(hy + hh * 1.05, 0, hz - .3, hw * .66, hd * .64), (hy + hh * .6, 0, hz - .2, hw * 1.05, hd * .96), (hy - hh * .5, 0, hz - .8, hw * 1.02, hd * .6)], c=.5)
    k.cut("cap", z=[hz + hd * .35, 99], y=[0, hy + hh * .62])
    for i in range(5):
        a = (i - 2) * .5
        k.tube("diadem%d" % i, "gold", "head", [[math.sin(a) * hw * 1.05, hy + hh * .52, hz - .2 + math.cos(a) * hd * 1.08, .3, .12], [math.sin(a) * hw * 1.15, hy + hh * (.95 + .25 * (2 - abs(i - 2))), hz - .3 + math.cos(a) * hd * 1.12, .06, .06]])
    k.block("diademgem", "gem", "head", [0, hy + hh * .62, hz + hd * 1.1], (.2, .24, .1), rot=[0, 0, 45])
    k.slices("bodice", "silk", "chest", [(g["sy"] - 1.0, 0, g["fs"] * .8, 2.9, 1.95, {"bone": "chest"}), (g["chest_y"] - .8, 0, .2, 2.65, 1.75, {"bone": "chest"}), (g["waist_y"] + .8, 0, .1, 2.0, 1.45, {"bone": "spine"})], c=.8, two_sided=True)
    k.slices("collar", "gold", "chest", [(g["neck_y"] + .5, 0, g["fs"], 1.2, 1.15), (g["sy"] - 1.0, 0, g["fs"] * .8 + .1, 3.0, 2.05)], c=.8, two_sided=True, caps=[False, False])
    k.slices("girdle", "gold", "body", [(hip + 1.7, 0, 0, 2.7, 2.65), (hip + .7, 0, 0, 2.95, 2.9)], c=.9)
    k.block("girdlegem", "gem", "body", [0, hip + 1.2, 2.9], (.45, .4, .14))
    k.slices("cuff_l", "gold", "lower_arm_l", [(g["wrist"][1] + 1.7, g["wrist"][0], g["wrist"][2] - .1, .62, .66), (g["wrist"][1] + .4, g["wrist"][0], g["wrist"][2], .58, .62)], c=.2)
    sword(k, "blade", length=12.5, width=.55, curve=1.0, hilt="wrap")
    k.tint("silk_deep", .6, ["bodice"], spots={"scale": 1.0, "min": .52, "seed": 5})
    k.tint("scale", .7, ["arm_*", "torso"], y=[0, r(g["sy"] - 1)], spots={"scale": 1.0, "min": .70, "kind": "cells", "seed": 15})
    k.tint("gem", 1, ["collar"], spots={"scale": 1.1, "min": .86, "kind": "cells", "seed": 5})
    k.coats = {"jade": {}, "sunset": {"colors": {"scale": "#8a3f2a", "scale_deep": "#4f2015", "band": "#d29a3c", "skin": "#9a6b45", "deep": "#65432a", "light": "#c4946a", "silk": "#2f4a5b", "silk_deep": "#182a36"}},
               "ivory": {"colors": {"scale": "#b5ad96", "scale_deep": "#7d765f", "band": "#5b7a78", "skin": "#c4ab8e", "deep": "#8f7a60", "light": "#dcc8ae", "hair": "#d6cfbf", "hair_deep": "#a59d8a"}}}
    biped_clips(k, "stiff", {"upper_arm_*": [2, 0, 14], "lower_arm_l": [-70, 0, 0], "hand_l": [20, 0, 0], "lower_arm_r": [-44, 0, 0], "hand_r": [-10, 0, 0]}, ("sweep", "chop"), rest="none", feed="still", dead="front", roar=0, look=9)
    snake_tail(k, 8)
    k.look = {"rim": .35, "eye_shine": .8}
    return k


def snake_tail(k, n, wave=15):
    """A biped's clips on a serpent's tail: the body sways, the tail follows in a wave, and rests in a coil."""
    k.unsettled = True
    stand = {"tail2": [0, 24, 0], "tail3": [0, 22, 0], "tail4": [0, -26, 0], "tail5": [0, -34, 0], "tail6": [0, 20, 0], "tail7": [0, 30, 0]}
    for c in ("stand", "walk", "run", "feed"):
        d = k.clips[c]
        d.pop("legs", None)
        a = {"stand": 3, "feed": 3, "walk": wave, "run": wave * 1.3}[c]
        d["pose"] = mix(d.get("pose", {}), stand)
        d["pose"]["body"] = [0, 0, 0, 0, 0, 0]
        d["osc"] = [o for o in d["osc"] if o.get("bone") != "body"] + [{"bone": "body", "ch": "rz", "amp": 2}, {"bone": "body", "ch": "x", "amp": .6 if c != "stand" else .25, "at": .2}] + [{"bone": "tail%d" % i, "ch": "ry", "amp": a, "at": r(.14 * i)} for i in range(1, n)]
    for c in ("notice", "rear", "strike", "rear2", "strike2", "hurt", "dead"):
        for q in k.clips[c]["keys"]:
            p = q.setdefault("pose", {})
            q.pop("feet", None)
            b = p.get("body", [0, 0, 0])
            p["body"] = [r(b[0] * .5), r(b[1] * .4), 0, 0, 0, 0]
            q["pose"] = mix(p, stand, {"tail0": [r(-b[0] * .5), 0, 0]})
    arms = {"upper_arm_*": [8, 0, 34], "lower_arm_*": [-20, 0, 0], "head": [10, 24, 0]}
    k.once("dead", [(0, k.clips["dead"]["keys"][0]["pose"]), (.45, mix(stand, {"body": [24, 0, 10], "tail0": [-20, 0, 0], "chest": [20, 0, 0], "head": [20, 0, 0]})),
                    (1, mix(stand, arms, {"body": [84, 0, 0, 0, r(-k.geo["hip"] + 2.6), 3], "tail0": [-52, 0, 0, 0, 0, 0], "tail1": [-22, 0, 0], "tail2": [-10, 24, 0]}), None, 1)], 1.1)
    k.long = True
    turn = 300.0 / (n - 2)
    k.loop("rest", mix({"chest": [16, 0, 0], "head": [22, 0, 0], "upper_arm_*": [-30, 0, 10], "lower_arm_*": [-60, 0, 0]}, {"tail%d" % i: [0, r(turn), 0] for i in range(2, n)}), [{"bone": "chest", "ch": "rx", "amp": 1.6}], 5.5)


# ------------------------------------------------------------------ the water

@monster
def pike_monster():
    k = Kit("pike_monster", "A lake pike grown past all reason: green-gold bars, an underslung jaw of needles, an old hook and line still in its lip. Looks: green, grey.", .5, 1.5)
    k.colors.update({"skin": "#5f6b3a", "deep": "#353f20", "light": "#a8a860", "belly": "#cfc9a0", "fin": "#8a5a34", "eye": "#f0c83c", "tooth": "#e0dac0", "maw": "#6b2a2a", "iron": "#8a8378"})
    serpent(k, 6.0, 2, 4, lambda t: .7 + 2.0 * (1 - abs(min(0, t)) ** 2.2) if t < 0 else 2.7 - .4 * t, flat=1.25, c=.5)
    g = k.geo
    y, z = g["hy"], g["hz"]
    k.along("skull", "skin", "head", [(z - .4, 0, y, 2.2, 2.7), (z + 2.6, 0, y + .5, 2.0, 1.8), (z + 6.0, 0, y + .3, 1.6, .9), (z + 9.4, 0, y + .1, 1.3, .5)], c=.6)
    k.bone("jaw", [0, y - .8, z + .4], "head")
    k.along("jaw", "belly", "jaw", [(z - .2, 0, y - 1.5, 1.9, 1.1), (z + 4.0, 0, y - 1.2, 1.7, .7), (z + 10.4, 0, y - .7, 1.2, .5)], c=.3)
    k.along("maw", "maw", "head", [(z + 1.0, 0, y - .7, 1.6, .3), (z + 9.0, 0, y - .4, 1.0, .2)])
    k.along("eye_l", "eye", "head", [(z + 2.4, 1.9, y + 1.3, .4, .5), (z + 3.6, 1.75, y + 1.2, .4, .5)])
    k.tint("pupil", 1, ["eye_*"], z=[r(z + 2.8), r(z + 3.3)], y=[r(y + 1.0), r(y + 1.5)])
    for i in range(8):
        zz = z + 3.6 + i * .85
        k.tube("tooth%d_l" % i, "tooth", "jaw", [[1.45 - .05 * i, y - .7, zz, .14, .14], [1.42 - .05 * i, y + .5 + .5 * (i % 3 == 0), zz - .2, .03, .03]])
        k.tube("utooth%d_l" % i, "tooth", "head", [[1.35 - .05 * i, y - .1, zz - .3, .12, .12], [1.33 - .05 * i, y - 1.0, zz - .4, .03, .03]])
    scaled(k, scale=1.0)
    k.colors["maw"] = "#6b2a2a"
    fin = lambda n, b, a, c, w0, w1, **kw: k.tube(n, "fin", b, [a + [.14, w0], [lerp(a[i], c[i], .5) for i in range(3)] + [.12, lerp(w0, w1, .5)], c + [.05, w1]], up=[0, 0, 1], two_sided=True, **kw)   # noqa: E731
    fin("dorsal", "tail2", [0, 5.6, -15], [0, 9.4, -19], 2.4, 1.6)
    fin("anal", "tail2", [0, .8, -15], [0, -1.6, -19], 1.8, 1.2)
    fin("pect_l", "neck2", [2.2, 1.6, 9], [5.4, .5, 6], 1.3, .9)
    fin("pelv_l", "tail0", [2.0, 1.0, -6], [4.2, .1, -9], 1.1, .8)
    fin("caud0", "tail3", [0, 3.6, -26], [0, 9.0, -32], 1.4, 3.4)
    fin("caud1", "tail3", [0, 3.0, -26], [0, -1.4, -32], 1.4, 3.0)
    k.mat("iron", "metal")
    k.tube("hook", "iron", "jaw", [[1.4, y - .5, z + 9.4, .1, .1], [2.2, y - 1.4, z + 9.6, .1, .1], [1.8, y - 2.2, z + 9.2, .1, .1], [1.2, y - 1.6, z + 9.0, .03, .03]])
    k.tint("light", .85, ["trunk"], spots={"scale": 3.4, "min": .56, "seed": 5, "stretch": [0, .25, 1]})
    k.tint("deep", .8, ["dorsal", "caud*", "anal"], spots={"scale": 1.4, "min": .56, "seed": 3})
    k.coats = {"green": {}, "grey": {"colors": {"skin": "#5f6a68", "deep": "#343d3c", "light": "#9aa59c", "fin": "#6b4a3a"}}}
    k.look = {"rim": .4, "eye_shine": .9}
    serpent_clips(k, lift=(-3, 0), level=0, stride=1.6, wave=16, roar=30, attacks=("lunge", "lash"))
    hover(k, 0.0, .4)
    k.loop("rest", {}, [{"bone": n, "ch": "ry", "amp": 3, "at": .1 * i} for i, n in enumerate(k.aft)], 4.0)
    return k


@monster
def giant_leech():
    k = Kit("giant_leech", "A giant leech: as long as a forearm and then as long again, oil-black with an amber stripe, a sucker at each end and three rows of teeth in one of them. Looks: black, blood-fed.", .2, .34)
    k.colors.update({"skin": "#2b2620", "deep": "#15120f", "light": "#6b5a3a", "belly": "#6b5236", "stripe": "#b0742c", "maw": "#8a2a2a", "tooth": "#d9cfb4"})
    serpent(k, 5.0, 3, 5, lambda t: 1.5 + 1.8 * math.cos(t * 1.25) ** 1.2, flat=.62, c=.6)
    round_maw(k, .82, 3)
    scaled(k, belly=True, scale=2.2)
    k.paint = [q for q in k.paint if q.get("spots", {}).get("kind") != "cells"]
    k.tint("deep", .7, ["trunk"], spots={"scale": 1.0, "min": .5, "seed": 2, "stretch": [0, 0, 1]})
    k.tint("stripe", .95, ["trunk"], n=[0, 1, 0], nmin=.1, ax=[1.0, 1.5])
    k.along("sucker", "belly", "tail4", [(k.geo["zb"] - .6, 0, .9, 2.0, .8), (k.geo["zb"] + .8, 0, .9, 1.2, .8)], c=.4)
    k.coats = {"black": {}, "fed": {"colors": {"skin": "#5a2320", "deep": "#2f100f", "stripe": "#c98a3c", "belly": "#8a4a3a"}}}
    k.look = {"rim": .6}
    return serpent_clips(k, lift=(-34, -30, 22), level=24, stride=.35, wave=9, roar=30, attacks=("lunge", "lash"))


@monster
def kraken_spawn():
    k = Kit("kraken_spawn", "A kraken's spawn: a boat's length of wet muscle, violet-brown and pale beneath, eight arms and a parrot's beak at the root of them, one great slotted eye to each side. Looks: violet, brick, pale.", .75, 1.7)
    k.colors.update({"skin": "#5a3f56", "deep": "#33232f", "light": "#8f6a80", "belly": "#c9a3a0", "sucker": "#e0c4ba", "eye": "#e8c84a", "pupil": "#0d0a0c", "beak": "#2a2018", "maw": "#5a1a22"})
    for m, kd in (("skin", "coat"), ("belly", "coat"), ("sucker", "matte"), ("beak", "matte"), ("maw", "matte"), ("eye", "eye")):
        k.mat(m, kd)
    k.finish["eye"] = {"grain": 0, "top": 0, "under": 0, "edge": 0}
    k.u, k.geo = 3.0, {}
    k.bone("body", [0, 7, 0])
    k.bone("head", [0, 9, -2], "body")
    k.bone("mantle", [0, 11, -5], "head")
    k.bone("jaw", [0, 6, 3], "body")
    k.along("headmass", "skin", "body", [(-5, 0, 8.5, 4.6, 4.2), (0, 0, 8, 5.6, 4.6), (4.6, 0, 6.6, 4.6, 3.6), (6.4, 0, 5.8, 3.2, 2.6)], c=2.0)
    k.along("mantle", "skin", "mantle", [(-26, 0, 19.5, .4, .4), (-23, 0, 18.8, 2.6, 2.2), (-17, 0, 16.6, 5.2, 4.6), (-10, 0, 13.6, 6.0, 5.4), (-4, 0, 10.0, 5.0, 4.6)], c=2.2)
    for sx in ("l",):
        k.tube("sidefin_l", "skin", "mantle", [[4.4, 17, -16, .4, 3.0], [8.6, 18.4, -18.5, .3, 3.0], [11.0, 19.4, -21, .1, .6]], up=[0, 1, 0], two_sided=True)
    k.along("eye_l", "eye", "body", [(-.8, 5.0, 10.0, .9, 1.4), (2.0, 5.0, 9.8, .9, 1.4)], c=.35)
    k.along("lid_l", "skin", "body", [(-1.6, 5.1, 11.6, 1.2, .6), (2.8, 5.0, 11.3, 1.1, .5)])
    k.tint("pupil", 1, ["eye_*"], y=[9.6, 10.3], z=[-.6, 1.8])
    k.tube("beak_up", "beak", "body", [[0, 6.4, 5.6, 1.5, 1.1], [0, 5.8, 8.0, .9, .8], [0, 4.4, 8.8, .1, .1]])
    k.tube("beak_lo", "beak", "jaw", [[0, 4.4, 5.4, 1.2, .8], [0, 4.0, 7.4, .6, .5], [0, 4.6, 8.2, .08, .08]])
    for i, h in enumerate((24, 62, 104, 146, -24, -62, -104, -146)):
        a = math.radians(h)
        nm = "arm%d" % i
        pts = tentacle(k, nm, [math.sin(a) * 3.4, 4.0, math.cos(a) * 3.6 + .6], h, 5, 7.6 if i % 4 else 8.8, 2.1, .5, "skin", rise=-.5)
        for j in range(8):                                # suckers in pairs under the arm
            t = (j + .8) / 9
            p = pts[min(len(pts) - 2, int(t * (len(pts) - 1)))]
            k.block("suck%d_%d" % (i, j), "sucker", "%s_%d" % (nm, min(4, int(t * 5))), [p[0], p[1] - p[4] * .98, p[2]], (p[3] * .5, .16, p[3] * .5), rot=[0, h, 0], mirror=False)
    k.tint("deep", .6, mats=["skin"], spots={"scale": 2.4, "min": .55, "seed": 5})
    k.tint("light", .5, mats=["skin"], spots={"scale": 1.4, "min": .76, "kind": "cells", "seed": 9})
    k.tint("belly", .8, ["arm*", "headmass"], n=[0, -1, 0], nmin=.5)
    k.coats = {"violet": {}, "brick": {"colors": {"skin": "#8a3f30", "deep": "#50221a", "light": "#bf7458"}}, "pale": {"colors": {"skin": "#a59a94", "deep": "#6b615e", "light": "#cfc6bf"}}}
    k.look = {"rim": .5, "eye_shine": .8}
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, 9, 3]}}}
    return arms_clips(k, up=(26, 18, -26, -34, -20), attacks=((0, 4), "all"), sink=3.0, walk=1.8, roar=34, wave=11)


@monster
def nixie():
    k = Kit("nixie", "A nixie: a green-pale girl with lake weed in her long hair, gills at her throat, webbed hands, a wet shift, and nothing in her smile. Looks: weed-green, moonlit, dark.", .22)
    biped(k, H=26.0, hip=.475, sh=2.85, shy=.765, fore=(.4, .9), chest=(2.05, 1.4), waist=(1.45, 1.1), hips=(2.05, 1.4), head=(1.45, 1.85, 1.6), arm=.32, thick=.62, splay=.5, hand=.92, claw=.3, fingers=4, foot=(.75, 2.1, .4), toes=3, round=.46)
    std_mats(k, skin="#a3b89a", deep="#6b8570", light="#c6d3b8", inner="#7a9a86", hair="#4a5f38", hair_deep="#273520", eye="#4fd6b8", lips="#6f7f78", shift="#8fa39a", shift_deep="#5c7068", weed="#3f5a2a", pearl="#dcded2", fin="#7fae9c")
    for m, kd in (("hair", "hair"), ("shift", "matte"), ("weed", "hair"), ("pearl", "matte"), ("fin", "leather")):
        k.mat(m, kd)
    fairface(k)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.bone("sway", [0, g["hip"], 0], "body")
    tresses(k, g["hip"] + 1.0, w=1.15)
    ragged(k, "shift", "shift", y1=g["hip"] - 7.0, w=1.02, hem=.35)
    for i, (x, y, n) in enumerate(((1.0, hh * .7, 8), (1.45, hh * .2, 9.5), (.5, hh * .95, 11))):
        k.tube("weed%d_l" % i, "weed", "head", [[x, hy + y, hz + .5 - i * .6, .26, .07], [x * 1.45, hy + y - n * .5, hz + .1 - i * .8, .3, .07], [x * 1.3, hy + y - n, hz - .2 - i * .8, .05, .04]], two_sided=True)
    k.tube("earfin_l", "fin", "head", [[hw * .95, hy + .1, hz - .1, .12, .5], [hw * 1.5, hy + .5, hz - .7, .08, .75], [hw * 1.95, hy + 1.0, hz - 1.4, .03, .2]], up=[0, 1, 0], two_sided=True)
    k.tube("webhand_l", "fin", "hand_l", [[g["wrist"][0], g["wrist"][1] - 1.4, g["wrist"][2] - .7, .05, .5], [g["wrist"][0], g["wrist"][1] - 1.5, g["wrist"][2] + .8, .05, .5]], up=[0, 1, 0], two_sided=True)
    for i in range(3):
        k.tint("deep", .8, ["neck"], y=[r(g["neck_y"] + .1 + i * .4), r(g["neck_y"] + .25 + i * .4)], ax=[.5, 9])
    k.tint("fin", .6, ["torso", "arm_*", "leg_*"], spots={"scale": .7, "min": .74, "kind": "cells", "seed": 4})
    k.tint("deep", .5, ["shift"], y=[0, r(g["hip"] - 4)], soft=2)
    for i in range(3):
        k.block("pearl%d" % i, "pearl", "chest", [(i - 1) * .6, g["sy"] - .3 - (.35 if i == 1 else 0), g["fs"] + 1.55], (.16, .16, .16), c=.05)
    k.coats = {"weed": {}, "moonlit": {"colors": {"skin": "#b5c2c9", "deep": "#7b8c96", "light": "#d9e2e5", "hair": "#c4cdc9", "hair_deep": "#8d9a98", "eye": "#8fd6f2", "shift": "#7d8fa0", "shift_deep": "#4f5f70"}}, "dark": {"colors": {"skin": "#6f8a7a", "deep": "#445a4e", "light": "#93ab98", "hair": "#1c2420", "hair_deep": "#0c100e", "eye": "#d6e85a"}}}
    biped_clips(k, "man", {"upper_arm_*": [2, 0, 10], "lower_arm_*": [-28, 0, 0], "head": [0, 0, 5]}, ("cast", "claw"), rest="sit", feed="still", dead="back", roar=0, look=10)
    k.look = {"rim": .5, "eye_shine": 1.0}
    return k


# ------------------------------------------------------------------ hags and fey

def hag_body(sid, doc, colors, extra, looks, **o):
    k = Kit(sid, doc, .22)
    biped(k, **dict(dict(H=27.0, hip=.42, sh=3.2, shy=.68, fore=(2.6, 5.4), chest=(2.5, 1.8), waist=(1.9, 1.5), hips=(2.3, 1.7), belly=(2.1, 1.9, .5), head=(1.75, 2.05, 1.8), neck_y=19.4, head_y=20.8, arm=.40, thick=.66, splay=.8, hand=1.12, claw=.75, fingers=4, foot=(.95, 2.5, .5), toes=3, toe_claw=.4, round=.46), **o))
    std_mats(k, **dict(dict(skin="#8a8a62", deep="#565438", light="#aeac82", inner="#8f5a46", hair="#9a968a", hair_deep="#625e54", cloth="#3f3a44", cloth_deep="#211e25", shawl="#5a3f36", shawl_deep="#33221c", rag="#4a463c", rag_deep="#29261f", bone="#b9ab88", rope="#6f5f42", wood="#4a3828", wrap="#2c221a", eye="#d9e06a", tooth="#a89a5a", claw="#2a241c", wart="#6b6a44"), **colors))
    for m, kd in (("hair", "hair"), ("cloth", "matte"), ("shawl", "matte"), ("rag", "matte"), ("bone", "matte"), ("rope", "matte"), ("wood", "matte"), ("wrap", "leather")):
        k.mat(m, kd)
    face(k, crown=.86, nose="hook", nose_size=(1.75, 1.0), ear="long", ear_len=.4, ear_up=.1, eye=(.42, .06, .16, .11), jaw=(.74, .42, 1.12), brow=(.86, .26, .18), tusks=[(.38, .55, .13, True)], cheek=1.04)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.bone("sway", [0, g["hip"], 0], "body")
    k.bone("sway2", [0, hy, hz - hd * .6], "head")
    longhair(k, "hair", y1=hy - hh * 3.1, w=1.2)
    k.tube("lock_l", "hair", "sway2", [[hw * 1.0, hy + hh * .4, hz + .3, .4, .3], [hw * 1.35, hy - hh * .8, hz + .5, .42, .3], [hw * 1.2, hy - hh * 2.6, hz + .7, .05, .05]])
    k.slices("gown", "cloth", "chest", [(g["sy"] + .7, 0, g["fs"], 2.2, 1.7, {"bone": "chest"}), (g["sy"] - 1.0, 0, g["fs"] * .8, 3.1, 2.2, {"bone": "chest"}), (g["waist_y"], 0, .4, 2.4, 2.1, {"bone": "spine"}), (g["hip"], 0, .1, 2.7, 2.2, {"bone": "body"}), (g["hip"] - 5, 0, 0, 3.3, 2.9, {"bone": "sway"}), (.8, 0, 0, 3.9, 3.5, {"bone": "sway"})], c=.95, two_sided=True, caps=[False, False])
    k.fringe("gown", 4.0, .6)
    sleeves(k, "gown_sleeve_l", "cloth", .82, .35)
    k.slices("shawl", "shawl", "chest", [(g["neck_y"] + 1.0, 0, g["fs"] + .2, 1.6, 1.55), (g["sy"] + .3, 0, g["fs"] * .9, 3.5, 2.5), (g["sy"] - 4.2, 0, g["fs"] * .6, 3.9, 2.8)], c=1.0, two_sided=True, caps=[False, False])
    k.fringe("shawl", g["sy"] - 1.6, g["sy"] - 4.4)
    k.block("wart0", "skin", "head", [.22, hy - hh * .05, hz + hd * 1.42], (.14, .14, .14), c=.04)
    k.block("wart1", "skin", "jaw", [-.7, hy - hh * .92, hz + hd * 1.1], (.17, .17, .15), c=.05)
    extra(k, g)
    k.tint("deep", .5, ["skull", "jaw", "nose", "cheek_*", "brow", "neck", "palm_*", "finger*"], spots={"scale": .6, "min": .52, "seed": 5, "stretch": [1, .5, 1]})
    k.tint("cloth_deep", .6, ["gown", "gown_sleeve_*"], spots={"scale": 1.2, "min": .5, "seed": 5, "stretch": [1, .3, 1]})
    k.tint("shawl_deep", .7, ["shawl"], spots={"scale": 2, "min": .8, "kind": "weave"})
    k.tint("shawl_deep", .6, ["shawl"], spots={"scale": 1.2, "min": .55, "seed": 6})
    k.looks(looks)
    biped_clips(k, "shamble", {"upper_arm_l": [-16, 0, 10], "upper_arm_r": [-30, 0, -10], "lower_arm_l": [-56, 0, 0], "lower_arm_r": [-44, 0, 0], "hand_r": [-12, 0, 0], "head": [-10, 0, 0]}, ("cast", "claw"), rest="sit", feed="work", dead="back", roar=26, look=14)
    k.look = {"rim": .3, "eye_shine": .8}
    return k


@monster
def hag():
    def extra(k, g):
        x, y, z = staff(k, "staff", length=27, back=.52)
        for i, a in enumerate((.3, 2.2, 4.4)):
            k.tube("staff_twig%d" % i, "wood", "hand_r", [[x, y, z - .6, .2, .2], [x + math.cos(a) * 1.0, y + math.sin(a) * 1.0, z + 1.4, .15, .15], [x + math.cos(a) * 1.5, y + math.sin(a) * 1.4, z + 3.0, .04, .04]])
        for i in range(3):
            k.tube("staff_cord%d" % i, "rope", "hand_r", [[x + (i - 1) * .4, y - .3, z - .2, .07, .07], [x + (i - 1) * .5, y - 2.4 - .4 * i, z - .2, .07, .07]])
            k.block("staff_charm%d" % i, "bone", "hand_r", [x + (i - 1) * .5, y - 2.9 - .4 * i, z - .2], (.34, .45, .3), c=.1)
        hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
        k.slices("hood", "shawl", "head", [(hy + hh * 1.2, 0, hz - hd * .6, hw * .4, hd * .4), (hy + hh * .85, 0, hz - hd * .1, hw * 1.05, hd * 1.02), (hy + hh * .2, 0, hz - hd * .1, hw * 1.25, hd * 1.12), (hy - hh * .9, 0, hz - hd * .35, hw * 1.2, hd * .95)], c=.6, two_sided=True, caps=[True, False])
        k.cut("hood", z=[hz + hd * .35, 99], y=[0, hy + hh * .62])
        k.tube("antler_l", "bone", "head", [[.8, hy + hh * .9, hz - .3, .28, .28], [2.2, hy + hh * 1.7, hz - .8, .22, .22], [2.4, hy + hh * 2.7, hz - .4, .05, .05]])
        k.tube("tine_l", "bone", "head", [[1.8, hy + hh * 1.5, hz - .65, .2, .2], [3.3, hy + hh * 1.8, hz - .2, .04, .04]])
        for i in range(6):
            t = i / 5
            k.block("necklace%d" % i, "bone", "chest", [-1.7 + 3.4 * t, g["sy"] - .3 - 1.5 * math.sin(math.pi * t), g["fs"] + 2.0 + .7 * math.sin(math.pi * t)], (.22, .34, .2), taper=.6)
    return hag_body("hag", "A hag: a crooked old woman bent nearly double, a nose that meets her chin, charms of bone on every cord, a staff that was a sapling yesterday. Looks: hooded, antlered, bareheaded.", {}, extra,
                    {"hooded": {"parts": ["hood", "staff_*", "necklace*"]}, "antlered": {"parts": ["antler_*", "tine_*", "staff_*", "necklace*"], "colors": {"skin": "#8f7f6b", "deep": "#5a4c3f", "light": "#b5a48c", "cloth": "#3a4230", "cloth_deep": "#1f2419", "shawl": "#4f4a3c", "shawl_deep": "#2c2920"}},
                     "bare": {"parts": ["necklace*"], "colors": {"skin": "#7d8a78", "deep": "#4b564a", "light": "#a3ae9a", "cloth": "#4a3338", "cloth_deep": "#29191d", "hair": "#5b5852", "hair_deep": "#34322e"}}})


@monster
def bog_hag():
    def extra(k, g):
        hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
        k.mat("weed", "hair")
        skirt(k, "weedcape", "weed", "chest", g["sy"] + 1.6, g["hip"] - 1.0, 2.6, 2.0, 4.3, 3.2, g["fs"], .2, hem=.8, bone2="spine")
        for i in range(7):
            a = math.radians(-70 + 140 * i / 6)
            k.tube("reedcrown%d" % i, "reed", "head", [[math.sin(a) * hw * .95, hy + hh * .5, hz + math.cos(a) * hd * .9, .16, .16], [math.sin(a) * hw * 1.4, hy + hh * (1.7 + .3 * (i % 2)), hz + math.cos(a) * hd * .8, .13, .13], [math.sin(a) * hw * 1.7, hy + hh * (2.6 + .4 * (i % 2)), hz + math.cos(a) * hd * .6, .04, .04]])
        k.mat("reed", "matte")
        x, y, z = staff(k, "pole", length=29, back=.5)
        k.slices("pole_lamp", "bog", "hand_r", [(y - 1.0, x, z - .8, .3, .3), (y - 1.8, x, z - .8, .75, .75), (y - 3.0, x, z - .8, .6, .6)], c=.2)
        k.mat("bog", "glow", grain=.1, top=0, under=0, edge=0)
        k.tint("weed_deep", .7, ["weedcape"], spots={"scale": .8, "min": .5, "seed": 4, "stretch": [1, .25, 1]})
        k.tint("mud", .8, ["gown", "leg_*", "foot_*"], y=[0, 6], soft=5)
        k.tint("weed", .7, ["skull", "arm_*", "gown"], spots={"scale": .7, "min": .74, "seed": 14})
    return hag_body("bog_hag", "A bog hag: toad-green and dripping, a crown of reeds, a cape of rotted weed, a drowned light hung from her pole. Looks: weeded, crowned.", {"skin": "#66754a", "deep": "#3b472a", "light": "#8d9b66", "hair": "#3f4a2c", "hair_deep": "#222a17", "cloth": "#3a3a2a", "cloth_deep": "#1e1f15", "shawl": "#46492f", "shawl_deep": "#272a19", "weed": "#4f6230", "weed_deep": "#2b381a", "reed": "#8a7f4a", "mud": "#241d14", "bog": "#a8f07a", "eye": "#f2c83a"}, extra,
                    {"weeded": {"parts": ["weedcape", "pole_*"]}, "crowned": {"parts": ["reedcrown*", "weedcape", "pole_*"], "colors": {"skin": "#74805c", "hair": "#5a5a3a"}}}, fore=(2.9, 6.0))


@monster
def huldra():
    k = Kit("huldra", "A huldra: a tall fair woman in a birch glade, flowers in her hair and a green kirtle; behind her, a cow's tail, and a back hollow as an old tree. Looks: fair, copper, dark.", .22)
    biped(k, H=27.4, hip=.485, sh=2.95, shy=.775, fore=(.2, .6), chest=(2.15, 1.45), waist=(1.5, 1.1), hips=(2.15, 1.45), head=(1.46, 1.88, 1.62), arm=.325, thick=.62, splay=.45, hand=.94, foot=(.75, 2.1, .4), round=.46, toes=0)
    std_mats(k, skin="#c9a184", deep="#9a7358", light="#e0c0a4", inner="#b06a58", hair="#c9a35a", hair_deep="#8d6b34", eye="#5f8a4a", lips="#a8564c", kirtle="#4a6b46", kirtle_deep="#2b4229", trim="#c4a95c", bark="#6b5a48", bark_deep="#2c2119", tuft="#7a5a34", bloom="#d9d6e0", bloom2="#c46a7a", leaf="#6b8a3f")
    for m, kd in (("hair", "hair"), ("kirtle", "matte"), ("trim", "matte"), ("bark", "matte"), ("tuft", "hair"), ("bloom", "matte"), ("bloom2", "matte"), ("leaf", "matte")):
        k.mat(m, kd)
    fairface(k)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.bone("sway", [0, g["hip"], 0], "body")
    tresses(k, g["waist_y"] - 1.0)
    k.slices("kirtle", "kirtle", "chest", [(g["sy"] + .3, 0, g["fs"], 2.2, 1.35, {"bone": "chest"}), (g["sy"] - 1.4, 0, g["fs"] + .05, 2.6, 1.8, {"bone": "chest"}), (g["waist_y"], 0, .1, 1.75, 1.35, {"bone": "spine"}), (g["hip"], 0, 0, 2.5, 1.75, {"bone": "body"}), (g["hip"] - 6, 0, 0, 3.2, 2.7, {"bone": "sway"}), (.7, 0, 0, 4.1, 3.6, {"bone": "sway"})], c=.85, two_sided=True, caps=[False, False])
    sleeves(k, "kirtle_sleeve_l", "kirtle", .8, .0)
    k.tint("trim", .95, ["kirtle"], y=[.7, 1.5])
    k.tint("trim", .95, ["kirtle"], y=[r(g["sy"] - .5), r(g["sy"] + .1)], z=[0, 99])
    k.tint("trim", .9, ["kirtle"], ax=[0, .16], z=[.5, 99], y=[r(g["waist_y"]), r(g["sy"])])
    k.tint("kirtle_deep", .55, ["kirtle", "kirtle_sleeve_*"], spots={"scale": 1.4, "min": .54, "seed": 5, "stretch": [1, .2, 1]})
    k.slices("girdle", "trim", "spine", [(g["waist_y"] + .2, 0, .1, 1.85, 1.45), (g["waist_y"] - .4, 0, .1, 1.9, 1.5)], c=.6)
    # the hollow back, bark-edged, and the tail that gives her away
    k.along("hollow", "bark", "chest", [(-1.95, 0, g["chest_y"], 1.5, 3.4), (-1.5, 0, g["chest_y"], 1.7, 3.6)], c=.6)
    k.tint("bark_deep", 1, ["hollow"], ax=[0, 1.05], y=[r(g["chest_y"] - 2.7), r(g["chest_y"] + 2.7)], z=[-9, -1.8])
    for i in range(4):
        k.bone("tail%d" % i, [0, g["hip"] - .2 - i * 2.7, -1.9 - .5 * i], "body" if i == 0 else "tail%d" % (i - 1))
    k.tube("tail", "skin", None, [[0, g["hip"], -1.7, .32, .32], [0, g["hip"] - 3, -2.9, .28, .28], [0, g["hip"] - 6, -3.6, .24, .24], [0, g["hip"] - 8.6, -3.9, .24, .24]], bones=["tail0", "tail1", "tail2", "tail3"], up=[0, 0, 1])
    k.tube("tailtuft", "tuft", "tail3", [[0, g["hip"] - 8.2, -3.8, .3, .3], [0, g["hip"] - 9.8, -4.0, .62, .62], [0, g["hip"] - 11.4, -3.9, .08, .08]], up=[0, 0, 1])
    for i in range(7):
        a = math.radians(-84 + 168 * i / 6)
        p = [math.sin(a) * hw * 1.12, hy + hh * .66, hz - .1 + math.cos(a) * hd * 1.06]
        k.block("flower%d" % i, "bloom" if i % 2 else "bloom2", "head", p, (.26, .26, .2), rot=[0, r(math.degrees(a)), 45], c=.06)
        k.block("sprig%d" % i, "leaf", "head", [p[0] * 1.02, p[1] - .22, p[2]], (.4, .12, .1), rot=[0, r(math.degrees(a)), 20 * (1 if i % 2 else -1)])
    k.coats = {"fair": {}, "copper": {"colors": {"hair": "#9a4a26", "hair_deep": "#5f2a14", "kirtle": "#6b5a7a", "kirtle_deep": "#41354c", "eye": "#4a7a8a"}}, "dark": {"colors": {"skin": "#8a6148", "deep": "#5f4030", "light": "#ab8064", "hair": "#241a14", "hair_deep": "#100b08", "kirtle": "#8a4a34", "kirtle_deep": "#54291c", "eye": "#c4963c"}}}
    biped_clips(k, "man", {"upper_arm_*": [2, 0, 9], "lower_arm_l": [-40, 0, 0], "lower_arm_r": [-20, 0, 0], "head": [0, 0, 4]}, ("cast", "sweep"), rest="sit", feed="work", dead="back", roar=0, look=11)
    k.look = {"rim": .4}
    return k


@monster
def pixie_swarm():
    k = Kit("pixie_swarm", "A pixie: a hand high, bright as a dragonfly, petal-kilted, with four quick wings, a thorn for a sword and black, unblinking eyes. A swarm is a dozen of them. Looks: rose, blue, gold, leaf.", .8, .17)
    H = 27.0
    biped(k, H=H, hip=.46, sh=2.7, shy=.70, fore=(.3, .7), chest=(1.8, 1.2), waist=(1.2, .9), hips=(1.7, 1.2), head=(2.4, 2.8, 2.4), head_y=H - 3.0, neck_y=H * .735, arm=.30, thick=.58, splay=.6, hand=.95, fingers=3, foot=(.7, 1.8, .4), toes=0)
    std_mats(k, skin="#d9a08a", deep="#a86a5a", light="#f0c4ac", inner="#c46a6a", hair="#c44a7a", hair_deep="#7f2a4c", eye="#17121c", eye_lit="#ffffff", petal="#d97aa0", petal_deep="#9a4468", wing="#cfe8f2", vein="#8ab0c9", leaf="#6b8f3a", wood="#4a3828", spark="#ffe8a0", lips="#a8445a")
    for m, kd in (("hair", "hair"), ("petal", "matte"), ("wing", "metal"), ("leaf", "matte"), ("wood", "matte"), ("spark", "glow")):
        k.mat(m, kd)
    fairface(k)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.colors["white"] = "#17121c"                         # an insect's eye, all dark
    for i in range(6):
        a = math.tau * i / 6
        k.tube("tuft%d" % i, "hair", "head", [[math.sin(a) * hw * .5, hy + hh * .8, hz + math.cos(a) * hd * .5, .8, .5], [math.sin(a) * hw * 1.0, hy + hh * 1.35, hz + math.cos(a) * hd * .8 - .6, .5, .35], [math.sin(a) * hw * 1.5, hy + hh * (1.7 + .2 * (i % 2)), hz + math.cos(a) * hd * 1.1 - 1.4, .06, .06]])
    k.slices("scalp", "hair", "head", [(hy + hh * 1.05, 0, hz - .4, hw * .7, hd * .7), (hy + hh * .5, 0, hz - .3, hw * 1.05, hd * .95), (hy - hh * .5, 0, hz - .9, hw * 1.0, hd * .6)], c=.7)
    k.cut("scalp", z=[hz + hd * .4, 99], y=[0, hy + hh * .5])
    for i in range(7):
        a = math.tau * i / 7
        k.tube("petal%d" % i, "petal", "body", [[math.sin(a) * 1.4, g["hip"] + 1.6, math.cos(a) * 1.0, .9, .12], [math.sin(a) * 2.6, g["hip"] - 1.4, math.cos(a) * 2.2, 1.2, .1], [math.sin(a) * 3.5, g["hip"] - 4.6, math.cos(a) * 3.1, .15, .06]], two_sided=True)
    k.slices("top", "leaf", "chest", [(g["sy"] - .2, 0, g["fs"], 2.0, 1.35), (g["waist_y"] + .5, 0, .1, 1.45, 1.1)], c=.5)
    for n, y, dx, dy, w in (("wing0", g["sy"] - .6, 14, 9, 3.4), ("wing1", g["sy"] - 2.6, 11, -5, 2.8)):
        k.bone(n + "_l", [.6, y, g["fs"] - 1.3], "chest", True)
        k.tube(n + "_l", "wing", n + "_l", [[.6, y, g["fs"] - 1.4, .5, .06], [dx * .5, y + dy * .55, g["fs"] - 2.4, w, .06], [dx * .85, y + dy, g["fs"] - 2.8, w * .9, .05], [dx, y + dy * 1.1, g["fs"] - 3.0, .3, .04]], up=[0, 0, 1], two_sided=True)
    k.tint("vein", .8, ["wing0_*", "wing1_*"], spots={"scale": 2.0, "max": .22, "min": -1, "kind": "cells", "seed": 4})
    k.tint("petal_deep", .7, ["petal*"], y=[0, r(g["hip"] - 2.6)], soft=1.6)
    k.tint("hair_deep", .6, ["tuft*", "scalp"], spots={"scale": .9, "min": .5, "seed": 3})
    x, y, z = grip_r(k)
    k.tube("thorn", "wood", "hand_r", [[x, y, z - 1, .3, .3], [x, y, z + 1.4, .34, .34], [x, y + .3, z + 6.5, .04, .04]])
    k.coats = {"rose": {}, "blue": {"colors": {"hair": "#4a6ad9", "hair_deep": "#2a3c8a", "petal": "#7a9ae0", "petal_deep": "#4460a8", "skin": "#b8a8c9", "deep": "#7f6e96", "light": "#dccfe8"}}, "gold": {"colors": {"hair": "#e0a83a", "hair_deep": "#9a6c1c", "petal": "#f0c85a", "petal_deep": "#b8862c"}}, "leaf": {"colors": {"hair": "#5f8a34", "hair_deep": "#37541c", "petal": "#a8c45a", "petal_deep": "#6b8a34", "skin": "#c4a878", "deep": "#8a7048", "light": "#e0caa0"}}}
    biped_clips(k, "sneak", {"upper_arm_*": [0, 0, 22], "lower_arm_*": [-40, 0, 0]}, ("thrust", "throw"), rest="sit", feed="work", dead="back", roar=0, look=18)
    beat = [{"bone": n + s, "ch": "ry", "amp": 34 * m, "k": 6, "at": .08 * i} for i, n in enumerate(("wing0", "wing1")) for s, m in (("_l", 1), ("_r", -1))]
    up = 116.0                                            # it flies at the height of a man's face
    for n, c in k.clips.items():
        c.pop("legs", None)
        if n in ("dead", "rest"):
            continue
        c["attach"] = 1
        for q in (c["keys"] if "keys" in c else [c]):
            p = q.setdefault("pose", {})
            b = list(p.get("body", [0, 0, 0])) + [0] * (6 - len(p.get("body", [0, 0, 0])))
            b[4] = r(b[4] + up)
            p["body"] = b
            q["feet"] = {"leg_l": [.3, -.5, -2.6], "leg_r": [-.3, .6, -1.4]}
        c.setdefault("osc", [])
        c["osc"] = [o for o in c["osc"] if not (o.get("bone") == "body" and o["ch"] in "xy")] + beat + ([{"bone": "body", "ch": "y", "amp": 9}, {"bone": "body", "ch": "x", "amp": 11, "at": .3}] if "keys" not in c else [])
        c["cycle_s"] = 1.5 if "keys" not in c else c["cycle_s"]
    k.clips["dead"]["keys"][0]["pose"]["body"] = [0, 0, 0, 0, up, 0]
    k.look = {"rim": .6}
    return k


# ------------------------------------------------------------------ the green lords

def green_mats(k, **c):
    std_mats(k, **dict(dict(skin="#6b5744", deep="#3b2d22", light="#93785c", inner="#8a5a3a", moss="#566b2f", moss_deep="#303f1b", leaf="#7a8a34", leaf_deep="#46561f", leaf2="#b07a2c", eye="#b8f06a", claw="#2c2118", tooth="#8f7d5c", maw="#1c120c", lamp="#b8f06a"), **c))
    for m, kd in (("moss", "hair"), ("leaf", "matte"), ("lamp", "glow")):
        k.mat(m, kd)
    k.finish["moss"] = {"grain": .26, "streak": 3, "top": .1, "under": .2, "edge": 0}


def barky(k, parts, scale=1.0):
    k.tint("deep", .75, parts, spots={"scale": 1.3 * scale, "min": .53, "seed": 5, "stretch": [1, .22, 1]})
    k.tint("light", .45, parts, spots={"scale": 1.0 * scale, "min": .66, "seed": 11, "stretch": [1, .22, 1]})
    k.tint("moss", .85, parts, n=[0, 1, -.3], nmin=.15, spots={"scale": 1.7 * scale, "min": .46, "seed": 7})


def branch(k, name, mat, bone, a, b, c, w, twigs=2):
    k.tube(name, mat, bone, [a + [w, w], b + [w * .7, w * .7], c + [.08, .08]])
    side = "_l" if name.endswith("_l") else ""
    root = name[:-2] if side else name
    for i in range(twigs):
        t = .35 + .3 * i
        p = [lerp(b[j], c[j], t) if i else lerp(a[j], b[j], .8) for j in range(3)]
        q = [p[0] + (1.6 if i % 2 else -.8) * w * 2, p[1] + w * 4.5, p[2] + (-1) ** i * w * 3]
        k.tube("%s_t%d%s" % (root, i, side), mat, bone, [p + [w * .5, w * .5], q + [.06, .06]])
        yield q


@monster
def leshy():
    k = Kit("leshy", "The leshy: the forest's lord, three metres of bark and antler-branch, a cloak of leaves that turns with the year, eyes like marsh-light far back in the knots. Looks: summer, autumn, birch, winter.", .5)
    H = 46.0
    biped(k, H=H, hip=.47, sh=5.0, shy=.755, fore=(2.2, 4.6), chest=(3.7, 2.8), waist=(2.4, 2.0), hips=(2.7, 2.1), head=(2.4, 3.4, 2.4), neck_y=H * .79, head_y=H * .87, arm=.43, thick=.72, splay=1.0, hipx=1.9, hand=1.9, claw=2.0, grip=False, fingers=4, foot=(1.4, 3.4, .8), toes=3, toe_claw=2.0, beast_legs=True, round=.4)
    green_mats(k, leaf2="#b07a2c")
    face(k, crown=.96, nose="small", nose_size=(1.6, 1.1), ear="none", eye_mat="lamp", eye=(.42, .06, .15, .11), jaw=(.66, .42, .96), brow=(.90, .30, .26), teeth=False, cheek=.92)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.bone("sway", [0, g["sy"], g["fs"] - 1], "chest")
    k.bone("sway2", [0, g["hip"], 0], "body")
    tips = []
    tips += branch(k, "antler0_l", "skin", "head", [1.2, hy + hh * .8, hz - .4], [4.4, hy + hh * 1.7, hz - 1.6], [6.4, hy + hh * 3.6, hz + .4], .62, 3)
    tips += branch(k, "antler1_l", "skin", "head", [1.7, hy + hh * .5, hz - .8], [5.6, hy + hh * .9, hz - 3.4], [9.4, hy + hh * 1.9, hz - 4.6], .5, 2)
    for i, q in enumerate(tips):
        k.block("antleaf%d_l" % i, "leaf", "head", [q[0], q[1], q[2]], (1.0, .12, .7), rot=[20 * (i % 3) - 20, 40 * i, 24], c=.25)
    skirt(k, "beard", "moss", "jaw", hy - hh * .5, hy - hh * 2.9, hw * .95, hd * .8, hw * .5, hd * .3, hz + .5, hz + 1.4, hem=.8)
    k.cut("beard", z=[hz + hd * .5, 99], y=[hy - hh * .75, 99], ax=[0, hw * .5])
    for i in range(3):                                    # leaves lapped in rows, shoulder to calf
        y0 = g["sy"] + 2.6 - i * 7.6
        b = ("sway", "sway", "sway2")[i]
        w = (5.8, 6.2, 5.6)[i]
        n = 11
        for j in range(n):
            a = math.tau * (j + .5 * (i % 2)) / n
            sx, cz = math.sin(a), math.cos(a)
            if cz > .72 and i < 2:                       # open down the breast
                continue
            z0 = g["fs"] * (1 - i * .5) - .6
            k.tube("leaf%d_%d" % (i, j), "leaf" if (i + j) % 3 else "leafb", b, [[sx * w * .82, y0, z0 + cz * w * .62, 1.5, .12], [sx * w * 1.05, y0 - 4.6, z0 + cz * w * .82, 1.9, .1], [sx * w * 1.12, y0 - 9.8, z0 + cz * w * .9, .2, .06]], two_sided=True)
    k.mat("leafb", "matte", "leaf2")
    ax, ay, az = g["shoulder"]
    for i, (dx, dy, dz) in enumerate(((1.6, 5.0, -1.4), (3.4, 3.6, .6), (.2, 6.2, -3.0))):
        k.tube("shoulderspur%d_l" % i, "skin", "chest", [[ax - .4, ay + .8, az - .4, .55, .55], [ax + dx * .6, ay + dy * .6, az + dz * .6, .36, .36], [ax + dx, ay + dy + .6, az + dz, .06, .06]])
    barky(k, ["torso", "arm_*", "leg_*", "skull", "jaw", "neck", "brow", "cheek_*", "antler*", "foot_*", "shoulderspur*"])
    k.tint("moss_deep", .7, ["beard"], spots={"scale": 1.0, "min": .5, "seed": 2, "stretch": [1, .3, 1]})
    k.tint("leaf_deep", .6, ["leaf*", "antleaf*"], spots={"scale": 1.0, "min": .56, "seed": 4})
    k.tint("leaf_deep", .9, ["leaf*"], space="part", ax=[0, .001])
    k.coats = {"summer": {"colors": {"leaf2": "#5f7a2c"}}, "autumn": {"colors": {"leaf": "#a8642a", "leaf2": "#b8892c", "leaf_deep": "#6b3518", "lamp": "#ffc24a"}},
               "birch": {"colors": {"skin": "#b5ae9c", "deep": "#3a342e", "light": "#d6d0be", "leaf": "#a3a83f", "leaf2": "#c4a63a", "leaf_deep": "#6b7028"}}, "winter": {"colors": {"skin": "#5f5a55", "deep": "#35322f", "light": "#8a857c", "leaf": "#6b5a44", "leaf2": "#8a8f8c", "leaf_deep": "#423626", "moss": "#8f9a94", "moss_deep": "#5f6a66", "lamp": "#a8e0f0"}}}
    biped_clips(k, "heavy", {"upper_arm_*": [0, 0, 9], "lower_arm_*": [-22, 0, 0], "hand_*": [-4, 0, 0]}, ("sweep", "claw"), rest="crouch", feed="still", dead="front", roar=20, look=8)
    k.look = {"rim": .3}
    return k


@monster
def green_man():
    k = Kit("green_man", "The green man: a face in the oldest oak that has got up. A trunk for a body, a beard of ivy, a crown of boughs in leaf, and hands like root-plates. Looks: oak, blossom, autumn.", .75)
    H = 62.0
    biped(k, H=H, hip=.30, sh=10.4, shy=.66, fore=(1.6, 2.4), chest=(9.6, 7.4), waist=(9.0, 7.0), hips=(8.6, 6.8), head=(6.4, 7.0, 5.6), neck_y=H * .68, head_y=H * .74, arm=.40, thick=1.5, splay=1.2, hipx=4.2, hand=2.1, fingers=4, claw=1.6, grip=False, foot=(2.0, 3.4, .9), toes=4, toe_claw=2.6, round=.5)
    green_mats(k, skin="#5f4c38", ivy="#4a6b2c", bloom="#d9b8c4")
    k.mat("bloom", "matte")
    face(k, crown=.82, nose="broad", nose_size=(1.25, .95), ear="none", eye_mat="lamp", eye=(.40, .10, .14, .09), jaw=(.88, .42, 1.0), brow=(.94, .32, .26), teeth=False, cheek=1.04)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.bone("sway", [0, hy, hz], "head")
    for i in range(9):                                    # a crown of boughs, each with its leaf
        a = math.tau * i / 9
        sx, cz = math.sin(a), math.cos(a)
        up = 10 + 3 * (i % 3)
        k.tube("bough%d" % i, "skin", "head", [[sx * hw * .7, hy + hh * .6, hz + cz * hd * .6, 1.3, 1.3], [sx * hw * 1.4, hy + hh * .8 + up * .5, hz + cz * hd * 1.3, .8, .8], [sx * hw * 1.9, hy + hh * .8 + up, hz + cz * hd * 1.7, .2, .2]])
        for j in range(3):
            t = .45 + .25 * j
            p = [sx * hw * lerp(1.0, 2.0, t), hy + hh * .8 + up * t, hz + cz * hd * lerp(1.0, 1.8, t)]
            k.block("spray%d_%d" % (i, j), "leaf", "sway", p, (3.2 - .5 * j, 1.6, 2.6 - .4 * j), rot=[14 * (j - 1), r(math.degrees(a)), 12 * ((i + j) % 3 - 1)], c=1.0, taper=.7)
            if (i + j) % 2:
                k.block("blossom%d_%d" % (i, j), "bloom", "sway", [p[0] * 1.08, p[1] + 1.2, p[2] * 1.05], (1.0, .9, .9), rot=[20, 40 * j, 30], c=.3)
    skirt(k, "beard", "moss", "jaw", hy - hh * .42, hy - hh * 2.6, hw * 1.04, hd * .9, hw * .7, hd * .5, hz + 1.0, hz + 2.6, hem=.7)
    k.cut("beard", z=[hz + hd * .5, 99], y=[hy - hh * .74, 99], ax=[0, hw * .5])
    skirt(k, "ivy", "moss", "chest", g["sy"] + 3, g["hip"] + 4, 8.4, 6.4, 11.0, 8.6, g["fs"], .4, hem=.85, bone2="spine")
    for i in range(6):                                    # roots at the hem
        a = math.tau * (i + .5) / 6
        k.tube("root%d" % i, "skin", "body", [[math.sin(a) * 7.0, g["hip"] + 3, math.cos(a) * 5.4, 1.7, 1.7], [math.sin(a) * 9.4, g["hip"] - 5, math.cos(a) * 7.6, 1.1, 1.1], [math.sin(a) * 9.0, g["hip"] - 13, math.cos(a) * 7.4, .2, .2]], up=[0, 0, 1])
    barky(k, ["torso", "arm_*", "leg_*", "skull", "jaw", "neck", "brow", "cheek_*", "bough*", "foot_*", "root*", "nose"], 1.8)
    k.tint("moss_deep", .7, ["beard", "ivy"], spots={"scale": 1.8, "min": .5, "seed": 2, "stretch": [1, .5, 1]})
    k.tint("leaf_deep", .7, ["spray*"], spots={"scale": 1.8, "min": .48, "seed": 4})
    k.tint("deep", .95, ["torso"], ball={"at": [-4.5, r(g["chest_y"]), 7.5], "r": [2.0, 3.0, 2.6]}, soft=.6)
    k.looks({"oak": {"parts": []}, "blossom": {"parts": ["blossom*"], "colors": {"leaf": "#8fa34a"}}, "autumn": {"parts": [], "colors": {"leaf": "#a8602a", "leaf_deep": "#6b3416", "moss": "#7a6a2c", "moss_deep": "#46391a", "lamp": "#ffc24a"}}})
    biped_clips(k, "heavy", {"upper_arm_*": [0, 0, 8], "lower_arm_*": [-14, 0, 0]}, ("slam", "sweep"), rest="sit", feed="still", dead="front", roar=18, look=5)
    k.look = {"rim": .3}
    return k


@monster
def woodwose():
    k = Kit("woodwose", "A woodwose: a wild man of the woods, hair and moss to the ankle with a brown surprised face in the middle of it, a deadwood club he mostly leans on. Looks: moss, russet, white-haired.", .3)
    H = 30.0
    biped(k, H=H, hip=.45, sh=4.6, shy=.745, fore=(1.0, 2.0), chest=(3.4, 2.4), waist=(2.8, 2.1), hips=(2.9, 2.1), head=(1.85, 2.25, 2.0), arm=.36, thick=1.05, splay=.7, hand=1.3, foot=(1.2, 2.6, .6), toes=4, trunk="fur", sleeve="fur", trouser="fur")
    std_mats(k, skin="#9a7355", deep="#64452f", light="#bd9674", inner="#a05a44", fur="#5f6234", fur_deep="#363a1c", fur_pale="#8a8a4c", leaf="#7a8a34", wood="#5a4632", bark="#33271c", eye="#7a5a2c", berry="#8a2a2a", hair="#6b5a34", hair_deep="#3d311b")
    for m, kd in (("fur", "hair"), ("leaf", "matte"), ("wood", "matte"), ("berry", "matte"), ("hair", "hair")):
        k.mat(m, kd)
    k.finish["fur"] = {"grain": .24, "streak": 3, "top": .1, "under": .2, "edge": 0}
    face(k, crown=.92, nose="bulb", nose_size=(.7, .95), ear="round", eye=(.42, .06, .16, .12), jaw=(.80, .36, .94), brow=(.86, .22, .12), cheek=1.02)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.bone("sway", [0, g["hip"], 0], "body")
    longhair(k, "hair", y1=g["sy"] - 3.5, w=1.25)
    by = hy - hh * .45
    skirt(k, "beard", "hair", "jaw", by, by - 8.5, hw * 1.02, hd * .66, hw * .7, hd * .4, hz + hd * .45, hz + hd * .5, hem=.7)
    k.cut("beard", z=[hz + hd * .6, 99], ax=[0, hw * .42], y=[by - .8, 99])
    k.tint("hair_deep", .7, ["beard"], spots={"scale": .6, "min": .5, "seed": 2, "stretch": [1, .2, 1]})
    skirt(k, "shag0", "fur", "chest", g["sy"] + 1.6, g["waist_y"] + 1, 3.2, 2.4, 4.6, 3.4, g["fs"], .4, hem=.6)
    skirt(k, "shag1", "fur", "spine", g["chest_y"], g["hip"] - 1, 3.7, 2.8, 4.0, 3.1, .3, .1, hem=.6, bone2="body")
    skirt(k, "shag2", "fur", "body", g["hip"] + 1.5, g["knee"] - .5, 3.4, 2.6, 3.9, 3.1, 0, 0, hem=.6, bone2="sway")
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wy, wz = g["wrist"]
    skirt(k, "shagarm_l", "fur", "upper_arm_l", ay + .8, ey - 1.2, 1.4, 1.5, 1.8, 1.9, az, ez, hem=.6, x=(ax + ex) / 2)
    skirt(k, "shagcuff_l", "fur", "lower_arm_l", ey - .2, wy - .8, 1.2, 1.3, 1.7, 1.8, ez, wz, hem=.7, x=(wx + ex) / 2)
    skirt(k, "shagleg_l", "fur", "leg_l1", g["knee"] + .5, 1.0, 1.4, 1.5, 1.8, 2.0, 0, 0, hem=.7, x=g["hx"] * 1.12)
    for i in range(8):
        a = math.tau * i / 8
        k.block("wreath%d" % i, "leaf", "head", [math.sin(a) * hw * 1.12, hy + hh * .72, hz + math.cos(a) * hd * 1.06], (.75, .3, .22), rot=[0, r(math.degrees(a)), 26 * (1 if i % 2 else -1)], c=.1)
        if i % 3 == 0:
            k.block("wreathberry%d" % i, "berry", "head", [math.sin(a) * hw * 1.2, hy + hh * .84, hz + math.cos(a) * hd * 1.14], (.2, .2, .2), c=.06)
    club(k, "club", length=12.0, s=1.05, r1=1.05, back=1.6)
    x, y, z = grip_r(k)
    k.tube("club_twig", "wood", "hand_r", [[x + .5, y + .4, z + 7.5, .25, .25], [x + 1.6, y + 1.7, z + 9, .05, .05]])
    k.block("club_leaf", "leaf", "hand_r", [x + 1.7, y + 1.8, z + 9.2], (.6, .1, .4), rot=[20, 40, 0])
    k.tint("fur_deep", .7, mats=["fur"], spots={"scale": 1.0, "min": .5, "seed": 2, "stretch": [1, .3, 1]})
    k.tint("fur_pale", .6, mats=["fur"], spots={"scale": .8, "min": .68, "seed": 12, "stretch": [1, .3, 1]})
    k.tint("leaf", .9, mats=["fur"], spots={"scale": 1.4, "min": .86, "kind": "cells", "seed": 7})
    k.tint("bark", .7, ["club_*"], spots={"scale": 1.0, "min": .5, "seed": 3, "stretch": [1, 1, .3]})
    k.tint("inner", .4, ["nose", "cheek_*"])
    k.coats = {"moss": {}, "russet": {"colors": {"fur": "#7a5230", "fur_deep": "#46301b", "fur_pale": "#a87a4a", "hair": "#8a4a22", "hair_deep": "#532a12"}}, "white": {"colors": {"fur": "#9a978a", "fur_deep": "#65625a", "fur_pale": "#c4c0b2", "hair": "#c9c4b4", "hair_deep": "#928d80"}}}
    biped_clips(k, "man", {"upper_arm_*": [4, 0, 10], "lower_arm_l": [-20, 0, 0], "lower_arm_r": [-40, 0, 0], "hand_r": [-22, 0, 0]}, ("chop", "sweep"), rest="sit", feed="gnaw", dead="back", roar=20, look=14)
    k.look = {"rim": .3}
    return k


@monster
def myconid():
    k = Kit("myconid", "A myconid: a soft-footed mushroom-man, broad violet cap for a hat and a head both, small glowing eyes under its brim, a smaller one or two growing on its shoulder. Looks: violet, amber, ghost, scarlet.", .4)
    H = 34.0
    biped(k, H=H, hip=.32, sh=4.2, shy=.60, fore=(.3, .6), chest=(3.6, 3.2), waist=(4.2, 3.7), hips=(4.4, 3.8), belly=(4.7, 4.2, .4), head=(3.4, 3.6, 3.2), neck_y=H * .60, head_y=H * .70, arm=.34, thick=1.15, splay=1.1, hipx=2.2, hand=1.4, fingers=3, grip=False, foot=(1.7, 2.5, .8), toes=0, round=.55, arm_r=(.9, .8, .95, .8), leg_r=(1.5, 1.2, 1.3, 1.1))
    std_mats(k, skin="#c4b49a", deep="#8f7d64", light="#e0d4bc", inner="#a88a72", cap="#6b3f7a", cap_deep="#43244f", spot="#d9c9d6", gill="#a8908a", gill_deep="#6b5550", lamp="#8ff0d0", eye="#8ff0d0", maw="#3a2620")
    for m, kd in (("cap", "coat"), ("gill", "matte"), ("lamp", "glow")):
        k.mat(m, kd)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.parts = [q for q in k.parts if q["name"] != "neck"]
    k.slices("face", "skin", "head", [(hy + hh * .8, 0, hz, hw * .95, hd * .95), (hy, 0, hz, hw * 1.05, hd * 1.05), (hy - hh * 1.2, 0, hz * .6, hw * 1.2, hd * 1.15)], c=1.3)
    k.block("jaw", "skin", "jaw", [0, hy - hh * .62, hz + hd * .7], (hw * .55, hh * .13, hd * .42), c=.3)
    k.along("maw", "maw", "head", [(hz + hd * .5, 0, hy - hh * .42, hw * .5, hh * .10), (hz + hd * 1.07, 0, hy - hh * .42, hw * .42, hh * .08)])
    k.along("eye_l", "lamp", "head", [(hz + hd * .7, hw * .44, hy + hh * .12, hw * .17, hh * .17), (hz + hd * 1.08, hw * .44, hy + hh * .12, hw * .17, hh * .17)], c=.2)
    k.bone("sway", [0, hy + hh * .7, hz], "head")

    def cap(name, bone, x, y, z, s, c=True):
        k.slices(name + "gill", "gill", bone, [(y + .3 * s, x, z, 6.4 * s, 6.2 * s), (y - .5 * s, x, z, 3.2 * s, 3.0 * s)], c=2.6 * s, mirror=False)
        k.slices(name, "cap", bone, [(y + 5.2 * s, x, z, 1.6 * s, 1.6 * s), (y + 4.4 * s, x, z, 3.8 * s, 3.7 * s), (y + 2.4 * s, x, z, 6.4 * s, 6.2 * s), (y + .4 * s, x, z, 7.6 * s, 7.4 * s), (y - .5 * s, x, z, 7.2 * s, 7.0 * s)], c=2.8 * s, two_sided=True, caps=[True, False], mirror=False)
    cap("cap", "sway", 0, hy + hh * .8, hz, 1.05)
    for i, (x, y, z, s) in enumerate(((3.9, g["sy"] + 2.4, -.8, .30), (4.9, g["sy"] + 1.2, .8, .20), (-3.0, g["sy"] + 2.0, -1.8, .24))):
        k.tube("budstalk%d" % i, "skin", "chest", [[x * .85, y - 2.4, z, 2.0 * s, 2.0 * s], [x, y, z, 1.8 * s, 1.8 * s]], mirror=False)
        cap("bud%d" % i, "chest", x, y, z, s)
    skirt(k, "ring", "gill", "chest", g["sy"] + 1.4, g["sy"] - 2.4, 3.0, 2.9, 4.8, 4.2, .4, .4, hem=.4)
    k.tint("cap_deep", .6, mats=["cap"], spots={"scale": 2.0, "min": .55, "seed": 5})
    k.tint("spot", .95, mats=["cap"], n=[0, 1, 0], nmin=-.2, spots={"scale": 2.6, "min": .70, "kind": "cells", "seed": 9})
    k.tint("gill_deep", .8, mats=["gill"], spots={"scale": .7, "min": .5, "seed": 3, "stretch": [1, 0, 1]})
    k.tint("deep", .4, mats=["skin"], spots={"scale": 1.6, "min": .56, "seed": 5, "stretch": [1, .25, 1]})
    k.tint("light", .4, ["face", "torso"], z=[1.5, 99], soft=1.5)
    k.coats = {"violet": {}, "amber": {"colors": {"cap": "#a8702c", "cap_deep": "#6b431a", "spot": "#e6d6a8", "lamp": "#ffd070"}}, "ghost": {"colors": {"cap": "#b5bdb8", "cap_deep": "#7f8a88", "spot": "#e8f0ec", "skin": "#cdd0c6", "deep": "#96998f", "light": "#e8eae0", "lamp": "#8fd6ff"}}, "scarlet": {"colors": {"cap": "#8f2f26", "cap_deep": "#561813", "spot": "#ecdfd0"}}}
    biped_clips(k, "heavy", {"upper_arm_*": [0, 0, 12], "lower_arm_*": [-20, 0, 0]}, ("slam", "cast"), rest="sit", feed="work", dead="back", roar=16, look=8)
    k.look = {"rim": .4}
    return k


@monster
def shrieker():
    k = Kit("shrieker", "A shrieker: a pale mushroom as high as a man's chest whose cap is split by a mouth. It does nothing at all until it sees a light. Looks: pale, bruised.", .4)
    k.colors.update({"skin": "#c9c0a8", "deep": "#948a72", "light": "#e6dfca", "cap": "#b5a88e", "cap_deep": "#7f735c", "maw": "#5a1f2a", "tooth": "#e0d9c0", "vein": "#8a5a6b", "gill": "#a08a7c", "glowin": "#8ff0a8"})
    for m, kd in (("skin", "coat"), ("cap", "coat"), ("maw", "matte"), ("tooth", "matte"), ("gill", "matte"), ("glowin", "glow")):
        k.mat(m, kd)
    k.u, k.geo = 1.0, {}
    k.bone("body", [0, 1, 0])
    k.bone("stalk", [0, 7, 0], "body")
    k.bone("jaw", [0, 13.0, -3.6], "stalk")               # the lower half of the cap: it drops
    k.bone("head", [0, 14.0, -3.8], "stalk")
    k.slices("stalk", "skin", "body", [(14.5, 0, 0, 2.6, 2.6, {"bone": "stalk"}), (9, 0, .2, 2.2, 2.2, {"bone": "stalk"}), (4, 0, 0, 3.0, 3.0, {"bone": "body"}), (0, 0, 0, 4.2, 4.2, {"bone": "body"})], c=1.4)
    k.slices("lower", "cap", "jaw", [(14.4, 0, .4, 7.0, 6.8), (12.8, 0, .4, 6.4, 6.2), (11.8, 0, .2, 3.2, 3.2)], c=2.6)
    k.slices("tongue", "maw", "jaw", [(14.7, 0, .6, 6.2, 6.0), (14.2, 0, .6, 6.2, 6.0)], c=2.4)
    k.slices("upper", "cap", "head", [(21.0, 0, -.4, 2.0, 2.0), (20.0, 0, -.2, 4.6, 4.5), (17.6, 0, .2, 6.8, 6.7), (15.4, 0, .6, 7.6, 7.4), (14.8, 0, .6, 7.2, 7.0)], c=2.8)
    k.slices("palate", "maw", "head", [(14.9, 0, .6, 6.4, 6.2), (14.6, 0, .6, 6.4, 6.2)], c=2.4)
    for i in range(9):
        a = math.radians(-80 + 160 * i / 8)
        x, z = math.sin(a) * 6.2, .6 + math.cos(a) * 6.0
        k.tube("tup%d" % i, "tooth", "head", [[x, 14.9, z, .42, .42], [x * .96, 13.2 - .4 * (i % 2), z * .97, .05, .05]])
        k.tube("tlo%d" % i, "tooth", "jaw", [[x * .93, 14.4, z * .93, .36, .36], [x * .92, 15.7, z * .92, .05, .05]])
    for i, (x, z, h) in enumerate(((5.2, 1.5, 4.4), (-4.8, 2.6, 3.2), (3.4, -4.2, 5.2), (-4.4, -3.0, 3.8))):
        k.slices("pup%d" % i, "skin", "body", [(h, x, z, .5, .5), (0, x, z, .8, .8)], c=.2)
        k.slices("pupcap%d" % i, "cap", "body", [(h + 1.7, x, z, .5, .5), (h + 1.0, x, z, 1.5, 1.5), (h - .1, x, z, 1.8, 1.8)], c=.7)
    k.tint("cap_deep", .55, mats=["cap"], spots={"scale": 1.7, "min": .55, "seed": 5})
    k.tint("vein", .7, mats=["cap", "skin"], spots={"scale": 2.4, "max": .10, "min": -1, "kind": "cells", "seed": 8})
    k.tint("deep", .5, ["stalk"], spots={"scale": .9, "min": .52, "seed": 3, "stretch": [1, .15, 1]})
    k.tint("glowin", .9, ["pupcap*"], spots={"scale": 1.0, "min": .74, "seed": 5})
    k.coats = {"pale": {}, "bruised": {"colors": {"cap": "#7a6480", "cap_deep": "#4a3850", "skin": "#b0a4a8", "deep": "#786c74"}}}
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, 16, 3]}}}
    shut, wide = {}, {"head": [-34, 0, 0], "jaw": [16, 0, 0], "stalk": [-6, 0, 0]}
    k.loop("stand", shut, [{"bone": "stalk", "ch": "rx", "amp": 1.6}, {"bone": "stalk", "ch": "rz", "amp": 1.4, "at": .3}, {"bone": "head", "ch": "rx", "amp": -1.6, "at": .1}], 5.0)
    for n in ("walk", "run"):                             # it leans, it cannot go
        k.loop(n, {"stalk": [8, 0, 0], "head": [-4, 0, 0]}, [{"bone": "stalk", "ch": "rz", "amp": 4, "k": 2}, {"bone": "head", "ch": "rx", "amp": -3, "k": 2}], 1.2)
    scream = [(0, shut), (.2, {"stalk": [10, 0, 0], "head": [2, 0, 0]}), (.34, wide), (.5, mix(wide, {"stalk": [0, 0, 4], "head": [-6, 0, 0]})), (.66, mix(wide, {"stalk": [0, 0, -4]})), (.84, wide), (1, shut)]
    k.once("notice", scream, 1.6)
    k.attack(1, {"stalk": [14, 0, 0], "head": [2, 0, 0]}, None, wide, None, .7, .5)
    k.attack(2, {"stalk": [-20, 0, 0], "head": [-24, 0, 0], "jaw": [10, 0, 0]}, None, {"stalk": [34, 0, 0], "head": [-10, 0, 0], "jaw": [4, 0, 0]}, None, .6, .34)
    k.once("hurt", [(0, shut), (.35, {"stalk": [-14, 0, 12], "head": [-12, 0, 0], "jaw": [8, 0, 0]}), (1, shut)], .3)
    k.once("dead", [(0, shut), (.5, {"stalk": [30, 0, 30], "head": [-20, 0, 0], "jaw": [14, 0, 0]}), (1, {"stalk": [26, 0, 74, 0, -3.4, 0], "head": [-16, 0, 0], "jaw": [18, 0, 0]})], .9)
    k.loop("rest", {"stalk": [4, 0, 0], "head": [2, 0, 0]}, [{"bone": "stalk", "ch": "rx", "amp": .8}], 6.0)
    k.loop("feed", {"stalk": [20, 0, 0], "head": [-14, 0, 0], "jaw": [8, 0, 0]}, [{"bone": "head", "ch": "rx", "amp": 12, "k": 3}], 2.0)
    k.unsettled = True
    k.look = {"rim": .5}
    return k


@monster
def vine_horror():
    k = Kit("vine_horror", "A vine horror: a knot of creeper as big as a cart that has learned to pull. Leaf-green outside, raw red in the throat of it, thorned runners going out on every side. Looks: green, blood-leaf.", .5, 1.15)
    k.colors.update({"skin": "#4f6b2c", "deep": "#2b3d18", "light": "#86a048", "leaf": "#6b8a34", "leaf_deep": "#3c5220", "maw": "#7a2230", "petal": "#a03a44", "petal_deep": "#5f1c26", "thorn": "#c4b48a", "wood": "#5a4632", "eye": "#f0d25a"})
    for m, kd in (("skin", "coat"), ("leaf", "matte"), ("maw", "matte"), ("petal", "matte"), ("thorn", "matte"), ("wood", "matte")):
        k.mat(m, kd)
    k.u, k.geo = 2.2, {}
    k.bone("body", [0, 5, 0])
    k.bone("head", [0, 9, 1.5], "body")
    k.bone("jaw", [0, 9.5, 2.5], "head")
    k.slices("bole", "wood", "body", [(11, 0, 0, 2.8, 2.8), (7, 0, 0, 4.2, 4.0), (2.6, 0, 0, 5.8, 5.4), (0, 0, 0, 6.6, 6.2)], c=1.8)
    for i in range(7):                                    # it is made of rope: coils round the bole
        a = math.tau * i / 7
        k.tube("coil%d" % i, "skin", "body", [[math.sin(a) * 5.6, .8, math.cos(a) * 5.2, 1.0, 1.0], [math.sin(a + 1.0) * 5.0, 4.6, math.cos(a + 1.0) * 4.6, .95, .95], [math.sin(a + 2.1) * 3.8, 8.4, math.cos(a + 2.1) * 3.5, .85, .85], [math.sin(a + 3.0) * 2.4, 11.6, math.cos(a + 3.0) * 2.2, .6, .6]], up=[0, 1, 0])
    k.slices("throat", "maw", "head", [(16.6, 0, 3.2, 3.2, 2.8), (13.5, 0, 2.4, 2.6, 2.3), (10.5, 0, 1.2, 1.6, 1.5)], c=1.0, two_sided=True, caps=[False, True])
    for i in range(6):
        a = math.tau * i / 6
        sx, cz = math.sin(a), math.cos(a)
        b = "jaw" if cz > .3 else "head"
        k.tube("lobe%d" % i, "petal", b, [[sx * 1.8, 11.8, 1.8 + cz * 1.6, 1.4, .3], [sx * 3.6, 16.0, 3.0 + cz * 3.2, 2.0, .26], [sx * 5.4, 19.4, 3.8 + cz * 5.0, 1.3, .2], [sx * 5.6, 21.0, 4.0 + cz * 5.2, .1, .08]], two_sided=True)
        for j in range(2):
            k.tube("spine%d_%d" % (i, j), "thorn", b, [[sx * (4.2 + j), 17.2 + j * 1.9, 3.2 + cz * (3.8 + j), .22, .22], [sx * (2.6 + j), 17.8 + j * 2.0, 3.2 + cz * (2.2 + j), .04, .04]])
    for i, h in enumerate((18, 66, 118, 168, -42, -92, -142)):
        a = math.radians(h)
        nm = "run%d" % i
        pts = tentacle(k, nm, [math.sin(a) * 4.4, 2.6, math.cos(a) * 4.2], h, 4, 8.0 if i % 2 else 9.4, 1.15, .3, "skin", rise=-.45)
        for j in range(4):
            p = pts[1 + j * 2]
            k.tube("th%d_%d" % (i, j), "thorn", "%s_%d" % (nm, j), [[p[0], p[1] + p[3] * .8, p[2], .26, .26], [p[0], p[1] + p[3] + 1.2, p[2], .04, .04]], mirror=False)
            k.block("lf%d_%d" % (i, j), "leaf", "%s_%d" % (nm, j), [p[0] + math.cos(a) * 1.6 * (-1) ** j, p[1] + .5, p[2] - math.sin(a) * 1.6 * (-1) ** j], (1.4, .12, 1.0), rot=[14, h + 50 * (-1) ** j, 10], c=.4, mirror=False)
    k.tint("deep", .6, mats=["skin", "wood"], spots={"scale": 1.4, "min": .54, "seed": 5})
    k.tint("light", .5, mats=["skin"], spots={"scale": 1.0, "min": .7, "seed": 9})
    k.tint("leaf_deep", .6, mats=["leaf"], spots={"scale": 1.0, "min": .55, "seed": 4})
    k.tint("petal_deep", .8, mats=["petal"], spots={"scale": 1.2, "min": .54, "seed": 3})
    k.coats = {"green": {}, "blood": {"colors": {"leaf": "#8a3a2c", "leaf_deep": "#501d17", "skin": "#5a5a34", "petal": "#c4a03a", "petal_deep": "#7f621c"}}}
    k.life = {"body": "body", "head": "head", "points": {"head": {"bone": "head", "at": [0, 15, 3]}}}
    k.look = {"rim": .3}
    return arms_clips(k, up=(24, 16, -22, -28), attacks=((0, 1, 4), "all"), sink=2.0, walk=1.0, roar=34, wave=12)


@monster
def rot_hulk():
    k = Kit("rot_hulk", "A rot hulk: a fallen log, a shelf of fungus and a barrow-load of moss, standing up. One arm is a stump and one is a whole bough; there is a hollow where a face might be, and something lit in it. Looks: brown, green, white-rot.", .5)
    H = 44.0
    biped(k, H=H, hip=.34, sh=7.2, shy=.66, fore=(3.4, 6.0), chest=(6.6, 5.0), waist=(5.8, 4.6), hips=(5.4, 4.4), belly=(6.4, 5.2, .8), head=(3.0, 3.0, 2.8), neck_y=H * .70, head_y=H * .75, arm=.44, thick=1.6, splay=1.3, hipx=3.0, hand=2.0, fingers=3, claw=1.0, grip=False, foot=(2.2, 2.8, 1.0), toes=0, round=.5)
    green_mats(k, skin="#5a4636", deep="#2c2018", light="#857058", fungus="#b08a4c", fungus_deep="#6f5129", fungus_pale="#dcc48c", lamp="#d6f07a", void="#0f0b08")
    for m, kd in (("fungus", "matte"), ("void", "matte")):
        k.mat(m, kd)
    g = k.geo
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.parts = [q for q in k.parts if q["name"] not in ("neck",)]
    # a sawn trunk for a head: rings, a split, the light inside
    k.slices("stump", "skin", "head", [(hy + hh * 1.3, 0, hz - .4, hw * .95, hd * .95), (hy + hh * .3, 0, hz, hw * 1.12, hd * 1.12), (hy - hh * 1.4, 0, hz - .8, hw * 1.4, hd * 1.3)], c=1.0)
    k.block("split", "void", "head", [0, hy + .1, hz + hd * 1.06], (hw * .5, hh * .72, .22), rot=[0, 0, 7], c=.5)
    k.block("eye0", "lamp", "head", [.75, hy + hh * .24, hz + hd * 1.15], (.42, .34, .16))
    k.block("eye1", "lamp", "head", [-.6, hy + hh * .05, hz + hd * 1.15], (.3, .26, .16))
    k.block("jaw", "skin", "jaw", [0, hy - hh * .85, hz + hd * .9], (hw * .9, hh * .26, hd * .5), c=.4)
    for i, (a, l) in enumerate(((0.3, 5.0), (2.4, 3.6), (4.2, 6.0))):
        k.tube("snag%d" % i, "skin", "head", [[math.sin(a) * 1.6, hy + hh * 1.1, hz + math.cos(a) * 1.4, .7, .7], [math.sin(a) * 3.0, hy + hh * 1.1 + l * .6, hz + math.cos(a) * 2.4, .45, .45], [math.sin(a) * 3.4, hy + hh * 1.1 + l, hz + math.cos(a) * 3.0, .1, .1]])
    for i, (b, x, y, z, s, t) in enumerate((("chest", 5.6, g["sy"] + 1.0, g["fs"] + 1.4, 3.6, 20), ("chest", 6.6, g["sy"] - 2.4, g["fs"] + .4, 3.0, 40), ("chest", 5.0, g["sy"] - 5.4, 3.4, 2.4, 14), ("chest", -5.4, g["sy"] - 1.0, -2.6, 3.4, 200), ("chest", -4.2, g["sy"] - 5.0, -4.0, 2.8, 190), ("spine", -5.4, g["waist_y"] + .6, 2.0, 2.6, -40), ("body", 4.8, g["hip"] + 1, -3.0, 2.6, 130))):
        k.slices("shelf%d" % i, "fungus", b, [(y + .7, x, z, s * .7, s * .62), (y + .1, x, z, s, s * .9), (y - .45, x, z, s * .7, s * .6)], c=s * .42)
    ax, ay, az = g["shoulder"]
    k.slices("stumparm", "skin", "lower_arm_r", [(g["elbow"][1] + 1, -g["elbow"][0], g["elbow"][2], 2.2, 2.3), (g["wrist"][1] - 1, -g["wrist"][0], g["wrist"][2], 2.9, 3.0), (g["wrist"][1] - 4.6, -g["wrist"][0], g["wrist"][2] + .4, 2.6, 2.7)], c=1.0)
    k.cut(["palm_r", "finger0_r", "finger1_r", "finger2_r", "thumb_r", "claw0_r", "claw1_r", "claw2_r"])
    skirt(k, "mossback", "moss", "chest", g["sy"] + 3.6, g["waist_y"] - 1, 4.0, 3.2, 8.0, 6.2, g["fs"] - 1.6, -1.2, hem=.7, bone2="spine")
    k.cut("mossback", z=[g["fs"] + 1.6, 99])
    skirt(k, "mosship", "moss", "body", g["hip"] + 2.0, g["hip"] - 7.0, 5.8, 4.8, 6.6, 5.4, .2, 0, hem=.75)
    barky(k, ["torso", "arm_*", "leg_*", "stump", "jaw", "stumparm", "snag*", "foot_*"], 1.3)
    k.tint("ring", .8, ["stumparm"], n=[0, -1, 0], nmin=.6, spots={"scale": 1.0, "min": .5, "seed": 3})
    k.colors["ring"] = "#b39a70"
    k.tint("fungus_deep", .7, ["shelf*"], spots={"scale": 1.0, "min": .56, "seed": 4})
    k.tint("fungus_pale", .9, ["shelf*"], n=[0, -.6, 1], nmin=.7)
    k.tint("moss_deep", .7, ["mossback", "mosship"], spots={"scale": 1.3, "min": .5, "seed": 2, "stretch": [1, .4, 1]})
    k.coats = {"brown": {}, "green": {"colors": {"skin": "#4a4a34", "deep": "#25271a", "light": "#737352", "fungus": "#8a3f2c", "fungus_deep": "#54231a", "fungus_pale": "#d0946a"}}, "white": {"colors": {"skin": "#8f8672", "deep": "#564e40", "light": "#b8ae98", "fungus": "#d6d0b8", "fungus_deep": "#9a927a", "fungus_pale": "#f0ead6", "lamp": "#8fe0ff"}}}
    biped_clips(k, "heavy", {"upper_arm_*": [0, 0, 11], "lower_arm_*": [-16, 0, 0]}, ("slam", "sweep"), rest="crouch", feed="still", dead="front", roar=16, look=5)
    return k


# ------------------------------------------------------------------ hunger, and the dead without bodies

@monster
def wendigo():
    k = Kit("wendigo", "A wendigo: four metres tall and no wider than a door, a stag's skull where its face froze off, a crown of dead branches, frost-grey hide drawn over every bone, hands that hang to its shins. Looks: ash, frost, blood-dark.", .5)
    H = 60.0
    biped(k, H=H, hip=.50, sh=6.2, shy=.745, fore=(4.8, 10.0), chest=(4.4, 3.4), waist=(2.4, 2.0), hips=(3.0, 2.3), head=(2.2, 2.6, 2.4), neck_y=H * .775, head_y=H * .80, arm=.52, thick=.60, splay=.9, hipx=2.1, hand=1.75, claw=3.2, grip=False, fingers=4, foot=(1.2, 3.0, .55), toes=3, toe_claw=1.4, beast_legs=True, round=.42)
    std_mats(k, skin="#5f5a57", deep="#312d2c", light="#8f8781", inner="#5a2f2a", bone="#c9bd9e", bone_deep="#85795f", fur="#3a3533", fur_deep="#1d1a19", lamp="#d9f0ff", void="#0c0a0a", claw="#1b1716", tooth="#b8a87c", frost="#d6e0e4", blood="#4a1512")
    for m, kd in (("bone", "matte"), ("fur", "hair"), ("lamp", "glow"), ("void", "matte")):
        k.mat(m, kd)
    g = k.geo
    hy, hz = g["hy"], g["hz"]
    k.along("neckbone", "skin", "neck", [(g["fs"] - .4, 0, g["sy"] + 1.4, 2.0, 2.0, {"bone": "chest"}), (hz - 2.0, 0, hy - .6, 1.3, 1.5, {"bone": "head"})], c=.5)
    k.parts = [q for q in k.parts if q["name"] != "neck"]
    # the skull of a stag, long and open
    k.along("skull", "bone", "head", [(hz - 2.6, 0, hy + .1, 1.5, 1.6), (hz - .6, 0, hy + .4, 2.2, 1.9), (hz + 1.4, 0, hy + .1, 2.0, 1.5), (hz + 3.0, 0, hy - .4, 1.25, 1.05), (hz + 7.4, 0, hy - 1.1, 1.0, .75), (hz + 8.6, 0, hy - 1.2, .7, .5)], c=.5)
    k.along("jaw", "bone", "jaw", [(hz - .4, 0, hy - 1.7, 1.5, .45), (hz + 3.0, 0, hy - 2.0, .95, .4), (hz + 7.8, 0, hy - 2.3, .6, .32)], c=.12)
    k.along("orbit_l", "void", "head", [(hz + .4, 1.95, hy + .55, .3, .75), (hz + 2.2, 1.72, hy + .45, .3, .7)])
    k.along("eye_l", "lamp", "head", [(hz + 1.0, 2.12, hy + .5, .16, .24), (hz + 1.6, 2.04, hy + .48, .16, .24)])
    k.along("nasal_l", "void", "head", [(hz + 6.2, .55, hy - .45, .22, .16), (hz + 8.2, .42, hy - .72, .2, .14)])
    for i in range(6):
        zz = hz + 2.4 + i * .95
        k.tube("tooth%d_l" % i, "tooth", "head", [[1.05 - .07 * i, hy - 1.1 - .12 * i, zz, .17, .17], [1.05 - .07 * i, hy - 2.0 - .16 * i - .4 * (i == 5), zz + .1, .03, .03]])
        k.tube("ltooth%d_l" % i, "tooth", "jaw", [[.85 - .06 * i, hy - 1.8 - .08 * i, zz - .2, .15, .15], [.88 - .06 * i, hy - 1.0 - .1 * i, zz - .2, .03, .03]])
    for i, pts in enumerate(([[1.0, 1.6, -1.2], [3.6, 5.4, -3.8], [6.4, 12.0, -2.4]], [[1.5, 1.2, -1.8], [6.0, 3.0, -5.0], [10.4, 7.6, -5.6]], [[3.2, 4.6, -3.4], [3.0, 9.0, -5.8], [2.2, 13.4, -5.0]])):
        for _ in branch(k, "antler%d_l" % i, "bone", "head", *[[p[0], hy + p[1], hz + p[2]] for p in pts], .55, 3):
            pass
    k.bone("sway", [0, g["sy"], g["fs"]], "chest")
    skirt(k, "mane", "fur", "sway", g["sy"] + 3.4, g["sy"] - 8.5, 2.8, 2.6, 7.0, 4.6, g["fs"] + .2, g["fs"] - 1.4, hem=.8)
    skirt(k, "loinfur", "fur", "body", g["hip"] + 2, g["hip"] - 9, 3.2, 2.6, 3.6, 3.0, 0, 0, hem=.8)
    skirt(k, "cuff_l", "fur", "lower_arm_l", g["elbow"][1] + .6, g["elbow"][1] - 9, 1.1, 1.2, 1.7, 1.9, g["elbow"][2], g["elbow"][2] + .4, hem=.85, x=g["elbow"][0] + .1)
    for i in range(8):                                    # every rib and every knuckle of the spine
        y = g["sy"] - 1.8 - i * 1.7
        k.tint("deep", .9, ["torso"], y=[r(y - .45), r(y + .3)], ax=[.7, 99], z=[-1.5, 99])
        t = i / 7
        k.block("spine%d" % i, "skin", "chest" if i < 5 else "spine", [0, lerp(g["sy"] + 1.0, g["waist_y"], t), lerp(g["fs"] - 3.3, -2.4, t)], (.5, .7, .6), rot=[-28, 0, 0], taper=.35)
    k.tint("deep", .55, ["arm_*", "leg_*", "torso", "neckbone"], spots={"scale": 1.8, "min": .54, "seed": 5, "stretch": [1, .3, 1]})
    k.tint("light", .4, ["arm_*", "leg_*", "torso"], spots={"scale": 1.2, "min": .68, "seed": 15, "stretch": [1, .3, 1]})
    k.tint("bone_deep", .6, mats=["bone"], spots={"scale": 1.2, "min": .54, "seed": 6})
    k.tint("blood", .8, ["jaw", "tooth*", "ltooth*", "claw*", "finger*"], spots={"scale": 1.0, "min": .46, "seed": 8})
    k.tint("fur_deep", .7, mats=["fur"], spots={"scale": 1.2, "min": .5, "seed": 2, "stretch": [1, .3, 1]})
    k.coats = {"ash": {}, "frost": {"colors": {"skin": "#7d868c", "deep": "#454d54", "light": "#a8b1b5", "fur": "#8a9196", "fur_deep": "#565e64"}, "paint": [{"color": "frost", "a": .8, "mats": ["fur", "skin", "bone"], "n": [0, 1, 0], "nmin": .1, "spots": {"scale": 1.1, "min": .46, "seed": 4}}]}, "blood": {"colors": {"skin": "#4a3432", "deep": "#251817", "light": "#6f514c", "fur": "#241a1a", "fur_deep": "#100b0b", "lamp": "#ff9a6a"}}}
    biped_clips(k, "beast", {"upper_arm_*": [-8, 0, 7], "lower_arm_*": [-14, 0, 0], "head": [-4, 0, 6]}, ("claw", "sweep"), rest="crouch", feed="gnaw", dead="front", roar=38, look=12)
    k.look = {"rim": .4}
    return k


def phantom(sid, doc, colors, H=27.0, eye="glow", legs=False, skull=None, stip=(8.5, .6), h=2.4, **o):
    """Someone who is not all there: robed to nothing, stippled away below, drifting a hand above the floor."""
    k = corpse(sid, doc, dict(dict(skin="#8fb0b4", deep="#5a7c84", light="#c4dcdc", rag="#7fa3aa", rag_deep="#4f727c", hair="#9fbcc0", hair_deep="#64868e", glow="#e8fbff", socket="#26444e", maw="#1f3a44", inner="#6a929a", tooth="#c4dcdc", claw="#8fb0b4"), **colors), H=H, eye=eye, skull=dict(dict(nose="small", nose_size=(.9, .9), jaw=(.70, .42, .90), ear="none", cheek=.92), **(skull or {})), **dict(dict(claw=0, thick=.66), **o))
    if not legs:
        no_legs(k)
    k.haunt = (stip, h)
    return k


def haunt_clips(k, hold, attacks=("claw", "cast"), roar=34, look=8):
    (top, bot), h = k.haunt
    parts = sorted({q["name"] if not q["name"].endswith("_l") else q["name"][:-1] + "*" for q in k.parts if not q["name"].startswith(("skull", "eye", "jaw", "brow", "socket", "maw", "teeth", "nose", "cheek"))})
    stipple(k, parts, top, bot, .10, .72)
    k.cut(parts, chance=.05)
    biped_clips(k, "stiff", hold, attacks, rest="none", feed="still", dead="front", roar=roar, look=look)
    hover(k, h, .7)
    for c in ("walk", "run"):
        k.clips[c]["pose"] = mix(k.clips[c]["pose"], {"body": [10 if c == "walk" else 20, 0, 0], "sway": [14 if c == "walk" else 28, 0, 0]})
        k.clips[c].pop("legs", None)
    k.sinks = True                                        # it does not fall: it goes down into the floor, still reaching
    k.once("dead", [(0, k.clips["dead"]["keys"][0]["pose"]), (.3, {"chest": [-20, 0, 0], "head": [-30, 0, 0], "jaw": [40, 0, 0], "upper_arm_*": [-150, 0, 24], "body": [0, 0, 0, 0, h + 1.5, 0]}), (1, {"chest": [-10, 0, 0], "head": [-34, 0, 0], "jaw": [36, 0, 0], "upper_arm_*": [-168, 0, 10], "body": [0, 50, 0, 0, r(-k.H * 1.5), 0]})], 1.4)
    k.loop("rest", {"head": [34, 0, 0], "chest": [16, 0, 0], "upper_arm_*": [-40, 0, -6], "lower_arm_*": [-96, 0, 0], "body": [0, 0, 0, 0, h * .4, 0]}, [{"bone": "chest", "ch": "rx", "amp": 3, "k": 2}, {"bone": "head", "ch": "ry", "amp": 7}, {"bone": "body", "ch": "y", "amp": .5}], 5.0)
    k.unsettled = True
    k.look = {"rim": .7}
    return k


@monster
def restless_ghost():
    k = phantom("restless_ghost", "A restless ghost: whoever it was, worn thin as breath, the clothes they died in going to mist at the knee, a face that has cried a long time. Looks: a woman in her shift with loosened hair, a hooded man, a soldier with his helm, a drowned grey child of the house.", {})
    g = k.geo
    longhair(k, "hair", y1=g["waist_y"] - 1, w=1.2)
    ragged(k, "gown", "rag", y1=.6, w=1.05, hem=.5)
    sleeves(k, "gown_sleeve_l", "rag", .86, .5)
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("hood", "rag", "head", [(hy + hh * 1.3, 0, hz - hd * .5, hw * .5, hd * .5), (hy + hh * .8, 0, hz - hd * .1, hw * 1.15, hd * 1.08), (hy - hh * .2, 0, hz - hd * .1, hw * 1.3, hd * 1.15), (hy - hh * 1.4, 0, hz - hd * .3, hw * 1.6, hd * 1.2)], c=.6, two_sided=True, caps=[True, False])
    k.cut("hood", z=[hz + hd * .3, 99], y=[hy - hh * 1.0, hy + hh * .72], ax=[0, hw * 1.0])
    helm(k)
    for q in k.parts:
        if q["name"].startswith("helm"):
            q["mat"] = "rag"
    k.tint("rag_deep", .5, ["gown_sleeve_*", "hood"], spots={"scale": 1.2, "min": .5, "seed": 7, "stretch": [1, .3, 1]})
    k.tint("socket", .7, ["skull"], z=[hz + hd * .5, 99], ax=[hw * .34, hw * .52], y=[hy - hh * .55, hy])     # the tears
    k.looks({"shift": {"parts": ["hair"]}, "hooded": {"parts": ["hood"], "colors": {"rag": "#6b8a94", "rag_deep": "#3f5c66"}}, "soldier": {"parts": ["helm*"], "colors": {"rag": "#7a9a92", "rag_deep": "#4a6b64"}}, "warm": {"parts": ["hair"], "colors": {"skin": "#a8b09a", "deep": "#6f7a68", "light": "#d6dcc4", "rag": "#98a08a", "rag_deep": "#636c58", "glow": "#fff0c4"}}})
    return haunt_clips(k, {"upper_arm_l": [-42, 0, 6], "upper_arm_r": [-26, 0, -8], "lower_arm_*": [-34, 0, 0], "hand_*": [34, 0, 0], "head": [6, 0, 9]})


@monster
def echo_spirit():
    k = phantom("echo_spirit", "An echo: a singer's shape made of the ringing in the spires, tall and faceless but for a mouth, ringed with crystal that hums. It gives you your own spell back. Looks: rose, azure.", {"skin": "#a89ac4", "deep": "#6b5f8a", "light": "#d9cdec", "rag": "#8a7ab0", "rag_deep": "#57497c", "glow": "#f0e0ff", "crystal": "#cfb4f0", "crystal_deep": "#8a68b8"}, H=31.0, eye="skin", skull=dict(nose="small", nose_size=(.3, .5), eye=(.42, .06, .04, .03)), stip=(9.5, .8))
    g = k.geo
    k.mat("crystal", "metal", grain=.05, top=.14)
    ragged(k, "gown", "rag", y1=.8, w=.95, hem=.5)
    sleeves(k, "gown_sleeve_l", "rag", .95, .6)
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        k.tube("crown%d" % i, "crystal", "head", [[math.sin(a) * hw * .8, hy + hh * .7, hz - .5, .42, .42], [math.sin(a) * hw * 1.5, hy + hh * (1.6 + .5 * (i == 2)), hz - .9, .34, .34], [math.sin(a) * hw * 2.0, hy + hh * (2.4 + 1.0 * (i == 2)), hz - 1.2, .04, .04]])
    k.bone("ring", [0, g["chest_y"], 0], "body")
    for i in range(6):                                    # shards that circle it
        a = math.tau * i / 6
        x, z, y = math.sin(a) * 6.4, math.cos(a) * 6.4, g["chest_y"] + 1.6 * math.sin(a * 2)
        k.tube("shard%d" % i, "crystal", "ring", [[x, y - 1.7, z, .05, .05], [x, y, z, .6, .6], [x, y + 2.3, z, .05, .05]])
    k.tint("crystal_deep", .5, mats=["crystal"], spots={"scale": .8, "min": .55, "seed": 4})
    k.coats = {"rose": {}, "azure": {"colors": {"skin": "#8ab0c9", "deep": "#547a94", "light": "#c4e0ee", "rag": "#6f9ab8", "rag_deep": "#416a88", "crystal": "#a8dcf4", "crystal_deep": "#5fa0c4"}}}
    haunt_clips(k, {"upper_arm_*": [-18, 0, 20], "lower_arm_*": [-50, 0, 0], "hand_*": [-20, 0, 0], "head": [-6, 0, 0]}, ("cast", "claw"), roar=42)
    spin(k, "ring")
    return k


@monster
def shard_wraith():
    k = phantom("shard_wraith", "A shard wraith: a hooded nothing in a coat of black glass. It is easiest to see in something polished. Looks: obsidian, smoked, blood glass.", {"skin": "#26222c", "deep": "#121016", "light": "#4a4456", "rag": "#1c1922", "rag_deep": "#0c0a10", "glow": "#c4a8ff", "socket": "#050407", "glass": "#2c2634", "glass_edge": "#8a7ca8", "claw": "#2c2634", "tooth": "#6b6478"}, H=31.0, stip=(10, .8), arm=.38, claw=1.6, grip=False, skull=dict(eye=(.42, .06, .16, .08)))
    g = k.geo
    k.mat("glass", "metal", grain=.04, top=.2)
    ragged(k, "gown", "rag", y1=.8, w=1.05, hem=.6)
    sleeves(k, "gown_sleeve_l", "rag", .9, .6)
    hy, hz, hw, hh, hd = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"]
    k.slices("hood", "rag", "head", [(hy + hh * 1.6, 0, hz - hd * .7, hw * .3, hd * .3), (hy + hh * .95, 0, hz - hd * .1, hw * 1.15, hd * 1.15), (hy, 0, hz + hd * .02, hw * 1.35, hd * 1.32), (hy - hh * 1.5, 0, hz - hd * .3, hw * 1.9, hd * 1.25)], c=.6, two_sided=True, caps=[True, False])
    k.cut("hood", z=[hz + hd * .55, 99], y=[hy - hh * .9, hy + hh * .8], ax=[0, hw * .95])
    import random
    rng = random.Random(4)
    for i in range(26):
        a, y = rng.uniform(0, math.tau), rng.uniform(g["hip"] - 4, g["sy"] + 1.4)
        w = lerp(3.0, 3.9, abs(y - g["waist_y"]) / 8)
        b = "chest" if y > g["waist_y"] + 1.5 else ("body" if y > g["hip"] - 1 else "sway")
        x, z = math.sin(a) * w, math.cos(a) * w * .72 + (g["fs"] if b == "chest" else 0)
        n = rng.uniform(1.6, 3.6)
        k.tube("sliver%d" % i, "glass", b, [[x, y + n * .5, z, .1, .1], [x * 1.1, y, z * 1.12, rng.uniform(.4, .8), .1], [x * 1.22, y - n, z * 1.25, .04, .04]], up=[math.sin(a), 0, math.cos(a)])
    for i in range(4):
        k.tube("blade%d_l" % i, "glass", "chest", [[2.2 + i * .5, g["sy"] + 1.0 - i * .6, g["fs"] - 1.2, .7, .12], [4.0 + i * 1.3, g["sy"] + 4.4 - i * 1.9, g["fs"] - 3.4, .6, .1], [5.0 + i * 1.8, g["sy"] + 7.6 - i * 3.0, g["fs"] - 5.2, .04, .04]])
    k.tint("glass_edge", .8, mats=["glass"], spots={"scale": .7, "min": .62, "seed": 4})
    k.coats = {"obsidian": {}, "smoked": {"colors": {"glass": "#5a5248", "glass_edge": "#c4b48f", "rag": "#2c2822", "rag_deep": "#151310", "glow": "#ffd890"}}, "blood": {"colors": {"glass": "#4a1a22", "glass_edge": "#c45a5f", "rag": "#241216", "rag_deep": "#10080a", "glow": "#ff8a7a"}}}
    haunt_clips(k, {"upper_arm_*": [-12, 0, 12], "lower_arm_*": [-40, 0, 0]}, ("claw", "sweep"), roar=30)
    return k


@monster
def djinn():
    k = Kit("djinn", "A djinn: a storm in the shape of a lord. Night-dark skin with embers under it, a ram's horns, hair and beard that are smoke and stream upward, a mantle of old gold scale, and below the waist only wind and sparks. Looks: storm, brass, dusk.", .4, 1.05)
    H = 44.0
    biped(k, H=H, hip=.40, sh=7.2, shy=.72, fore=(.6, 1.2), chest=(5.8, 3.8), waist=(3.6, 2.7), hips=(3.6, 2.8), belly=(4.0, 3.1, .4), head=(2.5, 3.0, 2.7), arm=.33, thick=1.45, splay=.9, hand=1.7, round=.48)
    no_legs(k)
    std_mats(k, skin="#38404f", deep="#1f2530", light="#66758a", inner="#5a4a5a", hair="#59657a", hair_deep="#333d4e", gold="#a8843a", gem="#ff8a3a", eye="#ffc25a", lips="#2a303c", smoke="#56647a", smoke_deep="#323c4d", sash="#8a6c30", sash_deep="#54401a", horn="#1f1a1a", ember="#ff7a2c")
    for m, kd in (("hair", "hair"), ("gold", "metal"), ("gem", "glow"), ("smoke", "coat"), ("sash", "matte")):
        k.mat(m, kd)
    fairface(k, stern=1.4)
    g = k.geo
    hy, hz, hw, hh, hd, hip = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"], g["hip"]
    k.mat("horn", "matte")
    k.mat("ember", "glow", grain=.2, top=0, under=0, edge=0)
    k.bone("sway", [0, hy + hh * .6, hz - .6], "head")
    k.tube("ramhorn_l", "horn", "head", [[hw * .7, hy + hh * .72, hz - .2, 1.0, 1.0], [hw * 1.5, hy + hh * 1.2, hz - 2.0, .95, .95], [hw * 2.2, hy + hh * .7, hz - 3.4, .8, .8], [hw * 2.4, hy - hh * .2, hz - 2.4, .6, .6], [hw * 2.2, hy - hh * .5, hz - .2, .4, .4], [hw * 2.1, hy - hh * .2, hz + 1.4, .05, .05]])
    for i in range(9):                                    # hair that burns upward like smoke off a wick
        a = math.radians(-120 + 30 * i)
        k.tube("plume%d" % i, "hair", "sway", [[math.sin(a) * hw * .7, hy + hh * .6, hz - .6 - math.cos(a) * hd * .5, 1.0, .7], [math.sin(a) * hw * 1.1, hy + hh * 1.7, hz - 1.6 - math.cos(a) * hd * .8, .9, .6], [math.sin(a) * hw * .9, hy + hh * (2.6 + .4 * (i % 3)), hz - 3.4 - math.cos(a) * hd * .6, .08, .08]])
    for i in range(5):
        k.tube("beard%d" % i, "hair", "head", [[(i - 2) * .6, hy - hh * .72, hz + hd * .78, .5, .45], [(i - 2) * .75, hy - hh * 1.3, hz + hd * 1.1, .45, .35], [(i - 2) * .5, hy - hh * (1.9 + .4 * (2 - abs(i - 2))), hz + hd * 1.4, .06, .06]])
    k.tint("hair_deep", .6, ["plume*", "beard*"], spots={"scale": .9, "min": .5, "seed": 3, "stretch": [1, .3, 1]})
    k.tint("ember", 1, ["torso", "arm_*", "skull"], spots={"scale": 2.4, "max": .07, "min": -1, "kind": "cells", "seed": 12})
    for i in range(3):                                    # scales of gold over the shoulders
        for j in range(4 - i):
            k.block("scale%d_%d_l" % (i, j), "gold", "chest", [g["sh"] * (.62 + .2 * j) + .4, g["sy"] + 1.9 - i * 1.5 - j * .7, g["fs"] + .4 + 1.0 * (i == 1)], (.95, .8, 2.6 - .4 * i), rot=[0, 0, -22 - 12 * j], c=.3, taper=.8)
    k.block("earring_l", "gold", "head", [hw * 1.02, hy - hh * .36, hz - .1], (.16, .5, .5), c=.15)
    k.tube("ear_l", "skin", "head", [[hw * .95, hy + .1, hz, .3, .3], [hw * 1.15, hy + .6, hz - .3, .3, .45], [hw * 1.2, hy + 1.7, hz - .7, .05, .1]], up=[0, 0, 1])
    k.slices("collar", "gold", "chest", [(g["neck_y"] + .6, 0, g["fs"], 2.0, 1.8), (g["sy"] - 1.8, 0, g["fs"] + .2, 5.4, 3.7)], c=1.3, two_sided=True, caps=[False, False])
    k.tint("gem", 1, ["collar"], spots={"scale": 1.6, "min": .86, "kind": "cells", "seed": 5})
    for n, b, t, w in (("armlet_l", "upper_arm_l", .42, 1.62), ("bracer_l", "lower_arm_l", .82, 1.3)):
        s, e = (g["shoulder"], g["elbow"]) if n[0:3] == "arm" else (g["elbow"], g["wrist"])
        y = lerp(s[1], e[1], t)
        k.slices(n, "gold", b, [(y + .9, lerp(s[0], e[0], t), lerp(s[2], e[2], t), w, w * 1.06), (y - .9, lerp(s[0], e[0], t), lerp(s[2], e[2], t), w * .96, w)], c=w * .4)
    k.slices("sash", "sash", "body", [(hip + 2.6, 0, .2, 4.0, 3.2), (hip - .4, 0, 0, 4.1, 3.3), (hip - 3.4, 0, 0, 3.4, 2.9)], c=1.3)
    k.tint("sash_deep", .6, ["sash"], spots={"scale": 1.2, "min": .5, "seed": 4, "stretch": [1, 2, 1]})
    k.block("buckle", "gem", "body", [0, hip + 1.0, 3.3], (.8, .7, .25), rot=[0, 0, 45])
    for i in range(5):
        k.bone("tail%d" % i, [0, hip - 2 - i * 3.2, 0], "body" if i == 0 else "tail%d" % (i - 1))
    for q in range(3):                                    # three strands of smoke wound about each other
        pts = []
        for i in range(11):
            t = i / 10
            a = q * math.tau / 3 + t * 5.2
            rr = 1.9 * (1 - t) ** .7 + .5 * math.sin(t * 6)
            pts.append([math.sin(a) * rr, hip - 1.4 - t * 15.6, math.cos(a) * rr, r(2.3 * (1 - t) + .15), r(2.3 * (1 - t) + .15)])
        k.tube("smoke%d" % q, "smoke", None, pts, bones=["body"] + ["tail%d" % min(4, int(i / 2)) for i in range(10)], up=[0, 0, 1])
    k.tint("smoke_deep", .7, ["smoke*"], spots={"scale": 1.8, "min": .5, "seed": 4, "stretch": [1, .5, 1]})
    stipple(k, ["smoke*"], hip - 7, 0, .05, .6)
    k.tint("light", .45, ["torso", "arm_*"], z=[1.0, 99], soft=1.5)
    k.tint("deep", .45, ["torso", "arm_*"], spots={"scale": 2.0, "min": .58, "seed": 5})
    k.coats = {"storm": {}, "brass": {"colors": {"skin": "#6b4526", "deep": "#3f2715", "light": "#a87a48", "smoke": "#a88a5f", "smoke_deep": "#6f5636", "hair": "#8a6f4a", "hair_deep": "#544028", "lips": "#4f2f1a"}}, "dusk": {"colors": {"skin": "#4a3850", "deep": "#2b1f30", "light": "#7d6688", "smoke": "#7a6488", "smoke_deep": "#483a54", "hair": "#8a7498", "hair_deep": "#55455f", "ember": "#e05ac4", "gem": "#e05ac4"}}}
    biped_clips(k, "stiff", {"upper_arm_l": [-46, 0, 2], "lower_arm_l": [-76, -46, 0], "upper_arm_r": [-40, 0, -2], "lower_arm_r": [-80, 46, 0]}, ("cast", "sweep"), rest="none", feed="still", dead="back", roar=0, look=8)
    hover(k, 3.0, 1.0)
    for c in ("stand", "walk", "run", "feed"):
        k.clips[c].pop("legs", None)
        a = {"walk": 9, "run": 12}.get(c, 5)
        k.clips[c]["osc"] += [{"bone": "tail%d" % i, "ch": ch, "amp": a, "at": r(.14 * i + o)} for i in range(5) for ch, o in (("rx", 0), ("rz", .25))]
        if c in ("walk", "run"):
            k.clips[c]["pose"] = mix(k.clips[c]["pose"], {"tail0": [10, 0, 0], "tail1": [10, 0, 0], "tail2": [10, 0, 0]})
    k.once("dead", [(0, k.clips["dead"]["keys"][0]["pose"]), (.4, {"chest": [-20, 0, 0], "head": [-24, 0, 0], "upper_arm_*": [-120, 0, 30], "body": [0, 0, 0, 0, 4, 0]}), (1, {"chest": [30, 0, 0], "spine": [30, 0, 0], "head": [40, 0, 0], "upper_arm_*": [-20, 0, 20], "body": [20, 120, 0, 0, r(-hip + 2), 0], "tail0": [60, 0, 0], "tail1": [50, 0, 0], "tail2": [50, 0, 0]}, None, 1)], 1.2)
    k.loop("rest", {"head": [16, 0, 0], "upper_arm_l": [-46, 0, 2], "lower_arm_l": [-76, -46, 0], "upper_arm_r": [-40, 0, -2], "lower_arm_r": [-80, 46, 0]}, [{"bone": "body", "ch": "y", "amp": .8}] + [{"bone": "tail%d" % i, "ch": "rx", "amp": 4, "at": .14 * i} for i in range(5)], 6.0)
    goes_out(k, 40)
    k.unsettled = True
    k.look = {"rim": .5, "eye_shine": 1.0}
    return k


@monster
def flood_spirit():
    k = Kit("flood_spirit", "The river's spirit: a tall slow shape of brown-green water with the river's own rubbish in it, reeds for hair, a heron's stillness, pouring always from its hands. Looks: spate, clear, ice-melt.", .5, 1.1)
    H = 50.0
    biped(k, H=H, hip=.42, sh=6.4, shy=.74, fore=(1.2, 2.4), chest=(5.0, 3.6), waist=(4.0, 3.0), hips=(4.4, 3.4), head=(2.7, 3.5, 2.8), arm=.42, thick=1.2, splay=1.0, hand=1.8, grip=False, fingers=4)
    no_legs(k)
    std_mats(k, skin="#4f7a72", deep="#2c4d4a", light="#9cc4b4", inner="#5f8a84", foam="#dce8de", reed="#7a7f3c", reed_deep="#474b20", lamp="#e0ffd0", eye="#e0ffd0", wood="#5a4632", weed="#3f5a2a", lips="#3a5f5a", hair="#2f4a40")
    for m, kd in (("foam", "coat"), ("reed", "matte"), ("lamp", "glow"), ("wood", "matte"), ("weed", "hair")):
        k.mat(m, kd)
    k.mats["skin"]["kind"] = "metal"                      # wet: it takes the sky
    k.finish["skin"] = {"grain": .12, "streak": 6, "top": .16, "under": .24, "edge": 0}
    fairface(k, stern=.8)
    for q in k.parts:
        if q["name"] == "eye_l":
            q["mat"] = "lamp"
    g = k.geo
    hy, hz, hw, hh, hd, hip = g["hy"], g["hz"], g["hw"], g["hh"], g["hd"], g["hip"]
    k.bone("sway", [0, hip, 0], "body")
    k.bone("sway2", [0, hip * .45, 0], "sway")
    k.slices("column", "skin", "body", [(hip + 2, 0, 0, 4.6, 3.6, {"bone": "body"}), (hip * .7, 0, 0, 4.0, 3.4, {"bone": "sway"}), (hip * .38, 0, 0, 4.8, 4.4, {"bone": "sway2"}), (hip * .12, 0, 0, 7.4, 7.0, {"bone": "sway2"}), (0, 0, 0, 10.4, 10.0, {"bone": "sway2"})], c=2.2)
    for i in range(9):                                    # the wave it stands in breaks at the edge
        a = math.tau * i / 9
        k.tube("lap%d" % i, "foam", "sway2", [[math.sin(a) * 8.0, .2, math.cos(a) * 7.8, 1.8, .4], [math.sin(a) * 10.4, 2.4 + (i % 3) * .5, math.cos(a) * 10.0, 1.5, .35], [math.sin(a) * 11.8, 1.4, math.cos(a) * 11.4, .3, .1]])
    for i in range(12):
        a = math.radians(-150 + 300 * i / 11)
        k.tube("reed%d" % i, "reed", "head", [[math.sin(a) * hw * .8, hy + hh * .8, hz - math.cos(a) * hd * .7, .3, .14], [math.sin(a) * hw * 1.3, hy + hh * (1.5 + .3 * (i % 3)), hz - math.cos(a) * hd * 1.1 - .6, .26, .12], [math.sin(a) * hw * 1.9, hy + hh * (1.1 + .5 * (i % 3)), hz - math.cos(a) * hd * 1.6 - 1.4, .05, .05]])
    skirt(k, "veil", "skin", "head", hy + hh * .5, g["sy"] - 6, hw * 1.05, hd * .9, 5.4, 2.4, hz - .8, g["fs"] - 3.4, hem=.7)
    k.cut("veil", z=[hz + .3, 99])
    skirt(k, "pour_l", "skin", "lower_arm_l", g["wrist"][1] + 6, g["wrist"][1] - 9, 1.4, 1.5, 2.0, 2.3, g["wrist"][2] - .4, g["wrist"][2], hem=.7, x=g["wrist"][0])
    k.tube("driftwood", "wood", "chest", [[-5.6, g["chest_y"] + 1, 3.0, .7, .7], [0, g["chest_y"] - 1.4, 3.9, .8, .8], [5.0, g["chest_y"] + .6, 3.2, .5, .5], [7.4, g["chest_y"] + 2.6, 2.2, .1, .1]], up=[0, 1, 0])
    skirt(k, "sedge", "weed", "chest", g["sy"] + 1.4, g["sy"] - 7, 4.4, 3.2, 6.8, 4.4, g["fs"], g["fs"] - .2, hem=.85)
    flow = {"scale": 1.6, "seed": 3, "stretch": [1, .16, 1]}
    k.tint("light", .6, mats=["skin"], spots=dict(flow, min=.60))
    k.tint("deep", .6, mats=["skin"], spots=dict(flow, min=.52, seed=13))
    k.tint("foam", .85, ["column"], y=[0, 3.0], spots={"scale": 1.4, "min": .46, "seed": 6})
    k.tint("reed_deep", .6, ["reed*"], spots={"scale": 1.0, "min": .5, "seed": 4})
    k.coats = {"spate": {"colors": {"skin": "#6b6a4a", "deep": "#3f3d28", "light": "#a8a67a"}}, "clear": {}, "melt": {"colors": {"skin": "#6f9ab0", "deep": "#416a82", "light": "#c4e0ea", "reed": "#a8b4b0", "reed_deep": "#6f7f7e", "lamp": "#d6f4ff"}}}
    biped_clips(k, "stiff", {"upper_arm_*": [-14, 0, 14], "lower_arm_*": [-40, 0, 0], "hand_*": [-20, 0, 0]}, ("slam", "cast"), rest="none", feed="still", dead="front", roar=0, look=7)
    hip_drop = r(-hip + 3)
    for c in ("stand", "walk", "run", "feed"):
        k.clips[c].pop("legs", None)
        k.clips[c]["osc"] += [{"bone": "sway", "ch": "rz", "amp": 3, "at": .1}, {"bone": "sway2", "ch": "rz", "amp": -4, "at": .2}, {"bone": "sway2", "ch": "ry", "amp": 8}]
    k.once("dead", [(0, k.clips["dead"]["keys"][0]["pose"]), (.3, {"chest": [-14, 0, 0], "head": [-20, 0, 0], "upper_arm_*": [-150, 0, 20]}), (1, {"chest": [30, 0, 0], "spine": [40, 0, 0], "head": [30, 0, 0], "upper_arm_*": [-60, 0, 30], "body": [10, 0, 0, 0, hip_drop, 0], "sway": [0, 0, 0, 0, r(hip * .35), 0], "sway2": [0, 0, 0, 0, r(hip * .5), 0]}, None, 1)], 1.4)
    k.loop("rest", {"head": [20, 0, 0], "chest": [10, 0, 0], "upper_arm_*": [-20, 0, 6], "lower_arm_*": [-50, 0, 0]}, [{"bone": "sway2", "ch": "ry", "amp": 8}, {"bone": "chest", "ch": "rx", "amp": 2}], 6.0)
    goes_out(k, 40)
    k.unsettled = True
    k.look = {"rim": .7}
    return k
