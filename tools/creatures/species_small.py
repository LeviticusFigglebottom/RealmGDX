"""Birds, the bat, the barrow spider and the mule for make_species.py: the animals that are not a plain quadruped."""
import math

S = 1 / 16.0


def r2(v):
    return round(float(v), 2)


def ring(s, v, w, h, bone=None, **kw):
    d = {"s": r2(s), "v": r2(v), "w": r2(w), "h": r2(h)}
    if bone:
        d["bone"] = bone
    d.update(kw)
    return d


def bird(P):
    """The wing folds flat along the flank and opens by two joints (shoulder `wing_l`, wrist `tip_l`)."""
    H, L, k, Y = P["hip"], P["legs"], P["k"], P["y"]
    (wz, wy, wx), wl, wh = P["wing"]
    hx, c = L["x"], P.get("c", P["k"])
    js = [[hx, r2(H), r2(L["z"])], [hx, r2(H * .48), r2(L["z"] - H * .34)], [hx, r2(H * .1), r2(L["z"] + H * .12)], [hx, 0, r2(L["z"] + H * .2)]]
    hy, hz, hd = P["head_at"]
    ny, nz = P["neck_at"]
    hr, bk = P["head"], P["beak"]
    t0, t1 = P["tail"][0], P["tail"][-1]
    bones = [{"name": "body", "at": [0, Y, 0]}, {"name": "neck1", "parent": "body", "at": [0, ny, nz]}, {"name": "head", "parent": "neck1", "at": [0, hy, hz]},
             {"name": "jaw", "parent": "head", "on": "head", "at": [0, -.05, hr[-1][0]]},
             {"name": "wing_l", "parent": "body", "at": [wx, wy, wz], "mirror": True}, {"name": "tip_l", "parent": "wing_l", "at": [wx, wy, r2(wz - wl)], "mirror": True},
             {"name": "tail0", "parent": "body", "at": [0, t0[0], t0[1]]}]
    nl = math.hypot(hy - ny, hz - nz)
    nd = math.degrees(math.atan2(hy - ny, hz - nz))
    td = math.degrees(math.atan2(t1[0] - t0[0], t1[1] - t0[1]))
    tl = math.hypot(t1[0] - t0[0], t1[1] - t0[1])
    n0, n1 = P["neck"]
    hf = hr[-1][0]
    e, er = P["eye"]
    parts = [
        {"name": "torso", "mat": "coat", "bone": "body", "c": c, "at": [0, Y, 0], "dir": P.get("tilt", 14), "rings": [ring(*q) for q in P["body"]]},
        {"name": "neck", "mat": "coat", "c": r2(c * .6), "at": [0, ny, nz], "dir": r2(nd), "caps": [False, True], "rings": [
            ring(-nl * .5, 0, n0 * 1.1, n0 * 1.15, "body"), ring(nl * .4, 0, n0, n0, "neck1"), ring(nl, 0, n1, n1, "head")]},
        {"name": "head", "mat": "coat", "bone": "head", "c": r2(hr[1][2] * .35), "at": [0, hy, hz], "dir": hd, "rings": [ring(*q) for q in hr]},
        {"name": "beak", "mat": "beak", "bone": "head", "on": "head", "rings": [ring(hf - .1, .05, bk[1], bk[1] * .8), ring(hf + bk[0], -.05 - bk[1] * .3, .05, .05)]},
        {"name": "mandible", "mat": "beak", "bone": "jaw", "on": "head", "rings": [ring(hf - .1, -bk[1] * .75, bk[1] * .8, bk[1] * .4), ring(hf + bk[0] * .75, -bk[1] * .7, .05, .05)]},
        {"name": "eye_l", "mat": "eye", "bone": "head", "on": "head", "mirror": True, "at": e, "rings": [ring(-er, 0, .06, er), ring(er, 0, .06, er)]},
        {"name": "wing_l", "mat": "wing", "bone": "wing_l", "mirror": True, "at": [wx, wy, wz], "dir": P.get("wing_dir", 188), "rings": [
            ring(-.35 * wh, 0, .12, wh * .55), ring(wl * .2, 0, .2, wh), ring(wl * .65, 0, .16, wh * .85), ring(wl * 1.12, wh * .25, .06, wh * .2)]},
        {"name": "tip_l", "mat": "wing", "bone": "tip_l", "mirror": True, "at": [r2(wx - .12), wy, r2(wz - wl)], "dir": 8, "rings": [
            ring(-.1, 0, .06, wh * .8), ring(wl * .6, 0, .05, wh * .6), ring(wl * 1.05, wh * .2, .04, wh * .12)]},
        {"name": "tail", "mat": "wing", "bone": "tail0", "at": [0, t0[0], t0[1]], "dir": r2(td), "rings": [
            ring(0, 0, t0[2], t0[3]), ring(tl * .55, 0, (t0[2] + t1[2]) * .5, (t0[3] + t1[3]) * .5), ring(tl, 0, t1[2], t1[3])]},
        {"name": "leg_l", "mat": "leg", "mirror": True, "bones": ["leg_l0", "leg_l1", "leg_l2"], "tube": [
            js[0] + [r2(k * 1.6), r2(k * 1.9)], js[1] + [r2(k * .75)] * 2, js[2] + [r2(k * .6)] * 2]},
        {"name": "toes_l", "mat": "leg", "bone": "leg_l2", "mirror": True, "at": [hx, 0, js[3][2]], "rings": [
            ring(-H * .28, k * .5, k * .5, k * .5), ring(H * .02, k * .55, k * 1.1 * P.get("web", 1), k * .5), ring(H * .42, k * .4, k * 1.5 * P.get("web", 1), k * .35)]}]
    parts += P.get("parts", [])
    st = H * S * .8
    fn = P.get("fly_neck", 30)
    tuck = {n: [0, r2(H * .45), r2(-H * .35)] for n in ("leg_l", "leg_r")}
    fly = {"wing_l": [0, -90, 90], "wing_r": [0, 90, -90], "tip_l": [-14, 172, 0], "tip_r": [-14, -172, 0],
           "body": [P.get("fly_tilt", 8), 0, 0], "neck1": [fn, 0, 0], "head": [fn * -.8, 0, 0], "tail0": [-6, 0, 0]}
    fb = P.get("peck", [34, 40, 10])
    step = {"leg_l": 0, "leg_r": .5}
    clips = {
        "perch": {"cycle_s": 2.8, "osc": [{"bone": "body", "ch": "rx", "amp": 1.2}, {"bone": "head", "ch": "ry", "amp": 16}, {"bone": "head", "ch": "rx", "amp": 5, "k": 2, "at": .2}, {"bone": "tail0", "ch": "rx", "amp": 4, "k": 3}]},
        "peck": {"cycle_s": .9, "pose": {"body": [fb[0], 0, 0], "neck1": [fb[1], 0, 0], "head": [fb[2], 0, 0]},
                 "osc": [{"bone": "neck1", "ch": "rx", "amp": 13}, {"bone": "body", "ch": "rx", "amp": 5, "at": .04}]},
        "walk": {"stride": r2(st / .58), "legs": {"duty": .58, "lift": r2(H * .32), "tuck": 35, "contact": step},
                 "osc": [{"bone": "neck1", "ch": "rx", "amp": 9, "k": 2}, {"bone": "head", "ch": "rx", "amp": -8, "k": 2}, {"bone": "body", "ch": "rz", "amp": 4}, {"bone": "body", "ch": "ry", "amp": 4, "at": .2}]},
        "run": {"stride": r2(st / .3), "pose": {"body": [10, 0, 0], "neck1": [14, 0, 0], "head": [-18, 0, 0]}, "legs": {"duty": .3, "lift": r2(H * .4), "tuck": 45, "contact": step},
                "osc": [{"bone": "body", "ch": "rz", "amp": 7}, {"bone": "body", "ch": "y", "amp": r2(H * .06), "k": 2}, {"bone": "wing_l", "ch": "rz", "amp": 8, "k": 2}, {"bone": "wing_r", "ch": "rz", "amp": -8, "k": 2}]},
        "fly": {"cycle_s": P.get("flap_s", .3), "attach": 1, "pose": fly, "feet": tuck,
                "osc": [{"bones": ["wing_l", "wing_r"], "ch": "rx", "amp": P.get("flap", 42)}, {"bone": "tip_l", "ch": "ry", "amp": 26, "at": .18}, {"bone": "tip_r", "ch": "ry", "amp": -26, "at": .18},
                        {"bone": "body", "ch": "y", "amp": r2(-.12 * wl)}]},
        "glide": {"cycle_s": 1.6, "attach": 1, "pose": dict(fly, wing_l=[10, -90, 90], wing_r=[10, 90, -90]), "feet": tuck,
                  "osc": [{"bones": ["wing_l", "wing_r"], "ch": "rx", "amp": 3}, {"bone": "body", "ch": "rz", "amp": 5}]}}
    clips.update(P.get("clips", {}))
    for d in P.get("drop_clips", []):
        clips.pop(d, None)
    mats = {"coat": {"kind": "coat", "color": "coat"}, "wing": {"kind": "coat", "color": "wing"}, "beak": {"kind": "matte", "color": "beak"},
            "leg": {"kind": "matte", "color": "leg"}, "eye": {"kind": "eye", "color": "eye"}}
    mats.update(P.get("mats", {}))
    return {"id": P["id"], "doc": P["doc"], "texel": .25, "bones": bones, "legs": [{"name": "leg_l", "parent": "body", "mirror": True, "joints": js, "bend": [30, -62], "glide": .1}],
            "parts": parts, "mats": mats,
            "finish": {"all": {"grain": .1, "streak": 2, "top": .08, "under": .14, "edge": .04}, "eye": {"grain": 0.0, "top": 0.0, "under": 0.0, "edge": 0.0}},
            "colors": dict({"eye": "#0f0c0a", "eye_lit": "#e9e2d2"}, **P["colors"]),
            "paint": P.get("paint", []) + [{"color": "eye_lit", "a": 1, "mats": ["eye"], "space": "part", "y": [0.01, 9], "z": [0, 9]}],
            "coats": P.get("coats", {"wild": {}}), "life": {"body": "body", "head": "head", "look": [["neck1", .4, .2], ["head", .6, .6]], "tail": ["tail0"], "tail_stream": 0}, "clips": clips}


CROW = {
    "id": "crow", "build": bird, "doc": "A carrion crow: all black, and walking as if he owned the field.", "y": 4.3, "hip": 3.1, "legs": {"x": .75, "z": .2}, "k": .2, "c": .55,
    "body": [(-3.6, 0, .5, .5), (-2.4, 0, 1.15, 1.2), (-.2, 0, 1.5, 1.65), (1.6, 0, 1.3, 1.5), (2.6, .1, .8, 1.0)], "neck_at": (5.1, 2.0), "neck": (1.15, .95),
    "head_at": (6.5, 3.0, -6), "head": [(-.9, 0, .7, .7), (0, .05, .95, .9), (.9, 0, .75, .7), (1.3, -.05, .5, .45)], "beak": (1.6, .4), "eye": ([.86, .2, .55], .2),
    "wing": ((1.5, 4.9, 1.5), 4.6, 1.15), "tail": [(3.6, -3.0, .9, .25), (2.9, -6.2, 1.2, .1)],
    "colors": {"coat": "#22232a", "wing": "#1a1b22", "beak": "#2b2a2c", "leg": "#26242a", "eye_lit": "#8d8f98", "sheen": "#363b4c"},
    "paint": [{"color": "sheen", "a": .7, "mats": ["coat", "wing"], "spots": {"scale": 1.2, "min": .56, "seed": 2, "stretch": [1, 1, .4]}}], "flap_s": .34, "peck": [30, 44, 12]}

SONGBIRD = {
    "id": "songbird", "build": bird, "doc": "A small brown bird with a warm breast.", "y": 2.2, "hip": 1.5, "legs": {"x": .4, "z": .1}, "k": .1, "c": .4,
    "body": [(-1.7, 0, .3, .3), (-1.0, 0, .72, .75), (.2, 0, .95, 1.05), (1.1, .1, .75, .9), (1.5, .15, .45, .6)], "neck_at": (2.8, .8), "neck": (.75, .65),
    "head_at": (3.4, 1.1, 0), "head": [(-.6, 0, .5, .5), (0, .05, .72, .68), (.6, 0, .5, .48), (.8, -.03, .28, .26)], "beak": (.5, .2), "eye": ([.64, .12, .4], .13),
    "wing": ((.8, 2.5, .95), 1.9, .6), "tail": [(1.8, -1.4, .4, .14), (1.7, -3.2, .5, .06)],
    "colors": {"coat": "#7a5f46", "wing": "#59432f", "breast": "#b0643a", "pale": "#cdbb9d", "beak": "#4a3a2c", "leg": "#6b4c38", "bar": "#d0bd9c"},
    "paint": [{"color": "pale", "a": .9, "parts": ["torso"], "n": [0, -1, 0], "nmin": .2},
              {"color": "breast", "a": .95, "parts": ["torso", "neck", "head"], "ball": {"at": [0, 2.5, 1.7], "r": [1.2, 1.3, 1.0]}, "soft": .2},
              {"color": "bar", "a": .9, "parts": ["wing_*"], "space": "part", "z": [.5, .75]}],
    "coats": {"robin": {}, "finch": {"colors": {"coat": "#6f7442", "wing": "#42402c", "breast": "#a39a45"}}, "sparrow": {"colors": {"breast": "#a08c70"}}},
    "flap_s": .15, "peck": [30, 34, 10], "drop_clips": ["glide"]}

HEN = {
    "id": "hen", "build": bird, "doc": "A farm hen: round, low-slung and always busy.", "y": 4.1, "hip": 2.6, "legs": {"x": .75, "z": .1}, "k": .2, "c": .7, "tilt": 6,
    "body": [(-3.0, .5, .6, .7), (-2.0, .3, 1.5, 1.6), (0, -.1, 1.9, 2.0), (1.8, .1, 1.5, 1.7), (2.6, .3, .85, 1.0)], "neck_at": (5.0, 1.8), "neck": (1.2, .72),
    "head_at": (7.6, 2.8, -4), "head": [(-.6, 0, .5, .55), (.1, .05, .7, .7), (.8, 0, .55, .5), (1.0, 0, .35, .32)], "beak": (.65, .25), "eye": ([.62, .15, .45], .15),
    "wing": ((1.4, 4.5, 1.85), 3.0, 1.05), "tail": [(4.8, -2.4, .7, .6), (6.9, -4.6, .35, .7)], "wing_dir": 183,
    "parts": [{"name": "comb", "mat": "comb", "bone": "head", "on": "head", "rings": [ring(-.3, .85, .1, .2), ring(.2, 1.05, .12, .45), ring(.9, .7, .1, .2)]},
              {"name": "wattle", "mat": "comb", "bone": "head", "on": "head", "rings": [ring(.65, -.75, .22, .35), ring(1.0, -.7, .2, .28)]}],
    "mats": {"comb": {"kind": "matte", "color": "comb"}},
    "colors": {"coat": "#8a5230", "wing": "#6f3f25", "beak": "#b58f4e", "leg": "#b08a48", "comb": "#a5302a", "hackle": "#b0753c", "tailc": "#3a2a22", "speck": "#d8cfbd"},
    "paint": [{"color": "hackle", "a": .85, "parts": ["neck"], "soft": .4}, {"color": "tailc", "a": .8, "parts": ["tail"], "space": "part", "z": [1.2, 9], "soft": .5}],
    "coats": {"red": {}, "white": {"colors": {"coat": "#d9d0bd", "wing": "#c7bda8", "hackle": "#e6dfce", "tailc": "#b5ab97"}},
              "speckled": {"colors": {"coat": "#4b443f", "wing": "#3c3632", "hackle": "#8d8478"}, "paint": [{"color": "speck", "a": .8, "mats": ["coat", "wing"], "spots": {"scale": .45, "min": .66, "seed": 8}}]}},
    "peck": [26, 70, 14], "drop_clips": ["fly", "glide"],
    "clips": {"sit": {"cycle_s": 3.6, "pose": {"body": [0, 0, 0, 0, -2.1, 0], "neck1": [-10, 0, 0], "head": [8, 0, 0]}, "osc": [{"bone": "head", "ch": "ry", "amp": 18}, {"bone": "body", "ch": "rx", "amp": 1}]},
              "flap": {"cycle_s": .24, "pose": {"body": [-14, 0, 0], "wing_l": [10, -80, 70], "wing_r": [10, 80, -70], "tip_l": [-14, 120, 0], "tip_r": [-14, -120, 0], "neck1": [-10, 0, 0]},
                       "osc": [{"bones": ["wing_l", "wing_r"], "ch": "rx", "amp": 34}, {"bone": "body", "ch": "y", "amp": .2}]}}}

COCKEREL = dict(
    HEN, id="cockerel", doc="The farm cockerel: taller, gold in the hackle, a green-black sickle of a tail.", y=4.7, hip=3.1,
    neck_at=(5.8, 1.8), neck=(1.3, .75), head_at=(9.0, 2.7, -2), wing=((1.4, 5.1, 1.85), 3.1, 1.05), tail=[(5.6, -2.4, .6, .8), (9.4, -4.0, .4, 1.2)],
    parts=[{"name": "comb", "mat": "comb", "bone": "head", "on": "head", "rings": [ring(-.6, .9, .1, .3), ring(.1, 1.3, .12, .75), ring(1.0, .9, .1, .35)]},
           {"name": "wattle", "mat": "comb", "bone": "head", "on": "head", "rings": [ring(.6, -.95, .24, .6), ring(1.0, -.9, .2, .5)]},
           {"name": "sickle", "mat": "wing", "bone": "tail0", "tube": [[0, 8.4, -3.6, .25, .6], [0, 9.6, -5.2, .22, .6], [0, 8.6, -6.8, .16, .45], [0, 6.6, -7.4, .06, .12]]}],
    colors=dict(HEN["colors"], coat="#5e2f1d", wing="#7c4526", hackle="#c8893a", tailc="#1c2b26"),
    paint=HEN["paint"] + [{"color": "tailc", "a": 1, "parts": ["sickle", "tail"]}],
    coats={"gold": {}, "dark": {"colors": {"coat": "#2d2522", "hackle": "#a8672e"}}},
    clips=dict(HEN["clips"], crow={"once": True, "cycle_s": 1.8, "keys": [
        {"t": 0}, {"t": .25, "pose": {"body": [-18, 0, 0], "neck1": [-8, 0, 0], "head": [-22, 0, 0], "jaw": [26, 0, 0]}},
        {"t": .75, "pose": {"body": [-20, 0, 0], "neck1": [4, 0, 0], "head": [-30, 0, 0], "jaw": [30, 0, 0]}}, {"t": 1}]}))

GOOSE = {
    "id": "goose", "build": bird, "doc": "A farm goose: heavy behind, long in the neck, flat-footed, and sure that the yard is hers.", "y": 6.0, "hip": 3.4, "legs": {"x": 1.15, "z": .3}, "k": .3, "c": .85, "tilt": 9, "web": 1.9,
    "body": [(-5.4, .5, .7, .8), (-4.0, .1, 1.9, 2.0), (-1.4, -.5, 2.75, 3.0), (1.6, -.3, 2.6, 2.8), (3.8, .3, 1.7, 1.9), (4.7, .7, .9, 1.1)], "neck_at": (7.4, 3.4), "neck": (1.08, .74),
    "head_at": (13.2, 5.0, -8), "head": [(-1.0, 0, .7, .75), (-.1, .1, 1.0, 1.05), (.9, 0, .8, .8), (1.4, -.05, .6, .6)], "beak": (1.5, .55), "eye": ([.9, .3, .4], .18),
    "wing": ((2.6, 6.9, 2.6), 4.6, 1.5), "tail": [(6.6, -4.4, 1.1, .5), (7.2, -7.0, .9, .22)], "wing_dir": 184,
    "colors": {"coat": "#dcd6c8", "wing": "#d2cbbb", "beak": "#cf7f32", "leg": "#c8752c", "bar": "#ece7db", "flank": "#dcd6c8"},
    "paint": [{"color": "flank", "a": .9, "parts": ["torso"], "space": "part", "z": [-9, -1.0], "soft": .8},
              {"color": "bar", "a": .8, "parts": ["wing_*", "tip_*"], "space": "part", "z": [.9, 1.15]}, {"color": "bar", "a": .8, "parts": ["wing_*", "tip_*"], "space": "part", "z": [2.1, 2.35]}],
    "coats": {"white": {}, "grey": {"colors": {"coat": "#8d8475", "wing": "#665f55", "flank": "#b9b1a1", "bar": "#a89f90", "beak": "#cc8242"}},
              "pied": {"colors": {"wing": "#8a8172", "bar": "#c9c2b3"}}},
    "peck": [20, 100, -28], "drop_clips": ["fly", "glide"],
    "clips": {"sit": {"cycle_s": 4.4, "attach": 1, "feet": {"leg_l": [0, 3.2, -.3], "leg_r": [0, 3.2, -.3]}, "pose": {"body": [0, 0, 0, 0, -2.9, 0], "neck1": [-14, 0, 0], "head": [12, 0, 0]}, "osc": [{"bone": "head", "ch": "ry", "amp": 14}, {"bone": "body", "ch": "rx", "amp": .8}]},
              "run": {"stride": .56, "pose": {"body": [6, 0, 0], "neck1": [48, 0, 0], "head": [-46, 0, 0], "wing_l": [10, -46, 40], "wing_r": [10, 46, -40]}, "legs": {"duty": .34, "lift": 1.2, "tuck": 40, "contact": {"leg_l": 0, "leg_r": .5}},
                      "osc": [{"bone": "body", "ch": "rz", "amp": 8}, {"bone": "body", "ch": "y", "amp": .18, "k": 2}, {"bone": "wing_l", "ch": "rz", "amp": 9, "k": 2}, {"bone": "wing_r", "ch": "rz", "amp": -9, "k": 2}]},
              "flap": {"cycle_s": .36, "pose": {"body": [-20, 0, 0], "wing_l": [10, -80, 70], "wing_r": [10, 80, -70], "tip_l": [-14, 120, 0], "tip_r": [-14, -120, 0], "neck1": [4, 0, 0], "head": [10, 0, 0]},
                       "osc": [{"bones": ["wing_l", "wing_r"], "ch": "rx", "amp": 36}, {"bone": "body", "ch": "y", "amp": .2}]}}}


def bat(P):
    def span(rows):
        return [ring(s, .6, w, h, x=x) for s, x, w, h in rows]
    wing = span([(-5.5, 2.2, 1.2, .12), (-3.0, 4.4, 3.0, .13), (0, 5.0, 3.6, .14), (2.2, 5.0, 3.4, .16), (3.0, 5.4, 2.6, .12)])
    tip = span([(-7.0, 9.0, .5, .08), (-4.0, 11.0, 2.2, .1), (-.5, 12.8, 4.0, .1), (1.8, 12.0, 3.2, .12), (2.8, 10.0, 1.2, .1)])
    eye = [ring(-.3, 0, .2, .3), ring(.3, 0, .2, .3)]
    return {
        "id": "bat", "doc": "A barrow bat. Drawn from its middle (flyers.gd); forward is its nose, so it hangs when turned nose down.", "texel": .5, "size": .2,
        "bones": [{"name": "body", "at": [0, 0, 0]}, {"name": "head", "parent": "body", "at": [0, .2, 3.4]}, {"name": "ear_l", "parent": "head", "at": [1.2, 1.8, 4.4], "mirror": True},
                  {"name": "wing_l", "parent": "body", "at": [1.6, .6, 1.0], "mirror": True}, {"name": "tip_l", "parent": "wing_l", "at": [8.6, .6, 1.0], "mirror": True}],
        "parts": [{"name": "torso", "mat": "fur", "bone": "body", "c": .8, "rings": [ring(-5, 0, .9, .9), ring(-3.2, 0, 2.0, 1.9), ring(0, 0, 2.4, 2.3), ring(2.4, .1, 2.0, 1.9), ring(3.6, .2, 1.5, 1.5)]},
                  {"name": "head", "mat": "fur", "bone": "head", "c": .6, "at": [0, .2, 4.8], "rings": [ring(-1.8, 0, 1.4, 1.4), ring(0, .1, 1.9, 1.8), ring(1.5, -.2, 1.2, 1.1), ring(2.5, -.4, .7, .6)]},
                  {"name": "ear_l", "mat": "skin", "bone": "ear_l", "mirror": True, "at": [1.2, 1.6, 4.4], "dir": 100, "rot": [0, 0, -20], "rings": [ring(0, 0, .8, .3), ring(1.6, 0, .9, .25), ring(3.6, 0, .15, .1)]},
                  {"name": "eye_l", "mat": "eye", "bone": "head", "mirror": True, "at": [1.35, .9, 5.9], "rings": eye},
                  {"name": "foot_l", "mat": "skin", "bone": "body", "mirror": True, "rings": [ring(-6.6, -.5, .25, .25, x=.9), ring(-4.4, -.5, .3, .3, x=.8)]},
                  {"name": "wing_l", "mat": "skin", "bone": "wing_l", "mirror": True, "rings": wing}, {"name": "tip_l", "mat": "skin", "bone": "tip_l", "mirror": True, "rings": tip},
                  {"name": "arm_l", "mat": "bone", "bone": "wing_l", "mirror": True, "tube": [[1.6, .75, 1.0, .3], [8.6, .75, 2.6, .25]]},
                  {"name": "finger_l", "mat": "bone", "bone": "tip_l", "mirror": True, "tube": [[8.6, .72, 2.6, .25], [12.0, .72, 1.6, .18], [16.0, .72, -1.0, .1]]},
                  {"name": "strut_l", "mat": "bone", "bone": "tip_l", "mirror": True, "tube": [[8.8, .72, 2.4, .2], [11.0, .72, -1.5, .15], [11.6, .72, -4.6, .08]]}],
        "mats": {"fur": {"kind": "hair", "color": "fur"}, "skin": {"kind": "matte", "color": "skin"}, "bone": {"kind": "matte", "color": "bone"}, "eye": {"kind": "eye", "color": "eye"}},
        "finish": {"all": {"grain": .12, "streak": 2, "top": .05, "under": .12}, "fur": {"grain": .22, "streak": 2, "top": .1, "under": .2}},
        "colors": {"fur": "#4a3930", "skin": "#33262a", "bone": "#54403c", "eye": "#0c0908", "lit": "#c9a67a"},
        "paint": [{"color": "lit", "a": 1, "mats": ["eye"], "space": "part", "y": [0, 9], "z": [0, 9]}], "coats": {"brown": {}}, "life": {"body": "body", "head": "head"},
        "clips": {
            "fly": {"cycle_s": .18, "attach": 1, "osc": [{"bone": "wing_l", "ch": "rz", "amp": 46}, {"bone": "wing_r", "ch": "rz", "amp": -46}, {"bone": "tip_l", "ch": "rz", "amp": 38, "at": .2},
                                                         {"bone": "tip_r", "ch": "rz", "amp": -38, "at": .2}, {"bone": "body", "ch": "y", "amp": -1.0}]},
            "hang": {"cycle_s": 3.4, "attach": 1, "pose": {"wing_l": [0, 8, -58], "wing_r": [0, -8, 58], "tip_l": [0, 0, -128], "tip_r": [0, 0, 128], "head": [-20, 0, 0]},
                     "osc": [{"bone": "body", "ch": "rz", "amp": 4}, {"bone": "ear_l", "ch": "ry", "amp": 12, "k": 2}]},
            "stretch": {"cycle_s": 1.2, "attach": 1, "pose": {"wing_l": [0, 0, 8], "wing_r": [0, 0, -8], "head": [-30, 0, 0]},
                        "osc": [{"bone": "tip_l", "ch": "rz", "amp": 14, "k": 2}, {"bone": "tip_r", "ch": "rz", "amp": -14, "k": 2}]}}}


def spider(P):
    legs, parts, feet = [], [], {}
    for n, hz, ang, reach, up in [("la_l", 2.6, 52, 11.6, 1.08), ("lb_l", 1.5, 17, 10.6, 1.0), ("lc_l", .3, -20, 10.4, .95), ("ld_l", -.9, -50, 12.4, 1.06)]:
        a = math.radians(ang)
        dx, dz = math.cos(a), math.sin(a)

        def q(t, y):
            return [r2(1.7 + dx * reach * t), r2(y), r2(hz + dz * reach * t)]
        js = [[1.7, 4.0, hz], q(.36, 8.2 * up), q(.72, 4.6), q(.98, .25), q(1.0, 0)]
        legs.append({"name": n, "parent": "body", "mirror": True, "joints": js, "bend": [16, -44, -22], "axis": [r2(-dz), 0, r2(dx)]})
        mid = [r2((js[0][i] + js[1][i]) / 2) for i in range(3)]
        sh = [r2(js[1][i] * .4 + js[2][i] * .6) for i in range(3)]
        parts.append({"name": n, "mat": "leg", "mirror": True, "bones": [n + "0", n + "0", n + "1", n + "1", n + "2", n + "3"],
                      "tube": [js[0] + [.42, .5], mid + [.62, .7], js[1] + [.46, .5], sh + [.44, .5], js[2] + [.3, .34], js[3] + [.1, .1]]})
        feet[n] = (dx, dz, reach)
    gait = {"la_l": 0, "lb_r": 0, "lc_l": 0, "ld_r": 0, "la_r": .5, "lb_l": .5, "lc_r": .5, "ld_l": .5}

    def curl(k, y):
        o = {}
        for n, (dx, dz, re) in feet.items():
            o[n] = [r2(-dx * re * k), y, r2(-dz * re * k)]
            o[n.replace("_l", "_r")] = [r2(dx * re * k), y, r2(-dz * re * k)]
        return o
    up1 = {"la_l": [-1.5, 8.5, 2.0], "la_r": [1.5, 8.5, 2.0], "lb_l": [-.5, 2.4, 2.2], "lb_r": [.5, 2.4, 2.2]}
    up2 = {k: [v[0], v[1] + 1, v[2] + .5] for k, v in up1.items()}
    up3 = {"la_l": [-1.0, 11.5, 3.4], "la_r": [1.0, 11.5, 3.4], "lb_l": [-.8, 6.0, 3.4], "lb_r": [.8, 6.0, 3.4]}

    def rear(a, y, z, f):
        return {"body": [-a, 0, 0, 0, y, -z], "abdomen": [r2(a * .9), 0, 0], "head": [-9, 0, 0], "fang_l": [-f, 15, 0], "fang_r": [-f, -15, 0], "palp_l": [-f, 11, 0], "palp_r": [-f, -11, 0]}

    def eye(n, at, r):
        return {"name": n, "mat": "eyes", "bone": "head", "mirror": True, "at": at, "rings": [ring(-.2, 0, r, r), ring(.22, 0, r, r)]}
    ll = ["la_*", "lb_*", "lc_*", "ld_*"]
    palps = [{"bone": "palp_l", "ch": "rx", "amp": 12, "k": 3}, {"bone": "palp_r", "ch": "rx", "amp": 12, "k": 3, "at": .4}]
    return {
        "id": "giant_spider", "doc": "The barrow spider: a low body slung between high knees, a bone-pale brand on the abdomen, six red eyes. Its tell: it rears, fore legs high and fangs open (rear), then drops on its quarry (strike).",
        "texel": .5,
        "bones": [{"name": "body", "at": [0, 4.0, .8]}, {"name": "head", "parent": "body", "at": [0, 4.1, 2.4]}, {"name": "abdomen", "parent": "body", "at": [0, 4.5, -1.0]},
                  {"name": "fang_l", "parent": "head", "at": [.6, 3.5, 4.3], "mirror": True}, {"name": "palp_l", "parent": "head", "at": [1.3, 3.6, 3.9], "mirror": True}],
        "legs": legs,
        "parts": [{"name": "cephalo", "mat": "hide", "bone": "body", "c": .8, "at": [0, 4.0, .8], "rings": [ring(-2.0, 0, 1.1, .9), ring(-.6, .2, 2.1, 1.4), ring(1.4, .2, 2.0, 1.5), ring(2.2, .1, 1.7, 1.35)]},
                  {"name": "head", "mat": "hide", "bone": "head", "c": .6, "at": [0, 4.1, 2.8], "rings": [ring(0, 0, 1.6, 1.3), ring(1.2, .1, 1.5, 1.25), ring(2.0, -.1, 1.1, .9)]},
                  {"name": "abdomen", "mat": "hide", "bone": "abdomen", "c": 1.5, "at": [0, 4.6, -1.0], "dir": 172, "rings": [
                      ring(0, 0, .8, .8), ring(1.4, -.3, 2.5, 2.2), ring(4.2, -.7, 3.7, 3.2), ring(6.8, -.5, 3.0, 2.7), ring(8.8, 0, 1.4, 1.3), ring(9.6, .2, .5, .5)]},
                  {"name": "fang_l", "mat": "fang", "bone": "fang_l", "mirror": True, "tube": [[.6, 3.6, 4.4, .42, .42], [.7, 2.5, 5.0, .32, .34], [.5, 1.4, 4.8, .08, .08]]},
                  {"name": "palp_l", "mat": "leg", "bone": "palp_l", "mirror": True, "tube": [[1.3, 3.6, 3.9, .32], [2.2, 3.8, 5.6, .3], [2.0, 2.2, 6.6, .26]]},
                  eye("eyes_l", [.5, 4.6, 4.72], .31), eye("eyeb_l", [1.2, 4.75, 4.3], .24), eye("eyec_l", [.45, 5.35, 4.1], .2)] + parts,
        "mats": {"hide": {"kind": "coat", "color": "hide"}, "leg": {"kind": "coat", "color": "legc"}, "fang": {"kind": "leather", "color": "fang"}, "eyes": {"kind": "glow", "color": "eyes"}},
        "finish": {"all": {"grain": .14, "streak": 2, "top": .06, "under": .2, "edge": .04}, "eyes": {"grain": 0}},
        "colors": {"hide": "#3b3029", "legc": "#2f2621", "fang": "#17100e", "eyes": "#e03020", "brand": "#b8a274", "deep": "#221b17", "band": "#8e7a56"},
        "paint": [{"color": "deep", "a": .6, "parts": ["abdomen", "cephalo"], "spots": {"scale": 1.3, "min": .55, "seed": 12}},
                  {"color": "brand", "a": .95, "parts": ["abdomen"], "y": [5.6, 99], "ax": [0, .6], "z": [-9.4, -2.4]},
                  {"color": "brand", "a": .95, "parts": ["abdomen"], "y": [5.6, 99], "ax": [0, 2.2], "z": [-4.9, -4.1]},
                  {"color": "brand", "a": .95, "parts": ["abdomen"], "y": [5.6, 99], "ax": [0, 1.6], "z": [-7.2, -6.5]},
                  {"color": "band", "a": .8, "parts": ll, "y": [6.8, 9]}, {"color": "band", "a": .5, "parts": ll, "y": [1.6, 2.4]}],
        "coats": {"barrow": {}}, "life": {"body": "body", "head": "head"},
        "clips": {
            "stand": {"cycle_s": 3.0, "osc": [{"bone": "body", "ch": "y", "amp": .2}, {"bone": "abdomen", "ch": "rx", "amp": 2.5, "at": .2}] + palps},
            "walk": {"stride": .62, "legs": {"duty": .58, "lift": 1.9, "contact": gait}, "osc": [{"bone": "body", "ch": "y", "amp": .22, "k": 2}, {"bone": "abdomen", "ch": "ry", "amp": 4}, {"bone": "body", "ch": "rz", "amp": 2}]},
            "rear": {"once": True, "cycle_s": .5, "keys": [{"t": 0}, {"t": .45, "pose": rear(26, 1.6, 1.4, 38), "feet": up1}, {"t": 1, "pose": rear(32, 2.0, 2.0, 46), "feet": up2}]},
            "strike": {"once": True, "cycle_s": .35, "keys": [
                {"t": 0, "pose": rear(32, 2.0, 2.0, 46), "feet": up2}, {"t": .3, "pose": rear(40, 2.8, 1.0, 54), "feet": up3},
                {"t": .58, "pose": {"body": [14, 0, 0, 0, -.6, 3.4], "abdomen": [-10, 0, 0], "head": [6, 0, 0], "fang_l": [16, 0, 0], "fang_r": [16, 0, 0]}, "feet": {"la_l": [-2.0, 0, 2.6], "la_r": [2.0, 0, 2.6]}}, {"t": 1}]},
            "hurt": {"once": True, "cycle_s": .25, "keys": [{"t": 0}, {"t": .4, "pose": {"body": [-10, 0, 8, 0, -1.4, -1.6], "abdomen": [12, 0, 0]}}, {"t": 1}]},
            "lurk": {"cycle_s": 2.6, "pose": {"body": [0, 0, 0, 0, -1.2, 0]}, "osc": [{"bone": "abdomen", "ch": "rx", "amp": 3}] + palps},
            "dead": {"once": True, "cycle_s": .7, "keys": [{"t": 0}, {"t": .4, "attach": .6, "pose": {"body": [10, 0, 60, 0, 1.2, 0]}, "feet": curl(.25, 1.0)},
                                                           {"t": 1, "attach": 1, "pose": {"body": [0, 0, 178, 0, -.6, 0], "abdomen": [-6, 0, 0]}, "feet": curl(.72, 1.6)}]}}}


def plain(P):
    return {k: v for k, v in P.items() if k != "build"}


MULE = {
    "id": "mule", "build": plain, "doc": "A carrier's mule: a horse's frame under a donkey's ears, a hogged mane and a cow's tail. Everything not said here is the horse's.",
    "extends": "horse", "size": .92, "outfits": ["cart_harness", "pack_load"],
    "bones": [{"name": "forelock", "drop": True}] + [{"name": "mane%d_l" % i, "drop": True} for i in range(1, 6)],
    "parts": [{"name": "lock%d_l" % i, "drop": True} for i in range(1, 6)] + [
        {"name": "forelock", "drop": True},
        {"name": "ear_l", "at": [1.05, 1.6, -1.0], "dir": 116, "rot": [0, 0, -20], "rings": [ring(-.4, 0, .6, .45), ring(2.0, 0, .85, .45), ring(4.4, 0, .6, .35), ring(6.2, 0, .12, .12)]},
        {"name": "crest", "rings": [ring(1.2, 4.0, .4, .4, "neck1"), ring(3.0, 4.1, .45, .7, "neck1"), ring(8.0, 3.5, .45, .7, "neck2"), ring(12.4, 2.6, .4, .6, "head")]},
        {"name": "tail", "rings": [ring(-.5, .2, .5, .5, "tail0"), ring(1.4, -1.2, .45, .5, "tail0"), ring(5.0, -2.0, .4, .45, "tail1"), ring(8.5, -2.2, .6, .7, "tail2"), ring(12.0, -2.1, .95, 1.1, "tail3"), ring(16.0, -1.9, .5, .6, "tail3")]}],
    "colors": {"coat": "#6b5544", "deep": "#46362b", "light": "#a08870", "points": "#33281f", "mane": "#2a211b", "skin": "#8f7f6f", "inner": "#8a7464"},
    "coats": {"bramble": {"doc": "The mule's own brown.", "paint": []}, "chestnut": {"doc": "A sorrel-brown mule, dark-maned like the other.", "colors": {"coat": "#6a4a38", "deep": "#483227", "light": "#94765e", "points": "#33261f", "mane": "#2a1f19", "skin": "#8a7768"}, "paint": []}}, "life": {"mane": []}}

ALL = [CROW, SONGBIRD, HEN, COCKEREL, GOOSE, {"id": "bat", "build": bat}, {"id": "giant_spider", "build": spider}, MULE]
