"""The ten seats of a realm from above, great and small, drawn from the data (lands/seats.json): no render, a plan.
    python3 -B tools/town_life/seats_sheet.py [docs/cloud/ct/seats_plan.png]"""
import json
import sys
from math import hypot
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import seats_lint as L  # noqa: E402

PX, CELL = 5, 350
INK = {"rule": "#a8322a", "council": "#c77f2f", "guard": "#4d6a86", "holy": "#7d5a96", "store": "#8a7a45", "": "#9a938a"}


def main(out: Path) -> None:
    d, r = json.loads(L.SEATS.read_text(encoding="utf-8")), L.rules()
    big, small = ImageFont.load_default(17), ImageFont.load_default(12)
    im = Image.new("RGB", (CELL * 5, (CELL + 34) * 4 + 40), "#f4efe4")
    g = ImageDraw.Draw(im)
    g.text((10, 10), "The seat of a realm, one a people (plan from the data). Red: who rules. Orange: council. Blue: guard. Violet: temple. Brown: stores. Dots: where the arms hang.", fill="#222", font=big)
    for row, kind in enumerate(("seats", "small")):
        for i, p in enumerate(d["seats"]):
            s = d["seats"][p] if kind == "seats" else {**d["seats"][p], "inner": {}, "props": [], **d["small"][p]}
            ox, oy = CELL * (i % 5) + CELL // 2, 40 + (CELL + 34) * (row * 2 + i // 5) + 30 + CELL // 2
            at = lambda x, y, ox=ox, oy=oy: (ox + x * PX, oy + y * PX)
            g.text((ox - CELL // 2 + 8, oy - CELL // 2 - 24), f"{p.replace('_', ' ')}: {s['name']}{'' if row == 0 else ', small'}", fill="#222", font=big)
            g.rectangle([at(-s["way_half_m"], s["way"]), at(s["way_half_m"], s["half"][1] + 2)], fill="#ddd0b4")
            for ring in (s, s.get("inner") or {}):
                for k, (a, b) in enumerate(L.edges(ring.get("ring", []))):
                    if k in ring.get("open", []):
                        continue
                    n = hypot(b[0] - a[0], b[1] - a[1])
                    if k in ring.get("gates", []):
                        for t0, t1 in ((0, (n - L.GATE_M) / 2 / n), ((n + L.GATE_M) / 2 / n, 1)):
                            g.line([at(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0), at(a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], fill="#3b352c", width=8)
                    else:
                        g.line([at(*a), at(*b)], fill="#3b352c", width=8)
            for t, x, y, turn in s["items"]:
                bx = L.box(x, y, L.half(r, L.form(s, r, p, t)), turn)
                role = next((k for k, v in s["serves"].items() if v == t), "")
                g.rectangle([at(bx[0], bx[1]), at(bx[2], bx[3])], fill=INK[role], outline="#222")
                g.text(at(bx[0] + 0.4, bx[1] + 0.2), L.form(s, r, p, t).replace("_", "\n"), fill="white", font=small, spacing=0)
            for x, y, _ in s["arms"]:
                g.ellipse([at(x - 0.6, y - 0.6), at(x + 0.6, y + 0.6)], fill="#d4a800", outline="#222")
    im.save(out)


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else L.ROOT / "docs/cloud/ct/seats_plan.png")
