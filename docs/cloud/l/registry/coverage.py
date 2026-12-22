#!/usr/bin/env python3
"""Biome envelope coverage (cloud-L registry lane).

    python -I docs/cloud/l/registry/coverage.py BIOMES_DIR OUT_PREFIX [DUMP_DIR] [--tints biome_tints.json]

Scores every surface, non-overlay registry biome over a temperature x rainfall grid (-26..42 C x 0..1) at a set of
elevation bands, with the same envelope fit as Chronicle's Map v2 (chronicle/src/map_v2.cpp `fit`: linear falloff,
4 C on temperature, 0.12 on rainfall, max(60, range/20 + 40) m on elevation) and, for comparison, the region
planner's fit (game/world/region/region_planner.gd: 1 / (1 + 3 (d / f)^2) with f = 15% of the range, BIOMES.md 3).
Coast- or river-required biomes are left out of the inland sweep (they only own shores), and the exotic families
(volcanic, arcane, dark: Map v2 halves them, "places, not the default land") are counted apart.

Writes OUT_PREFIX.png (one panel per elevation band: colour = best mundane biome, dark = only by falloff, black =
nothing fits) and OUT_PREFIX.txt (gap cells, grouped). With DUMP_DIR (chronicle_cli --map-dump files of
world.generator = v2), also counts real land cells by the fit of the biome they were given.
Read-only on the repo. Needs Pillow.
"""
import glob
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

EXOTIC = {"volcanic", "arcane", "dark"}
T0, T1, TS = -26.0, 42.0, 0.5
R0, R1, RS = 0.0, 1.0, 0.02
BANDS = [(0, 60, "0-60 m"), (60, 300, "60-300 m"), (300, 900, "300-900 m"), (900, 2000, "900-2000 m")]


def load(bdir):
    idx = json.load(open(os.path.join(bdir, "_index.json"), encoding="utf-8"))
    out = []
    for e in idx["biomes"]:
        if e.get("overlay") or e.get("layer", "surface") != "surface":
            continue
        b = json.load(open(os.path.join(bdir, e["id"] + ".json"), encoding="utf-8"))
        p = b["placement"]
        if "overlay" in p:
            continue
        out.append({"id": b["id"], "family": b["family"], "w": float(b.get("default_weight", 1.0)),
                    "t": p["temperature_c"], "r": p["rainfall"], "e": p["elevation_m"],
                    "slope": float(p.get("slope_max", 3.0)), "coast": p.get("coast", "any"), "river": p.get("river", "any")})
    return out


def fit_v2(v, lo, hi, soft):
    if lo <= v <= hi:
        return 1.0
    d = lo - v if v < lo else v - hi
    return max(0.0, 1.0 - d / soft)


def fit_planner(v, lo, hi):
    f = 0.15 * (hi - lo) + 0.0001
    if lo <= v <= hi:
        return 1.0
    d = (lo - v if v < lo else v - hi) / f
    return 1.0 / (1.0 + 3.0 * d * d)


def env_v2(b, t, r, e):
    ew = max(60.0, (b["e"][1] - b["e"][0]) / 20.0 + 40.0)
    return fit_v2(t, *b["t"], 4.0) * fit_v2(r, *b["r"], 0.12) * fit_v2(max(0.0, e), *b["e"], ew)


def env_planner(b, t, r, e):
    return fit_planner(t, *b["t"]) * fit_planner(r, *b["r"]) * fit_planner(e, *b["e"])


def inland(b):
    return b["coast"] != "required" and b["river"] != "required"


def sweep(biomes, env):
    """For every band and grid cell: (best mundane id, its fit, best exotic fit)."""
    nt = int(round((T1 - T0) / TS)) + 1
    nr = int(round((R1 - R0) / RS)) + 1
    res = {}
    for lo, hi, name in BANDS:
        es = [lo + (hi - lo) * k / 4.0 for k in range(5)]
        grid = []
        for ti in range(nt):
            t = T0 + ti * TS
            row = []
            for ri in range(nr):
                r = R0 + ri * RS
                best, bid, bex = 0.0, "", 0.0
                for b in biomes:
                    if not inland(b):
                        continue
                    f = sum(env(b, t, r, e) for e in es) / len(es)
                    if b["family"] in EXOTIC:
                        bex = max(bex, f)
                    elif f > best or (f == best and f > 0 and b["w"] > 0):
                        best, bid = f, b["id"]
                row.append((bid, best, bex))
            grid.append(row)
        res[name] = grid
    return res


def hexc(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def font(size):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "C:/Windows/Fonts/arial.ttf"):
        if os.path.isfile(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def picture(res, tints, out_png, title, dumps_pts=None):
    nt = len(next(iter(res.values())))
    nr = len(next(iter(res.values()))[0])
    cw, ch = 4, 4                                   # px per temperature step, per rain step
    pw, ph = nt * cw, nr * ch
    ml, mt, gap = 46, 40, 34
    cols = 2
    rows = (len(res) + cols - 1) // cols
    W = ml + cols * (pw + gap)
    H = mt + rows * (ph + gap) + 110
    img = Image.new("RGB", (W, H), (250, 248, 242))
    dr = ImageDraw.Draw(img)
    f, fs = font(14), font(11)
    dr.text((ml, 6), title, fill=(20, 20, 20), font=f)
    for k, (name, grid) in enumerate(res.items()):
        ox = ml + (k % cols) * (pw + gap)
        oy = mt + (k // cols) * (ph + gap)
        dr.text((ox, oy - 14), name, fill=(40, 40, 40), font=fs)
        for ti in range(nt):
            for ri in range(nr):
                bid, best, _ = grid[ti][ri]
                x, y = ox + ti * cw, oy + (nr - 1 - ri) * ch
                if best <= 0.0:
                    c = (0, 0, 0)
                else:
                    base = hexc(tints.get(bid, "#8fa06a"))
                    m = 1.0 if best >= 0.999 else 0.25 + 0.45 * best
                    c = tuple(int(v * m) for v in base)
                dr.rectangle([x, y, x + cw - 1, y + ch - 1], fill=c)
        if dumps_pts and name in dumps_pts:            # where real map cells sit
            for (t, r) in dumps_pts[name]:
                x = ox + (t - T0) / TS * cw
                y = oy + (nr - 1 - (r - R0) / RS) * ch + ch / 2
                dr.point((x, y), fill=(255, 255, 255))
        for t in range(-20, 41, 10):
            x = ox + (t - T0) / TS * cw
            dr.line([(x, oy + ph), (x, oy + ph + 4)], fill=(0, 0, 0))
            dr.text((x - 8, oy + ph + 5), "%d" % t, fill=(0, 0, 0), font=fs)
        for r in (0.0, 0.25, 0.5, 0.75, 1.0):
            y = oy + (nr - 1 - r / RS) * ch
            if k % cols == 0:
                dr.text((4, y - 6), "%.2f" % r, fill=(0, 0, 0), font=fs)
    yb = mt + rows * (ph + gap)
    dr.text((ml, yb), "x: mean temperature C, y: rainfall 0..1, per elevation band. Bright = inside an envelope, dark = only by the soft falloff, black = no mundane",
            fill=(0, 0, 0), font=fs)
    dr.text((ml, yb + 14), "inland biome fits (exotic, coast- and river-required biomes left out). White dots: a sample of land cells of the 36 v2 maps (6 seeds x 6 climates).",
            fill=(0, 0, 0), font=fs)
    # legend of ids present
    ids = sorted({c[0] for g in res.values() for row in g for c in row if c[0]})
    x, y = ml, yb + 36
    for bid in ids:
        dr.rectangle([x, y, x + 10, y + 10], fill=hexc(tints.get(bid, "#8fa06a")))
        dr.text((x + 14, y - 1), bid, fill=(0, 0, 0), font=fs)
        x += 150
        if x > W - 150:
            x, y = ml, y + 16
    img.save(out_png, optimize=True)


def gaps_text(res, biomes):
    lines = []
    for name, grid in res.items():
        none, fall = [], []
        for ti, row in enumerate(grid):
            for ri, (bid, best, bex) in enumerate(row):
                t, r = T0 + ti * TS, R0 + ri * RS
                if best <= 0.0:
                    none.append((t, r, bex))
                elif best < 0.999:
                    fall.append((t, r, bid, best))
        lines.append("## %s: %d cells nothing fits, %d cells only by falloff (of %d)" % (name, len(none), len(fall), len(grid) * len(grid[0])))
        for label, cells in (("nothing", none), ("falloff", fall)):
            # group into temperature runs per 0.1 rain band for a readable summary
            boxes = {}
            for c in cells:
                key = (int((c[0] - T0) // 5), int(c[1] // 0.1))
                boxes.setdefault(key, []).append(c)
            for (tb, rb), cs in sorted(boxes.items()):
                if len(cs) < 10:
                    continue
                t_lo, r_lo = T0 + tb * 5, rb * 0.1
                extra = ""
                if label == "falloff":
                    from collections import Counter
                    extra = " winners: " + ", ".join("%s" % k for k, _ in Counter(c[2] for c in cs).most_common(3))
                else:
                    extra = " exotic best %.2f" % max(c[2] for c in cs)
                lines.append("  %s T %5.1f..%5.1f R %.1f..%.1f  %3d cells%s" % (label, t_lo, t_lo + 5, r_lo, r_lo + 0.1, len(cs), extra))
    return "\n".join(lines)


def dump_stats(ddir, biomes):
    byid = {b["id"]: b for b in biomes}
    pts = {name: [] for _, _, name in BANDS}
    tot = {"cells": 0, "inside": 0, "falloff": 0, "none": 0}
    per = {}
    win_fall = {}
    for f in sorted(glob.glob(os.path.join(ddir, "*.json"))):
        d = json.load(open(f))
        ids = d["biome_ids"]
        tag = os.path.basename(f).split("_")[0]
        p = per.setdefault(tag, {"cells": 0, "inside": 0, "falloff": 0, "none": 0, "counts": {}})
        for i, wv in enumerate(d["water"]):
            if wv not in (0, 3) or d["rbiome"][i] == 255:
                continue
            t, r, e = d["temp"][i] / 65536.0, d["rain"][i] / 65536.0, d["elev"][i] / 65536.0
            bid = ids[d["rbiome"][i]]
            b = byid.get(bid)
            ev = env_v2(b, t, r, e) if b else 0.0
            k = "inside" if ev >= 0.999 else ("falloff" if ev > 0 else "none")
            for s in (tot, p):
                s["cells"] += 1
                s[k] += 1
            p["counts"][bid] = p["counts"].get(bid, 0) + 1
            if k != "inside":
                key = (bid, int(t // 2) * 2, round(r * 10) / 10)
                win_fall[key] = win_fall.get(key, 0) + 1
            if i % 113 == 0:
                for lo, hi, name in BANDS:
                    if lo <= e < hi or (name == BANDS[-1][2] and e >= hi):
                        pts[name].append((t, r))
    return tot, per, win_fall, pts


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    tints_p = None
    if "--tints" in argv:
        tints_p = argv[argv.index("--tints") + 1]
        args.remove(tints_p)
    bdir, out = args[0], args[1]
    ddir = args[2] if len(args) > 2 else None
    biomes = load(bdir)
    tints = json.load(open(tints_p))["biomes"] if tints_p else {}
    res = sweep(biomes, env_v2)
    res_p = sweep(biomes, env_planner)
    pts = None
    txt = ["# Coverage of %s (%d surface biomes)" % (bdir, len(biomes)), "", "# Map v2 fit", gaps_text(res, biomes),
           "", "# Region planner fit (15%% Cauchy falloff)", gaps_text(res_p, biomes)]
    if ddir:
        tot, per, wf, pts = dump_stats(ddir, biomes)
        txt += ["", "# Land cells of the v2 maps in %s, by the Map v2 fit of the biome they got" % ddir,
                "all: %d cells, inside %.1f%%, falloff only %.1f%%, nothing fits (nearest envelope) %.1f%%" % (
                    tot["cells"], 100.0 * tot["inside"] / tot["cells"], 100.0 * tot["falloff"] / tot["cells"], 100.0 * tot["none"] / tot["cells"])]
        for tag, p in per.items():
            top = sorted(p["counts"].items(), key=lambda kv: -kv[1])[:8]
            txt.append("%-10s inside %5.1f%%  falloff %5.1f%%  none %5.1f%%   %s" % (
                tag, 100.0 * p["inside"] / p["cells"], 100.0 * p["falloff"] / p["cells"], 100.0 * p["none"] / p["cells"],
                ", ".join("%s %.0f%%" % (k, 100.0 * v / p["cells"]) for k, v in top)))
        txt.append("biggest out-of-envelope wins (biome, T 2C bin, rain): cells")
        for (bid, t, r), c in sorted(wf.items(), key=lambda kv: -kv[1])[:25]:
            txt.append("  %-18s T %3d..%3d R %.1f  %d" % (bid, t, t + 2, r, c))
    open(out + ".txt", "w").write("\n".join(txt) + "\n")
    picture(res, tints, out + ".png", "Biome envelope coverage, Map v2 fit: " + os.path.basename(out), pts)


if __name__ == "__main__":
    main(sys.argv[1:])
