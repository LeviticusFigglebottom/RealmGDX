#!/usr/bin/env python3
"""Draws forms dumped by game/world/structures/tools/dump_forms.gd: voxels, one sun, no engine. NOT GPU-verified by its nature.
python3 tools/form_sheet.py <dir> <out.jpg> [columns] [pixels a voxel]   a grey figure 1.8 m high stands at each place of work."""
import glob
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw


def draw(base, k):
    m = json.load(open(base + ".json"))
    sx, sy, sz = m["size"]
    v = np.fromfile(base + ".vox", dtype=np.uint8).reshape(sy, sz, sx).copy()
    y0 = m["meta"]["y0"]
    v = v[y0:]
    sy = v.shape[0]
    pad = 6
    v = np.pad(v, ((0, 34), (pad, pad), (pad, pad)))
    man = 255
    for w in m["meta"].get("works", []):
        x, y, z = int(w[1]) + pad, int(w[2]), int(w[3]) + pad
        for (a, b, r) in ((0, 13, 2), (13, 24, 3), (24, 29, 2)):
            part = v[y + a:y + b, z - r + 1:z + r, x - r:x + r + 1]
            part[part == 0] = man
    sy, sz, sx = v.shape
    col = np.zeros((256, 3))
    for i, c in m["colors"].items():
        col[int(i)] = [int(c[j:j + 2], 16) for j in (0, 2, 4)]
    col[man] = (120, 124, 150)
    glow = np.zeros(256, bool)
    glow[[int(g) for g in m["glow"]]] = True
    solid = v > 0
    faces = []
    for name, dy, dz, dx, light in (("t", 1, 0, 0, 1.0), ("f", 0, 1, 0, 0.8), ("s", 0, 0, 1, 0.62)):
        nb = np.zeros_like(solid)
        nb[:sy - dy, :sz - dz, :sx - dx] = solid[dy:, dz:, dx:]
        y, z, x = np.nonzero(solid & ~nb)
        lit = np.ones(len(y))
        p = np.stack([y + dy * 1.0, z + dz * 1.0, x + dx * 1.0], 1)
        sun = np.array([1.0, 0.55, -0.45]) * 1.2
        dark = np.zeros(len(y), bool)
        for i in range(1, 70):
            q = np.floor(p + sun * i + 0.01).astype(int)
            ok = (q[:, 0] < sy) & (q[:, 1] >= 0) & (q[:, 1] < sz) & (q[:, 2] >= 0) & (q[:, 2] < sx)
            hit = np.zeros(len(y), bool)
            hit[ok] = solid[q[ok, 0], q[ok, 1], q[ok, 2]]
            dark |= hit
        lit[dark] = 0.58
        ids = v[y, z, x]
        c = col[ids] * (light * lit)[:, None]
        c[glow[ids]] = np.minimum(col[ids[glow[ids]]] * 1.25, 255)
        faces.append((name, y, z, x, c))
    c30, s30 = 0.866 * k, 0.5 * k
    ox, oy = sz * c30 + 4, sy * k + 4
    wide, high = int((sx + sz) * c30) + 12, int((sx + sz) * s30 + sy * k) + 12
    back = np.array((150, 158, 126), dtype=np.uint8)
    im = np.full((high, wide, 3), back, dtype=np.uint8)
    shapes = {"t": [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)], "f": [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)],
              "s": [(1, 0, 0), (1, 0, 1), (1, 1, 1), (1, 1, 0)]}
    px, py, depth, rgb = [], [], [], []
    for name, y, z, x, c in faces:
        n = int(3 * k) + 6                                   # which pixels such a face covers, about its voxel's own corner
        stamp = Image.new("L", (n * 2, n * 2))
        ImageDraw.Draw(stamp).polygon([(n + (a - cc) * c30, n + (a + cc) * s30 - b * k) for a, b, cc in shapes[name]], fill=255)
        oy_, ox_ = np.nonzero(np.asarray(stamp))
        bx, by = np.round(ox + (x - z) * c30).astype(int), np.round(oy + (x + z) * s30 - y * k).astype(int)
        for a, b in zip(ox_ - n, oy_ - n):
            px.append(bx + a)
            py.append(by + b)
            depth.append(x + y + z)
            rgb.append(c)
    px, py, depth, rgb = np.concatenate(px), np.concatenate(py), np.concatenate(depth), np.concatenate(rgb)
    ok = (px >= 0) & (py >= 0) & (px < wide) & (py < high)
    flat = (py[ok] * wide + px[ok]).astype(np.int64)
    o = np.lexsort((depth[ok], flat))                        # the nearest face of each pixel is the last of its run
    flat = flat[o]
    last = np.append(flat[1:] != flat[:-1], True)
    im.reshape(-1, 3)[flat[last]] = rgb[ok][o][last].astype(np.uint8)
    rows, cols = np.nonzero((im != back).any(2))
    return Image.fromarray(im[rows.min():rows.max() + 1, cols.min():cols.max() + 1])


def main():
    src, out = sys.argv[1], sys.argv[2]
    cols = int(sys.argv[3]) if len(sys.argv) > 3 else 4
    k = float(sys.argv[4]) if len(sys.argv) > 4 else 4.0
    pics = [(os.path.basename(f)[:-5], draw(f[:-5], k)) for f in sorted(glob.glob(src + "/*.json"))]
    w, h = max(p.width for _, p in pics) + 16, max(p.height for _, p in pics) + 34
    sheet = Image.new("RGB", (w * cols, h * ((len(pics) + cols - 1) // cols)), (150, 158, 126))
    d = ImageDraw.Draw(sheet)
    for i, (n, p) in enumerate(pics):
        x, y = (i % cols) * w, (i // cols) * h
        sheet.paste(p, (x + (w - p.width) // 2, y + 24 + (h - 34 - p.height)))
        d.text((x + 8, y + 6), n, fill=(20, 20, 20))
    sheet.save(out, quality=88)


main()
