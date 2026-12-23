"""What a player sees of the Vault Warden's strokes in first person, without an engine: can each be told in its wind-up?

  python -B tools/creatures/warden_eyes.py out.png [--bare] [--blind SEED] [--at .2,.5] [--dist 2.0]

Rows: the strokes; columns: the moments (.5 = raised and held, .6 the blow). The eye is 1.6 m up, level, fov 62, as a hero's.
--blind shuffles the rows and leaves the names off; the order is printed to <out>.txt, to be read after guessing."""
import argparse
import os
import random
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import preview                                                       # noqa: E402
import pymodel                                                       # noqa: E402

STROKES = ["left_cut", "right_cut", "thrust", "overhead", "great_sweep"]


def shot(a):
    sp, clip, t, dist, w, h = a
    spec = pymodel.load(sp, [])
    m = pymodel.Mesh(spec)
    M = pymodel.Motion(spec).pose(clip, t)
    eye = np.array([0.0, 1.6, dist])
    return preview.render(m.arrays(), pymodel.paint(m, next(iter(spec["coats"]))), M, eye, eye + np.array([0, 0.0, -1.0]), 62, w, h)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--bare", action="store_true")
    ap.add_argument("--blind", type=int, default=-1)
    ap.add_argument("--at", default=".2,.5")
    ap.add_argument("--dist", type=float, default=2.0)
    ap.add_argument("--cell", default="640x360")
    a = ap.parse_args()
    rows, at = list(STROKES), [float(q) for q in a.at.split(",")]
    if a.blind >= 0:
        random.Random(a.blind).shuffle(rows)
        open(a.out + ".txt", "w").write(" ".join(rows))
    w, h = [int(q) for q in a.cell.split("x")]
    todo = [("vault_warden_bare" if a.bare else "vault_warden", s, t, a.dist, w, h) for s in rows for t in at]
    with ProcessPoolExecutor(min(6, len(todo))) as ex:
        ims = list(ex.map(shot, todo))
    out = Image.new("RGB", (w * len(at), h * len(rows)))
    for i, im in enumerate(ims):
        if a.blind < 0:
            ImageDraw.Draw(im).text((6, 4), "%s %s" % todo[i][1:3], fill=(20, 20, 20))
        out.paste(im, (i % len(at) * w, i // len(at) * h))
    out.save(a.out)


if __name__ == "__main__":
    main()
