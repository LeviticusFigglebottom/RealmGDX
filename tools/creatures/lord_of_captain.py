"""The captain of the bandits: a big worn-out man in a dead lord's coat, who leans on a great falchion because his left knee is
bad. `Man` poses him, and the gaoler too: it is told where the fists are and what they hold, and finds the arms and the cloth."""
import copy

import falls
from lord_kit import *                                              # noqa: F401,F403
from lord_of_founder import _Mason, eulers, thin, turned, unit
from monsters_lords import end_of, leaves

SPECIES = {}
_END = {}
BLADE = 19.2                                                          # from the middle of his fist to the point
H = 32.0


# ------------------------------------------------------------------ the poser

class Man(_Mason):
    """A moment: t, pose (the trunk), feet, and the two fists:
    ("at", place, along, knuckles[, shut]) in the world, voxels; ("on", bone, place, along, knuckles[, shut]) as the body stands at rest, and goes with that bone;
    ("cane", place, point, knuckles) the thing in it stands with its point there; ("haft", s[, shut]) the left one, on what the right one holds, s along it.
    thing = "held" or ("lies", place, along, up). poleR, poleL: where the elbows go. arcR, arcL, arcT: how far a way is bent."""
    THING = "sword"

    def __init__(self, k):
        super().__init__(k)
        self.G = {s: np.array(k.geo["grip"], float) * [1 if s == "l" else -1, 1, 1] for s in "lr"}

    def told(self, side, m, W, held):
        """Grip, frame, shut."""
        fr = lambda d, e: (lambda d, e: np.stack([np.cross(-e, d), -e, d], 1))(unit(d), unit(np.array(e, float) - unit(d) * (np.array(e, float) @ unit(d))))      # noqa: E731
        if m[0] == "haft":
            return held[1] + held[0][:, 2] * m[1], held[0], m[2] if len(m) > 2 else 1.0
        if m[0] == "cane":
            return np.array(m[1], float), fr(np.array(m[2], float) - np.array(m[1], float), m[3]), 1.0
        if m[0] == "on":
            R, o = W[m[1]]
            return o + R @ (np.array(m[2], float) - self.at[m[1]]), R @ fr(m[3], m[4]), m[5] if len(m) > 5 else 1.0
        return np.array(m[1], float), fr(m[2], m[3]), m[4] if len(m) > 4 else 1.0

    def way(self, side, a, b, u, W, held):
        key = side.upper()
        ma, mb = a[key], b[key]
        if ma[0] == mb[0] == "cane":
            return self.told(side, ("cane", lerp(np.array(ma[1], float), np.array(mb[1], float), u), lerp(np.array(ma[2], float), np.array(mb[2], float), u), lerp(np.array(ma[3], float), np.array(mb[3], float), u)), W, held)
        if ma[0] == mb[0] == "haft":
            return self.told(side, ("haft", lerp(ma[1], mb[1], u), lerp((list(ma) + [1])[2], (list(mb) + [1])[2], u)), W, held)
        ga, gb = self.told(side, ma, W, held), self.told(side, mb, W, held)
        if u <= 0 or u >= 1:
            return ga if u <= 0 else gb
        s = lerp(ga[2], gb[2], u)
        if ma[0] != mb[0]:
            s *= 1 - .5 * math.sin(math.pi * u)
        return ga[0] * (1 - u) + gb[0] * u + np.array(b.get("arc" + key, (0, 0, 0)), float) * math.sin(math.pi * u), falls.between(ga[1], gb[1], u), s

    def solve(self, a, b, u, near, tag, clip=None, ph=0.0):
        def blend(x, y, n):
            out = {}
            for c in sorted(set(x) | set(y)):
                p, q = ((list(z.get(c, [])) + [0] * n)[:n] for z in (x, y))
                out[c] = [lerp(i, j, u) for i, j in zip(p, q)]
            return out
        pose = blend(both(a["pose"]), both(b["pose"]), 6)
        feet = blend(a.get("feet", {}), b.get("feet", {}), 4)
        W = self.world(pose, feet, clip, ph)
        held, hands = None, {}
        for side in "rl":
            key = side.upper()
            g = self.way(side, a, b, u, W, held)
            pole = np.array(a.get("pole" + key, (.7, -.6, -.55)), float) * (1 - u) + np.array(b.get("pole" + key, (.7, -.6, -.55)), float) * u
            RU, RL, hand, Rc = self.clear_arm(side, W, g, pole, tag, u == 0 and a["t"] == 0, held)
            for n, X in (("upper_arm_", Rc.T @ RU), ("lower_arm_", RU.T @ RL), ("hand_", RL.T @ hand[0])):
                near[n + side] = pose[n + side] = eulers(X, near.get(n + side, [0, 0, 0]))
            pose.update(fist(side, g[2]))
            hands[side] = hand
            if side == "r":
                held = (hand[0], hand[1] + hand[0] @ (self.G["r"] - self.at["hand_r"]))
        ta, tb = a.get("thing", "held"), b.get("thing", "held")
        if ta != "held" or tb != "held":
            def lies(q):
                if q == "held":
                    return held
                z, y = unit(q[2]), np.array(q[3], float)
                y = unit(y - z * (y @ z))
                return np.stack([np.cross(y, z), y, z], 1), np.array(q[1], float)
            A, B = lies(ta), lies(tb)
            R = falls.between(A[0], B[0], u) if 0 < u < 1 else (A if u <= 0 else B)[0]
            o = A[1] * (1 - u) + B[1] * u + np.array(b.get("arcT", (0, 0, 0)), float) * math.sin(math.pi * u)
            Rp, op = hands["r"]
            e = near[self.THING] = eulers(Rp.T @ R, near.get(self.THING, [0, 0, 0]))
            pose[self.THING] = list(e) + list(Rp.T @ (o - op) - (self.at[self.THING] - self.at["hand_r"]))
            held = (R, o)
        else:
            near[self.THING] = pose[self.THING] = [0, 0, 0]
        self.dress(a, b, u, near, pose, feet, clip, ph, hands, held)
        return {n: [r(x, 2) for x in (v if len(v) < 6 or any(abs(x) > .004 for x in v[3:]) else v[:3])] for n, v in pose.items()}, {n: [r(x, 2) for x in v] for n, v in feet.items()}

    BUTT, CUFF = 0.0, 1.45                                             # how far the thing goes on behind his right fist; how thick a sleeve is

    def clear_arm(self, side, W, g, pole, tag, firm, held):
        """An arm whose sleeve keeps off the butt of what the fists hold: the elbow swings round until it does, and no further."""
        was, n, best = self.bent.get(side), len(self.bad), None
        m = np.array([1.0 if side == "l" else -1.0, 1, 1])
        Rc, oc = W["chest"]
        S, E, Wr = (np.array(self.k.geo[q], float) * m for q in ("shoulder", "elbow", "wrist"))
        sh = Rc @ (S - self.at["chest"]) + oc
        for deg in [0] + [d * i for i in range(6, 91, 6) for d in (1, -1)]:
            T = Rc.T @ pm.rot_axis(unit(g[0] - sh), math.radians(deg)) @ Rc
            if was is None:
                self.bent.pop(side, None)
            else:
                self.bent[side] = T @ was
            del self.bad[n:]
            p = m * (T @ (m * pole))
            got = self.arm(side, W, g[0], g[1], p, tag, firm)
            wr = got[2][1]
            R, o = held or (got[2][0], wr + got[2][0] @ (self.G["r"] - self.at["hand_r"]))
            e = sh + got[0] @ (E - S)
            f = (wr - e) * .74
            gap = min(np.linalg.norm(q - e - f * max(0.0, min(1.0, (q - e) @ f / (f @ f)))) for q in (o - R[:, 2] * self.BUTT, o - R[:, 2] * self.BUTT * .76)) - self.CUFF
            if not self.BUTT or gap > .04:
                return got
            if best is None or gap > best[0] + .02:
                best = (gap, got, self.bent[side], self.bad[n:])
        self.bent[side], self.bad[n:] = best[2], best[3]
        return best[1]

    def dress(self, a, b, u, near, pose, feet, clip, ph, hands, held):
        pass

    def hold(self, m, clip):
        return {}

    def off(self, a, m, b, clip):
        six = lambda v: (list(v) + [0] * 6)[:6]                        # noqa: E731
        p = {n: [(x + y) / 2 for x, y in zip(six(a["pose"].get(n, [])), six(b["pose"].get(n, [])))] for n in sorted(set(a["pose"]) | set(b["pose"]))}
        f = {n: [(x + y) / 2 for x, y in zip(a["feet"].get(n, [0] * 4), b["feet"].get(n, [0] * 4))] for n in sorted(set(a["feet"]) | set(b["feet"]))}
        X, Y = self.world(p, f, clip, m["t"]), self.world(m["pose"], m["feet"], clip, m["t"])
        return max(float(np.linalg.norm(X[n][0] @ np.array(q, float) + X[n][1] - Y[n][0] @ np.array(q, float) - Y[n][1])) for n, q in (("lower_arm_l", (0, 0, 0)), ("lower_arm_r", (0, 0, 0)), ("hand_l", (0, -2, 0)), ("hand_r", (0, -2, 0)), (self.THING, (0, 0, 14))))


class Captain(Man):
    BUTT = 4.2

    def dress(self, a, b, u, near, pose, feet, clip, ph, hands, held):
        """The skirts of the coat hang down; a leg pushes them out, the floor carries what is too long, and his left hand can hold a wing of it."""
        W = self.world(pose, feet, clip, ph)
        Rb, ob = W["body"]
        down = Rb.T @ np.array([0, -1.0, 0])
        base = math.degrees(math.atan2(-down[2], -down[1])) if -down[1] > .3 else (0.0)
        side_ = math.degrees(math.atan2(down[0], max(.3, -down[1])))
        seat = lerp(a.get("seat", 0), b.get("seat", 0), u)
        wing = lerp(a.get("wing", 0), b.get("wing", 0), u)
        blow = lerp(np.array(a.get("wind", (0, 0)), float), np.array(b.get("wind", (0, 0)), float), u)      # the cloth lags: (rx, rz)
        for s, sg in (("l", 1), ("r", -1)):
            knee, ank = (Rb.T @ (W["leg_%s%d" % (s, i)][1] - ob) + self.at["body"] for i in (1, 2))
            for c, d in (("f", 1), ("b", -1)):
                n0, n1 = "sway_%s0_%s" % (c, s), "sway_%s1_%s" % (c, s)
                q0, q1 = self.at[n0], self.at[n1]
                v = knee + np.array([0, 0, d * 2.0]) - q0
                push = math.degrees(math.atan2(-v[2], -v[1]))
                a0 = base + blow[0]
                a0 = min(a0, push) if d > 0 else max(a0, push)
                a0 = max(-104, min(100, a0))
                b0 = side_ + blow[1] + math.degrees(math.atan2(knee[0] - sg * self.k.geo["hx"] * 1.1, 9.0)) * .75
                b0 = max(-4, b0 * sg) * sg
                R0 = turned(a0, 0, b0)
                if s == "l" and wing > 0:
                    p = np.array([sg * 4.2, q0[1] - 10.5, d * 3.4]) - q0
                    to = Rb.T @ (hands["l"][1] + hands["l"][0] @ (self.G["l"] - self.at["hand_l"]) - ob) + self.at["body"] - q0
                    if d < 0:
                        to = to + np.array([-1.5, -3.5, -3.5])
                    R0 = falls.between(R0, falls.between(np.eye(3), self.turn(p, to), 1.0), wing)
                j = q0 + R0 @ (q1 - q0)
                v = R0.T @ (ank + np.array([0, 0, d * 2.0]) - j)
                a1 = math.degrees(math.atan2(-v[2], -v[1]))
                dn = R0.T @ down
                pl = math.degrees(math.atan2(-dn[2], -dn[1]))
                a1 = min(pl, a1) if d > 0 else max(pl, a1)
                a1 = max(-80, min(80, a1)) * (1 - wing if s == "l" else 1)
                L = self.k.geo["hem"] - q1[1]
                free, held_ = not (s == "l" and wing > .55), s == "l" and wing > 0
                for _ in range(90):
                    M1 = R0 @ turned(a1)
                    if min((ob + Rb @ (j + M1 @ np.array([x, y, d * z]) - self.at["body"]))[1] for x in (-2.2, 2.2) for y, z in ((L, 1.2), (L, -2.3), (L * .45, -3.2), (L * .45, .8))) > .2 or not free:
                        break
                    if held_ or (Rb @ M1)[1, 1] > .06:                          # not further than flat on the ground; then all of it is carried a little higher
                        a1 -= d * 3
                    else:
                        a0 -= d * 2
                        a1 += d * 2
                        R0 = turned(a0, 0, b0)
                        j = q0 + R0 @ (q1 - q0)
                e = eulers(R0, near.get(n0, [0, 0, 0]))
                near[n0] = pose[n0] = e
                pose[n1] = [max(-125, min(125, a1)), 0, 0]
                if d < 0:
                    pose["sway_b2_" + s] = [0, 0, 0]
                    if seat > 0:                                       # sat down on it: it falls to the ground behind the seat, breaks there, and fans out beside him
                        M1, F, j = R0 @ turned(a1), [], ob + Rb @ (q0 - self.at["body"])
                        q2 = self.at["sway_b2_" + s]
                        up1 = np.array([0, max(0.0, 2.7 - j[1]) * seat, 0])      # he lies on it: it is not pressed into the ground
                        j = j + up1
                        for ln, flat, low_ in ((q0[1] - q1[1], (sg * .30, -.90), 1.9), (q1[1] - q2[1], (sg * .75, -.62), 1.35), (3.4, (sg * .98, -.08), .7)):
                            fall = max(-.34, min(.94, (j[1] - low_) / ln))
                            h_ = unit((flat[0], 0, flat[1])) * math.sqrt(1 - fall * fall)
                            v_ = np.array([h_[0], -fall, h_[2]])
                            up_ = unit(np.array([0, 1.0, 0]) - v_ * v_[1])
                            F.append(np.stack([np.cross(-v_, -up_), -v_, -up_], 1))
                            j = j + v_ * ln
                        X0 = falls.between(R0, Rb.T @ F[0], seat)
                        X1 = falls.between(M1, Rb.T @ F[1], seat)
                        X2 = falls.between(M1, Rb.T @ F[2], seat)
                        for n_, X in ((n0, X0), (n1, X0.T @ X1), ("sway_b2_" + s, X1.T @ X2)):
                            near[n_] = pose[n_] = eulers(X, near.get(n_, [0, 0, 0]))
                        pose[n0] = list(pose[n0]) + list(Rb.T @ up1)

        shut = lerp(a.get("shut", 0), b.get("shut", 0), u)
        for s, sg in (("l", 1), ("r", -1)):
            pose["flap0_" + s] = [0, r(-sg * 176 * shut, 2), 0]
        inh = lerp(a.get("bolt", 0), b.get("bolt", 0), u)                # torn off, it lies in his right hand
        pose["bolt"] = [0, 0, 0]
        if inh > 0:
            Rc, oc = W["chest"]
            Rh, wr = hands["r"]
            to = Rh @ turned(-90, 0, 0)
            Q = falls.between(Rc, to, inh) if inh < 1 else to
            mid = np.array(self.k.geo["bolt"], float) - self.at["bolt"]
            o0 = oc + Rc @ (self.at["bolt"] - self.at["chest"])
            o1 = wr + Rh @ (self.G["r"] - self.at["hand_r"]) - to @ mid
            e = near["bolt"] = eulers(Rc.T @ Q, near.get("bolt", [0, 0, 0]))
            pose["bolt"] = list(e) + list(Rc.T @ (lerp(o0, o1, inh) - oc) - (self.at["bolt"] - self.at["chest"]))

    @staticmethod
    def turn(p, q):
        """The shortest turn that brings p to look along q."""
        p, q = unit(p), unit(q)
        x = np.cross(p, q)
        n = np.linalg.norm(x)
        return np.eye(3) if n < 1e-5 else pm.rot_axis(x / n, math.atan2(n, p @ q))


# ------------------------------------------------------------------ the body

def boss_bandit_captain():
    k = Kit("boss_bandit_captain", "The captain of the band: a big, heavy-shouldered fighter past the good years, one ear gone and the left knee in an iron splint, in the court coat of a lord who was shot in it. It is too long and trails, and its cuffs are turned back twice. A great falchion serves as a walking stick until it is wanted.", .22, .905)
    biped(k, H=H, hip=.465, sh=4.72, shy=.778, fore=(.8, 2.0), chest=(3.8, 2.65), waist=(3.4, 2.6), hips=(3.2, 2.2), belly=(3.65, 2.85, .65), hipx=1.8, head=(1.84, 2.5, 2.08), neck_y=26.0, head_y=29.5, arm=.322, thick=1.02, splay=.5, hand=.86, round=.46, toes=0, fingers=4,
          trunk="shirt", sleeve="shirt", trouser="hose", foot_mat="boot", foot=(.95, 2.3, .62), arm_r=(1.0, .82, .86, .62), leg_r=(1.30, .98, .98, .76))
    std_mats(k, skin="#9a7258", deep="#664632", light="#b98f70", inner="#8d4f3e", hair="#46403a", hair_deep="#241f1b", hair_pale="#7d766c", eye="#5a4a30", lips="#74493a", shirt="#87795f", shirt_deep="#584d3b", shirt_pale="#a09376", coat="#462a29", coat_deep="#2a191a", coat_pale="#67483b",
             lining="#4b4d4a", lining_deep="#323534", gilt="#7d6538", gilt_deep="#4a3a22", gilt_pale="#a89058", hose="#3d3a35", hose_deep="#24221f", boot="#33261c", boot_deep="#1b140f", boot_pale="#5a4734", leather="#573d29", leather_deep="#33231a", steel="#6d6d69", steel_deep="#454542", edge="#a5a59c",
             iron="#4e4c49", iron_deep="#302e2c", rust="#6a4128", wrap="#2c221a", linen="#92866c", linen_deep="#5f553f", blood="#38120f", mud="#4a3b2a", scar="#b58a78", bolt="#3c3a38", cord="#241c15", tooth="#a8956c")
    cloth = dict(grain=.13, streak=3)
    for m, kd, f in (("coat", "cloth", cloth), ("lining", "cloth", cloth), ("shirt", "cloth", cloth), ("hose", "cloth", cloth), ("linen", "cloth", cloth), ("gilt", "metal", dict(grain=.12)), ("boot", "leather", {}), ("leather", "leather", {}), ("wrap", "leather", {}), ("steel", "metal", dict(grain=.12)), ("edge", "metal", dict(grain=.1)),
                     ("iron", "metal", dict(grain=.15)), ("bolt", "metal", dict(grain=.15)), ("cord", "leather", {}), ("hair", "hair", dict(grain=.2, streak=4)), ("scar", "matte", dict(grain=.06)), ("deep", "matte", {})):
        k.mat(m, kd, **f)
    one_hand(k, ["finger*", "palm_l", "thumb_l"])
    fingers_that_open(k, "l")
    fingers_that_open(k, "r")
    _head(k)
    _dress(k)
    _coat(k)
    _falchion(k)
    k.armed = False
    _worn(k)
    k.coats = {"lord": {}}
    k.look = {"rim": .32}
    k.extra.update(grand=True, impact="flesh", hot=["signature"])      # written whole, ends and all: stuffs.ease keeps out
    leaves(k, ["bolt*"], "bolt", k.geo["bolt"])
    k.life["points"]["weapon_l"] = {"bone": "hand_l", "at": [r(v) for v in k.geo["grip"]]}
    _clips(k)
    return k


SPECIES["boss_bandit_captain"] = boss_bandit_captain


def _head(k):
    """A broad face that has been hit often: a nose that went two ways, a split brow, one ear with a ring in it, and where the other was a hole and a ridge."""
    g = k.geo
    hy, hz, hw, hh, hd = [g[q] for q in ("hy", "hz", "hw", "hh", "hd")]
    fz = hz + hd
    Y = lambda f: hy + hh * f                                         # noqa: E731
    # one form: every ring says how far forward its front stands (of hd), how wide that front is and how wide the head is there (of hw)
    def ring(y, front, flat, wide, back=.90, b=None):
        z0, z1 = hz - hd * back, hz + hd * front
        return (Y(y), 0, (z0 + z1) / 2, hw * wide, (z1 - z0) / 2, dict({"c": r(hw * (wide - flat))}, **({"bone": b} if b else {})))
    # `side`: how far forward the corner to the temple stands. It hardly moves from the brow to the jaw: a socket is a dent in the front and no belt round the head
    def plane(y, front, side, wide, back=.90):
        return ring(y, front, wide - (front - side) * hd / hw, wide, back)
    k.mat("face", "matte", grain=.07, streak=1, edge=0, top=.03, under=.05)
    k.colors["face"] = "#9a7258"
    k.slices("skull", "face", "head", [ring(1.0, .46, .30, .62, .72), ring(.78, .76, .44, .88), ring(.44, .91, .53, .965), plane(.235, .985, .645, .985), plane(.15, .935, .645, .985), plane(.09, .815, .640, .985), plane(-.05, .81, .630, .985), plane(-.16, .895, .620, .98), plane(-.30, .895, .575, .96), plane(-.52, .915, .47, .90)], c=.5, caps=[True, False])
    k.slices("jaw", "face", "jaw", [plane(-.50, .91, .47, .90, .70), plane(-.62, .885, .42, .87, .62), plane(-.76, .93, .38, .78, .50), plane(-.90, .945, .36, .62, .36), ring(-1.02, .78, .20, .42, .20)], c=.5, caps=[False, True])
    # the ridge of the brow runs down into the nose; it was broken to the left, and set by nobody
    nz = lambda y, x, front, w, top: (Y(y), x, hz + hd * (front + .55) / 2, hw * w, hd * (front - .55) / 2, {"top": top, "c": r(hw * .045)})      # noqa: E731
    k.slices("nose", "face", "head", [nz(.30, 0, .955, .30, .60), nz(.20, 0, 1.01, .27, .55), nz(.09, .03, 1.03, .20, .50), nz(.0, .17, 1.15, .23, .46), nz(-.12, .07, 1.20, .25, .50), nz(-.215, -.05, 1.26, .31, .64), nz(-.28, -.06, 1.21, .31, .62), nz(-.325, -.06, 1.02, .23, .60)], only=[0, 1, 2, 6, 7], caps=[False, True], lopsided=True)
    k.tube("browhair_l", "hair", "head", [[hw * .17, Y(.235), hz + hd * .985, .13, .05], [hw * .50, Y(.285), hz + hd * .975, .15, .06], [hw * .82, Y(.215), hz + hd * .81, .05, .04]], up=[0, 0, 1], caps=[False, False])
    k.mat("white", "eye", grain=0, top=0, under=0, edge=0)
    k.colors["white"] = "#83796a"
    k.colors["lash"] = "#1d1410"
    ex, ey = .40, .035
    e_ = lambda y, front, w, c=.5: (Y(ey + y), hw * ex, hz + hd * (front + .5) / 2, hw * w, hd * (front - .5) / 2, {"c": r(hw * w * c)})      # noqa: E731
    k.slices("eye_l", "white", "head", [e_(.085, .80, .16), e_(.02, .865, .17), e_(-.035, .865, .17), e_(-.09, .80, .15)], only=[0, 1, 7], caps=[False, False])
    k.slices("lid_l", "face", "head", [e_(.16, .90, .27, .30), e_(.085, .915, .235, .42), e_(.042, .895, .205, .46)], only=[0, 1, 7], caps=[False, True])
    k.slices("bag_l", "face", "head", [e_(-.050, .872, .185, .5), e_(-.085, .880, .22, .5), e_(-.20, .87, .25, .4)], only=[0, 1, 7], caps=[True, False])
    k.tube("lipup", "lips", "head", [[-hw * .33, Y(-.475), hz + hd * .885, .05, .04], [-hw * .12, Y(-.440), hz + hd * .945, .10, .05], [hw * .12, Y(-.440), hz + hd * .945, .10, .05], [hw * .33, Y(-.485), hz + hd * .885, .05, .04]], up=[0, 0, 1], caps=[False, False], lopsided=True)
    k.along("maw", "maw", "head", [(hz, 0, Y(-.50), hw * .32, hh * .045), (hz + hd * .90, 0, Y(-.50), hw * .27, hh * .03)])
    k.along("teeth_up", "tooth", "head", [(hz + hd * .6, 0, Y(-.475), hw * .28, hh * .03), (hz + hd * .885, 0, Y(-.475), hw * .24, hh * .02)])
    k.tube("liplow", "lips", "jaw", [[-hw * .31, Y(-.500), hz + hd * .875, .05, .04], [-hw * .12, Y(-.545), hz + hd * .935, .11, .05], [hw * .12, Y(-.545), hz + hd * .935, .11, .05], [hw * .31, Y(-.505), hz + hd * .875, .05, .04]], up=[0, 0, 1], caps=[False, False], lopsided=True)
    # the right ear, its ring, and what is left of the other
    ear = lambda sg, y, z, ry, rz, x, t: [(z + rz * a, sg * x, y + ry * .10 * a, t, ry * b) for a, b in ((-1, .42), (-.62, .86), (0, 1.0), (.62, .80), (1, .36))]      # noqa: E731
    k.along("goodear", "skin", "head", ear(-1, Y(.0), hz - hd * .12, hh * .25, hd * .19, hw * 1.06, .17), c=.06, only=[0, 1, 2, 3, 4, 5, 6, 7], lopsided=True)
    k.along("goodear_in", "deep", "head", ear(-1, Y(.01), hz - hd * .10, hh * .14, hd * .10, hw * 1.075, .19), c=.05, lopsided=True)
    k.tube("earring", "gilt", "head", [[-hw * 1.10 + math.sin(math.tau * i / 8) * .0 - .06, Y(-.40) + math.cos(math.tau * i / 8) * .42, hz - hd * .12 + math.sin(math.tau * i / 8) * .42, .11, .11] for i in range(9)], up=[1, 0, 0], lopsided=True)
    k.along("stump", "scar", "head", ear(1, Y(-.01), hz - hd * .12, hh * .16, hd * .14, hw * .985, .13), c=.06, lopsided=True)
    k.along("stumphole", "deep", "head", [(hz - hd * .10, hw * 1.0, Y(-.04), .13, hh * .045), (hz + hd * .0, hw * 1.0, Y(-.04), .09, hh * .035)], lopsided=True)
    k.geo["scars"] = [(lerp(hw * .98, hw * .80, u), lerp(Y(-.16), Y(-.70), u), lerp(hz + hd * .12, hz + hd * .74, u), .15) for u in (0, .2, .4, .6, .8, 1)] + [(lerp(-hw * .66, -hw * .46, u), lerp(Y(.66), Y(.10), u), fz - .1, .12) for u in (0, .2, .4, .6, .8, 1)]
    # grey hair drawn back into a tail; on the side of the lost ear it does not grow any more
    k.slices("hair", "hair", "head", [(Y(1.13), 0, hz - hd * .32, hw * .60, hd * .58), (Y(.84), 0, hz - hd * .28, hw * .98, hd * .80), (Y(.40), 0, hz - hd * .32, hw * 1.08, hd * .80), (Y(-.10), 0, hz - hd * .48, hw * 1.06, hd * .66), (Y(-.68), 0, hz - hd * .56, hw * .84, hd * .50)], c=hw * .42, two_sided=True, lopsided=True)
    k.cut(["hair"], z=[hz + hd * .46, 99], y=[0, Y(.72)])
    k.cut(["hair"], z=[hz - hd * .30, 99], y=[0, Y(.30)], x=[-99, 0])
    k.cut(["hair"], x=[hw * .62, 99], y=[0, Y(.56)], z=[hz - hd * .95, 99])
    k.bone("sway_tail", [0, Y(-.1), hz - hd * 1.05], "head")
    k.tube("hairtail", "hair", "sway_tail", [[0, Y(.05), hz - hd * 1.0, .62, .5], [0, Y(-.35), hz - hd * 1.42, .55, .5], [0, Y(-1.1), hz - hd * 1.60, .68, .5], [.1, Y(-1.9), hz - hd * 1.55, .42, .34], [.1, Y(-2.5), hz - hd * 1.45, .08, .08]], up=[0, 0, 1])
    k.slices("tailtie", "wrap", "sway_tail", [(Y(-.12), 0, hz - hd * 1.24, .70, .62), (Y(-.34), 0, hz - hd * 1.40, .70, .62)], c=.25)
    for x, y, z, q in k.geo["scars"]:
        k.tint("scar", .85, ["skull", "jaw", "browhair_*", "stump"], ball={"at": [r(x), r(y), r(z)], "r": [.45, r(q + .10), r(q + .16)] if x > 0 else [r(q), r(q + .12), .6]})
    x, w = hw * ex, hw * .175
    k.tint("eye", 1, ["eye_*"], ax=[r(x - w * .62), r(x + w * .50)])
    k.tint("pupil", 1, ["eye_*"], ax=[r(x - w * .30), r(x + w * .20)])
    k.tint("lash", .75, ["lid_*"], y=[0, Y(ey + .062)])
    # what a razor left a week ago, in two tones that run out over the cheek
    k.colors["stubble"] = "#54423a"
    beard = lambda up: {"at": [0, Y(-1.10), hz - hd * .25], "r": [99, hh * (1.10 + up), hd * (1.42 + up)]}      # along the edge of the jaw and up before the ear      # noqa: E731
    k.tint("stubble", .26, ["skull", "jaw"], ball=beard(0), soft=.5)
    k.tint("stubble", .16, ["skull", "jaw"], ball=beard(.13), spots={"scale": .5, "min": .52, "seed": 9})
    k.tint("hair_pale", .7, ["hair", "hairtail"], spots={"scale": .7, "min": .60, "seed": 3, "stretch": [2.2, .3, .5]})
    k.tint("hair_deep", .7, ["hair", "hairtail"], spots={"scale": .6, "min": .52, "seed": 5, "stretch": [2.2, .3, .5]})
    k.tint("deep", .30, ["skull"], y=[Y(-.07), Y(.13)], ax=[hw * .16, hw * .66], z=[hz + hd * .5, 99], soft=.2)      # the sockets
    k.tint("deep", .12, ["bag_*"])
    k.tint("deep", .20, ["skull"], ball={"at": [hw * .74, Y(-.36), hz + hd * .62], "r": [.36, .46, .9]}, soft=.35)      # under the cheekbone, half the cheek and no more
    k.tint("deep", .20, ["skull"], ball={"at": [-hw * .74, Y(-.36), hz + hd * .62], "r": [.36, .46, .9]}, soft=.35)
    k.tint("inner", .22, ["nose"], y=[Y(-.34), Y(-.10)], soft=.3)
    k.tint("lash", .7, ["teeth_up"], spots={"scale": .35, "min": .62, "seed": 3, "stretch": [1, 0, 0]})


def _dress(k):
    g = k.geo
    hip, wy, cy, sy, fs, ny = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "neck_y")]
    kn, hx, ank = g["knee"], g["hx"], g["ank"]
    # the breast bare to the third button
    k.slices("neck_base", "skin", "chest", [(ny + 1.0, 0, fs + .5, 1.45, 1.4), (ny + .1, 0, fs + .15, 1.75, 1.6), (sy + .5, 0, fs + .1, 2.3, 1.85), (sy - 1.2, 0, fs + .75, 1.4, 2.12), (sy - 3.4, 0, fs + .95, .25, 1.86)], c=.6)
    k.tube("shirtedge_l", "shirt", "chest", [[2.05, sy + 1.05, fs - .1, .26, .5], [1.85, sy - .1, fs + 2.0, .26, .30], [1.1, sy - 1.9, fs + 2.52, .22, .22], [.18, sy - 3.8, fs + 2.55, .18, .16]], up=[0, 0, 1])
    k.tube("shirtlace", "cord", "chest", [[-.75, sy - 2.5, fs + 2.8, .07, .07], [.75, sy - 2.9, fs + 2.8, .07, .07]], lopsided=True)
    # belt: two fingers too wide, a dead man's buckle
    k.slices("belt", "leather", "body", [(hip + 2.3, 0, .55, 3.78, 2.92), (hip + .8, 0, .40, 3.72, 2.86)], c=1.05)
    k.block("buckle", "gilt", "body", [0, hip + 1.55, 3.42], (.95, .82, .16), c=.2)
    k.block("bucklehole", "leather", "body", [0, hip + 1.55, 3.52], (.55, .42, .10))
    k.block("purse", "leather", "body", [-2.5, hip + .2, 2.75], (.85, 1.0, .55), c=.3, rot=[0, -24, 4], lopsided=True)
    k.block("purseflap", "leather", "body", [-2.57, hip + .75, 2.88], (.92, .45, .58), c=.2, rot=[0, -24, 4], lopsided=True)
    # boots, one cut open for the splint
    fx, fw, fl, fh = g["foot"]
    k.slices("bootleg_l", "boot", "leg_l1", [(kn - .9, hx * 1.10, .1, 1.42, 1.52), (kn - 2.3, hx * 1.11, -.05, 1.30, 1.42), (ank + .9, hx * 1.12, -.2, 1.02, 1.14), (ank * .8, hx * 1.12, -.1, 1.06, 1.25)], c=.45)
    k.slices("bootcuff_l", "boot", "leg_l1", [(kn - .5, hx * 1.10, .1, 1.58, 1.68), (kn - 2.0, hx * 1.10, .05, 1.66, 1.78)], c=.5, two_sided=True)
    k.block("sole_l", "boot", k.foot_bone, [fx, .16, fl * .22], (fw * 1.04, .16, fl * .92), c=.1)
    k.slices("instep_l", "leather", k.foot_bone, [(ank * .95, fx, .35, fw * 1.0, .62), (ank * .55, fx, .45, fw * 1.06, .7)], c=.2)
    # the knee: linen, and two iron bars with a hinge that has not turned for years
    x = hx * 1.09
    k.slices("kneewrap", "linen", "leg_l1", [(kn + 1.0, x, .32, 1.40, 1.48), (kn - .9, x, .25, 1.38, 1.44)], c=.5, lopsided=True)
    k.slices("kneecap", "iron", "leg_l1", [(kn + .75, x, 1.62, .55, .20), (kn, x, 1.92, .85, .28), (kn - .85, x, 1.60, .55, .20)], c=.18, lopsided=True)
    for i, sx in enumerate((-1, 1)):
        X = x + sx * 1.56
        k.tube("splint_a%d" % i, "iron", "leg_l0", [[X, kn + .1, .30, .12, .32], [X + sx * .05, kn + 3.8, .12, .12, .30]], up=[0, 0, 1], lopsided=True)
        k.tube("splint_b%d" % i, "iron", "leg_l1", [[X, kn + .1, .30, .13, .32], [X + sx * .10, kn - 3.9, -.10, .13, .30]], up=[0, 0, 1], lopsided=True)
        k.block("hinge%d" % i, "iron", "leg_l1", [X + sx * .10, kn, .30], (.18, .52, .52), c=.2, lopsided=True)
    for n, y, b, w in (("a", kn + 3.2, "leg_l0", 1.62), ("b", kn + 1.7, "leg_l0", 1.56), ("c", kn - 1.6, "leg_l1", 1.70), ("d", kn - 3.3, "leg_l1", 1.46)):
        k.slices("strap_" + n, "leather", b, [(y + .36, x, .1, w, w * 1.05), (y - .36, x, .08, w, w * 1.05)], c=.5, lopsided=True)
        k.block("strapb_" + n, "iron", b, [x + .5, y, w * 1.05 + .16], (.34, .30, .10), lopsided=True)
    # the head of the bolt that did it, on a cord round his neck
    bx = [0, sy - 3.6, fs + 3.0]
    k.bone("bolt", [0, sy - 2.2, fs + 2.85], "chest")
    k.tube("cord_l", "cord", "chest", [[1.9, sy + 1.5, fs - .4, .09, .09], [1.75, sy + .45, fs + 1.95, .09, .09], [.85, sy - 1.0, fs + 2.75, .09, .09], [.08, sy - 2.25, fs + 2.88, .09, .09]])
    k.slices("bolt_head", "bolt", "bolt", [(bx[1] + 1.55, 0, bx[2], .20, .20), (bx[1] + .55, 0, bx[2], .24, .24), (bx[1] + .35, 0, bx[2], .46, .34), (bx[1] - .55, 0, bx[2], .38, .30), (bx[1] - 1.75, 0, bx[2], .03, .03)], c=.10)
    k.tube("bolt_cord", "cord", "bolt", [[-.12, bx[1] + 1.5, bx[2], .08, .08], [-.20, bx[1] + 2.0, bx[2] + .15, .08, .08], [.20, bx[1] + 2.0, bx[2] + .15, .08, .08], [.12, bx[1] + 1.5, bx[2], .08, .08]], lopsided=True)
    k.slices("bolt_stub", "tooth", "bolt", [(bx[1] + 1.9, 0, bx[2], .15, .15), (bx[1] + 1.3, 0, bx[2], .16, .16)], c=.04)
    k.geo["bolt"] = bx


def _coat(k):
    g = k.geo
    hip, wy, cy, sy, fs, ny = [g[q] for q in ("hip", "waist_y", "chest_y", "sy", "fs", "neck_y")]
    ax, ay, az = g["shoulder"]
    ex, ey, ez = g["elbow"]
    wx, wyy, wz = g["wrist"]
    al = g["al"]
    row = lambda y, x, z, w, d, b: (y, x, z, w, d, {"bone": b})      # noqa: E731
    k.slices("coat", "coat", "chest", [row(sy + 1.35, 0, fs * .8 - .1, 2.5, 2.0, "chest"), row(sy + .55, 0, fs * .8 - .1, 4.1, 2.6, "chest"), row(sy - 1.0, 0, fs * .75, 4.5, 3.1, "chest"), row(cy, 0, fs * .55, 4.4, 3.3, "chest"), row(wy + .3, 0, .4, 4.35, 3.35, "spine"), row(hip + .6, 0, .3, 4.5, 3.45, "body"), row(hip - .7, 0, .25, 4.62, 3.62, "body")], c=1.25, two_sided=True, caps=[False, False])
    k.cut(["coat"], z=[fs, 99], ax=[0, 1.95])
    k.cut(["coat"], z=[fs, 99], ax=[0, 2.4], y=[sy - 1.6, 99])
    # its edges, turned out: the lining, a line of tarnished braid, and as many gilt buttons as are left
    fr = [(1.95, sy + 1.2, fs + 1.75), (2.6, sy - .9, fs + 3.0), (2.35, cy, fs * .55 + 3.32), (2.2, wy + .3, 3.80), (2.15, hip + .6, 3.70)]
    ed = lambda y: tuple(lerp(np.array(p, float), np.array(q, float), (p[1] - y) / (p[1] - q[1])) for p, q in zip(fr, fr[1:]) if q[1] <= y <= p[1])[0]      # noqa: E731
    for n, b, ys, ws in (("flap0", "chest", (sy + 1.1, sy - .8, sy - 3.2, cy - .6, wy + .4), (.30, .95, 1.10, .98, .25)),):
        pt = [ed(y) for y in ys]
        hx_, hz_ = sum(q[0] for q in pt) / len(pt), sum(q[2] for q in pt) / len(pt) + .12
        k.bone(n + "_l", [hx_, pt[1][1], hz_], b, True)
        k.tube(n + "in_l", "lining", n + "_l", [[q[0] + w, q[1], q[2] + .20, w, .07] for q, w in zip(pt, ws)], up=[0, 0, 1])
        k.tube(n + "out_l", "coat", n + "_l", [[q[0] + w, q[1], q[2] + .06, w, .07] for q, w in zip(pt, ws)], up=[0, 0, 1])
        k.tube(n + "braid_l", "gilt", n + "_l", [[q[0] + 2 * w, q[1], q[2] + .13, .13, .17] for q, w in zip(pt, ws)], up=[0, 0, 1])
    for i, (sg, y, x, z, b) in enumerate(((1, cy + 1.1, 3.45, fs * .6 + 3.05, "chest"), (1, cy - .7, 3.3, fs * .5 + 3.2, "chest"), (-1, cy + 1.1, 3.45, fs * .6 + 3.05, "chest"), (-1, wy + .9, 3.2, 3.62, "spine"), (1, wy - .8, 3.15, 3.66, "spine"), (-1, wy - .8, 3.15, 3.66, "spine"))):
        k.block("button%d" % i, "gilt", b, [sg * x, y, z], (.34, .34, .15), c=.14, lopsided=True)
    k.slices("collar", "coat", "chest", [(ny + 1.75, 0, fs - .15, 2.75, 2.35), (sy + .6, 0, fs - .05, 2.65, 2.15)], c=.9, two_sided=True, caps=[False, False])
    k.cut(["collar"], z=[fs + 1.1, 99], ax=[0, 2.2])
    k.slices("collaredge", "gilt", "chest", [(ny + 1.85, 0, fs - .15, 2.84, 2.44), (ny + 1.45, 0, fs - .15, 2.84, 2.44)], c=.9, two_sided=True, caps=[False, False])
    k.cut(["collaredge"], z=[fs + 1.1, 99], ax=[0, 2.2])
    # sleeves for longer arms
    ua, el, fa, wr = g["ua"], g["el"], g["fa"], g["wr"]
    A = lambda t: (lerp(ay, ey, t), lerp(ax, ex, t), lerp(az, ez, t))      # noqa: E731
    B = lambda t: (lerp(ey, wyy, t), lerp(ex, wx, t), lerp(ez, wz, t))      # noqa: E731
    k.slices("coatarm_l", "coat", "upper_arm_l", [row(ay + ua * 1.12, ax - ua * .3, az, ua * .85, ua * 1.0, "upper_arm_l"), row(ay - ua * .4, ax + ua * .20, az, ua * 1.20, ua * 1.30, "upper_arm_l"), row(*A(.62), ua * 1.12, ua * 1.18, "upper_arm_l"), row(ey + .15, ex, ez, el * 1.32, el * 1.34, "upper_arm_l"),
                                                  row(*B(.2), fa * 1.24, fa * 1.30, "lower_arm_l"), row(*B(.62), fa * 1.20, fa * 1.26, "lower_arm_l")], c=ua * .5, two_sided=True)
    c0, c1 = B(.30), B(.70)
    k.slices("cuff_l", "coat", "lower_arm_l", [row(*c0, fa * 1.50, fa * 1.60, "lower_arm_l"), row(*c1, fa * 1.42, fa * 1.50, "lower_arm_l")], c=ua * .5, two_sided=True)
    k.slices("cuffbraid_l", "gilt", "lower_arm_l", [row(c0[0] + .10, c0[1], c0[2], fa * 1.58, fa * 1.68, "lower_arm_l"), row(c0[0] - .32, c0[1], c0[2], fa * 1.58, fa * 1.68, "lower_arm_l")], c=ua * .5, two_sided=True)
    k.slices("cufflining_l", "lining", "lower_arm_l", [row(c1[0] + .3, c1[1], c1[2], fa * 1.20, fa * 1.26, "lower_arm_l"), row(c1[0] - .22, c1[1], c1[2], fa * 1.26, fa * 1.32, "lower_arm_l")], c=ua * .4, two_sided=True)
    k.block("cuffbutton_l", "gilt", "lower_arm_l", [lerp(c0[1], c1[1], .5) + fa * 1.47, lerp(c0[0], c1[0], .5), wz - .1], (.13, .32, .32), c=.1)
    # the skirts: four pieces on two joints each
    hem = 1.1
    g["hem"] = hem
    y0 = hip + .75
    for c, d in (("f", 1), ("b", -1)):
        ym = hip * (.50 if d > 0 else .60)
        n0, n1 = "sway_%s0_l" % c, "sway_%s1_l" % c
        k.bone(n0, [2.3, hip + .5, d * 2.3], "body", True)
        k.bone(n1, [2.9, ym, d * 3.3], n0, True)
        if d < 0:
            yn = lerp(ym, hem, .55)
            k.bone("sway_b2_l", [3.0, yn, -3.3], n1, True)
        ov = .9                                                        # it goes on past the middle and is cut there
        half = lambda y, w, z, b, q=-1.3: (y, (w - ov) / 2, d * (z + q) / 2 + .1, (w + ov) / 2, (z - q) / 2, {"bone": b})      # noqa: E731
        k.slices("skirt%s_l" % c, "coat", n0, [half(y0, 4.48, 3.42, n0), half(lerp(y0, ym, .5), 4.75, 3.7, n0), half(ym, 4.9, 3.95, n1, -.9), half(lerp(ym, hem, .55), 5.05, 4.15, n1 if d > 0 else "sway_b2_l", .1), half(hem, 5.2, 4.4, n1 if d > 0 else "sway_b2_l", 1.0)], c=1.0, two_sided=True, caps=[False, False])
        for s, x in (("l", [-99, .0]), ("r", [.0, 99])):
            k.cut(["skirt%s_%s" % (c, s)], x=x)
        k.cut(["skirt%s_*" % c], z=[-99, -.3] if d > 0 else [-.8, 99])
        k.cut(["skirt%s_*" % c], y=[0, ym * .72], z=[-99, .8] if d > 0 else [-1.9, 99])
        if d < 0:
            k.cut(["skirtb_*"], y=[0, ym], z=[-1.3, 99])
        k.cut(["skirt%s_*" % c], y=[0, ym * .42], z=[-99, 1.5] if d > 0 else [-2.2, 99])
    k.cut(["skirtf_*"], ax=[0, 1.7])
    k.tube("skirtedge_l", "gilt", None, [[2.15, hip + .7, 3.70, .20, .13], [2.1, lerp(y0, ym, .5), 3.93, .20, .13], [2.05, ym, 4.12, .20, .13], [2.1, lerp(ym, hem, .55), 4.35, .20, .13], [2.15, hem + .4, 4.56, .20, .13]], bones=["sway_f0_l", "sway_f0_l", "sway_f1_l", "sway_f1_l", "sway_f1_l"], up=[0, 0, 1])
    k.slices("pocket_l", "coat", "sway_f0_l", [(hip - 1.6, 3.35, 3.72, .95, .22), (hip - 2.9, 3.4, 3.84, 1.0, .22)], c=.1)
    k.slices("pocketbraid_l", "gilt", "sway_f0_l", [(hip - 2.75, 3.4, 3.88, 1.05, .24), (hip - 3.05, 3.4, 3.90, 1.05, .24)], c=.1)
    k.fringe(["skirt*"], hem + 1.5, hem - .05)


def _falchion(k):
    """A cutter for two hands: the back straight, the belly deep before the point. The edge looks where the knuckles look."""
    x, y, z = grip_r(k)
    k.bone("sword", [x, y, z], "hand_r")
    k.tube("fal_grip", "wrap", "sword", [[x, y, z - 3.4, .26, .30], [x, y, z - 1.0, .30, .34], [x, y, z + 1.3, .25, .32]], lopsided=True)
    k.block("fal_pommel", "iron", "sword", [x, y, z - 3.85], (.42, .62, .50), c=.22, lopsided=True)
    k.tube("fal_guard", "iron", "sword", [[x, y + 2.1, z + 1.0, .24, .22], [x, y + 1.2, z + 1.55, .30, .28], [x, y, z + 1.5, .40, .34], [x, y - 1.2, z + 1.5, .30, .28], [x, y - 2.2, z + 2.2, .22, .2]], up=[1, 0, 0], lopsided=True)
    top = y + .62
    pr = [(1.6, .74), (6.0, .80), (10.5, .98), (14.0, 1.22), (16.2, 1.24), (17.8, .92)]      # how far along, half as deep
    k.tube("fal_blade", "steel", "sword", [[x, top - h, z + s, .20, h] for s, h in pr] + [[x, top - .62, z + BLADE - .4, .06, .12]], lopsided=True)
    k.tube("fal_edge", "edge", "sword", [[x, top - 2 * h + .02, z + s, .085, .26] for s, h in pr] + [[x, top - .78, z + BLADE, .03, .05]], lopsided=True)
    k.cut(["fal_edge"], spots={"scale": .8, "min": .74, "seed": 5})
    k.tint("steel_deep", .75, ["fal_blade"], y=[top - .62, top - .34], z=[z + 2.2, z + 13.0])
    k.tint("steel_deep", .6, ["fal_blade"], spots={"scale": 1.1, "min": .55, "seed": 7, "stretch": [1, 1, .4]})
    k.tint("rust", .45, ["fal_blade", "fal_guard", "fal_pommel"], spots={"scale": .45, "min": .72, "seed": 9})
    k.tint("steel_deep", .5, ["fal_blade"], spots={"scale": .5, "min": .66, "seed": 4, "stretch": [1, 2, .5]})


def _worn(k):
    g = k.geo
    hip, sy, fs, cy = g["hip"], g["sy"], g["fs"], g["chest_y"]
    coat = ["coat", "flap*out_*", "coatarm_*", "cuff_*", "collar", "skirt*", "pocket_*"]
    k.tint("coat_deep", .55, coat, spots={"scale": 1.3, "min": .54, "seed": 3, "stretch": [1.6, .12, 1.6]})
    k.tint("coat_pale", .6, coat, n=[0, 1, .2], nmin=.2, spots={"scale": .9, "min": .42, "seed": 8})
    k.tint("coat_pale", .4, coat, spots={"scale": 1.0, "min": .66, "seed": 12, "stretch": [1.2, .3, 1.2]})
    k.tint("mud", .7, ["skirt*"], y=[-9, 3.6], soft=3.6, spots={"scale": .7, "min": .24, "seed": 6, "stretch": [1.4, .5, 1.4]})
    # where the shot went in that got him the coat
    k.cut(["coat"], ball={"at": [-2.9, cy + 2.2, fs + 3.0], "r": [.36, .36, 2.0]})
    k.tint("blood", .85, ["coat"], ball={"at": [-2.9, cy + .8, fs + 3.0], "r": [1.0, 2.7, 1.6]}, soft=.5)
    k.tint("lining_deep", .7, ["flap*in_*", "cufflining_*"], spots={"scale": .8, "min": .5, "seed": 5})
    k.tint("gilt_deep", .8, mats=["gilt"], spots={"scale": .7, "min": .48, "seed": 14})
    k.tint("gilt_pale", .6, mats=["gilt"], spots={"scale": .5, "min": .66, "seed": 15})
    k.tint("shirt_deep", .65, ["torso", "shirtedge_*", "arm_*"], spots={"scale": 1.1, "min": .5, "seed": 5, "stretch": [1, .5, 1]})
    k.tint("shirt_pale", .5, ["torso"], spots={"scale": .8, "min": .66, "seed": 7})
    k.tint("blood", .35, ["torso"], y=[0, cy], spots={"scale": 1.2, "min": .66, "seed": 21})
    k.tint("hose_deep", .6, ["leg_*"], spots={"scale": .9, "min": .5, "seed": 5, "stretch": [.6, 1.3, .6]})
    k.tint("boot_deep", .6, ["boot*", "foot_*", "sole_*"], spots={"scale": .9, "min": .52, "seed": 5})
    k.tint("boot_pale", .55, ["boot*", "foot_*"], spots={"scale": .6, "min": .64, "seed": 11})
    k.tint("mud", .7, ["boot*", "foot_*", "sole_*", "instep_*"], y=[-9, 2.8], soft=1.6, spots={"scale": .8, "min": .34, "seed": 6})
    k.tint("leather_deep", .6, ["belt", "purse*", "strap_*", "instep_*"], spots={"scale": .7, "min": .52, "seed": 22})
    k.tint("linen_deep", .7, ["kneewrap"], spots={"scale": .6, "min": .48, "seed": 13, "stretch": [.5, 1.6, .5]})
    k.tint("blood", .5, ["kneewrap"], ball={"at": [g["hx"] * 1.09, g["knee"] - .3, 1.8], "r": [1.0, .9, 1.2]}, soft=.4)
    k.tint("rust", .6, mats=["iron", "bolt"], spots={"scale": .6, "min": .56, "seed": 33})
    k.tint("iron_deep", .6, mats=["iron"], spots={"scale": .7, "min": .60, "seed": 34})
    skin = ["neck", "neck_base", "goodear", "palm_*", "rgt_*", "open*", "tip*", "thumb_*"]
    k.tint("deep", .35, skin, spots={"scale": .8, "min": .60, "seed": 5})
    k.tint("light", .4, skin, spots={"scale": .7, "min": .66, "seed": 12})
    k.tint("mud", .6, ["open*", "tip*", "palm_*", "rgt_*", "thumb_*"], spots={"scale": .4, "min": .58, "seed": 45})


# ------------------------------------------------------------------ what he does

TRUNK = {"body": [2, 0, -3, -1.1, -.35, -.1], "spine": [4, 0, 1], "chest": [5, -4, 3], "neck": [2, 0, 0], "head": [-9, 6, 0]}
FEET = {"leg_l": [1.5, 0, 2.6], "leg_r": [-.3, 0, -.9]}
KNEE_ = ("on", "leg_l0", (3.2, 10.2, 2.3), (-.3, -.2, .9), (.1, -.9, -.2), .55)


def _clips(k):
    k.unsettled = True
    P = Captain(k)
    more = more_
    ft = lambda lx, lz, rx, rz: {"leg_l": [lx, 0, lz], "leg_r": [rx, 0, rz]}      # noqa: E731
    stand = {"pose": TRUNK, "feet": FEET, "R": ("cane", (-7.9, 18.2, 6.2), (-9.3, .25, 12.4), (0, -.4, -.9)), "poleR": (.6, .5, -1), "L": ("at", (6.5, 13.0, 2.3), (-.1, -.15, 1), (.1, -1, -.1), .45), "poleL": (.12, -.1, -1)}
    P.stand = P.loop("stand", [dict(stand, t=0), dict(more(stand, {"chest": [-1.6, 0, 0], "head": [1.2, 2, 0], "body": [0, 0, 0, 0, .12, 0]}), t=.45), dict(stand, t=1)], 5.2, step=.5)
    s0, end = dict(stand, t=0), dict(stand, t=1)
    lifts = more(stand, {"chest": [2, 2, 0]}, R=("at", (-7.4, 18.6, 8.2), (-.12, -.42, .90), (0, -.9, -.42)))

    # PARRY: the foot goes back, and it is the bad one. The blade goes up over the shoulder in both hands
    back = ft(1.4, -5.6, -.8, 2.6)
    half = {"pose": {"body": [2, -8, 0, -.4, -.8, -.8], "chest": [0, -12, 0], "head": [-4, 16, 0]}, "feet": ft(1.4, -2, -.6, 1.0), "R": ("at", (-7.2, 23.5, 7.0), (-.25, .72, .65), (0, -.65, .72)), "L": ("haft", -2.0), "poleR": (1, -.3, -.3), "poleL": (.6, -.6, .4)}
    high = {"pose": {"body": [-4, -8, 2, -.3, -1.0, -2.6], "spine": [-3, -4, 0], "chest": [-6, -12, 0], "neck": [0, 0, 0], "head": [6, 24, 0]}, "feet": back, "R": ("at", (-4.2, 29.2, 5.0), (-.08, .97, -.20), (.5, .2, .87)), "L": ("haft", -2.0), "poleR": (1, .1, .3), "poleL": (.6, -1, .4)}
    gives = more(high, {"body": [-1, 0, -5, 1.0, -1.7, -.3], "chest": [0, 0, 4], "head": [0, 0, 3]}, R=("at", (-3.7, 28.0, 4.4), (-.06, .97, -.24), (.5, .24, .87)))
    high1 = more(high, {"body": [-1, 0, -1, .2, -.6, -.4], "chest": [-3, -3, 0]}, R=("at", (-4.0, 29.0, 3.4), (-.08, .92, -.36), (.4, .36, .85)))
    P.once("rear", [s0, dict(lifts, t=.16), dict(half, t=.36), dict(high, t=.60), dict(high, t=.72), dict(gives, t=.86, how="in"), dict(high1, t=1)], 1.2)
    down = {"pose": {"body": [18, 8, 0, 0, -4.6, 3.6], "spine": [8, 4, 0], "chest": [14, 8, 0], "neck": [-4, 0, 0], "head": [-26, -14, 0], "jaw": [14, 0, 0]}, "feet": ft(1.4, -5.6, -.8, 7.4), "R": ("at", (-1.0, 14.6, 16.0), (.03, -.32, .95), (0, -.95, -.32)), "L": ("haft", -2.0), "poleR": (1, -.3, -.2), "poleL": (1, -.4, -.2)}
    over = {"pose": {"body": [6, 0, 0, 0, -1.6, 1.0], "spine": [0, 0, 0], "chest": [2, -2, 0], "head": [-6, 4, 0], "jaw": [10, 0, 0]}, "feet": {"leg_l": [1.4, 0, -5.6], "leg_r": [-.8, 1.4, 5.0]}, "R": ("at", (-2.6, 28.8, 9.6), (-.03, .72, .69), (0, -.69, .72)), "L": ("haft", -2.0), "poleR": (1, .1, 0), "poleL": (.9, -.6, .3)}
    first, P.stand = P.stand, k.clips["rear"]["keys"][-1]["pose"]      # the blow goes on from the turns its wind-up ended in
    P.once("strike", [dict(high1, t=0), dict(over, t=.32), dict(down, t=LAND, how="in"), dict(down, t=.68), dict(more(lifts, {"body": [4, 0, 0, 0, -1.0, 1.0]}, feet=ft(1.4, -1, -.6, 2.5)), t=.86), end], .95, step=.05)
    P.stand = first

    # NO PARRY: down on the good leg, the bad one stretched away from him; the blade out on one side, and a wing of the coat on the other
    crouch = ft(8.4, 1.0, -2.0, -.8)
    low = {"pose": {"body": [14, -10, 4, -1.8, -6.6, -1.6], "spine": [8, -4, 0], "chest": [8, -8, 0], "neck": [0, 0, 0], "head": [-24, 20, -4]}, "feet": crouch, "R": ("at", (-13.0, 17.4, .5), (-.95, .20, -.24), (-.2, -.35, .92)), "L": ("at", (10.6, 17.2, 2.8), (.1, -.25, .97), (.95, .2, 0), .95), "poleR": (.3, -.9, -.4), "poleL": (.3, -.9, -.4), "wing": 1}
    low1 = more(low, {"body": [1, -7, 0, 0, -.4, -.2], "chest": [0, -9, 0], "head": [0, 14, 0]}, R=("at", (-12.6, 17.6, -2.2), (-.90, .22, -.40), (-.36, -.35, .86)), L=("at", (10.4, 17.2, 4.2), (.0, -.25, .97), (.95, .2, 0), .95))
    P.once("rear2", [s0, dict(more(lifts, {"body": [6, -4, 0, -.6, -2.2, 0]}, feet=ft(4.4, 1.6, -1.2, -.8), R=("at", (-9.6, 16.8, 6.0), (-.55, -.05, .83), (-.1, -.9, -.1)), L=("on", "body", (4.4, 13.0, 4.6), (.1, -.4, .9), (.3, -.9, -.2), .9)), t=.28), dict(low, t=.60, arcR=(0, 1.5, 1.5)), dict(low, t=.82), dict(low1, t=1)], 1.2)
    sw0 = dict(low1, pose=mix(low1["pose"], {"body": [2, 10, 0, .6, .2, .8], "chest": [2, 12, 0], "head": [0, -18, 0]}), R=("at", (-10.6, 14.6, 7.4), (-.74, .02, .67), (.67, 0, .74)), wing=1)
    sw1 = {"pose": {"body": [18, 10, 0, .4, -6.2, 2.6], "spine": [8, 6, 0], "chest": [8, 14, 0], "head": [-26, -24, 0], "jaw": [12, 0, 0]}, "feet": ft(7.0, .6, -2.0, 3.4), "R": ("at", (-1.0, 12.6, 15.4), (.12, -.05, .99), (.99, 0, -.12)), "L": ("at", (9.8, 16.0, -1.6), (.3, -.3, .9), (.8, -.2, -.5), .9), "poleR": (.8, -.6, -.2), "poleL": (.4, -.7, -.6), "wing": 1}
    sw2 = {"pose": {"body": [14, 26, -2, .8, -5.8, 2.0], "spine": [8, 10, 0], "chest": [8, 22, 0], "head": [-24, -44, 0], "jaw": [4, 0, 0]}, "feet": ft(7.0, .6, -2.0, 3.4), "R": ("at", (8.0, 13.6, 12.6), (.94, -.05, .33), (.33, 0, -.94)), "L": ("at", (9.4, 13.4, -1.6), (.2, -.4, .9), (.4, -.8, -.4), .9), "poleR": (.9, -.3, .3), "poleL": (.6, -.6, -.6), "wing": 1}
    first, P.stand = P.stand, k.clips["rear2"]["keys"][-1]["pose"]      # the blow goes on from the turns its wind-up ended in
    P.once("strike2", [dict(low1, t=0), dict(sw0, t=.27), dict(sw1, t=LAND, how="in"), dict(sw2, t=.70, how="out"), dict(sw2, t=.76), dict(more(lifts, {"body": [4, 0, 0, 0, -1.4, .4]}, feet=ft(3.0, 1.6, -.8, 1.0)), t=.90), end], .95, step=.05)
    P.stand = first

    # the plain one: drawn back along the hip, and put through you
    cock = {"pose": {"body": [6, -26, 0, -1.0, -2.4, -2.0], "spine": [2, -8, 0], "chest": [2, -20, 0], "head": [-8, 50, 0]}, "feet": ft(1.2, 4.6, -1.2, -4.0), "R": ("at", (-9.0, 16.6, -4.6), (.20, .05, .97), (-.1, -1, .05)), "L": ("at", (4.6, 19.0, 11.0), (-.9, .1, .1), (.1, .35, .93), .25), "poleR": (.7, .1, -1), "poleL": (.9, -.6, 0)}
    stab = {"pose": {"body": [14, 16, 0, 0, -4.0, 4.6], "spine": [6, 6, 0], "chest": [8, 16, 0], "head": [-22, -34, 0], "jaw": [14, 0, 0]}, "feet": ft(1.6, -4.4, -1.0, 8.0), "R": ("at", (-1.4, 19.0, 17.4), (.03, .05, 1), (-.3, -.95, .05)), "L": ("at", (8.6, 13.0, -4.0), (.2, -.4, .9), (.3, -.9, -.3), .8), "poleR": (.9, -.6, 0), "poleL": (.6, -.4, -.8)}
    P.once("blow", [s0, dict(lifts, t=.14), dict(cock, t=.36), dict(cock, t=.5), dict(stab, t=.5 + LAND / 2, how="in"), dict(stab, t=.84), dict(more(lifts, {"body": [4, 0, 0, 0, -1.0, 1.4]}, feet=ft(1.4, 0, -.6, 3.0)), t=.92), end], 1.45, step=.06)

    knock = more(stand, {"body": [-6, 6, -4, .4, -.9, -1.2], "chest": [-10, 8, -5], "head": [-6, -16, -9], "jaw": [16, 0, 0]}, L=("at", (8.6, 17.0, 4.6), (-.2, .1, 1), (.4, -.8, .1), .2), R=("at", (-8.3, 17.4, 3.4), (-.25, -.30, .85), (0, -.9, -.3)), poleR=(1, .8, .4))
    P.once("hurt", [s0, dict(knock, t=.35), end], .42, step=.06)
    P.once("notice", [s0, dict(more(stand, {"chest": [-4, 2, 0], "head": [2, 10, 4]}), t=.3), dict(more(stand, {"chest": [-3, 0, 0], "head": [2, -10, -2], "body": [-2, 0, 2, 0, .4, 0]}, R=("cane", (-8.0, 20.1, 6.2), (-9.3, 2.2, 12.4), (0, -.4, -.9))), t=.58), dict(more(stand, {"head": [4, -6, 0]}), t=.70, how="in"), end], 1.4, step=.12)

    # staggered: the knee has given. He hangs on the blade, a hand on the splint, his neck bare
    jolt = more(stand, {"body": [-8, 8, -8, 1.6, -2.6, -1.6], "chest": [-12, 8, -6], "head": [-14, -8, -10], "jaw": [20, 0, 0]}, feet=ft(2.6, 5.4, -.4, -3.0), L=("at", (10.0, 19.0, 4.0), (-.2, .2, 1), (.7, -.6, .1), .1), R=("at", (-8.6, 17.2, 3.4), (-.30, -.22, .85), (0, -.9, -.22)), poleR=(1, .7, .4))
    ONKNEE = ("on", "leg_l0", (2.6, 9.6, 2.6), (-.95, .1, .2), (.1, -.9, .5), .6)
    fell = {"pose": {"body": [16, 6, -5, .8, -8.4, -1.2], "spine": [10, 0, 0], "chest": [14, 4, 4], "neck": [12, 0, 0], "head": [18, 0, -6], "jaw": [10, 0, 0]}, "feet": {"leg_l": [3.2, 0, 8.0], "leg_r": [-1.0, 3.5, -6.4, 58]}, "R": ("cane", (-8.8, 15.6, 7.2), (-10.4, .25, 18.6), (0, -.6, -.7)), "L": ONKNEE, "poleL": (1, -.1, 0), "poleR": (1, .3, 0)}
    sag = more(fell, {"chest": [5, 0, 0], "head": [6, 3, 0], "body": [2, 0, 0, 0, -.2, 0]})
    P.once("reel", [s0, dict(jolt, t=.14), dict(fell, t=.34, how="in"), dict(sag, t=.52), dict(fell, t=.66), dict(sag, t=.75), dict(more(fell, {"body": [-7, -3, 2, -.6, 3.4, -.4], "chest": [-5, 0, -2], "neck": [-6, 0, 0], "head": [-16, 0, 3]}, feet=ft(2.6, 6.0, -.8, -4.4), R=("cane", (-8.8, 18.0, 9.4), (-10.0, .25, 18.0), (0, -.6, -.7)), poleR=(1, .8, .4)), t=.83), dict(more(stand, {"body": [4, 0, 0, 0, -1.8, 0]}, feet=ft(2.0, 4.0, -.6, -2.0), R=("cane", (-8.2, 18.2, 7.8), (-9.6, .25, 14.4), (0, -.4, -.9)), poleR=(.8, .6, -.4)), t=.91), end], 2.1, step=.07)

    # the first time: he gives you his good ear, as if he had not heard. Then the coat goes back, and the blade on the shoulder
    ear = more(stand, {"body": [6, 6, 0, 0, -.4, .6], "chest": [8, 12, 4], "neck": [4, 6, 0], "head": [8, 38, 14]}, L=("on", "body", (4.4, 17.0, 3.4), (-.9, .1, .3), (-.2, -.7, .6), .5), poleL=(1, -.1, -.6))
    ear1 = more(ear, {"head": [2, 4, 4], "chest": [2, 0, 0]})
    snort = more(stand, {"chest": [2, 0, 0], "head": [-3, -6, -4], "jaw": [12, 0, 0]}, L=("on", "body", (4.4, 13.0, 4.6), (.1, -.4, .9), (.3, -.9, -.2), .9))
    shoulder = {"pose": {"body": [-3, 4, 2, -.6, -.2, -.2], "chest": [-7, 8, 0], "head": [2, -8, 0]}, "feet": FEET, "R": ("at", (-6.6, 21.0, 6.6), (-.10, .62, -.78), (-.2, .76, .62)), "L": ("at", (12.6, 18.6, -2.0), (.1, -.25, .97), (.95, .2, 0), .95), "poleR": (.7, -.8, .1), "poleL": (.4, -.8, -.4), "wing": 1}
    swing = {"pose": {"body": [0, 0, 0, -.6, -.2, 0], "chest": [-2, 0, 0], "head": [-2, 0, 0]}, "feet": FEET, "R": ("at", (-10.0, 22.0, 8.0), (-.60, .55, .58), (.2, -.6, .7)), "L": ("at", (11.0, 15.0, 3.6), (.1, -.25, .97), (.9, -.3, 0), .95), "poleR": (.9, -.6, 0), "poleL": (.4, -.8, -.4), "wing": .8}
    shoulder1 = more(shoulder, {"chest": [-1, -4, 0], "head": [3, 4, 3]})
    P.once("signature", [s0, dict(ear, t=.14), dict(ear1, t=.24), dict(ear1, t=.34), dict(snort, t=.44), dict(swing, t=.54), dict(shoulder, t=.63, how="out"), dict(shoulder1, t=.76), dict(shoulder1, t=.80), dict(more(lifts, {}, R=("at", (-8.6, 21.0, 8.6), (-.30, .30, .90), (0, -.9, .3)), wing=.2), t=.88), end], 3.7, step=.1)

    # how he is found: sat down, the bad leg out before him, the blade against his shoulder
    SEAT = {"body": [-6, 0, 0, 0, -12.4, 0], "spine": [10, 0, 0], "chest": [14, 0, 0], "neck": [8, 0, 0], "head": [2, 10, 0]}
    sits = {"pose": SEAT, "feet": {"leg_l": [1.8, .1, 13.6, -8], "leg_r": [-1.4, 0, 6.6]}, "R": ("at", (-7.4, 7.4, 5.6), (.02, .98, -.16), (-.3, .1, .95)), "L": ONKNEE, "poleL": (1, 0, -.3), "poleR": (.9, -.2, -.6), "seat": 1}
    sits1 = more(sits, {"chest": [3, 0, 0], "head": [4, -4, 0]})
    P.loop("rest", [dict(sits, t=0), dict(sits1, t=.5), dict(sits, t=1)], 5.6, step=1.4)
    _gaits(k, P, stand)
    _dies(k, P, stand, sits, jolt)
    k.reach_bad = sorted({q[:q.index("@")] + q[q.index(" "):q.index(" by")] for q in P.bad if float(q.split()[-1]) > .9})


def _gaits(k, P, stand):
    """He limps: short on the left, the blade set down with it and his weight thrown over to the right."""
    L = k.geo["hip"] / 16
    k.clips["walk"] = {"stride": r(1.12 * L, 2), "legs": {"duty": .62, "lift": 1.8, "tuck": 21, "lift_of": {"leg_l": .5}, "contact": {"leg_l": 0, "leg_r": .46}}, "pose": {"body": [4, 0, 0, 0, -.8, 0]}}
    k.clips["run"] = {"stride": r(1.9 * L, 2), "legs": {"duty": .44, "lift": 3.0, "tuck": 24, "lift_of": {"leg_l": .7}, "contact": {"leg_l": 0, "leg_r": .44}}, "pose": {"body": [12, 0, 0, 0, -1.4, 0]}}
    import monster_kit as mk
    mk.fit_gait(k)
    away = lambda t, c: abs((t - c + .5) % 1 - .5)                    # noqa: E731
    bump = lambda t, c, w: max(0.0, math.cos(math.pi * away(t, c) / w)) if away(t, c) < w / 2 else 0.0      # noqa: E731
    for name in ("walk", "run"):
        c = k.clips[name]
        sink = (list(c["pose"]["body"]) + [0] * 6)[4]
        step, ms, n = c["stride"] * 16, [], 16
        for i in range(n + 1):
            t = i / n
            w, bad_, good = math.cos(math.tau * t), bump(t, .30, .62), bump(t, .76, .6)
            if name == "walk":
                off_ = .60
                if t % 1 < off_:
                    z, y = 12.4 - step * (t % 1), .25
                    v = (t % 1) / off_
                else:
                    v = (t % 1 - off_) / (1 - off_)
                    e = v * v * (3 - 2 * v)
                    z, y = lerp(12.4 - step * off_, 12.4, e), .25 + 2.2 * math.sin(math.pi * v)
                    v = 1 - v
                fz_ = lerp(5.4, 1.8, v * v * (3 - 2 * v))
                fy = y + math.sqrt(max(100.0, 19.1 ** 2 - (z - fz_) ** 2 - 1.4 ** 2))
                pose = {"body": [r(5 + 3 * bad_), r(5 * w), r(5.5 * bad_ - 2 * good), r(-1.1 * bad_ + .3 * good), r(sink - .9 * bad_ + .35 * good), 0], "spine": [5, 0, r(-1.5 * bad_)], "chest": [r(7 + 2 * bad_), r(-7 * w), r(-2 * bad_)], "neck": [2, 0, 0], "head": [r(-12 - 3 * bad_), r(3 * w), r(-2.5 * bad_)]}
                m = {"t": t, "pose": pose, "poleR": (1, .8, .3), "R": ("cane", (-7.9, fy, fz_), (-9.6, y, z), (0, -.4, -.9)), "L": ("at", (6.7 - .3 * bad_, 13.3 + .5 * good, 2.3 + 3.0 * w), (-.1, -.15 + .1 * w, 1), (.1, -1, -.1), .5), "poleL": (.12, -.1, -1)}
            else:
                pose = {"body": [r(13 + 4 * bad_), r(6 * w), r(6 * bad_ - 2 * good), r(-1.0 * bad_), r(sink - 1.2 * bad_ + .5 * good), 0], "spine": [6, 0, 0], "chest": [8, r(-9 * w), r(-2 * bad_)], "neck": [0, 0, 0], "head": [r(-20 - 4 * bad_), r(4 * w), r(-2 * bad_)]}
                m = {"t": t, "pose": pose, "R": ("at", (-7.3, 20.6 - .9 * bad_ + .5 * good, 7.6), (-.12, .55, -.83), (-.2, .8, .55)), "L": ("at", (7.4, 16.4 - .8 * bad_, 3.4 + 5.0 * w), (-.2, .3, 1), (.1, -.9, .5), .9), "poleR": (1, -.7, .1), "poleL": (.6, -.3, -.8)}
            m["wind"] = (r((8 if name == "walk" else 20) + 4 * math.cos(2 * math.tau * (t - .1))), r(3 * math.sin(math.tau * t)))
            ms.append(m)
        P.loop(name, [dict(m, how="lin") for m in ms], 1.0, step=1, clip={q: v for q, v in c.items() if q not in ("pose", "keys")})
        k.clips[name].pop("cycle_s", None)


def _dies(k, P, stand, sits, jolt):
    """He gets himself down by the blade, and lets it go. He tears the old bolt off its cord and looks at it. Then he draws the coat closed."""
    sy, fs = k.geo["sy"], k.geo["fs"]
    feet = {"leg_l": [1.8, .1, 13.6, -8], "leg_r": [-3.8, 0, 11.2, 0]}
    lies = ("lies", (-13.0, .45, 1.5), (-.35, 0, .94), (.94, 0, .35))
    bends = more_(stand, {"body": [6, 4, -4, .8, -6.4, -3.4], "chest": [12, 0, -4], "head": [2, 0, -4], "jaw": [10, 0, 0]}, feet={"leg_l": [2.0, 0, 9.0], "leg_r": [-1.2, 0, 3.0]}, R=("cane", (-9.2, 16.0, 9.6), (-10.8, .25, 20.2), (0, -.6, -.7)), L=("at", (8.6, 7.0, -4.0), (.2, 0, 1), (.2, -1, -.2), .1), poleR=(1, .8, .4))
    down = {"pose": more_(sits, {"chest": [4, 0, -4], "jaw": [6, 0, 0]})["pose"], "feet": feet, "R": ("at", (-12.6, 5.6, 5.4), (-.35, -.18, .92), (.3, -.9, -.1)), "L": ("at", (8.6, 1.6, -3.0), (.3, 0, 1), (.2, -1, 0), .05), "poleR": (1, .3, -.5), "poleL": (.7, .1, -.8), "seat": 1}
    lets = dict(down, R=("at", (-12.0, 4.4, 5.0), (-.35, 0, .94), (.3, -.9, -.1), .1), thing=lies)
    takes = {"pose": more_(sits, {"spine": [2, 0, 0], "chest": [2, 0, 0], "neck": [6, 0, 0], "head": [12, -8, 0]})["pose"], "feet": feet, "R": ("on", "chest", (-.2, sy - 4.0, fs + 3.3), (.35, .9, .1), (.9, -.35, .1), .8), "L": down["L"], "poleR": (1, -.5, -.2), "poleL": down["poleL"], "thing": lies, "seat": 1}
    tears = dict(takes, R=("on", "chest", (-1.6, sy - 5.4, fs + 6.6), (.35, .9, .1), (.9, -.35, .1), 1.0), bolt=1)
    looks = dict(more_(takes, {"head": [0, -6, 4], "chest": [-3, -4, 0]}), R=("on", "chest", (-1.0, sy - 3.4, fs + 7.8), (.1, .95, -.2), (.8, -.1, .5), .55), bolt=1)
    sinks = dict(more_(takes, {"chest": [-2, 2, 3], "head": [-6, 8, 2]}), R=("at", (-10.6, 2.3, 7.0), (-.4, .1, .9), (-.85, -.25, -.35), .30), bolt=1, poleR=(1, .1, -.6))
    grabs = dict(sinks, L=("on", "chest", (3.6, sy - 3.0, fs + 3.9), (-.2, .85, .3), (-.7, -.4, .5), .7), poleL=(1, -.5, -.2))
    draws = dict(more_(sinks, {"chest": [3, -4, 0], "head": [2, 0, 0]}), L=("on", "chest", (.3, sy - 3.6, fs + 4.2), (-.2, .9, .2), (-.9, -.2, .1), .95), shut=1, poleL=(1, -.4, 0))
    # and what is left of him goes over backwards, by its own weight, onto the coat
    tips = dict(more_(draws, {"body": [-34, 0, 4, 0, .3, 0], "spine": [2, 0, 0], "chest": [2, 0, 0], "neck": [8, 0, 0], "head": [10, -6, 4]}), R=("at", (-11.6, 4.0, 1.0), (-.5, .1, .85), (-.85, -.25, -.35), .30), poleR=(1, -.1, -.6))
    LAID = {"body": [-86, 0, 5, 0, -11.2, 0], "spine": [0, 0, 0], "chest": [2, 0, 0], "neck": [2, 0, 0], "head": [-2, -34, 6], "jaw": [7, 0, 0]}
    last = dict(tips, pose=LAID, R=("at", (-12.4, 1.7, -4.0), (-.55, .06, .83), (-.8, -.3, -.5), .22), poleR=(1, 0, -.2))
    hit = more_(last, {"body": [0, 0, 0, 0, 0, 0], "head": [7, 6, 0], "chest": [2, 0, 0]})
    P.once("dead", [dict(stand, t=0), dict(jolt, t=.05), dict(more_(bends, {"body": [-3, 0, 0, 0, 3.0, 1.6], "chest": [-7, 0, 0]}, feet={"leg_l": [1.8, 0, 6.6], "leg_r": [-.8, 0, .6]}, R=("at", (-9.2, 17.6, 8.0), (-.2, -.5, .85), (0, -.85, -.5))), t=.10), dict(bends, t=.145), dict(down, t=.215, how="in"), dict(down, t=.245), dict(lets, t=.28, how="in"), dict(takes, t=.36), dict(takes, t=.38), dict(tears, t=.51), dict(looks, t=.565), dict(looks, t=.625), dict(sinks, t=.70), dict(grabs, t=.75), dict(draws, t=.80), dict(draws, t=.825), dict(tips, t=.885, how="in"), dict(hit, t=.93, how="lin"), dict(last, t=.965), dict(last, t=1)], 8.4, step=.13)
    for c in sorted(k.clips):
        thin(k.clips[c])
        if k.clips[c].get("once"):
            whole(k.clips[c])
    _END["dead"] = copy.deepcopy(k.clips["dead"])
    _END["falls"] = [[.215, .8, .2], [.28, .45, .6], [.93, .7, .3]]


@end_of("boss_bandit_captain")
def _draws_the_coat(spec, clip, A):
    """No fall: he sits down by himself. What falls.py wrote is taken out for it."""
    if "dead" not in _END:
        boss_bandit_captain()
    own = copy.deepcopy(_END["dead"])
    clip["keys"][:] = own["keys"]
    clip.pop("pose", None)
    clip["cycle_s"], clip["even"] = own["cycle_s"], True
    spec["falls"] = copy.deepcopy(_END["falls"])
    A.done = []


def whole(c):
    """Every key says all of the pose: monster_kit.settle hands the last key of a wind-up on to the blow, and knows of no pose beside the keys."""
    base = c.pop("pose", {})
    used = sorted(set(base) | {n for q in c["keys"] for n in q["pose"]})
    six = lambda v: (list(v) + [0] * 6)[:6]                            # noqa: E731
    for q in c["keys"]:
        p = {n: [r(x + y, 2) for x, y in zip(six(base.get(n, [])), six(q["pose"].get(n, [])))] for n in used}
        q["pose"] = {n: v if any(v[3:]) else v[:3] for n, v in p.items() if any(v)}


def more_(m, pose=None, **kw):
    return dict(m, pose=mix(m["pose"], pose or {}), **kw)
