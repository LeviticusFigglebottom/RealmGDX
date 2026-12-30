#!/usr/bin/env python3
"""Writes the risen host (species `skeleton_host`): a company that was buried in its harness and gets up in it, in rank.

One frame (skeleton_host.json: bones taller and straighter than skeleton_risen's, corslet, kilt, two kinds of helmet) and one
outfit a role (outfits/host_<role>.json: what he carries, his looks, and every clip as he does it with that in his hands).
Lengths in voxels (1/16 m), x to its left, y up, z forward.

    python -I -B tools/creatures/make_host.py [--out=.userdata/host] [--check]

Clips are worked out here from where the weapon is: a pose says where a fist is and which way the shaft or the shield looks,
and both arms are bent to it (`arms`), sampled so close that the hands stay on the shaft between two keys.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np                                                   # noqa: E402

import pymodel as pm                                                 # noqa: E402
from make_skeleton import dump, loft, tube                           # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
HIP_Y, KNEE_Y, ANKLE_Y = 14.9, 8.05, 1.5
SHOULDER, ELBOW, WRIST = (4.35, 23.4, -0.1), (4.5, 18.4, -0.1), (4.5, 13.9, 0.0)
GRIP = (4.2, 12.5, 0.0)
V = lambda *a: np.array(a, float)                                    # noqa: E731


def cut(parts, **kw):
    return dict({"mode": "cut", "parts": parts}, **kw)


def upright(name, mat, bone, at, rings, c, **kw):
    """A loft that stands: rings (y, half breadth, half depth[, forward])."""
    p = loft(name, mat, bone, [at[0], 0, at[1]], [(y, -(q[0] if q else 0), w, h) for y, w, h, *q in rings], c=c, **kw)
    p["dir"] = 90
    return p


# ---------------------------------------------------------------------------------------------------------------- the frame
def frame():
    (sx, sy, sz), (ex, ey, ez), (wx, wy, wz) = SHOULDER, ELBOW, WRIST
    op = [False, False]
    parts = [
        loft("skull", "bone", "head", [0, 27.15, 0.1], [(-2.2, 0.1, 1.0, 1.1), (-1.3, 0.25, 1.78, 1.85), (0.6, 0.15, 1.86, 2.05), (1.8, -0.05, 1.5, 1.85, 0.72)], c=0.7),
        loft("hollow", "void", "head", [0, 27.1, 0.1], [(0.9, 0, 1.3, 1.5), (1.3, 0, 1.3, 1.5)], caps=[False, True]),
        loft("eyes", "light", "head", [0, 27.3, 1.45], [(0, 0, 1.05, 0.16), (0.1, 0, 1.05, 0.16)], caps=[False, True]),
        loft("maxilla", "bone", "head", [0, 25.6, 1.0], [(0, 0.05, 1.12, 0.5), (0.95, -0.03, 0.86, 0.46)], caps=[False, True]),
        loft("jaw", "bone", "jaw", [0, 24.65, 0.0], [(-0.3, 0.7, 1.4, 0.3), (0.9, 0.05, 1.2, 0.36), (1.95, 0, 0.78, 0.48)], caps=[False, True]),
        tube("neck", "bone", [[0, 23.6, -0.6, 0.46, 0.46], [0, 24.6, -0.4, 0.34, 0.34], [0, 25.9, -0.15, 0.42, 0.42]], bone="neck", caps=op),
        tube("lumbar", "bone", [[0, 14.6, -1.1, 0.5, 0.5], [0, 16.4, -1.0, 0.44, 0.5], [0, 18.6, -0.75, 0.5, 0.5]], bones=["body", "spine", "spine"], caps=op),
        tube("spine", "bone", [[0, 18.6, -0.75, 0.5, 0.5], [0, 21.4, -1.05, 0.44, 0.5], [0, 23.8, -0.65, 0.42, 0.42]], bone="chest", caps=op),
        tube("sternum", "bone", [[0, 23.0, 1.5, 0.62, 0.2], [0, 21.4, 2.05, 0.46, 0.18], [0, 19.6, 2.0, 0.2, 0.15]], bone="chest", caps=op),
        tube("clavicle_l", "bone", [[0.3, 23.3, 1.4, 0.26, 0.26], [4.1, 23.95, 0.1, 0.3, 0.3]], bone="chest", mirror=True, caps=op),
        tube("scapula_l", "bone", [[3.0, 23.7, -1.35, 1.15, 0.2], [2.2, 20.4, -1.95, 0.35, 0.15]], bone="chest", mirror=True),
    ]
    for i, (w, zf) in enumerate(((2.55, 1.6), (3.0, 1.95), (3.15, 2.05), (2.95, 1.75), (2.45, 1.35))):
        y = 22.9 - 1.05 * i
        parts.append(tube("rib%d_l" % i, "bone", [[0.3, y, -1.0, 0.24, 0.22], [w * 0.78, y - 0.1, -1.6, 0.25, 0.2], [w, y - 0.55, 0.0, 0.25, 0.18],
                                                  [w * (0.16 if i < 3 else 0.6), y - 1.05, zf, 0.24, 0.16]], bone="chest", mirror=True, caps=op))
    parts += [
        tube("sacrum", "bone", [[0, 16.0, -1.05, 0.95, 0.4], [0, 13.6, -1.35, 0.3, 0.24]], bone="body"),
        tube("ilium_l", "bone", [[0.6, 15.7, -1.1, 0.7, 0.2], [2.5, 16.3, 0.1, 1.0, 0.18], [1.7, 14.2, 0.7, 0.45, 0.22]], bone="body", mirror=True),
        tube("pubis", "bone", [[1.9, 14.0, 0.6, 0.4, 0.3], [-1.9, 14.0, 0.6, 0.4, 0.3]], bone="body"),
        tube("humerus_l", "bone", [[sx, sy + 0.45, sz, 0.66, 0.66], [sx + 0.05, sy - 1.1, sz, 0.36, 0.36], [ex, ey + 0.9, ez, 0.36, 0.34], [ex, ey - 0.25, ez, 0.62, 0.54]],
             bone="upper_arm_l", mirror=True, caps=[True, False]),
        tube("radius_l", "bone", [[ex + 0.3, ey - 0.1, ez + 0.12, 0.27, 0.27], [ex + 0.34, ey - 2.2, ez + 0.16, 0.2, 0.2], [wx + 0.22, wy, wz + 0.05, 0.33, 0.3]], bone="lower_arm_l", mirror=True, caps=op),
        tube("ulna_l", "bone", [[ex - 0.27, ey + 0.35, ez - 0.22, 0.33, 0.33], [wx - 0.24, wy + 0.1, wz - 0.1, 0.2, 0.2]], bone="lower_arm_l", mirror=True, caps=op),
        tube("palm_l", "bone", [[wx, wy + 0.1, wz, 0.24, 0.5], [wx + 0.1, wy - 0.8, wz, 0.2, 0.66]], bone="hand_l", mirror=True, up=[0, 0, 1]),
        tube("finger_l", "bone", [[wx + 0.12, wy - 0.75, wz, 0.15, 0.66], [wx + 0.16, wy - 1.7, wz, 0.15, 0.66], [wx - 0.42, wy - 2.05, wz, 0.15, 0.64], [wx - 0.72, wy - 1.5, wz, 0.12, 0.6]],
             bone="hand_l", mirror=True, up=[0, 0, 1], caps=[False, True]),
        tube("thumb_l", "bone", [[wx - 0.1, wy - 0.35, wz + 0.5, 0.17, 0.17], [wx - 0.62, wy - 1.35, wz + 0.8, 0.13, 0.13]], bone="hand_l", mirror=True, caps=[False, True]),
        tube("femur_l", "bone", [[1.5, HIP_Y + 0.35, 0, 0.6, 0.55], [2.35, HIP_Y - 0.7, 0, 0.56, 0.5], [1.95, 11.4, 0.2, 0.36, 0.36], [1.7, KNEE_Y - 0.1, 0.25, 0.76, 0.66]], bone="leg_l0", mirror=True, caps=op),
        tube("patella_l", "bone", [[1.7, KNEE_Y + 0.45, 0.95, 0.36, 0.18], [1.7, KNEE_Y - 0.5, 0.95, 0.24, 0.15]], bone="leg_l1", mirror=True, caps=[True, False]),
        tube("tibia_l", "bone", [[1.62, KNEE_Y + 0.15, 0.2, 0.7, 0.6], [1.6, 6.6, 0.2, 0.38, 0.38], [1.6, 3.2, -0.05, 0.3, 0.3], [1.65, ANKLE_Y - 0.1, -0.15, 0.55, 0.5]], bone="leg_l1", mirror=True, caps=op),
        tube("fibula_l", "bone", [[2.25, KNEE_Y - 0.6, -0.2, 0.2, 0.2], [2.12, ANKLE_Y, -0.3, 0.24, 0.24]], bone="leg_l1", mirror=True, caps=op),
        loft("foot_l", "bone", "leg_l2", [1.65, 0, 0], [(-1.6, 0.6, 0.45, 0.58), (-0.3, 0.88, 0.62, 0.86), (1.1, 0.55, 0.85, 0.5), (3.0, 0.24, 0.95, 0.22)], mirror=True),
        # ---- the harness they were buried in
        upright("corslet", "bronze", "chest", (0, 0), [(17.7, 2.95, 2.25, -0.05), (20.6, 3.6, 2.75, 0.05), (23.7, 3.75, 2.2, -0.05)], 1.0, caps=op, two_sided=True),
        upright("kilt", "hide", "body", (0, 0), [(12.3, 3.75, 3.1), (17.6, 2.85, 2.15)], 1.0, caps=op, two_sided=True),
        upright("helm_a", "bronze", "head", (0, 0.05), [(24.75, 2.3, 2.45), (27.6, 2.42, 2.62), (29.3, 1.95, 2.15), (30.35, 0.75, 0.85)], 1.1, caps=[False, True]),
        loft("lining", "void", "head", [0, 0, 0.75], [(24.9, 0, 2.15, 0.02), (28.2, 0, 2.15, 0.02)], dir=90, only=[2], caps=[False, False]),
        tube("comb", "bronze", [[0, 28.6, -2.6, 0.16, 0.7], [0, 30.9, -1.3, 0.16, 0.75], [0, 31.0, 0.9, 0.16, 0.7], [0, 28.9, 2.45, 0.16, 0.4]], bone="head"),
        upright("helm_b", "bronze", "head", (0, 0.05), [(27.65, 2.4, 2.6), (29.4, 1.9, 2.1), (30.5, 0.8, 0.9)], 1.1, caps=[False, True]),
        upright("brim", "bronze", "head", (0, 0.05), [(27.2, 3.85, 4.0), (27.85, 2.2, 2.4)], 1.5, caps=op, two_sided=True),
        loft("pauldron_l", "bronze", "upper_arm_l", [sx + 0.15, 0, sz], [(22.0, 0, 1.25, 1.5), (24.35, 0, 0.75, 0.95)], mirror=True, dir=90, caps=[False, True]),
        tube("greave_l", "bronze", [[1.65, 7.6, 0.28, 0.8, 0.85], [1.65, 2.6, 0.05, 0.62, 0.66]], bone="leg_l1", mirror=True, caps=op),
    ]
    bones = [
        {"name": "body", "at": [0, 15.4, 0]}, {"name": "spine", "parent": "body", "at": [0, 16.5, -0.9]}, {"name": "chest", "parent": "spine", "at": [0, 18.8, -0.8]},
        {"name": "neck", "parent": "chest", "at": [0, 23.8, -0.55]}, {"name": "head", "parent": "neck", "at": [0, 25.8, -0.15]}, {"name": "jaw", "parent": "head", "at": [0, 26.0, -0.2]},
        {"name": "upper_arm_l", "parent": "chest", "at": list(SHOULDER), "mirror": True}, {"name": "lower_arm_l", "parent": "upper_arm_l", "at": list(ELBOW), "mirror": True},
        {"name": "hand_l", "parent": "lower_arm_l", "at": list(WRIST), "mirror": True}]
    met = ["corslet", "helm_*", "comb", "brim", "pauldron_*", "greave_*"]
    return {
        "id": "skeleton_host",
        "doc": "The risen host: a drilled man of bone, taller and straighter than skeleton_risen, in what is left of a bronze harness gone green, with two helmets of which each look wears one or none. "
               "A role is an outfit (host_shield, host_spear): what he carries, his looks and his clips; the clips here are the shield-bearer's. Written by tools/creatures/make_host.py; do not edit by hand.",
        "outfits": ["host_shield", "host_spear"],
        "texel": 0.25, "bones": bones,
        "legs": [{"name": "leg_l", "parent": "body", "mirror": True, "joints": [[1.85, HIP_Y, 0], [1.7, KNEE_Y, 0.25], [1.65, ANKLE_Y, -0.15], [1.65, 0, 0.2]], "bend": [-42, 84], "glide": 0.1}],
        "parts": parts,
        "mats": {"bone": {"kind": "matte", "color": "bone"}, "void": {"kind": "matte", "color": "void"}, "light": {"kind": "glow", "color": "light"},
                 "bronze": {"kind": "metal", "color": "bronze"}, "hide": {"kind": "leather", "color": "hide"}},
        "finish": {"all": {"grain": 0.1, "streak": 1, "top": 0.06, "under": 0.24, "edge": 0.05}, "bronze": {"grain": 0.1, "streak": 1, "top": 0.08, "under": 0.28, "edge": 0.03},
                   "void": {"grain": 0, "top": 0, "under": 0, "edge": 0}, "light": {"grain": 0}},
        "colors": {"bone": "#8f8877", "pale": "#aaa391", "deep": "#4d463a", "dark": "#2c251d", "tooth": "#a29c88", "void": "#0a0a0b", "light": "#4d8792",
                   "bronze": "#5b5236", "green": "#4a5c51", "green_pale": "#697e71", "bronze_deep": "#2e2b1f", "hide": "#3d2f25", "hide_deep": "#211a16", "madder": "#5a2b26"},
        "paint": [
            {"color": "deep", "a": 0.45, "mats": ["bone"], "spots": {"scale": 1.1, "min": 0.52, "seed": 31}},
            {"color": "pale", "a": 0.4, "parts": ["skull", "maxilla", "femur_*", "humerus_*", "tibia_*"], "spots": {"scale": 2.0, "min": 0.6, "seed": 7}},
            cut(["skull"], z=[1.5, 9], ax=[0.36, 1.3], y=[26.85, 27.85]), cut(["skull"], z=[1.5, 9], ax=[0, 0.3], y=[25.95, 26.7]),
            cut(["eyes"], ax=[0, 0.62]),
            {"color": "tooth", "parts": ["maxilla"], "z": [1.6, 9], "y": [25.05, 25.6]}, {"color": "tooth", "parts": ["jaw"], "z": [1.3, 9], "y": [24.75, 25.3]},
            {"color": "dark", "a": 0.9, "parts": ["maxilla", "jaw"], "z": [1.3, 9], "y": [24.75, 25.6], "ax": [0.2, 0.32]},
            {"color": "dark", "a": 0.9, "parts": ["maxilla", "jaw"], "z": [1.3, 9], "y": [24.75, 25.6], "ax": [0.56, 0.68]},
            {"color": "dark", "a": 0.85, "parts": ["finger_*", "palm_*"], "z": [-0.36, -0.2]}, {"color": "dark", "a": 0.85, "parts": ["finger_*", "palm_*"], "z": [-0.04, 0.1]},
            {"color": "dark", "a": 0.85, "parts": ["finger_*", "palm_*"], "z": [0.3, 0.44]},
            *[{"color": "dark", "a": 0.85, "parts": ["foot_*"], "z": [1.2, 9], "ax": [x, x + 0.14]} for x in (1.2, 1.6, 2.0)],
            {"color": "deep", "a": 0.6, "parts": ["femur_*", "tibia_*", "fibula_*", "patella_*"], "y": [KNEE_Y - 0.9, KNEE_Y + 0.9], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": ["humerus_*", "radius_*", "ulna_*"], "y": [ELBOW[1] - 0.8, ELBOW[1] + 0.8], "soft": 0.4},
            {"color": "deep", "a": 0.6, "parts": ["rib*"], "ax": [0, 0.8]},
            {"color": "dark", "a": 0.6, "parts": ["spine", "lumbar", "neck"], "spots": {"scale": 0.9, "min": 0.5, "seed": 5, "stretch": [0.2, 1, 0.2]}},
            # bronze: gone green where the wet stood, a paler bloom on that, dark in the hollows; the corslet is of rows of plates
            {"color": "green", "a": 0.85, "mats": ["bronze"], "spots": {"scale": 2.2, "min": 0.46, "seed": 3}},
            {"color": "green_pale", "a": 0.6, "mats": ["bronze"], "spots": {"scale": 0.9, "min": 0.66, "seed": 8}},
            {"color": "bronze_deep", "a": 0.6, "mats": ["bronze"], "spots": {"scale": 1.3, "min": 0.62, "seed": 12}},
            *[{"color": "bronze_deep", "a": 0.8, "parts": ["corslet"], "y": [y, y + 0.26]} for y in (18.3, 19.4, 20.5, 21.6, 22.7)],
            *[{"color": "bronze_deep", "a": 0.8, "parts": ["helm_a", "helm_b"], "y": [27.95, 28.2]}],
            # the closed helmet: eyes and a slot for breath, the bar over the nose between
            cut(["helm_a"], z=[1.2, 9], ax=[0.34, 1.55], y=[26.75, 27.75]), cut(["helm_a"], z=[1.2, 9], ax=[0, 0.7], y=[0, 26.2]), cut(["helm_a"], z=[-9, -1.6], y=[0, 25.3]),
            # the kilt hangs in strips
            {"color": "hide_deep", "a": 0.7, "parts": ["kilt"], "spots": {"scale": 1.2, "min": 0.5, "seed": 4}},
            {"color": "bronze_deep", "a": 0.9, "parts": ["kilt"], "y": [16.7, 17.7]},
            {"color": "green", "a": 0.8, "parts": ["kilt"], "y": [16.9, 17.5], "spots": {"scale": 0.8, "min": 0.45, "seed": 9}},
            *[cut(["kilt"], y=[0, 16.0], ax=[x, x + 0.24]) for x in (0.5, 1.45, 2.4)], *[cut(["kilt"], y=[0, 16.0], ax=[2.9, 9], z=[z, z + 0.24]) for z in (-1.3, -0.3, 0.8)],
            cut(["kilt"], y=[0, 15.2], spots={"scale": 1.0, "min": 0.6, "seed": 21, "stretch": [1, 0.25, 1]}), cut(["kilt"], y=[0, 13.2], spots={"scale": 0.7, "min": 0.5, "seed": 23, "stretch": [1, 0.3, 1]}),
            cut(met, spots={"scale": 0.8, "min": 0.86, "seed": 41}),
        ],
        "coats": {"plain": {"paint": [cut(["helm_b", "brim"])]}},
        "life": {"body": "body", "head": "head", "look": [["neck", 0.4, 0.35, 0], ["head", 0.45, 0.4, 0]],
                 "points": {"weapon_l": {"bone": "hand_l", "at": list(GRIP)}, "weapon_r": {"bone": "hand_r", "at": [-GRIP[0], GRIP[1], GRIP[2]]}, "head": {"bone": "head", "at": [0, 27.3, 0.4]}}},
        "look": {"rim": 0.3}, "impact": "bone", "voice": {"kin": "dead", "pitch": 0.8}, "sinks": True,
    }


def look(helm, comb=True, gone=(), tear=None, seed=1, colors=None, nose=True, extra=()):
    """One man's looks: which helmet, what he has lost, where his corslet is torn."""
    p = [cut(["helm_b", "brim"])] if helm == "a" else [cut(["helm_a", "comb", "lining"])] if helm == "b" else [cut(["helm_a", "helm_b", "comb", "brim", "lining"])]
    if helm == "a" and not comb:
        p.append(cut(["comb"]))
    if helm == "a" and not nose:
        p.append(cut(["helm_a"], z=[1.2, 9], x=[-0.6, 1.55], y=[25.6, 27.75]))
    if gone:
        p.append(cut(list(gone)))
    if tear:
        at, r = tear
        p += [cut(["corslet"], ball={"at": at, "r": [q * 0.75 for q in r]}), cut(["corslet"], ball={"at": at, "r": r}, spots={"scale": 0.9, "min": 0.42, "seed": seed})]
    p.append(cut(["corslet"], y=[0, 18.6], spots={"scale": 0.8, "min": 0.5, "seed": seed + 60, "stretch": [1, 0.4, 1]}))
    return {"colors": colors or {}, "paint": p + list(extra)}


GREEN = {"bronze": "#4a5546", "green": "#4a6256", "bone": "#87816f"}
DARK = {"bronze": "#4a4230", "green": "#3f5048", "bone": "#7f7259", "pale": "#98896c", "tooth": "#8f8468"}
PALE = {"bone": "#9b9586", "pale": "#b5b0a2", "green": "#546a60"}


# ---------------------------------------------------------------------------------------------------------------- the shield-bearer
S_BOT, S_TOP, S_N = -14.0, 6.6, 0.95                                 # the shield under its grip, over it, and before it


def on_shield(u, v, n):
    """A place of the shield (u to its bearer's left, v up, n outward) where the left hand is at rest (`shield_basis`)."""
    return [GRIP[0] + v, GRIP[1] - n, GRIP[2] - u]


def shield():
    gx, gy, gz = -GRIP[0], GRIP[1], GRIP[2]
    planks = []
    for name, u, bow, lean, lo, hi in (("board_m", 0.0, 0.0, 0.0, S_BOT, S_TOP), ("board_l", 2.95, -0.42, 0.28, S_BOT + 0.5, S_TOP - 0.9), ("board_r", -2.95, -0.42, -0.28, S_BOT + 0.3, S_TOP - 1.0)):
        half = 1.5
        top = 0.62 if u else 0.95                                    # its head is a low arch, as a grave slab's
        rows = [(lo, half * 0.94), (S_BOT + 8, half), (hi - 1.7, half), (hi, half * top)]
        pts = [on_shield(u - math.copysign((half - w), u) if u else 0, v, S_N + bow) + [w, 0.2] for v, w in rows]
        planks.append(tube(name, "wood", pts, bone="hand_l", up=[0, -math.cos(lean), -math.sin(lean)]))
    boss = [on_shield(0, 0, n) + [r, r] for n, r in ((S_N + 0.1, 1.35), (S_N + 0.75, 1.0), (S_N + 1.05, 0.3))]
    sv = lambda v: GRIP[0] + v                                       # noqa: E731
    B = ["board_*"]
    every = [{"color": "madder", "a": 0.8, "parts": B, "spots": {"scale": 2.6, "min": 0.34, "seed": 14}}]
    bites = {"foot": [cut(B, ball={"at": on_shield(4.6, -13, 0.7), "r": [6.0, 4, 3.4]}), cut(B, ball={"at": on_shield(4.0, -12, 0.7), "r": [8.0, 4, 4.4]}, spots={"scale": 0.9, "min": 0.5, "seed": 2})],
             "head": [cut(B, ball={"at": on_shield(-4.6, 6.8, 0.7), "r": [5.6, 4, 3.6]}), cut(B, ball={"at": on_shield(-4.2, 6.0, 0.7), "r": [7.4, 4, 4.6]}, spots={"scale": 0.9, "min": 0.5, "seed": 5})],
             "side": [cut(B, ball={"at": on_shield(-5.0, -5, 0.7), "r": [5.2, 4, 3.0]}), cut(B, ball={"at": on_shield(-4.4, -5, 0.7), "r": [6.6, 4, 4.0]}, spots={"scale": 0.8, "min": 0.52, "seed": 7})],
             "split": [cut(["board_l"], x=[sv(-1.0), 99]), cut(["board_l"], x=[sv(-3.4), 99], spots={"scale": 0.7, "min": 0.44, "seed": 8, "stretch": [0.35, 1, 1.5]})],
             "low": [cut(B, x=[-99, sv(-10.6)], spots={"scale": 1.1, "min": 0.4, "seed": 9, "stretch": [0.4, 1, 1]}), cut(B, x=[-99, sv(-12.6)])]}
    return {
        "id": "host_shield",
        "doc": "The shield-bearer of the risen host: a grave-shield as high as his chin, half eaten, and a short blade. Written by tools/creatures/make_host.py.",
        "parts": planks + [
            tube("boss", "bronze", boss, bone="hand_l", up=[1, 0, 0], caps=[False, True]),
            tube("shield_bar", "wood", [on_shield(-1.5, 0, 0) + [0.2, 0.2], on_shield(1.5, 0, 0) + [0.2, 0.2]], bone="hand_l", caps=[False, False]),
            tube("sword_grip", "hide", [[gx, gy, gz - 1.0, 0.22, 0.22], [gx, gy, gz + 0.85, 0.18, 0.18]], bone="hand_r", caps=[False, False]),
            tube("sword_pommel", "bronze", [[gx, gy, gz - 1.6, 0.36, 0.36], [gx, gy, gz - 0.95, 0.3, 0.3]], bone="hand_r"),
            tube("sword_guard", "bronze", [[gx, gy, gz + 0.8, 0.3, 0.95], [gx, gy, gz + 1.15, 0.24, 0.85]], bone="hand_r"),
            tube("sword_blade", "iron", [[gx, gy, gz + 1.1, 0.12, 0.5], [gx, gy, gz + 4.4, 0.11, 0.42], [gx, gy, gz + 7.2, 0.1, 0.66], [gx, gy, gz + 10.0, 0.03, 0.05]], bone="hand_r", caps=[False, False]),
        ],
        "mats": {"wood": {"kind": "matte", "color": "wood"}, "iron": {"kind": "metal", "color": "iron"}},
        "finish": {"wood": {"grain": 0.14, "streak": 4, "top": 0.04, "under": 0.2, "edge": 0.04}, "iron": {"grain": 0.12, "streak": 1, "edge": 0}},
        "colors": {"wood": "#4b3d2e", "wood_deep": "#251d17", "iron": "#5d5a55", "rust": "#64422c", "rust_deep": "#3a2519", "device": "#8d8468"},
        "paint": every + [
            {"color": "wood_deep", "a": 0.7, "parts": B, "spots": {"scale": 1.6, "min": 0.55, "seed": 6, "stretch": [0.25, 1, 2]}},
            # the company's sign, a ladder of three bars under a ring: worn half away
            {"color": "device", "a": 0.75, "parts": B, "x": [sv(-5.0), sv(-4.2)], "z": [-2.4, 2.4], "spots": {"scale": 1.0, "min": 0.3, "seed": 16}},
            {"color": "device", "a": 0.75, "parts": B, "x": [sv(-7.0), sv(-6.2)], "z": [-2.0, 2.0], "spots": {"scale": 1.0, "min": 0.36, "seed": 17}},
            {"color": "device", "a": 0.75, "parts": B, "x": [sv(-9.0), sv(-8.2)], "z": [-1.6, 1.6], "spots": {"scale": 1.0, "min": 0.42, "seed": 18}},
            {"color": "bronze_deep", "a": 0.85, "parts": B, "x": [sv(S_BOT + 0.9), sv(S_BOT + 1.7)]}, {"color": "bronze_deep", "a": 0.85, "parts": B, "x": [sv(S_TOP - 2.7), sv(S_TOP - 1.9)]},
            {"color": "green", "a": 0.8, "parts": B, "x": [sv(S_TOP - 2.6), sv(S_TOP - 2.0)], "spots": {"scale": 0.8, "min": 0.4, "seed": 19}},
            {"color": "rust", "a": 0.75, "mats": ["iron"], "spots": {"scale": 1.2, "min": 0.5, "seed": 3}}, {"color": "rust_deep", "a": 0.7, "mats": ["iron"], "spots": {"scale": 0.6, "min": 0.62, "seed": 4}},
            cut(B, spots={"scale": 1.5, "min": 0.8, "seed": 25}),
        ],
        "coats": {
            "first": look("a", True, ["rib3_l", "greave_r"], ([2.2, 20.4, 2.4], [2.0, 2.4, 2.4]), 5, None, True, bites["foot"]),
            "second": look("a", False, ["rib2_r", "pauldron_r"], ([-2.4, 19.0, 1.6], [2.2, 2.2, 2.6]), 9, GREEN, True, bites["head"]),
            "third": look("b", True, ["rib4_l", "rib1_r", "greave_*"], ([0.4, 22.0, 2.4], [2.6, 1.6, 2.2]), 13, DARK, True, bites["side"]),
            "fourth": look("", True, ["rib3_r", "pauldron_l"], ([-1.6, 21.6, -2.2], [2.6, 2.6, 2.2]), 17, PALE, True, bites["split"]),
            "fifth": look("a", True, ["rib0_l", "greave_l", "pauldron_*"], ([3.0, 21.0, 0.5], [1.8, 2.8, 2.4]), 21, DARK, False, bites["low"]),
        },
        "stature": {"height": 1.94, "radius": 0.36, "length": 0.9, "clear": 0.0},
    }


# ---------------------------------------------------------------------------------------------------------------- the spear
BUTT, POINT = -17.0, 27.5                                            # the shaft behind the right fist and before it


def spear():
    gx, gy, gz = -GRIP[0], GRIP[1], GRIP[2]
    z = lambda s: gz + s                                             # noqa: E731
    cloak = [cut(["cloak"], y=[0, 17.5], spots={"scale": 1.3, "min": 0.5, "seed": 33, "stretch": [1, 0.2, 1]}), cut(["cloak"], y=[0, 14.5], spots={"scale": 0.9, "min": 0.42, "seed": 34, "stretch": [1, 0.25, 1]}),
             cut(["cloak"], spots={"scale": 1.3, "min": 0.74, "seed": 35})]
    return {
        "id": "host_spear",
        "doc": "The spear of the risen host: a shaft half as long again as he is high, upright in the march and levelled in the fight. Written by tools/creatures/make_host.py.",
        "parts": [
            tube("shaft", "wood", [[gx, gy, z(BUTT + 1.5), 0.25, 0.25], [gx, gy, z(6.0), 0.27, 0.27], [gx, gy, z(22.4), 0.21, 0.21]], bone="hand_r", caps=[False, False]),
            tube("butt", "bronze", [[gx, gy, z(BUTT), 0.06, 0.06], [gx, gy, z(BUTT + 1.7), 0.36, 0.36]], bone="hand_r", caps=[False, True]),
            tube("socket", "iron", [[gx, gy, z(21.2), 0.34, 0.34], [gx, gy, z(23.4), 0.2, 0.3]], bone="hand_r", caps=[True, False]),
            tube("point", "iron", [[gx, gy, z(22.9), 0.14, 0.24], [gx, gy, z(24.2), 0.13, 0.86], [gx, gy, z(POINT), 0.02, 0.04]], bone="hand_r", caps=[False, False]),
            tube("lug", "iron", [[gx, gy, z(21.9), 0.16, 1.15], [gx, gy, z(22.3), 0.12, 0.95]], bone="hand_r"),
            loft("cloak", "cloth", "chest", [0, 0, 0], [(12.6, 2.6, 3.5, 0.1), (17.5, 2.55, 3.5, 0.1), (21.5, 2.75, 3.3, 0.1), (24.0, 1.9, 3.5, 0.1)], dir=90, only=[0], two_sided=True, caps=[False, False]),
        ],
        "mats": {"wood": {"kind": "matte", "color": "wood"}, "iron": {"kind": "metal", "color": "iron"}, "cloth": {"kind": "matte", "color": "madder"}},
        "finish": {"wood": {"grain": 0.14, "streak": 4, "top": 0.04, "under": 0.2, "edge": 0}, "iron": {"grain": 0.12, "streak": 1, "edge": 0}, "cloth": {"grain": 0.16, "streak": 4, "top": 0.03, "under": 0.1, "edge": 0}},
        "colors": {"wood": "#4b3d2e", "wood_deep": "#251d17", "iron": "#5d5a55", "rust": "#64422c", "rust_deep": "#3a2519", "cloth_deep": "#2f1c1b"},
        "paint": [{"color": "wood_deep", "a": 0.7, "parts": ["shaft"], "spots": {"scale": 1.4, "min": 0.55, "seed": 6}},
                  {"color": "rust", "a": 0.75, "mats": ["iron"], "spots": {"scale": 1.2, "min": 0.5, "seed": 3}}, {"color": "rust_deep", "a": 0.7, "mats": ["iron"], "spots": {"scale": 0.6, "min": 0.62, "seed": 4}},
                  {"color": "cloth_deep", "a": 0.75, "parts": ["cloak"], "spots": {"scale": 1.8, "min": 0.46, "seed": 30, "stretch": [1.6, 0.35, 1]}}] + cloak,
        "coats": {
            "first": look("b", True, ["rib2_l", "pauldron_l"], ([-2.0, 20.0, 2.4], [2.2, 2.2, 2.4]), 6),
            "second": look("b", True, ["rib1_r", "rib4_l", "greave_l"], ([2.4, 21.8, 1.8], [2.2, 2.4, 2.4]), 10, GREEN, True, [cut(["cloak"], x=[0.4, 99]), cut(["brim"], x=[1.6, 9], spots={"scale": 0.9, "min": 0.4, "seed": 3})]),
            "third": look("", True, ["rib3_l", "pauldron_r"], ([0.6, 19.4, 2.4], [2.8, 1.6, 2.4]), 14, PALE, True, [cut(["cloak"], y=[0, 18.6]), cut(["lug"])]),
            "fourth": look("a", False, ["rib2_r", "greave_*", "pauldron_*"], ([-2.6, 21.0, -1.0], [2.0, 2.6, 2.6]), 18, DARK, True, [cut(["cloak"])]),
            "fifth": look("b", True, ["rib0_r", "greave_r", "brim"], ([2.0, 19.0, -2.0], [2.4, 2.2, 2.4]), 22, DARK, True, [cut(["cloak"], x=[-99, -1.0], y=[0, 21])]),
        },
        "stature": {"height": 1.94, "radius": 0.36, "length": 0.9, "clear": 0.0},
    }


# ---------------------------------------------------------------------------------------------------------------- poses
def unit(v):
    return v / max(1e-9, np.linalg.norm(v))


def rot(e):
    return pm.euler([math.radians(q) for q in e[:3]])


def eul(R, near):
    ex, ey, ez = math.asin(max(-1, min(1, -R[1, 2]))), math.atan2(R[0, 2], R[2, 2]), math.atan2(R[1, 0], R[1, 1])
    best = None
    for a in ((ex, ey, ez), (math.pi - ex, ey + math.pi, ez + math.pi)):
        d = [math.degrees(q) for q in a]
        d = [q - 360 * round((q - n) / 360) for q, n in zip(d, near)]
        c = sum(abs(q - n) for q, n in zip(d, near))
        if best is None or c < best[0]:
            best = (c, d)
    return best[1]


ORDER = ["body", "spine", "chest", "neck", "head", "jaw", "upper_arm_l", "lower_arm_l", "hand_l", "upper_arm_r", "lower_arm_r", "hand_r"]
PARENT = {"body": "", "spine": "body", "chest": "spine", "neck": "chest", "head": "neck", "jaw": "head", "upper_arm_l": "chest", "lower_arm_l": "upper_arm_l", "hand_l": "lower_arm_l",
          "upper_arm_r": "chest", "lower_arm_r": "upper_arm_r", "hand_r": "lower_arm_r"}
AT = {"body": V(0, 15.4, 0), "spine": V(0, 16.5, -0.9), "chest": V(0, 18.8, -0.8), "neck": V(0, 23.8, -0.55), "head": V(0, 25.8, -0.15), "jaw": V(0, 26.0, -0.2)}
for _s, _m in (("l", 1), ("r", -1)):
    for _b, _p in (("upper_arm_", SHOULDER), ("lower_arm_", ELBOW), ("hand_", WRIST)):
        AT[_b + _s] = V(*_p) * V(_m, 1, 1)
SHORT = []                                                           # what an arm could not reach: [(where, voxels)]


def basis(d, n):
    """The turn that takes an arm bone's own way (down) to `d` and its hinge (-x) to `n`."""
    n = unit(n - d * (n @ d))
    A = np.stack([-n, -d, np.cross(-n, -d)], 1)
    return A


def arm(side, S, chestR, G, hand, pole, wrist, tag):
    """World turns of upper arm, lower arm and hand so that the fist is at G. `hand`: a turn, or a way for the grip to run;
    `wrist`: which way the wrist lies from the fist (the elbow has a say in it too), so that no hand spins about its shaft."""
    m = 1 if side == "l" else -1
    grip = V(GRIP[0] * m, GRIP[1], GRIP[2]) - AT["hand_" + side]
    a, b = 5.0, 4.5
    pole = chestR @ pole
    y = unit(S - G)
    for _ in range(6):
        H = hand
        if hand.ndim == 1:
            z = unit(hand)
            yy = y * 0.3 + unit(wrist)
            yy = unit(yy - z * (yy @ z))
            H = np.stack([np.cross(yy, z), yy, z], 1)
        W = G - H @ grip
        to = W - S
        L = np.linalg.norm(to)
        r = min(L, (a + b) * 0.995)
        u = unit(to)
        ca = max(-1, min(1, (a * a + r * r - b * b) / (2 * a * r)))
        E = S + u * a * ca + unit(pole - u * (pole @ u)) * a * math.sqrt(1 - ca * ca)
        y = unit(E - G)
    if L > r + 0.05:
        SHORT.append((tag, side, round(L - r, 2)))
    W = S + u * r
    d1, d2 = unit(E - S), unit(W - E)
    n = np.cross(d1, d2)
    if np.linalg.norm(n) < 0.02:
        n = np.cross(pole, u) * -1
    n = unit(n)
    return basis(d1, n), basis(d2, n), H


def shield_basis(N, U):
    N = unit(N)
    U = unit(U - N * (U @ N))
    X = np.cross(U, N)
    return np.stack([U, -N, -X], 1)


def solve(q, tag=""):
    """q: a pose in words (REST has them all) -> {bone: (turn, origin)} in the model's frame."""
    W = {}
    R = rot(q["body"])
    W["body"] = (R, AT["body"] + V(*q["body"][3:6]))
    for b in ("spine", "chest", "neck", "head", "jaw"):
        pR, pp = W[PARENT[b]]
        W[b] = (pR @ rot(q[b]), pp + pR @ (AT[b] - AT[PARENT[b]]))
    cR, cp = W["chest"]
    turn, lift = (rot([0, q["body"][1], 0]), V(*q["body"][3:6]) * q["ride"]) if q["ride"] else (np.eye(3), V(0, 0, 0))
    RG, RD = turn @ V(*q["R"]) + lift, turn @ unit(V(*q["Rd"]))
    LG = turn @ V(*q["L"]) + lift
    LH = turn @ (shield_basis(V(*q["N"]), V(*q["U"])) if q["shield"] else V(*q["Ld"]))
    if q["on"] > 0:                                                  # the left hand on the shaft, `slide` before the right
        LG = LG * (1 - q["on"]) + (RG + RD * q["slide"]) * q["on"]
        LH = unit(LH * (1 - q["on"]) + RD * q["on"])
    for s, G, H, pole, wrist in (("r", RG, RD, q["Rp"], q["Rk"]), ("l", LG, LH, q["Lp"], q["Lk"])):
        S = cp + cR @ (AT["upper_arm_" + s] - AT["chest"])
        A, B, C = arm(s, S, cR, G, H, V(*pole), turn @ V(*wrist), tag)
        W["upper_arm_" + s] = (A, S)
        E = S + A @ (AT["lower_arm_" + s] - AT["upper_arm_" + s])
        W["lower_arm_" + s] = (B, E)
        W["hand_" + s] = (C, E + B @ (AT["hand_" + s] - AT["lower_arm_" + s]))
    return W


def local(W, near):
    out = {}
    for b in ORDER:
        p = PARENT[b]
        pR, pp, rest = (W[p][0], W[p][1], AT[b] - AT[p]) if p else (np.eye(3), V(0, 0, 0), AT[b])
        e = eul(pR.T @ W[b][0], near.get(b, (0, 0, 0)))
        near[b] = e
        o = pR.T @ (W[b][1] - pp) - rest
        v = [round(float(x), 2) for x in e] + ([round(float(x), 2) for x in o] if np.abs(o).max() > 0.006 else [])
        if any(abs(x) > 0.005 for x in v):
            out[b] = v
    return out


def blend(a, b, u):
    out = {}
    for k in a:
        out[k] = {f: tuple(x + (y - x) * u for x, y in zip(a[k][f], b[k][f])) for f in a[k]} if k == "feet" else (tuple(x + (y - x) * u for x, y in zip(a[k], b[k])) if isinstance(a[k], tuple) else
                                                                                                                a[k] + (b[k] - a[k]) * u if k != "shield" else a[k])
    return out


HOW = {"soft": lambda u: u * u * (3 - 2 * u), "in": lambda u: u * u, "out": lambda u: 1 - (1 - u) ** 2, "even": lambda u: u, "snap": lambda u: 1 - (1 - u) ** 3}
LEGS = ("leg_l", "leg_r")


def bones_keys(times, at, tag):
    """Where the three angles of a bone jump (it passes the pole of its own turning) the keys are set closer, so none is seen to spin."""
    for _ in range(5):
        keys = _keys(times, at, tag)
        wide = [(a["t"] + b["t"]) / 2 for a, b in zip(keys, keys[1:]) if any(abs(x - y) > 45 for q in set(a["pose"]) | set(b["pose"])
                                                                             for x, y in zip(a["pose"].get(q, [0, 0, 0])[:3], b["pose"].get(q, [0, 0, 0])[:3]))]
        if not wide:
            break
        times = sorted(list(times) + wide)
    return _keys(times, at, tag)


def _keys(times, at, tag):
    keys, near = [], {}
    for t in times:
        q = at(t)
        k = {"t": round(t, 5), "pose": local(solve(q, "%s %.2f" % (tag, t)), near)}
        ft = {f: [round(x, 2) for x in q["feet"][f]] for f in LEGS if any(abs(x) > 0.004 for x in q["feet"][f])}
        if ft:
            k["feet"] = ft
        keys.append(k)
    return keys


ONCE = 32                                                            # keys of a clip played once: at the very moments the crowd samples (CreatureLibrary.SAMPLES)


def played(base, rows, secs, tag, once=True, **kw):
    """rows: [(t, {what differs from `base`}, how it is reached)]."""
    n = ONCE
    ks = [(t, dict(base, **{k: (tuple(v) if isinstance(v, (list, tuple)) else dict(base["feet"], **v) if k == "feet" else v) for k, v in d.items()}), how) for t, d, how in rows]

    def at(t):
        for (t0, a, _), (t1, b, how) in zip(ks, ks[1:]):
            if t <= t1 + 1e-9:
                return blend(a, b, HOW[how](max(0, min(1, (t - t0) / (t1 - t0)))))
        return ks[-1][1]
    c = {"cycle_s": secs, "even": True, **kw}
    if once:
        c["once"] = True
    c["keys"] = bones_keys([i / (n - 1) for i in range(n)], at, tag)
    return c


def going(base, how, n, tag, **kw):
    """A clip that comes round: how(phase) -> what differs from `base`."""
    def at(t):
        d = how(t % 1.0)
        return dict(base, **{k: dict(base["feet"], **v) if k == "feet" else (tuple(v) if isinstance(v, (list, tuple)) else v) for k, v in d.items()})
    return dict({"even": True}, keys=bones_keys([i / (n - 1) for i in range(n)], at, tag), **kw)


FEET0 = {"leg_l": (0.0, 0.0, 0.0, 0.0), "leg_r": (0.0, 0.0, 0.0, 0.0)}
REST = {"body": (0,) * 6, "spine": (0, 0, 0), "chest": (-2, 0, 0), "neck": (0, 0, 0), "head": (2, 0, 0), "jaw": (3, 0, 0), "feet": FEET0, "ride": 0.0,
        "R": (-4.9, 14.6, 2.6), "Rd": (0, 1, -0.02), "Rp": (-0.5, -0.5, -1), "L": (4.6, 13.0, 0.6), "Ld": (0, 0.1, 1), "Lp": (0.5, -0.4, -1),
        "Rk": (-0.35, 0.45, -1), "Lk": (0.35, 0.45, -1), "N": (0, 0, 1), "U": (0, 1, 0), "shield": False, "on": 0.0, "slide": 9.0}
wave = lambda t, k=1, at=0.0: math.cos(math.tau * (k * t - at))      # noqa: E731


def add6(b, *d):
    return tuple(x + y for x, y in zip(b, d))


def tall(base, much, lean=0):
    """Straight down into the earth, all of him, `much` voxels."""
    return {"body": (lean, 0, 0, 0, -much, 0), "ride": 1.0, "feet": {f: (0, -much, 0, 0) for f in LEGS}}


def clips_of(role):
    sh = role == "shield"
    W = {}
    if sh:
        st = dict(REST, shield=True, L=(4.4, -S_BOT + 0.02, 2.7), N=(0.16, 0, 1), Lp=(0.8, -0.2, -0.8))
        mr = dict(st, L=(3.7, 17.4, 5.0), N=(0.12, 0, 1), U=(0, 1, 0), R=(-4.7, 16.2, 3.0))
        mr["body"] = (0, 0, 0, 0, -0.6, 0)
        fight = dict(st, L=(2.6, 18.0, 6.4), N=(-0.12, 0.05, 1), U=(0.06, 1, -0.1), R=(-4.8, 17.0, 0.6), Rd=(0.15, 0.35, 1), body=(3, -14, 0, 0, -1.3, 0.4), chest=(3, -8, 0), head=(-4, 18, 0),
                     feet={"leg_l": (0.3, 0, 2.6, 0), "leg_r": (-0.6, 0, -2.4, 0)})
        wind = {k: fight[k] for k in fight if fight[k] != st[k]}
        wind.update(R=(-5.2, 18.6, -4.0), Rd=(0.12, 0.05, 1), body=(0, -24, 0, 0, -1.8, -1.4), chest=(0, -16, 0), head=(-2, 34, 0), jaw=(14, 0, 0), Rp=(-0.9, 0.2, -0.6))
        land = dict(wind, R=(-1.4, 20.6, 11.0), Rd=(0.04, -0.06, 1), L=(4.6, 17.0, 5.6), N=(0.5, 0, 1), body=(9, 16, 0, 0, -2.4, 3.4), chest=(8, 14, 0), head=(-12, -24, 0), jaw=(4, 0, 0),
                    Rp=(-1, 0.1, 0.0), feet={"leg_l": (0.3, 0, 5.4, 0), "leg_r": (-0.6, 0.7, -3.4, 14)})
        wind2 = dict(wind, L=(2.6, 17.0, 3.6), N=(-0.2, 0.05, 1), U=(0, 1, -0.05), R=(-5.0, 15.4, 0.0), Rd=(0.1, 0.5, 1), body=(-3, 14, 0, 0, -2.4, -2.0), chest=(-4, 10, 0), head=(2, -20, 0), Rp=(-0.6, -0.5, -1))
        land2 = dict(wind2, L=(0.6, 19.6, 11.4), N=(-0.1, 0.26, 1), U=(0, 1, -0.26), R=(-5.6, 15.6, -1.0), body=(12, -20, 0, 0, -2.2, 4.4), chest=(8, -14, 0), head=(-14, 26, 0),
                     feet={"leg_l": (0.3, 0, 6.0, 0), "leg_r": (-0.6, 0.7, -3.0, 14)}, Lp=(1, 0, -0.2))
        br = dict(st, L=(1.6, 13.55, 7.4), N=(0, 0.2, 1), U=(0, 1, -0.2), R=(-4.6, 17.0, 0.2), Rd=(0.12, 0.25, 1), body=(9, -10, 0, 0, -5.4, 0.6), chest=(8, -6, 0), neck=(-6, 0, 0), head=(-10, 14, 0),
                  feet={"leg_l": (0.4, 0, 3.8, 0), "leg_r": (-0.6, 1.8, -5.4, 40)}, Lp=(1, -0.3, -0.4))
        run = dict(st, L=(3.0, 18.6, 6.4), N=(0.05, 0.1, 1), U=(0, 1, -0.1), R=(-5.2, 15.0, 1.0), Rd=(0.05, 0.55, 1))
        low = 34.0
        reelL, reelR, reelN = (6.4, 15.6, 3.2), (-7.2, 16.0, 1.0), (0.6, 0.35, 1)
    else:
        OUT = (-1, -0.2, -0.15)                                      # one side for the elbow through all his blows
        st = dict(REST, R=(-5.3, -BUTT + 0.02, 3.2), Rd=(0, 1, 0), L=(4.75, 12.95, 0.5))
        mr = dict(st, R=(-4.9, 18.8, 3.4), Rd=(0.0, 1, -0.05))
        mr["body"] = (0, 0, 0, 0, -0.6, 0)
        fight = dict(st, R=(-3.0, 16.4, -3.6), Rd=(0.10, 0.03, 1), Lk=(0.8, -0.6, -0.6), on=1.0, slide=9.0, body=(3, -30, 0, 0, -1.4, 0), chest=(2, -18, 0), head=(-4, 42, 0), Rp=OUT, Lp=(0.8, -0.8, 0),
                     feet={"leg_l": (0.3, 0, 3.0, 0), "leg_r": (-0.8, 0, -2.8, 0)})
        wind = {k: fight[k] for k in fight if fight[k] != st[k]}
        wind.update(R=(-3.0, 17.4, -6.4), Rd=(0.10, 0.0, 1), slide=11.0, body=(-2, -34, 0, 0, -2.2, -2.2), chest=(-2, -20, 0), head=(0, 48, 0), jaw=(14, 0, 0))
        land = dict(wind, R=(-1.8, 18.8, 6.6), Rd=(0.02, -0.02, 1), slide=5.6, body=(12, -14, 0, 0, -3.0, 4.2), chest=(8, -8, 0), head=(-16, 20, 0), jaw=(4, 0, 0),
                    feet={"leg_l": (0.3, 0, 6.4, 0), "leg_r": (-0.8, 0.8, -3.8, 16)})
        wind2 = dict(wind, Rk=(-1, 0.1, -0.3), R=(-3.6, 25.6, -3.6), Rd=(0.10, -0.16, 1), slide=8.6, body=(-4, -30, 0, 0, -1.0, -1.6), chest=(-6, -18, 0), head=(6, 42, 0), Rp=OUT, Lp=(1, -0.2, 0.1))
        land2 = dict(wind2, Rp=OUT, R=(-1.8, 23.0, 6.4), Rd=(0.03, -0.42, 1), slide=4.6, body=(15, -12, 0, 0, -2.6, 3.8), chest=(10, -8, 0), head=(-18, 18, 0), jaw=(4, 0, 0),
                     feet={"leg_l": (0.3, 0, 6.0, 0), "leg_r": (-0.8, 0.8, -3.6, 16)})
        br = dict(fight, Rk=(-1, 0.1, -0.3), R=(-3.4, 23.2, -2.6), Rd=(0.10, -0.1, 1), slide=8.4, body=(5, -28, 0, 0, -2.2, 0.6), chest=(4, -16, 0), head=(-6, 40, 0), Rp=OUT, Lp=(1, -0.4, 0),
                  feet={"leg_l": (0.3, 0, 3.8, 0), "leg_r": (-0.8, 0.5, -3.8, 10)})
        run = dict(st, R=(-4.4, 16.4, 0.6), Rd=(0.34, 0.75, 0.6), Lk=(0.8, -0.6, -0.6), on=1.0, slide=8.0, Lp=(0.8, -0.8, 0))
        low = 46.0
        reelL, reelR, reelN = (7.0, 17.0, 2.0), (-6.6, 18.4, 1.6), (0, 0, 1)
    d = lambda q: {k: q[k] for k in q if q[k] != st[k]}              # noqa: E731

    def stand(t):
        r = max(0.0, wave(t, 1, 0.55)) ** 8                          # once a round the wind goes through him: a rattle
        z = r * math.sin(math.tau * 9 * t)
        return {"body": (0, 0, 0.25 * wave(t), 0.1 * wave(t), 0, 0), "chest": (-2 + 0.5 * wave(t, 2, 0.3), z * 0.8, 0), "head": (2, 1.2 * wave(t, 1, 0.3) + z * 2.4, z * 1.6), "jaw": (3 + 3.5 * abs(z), 0, 0)}

    def march(t):
        s = wave(t)                                                  # 1: the left foot comes down
        q = {"body": (0, 3.0 * s, 0, 0, -0.75 - 0.3 * wave(t, 2, 0.02), 0), "chest": (-1.5, -5.0 * s, 0), "head": (2, 2.0 * s, 0), "jaw": (3 + 2.5 * max(0, wave(t, 2, 0.06)) ** 4, 0, 0)}
        b = 0.35 * wave(t, 2, 0.12)
        q["R"] = add6(mr["R"], 0, b, (0.0 if sh else 0.25) * s)
        q["L"] = add6(mr["L"], 0, b, 0) if sh else (4.7, 13.4 + 0.9 * abs(s), 0.6 - 3.6 * s)
        return q

    def running(t):
        s = wave(t)
        q = {"body": (9, 5 * s, 0, 0, -1.6 + 0.75 * wave(t, 2, 0.32), 0), "chest": (4, -8 * s, 0), "head": (-9, 3 * s, 0), "jaw": (8 + 4 * wave(t, 2), 0, 0)}
        b = 0.7 * wave(t, 2, 0.4)
        q["R"] = add6(run["R"], 0, b, (2.6 if sh else 0.7) * s)
        if sh:
            q["L"] = add6(run["L"], 0.3 * s, b, 0)
        return q
    m0 = dict(mr)
    once = lambda rows, secs, tag, **kw: played(st, rows, secs, role + " " + tag, **kw)      # noqa: E731
    hit = {"body": (-7, 9, 4, 0, -0.9, -1.8), "chest": (-10, 8, 4), "head": (-14, -14, 6), "jaw": (22, 0, 0), "feet": {"leg_r": (0, 0, -2.6, 0)},
           "L": add6(st["L"], 0.4, 1.4, -0.4), "R": add6(st["R"], -0.6, 0.8, -0.6)}
    r1 = {"body": (-10, 16, 7, 0.6, -2.0, -3.0), "chest": (-12, 10, 6), "head": (-18, -20, 10), "jaw": (26, 0, 0), "feet": {"leg_r": (-0.8, 0, -4.6, 0), "leg_l": (0.4, 0, 0.6, 0)}, "L": add6(reelL, 0, 0, -1), "R": reelR,
          "Rd": (-0.3, 1, 0.3)}
    r2 = {"body": (14, -10, -6, -0.6, -3.4, -1.2), "chest": (14, -8, -4), "head": (16, 10, -10), "jaw": (12, 0, 0), "feet": {"leg_r": (-0.8, 0, -3.4, 0), "leg_l": (0.4, 0, 1.6, 0)},
          "L": add6(st["L"], 0.4, 0.5, 1.6), "R": add6(st["R"], -0.6, -0.4, 1.8) if sh else add6(st["R"], -0.4, 0, 1.0), "Rd": (0.1, 1, 0.55) if sh else (0.03, 1, 0.1)}
    if sh:
        r1["N"], r1["U"] = reelN, (-0.2, 1, -0.3)
        r2["N"] = (0.2, -0.1, 1)
    knock = {"head": (-4, 0, 0), "jaw": (18, 0, 0), "chest": (1, 0, 0), "body": (0, 0, 0, 0, -0.4, 0)}
    up = {"head": (0, 0, 0), "L": add6(st["L"], 0, 2.6, 1.2)} if sh else {"head": (0, 0, 0), "R": add6(st["R"], 0, 2.8, 0)}
    W["stand"] = going(st, stand, 33, role + " stand", cycle_s=8.0)
    W["walk"] = going(m0, march, 17, role + " walk", stride=1.36, legs={"duty": 0.56, "lift": 2.0, "tuck": 24, "contact": {"leg_l": 0, "leg_r": 0.5}})
    W["run"] = going(run, running, 17, role + " run", stride=2.35, legs={"duty": 0.38, "lift": 3.0, "tuck": 44, "contact": {"leg_l": 0, "leg_r": 0.5}})
    W["notice"] = once([(0, {}, ""), (0.2, {"head": (0, 42, 0), "neck": (0, 12, 0)}, "snap"), (0.48, {"head": (0, 42, 0), "neck": (0, 12, 0)}, "even"), (0.66, up, "soft"), (0.78, knock, "in"), (1, {}, "soft")], 1.0, "notice")
    W["rear"] = once([(0, {}, ""), (0.5, d(fight), "soft"), (1, wind, "soft")], 0.6, "rear")
    W["strike"] = once([(0, wind, ""), (0.55, land, "in"), (0.68, land, "even"), (1, d(fight), "soft")], 0.4, "strike")
    W["rear2"] = once([(0, {}, ""), (0.5, d(fight), "soft"), (1, wind2, "soft")], 0.6, "rear2")
    W["strike2"] = once([(0, wind2, ""), (0.55, land2, "in"), (0.68, land2, "even")] + ([] if sh else [(0.86, dict(d(fight), R=(-2.6, 15.6, 3.4), slide=6.5), "soft")]) + [(1, d(fight), "soft")], 0.4, "strike2")
    W["hurt"] = once([(0, {}, ""), (0.35, hit, "snap"), (1, {}, "soft")], 0.3, "hurt")
    W["reel"] = once([(0, {}, ""), (0.2, r1, "snap"), (0.52, r2, "soft"), (0.72, dict(r2, head=(10, -14, 8)), "soft"), (1, {}, "soft")], 1.3, "reel")
    W["brace"] = going(br, lambda t: {"head": add6(br["head"], 0, 2.5 * wave(t), 0), "jaw": (4 + 3 * max(0, wave(t, 3)) ** 6, 0, 0), "R": add6(br["R"], 0, 0.15 * wave(t, 1, 0.2), 0.3 * wave(t))}, 13, role + " brace", cycle_s=3.6)
    # out of the ground: the empty or armed fist first, then the helmet, a knee, and up
    under = lambda y, f=None, lean=0, z=0, tip=0: {"body": (lean, 0, tip, 0, y, z), "feet": {q: (0, y if f is None else f, 0, 0) for q in LEGS}}      # noqa: E731
    if sh:
        hid = {"L": (5.0, -22.0, 3.0), "N": (0.5, 0.5, 1), "Rd": (0, -1, 0.1), "Rp": (-1, 0, -0.4), "Rk": (0, 0.1, -1)}
        rise = [(0, dict(under(-36, tip=-32), **hid, R=(-5.6, -2.6, 2.4)), ""), (0.1, dict(under(-29.5, tip=-34), **hid, R=(-6.0, 5.6, 2.2)), "out"), (0.2, dict(under(-29, tip=-34), **hid, R=(-6.6, 6.4, 3.4)), "soft"),
                (0.28, dict(under(-28.5, tip=-22), **hid, R=(-6.4, 1.5, 5.0)), "in"), (0.5, dict(under(-14, -16, 10), R=(-5.6, 1.5, 5.0), Rd=(0, -1, 0.1), Rp=(-1, 0.2, -0.6), L=(5.4, 0.0, 4.4), N=(0.6, 0.3, 1), head=(-14, 0, 0)), "soft"),
                (0.66, {"body": (24, 0, 0, 0, -9, 1.0), "feet": {"leg_l": (0.4, 0, 3.6, 0), "leg_r": (0, -4.5, -3.0, 20)}, "R": (-6.0, 3.6, 6.4), "Rd": (0, -1, 0.1), "Rp": (-1, 0.2, -0.6), "L": (5.0, 11.4, 6.4), "N": (0.3, 0.1, 1), "head": (-22, 0, 0)}, "soft"),
                (0.82, {"body": (14, 0, 0, 0, -4.4, 0.6), "feet": {"leg_l": (0.4, 0, 2.8, 0), "leg_r": (0, 0.5, -2.0, 10)}, "R": (-5.6, 12.0, 5.0), "Rd": (-1, 0.1, 0.25), "Rk": (0, 0.1, -1), "L": (4.8, 14.6, 5.4), "head": (-10, 0, 0)}, "soft"), (1, {}, "soft")]
    else:
        hid = {"R": (-4.6, -26.0, 1.0), "Rd": (0.1, 0.25, 1), "Ld": (-1, 0, 0.1), "Lp": (1, 0, -0.4)}
        rise = [(0, dict(under(-36, tip=32), **hid, L=(5.6, -2.6, 2.4), Lk=(0, -1, -0.2)), ""), (0.1, dict(under(-29.5, tip=34), **hid, L=(6.0, 5.6, 2.2), Lk=(0, -1, -0.2)), "out"), (0.2, dict(under(-29, tip=34), **hid, L=(6.6, 6.0, 3.6), Lk=(0, -1, -0.4)), "soft"),
                (0.28, dict(under(-28.5, tip=22), **hid, L=(6.4, 1.2, 5.2), Lk=(0, 0.25, -1)), "in"), (0.5, dict(under(-14, -16, 10), L=(5.8, 1.2, 5.0), Ld=(-1, 0, 0.1), Lk=(0, 0.4, -1), Lp=(1, 0.2, -0.6), R=(-5.6, -3.0, 4.0), Rd=(0.05, 0.75, 0.7), head=(-14, 0, 0)), "soft"),
                (0.66, {"body": (22, 0, 0, 0, -9, 1.0), "feet": {"leg_l": (0.4, 0, 3.6, 0), "leg_r": (0, -4.5, -3.0, 20)}, "L": (5.2, 7.4, 5.4), "Ld": (-1, 0, 0.6), "Lk": (0, 0.6, -1), "R": (-5.6, 10.6, 5.4), "Rd": (0.02, 1, 0.16), "head": (-20, 0, 0)}, "soft"),
                (0.82, {"body": (12, 0, 0, 0, -4.4, 0.6), "feet": {"leg_l": (0.4, 0, 2.8, 0), "leg_r": (0, 0.5, -2.0, 10)}, "R": (-5.4, 15.6, 4.6), "Rd": (0, 1, 0.05), "head": (-10, 0, 0)}, "soft"), (1, {}, "soft")]
    W["rise"] = once(rise, 2.6, "rise")
    bow = {"head": (22, 0, 0), "neck": (8, 0, 0), "jaw": (0, 0, 0)}
    W["sink"] = once([(0, {}, ""), (0.18, bow, "soft"), (1, dict(tall(st, low), **bow), "in")], 5.0, "sink")
    W["rest"] = going(st, lambda t: {"head": (20 + 0.8 * wave(t), 0, 1.5), "neck": (7, 0, 0), "chest": (1 + 0.5 * wave(t, 1, 0.2), 0, 0), "jaw": (1, 0, 0)}, 9, role + " rest", cycle_s=6.0)
    kneel = {"body": (12, 0, 0, 0, -6.6, 0), "chest": (10, 0, 0), "neck": (10, 0, 0), "head": (16, 0, 0), "feet": {"leg_l": (0.3, 0, 3.2, 0), "leg_r": (-0.4, 2.2, -4.4, 52)}}
    if sh:
        kneel.update(R=(-3.6, 9.6, 5.4), Rd=(0, -1, 0.05), Rp=(-1, 0, -0.4))
    else:
        kneel.update(R=(-4.6, 17.02, 6.0), L=(3.2, 8.4, 5.4), Lp=(1, 0, -0.4))
    W["feed"] = going(dict(st, **{k: (dict(FEET0, **v) if k == "feet" else v) for k, v in kneel.items()}), lambda t: {"head": (16 + 1.5 * wave(t), 3 * wave(t, 1, 0.3), 0)}, 9, role + " feed", cycle_s=6.0)
    return W, st


# ---------------------------------------------------------------------------------------------------------------- the fall
def slerp(A, B, u):
    """From turn A to turn B, u of the way."""
    D = A.T @ B
    a = math.acos(max(-1, min(1, (np.trace(D) - 1) / 2)))
    if a < 1e-5:
        return B
    ax = V(D[2, 1] - D[1, 2], D[0, 2] - D[2, 0], D[1, 0] - D[0, 1]) / (2 * math.sin(a)) if a < 3.13 else unit(V(1, 0.01, 0))
    return A @ pm.rot_axis(unit(ax), a * u)


PIECES = ["head", "upper_arm_r", "lower_arm_r", "hand_r", "upper_arm_l", "lower_arm_l", "hand_l", "chest", "body"]


def dead(spec, st, role, n=ONCE, secs=1.7):
    """From the top down: the skull rolls off, the arms let go what they hold, the ribs come down on the hips, the legs fold.
    Every piece falls as a stone does from when it is let go, and none goes into the floor (its own vertices are asked)."""
    me = pm.Mesh(spec)
    a = me.arrays()
    names, bk = [b[0] for b in me.bones], a["bk"][:, 0].astype(int)
    verts = {}
    for i, b in enumerate(names):
        q = b
        off = V(0, 0, 0)
        while q not in PIECES and q in PARENT:
            off = off + AT[q] - AT[PARENT[q]]
            q = PARENT[q]
        if q in PIECES and (bk == i).any():
            verts.setdefault(q, []).append(a["v"][bk == i] * 16.0 + off)
    verts = {q: np.concatenate(v) for q, v in verts.items()}
    W0 = solve(st, "dead")
    sh = role == "shield"
    # piece: let go at, down at, where it comes to lie (x, z), how it lies (its turn in the world)
    lies = {"head": (0.02, 0.36, (-6.6, 6.4), rot([12, 58, 74])), "upper_arm_r": (0.12, 0.44, (-7.4, -2.6), rot([-88, 34, 0])), "lower_arm_r": (0.10, 0.42, (-9.4, 3.0), rot([-88, -52, 0])),
            "hand_r": (0.08, 0.40, (-8.0, 8.4), rot([0, 118, 82])) if sh else (0.06, 0.52, (-6.8, 2.4), rot([2, 28, 80])),
            "upper_arm_l": (0.20, 0.50, (7.6, -3.6), rot([-88, -62, 0])), "lower_arm_l": (0.18, 0.50, (8.8, 2.0), rot([-88, 24, 0])),
            "hand_l": (0.16, 0.60, (5.2, 11.0), shield_basis(V(0.05, -1, 0.02), V(0.35, 0, 1))) if sh else (0.16, 0.46, (9.6, 6.0), rot([0, 40, 84])),
            "chest": (0.30, 0.66, (0.6, 2.6), rot([72, -26, 8])), "body": (0.42, 0.86, (1.6, -3.4), rot([0, -26, 84]))}
    feet1 = {"leg_l": V(-3.0, 4.4, 5.6), "leg_r": V(0.6, 7.4, -1.0)}
    T = secs
    G = 9.81 * 16                                                    # voxels / s^2
    keys, near = [], {}
    for k in range(n):
        t = k / (n - 1)
        W = {}
        ub = max(0, min(1, (t - 0.42) / 0.40))
        for b in PIECES:
            t0, t1, (x, z), R1 = lies[b]
            R0, p0 = W0[b]
            if b != "body" and PARENT[b] in W0:                       # till it is let go it goes with what carries it
                pass
            u = max(0, min(1, (t - t0) / (t1 - t0)))
            R = slerp(R0, R1, u * u * (3 - 2 * u))
            v = verts[b] @ R.T
            fl = -v[:, 1].min()
            if b == "body":                                          # the legs give: down on its knees, then over
                y = p0[1] + (fl - p0[1]) * HOW["in"](u)
            else:
                y = p0[1] - 0.5 * G * (max(0, t - t0) * T) ** 2
                if t > t1:
                    y = fl
            c = u * (2 - u) if b != "body" else u * u
            W[b] = (R, V(p0[0] + (x - p0[0]) * c, max(y, fl) if u > 0 else p0[1], p0[2] + (z - p0[2]) * c))
        for b in ("spine", "neck", "jaw"):
            q = PARENT[b]
            r = rot(st[b]) if ub == 0 else rot([x * (1 - ub) for x in st[b]])
            if q in W:
                W[b] = (W[q][0] @ r, W[q][1] + W[q][0] @ (AT[b] - AT[q]))
        key = {"t": round(t, 5), "attach": round(HOW["soft"](max(0, min(1, (t - 0.46) / 0.3))), 3), "pose": local(W, near)}
        uf = HOW["soft"](max(0, min(1, (t - 0.44) / 0.4)))
        key["feet"] = {f: [round(float(x), 2) for x in feet1[f] * uf] for f in LEGS}
        keys.append(key)
    return {"once": True, "cycle_s": secs, "even": True, "keys": keys}


ROLES = {"shield": shield, "spear": spear}


def files():
    fr = frame()
    out = {}
    for role, make in ROLES.items():
        o = make()
        W, st = clips_of(role)
        sp = pm.merge(json.loads(json.dumps(fr)), json.loads(json.dumps({k: v for k, v in o.items() if k != "paint"})))
        W["dead"] = dead(sp, st, role)
        o["clips"] = W
        if role == "shield":
            fr["clips"] = W
            fr["stature"] = o["stature"]
        o["falls"] = [[0.22, 0.3, 0.3], [0.5, 0.6, 0.2], [0.86, 0.8, 0.0]]
        out["outfits/host_%s.json" % role] = o
    out["skeleton_host.json"] = fr
    return out


def main():
    base = next((a[6:] for a in sys.argv if a.startswith("--out=")), "data/creatures")
    bad = 0
    for rel, d in files().items():
        path, text = os.path.join(ROOT, base, rel), dump(d)
        if "--check" in sys.argv:
            same = os.path.exists(path) and open(path, encoding="utf8", newline="").read().replace("\r\n", "\n") == text
            print(("same     " if same else "DIFFERS  ") + rel)
            bad += not same
        else:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf8", newline="\n") as f:
                f.write(text)
            print("wrote    %s  %d KB" % (rel, len(text) // 1024))
    far = {}
    for tag, side, by in SHORT:
        k = tag.rsplit(" ", 1)[0] + " " + side
        far[k] = max(far.get(k, 0), by)
    if far:
        print("arm too short (voxels):", far)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
