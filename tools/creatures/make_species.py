"""Writes the valley's four-legged species (data/creatures/*.json) from a page of proportions each.

Only a starting aid for authors: the game reads the JSON, and a species may as well be written by hand (the horse,
the birds, the bat and the spider are). The written files have been
corrected by hand since (poses, eyes), so a species that exists is left alone unless --force is given. Lengths in voxels (1/16 m); y up, z forward, x to the animal's left.
    python tools/creatures/make_species.py [--force] [id ...]
"""
import copy
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import species_small

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "creatures")
S = 1 / 16.0


def r2(v):
    return round(float(v), 2)


def ring(s, v, w, h, bone=None, **kw):
    d = {"s": r2(s), "v": r2(v), "w": r2(w), "h": r2(h)}
    if bone:
        d["bone"] = bone
    d.update(kw)
    return d


def rot(p, a):
    """(y, z) turned nose-down by a degrees."""
    a = math.radians(a)
    return (p[0] * math.cos(a) - p[1] * math.sin(a), p[0] * math.sin(a) + p[1] * math.cos(a))


def leg_shape(kind, front, x, z, H):
    """Joints (fractions of the hip's height H) and the flex of each."""
    if kind == "hoof":
        f = [(1, 0), (.80, -.085), (.45, -.05), (.155, -.07), (0, -.02)] if front else [(1, 0), (.76, .12), (.467, -.11), (.138, -.07), (0, -.02)]
        bend = [8, -48, 92] if front else [-30, 56, -50]
    else:
        f = [(1, 0), (.60, -.13), (.24, -.03), (.07, .02), (0, .07)] if front else [(1, 0), (.60, .16), (.29, -.20), (.07, -.09), (0, -.02)]
        bend = [18, -62, 70] if front else [-34, 66, -54]
    js = [[r2(x if i else x * .95), r2(y * H), r2(z + dz * H)] for i, (y, dz) in enumerate(f)]
    return js, bend


def leg_parts(kind, front, n, js, k, top, foot):
    """The leg as one loft down its joints, thick at the shoulder or thigh, then a hoof or a paw."""
    J = [(j[1], j[2]) for j in js]
    x = js[1][0]
    tw, th = top

    def at(i, t):
        a, b = J[i], J[i + 1]
        return a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
    rs = []

    def add(i, t, w, h, b, dz=0.0):
        y, z = at(i, t)
        rs.append(ring(-y, z + dz, w, h, "%s%d" % (n, b)))
    if front:
        add(0, -.35, tw * .9, th * .95, 0)
        add(0, .95, tw, th * .85, 1)
        add(1, .45, tw * .82, th * .58, 1)
        add(1, .92, k * 1.2, k * 1.4, 1)
    else:
        add(0, -.35, tw * .75, th * .75, 0)
        add(0, .30, tw, th, 0, -th * .12)
        add(0, 1.0, tw * .92, th * .72, 1, -th * .08)
        add(1, .5, tw * .68, th * .44, 1)
        add(1, .92, k * 1.2, k * 1.6, 1)
    add(2, .08, k * 1.2, k * 1.4, 2)
    add(2, .35, k * .95, k * 1.0, 2)
    if kind == "hoof":
        add(2, .8, k * .95, k * 1.0, 2)
        add(2, 1.0, k * 1.12, k * 1.25, 3)
        add(3, .5, k, k * 1.05, 3)
    else:
        add(2, 1.0, k * 1.05, k * 1.15, 3)
        add(3, .4, k * 1.1, k * 1.2, 3)
    out = [{"name": n, "mat": "coat", "mirror": True, "at": [x, 0, 0], "dir": -90, "c": r2(k * .4), "rings": rs}]
    zf = J[4][1]
    if kind == "hoof":
        y, z = at(3, .42)
        out.append({"name": n + "_x", "mat": "hoof", "mirror": True, "bone": n + "3", "at": [x, 0, 0], "dir": -90, "c": r2(k * .3), "rings": [
            ring(-y, z, k * 1.18, k * 1.25), ring(0, zf, k * 1.4, k * 1.6)]})
        # Mirrored names must end in _l.
        out[-1]["name"] = n.replace("_l", "hoof_l")
    else:
        w, h, ln = foot
        out.append({"name": n.replace("_l", "paw_l"), "mat": "paw", "mirror": True, "bone": n + "3", "at": [x, 0, zf], "rings": [
            ring(-ln * .45, h * .5, w * .85, h * .5), ring(ln * .15, h * .55, w, h * .55), ring(ln * .55, h * .4, w * .9, h * .4)]})
    return out


def quad(P):
    kind = P.get("limb", "hoof")
    fx, fz, fH = P["fore"]
    hx, hz, hH = P["hind"]
    k = P["k"]
    fj, fb = leg_shape(kind, True, fx, fz, fH)
    hj, hb = leg_shape(kind, False, hx, hz, hH)
    (ny0, nz0), (ny1, nz1) = P["neck"][0], P["neck"][1]
    nl = math.hypot(ny1 - ny0, nz1 - nz0)
    nd = math.degrees(math.atan2(ny1 - ny0, nz1 - nz0))
    hy, hzz, hd = P["head_at"]
    T = P["tail"]
    c = P.get("c", k * .9)
    body_y = P.get("body_y", fH * .98)
    bones = [
        {"name": "body", "at": [0, r2(body_y), r2((fz + hz) / 2)]},
        {"name": "hind", "parent": "body", "at": [0, r2(hH), r2(hz + (fz - hz) * .28)]},
        {"name": "chest", "parent": "body", "at": [0, r2(fH), r2(fz - (fz - hz) * .28)]},
        {"name": "neck1", "parent": "chest", "at": [0, r2(ny0), r2(nz0)]},
        {"name": "neck2", "parent": "neck1", "at": [0, r2(ny0 + (ny1 - ny0) * .5), r2(nz0 + (nz1 - nz0) * .5)]},
        {"name": "head", "parent": "neck2", "at": [0, r2(hy), r2(hzz)]},
        {"name": "jaw", "parent": "head", "on": "head", "at": [0, r2(P["jaw"][0][1] + P["jaw"][0][3] * .5), r2(P["jaw"][0][0])]}]
    ex, ey, ez = P["ear"]["at"]
    bones.append({"name": "ear_l", "parent": "head", "on": "head", "at": [ex, ey, ez], "mirror": True})
    for i, t in enumerate(T[:-1]):
        bones.append({"name": "tail%d" % i, "parent": "tail%d" % (i - 1) if i else "hind", "at": [0, r2(t[0]), r2(t[1])]})
    bones += P.get("bones", [])
    parts = []
    tr = []
    mid0, mid1 = hz + (fz - hz) * .3, fz - (fz - hz) * .3
    for s, v, w, h in P["torso"]:
        tr.append(ring(s, v, w, h, "hind" if s < mid0 else ("chest" if s > mid1 else "body")))
    parts.append({"name": "torso", "mat": P.get("torso_mat", "coat"), "c": r2(c), "bone": "body", "rings": tr})
    nr = []
    for i, (f, v, w, h) in enumerate(P["neck"][2]):
        nr.append(ring(f * nl, v, w, h, "chest" if f <= 0 else ("head" if f >= .98 else ("neck1" if f < .5 else "neck2"))))
    parts.append({"name": "neck", "mat": P.get("torso_mat", "coat"), "at": [0, r2(ny0), r2(nz0)], "dir": r2(nd), "c": r2(c * .75), "caps": [False, False], "rings": nr})
    parts.append({"name": "head", "mat": "coat", "bone": "head", "at": [0, r2(hy), r2(hzz)], "dir": hd, "c": r2(P.get("head_c", c * .55)), "rings": [ring(*q) for q in P["head"]]})
    parts.append({"name": "chin", "mat": "coat", "bone": "jaw", "on": "head", "rings": [ring(*q) for q in P["jaw"]]})
    e = P["ear"]
    parts.append({"name": "ear_l", "mat": "ear", "bone": "ear_l", "on": "head", "mirror": True, "at": e["at"], "dir": e.get("dir", 115), "rot": e.get("rot", [0, 0, -14]),
                  "rings": [ring(*q) for q in e["rings"]]})
    (px, py, pz), el, eh = P["eye"]
    parts.append({"name": "eye_l", "mat": "eye", "bone": "head", "on": "head", "mirror": True, "at": [px, py, pz], "rings": [ring(-el, 0, .22, eh), ring(el, 0, .22, eh)]})
    parts += leg_parts(kind, True, "fore_l", fj, k, P["shoulder"], P.get("paw", (k, k, k * 3)))
    parts += leg_parts(kind, False, "hind_l", hj, k, P["thigh"], P.get("paw", (k, k, k * 3)))
    tlr = []
    tl = 0
    base = T[0]
    dirv = math.degrees(math.atan2(T[-1][0] - base[0], T[-1][1] - base[1]))
    for i, t in enumerate(T):
        dy, dz = t[0] - base[0], t[1] - base[1]
        a = math.radians(dirv)
        s = dz * math.cos(a) + dy * math.sin(a)
        v = -dz * math.sin(a) + dy * math.cos(a)
        tlr.append(ring(s, v, t[2], t[3], "tail%d" % min(i, len(T) - 2)))
    parts.append({"name": "tail", "mat": P.get("tail_mat", "coat"), "at": [0, r2(base[0]), r2(base[1])], "dir": r2(dirv), "c": r2(min(t[2] for t in T[:-1]) * .4), "rings": tlr})
    parts += P.get("parts", [])
    # How far the neck must come down for the muzzle to touch the grass.
    muz = P["head"][-1][0]
    n1, n2 = (bones[3]["at"][1], bones[3]["at"][2]), (bones[4]["at"][1], bones[4]["at"][2])
    hp = (hy, hzz)
    mv = (hy + math.sin(math.radians(hd)) * muz, hzz + math.cos(math.radians(hd)) * muz)
    best = None
    for drop10 in range(0, int(fH * 3.5)):
        drop = drop10 / 10
        for a in range(0, 100, 2):
            for b in (.2, .45, .7):
                a1, a2 = a, a * b
                hh = -P.get("graze_head", .62) * (a1 + a2) if hd > -80 else 0
                tot = hd * -1 + a1 + a2 + hh
                if not 62 <= tot <= 105:
                    continue
                o2 = rot((n2[0] - n1[0], n2[1] - n1[1]), a1)
                oh = rot((hp[0] - n2[0], hp[1] - n2[1]), a1 + a2)
                om = rot((mv[0] - hp[0], mv[1] - hp[1]), a1 + a2 + hh)
                y = n1[0] - drop + o2[0] + oh[0] + om[0]
                err = abs(y - P.get("muzzle_h", k * .6)) + drop * .35
                if best is None or err < best[0]:
                    best = (err, drop, a1, a2, hh)
    _, gd, g1, g2, gh = best
    L = min(fH, hH) * S
    st = .80 * L
    tw = P.get("tail_wag", 4)
    tb = ["tail%d" % i for i in range(len(T) - 1)]
    u = fH / 18.6
    breathe = [{"bone": "chest", "ch": "rx", "amp": .6}, {"bone": "body", "ch": "y", "amp": r2(.08 * u), "at": .2}, {"bone": "neck1", "ch": "rx", "amp": 1.3, "at": .15},
               {"bone": "head", "ch": "rx", "amp": 1.3, "at": .4}, {"bones": tb, "ch": "rz", "amp": tw, "at": .1}]
    lat = {"hind_r": 0.0, "fore_r": .25, "hind_l": .5, "fore_l": .75}
    dia = {"hind_l": 0.0, "fore_r": 0.0, "hind_r": .5, "fore_l": .5}
    gal = {"hind_l": 0.0, "hind_r": .1, "fore_l": .40, "fore_r": .50}
    bound = {"hind_l": 0.0, "hind_r": .04, "fore_l": .46, "fore_r": .52}
    run = bound if P.get("bounds") else gal
    up = P.get("bound_h", .9) * u
    graze_pose = {"neck1": [r2(g1), 0, 0], "neck2": [r2(g2), 0, 0], "head": [r2(gh), 0, 0]}
    if gd > 0:
        graze_pose["chest"] = [r2(min(10, gd * 2.2)), 0, 0, 0, r2(-gd), 0]
    clips = {
        "stand": {"cycle_s": P.get("breath_s", 3.6), "osc": breathe},
        "graze": {"cycle_s": 2.8, "pose": graze_pose, "feet": {"fore_l": [0, 0, r2(fH * .1)], "fore_r": [0, 0, r2(-fH * .09)]},
                  "osc": [{"bone": "head", "ch": "rx", "amp": 5, "k": 2}, {"bone": "neck2", "ch": "ry", "amp": 5}, {"bone": "jaw", "ch": "rx", "amp": 5, "k": 4}, {"bones": tb, "ch": "rz", "amp": tw * 1.6, "k": 2}]},
        "alert": {"cycle_s": 3.0, "pose": P.get("alert", {"neck1": [-10, 0, 0], "neck2": [-6, 0, 0], "head": [12, 0, 0], "ear_l": [0, 14, 0], "ear_r": [0, -14, 0]}),
                  "osc": [{"bone": "chest", "ch": "rx", "amp": .5, "k": 2}, {"bone": "head", "ch": "ry", "amp": 3}]},
        "walk": {"stride": r2(st / .60), "legs": {"duty": .60, "lift": r2(fH * .11), "tuck": 38, "contact": lat},
                 "osc": [{"bone": "body", "ch": "y", "amp": r2(.2 * u), "k": 2, "at": .3}, {"bone": "body", "ch": "rz", "amp": 1.6, "at": .3}, {"bone": "hind", "ch": "ry", "amp": 3, "at": .05}, {"bone": "chest", "ch": "ry", "amp": 2, "at": .55},
                         {"bone": "neck1", "ch": "rx", "amp": P.get("nod", 3), "k": 2, "at": .6}, {"bone": "head", "ch": "rx", "amp": P.get("nod", 3) * .7, "k": 2, "at": .8}, {"bones": tb, "ch": "rz", "amp": tw, "at": .2}]},
        "trot": {"stride": r2(st / .40), "pose": {"neck1": [-4, 0, 0], "head": [3, 0, 0]}, "legs": {"duty": .40, "lift": r2(fH * .17), "tuck": 55, "contact": dia},
                 "osc": [{"bone": "body", "ch": "y", "amp": r2(.45 * u), "k": 2, "at": .92}, {"bone": "hind", "ch": "ry", "amp": 2}, {"bone": "neck1", "ch": "rx", "amp": 1.4, "k": 2, "at": .3}, {"bones": tb, "ch": "rz", "amp": tw * .6, "at": .2}]},
        "run": {"stride": r2(st / P.get("run_duty", .2)), "pose": P.get("run", {"neck1": [8, 0, 0], "head": [-8, 0, 0]}), "legs": {"duty": P.get("run_duty", .2), "lift": r2(fH * .3), "tuck": 80, "contact": run},
                "osc": [{"bone": "body", "ch": "y", "amp": r2(up), "k": 1, "at": .82 if P.get("bounds") else .78}, {"bone": "body", "ch": "rx", "amp": 7 if P.get("bounds") else 4, "at": .45},
                        {"bone": "hind", "ch": "rx", "amp": P.get("flex", 12), "at": .80}, {"bone": "chest", "ch": "rx", "amp": P.get("flex", 12) * .4, "at": .35}, {"bone": "neck1", "ch": "rx", "amp": 7, "at": .05}, {"bone": "head", "ch": "rx", "amp": 5, "at": .55}]},
        "dead": {"once": True, "cycle_s": .7, "keys": [
            {"t": 0}, {"t": .35, "attach": .5, "pose": {"body": [6, 0, 30, 0, r2(-body_y * .35), 0], "neck1": [14, 0, 0]}},
            {"t": 1, "attach": 1, "pose": {"body": [0, 0, 86, r2(body_y * .15), r2(-body_y + P["lie_h"]), 0], "neck1": [16, 0, 6], "neck2": [8, 0, 4], "head": [-6, 0, 4], "tail0": [-10, 0, 0]},
             "feet": {"fore_l": [0, r2(fH * .06), r2(fH * .12)], "hind_l": [0, r2(fH * .08), r2(-fH * .1)], "hind_r": [0, 0, r2(fH * .1)]}}]}}
    clips.update(P.get("clips", {}))
    for d in P.get("drop_clips", []):
        clips.pop(d, None)
    C = P["colors"]
    col = {"coat": C["coat"], "deep": C["deep"], "light": C["light"], "points": C.get("points", C["deep"]), "hoof": C.get("hoof", "#2b2421"), "skin": C.get("skin", "#2c211d"),
           "inner": C.get("inner", "#5a3f36"), "eye": C.get("eye", "#17100c"), "eye_lit": C.get("eye_lit", "#e9e2d2"), "white": C.get("white", "#d8cfbe")}
    for q, v in C.items():
        col.setdefault(q, v)
    H = P["torso"][len(P["torso"]) // 2]
    bel = H[1] - H[3]
    paint = [
        {"color": "deep", "a": .55, "mats": ["coat"], "parts": ["torso", "neck"], "n": [0, 1, 0], "nmin": .55, "ax": [0, r2(H[2] * .4)], "soft": r2(H[2] * .4)},
        {"color": "light", "a": P.get("belly", .7), "parts": ["torso"], "ball": {"at": [0, r2(bel), 0], "r": [r2(H[2] * 1.8), r2(H[3] * .62), r2((fz - hz) * .75)]}, "soft": r2(k * 1.6)},
        {"color": "light", "a": P.get("mottle", .22), "mats": ["coat"], "parts": ["torso", "neck", "hind_*"], "spots": {"scale": r2(2.4 * max(.5, u)), "min": .6, "seed": 3}},
        {"color": "points", "a": P.get("leg_dark", .6), "parts": ["fore_*", "hind_*"], "y": [-1, r2(fH * .42)], "soft": r2(fH * .18)},
        {"color": "skin", "a": .9, "parts": ["head", "chin"], "space": "part", "z": [r2(muz - P.get("nose", k * .9)), 99], "soft": r2(k * .3)},
        {"color": "inner", "a": 1, "parts": ["ear_*"], "space": "part", "n": [0, -1, 0], "nmin": .5, "ax": [0, r2(e["rings"][1][2] * .62)], "z": [.2, r2(e["rings"][-1][0] * .8)]},
        {"color": "eye_lit", "a": 1, "mats": ["eye"], "space": "part", "y": [r2(eh * P.get("glint", .1)), 9], "z": [r2(el * (.2 if "glint" in P else 0)), r2(el * .7)]}] + P.get("paint", [])
    life = {"body": "body", "head": "head", "tail_stream": P.get("tail_stream", .4), "look": [["neck1", .35, .3, 14], ["neck2", .3, .3, 10], ["head", .35, .4, -6]],
            "ears": ["ear_l", "ear_r"], "ears_flat": [-55, 0, -10], "tail": tb}
    life.update(P.get("life", {}))
    mats = {"coat": {"kind": "coat", "color": "coat"}, "ear": {"kind": "coat", "color": "coat"}, "hoof": {"kind": "matte", "color": "hoof"},
            "eye": {"kind": "eye", "color": "eye"}}
    if kind == "paw":
        del mats["hoof"]
        mats["paw"] = {"kind": "coat", "color": C.get("paw", "coat")}
    if P.get("tail_mat") and P["tail_mat"] not in mats:
        mats[P["tail_mat"]] = {"kind": "hair", "color": P["tail_mat"] if P["tail_mat"] in C else "deep"}
    mats.update(P.get("mats", {}))
    fin = {"all": {"grain": .08, "streak": 3, "top": .07, "under": .16, "edge": .05}, "eye": {"grain": 0.0, "top": 0.0, "under": 0.0, "edge": 0.0}}
    fin.update(P.get("finish", {}))
    gl = P.get("glide", (.3, .25))
    d = {"id": P["id"], "doc": P["doc"], "texel": P.get("texel", .5), "bones": bones,
         "legs": [{"name": "fore_l", "parent": "chest", "mirror": True, "joints": fj, "bend": fb, "glide": gl[0]},
                  {"name": "hind_l", "parent": "hind", "mirror": True, "joints": hj, "bend": hb, "glide": gl[1]}],
         "parts": parts, "mats": mats, "finish": fin, "colors": col, "paint": paint, "coats": P.get("coats", {"wild": {}}), "life": life, "clips": clips}
    for q in ("size", "look"):
        if P.get(q):
            d[q] = P[q]
    return d


def dump(o, ind=0):
    """JSON with one named thing to a line."""
    if isinstance(o, dict) and ind < 2 or (isinstance(o, dict) and any(isinstance(v, (dict, list)) and len(json.dumps(v)) > 150 for v in o.values()) and ind < 4):
        pad = "  " * (ind + 1)
        return "{\n" + ",\n".join(pad + json.dumps(k) + ": " + dump(v, ind + 1) for k, v in o.items()) + "\n" + "  " * ind + "}"
    if isinstance(o, list) and o and isinstance(o[0], dict) and len(json.dumps(o)) > 150:
        pad = "  " * (ind + 1)
        return "[\n" + ",\n".join(pad + json.dumps(v) for v in o) + "\n" + "  " * ind + "]"
    return json.dumps(o)


def mirror_part(n, mat, bone, on, tube, **kw):
    return dict({"name": n, "mat": mat, "bone": bone, "on": on, "mirror": True, "tube": tube}, **kw)


SPECIES = {}


def species(P):
    SPECIES[P["id"]] = P
    return P


# ------------------------------------------------------------------ the woods

deer = species({
    "id": "deer", "doc": "A red deer hind: light, long-legged, big ears, a pale rump.",
    "fore": (1.5, 5.6, 13.6), "hind": (1.6, -6.2, 15.0), "k": .55, "c": 1.0,
    "torso": [(-10.2, 15.6, 1.3, 2.0), (-8.8, 15.4, 2.3, 3.2), (-5.6, 15.4, 2.7, 3.6), (-1.5, 14.9, 2.5, 3.3), (2.4, 14.4, 2.7, 3.8), (5.6, 14.6, 2.5, 4.0), (8.0, 15.0, 1.9, 3.0), (9.0, 15.2, 1.3, 2.1)],
    "neck": ((15.8, 6.8), (24.0, 11.6), [(-.12, 0, 1.9, 3.0), (.3, .1, 1.45, 2.2), (.7, .2, 1.15, 1.6), (1.0, .1, 1.05, 1.4)]),
    "head_at": (24.4, 11.6, -24), "head": [(-1.3, .1, 1.0, 1.2), (.4, 0, 1.35, 1.6), (2.4, -.1, 1.25, 1.35), (4.4, -.25, .85, .95), (6.2, -.35, .75, .8), (6.9, -.4, .55, .6)],
    "jaw": [(1.4, -1.25, .85, .45), (4.4, -1.1, .62, .35), (6.2, -1.05, .5, .3)],
    "ear": {"at": [1.0, 1.0, -.5], "dir": 128, "rot": [0, 0, -42], "rings": [(-.2, 0, .45, .28), (1.6, 0, .85, .26), (3.6, 0, .22, .14)]},
    "eye": ([1.28, .35, 1.7], .6, .5), "shoulder": (1.15, 2.2), "thigh": (1.35, 2.9), "lie_h": 2.8,
    "tail": [(17.2, -10.0, .55, .5), (15.6, -11.0, .6, .55), (14.0, -11.2, .3, .3)], "tail_wag": 7, "bounds": True, "bound_h": 2.6, "flex": 15, "belly": .75, "leg_dark": .35,
    "colors": {"coat": "#85583a", "deep": "#5f3d28", "light": "#b8946c", "points": "#6b4831", "skin": "#2a211d", "inner": "#c9a98a", "rump": "#d6bd98"},
    "paint": [{"color": "rump", "a": .9, "parts": ["torso", "hind_*"], "ball": {"at": [0, 15.6, -10.6], "r": [2.6, 3.2, 1.8]}, "soft": .8},
              {"color": "rump", "a": .9, "parts": ["tail"], "n": [0, 0, -1], "nmin": -.2},
              {"color": "rump", "a": .8, "parts": ["chin"]}, {"color": "light", "a": .6, "parts": ["neck"], "space": "part", "n": [0, -1, 0], "nmin": .4}],
    "coats": {"wild": {}, "dark": {"colors": {"coat": "#714a30", "deep": "#4f3322"}}, "red": {"colors": {"coat": "#925c36"}}},
    "run": {"neck1": [-4, 0, 0], "head": [4, 0, 0], "tail0": [60, 0, 0]},
})

AT = [[.7, 1.4, -.2, .34], [1.2, 3.4, -1.7, .32], [2.6, 5.9, -3.2, .30], [4.2, 8.6, -3.2, .27], [4.9, 11.4, -2.0, .22], [4.6, 13.6, -.8, .12]]
stag = species(dict(deer, **{
    "id": "stag", "doc": "A red stag in his prime: heavier in the neck, a dark mane at the throat, ten points.",
    "fore": (1.8, 6.2, 15.4), "hind": (1.8, -7.0, 16.8), "k": .64, "c": 1.2,
    "torso": [(-11.4, 17.4, 1.5, 2.2), (-9.8, 17.2, 2.6, 3.6), (-6.2, 17.2, 3.0, 4.0), (-1.6, 16.7, 2.8, 3.8), (2.6, 16.3, 3.1, 4.5), (6.2, 16.6, 2.9, 4.8), (9.0, 17.2, 2.2, 3.6), (10.0, 17.4, 1.5, 2.6)],
    "neck": ((18.2, 7.4), (27.4, 12.6), [(-.12, -.1, 2.4, 3.8), (.3, -.3, 2.1, 3.2), (.7, -.2, 1.7, 2.5), (1.0, -.1, 1.25, 1.7)]),
    "head_at": (27.8, 12.8, -24), "head": [(-1.5, .1, 1.15, 1.35), (.4, 0, 1.55, 1.8), (2.6, -.1, 1.4, 1.5), (4.9, -.25, .98, 1.05), (7.0, -.35, .85, .9), (7.8, -.4, .6, .7)],
    "jaw": [(1.6, -1.4, .95, .5), (4.9, -1.2, .7, .4), (7.0, -1.2, .58, .35)],
    "ear": {"at": [1.2, .9, -.7], "dir": 132, "rot": [0, 0, -52], "rings": [(-.2, 0, .5, .3), (1.7, 0, .9, .28), (3.7, 0, .25, .15)]},
    "eye": ([1.48, .35, 1.9], .65, .52), "shoulder": (1.35, 2.6), "thigh": (1.55, 3.3), "lie_h": 3.2,
    "tail": [(19.2, -11.2, .6, .55), (17.4, -12.3, .65, .6), (15.8, -12.5, .3, .3)], "flex": 13, "bound_h": 2.0, "graze_head": .55,
    "parts": [mirror_part("beam_l", "antler", "head", "head", AT),
              mirror_part("brow_l", "antler", "head", "head", [[.75, 1.8, -.4, .26], [1.0, 3.0, 1.6, .22], [1.2, 4.6, 2.8, .1]]),
              mirror_part("tray_l", "antler", "head", "head", [[2.1, 5.0, -2.8, .26], [2.6, 6.3, -.8, .2], [2.7, 7.9, .2, .1]]),
              mirror_part("fork_l", "antler", "head", "head", [[4.2, 8.6, -3.2, .24], [5.6, 10.6, -4.2, .18], [6.4, 12.4, -4.2, .1]]),
              mirror_part("top_l", "antler", "head", "head", [[4.9, 11.4, -2.0, .2], [4.0, 13.2, -2.8, .1]])],
    "mats": {"antler": {"kind": "matte", "color": "antler"}}, "finish": {"antler": {"grain": .12, "streak": 3, "edge": .05}},
    "colors": {"coat": "#74492c", "deep": "#4b2f1e", "light": "#a67f58", "points": "#523523", "skin": "#241b17", "inner": "#b7987a", "rump": "#cdb28b", "ruff": "#4a2f20", "antler": "#8a7350", "tine": "#d9ccab"},
    "paint": [{"color": "rump", "a": .9, "parts": ["torso", "hind_*"], "ball": {"at": [0, 17.4, -11.8], "r": [2.8, 3.4, 1.9]}, "soft": .8},
              {"color": "rump", "a": .9, "parts": ["tail"], "n": [0, 0, -1], "nmin": -.2},
              {"color": "ruff", "a": .85, "parts": ["neck"], "space": "part", "y": [-5, .6], "soft": 1.2},
              {"color": "ruff", "a": .6, "parts": ["torso"], "ball": {"at": [0, 14, 9], "r": [3, 4, 3]}, "soft": 1.2},
              {"color": "rump", "a": .7, "parts": ["chin"]},
              {"color": "tine", "a": .9, "mats": ["antler"], "space": "part", "y": [7.2, 20], "soft": 1.5}, {"color": "tine", "a": .8, "parts": ["brow_*"], "space": "part", "y": [3.6, 9], "soft": .8}],
    "coats": {"wild": {}, "dark": {"colors": {"coat": "#623c25", "ruff": "#38241a"}}},
    "run": {"neck1": [-12, 0, 0], "neck2": [-4, 0, 0], "head": [14, 0, 0], "tail0": [40, 0, 0]},
}))

_FLAT = {"ear_l": [-72, 0, -16], "ear_r": [-72, 0, 16]}
# The spring's tell, on the wind-up's own clock: he checks and drops, sinks back on his haunches with the forelegs
# braced out before him, head under the shoulders, hackles up, and rocks back once more just before he goes.
_DROP = dict(_FLAT, body=[-3, 0, 0, 0, -2.2, -1.8], chest=[8, 0, 0, 0, -.6, 0], hind=[-6, 0, 0], neck1=[24, 0, 0], neck2=[8, 0, 0], head=[-26, 0, 0], jaw=[10, 0, 0],
             hackle0=[0, 0, 0, 0, 1.0, 0], hackle1=[0, 0, 0, 0, .9, 0], tail0=[18, 0, 0])
_COIL = dict(_FLAT, body=[-8, 0, 0, 0, -4.3, -3.6], chest=[12, 0, 0, 0, -.9, 0], hind=[-14, 0, 0, 0, -.7, 0], neck1=[30, 0, 0, 0, -.2, 0], neck2=[10, 0, 0], head=[-36, 0, 0], jaw=[26, 0, 0],
             hackle0=[0, 0, 0, 0, 1.9, 0], hackle1=[0, 0, 0, 0, 1.6, 0], tail0=[48, 0, 0], tail1=[12, 0, 0])
_ROCK = dict(_COIL, body=[-11, 0, 0, 0, -4.9, -4.5], jaw=[34, 0, 0])
_BRACE = {"fore_l": [.5, 0, 1.6], "fore_r": [-.5, 0, 1.6], "hind_l": [.5, 0, .6], "hind_r": [-.5, 0, -.4]}
WOLF_CLIPS = {
    "crouch": {"once": True, "cycle_s": .6, "keys": [
        {"t": 0, "pose": {"neck1": [-6, 0, 0], "head": [4, 0, 0], "ear_l": [-20, 0, 0], "ear_r": [-20, 0, 0]}}, {"t": .3, "pose": _DROP, "feet": _BRACE}, {"t": .72, "pose": _COIL, "feet": _BRACE},
        {"t": .86, "pose": dict(_COIL, head=[-36, 0, 3]), "feet": _BRACE}, {"t": 1, "pose": _ROCK, "feet": _BRACE}]},
    "lunge": {"once": True, "cycle_s": .36, "keys": [
        {"t": 0, "pose": _ROCK, "feet": _BRACE},
        {"t": .3, "attach": .85, "pose": {"body": [-13, 0, 0, 0, 2.2, 1.0], "hind": [-10, 0, 0], "neck1": [8, 0, 0, 0, 0, 1.0], "head": [-2, 0, 0], "jaw": [40, 0, 0], "ear_l": [-60, 0, -10], "ear_r": [-60, 0, 10], "tail0": [40, 0, 0]},
         "feet": {"fore_l": [0, 3.2, 5.5, 20], "fore_r": [0, 2.4, 4.5, 20], "hind_l": [0, .6, -5.5, 50], "hind_r": [0, .6, -5.0, 50]}},
        {"t": .7, "attach": .85, "pose": {"body": [4, 0, 0, 0, 1.4, 1.4], "neck1": [14, 0, 0, 0, 0, 1.4], "head": [2, 0, 0], "jaw": [34, 0, 0], "ear_l": [-60, 0, -10], "ear_r": [-60, 0, 10], "tail0": [40, 0, 0]},
         "feet": {"fore_l": [0, 1.2, 5.5, 5], "fore_r": [0, .8, 4.5, 5], "hind_l": [0, 2.0, -3.5, 40], "hind_r": [0, 2.0, -3.0, 40]}},
        {"t": 1, "pose": {"body": [6, 0, 0, 0, -1.0, 1.0], "neck1": [16, 0, 0, 0, 0, 1.2], "head": [0, 0, 0], "jaw": [2, 0, 0], "ear_l": [-60, 0, -10], "ear_r": [-60, 0, 10], "tail0": [20, 0, 0]},
         "feet": {"fore_l": [0, 0, 2.5], "fore_r": [0, 0, 1.8]}}]},
    "leap": {"once": True, "cycle_s": 0.36, "keys": [       # at a horse's flank: she rears, the jaw at 1.2 m through the middle
        {"t": 0, "pose": _ROCK, "feet": _BRACE},
        {"t": 0.32, "attach": 0.8, "pose": {"body": [-18.5, 0, 0, 0, 2.2, 1.0], "hind": [-6, 0, 0], "neck1": [0, 0, 0, 0, 0, 1.4], "head": [6, 0, 0], "jaw": [42, 0, 0], "ear_l": [-60, 0, -10], "ear_r": [-60, 0, 10], "tail0": [30, 0, 0], "chest": [-4, 0, 0], "neck2": [-2, 0, 0]}, "feet": {"fore_l": [0.6, 7.2, 4.4, 30], "fore_r": [-0.6, 6.2, 3.6, 30], "hind_l": [0.4, 1.6, -5.5, 50], "hind_r": [-0.4, 1.6, -5.0, 50]}},
        {"t": 0.7, "attach": 0.85, "pose": {"body": [-17, 0, 0, 0, 1.9, 1.4], "neck1": [2, 0, 0, 0, 0, 1.6], "head": [8, 0, 0], "jaw": [12, 0, 0], "ear_l": [-60, 0, -10], "ear_r": [-60, 0, 10], "tail0": [40, 0, 0], "chest": [-2, 0, 0]}, "feet": {"fore_l": [0.8, 6.6, 5.0, 10], "fore_r": [-0.8, 5.8, 4.4, 10], "hind_l": [0.2, 1.4, -4.0, 45], "hind_r": [-0.2, 1.4, -3.5, 45]}},
        {"t": 1, "pose": {"body": [6, 0, 0, 0, -1.0, 1.0], "neck1": [16, 0, 0, 0, 0, 1.2], "head": [0, 0, 0], "jaw": [2, 0, 0], "ear_l": [-60, 0, -10], "ear_r": [-60, 0, 10], "tail0": [20, 0, 0]}, "feet": {"fore_l": [0, 0, 2.5], "fore_r": [0, 0, 1.8]}}]},
    "howl": {"once": True, "cycle_s": 1.2, "keys": [
        {"t": 0}, {"t": .22, "pose": {"chest": [-5, 0, 0], "neck1": [-18, 0, 0], "neck2": [-16, 0, 0], "head": [-36, 0, 0], "jaw": [16, 0, 0], "ear_l": [-50, 0, -10], "ear_r": [-50, 0, 10]}},
        {"t": .8, "pose": {"chest": [-6, 0, 0], "neck1": [-20, 0, 0], "neck2": [-18, 0, 0], "head": [-40, 0, 0], "jaw": [20, 0, 0], "ear_l": [-50, 0, -10], "ear_r": [-50, 0, 10]}}, {"t": 1}]},
    "prowl": {"stride": .78, "pose": {"body": [0, 0, 0, 0, -.6, 0], "chest": [3, 0, 0, 0, -.3, 0], "neck1": [14, 0, 0], "neck2": [8, 0, 0], "head": [-18, 0, 0], "ear_l": [-18, 0, -6], "ear_r": [-18, 0, 6], "tail0": [10, 0, 0]},
              "legs": {"duty": .62, "lift": 1.3, "tuck": 34, "contact": {"hind_r": 0, "fore_r": .25, "hind_l": .5, "fore_l": .75}},
              "osc": [{"bone": "body", "ch": "y", "amp": .12, "k": 2, "at": .3}, {"bone": "chest", "ch": "ry", "amp": 3, "at": .55}, {"bone": "hind", "ch": "ry", "amp": 4, "at": .05}, {"bone": "chest", "ch": "rz", "amp": 2.5, "at": .25}]},
    "recover": {"cycle_s": 1.1, "pose": {"chest": [3, 0, 0, 0, -.5, 0], "neck1": [12, 0, 0], "head": [-6, 0, 0], "jaw": [9, 0, 0]},
                "osc": [{"bone": "chest", "ch": "rx", "amp": 2.2, "k": 3}, {"bone": "jaw", "ch": "rx", "amp": 4, "k": 3}]},
    "hurt": {"cycle_s": .9, "pose": {"body": [0, 0, 7, 0, -1.5, -1.4], "chest": [7, 0, 0, 0, -.8, 0], "neck1": [26, 14, 0], "head": [10, 12, 14], "ear_l": [-60, 0, -10], "ear_r": [-60, 0, 10], "tail0": [-24, 0, 0], "tail1": [-20, 0, 0]},
             "osc": [{"bone": "body", "ch": "rz", "amp": 3, "k": 1}, {"bone": "head", "ch": "ry", "amp": 8, "k": 2}]},
}
for _side, _k in (("l", 1), ("r", -1)):         # circling with its eyes on the quarry at its left or right
    _c = copy.deepcopy(WOLF_CLIPS["prowl"])
    _c["pose"].update({"neck1": [14, 26 * _k, 0], "neck2": [8, 24 * _k, 0], "head": [-18, 22 * _k, 0]})
    WOLF_CLIPS["prowl_" + _side] = _c
wolf = species({
    "id": "wolf", "doc": "A grey timber wolf: deep narrow chest, high shoulder, long jaw, a thick ruff. Its tells: prowl (circling), crouch (about to spring: low, ears flat, jaw open), lunge, recover, hurt, howl.",
    "limb": "paw", "fore": (1.45, 5.2, 11.0), "hind": (1.5, -5.4, 11.8), "k": .6, "c": .9, "paw": (.95, 1.0, 2.6),
    "torso": [(-8.2, 12.5, 1.2, 1.5), (-7.0, 12.4, 2.0, 2.3), (-4.0, 12.4, 2.05, 2.3), (-.6, 12.2, 2.0, 2.4), (2.4, 12.0, 2.35, 3.2), (5.2, 12.3, 2.35, 3.4), (7.2, 12.4, 1.8, 2.7), (8.0, 12.4, 1.2, 1.9)],
    "neck": ((12.8, 6.0), (15.0, 10.6), [(-.2, 0, 2.5, 3.4), (.35, .1, 2.5, 3.0), (.75, .1, 2.0, 2.4), (1.0, 0, 1.5, 1.8)]),
    "head_at": (15.2, 10.4, -10), "head": [(-.8, .1, 1.5, 1.6), (.8, 0, 1.85, 1.75), (2.4, -.1, 1.6, 1.45), (3.3, -.4, .95, .95), (5.6, -.55, .8, .75), (6.5, -.6, .62, .6)],
    "jaw": [(1.6, -1.45, .95, .45), (3.6, -1.45, .68, .35), (6.0, -1.4, .55, .3)],
    "ear": {"at": [1.05, 1.4, .1], "dir": 96, "rot": [0, 0, -10], "rings": [(-.2, 0, .72, .35), (.9, 0, .6, .3), (2.2, 0, .12, .12)]},
    "eye": ([1.42, .42, 2.5], .42, .3), "shoulder": (1.1, 1.9), "thigh": (1.2, 2.4), "lie_h": 2.3,
    "tail": [(13.2, -8.0, .6, .6), (12.0, -9.8, 1.0, 1.0), (9.2, -11.2, 1.15, 1.2), (6.0, -11.9, .5, .5)], "tail_mat": "fur", "tail_wag": 3, "texel": .5, "muzzle_h": .9,
    "parts": [{"name": "fangs", "mat": "tooth", "bone": "head", "on": "head", "mirror": False, "caps": [True, True], "rings": [ring(5.0, -1.35, .55, .3), ring(5.5, -1.35, .55, .3)]},
              {"name": "hackles", "mat": "fur", "on": "neck", "rings": [ring(-5.6, 1.9, .3, .5, "hackle0"), ring(-2.4, 2.7, .6, 1.0, "hackle0"), ring(.6, 2.8, .75, 1.3, "hackle1"), ring(3.6, 2.3, .5, .9, "hackle1")]}],
    "bones": [{"name": "hackle0", "parent": "chest", "at": [0, 15.6, 5.0]}, {"name": "hackle1", "parent": "neck1", "at": [0, 16.0, 6.6]}],
    "look": {"rim": .42, "eye_shine": .55},
    "mats": {"fur": {"kind": "hair", "color": "fur"}, "tooth": {"kind": "matte", "color": "tooth"}}, "finish": {"fur": {"grain": .2, "streak": 4, "top": .08, "under": .12}, "tooth": {"grain": .04}},
    "colors": {"coat": "#6f6b66", "deep": "#4b4843", "light": "#a39a8a", "points": "#8a8172", "skin": "#191716", "inner": "#7a6a5c", "eye": "#d9a032", "eye_lit": "#19130a", "fur": "#5b5752", "tooth": "#e6dfcc", "paw": "points", "cream": "#b8ae9b"},
    "belly": .8, "leg_dark": .7,
    "paint": [{"color": "cream", "a": .85, "parts": ["head"], "space": "part", "y": [-3, -.45], "z": [1.4, 5.6], "soft": .4}, {"color": "cream", "a": .9, "parts": ["chin"]},
              {"color": "deep", "a": .7, "parts": ["head"], "space": "part", "n": [0, 1, 0], "nmin": .5, "z": [-2, 5.6]}, {"color": "deep", "a": .9, "parts": ["head"], "space": "part", "ax": [1.0, 3], "y": [-.05, .85], "z": [1.8, 3.2]},
              {"color": "cream", "a": .55, "parts": ["neck"], "space": "part", "y": [-5, -.8], "soft": 1.0}, {"color": "deep", "a": .85, "parts": ["tail"], "space": "part", "z": [6.5, 20], "soft": 1.0}],
    "coats": {"timber": {}, "dark": {"colors": {"coat": "#504e50", "deep": "#343336", "light": "#7d766c", "fur": "#403f42", "points": "#5c554c", "cream": "#867d70"}},
              "tawny": {"colors": {"coat": "#7b6a56", "deep": "#514536", "light": "#ab987c", "fur": "#62543f", "points": "#8f7d63"}}},
    "clips": WOLF_CLIPS, "drop_clips": ["graze"], "run": {"neck1": [10, 0, 0], "neck2": [4, 0, 0], "head": [-12, 0, 0], "tail0": [22, 0, 0], "ear_l": [-30, 0, -8], "ear_r": [-30, 0, 8]}, "flex": 15, "bound_h": 1.3,
})

boar = species({
    "run_duty": 0.15, "id": "boar", "doc": "A wild boar: all shoulder, a wedge of a head carried low, a crest of bristle, white tusks.",
    "fore": (1.7, 5.0, 7.6), "hind": (1.6, -5.2, 8.2), "k": .6, "c": 1.1,
    "torso": [(-8.4, 9.0, 1.4, 2.0), (-7.0, 9.1, 2.3, 3.1), (-3.6, 9.5, 2.7, 3.6), (.6, 9.9, 3.0, 4.2), (4.0, 10.2, 3.1, 4.8), (6.8, 9.9, 2.6, 4.2), (8.2, 9.6, 1.9, 3.2)],
    "neck": ((10.2, 6.6), (9.6, 10.4), [(-.3, 0, 2.7, 4.2), (.4, 0, 2.5, 3.6), (1.0, 0, 2.0, 2.9)]),
    "head_at": (9.8, 9.8, -27), "head": [(-.6, 0, 1.9, 2.4), (1.4, .1, 1.95, 2.2), (3.6, -.2, 1.45, 1.6), (6.2, -.5, 1.0, 1.1), (8.4, -.6, .95, 1.0), (8.9, -.6, .95, 1.0)],
    "jaw": [(1.8, -1.9, 1.1, .5), (5.0, -1.65, .75, .4), (7.8, -1.65, .6, .35)], "nose": .5,
    "ear": {"at": [1.35, 1.7, -.2], "dir": 120, "rot": [0, 0, -24], "rings": [(-.2, 0, .6, .3), (1.1, 0, .75, .28), (2.5, 0, .15, .12)]},
    "eye": ([1.72, .55, 2.6], .35, .3), "shoulder": (1.3, 2.2), "thigh": (1.35, 2.4), "lie_h": 3.0,
    "tail": [(10.6, -8.3, .3, .3), (8.8, -9.2, .28, .28), (6.4, -9.3, .4, .4)], "tail_wag": 12, "leg_dark": .9, "belly": .2, "nod": 2, "muzzle_h": .7,
    "parts": [{"name": "crest", "mat": "bristle", "rings": [ring(-5.5, 12.6, .35, .5, "hind"), ring(-1, 13.6, .5, .9, "body"), ring(4.2, 14.8, .55, 1.1, "chest"), ring(8.0, 13.6, .5, .9, "chest"), ring(9.4, 12.9, .35, .5, "neck2")]},
              mirror_part("tusk_l", "tusk", "head", "head", [[.95, -1.1, 6.4, .2], [1.5, -.5, 7.0, .18], [1.6, .6, 7.1, .08]])],
    "mats": {"bristle": {"kind": "hair", "color": "deep"}, "tusk": {"kind": "matte", "color": "tusk"}}, "finish": {"bristle": {"grain": .22, "streak": 3}, "tusk": {"grain": .03}},
    "colors": {"coat": "#4b3c30", "deep": "#2a211b", "light": "#6b5745", "points": "#221b17", "skin": "#4a3a35", "inner": "#4a3830", "tusk": "#dfd6bd", "hoof": "#1c1816"},
    "paint": [{"color": "light", "a": .6, "parts": ["head"], "space": "part", "y": [-3, 0], "z": [2, 6.5], "soft": 1}, {"color": "deep", "a": .5, "parts": ["torso", "neck"], "spots": {"scale": 1.4, "min": .55, "seed": 9, "stretch": [1, 1, .4]}}],
    "coats": {"wild": {}, "rust": {"colors": {"coat": "#5c4230", "light": "#7d6047"}}}, "run": {"neck1": [4, 0, 0], "head": [-6, 0, 0], "tail0": [50, 0, 0]}, "flex": 9, "bound_h": 1.4,
    "clips": {"root": {"cycle_s": 1.8, "pose": {"chest": [5, 0, 0, 0, -.6, 0], "neck1": [24, 0, 0], "neck2": [10, 0, 0], "head": [2, 0, 0]}, "feet": {"fore_l": [0, 0, .8], "fore_r": [0, 0, -.7]},
                       "osc": [{"bone": "head", "ch": "rx", "amp": 7, "k": 2}, {"bone": "neck1", "ch": "ry", "amp": 7}, {"bones": ["tail0", "tail1"], "ch": "rz", "amp": 18, "k": 3}]}}, "drop_clips": ["graze", "trot"],
})

fox = species({
    "run_duty": 0.12, "id": "fox", "doc": "A red fox: black stockings, white bib, a brush nearly as long as herself.", "texel": .25,
    "limb": "paw", "fore": (.75, 2.6, 5.0), "hind": (.75, -2.9, 5.4), "k": .3, "c": .45, "paw": (.46, .5, 1.3),
    "torso": [(-4.3, 5.8, .6, .8), (-3.6, 5.7, 1.05, 1.25), (-1.8, 5.6, 1.1, 1.3), (.4, 5.5, 1.1, 1.35), (2.4, 5.6, 1.25, 1.7), (3.8, 5.7, .95, 1.35), (4.3, 5.7, .65, .95)],
    "neck": ((6.0, 3.3), (7.9, 5.4), [(-.2, 0, 1.15, 1.6), (.4, .05, 1.1, 1.35), (1.0, 0, .85, 1.0)]),
    "head_at": (8.1, 5.3, -12), "head": [(-.5, .05, .85, .85), (.5, 0, 1.1, .95), (1.4, -.05, .9, .75), (2.0, -.2, .48, .45), (3.4, -.3, .34, .32), (3.75, -.3, .26, .25)],
    "jaw": [(1.0, -.78, .5, .22), (2.2, -.72, .32, .16), (3.3, -.68, .24, .14)], "nose": .3,
    "ear": {"at": [.68, .75, .1], "dir": 98, "rot": [0, 0, -14], "rings": [(-.1, 0, .46, .2), (.6, 0, .38, .18), (1.7, 0, .07, .07)]},
    "eye": ([.82, .2, 1.45], .2, .16), "shoulder": (.5, .95), "thigh": (.58, 1.2), "lie_h": 1.2,
    "tail": [(6.2, -4.2, .35, .35), (5.6, -5.6, .75, .75), (4.2, -8.0, .95, .95), (2.8, -10.2, .7, .7), (2.3, -11.2, .2, .2)], "tail_mat": "fur", "tail_wag": 4, "leg_dark": 1.0, "mottle": .06, "belly": .85, "muzzle_h": .35,
    "mats": {"fur": {"kind": "hair", "color": "coat"}}, "finish": {"fur": {"grain": .12, "streak": 4}},
    "colors": {"coat": "#a0592c", "deep": "#743d1f", "light": "#cdbfa8", "points": "#231b18", "skin": "#1a1513", "inner": "#4a3227", "white": "#ddd5c4", "eye": "#c98a2c", "eye_lit": "#140e08", "paw": "points"},
    "paint": [{"color": "white", "a": .95, "parts": ["head"], "space": "part", "y": [-2, -.3], "z": [.6, 3.4], "soft": .15}, {"color": "white", "a": 1, "parts": ["chin"]},
              {"color": "white", "a": .85, "parts": ["neck"], "space": "part", "y": [-3, -.5], "soft": .4}, {"color": "white", "a": 1, "parts": ["tail"], "space": "part", "z": [6.2, 20], "soft": .4},
              {"color": "points", "a": .8, "parts": ["ear_*"], "space": "part", "n": [0, 1, 0], "nmin": .3}],
    "coats": {"wild": {}}, "run": {"neck1": [10, 0, 0], "head": [-10, 0, 0], "tail0": [14, 0, 0]}, "flex": 16, "bound_h": 1.1, "drop_clips": ["trot"],
    "clips": {"sit": {"cycle_s": 3.4, "pose": {"body": [-34, 0, 0, 0, -1.4, -.6], "hind": [-8, 0, 0, 0, -.5, 0], "chest": [4, 0, 0], "neck1": [12, 0, 0], "head": [16, 0, 0], "tail0": [52, 30, 0], "tail1": [6, 30, 0], "tail2": [0, 24, 0]},
                      "feet": {"hind_l": [.25, 0, 1.0], "hind_r": [-.25, 0, 1.0], "fore_l": [0, 0, -.5], "fore_r": [0, 0, -.5]}, "osc": [{"bone": "head", "ch": "ry", "amp": 14}, {"bone": "chest", "ch": "rx", "amp": .8, "k": 2}]}},
})

rabbit = species({
    "run_duty": 0.11, "id": "rabbit", "doc": "A rabbit: haunches, long ears, a white scut.", "texel": .25,
    "limb": "paw", "fore": (.55, 1.5, 2.0), "hind": (.85, -1.4, 2.6), "k": .24, "c": .55, "paw": (.36, .34, 1.1),
    "torso": [(-2.9, 2.4, .8, 1.1), (-2.2, 2.7, 1.35, 1.8), (-.8, 2.9, 1.5, 2.0), (.8, 2.6, 1.25, 1.6), (1.9, 2.5, .95, 1.25), (2.4, 2.5, .6, .8)],
    "neck": ((3.0, 1.6), (4.0, 2.3), [(-.4, 0, .9, 1.1), (1.0, 0, .75, .85)]),
    "head_at": (4.3, 2.3, -14), "head": [(-.7, 0, .7, .75), (.2, .05, .92, .92), (1.1, -.05, .8, .78), (1.9, -.15, .5, .52), (2.15, -.18, .35, .35)],
    "jaw": [(.6, -.72, .5, .2), (1.8, -.6, .34, .16)], "nose": .2,
    "ear": {"at": [.42, .8, -.3], "dir": 112, "rot": [0, 0, -9], "rings": [(-.1, 0, .26, .14), (1.2, 0, .4, .13), (2.9, 0, .14, .08)]},
    "eye": ([.82, .22, .75], .25, .24), "shoulder": (.42, .7), "thigh": (.62, 1.35), "lie_h": 1.2,
    "tail": [(3.0, -2.8, .45, .45), (3.3, -3.3, .5, .5), (3.6, -3.6, .25, .25)], "belly": .9, "leg_dark": .2, "muzzle_h": .4, "nod": 1,
    "colors": {"coat": "#857158", "deep": "#5d4d3c", "light": "#b9a98f", "points": "#746149", "skin": "#4c3c35", "inner": "#b08d7a", "eye": "#140f0c", "scut": "#e2dccd"},
    "paint": [{"color": "scut", "a": 1, "parts": ["tail"]}, {"color": "light", "a": .7, "parts": ["head"], "space": "part", "ax": [.5, 2], "z": [.3, 1.2], "y": [-.2, .6]}],
    "coats": {"wild": {}, "grey": {"colors": {"coat": "#7b746a", "deep": "#57514a"}}}, "bounds": True, "flex": 24, "bound_h": 9.0, "run": {"ear_l": [-60, 0, -6], "ear_r": [-60, 0, 6], "body": [0, 0, 0, 0, .5, 0]},
    "clips": {"sit": {"cycle_s": 2.4, "osc": [{"bone": "chest", "ch": "rx", "amp": 1.6, "k": 3}, {"bone": "head", "ch": "rx", "amp": 2, "k": 5}]},
              "alert": {"cycle_s": 1.6, "pose": {"body": [-42, 0, 0, 0, .5, -.5], "hind": [10, 0, 0], "neck1": [16, 0, 0], "head": [26, 0, 0], "ear_l": [10, 0, 0], "ear_r": [10, 0, 0]}, "attach": 0,
                        "feet": {"fore_l": [0, 2.2, -.2, 60], "fore_r": [0, 2.2, -.2, 60]}, "osc": [{"bone": "head", "ch": "rx", "amp": 1.5, "k": 4}]}}, "drop_clips": ["walk", "trot", "stand"],
})

# ------------------------------------------------------------------ the farm

cow = species({
    "id": "cow", "doc": "A house cow: square and patient, short horns, an udder, a tail for the flies.",
    "fore": (2.5, 7.2, 15.2), "hind": (2.6, -8.4, 16.2), "k": .95, "c": 1.5,
    "torso": [(-13.2, 18.6, 2.2, 3.0), (-11.6, 18.3, 3.8, 4.6), (-8.0, 17.8, 4.3, 5.2), (-2.0, 17.0, 4.6, 5.9), (4.0, 16.6, 4.3, 6.1), (8.0, 17.0, 3.7, 5.9), (11.0, 17.2, 2.7, 4.6), (12.2, 17.2, 1.8, 3.4)],
    "neck": ((18.6, 9.4), (22.8, 15.8), [(-.2, -.3, 2.8, 4.8), (.4, -.2, 2.2, 3.8), (1.0, 0, 1.8, 2.7)]),
    "head_at": (23.6, 15.8, -44), "head": [(-1.4, .1, 1.8, 2.0), (.8, 0, 2.3, 2.4), (3.6, 0, 2.0, 2.0), (6.6, 0, 1.6, 1.6), (9.0, 0, 1.75, 1.6), (9.8, 0, 1.4, 1.25)],
    "jaw": [(2.0, -2.0, 1.4, .6), (6.6, -1.6, 1.1, .5), (9.2, -1.5, 1.15, .45)], "nose": 1.5,
    "ear": {"at": [2.0, .8, -.4], "dir": 150, "rot": [0, 0, -78], "rings": [(-.2, 0, .6, .3), (1.5, 0, 1.0, .3), (3.2, 0, .4, .2)]},
    "glint": .45, "eye": ([2.2, .6, 2.2], .75, .7), "shoulder": (1.8, 3.2), "thigh": (2.1, 4.2), "lie_h": 4.6,
    "tail": [(21.4, -13.0, .45, .45), (17.5, -14.6, .4, .4), (12.5, -15.0, .35, .35), (9.0, -15.0, .8, .8), (6.4, -14.8, .4, .4)], "tail_wag": 9, "nod": 2.4, "leg_dark": .5, "belly": .25,
    "parts": [mirror_part("horn_l", "horn", "head", "head", [[1.4, 2.0, -.6, .55], [3.4, 2.6, -.6, .45], [4.4, 4.0, .4, .32], [4.4, 5.2, 1.2, .12]]),
              {"name": "udder", "mat": "udder", "bone": "hind", "c": .8, "rings": [ring(-9.0, 12.6, 1.2, 1.0), ring(-7.2, 11.9, 1.9, 1.7), ring(-5.0, 12.2, 1.3, 1.1)]}],
    "mats": {"horn": {"kind": "matte", "color": "horn"}, "udder": {"kind": "matte", "color": "udder"}}, "finish": {"horn": {"grain": .06}, "udder": {"grain": .04}},
    "colors": {"coat": "#624233", "deep": "#432b22", "light": "#93705a", "points": "#3f2a22", "lid": "#2b1c17", "ring": "#a98a70", "skin": "#8d6a5c", "inner": "#a97e68", "horn": "#cfc3a4", "udder": "#b98878", "white": "#d9cfbd", "hoof": "#3a302a"},
    "paint": [{"color": "deep", "a": .9, "parts": ["tail"], "space": "part", "z": [10.5, 30], "soft": .6},
              {"color": "deep", "a": .6, "parts": ["torso", "neck"], "ball": {"at": [0, 18, 10.5], "r": [6, 6.5, 4.5]}, "soft": 2.4}, {"color": "light", "a": .4, "parts": ["torso", "hind_*"], "ball": {"at": [0, 19, -9.5], "r": [6, 3.6, 3.4]}, "soft": 2.0},
              {"color": "deep", "a": .6, "parts": ["head"], "space": "part", "n": [1, 0, 0], "nmin": .5, "y": [-3, .1], "z": [-2, 5.5], "soft": 1.2}, {"color": "ring", "a": .8, "parts": ["head"], "space": "part", "z": [6.9, 8.2], "soft": .6},
              {"color": "lid", "a": .95, "parts": ["head"], "space": "part", "ax": [1.5, 4], "y": [-.4, 1.8], "z": [1.0, 3.5], "soft": .3}],
    "coats": {"red": {"paint": [{"color": "white", "a": 1, "parts": ["head"], "space": "part", "n": [0, 1, 0], "nmin": .5, "ax": [0, .9], "z": [.2, 6.6]}, {"color": "white", "a": .95, "parts": ["torso"], "ball": {"at": [0, 11.5, -1], "r": [4.4, 2.2, 8]}, "soft": .8},
                                {"color": "white", "a": .95, "parts": ["fore_*", "hind_*"], "y": [1.6, 4.6], "soft": .6}, {"color": "white", "a": .95, "parts": ["tail"], "space": "part", "z": [11.5, 30], "soft": .8}]},
              "pied": {"colors": {"coat": "#2f2a28", "deep": "#221e1c", "light": "#4a423d", "points": "#cfc6b5"}, "paint": [{"color": "white", "a": 1, "mats": ["coat"], "parts": ["torso", "hind_*", "neck", "fore_*"], "spots": {"scale": 6.5, "min": .5, "seed": 21}},
                                                                                                               {"color": "white", "a": 1, "parts": ["head"], "space": "part", "n": [0, 1, 0], "nmin": .5, "ax": [0, 1.2], "z": [-1, 7.5]}]},
              "dun": {"colors": {"coat": "#8f7657", "deep": "#665139", "light": "#b7a07c", "points": "#4d3b2b"}}},
    "clips": {"lie": {"cycle_s": 4.2, "pose": {"body": [0, 0, 5, 0, -11.2, 0], "neck1": [-4, 0, 0], "head": [10, 0, 0]},
                      "feet": {"fore_l": [.5, 1.2, 4.5, 80], "fore_r": [-.5, 1.2, 3.5, 80], "hind_l": [2.5, 1.0, 7.0, 20], "hind_r": [-2.0, 1.0, 8.0, 20]},
                      "osc": [{"bone": "chest", "ch": "rx", "amp": .6}, {"bone": "jaw", "ch": "rx", "amp": 5, "k": 4}, {"bone": "jaw", "ch": "rz", "amp": 5, "k": 4, "at": .06}, {"bone": "head", "ch": "ry", "amp": 4}]}}, "drop_clips": ["trot"], "flex": 7,
})

def ewe_grazes():
    """She stretches her neck out to the grass before her, tears at it from side to side, and once in a while has her head up and chews."""
    def down(turn):
        return {"chest": [3, 0, 0, 0, -.45, 0], "neck1": [84, turn * .5, 0], "neck2": [16, turn * .5, 0], "head": [-54, 0, 0]}
    up = {"neck1": [6, 8, 0], "neck2": [2, 6, 0], "head": [0, 4, 0], "ear_l": [0, 12, 0], "ear_r": [0, -12, 0]}
    feet = {"fore_l": [0, 0, 1.0], "fore_r": [0, 0, -.7]}
    return {"cycle_s": 11.2, "keys": [{"t": 0, "pose": down(-9), "feet": feet}, {"t": .2, "pose": down(8), "feet": feet}, {"t": .42, "pose": down(-4), "feet": feet}, {"t": .64, "pose": down(10), "feet": feet},
                                      {"t": .72, "pose": up, "feet": feet}, {"t": .9, "pose": {**up, "neck1": [5, -4, 0], "head": [0, -6, 0]}, "feet": feet}, {"t": 1, "pose": down(-9), "feet": feet}],
            "osc": [{"bone": "head", "ch": "rx", "amp": 4, "k": 8}, {"bone": "jaw", "ch": "rx", "amp": 5, "k": 16}, {"bones": ["tail0", "tail1"], "ch": "rz", "amp": 12, "k": 6}]}


def fleece():
    """The edge of a ewe's wool: locks that hang, uneven, below her belly line, and round the back of her thighs. Mirrored."""
    out = []
    for i, (z, bone, drop, w, x) in enumerate([(5.1, "chest", .9, 1.5, 2.1), (3.0, "chest", 1.3, 1.55, 2.5), (.9, "chest", .95, 1.5, 2.7), (-1.3, "hind", 1.35, 1.6, 2.7), (-3.5, "hind", 1.0, 1.55, 2.55), (-5.5, "hind", 1.4, 1.5, 2.15)]):
        out.append({"name": "lock%d_l" % i, "mat": "wool", "bone": bone, "mirror": True, "c": .45, "at": [x, 7.9, z], "dir": -90, "rot": [0, 0, 0],
                    "rings": [ring(-1.5, -.35, .35, w), ring(.5, .15, .8, w), ring(r2(.9 + drop * .6), .25, .5, r2(w * .72)), ring(r2(.9 + drop), .35, .2, r2(w * .35))]})
    return out


sheep = species({
    "id": "sheep", "doc": "A valley ewe in full fleece: a dark face and legs under a deep cream coat.",
    "fore": (1.5, 3.8, 7.6), "hind": (1.5, -4.2, 8.0), "k": .5, "c": 2.1, "torso_mat": "wool",
    # round over the loin and the ribs, high at the withers' wool, full behind: a fleece and no box
    "torso": [(-8.2, 9.7, 1.0, 1.5), (-7.5, 9.7, 2.3, 2.7), (-5.9, 9.8, 3.25, 3.7), (-3.2, 10.0, 3.65, 4.15), (-.2, 10.0, 3.75, 4.3), (2.6, 9.8, 3.6, 4.15), (5.0, 9.7, 3.1, 3.7), (6.5, 9.8, 2.2, 2.8), (7.3, 9.9, 1.2, 1.7)],
    "neck": ((10.4, 4.8), (13.6, 8.2), [(-.35, -.1, 2.5, 3.0), (.1, 0, 2.3, 2.8), (.5, 0, 1.9, 2.3), (.85, 0, 1.55, 1.8), (1.05, 0, 1.2, 1.35)]),
    "head_at": (14.3, 8.6, -34), "head": [(-1.4, .1, 1.15, 1.3), (.4, .1, 1.5, 1.65), (2.4, 0, 1.25, 1.35), (4.6, -.1, .92, 1.0), (5.5, -.15, .68, .7)],
    "jaw": [(1.4, -1.35, .95, .42), (4.9, -1.1, .64, .34)], "nose": .5,
    "ear": {"at": [1.35, .6, -.1], "dir": 160, "rot": [0, 0, -82], "rings": [(-.1, 0, .35, .18), (.9, 0, .6, .18), (2.1, 0, .2, .12)]},
    "glint": .3, "eye": ([1.42, .4, 1.6], .42, .38), "shoulder": (.95, 1.5), "thigh": (1.1, 2.0), "lie_h": 3.2,
    "tail": [(10.8, -7.4, .6, .6), (9.0, -8.2, .75, .7), (7.0, -8.3, .4, .4)], "tail_mat": "wool", "tail_wag": 9, "leg_dark": .0, "belly": 0, "nod": 2,
    "parts": fleece() + [{"name": "topknot", "mat": "wool", "bone": "head", "on": "head", "c": .5, "rings": [ring(-1.9, 1.2, 1.15, .7), ring(-.9, 1.75, 1.15, .5), ring(-.1, 1.75, .7, .3)]}],
    "mats": {"wool": {"kind": "hair", "color": "wool"}}, "finish": {"wool": {"grain": .13, "streak": 1, "top": .06, "under": .22, "edge": .03}},
    "colors": {"coat": "#2c2523", "deep": "#b5a88e", "light": "#e4dbc6", "points": "#2f2826", "skin": "#211c1a", "inner": "#6a544b", "wool": "#cfc4ab", "hoof": "#1d1917", "shade": "#a5977d"},
    "paint": [{"color": "shade", "a": .6, "mats": ["wool"], "spots": {"kind": "cells", "scale": 1.5, "min": .52, "seed": 6}}, {"color": "light", "a": .5, "mats": ["wool"], "n": [0, 1, 0], "nmin": .5, "spots": {"kind": "cells", "scale": 1.5, "max": .4, "seed": 6}}],
    "coats": {"cream": {}, "grey": {"colors": {"wool": "#8f877b", "shade": "#6d665c", "light": "#ada597"}}, "black": {"colors": {"wool": "#3a3431", "shade": "#2a2523", "light": "#504844", "coat": "#262120"}}}, "drop_clips": ["trot"], "flex": 8, "bounds": True, "bound_h": 2.2,
    "clips": {"graze": ewe_grazes(), "lie": {"cycle_s": 4.0, "pose": {"body": [0, 0, 0, 0, -5.4, 0], "head": [6, 0, 0]}, "feet": {"fore_l": [.2, .7, 2.4, 80], "fore_r": [-.2, .7, 2.0, 80], "hind_l": [1.4, .6, 3.4, 20], "hind_r": [-1.4, .6, 3.4, 20]},
                      "osc": [{"bone": "chest", "ch": "rx", "amp": .7}, {"bone": "jaw", "ch": "rx", "amp": 5, "k": 4}]}},
})

goat = species({
    "id": "goat", "doc": "A goat: bony, bright-eyed, swept horns and a beard.",
    "fore": (1.25, 3.9, 8.6), "hind": (1.3, -4.2, 9.2), "k": .46, "c": .8,
    "torso": [(-7.0, 10.6, 1.2, 1.7), (-6.0, 10.5, 2.0, 2.6), (-3.0, 10.2, 2.3, 3.0), (1.0, 9.8, 2.5, 3.4), (4.0, 9.9, 2.1, 3.2), (6.0, 10.1, 1.5, 2.3), (6.6, 10.2, 1.0, 1.6)],
    "neck": ((11.0, 4.7), (15.4, 7.6), [(-.15, 0, 1.6, 2.4), (.5, .1, 1.1, 1.6), (1.0, 0, .95, 1.25)]),
    "head_at": (15.8, 7.6, -30), "head": [(-.9, .1, .85, 1.0), (.4, .1, 1.15, 1.3), (2.2, .05, .95, 1.05), (4.2, -.1, .7, .8), (5.0, -.15, .5, .55)],
    "jaw": [(1.2, -1.05, .7, .35), (4.3, -.9, .48, .3)], "nose": .5,
    "ear": {"at": [1.0, .5, -.2], "dir": 165, "rot": [0, 0, -72], "rings": [(-.1, 0, .35, .16), (1.1, 0, .55, .16), (2.4, 0, .18, .1)]},
    "eye": ([1.07, .35, 1.4], .34, .3), "shoulder": (.85, 1.5), "thigh": (1.0, 1.9), "lie_h": 2.6,
    "tail": [(12.4, -6.8, .4, .35), (13.4, -7.8, .45, .35), (13.8, -8.6, .2, .2)], "tail_wag": 14, "leg_dark": .7, "belly": .4,
    "parts": [mirror_part("horn_l", "horn", "head", "head", [[.5, 1.2, .2, .34], [.8, 3.0, -.8, .3], [1.3, 4.0, -2.6, .24], [1.9, 3.8, -4.2, .1]]),
              {"name": "beard", "mat": "beard", "bone": "jaw", "on": "head", "dir": -72, "at": [0, -1.0, 3.6], "rings": [ring(-.2, 0, .3, .4), ring(1.2, 0, .28, .4), ring(2.4, 0, .08, .12)]}],
    "mats": {"horn": {"kind": "matte", "color": "horn"}, "beard": {"kind": "hair", "color": "light"}}, "finish": {"horn": {"grain": .12, "streak": 1}, "beard": {"grain": .15, "streak": 3}},
    "colors": {"coat": "#b3a78f", "deep": "#6a5844", "light": "#d8cfbb", "points": "#4a3d32", "skin": "#3a2f2a", "inner": "#a58874", "horn": "#6f6250", "eye": "#b98d3a", "eye_lit": "#17110a"},
    "paint": [{"color": "points", "a": .8, "parts": ["head"], "space": "part", "ax": [.4, 1.0], "y": [.2, 1.4], "z": [.8, 4.0]}],
    "coats": {"buff": {}, "brown": {"colors": {"coat": "#7a563a", "deep": "#4e3624", "light": "#a98760"}}}, "drop_clips": ["trot"], "flex": 9, "bounds": True, "bound_h": 2.4,
    "clips": {"lie": {"cycle_s": 4.0, "pose": {"body": [0, 0, 0, 0, -6.3, 0], "head": [6, 0, 0]}, "feet": {"fore_l": [.2, .7, 2.4, 80], "fore_r": [-.2, .7, 2.0, 80], "hind_l": [1.4, .6, 3.4, 20], "hind_r": [-1.4, .6, 3.4, 20]}, "osc": [{"bone": "chest", "ch": "rx", "amp": .8}, {"bone": "jaw", "ch": "rx", "amp": 5, "k": 3}]}},
})

pig = species({
    "id": "pig", "doc": "A saddleback sow: long, low and cheerful, lop ears, a curled tail.",
    "fore": (1.7, 5.0, 6.2), "hind": (1.7, -5.0, 6.6), "k": .62, "c": 1.4,
    "torso": [(-8.6, 8.2, 1.7, 2.2), (-7.2, 8.2, 2.9, 3.5), (-3.2, 8.0, 3.2, 3.9), (1.4, 7.9, 3.2, 4.0), (5.0, 8.1, 2.9, 3.6), (7.2, 8.2, 2.1, 2.8)],
    "neck": ((8.4, 5.6), (8.9, 9.2), [(-.2, 0, 2.5, 3.3), (.5, 0, 2.2, 2.9), (1.0, 0, 1.8, 2.3)]),
    "head_at": (9.2, 8.8, -22), "head": [(-.6, 0, 1.7, 2.0), (1.2, .1, 1.75, 1.9), (3.0, -.2, 1.35, 1.4), (4.8, -.4, .95, .95), (6.4, -.45, .95, .92), (6.8, -.45, .9, .9)],
    "jaw": [(1.4, -1.6, 1.0, .5), (4.2, -1.35, .75, .4), (5.8, -1.3, .6, .3)], "nose": .45,
    "ear": {"at": [1.2, 1.4, .3], "dir": 35, "rot": [0, 0, -22], "rings": [(-.2, 0, .6, .22), (1.4, -.1, 1.0, .2), (2.9, -.6, .35, .14)]},
    "eye": ([1.6, .45, 2.1], .3, .28), "shoulder": (1.35, 1.9), "thigh": (1.5, 2.3), "lie_h": 3.2,
    "tail": [(9.6, -8.5, .25, .25), (9.9, -9.4, .25, .25), (9.0, -9.7, .22, .22), (9.2, -9.0, .18, .18)], "tail_wag": 14, "leg_dark": 0, "belly": .5, "muzzle_h": .6, "nod": 2,
    "colors": {"coat": "#c8957f", "deep": "#a97463", "light": "#deb7a3", "points": "#b58270", "skin": "#a9695c", "inner": "#b57f6e", "hoof": "#5a463e", "band": "#2e2826"},
    "coats": {"pink": {}, "saddleback": {"colors": {"coat": "#322b29", "deep": "#26201f", "light": "#4a403c", "inner": "#4a3833"}, "paint": [{"color": "#c8957f", "a": 1, "parts": ["torso", "fore_*"], "z": [1.8, 6.4]}]},
              "spotted": {"paint": [{"color": "band", "a": .9, "mats": ["coat"], "parts": ["torso", "hind_*", "neck"], "spots": {"scale": 3.0, "min": .62, "seed": 14}}]}},
    "clips": {"root": {"cycle_s": 1.7, "pose": {"chest": [4, 0, 0, 0, -.5, 0], "neck1": [22, 0, 0], "neck2": [10, 0, 0], "head": [2, 0, 0]}, "osc": [{"bone": "head", "ch": "rx", "amp": 8, "k": 2}, {"bone": "neck1", "ch": "ry", "amp": 8}, {"bones": ["tail0", "tail1"], "ch": "rz", "amp": 16, "k": 3}]},
              "lie": {"cycle_s": 3.8, "pose": {"body": [0, 0, 0, 0, -3.7, 0], "chest": [-5, 0, 0], "neck1": [-8, 0, 0], "head": [-6, 0, 0], "ear_l": [10, 0, 0], "ear_r": [10, 0, 0]},  # belly down, legs tucked, head up: on her side she read as dead
                      "feet": {"fore_l": [.15, .5, 1.7, 80], "fore_r": [-.15, .5, 1.4, 80], "hind_l": [1.0, .4, 2.4, 20], "hind_r": [-1.0, .4, 2.4, 20]}, "osc": [{"bone": "chest", "ch": "rx", "amp": .8}, {"bone": "ear_l", "ch": "rx", "amp": 6, "k": 2}, {"bone": "head", "ch": "rx", "amp": 1.2, "at": .3}]}},
    "drop_clips": ["graze", "trot"], "flex": 8,
})

# ------------------------------------------------------------------ the yard

dog = species({
    "id": "dog", "doc": "A farm dog of no particular family: shepherd's build, half-pricked ears, a tail that gives him away.",
    "limb": "paw", "fore": (.95, 3.4, 6.6), "hind": (1.0, -3.5, 7.0), "k": .42, "c": .65, "paw": (.62, .65, 1.7), "texel": .33,
    "torso": [(-5.2, 7.6, .8, 1.0), (-4.4, 7.4, 1.4, 1.7), (-2.4, 7.3, 1.45, 1.75), (.2, 7.1, 1.45, 1.9), (2.6, 7.1, 1.7, 2.4), (4.4, 7.4, 1.4, 2.0), (5.2, 7.5, .9, 1.3)],
    "neck": ((7.9, 3.9), (11.0, 6.4), [(-.2, 0, 1.55, 2.2), (.4, .05, 1.35, 1.7), (1.0, 0, 1.05, 1.3)]),
    "head_at": (11.4, 6.3, -16), "head": [(-.7, .1, 1.05, 1.15), (.5, .1, 1.35, 1.3), (1.7, 0, 1.15, 1.05), (2.4, -.3, .7, .7), (4.1, -.4, .6, .58), (4.7, -.42, .46, .45)],
    "jaw": [(1.2, -1.05, .7, .32), (2.6, -1.05, .5, .25), (4.3, -1.0, .42, .22)], "nose": .4,
    "ear": {"at": [.8, 1.05, 0], "dir": 78, "rot": [0, 0, -20], "rings": [(-.1, 0, .55, .22), (.9, 0, .5, .2), (1.6, -.45, .3, .16), (1.7, -1.1, .1, .1)]},
    "glint": .4, "eye": ([1.09, .36, 1.72], .36, .36), "shoulder": (.75, 1.3), "thigh": (.82, 1.6), "lie_h": 1.6,
    "tail": [(8.4, -5.0, .4, .4), (8.6, -6.6, .6, .6), (9.6, -8.4, .65, .65), (11.0, -9.2, .25, .25)], "tail_mat": "fur", "tail_wag": 16, "belly": .9, "mottle": 0, "leg_dark": .9, "muzzle_h": .5,
    "mats": {"fur": {"kind": "hair", "color": "coat"}}, "finish": {"fur": {"grain": .14, "streak": 4}},
    "colors": {"coat": "#3a3230", "deep": "#26201f", "light": "#d6ccb9", "points": "#d6ccb9", "skin": "#171413", "inner": "#6b5148", "saddle": "#26201f", "lid": "#1a1412", "tan": "#8a6244", "white": "#ddd5c6", "paw": "points"},
    "paint": [{"color": "saddle", "a": .8, "parts": ["torso", "neck"], "n": [0, 1, 0], "nmin": -.2, "y": [7.9, 99], "soft": .9}, {"color": "saddle", "a": .7, "parts": ["tail"], "space": "part", "n": [0, 1, 0], "nmin": .4},
              {"color": "saddle", "a": .6, "parts": ["head"], "space": "part", "n": [0, 1, 0], "nmin": .5, "z": [-2, 2.0], "soft": .4}, {"color": "saddle", "a": .8, "parts": ["ear_*"], "space": "part", "z": [.6, 4]},
              {"color": "lid", "a": .95, "parts": ["head"], "space": "part", "ax": [.7, 2], "y": [-.15, .9], "z": [1.1, 2.4], "soft": .15}, {"color": "white", "a": 1, "parts": ["head"], "space": "part", "ax": [0, .42], "y": [-.2, 3], "z": [.5, 9]}, {"color": "white", "a": .95, "parts": ["head"], "space": "part", "z": [2.6, 4.4]}, {"color": "white", "a": 1, "parts": ["chin"]},
              {"color": "white", "a": .95, "parts": ["neck", "torso"], "ball": {"at": [0, 7.6, 6.2], "r": [2.2, 3.4, 2.4]}, "soft": .4}, {"color": "white", "a": 1, "parts": ["tail"], "space": "part", "z": [3.8, 20], "soft": .3},
              {"color": "skin", "a": 1, "parts": ["head"], "space": "part", "z": [4.35, 9]}],
    "coats": {"collie": {}, "brindle": {"colors": {"coat": "#6a523c", "deep": "#3f3024", "light": "#9c8465", "points": "#836a4e", "white": "#b5a084", "saddle": "#3a2d23"}, "paint": [{"color": "deep", "a": .5, "parts": ["torso", "hind_*"], "spots": {"scale": 1.1, "min": .55, "seed": 8, "stretch": [1, .3, 1]}}]}, "rust": {"colors": {"coat": "#7b4f36", "deep": "#553425", "saddle": "#4a3026", "light": "#cdbfa8"}}},
    "run": {"neck1": [10, 0, 0], "head": [-10, 0, 0], "ear_l": [-30, 0, -8], "ear_r": [-30, 0, 8]}, "flex": 15, "bound_h": 1.4, "drop_clips": ["graze"],
    "clips": {"sit": {"cycle_s": 2.2, "pose": {"body": [-36, 0, 0, 0, -1.9, -.7], "hind": [-8, 0, 0, 0, -.6, 0], "chest": [4, 0, 0], "neck1": [14, 0, 0], "head": [18, 0, 0], "tail0": [44, 0, 0], "jaw": [10, 0, 0]},
                      "feet": {"hind_l": [.4, 0, 1.4], "hind_r": [-.4, 0, 1.4], "fore_l": [0, 0, -.7], "fore_r": [0, 0, -.7]}, "osc": [{"bone": "chest", "ch": "rx", "amp": 1.4, "k": 4}, {"bone": "head", "ch": "ry", "amp": 8}, {"bone": "jaw", "ch": "rx", "amp": 3, "k": 4}, {"bones": ["tail0", "tail1"], "ch": "ry", "amp": 14, "k": 3}]},
              "lie": {"cycle_s": 4.0, "pose": {"body": [0, 0, 0, 0, -4.7, 0], "chest": [-8, 0, 0, 0, .8, 0], "neck1": [26, 0, 0], "neck2": [14, 0, 0], "head": [-8, 0, 0], "tail0": [-34, 24, 0], "tail1": [-12, 14, 0]}, "feet": {"fore_l": [.1, .1, 4.6], "fore_r": [-.1, .1, 4.6], "hind_l": [1.1, 0, 2.6], "hind_r": [-1.1, 0, 2.6]}, "osc": [{"bone": "chest", "ch": "rx", "amp": 1}, {"bone": "ear_l", "ch": "ry", "amp": 8, "k": 2}]},
              "wag": {"cycle_s": .9, "pose": {"neck1": [-8, 0, 0], "head": [6, 0, 0], "jaw": [12, 0, 0], "ear_l": [-20, 0, 0], "ear_r": [-20, 0, 0]}, "osc": [{"bones": ["tail0", "tail1", "tail2"], "ch": "ry", "amp": 26, "k": 2}, {"bone": "hind", "ch": "ry", "amp": 6, "k": 2, "at": .1}, {"bone": "chest", "ch": "rx", "amp": 1.2, "k": 2}]},
              "bark": {"cycle_s": 1.1, "pose": {"chest": [-2, 0, 0], "neck1": [-8, 0, 0], "head": [0, 0, 0]}, "osc": [{"bone": "jaw", "ch": "rx", "amp": 14, "k": 2}, {"bone": "head", "ch": "rx", "amp": -9, "k": 2}, {"bone": "chest", "ch": "z", "amp": .35, "k": 2}]}},
})

cat = species({
    "run_duty": 0.14, "id": "cat", "doc": "A barn cat: small round head, slung belly, a tail with opinions.", "texel": .25,
    "limb": "paw", "fore": (.5, 1.8, 3.4), "hind": (.55, -1.9, 3.6), "k": .24, "c": .4, "paw": (.34, .36, .9),
    "torso": [(-3.0, 3.9, .5, .6), (-2.5, 3.8, .85, 1.0), (-1.2, 3.7, .9, 1.05), (.4, 3.6, .9, 1.05), (1.7, 3.7, .95, 1.15), (2.6, 3.8, .7, .9), (2.95, 3.8, .5, .6)],
    "neck": ((4.1, 2.3), (5.3, 3.4), [(-.3, 0, .8, 1.0), (1.0, 0, .68, .75)]),
    "head_at": (5.6, 3.3, -8), "head": [(-.6, 0, .72, .7), (.2, .05, .98, .9), (.9, 0, .88, .78), (1.3, -.15, .55, .48), (1.75, -.2, .42, .34)],
    "jaw": [(.6, -.65, .45, .18), (1.6, -.55, .32, .14)], "nose": .12,
    "ear": {"at": [.55, .7, .05], "dir": 92, "rot": [0, 0, -12], "rings": [(-.1, 0, .4, .16), (.4, 0, .3, .14), (.95, 0, .06, .06)]},
    "eye": ([.72, .12, 1.08], .18, .2), "shoulder": (.38, .65), "thigh": (.46, .85), "lie_h": .9,
    "tail": [(4.4, -2.9, .24, .24), (4.2, -4.2, .25, .25), (4.6, -5.6, .25, .25), (6.0, -6.3, .24, .24), (7.2, -6.2, .14, .14)], "tail_wag": 10, "belly": .8, "leg_dark": 0, "muzzle_h": .3, "nod": 1.4,
    "colors": {"coat": "#8d7a62", "deep": "#4c3f33", "light": "#d4c8b2", "points": "#7a6853", "skin": "#8c5a50", "inner": "#b88c7c", "white": "#e2dccf", "eye": "#7c8a34", "eye_lit": "#10130a", "stripe": "#3f342b"},
    "coats": {"tabby": {"paint": [{"color": "stripe", "a": .75, "mats": ["coat"], "parts": ["torso", "hind_*", "tail", "neck"], "spots": {"scale": .42, "min": .54, "seed": 4, "stretch": [.18, .2, 1]}}]},
              "ginger": {"colors": {"coat": "#b5733a", "deep": "#8a4f22", "stripe": "#8f5224", "light": "#dfc7a2", "eye": "#b98d2e"}, "paint": [{"color": "stripe", "a": .7, "mats": ["coat"], "parts": ["torso", "hind_*", "tail", "neck"], "spots": {"scale": .42, "min": .54, "seed": 7, "stretch": [.18, .2, 1]}}]},
              "black": {"colors": {"coat": "#2a2625", "deep": "#1c1918", "light": "#3a3432", "points": "#242020", "eye": "#c2a02e"}}},
    "flex": 18, "bounds": True, "bound_h": 3.4, "drop_clips": ["graze", "trot"],
    "clips": {"sit": {"cycle_s": 3.6, "pose": {"body": [-40, 0, 0, 0, -1.0, -.4], "hind": [-6, 0, 0, 0, -.3, 0], "neck1": [18, 0, 0], "head": [22, 0, 0], "tail0": [44, 40, 0], "tail1": [10, 40, 0], "tail2": [-20, 34, 0], "tail3": [-30, 20, 0]},
                      "feet": {"hind_l": [.15, 0, .8], "hind_r": [-.15, 0, .8], "fore_l": [-.1, 0, -.5], "fore_r": [.1, 0, -.5]}, "osc": [{"bone": "chest", "ch": "rx", "amp": .8, "k": 2}, {"bone": "head", "ch": "ry", "amp": 10}, {"bone": "tail3", "ch": "ry", "amp": 18, "k": 2}]},
              "lie": {"cycle_s": 4.6, "pose": {"body": [0, 0, 0, 0, -2.15, 0], "chest": [-4, 0, 0, 0, .25, 0], "neck1": [4, 0, 0], "tail0": [-22, 50, 0], "tail1": [0, 40, 0], "tail2": [-20, 30, 0], "tail3": [-30, 10, 0]}, "feet": {"fore_l": [-.15, .1, 2.1], "fore_r": [.15, .1, 2.1], "hind_l": [.4, 0, 1.4], "hind_r": [-.4, 0, 1.4]}, "osc": [{"bone": "chest", "ch": "rx", "amp": 1}, {"bone": "tail3", "ch": "ry", "amp": 12}]},
              "wash": {"cycle_s": 1.0, "pose": {"body": [-40, 0, 0, 0, -1.0, -.4], "hind": [-6, 0, 0, 0, -.3, 0], "neck1": [34, 0, 0], "neck2": [16, 0, 0], "head": [30, 12, 0], "tail0": [44, 40, 0], "tail1": [10, 40, 0], "tail2": [-20, 34, 0]},
                       "feet": {"hind_l": [.15, 0, .8], "hind_r": [-.15, 0, .8], "fore_l": [-.35, 3.0, .6, 40], "fore_r": [.1, 0, -.5]}, "osc": [{"bone": "head", "ch": "rx", "amp": 7, "k": 2}]}},
})

rat = species({
    "run_duty": 0.16, "id": "rat", "doc": "A barrow rat: long and low, naked tail, quick hands.", "texel": .125, "size": .42,
    "limb": "paw", "fore": (.75, 2.2, 1.9), "hind": (.95, -1.9, 2.3), "k": .22, "c": .6, "paw": (.36, .3, 1.1),
    "torso": [(-3.6, 2.1, .7, .8), (-2.8, 2.3, 1.35, 1.5), (-1.2, 2.5, 1.5, 1.75), (.8, 2.3, 1.25, 1.45), (2.4, 2.2, 1.0, 1.2), (3.0, 2.2, .7, .9)],
    "neck": ((2.4, 2.4), (2.7, 3.7), [(-.3, 0, 1.0, 1.15), (1.0, 0, .85, .95)]),
    "head_at": (2.7, 3.4, -14), "head": [(-.4, 0, .8, .85), (.6, 0, .9, .9), (1.8, -.15, .62, .62), (2.9, -.3, .32, .32), (3.2, -.3, .2, .2)],
    "jaw": [(.8, -.7, .5, .18), (2.6, -.62, .22, .12)], "nose": .18,
    "ear": {"at": [.6, .7, .3], "dir": 100, "rot": [0, 0, -30], "rings": [(-.2, 0, .42, .12), (.35, 0, .55, .1), (.85, 0, .34, .08)]},
    "eye": ([.72, .25, 1.4], .18, .18), "shoulder": (.42, .7), "thigh": (.6, 1.2), "lie_h": 1.2,
    "tail": [(1.7, -3.5, .3, .3), (1.0, -5.2, .24, .24), (.6, -7.0, .2, .2), (.45, -8.8, .16, .16), (.4, -10.6, .07, .07)], "tail_mat": "bare", "tail_wag": 10, "belly": .6, "leg_dark": 0, "muzzle_h": .4, "nod": 1,
    "mats": {"bare": {"kind": "matte", "color": "bare"}}, "finish": {"bare": {"grain": .1, "streak": 1}},
    "colors": {"coat": "#56483c", "deep": "#362d26", "light": "#857562", "points": "#9a7468", "skin": "#9a6a60", "inner": "#a3766a", "bare": "#8f6a5e", "paw": "points", "eye": "#0f0c0b"},
    "flex": 16, "bounds": True, "bound_h": 3.0, "drop_clips": ["graze", "trot"], "life": {"look": [["neck1", .4, .3, 14], ["head", .6, .7, 0]]},
    "clips": {"wash": {"cycle_s": .8, "pose": {"body": [-52, 0, 0, 0, .5, -.6], "neck1": [26, 0, 0], "head": [40, 0, 0], "tail0": [50, 0, 0]}, "feet": {"fore_l": [-.4, 2.6, .0, 40], "fore_r": [.4, 2.6, 0, 40]},
                       "osc": [{"bone": "head", "ch": "rx", "amp": 8}, {"bone": "chest", "ch": "rx", "amp": 3, "k": 2}]},
              "sniff": {"cycle_s": .9, "pose": {"neck1": [-14, 0, 0], "head": [-8, 0, 0]}, "osc": [{"bone": "head", "ch": "rx", "amp": 5, "k": 3}, {"bone": "head", "ch": "ry", "amp": 8}]}},
})


for small in species_small.ALL:
    species(small)


def main():
    force = "--force" in sys.argv[1:]
    want = [a for a in sys.argv[1:] if a != "--force"]
    kept = []
    for i, P in SPECIES.items():
        if want and i not in want:
            continue
        if os.path.exists(os.path.join(OUT, i + ".json")) and not force:
            kept.append(i)                   # corrected by hand since it was written: not ours to throw away
            continue
        with open(os.path.join(OUT, i + ".json"), "w", encoding="utf-8", newline="\n") as f:
            from tidy import tidy
            f.write(dump(tidy(P.get("build", quad)(P))) + "\n")
        print(i)
    if kept:
        print("kept as they are (already written; --force overwrites, and loses what was corrected by hand): " + ", ".join(kept))
        if want:
            sys.exit(2)


if __name__ == "__main__":
    main()
