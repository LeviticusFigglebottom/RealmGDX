# Draws pose_dump.gd's triangles, flat-shaded, as one sheet.
#   python pose_view.py <dump> <out.jpg> [columns] [cell width] [views: lock,foe,right,front (third person); rside,lside,rfront: a rider]
import sys, struct, numpy as np
from PIL import Image, ImageDraw
src, out = sys.argv[1:3]
cols_n = int(sys.argv[3]) if len(sys.argv) > 3 else 5
W = int(sys.argv[4]) if len(sys.argv) > 4 else 480
views = (sys.argv[5] if len(sys.argv) > 5 else 'lock').split(',')
data = open(src, 'rb').read()
p = 0
frames = []
while p < len(data):
    n, = struct.unpack_from('<I', data, p); p += 4
    name = data[p:p + n].decode(); p += n
    fp = data[p]; p += 1
    cam = np.frombuffer(data, '<f4', 12, p).reshape(4, 3); p += 48
    m, = struct.unpack_from('<I', data, p); p += 4
    tri = np.frombuffer(data, '<f4', m * 9, p).reshape(m, 3, 3); p += m * 36
    col = np.frombuffer(data, '<f4', m * 4, p).reshape(m, 4)[:, :3]; p += m * 16
    frames.append((name, fp, cam, tri, col))

def look(eye, at):
    z = np.array(eye, float) - np.array(at, float); z /= np.linalg.norm(z)
    x = np.cross([0, 1, 0], z); x /= np.linalg.norm(x)
    return np.array([x, np.cross(z, x), z, eye])

VIEW = {'lock': (look((-2.1, 2.45, -2.9), (-0.2, 1.05, 1.0)), 38), 'foe': (look((1.6, 1.4, 3.1), (0, 1.0, 0.2)), 40),
        'rside': (look((-5.4, 2.3, 1.6), (0, 1.45, 0.9)), 46), 'lside': (look((5.4, 2.3, 1.6), (0, 1.45, 0.9)), 46), 'rfront': (look((-2.8, 2.3, 5.6), (0, 1.35, 0.6)), 42),
        'right': (look((-3.4, 1.3, 0.4), (0, 1.0, 0.4)), 38), 'front': (look((0, 1.5, 3.6), (0, 1.05, 0)), 36)}

def draw(tri, col, cam, fov, w, h):
    q = (tri - cam[3]) @ cam[:3].T
    nr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9
    light = np.array([-0.4, 0.8, -0.45]); light = light / np.linalg.norm(light)
    toward = np.sign(np.sum(nr * (cam[3] - tri[:, 0]), axis=1, keepdims=True))
    sh = 0.45 + 0.55 * np.clip((nr * toward) @ light, 0, 1)
    rgb = np.clip(np.clip(col, 0, 1) ** 0.7 * sh[:, None], 0, 1) * 255
    f = h / 2 / np.tan(np.radians(fov / 2))
    img = np.full((h, w, 3), (150, 165, 175), np.uint8); zb = np.full((h, w), 1e9)
    near = -0.02
    for t, c in zip(q, rgb):
        if (t[:, 2] > near).all(): continue
        poly = []
        for i in range(3):
            a, b = t[i], t[(i + 1) % 3]
            if a[2] <= near: poly.append(a)
            if (a[2] <= near) != (b[2] <= near): poly.append(a + (b - a) * (near - a[2]) / (b[2] - a[2]))
        for k in range(1, len(poly) - 1):
            tt = np.array([poly[0], poly[k], poly[k + 1]]); iz = 1 / -tt[:, 2]
            x = w / 2 + tt[:, 0] * iz * f; y = h / 2 - tt[:, 1] * iz * f
            x0, x1 = max(0, int(np.floor(x.min()))), min(w - 1, int(np.ceil(x.max()))); y0, y1 = max(0, int(np.floor(y.min()))), min(h - 1, int(np.ceil(y.max())))
            if x0 > x1 or y0 > y1: continue
            d = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
            if abs(d) < 1e-9: continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
            a = ((y[1] - y[2]) * (gx - x[2]) + (x[2] - x[1]) * (gy - y[2])) / d
            b = ((y[2] - y[0]) * (gx - x[2]) + (x[0] - x[2]) * (gy - y[2])) / d
            g = 1 - a - b
            z = 1 / np.maximum(a * iz[0] + b * iz[1] + g * iz[2], 1e-9)
            s = zb[y0:y1 + 1, x0:x1 + 1]
            ok = (a >= 0) & (b >= 0) & (g >= 0) & (z < s)
            s[ok] = z[ok]; img[y0:y1 + 1, x0:x1 + 1][ok] = c
    return Image.fromarray(img)

cells = []
for name, fp, cam, tri, col in frames:
    if fp: cells.append((name, draw(tri, col, cam, 62, W, W * 9 // 16)))
    else:
        for v in views: cells.append((name + ' ' + v, draw(tri, col, VIEW[v][0], VIEW[v][1], W, W)))
h = cells[0][1].size[1]
rows = (len(cells) + cols_n - 1) // cols_n
sheet = Image.new('RGB', (W * cols_n, h * rows))
dr = ImageDraw.Draw(sheet)
for i, (name, im) in enumerate(cells):
    at = (i % cols_n * W, i // cols_n * h); sheet.paste(im, at); dr.text((at[0] + 4, at[1] + 3), name, fill=(120, 0, 0))
sheet.save(out, quality=90); print(out, sheet.size)
