"""The adder of the moor, two spans long: short and stout for its length, a dark zigzag down the back, a red eye. At rest it lies in a
coil. It goes by curves, and every part of it follows in the track of the part before it: the bends stand still on the ground while the
snake goes along them, so nothing slides sideways. (The heading of each joint is the same wave, later by its distance from the head; the
stride is as long as one whole bend comes to straight ahead.)

Snake, below, is the frame of a snake: the body, `fore0`.. and `neck1`, `neck2` to the head, `tail0`.. behind. lay() bends it from the
headings of its joints. The rattlesnake (wild_of_rattlesnake.py) is built on the same frame."""
import math

import falls
from make_wild import Beast, osc


def bessel(n, x):
    return sum((-1) ** m / (math.factorial(m) * math.factorial(m + n)) * (x / 2) ** (2 * m + n) for m in range(12))


class Snake(Beast):
    """L: length of a joint; nf, nt: joints before and behind the middle one; girth(u): (half width, half height) at u, 0 at the
    neck to 1 at the tip of the tail."""

    def __init__(self, sid, doc, texel, size, L, nf, nt, girth):
        super().__init__(sid, doc, texel, size)
        self.own_death = True
        self.L, self.nf, self.nt = L, nf, nt
        self.line = ["tail%d" % i for i in range(nt - 1, -1, -1)] + ["body"] + ["fore%d" % i for i in range(nf - 2)] + ["neck1", "neck2", "head"]          # tail to head
        z0, z1 = -L / 2 - nt * L, L / 2 + nf * L
        g = lambda z: girth(max(0, (z1 - z) / (z1 - z0)))                                                         # noqa: E731
        self.z_head = z1
        rows = [(z0, "tail%d" % (nt - 1))] + [(-L / 2 - i * L, "tail%d" % i) for i in range(nt - 1, -1, -1)]
        rows += [(L / 2 + i * L, self.line[nt + 1 + i]) for i in range(nf)]
        rows.append((z1 + L * .12, "head"))
        self.bone("body", [0, g(0)[1], 0])
        for i in range(nf + 1):
            z = L / 2 + i * L
            self.bone(self.line[nt + 1 + i], [0, g(z)[1], z], self.line[nt + i])
        for i in range(nt):
            z = -L / 2 - i * L
            self.bone("tail%d" % i, [0, g(z)[1], z], "tail%d" % (i - 1) if i else "body")
        self.rows = [(g(z)[1], z, *g(z), b) for z, b in rows]
        self.life = {"body": "body", "head": "head", "look": [["neck2", .3, .2, 0], ["head", .4, .3, 0]]}

    def lay(self, yaw, pitch=None, roll=None, near=None):
        """The pose in which each joint of `line` has the heading yaw[i], the pitch (nose down +) and the roll; its hinder half
        lies about the origin. near: the pose it comes from, so that no joint goes the long way round."""
        n = len(self.line)
        pitch, roll = pitch or {}, roll or {}
        p, q = [pitch.get(b, 0) for b in self.line], [roll.get(b, 0) for b in self.line]
        R = [falls.rot([p[i], yaw[i], q[i]]) for i in range(n)]
        m = self.nt
        P = [None] * n                                                # where each joint begins, its hinder end
        x = [0.0, 0.0, 0.0]
        for i in range(n):
            P[i] = list(x)
            x = [x[j] + R[i][j, 2] * self.L for j in range(3)]
        out = {}
        for i, b in enumerate(self.line):
            par = None if i == m else R[i - 1] if i > m else R[i + 1]
            e = falls.eul(R[i] if par is None else par.T @ R[i], (near or {}).get(b, (0, 0, 0))[:3])
            out[b] = [round(v, 2) for v in e]
        c = [(P[m][j] + P[m + 1][j]) / 2 for j in range(3)]
        mid = [sum(v[j] for v in P[:m + 2]) / (m + 2) for j in range(3)]
        out["body"] += [round(c[0] - mid[0], 3), 0.0, round(c[2] - mid[2], 3)]
        return out

    def coil(self, r0, r1, base=60.0):
        """Headings of a flat coil, from the radius r0 at the end of the tail to r1 at the neck. The seventh joint from the
        end has the heading `base`: from there the neck can leave the ring by an easy bend and look ahead."""
        n = len(self.line)
        h, out = 0.0, []
        for i in range(n):
            out.append(h)
            h += math.degrees(2 * math.asin(min(.9, self.L / 2 / (r0 + (r1 - r0) * i / (n - 1)))))
        return [v - out[-7] + base for v in out]

    def glide(self, name, bend, wave, cycle, pose=None, still=.35, extra=()):
        """Going: `bend` the greatest heading (degrees), `wave` the length of one bend along the snake."""
        L, m, n = self.L, self.nt, len(self.line)
        t = math.radians(bend)

        def ph(i):
            return -(i - m) * L / wave                                # later the further behind
        o = []
        for i, b in enumerate(self.line):
            a, c = (bend * (still if b == "head" else 1)), ph(i)
            x, y = a * math.cos(math.tau * c), a * math.sin(math.tau * c)
            if i != m:
                d = ph(i - 1 if i > m else i + 1)
                x, y = x - bend * math.cos(math.tau * d), y - bend * math.sin(math.tau * d)
            o.append(osc(b, "ry", round(math.hypot(x, y), 3), round(math.atan2(y, x) / math.tau % 1, 4)))
        # and the middle of it carried along the curve it lies in
        o += [osc("body", "x", round(wave * bessel(1, t) * 2 / math.tau, 4), .25), osc("body", "x", round(-wave * bessel(3, t) * 2 / math.tau / 3, 4), .25, 3), osc("body", "z", round(-wave * bessel(2, t) / math.tau, 4), .25, 2)]
        self.clips[name] = {"stride": round(wave * bessel(0, t) / 16, 4), "cycle_s": cycle, "osc": o + list(extra)}
        if pose:
            self.clips[name]["pose"] = pose

    def loop_of(self, name, cycle, keys, osc=None):
        """keys: (t, pose)."""
        self.clips[name] = {"cycle_s": cycle, "keys": [{"t": t, "pose": p} for t, p in keys]}
        if osc:
            self.clips[name]["osc"] = osc


def flick(times, out, up=16):
    """Keys (t, pose) of the tongue: out and gone, at the given moments."""
    ks = {0: {}, 1: {}}
    for t in times:
        ks[t] = {}
        ks[round(t + .02, 3)] = {"tongue": [-up, 0, 0, 0, 0, out]}
        ks[round(t + .04, 3)] = {"tongue": [up, 0, 0, 0, 0, out]}
        ks[round(t + .06, 3)] = {"tongue": [-up, 0, 0, 0, 0, out * .9]}
        ks[round(t + .085, 3)] = {}
    return sorted(ks.items())


def with_tongue(pose, times, out):
    return [(t, {**pose, **{"tongue": [0, 0, 0, 0, 0, 0]}, **p}) for t, p in flick(times, out)]


def head(k, w, ln, h, lift=0.0, gape=.5):
    """A snake's head: broad behind where the poison is, a flat crown, blunt before. w: greatest half width, ln: length."""
    z, y = k.z_head, k.at["head"][1]
    k.bone("jaw", [0, y - h * .15, z + ln * .12], "head")
    k.bone("tongue", [0, y - h * .1, z + ln * .5], "head")
    k.path("skull", "skin", [(y + h * .12, z - .15, w * .62, h * .72, "head"), (y + h * .22, z + ln * .22, w, h * .74, "head"), (y + h * .24, z + ln * .52, w * .84, h * .70, "head"), (y + h * .14, z + ln * .82, w * .56, h * .56, "head"), (y + h * .10, z + ln, w * .40, h * .36, "head")], c=h * .34)
    k.path("chin", "skin", [(y - h * .52, z - .1, w * .55, h * .34, "jaw"), (y - h * .56, z + ln * .25, w * .88, h * .30, "jaw"), (y - h * .50, z + ln * .6, w * .70, h * .26, "jaw"), (y - h * .42, z + ln * .94, w * .36, h * .20, "jaw")], c=h * .16)
    k.path("maw", "mouth", [(y - h * .26, z + .05, w * .50, h * .10, "jaw"), (y - h * .27, z + ln * .5, w * .60, h * .07, "jaw"), (y - h * .26, z + ln * .86, w * .30, h * .05, "jaw")])
    k.tube("fang_l", "tooth", "head", [[w * .30, y - h * .12, z + ln * .78, .07, .07], [w * .30, y - h * .52, z + ln * .72, .02, .02]], caps=[False, False])
    k.tube("tongue", "tongue", "tongue", [[0, y - h * .1, z + ln * .30, .06, .03], [0, y - h * .1, z + ln * .72, .05, .025], [0, y - h * .1, z + ln * .92, .015, .015]])
    k.on("eye_l", "eye", "head", None, [(-.15, 0, .05, .11), (.15, 0, .05, .11)], at=[w * .70, y + h * .42, z + ln * .62])
    k.on("brow_l", "skin", "head", None, [(-.32, 0, .10, .06), (.05, .03, .13, .08), (.34, -.02, .07, .05)], at=[w * .62, y + h * .42 + .17, z + ln * .60])


def girth(u):
    """Stout in the middle, a neck that shows, a short thin tail."""
    pts = [(0, .46), (.10, .52), (.25, .68), (.45, .74), (.65, .68), (.80, .50), (.90, .32), (1, .10)]
    for (a, p), (b, q) in zip(pts, pts[1:]):
        if u <= b:
            w = p + (q - p) * (u - a) / (b - a)
            return round(w, 3), round(w * .84, 3)
    return .10, .085


def adder():
    k = Snake("adder", "An adder: a short stout snake, ash and brown, a dark zigzag down its back, a dull red eye.", .125, .33, 1.5, 8, 9, girth)
    k.colors.update({"skin": "#756c5c", "dark": "#2c2723", "edge": "#8e8470", "side": "#5d5447", "spot": "#453c33", "belly": "#3f3c3b", "lip": "#a39880", "eye": "#35160f", "mouth": "#7b5550", "tongue": "#241c1c", "tooth": "#c9c0a8"})
    k.mats.update({"skin": {"kind": "scale", "color": "skin"}, "mouth": {"kind": "matte", "color": "mouth"}, "tongue": {"kind": "matte", "color": "tongue"}, "tooth": {"kind": "matte", "color": "tooth"}})
    k.mats.pop("coat")
    k.colors["coat"] = k.colors["skin"]
    k.finish["all"] = {"grain": .12, "streak": 1, "top": .08, "under": .14, "edge": .03}
    k.path("torso", "skin", k.rows, c=.26, caps=[True, False])
    head(k, .74, 1.85, .58)
    k.tint("side", .7, ["torso"], y=[-9, .62], soft=.2)
    k.tint("belly", .9, ["torso", "chin"], n=[0, -1, 0], nmin=.45)
    k.tint("edge", .5, ["torso", "skull"], spots={"scale": .6, "min": .58, "seed": 5})
    zig(k)
    k.tint("dark", .9, ["skull"], ball={"at": [.34, 1.0, k.z_head + .35], "r": [.20, 1, .62]})          # the V on the head
    k.tint("dark", .9, ["skull"], ball={"at": [-.34, 1.0, k.z_head + .35], "r": [.20, 1, .62]})
    k.tint("lip", .7, ["chin"], n=[0, 1, 0], nmin=-.3)
    k.coats = {"wild": {}, "copper": {"colors": {"skin": "#7a5a41", "dark": "#43291d", "edge": "#93714f", "side": "#5f4532", "spot": "#4a3225", "belly": "#5b473a"}}, "black": {"colors": {"skin": "#2a2727", "dark": "#1a1819", "edge": "#393534", "side": "#242122", "spot": "#1c1a1b", "belly": "#2b292b", "lip": "#4b4642"}}}
    k.look = {"rim": .4, "eye_shine": .3}
    motion(k)
    k.track = {"prints": {}, "cell_m": .008, "stride_m": .23, "gauge_m": .09, "order": "one unbroken line in even curves, the sand pushed up on the outer side of each",
               "doc": "One line and no feet beside it. Where it stops in a ring under the heather, do not sit down."}
    return k


def zig(k):
    """The zigzag, its corners by turns to either side; and a dark spot in every hollow of it."""
    z, i = k.z_head - 1.0, 0
    while z > k.rows[0][1] + 1.0:
        s = 1 if i % 2 else -1
        w = next(q[2] for q in reversed(k.rows) if q[1] <= z)
        k.tint("dark", .95, ["torso"], ball={"at": [round(s * w * .32, 3), round(w * 1.68, 3), round(z, 2)], "r": [round(w * .40, 3), w * .55, .60]})
        k.tint("spot", .8, ["torso"], ball={"at": [round(-s * w, 3), round(w * .95, 3), round(z, 2)], "r": [.3, .24, .30]})
        z -= .86
        i += 1


def motion(k):
    n = len(k.line)
    c = k.coil(4.0, 2.4)
    # it lies in its coil, the chin over the innermost turn, and tastes the air now and then
    rest = k.lay([*c[:-6], 78, 62, 36, 10, -8, -14], {"fore4": -14, "fore5": -34, "neck1": -20, "neck2": -4, "head": 9})
    k.loop_of("stand", 6.0, with_tongue(rest, (.22, .34, .78), .95), [osc("head", "ry", 4, .1), osc("neck2", "rx", 1.2, 0, 2)])
    k.glide("walk", 44, 13.0, 1.05, extra=[osc("head", "rx", 1.5, 0, 2)], pose={"neck2": [-7, 0, 0], "head": [5, 0, 0]})
    k.glide("run", 38, 14.5, .50, pose={"neck2": [-9, 0, 0], "head": [7, 0, 0]})
    # the head up out of the coil, and not a scale of it moves but the tongue
    up = k.lay([*c[:-6], 80, 66, 40, 16, 4, 0], {"fore4": -10, "fore5": -34, "neck1": -56, "neck2": -34, "head": 6})
    k.loop_of("alert", 4.0, with_tongue(up, (.12, .24, .60, .72), 1.05))
    # the neck drawn back over the coil in an S; it swells and hisses, sinks, and swells
    back = k.lay([*c[:-6], 84, 58, 8, -42, -28, 0], {"fore4": -20, "fore5": -36, "neck1": -34, "neck2": -14, "head": 10})
    tight = k.lay([*c[:-6], 92, 66, 4, -58, -40, 0], {"fore4": -24, "fore5": -42, "neck1": -38, "neck2": -12, "head": 8})
    k.loop_of("threat", 2.4, [(0, {**back, "jaw": [6, 0, 0]}), (.28, {**tight, "jaw": [4, 0, 0]}), (.38, {**tight, "jaw": [24, 0, 0]}), (.74, {**back, "jaw": [20, 0, 0]}), (1, {**back, "jaw": [6, 0, 0]})], [osc("head", "ry", 1.0, 0, 14), osc("body", "ry", 1.2, .1)])
    thrown = k.lay([*c[:-8], 14, 8, 4, 0, 0, 0, 0, 0], {"fore3": -10, "fore4": -20, "fore5": -14, "neck1": 0, "neck2": 6, "head": -10})
    k.once("strike", [(0, back), (.26, {**tight, "jaw": [6, 0, 0]}), (.36, {**thrown, "jaw": [62, 0, 0]}), (.44, {**thrown, "jaw": [10, 0, 0]}), (.70, {**tight, "jaw": [4, 0, 0]}), (1, back)], 1.0)
    # asleep the head is under, in the middle of the ring
    s = k.coil(3.45, 1.5)
    s = [v - s[0] + c[0] + turn for v, turn in zip(s, [0] * (n - 3) + [6, 24, 52])]          # the head turned in from the ring
    k.loop("sleep", k.lay(s), [osc("fore3", "ry", .6), osc("body", "ry", .6, .2)], 7.0)
    # a vole goes down: the jaws walk over it side by side, a bend in the neck, the rest of it slack
    wave = [30 * math.sin(math.tau * i / 9.5) for i in range(n)]
    eat = k.lay([*wave[:-3], 14, 4, 0], {"neck1": -8, "neck2": -5, "head": 9})
    k.loop("graze", {**eat, "jaw": [20, 0, 0]}, [osc("jaw", "rx", 9, 0, 3), osc("head", "ry", 9, .1, 3), osc("head", "rx", 3, .3, 3), osc("neck2", "ry", -5, .1, 3), osc("jaw", "ry", 5, .3, 3), osc("neck1", "ry", 5, .2)], 3.4)
    dying(k)


def dying(k, seconds=1.8):
    """It throws itself over twice, and lies as it fell: the fore part belly up, the tail not."""
    n = len(k.line)
    a = [34 * math.sin(math.tau * i / 8 + .4) for i in range(n)]
    b = [-46 * math.sin(math.tau * i / 9 + .2) for i in range(n)]
    e = [math.degrees(.62 * math.sin(math.tau * i / 12.5 + 2.4)) + 30 * i / n for i in range(n)]
    m = k.nt
    half = {q: round(150 * max(0, min(1, (i - m + 5) / 6)), 1) for i, q in enumerate(k.line)}
    zero = [0.0] * n
    way = [(0, zero, 0, 0), (.14, a, .35, 30), (.32, b, .75, 40), (.55, e, 1, 16), (.68, [v * .85 for v in e], .92, 24), (.86, e, 1, 18), (1, e, 1, 18)]
    ks, last = [], None
    for (t0, y0, r0, j0), (t1, y1, r1, j1) in zip(way, way[1:]):      # laid anew many times on the way, so that it turns over along the ground
        steps = max(1, round((t1 - t0) / .035)) if y0 is not y1 else 1
        for s in range(steps):
            u = s / steps
            u = u * u * (3 - 2 * u)
            w = r0 + (r1 - r0) * u
            last = k.lay([p + (q - p) * u for p, q in zip(y0, y1)], {}, {q: v * w for q, v in half.items()}, last)
            ks.append({"t": round(t0 + (t1 - t0) * s / steps, 4), "pose": {**last, "jaw": [round(j0 + (j1 - j0) * u, 1), 0, 0]}})
    ks.append({"t": 1, "pose": dict(ks[-1]["pose"])})
    k.clips["dead"] = {"once": True, "even": True, "cycle_s": seconds, "keys": ks}


SPECIES = {"adder": adder}
