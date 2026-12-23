#!/usr/bin/env python3
"""Top-down roadside map of one seed (docs/cloud/l/ROADSIDE.md): ground by height, river, roads by kind, places,
and every roadside item marked (milestone, fingerpost with its arms' text, grave, cairn, cart) plus travellers at six
moments. Input: the JSON game/world/roadside/tools/roadside_dump.gd writes.
  python3 tools/roadside/roadside_map.py <dump.json> <out.png>"""
import json, sys
from PIL import Image, ImageDraw, ImageFont

SCALE = 0.62          # pixels a metre
KIND_COL = {"highroad": (150, 112, 70), "lane": (176, 146, 100), "trail": (196, 176, 130)}
ITEM = {"milestone": ((240, 240, 240), "M"), "signpost": ((255, 210, 60), "S"), "grave": ((40, 40, 40), "+"),
        "cairn": ((150, 150, 160), "c"), "cart": ((170, 60, 40), "w")}
TRAV = {"pedlar": (230, 90, 200), "pilgrim": (255, 255, 255), "drover": (60, 200, 230), "patrol": (220, 30, 30)}


def main(src, dst):
    d = json.load(open(src))
    half, cell, n = d["half"], d["cell"], d["n"]
    size = int(2 * half * SCALE) + 1
    img = Image.new("RGB", (size, size + 70), (20, 20, 20))
    px = img.load()
    hs = d["h"]
    lo = min(min(r) for r in hs)
    hi = max(max(r) for r in hs)
    for y in range(size):
        j = min(int((y / SCALE) / cell), n - 1)
        for x in range(size):
            i = min(int((x / SCALE) / cell), n - 1)
            if d["wet"][j][i]:
                px[x, y] = (60, 100, 140)
                continue
            t = (hs[j][i] - lo) / max(hi - lo, 1)
            px[x, y] = (int(70 + 90 * t), int(95 + 80 * t), int(55 + 60 * t))
    dr = ImageDraw.Draw(img)
    font = ImageFont.load_default()
    w2p = lambda p: ((p[0] + half) * SCALE, (p[1] + half) * SCALE)
    b = 256 * SCALE
    c = half * SCALE
    dr.rectangle([c - b, c - b, c + b, c + b], outline=(90, 90, 90))
    dr.text((c - 30, c - 6), "Belorgard", fill=(200, 200, 200), font=font)
    for rd in d["roads"]:
        pts = [w2p(p) for p in rd["pts"]]
        if len(pts) > 1:
            dr.line(pts, fill=KIND_COL.get(rd["kind"], (120, 120, 120)) if not rd["basin"] else (110, 100, 90),
                    width=max(2, int(rd["hw"] * 2 * SCALE)))
    for pl in d["places"]:
        x, y = w2p(pl["pos"])
        r = pl["r"] * SCALE
        if pl["id"] != "hub":
            dr.ellipse([x - r, y - r, x + r, y + r], outline=(240, 220, 180))
            dr.text((x - 20, y + r + 2), "%s (%s)" % (pl["name"], pl["culture"]), fill=(255, 240, 210), font=font)
    for t in d["travellers"]:
        x, y = w2p(t["pos"])
        col = TRAV.get(t["kind"], (255, 255, 255))
        rr = 1.5 if t["what"] == "animal" else 2.5
        dr.ellipse([x - rr, y - rr, x + rr, y + rr], fill=col)
    for it in d["items"]:
        x, y = w2p(it["pos"])
        col, ch = ITEM[it["kind"]]
        dr.rectangle([x - 4, y - 4, x + 4, y + 4], fill=col, outline=(0, 0, 0))
        dr.text((x - 3, y - 6), ch, fill=(0, 0, 0), font=font)
        if it["kind"] == "signpost":
            for k, a in enumerate(it["arms"]):
                dx, dz = a["dir"]
                dr.line([x, y, x + dx * 26, y + dz * 26], fill=(255, 210, 60), width=2)
            dr.multiline_text((x + 8, y - 6), "\n".join(a["text"] for a in it["arms"]), fill=(255, 235, 150), font=font)
        if it["kind"] == "milestone":
            dr.text((x + 6, y - 4), it["text"].split("\n")[-1] + " " + it["culture"][:5], fill=(240, 240, 240), font=font)
    leg = size + 6
    dr.text((8, leg), "seed %d  roadside digest %s   roads: highroad / lane / trail (light = narrower)" % (d["seed"], d["digest"]), fill=(230, 230, 230), font=font)
    xx = 8
    for k, (col, ch) in ITEM.items():
        dr.rectangle([xx, leg + 20, xx + 8, leg + 28], fill=col)
        dr.text((xx + 12, leg + 19), k, fill=(230, 230, 230), font=font)
        xx += 90
    xx = 8
    for k, col in TRAV.items():
        dr.ellipse([xx, leg + 42, xx + 6, leg + 48], fill=col)
        dr.text((xx + 10, leg + 39), k + " (6 moments, 90 s apart)", fill=(230, 230, 230), font=font)
        xx += 170
    img.save(dst, optimize=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
