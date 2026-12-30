"""The wolf's coat, laid over data/creatures/wolf.json, which is corrected by hand since make_species wrote it: a dark saddle, a pale
belly, cheeks and inner legs, tan legs, a ruff and cheeks that break the outline, breeches, tufts at elbow and hock, a brush with a
dark tip; and his height, .8 m at the shoulder. Run again it changes nothing:
    python -B tools/creatures/coat_of_wolf.py          (then bake: only=wolf,dog,fox)"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE]
from make_species import dump      # noqa: E402

F = os.path.join(HERE, "..", "..", "data", "creatures", "wolf.json")
SIZE = .82
COLORS = {"coat": "#7b7061", "deep": "#37322c", "light": "#ab9d85", "points": "#9a8162", "cream": "#cfc3ab", "fur": "#6d6253", "paw": "points", "inner": "#8a7462", "maw": "#6b2f2c"}
COATS = {"timber": {}, "dark": {"colors": {"coat": "#4c4743", "deep": "#211f1f", "light": "#756b5f", "fur": "#3f3a37", "points": "#5e5144", "cream": "#8f8370"}},
         "tawny": {"colors": {"coat": "#8a6f52", "deep": "#46362a", "light": "#b89c78", "fur": "#775d43", "points": "#a37a52", "cream": "#d8c6a4"}}}


def tuft(name, bone, root, tip, w, h, mat="fur", on=None, sag=.0, under=.0):
    """A clump of long hair: from under the coat at `root` to a point at `tip`; w, h: half its width (x) and thickness."""
    mid = [root[i] + (tip[i] - root[i]) * .5 for i in range(3)]
    mid[1] += sag
    root = [root[0] - under, root[1], root[2]]                    # it grows out of the coat: no front edge stands off it
    d = {"name": "tuft_" + name, "mat": mat, "bone": bone}
    if on:
        d["on"] = on
    if name.endswith("_l"):
        d["mirror"] = True
    d["tube"] = [[round(v, 2) for v in q] for q in ([*root, w, h], [*mid, w * .92, h * .8], [*tip, w * .12, h * .12])]
    d["up"] = [0, 0, 1]
    return d


def tufts():
    out = [
        # the ruff: three rows down each side of the neck, every row lying over the next one behind it, its points on the coat and not off it
        tuft("ruff0_l", "neck2", [1.15, 16.0, 8.9], [1.6, 15.35, 5.6], .95, .8, under=.6),
        tuft("ruff1_l", "neck2", [1.75, 14.6, 9.2], [2.2, 13.2, 5.9], .8, 1.15, under=.6),
        tuft("ruff2_l", "neck2", [1.45, 13.0, 9.4], [1.8, 10.9, 6.9], .8, 1.05, under=.6),
        tuft("ruff3_l", "neck1", [1.75, 15.6, 6.9], [1.95, 14.7, 2.6], .9, 1.0, under=.6),
        tuft("ruff4_l", "neck1", [2.15, 13.6, 7.2], [2.45, 11.7, 3.2], .8, 1.35, under=.6),
        tuft("ruff5_l", "neck1", [1.6, 11.6, 7.9], [1.9, 10.1, 4.8], .8, 1.1, under=.6),
        tuft("breast0", "neck1", [0, 11.6, 8.9], [0, 9.5, 7.2], 1.25, .8),
        tuft("breast1", "chest", [0, 10.4, 7.6], [0, 8.8, 5.2], 1.1, .8),
        # the hair that stands along the withers, and lies down behind them
        tuft("withers0", "chest", [0, 15.0, 4.4], [0, 15.0, .2], 1.0, .55),
        tuft("withers1", "body", [0, 14.4, 1.0], [0, 14.6, -2.6], .9, .5),
        # belly, breeches, elbow and hock
        tuft("belly0", "chest", [0, 9.5, 4.2], [0, 9.1, -.4], 1.5, .55),
        tuft("belly1", "body", [0, 10.4, 1.2], [0, 9.6, -2.8], 1.4, .5),
        tuft("breech0_l", "hind_l0", [1.45, 11.6, -7.0], [1.6, 8.6, -8.1], .85, .95),
        tuft("breech1_l", "hind_l1", [1.45, 9.2, -5.9], [1.55, 6.2, -7.1], .75, .85),
        tuft("hock_l", "hind_l2", [1.5, 4.5, -7.5], [1.5, 2.4, -8.35], .46, .55),
        tuft("elbow_l", "fore_l1", [1.6, 7.6, 3.2], [1.85, 5.5, 2.2], .5, .7),
        # cheeks, on the head's own frame: long hair behind the jaw, two points
        tuft("cheek0_l", "head", [1.55, .1, .9], [1.95, -1.0, -1.9], .4, 1.0, on="head", under=.35),
        tuft("cheek1_l", "head", [1.2, -.9, 1.0], [1.45, -2.3, -1.2], .42, .85, on="head", under=.35),
        # the brush, ragged below
        tuft("brush0", "tail1", [0, 11.6, -10.3], [0, 8.3, -12.6], .85, .7),
        tuft("brush1", "tail1", [0, 11.0, -9.8], [0, 7.5, -9.9], .8, .7),
        tuft("brush2", "tail2", [0, 8.4, -11.6], [0, 5.8, -12.9], .8, .7),
    ]
    return out


BODY = ["torso", "neck"]
HAIR = ["tuft_ruff*", "tuft_withers*", "tuft_breech*", "tuft_brush*", "hackles", "tail"]


def paint():
    p = []

    def t(color, a, parts, **kw):
        p.append(dict({"color": color, "a": a, "parts": parts}, **kw))
    # tan from the flank down, then the pale underside, then the saddle over all of it
    t("points", .55, ["torso"], y=[8.0, 12.2], soft=1.2)
    t("light", .5, BODY + ["hind_*", "fore_*", "tuft_ruff*", "tuft_breech*"], spots={"scale": 1.0, "min": .58, "seed": 3, "stretch": [1, 1, .55]})
    t("points", .8, ["fore_*", "hind_*"], y=[-1, 7.4], soft=2.4)
    t("cream", .85, ["torso"], n=[0, -1, 0], nmin=.15, soft=.6)
    t("cream", .75, ["torso"], y=[-9, 10.0], soft=1.0)
    t("cream", .8, ["fore_*", "hind_*"], n=[-1, 0, 0], nmin=.45, y=[2.0, 99])
    t("cream", .7, ["neck"], space="part", y=[-9, -.9], soft=1.0)
    t("cream", .85, ["tuft_breast*", "tuft_belly*", "tuft_ruff2*", "tuft_ruff5*"])
    t("light", .3, ["tuft_ruff1*", "tuft_ruff4*"])
    t("light", .6, ["tuft_hock*", "tuft_elbow*", "tuft_breech*"])
    t("deep", .55, ["fore_*"], n=[0, 0, 1], nmin=.6, y=[1.4, 7.0], ax=[1.2, 1.7], soft=.5)
    t("deep", .82, BODY, n=[0, 1, 0], nmin=.05, y=[12.9, 99], soft=.9)
    t("deep", .7, BODY + ["hind_*"], y=[11.6, 99], spots={"scale": .8, "min": .56, "seed": 12, "stretch": [1, 1, .4]}, soft=1.0)
    t("deep", .8, ["tuft_withers*", "hackles", "tuft_ruff0*", "tuft_ruff3*"], spots={"scale": .8, "min": .36, "seed": 5, "stretch": [1, 1, .4]})
    # the tail: grizzled above, pale below, black at its end
    t("light", .5, ["tail", "tuft_brush*"], spots={"scale": .7, "min": .55, "seed": 8})
    t("cream", .5, ["tail"], n=[0, -.5, 1], nmin=.4)
    t("deep", .6, ["tail"], n=[0, .4, -1], nmin=.45)
    t("deep", .95, ["tail", "tuft_brush*"], y=[-99, 7.4], soft=.8)
    # the face: a dark brow and bridge, pale cheeks, lips and spots over the eyes
    t("deep", .65, ["head"], space="part", n=[0, 1, 0], nmin=.4, z=[-2, 4.85])
    t("light", .7, ["head"], space="part", y=[-.6, .5], z=[-1, 1.6], soft=.4)
    t("cream", .95, ["head"], space="part", y=[-3, -.35], z=[-.6, 5.05], soft=.35)
    t("cream", .95, ["chin"])
    t("maw", .95, ["chin"], n=[0, 1, 0], nmin=.6)
    t("maw", .95, ["head"], space="part", n=[0, -1, 0], nmin=.75, z=[2.0, 4.8])
    t("cream", .85, ["tuft_cheek*"])
    t("deep", .55, ["tuft_cheek*"], space="part", y=[.1, 9], soft=.3)
    t("deep", .95, ["head"], space="part", ax=[1.0, 3], y=[-.02, .85], z=[1.7, 2.9])
    t("light", .75, ["head"], space="part", ax=[.8, 1.4], y=[1.0, 1.6], z=[1.5, 2.2], soft=.15)
    t("skin", .9, ["head", "chin"], space="part", z=[5.1, 99], soft=.18)
    t("inner", 1, ["ear_*"], space="part", n=[0, -1, 0], nmin=.5, ax=[0, .37], z=[.2, 1.76])
    t("deep", .85, ["ear_*"], space="part", n=[0, 1, 0], nmin=.3, z=[.9, 9], soft=.4)
    p.append({"color": "eye_lit", "a": 1, "mats": ["eye"], "space": "part", "y": [-.05, 9], "z": [-.02, .2]})
    return p


# The dog and the fox have their markings already; they are given the long hair that breaks the outline. Their bodies are the wolf's
# plan at another measure: (across, up, along, the head's own, how long the hair is).
KIN = {"dog": ((.62, .60, .66, .72, .74), ("ruff", "breast", "breech", "withers0", "elbow"), {"breast": ("white", 1.0), "ruff2": ("white", .95), "ruff5": ("white", .95), "ruff1": ("white", .5)}, "coat"),
       "fox": ((.52, .455, .50, .60, .95), ("ruff", "breast", "breech", "cheek"), {"breast": ("light", .95), "ruff2": ("light", .9), "ruff5": ("light", .9), "cheek1": ("light", .95), "cheek0": ("light", .6), "breech": ("deep", .4)}, "coat")}


EYE = {"dog": 1.0, "fox": .74}          # how far out the eyes sit: in the skull, not on it
FLAT = {"dog": 1.1, "fox": 1.3}         # how near to the neck the tips of the ruff lie
LIFT = {("dog", "neck2"): (0, 1.45, -.75), ("dog", "neck1"): (0, .55, -.35)}      # the dog carries its neck steeper


def kin(sid):
    (kx, ky, kz, kh, long), names, tints, mat = KIN[sid]
    path = os.path.join(HERE, "..", "..", "data", "creatures", sid + ".json")
    raw = open(path, encoding="utf-8", newline="").read()
    d = json.loads(raw)
    d["parts"] = [q for q in d["parts"] if not q["name"].startswith("tuft_")]
    for q in tufts():
        if not q["name"][5:].startswith(names):
            continue
        on = "on" in q
        k = (kh, kh, kh) if on else (kx, ky, kz)
        a = q["tube"][0]
        q["tube"] = [[round((a[i] + (g[i] - a[i]) * long) * k[i] + LIFT.get((sid, q["bone"]), (0, 0, 0))[i], 2) for i in range(3)] + [round(g[3] * k[0], 2), round(g[4] * (kh if on else (ky + kz) / 2) * .72, 2)] for g in q["tube"]]
        if q["name"].startswith("tuft_ruff"):
            q["tube"][2][0] = round(q["tube"][2][0] * FLAT[sid], 2)
            q["tube"][1][0] = round(q["tube"][1][0] * (1 + FLAT[sid]) / 2, 2)
        q["mat"] = mat
        d["parts"].append(q)
    for q in d["parts"]:
        if q["name"] == "eye_l":
            q["at"][0] = EYE[sid]
    d["paint"] = [q for q in d["paint"] if not str((q.get("parts") or [""])[0]).startswith("tuft_")]
    d["paint"] += [{"color": c, "a": a, "parts": ["tuft_" + n + "*"]} for n, (c, a) in tints.items()]
    s = dump(d) + "\n"
    open(path, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if "\r\n" in raw else s)
    print(sid + ":", len(d["parts"]), "parts")


def main():
    for sid in KIN:
        kin(sid)
    raw = open(F, encoding="utf-8", newline="").read()
    d = json.loads(raw)
    d["parts"] = [q for q in d["parts"] if not q["name"].startswith("tuft_")] + tufts()
    for q in d["parts"]:
        if q["name"] == "tail":              # a brush: thin at the root, thick in the middle, to a point
            for g, (w, h) in zip(q["rings"], ((.62, .62), (1.15, 1.2), (1.45, 1.5), (.35, .35))):
                g["w"], g["h"] = w, h
        if q["name"] == "head":              # a wolf's muzzle is as deep as a hand is broad: a fox's is not
            for g, (at, w, h, v) in zip(q["rings"][1:], ((.8, 1.98, 1.78, 0), (2.3, 1.68, 1.5, -.1), (3.0, 1.2, 1.2, -.35), (4.85, 1.0, 1.0, -.5), (5.6, .76, .76, -.55))):
                g["s"], g["w"], g["h"], g["v"] = at, w, h, v
        if q["name"] == "chin":
            for g, (at, w, v) in zip(q["rings"], ((1.6, 1.1, -1.5), (3.3, .85, -1.58), (5.15, .68, -1.54))):
                g["s"], g["w"], g["v"] = at, w, v
        if q["name"] == "fangs":
            q["rings"][0]["s"], q["rings"][1]["s"] = 4.15, 4.65
        if q["name"] == "ear_l":             # broad at the root, short: a hare has the other kind
            for g, (at, w) in zip(q["rings"], ((-.2, .9), (.85, .74), (1.95, .14))):
                g["s"], g["w"] = at, w
        if q["name"] == "eye_l":
            q["at"] = [1.4, .42, 2.3]            # in the skull, not on it
            q["rings"][0].update(s=-.32, h=.22)
            q["rings"][1].update(s=.32, h=.22)
    d["colors"].update(COLORS)
    d["coats"], d["paint"] = COATS, paint()
    d["finish"]["all"].update({"grain": .15, "streak": 4, "top": .07, "under": .17})
    out = {}
    for n, v in d.items():
        if n != "size":
            out[n] = v
        if n == "doc":
            out["size"] = SIZE
    s = dump(out) + "\n"
    open(F, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if "\r\n" in raw else s)
    print("wolf:", len(d["parts"]), "parts, size", SIZE)


if __name__ == "__main__":
    main()
