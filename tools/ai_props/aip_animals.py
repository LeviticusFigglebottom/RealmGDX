"""The valley's animals as voxel sculpts: red deer hind and stag, wolf, boar, fox, mule (bare and packed), rabbit,
songbird and crow. Each is a handful of pose frames the game swaps (stand, walk_a, walk_b, ...).

Animals face +z, stand on y = 0 and are mirror-symmetric about the middle of the x = 0 column (odd widths, so a
nose or a spine is one voxel wide). Scale: 1 voxel = 1/16 m, against a 26-voxel person."""
import math

from aip_quadruped import gait, gallop, quadruped
from aip_sculpt import Sculpt

# ------------------------------------------------------------------ palettes (sRGB hex): muted, worn, natural

FUR_HIND = {"coat": ("#7f5838", "MATTE"), "back": ("#654429", "MATTE"), "belly": ("#b7a17c", "MATTE"),
            "rump": ("#c9b792", "MATTE"), "leg": ("#5e4430", "MATTE"), "hoof": ("#2a211c", "STONE"),
            "nose": ("#1e1816", "MATTE"), "eye": ("#14100e", "MATTE"), "ear": ("#a58a69", "MATTE"),
            "tail": ("#3d2b1d", "MATTE")}
FUR_STAG = dict(FUR_HIND, coat=("#724a2c", "MATTE"), back=("#57371f", "MATTE"), mane=("#46301f", "MATTE"),
                antler=("#b3a082", "STONE"), antler_d=("#857155", "STONE"))
FUR_WOLF = {"coat": ("#3c3b3f", "MATTE"), "back": ("#242327", "MATTE"), "belly": ("#5c5955", "MATTE"),
            "ruff": ("#4b4a4c", "MATTE"), "leg": ("#333235", "MATTE"), "hoof": ("#1b1a1c", "MATTE"),
            "nose": ("#111113", "MATTE"), "eye": ("#c9a03c", "MATTE", True), "ear": ("#1d1c1f", "MATTE"),
            "cheek": ("#77736b", "MATTE"), "tooth": ("#d6d0bf", "STONE"), "mouth": ("#3a1c1a", "MATTE")}
FUR_BOAR = {"coat": ("#40352d", "MATTE"), "back": ("#231c18", "MATTE"), "belly": ("#51443a", "MATTE"),
            "leg": ("#211a16", "MATTE"), "hoof": ("#151110", "STONE"), "nose": ("#6a5049", "MATTE"),
            "eye": ("#0e0c0b", "MATTE"), "ear": ("#5d4a3d", "MATTE"), "tusk": ("#d8d0ba", "STONE"),
            "snout": ("#352b25", "MATTE")}
FUR_FOX = {"coat": ("#8f5731", "MATTE"), "back": ("#734326", "MATTE"), "belly": ("#cfc5b1", "MATTE"),
           "leg": ("#2d211b", "MATTE"), "nose": ("#171312", "MATTE"),
           "eye": ("#16120f", "MATTE"), "ear": ("#3b271c", "MATTE"), "tip": ("#dcd4c2", "MATTE")}
FUR_MULE = {"coat": ("#6b5646", "MATTE"), "back": ("#503f32", "MATTE"), "belly": ("#9a8b77", "MATTE"),
            "leg": ("#3f3229", "MATTE"), "hoof": ("#1e1815", "STONE"), "nose": ("#2c2521", "MATTE"),
            "muzzle": ("#b1a48f", "MATTE"), "eye": ("#14100e", "MATTE"), "ear": ("#4a3a2e", "MATTE"),
            "mane": ("#2a211b", "MATTE"),
            "leather": ("#553824", "WOOD"), "leather_d": ("#3c2718", "WOOD"), "canvas": ("#b3a380", "CLOTH"),
            "canvas_d": ("#968663", "CLOTH"), "rope": ("#a8956c", "CLOTH"), "iron": ("#3a3c40", "METAL"),
            "blanket": ("#6d3a30", "CLOTH"), "blanket_d": ("#54292a", "CLOTH")}
FUR_RABBIT = {"coat": ("#85745f", "MATTE"), "back": ("#6a5b49", "MATTE"), "belly": ("#c0b49f", "MATTE"),
              "ear": ("#a48f7c", "MATTE"), "eye": ("#16120f", "MATTE"), "tail": ("#e4ded0", "MATTE"),
              "nose": ("#8a6a62", "MATTE")}
FEATHER_SONG = {"back": ("#5d5343", "MATTE"), "wing": ("#463e33", "MATTE"), "breast": ("#a1603b", "MATTE"),
                "belly": ("#c9bda6", "MATTE"), "beak": ("#3b3129", "STONE"), "eye": ("#0e0c0b", "MATTE"),
                "foot": ("#4d3c2e", "MATTE")}
FEATHER_CROW = {"back": ("#1f2025", "MATTE"), "wing": ("#14151a", "MATTE"), "sheen": ("#2a2e3a", "MATTE"),
                "beak": ("#2f2f33", "STONE"), "eye": ("#77777c", "MATTE"), "foot": ("#28282b", "MATTE")}

# ------------------------------------------------------------------ species (voxels, standing square)

HIND = {
    "torso": [(-9.4, 15.8, 2.0, 2.6), (-6.5, 15.8, 3.2, 3.8), (-2.0, 15.7, 3.0, 3.3), (3.0, 15.2, 3.3, 4.0), (6.5, 15.3, 3.0, 3.9), (8.4, 15.9, 2.1, 2.9)],
    "muscles": [(-6.3, 14.8, 2.0, 1.5, 2.8, 2.6, "coat")],
    "tail_from": (-10.4, 17.2), "tail": -70, "tail_len": 2.4, "tail_r": (0.7, 0.8), "tail_mat": "tail", "tail_flag": "rump",
    "rump": (-9.4, 15.6),
    "front": {"hip": (6.5, 13.6), "x": 2, "chain": [(0, 0, 3, 2), (0.2, -3.0, 2, 1), (0.5, -6.6, 2, 1), (0.3, -7.8, 1, 1), (0.2, -12.0, 1, 1), (0.6, -13.1, 2, 1)],
              "bend": [0, 0.3, 1.0, 1.0, 0.25, 0], "mats": ["coat", "coat", "leg", "leg", "leg"]},
    "hind": {"hip": (-6.5, 14.6), "x": 2, "chain": [(0, 0, 4, 2), (1.2, -4.0, 3, 1), (-1.4, -7.6, 2, 1), (-1.2, -8.8, 1, 1), (-0.9, -13.0, 1, 1), (-0.5, -14.1, 2, 1)],
             "bend": [0, 1.0, -1.0, -1.0, -0.2, 0], "mats": ["coat", "coat", "leg", "leg", "leg"]},
    "neck_from": (7.6, 16.6), "neck": 57, "neck_len": 8.4, "neck_r0": (2.0, 2.8), "neck_r1": (1.4, 1.8),
    "head": -22, "skull": (1.5, 1.8), "skull_long": 1.2, "muzzle": (4.4, 1.2, 1.0), "muzzle_low": 0.25, "muzzle_drop": 0.2,
    "chin": "belly", "chin_at": 0.2, "chin_from": 1.2, "eye": (0.9, 0.5), "nose_len": 1.0, "nose_w": 1,
    "ears": [[(-1.2, 0.8, 1.0), (-1.6, 1.8, 2.0), (-1.9, 3.8, 2.6)], [(-1.9, 1.8, 2.0), (-2.2, 3.0, 2.4)]],
    "ears_back": [[(-1.2, 0.8, 1.0), (-2.6, 1.4, 1.8), (-4.4, 1.8, 2.0)], [(-2.6, 0.7, 1.8), (-3.6, 0.9, 2.0)]],
}

STAG = dict(
    HIND,
    torso=[(-10.6, 17.6, 2.1, 2.8), (-7.4, 17.6, 3.3, 4.1), (-2.4, 17.5, 3.1, 3.7), (3.4, 17.0, 3.5, 4.6), (7.4, 17.2, 3.3, 4.6), (9.6, 17.9, 2.4, 3.5)],
    muscles=[(-7.2, 16.4, 2.0, 1.6, 3.0, 2.8, "coat"), (7.0, 16.2, 2.0, 1.5, 2.8, 2.4, "coat")],
    tail_from=(-11.6, 19.2), rump=(-10.6, 17.4),
    front={"hip": (7.4, 15.2), "x": 2, "chain": [(0, 0, 4, 2), (0.2, -3.4, 3, 2), (0.5, -7.4, 2, 1), (0.3, -8.8, 2, 1), (0.2, -13.4, 1, 1), (0.6, -14.7, 2, 1)],
           "bend": [0, 0.3, 1.0, 1.0, 0.25, 0], "mats": ["coat", "coat", "leg", "leg", "leg"]},
    hind={"hip": (-7.4, 16.2), "x": 2, "chain": [(0, 0, 5, 2), (1.3, -4.4, 3, 2), (-1.6, -8.4, 2, 1), (-1.3, -9.8, 2, 1), (-1.0, -14.4, 1, 1), (-0.5, -15.7, 2, 1)],
          "bend": [0, 1.0, -1.0, -1.0, -0.2, 0], "mats": ["coat", "coat", "leg", "leg", "leg"]},
    neck_from=(8.4, 18.4), neck=60, neck_len=8.6, neck_r0=(2.7, 3.9), neck_r1=(1.8, 2.4), neck_mane=True,
    skull=(1.5, 2.0), muzzle=(5.0, 1.2, 1.1),
    ears=[[(-1.6, 0.6, 1.0), (-2.4, 1.2, 2.2), (-3.2, 2.2, 3.4)], [(-2.4, 0.6, 2.0), (-3.0, 1.4, 3.0)]],
    antlers=[
        ("antler_d", [(-0.9, 1.2, 0.9), (-1.6, 3.4, 2.0)]),
        ("antler", [(-1.6, 3.4, 2.0), (-3.0, 6.6, 3.6), (-3.4, 9.6, 4.6), (-2.4, 12.2, 4.4), (-0.8, 14.0, 3.6)]),
        ("antler", [(-1.2, 2.4, 1.5), (1.4, 3.0, 1.9), (2.6, 4.6, 2.1)]),
        ("antler", [(-2.8, 6.2, 3.4), (-0.6, 7.0, 4.6), (0.4, 8.8, 5.0)]),
        ("antler", [(-3.3, 9.8, 4.6), (-4.8, 12.0, 5.6)]),
        ("antler", [(-2.4, 12.2, 4.4), (-3.0, 14.4, 3.2)]),
    ],
)

WOLF = {
    "torso": [(-8.2, 11.6, 1.8, 2.2), (-6.0, 11.6, 2.5, 2.9), (-1.5, 11.5, 2.3, 2.6), (3.0, 11.0, 2.7, 3.4), (6.2, 11.2, 2.7, 3.5), (7.8, 11.8, 2.0, 2.7)],
    "muscles": [(-5.8, 11.0, 1.6, 1.3, 2.3, 2.2, "coat")],
    "back_at": 0.35, "belly_at": -0.6,
    "tail_from": (-8.6, 12.0), "tail": -62, "tail_len": 8.6, "tail_r": (1.1, 1.5), "tail_mat": "back",
    "front": {"hip": (5.8, 9.2), "x": 2, "chain": [(0, 0, 3, 2), (0.2, -4.2, 2, 1), (0.0, -7.6, 2, 1), (0.5, -8.7, 3, 1)],
              "bend": [0, 1.0, 0.5, 0], "mats": ["coat", "leg", "leg"]},
    "hind": {"hip": (-6.0, 10.4), "x": 2, "chain": [(0, 0, 4, 2), (1.3, -3.6, 3, 1), (-1.6, -6.6, 2, 1), (-1.2, -8.8, 2, 1), (-0.6, -9.9, 3, 1)],
             "bend": [0, 1.0, -1.0, -0.4, 0], "mats": ["coat", "coat", "leg", "leg"]},
    "neck_from": (6.6, 12.0), "neck": 20, "neck_len": 4.8, "neck_r0": (2.4, 3.0), "neck_r1": (1.9, 2.3),
    "head": -6, "skull": (1.6, 2.0), "skull_long": 1.1, "muzzle": (5.4, 1.0, 0.95), "muzzle_low": 0.35,
    "cheek": "cheek", "cheek_to": 3.0, "chin": "belly", "chin_at": 0.3, "chin_from": 1.5, "eye": (1.1, 0.7), "nose_len": 1.0, "nose_w": 0,
    "ears": [[(-1.0, 1.2, 1.0), (-1.2, 3.8, 1.2)], [(-1.9, 1.2, 1.0), (-1.7, 2.8, 1.1)]],
    "ears_back": [[(-1.0, 1.2, 1.0), (-3.4, 2.2, 1.2)], [(-1.4, 0.6, 1.0), (-2.8, 1.4, 1.2)]],
}

BOAR = {
    "torso": [(-9.4, 9.8, 1.9, 2.5), (-6.6, 10.0, 3.0, 3.6), (-2.0, 10.6, 3.3, 4.2), (3.0, 11.6, 3.6, 5.0), (7.0, 12.2, 3.6, 5.3), (9.2, 11.6, 3.2, 4.6)],
    "power": 2.6, "back_at": 0.3, "belly_at": -0.7,
    "tail_from": (-10.4, 11.4), "tail": -78, "tail_len": 4.0, "tail_thin": True, "tail_tuft": "back", "tail_mat": "coat",
    "ridge": (-6.0, 9.0, 2),
    "front": {"hip": (6.0, 8.0), "x": 3, "chain": [(0, 0, 3, 2), (0.1, -4.0, 2, 2), (0.0, -6.4, 2, 2), (0.3, -7.5, 2, 2)],
              "bend": [0, 1.0, 0.6, 0], "mats": ["coat", "leg", "leg"], "hoof_rows": 2},
    "hind": {"hip": (-6.2, 8.6), "x": 3, "chain": [(0, 0, 4, 2), (1.0, -3.0, 3, 2), (-1.0, -5.6, 2, 2), (-0.8, -7.0, 2, 2), (-0.5, -8.1, 2, 2)],
             "bend": [0, 1.0, -1.0, -0.4, 0], "mats": ["coat", "coat", "leg", "leg"], "hoof_rows": 2},
    "neck_from": (9.0, 11.6), "neck": -14, "neck_len": 3.0, "neck_r0": (3.1, 4.6), "neck_r1": (2.7, 3.8),
    "head": -22, "skull": (2.6, 3.4), "skull_long": 1.15, "muzzle": (4.6, 1.5, 2.1), "muzzle_low": 0.3, "muzzle_mat": "snout",
    "disc": True, "eye": (0.8, 1.2), "tusks": [(3.0, -2.1)],
    "ears": [[(-0.6, 2.6, 2.0), (-0.4, 5.2, 2.8)], [(-1.5, 2.6, 2.0), (-1.6, 4.4, 2.8)], [(-0.6, 2.6, 2.0), (-1.5, 2.6, 2.0)]],
}

FOX = {
    "torso": [(-4.8, 5.4, 1.0, 1.3), (-3.2, 5.4, 1.5, 1.8), (0.0, 5.3, 1.4, 1.6), (2.6, 5.2, 1.5, 1.9), (4.2, 5.5, 1.2, 1.6)],
    "back_at": 0.45, "belly_at": -0.5, "torso_rz": 1.5,
    "tail_from": (-5.2, 5.8), "tail": -16, "tail_len": 7.6, "tail_r": (1.3, 1.6), "tail_mat": "coat", "tail_tip": "tip", "tail_tip_frac": 0.74,
    "front": {"hip": (3.4, 4.5), "x": 1, "chain": [(0, 0, 2, 1), (0.1, -2.0, 1, 1), (0.1, -3.4, 1, 1), (0.4, -4.0, 2, 1)],
              "bend": [0, 1.0, 0.5, 0], "mats": ["coat", "leg", "leg"], "hoof_rows": 0},
    "hind": {"hip": (-3.4, 5.0), "x": 1, "chain": [(0, 0, 2, 1), (0.7, -1.8, 2, 1), (-0.8, -3.2, 1, 1), (-0.5, -4.0, 1, 1), (-0.2, -4.5, 2, 1)],
             "bend": [0, 1.0, -1.0, -0.4, 0], "mats": ["coat", "coat", "leg", "leg"], "hoof_rows": 0},
    "neck_from": (3.8, 6.0), "neck": 38, "neck_len": 2.6, "neck_r0": (1.4, 1.7), "neck_r1": (1.2, 1.4),
    "head": -8, "skull": (1.5, 1.5), "muzzle": (3.4, 0.6, 0.6), "muzzle_low": 0.3,
    "cheek": "belly", "cheek_to": 2.0, "chin": "belly", "chin_at": 0.1, "chin_from": 0.4, "eye": (0.6, 0.4), "nose_len": 1.0, "nose_w": 0, "nose_rows": 2.0,
    "ears": [[(-0.6, 0.8, 1.0), (-0.8, 3.4, 1.2)], [(-1.4, 0.8, 1.0), (-1.3, 2.4, 1.0)]],
    "ears_back": [[(-0.6, 0.8, 1.0), (-2.6, 1.8, 1.2)]],
}

MULE = {
    "torso": [(-11.6, 19.0, 2.2, 3.0), (-8.6, 19.2, 3.4, 4.4), (-3.0, 18.8, 3.5, 4.4), (3.0, 18.4, 3.6, 4.9), (8.0, 18.6, 3.5, 4.9), (10.6, 19.4, 2.5, 3.7)],
    "muscles": [(-8.4, 17.2, 2.2, 1.7, 3.4, 3.0, "coat"), (8.0, 17.0, 2.2, 1.6, 3.0, 2.6, "coat")],
    "halter": [(4.2, 5.2), (-1.4, -0.4)],
    "power": 2.3, "back_at": 0.62, "belly_at": -0.62,
    "tail_from": (-12.4, 20.6), "tail": -84, "tail_len": 9.0, "tail_thin": True, "tail_tuft": "mane", "tail_mat": "mane",
    "front": {"hip": (8.0, 15.8), "x": 3, "chain": [(0, 0, 4, 2), (0.2, -5.0, 3, 2), (0.3, -8.2, 3, 2), (0.2, -9.6, 2, 2), (0.2, -13.8, 2, 2), (0.6, -15.3, 3, 2)],
              "bend": [0, 0.3, 1.0, 1.0, 0.25, 0], "mats": ["coat", "coat", "leg", "leg", "leg"], "hoof_rows": 2},
    "hind": {"hip": (-8.4, 17.0), "x": 3, "chain": [(0, 0, 5, 2), (1.6, -5.0, 4, 2), (-1.8, -9.4, 3, 2), (-1.5, -10.8, 2, 2), (-1.0, -15.2, 2, 2), (-0.5, -16.5, 3, 2)],
             "bend": [0, 1.0, -1.0, -1.0, -0.2, 0], "mats": ["coat", "coat", "leg", "leg", "leg"], "hoof_rows": 2},
    "neck_from": (9.4, 20.2), "neck": 43, "neck_len": 9.4, "neck_r0": (2.6, 3.9), "neck_r1": (1.9, 2.7), "crest": 1.0,
    "head": -40, "skull": (1.9, 2.6), "skull_long": 1.15, "muzzle": (7.4, 1.5, 1.7), "muzzle_low": 0.15,
    "muzzle_tip": "muzzle", "muzzle_tip_len": 2.6, "eye": (0.8, 1.0), "nose_len": 1.0, "nose_w": 1,
    "ears": [[(-1.6, 1.6, 1.2), (-2.6, 6.6, 2.0)], [(-2.5, 1.8, 1.2), (-3.2, 5.2, 1.8)]],
}


def _frames(pal, sp, frames):
    return {name: quadruped(pal, sp, pose) for name, pose in frames.items()}


def hind():
    wa, wb = gait(3)
    ra, rb = gallop(6)
    return _frames(FUR_HIND, HIND, {
        "stand": {}, "walk_a": wa, "walk_b": wb,
        "graze": {"neck": -50, "head": -64, "neck_stretch": 1.1, "feet": [(2, 0), (-1, 0), (0, 0), (0, 0)]},
        "run_a": dict(ra, neck=40, head=-10, flag=True, tail=60, ears="back"),
        "run_b": dict(rb, neck=44, head=-14, flag=True, tail=60, ears="back")})


def stag():
    wa, wb = gait(3)
    ra, rb = gallop(6.5)
    return _frames(FUR_STAG, STAG, {
        "stand": {}, "walk_a": wa, "walk_b": wb,
        "graze": {"neck": -46, "head": -58, "neck_stretch": 1.1, "feet": [(2, 0), (-1, 0), (0, 0), (0, 0)]},
        "run_a": dict(ra, neck=44, head=-6, flag=True, tail=60),
        "run_b": dict(rb, neck=48, head=-10, flag=True, tail=60)})


def wolf():
    wa, wb = gait(2.5)
    ra, rb = gallop(4.5, 1)
    return _frames(FUR_WOLF, WOLF, {
        "stand": {}, "walk_a": wa, "walk_b": wb,
        "run_a": dict(ra, ears="back", tail=-20, neck=12), "run_b": dict(rb, ears="back", tail=-30, neck=12),
        "crouch": {"crouch": 3.2, "pitch": -4, "neck": 2, "head": -4, "ears": "back", "tail": -28, "jaw": True,
                   "feet": [(1.5, 0), (0.5, 0), (-1.0, 0), (0.5, 0)]},
        "lunge": {"pitch": 14, "neck": 16, "head": 8, "jaw": True, "ears": "back", "tail": -5, "air": 2,
                  "feet": [(5.5, 6), (4.0, 5), (-4.5, 0), (-3.5, 1)]},
        "howl": {"neck": 64, "head": 60, "jaw": True, "tail": -74, "ears": "back", "feet": [(-1.0, 0), (-0.5, 0), (0, 0), (0.5, 0)]}})


def boar():
    wa, wb = gait(2)
    ra, rb = gallop(3.5, 1)
    return _frames(FUR_BOAR, BOAR, {
        "stand": {}, "walk_a": wa, "walk_b": wb,
        "root": {"neck": -34, "head": -52, "pitch": -4, "feet": [(1, 0), (-1, 0), (0, 0), (0, 0)]},
        "run_a": dict(ra, tail=40), "run_b": dict(rb, tail=40)})


def fox():
    wa, wb = gait(1.5)
    ra, rb = gallop(3.2, 1)
    return _frames(FUR_FOX, FOX, {
        "stand": {}, "walk_a": wa, "walk_b": wb,
        "run_a": dict(ra, tail=4, ears="back"), "run_b": dict(rb, tail=-8, ears="back"),
        "sit": {"pitch": 46, "crouch": 3.4, "neck": 74, "head": -4, "tail": 10, "front_len": 1.6,
                "feet": [(-1.6, 0), (-1.6, 0), (2.2, 0), (2.2, 0)]}})


def mule(pack=False):
    wa, wb = gait(3.5)
    frames = {"stand": {}, "walk_a": wa, "walk_b": wb}
    if not pack:
        frames["graze"] = {"neck": -44, "head": -66, "neck_stretch": 1.1, "feet": [(2, 0), (-1, 0), (0, 0), (0, 0)]}
    out = _frames(FUR_MULE, MULE, frames)
    if pack:
        for s in out.values():
            add_pack(s)
    return out


def _drape(s, z0, z1, y_min, mat, body):
    """A one-voxel layer of `mat` over the top and sides of the body between z0 and z1, down to y_min."""
    for z in range(z0, z1 + 1):
        col = [k for k in body if k[2] == z and k[1] >= y_min]
        for (x, y, _) in col:
            for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0)):
                nb = (x + d[0], y + d[1], z)
                if nb not in body:
                    s.cells[nb] = mat


def add_pack(s):
    """A pack mule's load: a blanket, a girthed sawbuck saddle, a canvas pannier each side, a roll on top."""
    body = {k for k, m in s.cells.items() if m in ("coat", "back", "belly")}
    top = max(k[1] for k in body if k[2] == 0)
    _drape(s, -6, 7, top - 4, "blanket", body)
    for z in (1, 2):                                                  # girth, all the way round
        ring = {k for k in body if k[2] == z}
        for (x, y, _) in ring:
            for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0)):
                nb = (x + d[0], y + d[1], z)
                if nb not in body:
                    s.cells[nb] = "leather"
    for z in (-4, 5):                                                 # the sawbuck's crossed trees
        for i in range(-4, 5):
            s.put(i, top + 2 + abs(i) // 2 - (1 if abs(i) > 3 else 0), z, "leather_d")
            s.put(i, top + 2, z, "leather_d")
    for side in (1, -1):                                              # panniers
        xa, xb = sorted((side * 5, side * 8))
        s.rounded(xa, top - 8, -6, xb, top, 7, "canvas", 1)
        s.box(xa, top, -5, xb, top, 6, "canvas_d")                    # the flap
        s.box(side * 8, top - 3, -5, side * 8, top - 1, 6, "canvas_d")
        for z in (-3, 4):
            s.box(xa, top - 7, z, xb, top + 1, z, "rope")
            s.box(side * 4, top + 1, z, side * 5, top + 1, z, "rope")
        s.put(side * 8, top - 2, 0, "leather_d")                      # buckle
    s.rounded(-4, top + 2, -6, 4, top + 5, 7, "canvas_d", 2)          # the roll across the top
    s.box(-3, top + 5, -5, 3, top + 5, 6, "canvas")
    for z in (-3, 4):
        s.box(-4, top + 2, z, 4, top + 5, z, "rope")
    s.box(-2, top + 3, 8, 2, top + 4, 8, "blanket")                   # a folded cloak pushed under the ties
    return s


# ------------------------------------------------------------------ rabbit

def rabbit():
    out = {}

    def base(pal=FUR_RABBIT):
        return Sculpt(pal, cx=0.5)

    def fur(nx, ny, nz):
        return "back" if ny > 0.35 and abs(nx) < 0.8 else ("belly" if ny < -0.55 else "coat")

    def head(s, c, ears, ear_len=4):
        s.blob((0.5, c[1], c[0]), (1.6, 1.6, 1.9), fur, 2.4)
        z = int(math.floor(c[0]))
        y = int(math.floor(c[1]))
        s.put(0, y - 1, z + 2, "nose")
        hit = s.skin(0, y, z, (1, 0, 0))                              # eyes on the sides, a row behind the cheek
        if hit:
            s.put(hit[0], hit[1], hit[2], "eye")
            s.put(-hit[0], hit[1], hit[2], "eye")
        for side in (1, -1):
            if ears == "up":
                s.polyline([(0.5 + side, c[1] + 1.0, c[0] - 0.6), (0.5 + side, c[1] + 1.2 + ear_len, c[0] - 1.2)], "ear")
            else:
                s.polyline([(0.5 + side, c[1] + 1.2, c[0] - 0.6), (0.5 + side, c[1] + 1.6, c[0] - 1.0 - ear_len)], "ear")

    s = base()                                                        # sit: a loaf, ears up
    s.blob((0.5, 2.3, -0.6), (1.6, 2.5, 3.3), fur, 2.5)
    for side in (1, -1):
        s.box(side * 2, 0, -3, side * 2, 2, -1, "coat")               # haunches
        s.put(side * 2, 0, 0, "coat")                                 # hind feet
        s.box(side, 0, 1, side, 1, 2, "coat")                         # forepaws
        s.put(side, 0, 3, "coat")
    s.box(-1, 1, -5, 1, 2, -5, "tail")
    s.put(0, 3, -5, "tail")
    head(s, (2.4, 4.6), "up")
    out["sit"] = s

    s = base()                                                        # alert: up on the haunches
    s.blob((0.5, 3.6, -1.0), (1.6, 3.9, 2.3), fur, 2.5)
    for side in (1, -1):
        s.box(side * 2, 0, -3, side * 2, 2, -1, "coat")
        s.put(side * 2, 0, 0, "coat")
        s.box(side, 4, 1, side, 5, 1, "coat")                         # forepaws held to the chest
    s.box(-1, 1, -4, 1, 2, -4, "tail")
    s.recolor("belly", lambda x, y, z, m: z >= 0 and 1 <= y <= 6 and abs(x) <= 1, only=("coat",))
    head(s, (0.4, 8.2), "up")
    out["alert"] = s

    s = base()                                                        # hop: stretched out and off the ground
    s.sweep([(-3.4, 3.4, 1.5, 1.7), (0.0, 4.2, 1.6, 2.0), (3.0, 4.4, 1.5, 1.7)], fur, 2.4)
    for side in (1, -1):
        s.polyline([(0.5 + side * 2, 3.0, -2.6), (0.5 + side * 2, 2.0, -5.0), (0.5 + side * 2, 1.2, -7.4)], "coat")
        s.box(side * 2, 2, -3, side * 2, 4, -2, "coat")
        s.polyline([(0.5 + side, 3.0, 3.0), (0.5 + side, 1.6, 5.4)], "coat")
    s.box(-1, 4, -6, 1, 5, -6, "tail")
    s.put(0, 4, -5, "tail")
    head(s, (4.6, 5.4), "back", 3)
    s.meta["stance"] = "air"
    out["hop"] = s

    s = base()                                                        # hop_b: gathered, forefeet down, back arched
    s.sweep([(-2.6, 2.6, 1.5, 1.8), (-0.6, 4.0, 1.6, 2.3), (2.2, 3.0, 1.5, 1.8)], fur, 2.4)
    for side in (1, -1):
        s.box(side * 2, 0, -2, side * 2, 3, 0, "coat")                # hind legs drawn up under the body
        s.box(side * 2, 0, 1, side * 2, 0, 2, "coat")
        s.box(side, 0, 3, side, 1, 3, "coat")
    s.box(-1, 2, -5, 1, 3, -5, "tail")
    s.put(0, 2, -4, "tail")
    head(s, (3.8, 3.4), "back", 3)
    out["hop_b"] = s
    for name, s in out.items():
        s.meta["kind"] = "animal"
        s.meta.setdefault("stance", "stride" if name == "hop_b" else "ground")
        if s.meta["stance"] != "air":
            s.ground()
    return out


# ------------------------------------------------------------------ birds

def _wing(s, side, root, span, chord, rise, mat, tip_mat=None):
    """A flat wing from root = (x, y, z of the trailing edge): `span` voxels out, lifting `rise` voxels over the
    span (negative = drooping), `chord` voxels deep at the root and narrowing to the tip. Steps are doubled so
    the wing stays face-connected."""
    prev = None
    for i in range(span):
        y = root[1] + int(round(rise * (i + 1) / float(span)))
        c = max(1, int(round(chord * (1.0 - 0.55 * i / float(max(1, span - 1))))))
        x = root[0] + side * i
        for dz in range(c):
            z = root[2] + chord - 1 - dz - (1 if i > span * 0.6 else 0)
            m = tip_mat if (tip_mat and i >= span - 2) else mat
            s.put(x, y, z, m)
            if prev is not None and prev != y:
                s.put(x, prev, z, m)
        prev = y


def bird(pal, size, frame):
    """size: 'song' (a thrush-sized songbird) or 'crow' (raven-sized). Both are larger than life: at 1/16 m a
    true songbird would be two voxels long and would not read at all."""
    s = Sculpt(pal, cx=0.5)
    crow = size == "crow"
    bl = 2.5 if crow else 1.3                                         # half length of the body
    bh = 2.0 if crow else 1.6

    def feather(nx, ny, nz):
        if "breast" in pal:
            if ny < -0.15 and nz > -0.2:
                return "breast"
            if ny < -0.3:
                return "belly"
        return "back"
    flying = frame.startswith("fly")
    leg = 2 if crow else 1
    if flying:
        yb = 2.0
        s.sweep([(-bl, yb, 1.2, bh * 0.7), (0.0, yb, 1.6, bh * 0.85), (bl, yb + 0.2, 1.3, bh * 0.7)], feather, 2.4)
        hc = (bl + 1.2, yb + 0.6)
    elif frame == "peck":
        yb = leg + bh + 0.2
        s.sweep([(-bl, yb + 1.0, 1.2, bh * 0.7), (0.0, yb, 1.6, bh), (bl * 0.8, yb - 0.8, 1.4, bh * 0.8)], feather, 2.4)
        hc = (bl + 1.0, yb - 1.9)
    else:
        yb = leg + bh
        bob = 0.6 if frame == "walk_a" else 0.0
        s.sweep([(-bl, yb - 0.3, 1.2, bh * 0.7), (0.0, yb, 1.6, bh), (bl * 0.7, yb + 0.5, 1.5, bh * 0.85)], feather, 2.4)
        hc = (bl * 0.7 + (1.0 if crow else 0.6) + bob, yb + bh + (0.9 if crow else 0.4))
    hr = 1.7 if crow else 1.4
    s.blob((0.5, hc[1], hc[0]), (1.6, hr, hr), "back", 2.4)
    hy = int(math.floor(hc[1]))
    hz = int(math.floor(hc[0]))
    front = max(k[2] for k in s.cells if k[0] == 0 and k[1] == hy)
    down = frame == "peck"
    if crow:                                                          # a heavy bill, two deep at the base
        s.box(0, hy, front + 1, 0, hy, front + 2, "beak")
        s.put(0, hy - 1, front + 1, "beak")
    elif down:
        s.put(0, hy - 1, front + 1, "beak")
        s.put(0, hy, front + 1, "beak")
    else:
        s.put(0, hy, front + 1, "beak")
    hit = s.skin(0, hy + (0 if crow else 0), hz + (1 if crow else 0), (1, 0, 0))
    if hit and hit[0] >= 1:
        s.put(hit[0], hit[1], hit[2], "eye")
        s.put(-hit[0], hit[1], hit[2], "eye")
    # Tail.
    rear = min(k[2] for k in s.cells)
    ty = int(math.floor(yb + (1.0 if frame == "peck" else -0.3)))
    tl = 3 if crow else 2
    if flying:
        for i in range(tl):
            w = 1 if (i < 1 or not crow) and i < tl - 1 else (2 if crow else 1)
            s.box(-w + (0 if w else 0), ty, rear - 1 - i, w, ty, rear - 1 - i, "wing")
    else:
        for i in range(tl):
            s.box(-1 if crow and i < tl - 1 else 0, ty, rear - 1 - i, 1 if crow and i < tl - 1 else 0, ty, rear - 1 - i, "wing")
            if not crow and i == tl - 1 and frame == "peck":
                s.put(0, ty + 1, rear - 1 - i, "wing")
    # Wings.
    if flying:
        up = frame == "fly_a"
        span = 6 if crow else 4
        chord = 4 if crow else 3
        wy = int(math.floor(yb + 0.6))
        for side in (1, -1):
            _wing(s, side, (side * 2, wy, -chord // 2), span, chord, (span * 0.5 if up else -span * 0.4), "wing", "sheen" if crow else None)
            for dz in range(chord):
                s.put(side * 2, wy, -chord // 2 + dz, "wing")
    else:
        zmin = -int(bl) - (1 if crow else 0)
        ylo = int(math.floor(yb - 0.6))
        for k, m in list(s.cells.items()):                            # folded wings: the upper sides of the body
            if abs(k[0]) == 1 and m in ("back", "belly", "breast") and k[1] >= ylo and zmin <= k[2] <= int(bl * 0.45):
                s.cells[k] = "wing"
        if crow:
            for side in (1, -1):
                for z in range(zmin - 1, int(bl * 0.3)):
                    for y in range(ylo, ylo + 3):
                        if (side, y, z) in s.cells or z < zmin + 2 and y == ylo + 1:
                            s.put(side * 2, y, z, "wing" if (z + y) % 4 else "sheen")
    # Legs.
    if not flying:
        fz = {"walk_a": (1, -1), "walk_b": (-1, 1), "peck": (1, 1)}.get(frame, (0, 0))
        for side, dz in ((1, fz[0]), (-1, fz[1])):
            under = min(k[1] for k in s.cells if k[0] == side and k[2] == 0) if any(k[0] == side and k[2] == 0 for k in s.cells) else None
            if under is None:
                s.put(side, int(math.floor(yb - bh + 0.6)), 0, "belly" if "belly" in pal else "back")
                under = int(math.floor(yb - bh + 0.6))
            for y in range(0, under):
                s.put(side, y, 0 if y > 0 else dz, "foot")
            if dz and under > 1:
                s.put(side, 1, dz, "foot")
            s.put(side, 0, dz + 1, "foot")
    s.meta["kind"] = "animal"
    s.meta["stance"] = "air" if flying else ("stride" if frame.startswith("walk") or frame == "peck" else "feet")
    if flying:
        y0 = min(k[1] for k in s.cells)
        s.cells = {(x, y - y0 + 1, z): m for (x, y, z), m in s.cells.items()}
    else:
        s.ground()
    return s


def songbird():
    return {f: bird(FEATHER_SONG, "song", f) for f in ("perch", "peck", "fly_a", "fly_b")}


def crow():
    return {f: bird(FEATHER_CROW, "crow", f) for f in ("perch", "walk_a", "walk_b", "peck", "fly_a", "fly_b")}


def build():
    out = {}
    for prefix, frames in (("deer", hind()), ("stag", stag()), ("wolf", wolf()), ("boar", boar()), ("fox", fox()),
                           ("mule", mule()), ("mule_pack", mule(True)), ("rabbit", rabbit()), ("bird", songbird()),
                           ("crow", crow())):
        for name, s in frames.items():
            out["%s_%s" % (prefix, name)] = s
    return out
