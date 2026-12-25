#!/usr/bin/env python3
"""Worldgen lane: one row of layer panels per v2 map dump (`chronicle_cli ... --map-dump f.json`).

    python -I tools/worldgen/map_layers_sheet.py OUT.png DUMP.json [DUMP.json ...] [--layers biomes,relief,water,roads,realms]
                                                  [--scale 1] [--shrink 2] [--labels "row a" ...]

Panels: biomes (registry tints, flat), relief (hypsometric tint with hill shade), water (sea, lakes, rivers by flow),
roads (the `road` layer by rank over a pale land, routes as thin lines when the dump has no road layer), realms
(territory of each realm = nearest settlement's owner over land, settlements by tier). The sheet is saved as an
adaptive 256-colour PNG to stay small. Needs Pillow. Read-only on the repo; writes only OUT.png.
"""
import json
import os
import sys
from collections import deque

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TINTS = json.load(open(os.path.join(ROOT, "tools", "worldgen", "biome_tints.json"), encoding="utf-8"))
REALM_COLOURS = [(200, 40, 40), (40, 70, 200), (230, 190, 30), (150, 40, 170), (20, 150, 140), (230, 110, 20),
                 (90, 160, 40), (210, 60, 140), (60, 60, 60), (140, 100, 50), (0, 120, 220), (180, 180, 180)]
SEA, LAKE, RIVER = (52, 92, 140), (70, 120, 170), (60, 110, 190)


def hexc(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def font(size):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "C:/Windows/Fonts/arial.ttf"):
        if os.path.isfile(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def hyps(e):
    """Hypsometric tint for e metres above sea."""
    stops = [(0, (96, 140, 80)), (150, (150, 170, 95)), (400, (190, 175, 115)), (800, (160, 120, 85)),
             (1400, (140, 130, 125)), (2200, (235, 235, 240))]
    for (e0, c0), (e1, c1) in zip(stops, stops[1:]):
        if e <= e1:
            t = max(0.0, (e - e0) / (e1 - e0))
            return tuple(int(a + (b - a) * t) for a, b in zip(c0, c1))
    return stops[-1][1]


def owners(d):
    W, H, cv = d["w"], d["h"], d["cell_vox"]
    N = W * H
    water = d["water"]
    owner = [0] * N
    seen = [False] * N
    q = deque()
    for s in d["settlements"]:
        c = min(H - 1, s["z"] // cv) * W + min(W - 1, s["x"] // cv)
        if not seen[c]:
            seen[c] = True
            owner[c] = s["owner"]
            q.append(c)
    while q:
        c = q.popleft()
        x, z = c % W, c // W
        for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, nz = x + dx, z + dz
            if 0 <= nx < W and 0 <= nz < H:
                n = nz * W + nx
                if not seen[n] and water[n] in (0, 3):
                    seen[n] = True
                    owner[n] = owner[c]
                    q.append(n)
    return owner


def panels(d, layers, scale):
    W, H, cv = d["w"], d["h"], d["cell_vox"]
    N = W * H
    elev = d["elev"]
    water = d["water"]
    rb = d["rbiome"]
    flow = d["flow"]
    ids = d.get("biome_ids", [])
    road = d.get("road")
    rmin = max(1, d.get("river_min_flow", 1))
    out = []
    own = owners(d) if "realms" in layers else None
    realm_ids = sorted({r["id"] for r in d["realms"]})
    rcol = {rid: REALM_COLOURS[i % len(REALM_COLOURS)] for i, rid in enumerate(realm_ids)}
    for lay in layers:
        img = Image.new("RGB", (W, H))
        px = img.load()
        for z in range(H):
            for x in range(W):
                i = z * W + x
                wv = water[i]
                e = elev[i] / 65536.0
                if lay == "biomes":
                    if wv == 1:
                        col = SEA
                    elif wv == 2:
                        col = LAKE
                    else:
                        bid = ids[rb[i]] if rb[i] < len(ids) else ""
                        col = hexc(TINTS["biomes"].get(bid, TINTS["default"]))
                elif lay == "relief":
                    if wv == 1:
                        k = max(0.45, 1.0 + e / 160.0)
                        col = tuple(int(c * k) for c in SEA)
                    else:
                        col = hyps(e)
                        e1 = elev[max(0, z - 1) * W + max(0, x - 1)] / 65536.0
                        sh = max(0.6, min(1.35, 1.0 + (e1 - e) / 25.0))
                        col = tuple(max(0, min(255, int(c * sh))) for c in col)
                elif lay == "water":
                    if wv == 1:
                        col = SEA
                    elif wv == 2:
                        col = LAKE
                    elif wv == 3:
                        k = min(1.0, (flow[i] / rmin) ** 0.5 / 4.0)
                        col = tuple(int(a + (b - a) * k) for a, b in zip((120, 165, 215), RIVER))
                    else:
                        col = (236, 232, 220)
                elif lay == "roads":
                    if wv in (1, 2):
                        col = (200, 212, 225)
                    elif road and road[i]:
                        col = [(236, 232, 220), (170, 120, 60), (120, 70, 30), (70, 35, 10)][min(3, road[i])]
                    elif wv == 3:
                        col = (150, 185, 225)
                    else:
                        col = (236, 232, 220)
                else:  # realms
                    if wv in (1, 2):
                        col = (210, 220, 230)
                    else:
                        c = rcol.get(own[i], (200, 200, 200))
                        col = tuple(int(240 * 0.45 + v * 0.55) for v in c)
                        for nx, nz in ((x + 1, z), (x, z + 1)):
                            if nx < W and nz < H:
                                n = nz * W + nx
                                if water[n] in (0, 3) and own[n] != own[i]:
                                    col = (30, 30, 30)
                px[x, z] = col
        img = img.resize((W * scale, H * scale), Image.NEAREST) if scale != 1 else img
        dr = ImageDraw.Draw(img)
        if lay == "roads" and not road:
            st = d["settlements"]
            for a, b in d.get("routes", []):
                dr.line([(st[a]["x"] / cv * scale, st[a]["z"] / cv * scale), (st[b]["x"] / cv * scale, st[b]["z"] / cv * scale)],
                        fill=(140, 90, 40), width=1)
        if lay in ("roads", "realms"):
            for s in d["settlements"]:
                r = [1, 1.5, 2, 3, 4][min(4, s["tier"])] * scale
                x, z = s["x"] / cv * scale, s["z"] / cv * scale
                dr.ellipse([x - r, z - r, x + r, z + r], fill=(20, 20, 20))
        out.append(img)
    return out


def main(argv):
    layers = ["biomes", "relief", "water", "roads", "realms"]
    scale = 1
    shrink = 1
    labels = []
    args = []
    k = 0
    while k < len(argv):
        a = argv[k]
        if a == "--layers":
            layers = argv[k + 1].split(","); k += 2
        elif a == "--scale":
            scale = int(argv[k + 1]); k += 2
        elif a == "--shrink":
            shrink = int(argv[k + 1]); k += 2
        elif a == "--labels":
            k += 1
            while k < len(argv) and not argv[k].startswith("--"):
                labels.append(argv[k]); k += 1
        else:
            args.append(a); k += 1
    out, dumps = args[0], args[1:]
    rows = []
    for j, p in enumerate(dumps):
        d = json.load(open(p, encoding="utf-8"))
        lab = labels[j] if j < len(labels) else os.path.splitext(os.path.basename(p))[0]
        ps = panels(d, layers, scale)
        if shrink > 1:
            ps = [im.resize((im.width // shrink, im.height // shrink), Image.BOX) for im in ps]
        rows.append((lab, ps))
    pw = max(im.width for _, ps in rows for im in ps)
    ph = max(im.height for _, ps in rows for im in ps)
    gap, head, side = 4, 18, 0
    sheet = Image.new("RGB", (len(layers) * (pw + gap) - gap, head + len(rows) * (ph + gap + 14)), (250, 250, 248))
    dr = ImageDraw.Draw(sheet)
    f = font(12)
    for c, lay in enumerate(layers):
        dr.text((c * (pw + gap) + 4, 2), lay, fill=(0, 0, 0), font=f)
    y = head
    for lab, ps in rows:
        dr.text((4, y), lab, fill=(0, 0, 0), font=f)
        y += 14
        for c, im in enumerate(ps):
            sheet.paste(im, (side + c * (pw + gap), y))
        y += ph + gap
    sheet = sheet.convert("P", palette=Image.ADAPTIVE, colors=256)
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out), "bytes")


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
