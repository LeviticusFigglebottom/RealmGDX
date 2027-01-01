"""What a great lord does besides fighting: how he is there before anybody comes, how he gets up, what the hall makes him do, how it ends.
The rules name these clips (LordShow.event); the numbers are agreed in docs/cloud/db/LORDS_THREE.md."""
import numpy as np

from lord_kit import Poser, euler_of
from monster_kit import mix


class Holder(Poser):
    """A Poser whose moments may say D=(which way the shaft in the left hand points, which way its face looks)."""

    WRIST = 62.0                                                      # how far the wrist gives to lay the fist round it, degrees

    def grip(self, q, m, d):
        """Turns the wrist till what the fist is shut round lies along `d`, the thumb to its far end; the arm follows."""
        pose, h, goal = q["pose"], self.names.index("hand_l"), m.get("L")
        for _ in range(3):
            pose["hand_l"] = [0, 0, 0]
            M = self.M(pose, q.get("feet"), q.get("attach", 0))
            H = M[h][:, :3]
            z = H[:, 2] / np.linalg.norm(H[:, 2])
            axis, c = np.cross(z, d), float(np.clip(z @ d, -1, 1))
            n = np.linalg.norm(axis)
            axis = axis / n if n > 1e-6 else H[:, 0]
            t = min(np.arccos(c), np.radians(self.WRIST))
            K = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
            T = np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K
            pose["hand_l"] = euler_of(H.T @ T @ H)
            if goal is None:
                break
            self.arm(pose, "l", goal, q.get("feet"), q.get("attach", 0), (pose["upper_arm_l"][:3], pose["lower_arm_l"]))
        q["off"] = round(float(np.degrees(np.arccos(c)) - np.degrees(t)), 1)

    def keys(self, name, moments):
        out = super().keys(name, moments)
        for m, q in zip(moments, out):
            if m.get("D"):
                d, e = (np.array(v, float) for v in m["D"])
                d /= np.linalg.norm(d)
                e = e - d * (e @ d)
                e /= np.linalg.norm(e)
                self.grip(q, m, d)
                M = self.M(q["pose"], q.get("feet"), q.get("attach", 0))
                q["pose"]["drum"] = euler_of(M[self.names.index("hand_l")][:, :3].T @ np.stack([np.cross(d, e), d, e], 1))
        for a, b in zip(out, out[1:]):                                # the short way round
            for bone in ("drum", "hand_l"):
                if bone not in a["pose"] or bone not in b["pose"]:
                    continue
                v, w = b["pose"][bone], a["pose"][bone]
                alts = [[x - 360 * round((x - y) / 360) for x, y in zip(alt, w)] for alt in (v, [180 - v[0], v[1] + 180, v[2] + 180])]
                b["pose"][bone] = [round(x, 2) for x in min(alts, key=lambda q: sum(abs(x - y) for x, y in zip(q, w)))]
        if any("off" in q for q in out):
            print(name, "the wrist falls short by", [q.pop("off", 0) for q in out])
        return out


THROW, THROW_S = .6, 1.5                                              # it leaves the hand .9 s after he begins
DRUM = 34.0                                                           # voxels from the hand to its far end


def troll_drum(k):
    """The piece of the hall he tears out: a broken shaft, as long as he is. It hangs in the left hand by its thin, cracked end."""
    g = k.life["points"]["weapon_l"]["at"]
    x, y, z = [float(v) for v in g]
    k.bone("drum", [x, y, z], "hand_l")
    k.slices("drum_core", "stone", "drum", [(y + 5, x, z, 2.9, 2.9), (y + 1, x + .3, z, 1.9, 2.0), (y - 4, x, z + .2, 1.7, 1.5)], c=.7, lopsided=True)
    k.slices("drum0", "stone", "drum", [(y + 17, x, z, 4.3, 4.3), (y + 4, x, z, 4.3, 4.3)], c=2.2, smooth=1, lopsided=True)
    k.slices("drum1", "stone", "drum", [(y + 30, x + .3, z, 4.4, 4.4), (y + 17.5, x + .3, z, 4.4, 4.4)], c=2.2, smooth=1, lopsided=True)
    k.slices("drum_ring", "stone", "drum", [(y + 32, x + .3, z, 5.0, 5.0), (y + 30, x + .3, z, 5.0, 5.0)], c=2.2, lopsided=True)
    k.slices("drum_end", "stone", "drum", [(y + DRUM + .6, x - .8, z, 2.2, 3.0), (y + 32, x + .3, z, 4.2, 4.2)], c=1.6, lopsided=True)
    for i in range(8):
        an = np.pi * 2 * i / 8 + .39
        s, c = np.sin(an), np.cos(an)
        for q, (a, b, w) in enumerate(((5, 16.5, 4.32), (18.5, 29.5, 4.42))):
            k.tube("drum_f%d%d" % (q, i), "stone_deep", "drum", [[x + s * w, y + a, z + c * w, .42, .1], [x + s * w, y + b, z + c * w, .42, .1]], up=[s, 0, c], lopsided=True)
    # the hand shut round it (its open fingers go while he has it: the coats): four over it from below, the thumb from above
    for i in range(4):
        zz = z - 2.65 + 1.77 * i
        k.tube("grip%d_l" % i, "skin", "hand_l", [[x + 3.0 * np.cos(np.radians(a)), y + 3.0 * np.sin(np.radians(a)), zz, w, w] for a, w in ((22, .95), (-28, .92), (-78, .88), (-128, .84), (-176, .70))], lopsided=True)
    k.tube("gripthumb_l", "skin", "hand_l", [[x + q * np.cos(np.radians(a)), y + q * np.sin(np.radians(a)), z + dz, w, w] for a, q, dz, w in ((66, 4.6, 2.4, 1.0), (92, 3.5, 3.3, .95), (134, 3.1, 3.2, .85), (172, 3.0, 2.8, .7))], lopsided=True)
    k.tint("stone_deep", .6, ["drum*"], spots={"scale": 1.7, "min": .56, "seed": 41})
    k.tint("stone_lite", .55, ["drum0", "drum1", "drum_ring"], spots={"scale": .9, "min": .64, "seed": 43})


def troll(k, stand, high, lord_osc):
    u, P = k.u, Holder(k)
    P.set_down["r"] = ["capital", "lower_arm_r"]
    six = lambda **q: dict(q)                                          # noqa: E731
    st = stand["pose"]
    # one of the hall's own pillars: straight, the stone arm up to the roof, the other close along him, the face let down into the chest
    col = {"pose": {"body": [-1, 0, 0, 0, .5 * u, 0], "spine": [-2, 0, 0], "chest": [-3, 0, 0], "head": [26, 0, 0]}, "feet": {"leg_l": [-1.6, 0, .4], "leg_r": [1.6, 0, .4]},
           "R": (-9.5, 68.0, 13.0), "L": (10.5, 13.0, 4.0)}
    p, f = P.held(col)
    k.loop("pillar", p, None, 4.0, feet=f)
    # the breath goes out of it, the stone comes down as a third leg, the hand to the ground, and he puts himself up between the two
    slack = dict(col, pose=mix(col["pose"], {"body": [5, 0, 0, 0, -1.2 * u, 0], "chest": [9, 0, 0], "head": [8, 0, 0], "jaw": [22, 0, 0]}), R=(-15.0, 60.0, 9.0), L=(11.5, 12.0, 6.0))
    comes = {"pose": {"body": [18, -6, 0, 0, -2.6 * u, 0], "spine": [10, 0, 0], "chest": [14, -8, 0], "head": [-6, 8, 0], "jaw": [10, 0, 0]}, "feet": {"leg_l": [.6, 0, 3.0], "leg_r": [-.4, 0, -1.6]},
             "R": (-17.0, 26.0, 24.0), "L": (13.0, 9.0, 13.0)}
    down = {"pose": {"body": [24, -6, 0, 0, -4.8 * u, 0], "spine": [12, 0, 0], "chest": [14, -8, 0], "head": [-10, 8, 0], "jaw": [6, 0, 0]}, "feet": {"leg_l": [1.6, 0, 3.6], "leg_r": [-1.4, 0, -3.0]},
            "R": (-15.0, .8, 18.0), "L": (12.0, 9.5, 17.0)}
    looks = dict(down, pose=mix(down["pose"], {"head": [-30, 0, 0], "body": [-3, 0, 0, 0, .6 * u, 0]}))
    heave = {"pose": {"body": [16, -6, 0, 0, -3.0 * u, 0], "spine": [10, 0, 0], "chest": [12, -8, -2], "head": [-32, 8, 2], "jaw": [34, 0, 0]}, "feet": {"leg_l": [1.0, 0, 3.4], "leg_r": [-1.0, 0, -3.0]},
             "R": (-13.5, .8, 16.0), "L": (15.0, 9.5, 14.0)}
    P.once("rise", [dict(col, t=0), dict(slack, t=.13), dict(slack, t=.20, pose=mix(slack["pose"], {"chest": [2, 0, 0], "head": [3, 0, 0]})), dict(comes, t=.34), dict(down, t=.46), dict(down, t=.52, pose=mix(down["pose"], {"body": [1, 0, 0, 0, -.5 * u, 0]})),
                    dict(looks, t=.64), dict(heave, t=.82), dict(stand, t=1)], 2.6)
    # he scrapes his foot: head down, the stone drawn back, the hind foot drags twice and digs in
    low = {"pose": {"body": [24, 0, 0, 0, -3.2 * u, -.6 * u], "spine": [10, 0, 0], "chest": [10, 0, 0], "head": [-30, 0, 0], "jaw": [8, 0, 0]}, "R": (-20.0, 9.0, -3.0), "L": (18.0, 13.0, 8.0)}
    foot = lambda z, y=0: {"leg_l": [1.4, 0, 5.0], "leg_r": [-1.4, y, z]}      # noqa: E731
    nod = lambda a, b=0: mix(low["pose"], {"head": [a, 0, 0], "body": [0, 0, 0, 0, b * u, b * u]})      # noqa: E731
    P.once("scrape", [dict(stand, t=0), dict(low, t=.18, feet=foot(-1.0, 1.4)), dict(low, t=.24, feet=foot(1.0)), dict(low, t=.42, feet=foot(-9.0), pose=nod(6, -.4)), dict(low, t=.50, feet=foot(-4.0, 3.0), pose=nod(2)), dict(low, t=.57, feet=foot(1.0)),
                      dict(low, t=.78, feet=foot(-9.5), pose=nod(8, -.6)), dict(low, t=1, feet=foot(-9.5), pose=nod(8, -1.2))], 1.3)
    # the run: all of him thrown forward, the stone arm swinging low beside him
    q, _ = P.held(dict(low, pose=mix(low["pose"], {"body": [2, 0, 0, 0, .6 * u, .8 * u], "jaw": [18, 0, 0]}), R=(-20.0, 11.0, 6.0), L=(17.0, 17.0, 12.0)))
    k.clips["charge"] = {"stride": 4.1, "legs": {"duty": .30, "lift": round(4.4 * u, 2), "tuck": 46, "contact": {"leg_l": 0, "leg_r": .5}}, "pose": q,
                         "osc": [{"bone": "body", "ch": "y", "amp": round(1.0 * u, 3), "k": 2, "at": .2}, {"bone": "body", "ch": "rz", "amp": 4.5, "at": .25}, {"bone": "body", "ch": "ry", "amp": 7}, {"bone": "chest", "ch": "ry", "amp": -12},
                                 {"bone": "head", "ch": "ry", "amp": 6}, {"bone": "upper_arm_r", "ch": "rx", "amp": 20, "at": .5}, {"bone": "upper_arm_l", "ch": "rx", "amp": 24}]}
    # both hands round it, down into the knees, out it comes, and up on the shoulder
    carry = {"pose": {"body": [5, 3, 3, 0, -1.8 * u, 0], "spine": [3, 0, 2], "chest": [6, 2, 4], "head": [-13, 2, -6]}, "feet": stand["feet"], "R": stand["R"], "L": (15.0, 28.0, 13.0), "D": ((.10, .52, -.85), (0, 1, .6))}
    hug = {"pose": {"body": [12, 34, 0, 0, -4.4 * u, .4 * u], "spine": [8, 8, 0], "chest": [12, 14, 0], "head": [-18, -16, 0], "jaw": [12, 0, 0]}, "feet": {"leg_l": [2.4, 0, -1.0], "leg_r": [-1.0, 0, 5.0]}, "R": (6.0, 26.0, 27.0), "L": (23.0, 14.0, 12.0), "D": ((0, 1, 0), (0, 0, 1))}
    pull = dict(hug, pose=mix(hug["pose"], {"body": [-12, 4, 0, 0, -1.8 * u, -1.8 * u], "chest": [-10, 4, 0], "head": [-6, 0, 0], "jaw": [26, 0, 0]}), L=(22.0, 13.0, 10.0), D=((-.05, 1, -.10), (0, 0, 1)))
    out = {"pose": {"body": [-10, 14, 6, 0, -2.0 * u, -2.2 * u], "spine": [-4, 4, 0], "chest": [-10, 8, 6], "head": [2, -10, -6], "jaw": [34, 0, 0]}, "feet": {"leg_l": [2.4, 0, -4.0], "leg_r": [-1.6, 0, 4.0]}, "R": (-15.0, 6.0, 15.0), "L": (20.0, 24.0, 14.0), "D": ((.25, .95, .12), (0, 0, 1))}
    P.once("tear", [dict(stand, t=0, D=((0, 1, 0), (0, 0, 1))), dict(hug, t=.22), dict(pull, t=.40), dict(pull, t=.52, pose=mix(pull["pose"], {"head": [0, 0, 6], "body": [0, 0, 3, 0, 0, 0]})), dict(out, t=.68), dict(carry, t=.88), dict(carry, t=1)], 1.6)
    # with it on his shoulder
    p, f = P.held(carry)
    k.loop("stand_c", p, [o for o in lord_osc if not o["bone"].startswith("upper_arm")], 4.6, feet=f)
    for n in ("walk", "run"):
        c = k.clips[n]
        held = dict(carry, pose=mix(carry["pose"], {"chest": [3 if n == "walk" else 10, 0, 0], "head": [-2 if n == "walk" else -7, 0, 0]}), R=(-13.5, 3.4, 12.0))
        q, _ = P.held(held)
        q["lower_arm_r"][0] -= 9
        k.clips[n + "_c"] = dict(c, pose=q, osc=[o for o in c["osc"] if o["bone"] != "upper_arm_l"])
    # the hall's own stone comes down before him
    up = {"pose": {"body": [-9, 10, -3, 0, -2.6 * u, -1.6 * u], "spine": [-4, 2, 0], "chest": [-12, 10, -6], "head": [10, -14, 6], "jaw": [22, 0, 0]}, "feet": {"leg_l": [2.0, 0, -4.6], "leg_r": [-1.6, 0, 4.6]}, "R": (-15.0, 4.0, 15.0), "L": (17.0, 45.0, 1.0), "D": ((-.12, .80, -.58), (0, .6, .8))}
    up1 = dict(up, pose=mix(up["pose"], {"body": [-3, 2, 0, 0, .4 * u, -.8 * u], "chest": [-4, 0, 0]}), L=(17.0, 46.0, -3.0), D=((-.10, .60, -.79), (0, .8, .6)))
    over = dict(up, pose=mix(up["pose"], {"body": [12, -6, 0, 0, 1.4 * u, 1.6 * u], "chest": [14, -8, 0]}), L=(13.0, 45.0, 16.0), D=((-.05, .72, .69), (0, -.7, .7)))
    hits = {"pose": {"body": [26, -8, 0, 0, -5.2 * u, 2.4 * u], "spine": [12, -4, 0], "chest": [22, -8, 0], "head": [-36, 8, 0], "jaw": [30, 0, 0]}, "feet": {"leg_l": [1.6, 0, 3.6], "leg_r": [-1.4, 0, -1.0]}, "R": (-17.0, 5.0, 8.0), "L": (8.0, 7.0, 31.0), "D": ((-.06, -.06, 1), (0, 1, 0))}
    LAND = .55
    P.once("rear_c", [dict(carry, t=0), dict(carry, t=.16, pose=mix(carry["pose"], {"body": [5, 0, 0, 0, -1.4 * u, 0], "chest": [6, 0, 0]}), L=(16.0, 25.0, 14.0)), dict(up, t=.55), dict(up, t=.82), dict(up1, t=1)], 1.4)
    P.once("strike_c", [dict(up1, t=0), dict(over, t=.30), dict(hits, t=LAND), dict(hits, t=.80), dict(carry, t=1)], .56)
    # low and all round, both arms out: it draws a ring
    wide = {"pose": {"body": [12, 26, 0, 0, -4.8 * u, -.6 * u], "spine": [6, 8, 0], "chest": [8, 18, 0], "head": [-18, -66, 0], "jaw": [14, 0, 0]}, "feet": {"leg_l": [3.2, 0, -5.0], "leg_r": [-3.0, 0, 5.0]}, "R": (-24.0, 24.0, 10.0), "L": (30.0, 19.0, -6.0), "D": ((.86, .02, -.5), (0, 1, 0))}
    ahead = {"pose": {"body": [14, -14, 0, 0, -4.6 * u, 1.2 * u], "spine": [8, -8, 0], "chest": [12, -14, 0], "head": [-26, 26, 0], "jaw": [24, 0, 0]}, "feet": wide["feet"], "R": (-22.0, 18.0, -4.0), "L": (8.0, 14.0, 31.0), "D": ((.12, -.10, 1), (0, 1, 0))}
    past = {"pose": {"body": [12, -38, 0, 0, -4.2 * u, 1.0 * u], "spine": [6, -12, 0], "chest": [8, -26, 0], "head": [-20, 56, 0], "jaw": [16, 0, 0]}, "feet": wide["feet"], "R": (-20.0, 14.0, -12.0), "L": (-9.0, 15.0, 25.0), "D": ((-.9, .04, .42), (0, 1, 0))}
    P.once("rear2_c", [dict(carry, t=0), dict(wide, t=.6), dict(wide, t=.82), dict(wide, t=1, pose=mix(wide["pose"], {"body": [2, 5, 0, 0, -.6 * u, 0]}))], 1.1)
    P.once("strike2_c", [dict(wide, t=0, pose=mix(wide["pose"], {"body": [2, 5, 0, 0, -.6 * u, 0]})), dict(ahead, t=LAND), dict(past, t=.78), dict(carry, t=1)], .58)
    # he throws it: turned side-on, the shaft laid level across behind his head, the stone arm under its far end. No blow stands so, and no shield
    # stops it. It leaves his hand at THROW of the clip; from there on he is drawn without it (the coats), so the hand may open
    side = {"pose": {"body": [-6, 44, -4, 0, -3.4 * u, -2.0 * u], "spine": [-4, 10, 0], "chest": [-12, 22, -6], "head": [8, -74, 4], "jaw": [26, 0, 0]}, "feet": {"leg_l": [2.0, 0, -6.4], "leg_r": [-1.4, 0, 5.4]}, "R": (-17.0, 46.0, -6.0), "L": (17.0, 46.0, -9.0), "D": ((-1, .16, .05), (0, .1, 1))}
    side1 = dict(side, pose=mix(side["pose"], {"body": [-4, 5, 0, 0, -.8 * u, -1.0 * u], "chest": [-4, 4, 0]}), D=((-1, .10, -.10), (0, .1, 1)))
    hurl = {"pose": {"body": [14, -18, 4, 0, -3.6 * u, 2.6 * u], "spine": [8, -6, 0], "chest": [14, -18, 4], "head": [-22, 30, -4], "jaw": [36, 0, 0]}, "feet": {"leg_l": [1.8, 0, 5.4], "leg_r": [-1.4, 0, -2.6]}, "R": (-20.0, 26.0, -2.0), "L": (9.0, 44.0, 25.0), "D": ((-.72, .22, .66), (.6, 0, .7))}
    after = dict(hurl, pose=mix(hurl["pose"], {"body": [10, -14, 0, 0, -1.4 * u, .6 * u], "chest": [10, -14, 0], "head": [-8, 20, 0], "jaw": [-14, 0, 0]}), R=(-20.0, 14.0, 4.0), L=(-4.0, 17.0, 28.0), D=((-.6, -.5, .6), (0, .5, .5)))
    P.once("throw_c", [dict(carry, t=0), dict(side, t=.24), dict(side, t=.44), dict(side1, t=.52), dict(hurl, t=THROW), dict(after, t=.76), dict(stand, t=1, D=((0, 1, 0), (0, 0, 1)))], THROW_S)
    k.extra["throws"] = {"clip": "throw_c", "at": THROW, "bone": "drum"}
    k.clips.pop("idle", None)                                         # 31 is all a body may have, and nobody sees him idle: he is a pillar, or asleep, or awake
    P.once("hurt_c", [dict(carry, t=0), dict(carry, t=.35, pose=mix(carry["pose"], {"body": [-5, 6, 4, 0, -.4 * u, -1.0 * u], "chest": [-8, 6, 5], "head": [-10, -14, 8], "jaw": [24, 0, 0]})), dict(carry, t=1)], .36)
    lean = {"pose": {"body": [16, 4, 4, 0, -5.6 * u, .2 * u], "spine": [8, 0, 0], "chest": [16, 4, 4], "head": [18, -6, 6], "jaw": [22, 0, 0]}, "feet": {"leg_l": [2.0, 0, 5.0], "leg_r": [-1.6, 0, -5.0]}, "R": (-13.0, .8, 17.0), "L": (17.0, 18.0, 17.0), "D": ((.35, .10, -.93), (0, 1, 0))}
    P.once("reel_c", [dict(carry, t=0), dict(carry, t=.14, pose=mix(carry["pose"], {"body": [-14, 6, 6, 0, 0, -2 * u], "chest": [-12, 6, 6], "head": [-10, -8, 8], "jaw": [28, 0, 0]})), dict(lean, t=.38), dict(lean, t=.58, pose=mix(lean["pose"], {"chest": [4, 0, 0], "head": [8, 0, 0]})), dict(lean, t=.76), dict(carry, t=1)], 2.0)
    # the end: one knee, the head goes back into the light, both arms up under what is left of the roof, and there he stays
    knee = {"pose": {"body": [6, 0, 0, 0, -7.0 * u, 0], "spine": [6, 0, 0], "chest": [10, 0, 0], "head": [22, 0, 0], "jaw": [16, 0, 0]}, "feet": {"leg_l": [1.8, 0, 8.5], "leg_r": [-1.8, 8.6, -10.0, 66]}, "R": (-14.0, 6.0, 17.0), "L": (13.0, 8.0, 17.0)}
    light = dict(knee, pose=mix(knee["pose"], {"body": [-8, 0, 0, 0, .2 * u, 0], "chest": [-14, 0, 0], "head": [-66, 0, 0], "jaw": [4, 0, 0]}), R=(-15.0, 20.0, 18.0), L=(16.0, 19.0, 17.0))
    bears = dict(knee, pose=mix(knee["pose"], {"body": [-6, 0, 0, 0, .8 * u, 0], "chest": [-12, 0, 0], "head": [-58, 0, 0], "jaw": [-6, 0, 0]}), R=(-13.0, 49.0, 11.0), L=(14.0, 46.0, 10.0))
    P.once("to_stone", [dict(stand, t=0), dict(stand, t=.10, pose=mix(st, {"body": [-6, 4, 3, 0, 0, -1.4 * u], "chest": [-10, 4, 4], "head": [-8, -6, 6], "jaw": [26, 0, 0]})), dict(knee, t=.34), dict(knee, t=.44, pose=mix(knee["pose"], {"chest": [4, 0, 0], "head": [4, 0, 0]})),
                        dict(light, t=.62), dict(bears, t=.84), dict(bears, t=1)], 3.0)
    k.extra.update(still={"pillar": 1, "rise": -1, "to_stone": 1}, ends=["to_stone"], tears=.4)
    return P.bad


def dragon(k, once, s0, both, w, blow, over, draw, lf):
    """The hall of the roost: it comes in over him, lands, asks for what was taken, breathes over a fan of the floor, stands open
    after it, goes up, and at the end lays its head on what it slept on. `w`: the poses of its wings (up, half, show, flat, fold, trail)."""
    u, C, T = k.u, k.clips, k.geo["tails"]
    lie = lambda **q: q                                               # noqa: E731
    tail = lambda x, y=0: {n: [round(x / len(T), 2), round(y / len(T), 2), 0] for n in T}      # noqa: E731
    out = dict(w["show"], **w["spread"])                              # both wide open, the torn one lower than the other
    tuck = {"fore_l": [0, 9.0 * u, -4.0 * u, 70], "fore_r": [0, 9.0 * u, -4.0 * u, 70], "hind_l": [0, 9.0 * u, -8.0 * u, 80], "hind_r": [0, 9.0 * u, -8.0 * u, 80]}
    air = mix({"body": [4, 0, 0], "chest": [2, 0, 0], "neck1": [26, 0, 0], "neck2": [26, 0, 0], "head": [-24, 0, 0], "jaw": [4, 0, 0]}, out, tail(-6))
    k.loop("glide", both(air), [{"bone": "body", "ch": "rz", "amp": 4.0}, {"bone": "body", "ch": "y", "amp": round(.5 * u, 2), "k": 2}, {"bone": "neck1", "ch": "ry", "amp": 6.0, "at": .2}, {"bone": "head", "ch": "ry", "amp": 7.0, "at": .3},
                                 {"bone": "wing0_l", "ch": "rz", "amp": 5.0, "k": 2}, {"bone": "wing0_r", "ch": "rz", "amp": -5.0, "k": 2}] + [{"bone": n, "ch": "ry", "amp": 4.0, "at": .1 * i} for i, n in enumerate(T)], 3.2, feet=tuck)
    # it brakes with all it has, takes the floor with the hind feet first, and goes deep into its legs
    flare = mix({"body": [-34, 0, 0], "chest": [-8, 0, 0], "neck1": [24, 0, 0], "neck2": [34, 0, 0], "head": [-8, 0, 0], "jaw": [26, 0, 0]}, w["up"], w["half"], tail(88))
    ff = {"hind_l": [.8 * u, 2.4 * u, 3.0 * u, -14], "hind_r": [-.8 * u, 2.4 * u, 3.0 * u, -14], "fore_l": [.8 * u, 7.0 * u, 3.0 * u, 20], "fore_r": [-.8 * u, 7.0 * u, 3.4 * u, 20]}
    sits = mix({"body": [6, 0, 0, 0, -4.2 * u, 1.0 * u], "chest": [6, 0, 0], "neck1": [24, 0, 0], "neck2": [16, 0, 0], "head": [-24, 0, 0], "jaw": [34, 0, 0]}, out, tail(10))
    once("land", [(0, air, tuck), (.38, flare, ff), (.57, mix(flare, {"body": [8, 0, 0, 0, -2.0 * u, 0]}), dict(ff, hind_l=[.8 * u, 0, 0], hind_r=[-.8 * u, 0, 0])), (.71, sits, lf), (.80, mix(sits, {"body": [0, 0, 0, 0, 1.0 * u, 0]}), lf), (1, s0, {})], 1.4)
    # it waits for its own: down before him, the head laid over to look with one eye, then with the other
    asks = mix({"body": [7, 0, 0, 0, -2.4 * u, .6 * u], "chest": [5, 0, 0], "neck1": [42, 0, 0], "neck2": [24, 0, 0], "head": [-40, 0, 0], "jaw": [3, 0, 0]}, w["fold"], w["trail"], tail(10, 20))
    k.loop("offer", both(asks), [{"bone": "head", "ch": "rz", "amp": 13.0, "at": .1}, {"bone": "head", "ch": "ry", "amp": 9.0, "at": .35}, {"bone": "neck2", "ch": "ry", "amp": 6.0, "at": .3}, {"bone": "chest", "ch": "rx", "amp": 1.6, "k": 2}, {"bone": "jaw", "ch": "rx", "amp": 2.0, "k": 2, "at": .3}]
           + [{"bone": n, "ch": "ry", "amp": 5.0, "at": .12 * i} for i, n in enumerate(T)], 5.0, feet=lf)
    # the fire comes up from the breast into the head, and goes out over the floor from one side to the other and back
    draw = mix(draw, tail(30))
    once("breath_in", [(0, s0, {}), (.42, mix(draw, {"neck1": [8, 0, 0]}), {}), (.72, draw, {}), (.90, mix(draw, {"body": [-3, 0, 0, 0, 0, -.6 * u], "chest": [-4, 0, 0], "jaw": [8, 0, 0]}), {}), (1, mix(draw, {"body": [-1, 0, 0], "jaw": [12, 0, 0]}), {})], 1.8)
    away = mix(blow, {"neck1": [0, 6, 0], "neck2": [0, 6, 0], "head": [0, 4, 0]})
    once("breath_out", [(0, mix(draw, {"body": [-1, 0, 0], "jaw": [12, 0, 0]}), {}), (.10, away, lf), (.44, over, lf), (.78, mix(away, {"neck1": [0, -6, 0]}), lf), (.90, mix(blow, {"neck1": [6, -14, 0], "jaw": [-22, 0, 0], "neck2": [4, -12, 0], "head": [0, -8, 0]}), lf), (1, mix(blow, {"neck1": [14, -14, 0], "neck2": [10, -12, 0], "head": [6, -10, 0], "jaw": [-28, 0, 0]}), lf)], 2.5)
    # empty: the neck hangs, the sides go like bellows
    spent = mix({"body": [7, 0, 0, 0, -2.2 * u, .6 * u], "chest": [5, 0, 0], "neck1": [35, 0, 0], "neck2": [26, 0, 0], "head": [-14, 0, 5], "jaw": [24, 0, 0]}, w["show"], w["trail"], tail(8))
    k.loop("open", both(spent), [{"bone": "chest", "ch": "rx", "amp": 3.4, "k": 2}, {"bone": "body", "ch": "y", "amp": round(.35 * u, 2), "k": 2, "at": .1}, {"bone": "neck1", "ch": "rx", "amp": 3.0, "k": 2, "at": .2}, {"bone": "head", "ch": "rx", "amp": 4.0, "k": 2, "at": .3},
                                 {"bone": "jaw", "ch": "rx", "amp": 5.0, "k": 2, "at": .4}, {"bone": "head", "ch": "ry", "amp": 5.0}], 2.0, feet=lf)
    # up: down into its legs with the wings high, and off them as the wings come down
    coil = mix({"body": [-4, 0, 0, 0, -5.0 * u, -1.2 * u], "chest": [-4, 0, 0], "neck1": [16, 0, 0], "neck2": [26, 0, 0], "head": [-8, 0, 0], "jaw": [10, 0, 0]}, w["up"], w["half"], tail(8))
    off = mix({"body": [-24, 0, 0, 0, 3.0 * u, 1.0 * u], "chest": [-4, 0, 0], "neck1": [8, 0, 0], "neck2": [24, 0, 0], "head": [2, 0, 0], "jaw": [30, 0, 0]}, w["flat"], w["half"], tail(40))
    once("up", [(0, s0, {}), (.34, coil, {}), (.44, coil, {}), (.66, off, {"hind_l": [.6 * u, .8 * u, -1.6 * u, 34], "hind_r": [-.6 * u, .8 * u, -1.6 * u, 34], "fore_l": [0, 6.0 * u, 1.0 * u, 40], "fore_r": [0, 6.0 * u, 1.0 * u, 40]}), (1, air, tuck)], 1.2)
    # the end: the forelegs go first; it looks at him once more, puts its head down on the heap, and the fire goes out of it
    knees = mix({"body": [10, 0, -3, 0, -3.4 * u, .8 * u], "chest": [6, 0, 0], "neck1": [14, 8, 0], "neck2": [30, 6, 0], "head": [-30, 0, 4], "jaw": [20, 0, 0]}, w["show"], w["trail"], tail(6, 10))
    belly = mix({"body": [3, 0, -4, 0, -7.4 * u, 1.2 * u], "chest": [2, 0, 0], "neck1": [30, 10, 0], "neck2": [24, 8, 0], "head": [-30, 0, 4], "jaw": [14, 0, 0]}, w["flat"], w["trail"], tail(26, 20))
    looks = mix(belly, {"neck1": [-20, 0, 0], "neck2": [-6, 0, 0], "head": [14, -6, 0], "jaw": [-6, 0, 0]})
    laid = mix(belly, {"body": [0, 0, -2, 0, -.2 * u, 0], "neck1": [22, 6, 0], "neck2": [-8, 8, 0], "head": [-32, 6, 6], "jaw": [-6, 0, 0]}, tail(-24, 16))
    laid.update({n: [round(x + .72 * (x - y), 2) for x, y in zip((v + [0, 0, 0])[:3], (w["show"][n] + [0, 0, 0])[:3])] for n, v in w["flat"].items()})      # the good wing is let go and comes to the floor
    kf = {"fore_l": [2.4 * u, 1.4 * u, 2.6 * u], "fore_r": [-2.0 * u, .8 * u, 1.6 * u]}
    bf = {"fore_l": [4.0 * u, 3.2 * u, 5.4 * u], "fore_r": [-3.6 * u, 3.0 * u, 4.0 * u], "hind_l": [2.4 * u, 0, 3.0 * u], "hind_r": [-2.4 * u, 0, 2.0 * u]}
    once("lie_down", [(0, s0, {}), (.10, mix(s0, {"body": [-3, 0, 5, 0, -1.0 * u, -1.0 * u], "neck1": [-10, 8, 0], "head": [8, 0, 6], "jaw": [24, 0, 0]}), {}), (.24, knees, kf), (.31, mix(knees, {"body": [1, 0, 0, 0, -.6 * u, 0]}), kf), (.44, belly, bf), (.56, looks, bf), (.64, looks, bf),
                      (.80, laid, bf), (.87, mix(laid, {"chest": [-2, 0, 0], "jaw": [6, 0, 0]}), bf), (.95, mix(laid, {"chest": [1, 0, 0], "body": [0, 0, 0, 0, -.3 * u, 0]}), bf), (1, mix(laid, {"chest": [1, 0, 0], "body": [0, 0, 0, 0, -.3 * u, 0]}), bf)], 8.0)
    k.extra.update(draws=["breath_in"], cools=["breath_out"], ends=["lie_down"],
                   fire={"clip": "breath_out", "bone": "head", "lips": [0, -4.9, 10.1]})          # LordFire: from here it comes


def leap(spec):
    """Off the ledge the dragon sleeps on, all of the way down (RoostBeast.LEAP_S): out from under the rock on its belly with the wings
    laid as in sleep, for there is no more air over its bed than it needs asleep; over the edge they open level, it brakes, and goes
    deep into its legs. Made of its finished clips, as they are drawn, so that it begins as it lay and ends as it lands."""
    C = spec["clips"]
    six = lambda v: (list(v) + [0.0] * 6)[:6]                         # noqa: E731
    lies, glide, land = C["rest"], C["glide"], C["land"]["keys"]
    level = C["lie_down"]["keys"][-1]["pose"]                         # both wings on the floor, level from the shoulder

    def between(a, b, t, only=""):
        return {n: [round(x + (y - x) * t, 2) for x, y in zip(six(a.get(n, [])), six(b.get(n, [])))] for n in sorted(set(a) | set(b)) if n.startswith(only)}

    def key(t, pose, feet):
        return {"t": t, "pose": pose, "feet": {n: [round(float(x), 3) for x in v] for n, v in feet.items()}}
    bed, u = lies["pose"], spec_unit(spec)
    head = {"neck1": [64, 0, 0], "neck2": [-36, 0, 0], "head": [-50, 0, 0], "jaw": [2, 0, 0], "chest": [2, 0, 0]}
    slink = dict(bed, **{n: six(v) for n, v in head.items()})
    slink["body"] = [2, 0, 0, 0, bed["body"][4] + .4 * u, 2.0 * u]
    push = dict(slink, body=[8, 0, 0, 0, bed["body"][4] + 1.4 * u, 4.0 * u], jaw=six([10]))
    push.update({n: [round(six(bed.get(n, []))[0] * .3, 2), round(six(bed.get(n, []))[1] * .3, 2), 0, 0, 0, 0] for n in bed if n.startswith("tail")})
    # no wider than the hall: forty metres of wing do not go into a sink of thirty-four, and at the edge there is less yet
    laid = C["stand"]["pose"]
    wings = between(laid, level, .38, "wing")
    opens = dict(between(push, glide["pose"], .6), **between(laid, level, .12, "wing"))
    air = dict(glide["pose"], **wings)
    brakes = dict(between(glide["pose"], land[2]["pose"], .8), **between(wings, land[3]["pose"], .2, "wing"))
    # it rears back to brake, and the torn wing trails behind it: held up from the shoulder, or its tip goes through the floor of the sink
    brakes["wing0_l"] = [round(x + y, 2) for x, y in zip(six(brakes["wing0_l"]), (12, 0, 20, 0, 0, 0))]
    sits = [dict(land[i]["pose"], **between(laid, level, .3, "wing")) for i in (3, 4)]
    feet = lies["feet"]
    crawl = {n: [v[0] * 1.3, v[1] + (.0 if n[0] == "h" else .2 * u), v[2] + (2.2 * u if n[0] == "f" else .6 * u)] for n, v in feet.items()}
    shove = {n: [v[0] * 1.2, v[1] + (2.0 * u if n[0] == "f" else 0), v[2] + (3.0 * u if n[0] == "f" else -3.0 * u), 30] for n, v in feet.items()}
    # the torn wing goes from laid to level past the breast: straight from the one to the other it would stand up like a sail
    past = dict(between(push, opens, .5), **{n: v for n, v in between(push, opens, .3, "wing").items() if n.endswith("_l")})
    past["wing0_l"] = six([22, 62, -60])
    lets = {n: [round((x + y) * .5, 3) for x, y in zip(shove[n], (list(glide["feet"][n]) + [0])[:4])] for n in feet}
    keys = [key(0, bed, feet), key(.14, slink, crawl), key(.28, push, shove), key(.35, past, lets), key(.42, opens, glide["feet"]), key(.62, air, glide["feet"]), key(.82, brakes, land[1]["feet"]),
            key(.93, sits[0], land[3]["feet"]), key(1, sits[1], land[4]["feet"])]
    C["leap"] = {"once": True, "cycle_s": 1.3, "keys": keys}
    return spec


def spec_unit(spec):
    """The measure its clips are written in: in the glide the hind feet are drawn up by nine of it."""
    return spec["clips"]["glide"]["feet"]["hind_l"][1] / 9.0
