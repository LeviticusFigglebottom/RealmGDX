"""The pine marten: a chestnut rope of a beast with a cream bib, a wedge of a face, round pale-rimmed ears and a brush of a tail. It
hardly walks: it bounds, the back rounding up, and both hind feet come down in the prints the fore feet have just left. To
look at you it sits up on end."""
from make_wild import Beast, about, bring, hang, mouth, osc, topple

TAIL = ["tail%d" % i for i in range(4)]


def pine_marten():
    k = Beast("pine_marten", "A pine marten: long, chestnut and quick, a cream bib, round pale-rimmed ears, a brush of a tail; it goes in bounds.", .2)
    k.colors.update({"coat": "#573826", "deep": "#35231b", "light": "#765239", "points": "#2a1c17", "cream": "#cfb27c", "pale": "#dccaa0", "skin": "#1d1614", "inner": "#7b5a4c", "maw": "#7a3634", "tooth": "#ded6c2", "whisk": "#a3937b", "claw": "#6f6150"})
    k.mats.update({"ear": {"kind": "coat", "color": "coat"}, "paw": {"kind": "coat", "color": "points"}, "glint": {"kind": "matte", "color": "eye_lit"}, "brush": {"kind": "hair", "color": "coat"}, "skin": {"kind": "matte", "color": "skin"}, "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}, "whisk": {"kind": "matte", "color": "whisk"}})
    k.finish["brush"] = {"grain": .16, "streak": 6, "top": .08, "under": .18, "edge": .06}
    N0, N1, HD = (2.66, 2.95), (3.02, 3.72), (3.36, 4.42)
    T = [(2.36, -3.60), (2.26, -5.00), (2.10, -6.45), (1.95, -7.90)]
    k.frame4([(2.40, -2.55), (2.48, -1.30), (2.44, 0), (2.38, 1.20), (2.34, 2.25)], [N0, N1], HD, (-.16, .02), (.60, .20, -.14), T)
    k.path("torso", "coat", [(2.38, -3.74, .38, .42, "hind"), (2.36, -3.34, .64, .70, "hind"), (2.36, -2.35, .78, .84, "hind"), (2.44, -1.00, .67, .69, "loin"), (2.41, .25, .64, .67, "body"), (2.34, 1.45, .69, .74, "rib"), (2.34, 2.35, .68, .74, "chest"), (2.48, 3.00, .60, .66, "chest")], c=.32)
    k.path("neck", "coat", [(2.44, 2.60, .64, .70, "chest"), (2.70, 3.10, .62, .64, "neck1"), (3.02, 3.72, .60, .56, "neck2"), (3.24, 4.16, .61, .50, "head")], c=.28, caps=[False, False])
    # the head: flat on top, broad from ear to ear, and the muzzle cut short
    k.on("head", "coat", "head", None, [(-.56, .00, .48, .34), (-.24, .04, .68, .43), (.16, .04, .70, .43), (.46, -.02, .56, .34), (.62, -.08, .37, .24), (.84, -.10, .29, .19), (.93, -.10, .18, .13)], at=[0, *HD], c=.22, dir=-5)
    k.on("chin", "coat", "jaw", "head", [(.02, -.32, .44, .13), (.50, -.31, .30, .10), (.82, -.29, .18, .07)])
    k.on("mouth", "maw", "head", "head", [(.30, -.245, .28, .04), (.82, -.255, .18, .035)])
    mouth(k, (.02, .52), -.20, -.31, (.44, .38))
    k.tube("fang_l", "tooth", "head", [[.14, -.20, .82, .032, .032], [.14, -.35, .80, .01, .01]], on="head")
    k.on("nose", "skin", "head", "head", [(.86, -.02, .12, .08), (.99, -.05, .09, .055)])
    # ears: small and round, low on the sides of the head, their rims pale
    k.on("ear_l", "ear", "ear_l", "head", [(-.14, 0, .20, .10), (.12, .02, .25, .09), (.28, .02, .20, .07), (.37, 0, .10, .05)], at=[.60, .20, -.14], dir=98, rot=[0, 0, -46])
    k.eye([.50, .10, .47], .075, .072, .09, glint=0)
    k.on("glint_l", "glint", "eye_l", "head", [(.0, .025, .012, .02), (.045, .025, .012, .02)], at=[.595, .10, .47])
    k.bones.append({"name": "feel_l", "parent": "head", "on": "head", "at": [.24, -.13, .76], "mirror": True})
    for i, (dy, dz) in enumerate(((.02, -.26), (-.12, -.18))):
        k.tube("whisk%d_l" % i, "whisk", "feel_l", [[.24, -.13, .76, .013, .013], [.82, -.13 + dy, .76 + dz, .008, .008]], on="head")
    # legs a hand's breadth long, under a beast three times as long as it is high
    F = [(.54, 2.06, 2.42), (.66, 1.24, 2.10), (.60, .42, 2.40), (.60, 0, 2.56)]
    k.limb("fore_l", "chest", F, [26, -66], [(0, -.32, .32, .50), (0, .35, .42, .58), (0, 1.0, .29, .37), (1, .5, .23, .28), (1, .96, .19, .22), (2, .45, .19, .21)], c=.11, glide=.46)
    H = [(.56, 2.22, -2.65), (.74, 1.24, -2.02), (.64, .46, -2.86), (.64, 0, -2.66)]
    k.limb("hind_l", "hind", H, [-36, 68], [(0, -.25, .38, .62), (0, .32, .53, .78, -.1), (0, 1.0, .37, .46), (1, .5, .25, .33), (1, .96, .20, .25), (2, .45, .19, .21)], c=.12, glide=.40)
    for n, J, lo in (("fore", F, .9), ("hind", H, 1.05)):
        x, z = J[-1][0], J[-1][2]
        k.along(n + "paw_l", "paw", n + "_l2", [(z - .44 * lo, x, .18, .20, .17), (z + .04, x, .17, .30, .17), (z + .32 * lo, x, .11, .32, .10)])
        k.along(n + "toe_l", "paw", n + "_l2", [(z + .16, x, .10, .15, .10), (z + .50 * lo, x, .07, .13, .065)], caps=[False, True])
        k.along(n + "claw_l", "claw", n + "_l2", [(z + .28 * lo, x, .08, .25, .03), (z + .56 * lo, x, .025, .22, .02)], caps=[False, True])
    # the brush: two thirds as long as all the rest of it, and as thick near its end as at its middle
    k.path("tail", "brush", [(T[0][0], T[0][1] + .35, .34, .36, "tail0"), (T[1][0] + .05, T[1][1] + .70, .44, .48, "tail0"), (T[1][0] - .06, T[1][1] - .55, .52, .56, "tail1"), (T[2][0] - .06, T[2][1] - .60, .56, .60, "tail2"), (T[3][0] - .04, T[3][1] - .40, .55, .58, "tail3"), (T[3][0] - .14, T[3][1] - 1.20, .40, .42, "tail3"), (T[3][0] - .20, T[3][1] - 1.62, .12, .13, "tail3")], c=.20)
    # coat: guard hairs dark over a paler underfur; dark stockings; the bib
    k.tint("deep", .6, ["torso", "tail", "head", "neck"], n=[0, 1, 0], nmin=.6, ax=[0, .55], soft=.35)
    k.tint("light", .55, ["torso", "neck", "hind_*", "fore_*"], spots={"scale": .6, "min": .60, "seed": 14, "stretch": [1.3, 1.3, .5]})
    k.tint("deep", .5, ["torso", "tail", "hind_*", "fore_*"], spots={"scale": .75, "min": .62, "seed": 6, "stretch": [1.2, 1.2, .55]})
    k.tint("light", .5, ["torso"], n=[0, -1, 0], nmin=.35)
    k.tint("points", .85, ["fore_*", "hind_*"], y=[-1, .95], soft=.5)
    k.tint("points", .8, ["tail"], z=[-99, T[3][1] - .3], soft=.8)
    k.tint("cream", .97, ["neck", "torso"], ball={"at": [0, 2.24, 3.30], "r": [.66, .90, 1.35]}, soft=.22)
    k.tint("cream", .95, ["head"], space="part", y=[-9, -.16], z=[-.6, .8], soft=.05)
    k.tint("cream", .95, ["chin", "jowl_*"])
    k.tint("gullet", .95, ["chin"], n=[0, 1, 0], nmin=.6)
    k.tint("cream", .6, ["torso"], spots={"scale": .4, "min": .66, "seed": 9}, ball={"at": [0, 1.7, 2.6], "r": [.6, .5, .9]})
    k.tint("deep", .6, ["head"], space="part", y=[-.12, .26], z=[.40, 1.0], ax=[.0, .8], soft=.1)
    k.tint("pale", .85, ["ear_*"], space="part", z=[.29, 9], soft=.03)
    k.tint("inner", .75, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .17], z=[-9, .25])
    k.coats = {"wild": {}, "dark": {"colors": {"coat": "#43291d", "deep": "#271914", "light": "#614129", "cream": "#c39a5c", "pale": "#d6bd8c"}}}
    k.life["tail"], k.life["tail_stream"], k.life["ears_flat"] = TAIL, .3, [-40, 0, -24]
    k.look = {"rim": .26, "eye_shine": .8}
    motion(k, F, H)
    return k


BACK = {"feel_l": [0, 60, 0], "feel_r": [0, -60, 0]}
FLAT = {"ear_l": [-44, -20, -26], "ear_r": [-44, 20, 26]}


def tail(*rx, ry=None):
    return {b: [a, (ry[i] if ry else 0), 0] for i, (b, a) in enumerate(zip(TAIL, rx))}


def limp(k, name):
    """The pitch of a hung paw, which a held clip takes from its keys alone."""
    turn = {n: [0, 0, 0, v[3]] for n, v in k.clips[name]["feet"].items() if len(v) > 3}
    k.clips[name]["keys"] = [{"t": 0, "feet": turn}, {"t": 1, "feet": dict(turn)}]


def motion(k, F, H):
    hip = (H[0][1], H[0][2])
    muzzle = (0, k.at["head"][1] - .34, k.at["head"][2] + .88)
    k.loop("stand", {"loin": [-7, 0, 0], "hind": [-8, 0, 0], "rib": [7, 0, 0], "chest": [6, 0, 0], "neck1": [-14, 0, 0], "neck2": [-6, 0, 0], "head": [12, 0, 0], **tail(-6, -4, 4, 8)},
           [osc("chest", "rx", .8, 0, 2), osc("neck1", "ry", 10, .1), osc("head", "ry", 18, .2), osc("head", "rx", 3, .1, 3), osc("ear_l", "ry", 14, .3, 3), osc("tail1", "ry", 7), osc("tail2", "ry", 10, .15)], 3.0)
    # the walk: short, low, the back never quite flat, as if it held itself in
    k.gait("walk", .31, .42, .60, .42, {"hind_r": 0.0, "fore_r": .24, "hind_l": .5, "fore_l": .74}, {"body": [0, 0, 0, 0, -.25, 0], "loin": [-10, 0, 0], "hind": [-10, 0, 0], "rib": [10, 0, 0], "chest": [9, 0, 0], "neck1": [6, 0, 0], "neck2": [2, 0, 0], "head": [-12, 0, 0], **tail(-4, -4, 4, 8)},
           [osc("body", "y", .10, .3, 2), osc("hind", "ry", 9, .05), osc("loin", "ry", 5, .1), osc("rib", "ry", -5, .1), osc("chest", "ry", -7, .05), osc("chest", "rz", 4, .74), osc("neck1", "ry", 5, .15), osc("head", "ry", 4, .3), osc("tail0", "ry", -6, .2), osc("tail1", "ry", -8, .35), osc("tail2", "ry", -9, .5)], tuck=36)
    # the bound: down on both fore feet, the back rounds up, and the hind feet come into the prints the fore feet are leaving;
    # then it lets go like a bow and is gone, a long flat leap with the tail behind it
    lag = .43
    S = (F[-1][2] - H[-1][2]) / lag / 16
    up = lag - .10                                                    # when the hoop is highest
    k.gait("run", S, .36, .21, .80, {"fore_l": 0.0, "fore_r": .05, "hind_l": lag, "hind_r": lag + .05},
           {"body": [0, 0, 0, 0, .10, 0], "loin": [-9, 0, 0], "hind": [-10, 0, 0], "rib": [10, 0, 0], "chest": [8, 0, 0], "neck1": [-8, 0, 0], "head": [-4, 0, 0], **tail(4, 0, 0, 0), **{b: [v * .3 for v in q] for b, q in FLAT.items()}},
           [osc("body", "y", .60, up), osc("body", "rx", 8, up - .22), osc("loin", "rx", -17, up), osc("hind", "rx", -20, up + .02), osc("rib", "rx", 17, up - .02), osc("chest", "rx", 15, up - .04), osc("neck1", "rx", -17, up - .04), osc("neck2", "rx", -6, up), osc("head", "rx", -7, up + .04),
            osc("tail0", "rx", 22, up + .03), osc("tail1", "rx", 11, up + .14), osc("tail2", "rx", 12, up + .28), osc("tail3", "rx", 12, up + .40)], tuck=62)
    crouch = {"body": [5, 0, 0, 0, -.6, 0], "loin": [-12, 0, 0], "hind": [-14, 0, 0], "rib": [8, 0, 0], "chest": [8, 0, 0], "neck1": [18, 0, 0], "neck2": [8, 0, 0], "head": [4, 0, 0], **tail(4, 2, 2, 0, ry=(6, 14, 16, 14))}
    low = {"fore_l": [-.1, 0, .55], "fore_r": [.1, 0, .30], "hind_l": [.15, 0, .55], "hind_r": [-.15, 0, .70]}
    k.loop("graze", dict(crouch), [osc("head", "rx", 7, 0, 3), osc("neck1", "rx", 4, .02, 3), osc("head", "rz", 16, .1), osc("neck2", "ry", 9, .1), osc("jaw", "rx", 8, 0, 7), osc("tail2", "ry", 8, .2)], 2.4, feet=low)
    bring(k, "graze", "head", muzzle, .30, {"neck1": 14, "neck2": 8}, least=-3)
    k.clips["graze"]["pose"]["jaw"] = [9, 0, 0]
    k.loop("drink", dict(crouch), [osc("jaw", "rx", 5, 0, 7), osc("head", "rx", 2, 0, 7), osc("ear_l", "ry", 12, 0, 2), osc("tail2", "ry", 8)], 2.0, feet=low)
    bring(k, "drink", "head", muzzle, .06, {"neck1": 14, "neck2": 8}, least=-3)
    # it sits up to look: on end like a peg, the paws hung before the bib, the brush laid out behind it
    post = {"body": about(k, hip, -66, -1.10, .35), "loin": [4, 0, 0], "hind": [0, 0, 0], "rib": [-4, 0, 0], "chest": [-2, 0, 0], "neck1": [18, 0, 0], "neck2": [16, 0, 0], "head": [36, 0, 0], **tail(62, 6, 4, 0, ry=(0, -16, -18, -14))}
    k.loop("alert", post, [osc("head", "ry", 20), osc("head", "rx", 4, .15, 3), osc("neck1", "ry", 8, .05), osc("chest", "rx", 1, 0, 3), osc("ear_l", "ry", 10, .2, 3), osc("tail2", "ry", 5)], 3.0,
           feet={"fore_l": hang(k, post, "fore_l", -1.12, .55, -.18, 62), "fore_r": hang(k, post, "fore_r", -1.00, .62, -.18, 66), "hind_l": [.12, 0, .95], "hind_r": [-.12, 0, .95]})
    limp(k, "alert")
    k.loop("sleep", {**BACK, "fore_l0": [0, 0, 0, 0, .5, -.2], "fore_r0": [0, 0, 0, 0, .5, -.2], "body": [0, 0, 6, 0, -1.6, 0], "rib": [0, 27, 0], "chest": [3, 32, 0], "neck1": [12, 34, 0], "neck2": [8, 28, 0], "head": [-6, 24, 10], "loin": [0, -26, 0], "hind": [2, -34, 0], **tail(-4, 0, 0, 2, ry=(-38, -40, -34, -26))},
           [osc("rib", "rx", 1.4), osc("chest", "rx", 1.1, .05), osc("ear_l", "ry", 8, .2, 2), osc("tail3", "ry", 4, .3)], 4.4, feet={"fore_l": [.3, 1.6, .6, 0], "fore_r": [.7, 1.6, .8, 0], "hind_l": [.6, 1.6, .9, 0], "hind_r": [1.0, 1.6, 1.0, 0]}, attach=1)
    k.lies.append("sleep")
    # stands its ground: hooped, stiff, the brush up over its back, all its small teeth at you, and in and back again
    k.loop("threat", {**FLAT, "body": [2, 0, 0, 0, .30, -.2], "loin": [-24, 0, 0], "hind": [-22, 0, 0], "rib": [24, 0, 0], "chest": [22, 0, 0], "neck1": [-38, 0, 0], "neck2": [-18, 0, 0], "head": [8, 0, 6], "jaw": [25, 0, 0], **tail(64, 22, 14, 10)},
           [osc("body", "z", .35), osc("neck1", "rx", 6, .1), osc("head", "rx", -5, .1), osc("head", "rz", 5, .2), osc("jaw", "rx", 7, 0, 3), osc("tail1", "ry", 7, 0, 3), osc("tail3", "ry", 10, .2, 3)], 1.3, feet={"fore_l": [.18, 0, -.55], "fore_r": [-.18, 0, -.25], "hind_l": [.18, 0, .95], "hind_r": [-.18, 0, .65]})
    topple(k, {**BACK, "body": [0, 5, 84, 0, -2.0, 0], "loin": [-8, 0, 0], "hind": [-8, 0, 0], "rib": [8, -2, 0], "chest": [8, -3, 0], "neck1": [6, -4, 0], "neck2": [4, -3, 0], "head": [-8, 6, 2], "jaw": [10, 0, 0], **tail(-10, 6, 12, 10, ry=(4, 0, 0, 0))},
           {"fore_l": [-.1, .75, .5, 40], "fore_r": [.1, .9, .2, 30], "hind_l": [-.1, .7, .4, 20], "hind_r": [.1, .5, -.2, 30]}, 1.0,
           kneel={"body": [4, 0, 12, 0, -.5, 0], "neck1": [18, 0, 0], "head": [10, 0, 0], **tail(-6, 0, 4, 4)}, sink=-.5)
    k.track = {"prints": {"fore": ["#..#..#..#", "..........", ".#.#..#.#.", "...####..#", "..######..", "...####...", "..........", "....##...."], "hind": ["#..#..#..#", "..........", ".#.#..#.#.", "...####..#", "..######..", "...####...", ".........."]}, "cell_m": .006, "stride_m": round(S, 2), "gauge_m": .075,
               "order": "in pairs, a little aslant, the hind feet set in the prints of the fore, so that four feet leave two marks; then a leap",
               "doc": "Five toes and their claws, two and two and two across the snow like stitches, and where they stop, look up."}


SPECIES = {"pine_marten": pine_marten}
