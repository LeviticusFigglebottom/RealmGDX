"""Monsters side by side without an engine (pymodel.py builds and poses them, preview.py's rasteriser draws them).

  python -B tools/creatures/lineup.py out.png [--clip stand:0] [--cell 420x520] [--yaws 28,90] [--face .35] species[+outfit][:coat] ...
  python -B tools/creatures/lineup.py out.png --clips stand:0,rear:1,strike:.55 species[:coat]      many moments of each

Each picture is framed to the creature unless --metres gives one scale for all. For judging shape and paint while the
data is edited; the frames that count are the game's."""
import argparse
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import preview                                                       # noqa: E402
import pymodel                                                       # noqa: E402


def shot(a):
    what, clip, ph, yaws, w, h, fit, face, label, metres = a
    sp, _, coat = what.partition(":")
    names = sp.split("+")
    spec = pymodel.load(names[0], names[1:])
    m = pymodel.Mesh(spec)
    d = m.arrays()
    tex = pymodel.paint(m, coat or next(iter(spec.get("coats", {"": 0}))))
    M = pymodel.Motion(spec).pose(clip, ph)
    b = d["bk"][:, 0].astype(int)
    v = np.einsum("nij,nj->ni", M[b][:, :, :3], d["v"]) + M[b][:, :, 3]
    lo, hi = np.percentile(v, 1, axis=0), np.percentile(v, 99, axis=0)
    if face:
        hb = pymodel.Motion(spec).ix.get("head", 0)
        q = v[b == hb]
        at = np.array([0, (q[:, 1].min() + q[:, 1].max()) / 2, q[:, 2].mean()])
        span = hi[1] * face
    elif metres:
        at, span = np.array([(lo[0] + hi[0]) / 2, metres * .45, (lo[2] + hi[2]) / 2]), metres
    else:
        at = (lo + hi) / 2
        span = max(hi[1] - lo[1], (hi[0] - lo[0]) * h / w, (hi[2] - lo[2]) * h / w * .8)
    fov, out = 26, []
    for yaw in yaws:
        dist = span * fit / 2 / math.tan(math.radians(fov) / 2) + (0 if metres else (hi[2] - lo[2]) / 2)
        y = math.radians(yaw)
        eye = at + np.array([math.sin(y) * dist, dist * .10, math.cos(y) * dist])
        im = preview.render(d, tex, M, eye, at, fov, w, h)
        ImageDraw.Draw(im).text((6, 4), label, fill=(20, 20, 20))
        out.append(im)
    return out, "%s: %d tris, %d bones, atlas %d, %.2f m high, lowest %.2f" % (sp, len(d["i"]), len(M), m.size, hi[1], v[:, 1].min())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("what", nargs="+")
    ap.add_argument("--clip", default="stand:0")
    ap.add_argument("--clips", default="")
    ap.add_argument("--cell", default="420x520")
    ap.add_argument("--fit", type=float, default=1.15)
    ap.add_argument("--yaws", default="28")
    ap.add_argument("--face", type=float, default=0)
    ap.add_argument("--metres", type=float, default=0, help="one scale for all: this many metres to the picture's height")
    ap.add_argument("--cols", type=int, default=6)
    a = ap.parse_args()
    clips = [c.split(":") for c in (a.clips or a.clip).split(",")]
    w, h = [int(q) for q in a.cell.split("x")]
    yaws = [float(y) for y in a.yaws.split(",")]
    todo = [(q, c[0], float(c[1]), yaws, w, h, a.fit, a.face, q + (" %s %s" % tuple(c) if len(clips) > 1 else ""), a.metres) for q in a.what for c in clips]
    with ProcessPoolExecutor(min(10, len(todo))) as ex:
        res = list(ex.map(shot, todo))
    seen = set()
    for q, t in zip(todo, res):
        if q[0] not in seen or float(t[1].rsplit(" ", 1)[1]) < -.12:
            print(t[1] + ("" if q[0] not in seen else "   <- %s %s" % (q[1], q[2])))
        seen.add(q[0])
    ims = [i for q in res for i in q[0]]
    cols = min(a.cols, len(ims))
    sheet = Image.new("RGB", (cols * w, -(-len(ims) // cols) * h))
    for i, im in enumerate(ims):
        sheet.paste(im, (i % cols * w, i // cols * h))
    sheet.save(a.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
