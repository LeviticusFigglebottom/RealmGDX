"""Draws the plans of world/settlement/tools/town_lab.gd (JSON) as one PNG sheet:
   python -I tools/worldgen/town_plan_draw.py plans.json out.png [metres=300] [px=900] [cols=3]"""
import json
import sys

from PIL import Image, ImageDraw

ROLE = {"home": (232, 220, 190), "work": (222, 140, 60), "inn": (200, 50, 50), "landmark": (150, 90, 190), "ruin": (40, 36, 34)}
DIST = {"market": (250, 236, 200), "noble": (200, 190, 240), "palace": (215, 180, 240), "temple": (240, 240, 250), "craft": (235, 205, 165),
        "slum": (180, 165, 140), "docks": (165, 195, 215), "garrison": (205, 170, 170), "foreign": (190, 225, 190), "outside": (215, 215, 170)}


def main():
    d = json.load(open(sys.argv[1], encoding="utf8"))
    span = float(sys.argv[3]) if len(sys.argv) > 3 else 300.0
    n = int(sys.argv[4]) if len(sys.argv) > 4 else 900
    cols = int(sys.argv[5]) if len(sys.argv) > 5 else 3
    ps = d["places"]
    rows = -(-len(ps) // cols)
    sheet = Image.new("RGB", (cols * n, rows * (n + 18)), "black")
    for i, r in enumerate(ps):
        im = Image.new("RGB", (n, n), (112, 146, 84))
        g = ImageDraw.Draw(im)
        cx, cy = r["pos"]
        k = n / span

        def q(p):
            return ((p[0] - cx) * k + n / 2, (p[1] - cy) * k + n / 2)

        for f in r["fields"]:
            a, b = q(f[:2]), q((f[0] + f[2], f[1] + f[3]))
            g.rectangle([a, b], fill=(170, 160, 80), outline=(120, 110, 50))
        for rd in d["roads"]:
            g.line([q(p) for p in rd["points"]], fill=(110, 84, 58), width=max(1, int(rd["half_width"] * 2 * k)))
        for s in r["streets"]:
            g.line([q(p) for p in s["points"]], fill=(150, 126, 98) if s["real"] else (196, 182, 156), width=max(2, int(s["half_width"] * 2 * k)), joint="curve")
        sq = r["square"]
        g.rectangle([q(sq[:2]), q((sq[0] + sq[2], sq[1] + sq[3]))], fill=(205, 200, 190))
        for c in r.get("compounds", []):
            t = c["rect"]
            g.rectangle([q(t[:2]), q((t[0] + t[2], t[1] + t[3]))], fill=(190, 186, 178), outline=(90, 90, 90))
        for b in r["buildings"]:
            h = b["half"]
            x, y = b["pos"]
            col = ROLE.get(b["role"], (255, 0, 255))
            if b["role"] == "home":
                col = DIST.get(b.get("district", ""), col)
            if b.get("quarter") == "burned_district" and b["role"] == "home":
                col = (214, 120, 110)
            if "dir" in b:
                (hx, hy), (fx, fy) = b["half_l"], b["dir"]
                g.polygon([q((x + fy * hx * i + fx * hy * j, y - fx * hx * i + fy * hy * j)) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=col, outline=(60, 50, 40))
            else:
                g.rectangle([q((x - h[0], y - h[1])), q((x + h[0], y + h[1]))], fill=col, outline=(60, 50, 40))
            dx, dy = q(b["door"])
            g.ellipse([dx - 2, dy - 2, dx + 2, dy + 2], fill=(20, 20, 20))
            if b["role"] not in ("home", "ruin"):
                g.text((q((x - h[0], y))[0] + 1, q((x, y))[1] - 5), b["type"][:9], fill=(0, 0, 0))
        for w in r["walls"]:
            px, py = w["pos"]
            fx, fy = w["dir"]
            tx, ty = -fy, fx
            hx = 4.0 * w.get("sx", 1.0) if w["type"] != "wall_tower" else 3.0
            hy = 1.0 if not w["gate"] and w["type"] != "wall_tower" else 3.0
            cs = [(px + tx * a * hx + fx * b * hy, py + ty * a * hx + fy * b * hy) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            g.polygon([q(c) for c in cs], fill=(150, 70, 30) if w["gate"] else (50, 50, 56))
        for lp in r["lamps"]:
            a = q(lp)
            g.point(a, fill=(255, 240, 80))
        for dd in r["districts"]:
            a = q(dd["anchor"])
            g.text(a, dd["id"], fill=(160, 0, 160))
        x, y = (i % cols) * n, (i // cols) * (n + 18)
        sheet.paste(im, (x, y + 18))
        ImageDraw.Draw(sheet).text((x + 4, y + 3), "%s  %s %s  %s/%s  %d buildings" % (r["hamlet_id"], r["culture"], r["tier"], r["layout"], r["net"], len(r["buildings"])), fill="white")
    sheet.save(sys.argv[2])
    print(sheet.size)


main()
