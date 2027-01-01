"""Bodies that are neither man nor beast: serpents, things with many arms, things that fly or hover, men of stone,
and the fair face the lovelier ones wear."""
import math

from monster_kit import Kit, both, face, lerp, mix, r          # noqa: F401


def fairface(k, skin="skin", iris="eye", lips="lips", brow="hair", stern=0.0, beard=False):
    """A grave, handsome face in a few planes: lids, an iris, set lips, a fine nose. Nothing gapes."""
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    fz = hz + hd
    k.slices("skull", skin, "head", [(hy + hh, 0, hz - hd * .14, hw * .60, hd * .60), (hy + hh * .70, 0, hz - hd * .06, hw * .92, hd * .90), (hy + hh * .30, 0, hz, hw * 1.0, hd * .97), (hy - hh * .12, 0, hz + hd * .01, hw * .97, hd * .95),
                                     (hy - hh * .52, 0, hz + hd * .03, hw * .84, hd * .90), (hy - hh * .82, 0, hz + hd * .09, hw * .60, hd * .80), (hy - hh, 0, hz + hd * .14, hw * .38, hd * .62)], c=hw * .40, top=.80)
    k.along("nose", skin, "head", [(fz - hd * .12, 0, hy + hh * .02, hw * .085, hh * .16), (fz + hd * .10, 0, hy - hh * .13, hw * .115, hh * .10), (fz + hd * .16, 0, hy - hh * .20, hw * .10, hh * .045)])
    ex, ey, ew, eh = .42, .03, .19, .085
    k.along("eye_l", "white", "head", [(fz - hd * .30, hw * ex, hy + hh * ey, hw * ew, hh * eh), (fz - hd * .028, hw * ex, hy + hh * ey, hw * ew, hh * eh)])
    k.along("lid_l", skin, "head", [(fz - hd * .30, hw * ex, hy + hh * (ey + .125), hw * (ew + .05), hh * .045), (fz + hd * .015, hw * ex, hy + hh * (ey + .115), hw * (ew + .03), hh * .035)])
    k.along("browline_l", brow, "head", [(fz - hd * .2, hw * (ex + .02), hy + hh * (ey + .30), hw * (ew + .08), hh * .03), (fz + hd * .02, hw * (ex + .01), hy + hh * (ey + .28 - .08 * stern), hw * (ew + .07), hh * .028)])
    k.mat("white", "eye", grain=0, top=0, under=0, edge=0)
    k.colors.setdefault("white", "#d8d6c8")
    x, w = hw * ex, hw * ew
    k.tint(iris, 1, ["eye_*"], ax=[r(x - w * .52), r(x + w * .40)])
    k.tint("pupil", 1, ["eye_*"], ax=[r(x - w * .22), r(x + w * .12)], y=[r(hy + hh * (ey - .06)), r(hy + hh * (ey + .05))])
    k.tint("lash", 1, ["lid_*"], n=[0, -.4, 1], nmin=.3, y=[0, r(hy + hh * (ey + .105))])
    k.colors.setdefault("lash", "#2a1c16")
    k.colors.setdefault(lips, "#a05a50")
    k.tint(lips, .9, ["skull"], z=[r(fz - hd * .5), 99], ax=[0, r(hw * .22)], y=[r(hy - hh * .57), r(hy - hh * .45)])
    k.tint("lash", .55, ["skull"], z=[r(fz - hd * .5), 99], ax=[0, r(hw * .22)], y=[r(hy - hh * .53), r(hy - hh * .50)])
    k.tint("light", .35, ["skull"], z=[r(fz - hd * .5), 99], y=[r(hy - hh * .34), r(hy - hh * .1)], ax=[r(hw * .35), 99], soft=.2)
    k.tint("inner", .28, ["skull"], z=[r(fz - hd * .5), 99], y=[r(hy - hh * .40), r(hy - hh * .16)], ax=[r(hw * .46), 99], soft=.3)
    k.geo["mouth"] = (hy - hh * .5, fz, hw * .3)
    return k


def tresses(k, y1, mat="hair", name="tress", front=True, w=1.0):
    """Long hair, parted, in locks."""
    g = k.geo
    hw, hh, hd, hy, hz = g["hw"], g["hh"], g["hd"], g["hy"], g["hz"]
    k.slices(name + "_cap", mat, "head", [(hy + hh * 1.06, 0, hz - hd * .16, hw * .66, hd * .66), (hy + hh * .68, 0, hz - hd * .10, hw * 1.09, hd * 1.02), (hy + hh * .05, 0, hz - hd * .26, hw * 1.14, hd * .90), (lerp(hy, y1, .45), 0, hz - hd * .80, hw * 1.2 * w, hd * .52), (y1, 0, hz - hd * 1.05, hw * .85 * w, hd * .22)], c=hw * .35, two_sided=True)
    k.cut(name + "_cap", z=[hz + hd * .22, 99], y=[0, hy + hh * .58])
    k.fringe(name + "_cap", lerp(hy, y1, .6), y1 - .1)
    if front:
        k.tube(name + "_l", mat, "head", [[hw * .80, hy + hh * .62, hz + hd * .55, hw * .24, hw * .16], [hw * 1.12, hy + hh * .1, hz + hd * .42, hw * .24, hw * .2], [hw * 1.16, lerp(hy, y1, .3), hz + hd * .5, hw * .26, hw * .2], [hw * .95, lerp(hy, y1, .75), hz + hd * .62, .06, .06]])
    k.tint(mat + "_deep", .65, [name + "*"], spots={"scale": r(hw * .3), "min": .5, "seed": 3, "stretch": [1, .2, 1]})


def stipple(k, parts, y_top, y_bot, least=.12, most=.7, steps=5):
    """A thing half there: texels left out, more of them the lower it goes."""
    for i in range(steps):
        a, b = lerp(y_top, y_bot, i / steps), lerp(y_top, y_bot, (i + 1) / steps)
        k.cut(parts, y=[min(a, b), max(a, b)], chance=r(lerp(least, most, i / max(1, steps - 1))))


def no_legs(k):
    k.legs = []
    k.parts = [q for q in k.parts if not q["name"].startswith(("leg_", "foot_", "toe", "nail"))]


def goes_out(k, deep, cycle=1.5):
    """Air, fire and water leave no body: it falls in a heap, and the ground has it. (Kept up on its hands it hung there.)"""
    d = k.clips["dead"]
    heap = d["keys"][-1]
    b = (heap["pose"]["body"] + [0] * 6)[:6]
    d["keys"] = [dict(q, t=r(q["t"] * .7, 3)) for q in d["keys"]] + [dict(heap, pose=dict(heap["pose"], body=b[:4] + [r(b[4] - deep), b[5]]))]
    d["cycle_s"] = cycle
    k.sinks = True


def hover(k, h=2.0, bob=1.0, still=("dead", "rest")):
    """Lifts a legless body off the ground and lets it drift."""
    k.hovers = True
    for n, c in k.clips.items():
        if n in still:
            continue
        for q in (c["keys"] if "keys" in c else [c]):
            p = q.setdefault("pose", {})
            b = list(p.get("body", [0, 0, 0]))
            b += [0] * (6 - len(b))
            b[4] = r(b[4] + h)
            p["body"] = b
        if "osc" in c:
            c["osc"] = [o for o in c["osc"] if not (o.get("bone") == "body" and o["ch"] == "y")] + [{"bone": "body", "ch": "y", "amp": bob, "at": .2}]


def spin(k, bone, turns=1, clips=("stand", "walk", "run", "feed", "rest")):
    """A bone that goes round and round while a looping clip plays."""
    for n in clips:
        c = k.clips.get(n)
        if not c or c.get("once"):
            continue
        ks = c.setdefault("keys", [{"t": i / 8} for i in range(9)])
        for i, q in enumerate(ks):
            q.setdefault("pose", {})[bone] = [0, r(360 * turns * i / 8), 0]
    k.unsettled = True


# ------------------------------------------------------------------ serpents

def serpent(k, L, front, back, girth, flat=.88, c=.42, mat="skin", tip=.12):
    """A body of `front` neck joints and `back` tail joints, each L long, lying straight; girth(t) its half width from
    t = -1 (tail tip) to 1 (where the head sits)."""
    zf, zb = L * (front + .5), -L * (back + .5)
    rad = lambda z: girth(z / (zf if z > 0 else -zb))                 # noqa: E731
    k.bone("body", [0, rad(0) * flat, 0])
    k.chain = ["body"]
    for i in range(front):
        z = L * (i + .5)
        k.bone("neck%d" % (i + 1), [0, rad(z) * flat, z], k.chain[-1])
        k.chain.append("neck%d" % (i + 1))
    k.fore = k.chain[1:]
    k.bone("head", [0, rad(zf) * flat, zf], k.fore[-1])
    k.aft = []
    for i in range(back):
        z = -L * (i + .5)
        k.bone("tail%d" % i, [0, rad(z) * flat, z], k.aft[-1] if k.aft else "body")
        k.aft.append("tail%d" % i)
    rings = []
    for i in range(back, 0, -1):
        for f in ((.75, .25) if i > 1 else (1.0, .5)):
            z = -L * (i - .5 + f)
            w = rad(z)
            rings.append((z, 0, w * flat, w, w * flat, {"bone": "tail%d" % (i - 1)}))
    w = rad(0)
    rings.append((0, 0, w * flat, w, w * flat, {"bone": "body"}))
    for i in range(front):
        for f in (.25, .75):
            z = L * (i + .5 + f)
            w = rad(z)
            rings.append((z, 0, w * flat, w, w * flat, {"bone": "neck%d" % (i + 1)}))
    rings.append((zf + L * .1, 0, rad(zf) * flat, rad(zf) * .96, rad(zf) * flat * .96, {"bone": "head"}))
    k.along("trunk", mat, "body", rings, c=rad(0) * c)
    k.geo = dict(L=L, rad=rad, zf=zf, zb=zb, flat=flat, hy=rad(zf) * flat, hz=zf, u=rad(0) / 2.2)
    k.u = k.geo["u"]
    k.life = {"body": "body", "head": "head", "look": [[k.fore[-1], .3, .3, 10], ["head", .5, .4, 0]], "tail": k.aft[:4]}
    return k


def serpent_clips(k, lift=(-40, -34, 10, 26), level=36, swim=False, attacks=("lunge", "lash"), stride=1.4, roar=34, wave=17):
    """Reared front, a long lazy S behind. `lift` pitches each neck joint; `level` brings the head back to the horizon."""
    chain = k.chain
    u = k.u
    order = list(reversed(k.fore)) + ["body"] + k.aft
    rear = {n: [lift[i] if i < len(lift) else 0, 0, 0] for i, n in enumerate(k.fore)}
    rear["head"] = [level, 0, 0]
    s_curve = {n: [0, r(26 * math.cos(i * 1.15)), 0] for i, n in enumerate(k.aft)}
    base = mix(rear, s_curve)
    ripple = lambda a, lag=.13, kk=1: [{"bone": n, "ch": "ry", "amp": r(a * (.55 if n in k.fore else 1.0)), "k": kk, "at": r(i * lag, 3)} for i, n in enumerate(order)]   # noqa: E731
    k.loop("stand", base, [{"bone": k.fore[0], "ch": "ry", "amp": 7}, {"bone": k.fore[-1], "ch": "ry", "amp": -6, "at": .1}, {"bone": "head", "ch": "ry", "amp": 5, "at": .3}, {"bone": k.fore[0], "ch": "rx", "amp": 3, "k": 2, "at": .2}, {"bone": "jaw", "ch": "rx", "amp": 2, "k": 2}] + ripple(3), 5.0)
    low = mix({n: [r((lift[i] if i < len(lift) else 0) * .55), 0, 0] for i, n in enumerate(k.fore)}, {"head": [r(level * .55), 0, 0]})
    k.loop("walk", low, ripple(wave), 1.4, stride=stride)
    k.loop("run", mix(low, {k.fore[0]: [8, 0, 0]}), ripple(wave * 1.25), .9, stride=stride * 1.5)
    up = mix(base, {k.fore[0]: [-14, 0, 0], k.fore[-1]: [-8, 0, 0], "head": [12, 0, 0], "jaw": [6, 0, 0]})
    k.once("notice", [(0, base), (.3, up), (.55, mix(up, {"head": [-14, 0, 0], "jaw": [roar, 0, 0]})), (.82, mix(up, {"head": [-14, 10, 0], "jaw": [roar, 0, 0]})), (1, base)], 1.2)
    n0, nz = k.fore[0], k.fore[-1]
    lunge_w = mix(base, {n0: [-20, 0, 0], k.fore[1]: [-22, 0, 0], nz: [22, 0, 0], "head": [18, 0, 0], "jaw": [roar, 0, 0], "body": [0, 0, 0, 0, 0, -2.5 * u]})
    lunge_h = mix({n: [r(-10 + 12 * i / len(k.fore)), 0, 0] for i, n in enumerate(k.fore)}, {"head": [6, 0, 0], "jaw": [10, 0, 0], "body": [0, 0, 0, 0, 0, 4 * u]}, s_curve)
    lash_w = mix(base, {n: [0, 24, 0] for n in k.fore}, {n: [0, 20, 0] for n in k.aft}, {"head": [0, -40, 0], "jaw": [18, 0, 0]})
    lash_h = mix(low, {n: [0, -26, 0] for n in k.fore}, {n: [0, -30, 0] for n in k.aft}, {"head": [0, 50, 0], "jaw": [26, 0, 0]})
    # the same lash for one that stands tall out of the water: drawn up and over to the side, and it falls slanting
    fall_w = mix({n: [(-58, -26, -4, 4, 14)[min(i, 4)], 8 if i else 0, 0] for i, n in enumerate(k.fore)}, s_curve, {n: [0, 8, 0] for n in k.aft}, {"head": [56, -14, 0], "jaw": [26, 0, 0], "body": [0, 0, 0, 0, 0, -2 * u]})
    spew_w = mix(base, {n0: [-16, 0, 0], nz: [-16, 0, 0], "head": [34, 0, 0], "jaw": [4, 0, 0]})
    spew_h = mix(base, {n0: [18, 0, 0], nz: [10, 0, 0], "head": [-16, 0, 0], "jaw": [roar * 1.2, 0, 0]})
    pairs = {"lunge": (lunge_w, lunge_h, .6, .32), "lash": (lash_w, lash_h, .7, .4), "fall": (fall_w, lash_h, .7, .4), "spew": (spew_w, spew_h, .9, .55)}
    for i, a in enumerate(attacks):
        w, h, rs, ss = pairs[a]
        k.attack(i + 1, w, None, h, None, rs, ss)
    k.once("hurt", [(0, base), (.35, mix(base, {n0: [10, 22, 8], nz: [0, -26, 0], "head": [-12, 20, 16], "jaw": [26, 0, 0]})), (1, base)], .34)
    limp = mix({n: [0, r(30 * math.cos(i * 1.7 + .6)), 0] for i, n in enumerate(order)}, {"body": [0, 0, 180]}, {"jaw": [26, 0, 0]})
    k.once("dead", [(0, base), (.3, mix(base, {n0: [-20, 20, 30], "head": [-30, 0, 0], "jaw": [40, 0, 0]})), (.55, {"body": [0, 0, 90, 0, 1.5 * u, 0], "jaw": [34, 0, 0]}, None, 1), (.85, limp, None, 1), (1, mix(limp, {"head": [0, 8, 0]}), None, 1)], 1.1)
    k.long = True
    turn = 312.0 / max(1, len(k.aft))
    k.loop("rest", mix({n: [0, r(turn), 0] for n in k.aft}, {n: [0, r(-160 / len(k.fore)), 0] for n in k.fore}), [{"bone": n0, "ch": "rx", "amp": .8}, {"bone": "head", "ch": "ry", "amp": 1.5}], 6.0)
    k.loop("feed", mix(low, {n0: [30, 0, 0], nz: [10, 0, 0], "head": [4, 0, 0], "jaw": [16, 0, 0]}, s_curve), [{"bone": "head", "ch": "rx", "amp": 6, "k": 3}, {"bone": "jaw", "ch": "rx", "amp": 12, "k": 3}, {"bone": nz, "ch": "ry", "amp": 9}], 2.6)
    return k


# ------------------------------------------------------------------ many arms

def tentacle(k, name, at, heading, n, L, w0, w1, mat, rise=0.0, curl=None, flat=1.0, root="body"):
    """An arm of n joints from `at`, going out along `heading` (degrees from forward toward its left), thick to thin."""
    a = math.radians(heading)
    dx, dz = math.sin(a), math.cos(a)
    pts, bones, prev = [], [], root
    for j in range(n):
        p = [at[0] + dx * L * j, at[1] + rise * j, at[2] + dz * L * j]
        k.bone("%s_%d" % (name, j), p, prev)
        prev = "%s_%d" % (name, j)
        t = j / n
        pts.append(p + [r(lerp(w0, w1, t)), r(lerp(w0, w1, t) * flat)])
        bones.append(prev)
        q = [at[0] + dx * L * (j + .5), at[1] + rise * (j + .5), at[2] + dz * L * (j + .5)]
        t = (j + .5) / n
        pts.append(q + [r(lerp(w0, w1, t)), r(lerp(w0, w1, t) * flat)])
        bones.append(prev)
    pts.append([at[0] + dx * L * n, at[1] + rise * n, at[2] + dz * L * n, .06, .06])
    bones.append(prev)
    k.tube(name, mat, None, pts, bones=bones, mirror=False)
    if not hasattr(k, "arms_"):
        k.arms_ = {}
    k.arms_[name] = (heading, n)
    return pts


def lift_arm(k, name, degs):
    """A pose that raises an arm: one angle a joint, up is plus."""
    h, n = k.arms_[name]
    a = math.radians(h)
    return {"%s_%d" % (name, j): [r(-d * math.cos(a), 1), 0, r(d * math.sin(a), 1)] for j, d in enumerate(degs[:n])}


def arms_clips(k, up=(34, 20, -30, -40), attacks=((0, 1), "all"), base=None, sink=0.0, walk=1.0, roar=30, dead_drop=None, wave=9):
    """Clips for a body carried on or crowned with arms: they coil and uncoil in turn, rear and come down."""
    names = list(k.arms_)
    u = k.u
    base = base or {}
    hold = mix(base, *[lift_arm(k, n, up) for n in names])

    def writhe(a, kk=1):
        out = []
        for i, n in enumerate(names):
            h, c = k.arms_[n]
            q = math.radians(h)
            for j in range(c):
                at = r(i / len(names) + j * .13, 3)
                out += [{"bone": "%s_%d" % (n, j), "ch": "ry", "amp": r(a, 1), "k": kk, "at": at}, {"bone": "%s_%d" % (n, j), "ch": "rx" if abs(math.cos(q)) > .7 else "rz", "amp": r(a * .8 * (1 if (math.cos(q) if abs(math.cos(q)) > .7 else math.sin(q)) > 0 else -1), 1), "k": kk, "at": r(at + .25, 3)}]
        return out
    jaw = "jaw" in [b["name"] for b in k.bones]
    J = (lambda d: {"jaw": [d, 0, 0]}) if jaw else (lambda d: {})    # noqa: E731
    k.loop("stand", hold, writhe(wave * .7) + [{"bone": "body", "ch": "y", "amp": r(.3 * u), "k": 2}], 4.4)
    k.loop("walk", mix(hold, {"body": [6, 0, 0]}), writhe(wave * 1.5) + [{"bone": "body", "ch": "y", "amp": r(.5 * u), "k": 2}, {"bone": "body", "ch": "rz", "amp": 3}], 1.6, stride=walk)
    k.loop("run", mix(hold, {"body": [12, 0, 0]}), writhe(wave * 2.0) + [{"bone": "body", "ch": "y", "amp": r(.7 * u), "k": 2}, {"bone": "body", "ch": "rz", "amp": 4}], 1.0, stride=walk * 1.5)
    high = mix(hold, *[lift_arm(k, n, (26, 14, 10, 0)) for n in names], J(roar))
    k.once("notice", [(0, hold), (.45, high), (.8, mix(high, {"body": [0, 8, 0]})), (1, hold)], 1.1)
    for i, a in enumerate(attacks):
        who = names if a == "all" else [names[q] for q in a]
        w = mix(hold, *([lift_arm(k, n, (62, 22, 16, 20)) for n in who] + [J(roar * .7), {"body": [-8, 0, 0, 0, 0, -1.2 * u]}]))
        h = mix(hold, *([lift_arm(k, n, (-up[0] + 1, -up[1] + 5, -up[2] + 4, -up[3])) for n in who] + [J(roar), {"body": [5, 0, 0, 0, 0, 2.0 * u]}]))
        k.attack(i + 1, w, None, h, None, .7, .36)
    k.once("hurt", [(0, hold), (.35, mix(hold, *[lift_arm(k, n, (-14, 24, 30, 30)) for n in names], J(20), {"body": [-10, 8, 6, 0, r(-.6 * u), r(-1.0 * u)]})), (1, hold)], .34)
    flat = mix(*[lift_arm(k, n, (dead_drop or (-4, -2, 0, 0))) for n in names], J(14), {"body": [0, 10, 0, 0, r(-sink), 0]})
    k.once("dead", [(0, hold), (.3, high), (.85, flat, None, 1), (1, flat, None, 1)], 1.0)
    curl = mix(base, *[lift_arm(k, n, (18, -26, -44, -56)) for n in names], {"body": [0, 0, 0, 0, r(-sink * .5), 0]})
    k.loop("rest", curl, writhe(wave * .15), 6.0)
    k.loop("feed", mix(hold, *[lift_arm(k, n, (10, 40, 50, 40)) for n in names[:4]], J(roar * .5)), writhe(wave) + ([{"bone": "jaw", "ch": "rx", "amp": 12, "k": 4}] if jaw else []), 2.4)
    return k


# ------------------------------------------------------------------ fliers and other small or simple bodies

def plain_clips(k, H=0.0, wings=(), fold=None, beat=(30, 6), dart=6.0, spin_dead=150, legs=False, extra=None, drop=None, roar=24, lean=16, walk=1.6):
    """Twelve clips for a body that is mostly one piece, `H` voxels off the ground on its wings or on nothing: it bobs,
    tilts the way it goes, draws back and darts. `wings` bones beat in every clip but rest and dead."""
    u = k.u
    names = [b["name"] for b in k.bones]
    jaw = {"jaw": [roar, 0, 0]} if "jaw" in names else {}
    amp, kk = beat

    def flap(n=1.0):
        out = []
        for i, w in enumerate(wings):
            out += [{"bone": w + "_l", "ch": "rz", "amp": r(amp * n), "k": kk, "at": .08 * i}, {"bone": w + "_r", "ch": "rz", "amp": r(-amp * n), "k": kk, "at": .08 * i}]
        return out + list(extra or [])
    drift = [{"bone": "body", "ch": "y", "amp": r(.8 * u), "k": 1}, {"bone": "body", "ch": "x", "amp": r(.7 * u), "at": .3}, {"bone": "body", "ch": "rz", "amp": 3, "at": .1}] if H else [{"bone": "body", "ch": "y", "amp": r(.18 * u), "k": 2}]
    legs_of = lambda st, du, li: {"legs": {"duty": du, "lift": li, "tuck": 20, "contact": k.gait}, "stride": st} if legs else {"stride": st}   # noqa: E731
    k.loop("stand", {}, drift + flap() + [{"bone": "head", "ch": "ry", "amp": 9, "at": .4}] * ("head" in names), 2.4)
    k.loop("walk", {"body": [lean * .6, 0, 0]}, drift + flap(), 1.6, **legs_of(walk, .6, 1.0 * u))
    k.loop("run", {"body": [lean, 0, 0]}, drift + flap(1.2), 1.0, **legs_of(walk * 1.7, .5, 1.4 * u))
    k.once("notice", [(0, {}), (.35, {"body": [-16, 0, 0, 0, 1.5 * u, 0]}), (.6, mix({"body": [6, 0, 0, 0, .6 * u, 0]}, jaw)), (1, {})], .9)
    w1, h1 = mix({"body": [-26, 0, 0, 0, 1.6 * u, -dart * .5]}, {"jaw": [roar * .8, 0, 0]} if jaw else {}), mix({"body": [22, 0, 0, 0, -1.4 * u, dart]}, {"jaw": [4, 0, 0]} if jaw else {})
    w2, h2 = {"body": [6, -40, 14, 0, .8 * u, -dart * .3]}, mix({"body": [4, 46, -12, 0, -.4 * u, dart * .6]}, jaw)
    if legs:                                              # on six legs it rocks, it does not rear
        w1, h1 = [{n: ([r(v[0] * .4)] + v[1:4] + [r(v[4] * .5), r(v[5] * .5)] if n == "body" else v) for n, v in q.items()} for q in (w1, h1)]
    k.attack(1, w1, None, h1, None, .55, .3)
    k.attack(2, w2, None, h2, None, .6, .34)
    k.once("hurt", [(0, {}), (.35, {"body": [-18, 22, 18, 0, -1.0 * u, -1.6 * u]}), (1, {})], .3)
    d = drop if drop is not None else -H
    limp = mix(fold or {}, {"body": [0, 20, spin_dead, 0, r(d), 0]})
    k.once("dead", [(0, {}), (.4, {"body": [-30, 60, 60, 0, r(d * .55), 0]}), (.8, limp, None, 1), (1, limp, None, 1)], .8)
    k.loop("rest", mix(fold or {}, {"body": [0, 0, 0, 0, r(-H), 0]}), [{"bone": "body", "ch": "rx", "amp": .8}], 5.0)
    k.loop("feed", mix({"body": [18 if not legs else 5, 0, 0, 0, r(-H * .7), 0]}, {"head": [16 if not legs else 4, 0, 0]} if "head" in names else {}), flap(.6) + [{"bone": "head", "ch": "rx", "amp": 8, "k": 4}] * ("head" in names), 1.8)
    return k


def crawler(k, pairs, hip_y, reach, knee, w, mat="leg", foot_y=.2, root="body"):
    """Jointed legs, `pairs` a side: [(z at the hip, heading degrees from forward, scale)]. Sets the tripod gait."""
    k.gait = {}
    for i, (z, h, s) in enumerate(pairs):
        a = math.radians(h)
        dx, dz = math.sin(a), math.cos(a)
        n = "l%s_l" % "abcd"[i]
        x0 = w * 2.4
        j = [[x0, hip_y, z], [x0 + dx * reach * .30 * s, hip_y + knee * s, z + dz * reach * .30 * s], [x0 + dx * reach * .66 * s, hip_y * 1.0, z + dz * reach * .66 * s], [x0 + dx * reach * .97 * s, foot_y, z + dz * reach * .97 * s], [x0 + dx * reach * s, 0, z + dz * reach * s]]
        k.leg(n, root, j, [16, -44, -22], .05, axis=[r(-dz, 2), 0, r(dx, 2)])
        mid = lambda p, q, t: [lerp(p[c], q[c], t) for c in range(3)]       # noqa: E731
        k.tube(n, mat, None, [j[0] + [w, w * 1.15], mid(j[0], j[1], .5) + [w * 1.4, w * 1.6], j[1] + [w * 1.05, w * 1.15], mid(j[1], j[2], .55) + [w * 1.0, w * 1.15], j[2] + [w * .7, w * .8], j[3] + [w * .22, w * .22]],
               bones=[n + "0", n + "0", n + "1", n + "1", n + "2", n + "3"])
        k.gait[n] = (i % 2) * .5
        k.gait[n[:-1] + "r"] = ((i + 1) % 2) * .5


# ------------------------------------------------------------------ men of stone

def blockman(k, block, joint, head=True, seed=7, rough=.16):
    """Turns a biped into one built of blocks: a slab to every bone, something else showing at the joints."""
    import random
    rng = random.Random(seed)
    g, u = k.geo, k.u
    k.parts = []
    J = lambda v: v * (1 + rng.uniform(-rough, rough))                     # noqa: E731
    T = lambda d: [r(rng.uniform(-d, d)) for _ in range(3)]                # noqa: E731
    sy, hip, wy = g["sy"], g["hip"], g["waist_y"]
    k.block("chestblock", block, "chest", [0, lerp(wy, sy, .66), g["fs"] * .7], (g["cw"] * 1.32, g["cd"] * 1.24, (sy - wy) * .46), dir=-90, c=g["cw"] * .4, taper=.80)
    k.block("bellyblock", block, "spine", [0, wy - .1 * u, .1], (g["ww"] * 1.18, g["wd"] * 1.12, (sy - wy) * .20), dir=-90, c=g["ww"] * .3)
    k.block("hipblock", block, "body", [0, hip + .2 * u, 0], (g["pw"] * 1.18, g["pd"] * 1.14, 1.25 * u), dir=-90, c=g["pw"] * .3, taper=.86)
    k.block("core", joint, "spine", [0, wy + 1.1 * u, .1], (g["ww"] * .82, g["wd"] * .8, 1.9 * u), dir=-90, c=g["ww"] * .3)
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    ua, fa, hs = g["ua"], g["fa"], g["hand_s"]
    k.block("pauldron_l", block, "chest", [ax + .15 * u, ay + ua * .55, az], (ua * 1.5, ua * 1.5, ua * 1.0), dir=-90, rot=[0, 0, -16], c=ua * .5, taper=1.15)
    k.block("armjoint_l", joint, "upper_arm_l", [ax + .1 * u, ay - ua * .4, az], (ua * .8, ua * .8, ua * .9), dir=-90, c=ua * .3)
    k.block("upper_l", block, "upper_arm_l", [lerp(ax, ex, .55), lerp(ay, ey, .60), lerp(az, ez, .6)], (J(ua * 1.02), J(ua * 1.06), abs(ay - ey) * .30), dir=-90, rot=T(5), c=ua * .35)
    k.block("elbow_l", joint, "lower_arm_l", [ex, ey, ez], (fa * .72, fa * .72, fa * .72), c=fa * .3)
    k.block("fore_l", block, "lower_arm_l", [lerp(ex, wx, .55), lerp(ey, wyy, .52), lerp(ez, wz, .5)], (J(fa * 1.28), J(fa * 1.36), abs(ey - wyy) * .38), dir=-90, rot=T(4), c=fa * .4, taper=1.12)
    k.block("wristjoint_l", joint, "hand_l", [wx, wyy + .1 * hs, wz], (fa * .62, fa * .62, fa * .8), dir=-90, c=fa * .2)
    k.block("fist_l", block, "hand_l", [wx, wyy - 1.1 * hs, wz + .05], (hs * .95, hs * 1.1, hs * 1.05), dir=-90, rot=T(4), c=hs * .3)
    for i in range(3):
        k.block("knuckle%d_l" % i, block, "hand_l", [wx - .1 * hs, wyy - 2.0 * hs, wz + (i - 1) * .7 * hs], (hs * .62, hs * .30, hs * .42), dir=-90, c=hs * .1)
    J0, J1, J2 = k.joints[0], k.joints[1], k.joints[2]
    th = g["th"]
    k.block("thigh_l", block, "leg_l0", [lerp(J0[0], J1[0], .5), lerp(J0[1], J1[1], .44), lerp(J0[2], J1[2], .5)], (J(th * 1.42), J(th * 1.5), abs(J0[1] - J1[1]) * .42), dir=-90, rot=T(3), c=th * .5, taper=.86)
    k.block("knee_l", joint, "leg_l1", [J1[0], J1[1], J1[2]], (th * .9, th * .9, th * .9), c=th * .35)
    k.block("shin_l", block, "leg_l1", [lerp(J1[0], J2[0], .55), lerp(J1[1], J2[1], .52), lerp(J1[2], J2[2], .5)], (J(th * 1.25), J(th * 1.36), abs(J1[1] - J2[1]) * .42), dir=-90, rot=T(3), c=th * .4, taper=1.12)
    fx, fw, fl, fh = g["foot"]
    k.block("stone_foot_l", block, k.foot_bone, [fx, fh * 1.05, fl * .18], (fw * 1.25, fh * 1.05, fl * .92), c=fh * .4, taper=.92)
    k.block("neckjoint", joint, "neck", [0, lerp(sy, g["hy"], .35), lerp(g["fs"], g["hz"], .5)], (g["hw"] * .7, g["hd"] * .7, abs(g["hy"] - sy) * .42), dir=-90, c=g["hw"] * .25)
    if head:
        k.block("headblock", block, "head", [0, g["hy"], g["hz"]], (g["hw"] * 1.12, g["hd"] * 1.1, g["hh"] * .92), dir=-90, c=g["hw"] * .35, taper=.84)
        k.block("jawblock", block, "jaw", [0, g["hy"] - g["hh"] * .82, g["hz"] + g["hd"] * .22], (g["hw"] * .92, g["hd"] * .98, g["hh"] * .24), dir=-90, c=g["hw"] * .2, taper=.8)
    return k
