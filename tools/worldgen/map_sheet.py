#!/usr/bin/env python3
"""Worldgen lane: render Chronicle map dumps (`chronicle_cli ... --map-dump file.json`) as map pictures.

    python -I tools/worldgen/map_sheet.py OUT.png DUMP.json [DUMP.json ...] [--scale 3] [--cols 3] [--title-from-name]

Each dump becomes one panel: biome tints (data/themes/fantasy/maps/biome_tints.json) with hill shading, sea,
lakes and rivers (width by flow), realm borders (territory = nearest settlement's owner over land), routes,
settlements by tier (hamlet dot .. metropolis ring) and a legend of the biomes present with their share.
Needs Pillow. Read-only on the repo; writes only OUT.png.
"""
import json
import os
import sys
from collections import deque

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TINTS = json.load(open(os.path.join(ROOT, "data", "themes", "fantasy", "maps", "biome_tints.json"), encoding="utf-8"))
CLASS_TINT = ["#35628f", "#93b75c", "#4f7b40", "#8f7d6b", "#a19d8e", "#607b5d"]   # classic worlds: biome class
REALM_COLOURS = [(200, 40, 40), (40, 70, 200), (230, 190, 30), (150, 40, 170), (20, 150, 140), (230, 110, 20),
                 (90, 160, 40), (210, 60, 140), (60, 60, 60), (140, 100, 50), (0, 120, 220), (180, 180, 180)]


def hexc(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def font(size):
    for f in ("C:/Windows/Fonts/georgia.ttf", "C:/Windows/Fonts/arial.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        if os.path.isfile(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def panel(d, scale, title):
    W, H, cv = d["w"], d["h"], d["cell_vox"]
    N = W * H
    v2 = d.get("v2", False)
    elev = d.get("elev") or [0] * N
    water = d.get("water") or [0] * N
    rb = d.get("rbiome") or [255] * N
    flow = d.get("flow") or [0] * N
    height = d["height"]
    bclass = d["biome"]
    ids = d.get("biome_ids", [])
    rmin = max(1, d.get("river_min_flow", 1))
    realm_ids = sorted({r["id"] for r in d["realms"]})
    rcol = {rid: REALM_COLOURS[i % len(REALM_COLOURS)] for i, rid in enumerate(realm_ids)}
    # Territory: multi-source BFS over land from the settlements, carrying the owner.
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
                if not seen[n] and bclass[n] != 0:
                    seen[n] = True
                    owner[n] = owner[c]
                    q.append(n)
    img = Image.new("RGB", (W, H))
    px = img.load()
    for z in range(H):
        for x in range(W):
            i = z * W + x
            if v2:
                e = elev[i] / 65536.0
                wv = water[i]
                if wv == 1:
                    col = hexc(TINTS["water"]["sea_deep"] if e < -60 else TINTS["water"]["sea"])
                elif wv == 2:
                    col = hexc(TINTS["water"]["lake"])
                else:
                    bid = ids[rb[i]] if rb[i] < len(ids) else ""
                    col = hexc(TINTS["biomes"].get(bid, TINTS["default"]))
                if wv != 1:
                    e1 = elev[max(0, z - 1) * W + max(0, x - 1)] / 65536.0
                    e2 = elev[min(H - 1, z + 1) * W + min(W - 1, x + 1)] / 65536.0
                    sh = max(0.55, min(1.35, 1.0 + (e1 - e2) / 60.0))
                    col = tuple(max(0, min(255, int(c * sh))) for c in col)
            else:
                col = hexc(CLASS_TINT[bclass[i]] if bclass[i] < len(CLASS_TINT) else "#888888")
                if bclass[i] != 0:
                    e1 = height[max(0, z - 1) * W + max(0, x - 1)]
                    e2 = height[min(H - 1, z + 1) * W + min(W - 1, x + 1)]
                    sh = max(0.6, min(1.3, 1.0 + (e1 - e2) / 20.0))
                    col = tuple(max(0, min(255, int(c * sh))) for c in col)
            o = owner[i]
            if o in rcol and (not v2 or water[i] in (0, 3)) and bclass[i] != 0:   # realm land tinted faintly in its colour
                rc = rcol.get(o, (0, 0, 0))
                col = tuple(int(c * 0.72 + r * 0.28) for c, r in zip(col, rc))
            px[x, z] = col
    img = img.resize((W * scale, H * scale), Image.NEAREST)
    dr = ImageDraw.Draw(img)
    # Rivers.
    if v2:
        for i in range(N):
            if water[i] == 3:
                x, z = i % W, i // W
                wpx = max(1, min(scale + 2, int(scale * 0.5 + (flow[i] / rmin) ** 0.5 * 0.6)))
                cxp, czp = x * scale + scale // 2, z * scale + scale // 2
                dr.ellipse([cxp - wpx / 2, czp - wpx / 2, cxp + wpx / 2, czp + wpx / 2], fill=hexc(TINTS["water"]["river"]))
    # Realm borders.
    for z in range(H):
        for x in range(W):
            i = z * W + x
            o = owner[i]
            if not o or bclass[i] == 0:
                continue
            for dx, dz in ((1, 0), (0, 1)):
                nx, nz = x + dx, z + dz
                if nx < W and nz < H:
                    n = nz * W + nx
                    if owner[n] != o and bclass[n] != 0:
                        c = rcol.get(o, (0, 0, 0))
                        if dx:
                            dr.line([((x + 1) * scale, z * scale), ((x + 1) * scale, (z + 1) * scale)], fill=c, width=max(2, scale - 1))
                        else:
                            dr.line([(x * scale, (z + 1) * scale), ((x + 1) * scale, (z + 1) * scale)], fill=c, width=max(2, scale - 1))
    # Routes.
    st = d["settlements"]
    for a, b in d.get("routes", []):
        sa, sb = st[a], st[b]
        dr.line([(sa["x"] / cv * scale, sa["z"] / cv * scale), (sb["x"] / cv * scale, sb["z"] / cv * scale)], fill=(110, 85, 55), width=1)
    # Settlements.
    caps = {r["capital"] for r in d["realms"]}
    for s in st:
        r = [2, 3, 4, 6, 8][min(4, s["tier"])] * max(1, scale // 2)
        x, z = s["x"] / cv * scale, s["z"] / cv * scale
        c = rcol.get(s["owner"], (240, 240, 240))
        dr.ellipse([x - r - 1, z - r - 1, x + r + 1, z + r + 1], fill=(20, 20, 20))
        dr.ellipse([x - r, z - r, x + r, z + r], fill=(245, 240, 225) if s["id"] not in caps else (255, 215, 60))
        dr.ellipse([x - r / 2, z - r / 2, x + r / 2, z + r / 2], fill=c)
    # v2 site plans: a short kind label beside towns and up, a ring for walls.
    fk = font(max(9, scale * 3))
    short = {"capital": "CAP", "city": "city", "market_town": "town", "port": "port", "fortress_town": "fort",
             "mining_camp": "mine", "monastery_town": "abbey", "colony": "colony", "village": "", "hamlet": ""}
    for s in st:
        k = s.get("kind_id", "")
        x, z = s["x"] / cv * scale, s["z"] / cv * scale
        if s.get("walls", "none") not in ("", "none"):
            r = [2, 3, 4, 6, 8][min(4, s["tier"])] * max(1, scale // 2) + 3
            dr.ellipse([x - r, z - r, x + r, z + r], outline=(40, 30, 20), width=2 if s.get("walls") == "curtain_wall" else 1)
        lab = short.get(k, k)
        if lab:
            dr.text((x + 6, z + 2), lab, fill=(20, 15, 10), font=fk)
    # Labels: realm names at capitals.
    f = font(max(11, scale * 4))
    byid = {s["id"]: s for s in st}
    for r in d["realms"]:
        s = byid.get(r["capital"])
        if not s:
            continue
        x, z = s["x"] / cv * scale + 8, s["z"] / cv * scale - 8
        t = r["name"]
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            dr.text((x + ox, z + oy), t, fill=(0, 0, 0), font=f)
        dr.text((x, z), t, fill=(255, 250, 235), font=f)
    # Legend.
    cnt = {}
    land = 0
    for i in range(N):
        if v2 and water[i] in (0, 3) and rb[i] < len(ids):
            cnt[ids[rb[i]]] = cnt.get(ids[rb[i]], 0) + 1
            land += 1
    tiers = {}
    kinds = {}
    for s in st:
        tiers[s["tier"]] = tiers.get(s["tier"], 0) + 1
        if s.get("kind_id"):
            kinds[s["kind_id"]] = kinds.get(s["kind_id"], 0) + 1
    fs = font(13)
    leg_w = 240
    out = Image.new("RGB", (img.width + leg_w, max(img.height, 40 + 18 * (len(cnt) + 8))), (24, 24, 26))
    out.paste(img, (0, 0))
    od = ImageDraw.Draw(out)
    yy = 6
    od.text((img.width + 8, yy), title, fill=(255, 255, 255), font=font(15))
    yy += 22
    od.text((img.width + 8, yy), "year %d, %d biomes, %d realms" % (d["year"], len(cnt), len(d["realms"])), fill=(220, 220, 220), font=fs)
    yy += 18
    od.text((img.width + 8, yy), "tiers " + " ".join("%s:%d" % (["ham", "vil", "town", "city", "metro"][min(4, k)], v) for k, v in sorted(tiers.items())), fill=(220, 220, 220), font=fs)
    yy += 18
    if kinds:
        od.text((img.width + 8, yy), " ".join("%s:%d" % kv for kv in sorted(kinds.items())), fill=(220, 220, 220), font=font(11))
        yy += 16
    yy += 4
    for bid, c in sorted(cnt.items(), key=lambda kv: -kv[1]):
        od.rectangle([img.width + 8, yy + 2, img.width + 20, yy + 14], fill=hexc(TINTS["biomes"].get(bid, TINTS["default"])))
        od.text((img.width + 26, yy), "%s %.0f%%" % (bid, 100.0 * c / max(1, land)), fill=(230, 230, 230), font=fs)
        yy += 17
    return out


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    scale = 3
    cols = 3
    if "--scale" in argv:
        scale = int(argv[argv.index("--scale") + 1])
        args.remove(str(scale))
    if "--cols" in argv:
        cols = int(argv[argv.index("--cols") + 1])
        args.remove(str(cols))
    out, dumps = args[0], args[1:]
    panels = []
    for p in dumps:
        d = json.load(open(p, encoding="utf-8"))
        panels.append(panel(d, scale, os.path.splitext(os.path.basename(p))[0]))
    # One panel size for the sheet (a huge world is drawn at the scale of the others), so no black gaps.
    tw = min(p.width for p in panels)
    panels = [p if p.width == tw else p.resize((tw, int(p.height * tw / p.width))) for p in panels]
    cols = min(cols, len(panels))
    rows = (len(panels) + cols - 1) // cols
    pw = max(p.width for p in panels)
    ph = max(p.height for p in panels)
    sheet = Image.new("RGB", (pw * cols + 6 * (cols - 1), ph * rows + 6 * (rows - 1)), (10, 10, 10))
    for k, p in enumerate(panels):
        sheet.paste(p, ((k % cols) * (pw + 6), (k // cols) * (ph + 6)))
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
