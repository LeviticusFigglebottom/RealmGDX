"""A look at creatures without a window: poses them in headless Godot, rasterises here (numpy).

  python -I -B tools/creatures/preview.py out.png horse[+riding_tack][:coat] [walk,trot] [--n 6] [--turn 5] [--dist 5.6] [--cell 480]

Each creature gives a row of `turn` views at rest, then a row of `n` moments per clip, side on. Set GODOT. For judging
shape, proportion and paint while the data is edited; the frames that count are the game's."""
import argparse
import json
import math
import os
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw

SUN = np.array([0.42, 0.74, 0.52])
SUN = SUN / np.linalg.norm(SUN)


def look(eye, at):
    f = at - eye
    f = f / np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0])
    r = r / np.linalg.norm(r)
    return np.stack([r, np.cross(r, f), -f])


def end(r):
    """Godot and what it started: on Windows the console program is only the parent of the real one."""
    if os.name == "nt":
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(r.pid)], capture_output=True)
    else:
        r.kill()
    r.wait()


def render(d, tex, pose, eye, at, fov, w, h):
    """`pose` None: d["v"] already stands as it is to be drawn."""
    ss = 2
    W, H = w * ss, h * ss
    img = np.empty((H, W, 3), np.float32)
    img[:] = (0.62, 0.70, 0.77)
    z = np.full((H, W), 1e9, np.float32)
    M = np.tile(np.eye(3, 4), (int(d["bk"][:, 0].max()) + 1, 1, 1)) if pose is None else np.array(pose, np.float32).reshape(-1, 3, 4)
    bone = d["bk"][:, 0].astype(int)
    kind = d["bk"][:, 1].astype(int)
    v = np.einsum("nij,nj->ni", M[bone][:, :, :3], d["v"]) + M[bone][:, :, 3]
    n = np.einsum("nij,nj->ni", M[bone][:, :, :3], d["n"])
    R = look(eye, at)
    k = H / 2 / math.tan(math.radians(fov) / 2)
    # the ground, with her shadow
    ys, xs = np.mgrid[0:H, 0:W]
    dirs = np.stack([(xs + 0.5 - W / 2) / k, -(ys + 0.5 - H / 2) / k, -np.ones_like(xs, float)], -1) @ R
    t = np.where(dirs[..., 1] < -1e-4, -eye[1] / np.minimum(dirs[..., 1], -1e-4), 1e9)
    gp = eye + dirs * t[..., None]
    g = (dirs[..., 1] < -1e-4) & (t < 60)
    img[g] = (0.30, 0.42, 0.20)
    res = 128
    sh = np.zeros((res, res), bool)
    sp = v - SUN * (v[:, 1:2] / SUN[1])
    ext = 3.2
    for a, b, c in d["i"]:
        q = (sp[[a, b, c]][:, [0, 2]] / ext * 0.5 + 0.5) * res
        x0, y0 = np.floor(q.min(0)).astype(int)
        x1, y1 = np.ceil(q.max(0)).astype(int)
        for yy in range(max(0, y0), min(res, y1)):
            for xx in range(max(0, x0), min(res, x1)):
                p = (xx + 0.5, yy + 0.5)
                s = [(q[(j + 1) % 3][0] - q[j][0]) * (p[1] - q[j][1]) - (q[(j + 1) % 3][1] - q[j][1]) * (p[0] - q[j][0]) for j in range(3)]
                if min(s) >= 0 or max(s) <= 0:
                    sh[yy, xx] = True
    u = ((gp[..., [0, 2]] / ext * 0.5 + 0.5) * res)
    ok = g & (u[..., 0] >= 0) & (u[..., 0] < res) & (u[..., 1] >= 0) & (u[..., 1] < res)
    ui = np.clip(u, 0, res - 1).astype(int)
    img[ok & sh[ui[..., 1], ui[..., 0]]] *= 0.55
    cam = (v - eye) @ R.T
    px = np.stack([cam[:, 0] / -cam[:, 2] * k + W / 2, -cam[:, 1] / -cam[:, 2] * k + H / 2], -1)
    iz = 1.0 / -cam[:, 2]
    ts = tex.shape[0]
    for a, b, c in d["i"]:
        # a face across an elbow hangs on two bones: its front is where its corners are, not the turned normal of the first
        fn = np.cross(v[b] - v[a], v[c] - v[a]) if "wound" in d else n[a]
        if np.dot(fn, eye - v[a]) <= 0:
            continue
        p = px[[a, b, c]]
        x0, y0 = np.maximum(0, np.floor(p.min(0))).astype(int)
        x1, y1 = np.ceil(p.max(0)).astype(int)
        x1, y1 = min(W, x1), min(H, y1)
        if x1 <= x0 or y1 <= y0:
            continue
        ar = (p[1][0] - p[0][0]) * (p[2][1] - p[0][1]) - (p[1][1] - p[0][1]) * (p[2][0] - p[0][0])
        if abs(ar) < 1e-9:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        w1 = ((X - p[0][0]) * (p[2][1] - p[0][1]) - (Y - p[0][1]) * (p[2][0] - p[0][0])) / ar
        w2 = ((p[1][0] - p[0][0]) * (Y - p[0][1]) - (p[1][1] - p[0][1]) * (X - p[0][0])) / ar
        w0 = 1 - w1 - w2
        e = -1e-4
        m = (w0 >= e) & (w1 >= e) & (w2 >= e)
        if not m.any():
            continue
        q = w0 * iz[a] + w1 * iz[b] + w2 * iz[c]
        dep = 1 / np.where(q == 0, 1e-9, q)
        zz = z[y0:y1, x0:x1]
        m &= dep < zz
        uv = (w0[..., None] * d["uv"][a] * iz[a] + w1[..., None] * d["uv"][b] * iz[b] + w2[..., None] * d["uv"][c] * iz[c]) * dep[..., None]
        tx = np.clip((uv * ts).astype(int), 0, ts - 1)
        col = tex[tx[..., 1], tx[..., 0]]
        m &= col[..., 3] > 0.5
        if not m.any():
            continue
        fn = fn / max(1e-6, np.linalg.norm(fn))
        lit = 0.95 * max(0.0, float(fn @ SUN)) * np.array([1.0, 0.95, 0.85]) + (0.42 + 0.16 * fn[1]) * np.array([0.9, 0.97, 1.1])
        if kind[a] == 5:
            lit = np.array([1.0, 1.0, 1.0])
        lin = (col[..., :3] ** 2.2) * lit
        zz[m] = dep[m]
        img[y0:y1, x0:x1][m] = np.clip(lin, 0, 1)[m] ** (1 / 2.2)
    img = img.reshape(h, ss, w, ss, 3).mean((1, 3))
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("what", nargs="+", help="species[+outfit...][:coat][@clip,clip]")
    ap.add_argument("--n", type=int, default=6)
    ap.add_argument("--turn", type=int, default=5)
    ap.add_argument("--dist", type=float, default=5.6)
    ap.add_argument("--look", type=float, default=1.1)
    ap.add_argument("--cell", type=int, default=440)
    ap.add_argument("--yaw", type=float, default=90)
    ap.add_argument("--rest", default="stand")
    ap.add_argument("--limit", type=int, default=300, help="seconds Godot may take")
    a = ap.parse_args()
    jobs = []
    for i, w in enumerate(a.what):
        body, _, clips = w.partition("@")
        sp, _, coat = body.partition(":")
        names = sp.split("+")
        poses = [[a.rest, 0.0]]
        for c in [x for x in clips.split(",") if x]:
            poses += [[c, k / a.n] for k in range(a.n)]
        jobs.append({"id": "c%d" % i, "species": names[0], "outfits": names[1:], "coat": coat, "poses": poses})
    tmp = tempfile.mkdtemp()
    with open(os.path.join(tmp, "jobs.json"), "w") as f:
        json.dump(jobs, f)
    t = tmp.replace("\\", "/")
    r = subprocess.Popen([os.environ["GODOT"], "--headless", "--path", "game", "--script", "res://tools/creatures/creature_dump.gd",
                          "--", "out=" + t, "jobs=" + t + "/jobs.json"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf8", errors="replace")
    try:
        said = r.communicate(timeout=a.limit)[0]
    except subprocess.TimeoutExpired:
        end(r)
        sys.exit("preview: no end after %d s, stopped" % a.limit)
    except BaseException:
        end(r)
        raise
    for line in said.splitlines():
        if line.strip() and not line.startswith("Godot Engine"):
            print(line)
    if r.returncode:
        sys.exit("preview: creature_dump.gd failed, %d" % r.returncode)
    cw, ch = a.cell, a.cell * 3 // 4
    rows = []
    for j in jobs:
        with open(os.path.join(tmp, j["id"] + ".json")) as f:
            raw = json.load(f)
        d = {"v": np.array(raw["v"], np.float32).reshape(-1, 3), "n": np.array(raw["n"], np.float32).reshape(-1, 3),
             "uv": np.array(raw["uv"], np.float32).reshape(-1, 2), "bk": np.array(raw["bk"], np.float32).reshape(-1, 2),
             "i": np.array(raw["i"], int).reshape(-1, 3)}
        tex = np.asarray(Image.open(os.path.join(tmp, j["id"] + ".png")).convert("RGBA"), np.float32) / 255
        at = np.array([0, a.look * 0.92, 0])
        row = []
        for k in range(a.turn):
            an = math.tau * k / a.turn + 0.6
            row.append(render(d, tex, raw["poses"][0], np.array([math.sin(an) * a.dist, a.look + a.dist * 0.12, math.cos(an) * a.dist]), at, 34, cw, ch))
        if row:
            rows.append(row)
        rest = raw["poses"][1:]
        y = math.radians(a.yaw)
        eye = np.array([math.sin(y) * a.dist, a.look + a.dist * 0.06, math.cos(y) * a.dist])
        for k in range(0, len(rest), a.n):
            row = []
            for m in range(a.n):
                im = render(d, tex, rest[k + m], eye, at, 34, cw, ch)
                ImageDraw.Draw(im).text((6, 4), "%s %.2f" % tuple(raw["labels"][1 + k + m]), fill=(20, 20, 20))
                row.append(im)
            rows.append(row)
    W = max(len(r) for r in rows) * cw
    sheet = Image.new("RGB", (W, len(rows) * ch))
    for y, r in enumerate(rows):
        for x, im in enumerate(r):
            sheet.paste(im, (x * cw, y * ch))
    sheet.save(a.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
