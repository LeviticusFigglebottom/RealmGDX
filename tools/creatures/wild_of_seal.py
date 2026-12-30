"""The grey seal. On land it has no legs to speak of: it throws its breast forward, comes down on it, and drags the rest after in a
hump that runs down its back; the fore flippers only steady it. So its gaits are drawn as heights along the back (`Back.over`),
and every key is then let down until it bears on the ground. `swim` and `dive` have y = 0 at the water line. The fish is a bone of
its own (`catch`), inside the body until it feeds."""
import math

import monster_kit as mk
from make_wild import Beast, osc, r

CHAIN = ["hind", "loin", "body", "rib", "chest", "neck1", "neck2", "head"]      # from the back forward


def seal(young=False):
    if young:
        k = Beast("seal_young", "A seal pup in its first white coat: a round head, black wet eyes, more fur than seal.", .25, .52)
        fat, hs, ln, fl = 1.12, 1.46, .84, .86
    else:
        k = Beast("seal", "A grey seal: a long Roman nose, a barrel of blubber, short clawed hands; it heaves itself along on its belly.", .25)
        fat, hs, ln, fl = 1.17, 1.06, 1, 1.08
    k.colors.update({"coat": "#7b7a74", "deep": "#45443f", "light": "#aaa699", "pale": "#c0b9a7", "wet": "#5b5a57", "skin": "#201d1c", "maw": "#5d2f30", "tooth": "#cfc7ae", "whisk": "#9d978a", "fish": "#a9b0b1", "fishd": "#4f5c61", "fishb": "#d2d5cd"})
    if young:
        k.colors.update({"coat": "#cbc4b1", "deep": "#a0967f", "light": "#e0dac9", "pale": "#ddd5c0", "wet": "#b7ae99"})
    k.mats.update({"skin": {"kind": "chitin", "color": "skin"}, "paw": {"kind": "coat", "color": "wet"}, "maw": {"kind": "matte", "color": "maw"}, "tooth": {"kind": "matte", "color": "tooth"}, "whisk": {"kind": "matte", "color": "whisk"}, "fish": {"kind": "matte", "color": "fish"}})
    k.finish["all"] = {"grain": .13, "streak": 5, "top": .10, "under": .20, "edge": .04} if not young else {"grain": .24, "streak": 4, "top": .06, "under": .20, "edge": .05}
    Z = lambda z: z * ln                                              # noqa: E731
    f = fat
    k.bone("body", [0, 2.6 * f, Z(.4)])
    k.bone("rib", [0, 2.6 * f, Z(2.8)], "body")
    k.bone("chest", [0, 2.6 * f, Z(5.0)], "rib")
    k.bone("neck1", [0, 2.7 * f, Z(6.8)], "chest")
    k.bone("neck2", [0, 2.95 * f, Z(8.3)], "neck1")
    hy, hz = 3.3 * f, Z(9.7)
    k.bone("head", [0, hy, hz], "neck2")
    k.bones.append({"name": "jaw", "parent": "head", "on": "head", "at": [0, r(-.5 * hs), r(.4 * hs)]})
    k.bone("loin", [0, 2.4 * f, Z(-2.0)], "body")
    k.bone("hind", [0, 1.95 * f, Z(-4.8)], "loin")
    k.bone("rump", [0, 1.25 * f, Z(-7.8)], "hind")
    k.bone("hflip_l", [.55, 1.05 * f, Z(-9.4)], "rump", True)
    k.bone("flip_l", [2.0 * f, 1.35 * f, Z(5.2)], "chest", True)
    k.bone("flipb_l", [2.75 * f, .62, Z(4.2)], "flip_l", True)
    k.bone("catch", [0, 2.5 * f, Z(1.0)], "body")
    k.path("torso", "coat", [(1.1 * f, Z(-9.9), .62 * f, .50 * f, "rump"), (1.15 * f, Z(-9.0), .95 * f, .82 * f, "rump"), (1.36 * f, Z(-7.6), 1.42 * f, 1.18 * f, "rump"), (1.85 * f, Z(-5.2), 2.12 * f, 1.78 * f, "hind"), (2.32 * f, Z(-2.4), 2.68 * f, 2.28 * f, "loin"),
                             (2.60 * f, Z(.4), 2.98 * f, 2.58 * f, "body"), (2.62 * f, Z(2.9), 2.92 * f, 2.60 * f, "rib"), (2.58 * f, Z(5.1), 2.55 * f, 2.40 * f, "chest"), (2.78 * f, Z(6.9), 1.98 * f, 1.95 * f, "neck1"), (3.02 * f, Z(8.4), (1.62 if not young else 1.72) * f, (1.58 if not young else 1.70) * f, "neck2"), (3.25 * f, Z(9.6), 1.36 * (1.12 if young else 1), 1.28 * (.98 if young else 1), "head")],
           c=1.45 if not young else 1.5, caps=[True, False])
    h = hs
    if young:
        rings = [(-1.2 * h, -.24 * h, .86 * h, .72 * h), (-.55 * h, .02 * h, 1.14 * h, .98 * h), (.25 * h, .08 * h, 1.18 * h, .98 * h), (.85 * h, -.02 * h, 1.0 * h, .80 * h), (1.25 * h, -.16 * h, .78 * h, .58 * h), (1.65 * h, -.24 * h, .66 * h, .46 * h), (1.85 * h, -.26 * h, .42 * h, .30 * h)]
    else:                                                              # the high straight nose of the grey one
        rings = [(-1.7, -.34, .95, .80), (-.8, -.06, 1.26, 1.06), (.2, .10, 1.28, 1.06), (1.0, .10, 1.10, .94), (1.8, .04, .94, .80), (2.5, -.04, .90, .70), (3.05, -.10, .80, .60), (3.28, -.12, .52, .42)]
    k.on("head", "coat", "head", None, rings, at=[0, hy, hz], c=.42 * h, dir=-4)
    e = 1.85 * h if young else 3.25
    k.on("chin", "coat", "jaw", "head", [(.1 * h, -.72 * h, .82 * h, .34 * h), (.6 * e, -.70 * h, .74 * h, .28 * h), (.90 * e, -.66 * h, .50 * h, .20 * h)], c=.12 * h)
    k.on("maw", "maw", "jaw", "head", [(.3 * h, -.41 * h, .70 * h, .07), (.86 * e, -.50 * h, .42 * h, .05)])
    k.on("nose", "skin", "head", "head", [(e - .28 * h, .10 * h, .34 * h, .20 * h), (e + .06 * h, .06 * h, .28 * h, .16 * h)])
    if not young:
        for i, (x, z) in enumerate(((.40, 2.95), (.58, 2.1))):
            k.tube("tooth%d_l" % i, "tooth", "head", [[x, -.58, z, .10, .10], [x, -.76, z + .03, .03, .03]], on="head")
    k.eye([(1.04 if young else 1.06) * h, .34 * h, (.55 if young else .9) * h], .18 * h if young else .22, .17 * h if young else .20, .16 * h if young else .14, glint=0)
    if young:                                                          # round, and nothing in it but the dark
        a, b_ = .18 * h, .17 * h
        k.parts[-1].update(c=r(.10 * h), rings=[{"s": r(q * a), "v": 0, "w": r(.16 * h * m), "h": r(b_ * v)} for q, v, m in ((-1, .45, .8), (-.55, .92, 1), (.55, .92, 1), (1, .45, .8))])
    else:
        k.tint("eye_lit", 1, mats=["eye"], space="part", y=[.12, 9], z=[.0, .16])
    for i, (dy, dz) in enumerate(((.16, -.35), (-.05, -.2), (-.25, -.3))):
        k.tube("whisk%d_l" % i, "whisk", "head", [[.62 * h, -.2 * h + dy * .5, e - .55 * h, .025, .025], [1.55 * h, (-.42 + dy) * h, e - .2 * h + dz * h, .015, .015]], on="head")
    k.on("earhole_l", "skin", "head", "head", [(-.09, 0, .05, .08), (.09, 0, .05, .08)], at=[1.20 * h, .16 * h, -.45 * h])
    # hands: an arm hidden in the blubber, a broad mitten, five claws
    x0, z0, z1 = 2.0 * f, Z(5.4), Z(4.2)
    k.tube("flipa_l", "coat", None, [[x0 - .6, 1.7 * f, z0, .62, .46], [x0 + .3, 1.12 * f, z0 - .4, .72, .36], [2.75 * f, .58, z1, .74, .26]], bones=["flip_l", "flip_l", "flipb_l"], up=[.6, .8, .2])
    k.tube("flipb_l", "paw", "flipb_l", [[2.62 * f, .66, z1 + .3, .74, .27], [3.15 * f, .34, z1 - 1.0 * fl, .86, .21], [3.45 * f, .16, z1 - 2.2 * fl, .62, .11]], up=[.35, 1, 0])
    for i in range(5):
        t = -1 + i / 2
        k.tube("claw%d_l" % i, "skin", "flipb_l", [[3.40 * f + t * .46, .24, z1 - 1.85 * fl - .1 * abs(t), .09, .08], [3.56 * f + t * .56, .08, z1 - 2.72 * fl + .32 * abs(t), .03, .03]])
    # the hind feet, soles together behind it, webbed
    k.tube("hflip_l", "paw", "hflip_l", [[.42, 1.08 * f, Z(-9.1), .34, .56], [.72, .95 * f, Z(-9.1) - 1.5 * fl, .26, .92], [1.02, .92 * f, Z(-9.1) - 3.1 * fl, .16, 1.10]], up=[0, 1, 0])
    for i, (dy, dz) in enumerate(((.80, -.95), (0, -.45), (-.72, -.95))):
        k.tube("web%d_l" % i, "paw", "hflip_l", [[1.0, .92 * f + dy * .92, Z(-9.1) - 2.95 * fl, .13, .34], [1.16, .92 * f + dy * 1.25, Z(-9.1) - (3.1 - dz) * fl, .05, .12]], up=[0, 1, 0])
    k.path("scut", "coat", [(1.45 * f, Z(-9.5), .36, .22, "rump"), (1.36 * f, Z(-9.9) - .8, .16, .10, "rump")])
    fs = 1.0 if not young else .4
    k.along("catch", "fish", "catch", [(Z(1.0) - s, 0, 2.5 * f, w * fs, u * fs) for s, w, u in ((2.1, .05, .62), (1.4, .10, .18), (.3, .34, .58), (-.8, .30, .50), (-1.7, .08, .10))])
    A = ["torso", "head", "chin", "flipa_*", "scut"]
    if young:
        k.tint("deep", .45, A, spots={"scale": .8, "min": .60, "seed": 5, "stretch": [1.2, 1.2, .6]})
        k.tint("light", .7, A, n=[0, 1, 0], nmin=.4, spots={"scale": .7, "min": .42, "seed": 8})
        k.tint("wet", .6, ["torso", "chin"], y=[-1, .9], soft=.8)
        k.tint("deep", .75, ["head"], space="part", z=[1.3 * h, 9], soft=.4)
        k.coats = {"white": {}, "moulting": {"paint": [{"color": "#77756c", "a": .9, "parts": ["head", "flipa_*", "flipb_*", "hflip_*"], "spots": {"scale": 1.0, "min": .42, "seed": 3}}, {"color": "#77756c", "a": .85, "parts": ["torso"], "spots": {"scale": 1.8, "min": .58, "seed": 12}}]}}
    else:
        k.tint("light", .85, A, n=[0, -1, 0], nmin=.05, soft=.6)
        k.tint("pale", .75, ["torso"], y=[-1, 2.0], z=[-7, 8.5], soft=1.4)
        k.tint("light", .35, ["torso", "head"], spots={"scale": .5, "min": .56, "seed": 4})
        k.tint("deep", .75, ["torso"], y=[1.5, 9], spots={"scale": .62, "min": .665, "seed": 9, "stretch": [1, .9, 1.7]})                      # no two are blotched alike
        k.tint("deep", .6, ["torso"], n=[0, 1, 0], nmin=.3, spots={"scale": 1.1, "min": .60, "seed": 17, "stretch": [1, 1, 1.5]})
        k.tint("wet", .6, ["torso"], n=[0, 1, 0], nmin=.7, ax=[0, 1.3], soft=.8)
        k.tint("light", .7, ["head", "chin"], space="part", y=[-9, -.15], soft=.4)
        k.tint("light", .5, ["torso"], y=[.8, 3.6], z=[6.6, 9.6], spots={"scale": .7, "stretch": [2.2, 2.2, .4], "min": .60, "seed": 21})                 # the folds, and the scars in them
        k.coats = {"grey": {}, "bull": {"colors": {"coat": "#46433e", "deep": "#2a2826", "light": "#6d675b", "pale": "#7e766a", "wet": "#343230"}}, "tawny": {"colors": {"coat": "#7d7566", "deep": "#504a40", "light": "#a19885", "pale": "#b4ab98", "wet": "#625c51"}}}
    k.tint("skin", .55, ["flipb_*", "hflip_*", "web*"], spots={"scale": .7, "min": .56, "seed": 2})
    k.tint("fishb", .9, ["catch"], n=[0, -1, 0], nmin=.3)
    k.tint("fishd", .8, ["catch"], n=[0, 1, 0], nmin=.3)
    k.life = {"body": "body", "head": "head", "look": [["neck1", .3, .3, 0], ["neck2", .3, .3, 0], ["head", .4, .4, 0]], "tail": ["rump"], "tail_stream": 0}
    k.look = {"rim": .3, "eye_shine": .4}
    motion(k, young, f)
    return k


class Back:
    """Its back as a line of heights."""

    def __init__(self, k):
        self.k = k
        self.at = {b: k.at[b] for b in CHAIN + ["rump"]}
        self.at["end"] = [0, self.at["rump"][1], self.at["rump"][2] - 2.4]
        self.at["nose"] = [0, self.at["head"][1], self.at["head"][2] + 2.0]

    def over(self, lift, level=0.0, **more):
        """lift: how high the back stands over where it lies, (z, voxels) from tail to nose. Turns every bone along that line; the head is held
        `level` (degrees nose down) whatever the neck does. more: added to a bone (three numbers)."""
        import numpy as np
        zs, hs = zip(*sorted(lift))
        up = lambda z: float(np.interp(z, zs, hs))                      # noqa: E731
        A, out = {}, {}
        fore = ["body", "rib", "chest", "neck1", "neck2", "head", "nose"]
        aft = ["body", "loin", "hind", "rump", "end"]
        for a, b in zip(fore, fore[1:]):
            A[a] = -math.degrees(math.atan2(up(self.at[b][2]) - up(self.at[a][2]), self.at[b][2] - self.at[a][2]))
        for a, b in list(zip(aft, aft[1:]))[1:]:
            A[a] = math.degrees(math.atan2(up(self.at[b][2]) - up(self.at[a][2]), self.at[a][2] - self.at[b][2]))
        A["head"] = level
        for a, b in zip(fore[1:-1], fore):
            out[a] = [A[a] - A[b], 0, 0]
        for a, b in zip(aft[1:-1], aft):
            out[a] = [A[a] - A[b], 0, 0]
        out["body"] = [A["body"], 0, 0, 0, up(self.at["body"][2]), 0]
        for b, v in more.items():
            o = (out.get(b, [0, 0, 0]) + [0, 0, 0])[:6]
            v = (list(v) + [0, 0, 0])[:6]
            out[b] = [x + y for x, y in zip(o, v)]
        return {b: [r(x, 2) for x in (v if any(v[3:]) else v[:3])] for b, v in out.items()}


def bear(k, names):
    """Lets every key of these clips down on the ground (the hands follow their own way)."""
    g = mk._Ground(k.spec())
    ids = [i for i, n in enumerate(g.names) if n != "catch" and "flip" not in n]
    for name in names:
        c = k.clips[name]
        for q in c["keys"] if "keys" in c else [c]:
            lo = g.low(g.pose(name, q.get("t", 0)), ids)
            b = q["pose"].setdefault("body", [0, 0, 0])
            b += [0] * (6 - len(b))
            b[4] = r(b[4] - (lo + .006) * 16 / (k.size or 1), 2)
            for side in ("_l", "_r"):                                  # a hand or a hind foot that would be in the ground is turned up on to it
                for bone, held in (("flip" + side, ("flip" + side, "flipb" + side)), ("hflip" + side, ("hflip" + side,))):
                    own = [g.names.index(n) for n in held]
                    v = q["pose"].setdefault(bone, [0, 0, 0])
                    best = (-9.0, 0)
                    for turn in range(0, 74 if bone[0] == "f" else 26, 2):
                        q["pose"][bone] = [r(v[0] + turn, 2)] + list(v[1:])
                        low = g.low(g.pose(name, q.get("t", 0)), own)
                        best = max(best, (min(low, -.004), -turn))
                        if low > -.004:
                            break
                    q["pose"][bone] = [r(v[0] - best[1], 2)] + list(v[1:])


def motion(k, young, f):
    B = Back(k)
    nose = B.at["nose"][2]
    hands = lambda a, b=0.0, c=0.0: {"flip_l": [a, b, c], "flip_r": [a, -b, -c]}      # noqa: E731
    rear = lambda a, s=6: {"hflip_l": [a, s, 0], "hflip_r": [a, -s, 0]}               # noqa: E731
    mid = [(-12, 0), (3, 0), (5, .1), (7, .7), (8.4, 1.5), (nose - 1.8, 2.2), (nose, 2.4)] if not young else [(-12, 0), (3, 0), (4.4, .1), (5.8, .4), (7.1, .8), (nose - 1.8, 1.2), (nose, 1.4)]
    k.loop("stand", B.over(mid, -2), [osc("rib", "rx", 1.0), osc("neck1", "ry", 7, .1), osc("head", "ry", 9, .2), osc("head", "rx", 2, .1, 3), osc("rump", "ry", 4, .4), osc("hflip_l", "ry", 5, .3, 2), osc("hflip_r", "ry", -5, .3, 2)], 4.6)

    def heave(name, stride, cycle, A, H, n=12):
        """The breast is thrown up and on; it lands; the hump goes back along it and brings the hind end after."""
        keys = []
        bump = lambda u: math.sin(math.pi * u) ** 1.3 if 0 < u < 1 else 0.0      # noqa: E731
        for i in range(n + 1):
            t = i / n
            fore = bump(t / .46)
            hump = bump(((t - .30) % 1) / .62)
            hz_ = 1.5 - 6.4 * max(0, min(1, ((t - .30) % 1) / .62))              # where the hump stands
            line = []
            for z in (-12, -9, -7.8, -6.4, -4.8, -3.4, -2, -.8, .4, 1.6, 2.8, 4, 5, 6, 6.8, 7.6, 8.3, 9.7, nose):
                y = H * hump * math.exp(-((z - hz_) / 2.7) ** 2)
                y += A * fore * max(0, (z + .5) / 8) ** 1.4
                y += .55 * max(0, z - 5.5) ** .9 * (1 - .35 * hump)
                line.append((z, y * (1 if z > -10 else 0)))
            surge = stride * 16 * .22 * -math.cos(math.tau * (t - .10)) / (k.size or 1)
            push = math.sin(math.tau * (t - .05))
            keys.append({"t": r(t, 3), "pose": B.over(line, -3 + 7 * fore - 3 * hump, body=[0, 0, 0, 0, 0, surge], jaw=[0, 0, 0], **hands(-26 * push * A / 3, 0, 5 * max(0, push)), **rear(-10 * hump))})
        keys[-1]["pose"] = {b: list(v) for b, v in keys[0]["pose"].items()}
        k.clips[name] = {"stride": stride, "cycle_s": cycle, "even": True, "legs": {"duty": .6, "lift": 0, "tuck": 0, "contact": {}}, "keys": keys}
        bear(k, [name])
    heave("walk", .44 if not young else .20, .95 if not young else .62, 1.7, 1.5)
    heave("run", .82 if not young else .36, .62 if not young else .42, 3.0, 2.3)
    up = [(-12, 0), (.5, 0), (2.8, .2), (5, 1.2), (6.8, 2.8), (8.3, 4.6), (nose - 1.8, 6.2), (nose, 6.4)] if not young else [(-12, 0), (.4, 0), (2.4, .3), (4.2, 1.1), (5.7, 2.2), (7.0, 3.3), (nose - 1.8, 4.1), (nose, 4.3)]
    k.loop("alert", B.over(up, -6, **hands(-10, 0, 0)), [osc("neck1", "ry", 8), osc("head", "ry", 13, .1), osc("rib", "rx", .8, 0, 2), osc("head", "rx", 2, 0, 3)], 3.0)
    if young:                                                         # it looks for its mother: nose up, a call, nosing along
        call = [(-12, 0), (2.4, 0), (4.2, .6), (5.7, 1.5), (7.0, 2.4), (nose - 1.8, 3.1), (nose, 3.3)]
        nosing = lambda t, a, j, y: {"t": t, "pose": B.over([(z, v * a) for z, v in call], -26 * a + 8 * (1 - a), jaw=[j, 0, 0], neck1=[0, y, 0], neck2=[0, y, 0], head=[0, 0, y * .8])}      # noqa: E731
        k.clips["graze"] = {"cycle_s": 3.4, "keys": [nosing(0, .45, 0, 0), nosing(.16, 1, 0, 6), nosing(.22, 1.05, 17, 6), nosing(.40, 1.05, 12, 4), nosing(.47, .9, 0, 0), nosing(.62, .4, 3, -14), nosing(.70, .5, 7, -12), nosing(.78, .4, 2, -14), nosing(.88, .45, 6, -6), nosing(1, .45, 0, 0)]}
    else:                                                             # a fish on the stones: taken by the head, shaken, gulped
        from make_wild import prop, where
        low = [(-12, 0), (3, 0), (5, 0), (6.8, -.05), (8.3, -.35), (nose - 1.8, -.75), (nose, -1.0)]
        g, h = {}, k.at["head"]

        def eat(t, a, lev, j, y, roll=0.0):
            p = B.over([(z, v * (1 - a) + w * a) for (z, v), w in zip(low, (0, 0, .3, 1.4, 2.6, 3.7, 3.9))], lev, jaw=[j, 0, 0], neck1=[0, y, 0], head=[0, y * .8, roll])
            m = where(k, p, "head", (0, h[1] - .60, h[2] + 3.0))
            p["catch"] = prop(k, p, "catch", m, (lev, 90 + y * 1.8, 6 + roll))
            return {"t": t, "pose": p}
        k.clips["graze"] = {"cycle_s": 3.6, "keys": [eat(0, 0, 12, 6, 0), eat(.12, .05, 10, 14, 0), eat(.20, 0, 12, 5, 0), eat(.32, .55, -8, 5, 0), eat(.38, .6, -8, 5, 17, 8), eat(.44, .6, -8, 5, -17, -8), eat(.50, .6, -8, 5, 15, 7), eat(.56, .6, -10, 5, -12, -5), eat(.66, .9, -24, 13, 0), eat(.74, .9, -26, 4, 0), eat(.86, .3, 4, 5, 0), eat(1, 0, 12, 6, 0)]}
        del g
    # the banana: over on its side on a warm rock, head and hind feet held up off the cold
    k.loop("sleep", {**B.over([(-12, 1.6), (-9, 1.0), (-7, .3), (-4, 0), (4, 0), (6.8, .2), (8.3, .6), (nose, 1.1)], 4), "body": [0, 0, 34, 0, 0, 0], "rib": [0, 9, 0], "chest": [0, 9, 0], "neck1": [-4, 9, 0], "neck2": [-3, 8, 0], "head": [6, 4, -14], "loin": [0, -9, 0], "hind": [4, -10, 0], "rump": [6, -10, 0],
                      "flip_l": [30, 0, -34], "flip_r": [8, 0, 34], **rear(0, 3)}, [osc("rib", "rx", 1.0), osc("body", "y", .06, .05), osc("flip_l", "rx", 3, .3), osc("hflip_l", "ry", 4, .2)], 6.5)
    bear(k, ["stand", "alert", "graze", "sleep"])
    # one bull at another: breast to breast, reared as high as the back will bend, the mouth open, and a blow with the whole neck
    if not young:
        def stand_up(t, a, j, y, z=0.0, lev=-4):
            line = [(-12, 0), (-4.8, 0), (-2, .15 * a), (.4, 1.0 * a), (2.8, 2.9 * a), (5, 5.3 * a), (6.8, 7.4 * a), (8.3, 8.9 * a), (nose - 1.8, 9.9 * a), (nose, 10.0 * a)]
            return {"t": t, "pose": B.over(line, lev, body=[0, 0, 0, 0, 0, z], jaw=[j, 0, 0], chest=[0, y * .4, 0], neck1=[0, y, 0], neck2=[0, y, 0], head=[0, 0, -y * .5], **hands(-34 * a, 0, 16 * a))}
        k.clips["threat"] = {"cycle_s": 2.6, "keys": [stand_up(0, 1, 16, 0), stand_up(.16, 1.03, 26, 9, .2, -10), stand_up(.32, 1.0, 22, -9, 0, -8), stand_up(.44, 1.05, 14, -13, -.6, -14), stand_up(.52, .72, 32, 9, 1.3, 14), stand_up(.60, .74, 10, 11, 1.2, 14), stand_up(.76, .97, 14, 3, .2, -4), stand_up(.88, 1.0, 24, -3, 0, -10), stand_up(1, 1, 16, 0)]}
        bear(k, ["threat"])
    # in the water: all of it under but the head and a hand's breadth of back; the hind feet drive it, from side to side
    sink = -(2.6 * f + 2.58 * f) + .55
    wet = {"body": [-3, 0, 0, 0, sink, 0], "rib": [-2, 0, 0], "neck1": [-10, 0, 0], "neck2": [-10, 0, 0], "head": [22, 0, 0], "hind": [5, 0, 0], **hands(26, 0, 14), **rear(0, 4)}
    k.clips["swim"] = {"stride": .95 if not young else .45, "cycle_s": .9 if not young else .8, "pose": mk.both(wet), "osc": [osc("body", "y", .16, .1, 2), osc("chest", "ry", 3), osc("neck1", "ry", -3), osc("loin", "ry", -7, .05), osc("hind", "ry", -12, .15), osc("rump", "ry", -17, .28), osc(("hflip_l", "hflip_r"), "ry", -20, .42), osc("body", "rz", 2, .2)]}
    k.under["swim"] = True
    under = dict(hands(34, 0, 20), **rear(0, 2))
    k.once("dive", [(0, wet), (.20, {**wet, "body": [-10, 0, 0, 0, sink + .8, .3], "neck1": [-16, 0, 0], "neck2": [-14, 0, 0], "head": [14, 0, 0]}), (.44, {"body": [26, 0, 0, 0, sink + .2, 3.2], "rib": [8, 0, 0], "chest": [9, 0, 0], "neck1": [9, 0, 0], "neck2": [6, 0, 0], "loin": [-9, 0, 0], "hind": [-10, 0, 0], "rump": [-8, 0, 0], **under}),
                    (.70, {"body": [56, 0, 0, 0, sink - 5.5, 7.5], "chest": [2, 0, 0], "hind": [-6, 8, 0], "rump": [-4, 12, 0], **under}), (1, {"body": [40, 0, 0, 0, sink - 17, 15], "neck1": [-4, 0, 0], "hind": [2, -8, 0], "rump": [2, -12, 0], **under})], 1.5)
    k.under["dive"] = True
    # it goes down where it lies, and over on to its side
    k.own_death = True
    flat = B.over([(-12, 0), (nose, 0)], 0)
    sag = B.over([(-12, 0), (5, 0), (6.8, 1.0), (8.3, 1.8), (nose, 1.4)], 16, jaw=[10, 0, 0])
    down = {**flat, "body": [0, 0, 62, 0, 0, 0], "rib": [0, 4, 0], "chest": [0, 5, 0], "neck1": [6, 6, 0], "neck2": [5, 5, 0], "head": [6, 4, 10], "jaw": [15, 0, 0], "loin": [0, -5, 0], "hind": [0, -6, 0], "rump": [0, -6, 0], "flip_l": [24, 0, -46], "flip_r": [0, 0, 38], **rear(0, 9)}
    k.once("dead", [(0, dict(k.clips["stand"]["pose"])), (.18, B.over(up, -22, jaw=[20, 0, 0])), (.42, sag), (.62, dict(down, body=[0, 0, 40, 0, 0, 0])), (.72, down), (.80, dict(down, body=[0, 0, 57, 0, 0, 0])), (.90, down), (1, down)], 1.7)
    bear(k, ["dead"])
    k.track = {"prints": {"fore": ["#..#..#", "#.#.#.#", ".#####.", ".####..", "..##..."], "hind": ["..###..", ".#####.", ".#####.", "..###.."]}, "cell_m": .02 if not young else .012, "stride_m": .44 if not young else .20, "gauge_m": .42 if not young else .22, "order": "one broad trough pressed by the belly, and on either side of it, at every heave, five claws and a palm",
               "doc": "Somebody dragged a full sack up from the water: but the sack had hands."}


SPECIES = {"seal": seal, "seal_young": lambda: seal(True)}
