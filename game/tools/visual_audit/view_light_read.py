"""Numbers out of view_light.gd's pictures: for his hand and for what it holds the light before the curve and the colour on the screen.

  python -I -B game/tools/visual_audit/view_light_read.py DIR
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

LINEAR = 0.12


def read(path):
    return np.asarray(Image.open(path).convert("RGB")).astype(float)


def line(rgb, lin):
    a = lin / 255.0
    a = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4) / LINEAR
    o = np.argsort(a.sum(1))
    out = []
    for q in (0.25, 0.5, 0.9):
        i = o[int(len(o) * q)]
        out.append("%s from %s" % ("/".join("%d" % v for v in rgb[i]), " ".join("%.2f" % v for v in a[i])))
    white = (rgb.min(1) > 200).mean() * 100
    return "%6d px, %3.0f %% paler than 200 in every colour | " % (len(a), white) + " | ".join(out)


d = sys.argv[1]
for p in sorted(glob.glob(os.path.join(d, "*.mask.png"))):
    name = os.path.basename(p)[:-9]
    m = read(p)
    rgb, lin = read(os.path.join(d, name + ".png")), read(os.path.join(d, name + ".lin.png"))
    for what, mask in (("hand", (m[..., 0] > 200) & (m[..., 2] > 200) & (m[..., 1] < 90)), ("holds", (m[..., 1] > 200) & (m[..., 0] < 90))):
        if mask.sum() > 50:
            print("%-16s %-5s %s" % (name, what, line(rgb[mask], lin[mask])))
            s = os.path.join(d, name + ".sum.png")
            b = os.path.join(d, name + "_body_material")
            if os.path.exists(s):
                print("%-16s %-5s without the eye: %s" % (name, what, line(rgb[mask], read(s)[mask])))
            if os.path.exists(b + ".png"):
                print("%-16s %-5s body's material: %s" % (name, what, line(read(b + ".png")[mask], read(b + ".lin.png")[mask])))
