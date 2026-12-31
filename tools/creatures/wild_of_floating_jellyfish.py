"""The floating jellyfish of the shard lands: a bell of skin as thin as glass, eight lappets that close and open, and under it threads
as long as a man is tall, that are always a little late. Under the crown sits a dark hood, and out of the hood hangs what is pale in
it. Nothing in it is a lamp: the pale thing is only pale, and when the creature is afraid it draws it up into the hood (bones `heart0`..)
and its threads after it, and is a dark knot in the air. y = 0 is the height its threads' ends hang at; the bell is 1.6 m above."""
import math

import falls
from make_wild import Beast, osc
from monster_kit import r
from pymodel import np

H = 26.0                                                               # the rim of the crown, above its zero
N = 8
LONG = (24.0, 20.5, 23.0, 18.5, 24.0, 21.0, 22.5, 19.0)                # the threads, no two neighbours alike
JOINTS = 3
ROUND = [math.tau * i / N for i in range(N)]
out_ = lambda a, q, y: [r(math.sin(a) * q), r(y), r(math.cos(a) * q)]  # noqa: E731


def floating_jellyfish():
    k = Beast("floating_jellyfish", "A floating jellyfish: a bell of glassy skin, a dark hood under its crown with something pale hanging out of it, and long threads that follow late.", .25)
    k.hovers = True
    k.own_death = True
    k.colors.update({"glass": "#8fa3a6", "rib": "#5d7076", "milk": "#c3ccc6", "hood": "#33232b", "hoodlit": "#5a3d45", "pale": "#ddd9bd", "warm": "#c9b88c", "thread": "#7f8a8c", "knot": "#4b3c44", "frill": "#a79a96", "frill_deep": "#6b5a5e"})
    k.mats = {"glass": {"kind": "slime", "color": "glass"}, "hood": {"kind": "leather", "color": "hood"}, "pale": {"kind": "matte", "color": "pale"}, "thread": {"kind": "matte", "color": "thread"}, "frill": {"kind": "membrane", "color": "frill"}}
    k.finish = {"all": {"grain": .06, "streak": 2, "top": .05, "under": .06, "edge": .03}, "pale": {"grain": .05, "top": 0, "under": 0, "edge": 0}}
    k.bone("body", [0, H, 0])
    k.bone("head", [0, H + 2.2, 0], "body")                            # the crown
    for i, a in enumerate(ROUND):
        k.bone("rim%da" % i, out_(a, 4.5, H + .9), "body")
        k.bone("rim%db" % i, out_(a, 5.45, H - .9), "rim%da" % i)
        for j in range(JOINTS):
            k.bone("thread%d_%d" % (i, j), out_(a, 5.2, H - 2.5 - (LONG[i] - .5) * j / JOINTS), "thread%d_%d" % (i, j - 1) if j else "rim%db" % i)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        k.bone("heart%d" % i, out_(a, 1.15, H + .7), "head")
        k.bone("arm%d_0" % i, out_(a, .75, H + .2), "head")
        k.bone("arm%d_1" % i, out_(a, .85, H - 3.6), "arm%d_0" % i)
        k.bone("arm%d_2" % i, out_(a, .95, H - 7.4), "arm%d_1" % i)
    o8 = lambda y, w, b: (y, 0, 0, w, w, {"c": r(w * .586), "bone": b})      # noqa: E731
    k.slices("crown", "glass", "head", [o8(H + 4.3, .8, "head"), o8(H + 3.85, 2.2, "head"), o8(H + 2.85, 3.45, "head"), o8(H + 1.65, 3.92, "body")])
    k.slices("hood", "hood", "head", [o8(H + 3.05, .7, "head"), o8(H + 2.75, 1.7, "head"), o8(H + 1.7, 2.35, "head"), o8(H + .95, 2.45, "head"), o8(H + .75, 2.1, "head")])
    for i, a in enumerate(ROUND):
        # a lappet: broad where it leaves the crown, a rounded tongue at its end; each turned to its own side of the bell
        rows = [(4.12, 1.75, 1.72, "body"), (4.72, .75, 1.98, "body"), (5.25, -.2, 2.19, "rim%da" % i), (5.58, -1.2, 2.24, "rim%db" % i), (5.45, -2.2, 1.75, "rim%db" % i), (5.15, -2.95, .75, "rim%db" % i)]
        k.tube("lappet%d" % i, "glass", None, [out_(a, q, H + y) + [w, .13] for q, y, w, _ in rows], bones=[b for *_, b in rows], up=[r(math.sin(a)), 0, r(math.cos(a))], lopsided=True)
        L = LONG[i]
        y0 = H - 2.4
        pts, bn = [out_(a, 5.2, y0) + [.26, .26]], ["rim%db" % i]
        for j in range(JOINTS):
            for u in (.5, 1.0):
                f = (j + u) / JOINTS
                pts.append(out_(a, 5.2, y0 - L * f) + [r(.20 - .15 * f), r(.20 - .15 * f)])
                bn.append("thread%d_%d" % (i, j if u < 1 or j == JOINTS - 1 else j + 1))
        k.tube("thread%d" % i, "thread", None, pts, bones=bn, up=[0, 0, 1], lopsided=True)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        g = [math.cos(a), 0, -math.sin(a)]
        # what is pale: a fold like a horseshoe, one to each quarter, hanging out of the hood
        k.tube("heart%d" % i, "pale", "heart%d" % i, [out_(a, 1.05, H + 1.0) + [.70, .42], out_(a, 1.45, H + .1) + [.86, .52], out_(a, 1.4, H - .8) + [.62, .46], out_(a, 1.15, H - 1.35) + [.22, .2]], up=[r(math.sin(a)), 0, r(math.cos(a))], lopsided=True)
        q = [(.75, .5, .30), (1.0, -1.6, .62), (.7, -3.4, .50), (1.1, -5.4, .66), (.8, -7.3, .44), (1.05, -9.2, .46), (.9, -11.0, .10)]
        k.tube("arm%d" % i, "frill", None, [[r(math.sin(a) * d + g[0] * s * .35), r(H + y), r(math.cos(a) * d + g[2] * s * .35), w, .10] for (d, y, w), s in zip(q, (0, 1, -1, 1, -1, 1, 0))], bones=["arm%d_0" % i] * 3 + ["arm%d_1" % i] * 2 + ["arm%d_2" % i] * 2, up=[r(math.sin(a)), 0, r(math.cos(a))], lopsided=True)
    skin = ["crown", "lappet*"]
    k.tint("milk", .55, ["crown"], y=[H + 2.9, 99], soft=.9)
    k.tint("rib", .55, skin, spots={"scale": 1.4, "min": .56, "seed": 5, "stretch": [.6, 2.2, .6]})
    k.tint("milk", .8, ["lappet*"], y=[0, H - 2.2], soft=.35)
    k.tint("hoodlit", .7, ["hood"], spots={"scale": .8, "min": .56, "seed": 8, "stretch": [.6, 2, .6]})
    k.tint("warm", .75, ["heart*"], spots={"scale": .7, "min": .52, "seed": 3})
    k.tint("warm", .5, ["heart*"], y=[H + .4, 99], soft=.5)
    k.tint("knot", .9, ["thread*"], spots={"kind": "cells", "scale": 1.5, "min": .60, "seed": 11})
    k.tint("frill_deep", .7, ["arm*"], spots={"scale": .8, "min": .50, "seed": 14})
    k.coats = {"wild": {}, "dusk": {"colors": {"glass": "#9a8f9d", "rib": "#66586a", "milk": "#cabfc6", "pale": "#e0cdb6", "warm": "#c49f80", "hood": "#2b2333", "hoodlit": "#4c3f57"}},
               "storm": {"colors": {"glass": "#76888f", "rib": "#46565e", "milk": "#a9b7b8", "pale": "#c6d3cb", "warm": "#8fa79f", "hood": "#1f262c", "hoodlit": "#3b474e"}}}
    k.life = {"body": "body", "head": "head", "look": [], "ears": [], "tail": []}
    k.look = {"rim": .35}
    motion(k)
    for n in k.clips:
        k.under[n] = True
    k.track = {"prints": {}, "doc": "It leaves nothing on the rock but, where one has come down, a ring as if a wet cup had stood there. What touched the threads keeps the mark of them for a week."}
    return k


def bend(a, q):
    """A small turn of q degrees that brings what hangs on the side `a` of the bell in under it (minus: out)."""
    return [r(q * math.cos(a), 2), 0, r(-q * math.sin(a), 2)]


def pulse(amp, k=1, late=.12, stream=0.0, side=2.0):
    """The bell closes from the crown down, rises on it, and each joint of a thread learns of it later than the last."""
    o = [osc("body", "y", round(amp * .035, 3), .30, k), osc("head", "y", round(amp * .018, 3), .06, k)]

    def ring(names, q, at):
        for i, a in enumerate(ROUND):
            x, z = q * math.cos(a), -q * math.sin(a)
            if abs(x) > .05:
                o.append(osc(names % i, "rx", round(x, 2), round(at + .012 * (i % 3), 3), k))
            if abs(z) > .05:
                o.append(osc(names % i, "rz", round(z, 2), round(at + .012 * (i % 3), 3), k))
    ring("rim%da", amp, 0)
    ring("rim%db", amp * 1.25, late)
    # a thread is thrown outward by the closing rim, and comes in again when the rim has long opened
    ring("thread%d_0", -amp * 2.2, late * .55)                          # it hangs from the rim and does not turn with it
    ring("thread%d_1", amp * .55, late * 2.6)
    ring("thread%d_2", amp * .8, late * 4.4)
    for i in range(N):
        for j in range(1, JOINTS):
            o.append(osc("thread%d_%d" % (i, j), "rx", round(side + stream * .3, 2), round(.2 * j + .137 * i, 3)))
            o.append(osc("thread%d_%d" % (i, j), "rz", side, round(.17 * j + .211 * i + .3, 3)))
    for i in range(4):
        for j in range(3):
            o.append(osc("arm%d_%d" % (i, j), "rx", round(amp * .28 + j, 2), round(.16 + .14 * j + .06 * i, 3), k))
        o.append(osc("heart%d" % i, "y", .12, round(.2 + .05 * i, 3), k))
    return o


def hung(base, lean=0.0, stream=0.0, side=0.0):
    """How it hangs: rims opened by base, the bell leaned the way it goes and the threads streaming behind."""
    p = {"body": [lean, 0, side]}
    for i, a in enumerate(ROUND):
        p["rim%da" % i], p["rim%db" % i] = bend(a, base * .5), bend(a, base)
        for j in range(JOINTS):
            v = bend(a, -base * 1.5 if j == 0 else 0)
            p["thread%d_%d" % (i, j)] = [r(v[0] + (stream - lean if j == 0 else stream * .45), 2), 0, r(v[2] - (side if j == 0 else 0), 2)]
    for i in range(4):
        p["arm%d_0" % i] = [r(stream * .4 - lean), 0, r(-side)]
        p["arm%d_1" % i] = [r(stream * .3), 0, 0]
        p["arm%d_2" % i] = [r(stream * .3), 0, 0]
    return p


def drawn(u):
    """u of the way drawn in: every joint of a thread comes up toward the one before it, and the pale thing goes up into the hood."""
    p = {}
    for i, a in enumerate(ROUND):
        p["rim%da" % i], p["rim%db" % i] = bend(a, 15 * u), bend(a, 34 * u)
        for j in range(JOINTS):
            v = bend(a, (-30, 14, 20)[j] * u)
            p["thread%d_%d" % (i, j)] = v + [0, r((.9 if j == 0 else LONG[i] / JOINTS * .80) * u), 0]
    for i in range(4):
        p["heart%d" % i] = [0, 0, 0, r(-math.sin(math.tau * (i + .5) / 4) * .35 * u), r(2.0 * u), r(-math.cos(math.tau * (i + .5) / 4) * .35 * u)]
        p["arm%d_0" % i] = [0, 0, 0, 0, r(.5 * u), 0]
        p["arm%d_1" % i] = [0, 0, 0, 0, r(2.7 * u), 0]
        p["arm%d_2" % i] = [0, 0, 0, 0, r(2.7 * u), 0]
    return p


def motion(k):
    k.loop("stand", hung(3), pulse(8, 1), 4.6)
    for n in ("walk", "fly"):
        k.loop(n, hung(4, 12, 9), pulse(15, 1, stream=4), 3.0, stride=.75)
    k.loop("run", hung(6, 24, 20), pulse(21, 1, stream=6, side=3), 1.7, stride=1.1)
    k.loop("sleep", hung(-6), pulse(3, 1, side=1.2) + [osc("body", "rz", 3, .1)], 8.0)
    # afraid: closed, dark, the threads drawn up under it; it only shivers
    k.loop("alert", {**drawn(1), "body": [0, 0, 0, 0, 1.0, 0]}, [osc("rim%db" % i, "rx", round(3 * math.cos(a), 2), 0, 3) for i, a in enumerate(ROUND) if abs(math.cos(a)) > .1] + [osc("rim%db" % i, "rz", round(-3 * math.sin(a), 2), 0, 3) for i, a in enumerate(ROUND) if abs(math.sin(a)) > .1] + [osc("body", "y", .25, 0), osc("body", "ry", 5, .2)], 3.2)
    fall(k)


def fall(k):
    """It comes down like a cloth: closes once, loses its shape, slides on the air to one side and the other, and is laid over its own threads."""
    order = ["body", "head"] + [b["name"] for b in k.bones if b["name"] not in ("body", "head")]
    par = {b["name"]: b.get("parent", "") for b in k.bones}
    at = {b["name"]: np.array(b["at"], float) for b in k.bones}

    def lying():
        """Flat on the ground, found bone by bone from where its parent has come to: lappets thrown out, threads in slack curves."""
        got, p = {}, {}
        R0 = falls.rot([4, 20, -3])
        got["body"] = (np.array([2.0, .68, 1.0]), R0)
        p["body"] = [4, 20, -3] + [2.0, r(.68 - H, 2), 1.0]
        for n in order[1:]:
            P, R = got[par[n]]
            off = np.zeros(3)
            if n == "head":
                W, off = R0, np.array([0, -1.0, 0])
            elif n.startswith("heart"):
                q = math.tau * (int(n[-1]) + .5) / 4
                W, off = R0, np.array([-math.sin(q) * .3, 1.6, -math.cos(q) * .3])
            else:
                i = int("".join(c for c in n.split("_")[0] if c.isdigit()))
                a = ROUND[i] if not n.startswith("arm") else math.tau * (i + .5) / 4
                a += math.radians(20)
                j = int(n[-1]) if "_" in n else 0
                # no two lappets alike: three of them are folded in under it
                turn = {"r": ((.18, -.25, .1, .3, -.2, .25, -.15, .1)[i], (.7, 2.9, .2, -.8, -2.7, .9, 3.0, -.5)[i])["b" in n[3:]], "t": (.45, 1.15, 2.1)[j] * (1 if i % 3 else -1) * (1 + .12 * (i % 4)), "a": (.3, .8, 1.5)[j] * (1 if i % 2 else -1)}[n[0]]
                b = a + turn
                down = {"r": .30 if n[-1] == "a" else .06, "t": .03 if j == 0 else 0.0, "a": .02}[n[0]]
                d = np.array([math.sin(b), -down, math.cos(b)])
                d /= np.linalg.norm(d)
                t = np.array([math.cos(b), 0, -math.sin(b)])
                a0 = b - math.radians(20) * 0 if n[0] != "r" else a
                # hanging: down the thread is -y, outward is the side it hangs on; lying: down is along d, outward is up
                o0 = np.array([math.sin(a - math.radians(20)), 0, math.cos(a - math.radians(20))])
                A = np.stack([np.array([0, -1.0, 0]), o0, np.cross(np.array([0, -1.0, 0]), o0)], 1)
                u = np.cross(t, d)
                u = u if u[1] > 0 else -u
                B = np.stack([d, u, np.cross(d, u)], 1)
                W = B @ A.T
                if n[0] == "a":
                    off = np.array([0, .75, 0]) if j == 0 else off
            want = P + R @ (at[n] - at[par[n]] + off)
            e = [r(x, 2) for x in falls.eul(R.T @ W, [0, 0, 0])]
            if (n[0] in "ta" and n not in ("body",)) and want[1] != .22:
                off = off + R.T @ np.array([0, .22 - want[1], 0])      # each joint lies on the ground
                want = P + R @ (at[n] - at[par[n]] + off)
            got[n] = (want, R @ falls.rot(e))
            p[n] = e + [r(x, 2) for x in off] if np.abs(off).max() > .005 else e
        return p
    end = lying()

    def part(u, body, loose=None, rim=0.0, trail=0.0):
        """u of the way to how it lies; until then the rims are turned up by the air it falls through. The threads
        (loose of their own way) are on the ground before the bell is."""
        p = {n: [r(x * (loose if loose is not None and n[0] in "ta" else u), 2) for x in v] for n, v in end.items()}
        p["body"] = body
        for i, a in enumerate(ROUND):
            for n, q in (("rim%da" % i, rim * .5), ("rim%db" % i, rim), ("thread%d_0" % i, trail), ("thread%d_1" % i, trail * .4)):
                e = bend(a, q)
                p[n] = [r(x + y, 2) for x, y in zip(p[n][:3], e)] + p[n][3:]
        return p
    y = end["body"][4]
    b = lambda rx, ry, rz, x, u, z: [rx, ry, rz, x, r(y * u, 2), z]    # noqa: E731
    k.once("dead", [(0, hung(3)), (.10, {**drawn(.35), "body": b(-6, 0, 4, 0, -.03, 0)}), (.28, part(.05, b(10, 6, 20, 3.0, .16, .5), .12, rim=-20, trail=-12)),
                    (.46, part(.12, b(-8, 12, -20, -2.0, .40, -.5), .50, rim=-34, trail=-14)), (.62, part(.25, b(12, 16, 13, 3.4, .60, 1.0), .86, rim=-26, trail=-8)),
                    (.76, part(.70, b(5, 18, -5, 1.6, .84, .8), 1.0, rim=-4, trail=-3)), (.88, part(.97, b(4, 20, -3, 2.0, .97, 1.0), 1.0)), (1, end)], 4.2)


SPECIES = {"floating_jellyfish": floating_jellyfish}
