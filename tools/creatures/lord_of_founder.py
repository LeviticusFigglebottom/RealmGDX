"""The lord of the family vault: the founder of a house, and the slab they laid on him.

He is posed by things and not by joints: every moment says where the slab stands, what each hand holds and where the maul is, in
the world; _Mason finds the arms for it, at close times, so that a slab that stands on the floor stands still while he moves."""
import copy

import falls
from lord_kit import *                                              # noqa: F401,F403
from monsters_lords import end_of, leaves, ring_of

SPECIES = {}
H = 38.0
SH, SW, ST = 28.0, 6.4, 1.15                                          # the slab: how high, half as wide, half as thick
RING, OUT = 19.0, 4.35                                                # the ring in its back: how far over its foot, and from the fist to its middle
MAUL = 14.6                                                           # from the fist to the middle of the maul's head
_END = {}


# ------------------------------------------------------------------ the slab

RUNES = [                                                             # letters nobody has: strokes in a field 1 wide and 2 high
    [(.5, 0, .5, 2), (0, 2, .5, 1.3), (.5, 1.3, 1, 2), (0, .55, 1, .55)],
    [(0, 0, 0, 2), (0, 1, 1, 2), (0, 1, 1, .35)],
    [(.5, 0, .5, 2), (.5, 1.75, 1, 1.2), (1, 1.2, .5, .65), (.5, .65, 0, .1)],
    [(0, 0, 1, 1), (1, 0, 0, 1), (0, 1, .5, 2), (1, 1, .5, 2)],
    [(1, 0, 1, 2), (1, 1.95, 0, 1.45), (1, 1.2, 0, .7)],
]


def _slab(k):
    gx, gy, gz = k.geo["grip"]
    x0, y0, z0 = gx, gy - RING, gz + OUT
    k.bone("slab", [gx, gy, gz], "hand_l")
    k.bone("ring", [gx, gy, z0 - ST], "slab")
    o = dict(lopsided=True)
    F = z0 + ST                                                       # its face
    B = z0 - ST
    p = lambda x, y, z=0.0: [r(x0 + x), r(y0 + y), r(F + z)]          # noqa: E731
    # the stone: wider at the head; one corner is off, and the edges have been knocked on every stair
    rows = [(28.0, -1.15, 5.15), (26.9, -.95, 5.45), (25.6, -.25, 6.2), (24.4, 0, 6.45), (17.3, .0, 6.35), (16.7, .30, 5.98), (15.5, .22, 6.02), (15.0, 0, 6.28), (8.6, 0, 6.15), (8.1, -.22, 5.9), (6.9, -.18, 5.92), (6.5, 0, 6.1), (2.0, 0, 6.0), (.9, .25, 5.6), (0, .42, 5.35)]
    k.slices("slab", "stone", "slab", [(y0 + y, x0 + x, z0, w, ST) for y, x, w in rows], c=.42, **o)
    # a raised border, and a gable over him: it is a house
    rim = dict(up=[0, 0, 1], **o)
    k.tube("slabrim_a", "stone", "slab", [p(5.55, 1.4) + [.30, .26], p(5.6, 6.6) + [.30, .26], p(5.85, 14.6) + [.30, .26]], **rim)
    k.tube("slabrim_a2", "stone", "slab", [p(5.72, 17.5) + [.30, .26], p(5.95, 23.2) + [.30, .26]], **rim)
    k.tube("slabrim_b", "stone", "slab", [p(-5.45, 1.0) + [.30, .26], p(-5.65, 9.6) + [.30, .26], p(-5.95, 23.6) + [.30, .26]], **rim)
    k.tube("slabfoot", "stone", "slab", [p(-5.4, .85) + [.28, .26], p(5.0, .85) + [.28, .26]], **rim)
    k.tube("slabgable", "stone", "slab", [p(-5.9, 23.4) + [.42, .40], p(-.1, 27.2) + [.42, .44], p(3.7, 24.8) + [.42, .38]], **rim)
    k.tube("slabgable2", "stone", "slab", [p(-4.5, 22.9) + [.22, .24], p(-.1, 25.8) + [.22, .26], p(4.3, 22.9) + [.22, .24]], **rim)
    # he himself, lying: a pillow, a flat cap, a beard cut square, his hands crossed on the maul's haft, his feet on a doorstep
    s = lambda n, m, q, **kw: k.slices(n, m, "slab", [(y0 + y, x0 + x, F + z, w, d) for y, x, z, w, d in q], **dict(o, **kw))      # noqa: E731
    s("effpillow", "stone", [(23.3, 0, .05, 2.5, .45), (20.0, 0, .05, 2.8, .45)], c=.3)
    s("effhead", "effigy", [(23.0, 0, .55, 1.0, .75), (21.6, 0, .62, 1.22, .95), (20.0, 0, .58, .95, .80)], c=.42)
    s("effcap", "effigy", [(23.55, 0, .5, 1.1, .85), (22.5, 0, .55, 1.42, 1.12)], c=.35)
    s("effbeard", "effigy", [(20.9, 0, 1.2, .95, .45), (19.2, 0, 1.0, .90, .42)], c=.15)
    k.tube("effnose", "effigy", "slab", [p(0, 22.0, 1.35) + [.16, .2], p(0, 21.2, 1.75) + [.24, .2]], **rim)
    for sg, sd in ((1, "a"), (-1, "b")):
        k.block("effeye" + sd, "cutdark", "slab", p(sg * .52, 21.85, 1.5), (.26, .12, .14), **o)
        k.tube("effarm" + sd, "effigy", "slab", [p(sg * 2.75, 18.6, .55) + [.78, .62], p(sg * 2.95, 15.6, .75) + [.70, .62], p(sg * 1.0, 14.7 + sg * .35, 1.35) + [.52, .46], p(sg * -.3, 15.3 + sg * .35, 1.5) + [.42, .40]], **rim)
        k.tube("efffold" + sd, "effigy", "slab", [p(sg * 1.5, 13.0, .85) + [.26, .3], p(sg * 1.75, 10.4, .85) + [.32, .32], p(sg * 1.95, 8.3, .8) + [.38, .34]], **rim)
        s("efffoot" + sd, "effigy", [(8.1, sg * 1.0, .55, .62, .62), (6.9, sg * 1.25, .7, .72, .8)], c=.2)
    s("effbody", "effigy", [(19.4, 0, .35, 2.5, .55), (18.2, 0, .45, 3.0, .78), (14.6, 0, .45, 2.45, .72), (13.2, 0, .45, 2.35, .70), (8.0, 0, .40, 3.0, .60)], c=.4)
    k.tube("effmaulhaft", "effigy", "slab", [p(0, 17.3, 1.62) + [.22, .24], p(0, 10.8, 1.38) + [.22, .24]], **rim)
    k.block("effmaulhead", "effigy", "slab", p(0, 10.4, 1.3), (1.25, .72, .55), **o)
    k.block("effstep", "stone", "slab", p(0, 6.35, .3), (3.4, .34, .6), **o)
    # his name, under his feet, cut deep and leaded once
    for i, strokes in enumerate(RUNES):
        cx = -4.55 + 2.0 * i
        for j, (a, b, c, d) in enumerate(strokes):
            k.tube("name%d%d" % (i, j), "lead", "slab", [p(cx + a * 1.2, 1.75 + b * 1.8, .06) + [.21, .10], p(cx + c * 1.2, 1.75 + d * 1.8, .06) + [.21, .10]], **rim)
    # a crack from the lost corner to his shoulder
    k.tube("slabcrack", "cutdark", "slab", [p(4.7, 26.0, .01) + [.13, .05], p(3.9, 23.9, .01) + [.13, .05], p(4.6, 22.0, .01) + [.11, .05], p(3.7, 19.7, .01) + [.07, .05]], **rim)
    # behind: never meant to be seen. Pick-marks, two iron cramps, and the ring they let it down by
    q = lambda x, y, z=0.0: [r(x0 + x), r(y0 + y), r(B - z)]          # noqa: E731
    for i, (x, y, l) in enumerate(((-3.9, 25.0, 2.4), (-1.0, 25.6, 1.9), (3.2, 22.6, 2.2), (-4.2, 13.4, 2.6), (3.4, 12.8, 2.0), (-1.2, 9.4, 2.5), (3.5, 7.2, 2.4), (-3.7, 5.2, 2.2), (.7, 4.0, 1.9), (-3.2, 21.0, 1.7))):
        k.tube("pick%d" % i, "cutdark", "slab", [q(x - l * .5, y - l * .3) + [.16, .06], q(x + l * .5, y + l * .3) + [.16, .06]], **rim)
    for i, y in enumerate((RING + 3.2, RING - 3.2)):
        k.block("cramp%d" % i, "iron", "slab", q(0, y, .12), (4.6, .55, .22), **o)
        for sg, sd in ((1, "a"), (-1, "b")):
            k.block("crampnail%d%s" % (i, sd), "iron", "slab", q(sg * 3.6, y, .38), (.34, .34, .2), c=.1, **o)
    k.block("ringplate", "iron", "slab", q(0, RING, .14), (1.5, 1.5, .22), c=.4, **o)
    k.tube("ringstaple", "iron", "ring", [q(0, RING + .62, .1) + [.24, .24], q(0, RING + .5, .75) + [.24, .24], q(0, RING - .5, .75) + [.24, .24], q(0, RING - .62, .1) + [.24, .24]], up=[1, 0, 0], **o)
    k.tube("ring", "iron", "ring", ring_of(x0, y0 + RING, r(B - 1.78), 1.45, .27, n=12), up=[1, 0, 0], **o)
    slab = ["slab*", "eff*"]
    k.tint("stone_deep", .75, ["slab*"], spots={"scale": 2.6, "min": .52, "seed": 3, "stretch": [1, .45, 1]}, space="part")
    k.tint("stone_pale", .5, slab, spots={"scale": 1.5, "min": .68, "seed": 12}, space="part")
    k.tint("stone_warm", .4, slab, spots={"scale": 3.2, "min": .60, "seed": 21}, space="part")
    k.tint("stone_deep", .8, ["slab"], n=[0, 0, -1], nmin=.5)
    k.tint("stone_pale", .8, ["slab"], y=[r(y0 + 24.8), r(y0 + 28.4)], x=[r(x0 + 3.2), 99], soft=.8)
    k.tint("stone_deep", .55, ["eff*"], spots={"scale": .9, "min": .5, "seed": 8, "stretch": [1, .25, 1]})
    k.tint("field", .8, ["slab"], n=[0, 0, 1], nmin=.5, y=[r(y0 + 6.7), r(y0 + 22.6)], x=[r(x0 - 5.4), r(x0 + 5.4)], soft=.6)
    k.tint("stone", .9, ["slab"], n=[0, 0, 1], nmin=.5, y=[r(y0 + 1.2), r(y0 + 6.0)], x=[r(x0 - 5.2), r(x0 + 5.2)])
    k.tint("lichen", .75, ["slab*"], spots={"scale": .9, "min": .78, "seed": 31}, y=[r(y0 + 9), 99])
    k.tint("moss", .85, ["slab*"], spots={"scale": 1.3, "min": .56, "seed": 17}, y=[r(y0 + 21.5), 99], x=[-99, r(x0 - 3.0)])
    k.tint("moss", .85, ["slab*"], spots={"scale": 1.0, "min": .60, "seed": 44}, n=[0, 0, -1], nmin=.5, y=[r(y0 + 6), r(y0 + 28)])
    k.tint("earth", .85, ["slab*", "name*"], y=[-99, r(y0 + 1.5)], spots={"scale": 1.0, "min": .42, "seed": 6})
    k.tint("earth", .5, ["slab"], n=[0, 0, -1], nmin=.5, spots={"scale": 2.4, "min": .56, "seed": 9})
    k.tint("lead_pale", .8, ["name*"], spots={"scale": .8, "min": .55, "seed": 5})
    k.tint("cutdark", .7, ["name*"], spots={"scale": .9, "min": .66, "seed": 15})


GRIT = [(3.2, 28.0, .47), (-3.6, 31.0, .52), (.4, 34.5, .56), (4.4, 32.5, .62), (-1.6, 27.0, .66), (-4.2, 35.5, .70), (2.2, 36.5, .74)]      # where each lies down (left, ahead), and when it lets go


def _grit(k):
    """Earth and small stones out of the slab's lower edge. They wait inside him; they fall only when the slab will truly come down."""
    y = k.geo["hip"] + 1.4
    for i in range(len(GRIT)):
        b = "sway_grit%d" % i
        k.bone(b, [0, y, 0], "body")
        for j in range(4):
            a = 1.1 * i + j * math.tau / 4
            w = (.62, .42, .52, .34)[(i + j) % 4]
            k.block("grit%d_%d" % (i, j), ("earth", "stone", "earth", "stone")[(i + j) % 4], b, [r(math.sin(a) * (1.0 + .35 * (j % 2))), r(y + w * .62), r(math.cos(a) * 1.15)], (w, w * .62, w * .85), c=r(w * .3), rot=[0, 37 * (i + j), 0], taper=.75, lopsided=True)


def _trickle(P):
    """Under the lifted slab they let go of its lower edge, run on over the floor and lie where it will land; and the slab takes them with it."""
    k = P.k

    def lay(name, own, where):
        c = k.clips[name]
        ks = c["keys"]
        T = sorted({round(t, 4) for t in [q["t"] for q in ks] + own})
        T = [t for i, t in enumerate(T) if not i or t - T[i - 1] > .0008]
        out, i = [], 0
        for t in T:
            while i < len(ks) - 2 and t > ks[i + 1]["t"]:
                i += 1
            a, b = ks[i], ks[i + 1]
            u = min(1.0, max(0.0, (t - a["t"]) / (b["t"] - a["t"])))
            mix_ = lambda w: {n: [lerp(x, y, u) for x, y in zip(a[w][n], b[w][n])] for n in a[w]}      # noqa: E731
            q = {"t": t, "pose": mix_("pose"), "feet": mix_("feet")}
            Rb, ob = P.world(q["pose"], q["feet"], None, t)["body"]
            for g in range(len(GRIT)):
                n = "sway_grit%d" % g
                w = where(g, t, q)
                q["pose"][n] = [0] * 6
                if w is not None:                                      # they lie level, however he stands
                    d = Rb.T @ (np.array(w, float) - ob) - (P.at[n] - P.at["body"])
                    q["pose"][n] = [r(x, 2) for x in eulers(Rb.T, [0, 0, 0])] + [r(x, 3) for x in d]
            out.append(q)
        c["keys"] = out

    def edge(q, x):
        R, o = P.world(q["pose"], q["feet"], None, q["t"])["slab"]
        return o + R @ np.array([x, -RING - .2, OUT])

    def falls_(g, t, q):
        x, z, at = GRIT[g]
        if t < at:
            return None
        e = edge(q, x)
        u = (t - at) / .20
        if u <= 1:                                                     # down, and a little ahead
            return [x, e[1] * (1 - u * u) + .02, lerp(e[2], e[2] + 6.0, u)]
        v = min(1.0, (t - at - .20) / .055)                            # and it runs on, in one low hop
        return [x, .02 + 1.6 * math.sin(math.pi * v), lerp(e[2] + 6.0, z, 1 - (1 - v) ** 2)]
    own = []
    for x, z, at in GRIT:
        own += [at - .002, at] + [at + .20 * i / 4 for i in range(1, 5)] + [at + .2275, at + .255]
    lay("rear", [t for t in own if t <= 1], falls_)
    lay("strike", [LAND - .004, LAND + .004], lambda g, t, q: [GRIT[g][0], .02, GRIT[g][1]] if t < LAND + .003 else None)


def _maul(k):
    """The foundation maul: a block of the first stone, bound in iron, on an ash haft; a thong at the end of it."""
    gx, gy, gz = k.geo["grip"]
    x, y, z = -gx, gy, gz
    k.bone("maul", [x, y, z], "hand_r")
    o = dict(lopsided=True)
    k.tube("maulhaft", "wood", "maul", [[x, y, z - 2.3, .42, .42], [x, y + .08, z + 3, .34, .36], [x, y - .06, z + 9, .36, .38], [x, y, z + MAUL + 1.9, .42, .42]], **o)
    k.tube("maulwrap", "hide", "maul", [[x, y, z - 1.6, .48, .48], [x, y, z + 1.9, .44, .46]], **o)
    k.along("maulend", "iron", "maul", [(z - 2.7, x, y, .42, .42), (z - 2.2, x, y, .56, .56)], c=.15, **o)
    e = z + MAUL
    k.slices("maulhead", "stone", "maul", [(y + 3.3, x, e, 1.55, 1.75), (y + 2.6, x, e, 1.85, 2.05), (y - 2.5, x, e, 1.85, 2.05), (y - 3.4, x, e + .1, 1.45, 1.6)], c=.5, **o)
    for i, d in enumerate((1.75, -1.75)):
        k.slices("maulband%d" % i, "iron", "maul", [(y + d + .48, x, e, 2.02, 2.22), (y + d - .48, x, e, 2.02, 2.22)], c=.55, two_sided=True, caps=[False, False], **o)
    k.block("maulwedge", "iron", "maul", [x, y, e + 2.3], (.62, .5, .3), **o)
    k.tube("maulthong", "hide", "maul", [[x, y, z - 2.3, .12, .12], [x + .7, y + .1, z - 3.2, .12, .12], [x, y + .2, z - 4.0, .12, .12], [x - .7, y + .1, z - 3.2, .12, .12], [x, y, z - 2.3, .12, .12]], **o)
    k.tint("stone_deep", .7, ["maulhead"], spots={"scale": 1.2, "min": .5, "seed": 14})
    k.tint("stone_pale", .7, ["maulhead"], y=[y + 2.7, 99])
    k.tint("stone_pale", .7, ["maulhead"], y=[-99, y - 2.8])
    k.tint("wood_deep", .7, ["maulhaft"], spots={"scale": .8, "min": .5, "seed": 2})


# ------------------------------------------------------------------ the man

def _head(k):
    """Leather over a big skull, a mason's cap of felt, the band they tied his jaw up with, and a coin on each eye."""
    g = k.geo
    hy, hz, hw, hh, hd = [g[q] for q in ("hy", "hz", "hw", "hh", "hd")]
    fz = hz + hd
    k.slices("skull", "skin", "head", [(hy + hh, 0, hz - hd * .14, hw * .62, hd * .60), (hy + hh * .72, 0, hz - hd * .06, hw * .94, hd * .90), (hy + hh * .30, 0, hz, hw * 1.0, hd * .95), (hy, 0, hz - hd * .02, hw * .93, hd * .88),
                                       (hy - hh * .30, 0, hz, hw * .98, hd * .86), (hy - hh * .52, 0, hz + hd * .02, hw * .78, hd * .84)], c=hw * .38, top=.82)
    k.along("brow", "skin", "head", [(fz - hd * .35, 0, hy + hh * .27, hw * .92, .55), (fz + hd * .10, 0, hy + hh * .24, hw * .86, .48), (fz + hd * .20, 0, hy + hh * .20, hw * .72, .28)])
    k.along("pit_l", "pit", "head", [(fz - hd * .3, hw * .46, hy + hh * .02, hw * .40, .72), (fz - hd * .03, hw * .46, hy + hh * .01, hw * .37, .66)])
    # the light is behind the coin: a thin ring of it shows
    k.bone("wick", [0, hy, fz], "head")
    k.along("eyelight_l", "look", "wick", [(fz - hd * .1, hw * .45, hy + hh * .0, .30, .25), (fz + .02, hw * .45, hy + hh * .0, .30, .25)], c=.18)
    k.along("coin_l", "coin", "head", [(fz - hd * .1, hw * .45, hy + hh * .0, .20, .16), (fz + .12, hw * .45, hy + hh * .0, .20, .16)], c=.16)
    k.along("cheek_l", "skin", "head", [(fz - hd * .45, hw * .72, hy - hh * .20, hw * .28, .36), (fz + hd * .06, hw * .58, hy - hh * .22, hw * .24, .28)])
    k.tube("nose", "skin", "head", [[0, hy + hh * .14, fz - hd * .05, .30, .24], [.0, hy - hh * .05, fz + hd * .20, .34, .28], [0, hy - hh * .24, fz + hd * .30, .46, .30], [0, hy - hh * .32, fz + hd * .02, .36, .18]], up=[0, 0, 1])
    k.along("hollow_l", "deep", "head", [(fz - hd * .62, hw * .74, hy - hh * .46, hw * .24, .50), (fz - hd * .10, hw * .60, hy - hh * .46, hw * .22, .44)])
    # the lips are dried shut over the teeth: two thin ridges and the crack between
    k.along("lipup", "skin", "head", [(fz - hd * .3, 0, hy - hh * .44, hw * .46, .20), (fz + hd * .05, 0, hy - hh * .44, hw * .36, .17)])
    k.along("lipcrack", "pit", "head", [(fz - hd * .3, 0, hy - hh * .535, hw * .46, .08), (fz + hd * .035, 0, hy - hh * .535, hw * .37, .07)])
    k.along("liplow", "skin", "jaw", [(fz - hd * .3, 0, hy - hh * .62, hw * .42, .17), (fz + hd * .06, 0, hy - hh * .62, hw * .32, .14)])
    k.slices("jaw", "skin", "jaw", [(hy - hh * .56, 0, hz + hd * .10, hw * .84, hd * .80), (hy - hh * .82, 0, hz + hd * .14, hw * .86, hd * .80), (hy - hh * 1.06, 0, hz + hd * .22, hw * .62, hd * .62)], c=hw * .22, top=.84)
    # a beard cut off square, with the lime still in it
    k.slices("beard", "hair", "jaw", [(hy - hh * .72, 0, fz - hd * .22, hw * .78, hd * .36), (hy - hh * 1.0, 0, fz - hd * .06, hw * .86, hd * .38), (hy - hh * 1.62, 0, fz + hd * .02, hw * .70, hd * .30)], c=.35, two_sided=True)
    k.fringe(["beard"], hy - hh * 1.42, hy - hh * 1.62)
    k.tube("whisker_l", "hair", "head", [[.12, hy - hh * .33, fz + hd * .12, .24, .22], [hw * .42, hy - hh * .42, fz + hd * .06, .28, .24], [hw * .66, hy - hh * .74, fz - hd * .12, .26, .22]], up=[0, 0, 1])
    # the jaw-band: under the chin, up before the ears, knotted on the crown over the cap
    k.tube("jawband", "linen", None, [[hw * .10, hy + hh * 1.30, hz - .1, .22, .62], [hw * .86, hy + hh * 1.0, hz - .05, .20, .84], [hw * 1.16, hy + hh * .35, hz, .18, .82], [hw * 1.08, hy - hh * .5, hz + .2, .18, .82], [hw * .72, hy - hh * 1.12, hz + .5, .2, .84], [0, hy - hh * 1.26, hz + .6, .2, .7],
                                    [-hw * .72, hy - hh * 1.12, hz + .5, .2, .84], [-hw * 1.08, hy - hh * .5, hz + .2, .18, .82], [-hw * 1.16, hy + hh * .35, hz, .18, .82], [-hw * .86, hy + hh * 1.0, hz - .05, .20, .84], [-hw * .10, hy + hh * 1.30, hz - .1, .22, .62]],
           bones=["head"] * 4 + ["jaw"] * 3 + ["head"] * 4, up=[0, 0, 1], lopsided=True)
    k.block("jawknot", "linen", "head", [0, hy + hh * 1.34, hz - .1], (.62, .42, .58), c=.15, rot=[0, 24, 8], lopsided=True)
    for i, (dx, l) in enumerate(((.9, 1.6), (-.6, 2.3))):
        k.tube("jawend%d" % i, "linen", "head", [[dx * .3, hy + hh * 1.36, hz - .2, .30, .12], [dx * 1.4, hy + hh * 1.42, hz - .9, .34, .1], [dx * 1.9, hy + hh * 1.42 - l * .55, hz - 1.5, .26, .08]], up=[0, 1, 0], lopsided=True)
    # what grew into him down there: a root out of the temple over the cheek into the beard, a thinner one from the ear, moss and earth in the sockets' corners
    k.tube("rootface_a", "wood", "head", [[-hw * .96, hy + hh * .52, fz - hd * .42, .20, .20], [-hw * .97, hy + hh * .16, fz - hd * .12, .22, .20], [-hw * .80, hy - hh * .24, fz + hd * .12, .20, .18], [-hw * .74, hy - hh * .62, fz + hd * .10, .14, .13], [-hw * .46, hy - hh * .98, fz + hd * .26, .05, .05]], lopsided=True)
    k.tube("rootface_b", "wood", "head", [[-hw * .84, hy - hh * .14, fz + hd * .06, .13, .12], [-hw * .52, hy - hh * .30, fz + hd * .16, .10, .10], [-hw * .30, hy - hh * .27, fz + hd * .24, .04, .04]], lopsided=True)
    k.tube("rootface_c", "wood", "head", [[hw * 1.04, hy + hh * .30, hz + hd * .30, .15, .15], [hw * .98, hy - hh * .10, fz - hd * .34, .15, .14], [hw * .84, hy - hh * .55, fz - hd * .08, .05, .05]], lopsided=True)
    k.block("facemoss", "moss", "head", [hw * .80, hy - hh * .16, fz - hd * .06], (.42, .30, .34), c=.12, rot=[10, 24, -14], lopsided=True)
    k.block("faceearth", "earth", "head", [-hw * .74, hy + hh * .28, fz + hd * .02], (.46, .24, .30), c=.1, rot=[0, -18, 12], lopsided=True)
    # the cap
    k.slices("cap", "felt", "head", [(hy + hh * 1.16, 0, hz - .3, hw * .86, hd * .84), (hy + hh * .94, 0, hz - .22, hw * 1.12, hd * 1.08), (hy + hh * .50, 0, hz - .10, hw * 1.14, hd * 1.10)], c=hw * .4)
    k.slices("capfold", "felt", "head", [(hy + hh * .72, 0, hz - .1, hw * 1.20, hd * 1.18), (hy + hh * .40, 0, hz - .08, hw * 1.24, hd * 1.20)], c=hw * .4, two_sided=True, caps=[False, False])
    k.along("ear_l", "skin", "head", [(hz - hd * .30, hw * 1.05, hy - hh * .06, .18, .62), (hz + hd * .06, hw * 1.0, hy - hh * .10, .16, .5)], c=.08)
    k.tint("deep", .75, ["skull"], y=[hy - hh * .5, hy - hh * .22], ax=[hw * .4, 99], soft=.5)
    k.tint("deep", .7, ["skull"], y=[hy + hh * .05, hy + hh * .42], ax=[hw * .74, 99], soft=.4)
    k.tint("deep", .55, ["lipup", "liplow"], spots={"scale": .35, "min": .5, "seed": 41, "stretch": [.3, 2, 1]})
    k.tint("hair_deep", .6, ["beard", "whisker_*"], spots={"scale": .5, "min": .5, "seed": 6, "stretch": [1, .3, 1]})
    k.tint("lime", .6, ["beard"], spots={"scale": .8, "min": .62, "seed": 16})


def boss_house_founder():
    k = Kit("boss_house_founder", "The founder: he built the house with his own hands and they put him under it. Broad, bowed and dry as harness, his jaw tied up and a coin on each eye, he carries his own tomb slab before him by the ring they let it down with. On it he lies carved, with his name under his feet: as long as the name looks at you, he means what he shows.", .22, 1.07)
    biped(k, H=H, hip=.465, sh=5.5, shy=.765, fore=(1.3, 3.2), chest=(4.5, 3.0), waist=(3.7, 2.5), hips=(3.5, 2.4), hipx=2.15, arm=.365, thick=1.14, splay=.6, hand=1.26, claw=0, fingers=4, foot=(1.15, 2.6, .72), toes=0, round=.46,
          head=(2.05, 2.45, 2.2), neck_y=29.8, head_y=32.4, arm_r=(1.04, .82, .98, .68), leg_r=(1.28, .98, 1.0, .72), foot_mat="hide", trouser="linen")
    std_mats(k, skin="#7b705c", deep="#453c30", light="#9d9381", hair="#7d7768", hair_deep="#4b463b", linen="#80745c", linen_deep="#524736", linen_pale="#9f937a", coat="#8a733c", coat_deep="#574725", coat_pale="#a59262", sign="#2b2420", felt="#38352d", felt_deep="#211f1a", hide="#3a2a1c", hide_deep="#21170f", iron="#4b4a47", iron_deep="#2b2927", rust="#69422a",
             stone="#74736a", stone_deep="#56554d", stone_pale="#96938a", stone_warm="#7a705e", effigy="#a19d8e", field="#4d4c45", cutdark="#26241f", lead="#1f1d1a", lead_pale="#8a7440", lichen="#8d8a5c", moss="#4b5a2a", moss_pale="#6f7c3a", earth="#3b2b1c", earth_pale="#574229", wood="#57422b", wood_deep="#33251a", bronze="#7a5a2b", bronze_deep="#3f2d17", bronze_pale="#a88547",
             coin="#a08048", pit="#0f0b08", look="#ffc878", tooth="#a8946c", lime="#b5ad99")
    for m, kd, f in (("linen", "cloth", dict(grain=.13, streak=3)), ("coat", "cloth", dict(grain=.13, streak=4)), ("sign", "cloth", dict(grain=.12)), ("felt", "cloth", dict(grain=.16)), ("hide", "leather", {}), ("iron", "metal", dict(grain=.16)), ("stone", "stone", dict(grain=.15, streak=1, edge=.09)), ("effigy", "stone", dict(grain=.12, streak=1, edge=.10)),
                     ("moss", "leaf", dict(grain=.28)), ("earth", "matte", dict(grain=.26, streak=1)), ("wood", "matte", dict(grain=.16)), ("bronze", "metal", dict(grain=.13)), ("coin", "metal", dict(grain=.1)), ("hair", "hair", dict(grain=.2)), ("tooth", "matte", {}), ("deep", "matte", {})):
        k.mat(m, kd, **f)
    for m, kd in (("cutdark", "matte"), ("lead", "metal"), ("pit", "matte"), ("look", "ember")):
        k.mat(m, kd, grain=.08 if m == "lead" else 0, top=0, under=0, edge=0)
    g = k.geo
    hip, wy, cy, sy, fs, hy, hz, sh = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "hy", "hz", "sh")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    kn, ank, fx = g["knee"], g["ank"], g["foot"][0]
    one_hand(k, ["finger*", "palm_l", "thumb_l"])
    fingers_that_open(k, "l")
    fingers_that_open(k, "r")
    _head(k)
    # the surcoat: a tube to the belt, then a tail before and a tail behind
    rowf = lambda y, x, z, w, d, b: (y, x, z, w, d, {"bone": b})      # noqa: E731
    k.slices("coat", "coat", "chest", [rowf(sy + 1.2, 0, fs * .8, 3.6, 2.6, "chest"), rowf(sy - .4, 0, fs * .8, 5.15, 3.4, "chest"), rowf(cy + .4, 0, fs * .6, 5.0, 3.5, "chest"), rowf(wy + .4, 0, .15, 4.25, 3.05, "spine"), rowf(hip + .8, 0, .05, 4.1, 2.95, "body"), rowf(hip - .6, 0, 0, 4.15, 3.0, "body")], c=1.35, two_sided=True, caps=[False, False])
    k.cut(["coat"], z=[fs + 1.4, 99], ax=[0, 1.7], y=[sy - .7, 99])
    k.cut(["coat"], spots={"scale": 1.9, "min": .80, "seed": 23}, y=[hip + 1, sy - .5])
    for n, z, d in (("f", 2.6, 1), ("b", -2.6, -1)):
        k.bone("sway_" + n, [0, hip + .2, z], "body")
        k.slices("tail" + n, "coat", "sway_" + n, [(hip + .5, 0, z + d * .30, 3.7, .24), (hip - 4.5, 0, z + d * .55, 4.1, .22), (hip - 9.5, 0, z + d * .75, 4.4, .20)], two_sided=True, caps=[False, False])
        k.fringe(["tail" + n], hip - 6.6, hip - 9.6)
    k.cut(["tailf", "tailb"], spots={"scale": 1.5, "min": .74, "seed": 4, "stretch": [1.4, .5, 1]}, y=[0, hip - 3])
    # the sign of his house on the breast: a gable over a door
    # below the belt, where neither the chain nor the key hangs before it
    k.slices("signroof", "sign", "sway_f", [(hip + .15, 0, 3.10, .10, .13), (hip - 2.75, 0, 3.32, 3.05, .13)], c=.02, lopsided=False)
    k.slices("signeave", "sign", "sway_f", [(hip - 2.70, 0, 3.34, 3.45, .14), (hip - 3.15, 0, 3.36, 3.45, .14)], c=.05)
    k.slices("signdoor", "sign", "sway_f", [(hip - 3.75, 0, 3.38, .95, .13), (hip - 4.05, 0, 3.40, 1.25, .13), (hip - 6.45, 0, 3.50, 1.25, .13)], c=.05)
    k.tint("coat_deep", .6, ["sign*"], spots={"scale": .5, "min": .66, "seed": 9, "stretch": [1, .2, 1]})
    # a mason's apron strap and belt, and his tools at it: a plumb that still hangs true, a square, dividers
    k.slices("belt", "hide", "body", [(hip + 2.4, 0, .1, 4.35, 3.2), (hip + 1.2, 0, .1, 4.38, 3.22)], c=1.25)
    k.block("buckle", "iron", "body", [0, hip + 1.8, 3.42], (.95, .82, .2), c=.2)
    k.block("bucklehole", "pit", "body", [0, hip + 1.8, 3.58], (.5, .38, .08))
    k.bone("sway_plumb", [-3.75, hip + 1.5, 3.4], "body")
    k.tube("plumbline", "linen", "sway_plumb", [[-3.75, hip + 1.5, 3.5, .13, .13], [-3.75, hip - 4.6, 3.55, .13, .13]], lopsided=True)
    k.slices("plumbbob", "bronze", "sway_plumb", [(hip - 4.4, -3.75, 3.55, .30, .30), (hip - 5.0, -3.75, 3.55, .66, .66), (hip - 5.9, -3.75, 3.55, .58, .58), (hip - 7.2, -3.75, 3.55, .05, .05)], c=.2, lopsided=True)
    k.bone("sway_tools", [-4.3, hip + 1.6, .6], "body")
    k.tube("square_a", "iron", "sway_tools", [[-4.65, hip + 1.6, .5, .14, .34], [-4.95, hip - 4.6, .5, .14, .34]], up=[0, 0, 1], lopsided=True)
    k.tube("square_b", "iron", "sway_tools", [[-4.95, hip - 4.3, .5, .14, .34], [-4.95, hip - 4.3, 3.4, .14, .34]], lopsided=True)
    # arms: bare leather, wound from the wrist half way up; the one that carries has a pad of hide
    for i, t in enumerate((.14, .33, .52, .71, .90)):
        x, y, z = [lerp(a, b, t) for a, b in zip((ex, ey, ez), (wx, wyy, wz))]
        w = lerp(1.66, 1.18, t) + (.0, .05, -.03, .04, .0)[i]
        k.slices("wind%d_l" % i, "linen", "lower_arm_l", [(y + .72, x, z, w, w * 1.05, {"tilt": (5, 9, -4, 7, 3)[i]}), (y - .66, x, z, w * .98, w * 1.04, {"tilt": (5, 9, -4, 7, 3)[i]})], c=.4, two_sided=True, caps=[False, False])
    for i, t in enumerate((.66,)):
        x, y, z = [lerp(a, b, t) for a, b in zip((ax, ay, az), (ex, ey, ez))]
        k.slices("upwind%d_l" % i, "linen", "upper_arm_l", [(y + .9, x, z, 1.60, 1.72), (y - .8, x, z, 1.46, 1.56)], c=.45, two_sided=True, caps=[False, False])
    k.slices("coatarm_l", "coat", "upper_arm_l", [(ay + 1.35, ax - .4, az, 1.25, 1.55), (ay - .2, ax + .1, az, 1.65, 1.75), (ay - 2.7, ax + .3, az, 1.62, 1.72)], c=.5, two_sided=True, caps=[True, False])
    k.fringe(["coatarm_*"], ay - 1.2, ay - 2.8)
    # ends of the winding that have come loose
    for i, (b, x, y, z, l) in enumerate((("lower_arm_r", -wx - .3, wyy + 1.6, wz - .8, 4.6), ("upper_arm_l", ex + .8, ey + 1.0, ez - .6, 3.4), ("chest", -3.2, cy - 1.0, -2.6, 5.2))):
        k.bone("sway_rag%d" % i, [x, y, z], b)
        k.tube("ragend%d" % i, "linen", "sway_rag%d" % i, [[x, y, z, .42, .10], [x + .15, y - l * .5, z - .2, .44, .09], [x - .1, y - l, z - .15, .30, .06]], up=[0, 0, 1], lopsided=True)
    # earth and roots in the joints: they are what holds him together
    for i, (b, q, sd) in enumerate((("upper_arm_l", (ex, ey, ez), 1), ("upper_arm_r", (-ex, ey, ez), -1))):
        x, y, z = q
        k.block("jointearth%d" % i, "earth", b, [x + sd * .55, y + .35, z - .55], (1.05, .85, .95), c=.35, rot=[12, 20 * sd, 8], lopsided=True)
        k.tube("jointroot%d" % i, "wood", b, [[x + sd * 1.2, y + 2.6, z + .5, .20, .20], [x + sd * 1.65, y + .9, z + .8, .22, .20], [x + sd * 1.1, y - .3, z + 1.25, .06, .06]], lopsided=True)
    for i, (b, sd) in enumerate((("hand_l", 1), ("hand_r", -1))):
        k.block("wristearth%d" % i, "earth", b, [sd * wx, wyy - .25, wz - .3], (.86, .42, .92), c=.25, rot=[0, 15, 6 * sd], lopsided=True)
        k.tube("handroot%d" % i, "wood", b, [[sd * (wx + .75), wyy + .1, wz - .2, .14, .14], [sd * (wx + .72), wyy - 1.0, wz + .35, .14, .13], [sd * (wx + .45), wyy - 2.0, wz + .55, .05, .05]], lopsided=True)
    # legs wound too, and boots that were good ones
    for i in range(4):
        y = ank + 2.2 + i * 1.75
        k.slices("shinwind%d_l" % i, "linen", "leg_l1", [(y + .62, g["hx"] * 1.11, -.15, 1.50 + .06 * i, 1.64 + .06 * i), (y - .62, g["hx"] * 1.11, -.15, 1.52 + .06 * i, 1.66 + .06 * i)], c=.45, two_sided=True, caps=[False, False])
    k.slices("boot_l", "hide", "leg_l1", [(ank + 2.5, fx, -.2, 1.68, 1.82), (ank + .2, fx, -.15, 1.12, 1.35)], c=.4, two_sided=True)
    k.block("sole_l", "hide", k.foot_bone, [fx, .2, .75], (1.5, .2, 3.2), c=.1)
    # what he brought up with him: earth on the shoulders, moss on that, a root or two and some grass
    k.slices("gravearth", "earth", "chest", [(sy + 2.7, 0, fs - .9, 2.7, 1.5), (sy + 1.9, 0, fs - .8, 5.2, 2.5), (sy + .4, 0, fs - .9, 6.7, 3.0), (sy - 1.4, 0, fs - 1.3, 6.5, 2.9)], c=1.3, two_sided=True)
    k.cut(["gravearth"], z=[fs + .9, 99], ax=[0, 2.9])
    k.fringe(["gravearth"], sy + .3, sy - 1.4)
    for i, (x, y, z, a, b, c) in enumerate(((5.5, 1.75, -.3, 1.5, .7, 1.4), (3.5, 2.5, -1.5, 1.2, .6, 1.1), (-5.0, 1.85, -.6, 1.7, .75, 1.5), (-3.0, 2.65, -1.7, 1.1, .5, 1.1), (6.7, .5, -.7, .8, .8, 1.1), (-6.5, .55, .2, .9, .9, 1.0), (.4, 2.9, -2.3, 1.3, .6, .9))):
        k.block("mossclump%d" % i, "moss" if i % 3 else "earth", "chest", [x, sy + y, fs + z], (a, b, c), c=.4, rot=[0, 23 * i, 7 * (-1) ** i], taper=.72, lopsided=True)
    for i, (x, y, z, l, dx) in enumerate(((5.4, 2.3, -.4, 1.7, .5), (5.9, 2.3, -.1, 1.2, .8), (4.9, 2.4, -.9, 1.4, -.4), (-5.2, 2.4, -.7, 1.3, -.6))):
        k.tube("grass%d" % i, "moss", "chest", [[x, sy + y, fs + z, .16, .14], [x + dx * .4, sy + y + l * .6, fs + z, .12, .1], [x + dx * 1.2, sy + y + l, fs + z + .3, .04, .04]], lopsided=True)
    k.bone("sway_root", [-6.2, sy + .3, fs + .6], "chest")
    for i, (x, l, dz) in enumerate(((-6.6, 5.4, .5), (-5.7, 3.6, 1.1))):
        k.tube("rootend%d" % i, "wood", "sway_root", [[x + .4, sy + 1.0, fs + .4, .26, .26], [x, sy - l * .4, fs + 1.6 + dz * .3, .2, .2], [x + .3, sy - l * .75, fs + 1.7 + dz, .13, .13], [x - .1, sy - l, fs + 1.8 + dz, .05, .05]], lopsided=True)
    _chain(k)
    _slab(k)
    _grit(k)
    _maul(k)
    k.armed = False
    # what the years did
    leather = ["neck", "torso", "arm_*", "skull", "jaw", "brow", "cheek_*", "nose", "ear_*", "palm_*", "rgt_*", "open*", "tip*", "thumb_*"]
    k.tint("deep", .45, leather, spots={"scale": 1.2, "min": .54, "seed": 5, "stretch": [1, .55, 1]})
    k.tint("light", .7, leather, n=[0, 1, .1], nmin=.25, spots={"scale": .8, "min": .40, "seed": 11})
    k.tint("light", .5, leather, spots={"scale": .9, "min": .68, "seed": 12})
    k.tint("lime", .4, ["skull", "brow", "cheek_*", "nose", "jaw"], spots={"scale": .5, "min": .5, "seed": 47})
    k.tint("earth", .7, ["skull", "brow"], x=[-9, -.9], spots={"scale": .6, "min": .52, "seed": 48})
    k.tint("earth_pale", .4, leather, spots={"scale": 1.6, "min": .60, "seed": 14})
    k.tint("deep", .7, ["arm_*", "neck"], spots={"scale": .5, "min": .66, "seed": 19, "stretch": [.4, 3, .4]})
    k.tint("lime", .55, leather, n=[0, 1, .25], nmin=.1, spots={"scale": .6, "min": .50, "seed": 43})
    k.tint("earth", .7, [n for n in leather if n not in ("skull", "brow", "cheek_*", "nose")], spots={"scale": .75, "min": .66, "seed": 44, "stretch": [1, 1.6, 1]})
    k.tint("earth", .7, ["tip*", "open*", "rgt_*", "thumb_*"], spots={"scale": .5, "min": .54, "seed": 45})
    k.tint("pit", .7, ["arm_*", "neck", "skull", "cheek_*", "brow", "palm_*"], spots={"scale": .32, "min": .76, "seed": 46, "stretch": [.35, 3.5, .35]})
    k.tint("coat_deep", .7, ["coat*", "tail*"], spots={"scale": 1.5, "min": .56, "seed": 3, "stretch": [1.2, .16, 1.2]})
    k.tint("coat_pale", .5, ["coat*", "tail*"], spots={"scale": 1.0, "min": .66, "seed": 8, "stretch": [1.2, .2, 1.2]})
    k.tint("coat_deep", .9, ["tail*"], y=[-9, hip - 5.5], soft=3)
    k.tint("sign", .8, ["tail*"], y=[hip - 6.2, hip - 5.6], spots={"scale": .8, "max": .62, "min": -1, "seed": 2})
    k.tint("earth", .6, ["coat*", "tail*"], spots={"scale": 1.4, "min": .74, "seed": 28})
    k.tint("earth", .7, ["coat", "coatarm_*"], y=[sy - 2.2, 99], soft=3.0)
    wound = ["wind*", "upwind*", "shinwind*", "leg_*", "ragend*", "jawband", "jawknot", "jawend*"]
    k.tint("linen_deep", .6, wound, spots={"scale": .8, "min": .56, "seed": 13, "stretch": [.5, 1.4, .5]})
    k.tint("linen_pale", .7, ["jawband", "jawknot"])
    k.tint("linen_pale", .5, wound, spots={"scale": .7, "min": .68, "seed": 7})
    k.tint("linen_deep", .5, ["leg_*"], spots={"scale": .5, "min": .5, "seed": 4, "stretch": [.4, 1.6, .4]})
    k.tint("earth", .8, ["leg_*", "shinwind*", "boot_*", "sole_*", "foot_*"], y=[-9, 4.5], soft=3, spots={"scale": 1.0, "min": .36, "seed": 6})
    k.tint("moss", .85, ["gravearth"], spots={"scale": 1.4, "min": .55, "seed": 17}, n=[0, 1, .2], nmin=.1)
    k.tint("earth_pale", .6, ["gravearth", "mossclump*"], spots={"scale": .8, "min": .66, "seed": 18})
    k.tint("moss_pale", .6, ["mossclump*", "grass*"], spots={"scale": .6, "min": .58, "seed": 27})
    k.tint("felt_deep", .5, ["cap", "capfold"], spots={"scale": .9, "min": .5, "seed": 20})
    k.tint("lime", .35, ["cap", "capfold", "belt", "coatarm_*"], spots={"scale": .5, "min": .74, "seed": 26})
    k.tint("hide_deep", .7, ["belt", "boot_*", "foot_*", "maulwrap"], spots={"scale": .8, "min": .52, "seed": 22})
    k.paint.append({"color": "rust", "a": .75, "mats": ["iron"], "spots": {"scale": .9, "min": .54, "seed": 33}})
    k.paint.append({"color": "iron_deep", "a": .7, "mats": ["iron"], "spots": {"scale": .7, "min": .60, "seed": 34}})
    k.paint.append({"color": "bronze_deep", "a": .75, "mats": ["bronze", "coin"], "spots": {"scale": .6, "min": .55, "seed": 35}})
    k.paint.append({"color": "bronze_pale", "a": .6, "mats": ["bronze"], "spots": {"scale": .6, "min": .66, "seed": 36}})
    k.coats = {"risen": {}}
    k.look = {"rim": .34, "glow_energy": 2.0, "hot_peak": .9}
    k.extra.update(grand=True, impact="stone")
    leaves(k, ["chain*"], "chain", [float(v) for v in CHAIN[0]])      # the middle of its round, in its own plane: it lies flat
    k.life["points"]["weapon_l"] = {"bone": "hand_l", "at": [r(g["grip"][0]), r(g["grip"][1]), r(g["grip"][2])]}
    _clips(k)
    return k


CHAIN = []                                                             # the middle of the chain's round, and the way its plane looks


def _chain(k):
    """The founder's chain: square links of bronze, and on it the first key of the house."""
    g = k.geo
    sy, fs = g["sy"], g["fs"]
    c = np.array([0, sy + 1.4, fs + .9])
    k.bone("chain", [r(v) for v in c], "chest")
    up = np.array([0, .90, .44])                                       # it lies on the shoulders behind and on the breast before
    up /= np.linalg.norm(up)
    e = np.array([1.0, 0, 0])
    f = np.cross(e, up)                                                # to the front and down
    CHAIN[:] = [c, up, f]
    at_ = lambda a: c + e * math.sin(a) * 4.0 + f * math.cos(a) * 4.7      # noqa: E731
    for sg, sd in ((1, "a"), (-1, "b")):                               # from the nape down either side
        k.bone("chain1" + sd, [r(v) for v in at_(math.pi)], "chain")
        k.bone("chain2" + sd, [r(v) for v in at_(sg * math.pi / 2)], "chain1" + sd)
        for i in range(10):
            a = sg * math.pi * (1 - (i + .5) / 10)
            q = at_(a)
            t = unit(e * math.cos(a) * 4.0 - f * math.sin(a) * 4.7)
            w = up if i % 2 else np.cross(t, up)
            k.tube("chainlink%s%d" % (sd, i), "bronze", "chain1" + sd if i < 5 else "chain2" + sd, [[*(q - t * .82), .20, .42], [*(q + t * .82), .20, .42]], up=[r(v, 4) for v in w], lopsided=True)
    m = c + f * 4.7
    k.bone("chainkey", [r(v) for v in m], "chain2a")
    k.tube("chainring", "bronze", "chainkey", [[m[0] + math.sin(a) * .95, m[1] - 1.2 + math.cos(a) * .95, m[2] + .1, .24, .24] for a in [math.tau * i / 8 for i in range(9)]], up=[0, 0, 1], lopsided=True)
    k.tube("chainstem", "bronze", "chainkey", [[m[0], m[1] - 2.1, m[2] + .1, .27, .27], [m[0], m[1] - 6.4, m[2] + .1, .25, .25]], lopsided=True)
    for i, (y, l) in enumerate(((-4.9, 1.25), (-6.0, 1.55))):
        k.block("chainbit%d" % i, "bronze", "chainkey", [m[0] + l * .5, m[1] + y, m[2] + .1], (l * .5, .34, .17), lopsided=True)


# ------------------------------------------------------------------ how he is posed

def unit(v):
    v = np.array(v, float)
    return v / np.linalg.norm(v)


def turned(rx=0, ry=0, rz=0):
    return falls.rot([rx, ry, rz])


def eulers(R, near):
    """As falls.eul; where the joint looks straight along the arm the two other angles are shared as they were."""
    if abs(R[1, 2]) > .9995:
        x = 90.0 if R[1, 2] < 0 else -90.0
        s = math.degrees(math.atan2(R[0, 1], R[0, 0])) * (1 if x > 0 else -1)      # what is left is one turn
        z = near[2]
        y = s + z if x > 0 else s - z
        return [x, y - 360 * round((y - near[1]) / 360), z]
    return falls.eul(R, near)


class _Mason:
    """A moment: t, pose, feet, slab=dict(foot|ring|mid=(x, y, z), rot=(lean, turn, roll)), and what the hands do:
    L, R = ("ring", swivel) | ("edge", how far up the slab[, shut]) | ("maul", at, along, knuckles) | ("free", at, along, knuckles, shut).
    maul = "held" | "hang" | ("lies", at, along, up); chain likewise ("lies", at, up, ahead) or None; poles say where the elbows go."""

    def __init__(self, k):
        self.k = k
        self.spec = k.spec()
        self.spec["clips"] = {"_": {}}
        self.mo = pm.Motion(self.spec)
        self.ix = {b[0]: i for i, b in enumerate(self.mo.bones)}
        self.at = {b[0]: np.array(b[2], float) for b in self.mo.bones}
        self.bad = []
        self.stand, self.bent, self.fore = {}, {}, True

    def world(self, pose, feet, clip=None, ph=0.0):
        c = dict(clip or {})
        c.pop("osc", None)
        c["pose"] = pose
        c["keys"] = []
        c["feet"] = {}
        self.mo.spec["clips"]["_"] = dict(c, keys=[{"t": 0, "pose": {}, "feet": feet or {}}, {"t": 1, "pose": {}, "feet": feet or {}}])
        M = self.mo.pose("_", ph)
        return {n: (M[i][:, :3].astype(float) / self.mo.size, M[i][:, 3].astype(float) * 16 / self.mo.size) for n, i in self.ix.items()}

    @staticmethod
    def slab(q):
        R = q["R"] if "R" in q else turned(*q["rot"])
        for of, v in (("foot", (0, -RING, OUT)), ("ring", (0, 0, 0)), ("mid", (0, SH / 2 - RING, OUT))):
            if of in q:
                return R, np.array(q[of], float) - R @ np.array(v, float)      # and where the ring is

    def goal(self, side, mode, slab, W):
        """Where the grip of that hand is, its frame, how far shut."""
        sg = 1 if side == "l" else -1
        R, o = slab
        if mode[0] == "ring":
            a = math.radians(mode[1] if len(mode) > 1 else 0)
            n, u = R[:, 2], R[:, 1]
            z = u * math.cos(a) + np.cross(n, u) * math.sin(a)
            y = -n
            return o, np.stack([np.cross(y, z), y, z], 1), 1.0
        if mode[0] == "edge":
            u, n, x = R[:, 1], R[:, 2], R[:, 0]
            c, co = W["chest"]
            out = x if (x @ c[:, 0]) * sg > 0 else -x
            mid = o + R @ np.array([0, mode[1] - RING, OUT])
            f = n if self.fore else -n                                 # the side that looks away from him
            X = out * sg
            half = lerp(5.95, 6.4, mode[1] / SH)
            q = mid + out * (half - .15) - f * .15
            return q, np.stack([X, -f, np.cross(X, -f)], 1), mode[2] if len(mode) > 2 else .62
        if mode[0] == "chain":
            Rh, oh = self.chain(None, W, None)
            d, e = unit(mode[1]), unit(mode[2])
            e = unit(e - d * (e @ d))
            return oh + Rh @ (CHAIN[2] * 4.7), np.stack([np.cross(-e, d), -e, d], 1), mode[3]
        if mode[0] == "near":                                          # the edge that is turned to him
            u, x = R[:, 1], R[:, 0]
            mid = o + R @ np.array([0, mode[1] - RING, OUT])
            out = x if x @ (W["chest"][1] - mid) > 0 else -x
            return mid + out * 6.1, np.stack([np.cross(out, u), out, u], 1), .55
        d, e = unit(mode[2]), np.array(mode[3], float)
        e = unit(e - d * (e @ d))
        return np.array(mode[1], float), np.stack([np.cross(-e, d), -e, d], 1), (mode[4] if len(mode) > 4 else 1.0)

    def hold(self, m, clip):
        """What the hands have of the stone at that moment, in the stone's own frame: so they go with it from there to the next."""
        out = {}
        slab = self.slab(m["slab"])
        W = self.world(both(m["pose"]), m.get("feet"), clip, m["t"])
        self.fore = math.cos(math.radians(m["slab"]["rot"][1])) >= 0
        for side, key in (("l", "L"), ("r", "R")):
            if m[key][0] in ("ring", "edge", "near"):
                g, Rh, shut = self.goal(side, m[key], slab, W)
                out[side] = slab[0].T @ (g - slab[1]), slab[0].T @ Rh, shut
        return out

    def arm(self, side, W, g, Rh, pole, tag, firm=False):
        m = np.array([1.0 if side == "l" else -1.0, 1, 1])
        geo = self.k.geo
        S, E, Wr, G = (np.array(geo[n], float) * m for n in ("shoulder", "elbow", "wrist", "grip"))
        Rc, oc = W["chest"]
        s = Rc @ (S - self.at["chest"]) + oc
        w = g - Rh @ (G - Wr)
        L1, L2 = np.linalg.norm(E - S), np.linalg.norm(Wr - E)
        d = np.linalg.norm(w - s)
        most = (L1 + L2) * .997
        if d > most:
            self.bad.append("%s %s short by %.1f" % (tag, side, d - most))
            w = s + (w - s) * most / d
            d = most
        d = max(d, abs(L1 - L2) + 1.2)
        u = unit(w - s)
        p = Rc @ unit(np.array(pole, float) * m)
        p = p - u * (p @ u)
        if side in self.bent and not firm:                            # an elbow does not leap from one side to the other
            q = Rc @ self.bent[side]
            p = p + 1.2 * (q - u * (q @ u))
        p = unit(p)
        self.bent[side] = Rc.T @ p
        ca = (L1 * L1 + d * d - L2 * L2) / (2 * L1 * d)
        e = s + u * L1 * ca + p * L1 * math.sqrt(max(0.0, 1 - ca * ca))
        a, b = unit(e - s), unit(w - e)
        n = np.cross(b, a)
        n = unit(n) if np.linalg.norm(n) > 1e-3 else unit(np.cross(u, -p))

        def fr(x, v):
            v = unit(v)
            x = unit(np.array(x, float) - v * (np.array(x, float) @ v))
            return np.stack([x, v, np.cross(x, v)], 1)
        RU = fr(n, a) @ fr([1, 0, 0], E - S).T
        RL = fr(n, b) @ fr([1, 0, 0], Wr - E).T
        # the forearm takes half of the turn of the wrist
        hx = Rh[:, 0] - b * (Rh[:, 0] @ b)
        lx = RL[:, 0] - b * (RL[:, 0] @ b)
        if np.linalg.norm(hx) > .3 and np.linalg.norm(lx) > .3:
            hx, lx = unit(hx), unit(lx)
            tw = math.atan2(np.cross(lx, hx) @ b, lx @ hx)
            tw -= math.tau * round((tw - self.bent.get("turn" + side, 0.0)) / math.tau)
            self.bent["turn" + side] = max(-3.6, min(3.6, tw))
            RL = pm.rot_axis(b, max(-1.2, min(1.2, tw * .5))) @ RL
        wr = e + b * L2
        return RU, RL, (Rh, wr), Rc

    def thing(self, mode, at, hand, slab):
        """The world place of the maul (its bone is at the grip, the head along z)."""
        if mode == "held":
            Rh, wr = hand
            return Rh, wr + Rh @ (self.at["maul"] - self.at["hand_r"])
        if mode == "hang":
            _, wr = hand
            c = min(1.0, max(0.0, (wr[1] - 3.6) / (MAUL + 3.2)))
            out = unit([-1.0, 0, -.25])
            z = -np.array([0, 1.0, 0]) * c + out * math.sqrt(1 - c * c)
            y = -unit(np.cross(z, np.cross([0, 0, 1.0], z)))      # the side of it that needs the least turn in the fist
            return np.stack([np.cross(y, z), y, z], 1), wr + out * 1.3 + z * 3.2
        z, y = unit(mode[2]), np.array(mode[3], float)
        y = unit(y - z * (y @ z))
        return np.stack([np.cross(y, z), y, z], 1), np.array(mode[1], float)

    def chain(self, mode, W, hand):
        c, up, f = CHAIN
        if not mode:
            R, o = W["chest"]
            return R, o + R @ (c - self.at["chest"])
        if mode[0] == "hand":                                          # by the front of it, where the key is
            _, wr = hand
            u, a = np.array(mode[1], float), unit(mode[2])
            u = unit(u - a * (a @ u))
            R = np.stack([np.cross(u, a), u, a], 1) @ np.stack([np.cross(up, f), up, f], 1).T
            Rh = hand[0]
            g = wr + Rh @ (np.array(self.k.geo["grip"]) * [-1, 1, 1] - self.at["hand_r"])
            return R, g - a * 4.7
        u, a = unit(mode[2]), np.array(mode[3], float)
        a = unit(a - u * (a @ u))
        return np.stack([np.cross(u, a), u, a], 1) @ np.stack([np.cross(up, f), up, f], 1).T, np.array(mode[1], float)

    def solve(self, a, b, u, near, tag, clip=None, ph=0.0):
        """The pose between two moments."""
        def blend(x, y, n):
            out = {}
            for c in sorted(set(x) | set(y)):
                p, q = ((list(z.get(c, [])) + [0] * n)[:n] for z in (x, y))
                out[c] = [lerp(i, j, u) for i, j in zip(p, q)]
            return out
        pose = blend(both(a["pose"]), both(b["pose"]), 6)
        for n in ("lower_arm_l", "lower_arm_r", "upper_arm_l", "upper_arm_r"):
            pose.pop(n, None)
        feet = blend(a.get("feet", {}), b.get("feet", {}), 4)
        W = self.world(pose, feet, clip, ph)
        sa, sb = a["slab"], b["slab"]
        of = next((q for q in ("foot", "ring", "mid") if q in sa and q in sb), None)
        Ra, Rb = turned(*sa["rot"]), turned(*sb["rot"])
        R = falls.between(Ra, Rb, u) if u > 0 else Ra
        if of:
            q = {of: np.array(sa[of], float) * (1 - u) + np.array(sb[of], float) * u}
        else:
            q = {"ring": self.slab(sa)[1] * (1 - u) + self.slab(sb)[1] * u}
        arc = b.get("arc")
        slab = list(self.slab(dict(q, R=R)))
        if arc:
            slab[1] = slab[1] + np.array(arc, float) * math.sin(math.pi * u)
        shut, hands, sw = {}, {}, 0.0
        for _ in range(4):                                             # a stone out of reach is held a little nearer
            pull = []
            for side in sorted(set(self.holds[0]) & set(self.holds[1])):
                p0, p1 = (slab[1] + slab[0] @ q[side][0] for q in self.holds)
                h0, h1 = (slab[0] @ q[side][1] for q in self.holds)
                m = np.array([1.0 if side == "l" else -1.0, 1, 1])
                S, E, Wr, G = (np.array(self.k.geo[n], float) * m for n in ("shoulder", "elbow", "wrist", "grip"))
                Rc, oc = W["chest"]
                sh = Rc @ (S - self.at["chest"]) + oc
                w = p0 * (1 - u) + p1 * u - (falls.between(h0, h1, u) if 0 < u < 1 else (h1 if u >= 1 else h0)) @ (G - Wr) - sh
                d, most = np.linalg.norm(w), (np.linalg.norm(E - S) + np.linalg.norm(Wr - E)) * .99
                pull.append(w * min(0.0, most / d - 1))
            if not pull or max(np.linalg.norm(q) for q in pull) < .02:
                break
            slab[1] = slab[1] + sum(pull) / len(pull) * (1.0 if len(pull) > 1 else 1.02)
        for side, key in (("l", "L"), ("r", "R")):
            ma, mb = a[key], b[key]
            def place(m_, q):
                if side in q:
                    return slab[1] + slab[0] @ q[side][0], slab[0] @ q[side][1], q[side][2]
                return self.goal(side, m_, slab, W)
            ga, gb = place(ma, self.holds[0]), place(mb, self.holds[1])
            g = (ga[0] * (1 - u) + gb[0] * u, falls.between(ga[1], gb[1], u) if 0 < u < 1 else (gb if u >= 1 else ga)[1], lerp(ga[2], gb[2], u))
            if ma[0] != mb[0] and 0 < u < 1 and side in self.holds[0] and side in self.holds[1]:      # a hand that changes its hold goes round, not through
                w = math.sin(math.pi * u)
                g = (g[0] - slab[0][:, 2] * (1 if slab[0][:, 2] @ (slab[1] - W["chest"][1]) > 0 else -1) * 1.6 * w, g[1], g[2] * (1 - .8 * w))
            pole = np.array(a.get("pole" + key, (.75, -.65, -.45)), float) * (1 - u) + np.array(b.get("pole" + key, (.75, -.65, -.45)), float) * u
            RU, RL, hand, Rc = self.arm(side, W, g[0], g[1], pole, tag, u == 0 and a["t"] == 0)
            hands[side] = hand
            for n, X in (("upper_arm_", Rc.T @ RU), ("lower_arm_", RU.T @ RL), ("hand_", RL.T @ hand[0])):
                e = eulers(X, near.get(n + side, [0, 0, 0]))
                near[n + side] = e
                pose[n + side] = e
            pose.update(fist(side, g[2]))
            if side == "l":
                qa, qb = (m_[1] if m_[0] == "ring" and len(m_) > 1 else None for m_ in (ma, mb))
                qa = qb if qa is None else qa
                qb = qa if qb is None else qb
                sw = lerp(qa or 0, qb or 0, u)

        def hang(n, parent, X):
            """That bone's six numbers for a place in the world."""
            Rp, op = parent
            e = eulers(Rp.T @ X[0], near.get(n, [0, 0, 0]))
            near[n] = e
            d = Rp.T @ (X[1] - op) - (self.at[n] - self.at[self.mo.bones[self.ix[n]][1]])
            pose[n] = list(e) + list(d)
        hang("slab", hands["l"], (slab[0], slab[1]))
        pose["ring"] = [0, 0, sw]
        ta, tb = (self.thing(m_.get("maul", "held"), None, hands["r"], slab) for m_ in (a, b))
        mr, mo_ = falls.between(ta[0], tb[0], u) if 0 < u < 1 else (tb if u >= 1 else ta)[0], ta[1] * (1 - u) + tb[1] * u
        if isinstance(a.get("maul", "held"), str) or isinstance(b.get("maul", "held"), str):      # its head does not go into the floor: the haft slides in the fist
            low = min((mo_ + mr @ np.array([x, y, MAUL + z]))[1] for x in (-1.9, 1.9) for y in (-3.3, 3.3) for z in (-2.0, 2.0))
            mo_ = mo_ + np.array([0, max(0.0, .15 - low), 0])
        hang("maul", hands["r"], (mr, mo_))
        cl = lambda m_: ((m_["chain"][4],) * 2 if m_["chain"][0] == "hand" else (13.0, -7.0)) if m_.get("chain") else (0.0, 0.0)      # noqa: E731
        if a.get("chain") or b.get("chain"):
            ca, cb = (self.chain(m_.get("chain"), W, hands["r"]) for m_ in (a, b))
            cr = falls.between(ca[0], cb[0], u) if 0 < u < 1 else (cb if u >= 1 else ca)[0]
            if "hand" in ((a.get("chain") or [0])[0], (b.get("chain") or [0])[0]):      # it goes where the fingers go
                Rh, wr = hands["r"]
                g = wr + Rh @ (np.array(self.k.geo["grip"]) * [-1, 1, 1] - self.at["hand_r"])
                over = b["chain"][0] == "lies"
                front = np.zeros(3)                                    # where its lengths, as they fold, bring the link he holds
                for sg, i in ((1, 0), (-1, 1)):
                    v = math.radians(lerp(cl(a)[i], cl(b)[i], u) * sg)
                    q1, q2 = pm.rot_axis(CHAIN[1], v), pm.rot_axis(CHAIN[1], -2 * v)
                    side = np.array([sg * 4.0, 0, 0])
                    front = front + (q1 @ (side + CHAIN[2] * 4.7 + q2 @ (CHAIN[2] * 4.7 - side)) - CHAIN[2] * 4.7) / 2
                cc = g - cr @ front
                hang("chain", W["chest"], (cr, cc * (1 - u ** 4) + cb[1] * u ** 4 if over else cc))
            else:
                hang("chain", W["chest"], (falls.between(ca[0], cb[0], u) if 0 < u < 1 else (cb if u >= 1 else ca)[0], ca[1] * (1 - u) + cb[1] * u + np.array(b.get("chainarc", (0, 0, 0)), float) * math.sin(math.pi * u)))
        else:
            pose["chain"] = [0, 0, 0]
        lean = math.degrees(math.asin(max(-1, min(1, W["chest"][0][1, 2] * -1))))
        kr = lambda m_: ((m_["chain"][3] if m_["chain"][0] == "hand" else -64.0) if m_.get("chain") else -max(0.0, min(50.0, lean)))      # noqa: E731
        kn = lerp(kr(a), kr(b), u)
        up = CHAIN[1]
        rest = np.eye(3)
        for sg, sd, i in ((1, "a", 0), (-1, "b", 1)):
            v = lerp(cl(a)[i], cl(b)[i], u) * sg
            for n, w_ in (("chain1", v), ("chain2", -2 * v)):
                Q = pm.rot_axis(up, math.radians(w_))
                pose[n + sd] = eulers(Q, near.get(n + sd, [0, 0, 0]))
                near[n + sd] = pose[n + sd]
                if sd == "a":
                    rest = rest @ Q
        pose["chainkey"] = eulers(rest.T @ turned(kn), near.get("chainkey", [0, 0, 0]))
        near["chainkey"] = pose["chainkey"]
        self.cloth(pose, feet, clip, ph)
        if "light" in a or "light" in b:
            pose["wick"] = [0, 0, 0, 0, 0, r(-1.4 * (1 - lerp(a.get("light", 1), b.get("light", 1), u)), 2)]
        return {n: [r(x, 2) for x in (v if len(v) < 6 or any(abs(x) > .004 for x in v[3:]) else v[:3])] for n, v in pose.items()}, {n: [r(x, 2) for x in v] for n, v in feet.items()}

    def cloth(self, pose, feet, clip, ph):
        """The tails hang down, but a thigh pushes them out, and none goes into the floor; what hangs on cords hangs true."""
        W = self.world(pose, feet, clip, ph)
        Rb, ob = W["body"]
        down = Rb.T @ np.array([0, -1.0, 0])
        base = math.degrees(math.atan2(-down[2], -down[1]))            # the turn about x that lets a thing hang plumb
        for n, d in (("sway_f", 1), ("sway_b", -1)):
            root = self.at[n] - self.at["body"]
            push = []
            for s in "lr":
                kn = Rb.T @ (W["leg_%s1" % s][1] - ob) - root
                v = kn + np.array([0, 0, d * 1.75])
                push.append(math.degrees(math.atan2(-v[2], -v[1])))
            best = base
            if -down[1] < .35:                                         # he lies: they lie along his legs
                best = sum(push) / 2 + 8 * d
            a = best if -down[1] < .35 else (min([best] + push) if d > 0 else max([best] + push))
            top = Rb @ root + ob
            way = -d if d < 0 and (Rb[2, 1] < -.1 or pose["body"][4] < -9.2) else d                # who sits has it under him
            for _ in range(80):
                if min((top + Rb @ turned(a) @ np.array([x, -9.0, 0]))[1] for x in (-3.0, 3.0)) > .4:
                    break
                a -= 2 * way
            pose[n] = [max(-150, min(150, a)), 0, 0]
        for n in ("sway_plumb", "sway_tools"):
            a = base
            lim = pose["sway_f"][0]
            if n == "sway_tools" and -down[1] < .35:
                pose[n] = [0, 0, 0]
                continue
            pose[n] = [min(a, lim) if n == "sway_plumb" else max(-70, min(70, a)), 0, 0]
            if n == "sway_plumb":
                root = Rb @ (self.at[n] - self.at["body"]) + ob
                a = pose[n][0]
                for _ in range(14):
                    if (root + Rb @ turned(a) @ np.array([0, -8.8, 0]))[1] > .3:
                        break
                    a -= 7
                pose[n] = [a, 0, 0]
        for n in ("sway_rag0", "sway_rag1", "sway_rag2", "sway_root"):
            par = self.mo.bones[self.ix[n]][1]
            Rp, op = W[par]
            dn = Rp.T @ np.array([0, -1.0, 0])
            a = math.degrees(math.atan2(-dn[2], -dn[1]))
            if n in ("sway_rag2", "sway_root"):
                a = max(-35, min(35, a))
            top = Rp @ (self.at[n] - self.at[par]) + op
            for q in range(1, 15):                                     # it lies on the floor, not in it
                if (top + Rp @ turned(a) @ np.array([0, -5.0, 0]))[1] > .2:
                    break
                a += 12 * q * (-1) ** q
            pose[n] = [max(-150, min(150, a)), 0, 0]

    def off(self, a, m, b, clip):
        """How far from its place a hand, the stone or the maul is half way between two keys, voxels."""
        six = lambda v: (list(v) + [0] * 6)[:6]                        # noqa: E731
        p = {n: [(x + y) / 2 for x, y in zip(six(a["pose"].get(n, [])), six(b["pose"].get(n, [])))] for n in sorted(set(a["pose"]) | set(b["pose"]))}
        f = {n: [(x + y) / 2 for x, y in zip(a["feet"].get(n, [0] * 4), b["feet"].get(n, [0] * 4))] for n in sorted(set(a["feet"]) | set(b["feet"]))}
        X, Y = self.world(p, f, clip, m["t"]), self.world(m["pose"], m["feet"], clip, m["t"])
        far = 0.0
        for n, q in (("lower_arm_l", (0, 0, 0)), ("lower_arm_r", (0, 0, 0)), ("slab", (4, -RING, OUT)), ("slab", (-4, SH - RING, OUT)), ("maul", (0, 0, MAUL)), ("maul", (0, 0, 0)), ("hand_r", (0, -2, 0)), ("chain", (0, 0, 4)), ("chain", (0, 0, -4))):
            q = np.array(q, float)
            far = max(far, float(np.linalg.norm(X[n][0] @ q + X[n][1] - Y[n][0] @ q - Y[n][1])))
        return far

    def keys(self, name, moments, secs, step=.09, clip=None, near_=1.0):
        near = {n: list(v[:3]) for n, v in self.stand.items()}
        state, out = (near, {}), []
        for a, b in zip(moments, moments[1:]):
            still = {q: v for q, v in a.items() if q != "t"} == {q: v for q, v in b.items() if q not in ("t", "how")}
            n = 1 if still and not clip else max(1, int(math.ceil((b["t"] - a["t"]) * secs / step - .01)))
            how = b.get("how", "soft")
            self.holds = [self.hold(q, clip) for q in (a, b)]

            def at_(w, state):
                """Solved there, going on from `state`; and the state it leaves."""
                near = {q: list(v) for q, v in state[0].items()}
                self.bent = dict(state[1])
                u = (w if how == "lin" else falls.at([(0, 0), (1, 1, how)], w)) if w < 1 else 1.0
                t = lerp(a["t"], b["t"], w)
                p, f = self.solve(a, b, u, near, "%s@%.2f" % (name, t), clip, t)
                return {"t": r(t, 4), "pose": p, "feet": f}, (near, self.bent)
            if not out:
                key, state = at_(0.0, state)
                out.append(key)
            w = 0.0
            while w < 1 - 1e-6:
                h = min(1.0 / n, 1 - w)
                while True:                                            # as far as the straight way between two keys is the way he goes
                    key, then = at_(w + h, state)
                    if h * (b["t"] - a["t"]) * secs < .012 or still or self.off(out[-1], at_(w + h / 2, state)[0], key, clip) < near_:
                        break
                    h /= 2
                out.append(key)
                state = then
                w += h
        used = sorted({n for q in out for n in q["pose"]})
        for q in out:
            wide = [n for n in used if any(len(k_["pose"].get(n, [])) > 3 for k_ in out)]
            q["pose"] = {n: (list(q["pose"].get(n, [])) + [0] * 6)[:6 if n in wide else 3] for n in used}
        return out

    def once(self, name, moments, secs, step=.09, near_=1.0):
        self.k.clips[name] = {"once": True, "even": True, "cycle_s": secs, "keys": self.keys(name, moments, secs, step, None, near_)}

    def loop(self, name, moments, secs, step=.4, clip=None):
        """A loop: the pose it has at its start, and what is added to that as it goes."""
        c = dict(clip or {}, cycle_s=secs) if not clip else dict(clip)
        ks = self.keys(name, moments, secs, step, clip)
        first = ks[0]["pose"]
        base = {n: list(v) for n, v in first.items()}
        for q in ks:
            q["pose"] = {n: [r(x - y, 2) for x, y in zip(v, base[n])] for n, v in q["pose"].items()}
            q["pose"] = {n: v for n, v in q["pose"].items() if any(any(k_["pose"].get(n, [0])) for k_ in ks)}
        if not clip:
            c["feet"] = {n: v[:3] for n, v in ks[0]["feet"].items()}
            pit = {n: v[3] for n, v in ks[0]["feet"].items()}
            for q in ks:
                q["feet"] = {n: [r(x - y, 2) for x, y in zip(v[:3], c["feet"][n])] + [v[3]] for n, v in q["feet"].items()}
            if not any(pit.values()) and all(not any(v) for q in ks for v in q["feet"].values()):
                for q in ks:
                    q.pop("feet")
        else:
            for q in ks:
                q.pop("feet")
        c.update(pose=base, keys=ks, even=True)
        self.k.clips[name] = c
        return base


def thin(c, turn=.3, way=.016):
    """The same clip in fewer numbers: a key that lies on the straight way between its neighbours goes; what does not change in the
    whole clip stands once, under "pose", and what a key does not add to that it does not say."""
    ks = c["keys"]
    six = lambda v: (list(v) + [0] * 6)[:6]                            # noqa: E731
    used, legs = (sorted({n for q in ks for n in q.get(w, {})}) for w in ("pose", "feet"))
    rows = [[x for n in used for x in six(q["pose"].get(n, []))] + [x for n in legs for x in (list(q["feet"].get(n, [])) + [0] * 4)[:4]] for q in ks]
    A = np.array(rows, float)
    lim = np.array([z * (10 if n.startswith("sway_grit") else 3 if n.startswith("sway") else 1) for n in used for z in (turn, turn, turn, way, way, way)] + [z for _ in legs for z in (way, way, way, turn)])
    T = np.array([q["t"] for q in ks], float)
    keep, i = [0], 0
    while i < len(ks) - 1:
        j = i + 1
        while j + 1 < len(ks):
            m = np.arange(i + 1, j + 1)
            u = ((T[m] - T[i]) / max(1e-6, T[j + 1] - T[i]))[:, None]
            if (np.abs(A[i] * (1 - u) + A[j + 1] * u - A[m]) > lim).any():
                break
            j += 1
        keep.append(j)
        i = j
    ks = [ks[i] for i in keep]
    n0 = lambda x, p: int(x) if float(r(x, p)).is_integer() else r(x, p)      # noqa: E731
    base = {n: six(v) for n, v in c.get("pose", {}).items()}
    for n in used:
        first = six(ks[0]["pose"].get(n, []))
        b = base.setdefault(n, [0] * 6)
        for a in range(6):
            b[a] += first[a]
        for q in ks:
            q["pose"][n] = [x - y for x, y in zip(six(q["pose"].get(n, [])), first)]

    def short(v):
        v = [n0(x, 1 if a < 3 else 2) for a, x in enumerate(v)]
        return v if any(v[3:]) else v[:3]
    c["pose"] = {n: v for n, v in ((n, short(v)) for n, v in sorted(base.items())) if any(v)}
    out = []
    for q in ks:
        p = {n: v for n, v in ((n, short(q["pose"][n])) for n in used) if any(v)}
        o = dict(q, pose=p)
        if "feet" in q:
            o["feet"] = {n: [n0(x, 2) for x in v] for n, v in q["feet"].items()}
        out.append(o)
    c["keys"] = out


def more(m, pose=None, **kw):
    return dict(m, pose=mix(m["pose"], pose or {}), **kw)


def _clips(k):
    P = _Mason(k)
    k.unsettled = True
    gf = {"leg_l": [.5, 0, -2.2], "leg_r": [-.8, 0, 1.2]}
    bow = {"body": [2, 0, 0, 0, -.3, 0], "spine": [3, 0, 0], "chest": [6, 4, 0], "neck": [2, 0, 0], "head": [-8, 0, 0]}
    UP = (0, 1.0, 0)
    stand = {"pose": bow, "feet": gf, "slab": {"foot": (6.6, 0, 10.6), "rot": (-5, 6, 0)}, "L": ("ring", 0), "R": ("maul", (-8.6, 17.0, 7.6), (-.10, -.985, .14), (.1, .2, .97)), "maul": "held"}
    breath = more(stand, {"spine": [-1.0, 0, 0], "chest": [-1.6, 0, 0], "head": [1.2, 2, 0], "body": [0, 0, 0, 0, .12, 0]})
    P.stand = P.loop("stand", [dict(stand, t=0), dict(breath, t=.45), dict(stand, t=1)], 5.6, step=.5)
    s0, end = dict(stand, t=0), dict(stand, t=1)

    # PARRY: down to the foot of it with both hands, and up: the whole of it over his head, the name still to you
    take = {"pose": {"body": [8, 0, 0, .6, -7.4, -2.4], "spine": [6, 0, 0], "chest": [6, 0, 0], "neck": [0, 0, 0], "head": [-16, -4, 0]}, "feet": {"leg_l": [2.0, 0, -.6], "leg_r": [-2.0, 0, 1.2]},
            "slab": {"foot": (1.0, .2, 13.6), "rot": (-2, 0, 0)}, "L": ("edge", 11.0), "R": ("edge", 11.0), "maul": "hang", "poleL": (1, -.2, -.3), "poleR": (1, -.2, -.3)}
    breast = {"pose": {"body": [-4, 0, 0, 0, -1.6, -.4], "chest": [-6, 0, 0], "head": [2, 0, 0]}, "feet": {"leg_l": [1.4, 0, 1.2], "leg_r": [-1.4, 0, -2.4]},
              "slab": {"foot": (0, 21.0, 11.5), "rot": (-6, 0, 0)}, "L": ("edge", 7.6), "R": ("edge", 7.6), "maul": "hang", "poleL": (1, -.8, 0), "poleR": (1, -.8, 0)}
    high = {"pose": {"body": [-3, 0, 0, 0, -4.4, -.8], "spine": [-3, 0, 0], "chest": [-7, 0, 0], "neck": [0, 0, 0], "head": [2, 0, 0]}, "feet": {"leg_l": [2.0, 0, 3.0], "leg_r": [-2.0, 0, -3.4]},
            "slab": {"foot": (0, 30.7, 5.4), "rot": (-13, 0, 0)}, "L": ("edge", 5.6), "R": ("edge", 5.6), "maul": "hang", "poleL": (1, .1, .1), "poleR": (1, .1, .1)}
    high1 = more(high, {"body": [-1.5, 0, 0, 0, 0, -.4], "chest": [-3, 0, 0]}, slab={"foot": (0, 30.9, 4.4), "rot": (-21, 0, 0)})
    P.once("rear", [s0, dict(take, t=.28), dict(breast, t=.46), dict(high, t=.66), dict(high, t=.82), dict(high1, t=1)], 1.25)
    down = {"pose": {"body": [16, 0, 0, 0, -5.4, 1.4], "spine": [8, 0, 0], "chest": [12, 0, 0], "neck": [-4, 0, 0], "head": [-26, 0, 0]}, "feet": {"leg_l": [1.6, 0, 5.4], "leg_r": [-1.4, 0, -2.6]},
            "slab": {"foot": (0, 16.2, 12.4), "rot": (121, 0, 0)}, "L": ("edge", 5.6), "R": ("edge", 5.6), "maul": "hang", "poleL": (1, .3, -.3), "poleR": (1, .3, -.3)}
    over = {"pose": {"body": [6, 0, 0, 0, -1.0, 1.2], "spine": [2, 0, 0], "chest": [2, 0, 0], "head": [-8, 0, 0]}, "feet": {"leg_l": [1.5, .6, 4.6], "leg_r": [-1.4, 0, -2.8]},
            "slab": {"foot": (0, 30.4, 13.4), "rot": (38, 0, 0)}, "L": ("edge", 7.0), "R": ("edge", 7.0), "maul": "hang", "poleL": (1, .3, 0), "poleR": (1, .3, 0)}
    P.once("strike", [dict(high1, t=0), dict(over, t=.32, arc=(0, -1.3, 0)), dict(down, t=LAND, how="in"), dict(down, t=.66), dict(take, t=.82), end], .95, step=.05)

    # NO PARRY: down behind it; it lies across before him like a wall one course high, and the maul is out on the other side
    crouch = {"leg_l": [2.4, 0, 1.0], "leg_r": [-2.6, 0, -2.4]}
    low = {"pose": {"body": [22, -6, 0, 0, -8.6, -2.0], "spine": [10, 0, 0], "chest": [12, -4, 0], "neck": [0, 0, 0], "head": [-38, 8, 0]}, "feet": crouch,
           "slab": {"ring": (7.6, 9.4, 11.0), "rot": (-8, 0, 84)}, "L": ("ring", 0), "R": ("maul", (-14.5, 17.0, 1.5), (-.93, .22, -.28), (-.2, -.2, .95)), "maul": "held", "poleL": (1, .1, -.5), "poleR": (.4, -.8, -.5)}
    low1 = more(low, {"body": [1, 7, 0, 0, -.4, 0], "chest": [0, 8, 0], "head": [0, -14, 0]}, slab={"ring": (9.0, 9.4, 10.0), "rot": (-8, 8, 86)})
    P.once("rear2", [s0, dict(low, t=.58, arc=(0, 4.5, 1.5)), dict(low, t=.82), dict(low1, t=1)], 1.2)
    mid_ = {"poleL": (1, .3, -.2), "poleR": (.6, -.7, -.5), "maul": "held"}
    sw0 = dict(mid_, pose={"body": [22, 14, 0, 0, -8.0, -.6], "spine": [8, 6, 0], "chest": [10, 12, 0], "head": [-32, -24, 0]}, feet=crouch, slab={"ring": (12.0, 14.0, 10.0), "rot": (88, 264, 0)}, L=("ring", 0), R=("maul", (-13.5, 16.0, 1.0), (-.95, .1, -.28), (-.2, -.2, .95)))
    sw1 = dict(mid_, pose={"body": [24, -6, 0, 0, -7.6, 1.4], "spine": [10, -4, 0], "chest": [12, -8, 0], "head": [-38, 12, 0]}, feet={"leg_l": [2.4, 0, 3.6], "leg_r": [-2.6, 0, -2.4]}, slab={"ring": (4.0, 14.4, 16.0), "rot": (90, 180, 0)}, L=("ring", -90), R=("maul", (-14.0, 17.0, -2.0), (-.75, .15, -.65), (-.2, -.2, .95)))
    sw2 = dict(mid_, pose={"body": [20, -30, 0, 0, -7.4, .6], "spine": [8, -10, 0], "chest": [10, -18, 0], "head": [-30, 34, 0]}, feet={"leg_l": [2.4, 0, 3.6], "leg_r": [-2.6, 0, -2.4]}, slab={"ring": (-5.0, 14.8, 14.0), "rot": (90, 100, 0)}, L=("ring", -165), R=("maul", (-11.0, 18.0, -7.0), (-.45, .15, -.88), (-.2, -.2, .95)))
    P.once("strike2", [dict(low1, t=0), dict(sw0, t=.24, arc=(0, 7.5, 0)), dict(sw1, t=LAND, how="in"), dict(sw2, t=.74, how="out"), dict(sw2, t=.75), dict(more(stand, {}), t=.94, arc=(0, 5, 3), poleL=(1, 0, -.3)), end], .95, step=.05)

    # the false one. He turns the stone round on its foot: the name looks at him now. All the rest is as if he meant it
    turn1 = more(stand, {"chest": [2, 0, 0], "head": [4, -8, 0]}, slab={"foot": (5.0, 0, 12.6), "rot": (0, 92, 0)}, L=("near", 17.0), R=("free", (-3.0, 17.5, 10.5), (0, .9, .3), (.2, 0, 1), .3), maul="hang")
    blank = more(take, {}, slab={"foot": (1.0, .2, 13.6), "rot": (2, 180, 0)})
    bbreast = more(breast, {}, slab={"foot": (0, 21.0, 11.5), "rot": (6, 180, 0)})
    # and one sees it in his outline: it does not go up straight, he heaves it over the one shoulder and it hangs there aslant
    heave = more(breast, {"body": [0, 0, 3], "chest": [0, 0, 3]}, slab={"foot": (-4.0, 21.2, 11.5), "rot": (6, 180, 20)})
    lie = more(high, {"body": [0, 0, 5], "chest": [0, 0, 5], "head": [0, 0, -8]}, slab={"foot": (-4.5, 30.4, 5.4), "rot": (13, 180, 24)})
    slide = {"pose": {"body": [16, 0, 0, 0, -6.4, -1.4], "spine": [8, 0, 0], "chest": [8, 0, 0], "head": [-26, 0, 0]}, "feet": crouch, "slab": {"mid": (4.0, 16.0, 17.0), "rot": (0, 90, 10)}, "L": ("near", 15.0), "R": ("free", (-9.0, 17.0, 8.0), (-.4, .2, .9), (0, -.6, .8), .4), "maul": "hang", "poleL": (1, 0, -.5)}
    P.once("feint", [s0, dict(turn1, t=.10), dict(blank, t=.20), dict(heave, t=.29), dict(lie, t=.40), dict(lie, t=.50), dict(bbreast, t=.60), dict(slide, t=.70), dict(low, t=.86, arc=(0, 2.0, 0)), dict(low1, t=1)], 2.0)
    k.extra["feint"] = {"turn": .50, "end": 1.0, "hit": "strike2"}

    # the plain one: the slab stands, and the maul comes over the rim of it
    cock = {"pose": {"body": [-2, -16, 0, 0, -.8, -1.0], "spine": [-2, -6, 0], "chest": [-4, -20, 0], "head": [0, 38, 0]}, "feet": {"leg_l": [.6, 0, 1.0], "leg_r": [-1.0, 0, -2.2]}, "slab": {"foot": (6.0, 0, 11.6), "rot": (-6, 4, 0)}, "L": ("ring", 0),
            "R": ("maul", (-10.8, 31.0, -2.0), (.18, .42, -.88), (-.1, .90, .42)), "maul": "held", "poleR": (1, -.2, -.3)}
    chop = {"pose": {"body": [14, 12, 0, 0, -2.0, 4.4], "spine": [8, 6, 0], "chest": [12, 14, 0], "head": [-28, -26, 0]}, "feet": {"leg_l": [.6, 0, 1.0], "leg_r": [-1.2, 0, 6.0]}, "slab": {"foot": (4.6, 0, 13.4), "rot": (15, 6, 0)}, "L": ("ring", 0),
            "R": ("maul", (.6, 31.4, 18.6), (.05, -.60, .80), (0, -.80, -.60)), "maul": "held", "poleR": (.8, .8, -.2)}
    arch = {"pose": {"body": [4, 0, 0, 0, -1.0, 2.0], "spine": [2, 0, 0], "chest": [2, 0, 0], "head": [-10, 4, 0]}, "feet": {"leg_l": [.6, 0, 1.0], "leg_r": [-1.1, 1.2, 3.0]}, "slab": {"foot": (5.6, 0, 12.6), "rot": (4, 6, 0)}, "L": ("ring", 0),
            "R": ("maul", (-5.0, 39.0, 9.0), (.12, .72, .66), (0, -.66, .74)), "maul": "held", "poleR": (1, .3, 0)}
    lifts = more(stand, {"body": [4, 4, 0], "chest": [2, 4, 0]}, slab={"foot": (5.6, 0, 12.0), "rot": (4, 6, 0)}, R=("maul", (-8.0, 27.0, 11.0), (-.12, -.05, .99), (0, -1, 0)), poleR=(.9, 0, -.4))
    P.once("blow", [s0, dict(cock, t=.34), dict(cock, t=.5), dict(arch, t=.5 + LAND * .3), dict(chop, t=.5 + LAND / 2, how="in"), dict(chop, t=.84), dict(lifts, t=.92), end], 1.5, step=.06)

    knock = more(stand, {"body": [-5, 6, 3, 0, -.4, -1.2], "chest": [-9, 8, 5], "head": [-6, -14, 9]}, slab={"foot": (6.6, 0, 10.6), "rot": (-12, 9, 0)})
    P.once("hurt", [s0, dict(knock, t=.35), end], .42, step=.06)
    P.once("notice", [s0, dict(more(stand, {"chest": [-3, 6, 0], "head": [-3, 14, 0]}), t=.32), dict(more(stand, {"chest": [-2, -6, 0], "head": [2, -14, 0]}, slab={"foot": (6.6, 1.6, 10.9), "rot": (-6, 6, 0)}), t=.58), dict(more(stand, {"chest": [2, -4, 0], "head": [4, -10, 0]}), t=.70, how="in"), end], 1.7, step=.12)

    # staggered: the stone goes over on its side and has him by the arm; he is on a knee beside it, all of him open
    jolt = {"pose": {"body": [-12, 8, 5, 0, -1.0, -2.6], "chest": [-14, 8, 6], "head": [-16, -10, 12]}, "feet": {"leg_l": [.9, 0, 1.4], "leg_r": [-1.4, 0, -5.0]}, "slab": {"foot": (10.5, 1.9, 9.6), "rot": (-4, -8, 16)}, "L": ("ring", 0),
            "R": ("maul", (-15.0, 21.0, 2.0), (-.75, -.5, -.3), (0, -.3, .95)), "maul": "held"}
    knee = {"pose": {"body": [12, 10, -13, 1.4, -8.8, -1.4], "spine": [8, 0, -6], "chest": [8, 10, -8], "neck": [10, 0, 0], "head": [14, 10, 10]}, "feet": {"leg_l": [1.8, 0, 4.0], "leg_r": [-1.6, 3.6, -8.4, 62]}, "slab": {"ring": (14.4, 7.2, 10.4), "rot": (-20, -8, 86)}, "L": ("ring", 0),
            "R": ("maul", (-9.0, 9.2, 4.4), (-.78, -.20, .55), (0, -.9, -.3)), "maul": "held", "poleL": (1, .2, -.4)}
    sag = more(knee, {"chest": [4, 0, 0], "head": [6, 4, 4], "body": [1, 0, 0, 0, -.2, 0]})
    P.once("reel", [s0, dict(jolt, t=.14), dict(knee, t=.36, how="in", arc=(0, 3.0, 0)), dict(sag, t=.52), dict(knee, t=.68), dict(sag, t=.78), dict(end, arc=(0, 3.5, 0))], 2.15, step=.09)

    # how he is found, and how he ends: on his back under it, his boots out at the foot
    lying = {"pose": {"body": [-90, 0, 0, 0, -14.7, 0], "spine": [0, 0, 0], "chest": [-4, 0, 0], "neck": [-14, 0, 0], "head": [-12, 0, 0]}, "feet": {"leg_l": [1.0, 2.6, 17.2, -74], "leg_r": [-.8, 2.5, 16.8, -70]}}
    lid = {"mid": (0, 9.9, -8.2), "rot": (-90, 0, 0)}
    under = lambda sg: ("free", (sg * 5.0, 3.2, -1.0), (0, .1, 1), (0, -.2, 1), .25)      # noqa: E731
    beside = ("lies", (-11.0, 2.5, 1.5), (-.2, 0, -.98), (-1, 0, 0))
    bed = dict(lying, slab=lid, L=("free", (5.0, 2.6, -2.0), (1, .1, 0), (0, -.1, 1), .3), R=("free", (-5.0, 2.6, -2.0), (-1, .1, 0), (0, -.1, 1), .3), maul=beside, poleL=(1, 0, -.4), poleR=(1, 0, -.4))
    P.bed = bed
    P.loop("rest", [dict(bed, t=0), dict(bed, t=1)], 8.0, step=8)
    k.P = P
    _gaits(k, P, stand)
    _risen(k, P, stand, bed)
    _lies_down(k, P, stand, bed)
    k.reach_bad = P.bad


def _gaits(k, P, stand):
    L = k.geo["hip"] / 16
    k.clips["walk"] = {"stride": r(1.0 * L, 2), "legs": {"duty": .64, "lift": 2.0, "tuck": 30, "contact": {"leg_l": 0, "leg_r": .5}}, "pose": {"body": [6, 0, 0, 0, -.9, 0]}}
    k.clips["run"] = {"stride": r(1.75 * L, 2), "legs": {"duty": .46, "lift": 3.4, "tuck": 44, "contact": {"leg_l": 0, "leg_r": .5}}, "pose": {"body": [12, 0, 0, 0, -1.6, 0]}}
    import monster_kit as mk
    mk.fit_gait(k)
    for name in ("walk", "run"):
        c = k.clips[name]
        sink = (list(c["pose"]["body"]) + [0] * 6)[4]
        step = c["stride"] * 16
        ms = []
        n = 16
        for i in range(n + 1):
            t = i / n
            s, w = math.sin(math.tau * t), math.cos(math.tau * t)
            if name == "walk":
                on, off_ = .58, .10                                    # it stands from here till there, and the ground goes by under him
                q = (t - on) % 1
                stay = (off_ - on) % 1
                if q < stay:
                    v = q / stay
                    z, y, lean = 17.2 - step * q, 0.0, lerp(-14, 7, v)
                else:
                    v = (q - stay) / (1 - stay)
                    e = v * v * (3 - 2 * v)
                    z, y, lean = lerp(17.2 - step * stay, 17.2, e), 3.2 * math.sin(math.pi * v), lerp(7, -14, e)
                    v = 1 - v
                heave = math.sin(math.pi * (((t - on) % 1 - stay) / (1 - stay))) if q >= stay else 0.0
                pose = {"body": [6, r(3 * w), r(4 + 3 * heave), r(-.7 - .5 * heave), r(sink + .25 * math.cos(2 * math.tau * (t - .3)) - .25), 0], "spine": [6, 0, r(2 + 3 * heave)], "chest": [r(9 - 4 * heave), r(-3 * w + 4), r(1 + 2 * heave)], "neck": [4, 0, 0], "head": [r(-14 + 3 * heave), 0, r(-4 - 4 * heave)]}
                m = {"t": t, "pose": pose, "slab": {"foot": (7.0, y, z), "rot": (lean, 6, r(-2 * heave))}, "L": ("ring", 0), "R": ("maul", (-9.4, 17.0 + .4 * s, 3.0 - 2.6 * w), (-.16, -.86, .48 - .12 * w), (0, .5, .86)), "maul": "held"}
            else:
                pose = {"body": [12, r(5 * w), r(3 * s), 0, r(sink + .4 * math.cos(2 * math.tau * (t - .3)) - .4), 0], "spine": [8, 0, 0], "chest": [12, r(-6 * w), 0], "neck": [2, 0, 0], "head": [-26, 0, 0]}
                m = {"t": t, "pose": pose, "slab": {"ring": (3.2, 20.4 + .5 * math.cos(2 * math.tau * (t - .2)), 11.6), "rot": (r(7 + 2 * s), 0, r(2 * w))}, "L": ("ring", 0), "R": ("maul", (-10.5, 17.6, -1.0 - 3.0 * w), (-.25, -.35, -.90), (0, -.9, .3)), "maul": "held"}
            ms.append(m)
        P.loop(name, [dict(m, how="lin") for m in ms], 1.0, step=1, clip={q: v for q, v in c.items() if q not in ("pose", "keys")})
        k.clips[name].pop("cycle_s", None)


SIT = {"body": [-14, 0, 0, 0, -14.0, 0], "spine": [12, 0, 0], "chest": [16, 0, 0], "neck": [4, 0, 0], "head": [-10, 0, 0]}


def _risen(k, P, stand, bed):
    """Seen: two hands come out from under the stone. He sits up behind it, stands up by it, takes the maul, and sets the stone
    down before him, so that one can read who he is."""
    grip_ = more(bed, {}, L=("edge", 20.0), R=("edge", 20.0), poleL=(1, .2, -.2), poleR=(1, .2, -.2))
    heave = {"pose": {"body": [-62, 0, 0, 0, -14.0, 0], "spine": [10, 0, 0], "chest": [12, 0, 0], "neck": [10, 0, 0], "head": [14, 0, 0]}, "feet": {"leg_l": [1.4, .4, 14.0, -20], "leg_r": [-1.4, .4, 13.0, -20]},
             "slab": {"foot": (0, 6.6, 15.4), "rot": (-46, 0, 0)}, "L": ("edge", 17.0), "R": ("edge", 17.0), "maul": bed["maul"], "poleL": (1, -.2, -.2), "poleR": (1, -.2, -.2)}
    sits = {"pose": SIT, "feet": {"leg_l": [1.8, 0, 9.6], "leg_r": [-1.8, 0, 8.8]}, "slab": {"foot": (0, 0, 16.6), "rot": (-1, 0, 0)}, "L": ("edge", 16.0), "R": ("edge", 16.0), "maul": bed["maul"], "poleL": (1, -.3, -.2), "poleR": (1, -.3, -.2)}
    at, along, up = bed["maul"][1:]
    takes = more(sits, {"chest": [6, -14, -8], "body": [4, 0, -6]}, slab={"foot": (1.2, 0, 16.6), "rot": (-1, 2, 0)}, R=("maul", at, along, (0, -1, .1)), poleR=(1, .3, -.3))
    knees = {"pose": {"body": [12, 0, 0, 0, -8.6, 3.4], "spine": [4, 0, 0], "chest": [6, 0, 0], "neck": [0, 0, 0], "head": [-14, 0, 0]}, "feet": {"leg_l": [1.8, 0, 8.6], "leg_r": [-1.6, 0, .6]}, "slab": {"foot": (4.0, 0, 17.4), "rot": (0, 4, 0)}, "L": ("edge", 21.0),
             "R": ("maul", (-10.0, 12.0, 9.0), (-.2, -.70, .30), (.1, .4, .9)), "maul": "held", "poleL": (1, -.2, -.3)}
    swings = more(knees, {"body": [-12, 0, -4, 0, -3.2, -2.8]}, feet={"leg_l": [1.8, 0, 9.2], "leg_r": [-1.8, 0, 5.0]}, slab={"foot": (2.4, 0, 17.0), "rot": (0, 3, 0)}, L=("edge", 18.0), R=("maul", (-12.5, 10.5, 3.0), (-.95, -.28, -.15), (.2, -.6, .7)))
    aloft = more(stand, {"body": [-5, 0, 3, 0, .4, -.6], "chest": [-9, 0, 0], "head": [2, 0, 0]}, slab={"foot": (5.4, 5.6, 12.0), "rot": (-6, 4, 0)})
    thud = more(stand, {"body": [4, 0, 0, 0, -1.4, .8], "chest": [6, 0, 0], "head": [-10, 0, 0]}, slab={"foot": (6.2, 0, 11.6), "rot": (-2, 5, 0)})
    P.once("signature", [dict(bed, t=0), dict(grip_, t=.09), dict(grip_, t=.12), dict(heave, t=.27, arc=(0, 2.0, 0)), dict(sits, t=.38), dict(takes, t=.48), dict(swings, t=.545), dict(knees, t=.61), dict(more(stand, {}), t=.74), dict(aloft, t=.84), dict(thud, t=.90, how="in"), dict(thud, t=.94), dict(stand, t=1)], 4.0, step=.14, near_=1.3)


def _lies_down(k, P, stand, bed):
    """He turns the stone to himself and reads what is on it. He turns it back. He puts away what he carried, the maul and the
    chain; then he sits, and lies down, and draws it over him; and last the hands go under."""
    maul_, chain_ = bed["maul"], ("lies", (-12.2, .5, 12.6), (0, 1, 0), (-.35, 0, -.94))
    side = more(stand, {"chest": [2, 0, 0], "head": [4, -6, 0]}, slab={"foot": (4.6, 0, 13.2), "rot": (0, 92, 0)}, L=("near", 20.0))
    to_him = {"pose": {"body": [4, 0, 0, 0, -.6, 0], "spine": [4, 0, 0], "chest": [8, 0, 0], "neck": [10, 0, 0], "head": [14, 4, 0]}, "feet": stand["feet"], "slab": {"foot": (3.0, 0, 15.4), "rot": (-4, 180, 0)}, "L": ("edge", 22.0), "R": ("maul", (-8.8, 17.0, 7.0), (-.10, -.985, .14), (.1, .2, .97)), "maul": "held"}
    reads = more(to_him, {"body": [5, 0, 0, 0, -1.0, -2.6], "spine": [4, 0, 0], "chest": [5, 0, 0], "neck": [4, 0, 0], "head": [14, 0, 0]})
    lays = {"pose": {"body": [29, -8, -10, -1.7, -9.7, 0], "spine": [11, 0, -4], "chest": [13, -11, -8], "neck": [4, 0, 0], "head": [4, 6, 0]}, "feet": {"leg_l": [1.6, 0, 3.4], "leg_r": [-1.4, 0, -4.4]}, "slab": {"foot": (3.0, 0, 17.4), "rot": (0, 0, 0)}, "L": ("edge", 18.0),
            "R": ("maul", maul_[1], maul_[2], (0, -1, .1)), "maul": "held", "poleR": (1, .2, -.3)}
    draws = more(stand, {"chest": [4, -10, -2], "head": [6, 0, 0]}, slab={"foot": (4.2, 0, 16.6), "rot": (0, 30, 0)}, L=("edge", 21.0), R=("maul", (-11.0, 15.5, .5), (-.25, -.62, -.74), (0, -.76, .6)))
    lays_ = dict(lays, maul=maul_)
    c, up, f = CHAIN
    takes = {"pose": {"body": [2, 0, 0, 0, -2.0, -.6], "spine": [6, 0, 0], "chest": [8, 0, 0], "neck": [10, 0, 0], "head": [18, 0, 0]}, "feet": {"leg_l": [1.2, 0, 1.6], "leg_r": [-1.4, 0, -2.0]}, "slab": {"foot": (3.0, 0, 16.6), "rot": (0, 0, 0)}, "L": ("edge", 21.0),
             "R": ("chain", (.7, .2, .5), (.2, -.3, -.9), .4), "maul": maul_, "poleR": (1, -.5, 0)}
    holds = dict(takes, R=("chain", (.7, .2, .5), (.2, -.3, -.9), .95))
    raises = more(takes, {"head": [8, 0, 0]}, R=("free", (-1.5, 38.6, 10.6), (.9, .1, .2), (0, .9, .4), 1.0), chain=("hand", (0, 1, .2), (0, -.1, 1), 26.0, 0.0), poleR=(1, .2, .2))
    lifted = more(takes, {"chest": [-4, 0, 0], "head": [-4, 0, 0]}, R=("free", (-10.5, 31.0, 11.0), (.3, .2, .9), (-.2, .9, .2), 1.0), chain=("hand", (.1, .1, 1), (0, 1, -.1), 116.0, -20.0), poleR=(1, -.4, 0))
    puts = more(lays_, {"body": [4, 0, 0, 0, -.6, 0], "head": [8, 0, 0]}, R=("free", (-12.6, 3.8, 8.2), (0, 0, 1), (0, -1, .2), .7), chain=chain_, chainarc=(0, 2.0, 0), slab={"foot": (2.0, 0, 17.4), "rot": (0, 0, 0)})
    sits = {"pose": mix(SIT, {"head": [12, 0, 0]}), "feet": {"leg_l": [1.8, 0, 9.6], "leg_r": [-1.8, 0, 8.8]}, "slab": {"foot": (0, 0, 16.6), "rot": (-1, 0, 0)}, "L": ("edge", 16.0), "R": ("edge", 16.0), "maul": maul_, "chain": chain_, "poleL": (1, -.3, -.2), "poleR": (1, -.3, -.2)}
    back = {"pose": {"body": [-58, 0, 0, 0, -14.0, 0], "spine": [8, 0, 0], "chest": [10, 0, 0], "neck": [10, 0, 0], "head": [10, 0, 0]}, "feet": {"leg_l": [1.4, .4, 14.0, -24], "leg_r": [-1.4, .4, 13.0, -24]}, "slab": {"foot": (0, 6.4, 17.0), "rot": (-48, 0, 0)}, "L": ("edge", 18.0), "R": ("edge", 18.0),
            "maul": maul_, "chain": chain_, "poleL": (1, -.2, -.2), "poleR": (1, -.2, -.2)}
    lain = dict(bed, maul=maul_, chain=chain_)
    low_ = dict(lain, slab={"mid": (0, bed["slab"]["mid"][1], 2.6), "rot": (-90, 0, 0)}, L=("edge", 24.0), R=("edge", 24.0), poleL=(1, .2, -.2), poleR=(1, .2, -.2))
    drawn = dict(low_, slab=bed["slab"], L=("edge", 18.0), R=("edge", 18.0))
    rests = dict(drawn, L=("edge", 16.5, .2), R=("edge", 16.5, .2))
    P.once("dead", [dict(stand, t=0), dict(side, t=.065), dict(to_him, t=.12), dict(reads, t=.17), dict(reads, t=.25), dict(side, t=.295), dict(draws, t=.33), dict(lays, t=.385), dict(lays_, t=.395), dict(takes, t=.45), dict(holds, t=.465), dict(raises, t=.505), dict(lifted, t=.545), dict(puts, t=.62),
                    dict(sits, t=.68), dict(back, t=.76), dict(low_, t=.81, how="in"), dict(low_, t=.835), dict(drawn, t=.905), dict(rests, t=.935), dict(lain, t=.985, light=0), dict(lain, t=1, light=0)], 9.0, step=.2, near_=1.3)
    _trickle(P)
    for c in sorted(k.clips):
        thin(k.clips[c])
    _END["dead"] = copy.deepcopy(k.clips["dead"])
    _END["falls"] = [[.375, .3, .0], [.81, 1.0, .1], [.905, .4, -.5]]


SPECIES["boss_house_founder"] = boss_house_founder


@end_of("boss_house_founder")
def _under_his_name(spec, clip, A):
    """No fall: he does it himself, and slowly. What falls.py wrote is taken out for it."""
    if "dead" not in _END:
        boss_house_founder()
    own = copy.deepcopy(_END["dead"])
    clip["keys"][:] = own["keys"]
    clip["pose"] = own["pose"]
    clip["cycle_s"], clip["even"] = own["cycle_s"], True
    spec["falls"] = copy.deepcopy(_END["falls"])
    A.done = []
