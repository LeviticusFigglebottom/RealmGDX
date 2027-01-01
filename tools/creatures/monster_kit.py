"""Body plans for monsters: a page of proportions in, a whole species (data/creatures/<id>.json) out.

Lengths are voxels (1/16 m), x to the creature's left, y up from the ground, z forward; angles degrees, Godot's
order (y, x, z). A plan gives bones, legs, body, face, paint and the full set of clips every monster answers to:

    stand walk run notice   rear strike (first attack)   rear2 strike2 (second)   hurt dead rest feed

`rear` and `rear2` are wind-ups played by phase on the fight's clock; `strike` lands at 0.58 of its length
(DungeonBestiary.STRIKE_LANDS). Several looks share one mesh: every look's own pieces are in it and each coat cuts
the others' away (`looks`), so a mixed band is still one draw call.

A turning bone: rx + leans forward (a hanging arm swings back), ry + turns to its left, rz + lifts a left arm out.
"""
import json
import math

LAND = 0.55


def r(v, n=3):
    return round(float(v), n)


def lerp(a, b, t):
    return a + (b - a) * t


def flip(e):
    """A pose value of the left side for the right."""
    e = list(e)
    e[1], e[2] = -e[1], -e[2]
    if len(e) > 3:
        e[3] = -e[3]
    return e


def both(pose):
    """{'upper_arm_*': v} written out for both sides."""
    out = {}
    for k, v in pose.items():
        if k.endswith("_*"):
            out[k[:-1] + "l"] = list(v)
            out[k[:-1] + "r"] = flip(v)
        else:
            out[k] = list(v)
    return out


def mix(*poses):
    """Poses added together, bone by bone."""
    out = {}
    for p in poses:
        for k, v in both(p).items():
            a = out.get(k, [0, 0, 0])
            n = max(len(a), len(v), 3)
            a = a + [0] * (n - len(a))
            v = v + [0] * (n - len(v))
            out[k] = [r(x + y, 2) for x, y in zip(a, v)]
    return out


class Kit:
    def __init__(self, sid, doc, texel=.25, size=0.0):
        self.id, self.doc, self.texel, self.size = sid, doc, texel, size
        self.bones, self.legs, self.parts, self.paint = [], [], [], []
        self.mats, self.colors, self.coats, self.finish = {}, {}, {}, {"all": {"grain": .09, "streak": 2, "top": .07, "under": .2, "edge": .05}}
        self.clips, self.life, self.look, self.extra = {}, {"body": "body", "head": "head"}, {}, {}
        self.armed = False                             # something is in its right fist
        self.at = {}

    # ---- pieces
    def bone(self, name, at, parent="", mirror=False):
        b = {"name": name}
        if parent:
            b["parent"] = parent
        b["at"] = [r(v) for v in at]
        if mirror:
            b["mirror"] = True
        self.bones.append(b)
        self.at[name] = list(at)

    def leg(self, name, parent, joints, bend, glide=.1, mirror=True, axis=None):
        d = {"name": name, "parent": parent, "joints": [[r(v) for v in j] for j in joints], "bend": bend, "glide": glide}
        if mirror:
            d["mirror"] = True
        if axis:
            d["axis"] = axis
        self.legs.append(d)

    def part(self, d):
        self.parts.append(d)
        return d["name"]

    def _p(self, name, mat, bone, kw):
        d = {"name": name, "mat": mat}
        if bone:
            d["bone"] = bone
        if name.endswith("_l") and kw.pop("mirror", True):
            d["mirror"] = True
        kw.pop("mirror", None)
        d.update(kw)
        return d

    def slices(self, name, mat, bone, rings, **kw):
        """Horizontal cross-sections, top to bottom: (y, x, z, half width, half depth[, {bone, c, top, bot, tilt}]).
        `top` narrows the front edge, `bot` the back one."""
        d = self._p(name, mat, bone, kw)
        d["dir"] = -90
        d["rings"] = [dict({"s": r(-q[0]), "x": r(q[1]), "v": r(q[2]), "w": r(q[3]), "h": r(q[4])}, **(q[5] if len(q) > 5 else {})) for q in sorted(rings, key=lambda q: -q[0])]
        return self.part(d)

    def along(self, name, mat, bone, rings, **kw):
        """Cross-sections along z, back to front: (z, x, y, half width, half height[, {...}])."""
        d = self._p(name, mat, bone, kw)
        d["rings"] = [dict({"s": r(q[0]), "x": r(q[1]), "v": r(q[2]), "w": r(q[3]), "h": r(q[4])}, **(q[5] if len(q) > 5 else {})) for q in sorted(rings, key=lambda q: q[0])]
        return self.part(d)

    def tube(self, name, mat, bone, pts, **kw):
        d = self._p(name, mat, bone, kw)
        d["tube"] = [[r(v) for v in q] for q in pts]
        return self.part(d)

    def block(self, name, mat, bone, at, half, dir=0, rot=None, c=0.0, taper=1.0, **kw):
        d = self._p(name, mat, bone, kw)
        d["at"] = [r(v) for v in at]
        if dir:
            d["dir"] = dir
        if rot:
            d["rot"] = rot
        if c:
            d["c"] = c
        w, h, l = half
        d["rings"] = [{"s": r(-l), "w": r(w), "h": r(h)}, {"s": r(l), "w": r(w * taper), "h": r(h * taper)}]
        return self.part(d)

    # ---- colour
    def mat(self, name, kind="matte", color=None, **fin):
        self.mats[name] = {"kind": kind, "color": color or name}
        if fin:
            self.finish[name] = dict(self.finish["all"], **fin)

    def tint(self, color, a=1.0, parts=None, **kw):
        d = {"color": color, "a": a}
        if parts:
            d["parts"] = parts if isinstance(parts, list) else [parts]
        d.update(kw)
        self.paint.append(d)

    def cut(self, parts, **kw):
        self.paint.append(dict({"mode": "cut", "parts": parts if isinstance(parts, list) else [parts]}, **kw))

    def fringe(self, parts, y0, y1):
        """Cuts each column of texels off somewhere between heights y0 (highest) and y1: fur, moss, torn hems."""
        self.paint.append({"mode": "fringe", "parts": parts if isinstance(parts, list) else [parts], "z": [r(-y0), r(-y1)]})

    def looks(self, table):
        """{look: {"parts": [names or globs only this look wears], "colors": {}, "paint": []}}: what a look does not
        wear is cut out of its coat. A piece several looks share is named by each."""
        every = []
        for v in table.values():
            every += [p for p in v.get("parts", []) if p not in every]
        for n, v in table.items():
            coat = {}
            if v.get("colors"):
                coat["colors"] = v["colors"]
            off = [p for p in every if p not in v.get("parts", [])]
            paint = list(v.get("paint", []))
            if off:
                paint.append({"mode": "cut", "parts": off})
            if paint:
                coat["paint"] = paint
            self.coats[n] = coat

    # ---- clips
    def loop(self, name, pose=None, osc=None, cycle=3.6, feet=None, **kw):
        c = {"cycle_s": cycle}
        if pose:
            c["pose"] = both(pose)
        if feet:
            c["feet"] = feet
        if osc:
            c["osc"] = osc
        c.update(kw)
        self.clips[name] = c

    def once(self, name, keys, cycle):
        """keys: (t, pose, feet[, attach])."""
        out = []
        for k in keys:
            d = {"t": k[0]}
            if len(k) > 1 and k[1]:
                d["pose"] = both(k[1])
            if len(k) > 2 and k[2]:
                d["feet"] = k[2]
            if len(k) > 3:
                d["attach"] = k[3]
            out.append(d)
        self.clips[name] = {"once": True, "cycle_s": cycle, "keys": out}

    def attack(self, n, wind, wind_feet, hit, hit_feet, rear_s=.55, strike_s=.36, check=None):
        """A wind-up that gathers, sinks a little further just before it goes, and a blow that lands at LAND."""
        n = "" if n == 1 else str(n)
        deep = {k: [r(x * (1.08 if i < 3 else 1.15), 2) for i, x in enumerate(v)] for k, v in both(wind).items()}
        self.once("rear" + n, [(0,), (.7, wind, wind_feet), (1, deep, wind_feet)], rear_s)
        self.once("strike" + n, [(0, deep, wind_feet), (LAND, hit, hit_feet), (.72, hit, hit_feet), (1,)], strike_s)

    def spec(self):
        d = {"id": self.id, "doc": self.doc + " Written by tools/creatures/make_monsters.py; do not edit by hand.", "texel": self.texel}
        if self.size:
            d["size"] = self.size
        d.update({"bones": self.bones})
        if self.legs:
            d["legs"] = self.legs
        d.update({"parts": self.parts, "mats": self.mats, "finish": self.finish, "colors": self.colors, "paint": self.paint,
                  "coats": self.coats or {"plain": {}}, "life": self.life})
        if self.look:
            d["look"] = self.look
        d.update(self.extra)
        if getattr(self, "sinks", False):
            d["sinks"] = True
        if getattr(self, "burrows", False):
            d["burrows"] = True                      # it rests in the ground, not on it
        if getattr(self, "hovers", False):
            d["hovers"] = True
        if getattr(self, "afloat", False):
            d["afloat"] = True                       # y 0 is the water's face: nothing of it is measured against a floor
        d["clips"] = self.clips
        return d


# ------------------------------------------------------------------------------------------------ two legs

def biped(k, **P):
    """The two-legged plan. Everything not given follows from the height `H`.

    H crown height; hip share of H; sh shoulder half span; arm share of H from shoulder to wrist; chest/waist/hips
    (half width, half depth); belly (width, depth, how far forward); fore how far the shoulders and the head hang
    forward (a hunch); thick limb thickness; hand and foot sizes; head (half width, half height, half depth)."""
    H = P["H"]
    u = H / 27.5
    k.u, k.H = u, H
    hip = H * P.get("hip", .47)
    sh = P.get("sh", 3.6 * u)
    sy = H * P.get("shy", .765)
    fs, fh = P.get("fore", (0.0, 0.0))
    hx = P.get("hipx", 1.45 * u)
    th = P.get("thick", 1.0) * u
    cw, cd = P.get("chest", (3.0 * u, 1.9 * u))
    ww, wd = P.get("waist", (2.3 * u, 1.5 * u))
    pw, pd = P.get("hips", (2.5 * u, 1.6 * u))
    bw, bd, bf = P.get("belly", (0, 0, 0))
    hw, hh, hd = P.get("head", (1.75 * u, 2.1 * u, 1.9 * u))
    neck_y = P.get("neck_y", sy + .9 * u)
    hy = P.get("head_y", H - hh)
    hz = fh
    al = H * P.get("arm", .315)
    skin = P.get("skin", "skin")
    trunk = P.get("trunk", skin)
    waist_y = hip + (sy - hip) * .30
    chest_y = hip + (sy - hip) * .62
    k.geo = dict(hip=hip, sh=sh, sy=sy, fs=fs, fh=fh, hx=hx, th=th, cw=cw, cd=cd, ww=ww, wd=wd, pw=pw, pd=pd, bw=bw, bd=bd, bf=bf, hw=hw, hh=hh, hd=hd, neck_y=neck_y, hy=hy, hz=hz, al=al,
                 waist_y=waist_y, chest_y=chest_y, u=u)
    # bones
    k.bone("body", [0, hip + .3 * u, 0])
    k.bone("spine", [0, waist_y, -.3 * u], "body")
    k.bone("chest", [0, waist_y + (sy - waist_y) * .35, fs * .35 - .3 * u], "spine")
    k.bone("neck", [0, neck_y - .3 * u, fs * .9], "chest")
    k.bone("head", [0, hy - hh * .72, hz - hd * .15], "neck")
    k.bone("jaw", [0, hy - hh * .30, hz - hd * .10], "head")
    ax, ay, az = sh, sy, fs
    ex, ey, ez = sh + P.get("splay", .45) * u, sy - al * .5, fs - .35 * u
    wx, wy, wz = sh + P.get("splay", .45) * u * 1.25, sy - al, fs + .45 * u
    k.bone("upper_arm_l", [ax, ay, az], "chest", True)
    k.bone("lower_arm_l", [ex, ey, ez], "upper_arm_l", True)
    k.bone("hand_l", [wx, wy, wz], "lower_arm_l", True)
    knee, ank = hip * P.get("knee", .53), 1.35 * u * P.get("ankle", 1.0)
    if P.get("beast_legs"):
        j = [[hx, hip, 0], [hx * 1.08, hip * .60, 2.6 * u], [hx * 1.08, hip * .26, -2.3 * u], [hx * 1.08, ank * .8, -.2 * u], [hx * 1.08, 0, .5 * u]]
        k.leg("leg_l", "body", j, [-34, 66, -54], .1)
        k.foot_bone, kn = "leg_l3", 3
    else:
        j = [[hx, hip, 0], [hx * 1.1, knee, .3 * u], [hx * 1.12, ank, -.2 * u], [hx * 1.12, 0, .3 * u]]
        k.leg("leg_l", "body", j, [-42, 84], .1)
        k.foot_bone, kn = "leg_l2", 2
    k.joints = j
    # trunk: one skin from the collar to the hips
    rings = [(neck_y + .35 * u, 0, fs + .1 * u, hw * .62, hd * .55, {"bone": "neck"}),
             (sy + .55 * u, 0, fs * .95 - .1 * u, sh * .72, cd * .72, {"bone": "chest"}),
             (sy - .5 * u, 0, fs * .85, max(cw, sh * .86), cd * .98, {"bone": "chest"}),
             (chest_y + .2 * u, 0, fs * .55 + .1 * u, cw, cd, {"bone": "chest"}),
             (waist_y + .6 * u, 0, fs * .2 + bf * .8, max(ww, bw * .94), max(wd, bd * .92), {"bone": "spine"}),
             (waist_y - .7 * u, 0, bf, max(ww, bw), max(wd, bd), {"bone": "spine"}),
             (hip + .5 * u, 0, bf * .35, max(pw, bw * .86), max(pd, bd * .72), {"bone": "body"}),
             (hip - 1.0 * u, 0, 0, pw * .84, pd * .8, {"bone": "body"})]
    k.slices("torso", trunk, "chest", rings, c=min(cw, cd) * P.get("round", .48))
    # arms
    ua, el, fa, wr = [v * th for v in P.get("arm_r", (.98, .72, .82, .52))]
    sl = P.get("sleeve", skin)
    k.slices("arm_l", sl, "upper_arm_l", [(ay + ua * .85, ax - ua * .2, az, ua * .72, ua * .78, {"bone": "upper_arm_l"}), (ay - ua * .5, ax + ua * .12, az, ua * 1.06, ua * 1.12, {"bone": "upper_arm_l"}),
                                          (lerp(ay, ey, .62), lerp(ax, ex, .62), lerp(az, ez, .62), ua * .86, ua * .92, {"bone": "upper_arm_l"}), (ey + .15 * u, ex, ez, el, el, {"bone": "upper_arm_l"}),
                                          (ey - al * .09, ex, lerp(ez, wz, .15), fa, fa * 1.05, {"bone": "lower_arm_l"}), (lerp(ey, wy, .62), lerp(ex, wx, .62), lerp(ez, wz, .62), fa * .8, fa * .84, {"bone": "lower_arm_l"}),
                                          (wy - .1 * u, wx, wz, wr, wr * 1.15, {"bone": "lower_arm_l"})], c=ua * .42)
    k.geo.update(shoulder=(ax, ay, az), elbow=(ex, ey, ez), wrist=(wx, wy, wz), ua=ua, el=el, fa=fa, wr=wr, knee=knee, ank=ank)
    hand(k, (wx, wy, wz), P.get("hand", 1.0) * u, P.get("claw", 0.0) * u, P.get("grip", True), P.get("fingers", 4), P.get("hand_mat", skin))
    # legs
    t0, kn0, cf, an = [v * th for v in P.get("leg_r", (1.32, .86, .98, .62))]
    lm = P.get("trouser", skin)
    if P.get("beast_legs"):
        k.slices("leg_l", lm, "leg_l0", [(hip + .6 * u, hx * .96, -.1 * u, t0 * .85, t0 * 1.15, {"bone": "leg_l0"}), (hip * .84, hx * 1.05, .9 * u, t0, t0 * 1.35, {"bone": "leg_l0"}), (hip * .62, hx * 1.08, 2.2 * u, kn0 * 1.05, kn0 * 1.25, {"bone": "leg_l1"}),
                                         (hip * .44, hx * 1.08, .2 * u, cf * .9, cf * 1.0, {"bone": "leg_l1"}), (hip * .28, hx * 1.08, -2.0 * u, an * .95, an * 1.15, {"bone": "leg_l2"}), (hip * .16, hx * 1.08, -1.1 * u, an * .8, an * .9, {"bone": "leg_l2"}),
                                         (ank * .7, hx * 1.08, -.1 * u, an, an * 1.1, {"bone": "leg_l3"})], c=t0 * .4)
    else:
        k.slices("leg_l", lm, "leg_l0", [(hip + .7 * u, hx * .92, 0, t0 * .9, t0 * .95, {"bone": "leg_l0"}), (hip * .84, hx * 1.02, 0, t0, t0 * 1.08, {"bone": "leg_l0"}), (knee + .5 * u, hx * 1.08, .2 * u, kn0 * 1.02, kn0 * 1.08, {"bone": "leg_l0"}),
                                         (knee - .5 * u, hx * 1.1, .2 * u, kn0 * .95, kn0, {"bone": "leg_l1"}), (knee * .68, hx * 1.12, -.2 * u, cf, cf * 1.1, {"bone": "leg_l1"}), (ank + .7 * u, hx * 1.12, -.2 * u, an, an * 1.1, {"bone": "leg_l1"}),
                                         (ank * .6, hx * 1.12, -.1 * u, an * 1.05, an * 1.15, {"bone": k.foot_bone})], c=t0 * .4)
    fw, fl, fhh = [v * u for v in P.get("foot", (.95, 2.1, .62))]
    fm = P.get("foot_mat", skin)
    fx = hx * 1.12
    k.geo.update(foot=(fx, fw, fl, fhh))
    k.along("foot_l", fm, k.foot_bone, [(-fl * .62, fx, fhh * .85, fw * .66, fhh * .85), (-fl * .1, fx, fhh * 1.15, fw * .82, fhh * 1.15), (fl * .75, fx, fhh * .8, fw, fhh * .8), (fl * 1.05, fx, fhh * .6, fw * .92, fhh * .55)], c=fhh * .3)
    n = P.get("toes", 0)
    for i in range(n):
        x = fx + fw * (-.72 + 1.44 * i / max(1, n - 1))
        c = P.get("toe_claw", 0) * u
        big = 1.25 if i == 0 else 1.0
        rad = fw * .82 / n * big
        k.tube("toe%d_l" % i, fm, k.foot_bone, [[x, rad * 1.1, fl * .9, rad, rad * 1.05], [x, rad * .95, fl * 1.05 + fl * .38 * (1.0 - .12 * i), rad * .85, rad * .8]])
        if c:
            k.tube("nail%d_l" % i, "claw", k.foot_bone, [[x, rad * .9, fl * 1.38 - fl * .045 * i, rad * .5, rad * .45], [x, rad * .15, fl * 1.38 + c, .05, .05]])
    # neck
    k.slices("neck", skin, "neck", [(hy - hh * .55, 0, hz - hd * .1, hw * .60, hd * .55, {"bone": "head"}), (neck_y - .5 * u, 0, fs * .95, hw * .68, hd * .62, {"bone": "chest"})], c=hw * .25)
    k.life.update({"look": [["neck", .4, .35, 0], ["head", .45, .4, 0]],
                   "points": {"weapon_l": {"bone": "hand_l", "at": [r(v) for v in k.geo["grip"]]}, "weapon_r": {"bone": "hand_r", "at": [r(-k.geo["grip"][0]), r(k.geo["grip"][1]), r(k.geo["grip"][2])]},
                              "head": {"bone": "head", "at": [0, r(hy), r(hz)]}}})
    return k


def hand(k, wrist, s, claw, grip, fingers, mat):
    """A palm, a row of fingers closed round a grip that runs along z (or hanging open and clawed), and a thumb."""
    wx, wy, wz = wrist
    L = 1.0
    k.slices("palm_l", mat, "hand_l", [(wy + .15 * s, wx, wz, .40 * s, .52 * s), (wy - .75 * s, wx + .03 * s, wz + .06 * s, .42 * s, .78 * s), (wy - 1.25 * s, wx + .02 * s, wz + .06 * s, .36 * s, .74 * s)], c=.14 * s)
    w = 1.44 * s / fingers
    for i in range(fingers):
        z = wz + .06 * s - .72 * s + w * (i + .5)
        rad = w * .43
        if grip:
            pts = [[wx + .05 * s, wy - 1.15 * s, z, rad * 1.1, rad], [wx + .04 * s, wy - 1.75 * s, z, rad, rad], [wx - .42 * s, wy - 2.0 * s, z, rad * .95, rad], [wx - .78 * s, wy - 1.6 * s, z, rad * .8, rad * .85]]
        else:
            pts = [[wx + .02 * s, wy - 1.15 * s, z, rad * 1.1, rad], [wx + .12 * s, wy - 2.0 * s, z + .04 * s, rad, rad * .95], [wx - .12 * s, wy - 2.75 * s, z + .1 * s, rad * .85, rad * .85]]
        k.tube("finger%d_l" % i, mat, "hand_l", pts)
        if claw:
            t = pts[-1]
            k.tube("claw%d_l" % i, "claw", "hand_l", [[t[0], t[1] + .05 * s, t[2], rad * .8, rad * .7], [t[0] - .32 * claw, t[1] - (claw * .55 if not grip else -.1 * claw), t[2] + .28 * claw, rad * .55, rad * .5], [t[0] - .75 * claw, t[1] - (claw if not grip else -.1 * claw), t[2] + .55 * claw, .04, .04]])
    k.tube("thumb_l", mat, "hand_l", [[wx - .1 * s, wy - .35 * s, wz + .62 * s, w * .5, w * .5], [wx - .42 * s, wy - 1.05 * s, wz + 1.0 * s, w * .46, w * .46], [wx - .62 * s, wy - 1.6 * s, wz + .85 * s, w * .36, w * .36]])
    k.geo["grip"] = (wx - .36 * s, wy - 1.42 * s, wz + .06 * s)
    k.geo["hand_s"] = s


def face(k, **P):
    """A head of planes: skull, brow, cheekbones, a nose with a bridge, a jaw that opens on a dark mouth with teeth,
    and eyes set back under the brow. All sizes are shares of the head's own half width, height and depth."""
    g = k.geo
    hw, hh, hd, hy, hz, u = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"], g["u"]
    skin = P.get("skin", "skin")
    crown = P.get("crown", 1.0)                          # 1 a round skull, less a low sloping one
    cheek = P.get("cheek", 1.0)
    jw, jh, jf = P.get("jaw", (.78, .34, .92))           # half width, how much of the head it takes, how far forward
    mouth_y = hy - hh * (1 - jh * 1.35)
    snout = P.get("snout", 0.0)
    fz = hz + hd                                          # the front plane of the face
    k.slices("skull", skin, "head", [
        (hy + hh * crown, 0, hz - hd * .12, hw * .58, hd * .56), (hy + hh * (.72 * crown), 0, hz - hd * .06, hw * .88, hd * .88),
        (hy + hh * .34, 0, hz, hw, hd * .97), (hy + hh * .02, 0, hz - hd * .04, hw * .97 * cheek, hd * .90), (hy - hh * .30, 0, hz + hd * .01, hw * .92 * cheek, hd * .90),
        (mouth_y, 0, hz + hd * .06, hw * max(.74, jw * .95), hd * (.88 + snout * .3))], c=hw * P.get("round", .42), top=P.get("front", .84))
    bx, by, bp = P.get("brow", (.84, .26, .16))          # half width, height, how far it juts
    k.along("brow", skin, "head", [(fz - hd * .30, 0, hy + hh * .27, hw * bx, hh * by * .55), (fz + hd * bp * .4, 0, hy + hh * .25, hw * bx * .97, hh * by * .52), (fz + hd * bp, 0, hy + hh * .22, hw * bx * .84, hh * by * .32)])
    ex, ey, ew, eh = P.get("eye", (.42, .04, .20, .12))
    em = P.get("eye_mat", "eye")
    k.along("socket_l", "socket", "head", [(fz - hd * .22, hw * ex, hy + hh * ey, hw * (ew + .045), hh * (eh + .045)), (fz - hd * .045, hw * ex, hy + hh * ey, hw * (ew + .045), hh * (eh + .045))])
    k.along("eye_l", em, "head", [(fz - hd * .18, hw * ex, hy + hh * ey, hw * ew, hh * eh), (fz + hd * .01, hw * ex, hy + hh * ey, hw * ew, hh * eh)])
    k.geo["eye"] = (hw * ex, hy + hh * ey, fz, hw * ew, hh * eh)
    if cheek and P.get("cheekbone", True):
        k.along("cheek_l", skin, "head", [(fz - hd * .40, hw * .66 * cheek, hy - hh * .22, hw * .24, hh * .13), (fz + hd * .03, hw * .56 * cheek, hy - hh * .24, hw * .20, hh * .10)])
    ns = P.get("nose", "hook")
    nl, nw = P.get("nose_size", (1.0, 1.0))
    if ns == "hook":                                     # long, bridged, drooping at the tip
        k.tube("nose", skin, "head", [[0, hy + hh * .16, fz - hd * .05, hw * .13 * nw, hd * .10], [0, hy - hh * .02, fz + hd * .22 * nl, hw * .15 * nw, hd * .13], [0, hy - hh * .20, fz + hd * .42 * nl, hw * .19 * nw, hd * .14],
                                      [0, hy - hh * .36, fz + hd * .34 * nl, hw * .12 * nw, hd * .08]], up=[0, 0, 1])
        k.along("nostril_l", skin, "head", [(fz - hd * .02, hw * .17 * nw, hy - hh * .24, hw * .10 * nw, hh * .07), (fz + hd * .24 * nl, hw * .16 * nw, hy - hh * .25, hw * .08 * nw, hh * .05)])
    elif ns == "broad":                                  # a slab with wide nostrils
        k.along("nose", skin, "head", [(fz - hd * .10, 0, hy - hh * .10, hw * .15 * nw, hh * .22), (fz + hd * .14 * nl, 0, hy - hh * .16, hw * .22 * nw, hh * .16), (fz + hd * .30 * nl, 0, hy - hh * .22, hw * .30 * nw, hh * .12)], c=hh * .04)
        k.along("nostril_l", "socket", "head", [(fz + hd * .20 * nl, hw * .14 * nw, hy - hh * .27, hw * .07 * nw, hh * .035), (fz + hd * .312 * nl, hw * .14 * nw, hy - hh * .27, hw * .07 * nw, hh * .035)])
    elif ns == "bulb":
        k.along("nose", skin, "head", [(fz - hd * .08, 0, hy - hh * .02, hw * .13 * nw, hh * .13), (fz + hd * .16 * nl, 0, hy - hh * .12, hw * .20 * nw, hh * .15), (fz + hd * .46 * nl, 0, hy - hh * .18, hw * .26 * nw, hh * .17), (fz + hd * .58 * nl, 0, hy - hh * .18, hw * .16 * nw, hh * .11)], c=hh * .06)
    elif ns == "none":                                   # rotted away: a dark hole
        k.along("nose", "socket", "head", [(fz - hd * .15, 0, hy - hh * .20, hw * .13, hh * .13), (fz - hd * .035, 0, hy - hh * .20, hw * .13, hh * .13)])
    elif ns == "small":
        k.along("nose", skin, "head", [(fz - hd * .08, 0, hy - hh * .04, hw * .10 * nw, hh * .14), (fz + hd * .15 * nl, 0, hy - hh * .16, hw * .15 * nw, hh * .09), (fz + hd * .2 * nl, 0, hy - hh * .2, hw * .11 * nw, hh * .05)])
    # the mouth: a dark hollow behind an upper lip and a jaw on its own bone
    jy = mouth_y
    k.along("maw", "maw", "head", [(hz - hd * .1, 0, jy - hh * .02, hw * jw * .74, hh * .12), (fz * 1.0 + hd * (-.10 + snout * .4), 0, jy - hh * .02, hw * jw * .72, hh * .12)])
    chin = hy - hh
    k.slices("jaw", skin, "jaw", [(jy - hh * .04, 0, hz + hd * (.10 + (jf - .92) * .6), hw * jw, hd * jf * .92), (lerp(jy, chin, .55), 0, hz + hd * (.14 + (jf - .92) * .8), hw * jw * .95, hd * jf * .90), (chin, 0, hz + hd * (.24 + (jf - .92)), hw * jw * .64, hd * jf * .64)], c=hw * .2, top=.8)
    front = hz + hd * (.10 + (jf - .92) * .6) + hd * jf * .92
    k.geo["mouth"] = (jy, front, hw * jw)
    if P.get("teeth", True):
        k.along("teeth_up", "tooth", "head", [(fz - hd * .30, 0, jy - hh * .035, hw * jw * .60, hh * .05), (fz - hd * .02 + hd * snout * .3, 0, jy - hh * .035, hw * jw * .56, hh * .05)])
        k.along("teeth_lo", "tooth", "jaw", [(front - hd * .34, 0, jy - hh * .0, hw * jw * .62, hh * .055), (front - hd * .10, 0, jy - hh * .0, hw * jw * .56, hh * .055)])
        k.paint.append({"color": "maw", "a": .9, "parts": ["teeth_*"], "space": "part", "spots": {"scale": r(max(.5, hw * .24)), "min": .60, "seed": 3, "stretch": [1, 0, 0]}})
    for i, (tx, tl, tr, up) in enumerate(P.get("tusks", [])):       # x share, length, radius (voxels), up or down
        b, s = ("jaw", 1) if up else ("head", -1)
        z = (front if up else fz) - hd * .10
        y = jy - (hh * .06 if up else 0)
        k.tube("tusk%d_l" % i, "tooth", b, [[hw * tx, y, z, tr, tr], [hw * tx * 1.12, y + s * tl * .55, z + tr * .8, tr * .8, tr * .8], [hw * tx * 1.05, y + s * tl, z + tr * .4, tr * .18, tr * .18]])
    e = P.get("ear", "round")
    el = P.get("ear_len", 1.0)
    eyy = hy + hh * P.get("ear_y", .02)
    if e == "long":                                       # a leaf of an ear, held out and back
        a = P.get("ear_up", .25)
        k.tube("ear_l", skin, "head", [[hw * .88, eyy, hz - hd * .08, hh * .16, hd * .07], [hw * (.88 + .55 * el), eyy + hh * a * .7 * el, hz - hd * .26, hh * .27, hd * .06], [hw * (.88 + 1.15 * el), eyy + hh * a * 1.15 * el, hz - hd * .46, hh * .15, hd * .05],
                                       [hw * (.88 + 1.7 * el), eyy + hh * a * 1.4 * el, hz - hd * .62, .04, .04]], up=[0, 0, 1])
        k.tint("inner", .75, ["ear_*"], n=[0, 0, 1], nmin=.3, ax=[r(hw * 1.0), r(hw * (.88 + 1.25 * el))])
    elif e == "round":
        k.tube("ear_l", skin, "head", [[hw * .92, eyy + hh * .18, hz - hd * .05, hw * .10, hd * .13], [hw * 1.06, eyy, hz - hd * .12, hw * .10, hd * .19], [hw * .98, eyy - hh * .24, hz - hd * .05, hw * .08, hd * .10]], up=[0, 0, 1])
    for m in (-1, 1):                                     # a shade round each eye, the bridge between left clear
        k.tint("socket", .42, ["skull", "brow"], ball={"at": [r(m * hw * (ex + .04)), r(hy + hh * (ey - .03)), r(fz)], "r": [r(hw * (ew + .13)), r(hh * (eh + .15)), r(hd * .45)]}, soft=r(hh * .1))
    k.tint("deep", .5, ["skull"], z=[r(hz + hd * .1), 99], y=[r(jy - hh * .1), r(jy + hh * .10)], soft=r(hh * .08))
    if em == "eye":                                       # an iris with a dark pupil and a point of light
        x, y, z, w, h = k.geo["eye"]
        k.tint("pupil", 1, ["eye_*"], ax=[r(x - w * .42), r(x + w * .28)], y=[r(y - h * .8), r(y + h * .8)])
        if w > k.texel * 1.8:
            k.tint("eye_lit", 1, ["eye_*"], ax=[r(x - w * .42), r(x - w * .42 + k.texel * 1.05)], y=[r(y), r(y + h * .9)])
    return k


STYLES = {
    # stride and gait of each temper: stride (of leg length), duty, lift, sway, bob, arm swing, crouch, lean
    "man": dict(stride=1.55, duty=.62, lift=1.5, sway=2.5, bob=.3, arm=18, crouch=0, lean=4, run=3.4, breath=3.6),
    "sneak": dict(stride=1.5, duty=.56, lift=2.0, sway=4, bob=.5, arm=14, crouch=1.3, lean=12, run=3.6, breath=2.4),
    "heavy": dict(stride=1.5, duty=.64, lift=1.7, sway=5.5, bob=.55, arm=14, crouch=.5, lean=7, run=2.9, breath=4.6),
    "shamble": dict(stride=1.05, duty=.68, lift=.9, sway=5, bob=.35, arm=5, crouch=.6, lean=11, run=2.6, breath=5.0),
    "stiff": dict(stride=1.2, duty=.66, lift=1.1, sway=1.5, bob=.2, arm=6, crouch=0, lean=2, run=2.6, breath=5.6),
    "beast": dict(stride=1.7, duty=.55, lift=2.4, sway=4, bob=.6, arm=16, crouch=1.6, lean=16, run=4.2, breath=2.2),
}


def biped_clips(k, style="man", hold=None, attacks=("chop", "sweep"), rest="sit", feed="gnaw", dead="back", roar=16, look=6, walk_pose=None):
    """The twelve clips for a two-legged body. `hold` is how it carries its arms at rest."""
    s = STYLES[style]
    g, u = k.geo, k.u
    hip, L = g["hip"], g["hip"] / 16.0
    hold = both(hold or {"upper_arm_*": [4, 0, 7], "lower_arm_*": [-18, 0, 0]})
    cr = -s["crouch"] * u
    base = mix(hold, {"body": [0, 0, 0, 0, cr, 0]} if cr else {})
    has = [b["name"] for b in k.bones]
    tail = [n for n in has if n.startswith("tail")]
    sway = [n for n in has if n.startswith("sway")]             # cloth, moss, hair: hangs and swings
    br = 1.0
    def extra(amp, kk=1):
        out = []
        if tail:
            out.append({"bones": tail, "ch": "ry", "amp": r(7 * amp), "k": kk, "at": .2})
        if sway:
            out.append({"bones": sway, "ch": "rx", "amp": r(2.6 * amp), "k": kk * 2 if amp > 1 else 1, "at": .35})
            out.append({"bones": sway, "ch": "rz", "amp": r(2.0 * amp), "k": kk, "at": .1})
        return out
    k.loop("stand", base, [{"bone": "chest", "ch": "rx", "amp": r(1.3 * br), "k": 2, "at": .3}, {"bone": "body", "ch": "y", "amp": r(.1 * u), "k": 2, "at": .2}, {"bone": "body", "ch": "x", "amp": r(.24 * u)}, {"bone": "chest", "ch": "rz", "amp": 1.3, "at": .08},
                           {"bone": "head", "ch": "ry", "amp": look, "at": .4}, {"bone": "head", "ch": "rx", "amp": 1.8, "k": 2, "at": .55}, {"bone": "upper_arm_l", "ch": "rx", "amp": 2.0, "k": 2, "at": .45},
                           {"bone": "upper_arm_r", "ch": "rx", "amp": 2.0, "k": 2, "at": .4}, {"bone": "jaw", "ch": "rx", "amp": 1.5, "k": 2, "at": .4}] + extra(1), cycle=s["breath"] * 2)
    limp = 1.7 if style == "shamble" else 1.0
    def gait(name, stride, duty, lift, lean, arm, bob, pose):
        k.clips[name] = {"stride": r(stride * L, 2), "legs": {"duty": duty, "lift": r(lift * u, 2), "tuck": 34 if name == "walk" else 62, "contact": {"leg_l": 0, "leg_r": .5 if limp == 1 else .46}},
                         "pose": mix(base, {"chest": [lean, 0, 0], "head": [-lean * .55, 0, 0]}, pose),
                         "osc": [{"bone": "body", "ch": "y", "amp": r(bob * u), "k": 2, "at": .2}, {"bone": "body", "ch": "rz", "amp": r(s["sway"] * .7), "at": .25}, {"bone": "body", "ch": "x", "amp": r(-.1 * s["sway"] * u), "at": .25}, {"bone": "body", "ch": "ry", "amp": 5},
                                 {"bone": "chest", "ch": "ry", "amp": -10}, {"bone": "chest", "ch": "rz", "amp": r(-s["sway"] * .8), "at": .25}, {"bone": "head", "ch": "ry", "amp": 5}, {"bone": "head", "ch": "rx", "amp": 2, "k": 2, "at": .4},
                                 {"bone": "upper_arm_l", "ch": "rx", "amp": arm}, {"bone": "upper_arm_r", "ch": "rx", "amp": -arm}, {"bone": "lower_arm_l", "ch": "rx", "amp": r(arm * .5), "at": .1}, {"bone": "lower_arm_r", "ch": "rx", "amp": r(-arm * .5), "at": .1}] + extra(1.8)}
    gait("walk", s["stride"], s["duty"], s["lift"], s["lean"], s["arm"], s["bob"], walk_pose or {})
    gait("run", s["run"], .36, s["lift"] * 1.8, s["lean"] + 11, s["arm"] * 1.9, s["bob"] * 2.2, mix(walk_pose or {}, {"upper_arm_*": [-6, 0, 4], "lower_arm_*": [-34, 0, 0], "body": [0, 0, 0, 0, -.5 * u, 0]}))
    # it sees you: the head comes up, it swells, and it lets you know
    up = mix(base, {"chest": [-9, 0, 0], "head": [-10, 0, 0], "jaw": [roar * .3, 0, 0], "body": [0, 0, 0, 0, -cr * .6, 0]})
    yell = mix(base, {"chest": [10, 0, 0], "head": [-16, 0, 0], "jaw": [roar, 0, 0], "upper_arm_*": [14, 0, 30], "lower_arm_*": [-30, 0, 0], "body": [2, 0, 0, 0, -.7 * u, .5 * u]})
    k.once("notice", [(0, base), (.25, up), (.5, yell), (.8, mix(yell, {"head": [2, 8, 0]})), (1, base)], 1.0)
    for i, a in enumerate(attacks):
        w, wf, h, hf, rs, ss = ATTACKS[a](k, base, u)
        k.attack(i + 1, w, wf, h, hf, rs, ss)
    k.once("hurt", [(0, base), (.35, mix(base, {"body": [-6, 8, 5, 0, -.5 * u, -1.1 * u], "chest": [-13, 12, 8], "head": [-14, -14, 6], "jaw": [18, 0, 0], "upper_arm_l": [-28, 0, 26], "upper_arm_r": [10, 0, -24], "lower_arm_l": [-36, 0, 0]}), {"leg_l": [0, 0, r(-1.2 * u)]}), (1, base)], .3)
    back = g["pd"] + .5 * u
    if dead == "back":
        k.once("dead", [(0, base), (.3, {"body": [-22, 6, 4, 0, r(-hip * .10), r(-1.4 * u)], "chest": [-12, 0, 0], "head": [-20, 0, 0], "jaw": [20, 0, 0], "upper_arm_*": [-40, 0, 40], "lower_arm_*": [-30, 0, 0]}, {"leg_l": [0, 0, r(1.0 * u)]}, .15),
                        (.72, {"body": [-90, 8, 0, 0, r(-hip + back * .9), r(-hip * .35)], "chest": [3, 0, 0], "head": [-10, 6, 0], "jaw": [18, 0, 0], "upper_arm_*": [6, 0, 66], "lower_arm_*": [-24, 0, 0]}, {"leg_l": [r(.9 * u), r(1.4 * u), 0], "leg_r": [r(-.4 * u), r(.5 * u), r(1.8 * u)]}, 1),
                        (1, {"body": [-88, 8, 0, 0, r(-hip + back), r(-hip * .35)], "chest": [2, 0, 0], "head": [-4, 22, 0], "jaw": [15, 0, 0], "upper_arm_*": [6, 0, 58], "lower_arm_*": [-12, 0, 0]}, {"leg_l": [r(.9 * u), r(1.2 * u), 0], "leg_r": [r(-.4 * u), r(.2 * u), r(1.2 * u)]}, 1)], .85)
    else:                                                 # to its knees, then on its face
        front = g["cd"] + .5 * u
        k.once("dead", [(0, base), (.32, {"body": [8, 0, 0, 0, r(-hip * .42), r(-.4 * u)], "chest": [20, 6, 0], "head": [22, 0, 0], "jaw": [14, 0, 0], "upper_arm_*": [-104, 0, 26], "lower_arm_*": [-30, 0, 0]}, {"leg_l": [0, 0, r(-hip * .34)], "leg_r": [0, 0, r(-hip * .28)]}, 0),
                        (.75, {"body": [86, 0, 3, 0, r(-hip + front * .9), r(hip * .35)], "chest": [0, 0, 0], "head": [-24, 26, 0], "upper_arm_l": [-150, 0, 24], "upper_arm_r": [10, 0, -34], "lower_arm_*": [-14, 0, 0]}, {"leg_l": [r(.6 * u), r(.8 * u), r(-.6 * u)], "leg_r": [r(-.4 * u), 0, 0]}, 1),
                        (1, {"body": [88, 0, 3, 0, r(-hip + front), r(hip * .35)], "chest": [0, 0, 0], "head": [-16, 40, 0], "upper_arm_l": [-158, 0, 30], "upper_arm_r": [4, 0, -30], "lower_arm_*": [-10, 0, 0]}, {"leg_l": [r(.6 * u), r(.4 * u), r(-.4 * u)], "leg_r": [r(-.4 * u), 0, 0]}, 1)], .95)
    breath = [{"bone": "chest", "ch": "rx", "amp": 2.4}, {"bone": "head", "ch": "rx", "amp": 3.0, "at": .1}] + extra(.4)
    if rest == "sit":                                     # sat down with its knees up and its chin on its chest
        k.loop("rest", {"body": [-6, 0, 0, 0, r(-hip + g["pd"] * .9), r(-2.0 * u)], "chest": [26, 0, 0], "spine": [10, 0, 0], "head": [26, 8, 6], "upper_arm_*": [-34, 0, 12], "lower_arm_*": [-48, 0, 0], "jaw": [6, 0, 0]}, breath, 5.0,
               {"leg_l": [r(.8 * u), 0, r(hip * .42)], "leg_r": [r(-.6 * u), 0, r(hip * .36)]})
    elif rest == "tomb":                                  # laid out on its back with its hands on its breast
        k.loop("rest", {"body": [-90, 0, 0, 0, r(-hip + back), 0], "upper_arm_*": [-22, 0, 8], "lower_arm_l": [-104, -34, 0], "lower_arm_r": [-104, 34, 0], "head": [4, 0, 0]}, [{"bone": "head", "ch": "ry", "amp": .4}], 6.0, None, attach=1)
    elif rest == "crouch":                                # squatting, arms about its knees
        k.loop("rest", {"body": [10, 0, 0, 0, r(-hip * .56), r(-.8 * u)], "chest": [24, 0, 0], "head": [8, 10, 0], "upper_arm_*": [-46, 0, 14], "lower_arm_*": [-40, 0, 0]}, breath, 4.0, {"leg_l": [r(.9 * u), 0, r(1.0 * u)], "leg_r": [r(-.9 * u), 0, r(1.0 * u)]})
    if feed == "gnaw":                                    # down over it, both hands at its mouth
        k.loop("feed", {"body": [22, 0, 0, 0, r(-hip * .52), r(-1.0 * u)], "chest": [30, 0, 0], "head": [10, 0, 0], "jaw": [10, 0, 0], "upper_arm_*": [-52, 0, 2], "lower_arm_*": [-86, 0, 0]},
               [{"bone": "head", "ch": "rx", "amp": 9, "k": 3}, {"bone": "jaw", "ch": "rx", "amp": 9, "k": 6}, {"bone": "chest", "ch": "ry", "amp": 6}, {"bone": "lower_arm_l", "ch": "rx", "amp": 7, "k": 3, "at": .1}, {"bone": "lower_arm_r", "ch": "rx", "amp": 7, "k": 3, "at": .15}], 2.6,
               {"leg_l": [r(.8 * u), 0, r(1.6 * u)], "leg_r": [r(-.6 * u), 0, r(-.6 * u)]})
    elif feed == "work":                                  # bent over something with busy hands
        k.loop("feed", {"body": [8, 0, 0, 0, r(-hip * .14), 0], "chest": [24, 0, 0], "head": [12, 0, 0], "upper_arm_*": [-44, 0, 4], "lower_arm_*": [-52, 0, 0]},
               [{"bone": "upper_arm_r", "ch": "rx", "amp": 11, "k": 4}, {"bone": "lower_arm_l", "ch": "rx", "amp": 8, "k": 4, "at": .4}, {"bone": "head", "ch": "ry", "amp": 9}, {"bone": "chest", "ch": "ry", "amp": 4, "k": 2}], 3.2)
    elif feed == "still":
        k.loop("feed", mix(base, {"head": [18, 0, 0], "chest": [8, 0, 0]}), breath, 6.0)
    return k


def guard_clips(k, hold=None, whole=None, feet=None):
    """On his guard: between two blows, awake and in a fight. The blade stands up between him and his man, the knees are bent, the weight is
    forward; `guard_walk` is the same on the move, `guard_side` sideways (metres > 0 to his left, < 0 to his right). Nothing here
    goes above the shoulder or behind the back: that is how a blow is announced, and only that. `whole`: the pose from head to foot, for a
    body whose hands are posed one by one, and its `feet`."""
    u, L = k.u, k.geo["hip"] / 16.0
    way = [n["name"] for n in k.bones if n["name"].startswith("sway")]
    g = whole or mix(both(hold), {"body": [3, -14, 0, 0, -1.5 * u, .5 * u], "chest": [7, -8, 0], "head": [-9, 20, 0]})
    if not whole:
        g.update(both({"upper_arm_r": [-26, 0, 8], "lower_arm_r": [-58, 40, 0], "hand_r": [12, 0, -26], "upper_arm_l": [-30, 0, 14], "lower_arm_l": [-74, 0, -16]}))
    feet = feet or {"leg_l": [r(.5 * u), 0, r(1.7 * u)], "leg_r": [r(-.7 * u), 0, r(-1.5 * u)]}
    hang = [{"bones": way, "ch": "rx", "amp": 2.6, "at": .35}, {"bones": way, "ch": "rz", "amp": 2.0, "at": .1}] if way else []
    k.loop("guard", g, [{"bone": "body", "ch": "y", "amp": r(.16 * u), "k": 2, "at": .2}, {"bone": "body", "ch": "x", "amp": r(.4 * u)}, {"bone": "chest", "ch": "rx", "amp": 1.4, "k": 2, "at": .3}, {"bone": "chest", "ch": "ry", "amp": 2.2, "at": .1},
                        {"bone": "lower_arm_r", "ch": "rx", "amp": 2.6, "k": 2, "at": .4}, {"bone": "hand_r", "ch": "rz", "amp": 3.0, "at": .3}, {"bone": "head", "ch": "rx", "amp": 1.2, "k": 2, "at": .55}] + hang, 3.4, feet)
    walk = [{"bone": "body", "ch": "y", "amp": r(.14 * u), "k": 2, "at": .2}, {"bone": "chest", "ch": "ry", "amp": 2.5}, {"bone": "lower_arm_r", "ch": "rx", "amp": 2.0, "k": 2, "at": .4}] + hang
    k.clips["guard_walk"] = {"stride": r(.62 * L, 2), "legs": {"duty": .68, "lift": r(.7 * u, 2), "tuck": 14, "contact": {"leg_l": 0, "leg_r": .5}}, "pose": g, "feet": {q: [f[0], 0, r(f[2] * .5)] for q, f in feet.items()}, "osc": walk}
    way_m, duty, keys = .40 * L, .70, []                  # one foot out, the other after it: never crossed
    for i in range(21):
        t, f = i / 20, {}
        for q, at in (("leg_l", 0), ("leg_r", .5)):
            s = (t - at) % 1
            c = (s - duty) / (1 - duty)
            x, y = (.5 - s / duty, 0) if s <= duty + 1e-9 else (-.5 + c * c * (3 - 2 * c), math.sin(math.pi * c) * .9 * u)
            f[q] = [r(feet[q][0] * 1.6 + x * way_m * 16 * duty), r(y), feet[q][2]]
        keys.append({"t": r(t), "feet": f})
    k.clips["guard_side"] = {"stride": r(way_m, 2), "even": True, "pose": g, "keys": keys, "osc": walk}


def _chop(k, b, u):
    """One hand, over the shoulder, down."""
    w = mix(b, {"chest": [-8, -28, 0], "spine": [0, -8, 0], "head": [4, 24, 0], "jaw": [10, 0, 0], "body": [0, -10, 0, 0, -.5 * u, -.8 * u]})
    w.update(both({"upper_arm_r": [-150, 0, -20], "lower_arm_r": [-75, 0, 0], "hand_r": [-25, 0, 0], "upper_arm_l": [-25, 0, 14], "lower_arm_l": [-45, 0, 0]}))
    h = mix({"chest": [18, 26, 0], "spine": [5, 8, 0], "head": [-8, -16, 0], "jaw": [16, 0, 0], "body": [6, 12, 0, 0, -.9 * u, 1.6 * u]})
    h.update({"upper_arm_r": [-58, 0, 14], "lower_arm_r": [-14, 0, 0], "hand_r": [18, 0, 0], "upper_arm_l": [22, 0, 10], "lower_arm_l": [-30, 0, 0]})
    return w, {"leg_r": [0, 0, r(-1.8 * u)], "leg_l": [0, 0, r(1.0 * u)]}, h, {"leg_r": [0, 0, r(2.2 * u)], "leg_l": [0, 0, r(-.6 * u)]}, .55, .36


def _slam(k, b, u):
    """Both arms over its head, and everything it has coming down with them."""
    w = mix({"chest": [-16, 0, 0], "spine": [-8, 0, 0], "body": [-4, 0, 0, 0, -.2 * u, -1.0 * u], "head": [14, 0, 0], "jaw": [22, 0, 0], "upper_arm_*": [-162, 0, -16], "lower_arm_*": [-52, 0, 0], "hand_*": [-14, 0, 0]})
    h = mix({"chest": [32, 0, 0], "spine": [14, 0, 0], "body": [12, 0, 0, 0, -2.6 * u, 1.4 * u], "head": [-22, 0, 0], "jaw": [12, 0, 0], "upper_arm_*": [-54, 0, -14], "lower_arm_*": [-12, 0, 0], "hand_*": [22, 0, 0]})
    return w, {"leg_l": [r(.4 * u), 0, r(1.0 * u)], "leg_r": [r(-.4 * u), 0, r(-1.2 * u)]}, h, {"leg_l": [r(.6 * u), 0, r(1.9 * u)], "leg_r": [r(-.6 * u), 0, r(-.6 * u)]}, .75, .42


def _sweep(k, b, u):
    """The right arm drawn far back at shoulder height, then all the way across."""
    w = mix({"chest": [2, -46, 0], "spine": [0, -14, 0], "body": [0, -12, 0, 0, -.9 * u, -.5 * u], "head": [-4, 44, 0], "jaw": [10, 0, 0], "upper_arm_r": [-24, 34, -78], "lower_arm_r": [-34, 0, 0], "upper_arm_l": [-40, 0, 16], "lower_arm_l": [-50, 0, 0]})
    h = mix({"chest": [12, 44, 0], "spine": [4, 12, 0], "body": [4, 12, 0, 0, -1.1 * u, 1.3 * u], "head": [-6, -34, 0], "jaw": [18, 0, 0], "upper_arm_r": [-82, 0, 18], "lower_arm_r": [-22, 0, 0], "hand_r": [66 if k.armed else 16, 0, 0], "upper_arm_l": [26, 0, 22], "lower_arm_l": [-20, 0, 0]})
    return w, {"leg_r": [r(-.8 * u), 0, r(-1.4 * u)], "leg_l": [r(.5 * u), 0, r(.8 * u)]}, h, {"leg_r": [r(-.4 * u), 0, r(1.8 * u)], "leg_l": [r(.5 * u), 0, r(-.6 * u)]}, .55, .34


def _claw(k, b, u):
    """Both claws up and wide, then raking in and down together."""
    w = mix({"chest": [-12, 0, 0], "body": [0, 0, 0, 0, -1.2 * u, -.8 * u], "head": [6, 0, 0], "jaw": [26, 0, 0], "upper_arm_*": [-96, 0, 46], "lower_arm_*": [-66, 0, 0], "hand_*": [-24, 0, 0]})
    h = mix({"chest": [24, 0, 0], "spine": [8, 0, 0], "body": [10, 0, 0, 0, -1.4 * u, 1.9 * u], "head": [-18, 0, 0], "jaw": [30, 0, 0], "upper_arm_*": [-66, 0, -12], "lower_arm_*": [-20, 0, 0], "hand_*": [30, 0, 0]})
    return w, {"leg_l": [r(.6 * u), 0, r(.6 * u)], "leg_r": [r(-.6 * u), 0, r(-1.0 * u)]}, h, {"leg_l": [r(.4 * u), 0, r(2.0 * u)], "leg_r": [r(-.4 * u), 0, r(-.4 * u)]}, .5, .32


def _bite(k, b, u):
    """The head drawn back with the mouth wide, then thrown forward."""
    w = mix(b, {"chest": [-14, 0, 0], "body": [-4, 0, 0, 0, -1.2 * u, -1.6 * u], "neck": [-14, 0, 0], "head": [-18, 0, 0], "jaw": [40, 0, 0], "upper_arm_*": [20, 0, 22], "lower_arm_*": [-40, 0, 0]})
    h = mix(b, {"chest": [30, 0, 0], "spine": [8, 0, 0], "body": [8, 0, 0, 0, -1.6 * u, 2.4 * u], "neck": [10, 0, 0], "head": [-30, 0, 0], "jaw": [4, 0, 0], "upper_arm_*": [24, 0, 16], "lower_arm_*": [-20, 0, 0]})
    return w, {"leg_l": [0, 0, r(.6 * u)], "leg_r": [0, 0, r(-1.2 * u)]}, h, {"leg_l": [0, 0, r(2.2 * u)], "leg_r": [0, 0, r(.2 * u)]}, .5, .3


def _thrust(k, b, u):
    """A spear drawn back along the hip, then sent straight out."""
    w = mix({"chest": [4, -38, 0], "body": [0, -14, 0, 0, -1.4 * u, -1.2 * u], "head": [-2, 44, 0], "jaw": [8, 0, 0], "upper_arm_r": [38, 0, -14], "lower_arm_r": [-78, 0, 0], "hand_r": [38, 0, 0], "upper_arm_l": [-52, 0, 4], "lower_arm_l": [-30, 0, 0]})
    h = mix({"chest": [14, 26, 0], "body": [4, 10, 0, 0, -1.4 * u, 2.2 * u], "head": [-10, -28, 0], "jaw": [18, 0, 0], "upper_arm_r": [-74, 0, 8], "lower_arm_r": [-12, 0, 0], "hand_r": [84, 0, 0], "upper_arm_l": [14, 0, 14], "lower_arm_l": [-30, 0, 0]})
    return w, {"leg_r": [0, 0, r(-1.8 * u)], "leg_l": [0, 0, r(1.2 * u)]}, h, {"leg_r": [0, 0, r(2.0 * u)], "leg_l": [0, 0, r(-.6 * u)]}, .5, .3


def _throw(k, b, u):
    """Something held behind the ear, then let go."""
    w = mix({"chest": [-16, -34, 0], "body": [-2, -12, 0, 0, -.4 * u, -1.2 * u], "head": [6, 36, 0], "jaw": [8, 0, 0], "upper_arm_r": [-120, 30, -34], "lower_arm_r": [-92, 0, 0], "hand_r": [-30, 0, 0], "upper_arm_l": [-74, 0, 6], "lower_arm_l": [-10, 0, 0]})
    h = mix({"chest": [22, 30, 0], "body": [6, 12, 0, 0, -.8 * u, 1.4 * u], "head": [-14, -24, 0], "jaw": [14, 0, 0], "upper_arm_r": [-88, 0, 10], "lower_arm_r": [-6, 0, 0], "hand_r": [40, 0, 0], "upper_arm_l": [24, 0, 18], "lower_arm_l": [-30, 0, 0]})
    return w, {"leg_l": [0, r(1.2 * u), r(1.8 * u)], "leg_r": [0, 0, r(-1.2 * u)]}, h, {"leg_l": [0, 0, r(2.0 * u)], "leg_r": [0, r(.6 * u), r(-.8 * u)]}, .7, .34


def _cast(k, b, u):
    """Hands drawn in to the breast and up, then flung open at you."""
    w = mix({"chest": [-12, 0, 0], "body": [0, 0, 0, 0, .1 * u, -.8 * u], "head": [-12, 0, 0], "jaw": [10, 0, 0], "upper_arm_l": [-46, 0, 30], "lower_arm_l": [-112, 0, 0], "upper_arm_r": [-140, 0, -26], "lower_arm_r": [-40, 0, 0], "hand_r": [-20, 0, 0]})
    h = mix({"chest": [16, 12, 0], "body": [4, 0, 0, 0, -.6 * u, 1.0 * u], "head": [-10, -8, 0], "jaw": [24, 0, 0], "upper_arm_l": [-84, 0, 10], "lower_arm_l": [-8, 0, 0], "hand_l": [-40, 0, 0], "upper_arm_r": [-88, 0, 4], "lower_arm_r": [-10, 0, 0], "hand_r": [20, 0, 0]})
    return w, {"leg_r": [0, 0, r(-1.0 * u)]}, h, {"leg_l": [0, 0, r(1.0 * u)]}, .8, .4


ATTACKS = {"chop": _chop, "slam": _slam, "sweep": _sweep, "claw": _claw, "bite": _bite, "thrust": _thrust, "throw": _throw, "cast": _cast}


# ------------------------------------------------------------------------------------------------ things worn and held

def std_mats(k, **cols):
    k.mat("skin", "matte", grain=.08, streak=1, edge=.03)
    k.mat("socket", "matte", grain=0, top=0, under=0, edge=0)
    k.mat("maw", "matte", grain=.05, top=0, under=.1, edge=0)
    k.mat("tooth", "matte", grain=.05, edge=0)
    k.mat("claw", "matte", grain=.06, edge=0)
    k.mat("eye", "eye", grain=0, top=0, under=0, edge=0)
    k.colors.update({"inner": "#7a4a3c", "socket": "#1a1512", "maw": "#2a100e", "tooth": "#c9bb92", "claw": "#2c241c", "eye": "#d9a02c", "pupil": "#120c08", "eye_lit": "#f0e6c8"})
    k.colors.update(cols)


def skirt(k, name, mat, bone, y0, y1, w0, d0, w1, d1, z0=0.0, z1=0.0, hem=.35, x=0.0, mid=None, open_front=None, bone2=None, c=None, **kw):
    """Cloth, hide or moss hung round the body from y0 to y1, its hem torn: the lowest `hem` of it is a fringe."""
    q0 = {"bone": bone}
    q1 = {"bone": bone2 or bone}
    rings = [(y0, x, z0, w0, d0, q0)]
    if mid:
        rings.append((lerp(y0, y1, .5), x, lerp(z0, z1, .5), mid[0], mid[1], q0))
    rings.append((y1, x, z1, w1, d1, q1))
    k.slices(name, mat, bone, rings, c=c if c is not None else min(w0, d0) * .4, two_sided=True, caps=[False, False], **kw)
    if hem:
        globs = [name] if not name.endswith("_l") else [name[:-1] + "*"]
        k.fringe(globs, lerp(y1, y0, hem), y1 - .01)
    if open_front:
        k.cut([name], z=[z0 + d0 * .3, 99], ax=[0, open_front])


def grip_r(k):
    k.armed = True
    gx, gy, gz = k.geo["grip"]
    return -gx, gy, gz


def sword(k, name, mat="iron", length=11.0, width=.42, s=1.0, curve=0.0, hilt="wrap"):
    x, y, z = grip_r(k)
    k.tube(name + "_grip", hilt, "hand_r", [[x, y, z - 1.2 * s, .24 * s, .24 * s], [x, y, z + .85 * s, .16 * s, .18 * s]])
    k.tube(name + "_guard", mat, "hand_r", [[x, y, z + .85 * s, .2 * s, 1.05 * s], [x, y, z + 1.1 * s, .2 * s, 1.05 * s]])
    n = 4
    pts = []
    for i in range(n + 1):
        t = i / n
        wd = width * (1.0 + .35 * curve * t) * (1.0 if t < .85 else .62)
        pts.append([x, y + curve * length * .10 * t * t, z + (1.1 + (length - 1.6) * t) * s, .08 * s, wd * s])
    pts.append([x, y + curve * length * .14, z + (length + .2) * s, .02, .04])
    k.tube(name + "_blade", mat, "hand_r", pts)
    return [name + "_*"]


def spear(k, name, mat="iron", length=26.0, s=1.0, back=.42, head=2.6, haft="wood"):
    x, y, z = grip_r(k)
    k.tube(name + "_haft", haft, "hand_r", [[x, y, z - length * back * s, .16 * s, .16 * s], [x, y + .1, z + length * (1 - back) * s, .14 * s, .14 * s]])
    t = z + length * (1 - back) * s
    k.tube(name + "_head", mat, "hand_r", [[x, y + .1, t - .5 * s, .2 * s, .2 * s], [x, y + .1, t, .09 * s, .30 * s], [x, y + .1, t + head * .35 * s, .1 * s, .55 * s], [x, y + .1, t + head * s, .02, .03]])
    k.tube(name + "_lash", "wrap", "hand_r", [[x, y + .1, t - 1.4 * s, .24 * s, .24 * s], [x, y + .1, t - .5 * s, .24 * s, .24 * s]])
    return [name + "_*"]


def club(k, name, length=9.0, s=1.0, r0=.3, r1=1.0, mat="wood", studs=0, stud_mat="iron", back=1.4):
    x, y, z = grip_r(k)
    a = z - back * s
    k.along(name + "_club", mat, "hand_r", [(a, x, y, r0 * 1.15 * s, r0 * 1.15 * s), (z + 1.0 * s, x, y, r0 * s, r0 * s), (z + length * .55 * s, x, y + .1 * s, r1 * .72 * s, r1 * .70 * s), (z + length * .86 * s, x, y, r1 * s, r1 * s), (z + length * s, x, y - .1 * s, r1 * .74 * s, r1 * .74 * s)], c=r1 * .3 * s)
    for i in range(studs):
        an = math.tau * i / studs + (i % 2) * .5
        zz = z + length * (.62 + .28 * ((i * 3) % studs) / studs) * s
        k.tube(name + "_stud%d" % i, stud_mat, "hand_r", [[x + math.cos(an) * r1 * .6 * s, y + math.sin(an) * r1 * .6 * s, zz, .22 * s, .22 * s], [x + math.cos(an) * r1 * 1.55 * s, y + math.sin(an) * r1 * 1.55 * s, zz, .03, .03]])
    return [name + "_*"]


def axe(k, name, length=10.0, s=1.0, mat="iron", big=1.0, double=False):
    x, y, z = grip_r(k)
    k.tube(name + "_haft", "wood", "hand_r", [[x, y, z - 2.4 * s, .2 * s, .2 * s], [x, y, z + length * s, .17 * s, .17 * s]])
    e = z + (length - 1.3) * s
    for i, sg in enumerate((-1, 1) if double else (-1,)):
        k.tube(name + "_head%d" % i, mat, "hand_r", [[x, y + sg * .1 * s, e, .24 * s, .6 * s * big], [x, y + sg * .9 * s * big, e, .11 * s, .6 * s * big], [x, y + sg * 1.9 * s * big, e - .1 * s, .08 * s, 1.15 * s * big], [x, y + sg * 2.7 * s * big, e - .3 * s, .02, 1.75 * s * big]], up=[0, 0, 1])
    return [name + "_*"]


def cleaver(k, name, s=1.0, mat="iron"):
    x, y, z = grip_r(k)
    k.tube(name + "_grip", "wood", "hand_r", [[x, y, z - 1.1 * s, .24 * s, .26 * s], [x, y, z + 1.0 * s, .2 * s, .22 * s]])
    k.tube(name + "_blade", mat, "hand_r", [[x, y - .25 * s, z + 1.0 * s, .11 * s, .5 * s], [x, y - .55 * s, z + 2.0 * s, .1 * s, .85 * s], [x, y - .65 * s, z + 5.4 * s, .09 * s, 1.05 * s], [x, y - .1 * s, z + 6.3 * s, .04 * s, .5 * s]])
    return [name + "_*"]


def torch(k, name, s=1.0):
    x, y, z = grip_r(k)
    k.tube(name + "_haft", "wood", "hand_r", [[x, y, z - 1.6 * s, .2 * s, .2 * s], [x, y, z + 4.6 * s, .24 * s, .24 * s]])
    k.tube(name + "_head", "wrap", "hand_r", [[x, y, z + 4.2 * s, .42 * s, .42 * s], [x, y, z + 5.6 * s, .5 * s, .5 * s]])
    k.tube(name + "_flame", "flame", "hand_r", [[x, y, z + 5.5 * s, .52 * s, .52 * s], [x, y + .1 * s, z + 6.5 * s, .44 * s, .44 * s], [x, y + .25 * s, z + 7.9 * s, .05, .05]])
    return [name + "_*"]


def staff(k, name, length=26.0, s=1.0, back=.5, mat="wood"):
    x, y, z = grip_r(k)
    a, b = z - length * back * s, z + length * (1 - back) * s
    k.tube(name + "_haft", mat, "hand_r", [[x, y, a, .18 * s, .18 * s], [x, y + .25 * s, lerp(a, b, .35), .2 * s, .2 * s], [x, y - .1 * s, lerp(a, b, .7), .19 * s, .19 * s], [x, y, b, .24 * s, .24 * s]])
    return (x, y, b)


UPRIGHT = {"hand_r": [-74, 0, 0]}                          # a fist that carries a long haft upright


# ------------------------------------------------------------------------------------------------ on the ground

def some_wear(spec):
    """The pieces not every look has: each coat cuts the other looks' out of itself."""
    import fnmatch
    globs = set()
    for c in [v for n, v in (spec.get("coats") or {}).items() if n not in ("taken", "alone")]:      # what is left of a lord is no look
        for q in c.get("paint", []):
            if q.get("mode") == "cut" and set(q) == {"mode", "parts"}:
                globs |= set(q["parts"])
    return {p["name"] for p in spec["parts"] if any(fnmatch.fnmatchcase(p["name"], g) for g in globs)}


class _Ground:
    """Every pose as it will stand: which way a fist points, and what goes under the floor."""

    def __init__(self, spec):
        import pymodel as pm
        self.pm, self.spec, self.np = pm, spec, pm.np
        m = pm.Mesh(spec)
        a = m.arrays()
        self.v, self.b, self.mo = a["v"], a["bk"][:, 0].astype(int), pm.Motion(spec)
        self.names = [q[0] for q in self.mo.bones]
        legs = {i for i, n in enumerate(self.names) if i in self.mo.legb}
        self.sets = {s: [i for i, n in enumerate(self.names) if n in ("upper_arm_" + s, "lower_arm_" + s, "hand_" + s)] for s in "lr"}
        arms = set(self.sets["l"] + self.sets["r"])
        self.legs = sorted(legs)
        self.limb = {}
        for root in ("neck1", "tail0", "wing0_l", "wing0_r"):          # each with everything that hangs from it
            if root in self.names:
                got = {self.names.index(root)}
                for i, p in enumerate(self.mo.par):
                    if p in got:
                        got.add(i)
                self.limb[root] = sorted(got)
        loose = {i for v in self.limb.values() for i in v}
        self.trunk = [i for i in range(len(self.names)) if i not in legs and i not in arms and i not in loose]
        # what the fist holds is not the arm: it may touch the ground
        own = {pm.other(p["name"]) for p in spec["parts"] if p.get("mirror")} | {p["name"] for p in spec["parts"] if p.get("mirror")}
        own |= {p["name"] + "_r" for p in spec["parts"] if p.get("mirror")}          # the hand itself is never what it holds
        some = some_wear(spec)                                 # nor does a band lie on its leader's hat
        some |= {pm.other(n) for n in some} | {n + "_r" for n in some}
        held, at = [], 0
        for st in m.strips:
            n = (len(st["a"]) - 1) * 4 * (2 if st["two"] else 1)
            held += [bool(self.names[st["bone"][0]] == "hand_r" and st["part"] not in own) or st["part"] in some] * n
        self.held = self.np.array(held)
        worn = []
        for st in m.strips:
            worn += [st["part"] in some and self.names[st["bone"][0]] != "hand_r"] * ((len(st["a"]) - 1) * 4 * (2 if st["two"] else 1))
        self.worn = self.np.array(worn)
        self.crush = .2 * float(self.v[:, 1].max()) / 1.8          # as floor_check and test_creatures FLOOR

    def pose(self, clip, ph):
        return self.mo.pose(clip, ph)

    def mean(self, M, bones):
        w = self.np.isin(self.b, bones) & ~self.held
        q = M[self.b[w]]
        return float(((q[:, 1, :3] * self.v[w]).sum(1) + q[:, 1, 3]).mean())

    def low_all(self, M, bones, lies):
        """low(), with what only some looks wear: under one that lies it may be crushed so far and no further."""
        w = self.worn & self.np.isin(self.b, bones)
        lo = self.low(M, bones)
        if not w.any():
            return lo
        q = M[self.b[w]]
        return min(lo, float(((q[:, 1, :3] * self.v[w]).sum(1) + q[:, 1, 3]).min()) + (self.crush if lies else 0))

    def low(self, M, bones):
        w = self.np.isin(self.b, bones) & ~self.held
        if not w.any():
            return 9.0
        q = M[self.b[w]]
        return float(((q[:, 1, :3] * self.v[w]).sum(1) + q[:, 1, 3]).min())


def fit_gait(k):
    """No leg is asked for more than it has: where a stride outruns it the body sinks a little, then the stride shortens."""
    if not k.legs:
        return
    import pymodel as pm
    mo = pm.Motion(k.spec())
    np = pm.np
    k.gaits = {}
    for name, c in k.clips.items():
        lg = c.get("legs")
        if not lg or not c.get("stride"):
            continue
        for it in range(26):
            short = 0.0
            mo.spec["clips"][name] = c
            for i in range(24):
                ph = i / 24
                _, _, foot, pit, _ = mo._gather(name, ph)
                X = mo.pose(name, ph) / mo.size
                for j, q in enumerate(mo.legs):
                    x = X[q["ids"][-1]]
                    sole = x[:, 3] * 16 + x[:, :3] @ q["sole"]
                    short = max(short, float(np.linalg.norm(sole - (q["rest"] + foot[j]))))
            if short * mo.size / 16 < .02:
                break
            if it < 5:
                p = c.setdefault("pose", {})
                b = list(p.get("body", [0, 0, 0]))
                b += [0] * (6 - len(b))
                b[4] = r(b[4] - .018 * mo.legs[0]["rest"][1] - .018 * mo.legs[0]["hip"][1] - .02 * (mo.bones[mo.legs[0]["ids"][0]][2][1]), 2)
                p["body"] = b
            else:
                c["stride"] = r(c["stride"] * .93, 3)
                lg["lift"] = r(lg["lift"] * .97, 2)


def _sprawl(k):
    """A dead thing of many arms: its body on the ground, then each arm laid along it joint by joint."""
    from odd_kit import lift_arm
    g = _Ground(k.spec())
    size = k.size or 1.0
    ix = g.names.index
    end = k.clips["dead"]["keys"][-1]
    pose = {b: list(v) for b, v in end["pose"].items()}
    g.spec["clips"]["dead"] = dict(k.clips["dead"], keys=k.clips["dead"]["keys"][:-1] + [dict(end, pose=pose)])
    arms = {ix("%s_%d" % (n, j)) for n in k.arms_ for j in range(k.arms_[n][1])}
    core = [i for i in range(len(g.names)) if i not in arms]
    pose.update({n: v for n, v in {"mantle": [-30, 0, 10], "head": [0, 0, 0]}.items() if "mantle" in g.names and n in g.names})
    if "mantle" not in g.names and "head" in g.names:
        pose["head"] = [78, 0, 26]                        # a flower's neck gives way
    b = pose["body"] + [0] * (6 - len(pose["body"]))
    b[4] = r(b[4] - g.low(g.pose("dead", 1), core) * 16 / size, 2)
    pose["body"] = b
    for n, (_, joints) in k.arms_.items():
        lift = [0] * joints
        for j in range(joints):
            best = None
            for a in range(-32, 33, 4):
                lift[j] = a
                pose.update(lift_arm(k, n, tuple(lift)))
                y = g.low(g.pose("dead", 1), [ix("%s_%d" % (n, j))])
                if best is None or abs(y - .01) + abs(a) * 1e-5 < best[0]:
                    best = (abs(y - .01) + abs(a) * 1e-5, a)
            lift[j] = best[1]
        pose.update(lift_arm(k, n, tuple(lift)))
    for q in k.clips["dead"]["keys"]:
        if q["t"] >= .85:
            q["pose"] = {x: list(v) for x, v in pose.items()}


def _lay_down(k):
    """A long thing is thin at both ends: once its middle lies on the ground, each joint away from it bends until that
    piece lies there too. What a dead fist holds is turned flat first, or the whole body would rest on its point."""
    g = _Ground(k.spec())
    size = k.size or 1.0
    ix = g.names.index
    end = k.clips["dead"]["keys"][-1]
    pose = {b: list(v) + [0] * (6 - len(v)) for b, v in end["pose"].items()}
    g.spec["clips"]["dead"] = dict(k.clips["dead"], keys=k.clips["dead"]["keys"][:-1] + [dict(end, pose=pose)])

    def low(bones):
        return g.low(g.pose("dead", 1), bones)

    def drop(bones):
        b = pose.setdefault("body", [0] * 6)
        b[4] = r(b[4] - (low(bones) - .01) * 16 / size, 2)
    if "hand_r" in g.names:
        best = None
        for rx in range(-80, 81, 20):
            for rz in range(-80, 81, 20):
                pose["hand_r"] = [rx, 0, rz, 0, 0, 0]
                M = g.pose("dead", 1)
                w = g.b == ix("hand_r")
                y = (M[g.b[w]][:, 1, :3] * g.v[w]).sum(1) + M[g.b[w]][:, 1, 3]
                q = float(y.max() - y.min())
                if best is None or q < best[0]:
                    best = (q, rx, rz)
        pose["hand_r"] = [best[1], 0, best[2], 0, 0, 0]
    tail = [n for n in g.names if n.startswith("tail")]
    drop([ix("body")] if "hand_r" not in g.names else [i for i, n in enumerate(g.names) if n not in tail])
    for chain in (getattr(k, "fore", None) or [], tail, ["head"] if "hand_r" not in g.names else []):
        for n, after in zip(chain, chain[1:] + [chain[-1]] if chain else []):       # with an eye on where the next one will be
            p = pose.setdefault(n, [0] * 6)
            at, best = p[0], None
            for a in range(-40, 41):
                p[0] = r(at + a * .75)
                M = g.pose("dead", 1)
                q = max(g.low(M, [ix(n)]) - .01, .03 - 3 * g.low(M, [ix(n)])) + .6 * abs(g.low(M, [ix(after)]) - .01) + abs(a) * 1e-3 * size
                if best is None or q < best[0]:
                    best = (q, p[0])
            p[0] = best[1]
    for q in k.clips["dead"]["keys"]:
        if q["t"] >= .85:
            q["pose"] = {x: list(v) for x, v in pose.items()}


def soften_fall(k):
    if getattr(k, "arms_", None):
        _sprawl(k)
    if getattr(k, "long", False):
        _lay_down(k)
    for name in ("dead", "dead", "dead", "hurt", "strike", "strike2"):
        _soften(k, name)


def _soften(k, name):
    """Between the keys of a fall a hand, a head or a wing can pass through the floor: there the fall gets a key more,
    held clear, and where it ends the whole of it is clear."""
    c = k.clips.get(name)
    if c is None or (name == "dead" and getattr(k, "sinks", False)) or "keys" not in c:
        return
    size = k.size or 1.0
    g = _Ground(k.spec())
    legs = [i for i in range(len(g.names)) if i in g.mo.legb]
    parts = [i for i in range(len(g.names)) if i not in legs and not g.names[i].startswith("sway") and not g.names[i].endswith("bone")]
    g.spec["clips"][name] = c
    tall = max(1.0, float(g.np.percentile(g.v[:, 1], 99)))

    def blend(t):
        ks = c["keys"]
        i = 0
        while i < len(ks) - 2 and t > ks[i + 1]["t"]:
            i += 1
        a, b = ks[i], ks[i + 1]
        u = (t - a["t"]) / (b["t"] - a["t"])
        u = u * u * (3 - 2 * u)

        def m(p, q, w):
            out = {}
            for n in set(p) | set(q):
                x, y = list(p.get(n, [0] * w)), list(q.get(n, [0] * w))
                x += [0] * (max(len(x), len(y), w) - len(x))
                y += [0] * (len(x) - len(y))
                out[n] = [r(lerp(e, f, u), 2) for e, f in zip(x, y)]
            return {n: out[n] for n in sorted(out)}
        d = {"t": t, "pose": m(a.get("pose", {}), b.get("pose", {}), 3), "feet": m(a.get("feet", {}), b.get("feet", {}), 3)}
        d["attach"] = r(lerp(a.get("attach", 0), b.get("attach", 0), u))
        return i + 1, d

    def up(q, by):
        b = list(q.setdefault("pose", {}).get("body", [0, 0, 0]))
        b += [0] * (6 - len(b))
        b[4] = r(b[4] + by * 16 / size, 2)
        q["pose"]["body"] = b
    allow = .03 * max(1.0, tall / 1.4)
    for _ in range(14):
        # the worst moment first: a key there mends its neighbours
        at = [(g.low_all(g.pose(name, i / 12), parts, name == "dead"), i) for i in range(1, 13)]
        w, i = min(at)
        if w >= -allow:
            break
        t = 1 if i == 12 else round(i / 12, 3)
        lo = g.low_all(g.pose(name, t), parts, name == "dead")
        if lo >= -allow:
            break
        if t == 1:
            up(c["keys"][-1], -lo - allow * .6)
        else:
            i, d = blend(t)
            old = c["keys"]
            c["keys"] = sorted([q for q in old if abs(q["t"] - t) >= .03 or q["t"] in (0, 1)] + [d], key=lambda q: q["t"])
            for a in "lr":
                if g.sets[a]:
                    _raise_arm(g, name, d["pose"], [t], a, -allow * .6)
            lo = g.low_all(g.pose(name, t), parts, name == "dead")
            c["keys"] = old
            if lo < -allow * .6:
                up(d, -lo - allow * .6)
            if abs(c["keys"][min(i, len(c["keys"]) - 1)]["t"] - t) < .03:
                c["keys"][min(i, len(c["keys"]) - 1)] = d
            else:
                c["keys"].insert(i, d)
    if name != "dead":
        return
    # and none hangs in the air: from the middle of the fall some of the body is on the ground (one that flew, at its end)
    thr = max(.05, .04 * tall)
    every = list(range(len(g.names)))
    for i in ((12, 10) if getattr(k, "hovers", False) else (12, 11, 10, 9, 8, 7, 6)):
        t = 1 if i == 12 else round(i / 12, 3)
        lo = g.low(g.pose(name, t), every)
        if lo <= thr:
            continue
        near = [q for q in c["keys"] if abs(q["t"] - t) < .03]
        if near:
            up(near[0], -lo + .01)
        else:
            j, d = blend(t)
            up(d, -lo + .01)
            c["keys"].insert(j, d)


def lift_out(k):
    """The odd bodies (`unsettled`) are posed by hand; where one lies, sits or strikes, nothing of it may end under the floor."""
    g = _Ground(k.spec())
    size = k.size or 1.0
    everything = list(range(len(g.names)))
    for name, c in k.clips.items():
        if (name == "dead" and getattr(k, "sinks", False)) or (name == "rest" and getattr(k, "burrows", False)):
            continue
        keyed = "keys" in c and c.get("once")
        for q in (c["keys"] if keyed else [c]):
            ph = [q["t"]] if keyed else [i / 12 for i in range(12)]
            if k.legs and not (name in ("rest", "dead") and (not keyed or q["t"] > .7)):
                continue                                  # it stands: the legs see to it
            lo = min(g.low(g.pose(name, p), everything) for p in ph)
            if lo < -.05 * size:
                rows = [q] if keyed or "keys" not in c else c["keys"]
                for w in rows:
                    p = w.setdefault("pose", {})
                    b = list(p.get("body", [0, 0, 0]))
                    b += [0] * (6 - len(b))
                    b[4] = r(b[4] - (lo + .02 * size) * 16 / size, 2)
                    p["body"] = b
    for n in ("", "2"):
        a, b = k.clips.get("rear" + n), k.clips.get("strike" + n)
        if a and b and "keys" in a and "keys" in b:
            b["keys"][0]["pose"] = dict(a["keys"][-1]["pose"])
    return k


def _raise_arm(g, name, pose, phases, s, floor):
    """Turns one arm, joint by joint, until all of it is over `floor`: what a man does with a hand he falls on."""
    sg = 1 if s == "l" else -1
    for _ in range(24):
        lo = min(g.low(g.pose(name, p), g.sets[s]) for p in phases)
        if lo > floor:
            break
        best = None
        for bn, d in (("upper_arm_", [-7, 0, 0]), ("upper_arm_", [7, 0, 0]), ("upper_arm_", [0, 0, 7 * sg]), ("lower_arm_", [-8, 0, 0]), ("lower_arm_", [8, 0, 0]), ("hand_", [-9, 0, 0]), ("hand_", [9, 0, 0])):
            old = pose.get(bn + s)
            o = list(old or [0, 0, 0])
            if bn == "lower_arm_" and o[0] + d[0] > 0:
                continue
            pose[bn + s] = [r(o[0] + d[0], 2), r(o[1] + d[1], 2), r(o[2] + d[2], 2)] + o[3:]
            got = min(g.low(g.pose(name, p), g.sets[s]) for p in phases)
            if best is None or got > best[0]:
                best = (got, bn + s, pose[bn + s])
            if old is None:
                del pose[bn + s]
            else:
                pose[bn + s] = old
        if best is None or best[0] <= lo + 1e-4:
            break
        pose[best[1]] = best[2]


def _lie_flat(g, key, size):
    """A dead one lies the way it would come to rest: of the tilts near its own, the one that brings its bulk lowest."""
    pose = key["pose"]
    b0 = list(pose.get("body", [0, 0, 0]))
    b0 += [0] * (6 - len(b0))
    whole = g.trunk + g.legs
    best = None
    face = b0[0] > 0                                      # on its face: the chin goes up and the back straightens
    c0, h0 = list(pose.get("chest", [0, 0, 0])), list(pose.get("head", [0, 0, 0]))
    for chest in ((0, -14, -28) if face else (0,)):
        for head in ((0, -22, -44) if face else (0,)):
            for d in range(-30, 31, 6):
                b = list(b0)
                b[0] = r(b0[0] + d, 2)
                pose["body"], pose["chest"], pose["head"] = b, [r(c0[0] + chest, 2)] + c0[1:], [r(h0[0] + head, 2)] + h0[1:]
                M = g.pose("dead", 1)
                lo = g.low(M, whole)
                h = g.mean(M, whole) - lo + (abs(d) + abs(chest) + abs(head)) * 1e-4
                if best is None or h < best[0]:
                    best = (h, b, lo, pose["chest"], pose["head"])
    b, pose["chest"], pose["head"] = best[1], best[3], best[4]
    b[4] = r(b[4] - best[2] * 16 / size, 2)
    pose["body"] = b


def settle(k):
    """Holds every clip to the ground: an arm that would go through it is lifted, a body that lies or sits comes to rest
    on it, and what a sleeper or a dead hand held lies flat."""
    if getattr(k, "unsettled", False) or hasattr(k, "chain") or hasattr(k, "arms_"):
        return lift_out(k)
    spec = k.spec()
    g = _Ground(spec)
    size = k.size or 1.0
    arms = "upper_arm_l" in g.names

    def spots(name, c):
        """(the pose to change, the phases that show it)."""
        if "keys" in c:
            return [(q.setdefault("pose", {}), [q["t"]], q) for q in c["keys"]]
        ph = [i / 8 for i in range(8)]
        return [(c.setdefault("pose", {}), ph, c)]
    for name, c in k.clips.items():
        lying = name in ("rest", "feed") or name == "dead"
        for pose, phases, key in spots(name, c):
            if name == "dead" and key["t"] == 0 and k.clips.get("stand", {}).get("pose"):
                for b, v in k.clips["stand"]["pose"].items():         # it falls from how it stood
                    if b.startswith(("upper_arm", "lower_arm", "hand")):
                        pose[b] = list(v)
            if name == "dead" and key.get("attach", 0) < .9:
                continue
            if lying and k.armed and arms:
                M = g.pose(name, phases[0])
                pr = M[g.names.index("lower_arm_r")][:, :3] / size
                f = g.np.array([-.42, .0, .9])
                f = f / g.np.linalg.norm(f)
                x = g.np.cross(g.np.array([0, 1.0, 0]), f)
                want = g.np.stack([x, g.np.array([0, 1.0, 0]), f], 1)
                R = pr.T @ want
                ex = math.asin(max(-1, min(1, -R[1, 2])))
                pose["hand_r"] = [r(math.degrees(ex), 2), r(math.degrees(math.atan2(R[0, 2], R[2, 2])), 2), r(math.degrees(math.atan2(R[1, 0], R[1, 1])), 2)]
            if lying and name != "feed" and k.clips[name].get("float") is None:
                lo = min(g.low(g.pose(name, p), g.trunk) for p in phases)
                b = pose.get("body", [0, 0, 0])
                b = b + [0] * (6 - len(b))
                b[4] = r(b[4] - lo * 16 / size, 2)
                pose["body"] = b
                if name == "dead" and arms and key["t"] == 1 and not getattr(k, "sinks", False):
                    _lie_flat(g, key, size)
            for root, step in (("neck1", [-3, 0, 0]), ("tail0", [3, 0, 0]), ("tail0", [-3, 0, 0])):
                if root not in g.limb or (root == "tail0" and hasattr(k, "chain")):
                    continue                              # a serpent lies on its tail
                for _ in range(26):                       # a long neck is lifted clear, and a tail
                    if min(g.low(g.pose(name, p), g.limb[root]) for p in phases) > -.03 * size:
                        break
                    o = list(pose.get(root, [0, 0, 0]))
                    was = min(g.low(g.pose(name, p), g.limb[root]) for p in phases)
                    pose[root] = [r(o[0] + step[0], 2)] + o[1:]
                    if root == "tail0" and min(g.low(g.pose(name, p), g.limb[root]) for p in phases) < was - 1e-4:
                        pose[root] = o                    # the other way, then
                        break
            if not arms:
                continue
            for s in "lr":
                sg = 1 if s == "l" else -1
                _raise_arm(g, name, pose, phases, s, -.03 * size)
    # a blow begins where its wind-up ended
    for n in ("", "2"):
        a, b = k.clips.get("rear" + n), k.clips.get("strike" + n)
        if a and b and "keys" in a and "keys" in b:
            b["keys"][0]["pose"] = dict(a["keys"][-1]["pose"])
    return k


# what a blow rings on, by the surface most of it shows (data/combat impact materials)
IMPACT = {"rock": "stone", "glass": "stone", "crystal": "stone", "wood": "wood", "bone": "bone", "leaf": "wood", "straw": "wood"}
LEADERS = ("chief", "king", "jarl", "captain", "leader", "baron", "tyrant", "serjeant", "keeper", "elder", "chieftain", "crowned", "maned", "grizzled", "antlered", "mitred")


# worn, stuck in, growing or carried on one side only
ASLANT = ("*_pouch", "baldric*", "*_plume", "*_tail", "*_collar", "f[0-9]", "noose_end", "stake", "ribcollar_cord", "quiver", "cavity", "heart", "driftwood", "strap", "pouch", "pot_handle", "sack", "sackrope", "spoon", "hat_stalk", "pack_pan",
          "weed*", "bud*", "windowskull", "eaten*", "socketa", "socketb", "boot", "nucleus", "hook", "earring", "patch", "rat*", "f0*", "f1*", "f2*", "f3*", "f4*", "f5*", "f6*", "f7*", "f8*", "f9*", "polearm", "pumpstalk", "crow", "asp", "ledger", "tincrown")


def stature(k, spec):
    """How high it stands, how thick its body is and how long, metres, as it stands at rest: what the fight measures by."""
    if "stature" in spec:
        return spec["stature"]
    g = _Ground(spec)
    M = g.pose("stand", 0)
    v = g.np.einsum("nij,nj->ni", M[g.b][:, :, :3], g.v) + M[g.b][:, :, 3]
    names = g.names
    loose = {i for i, n in enumerate(names) if n.startswith(("wing", "hand", "lower_arm", "tail", "arm", "run", "limb", "orbit", "antler", "sway"))}
    trunk = g.np.array([b not in loose for b in g.b]) & ~g.held
    q = v[trunk]
    np = g.np
    return {"height": r(np.percentile(v[~g.held][:, 1], 99.5), 2), "radius": r(max(.12, np.percentile(np.abs(q[:, 0]), 92)), 2), "length": r(np.percentile(v[:, 2], 99) - np.percentile(v[:, 2], 1), 2),
            "clear": r(max(0.0, np.percentile(v[:, 1], .5)), 2)}


def describe(k, spec, impact="flesh", voice=None):
    """What the game asks of a monster besides its shape."""
    spec = dict(spec)
    one = ("hand_l", "hand_r", "lower_arm_l", "lower_arm_r", "upper_arm_l", "upper_arm_r")
    for p in spec["parts"]:                               # what is on one side by design says so (test_creatures MIRROR)
        nm = p["name"]
        if not nm.endswith(("_l", "_r")) and (p.get("bone") in one or nm[-1].isdigit() or any(nm == q or q.endswith("*") and nm.startswith(q[:-1]) or q.startswith("*") and nm.endswith(q[1:]) for q in ASLANT)):
            p["lopsided"] = True
    clips = spec.pop("clips")
    spec["stature"] = stature(k, dict(spec, clips=clips))
    lead = next((n for n in LEADERS if n in spec["coats"]), None)
    if lead and "leader" not in spec:
        spec["leader"] = lead
    if "impact" not in spec:
        spec["impact"] = impact
    if voice:
        spec["voice"] = voice
    spec["clips"] = clips
    return spec


def dump(d):
    """One line to a bone, leg, part, paint row and clip: readable, and a small diff when one thing changes."""
    from tidy import tidy
    d = tidy(d)
    out = ["{"]
    keys = list(d.keys())
    for ki, key in enumerate(keys):
        v = d[key]
        tail = "," if ki < len(keys) - 1 else ""
        if isinstance(v, list) and v and isinstance(v[0], dict):
            out.append("  %s: [" % json.dumps(key))
            out += ["    " + json.dumps(q) + ("," if i < len(v) - 1 else "") for i, q in enumerate(v)]
            out.append("  ]" + tail)
        elif isinstance(v, dict) and key in ("clips", "coats", "mats", "finish") and v:
            out.append("  %s: {" % json.dumps(key))
            ks = list(v.keys())
            out += ["    %s: %s%s" % (json.dumps(n), json.dumps(v[n]), "," if i < len(ks) - 1 else "") for i, n in enumerate(ks)]
            out.append("  }" + tail)
        else:
            out.append("  %s: %s%s" % (json.dumps(key), json.dumps(v), tail))
    out.append("}")
    return "\n".join(out) + "\n"
