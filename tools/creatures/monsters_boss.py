"""Those who are met once. The Vault Warden (the lead's commission, 2026-12-22): a man who stood so long that he became
his own statue. Plate of stone with tarnished gold let into it; at the joints, and where the helm is broken, the grey man
still inside; a cape that is stone to the waist and cloth below it; moss where the light falls; a cold light in the visor.

Two figures from one maker: `vault_warden` with his tower shield, and `vault_warden_bare`, both hands on the haft, from
the moment he lets it fall. VaultWardenBody (game/scenes/dungeon/) shows the one or the other."""
import copy
import math

from monster_kit import *                                           # noqa: F401,F403
from odd_kit import *                                               # noqa: F401,F403

SPECIES = {}


def boss(f):
    SPECIES[f.__name__] = f
    return f


def _body(sid, doc, shield):
    k = Kit(sid, doc, .22)
    H = 40.6
    biped(k, H=H, hip=.475, sh=6.6, shy=.775, fore=(.5, 1.5), chest=(5.0, 3.3), waist=(3.7, 2.6), hips=(3.9, 2.7), head=(2.35, 2.75, 2.5), arm=.335, thick=1.12, splay=.9, hipx=2.5,
          arm_r=(1.0, .78, .86, .6), leg_r=(1.3, .92, 1.0, .7), hand=1.32, foot=(1.05, 2.1, .75), knee=.52, neck_y=33.0, head_y=36.6)
    std_mats(k, skin="#8b8a84", deep="#55554f", light="#b0afa6", lid="#76756f", inner="#6a6a66", stone="#87847a", stone_deep="#54524b", stone_lite="#a8a497", stone_dark="#3f3d38",
             gold="#a37d36", gold_deep="#5b4620", verdigris="#5f8374", moss="#4c5a30", moss_deep="#2f3a1e", moss_lite="#6f7f42", vein="#2f86ad", visor="#a8ecff", void="#0b0d10",
             cloth="#4a5566", cloth_deep="#2a313d", wood="#4a3a2c", iron="#70726f", iron_deep="#3e403f", rope="#6b5c42", beard="#a5a39a")
    k.mat("stone", "stone", grain=.045, streak=7, top=.14, under=.30, edge=.12)
    k.mat("dark", "stone", "stone_dark", grain=.10, top=.05, under=.2, edge=.06)
    k.mat("gold", "metal", grain=.14, top=.12, under=.2, edge=.12)
    k.mat("iron", "metal", grain=.10)
    k.mat("moss", "hair", grain=.24, streak=2)
    k.mat("cloth", "cloth", grain=.12, streak=3)
    k.mat("wood", "matte", grain=.14, streak=6)
    k.mat("rope", "matte", grain=.18, streak=2)
    k.mat("beard", "hair", grain=.18, streak=5)
    k.mat("vein", "ember", grain=.05, top=0, under=0, edge=0)
    k.mat("visor", "ember", grain=0, top=0, under=0, edge=0)
    k.mat("void", "matte", grain=0, top=0, under=0, edge=0)
    k.mats["skin"]["kind"] = "stone"
    g = k.geo
    hy, hz, hip, sy, cy, wy = g["hy"], g["hz"], g["hip"], g["sy"], g["chest_y"], g["waist_y"]
    fs = g["fs"]
    # -------- the cuirass: a barrel with a keel, a plackart over its lower half, a gorget
    k.slices("cuirass", "stone", "chest", [(sy + 1.6, 0, fs * .8, 3.0, 2.7), (sy + .5, 0, fs * .75, 5.4, 3.7), (cy + 2.4, 0, fs * .6 + .3, 6.2, 4.6), (cy - .6, 0, .55, 5.6, 4.5), (wy + 1.7, 0, .3, 4.5, 3.7), (wy + .2, 0, .2, 4.35, 3.5, {"bone": "spine"})], c=2.0, smooth=2, bulge=.22)
    k.slices("keel", "stone", "chest", [(sy + .2, 0, fs + 3.0, .7, .8), (cy + 1.6, 0, 4.6, 1.5, .75), (cy - 1.8, 0, 4.7, 1.0, .7), (wy + .8, 0, 3.7, .3, .5)], c=.3, smooth=2, bulge=.22)
    k.slices("plackart", "stone", "spine", [(cy - 1.0, 0, .55, 5.85, 4.75, {"bone": "chest"}), (wy + 1.2, 0, .35, 4.9, 4.05), (wy - .5, 0, .2, 4.75, 3.85)], c=1.9, smooth=2, bulge=.22)
    k.slices("gorget", "stone", "chest", [(sy + 3.2, 0, fs + .4, 3.0, 2.85), (sy + 1.9, 0, fs + .15, 3.75, 3.4), (sy + .9, 0, fs * .9, 4.6, 3.75)], c=1.4, smooth=2, bulge=.22)
    k.slices("gorget_rim", "gold", "chest", [(sy + 3.45, 0, fs + .4, 3.15, 3.0), (sy + 3.0, 0, fs + .4, 3.2, 3.05)], c=1.45)
    # the cross he has always borne, let into the breast: half its gold is gone
    k.block("crossbed", "dark", "chest", [0, cy + 1.3, 5.35], (2.0, 2.9, .3), rot=[-6, 0, 0], c=.3)
    k.block("cross_up", "gold", "chest", [0, cy + 1.6, 5.72], (.48, 2.35, .2), rot=[-6, 0, 0])
    k.block("cross_bar", "gold", "chest", [.35, cy + 2.35, 5.72], (1.2, .42, .2), rot=[-6, 0, 0], lopsided=True)
    k.block("cross_ghost", "stone", "chest", [-1.35, cy + 2.35, 5.6], (.5, .4, .14), rot=[-6, 0, 0], lopsided=True)
    # -------- pauldrons: three lames
    ax, ay, az = g["shoulder"]
    for i, (y0, y1, x, w, d) in enumerate(((3.2, -.4, .55, 3.0, 3.5), (.9, -1.9, 1.25, 2.75, 3.3), (-1.1, -3.7, 1.55, 2.45, 2.95))):
        k.slices("pauldron%d_l" % i, "stone", "upper_arm_l", [(ay + y0 + .6, ax + x - .9, az, w * .52, d * .55), (ay + y0 - .5, ax + x - .25, az, w * .92, d * .92), (ay + y1 + .7, ax + x + .1, az, w, d), (ay + y1, ax + x + .15, az, w * .98, d * .97)], c=1.25, smooth=2, bulge=.22)
        k.slices("paurim%d_l" % i, "gold", "upper_arm_l", [(ay + y1 + .28, ax + x + .16, az, w * 1.03, d * 1.02), (ay + y1 - .12, ax + x + .16, az, w * 1.03, d * 1.02)], c=1.25)
    k.tube("haute_l", "stone", "upper_arm_l", [[ax - 1.2, ay + 3.4, az - 2.0, .4, .9], [ax - 1.4, ay + 4.7, az + .2, .35, 1.3], [ax - 1.2, ay + 3.6, az + 2.6, .35, .8]], up=[1, 0, 0])
    # -------- arms: couters with a wing, vambraces, gauntlets
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    k.slices("rerebrace_l", "stone", "upper_arm_l", [(ay - 2.6, lerp(ax, ex, .35), lerp(az, ez, .35), 1.75, 1.85), (ey + 1.5, lerp(ax, ex, .82), lerp(az, ez, .82), 1.55, 1.65)], c=.75, smooth=2, bulge=.22)
    k.slices("couter_l", "stone", "lower_arm_l", [(ey + 1.6, ex, ez, 1.2, 1.3), (ey + .7, ex, ez - .1, 1.8, 1.95), (ey - .8, ex, ez, 1.8, 1.9), (ey - 1.7, ex, ez + .1, 1.35, 1.45)], c=.8, smooth=2, bulge=.22)
    k.tube("couterwing_l", "stone", "lower_arm_l", [[ex + 1.6, ey, ez, .3, 1.0], [ex + 2.6, ey + .2, ez - .7, .2, 1.7], [ex + 3.0, ey + .3, ez - 1.8, .08, 1.1]], up=[0, 1, 0])
    k.slices("vambrace_l", "stone", "lower_arm_l", [(ey - 1.8, lerp(ex, wx, .3), lerp(ez, wz, .3), 1.5, 1.6), (lerp(ey, wyy, .55), lerp(ex, wx, .55), lerp(ez, wz, .55), 1.75, 1.9), (wyy + 1.4, lerp(ex, wx, .85), lerp(ez, wz, .85), 1.35, 1.5)], c=.75, smooth=2, bulge=.22)
    k.slices("cuffrim_l", "gold", "lower_arm_l", [(wyy + 1.55, lerp(ex, wx, .84), lerp(ez, wz, .84), 1.45, 1.6), (wyy + 1.1, lerp(ex, wx, .87), lerp(ez, wz, .87), 1.5, 1.65)], c=.75)
    k.slices("gauntlet_l", "stone", "hand_l", [(wyy + .9, wx, wz, 1.25, 1.45), (wyy - .4, wx + .1, wz + .1, 1.0, 1.35), (wyy - 1.4, wx + .1, wz + .1, .72, 1.12)], c=.45, smooth=2, bulge=.22)
    # -------- faulds, tassets, a rag of his colours between them
    for i, (y0, y1, w, d) in enumerate(((wy + .2, hip + 1.4, 4.7, 3.75), (hip + 2.0, hip - .2, 5.05, 4.0), (hip + .5, hip - 1.7, 5.3, 4.2))):
        k.slices("fauld%d" % i, "stone", "body", [(y0, 0, .1, w * .95, d * .95), (y1 + .5, 0, .1, w, d), (y1, 0, .1, w * .99, d * .98)], c=1.7, smooth=2, bulge=.22, caps=[False, True])
    k.slices("fauldrim", "gold", "body", [(hip - 1.35, 0, .1, 5.4, 4.3), (hip - 1.8, 0, .1, 5.4, 4.3)], c=1.72)
    k.block("buckle", "gold", "body", [0, hip + 1.6, 4.1], (1.2, 1.0, .3), c=.3)
    k.slices("tasset_l", "stone", "leg_l0", [(hip - .6, 3.25, 1.7, 1.9, 1.9), (hip - 3.2, 3.4, 1.8, 2.15, 1.85), (hip - 5.4, 3.35, 1.6, 1.5, 1.55), (hip - 6.1, 3.3, 1.5, .5, 1.2)], c=.8, smooth=2, bulge=.22)
    k.bone("sway1", [0, hip - .6, 3.7], "body")
    k.slices("tabard", "cloth", "sway1", [(hip - 1.2, .2, 4.3, 1.75, .14), (hip - 6.0, .1, 4.5, 1.9, .14), (hip - 12.0, -.2, 4.3, 2.0, .12)], two_sided=True, lopsided=True, loose=[.05, .75])
    k.fringe(["tabard"], hip - 7.5, hip - 12.2)
    # -------- legs
    fx = g["foot"][0]
    kn, ank, hx = g["knee"], g["ank"], g["hx"]
    k.slices("cuisse_l", "stone", "leg_l0", [(hip - 1.2, hx * 1.0, .1, 2.0, 2.15), (hip - 4.4, hx * 1.05, .25, 2.05, 2.25), (kn + 2.2, hx * 1.09, .3, 1.6, 1.75)], c=.95, smooth=2, bulge=.22)
    k.slices("poleyn_l", "stone", "leg_l1", [(kn + 2.2, hx * 1.1, .4, 1.35, 1.5), (kn + 1.0, hx * 1.1, .75, 1.85, 2.0), (kn - .6, hx * 1.1, .7, 1.8, 1.9), (kn - 1.7, hx * 1.1, .3, 1.35, 1.5)], c=.85, smooth=2, bulge=.22)
    k.tube("poleynwing_l", "stone", "leg_l1", [[hx * 1.1 + 1.6, kn + .4, .3, .28, .9], [hx * 1.1 + 2.5, kn + .6, -.4, .18, 1.5], [hx * 1.1 + 2.8, kn + .6, -1.4, .07, .9]], up=[0, 1, 0])
    k.block("poleyncross_l", "gold", "leg_l1", [hx * 1.1, kn + .3, 2.7], (.22, .8, .12))
    k.slices("greave_l", "stone", "leg_l1", [(kn - 1.6, hx * 1.11, .1, 1.45, 1.6), (kn * .62, hx * 1.12, -.1, 1.7, 1.95), (ank + 1.3, hx * 1.12, 0, 1.2, 1.4), (ank + .2, hx * 1.12, .05, 1.45, 1.6)], c=.8, smooth=2, bulge=.22)
    k.along("sabaton_l", "stone", k.foot_bone, [(-2.0, fx, 1.0, 1.15, 1.0), (.2, fx, 1.3, 1.35, 1.3), (2.6, fx, .95, 1.4, .95), (4.2, fx, .6, .95, .6), (4.9, fx, .4, .35, .4)], c=.55, smooth=2, bulge=.22)
    for i in range(3):
        k.block("sabline%d_l" % i, "dark", k.foot_bone, [fx, 1.75 - i * .3, 1.4 + i * 1.0], (1.1 - i * .12, .08, .1), rot=[-14, 0, 0])
    # -------- the helm: a tall drum with a keel and a gilt crest; its left cheek is broken away, and there he is
    k.slices("helm", "stone", "head", [(hy + 4.6, 0, hz - .5, 1.2, 1.4), (hy + 3.7, 0, hz - .4, 2.5, 2.7), (hy + 1.9, 0, hz - .1, 3.05, 3.25), (hy - .6, 0, hz, 3.05, 3.35), (hy - 2.6, 0, hz + .1, 2.75, 3.1), (hy - 3.5, 0, hz + .15, 2.4, 2.8)], c=1.25, smooth=2, bulge=.22, two_sided=True)
    k.slices("hollow", "void", "head", [(hy + 2.6, -.5, hz - .7, 1.9, 1.9), (hy, -.6, hz - .7, 2.1, 2.2), (hy - 3.2, -.5, hz - .5, 1.6, 1.8)], c=.7, lopsided=True)
    k.slices("visorplate", "stone", "head", [(hy + 1.7, 0, hz + 2.1, 2.0, 1.3), (hy + .5, 0, hz + 2.5, 2.3, 1.35), (hy - 1.6, 0, hz + 2.5, 1.9, 1.45), (hy - 3.2, 0, hz + 2.1, 1.1, 1.1)], c=.8, smooth=2, bulge=.22)
    k.block("sight", "void", "head", [0, hy + .75, hz + 3.55], (2.15, .42, .35), c=.15)
    k.block("visorlight", "visor", "head", [0, hy + .75, hz + 3.72], (1.75, .2, .24), loose=[.3, .3])
    k.block("sightrim", "gold", "head", [0, hy + 1.38, hz + 3.6], (2.3, .17, .36))
    k.block("nasal", "gold", "head", [0, hy - .9, hz + 4.0], (.24, 1.6, .2), rot=[6, 0, 0])
    for sd in (0, 1):
        for i in range(3):
            k.block("breath%d%d" % (sd, i), "void", "head", [(.75 + sd * .55) * -1, hy - .7 - i * .62, hz + 3.75 - sd * .22], (.17, .15, .2), lopsided=True)
    k.tube("crest", "gold", "head", [[0, hy + 2.6, hz + 3.0, .26, .5], [0, hy + 4.7, hz + 1.6, .26, .8], [0, hy + 5.3, hz - .8, .24, .95], [0, hy + 4.3, hz - 2.9, .2, .6], [0, hy + 2.4, hz - 3.6, .1, .2]], up=[0, 0, 1])
    k.tube("stub", "stone", "head", [[-2.4, hy + 2.6, hz - .4, .75, .75], [-3.6, hy + 3.5, hz - .7, .6, .6], [-4.2, hy + 4.3, hz - .9, .42, .42]], lopsided=True)      # one horn of two is left, and that broken
    k.cut(["helm", "visorplate"], x=[1.35, 9], y=[hy - 3.6, hy + .1], z=[hz + .6, 99])            # the break
    k.slices("face", "skin", "head", [(hy + .9, .75, hz + .6, 1.7, 2.1), (hy - .1, .85, hz + .8, 1.85, 2.3), (hy - 1.2, .85, hz + .8, 1.75, 2.25), (hy - 2.3, .7, hz + .8, 1.45, 2.1), (hy - 3.3, .5, hz + .7, 1.0, 1.75)], c=.75, smooth=2, bulge=.5, lopsided=True)
    k.block("mansbrow", "skin", "head", [1.75, hy + .08, hz + 2.95], (.62, .2, .3), rot=[8, 26, -8], c=.1, lopsided=True)
    k.block("mansocket", "void", "head", [1.74, hy - .33, hz + 2.86], (.5, .26, .14), rot=[0, 30, -5], lopsided=True)
    k.block("manseye", "visor", "head", [1.72, hy - .36, hz + 3.0], (.26, .13, .08), rot=[0, 30, -5], loose=[.6, .6], lopsided=True)
    k.slices("manscheek", "skin", "head", [(hy - .75, 1.75, hz + 2.35, .55, .5), (hy - 1.4, 1.65, hz + 2.4, .5, .5)], c=.2, smooth=2, lopsided=True)
    for q, (x, y0, z0, L, w) in enumerate(((1.0, 1.7, 2.7, 3.6, .7), (1.7, 1.6, 2.2, 3.0, .55), (2.2, 1.5, 1.5, 2.2, .4), (1.35, 2.3, 2.9, 3.4, .45))):
        k.tube("beard%d" % q, "beard", "jaw", [[x, hy - y0, hz + z0, w, w * .8], [x * .95, hy - y0 - L * .5, hz + z0 + .35, w * .85, w * .6], [x * .85, hy - y0 - L, hz + z0 + .3, .08, .08]], loose=[0, .4], lopsided=True)
    # -------- the cape: carved folds to the waist, and below them what was cloth when he took his post
    k.slices("cape", "stone", "chest", [(sy + 1.2, 0, -2.6, 4.2, 1.3), (sy - 1.6, 0, -3.8, 5.6, 1.0), (cy - 1.0, 0, -4.4, 5.9, .95), (wy - .8, 0, -4.6, 5.5, .9, {"bone": "spine"})], c=.6, smooth=2, bulge=.22)
    for i in range(6):
        x = -4.3 + i * 1.72
        k.tube("capefold%d" % i, "stone", "chest", [[x * .7, sy + .2, -4.0, .35, .4], [x * .95, cy + .4, -5.2, .55, .5], [x, wy + .2, -5.4, .6, .5]], lopsided=True)
    k.bone("sway0", [0, wy, -4.4], "body")
    k.slices("capecloth", "cloth", "sway0", [(wy + .2, 0, -4.7, 5.2, .3), (hip - 4.0, 0, -5.4, 5.8, .3), (hip - 10.0, .3, -6.0, 6.1, .25), (hip - 15.5, .5, -6.3, 6.0, .2)], two_sided=True, c=.12, caps=[False, False], loose=[.04, .8], smooth=2, lopsided=True)
    k.fringe(["capecloth"], hip - 8.0, hip - 15.8)
    k.block("clasp_l", "gold", "chest", [4.3, sy + 1.4, 2.6], (.9, .9, .3), rot=[-20, 30, 0], c=.3)
    # -------- moss, where the light has fallen on him for four hundred years, and cracks with something cold in them
    for i, (x, y, z, b, w) in enumerate(((ax + .3, ay + 3.7, az - .4, "upper_arm_l", 2.0), (ax + 1.4, ay + 2.2, az + 1.4, "upper_arm_l", 1.4), (-1.3, hy + 4.2, hz - 1.2, "head", 1.5), (-2.2, sy + 2.2, fs - 1.0, "chest", 1.5), (2.6, wy + .3, 3.6, "spine", 1.0))):
        k.slices("moss%d" % i, "moss", b, [(y + .55, x, z, w * .55, w * .6), (y, x, z, w, w * 1.05), (y - .5, x + .1, z, w * .86, w * .92)], c=w * .4, smooth=2, mirror=False, lopsided=True)
    for i, (x, y, z, b, L) in enumerate(((ax + 2.6, ay + 1.2, az + 2.4, "upper_arm_l", 5.0), (ax + 3.3, ay + .6, az + .6, "upper_arm_l", 6.4), (ax + 2.7, ay + .8, az - 1.6, "upper_arm_l", 4.2), (-2.6, hy + 2.6, hz + .9, "head", 3.4), (-3.4, sy + .9, fs + 1.8, "chest", 3.6))):
        k.tube("lichen%d" % i, "moss", b, [[x, y, z, .55, .3], [x + .2, y - L * .5, z + .15, .5, .22], [x + .25, y - L, z + .1, .12, .08]], loose=[0, .7], mirror=False, lopsided=True)
    for i, (b, pts) in enumerate((("chest", [[-3.9, sy - .3, 4.2], [-3.1, cy + 2.2, 5.0], [-3.7, cy + .6, 5.0], [-2.6, cy - 1.2, 5.1]]), ("chest", [[2.7, cy + 3.6, 4.6], [3.4, cy + 2.0, 4.9], [2.9, cy + .5, 5.05]]),
                                  ("head", [[2.2, hy + 3.2, hz + 1.9], [2.5, hy + 1.9, hz + 2.3], [1.9, hy + 1.0, hz + 3.0]]), ("leg_r0", [[-hx - .8, hip - 2.2, 2.35], [-hx - .1, hip - 4.0, 2.55], [-hx - .9, hip - 5.6, 2.3]]),
                                  ("leg_l1", [[hx + .6, kn - 2.2, 1.85], [hx - .1, kn - 4.0, 1.95], [hx + .8, kn - 6.0, 1.6]]), ("spine", [[-2.0, wy + 1.6, 4.35], [-1.0, wy + .4, 4.2], [-1.7, wy - .5, 4.05]]))):
        k.tube("crack%d" % i, "vein", b, [[x, y, z, .06 if 0 < j < len(pts) - 1 else .015, .16] for j, (x, y, z) in enumerate(pts)], mirror=False, loose=[.1, .9], lopsided=True)
    # -------- the halberd, taller than he is
    x, y, z = grip_r(k)
    L0, L1 = -15.0, 24.0
    k.tube("haft", "wood", "hand_r", [[x, y, z + L0, .34, .34], [x, y, z + 2, .36, .36], [x, y, z + L1, .3, .3]], smooth=2)
    for i, a in enumerate((L0, -6.5, 6.0, 13.0)):
        k.tube("band%d" % i, "gold", "hand_r", [[x, y, z + a, .46, .46], [x, y, z + a + .7, .46, .46]])
    k.tube("wrapping", "rope", "hand_r", [[x, y, z - 2.6, .44, .44], [x, y, z + 2.8, .44, .44]])
    k.tube("spike", "iron", "hand_r", [[x, y, z + L1 - .4, .55, .55], [x, y, z + L1 + 1.6, .32, .62], [x, y, z + L1 + 7.0, .02, .05]])
    k.tube("butt", "iron", "hand_r", [[x, y, z + L0 + .4, .5, .5], [x, y, z + L0 - 1.8, .06, .06]])
    e = z + L1 - 3.0
    k.tube("axeblade", "iron", "hand_r", [[x, y - .2, e, .42, 1.3], [x, y - 1.7, e, .3, 1.5], [x, y - 3.4, e + .1, .2, 2.7], [x, y - 5.0, e + .2, .06, 3.9], [x, y - 5.4, e + .2, .01, 3.6]], up=[0, 0, 1])
    k.tube("axegold", "gold", "hand_r", [[x, y - 1.2, e, .48, .34], [x, y - 3.2, e, .3, .34]], up=[0, 0, 1])
    k.tube("fluke", "iron", "hand_r", [[x, y + .2, e, .4, .9], [x, y + 1.9, e - .2, .26, .7], [x, y + 3.6, e - 1.3, .05, .1]], up=[0, 0, 1])
    k.tube("edgelight", "vein", "hand_r", [[x, y - 5.25, e - 3.2, .1, .1], [x, y - 5.55, e + .2, .13, .1], [x, y - 5.25, e + 3.6, .1, .1]], up=[0, 1, 0], loose=[.2, .9])
    for i, (dx, dy) in enumerate(((0, 1), (.87, -.5), (-.87, -.5))):        # the same cold light runs out along the spike: levelled at one, its point is what one sees
        k.tube("spikelight%d" % i, "vein", "hand_r", [[x + dx * .5, y + dy * .62, z + L1 + .6, .09, .09], [x + dx * .3, y + dy * .5, z + L1 + 3.0, .12, .12], [x + dx * .06, y + dy * .08, z + L1 + 6.8, .07, .07]], loose=[.2, .9])
    k.life["points"].update({"visor": {"bone": "head", "at": [0, r(hy + .75), r(hz + 3.8)]}, "halberd_tip": {"bone": "hand_r", "at": [r(x), r(y), r(z + L1 + 7)]}, "halberd_edge": {"bone": "hand_r", "at": [r(x), r(y - 5.4), r(e)]}})
    if shield:
        _tower(k, [wx + 2.2, wyy + 2.4, wz + .2], "lower_arm_l")
        k.life["points"]["shield"] = {"bone": "lower_arm_l", "at": [r(wx + 2.6), r(wyy + 2.4), r(wz + .2)]}
    # -------- paint: weather first, then gold gone green, then moss
    k.tint("stone_deep", .5, mats=["stone"], spots={"scale": 5.0, "min": .55, "seed": 3})
    k.tint("stone_deep", .55, mats=["stone"], spots={"scale": 1.6, "stretch": [1.6, .22, 1.6], "min": .64, "seed": 8})
    k.tint("stone_lite", .6, mats=["stone"], spots={"scale": 3.6, "min": .64, "seed": 9})
    k.tint("stone_dark", .75, mats=["stone"], spots={"scale": 1.3, "min": .86, "seed": 21})        # pits
    k.tint("stone_dark", .5, mats=["stone"], n=[0, -1, 0], nmin=.35)
    k.tint("verdigris", .75, mats=["gold"], spots={"scale": 1.1, "min": .60, "seed": 5})
    k.tint("gold_deep", .6, mats=["gold"], spots={"scale": .7, "min": .62, "seed": 15})
    k.tint("moss", .85, mats=["stone"], n=[0, 1, -.15], nmin=.55, spots={"scale": 1.5, "min": .50, "seed": 31})
    k.tint("moss_lite", .35, mats=["stone", "moss"], n=[0, 1, 0], nmin=.6, spots={"scale": .8, "min": .68, "seed": 33})
    k.tint("moss_deep", .6, mats=["moss"], spots={"scale": 1.0, "min": .55, "seed": 35})
    k.tint("stone", .7, ["capecloth", "tabard"], y=[wy - 3.0, 99], spots={"scale": 1.2, "min": .45, "seed": 41})   # the stone creeps down into the cloth
    k.tint("cloth_deep", .7, mats=["cloth"], spots={"scale": 2.4, "min": .54, "seed": 43})
    k.tint("gold", .55, ["tabard"], y=[hip - 5.4, hip - 4.6])
    k.tint("iron_deep", .6, mats=["iron"], spots={"scale": 1.3, "min": .55, "seed": 45})
    k.tint("verdigris", .4, mats=["iron"], spots={"scale": .8, "min": .72, "seed": 47})
    k.tint("deep", .6, ["face"], y=[hy - 1.0, hy - .55], spots={"scale": .6, "min": .4, "seed": 49})
    # -------- the iron seal he kept: nobody sees it before he gives it up
    sx, sy_, sz = wx, wyy - 1.6, wz + .4                    # it hangs from his fist by its cord, and turns its face to one (_aim levels it)
    k.bone("sealbone", [sx, sy_, sz], "hand_l")
    kw = dict(mirror=False, lopsided=True)
    k.tube("sealcord", "rope", "sealbone", [[sx - .5, sy_, sz, .16, .16], [sx - .15, sy_ - 3.2, sz, .14, .14]], **kw)
    k.tube("sealcord2", "rope", "sealbone", [[sx + .5, sy_, sz, .16, .16], [sx + .15, sy_ - 3.2, sz, .14, .14]], **kw)
    k.slices("sealdisc", "iron", "sealbone", [(sy_ - 3.0, sx, sz, 1.5, .34), (sy_ - 4.1, sx, sz, 2.7, .42), (sy_ - 6.0, sx, sz, 2.7, .42), (sy_ - 7.1, sx, sz, 1.5, .34)], c=.3, **kw)
    k.slices("sealrim", "gold", "sealbone", [(sy_ - 4.2, sx, sz, 2.95, .28), (sy_ - 5.9, sx, sz, 2.95, .28)], c=.2, **kw)
    k.block("sealcross_up", "gold", "sealbone", [sx, sy_ - 5.05, sz], (.34, 1.7, .60), **kw)
    k.block("sealcross_bar", "gold", "sealbone", [sx, sy_ - 4.6, sz], (1.4, .34, .60), **kw)
    k.life["points"]["seal"] = {"bone": "sealbone", "at": [r(sx), r(sy_ - 5.0), r(sz)]}
    unseen = [{"mode": "cut", "parts": ["sealdisc", "sealrim", "sealcross_*", "sealcord", "sealcord2"]}]
    # the light behind the visor says what he is about (VaultWardenBody.visor): cold on watch, amber at the great sweep, green when he yields
    k.coats = {"wakeful": {"paint": unseen}, "spent": {"colors": {"visor": "#20343c", "vein": "#22313a"}, "paint": copy.deepcopy(unseen)}, "amber": {"colors": {"visor": "#ffa52e", "vein": "#d8781a"}, "paint": copy.deepcopy(unseen)}, "green": {"colors": {"visor": "#6fe39a", "vein": "#3fa86c"}}}
    k.look = {"rim": .30, "glow_energy": 2.6, "hot_peak": .6}
    k.extra["grand"] = True
    k.extra["hot"] = ["overhead", "left_cut", "right_cut", "thrust", "great_sweep"]
    return k


def _tower(k, at, bone):
    """His shield: as tall as a man's chest, curved, chipped at one corner, the cross on it and an iron boss."""
    x, y, z = at
    ro = [0, 90, 0]
    kw = dict(mirror=False, lopsided=True)
    for i, dz in enumerate((-2.6, 0, 2.6)):                # three staves bent round
        k.block("stave%d" % i, "stone", bone, [x - abs(dz) * .22, y, z + dz], (1.5, 8.6, .42), rot=[0, 90 + dz * 7.0, 0], c=.35, smooth=2, bulge=.22, **kw)
    for i, yy in enumerate((8.4, -8.4)):
        for j, dz in enumerate((-2.6, 0, 2.6)):
            k.block("shrim%d%d" % (i, j), "gold", bone, [x + .15 - abs(dz) * .22, y + yy, z + dz], (1.55, .5, .52), rot=[0, 90 + dz * 7.0, 0], **kw)
    k.block("shcross_up", "gold", bone, [x + .52, y - .4, z], (.5, 6.6, .2), rot=ro, **kw)
    k.block("shcross_bar", "gold", bone, [x + .5, y + 2.2, z], (2.5, .5, .2), rot=ro, **kw)
    k.slices("shboss", "iron", bone, [(y + 3.3, x + .7, z, .3, .7), (y + 2.2, x + .85, z, .75, 1.35), (y + 1.1, x + .7, z, .3, .7)], c=.4, smooth=2, bulge=.22, **kw)
    k.tube("shcrack", "vein", bone, [[x + .5, y + 6.6, z + 2.6, .1, .015], [x + .62, y + 4.4, z + 1.7, .1, .07], [x + .55, y + 3.4, z + 2.2, .1, .05], [x + .5, y + 1.6, z + 1.9, .1, .015]], loose=[.1, .9], **kw)
    k.slices("shmoss", "moss", bone, [(y - 6.6, x + .4, z - 2.0, .3, 1.2), (y - 7.6, x + .5, z - 2.2, .4, 1.9), (y - 8.6, x + .4, z - 2.2, .3, 1.6)], c=.2, **kw)
    k.cut(["stave2", "shrim02"], y=[y + 6.4, 99], z=[z + 2.7, 99])


# Where the haft points and which way its edge looks at each moment of a clip: +x his left, +y up, +z before him. The
# wrist is worked out from it (_aim), and with the shield down the left hand is brought onto the haft `reach` voxels along.
AIM = {
    "plinth": [((0, 1, .03), (0, 0, 1))], "stand": [((-.12, .97, .2), (0, 0, 1))], "walk": [((-.12, .97, .2), (0, 0, 1))],
    "overhead": [None, ((.46, .69, -.56), (-.76, .60, .20)), ((.46, .66, -.60), (-.76, .60, .20)), ((.02, -.02, 1), (0, -1, -.02)), ((.02, .02, 1), (0, -1, .02)), None],
    "left_cut": [None, ((.90, .30, -.32), (.1, -.9, .4)), ((.90, .26, -.36), (.1, -.9, .4)), ((.60, .03, .80), (-.8, 0, .6)), ((-.93, -.12, .34), (-.34, 0, -.93)), None],
    "right_cut": [None, ((-.92, .30, -.22), (-.1, -.9, .4)), ((-.92, .26, -.26), (-.1, -.9, .4)), ((-.1, -.06, .99), (1, 0, .1)), ((.93, -.12, .34), (.34, 0, -.93)), None],
    "great_sweep": [None, ((-.93, -.30, -.02), (0, -.9, .4)), ((-.93, -.32, -.06), (0, -.9, .4)), ((-.2, -.10, .97), (1, 0, .2)), ((.72, -.16, -.67), (-.67, 0, -.72)), None],
    "thrust": [None, ((.32, -.20, .92), (-.7, -.7, 0)), ((.32, -.20, .92), (-.7, -.7, 0)), ((.32, -.19, .92), (-.7, -.7, 0)), ((.12, .04, .99), (0, -1, 0)), ((0, -.04, .99), (0, -1, 0)), None],
    "step_down": [((0, 1, .03), (0, 0, 1)), ((-.05, .99, .05), (0, 0, 1)), ((-.2, .93, .3), (0, 0, 1)), None, None],
    "reel": [None, ((-.74, .55, -.38), (0, 0, 1)), ((-.35, .75, .55), (0, 0, 1)), None], "shield_falls": [None, ((-.3, .93, .2), (0, 0, 1)), ((-.2, .95, .2), (0, 0, 1)), None], "shield_falls_two": [None, ((.55, .42, .72), (.2, -.85, .5)), None],
    "feint": [None, ((.46, .69, -.56), (-.76, .60, .20)), ((.46, .66, -.60), (-.76, .60, .20)), ((-.80, .30, -.52), (0, -.9, .4)), ((-.93, -.30, -.02), (0, -.9, .4)), ((-.93, -.32, -.06), (0, -.9, .4))],
    "kneel": [None, ((-.25, .9, .35), (0, 0, 1)), ((-.12, .99, .1), (0, 0, 1)), ((0, 1, .02), (0, 0, 1)), ((0, 1, .02), (0, 0, 1)), ((0, 1, .02), (0, 0, 1))],
}
GUARD = {False: ((-.12, .97, .2), (0, 0, 1)), True: ((.42, .62, .66), (.3, -.75, .58))}
REACH = {"overhead": 9.0, "thrust": 10.0}


def _aim(k, two):
    """Turns the wrist of every keyed moment so that the haft lies as AIM says; the left arm follows when both hands hold it."""
    import pymodel as pm
    np = pm.np
    mo = pm.Motion(k.spec())
    names = [b[0] for b in mo.bones]
    H, F = names.index("hand_r"), names.index("lower_arm_r")
    gl, gr = np.array(k.life["points"]["weapon_l"]["at"]), np.array(k.life["points"]["weapon_r"]["at"])
    at_l, at_r = np.array(mo.bones[names.index("hand_l")][2]), np.array(mo.bones[H][2])

    def euler(R):                                          # Godot's YXZ
        return [r(math.degrees(math.asin(max(-1, min(1, -R[1, 2])))), 2), r(math.degrees(math.atan2(R[0, 2], R[2, 2])), 2), r(math.degrees(math.atan2(R[1, 0], R[1, 1])), 2)]

    def where(M, i, p, a):
        return M[i][:, :3] @ (p - a) / 16 + M[i][:, 3]
    for name, rows in AIM.items():
        if name == "shield_falls" and two or name == "shield_falls_two" and not two:
            continue
        name = "shield_falls" if name == "shield_falls_two" else name
        c = k.clips.get(name)
        if c is None:
            continue
        keys = c["keys"] if "keys" in c else [c]
        for q, want in zip(keys, rows):
            t = q.get("t", 0)
            if want is None or (two and name in ("stand", "walk")):
                want = GUARD[two]
            d, e = (np.array(v, float) for v in want)
            d /= np.linalg.norm(d)
            e = e - d * (e @ d)
            e /= np.linalg.norm(e)
            y = -e                                           # the blade hangs under the fist
            W = np.stack([np.cross(y, d), y, d], 1)
            M = mo.pose(name, t) / mo.size
            q["pose"]["hand_r"] = euler(M[F][:, :3].T @ W)
            if two and name == "kneel":                      # what hangs, hangs straight down
                q["pose"]["sealbone"] = euler(M[names.index("hand_l")][:, :3].T)
            if not two or name in ("plinth", "kneel", "reel", "step_down") or (name == "shield_falls" and t < .5):
                continue
            mo.spec["clips"][name] = c
            along = REACH.get(name, 8.0)
            M = mo.pose(name, t) / mo.size
            goal = where(M, H, gr, at_r) + d * along / 16
            pose, HL = q["pose"], names.index("hand_l")

            def miss():
                X = mo.pose(name, t) / mo.size
                return float(np.linalg.norm(where(X, HL, gl, at_l) - goal))
            best = miss()
            for step in (24, 12, 6, 3, 1.5):
                for _ in range(14):
                    moved = False
                    for b, ax in (("upper_arm_l", 0), ("upper_arm_l", 2), ("upper_arm_l", 1), ("lower_arm_l", 0)):
                        for sg in (1, -1):
                            o = list(pose.get(b, [0, 0, 0]))
                            n = list(o)
                            n[ax] = r(n[ax] + sg * step, 2)
                            if b == "lower_arm_l" and not -140 <= n[0] <= -4 or b == "upper_arm_l" and not (-178 <= n[0] <= 60 and -75 <= n[1] <= 75 and -80 <= n[2] <= 80):
                                continue
                            pose[b] = n
                            got = miss()
                            if got < best - 1e-5:
                                best, moved = got, True
                            else:
                                pose[b] = o
                    if not moved:
                        break
            # the fist closes along the haft
            X = mo.pose(name, t) / mo.size
            y2 = np.array([0, 1.0, 0]) - d * d[1]
            y2 = y2 / np.linalg.norm(y2) if np.linalg.norm(y2) > .1 else y
            pose["hand_l"] = euler(X[names.index("lower_arm_l")][:, :3].T @ np.stack([np.cross(y2, d), y2, d], 1))
            k.reach_miss = max(getattr(k, "reach_miss", 0), best)


# In degrees: rx- swings an arm forward and up, rz+ (left) out from the side, ry turns it about its own length. In a
# stroke the moments are .36 raised, .5 held, .6 the blow, .74 through, 1 on guard again.
def _strokes(k, two):
    u = k.u
    L = {"upper_arm_l": [-38, 0, 14], "lower_arm_l": [-62, 0, 0]} if not two else {}
    guard = mix({"body": [3, -14, 0, 0, -1.5 * u, 0], "chest": [4, -8, 0], "head": [-3, 20, 0], "upper_arm_r": [-28, 0, -16], "lower_arm_r": [-58, 0, 0], "hand_r": [-6, 0, 0]}, L)
    gf = {"leg_l": [.4, 0, 3.0], "leg_r": [-.6, 0, -3.0]}

    def left(rx, rz=0, bend=-60, ry=0):                    # the free hand, on the haft
        return {"upper_arm_l": [rx, ry, rz], "lower_arm_l": [bend, 0, 0]} if two else {}

    def shield(rx, rz, bend):
        return {"upper_arm_l": [rx, 0, rz], "lower_arm_l": [bend, 0, 0]} if not two else {}
    # The rule of every wind-up: a hero before him, looking out of his own eyes, sees the blade and on which side it is
    # (warden_eyes.py draws just that). The shield hangs clear of it, edge on to him, and guards nothing while the arm is up.
    clear = shield(14, 34, -20)
    behind = shield(52, 16, -14)                            # with his side turned to one: the arm trails behind his back
    if two:
        guard = mix(guard, {"hand_r": [-8, 32, 0], "lower_arm_r": [-12, 0, 0]}, left(-52, -16, -48))

    def stroke(name, up, upf, hit, hitf, through, thf, cyc=1.5, early=()):
        k.once(name, [(0, guard, gf)] + list(early) + [(.36, up, upf), (.5, mix(up, {"body": [-1.5, 0, 0, 0, -.25 * u, 0]}), upf), (.6, hit, hitf), (.74, through, thf), (1, guard, gf)], cyc)
    fa, fb = {"leg_l": [.4, 0, 2.2], "leg_r": [-.6, 0, -3.8]}, {"leg_l": [.4, 0, 6.4], "leg_r": [-.6, 0, -4.0]}
    # overhead: the whole of him goes up behind it, and it comes down with the knee
    stroke("overhead",
           mix({"body": [-8, -8, 0, 0, -.8 * u, -1.0 * u], "spine": [-6, 0, 0], "chest": [-8, -10, 0], "head": [8, 14, 0], "upper_arm_r": [-118, 12, 28], "lower_arm_r": [-126, 0, 0], "hand_r": [-8, 0, 0]}, clear, left(-160, -20, -50)), fa,
           mix({"body": [22, 4, 0, 0, -3.4 * u, 2.4 * u], "spine": [12, 0, 0], "chest": [20, 6, 0], "head": [-26, 0, 0], "upper_arm_r": [-62, 0, -4], "lower_arm_r": [-12, 0, 0], "hand_r": [24, 0, 0]}, shield(18, 26, -50), left(-66, -24, -14)), fb,
           mix({"body": [28, 4, 0, 0, -4.2 * u, 2.8 * u], "spine": [14, 0, 0], "chest": [22, 6, 0], "head": [-32, 0, 0], "upper_arm_r": [-44, 0, -4], "lower_arm_r": [-14, 0, 0], "hand_r": [30, 0, 0]}, shield(22, 28, -46), left(-50, -24, -16)), fb)

    def cut(name, s, big=1.0, cyc=1.5):                    # s +1: drawn back on his right and across to his left; -1 the other way
        if s > 0:
            up = {"body": [2, -34 * big, 0, 0, -1.6 * u, -.6 * u], "spine": [0, -14 * big, 0], "chest": [2, -26 * big, -4], "head": [0, 62 * big, 0], "upper_arm_r": [-64, -20, -74], "lower_arm_r": [-34, 0, 0], "hand_r": [18, -34, 0]}
            hit = {"body": [8, 20 * big, 0, 0, -2.6 * u, 1.6 * u], "spine": [4, 8, 0], "chest": [10, 16 * big, 4], "head": [-6, -32, 0], "upper_arm_r": [-74, 0, 10], "lower_arm_r": [-14, 0, 0], "hand_r": [16, 4, 0]}
            th = {"body": [8, 44 * big, 0, 0, -2.4 * u, 1.4 * u], "spine": [4, 14 * big, 0], "chest": [10, 34 * big, 6], "head": [-4, -66, 0], "upper_arm_r": [-70, 0, 42], "lower_arm_r": [-30, 0, 0], "hand_r": [14, 36, 0]}
            fu, fh = {"leg_l": [.4, 0, 1.4], "leg_r": [-1.4, 0, -3.8]}, {"leg_l": [.6, 0, 4.0], "leg_r": [-.6, 0, -2.2]}
            lw = [left(-74, -46, -66), left(-78, -20, -28), left(-70, 16, -56)]
        else:
            up = {"body": [2, 38 * big, 0, 0, -1.6 * u, -.4 * u], "spine": [0, 14 * big, 0], "chest": [2, 28 * big, 4], "head": [0, -60 * big, 0], "upper_arm_r": [-70, 0, 46], "lower_arm_r": [-58, 0, 0], "hand_r": [14, 50, 0]}
            hit = {"body": [2, 16 * big, 0, 0, -2.4 * u, -2.4 * u], "spine": [2, 4, 0], "chest": [4, 10 * big, -2], "head": [-2, -26, 0], "upper_arm_r": [43, 5, 2], "lower_arm_r": [-123, 0, 0], "hand_r": [16, -6, 0]}
            th = {"body": [8, -42 * big, 0, 0, -2.4 * u, 1.2 * u], "spine": [4, -14 * big, 0], "chest": [10, -32 * big, -6], "head": [-4, 62, 0], "upper_arm_r": [-66, -16, -76], "lower_arm_r": [-16, 0, 0], "hand_r": [14, -28, 0]}
            fu, fh = {"leg_l": [1.2, 0, -1.6], "leg_r": [-.6, 0, 2.6]}, {"leg_l": [.4, 0, -2.6], "leg_r": [-.8, 0, 4.4]}
            lw = [left(-66, 22, -70), left(-78, -20, -28), left(-74, -44, -60)]
        stroke(name, mix(up, clear if s < 0 else behind, lw[0]), fu, mix(hit, shield(-10, 40, -60), lw[1]), fh, mix(th, shield(10, 40, -54), lw[2]), fh, cyc)
    cut("left_cut", -1)                                    # named, as in the words he is told by, for the shoulder it starts from
    cut("right_cut", 1)
    cut("great_sweep", 1, 1.45, 1.9)
    # the great sweep is told from the right cut by height: he goes down behind it, his back to one, the blade by the floor
    low = {"upper_arm_r": [-46, 0, -8], "lower_arm_r": [-14, 0, 0], "body": [16, -58, 0, 0, -4.6 * u, -.8 * u], "chest": [14, -30, -4], "head": [-14, 78, 0]}
    for q in k.clips["great_sweep"]["keys"][1:3]:
        q["pose"].update({b: list(v) for b, v in low.items()})
    fc, fd = {"leg_l": [.4, 0, 1.6], "leg_r": [-1.2, 0, -5.0]}, {"leg_l": [.4, 0, 8.0], "leg_r": [-1.2, 0, -5.4]}
    aim = mix({"body": [6, -26, 0, 0, -3.2 * u, -4.2 * u], "spine": [4, -8, 0], "chest": [4, -14, 0], "head": [-10, 42, 0], "upper_arm_r": [-30, 0, -112], "lower_arm_r": [-96, 0, 0], "hand_r": [54, 14, 0]}, clear, left(-40, -40, -58))
    stroke("thrust",
           aim, fc,
           mix({"body": [8, -10, 0, 0, -3.0 * u, -1.6 * u], "spine": [4, -2, 0], "chest": [4, -4, 0], "head": [-12, 16, 0], "upper_arm_r": [20, 37, -20], "lower_arm_r": [-131, 0, 0], "hand_r": [4, 0, 0]}, shield(26, 22, -44), left(-60, -26, -40)), fc,
           mix({"body": [20, 16, 0, 0, -4.4 * u, 3.6 * u], "spine": [8, 8, 0], "chest": [10, 14, 0], "head": [-26, -28, 0], "upper_arm_r": [-88, 0, 4], "lower_arm_r": [-6, 0, 0], "hand_r": [4, 0, 0]}, shield(26, 22, -44), left(-60, -26, -40)), fd,
           early=[(.2, aim, fc)])                             # levelled first and drawn back after: half-way up it must not pass for the overhead
    # the false overhead: up it goes like the true one, but his eyes are on the floor where the blade will be; then he drops behind it
    q, w = k.clips["overhead"]["keys"], k.clips["great_sweep"]["keys"]
    lie = mix(copy.deepcopy(q[1]["pose"]), {"head": [26, 0, 0], "chest": [4, 0, 0]})
    down = copy.deepcopy(w[1]["pose"])
    half = {b: [r(lerp(x, y, .5), 2) for x, y in zip((lie.get(b, []) + [0] * 6)[:max(3, len(lie.get(b, [])), len(down.get(b, [])))], (down.get(b, []) + [0] * 6)[:6])] for b in sorted(lie.keys() | down.keys())}
    k.once("feint", [(0, guard, gf), (.28, lie, fa), (.45, copy.deepcopy(lie), fa), (.62, half, copy.deepcopy(w[1]["feet"])), (.78, down, copy.deepcopy(w[1]["feet"])), (1, copy.deepcopy(w[2]["pose"]), copy.deepcopy(w[2]["feet"]))], 1.7)
    return guard, gf


def _clips(k, two):
    u = k.u
    k.unsettled = True
    # at his post the haft stands on the floor beside him, and nothing of him moves: a statue does not breathe
    post = {"upper_arm_r": [-10, 0, -20], "lower_arm_r": [-14, 0, 0], "hand_r": [2, 0, 0], "head": [6, 0, 0], "chest": [2, 0, 0], "upper_arm_l": [-14, 0, 12], "lower_arm_l": [-36, 0, 0]}
    k.loop("plinth", post, None, 6.0)
    guard, gf = _strokes(k, two)
    k.loop("stand", guard, [{"bone": "chest", "ch": "rx", "amp": 1.6, "k": 1, "at": .1}, {"bone": "body", "ch": "y", "amp": .22 * u, "k": 1, "at": .1}, {"bone": "head", "ch": "ry", "amp": 3, "at": .4}, {"bone": "upper_arm_r", "ch": "rx", "amp": 1.8, "at": .2}, {"bone": "sway0", "ch": "rx", "amp": 2.0, "at": .5}], 3.8, feet=gf)
    # every step is set down and stood on before the next is lifted
    k.loop("walk", mix(guard, {"body": [3, 6, 0, 0, -.6 * u, 0]}), [{"bone": "body", "ch": "y", "amp": .75 * u, "k": 2, "at": .12}, {"bone": "body", "ch": "rz", "amp": 4.6, "at": .25}, {"bone": "chest", "ch": "ry", "amp": 6.0}, {"bone": "chest", "ch": "rx", "amp": 3.0, "k": 2, "at": .3},
                                                                    {"bone": "head", "ch": "rz", "amp": -3.0, "at": .25}, {"bone": "upper_arm_r", "ch": "rx", "amp": 3.5, "k": 2, "at": .35}, {"bone": "sway0", "ch": "rx", "amp": 5, "k": 2, "at": .2}, {"bone": "sway1", "ch": "rx", "amp": 6, "k": 2, "at": .4}], 1.9, stride=1.5)
    k.clips["walk"]["legs"] = {"duty": .66, "lift": r(2.3 * u, 2), "contact": {"leg_l": 0.0, "leg_r": .5}}
    k.once("step_down", [(0, post), (.25, mix(post, {"head": [-10, 0, 0], "chest": [-4, 0, 0]})), (.5, mix(guard, {"body": [10, 0, 6, 0, -1.0 * u, 1.0 * u]}), {"leg_r": [-.6, 5.0, 4.0]}), (.72, mix(guard, {"body": [14, -10, -3, 0, -3.4 * u, .6 * u], "head": [-8, 10, 0]}), gf), (1, guard, gf)], 1.1)
    k.once("reel", [(0, guard, gf), (.18, mix(guard, {"body": [-16, 18, 6, 0, -1.4 * u, -2.6 * u], "chest": [-18, 14, 8], "head": [-24, -10, 14], "upper_arm_r": [-6, 0, -58], "lower_arm_r": [-30, 0, 0], "upper_arm_l": [-20, 0, 58]}), {"leg_l": [.6, 0, 1.0], "leg_r": [-1.2, 0, -6.6]}),
                    (.6, mix(guard, {"body": [14, 6, 4, 0, -4.4 * u, -1.0 * u], "chest": [22, 6, 4], "head": [18, 0, 8], "upper_arm_r": [-20, 0, -30]}), {"leg_l": [.6, 0, 2.0], "leg_r": [-1.2, 0, -5.4]}), (1, guard, gf)], 1.2)
    knee = {"body": [6, 0, 0, 0, -8.6 * u, -1.6 * u], "spine": [8, 0, 0], "chest": [14, 0, 0], "neck": [10, 0, 0], "head": [30, 0, 0], "upper_arm_r": [-104, 0, -16], "lower_arm_r": [-26, 0, 0], "hand_r": [4, 0, 0], "upper_arm_l": [-38, 0, -2], "lower_arm_l": [-46, 0, 0], "sway0": [40, 0, 0], "sway1": [-36, 0, 0]}
    kf = {"leg_l": [.2, 0, 6.2], "leg_r": [-.2, .9, -8.2, 58]}
    if two:                                                # with the shield gone the hand is free: it holds the seal out to one
        knee.update({"upper_arm_l": [-128, 0, -8], "lower_arm_l": [-8, 0, 0], "hand_l": [0, 0, 0], "head": [-6, 0, 0], "neck": [-6, 0, 0]})
    k.once("kneel", [(0, guard, gf), (.16, mix(guard, {"body": [-8, 0, 4, 0, -1.0 * u, -.8 * u], "head": [-18, 0, 6]}), gf), (.42, mix(knee, {"body": [16, 0, -4, 0, 3.2 * u, 2.0 * u], "head": [-24, 0, 0]}), {"leg_l": [.2, 0, 6.0], "leg_r": [-.2, 0, -5.4, 24]}),
                     (.62, mix(knee, {"body": [8, 0, 0, 0, -.3 * u, .4 * u]}), kf), (.76, knee, kf), (1, mix(knee, {"neck": [10, 0, 0], "head": [20, 0, 0]}) if two else knee, kf)], 1.6)
    if not two:
        k.once("shield_falls", [(0, guard, gf), (.3, mix(guard, {"body": [-6, 20, 4, 0, -.6 * u, -1.0 * u], "upper_arm_l": [-32, 0, 46], "lower_arm_l": [44, 0, 0], "head": [-16, 24, 0]}), gf), (.6, mix(guard, {"upper_arm_l": [8, 0, 52], "lower_arm_l": [56, 0, 0], "head": [12, 20, 0]}), gf), (1, guard, gf)], 1.0)
    else:
        k.once("shield_falls", [(0, mix(guard, {"upper_arm_l": [22, 0, 82], "lower_arm_l": [42, 0, 0]}), gf), (.55, mix(guard, {"body": [-10, 0, 0, 0, .4 * u, -1.0 * u], "chest": [-12, 0, 0], "head": [-22, 0, 0], "upper_arm_r": [-14, 0, -22], "lower_arm_r": [-50, 0, 0], "upper_arm_l": [-18, 0, 30]}), gf), (1, guard, gf)], 1.2)
    _aim(k, two)
    return k


@boss
def vault_warden():
    return _clips(_body("vault_warden", "The Vault Warden, his great shield on his arm.", True), False)


@boss
def vault_warden_bare():
    return _clips(_body("vault_warden_bare", "The Vault Warden with his shield down and both hands on the haft.", False), True)


@boss
def vault_warden_shield():
    k = Kit("vault_warden_shield", "The Warden's shield where he let it fall.", .22)
    k.bone("body", [0, 8.9, 0])
    k.colors.update({"stone": "#87847a", "stone_deep": "#54524b", "stone_lite": "#a8a497", "stone_dark": "#3f3d38", "gold": "#a37d36", "gold_deep": "#5b4620", "verdigris": "#5f8374", "moss": "#5c6b33", "iron": "#70726f", "vein": "#22313a"})
    k.mat("stone", "stone", grain=.045, streak=7, top=.14, under=.30, edge=.12)
    k.mat("gold", "metal", grain=.14)
    k.mat("iron", "metal", grain=.1)
    k.mat("moss", "hair", grain=.24)
    k.mat("vein", "matte")
    _tower(k, [0, 8.9, 0], "body")
    k.tint("stone_deep", .55, mats=["stone"], spots={"scale": 3.4, "min": .56, "seed": 3})
    k.tint("stone_dark", .75, mats=["stone"], spots={"scale": .85, "min": .80, "seed": 21})
    k.tint("verdigris", .75, mats=["gold"], spots={"scale": 1.1, "min": .60, "seed": 5})
    k.unsettled = True
    k.loop("stand", {}, None, 4.0)
    k.once("fall", [(0, {}), (.3, {"body": [0, 0, -8]}), (.4, {"body": [0, 0, 24, 0, 1.0, 0]}), (.62, {"body": [0, 0, 84, 0, -6.6, 0]}), (.76, {"body": [0, 0, 78, 0, -5.6, 0]}), (.88, {"body": [0, 0, 89, 0, -7.4, 0]}), (1, {"body": [0, 0, 88, 0, -7.4, 0]})], .9)
    k.loop("down", {"body": [0, 0, 88, 0, -7.4, 0]}, None, 4.0)
    k.extra["grand"] = True
    return k
