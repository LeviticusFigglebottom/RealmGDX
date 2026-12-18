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
import os
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
H = 27.5
HIP_Y, KNEE_Y, ANKLE_Y = 13.75, 7.45, 1.4
SHOULDER = (3.2, 21.6, 0.0)
ELBOW = (3.4, 17.0, 0.0)
WRIST = (3.5, 12.9, 0.2)
GRIP = (3.22, 11.5, 0.2)            # the middle of the closed fist: people's FIST, 1.17 below the wrist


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
    p["rings"] = [{"s": s, "v": v, "w": w, "h": h} for (s, v, w, h) in rings]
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
        bones.append("spine" if y < 17.4 else "chest")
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
                                                       (0.9, 0.1, 1.78, 1.92), (1.7, -0.05, 1.5, 1.78)], c=0.7),
        loft("hollow", "void", "head", [0, 25.2, 0.1], [(-0.4, 0.0, 1.4, 1.2), (1.05, -0.15, 1.36, 1.4)]),
        loft("eye_l", "light", "head", [0.79, 25.4, 1.2], [(-0.08, 0, 0.11, 0.11), (0.08, 0, 0.11, 0.11)], mirror=True),
        loft("brow", "bone", "head", [0, 26.12, 1.62], [(0.0, 0, 1.52, 0.24), (0.42, -0.05, 1.42, 0.2)]),
        loft("cheek_l", "bone", "head", [1.42, 24.72, 1.3], [(0.0, 0, 0.36, 0.3), (0.62, -0.05, 0.32, 0.26)], mirror=True),
        loft("jaw", "bone", "jaw", [0, 22.78, 0.0], [(-0.1, 0.1, 1.45, 0.3), (1.15, 0.0, 1.3, 0.4), (1.78, -0.02, 0.92, 0.42)], c=0.2),
        tube("ramus_l", "bone", [[1.38, 22.9, 0.1, 0.26, 0.2], [1.5, 23.7, -0.1, 0.24, 0.2], [1.55, 24.35, -0.25, 0.2, 0.18]], bone="jaw", mirror=True),
        tube("neck", "bone", [[0, 22.0, -0.55, 0.42, 0.42], [0, 22.6, -0.42, 0.28, 0.28], [0, 23.1, -0.3, 0.4, 0.4], [0, 23.6, -0.2, 0.27, 0.27],
                              [0, 24.0, -0.15, 0.36, 0.36]], bones=["chest", "neck", "neck", "neck", "head"]),
        # ---- trunk
        tube("spine", "bone", sp_pts, bones=sp_bones),
        tube("sternum", "bone", [[0, 21.35, 1.4, 0.55, 0.2], [0, 20.3, 1.85, 0.44, 0.18], [0, 19.0, 2.05, 0.4, 0.17], [0, 18.0, 1.95, 0.2, 0.14]], bone="chest"),
        tube("clavicle_l", "bone", [[0.35, 21.5, 1.3, 0.2, 0.2], [1.7, 21.85, 1.0, 0.17, 0.17], [3.05, 21.95, 0.1, 0.22, 0.2]], bone="chest", mirror=True),
        tube("scapula_l", "bone", [[2.55, 21.95, -1.15, 0.85, 0.14], [2.3, 20.6, -1.55, 0.7, 0.12], [1.9, 19.2, -1.65, 0.22, 0.1]], bone="chest", mirror=True),
    ] + ribs() + [
        tube("sacrum", "bone", [[0, 15.3, -0.95, 0.78, 0.4], [0, 14.4, -1.25, 0.55, 0.3], [0, 13.5, -1.35, 0.22, 0.2]], bone="body"),
        tube("ilium_l", "bone", [[0.6, 14.9, -1.05, 0.5, 0.2], [1.95, 15.75, -0.75, 0.95, 0.17], [2.65, 15.1, 0.35, 0.7, 0.16],
                                 [1.95, 13.75, 0.3, 0.5, 0.2]], bone="body", mirror=True),
        tube("pubis_l", "bone", [[1.8, 13.5, 0.3, 0.3, 0.28], [1.05, 12.95, 0.95, 0.24, 0.22], [0.0, 12.85, 1.15, 0.24, 0.22]], bone="body", mirror=True),
        tube("ischium_l", "bone", [[1.7, 13.4, -0.1, 0.3, 0.28], [1.3, 12.45, -0.6, 0.28, 0.26], [0.5, 12.5, 0.2, 0.2, 0.2]], bone="body", mirror=True),
        # ---- arms: long bones with knobbed ends, two bones in the forearm
        tube("humerus_l", "bone", [[sx, sy + 0.1, sz, 0.52, 0.52], [sx + 0.04, sy - 0.75, sz, 0.3, 0.3], [sx + 0.12, sy - 2.6, sz, 0.25, 0.25],
                                   [ex - 0.02, ey + 0.65, ez, 0.3, 0.28], [ex, ey - 0.05, ez, 0.5, 0.42]], bone="upper_arm_l", mirror=True),
        tube("radius_l", "bone", [[ex + 0.27, ey - 0.15, ez + 0.12, 0.25, 0.25], [ex + 0.3, ey - 2.0, ez + 0.15, 0.16, 0.16],
                                  [wx + 0.22, wy + 0.25, wz + 0.05, 0.27, 0.24]], bone="lower_arm_l", mirror=True),
        tube("ulna_l", "bone", [[ex - 0.25, ey + 0.2, ez - 0.2, 0.28, 0.3], [ex - 0.2, ey - 2.0, ez - 0.1, 0.16, 0.16],
                                [wx - 0.22, wy + 0.2, wz - 0.1, 0.2, 0.2]], bone="lower_arm_l", mirror=True),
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
        tube("femur_l", "bone", [[1.4, HIP_Y + 0.15, 0, 0.42, 0.42], [2.12, HIP_Y - 0.3, 0, 0.44, 0.4], [1.98, HIP_Y - 1.2, 0.05, 0.3, 0.3],
                                 [1.72, 10.5, 0.15, 0.26, 0.26], [1.6, KNEE_Y + 0.85, 0.25, 0.33, 0.33], [1.55, KNEE_Y + 0.1, 0.25, 0.54, 0.5]],
             bone="leg_l0", mirror=True),
        tube("patella_l", "bone", [[1.55, KNEE_Y + 0.2, 0.78, 0.26, 0.14], [1.55, KNEE_Y - 0.4, 0.8, 0.2, 0.12]], bone="leg_l1", mirror=True),
        tube("tibia_l", "bone", [[1.5, KNEE_Y - 0.12, 0.2, 0.5, 0.46], [1.48, KNEE_Y - 0.95, 0.2, 0.3, 0.3], [1.47, 3.5, 0.0, 0.23, 0.23],
                                 [1.48, ANKLE_Y + 0.55, -0.12, 0.28, 0.28], [1.5, ANKLE_Y, -0.15, 0.4, 0.38]], bone="leg_l1", mirror=True),
        tube("fibula_l", "bone", [[2.02, KNEE_Y - 0.45, -0.15, 0.19, 0.19], [2.0, 4.0, -0.22, 0.12, 0.12], [1.97, ANKLE_Y + 0.15, -0.28, 0.2, 0.2]],
             bone="leg_l1", mirror=True),
        tube("tarsus_l", "bone", [[1.5, 0.95, -0.85, 0.36, 0.4], [1.5, 0.78, -0.1, 0.42, 0.42], [1.5, 0.55, 0.6, 0.52, 0.3]], bone="leg_l2", mirror=True),
    ]
    for k, tx in enumerate([1.12, 1.5, 1.88]):
        parts.append(tube("toe%d_l" % k, "bone", [[tx, 0.5, 0.6, 0.15, 0.15], [tx, 0.3, 1.75, 0.13, 0.13], [tx, 0.16, 2.45 - 0.15 * abs(k - 1), 0.1, 0.1]],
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

    joints = ["femur_*", "tibia_*", "fibula_*", "patella_*"]
    arm = ["humerus_*", "radius_*", "ulna_*"]
    return {
        "id": "skeleton_risen",
        "doc": "A risen skeleton: a jointed human figure of aged bone, 27.5 voxels tall, its joints where a villager's are. A skull with a jaw that works, sockets cut through to a dark hollow with a faint cold light deep inside, ribs one can see between, a knobbed spine, pelvis, long bones with knobbed ends, hands closed on a grip. Written by tools/creatures/make_skeleton.py; do not edit by hand. Outfits: skeleton_rags, skeleton_mail, skeleton_sword, skeleton_axe.",
        "texel": 0.25,
        "bones": [
            {"name": "body", "at": [0, 14.2, 0]},
            {"name": "spine", "parent": "body", "at": [0, 15.2, -0.9]},
            {"name": "chest", "parent": "spine", "at": [0, 17.4, -0.8]},
            {"name": "neck", "parent": "chest", "at": [0, 22.0, -0.55]},
            {"name": "head", "parent": "neck", "at": [0, 23.9, -0.15]},
            {"name": "jaw", "parent": "head", "at": [0, 24.2, -0.2]},
            {"name": "upper_arm_l", "parent": "chest", "at": list(SHOULDER), "mirror": True},
            {"name": "lower_arm_l", "parent": "upper_arm_l", "at": list(ELBOW), "mirror": True},
            {"name": "hand_l", "parent": "lower_arm_l", "at": list(WRIST), "mirror": True},
        ],
        "legs": [{"name": "leg_l", "parent": "body", "mirror": True,
                  "joints": [[1.75, HIP_Y, 0], [1.55, KNEE_Y, 0.25], [1.5, ANKLE_Y, -0.15], [1.5, 0, 0.2]], "bend": [-42, 84], "glide": 0.1}],
        "parts": parts,
        "mats": {"bone": {"kind": "matte", "color": "bone"}, "void": {"kind": "matte", "color": "void"}, "light": {"kind": "glow", "color": "light"}},
        "finish": {"all": {"grain": 0.1, "streak": 1, "top": 0.06, "under": 0.24, "edge": 0.05}, "void": {"grain": 0, "top": 0, "under": 0, "edge": 0},
                   "light": {"grain": 0}},
        "colors": {"bone": "#9a9484", "pale": "#b4af9f", "deep": "#565044", "dark": "#33291f", "tooth": "#aeaa98", "void": "#0b0a0a", "light": "#2a4856"},
        "paint": [
            {"color": "deep", "a": 0.4, "spots": {"scale": 1.1, "min": 0.52, "seed": 31}},
            {"color": "pale", "a": 0.35, "parts": ["skull", "brow", "cheek_*", "femur_*", "humerus_*", "tibia_*"], "spots": {"scale": 2.0, "min": 0.6, "seed": 7}},
            # the sockets and the nose are holes
            {"mode": "cut", "parts": ["skull"], "z": [1.55, 9], "ax": [0.34, 1.24], "y": [24.95, 25.92]},
            {"mode": "cut", "parts": ["skull"], "z": [1.55, 9], "ax": [0, 0.3], "y": [24.05, 24.85]},
            {"color": "dark", "a": 0.75, "parts": ["skull"], "z": [1.4, 9], "ax": [0.2, 1.4], "y": [24.8, 26.05], "soft": 0.2},
            {"color": "dark", "a": 0.6, "parts": ["skull"], "z": [-0.2, 1.4], "ax": [1.45, 9], "y": [24.3, 25.6], "soft": 0.3},
            # teeth: a pale row above and below, parted by dark lines
            {"color": "tooth", "a": 1, "parts": ["skull"], "z": [1.3, 9], "y": [23.4, 23.98], "ax": [0, 1.3]},
            {"color": "tooth", "a": 1, "parts": ["jaw"], "z": [1.2, 9], "y": [22.98, 23.4], "ax": [0, 1.1]},
            {"color": "dark", "a": 0.9, "parts": ["skull", "jaw"], "z": [1.2, 9], "y": [22.98, 23.98], "ax": [0.2, 0.3]},
            {"color": "dark", "a": 0.9, "parts": ["skull", "jaw"], "z": [1.2, 9], "y": [22.98, 23.98], "ax": [0.66, 0.76]},
            {"color": "dark", "a": 0.9, "parts": ["skull", "jaw"], "z": [1.2, 9], "y": [22.98, 23.98], "ax": [1.08, 1.18]},
            {"color": "dark", "a": 0.8, "parts": ["skull"], "z": [1.2, 9], "y": [23.2, 23.42]},
            # darker joints
            {"color": "deep", "a": 0.6, "parts": joints, "y": [KNEE_Y - 0.9, KNEE_Y + 0.95], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": joints + ["tarsus_*"], "y": [0.7, ANKLE_Y + 0.7], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": ["femur_*"], "y": [HIP_Y - 1.0, 99], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": arm, "y": [ELBOW[1] - 0.8, ELBOW[1] + 0.8], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": arm + ["carpus_*"], "y": [WRIST[1] - 0.8, WRIST[1] + 0.5], "soft": 0.3},
            {"color": "deep", "a": 0.6, "parts": ["humerus_*", "clavicle_*"], "y": [SHOULDER[1] - 0.7, 99], "ax": [2.4, 9], "soft": 0.3},
            {"color": "deep", "a": 0.55, "parts": ["rib*"], "ax": [0, 0.75]},
            {"color": "deep", "a": 0.45, "parts": ["spine", "neck", "sacrum"], "spots": {"scale": 0.7, "min": 0.45, "seed": 5}},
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
        "clips": {"stand": stand, "walk": walk},
    }


def rags():
    hole = {"scale": 0.9, "min": 0.62, "seed": 3, "kind": "cells"}
    return {
        "id": "skeleton_rags",
        "doc": "What is left of a burial shift: a torn panel front and back hung from the shoulders, a strip bound round one forearm. Holes and hems are cut out of the cloth, so the ribs show through. For skeleton_risen. Written by tools/creatures/make_skeleton.py.",
        "parts": [
            tube("shift_front", "rag", [[0, 21.75, 2.2, 1.75, 0.07], [0, 19.2, 2.55, 2.05, 0.07], [0, 15.6, 2.3, 2.0, 0.07], [0, 12.6, 1.9, 1.9, 0.06],
                                        [0, 9.6, 1.7, 1.75, 0.05]], bones=["chest", "chest", "spine", "body", "body"], two_sided=True),
            tube("shift_back", "rag", [[0, 21.9, -1.95, 1.8, 0.07], [0, 19.2, -2.3, 2.1, 0.07], [0, 15.6, -2.0, 2.0, 0.07], [0, 13.2, -1.9, 1.9, 0.06],
                                       [0, 11.0, -1.75, 1.7, 0.05]], bones=["chest", "chest", "spine", "body", "body"], two_sided=True),
            tube("yoke_l", "rag", [[1.35, 21.75, 2.2, 0.07, 0.55], [1.5, 22.35, 0.3, 0.07, 0.6], [1.4, 21.9, -1.95, 0.07, 0.55]], bone="chest", mirror=True, two_sided=True,
                 up=[0, 1, 0]),
            tube("binding_r", "rag", [[-ELBOW[0], ELBOW[1] - 0.5, 0.05, 0.56, 0.52], [-ELBOW[0] - 0.05, ELBOW[1] - 2.6, 0.12, 0.5, 0.46]], bone="lower_arm_r",
                 caps=[False, False], two_sided=True),
        ],
        "mats": {"rag": {"kind": "matte", "color": "rag"}},
        "finish": {"rag": {"grain": 0.16, "streak": 3, "top": 0.03, "under": 0.2, "edge": 0.0}},
        "colors": {"rag": "#4a4440", "rag_deep": "#292524", "rag_pale": "#6b645c"},
        "paint": [
            {"color": "rag_deep", "a": 0.6, "parts": ["shift_*", "yoke_*", "binding_*"], "spots": {"scale": 1.4, "min": 0.5, "seed": 11}},
            {"color": "rag_pale", "a": 0.35, "parts": ["shift_*"], "spots": {"scale": 2.2, "min": 0.62, "seed": 2, "stretch": [3, 1, 1]}},
            {"mode": "cut", "parts": ["shift_*"], "spots": hole},
            {"mode": "cut", "parts": ["shift_front"], "y": [0, 12.4], "spots": {"scale": 0.7, "min": 0.42, "seed": 8}},
            {"mode": "cut", "parts": ["shift_back"], "y": [0, 13.4], "spots": {"scale": 0.7, "min": 0.42, "seed": 9}},
            {"mode": "cut", "parts": ["shift_front"], "y": [0, 16.5], "x": [0.6, 9], "spots": {"scale": 1.6, "min": 0.4, "seed": 21}},
            {"mode": "cut", "parts": ["binding_*"], "spots": {"scale": 0.6, "min": 0.6, "seed": 4}},
        ],
    }


def mail():
    return {
        "id": "skeleton_mail",
        "doc": "A rusted mail shirt, torn open in places so the ribs show, and what is left of a coif over the skull and the shoulders. For skeleton_risen. Written by tools/creatures/make_skeleton.py.",
        "parts": [
            tube("hauberk", "mail", [[0, 21.9, 0.1, 3.05, 2.35], [0, 19.6, 0.25, 3.3, 2.55], [0, 16.3, 0.2, 2.95, 2.3], [0, 14.0, 0.15, 3.0, 2.25],
                                     [0, 11.8, 0.15, 3.05, 2.2]], bones=["chest", "chest", "spine", "body", "body"], caps=[False, False], two_sided=True),
            tube("sleeve_l", "mail", [[SHOULDER[0] - 0.2, SHOULDER[1] + 0.55, 0, 0.85, 0.85], [SHOULDER[0] + 0.1, SHOULDER[1] - 1.4, 0, 0.72, 0.72],
                                      [SHOULDER[0] + 0.15, SHOULDER[1] - 3.0, 0, 0.66, 0.66]], bone="upper_arm_l", mirror=True, caps=[True, False], two_sided=True),
            loft("coif", "mail", "head", [0, 25.2, 0.1], [(-2.4, 0.1, 1.05, 1.15), (-1.7, 0.22, 1.85, 1.95), (-0.3, 0.3, 2.12, 2.26), (0.9, 0.12, 2.02, 2.16),
                                                          (1.55, -0.05, 1.78, 2.0)], c=0.8, two_sided=True),
            tube("aventail", "mail", [[0, 23.9, -0.15, 2.0, 1.95], [0, 22.9, -0.2, 2.35, 2.1], [0, 21.9, -0.1, 3.1, 2.4]], bones=["head", "neck", "chest"],
                 caps=[False, False], two_sided=True),
        ],
        "mats": {"mail": {"kind": "metal", "color": "mail"}},
        "finish": {"mail": {"grain": 0.2, "streak": 0, "top": 0.05, "under": 0.25, "edge": 0.0}},
        "colors": {"mail": "#5b5c5f", "mail_deep": "#2a2a2b", "rust": "#54443a", "rust_deep": "#3b2f28"},
        "paint": [
            {"color": "mail_deep", "a": 0.7, "parts": ["hauberk", "sleeve_*", "coif", "aventail"], "spots": {"scale": 0.32, "min": 0.5, "seed": 1, "kind": "cells"}},
            {"color": "rust", "a": 0.5, "parts": ["hauberk", "sleeve_*", "coif", "aventail"], "spots": {"scale": 1.5, "min": 0.6, "seed": 17}},
            {"color": "rust_deep", "a": 0.6, "parts": ["hauberk", "sleeve_*", "coif", "aventail"], "spots": {"scale": 0.9, "min": 0.66, "seed": 23}},
            # the face of the coif is open; the mail is torn away over the left ribs and along the hem
            {"mode": "cut", "parts": ["coif"], "z": [0.95, 9], "y": [23.0, 26.35], "ax": [0, 1.62]},
            {"mode": "cut", "parts": ["coif"], "y": [0, 23.9]},
            {"mode": "cut", "parts": ["aventail"], "z": [1.0, 9], "ax": [0, 1.3], "y": [22.6, 99]},
            {"mode": "cut", "parts": ["hauberk"], "x": [0.5, 9], "y": [16.4, 20.6], "z": [0.6, 9], "spots": {"scale": 1.8, "min": 0.36, "seed": 5}},
            {"mode": "cut", "parts": ["hauberk"], "x": [-9, -0.8], "y": [14.2, 17.6], "z": [-9, 0.5], "spots": {"scale": 1.5, "min": 0.45, "seed": 6}},
            {"mode": "cut", "parts": ["hauberk"], "y": [0, 13.6], "spots": {"scale": 0.8, "min": 0.44, "seed": 12}},
            {"mode": "cut", "parts": ["hauberk", "sleeve_*", "aventail"], "spots": {"scale": 0.8, "min": 0.7, "seed": 14, "kind": "cells"}},
            {"mode": "cut", "parts": ["sleeve_l"], "y": [0, 19.6], "spots": {"scale": 0.7, "min": 0.4, "seed": 15}},
            {"mode": "cut", "parts": ["sleeve_r"], "y": [0, 20.4]},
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
        "doc": "A long war axe for two hands, the right fist below the head and the haft running back along the hand's z. For skeleton_risen. Written by tools/creatures/make_skeleton.py.",
        "parts": [
            tube("axe_haft", "haft", [[gx, gy, gz - 9.5, 0.2, 0.2], [gx, gy, gz + 7.5, 0.18, 0.18]], bone="hand_r"),
            tube("axe_head", "iron", [[gx, gy + 0.2, gz + 5.9, 0.09, 0.3], [gx, gy - 1.5, gz + 5.6, 0.07, 1.0], [gx, gy - 3.0, gz + 5.0, 0.03, 1.75]], bone="hand_r",
                 up=[0, 0, 1]),
            tube("axe_spike", "iron", [[gx, gy, gz + 7.5, 0.16, 0.16], [gx, gy, gz + 8.9, 0.03, 0.03]], bone="hand_r"),
        ],
        "mats": {"iron": {"kind": "metal", "color": "iron"}, "haft": {"kind": "matte", "color": "haft"}},
        "finish": {"iron": {"grain": 0.14, "streak": 1, "edge": 0.0}, "haft": {"grain": 0.12, "streak": 3, "edge": 0.0}},
        "colors": {"iron": "#62615f", "haft": "#3a2c20", "rust": "#6a4329", "rust_deep": "#3f271a"},
        "paint": [
            {"color": "rust", "a": 0.7, "parts": ["axe_head", "axe_spike"], "spots": {"scale": 1.2, "min": 0.5, "seed": 3}},
            {"color": "rust_deep", "a": 0.7, "parts": ["axe_head", "axe_spike"], "spots": {"scale": 0.6, "min": 0.64, "seed": 4}},
        ],
    }


def dump(d):
    """One line per bone, leg, part, paint row and clip: readable, and a small diff when one thing changes."""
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
