"""The mammoth of the cold lands: the elephant's own frame and gait (wild_of_elephant.py), and what the cold made of it: a high
domed crown, a hump at the shoulder with the back falling away behind it, ears no larger than a man's two hands' span, a coat that
hangs to the knee, and tusks that go down, out and round again. The calf is all wool."""
from monster_kit import r
from wild_of_elephant import elephant

EAR = .46


def mammoth(young=False):
    k = elephant(young)
    k.id = "mammoth_young" if young else "mammoth"
    k.doc = "A mammoth calf: a ball of red wool with a short trunk." if young else \
        "An old mammoth cow: a high domed crown, a hump and a falling back, brown wool to the knee, tusks that go down, out and round again."
    hs, ln, f = (1.16, .86, .93) if young else (1, 1, 1)
    k.colors.update({"coat": "#46362a", "deep": "#33261d", "light": "#5e4936", "dust": "#624a34", "mud": "#3c3026", "inner": "#6a5040", "hair": "#4a3626", "rust": "#664629", "ivory": "#cdbb92", "ivory_deep": "#8f7a54"})
    if young:
        k.colors.update({"coat": "#5c422e", "deep": "#46301f", "light": "#73533a", "hair": "#6a4628", "rust": "#7e552f"})
    k.mats["coat"] = {"kind": "hair", "color": "coat"}
    k.mats["skirt"] = {"kind": "hair", "color": "hair"}
    k.finish = dict(getattr(k, "finish", {}) or {}, coat={"grain": .22, "streak": 6, "top": .10, "under": .18, "edge": .05}, skirt={"grain": .30, "streak": 9, "top": .06, "under": .10, "edge": .06})
    keep = []
    for p in k.parts:
        n = p["name"]
        if n in ("tusk", "tuskstub", "fuzz"):
            continue
        if n.startswith("ear"):
            for q in p["rings"]:
                for a in ("s", "v", "w", "h", "x"):
                    if a in q:
                        q[a] = r(q[a] * EAR)
        if n == "torso":                                               # the back stands high over the shoulder and falls to the rump
            for q in p["rings"]:
                z = q["s"] / ln
                up = 4.2 * max(0.0, 1 - ((z - 10.5) / 13.0) ** 2) - 2.0 * max(0.0, min(1.0, (-z - 8) / 14.0))
                q["v"] = r(q["v"] + up * .5)
                q["h"] = r(max(1.0, q["h"] + up * .5))
        if n == "neck":
            for q in p["rings"]:
                q["h"] = r(q["h"] * 1.10)
                q["w"] = r(q["w"] * 1.10)
        keep.append(p)
    k.parts = keep
    hd = next(p for p in k.parts if p["name"] == "head")
    h = hs
    k.on("dome", "coat", "head", "head", [(-6.0 * h, 3.4 * h, 3.6 * h, 3.6 * h, {"top": .7}), (-3.4 * h, 5.4 * h, 5.7 * h, 5.4 * h, {"top": .62}), (-.4 * h, 6.0 * h, 6.2 * h, 5.9 * h, {"top": .6}), (2.6 * h, 5.0 * h, 5.6 * h, 5.2 * h, {"top": .62}), (5.0 * h, 3.0 * h, 4.4 * h, 3.9 * h, {"top": .7}), (6.8 * h, 1.2 * h, 2.6 * h, 2.4 * h)], c=1.9 * h)
    # wool: a mantle over the hump, a skirt along the flank, a beard, breeches down to the knee
    k.path("mantle", "skirt", [(40.4, 21.5 * ln, 5.6 * f, 7.0 * f, "chest"), (37.6, 15 * ln, 9.8 * f, 10.2 * f, "chest"), (35.6, 8 * ln, 11.4 * f, 10.6 * f, "rib"), (34.0, 1 * ln, 11.6 * f, 10.6 * f, "body"), (33.4, -5 * ln, 11.0 * f, 9.6 * f, "loin")], c=3.6)
    locks = ((11.5, 15.5, "chest"), (8.2, 11.0, "rib"), (4.8, 13.2, "rib"), (1.6, 9.6, "body"), (-1.6, 12.4, "body"), (-4.8, 10.2, "loin"), (-8.0, 13.4, "loin"), (-11.2, 12.0, "hind"))
    for i, (z, low, b) in enumerate(locks):                             # locks of uneven length, each wedge-ended, lying over the next
        out = 1.0 - .22 * abs(z) / 12
        k.path("skirt%d_l" % i, "skirt", [(30.5, z * ln, 1.7 * f, 2.6 * ln, b, {"x": 9.4 * f * out}), (23.0, (z - .5) * ln, 1.9 * f, 2.7 * ln, b, {"x": 9.9 * f * out}), (low + 3.5, (z - 1.3) * ln, 1.4 * f, 1.9 * ln, b, {"x": 9.2 * f * out}), (low, (z - 2.0) * ln, .5 * f, .6 * ln, b, {"x": 8.7 * f * out})], c=.8)
    k.path("underwool", "skirt", [(24.5, 11 * ln, 5.0 * f, 3.6 * f, "rib"), (22.0, 5 * ln, 8.2 * f, 6.0 * f, "rib"), (21.6, -3 * ln, 8.4 * f, 6.2 * f, "loin"), (23.6, -11 * ln, 6.0 * f, 4.6 * f, "hind")], c=2.0)
    for leg, zc, wd in (("fore_l", 13.5, 5.3), ("hind_l", -17.0, 5.5)):
        q = [(27.0, zc * ln, wd * .92 * f, wd * 1.06 * f, leg + "0"), (20.5, (zc + (-1.2 if leg[0] == "f" else 1.6)) * ln, wd * f, wd * 1.08 * f, leg + "0"), (15.5, (zc + (-.8 if leg[0] == "f" else .6)) * ln, wd * .80 * f, wd * .86 * f, leg + "1"), (11.6, zc * ln, wd * .52 * f, wd * .56 * f, leg + "1")]
        x = (6.4 if leg[0] == "f" else 6.0) * f
        k.path("breech_" + leg, "skirt", [(a, b, c0, d, e, {"x": x}) for a, b, c0, d, e in q], c=1.2)
    k.on("beard", "skirt", "jaw", "head", [(-2.8 * h, -9.0 * h, 2.6 * h, 2.4 * h), (.8 * h, -10.6 * h, 2.3 * h, 2.9 * h), (3.6 * h, -10.2 * h, 1.2 * h, 1.3 * h)], c=.8 * h)
    if not young:                                                      # down, out, and round again to meet before her
        for s, name in ((1, "tusk"), (-1, "tuskstub")):
            pts = [(4.3, -4.6, 4.8, 1.45), (5.6, -9.4, 7.6, 1.42), (7.8, -14.8, 11.0, 1.34), (10.2, -19.0, 16.0, 1.22), (11.8, -20.6, 21.8, 1.08), (11.6, -19.0, 27.4, .90), (9.6, -14.6, 31.8, .68), (6.6, -9.6, 33.8, .44), (4.6, -6.6, 33.6, .14)]
            k.path(name, "ivory", [(hd["at"][1] + b, hd["at"][2] + c, a, a, "head", {"x": s * x, "c": r(a * .55)}) for x, b, c, a in pts], c=.5, lopsided=True)
    k.paint = [p for p in k.paint if p.get("color") != "dust" or p["a"] < .5]
    wool = ["torso", "neck", "head", "dome", "mantle", "skirt*", "breech_*", "beard"]
    k.tint("light", .50, wool, spots={"scale": 1.0, "min": .56, "seed": 7, "stretch": [1.4, .35, 1.4]})
    k.tint("deep", .55, wool, spots={"scale": 1.6, "min": .56, "seed": 15, "stretch": [1, .6, 1]})
    k.tint("rust", .55, ["mantle", "dome", "skirt*", "torso"], spots={"scale": 2.0, "min": .56, "seed": 33, "stretch": [1, .5, 1]})
    k.tint("deep", .6, ["skirt*", "breech_*", "beard"], y=[-1, 15], soft=5)
    if not young:                                                      # going down on her knees she holds the long tusks up out of the ground
        for q in k.clips["dead"]["keys"][1:3]:
            hd_ = list(q["pose"].get("head", [0, 0, 0]))
            q["pose"]["head"] = [r(hd_[0] - 9), *hd_[1:]]
    k.coats = {"wild": {}, "dark": {"colors": {"coat": "#3e3026", "deep": "#241b15", "light": "#584433", "hair": "#35281e", "rust": "#5e4028"}}, "fair": {"colors": {"coat": "#7a5c3e", "deep": "#4c3826", "light": "#987450", "hair": "#6c4e32", "rust": "#a4713e"}}}
    return k


SPECIES = {"mammoth": mammoth, "mammoth_young": lambda: mammoth(True)}
