#!/usr/bin/env python3
"""Draws a laid common ground from above: the paving's rectangles and the things' own voxels. No engine, no game light: NOT GPU-verified by its nature.
python3 tools/common_plan.py <dir> <out.jpg>   <dir> holds *.plan.json (test_common_rules.gd -- dump=<dir>) and the things' voxels (dump_forms.gd -- out=<dir>)."""
import glob
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

M = 16                                   # pixels a metre: one a voxel
EDGE = 6.0
MAT = {"": (112, 134, 70), "DIRT": (134, 108, 76), "GRAVEL": (148, 140, 124), "COBBLE": (128, 124, 118), "FLAG": (158, 152, 142), "KERB": (178, 172, 160)}


def seen(base):
    """A thing from above: its colours, darker the lower they lie, and where it is."""
    m = json.load(open(base + ".json"))
    sx, sy, sz = m["size"]
    v = np.fromfile(base + ".vox", dtype=np.uint8).reshape(sy, sz, sx)[m["meta"]["y0"]:]
    col = np.zeros((256, 3))
    for i, c in m["colors"].items():
        col[int(i)] = [int(c[j:j + 2], 16) for j in (0, 2, 4)]
    top = v.shape[0] - 1 - np.argmax(v[::-1] > 0, axis=0)
    there = (v > 0).any(0)
    ids = np.take_along_axis(v, top[None], 0)[0]
    up = np.roll(top, 1, 1) * np.roll(there, 1, 1)
    light = np.clip(0.8 + 0.2 * top / max(top.max(), 1) + 0.06 * np.clip(top - up, -3, 3), 0.5, 1.2)
    return np.clip(col[ids] * light[..., None], 0, 255).astype(np.uint8), there


def turn(a, d):
    return np.rot90(a, {(0, 1): 0, (1, 0): 1, (0, -1): 2, (-1, 0): 3}[(round(d[0]), round(d[1]))])


def plan(path):
    p = json.load(open(path))
    pts = [(q[0], q[1]) for q in p["rects"]] + [(q[0] + q[2], q[1] + q[3]) for q in p["rects"]] + [(o[1], o[2]) for o in p["laid"]]
    x0, z0 = min(a for a, _ in pts) - EDGE, min(b for _, b in pts) - EDGE
    x1, z1 = max(a for a, _ in pts) + EDGE, max(b for _, b in pts) + EDGE
    im = Image.new("RGB", (int((x1 - x0) * M), int((z1 - z0) * M)), (104, 128, 66))
    d = ImageDraw.Draw(im)
    px = lambda x, z: ((x - x0) * M, (z - z0) * M)
    for w in p["ways"]:
        d.line([px(*q) for q in w["points"]], fill=(128, 104, 74), width=int(w["half"] * 2 * M))
    for q in p["rects"]:
        d.rectangle([px(q[0], q[1]), (px(q[0] + q[2], 0)[0] - 1, px(0, q[1] + q[3])[1] - 1)], fill=MAT[q[4]])
    a = np.asarray(im).astype(int)
    a = np.clip(a + np.random.default_rng(4).integers(-5, 6, a.shape[:2])[..., None], 0, 255).astype(np.uint8)
    im = Image.fromarray(a)
    d = ImageDraw.Draw(im)
    if len(p["gutter"]) > 1:
        d.line([px(*q) for q in p["gutter"]], fill=(86, 104, 112), width=4)
    for h in p["houses"]:
        hx, hz = (h[4], h[5]) if abs(h[3]) > 0.5 else (h[5], h[4])
        d.rectangle([px(h[0] - hx, h[1] - hz), px(h[0] + hx, h[1] + hz)], fill=(150, 116, 72), outline=(92, 70, 44))
        d.line([px(h[0] - (hx if abs(h[3]) > 0.5 else 0), h[1] - (0 if abs(h[3]) > 0.5 else hz)), px(h[0] + (hx if abs(h[3]) > 0.5 else 0), h[1] + (0 if abs(h[3]) > 0.5 else hz))], fill=(104, 78, 46), width=4)
    names = []
    for o in p["laid"] + [["gutter_mouth", m[0], m[1], m[2], m[3], 1.2, 1.2] for m in p["mouths"]]:
        got = sorted(glob.glob(os.path.join(os.path.dirname(path), o[0] + "_*.vox")))
        cx, cz = px(o[1], o[2])
        if got:
            rgb, there = (turn(q, (o[3], o[4])) for q in seen(got[0][:-4]))
            im.paste(Image.fromarray(np.ascontiguousarray(rgb)), (int(cx - rgb.shape[1] / 2), int(cz - rgb.shape[0] / 2)), Image.fromarray((there * 255).astype(np.uint8)))
            half = rgb.shape[0] / 2
        else:
            hx, hz = (o[5], o[6]) if abs(o[4]) > 0.5 else (o[6], o[5])
            d.rectangle([cx - hx * M, cz - hz * M, cx + hx * M, cz + hz * M], fill=(170, 84, 62), outline=(84, 40, 30))
            half = hz * M
        names.append((cx, cz + half + 2, o[0].replace("_", " ")))
    for x, z, n in names:
        ww = d.textlength(n)
        d.rectangle([x - ww / 2 - 2, z, x + ww / 2 + 2, z + 12], fill=(238, 230, 210))
        d.text((x - ww / 2, z), n, fill=(30, 24, 18))
    return im


def main():
    pics = [plan(f) for f in sorted(glob.glob(sys.argv[1] + "/*.plan.json"), reverse=True)]
    w = max(q.width for q in pics)
    sheet = Image.new("RGB", (w, sum(q.height + 10 for q in pics)), (60, 60, 56))
    y = 0
    for q in pics:
        sheet.paste(q, ((w - q.width) // 2, y))
        y += q.height + 10
    sheet.save(sys.argv[2], quality=86)


main()
