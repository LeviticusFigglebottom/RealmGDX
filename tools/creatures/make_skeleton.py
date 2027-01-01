#!/usr/bin/env python3
"""Writes the risen skeleton (data/creatures/skeleton_risen.json) and what it wears and carries
(data/creatures/outfits/skeleton_rags.json, skeleton_mail.json, skeleton_sword.json, skeleton_axe.json).

A jointed human figure of bones in the creature kit's manner (lane creatures, docs/prod/creatures/README.md):
lengths in voxels (1/16 m), x to its left, y up, z forward. It stands 27.5 voxels (1.72 m), with its joints where
the people lane's adult has them (game/rig/rig_physique.gd: hip half the height, knee 27 %, ankle 5 %), so it
stands eye to eye with a villager and a weapon sits in its fist as in theirs (life.points weapon_l / weapon_r,
the grip along the hand's z).

    python tools/creatures/make_skeleton.py            writes the five files
    python tools/creatures/make_skeleton.py --check    writes nothing; exit 1 if a file on disk differs

Then bake: godot --headless --path game --script res://tools/creatures/bake_creatures.gd -- only=skeleton_risen
"""
import json
import math
import os
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
H = 27.5
THICK = 1.25                         # long bones against the first sheet: they must read at ten metres in a dim hall
HIP_Y, KNEE_Y, ANKLE_Y = 13.75, 7.45, 1.4
SHOULDER = (3.95, 21.55, 0.0)         # a villager's shoulder span
ELBOW = (4.1, 17.0, 0.0)
WRIST = (4.15, 12.9, 0.2)
GRIP = (3.87, 11.5, 0.2)            # the middle of the closed fist: people's FIST, 1.17 below the wrist


def T(r):
    return round(r * THICK, 3)


def tube(name, mat, pts, bone=None, bones=None, mirror=False, **kw):
    p = {"name": name, "mat": mat}
    if bones:
        p["bones"] = bones
    elif bone:
        p["bone"] = bone
    if mirror:
        p["mirror"] = True
    p.update(kw)
    p["tube"] = [[round(v, 3) for v in q] for q in pts]
    return p


def loft(name, mat, bone, at, rings, c=0.0, mirror=False, **kw):
    p = {"name": name, "mat": mat, "bone": bone, "at": list(at)}
    if c:
        p["c"] = c
    if mirror:
        p["mirror"] = True
    p.update(kw)
    p["rings"] = [dict({"s": r[0], "v": r[1], "w": r[2], "h": r[3]}, **({"bot": r[4]} if len(r) > 4 else {})) for r in rings]
    return p


def spine_points():
    """Vertebrae from the sacrum to the base of the neck: a knob, a waist, a knob."""
    pts, bones = [], []
    n = 13
    for i in range(n):
        t = i / (n - 1)
        y = 15.2 + (21.9 - 15.2) * t
        z = -0.95 + 0.45 * (4 * t * (1 - t)) * (1 if t > 0.45 else -0.6) + 0.25 * t     # a shallow S
        r = 0.52 if i % 2 == 0 else 0.3
        pts.append([0, y, z, r * (1.0 - 0.18 * t), r * (1.0 - 0.18 * t)])
        bones.append("spine" if i < 4 else "chest")
    return pts, bones


def ribs():
    out = []
    width = [2.15, 2.65, 2.95, 2.95, 2.65, 2.25]
    front = [1.35, 1.75, 1.95, 1.95, 1.6, 1.2]
    for i in range(6):
        y = 21.15 - 0.86 * i
        w, zf = width[i], front[i]
        pts = [[0.3, y, -0.85, 0.2, 0.19], [w * 0.72, y - 0.08, -1.45, 0.19, 0.18], [w, y - 0.38, -0.25, 0.19, 0.17],
               [w * 0.84, y - 0.72, zf * 0.72, 0.18, 0.16]]
        if i < 4:
            pts.append([0.42, y - 0.92, zf, 0.2, 0.16])          # a true rib comes round to the breastbone
        else:
            pts.append([w * 0.6, y - 0.8, zf * 0.95, 0.12, 0.11])  # a floating rib ends short
        out.append(tube("rib%d_l" % i, "bone", pts, bone="chest", mirror=True))
    return out


def species():
    sp_pts, sp_bones = spine_points()
    sx, sy, sz = SHOULDER
    ex, ey, ez = ELBOW
    wx, wy, wz = WRIST
    parts = [
        # ---- skull: a shell with the sockets and the nose cut out of it, a dark hollow behind, the light deep inside
        loft("skull", "bone", "head", [0, 25.2, 0.1], [(-2.15, 0.1, 0.85, 0.95), (-1.55, 0.2, 1.6, 1.7), (-0.3, 0.25, 1.88, 2.02),
                                                       (0.9, 0.1, 1.74, 1.92, 0.8), (1.7, -0.05, 1.46, 1.78, 0.66)], c=0.7),
        loft("hollow", "void", "head", [0, 25.2, 0.1], [(-0.4, 0.0, 1.4, 1.2), (1.05, -0.15, 1.36, 1.4)]),
        loft("eye_l", "light", "head", [0.79, 25.4, 1.2], [(-0.09, 0, 0.13, 0.13), (0.09, 0, 0.13, 0.13)], mirror=True),
        loft("brow_l", "bone", "head", [0.8, 26.08, 1.55], [(0.0, 0.05, 0.66, 0.24), (0.5, 0, 0.62, 0.26), (0.72, -0.08, 0.5, 0.2)], mirror=True),
        loft("maxilla", "bone", "head", [0, 23.82, 1.15], [(0.0, 0.05, 1.05, 0.42), (0.55, 0, 1.0, 0.44), (0.78, -0.03, 0.8, 0.4)]),
        loft("glabella", "bone", "head", [0, 25.95, 1.6], [(0.0, 0, 0.3, 0.22), (0.5, -0.05, 0.26, 0.2)]),
        loft("cheek_l", "bone", "head", [1.42, 24.66, 0.75], [(0.0, 0, 0.3, 0.22), (0.7, 0, 0.3, 0.24), (1.0, -0.05, 0.24, 0.2)], mirror=True),
        loft("jaw", "bone", "jaw", [0, 22.88, 0.0], [(-0.1, 0.1, 1.22, 0.3), (1.15, 0.0, 1.05, 0.4), (1.82, -0.02, 0.7, 0.44)], c=0.2),
        tube("ramus_l", "bone", [[1.16, 22.9, 0.1, 0.26, 0.2], [1.36, 23.7, -0.1, 0.24, 0.2], [1.5, 24.35, -0.25, 0.2, 0.18]], bone="jaw", mirror=True),
        tube("neck", "bone", [[0, 22.0, -0.55, 0.42, 0.42], [0, 22.6, -0.42, 0.28, 0.28], [0, 23.1, -0.3, 0.4, 0.4], [0, 23.6, -0.2, 0.27, 0.27],
                              [0, 24.0, -0.15, 0.36, 0.36]], bone="neck"),
        # ---- trunk
        tube("lumbar", "bone", sp_pts[:4], bone="spine"),
        tube("spine", "bone", sp_pts[4:], bone="chest"),
        tube("sternum", "bone", [[0, 21.35, 1.4, 0.55, 0.2], [0, 20.3, 1.85, 0.44, 0.18], [0, 19.0, 2.05, 0.4, 0.17], [0, 18.0, 1.95, 0.2, 0.14]], bone="chest"),
        tube("clavicle_l", "bone", [[0.35, 21.5, 1.3, 0.26, 0.26], [1.9, 21.9, 1.1, 0.22, 0.22], [3.75, 22.0, 0.15, 0.28, 0.26]], bone="chest", mirror=True),
        tube("scapula_l", "bone", [[2.9, 22.0, -1.25, 1.1, 0.17], [2.6, 20.3, -1.75, 0.92, 0.15], [2.05, 18.6, -1.85, 0.3, 0.13]], bone="chest", mirror=True),
        tube("blade_ridge_l", "bone", [[1.5, 21.2, -1.95, 0.17, 0.17], [2.8, 21.65, -1.75, 0.19, 0.19], [3.85, 22.05, -0.7, 0.26, 0.24]], bone="chest", mirror=True),
    ] + ribs() + [
        tube("sacrum", "bone", [[0, 15.3, -0.95, 0.78, 0.4], [0, 14.4, -1.25, 0.55, 0.3], [0, 13.5, -1.35, 0.22, 0.2]], bone="body"),
        tube("ilium_l", "bone", [[0.6, 14.9, -1.05, 0.5, 0.2], [1.95, 15.75, -0.75, 0.95, 0.17], [2.65, 15.1, 0.35, 0.7, 0.16],
                                 [1.95, 13.75, 0.3, 0.5, 0.2]], bone="body", mirror=True),
        tube("pubis_l", "bone", [[1.8, 13.5, 0.3, 0.3, 0.28], [1.05, 12.95, 0.95, 0.24, 0.22], [0.0, 12.85, 1.15, 0.24, 0.22]], bone="body", mirror=True),
        tube("ischium_l", "bone", [[1.7, 13.4, -0.1, 0.3, 0.28], [1.3, 12.45, -0.6, 0.28, 0.26], [0.5, 12.5, 0.2, 0.2, 0.2]], bone="body", mirror=True),
        # ---- arms: long bones with knobbed ends, two bones in the forearm
        tube("humerus_l", "bone", [[sx, sy + 0.1, sz, T(0.52), T(0.52)], [sx + 0.04, sy - 0.75, sz, T(0.3), T(0.3)], [sx + 0.12, sy - 2.6, sz, T(0.25), T(0.25)],
                                   [ex - 0.02, ey + 0.65, ez, T(0.3), T(0.28)], [ex, ey - 0.05, ez, T(0.5), T(0.42)]], bone="upper_arm_l", mirror=True),
        tube("radius_l", "bone", [[ex + 0.27, ey - 0.15, ez + 0.12, T(0.25), T(0.25)], [ex + 0.3, ey - 2.0, ez + 0.15, T(0.16), T(0.16)],
                                  [wx + 0.22, wy + 0.25, wz + 0.05, T(0.27), T(0.24)]], bone="lower_arm_l", mirror=True),
        tube("ulna_l", "bone", [[ex - 0.25, ey + 0.2, ez - 0.2, T(0.28), T(0.3)], [ex - 0.2, ey - 2.0, ez - 0.1, T(0.16), T(0.16)],
                                [wx - 0.22, wy + 0.2, wz - 0.1, T(0.2), T(0.2)]], bone="lower_arm_l", mirror=True),
        # ---- hand, closed on a grip that runs along z
        tube("carpus_l", "bone", [[wx, wy + 0.05, wz, 0.2, 0.42], [wx, wy - 0.7, wz + 0.05, 0.17, 0.5]], bone="hand_l", mirror=True, up=[1, 0, 0]),
    ]
    for k, fz in enumerate([-0.2, 0.05, 0.3, 0.55]):
        parts.append(tube("finger%d_l" % k, "bone", [[wx + 0.02, wy - 0.7, wz + fz, 0.11, 0.11], [wx + 0.1, wy - 1.42, wz + fz, 0.1, 0.1],
                                                     [wx - 0.28, wy - 1.9, wz + fz, 0.1, 0.1], [wx - 0.6, wy - 1.55, wz + fz, 0.08, 0.08]], bone="hand_l", mirror=True))
    parts += [
        tube("thumb_l", "bone", [[wx - 0.1, wy - 0.35, wz + 0.5, 0.12, 0.12], [wx - 0.4, wy - 0.95, wz + 0.82, 0.11, 0.11],
                                 [wx - 0.62, wy - 1.3, wz + 0.6, 0.08, 0.08]], bone="hand_l", mirror=True),
        # ---- legs
        tube("femur_l", "bone", [[1.4, HIP_Y + 0.15, 0, T(0.42), T(0.42)], [2.12, HIP_Y - 0.3, 0, T(0.44), T(0.4)], [1.98, HIP_Y - 1.2, 0.05, T(0.3), T(0.3)],
                                 [1.72, 10.5, 0.15, T(0.26), T(0.26)], [1.6, KNEE_Y + 0.85, 0.25, T(0.33), T(0.33)], [1.55, KNEE_Y + 0.1, 0.25, T(0.54), T(0.5)]],
             bone="leg_l0", mirror=True),
        tube("patella_l", "bone", [[1.55, KNEE_Y + 0.2, 0.78, 0.26, 0.14], [1.55, KNEE_Y - 0.4, 0.8, 0.2, 0.12]], bone="leg_l1", mirror=True),
        tube("tibia_l", "bone", [[1.5, KNEE_Y - 0.12, 0.2, T(0.5), T(0.46)], [1.48, KNEE_Y - 0.95, 0.2, T(0.3), T(0.3)], [1.47, 3.5, 0.0, T(0.23), T(0.23)],
                                 [1.48, ANKLE_Y + 0.55, -0.12, T(0.28), T(0.28)], [1.5, ANKLE_Y, -0.15, T(0.4), T(0.38)]], bone="leg_l1", mirror=True),
        tube("fibula_l", "bone", [[2.02, KNEE_Y - 0.45, -0.15, T(0.19), T(0.19)], [2.0, 4.0, -0.22, T(0.12), T(0.12)], [1.97, ANKLE_Y + 0.15, -0.28, T(0.2), T(0.2)]],
             bone="leg_l1", mirror=True),
        tube("heel_l", "bone", [[1.5, 0.62, -1.25, 0.34, 0.5], [1.5, 0.85, -0.55, 0.44, 0.62]], bone="leg_l2", mirror=True),
        tube("tarsus_l", "bone", [[1.5, 0.95, -0.55, 0.46, 0.62], [1.5, 0.92, 0.1, 0.56, 0.6], [1.5, 0.62, 0.9, 0.7, 0.4]], bone="leg_l2", mirror=True),
    ]
    for k, tx in enumerate([1.0, 1.42, 1.78, 2.1]):
        r = 0.22 if k == 0 else 0.16
        parts.append(tube("toe%d_l" % k, "bone", [[tx, 0.58, 0.85, r, r * 1.2], [tx, 0.4, 1.95 - 0.12 * k, r * 0.85, r], [tx, 0.22, 2.75 - 0.25 * k, r * 0.6, r * 0.7]],
                          bone="leg_l2", mirror=True))

    stand = {"cycle_s": 4.2, "pose": {"upper_arm_l": [3, 0, 4], "upper_arm_r": [8, 0, -5], "lower_arm_l": [-12, 0, 0], "lower_arm_r": [-38, 0, 0], "hand_r": [-14, 0, 0],
                                      "head": [4, 0, 0], "chest": [3, 0, 0], "jaw": [5, 0, 0]},
             "osc": [{"bone": "body", "ch": "x", "amp": 0.22}, {"bone": "chest", "ch": "rz", "amp": 1.6, "at": 0.08},
                     {"bone": "chest", "ch": "rx", "amp": 1.2, "k": 2, "at": 0.3}, {"bone": "head", "ch": "rz", "amp": 2.4, "at": 0.2},
                     {"bone": "head", "ch": "ry", "amp": 3.0, "at": 0.45}, {"bone": "jaw", "ch": "rx", "amp": 2.5, "k": 2, "at": 0.1},
                     {"bone": "upper_arm_l", "ch": "rx", "amp": 2.0, "at": 0.3}, {"bone": "upper_arm_r", "ch": "rx", "amp": 2.0, "at": 0.8}]}
    walk = {"stride": 1.05, "legs": {"duty": 0.62, "lift": 1.5, "tuck": 30, "contact": {"leg_l": 0, "leg_r": 0.5}},
            "pose": {"chest": [7, 0, 0], "head": [-2, 0, 0], "lower_arm_l": [-16, 0, 0], "lower_arm_r": [-16, 0, 0], "jaw": [6, 0, 0]},
            "osc": [{"bone": "body", "ch": "y", "amp": 0.3, "k": 2, "at": 0.2}, {"bone": "body", "ch": "rz", "amp": 2.5, "at": 0.25},
                    {"bone": "body", "ch": "ry", "amp": 5, "at": 0.0}, {"bone": "chest", "ch": "ry", "amp": -9, "at": 0.0},
                    {"bone": "chest", "ch": "rz", "amp": -3, "at": 0.25}, {"bone": "head", "ch": "ry", "amp": 4}, {"bone": "head", "ch": "rz", "amp": 2, "at": 0.3},
                    {"bone": "upper_arm_l", "ch": "rx", "amp": 15, "at": 0.0}, {"bone": "upper_arm_r", "ch": "rx", "amp": -15, "at": 0.0},
                    {"bone": "lower_arm_l", "ch": "rx", "amp": 7, "at": 0.1}, {"bone": "lower_arm_r", "ch": "rx", "amp": -7, "at": 0.1}]}

    bones = [
            {"name": "body", "at": [0, 14.2, 0]},
            {"name": "spine", "parent": "body", "at": [0, 15.2, -0.9]},
            {"name": "chest", "parent": "spine", "at": [0, 17.4, -0.8]},
            {"name": "neck", "parent": "chest", "at": [0, 22.0, -0.55]},
            {"name": "head", "parent": "neck", "at": [0, 23.9, -0.15]},
            {"name": "jaw", "parent": "head", "at": [0, 24.2, -0.2]},
            {"name": "upper_arm_l", "parent": "chest", "at": list(SHOULDER), "mirror": True},
            {"name": "lower_arm_l", "parent": "upper_arm_l", "at": list(ELBOW), "mirror": True},
            {"name": "hand_l", "parent": "lower_arm_l", "at": list(WRIST), "mirror": True},
    ]
    joints = ["femur_*", "tibia_*", "fibula_*", "patella_*"]
    arm = ["humerus_*", "radius_*", "ulna_*"]
    return {
        "id": "skeleton_risen",
        "doc": "A risen skeleton: a jointed human figure of aged bone, 27.5 voxels tall, its joints where a villager's are. A skull with a jaw that works, sockets cut through to a dark hollow with a faint cold light deep inside, ribs one can see between, a knobbed spine, pelvis, long bones with knobbed ends, hands closed on a grip. Written by tools/creatures/make_skeleton.py; do not edit by hand. Outfits: skeleton_rags, skeleton_mail, skeleton_sword, skeleton_axe.",
        "texel": 0.25,
        "bones": bones,
        "legs": [{"name": "leg_l", "parent": "body", "mirror": True,
                  "joints": [[1.75, HIP_Y, 0], [1.55, KNEE_Y, 0.25], [1.5, ANKLE_Y, -0.15], [1.5, 0, 0.2]], "bend": [-42, 84], "glide": 0.1}],
        "parts": parts,
        "mats": {"bone": {"kind": "matte", "color": "bone"}, "void": {"kind": "matte", "color": "void"}, "light": {"kind": "glow", "color": "light"}},
        "finish": {"all": {"grain": 0.1, "streak": 1, "top": 0.06, "under": 0.24, "edge": 0.05}, "void": {"grain": 0, "top": 0, "under": 0, "edge": 0},
                   "light": {"grain": 0}},
        "colors": {"bone": "#9a9484", "pale": "#b4af9f", "deep": "#565044", "dark": "#33291f", "tooth": "#aeaa98", "void": "#0b0a0a", "light": "#3a6a80"},
        "paint": [
            {"color": "deep", "a": 0.4, "spots": {"scale": 1.1, "min": 0.52, "seed": 31}},
            {"color": "pale", "a": 0.35, "parts": ["skull", "brow_*", "glabella", "maxilla", "cheek_*", "femur_*", "humerus_*", "tibia_*"], "spots": {"scale": 2.0, "min": 0.6, "seed": 7}},
            # the sockets and the nose are holes
            {"mode": "cut", "parts": ["skull"], "z": [1.55, 9], "ax": [0.34, 1.24], "y": [24.95, 25.92]},
            {"mode": "cut", "parts": ["skull"], "z": [1.55, 9], "ax": [0, 0.3], "y": [24.05, 24.85]},
            {"color": "dark", "a": 0.6, "parts": ["skull"], "z": [-0.2, 1.4], "ax": [1.45, 9], "y": [24.3, 25.6], "soft": 0.3},
            # teeth: a pale row above and below, parted by dark lines
            {"color": "tooth", "a": 1, "parts": ["maxilla"], "z": [1.6, 9], "y": [23.38, 23.9]},
            {"color": "tooth", "a": 1, "parts": ["jaw"], "z": [1.2, 9], "y": [22.98, 23.4], "ax": [0, 0.95]},
            {"color": "dark", "a": 0.9, "parts": ["maxilla", "jaw"], "z": [1.2, 9], "y": [22.98, 23.9], "ax": [0.2, 0.3]},
            {"color": "dark", "a": 0.9, "parts": ["maxilla", "jaw"], "z": [1.2, 9], "y": [22.98, 23.9], "ax": [0.52, 0.62]},
            {"color": "dark", "a": 0.9, "parts": ["maxilla", "jaw"], "z": [1.2, 9], "y": [22.98, 23.9], "ax": [0.84, 0.94]},
            {"color": "dark", "a": 0.7, "parts": ["skull"], "z": [0.9, 9], "y": [0, 24.0]},
            # darker joints
            {"color": "deep", "a": 0.6, "parts": joints, "y": [KNEE_Y - 0.9, KNEE_Y + 0.95], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": joints + ["tarsus_*", "heel_*"], "y": [0.7, ANKLE_Y + 0.7], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": ["femur_*"], "y": [HIP_Y - 1.0, 99], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": arm, "y": [ELBOW[1] - 0.8, ELBOW[1] + 0.8], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": arm + ["carpus_*"], "y": [WRIST[1] - 0.8, WRIST[1] + 0.5], "soft": 0.3},
            {"color": "deep", "a": 0.6, "parts": ["humerus_*", "clavicle_*", "blade_ridge_*"], "y": [SHOULDER[1] - 0.7, 99], "ax": [3.1, 9], "soft": 0.3},
            {"color": "deep", "a": 0.55, "parts": ["rib*"], "ax": [0, 0.75]},
            {"color": "deep", "a": 0.45, "parts": ["spine", "lumbar", "neck", "sacrum"], "spots": {"scale": 0.7, "min": 0.45, "seed": 5}},
            {"color": "dark", "a": 0.5, "parts": ["finger*", "thumb_*", "toe*"], "spots": {"scale": 0.6, "min": 0.5, "seed": 9}},
        ],
        "coats": {
            "bare": {},
            "tomb": {"colors": {"bone": "#9c988a", "pale": "#b5b2a4", "deep": "#55524a", "tooth": "#aaa698"}},
            "peat": {"colors": {"bone": "#8c7a5c", "pale": "#a39072", "deep": "#4a3c2a", "dark": "#2b2118", "tooth": "#9c8c6e"}},
        },
        "life": {"body": "body", "head": "head", "look": [["neck", 0.4, 0.35, 0], ["head", 0.45, 0.4, 0]],
                 "points": {"weapon_l": {"bone": "hand_l", "at": list(GRIP)}, "weapon_r": {"bone": "hand_r", "at": [-GRIP[0], GRIP[1], GRIP[2]]},
                            "head": {"bone": "head", "at": [0, 25.3, 0.4]}}},
        "look": {"rim": 0.3},
        "clips": dict({"stand": stand, "walk": walk}, **clips(bones)),
    }


def rags():
    return {
        "id": "skeleton_rags",
        "doc": "What is left of a burial shift: it hangs from the right shoulder only, torn away at an angle across the chest, so the ribs of the left side are bare; a strip is bound round one forearm. Holes and hems are cut out of the cloth. For skeleton_risen. Written by tools/creatures/make_skeleton.py.",
        "parts": [
            tube("shift_front", "rag", [[-1.3, 22.0, 2.15, 1.9, 0.07], [-0.9, 19.4, 2.6, 2.6, 0.07], [-0.5, 15.8, 2.4, 2.7, 0.07], [-0.3, 12.4, 2.0, 2.5, 0.06],
                                        [-0.2, 8.6, 1.75, 2.2, 0.05]], bone="chest", two_sided=True),
            tube("shift_back", "rag", [[-1.3, 22.1, -2.1, 1.9, 0.07], [-0.9, 19.4, -2.5, 2.6, 0.07], [-0.5, 15.8, -2.15, 2.7, 0.07], [-0.3, 13.0, -2.0, 2.5, 0.06],
                                       [-0.2, 10.0, -1.85, 2.2, 0.05]], bone="chest", two_sided=True),
            tube("yoke_r", "rag", [[-1.9, 22.0, 2.15, 0.07, 1.25], [-2.1, 22.55, 0.1, 0.07, 1.35], [-1.9, 22.1, -2.1, 0.07, 1.25]], bone="chest", two_sided=True, up=[0, 1, 0]),
            tube("side_r", "rag", [[-3.35, 20.6, 0.1, 0.07, 2.3], [-3.2, 16.0, 0.1, 0.07, 2.2], [-2.75, 12.6, 0.05, 0.07, 1.95]], bone="chest",
                 two_sided=True, up=[0, 0, 1]),
            tube("binding_l", "rag", [[ELBOW[0], ELBOW[1] - 0.6, 0.05, 0.7, 0.66], [ELBOW[0] + 0.03, ELBOW[1] - 2.7, 0.12, 0.62, 0.58]], bone="lower_arm_l",
                 caps=[False, False], two_sided=True),
        ],
        "mats": {"rag": {"kind": "matte", "color": "rag"}},
        "finish": {"rag": {"grain": 0.16, "streak": 3, "top": 0.03, "under": 0.2, "edge": 0.0}},
        "colors": {"rag": "#43444a", "rag_deep": "#242428", "rag_pale": "#5e5f66", "stain": "#3a2f2a"},
        "paint": [
            {"color": "rag_deep", "a": 0.6, "parts": ["shift_*", "yoke_*", "side_*", "binding_*"], "spots": {"scale": 1.4, "min": 0.5, "seed": 11}},
            {"color": "rag_pale", "a": 0.4, "parts": ["shift_*", "side_*"], "spots": {"scale": 2.2, "min": 0.6, "seed": 2, "stretch": [3, 1, 1]}},
            {"color": "stain", "a": 0.6, "parts": ["shift_*", "side_*"], "y": [0, 13.5], "spots": {"scale": 1.8, "min": 0.42, "seed": 6}},
            # torn away at an angle: everything left of a line from the neck down to the left hip is gone
            {"mode": "cut", "parts": ["shift_*"], "x": [0.2, 9], "y": [19.6, 99]},
            {"mode": "cut", "parts": ["shift_*"], "x": [0.9, 9], "y": [17.4, 99]},
            {"mode": "cut", "parts": ["shift_*"], "x": [1.6, 9], "y": [14.6, 99]},
            {"mode": "cut", "parts": ["shift_*"], "x": [-0.4, 9], "y": [18.2, 99], "spots": {"scale": 0.8, "min": 0.4, "seed": 30}},
            {"mode": "cut", "parts": ["shift_*"], "x": [0.4, 9], "y": [15.4, 99], "spots": {"scale": 0.8, "min": 0.4, "seed": 31}},
            # holes, and hems that hang in strips
            {"mode": "cut", "parts": ["shift_*", "side_*"], "spots": {"scale": 0.9, "min": 0.64, "seed": 3, "kind": "cells"}},
            {"mode": "cut", "parts": ["shift_front"], "y": [0, 11.6], "spots": {"scale": 0.7, "min": 0.42, "seed": 8, "stretch": [1, 0.3, 1]}},
            {"mode": "cut", "parts": ["shift_back"], "y": [0, 12.8], "spots": {"scale": 0.7, "min": 0.42, "seed": 9, "stretch": [1, 0.3, 1]}},
            {"mode": "cut", "parts": ["side_*"], "y": [0, 15.0], "spots": {"scale": 0.8, "min": 0.4, "seed": 13}},
            {"mode": "cut", "parts": ["binding_*"], "spots": {"scale": 0.6, "min": 0.6, "seed": 4}},
        ],
    }


def mail():
    every = ["hauberk", "sleeve_*", "coif", "aventail"]
    tear_a = {"at": [2.0, 18.4, 2.4], "r": [2.1, 2.7, 2.2]}       # over the left ribs, in front
    tear_b = {"at": [-2.6, 15.6, -1.6], "r": [2.0, 2.4, 2.4]}     # at the right flank, behind

    def grown(t, by):
        return {"at": t["at"], "r": [v + by for v in t["r"]]}
    return {
        "id": "skeleton_mail",
        "doc": "A mail shirt of dark steel rings, rusted at its hems and round the places where it is torn open over the ribs, and what is left of a coif over the skull and the shoulders. For skeleton_risen. Written by tools/creatures/make_skeleton.py.",
        "parts": [
            tube("hauberk", "mail", [[0, 22.0, 0.1, 3.75, 2.4], [0, 19.6, 0.25, 3.5, 2.6], [0, 16.3, 0.2, 3.05, 2.35], [0, 14.0, 0.15, 3.05, 2.3],
                                     [0, 11.4, 0.15, 3.1, 2.25]], bone="chest", caps=[False, False], two_sided=True),
            tube("sleeve_l", "mail", [[SHOULDER[0] - 0.3, SHOULDER[1] + 0.6, 0, 0.95, 0.95], [SHOULDER[0] + 0.1, SHOULDER[1] - 1.4, 0, 0.82, 0.82],
                                      [SHOULDER[0] + 0.15, SHOULDER[1] - 3.2, 0, 0.76, 0.76]], bone="upper_arm_l", mirror=True, caps=[True, False], two_sided=True),
            loft("coif", "mail", "head", [0, 25.2, 0.1], [(-2.4, 0.1, 1.05, 1.15), (-1.7, 0.22, 1.85, 1.95), (-0.3, 0.3, 2.12, 2.26), (0.9, 0.12, 2.0, 2.16),
                                                          (1.55, -0.05, 1.74, 2.0)], c=0.8, two_sided=True),
            tube("aventail", "mail", [[0, 23.5, -0.15, 2.05, 2.0], [0, 22.9, -0.2, 2.5, 2.15], [0, 21.8, -0.1, 3.9, 2.5]], bone="chest",
                 caps=[False, False], two_sided=True),
        ],
        "mats": {"mail": {"kind": "metal", "color": "mail"}},
        "finish": {"mail": {"grain": 0.1, "streak": 0, "top": 0.08, "under": 0.3, "edge": 0.0}},
        "colors": {"mail": "#3b3e44", "ring": "#6c7078", "mail_deep": "#1d1e21", "rust": "#6a4a34", "rust_deep": "#43301f"},
        "paint": [
            # rings: rows of dark iron rings two texels across, each row set over by half a ring; a dark gap under
            # each ring and a pale glint on its crown, so it reads as a weave and not as noise
            {"color": "mail_deep", "a": 0.85, "parts": every, "spots": {"scale": 2, "max": 0.25, "kind": "weave"}},
            {"color": "ring", "a": 0.6, "parts": every, "spots": {"scale": 2, "min": 0.75, "kind": "weave"}},
            {"color": "mail_deep", "a": 0.35, "parts": every, "spots": {"scale": 0.6, "min": 0.62, "seed": 1}},
            # rust where water sat: the hems, and round the tears
            {"color": "rust", "a": 0.8, "parts": ["hauberk"], "y": [0, 14.4], "soft": 1.2, "spots": {"scale": 1.0, "min": 0.42, "seed": 17}},
            {"color": "rust_deep", "a": 0.8, "parts": ["hauberk"], "y": [0, 13.0], "soft": 0.8, "spots": {"scale": 0.7, "min": 0.52, "seed": 18}},
            {"color": "rust", "a": 0.8, "parts": ["sleeve_*"], "y": [0, 19.6], "spots": {"scale": 0.8, "min": 0.42, "seed": 19}},
            {"color": "rust", "a": 0.7, "parts": ["aventail"], "y": [0, 22.5], "spots": {"scale": 0.8, "min": 0.46, "seed": 20}},
            {"color": "rust", "a": 0.6, "parts": ["coif"], "z": [0.5, 9], "spots": {"scale": 0.8, "min": 0.5, "seed": 22}},
            {"color": "rust", "a": 0.65, "parts": ["hauberk"], "ball": grown(tear_a, 0.7), "spots": {"scale": 0.8, "min": 0.5, "seed": 5}},
            {"color": "rust", "a": 0.65, "parts": ["hauberk"], "ball": grown(tear_b, 0.7), "spots": {"scale": 0.8, "min": 0.5, "seed": 6}},
            # the face of the coif is open; the mail is torn away over the left ribs, at the right flank and along the hem
            {"mode": "cut", "parts": ["coif"], "z": [0.95, 9], "y": [23.0, 26.35], "ax": [0, 1.6]},
            {"mode": "cut", "parts": ["coif"], "y": [0, 23.9]},
            {"mode": "cut", "parts": ["aventail"], "z": [1.0, 9], "ax": [0, 1.3], "y": [22.6, 99]},
            {"mode": "cut", "parts": ["hauberk"], "ball": grown(tear_a, -0.5)},
            {"mode": "cut", "parts": ["hauberk"], "ball": tear_a, "spots": {"scale": 0.9, "min": 0.42, "seed": 5}},
            {"mode": "cut", "parts": ["hauberk"], "ball": grown(tear_b, -0.6)},
            {"mode": "cut", "parts": ["hauberk"], "ball": tear_b, "spots": {"scale": 0.9, "min": 0.42, "seed": 6}},
            {"mode": "cut", "parts": ["hauberk"], "y": [0, 13.2], "spots": {"scale": 0.8, "min": 0.44, "seed": 12, "stretch": [1, 0.35, 1]}},
            {"mode": "cut", "parts": ["sleeve_l"], "y": [0, 19.4], "spots": {"scale": 0.7, "min": 0.4, "seed": 15}},
            {"mode": "cut", "parts": ["sleeve_r"], "y": [0, 20.2]},
        ],
    }


def sword():
    gx, gy, gz = -GRIP[0], GRIP[1], GRIP[2]
    return {
        "id": "skeleton_sword",
        "doc": "A notched, rusted arming sword in the right fist, its grip along the hand's z as a person holds theirs. For skeleton_risen (figures drawn many at once cannot be handed a separate weapon). Written by tools/creatures/make_skeleton.py.",
        "parts": [
            tube("sword_grip", "wrap", [[gx, gy, gz - 1.25, 0.26, 0.26], [gx, gy, gz - 0.95, 0.16, 0.18], [gx, gy, gz + 0.85, 0.16, 0.18]], bone="hand_r"),
            tube("sword_guard", "iron", [[gx, gy, gz + 0.85, 0.2, 1.15], [gx, gy, gz + 1.1, 0.2, 1.15]], bone="hand_r"),
            tube("sword_blade", "iron", [[gx, gy, gz + 1.1, 0.08, 0.42], [gx, gy, gz + 8.6, 0.07, 0.36], [gx, gy, gz + 10.4, 0.05, 0.24], [gx, gy, gz + 11.3, 0.02, 0.03]],
                 bone="hand_r"),
        ],
        "mats": {"iron": {"kind": "metal", "color": "iron"}, "wrap": {"kind": "leather", "color": "wrap"}},
        "finish": {"iron": {"grain": 0.14, "streak": 1, "edge": 0.0}, "wrap": {"grain": 0.1, "streak": 2, "edge": 0.0}},
        "colors": {"iron": "#6b6a68", "wrap": "#2e241c", "rust": "#6a4329", "rust_deep": "#3f271a"},
        "paint": [
            {"color": "rust", "a": 0.7, "parts": ["sword_blade", "sword_guard"], "spots": {"scale": 1.2, "min": 0.5, "seed": 3}},
            {"color": "rust_deep", "a": 0.7, "parts": ["sword_blade", "sword_guard"], "spots": {"scale": 0.6, "min": 0.64, "seed": 4}},
        ],
    }


def axe():
    gx, gy, gz = -GRIP[0], GRIP[1], GRIP[2]
    return {
        "id": "skeleton_axe",
        "doc": "A long bearded war axe for two hands: the right fist below the head, the haft running back along the hand's z, the blade's beard hooking back toward the grip. For skeleton_risen. Written by tools/creatures/make_skeleton.py.",
        "parts": [
            tube("axe_haft", "haft", [[gx, gy, gz - 9.5, 0.2, 0.2], [gx, gy, gz + 7.4, 0.18, 0.18]], bone="hand_r"),
            # the head, from the eye round the haft down to the edge: its fore edge runs nearly straight, its back hooks toward the fist
            tube("axe_head", "iron", [[gx, gy + 0.32, gz + 6.25, 0.24, 0.55], [gx, gy - 0.3, gz + 6.25, 0.22, 0.55], [gx, gy - 0.9, gz + 6.2, 0.1, 0.5],
                                      [gx, gy - 1.7, gz + 5.9, 0.08, 0.95], [gx, gy - 2.5, gz + 5.3, 0.06, 1.7], [gx, gy - 3.15, gz + 4.7, 0.02, 2.4]], bone="hand_r",
                 up=[0, 0, 1]),
            tube("axe_spike", "iron", [[gx, gy, gz + 7.4, 0.16, 0.16], [gx, gy, gz + 8.6, 0.03, 0.03]], bone="hand_r"),
            tube("axe_langet", "iron", [[gx, gy, gz + 4.2, 0.23, 0.23], [gx, gy, gz + 5.7, 0.23, 0.23]], bone="hand_r"),
        ],
        "mats": {"iron": {"kind": "metal", "color": "iron"}, "haft": {"kind": "matte", "color": "haft"}},
        "finish": {"iron": {"grain": 0.12, "streak": 1, "edge": 0.0}, "haft": {"grain": 0.12, "streak": 3, "edge": 0.0}},
        "colors": {"iron": "#4a4c50", "edge": "#8a8d92", "haft": "#3a2c20", "rust": "#6a4a34", "rust_deep": "#3f271a"},
        "paint": [
            {"color": "rust", "a": 0.7, "parts": ["axe_head", "axe_spike", "axe_langet"], "spots": {"scale": 1.2, "min": 0.52, "seed": 3}},
            {"color": "rust_deep", "a": 0.7, "parts": ["axe_head", "axe_spike"], "spots": {"scale": 0.6, "min": 0.66, "seed": 4}},
            {"color": "edge", "a": 0.8, "parts": ["axe_head"], "y": [0, GRIP[1] - 2.75]},
        ],
    }


# ---------------------------------------------------------------------------------------------------------------
# Poses. The fighting clips are written joint by joint. The heap, the rise, the fall and the reassembly are written
# as where each piece lies in the world, and worked back to the joints here, because a pile of bones is not a pose
# of a body: every piece (pelvis and legs, rib cage, skull, upper arms, forearms with their hands) has its own place.

def rot(e):
    """Godot's Basis.from_euler: R = Ry * Rx * Rz, degrees."""
    x, y, z = [math.radians(v) for v in e]
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]
    return mul(ry, mul(rx, rz))


def mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def tr(a):
    return [[a[j][i] for j in range(3)] for i in range(3)]


def app(a, v):
    return [sum(a[i][k] * v[k] for k in range(3)) for i in range(3)]


def euler(m):
    x = math.asin(max(-1.0, min(1.0, -m[1][2])))
    return [math.degrees(x), math.degrees(math.atan2(m[0][2], m[2][2])), math.degrees(math.atan2(m[1][0], m[1][1]))]


PIECES = ["body", "chest", "head", "upper_arm_l", "lower_arm_l", "upper_arm_r", "lower_arm_r"]


def rest_of(bones):
    at, parent = {}, {}
    for b in bones:
        names = [b["name"]] + ([b["name"][:-2] + "_r"] if b.get("mirror") else [])
        for n in names:
            m = -1 if n != b["name"] else 1
            at[n] = [b["at"][0] * m, b["at"][1], b["at"][2]]
            par = b.get("parent", "")
            parent[n] = (par[:-2] + "_r") if (m < 0 and par.endswith("_l")) else par
    return at, parent


def standing(at):
    return {n: ([0, 0, 0], at[n]) for n in PIECES}


def locals_of(world, at, parent, order):
    """world: {bone: (euler, origin)} for the pieces; every other bone goes with its parent. Returns {bone: [rx, ry, rz, ox, oy, oz]}."""
    wr, wp, out = {}, {}, {}
    for n in order:
        par = parent[n]
        rp = wr[par] if par else [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
        pp = wp[par] if par else [0, 0, 0]
        rest = [at[n][i] - (at[par][i] if par else 0) for i in range(3)]
        if n in world:
            e, pos = world[n]
            rw = rot(e)
            loc = mul(tr(rp), rw)
            le = list(e) if not par else euler(loc)
            off = [a - b for a, b in zip(app(tr(rp), [pos[i] - pp[i] for i in range(3)]), rest)]
            out[n] = [le[0], le[1], le[2]] + off
            wr[n], wp[n] = rw, list(pos)
        else:
            wr[n] = rp
            wp[n] = [pp[i] + app(rp, rest)[i] for i in range(3)]
    return out


def ease(u, how):
    u = max(0.0, min(1.0, u))
    return u * u if how == "fall" else u * u * (3 - 2 * u)


def sequence(a, b, windows, feet_a, feet_b, att_a, att_b, at, parent, order, n=15, how="rise", arcs=None):
    """Keys from the arrangement a to b: each piece travels in its own window of the clip, so they go one after another."""
    keys, last = [], {}
    for k in range(n):
        t = k / (n - 1)
        world = {}
        for pc in PIECES:
            lo, hi = windows[pc]
            u = ease((t - lo) / (hi - lo), how)
            lift = (arcs or {}).get(pc, 0.0) * math.sin(math.pi * u)
            e = [a[pc][0][i] + (b[pc][0][i] - a[pc][0][i]) * u for i in range(3)]
            pos = [a[pc][1][i] + (b[pc][1][i] - a[pc][1][i]) * u for i in range(3)]
            pos[1] += lift
            world[pc] = (e, pos)
        pose = locals_of(world, at, parent, order)
        for bn, v in pose.items():                      # no turning the long way round between two keys
            if bn in last:
                for i in range(3):
                    while v[i] - last[bn][i] > 180:
                        v[i] -= 360
                    while v[i] - last[bn][i] < -180:
                        v[i] += 360
            last[bn] = list(v)
        ub = ease((t - windows["body"][0]) / (windows["body"][1] - windows["body"][0]), how)
        key = {"t": round(t, 3), "attach": round(att_a + (att_b - att_a) * ub, 3),
               "pose": {bn: [round(x, 2) for x in v] for bn, v in pose.items() if any(abs(x) > 0.005 for x in v)},
               "feet": {leg: [round(feet_a[leg][i] + (feet_b[leg][i] - feet_a[leg][i]) * ub, 2) for i in range(3)] for leg in feet_a}}
        keys.append(key)
    return keys


def clips(bones):
    at, parent = rest_of(bones)
    order = ["body", "spine", "chest", "neck", "head", "jaw", "upper_arm_l", "lower_arm_l", "hand_l", "upper_arm_r", "lower_arm_r", "hand_r"]
    up = standing(at)
    # A heap: the pelvis on its side with the legs folded flat beside it, the rib cage tipped on its back against
    # them, the arm bones lying about, and the skull set on top of the ribs, upright, looking out.
    heap = {"body": ([0, 24, 90], [2.2, 3.0, 0.6]), "chest": ([-74, 34, 0], [-1.6, 2.7, 1.2]), "head": ([-10, 22, 5], [-3.6, 6.3, -1.2]),
            "upper_arm_l": ([0, 25, 90], [-0.6, 0.85, -5.6]), "lower_arm_l": ([0, 14, -90], [1.2, 0.95, 6.6]),
            "upper_arm_r": ([-90, 28, 0], [-7.2, 0.85, 0.4]), "lower_arm_r": ([0, -24, -90], [-2.4, 0.95, 4.4])}
    # The legs folded at the knee in the pelvis' own frame (the feet drawn up toward the hips, forward of them), so they
    # lie in the pile and not out long beside it: the upper leg folded about a right angle across the lower, which is
    # drawn up tight. On its side the pelvis turns that fold flat on the floor.
    heap_feet = {"leg_l": [-3.4, 9.6, 3.0], "leg_r": [0.3, 10.2, 1.4]}
    # Fallen apart: the same pieces thrown wider, the rib cage over on its side, the skull rolled off onto the floor.
    fallen = {"body": ([0, -22, 90], [1.2, 3.0, 1.6]), "chest": ([-86, 58, 0], [-3.2, 2.5, -4.4]), "head": ([8, 75, 82], [-6.6, 2.3, 2.6]),
              "upper_arm_l": ([0, 60, 90], [4.6, 0.85, -6.4]), "lower_arm_l": ([-90, -70, 0], [7.4, 0.95, 5.2]),
              "upper_arm_r": ([-90, -30, 0], [-7.6, 0.85, 5.6]), "lower_arm_r": ([0, -20, -90], [-2.6, 0.95, 7.4])}
    fallen_feet = {"leg_l": [-3.4, 3.4, 5.0], "leg_r": [0.3, 6.6, -2.4]}
    none = {"leg_l": [0, 0, 0], "leg_r": [0, 0, 0]}
    # The rise goes from the ground up, each piece starting before the one below it has settled: hips and legs, the
    # rib cage onto the spine, the arms to the shoulders, the skull last.
    rise_w = {"body": (0.0, 0.42), "chest": (0.14, 0.58), "upper_arm_l": (0.34, 0.7), "upper_arm_r": (0.4, 0.76), "lower_arm_l": (0.44, 0.8),
              "lower_arm_r": (0.5, 0.86), "head": (0.58, 0.96)}
    arcs = {"chest": 1.2, "upper_arm_l": 1.5, "upper_arm_r": 1.5, "lower_arm_l": 2.0, "lower_arm_r": 2.0, "head": 2.2}
    fall_w = {"body": (0.06, 0.62), "chest": (0.12, 0.72), "upper_arm_l": (0.0, 0.56), "upper_arm_r": (0.04, 0.6), "lower_arm_l": (0.05, 0.66),
              "lower_arm_r": (0.08, 0.7), "head": (0.16, 0.86)}
    held = locals_of(heap, at, parent, order)
    wind = {"chest": [-8, -28, 0], "spine": [0, -8, 0], "head": [4, 24, 0], "upper_arm_r": [-150, 0, -20], "lower_arm_r": [-75, 0, 0], "hand_r": [-25, 0, 0],
            "upper_arm_l": [-25, 0, 14], "lower_arm_l": [-45, 0, 0], "jaw": [16, 0, 0], "body": [0, -10, 0, 0, -0.5, -0.8]}
    wind_feet = {"leg_r": [0, 0, -1.8], "leg_l": [0, 0, 1.0]}
    wind2 = {"chest": [-14, 0, 0], "spine": [-6, 0, 0], "body": [-4, 0, 0, 0, -0.3, -0.9], "upper_arm_r": [-165, 0, 20], "lower_arm_r": [-55, 0, 0],
             "upper_arm_l": [-165, 0, -24], "lower_arm_l": [-55, 0, 0], "hand_r": [-10, 0, 0], "head": [12, 0, 0], "jaw": [18, 0, 0]}
    slack = {"spine": [14, 0, 0], "chest": [20, 0, 0], "neck": [18, 0, 0], "head": [26, 0, 9], "jaw": [14, 0, 0], "lower_arm_l": [-8, 0, 0], "lower_arm_r": [-10, 0, 0], "hand_r": [-4, 0, 0]}
    wind2_feet = {"leg_l": [0, 0, 1.2], "leg_r": [0, 0, -1.4]}
    return {
        "rear": {"once": True, "cycle_s": 0.5, "keys": [{"t": 0}, {"t": 1, "pose": wind, "feet": wind_feet}]},
        "strike": {"once": True, "cycle_s": 0.35, "keys": [
            {"t": 0, "pose": wind, "feet": wind_feet},
            {"t": 0.55, "pose": {"chest": [16, 26, 0], "spine": [4, 8, 0], "head": [-6, -16, 0], "upper_arm_r": [-62, 0, 14], "lower_arm_r": [-14, 0, 0],
                                 "hand_r": [18, 0, 0], "upper_arm_l": [22, 0, 10], "lower_arm_l": [-30, 0, 0], "jaw": [4, 0, 0], "body": [6, 12, 0, 0, -0.9, 1.6]},
             "feet": {"leg_r": [0, 0, 2.4], "leg_l": [0, 0, -0.6]}},
            {"t": 1}]},
        "rear_2h": {"once": True, "cycle_s": 0.6, "keys": [{"t": 0}, {"t": 1, "pose": wind2, "feet": wind2_feet}]},
        "strike_2h": {"once": True, "cycle_s": 0.4, "keys": [
            {"t": 0, "pose": wind2, "feet": wind2_feet},
            {"t": 0.55, "pose": {"chest": [30, 0, 0], "spine": [12, 0, 0], "body": [10, 0, 0, 0, -1.6, 1.4], "upper_arm_r": [-58, 0, 18], "upper_arm_l": [-58, 0, -24],
                                 "lower_arm_r": [-18, 0, 0], "lower_arm_l": [-18, 0, 0], "hand_r": [24, 0, 0], "head": [-18, 0, 0], "jaw": [6, 0, 0]},
             "feet": {"leg_l": [0, 0, 2.2], "leg_r": [0, 0, -0.4]}},
            {"t": 1}]},
        # on its feet and not at home: it hangs from its own spine; and then the skull comes up, looks, and the teeth go
        "rest": {"cycle_s": 6.0, "pose": dict(slack, **{"upper_arm_l": [-20, 0, 3], "upper_arm_r": [-20, 0, -3]}), "osc": [{"bone": "chest", "ch": "rz", "amp": 1.0}, {"bone": "head", "ch": "rz", "amp": 2.0, "at": 0.15}, {"bone": "jaw", "ch": "rx", "amp": 1.5, "at": 0.3}]},
        "notice": {"once": True, "cycle_s": 1.3, "keys": [
            {"t": 0}, {"t": 0.12, "pose": {"head": [16, 0, 0], "chest": [8, 0, 0]}},
            {"t": 0.3, "pose": {"head": [-14, -26, 0], "chest": [-6, -8, 0], "jaw": [4, 0, 0], "upper_arm_r": [4, 0, -14], "upper_arm_l": [4, 0, 14]}},
            {"t": 0.5, "pose": {"head": [-10, 0, -12], "chest": [-8, 0, 0], "jaw": [26, 0, 0], "upper_arm_r": [-20, 0, -22], "upper_arm_l": [-10, 0, 22], "lower_arm_r": [-40, 0, 0], "lower_arm_l": [-20, 0, 0]}},
            {"t": 0.58, "pose": {"head": [-10, 0, -12], "chest": [-8, 0, 0], "jaw": [2, 0, 0], "upper_arm_r": [-20, 0, -22], "upper_arm_l": [-10, 0, 22], "lower_arm_r": [-40, 0, 0], "lower_arm_l": [-20, 0, 0]}},
            {"t": 0.66, "pose": {"head": [-10, 0, -12], "chest": [-8, 0, 0], "jaw": [24, 0, 0], "upper_arm_r": [-20, 0, -22], "upper_arm_l": [-10, 0, 22], "lower_arm_r": [-40, 0, 0], "lower_arm_l": [-20, 0, 0]}},
            {"t": 0.74, "pose": {"head": [-8, 0, -8], "chest": [-6, 0, 0], "jaw": [2, 0, 0], "upper_arm_r": [-16, 0, -18], "upper_arm_l": [-8, 0, 18], "lower_arm_r": [-40, 0, 0], "lower_arm_l": [-20, 0, 0]}},
            {"t": 1}]},
        "hurt": {"once": True, "cycle_s": 0.25, "keys": [
            {"t": 0},
            {"t": 0.4, "pose": {"body": [-6, 8, 5, 0, -0.4, -1.2], "chest": [-14, 10, 8], "head": [-16, -14, 6], "jaw": [20, 0, 0], "upper_arm_l": [-30, 0, 30],
                                "upper_arm_r": [10, 0, -26], "lower_arm_l": [-40, 0, 0]}, "feet": {"leg_l": [0, 0, -1.2], "leg_r": [0, 0, 0]}},
            {"t": 1}]},
        "dead": {"once": True, "cycle_s": 0.9, "keys": sequence(up, fallen, fall_w, none, fallen_feet, 0.0, 1.0, at, parent, order, how="fall")},
        "heap": {"cycle_s": 4.0, "attach": 1, "pose": {bn: [round(x, 2) for x in v] for bn, v in held.items()}, "feet": heap_feet},
        "rise": {"once": True, "cycle_s": 1.0, "keys": sequence(heap, up, rise_w, heap_feet, none, 1.0, 0.0, at, parent, order, arcs=arcs)},
        "reassemble": {"once": True, "cycle_s": 1.2, "keys": sequence(fallen, up, rise_w, fallen_feet, none, 1.0, 0.0, at, parent, order, arcs=arcs)},
    }


def dump(d):
    """One line per bone, leg, part, paint row and clip: readable, and a small diff when one thing changes."""
    from tidy import tidy
    d = tidy(d)
    out = ["{"]
    keys = list(d.keys())
    for ki, k in enumerate(keys):
        v = d[k]
        tail = "," if ki < len(keys) - 1 else ""
        if isinstance(v, list) and v and isinstance(v[0], dict):
            out.append('  %s: [' % json.dumps(k))
            out += ["    " + json.dumps(r) + ("," if i < len(v) - 1 else "") for i, r in enumerate(v)]
            out.append("  ]" + tail)
        elif isinstance(v, dict) and k in ("clips", "coats", "mats", "finish"):
            out.append('  %s: {' % json.dumps(k))
            ks = list(v.keys())
            out += ["    %s: %s%s" % (json.dumps(n), json.dumps(v[n]), "," if i < len(ks) - 1 else "") for i, n in enumerate(ks)]
            out.append("  }" + tail)
        else:
            out.append("  %s: %s%s" % (json.dumps(k), json.dumps(v), tail))
    out.append("}")
    return "\n".join(out) + "\n"


def main():
    check = "--check" in sys.argv
    files = {"data/creatures/skeleton_risen.json": species(), "data/creatures/outfits/skeleton_rags.json": rags(),
             "data/creatures/outfits/skeleton_mail.json": mail(), "data/creatures/outfits/skeleton_sword.json": sword(),
             "data/creatures/outfits/skeleton_axe.json": axe()}
    bad = 0
    for rel, d in files.items():
        text = dump(d)
        json.loads(text)
        path = os.path.join(ROOT, rel)
        if check:
            same = os.path.exists(path) and open(path, encoding="utf8", newline="").read().replace("\r\n", "\n") == text
            print(("same     " if same else "DIFFERS  ") + rel)
            bad += 0 if same else 1
        else:
            with open(path, "w", encoding="utf8", newline="\n") as f:
                f.write(text)
            print("wrote    " + rel)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
