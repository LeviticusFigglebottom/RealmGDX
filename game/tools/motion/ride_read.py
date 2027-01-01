"""Table of tools/motion/ride_probe.gd's rides.  python ride_read.py <dir> [<dir> ...]
For each ride: how far (cm, 5 to 95 %) hips, saddle, feet, head and lens go up and down about their own way (a mean over one
second), how far the hips leave the saddle, and how sharply they move: the greatest speed (m/s) and acceleration (m/s2, over 1/30 s)."""
import csv, glob, os, sys


def smooth(v, n):
    out, s = [], [0.0]
    for x in v:
        s.append(s[-1] + x)
    for i in range(len(v)):
        a, b = max(0, i - n), min(len(v), i + n + 1)
        out.append((s[b] - s[a]) / (b - a))
    return out


def span(v):
    s = sorted(v)
    return (s[int(len(s) * 0.95)] - s[int(len(s) * 0.05)]) * 100.0


def one(path):
    rows = [r for r in csv.DictReader(open(path)) if float(r["t"]) >= -0.5]
    t = [float(r["t"]) for r in rows]
    if len(t) < 20:
        return None
    dt = (t[-1] - t[0]) / (len(t) - 1)
    n = int(0.5 / dt)
    c = {k: [float(r[k]) for r in rows] for k in ("horse", "seat", "body", "hips", "foot_r", "head", "lens", "ground")}
    way = smooth(c["horse"], n)
    rel = {k: [a - b for a, b in zip(v, smooth(v, n))][n:-n] for k, v in c.items()}
    gap = [h - s for h, s in zip(c["hips"], c["seat"])][n:-n]
    w = max(1, round(1 / 30 / dt))
    def sharp(v):
        vel = [(v[i + 1] - v[i]) / dt for i in range(len(v) - 1)]
        acc = [(v[i + w] - 2 * v[i] + v[i - w]) / (w * dt) ** 2 for i in range(w, len(v) - w)]
        return max(map(abs, vel)), max(map(abs, acc)), sum(x * x for x in acc) ** 0.5 / len(acc) ** 0.5
    hv, ha, hr = sharp(rel["hips"])
    lv, la, lr = sharp(rel["lens"])
    return [span(rel[k]) for k in ("horse", "seat", "body", "hips", "foot_r", "head", "lens")] + [span(gap), hv, ha, hr, la, lr]


for d in sys.argv[1:]:
    print("== " + d)
    print("%-15s %6s %6s %6s %6s %6s %6s %6s %7s | %6s %6s %6s | %6s %6s" % ("ride", "horse", "seat", "body", "hips", "foot", "head", "lens", "hip-st", "hip v", "hip a", "rms a", "lens a", "rms a"))
    for p in sorted(glob.glob(os.path.join(d, "*.csv"))):
        r = one(p)
        if r:
            print("%-15s %6.1f %6.1f %6.1f %6.1f %6.1f %6.1f %6.1f %7.1f | %6.2f %6.1f %6.1f | %6.1f %6.1f" % ((os.path.basename(p)[:-4],) + tuple(r)))
