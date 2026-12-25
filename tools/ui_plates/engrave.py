"""Draws the World Codex's woodcuts from the game's own models: hatched ink with a thin wash of colour, on nothing, so
the page's vellum shows through. No GPU and no window: surface points are thrown at a depth buffer.

  godot --headless --path game --script res://tools/ui_plates/dump_models.gd -- out=<dump>
  python tools/ui_plates/engrave.py <dump> game/ui/textures/codex [name ...] [--jobs 6]

One plate per dumped model (arch_*, poi_*, beast_*), one landscape per biome (biome_*, landscapes.py), and a scene for
each landmark and lair no builder makes yet (places.py).
"""
import json, os, sys, zlib, io
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

W, H, SS = 600, 375, 2          # plate size, and how much larger it is drawn
INK = np.array([43, 28, 17], np.float32)
LIGHT = np.array([-0.55, 0.72, 0.42], np.float32); LIGHT /= np.linalg.norm(LIGHT)


def seed_of(name):
    return zlib.crc32(name.encode())


def camera(yaw, pitch):
    y, p = np.radians(yaw), np.radians(pitch)
    right = np.array([np.cos(y), 0, -np.sin(y)])
    fwd = np.array([-np.sin(y) * np.cos(p), -np.sin(p), -np.cos(y) * np.cos(p)])   # from the eye into the scene
    up = np.cross(right, fwd)
    return right.astype(np.float32), up.astype(np.float32), fwd.astype(np.float32)


def voxel_points(vox, pal, scale_px, cam):
    """Points on the three visible faces of every surface voxel. vox: [y, z, x] of palette ids."""
    right, up, fwd = cam
    solid = np.pad(vox != 0, 1)
    P, C, N = [], [], []
    k = max(1, int(np.ceil(scale_px * 1.25)))
    o = (np.arange(k) + 0.5) / k
    faces = [((0, 1, 0), 1, 0, 0), ((0, 0, 1), 0, 1, 0), ((0, 0, -1), 0, -1, 0), ((1, 0, 0), 0, 0, 1), ((-1, 0, 0), 0, 0, -1)]
    for n, dy, dz, dx in faces:
        if np.dot(n, fwd) >= 0:
            continue
        s = solid[1:-1, 1:-1, 1:-1]
        nb = solid[1 + dy:solid.shape[0] - 1 + dy, 1 + dz:solid.shape[1] - 1 + dz, 1 + dx:solid.shape[2] - 1 + dx]
        ys, zs, xs = np.nonzero(s & ~nb)
        if len(ys) == 0:
            continue
        base = np.stack([xs, ys, zs], 1).astype(np.float32)
        col = pal[vox[ys, zs, xs]]
        a, b = np.meshgrid(o, o)
        a, b = a.ravel(), b.ravel()
        off = np.zeros((len(a), 3), np.float32)
        ax = [i for i in range(3) if n[i] == 0]
        off[:, ax[0]], off[:, ax[1]] = a, b
        for i in range(3):
            if n[i] == 1:
                off[:, i] = 1
        P.append((base[:, None, :] + off[None]).reshape(-1, 3))
        C.append(np.repeat(col, len(a), 0))
        N.append(np.tile(np.array(n, np.float32), (len(base) * len(a), 1)))
    return np.concatenate(P), np.concatenate(C), np.concatenate(N)


def mesh_points(pos, uv, idx, tex, step):
    """Points over every triangle, coloured from the texture. pos in model units; step: spacing."""
    t = pos[idx.reshape(-1, 3)]
    tuv = uv[idx.reshape(-1, 3)]
    e1, e2 = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    n = np.cross(e2, e1)
    area = np.linalg.norm(n, axis=1)
    n = n / np.maximum(area, 1e-9)[:, None]
    long = np.maximum(np.linalg.norm(e1, axis=1), np.linalg.norm(e2, axis=1))
    P, C, N = [], [], []
    k_all = np.ceil(long / step).astype(int) + 1
    k_all = np.clip(np.where(k_all > 40, -(-k_all // 40) * 40, k_all), 2, 1600)      # big faces in steps of 40, few groups
    th, tw = tex.shape[:2]
    for k in np.unique(k_all):
        sel = np.nonzero(k_all == k)[0]
        g = (np.arange(k) + 0.33) / k
        a, b = np.meshgrid(g, g)
        m = a + b <= 1.0
        a, b = a[m], b[m]
        for part in np.array_split(sel, max(1, len(sel) * len(a) // 3000000 + 1)):
            p = t[part, 0][:, None] + a[None, :, None] * e1[part][:, None] + b[None, :, None] * e2[part][:, None]
            q = tuv[part, 0][:, None] + a[None, :, None] * (tuv[part, 1] - tuv[part, 0])[:, None] + b[None, :, None] * (tuv[part, 2] - tuv[part, 0])[:, None]
            tx = np.clip((q[..., 0] * tw).astype(int), 0, tw - 1); ty = np.clip((q[..., 1] * th).astype(int), 0, th - 1)
            P.append(p.reshape(-1, 3)); C.append(tex[ty, tx, :3].reshape(-1, 3).astype(np.float32))
            N.append(np.repeat(n[part], len(a), 0))
    return np.concatenate(P).astype(np.float32), np.concatenate(C), np.concatenate(N).astype(np.float32)


def draw(name, P, C, N, cam, scale_px, centre, ground_y=None, tint=0.62, sky=None):
    """The plate: depth buffer, light, cast shadow, hatching, outlines, wash."""
    right, up, fwd = cam
    w, h = W * SS, H * SS
    rng = np.random.default_rng(seed_of(name))
    d = P - centre
    u = (d @ right) * scale_px + w / 2
    v = h / 2 - (d @ up) * scale_px
    z = d @ fwd
    iu, iv = u.astype(np.int32), v.astype(np.int32)
    ok = (iu >= 0) & (iu < w) & (iv >= 0) & (iv < h)
    ii = iv[ok] * w + iu[ok]; zz = z[ok]
    order = np.argsort(-zz, kind='stable')
    ii = ii[order]
    depth = np.full(w * h, np.inf, np.float32); col = np.zeros((w * h, 3), np.float32); nor = np.zeros((w * h, 3), np.float32)
    depth[ii] = zz[order]; col[ii] = C[ok][order]; nor[ii] = N[ok][order]
    depth, col, nor = depth.reshape(h, w), col.reshape(h, w, 3), nor.reshape(h, w, 3)
    # close pinholes
    hole = ~np.isfinite(depth)
    near = ndi.minimum_filter(depth, 3)
    filled = hole & (ndi.uniform_filter((~hole).astype(np.float32), 3) > 0.6)
    if filled.any():
        idx = ndi.distance_transform_edt(hole, return_distances=False, return_indices=True)
        depth[filled] = near[filled]
        col[filled] = col[idx[0][filled], idx[1][filled]]; nor[filled] = nor[idx[0][filled], idx[1][filled]]
    body = np.isfinite(depth)
    # shadow map along the light
    ref = np.array([0, 1, 0], np.float32)
    lr = np.cross(ref, LIGHT); lr /= np.linalg.norm(lr); lu = np.cross(LIGHT, lr)
    sres = 2.0 / scale_px * SS
    lu0, lv0 = d @ lr, d @ lu; ld = d @ LIGHT
    a0, b0 = lu0.min(), lv0.min()
    sw, sh = int((lu0.max() - a0) / sres) + 2, int((lv0.max() - b0) / sres) + 2
    smap = np.full(sw * sh, -np.inf, np.float32)
    si = ((lv0 - b0) / sres).astype(int) * sw + ((lu0 - a0) / sres).astype(int)
    so = np.argsort(ld, kind='stable'); smap[si[so]] = ld[so]
    yy, xx = np.mgrid[0:h, 0:w]
    lit = np.ones((h, w), np.float32)
    if body.any():
        pu = (xx[body] - w / 2) / scale_px; pv = (h / 2 - yy[body]) / scale_px
        q = pu[:, None] * right + pv[:, None] * up + depth[body][:, None] * fwd
        qi = np.clip(((q @ lu - b0) / sres).astype(int), 0, sh - 1) * sw + np.clip(((q @ lr - a0) / sres).astype(int), 0, sw - 1)
        lit[body] = (q @ LIGHT > smap[qi] - 3.2 * sres).astype(np.float32)
        lit = np.where(body, ndi.uniform_filter(lit, 3), 1)
    diff = np.clip(nor @ LIGHT, 0, 1)
    far = np.where(body, depth, np.nanmax(np.where(body, depth, np.nan)) if body.any() else 0)
    ao = np.clip((far - ndi.gaussian_filter(far, 9 * SS / 2)) / (18.0 / scale_px * SS), 0, 1)
    lum = (col @ np.array([0.3, 0.55, 0.15], np.float32)) / 255.0
    dark = 1.0 - (0.30 + 0.62 * diff * lit + 0.08) * (0.55 + 0.62 * np.sqrt(np.clip(lum, 0, 1)))
    dark = np.clip(dark + 0.34 * ao, 0, 1)
    # hatching: strokes that lean with the face they lie on, a second set across the darkest
    wob = ndi.gaussian_filter(rng.standard_normal((h, w)).astype(np.float32), 14); wob *= 2.4 / max(wob.std(), 1e-6)
    grain = ndi.gaussian_filter(rng.standard_normal((h, w)).astype(np.float32), 1.6); grain /= max(grain.std(), 1e-6)
    sp = 5.4
    ang = np.where(np.abs(nor[..., 1]) > 0.7, 0.12, np.where(np.abs(nor[..., 0]) > np.abs(nor[..., 2]), 1.05, -0.78))
    def strokes(angle, spacing, amount):
        t = (xx * np.sin(angle) + yy * np.cos(angle) + wob) / spacing
        tri = np.abs((t % 1.0) - 0.5) * 2.0
        width = np.clip(amount, 0, 1) * 0.92
        return np.clip((width - (1 - tri) + 0.05 * grain) * spacing * 0.55 + 0.5, 0, 1) * (amount > 0.03)
    ink = strokes(ang, sp, np.clip((dark - 0.40) * 1.25, 0, 0.80))
    ink = np.maximum(ink, strokes(ang + 1.35, sp * 1.05, np.clip((dark - 0.68) * 1.7, 0, 0.75)))
    ink *= body
    # outlines
    dn = np.where(body, depth, depth[body].max() + 40 if body.any() else 0)
    jump = np.maximum(ndi.maximum_filter(dn, 3) - dn, 0)
    outer = ndi.binary_dilation(body, iterations=2) & ~ndi.binary_erosion(body, iterations=1)
    edge = np.clip((jump * scale_px / SS - 5.0) / 6.0, 0, 1)
    nd = sum(ndi.maximum_filter(nor[..., i], 3) - ndi.minimum_filter(nor[..., i], 3) for i in range(3))
    crease = np.clip(nd - 0.5, 0, 1) * 0.42
    cl = ndi.gaussian_filter(lum, 1.0); mat = np.clip((ndi.maximum_filter(cl, 3) - ndi.minimum_filter(cl, 3) - 0.10) * 3.2, 0, 0.5)
    line = np.maximum.reduce([np.where(outer, 0.95, 0), ndi.gaussian_filter(np.maximum(edge, 0), 0.6), crease * body, mat * body])
    ink = np.maximum(ink * 0.86, line)
    # the wash: the model's own colours, thinned
    grey = lum[..., None] * 255
    tone = np.clip((col * 0.86 + grey * 0.14) * (0.92 + 0.42 * diff * lit)[..., None] + 16, 0, 255)
    wash = body * np.clip(tint * (0.80 + 0.10 * ndi.gaussian_filter(grain, 6) * 3), 0, 0.9)
    if sky is not None:
        wash, tone = sky(xx / w, yy / h, body, wash, tone, wob, grain)
    out_a = np.clip(ink + wash * (1 - ink), 0, 1)
    rgb = (INK * ink[..., None] + tone * (wash * (1 - ink))[..., None]) / np.maximum(out_a, 1e-4)[..., None]
    # a soft vignette, so no plate ends in a hard cut
    ex = np.clip(np.minimum(xx, w - xx) / (0.05 * w) + 0.25 * wob / 6, 0, 1); ey = np.clip(np.minimum(yy, h - yy) / (0.03 * h) + 0.25 * wob / 6, 0, 1)
    out_a = out_a * ex * ey
    im = np.dstack([rgb, out_a[..., None] * 255]).clip(0, 255)
    # shrink with premultiplied colour
    a = im[..., 3:4] / 255
    pm = np.dstack([im[..., :3] * a, im[..., 3:4]]).reshape(H, SS, W, SS, 4).mean((1, 3))
    aa = np.maximum(pm[..., 3:4] / 255, 1e-4)
    return Image.fromarray(np.dstack([pm[..., :3] / aa, pm[..., 3:4]]).clip(0, 255).astype(np.uint8), 'RGBA')


def fit(P, cam, margin=0.90):
    right, up, fwd = cam
    a, b, c = P @ right, P @ up, P @ fwd
    s = min(W * SS * margin / max(np.ptp(a), 1e-6), H * SS * margin / max(np.ptp(b), 1e-6))
    centre = right * (a.max() + a.min()) / 2 + up * (b.max() + b.min()) / 2 + fwd * (c.max() + c.min()) / 2
    return s, centre.astype(np.float32)


def volume_plate(dump, name):
    info = json.load(open(f'{dump}/{name}.json'))
    sx, sy, sz = info['size']
    raw = zlib.decompress(open(f'{dump}/{name}.vox', 'rb').read())
    vox = np.frombuffer(raw, np.uint8).reshape(sy, sz, sx).copy()
    pal = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in info['palette']] + [[120, 110, 95]] * (256 - len(info['palette'])), np.float32)
    ox, oy, oz = info['origin']; lx, ly, lz = info['lot']
    vox[:oy - info['ground']] = 0
    # the ground is a ragged island, not a slab: an ellipse with a worn rim, a little wider than what stands on it
    above = vox[oy + 1:].any(0)
    zz, xx = np.nonzero(above) if above.any() else (np.array([0, sz - 1]), np.array([0, sx - 1]))
    cx, cz = (xx.min() + xx.max()) / 2, (zz.min() + zz.max()) / 2
    rx, rz = (np.ptp(xx) / 2 + 9) * 1.18, (np.ptp(zz) / 2 + 9) * 1.18
    gz, gx = np.mgrid[0:sz, 0:sx]
    ang = np.arctan2(gz - cz, gx - cx); rng = np.random.default_rng(seed_of(name))
    rag = 1 + sum(0.035 * np.sin(ang * k + rng.uniform(0, 6.28)) for k in (2, 3, 5, 8, 13))
    keep = ((gx - cx) / rx) ** 2 + ((gz - cz) / rz) ** 2 < rag ** 2
    keep |= ndi.binary_dilation(above, iterations=3)
    vox[:oy + 1][:, ~keep] = 0
    cam = camera(34, 27)
    ys, zs, xs = np.nonzero(vox)
    step = max(1, len(ys) // 400000)
    s, centre = fit(np.stack([xs, ys, zs], 1)[::step].astype(np.float32), cam)
    P, C, N = voxel_points(vox, pal, s, cam)
    return draw(name, P, C, N, cam, s, centre)


def beast_plate(dump, name):
    rd = lambda e, t, n: np.frombuffer(open(f'{dump}/{name}.{e}', 'rb').read(), t).reshape(-1, n)
    pos, uv, idx = rd('pos', np.float32, 3), rd('uv', np.float32, 2), rd('idx', np.int32, 1).ravel()
    tex = np.array(Image.open(f'{dump}/{name}.png').convert('RGB'))
    cam = camera(52, 12)
    s, centre = fit(pos, cam, 0.80)
    P, C, N = mesh_points(pos, uv, idx, tex, 0.55 / s)
    N = np.where((N @ cam[2] > 0)[:, None], -N, N)          # whatever shows, shows its face
    lo = pos[:, 1].min(); span = np.ptp(pos, axis=0); mid = (pos.max(0) + pos.min(0)) / 2
    # a patch of ground to stand on
    r = max(span[0], span[2]) * 0.62 + 0.05 * span[1]
    g = np.arange(-r * 1.3, r * 1.3, 0.62 / s)
    gx, gz = np.meshgrid(g, g); an = np.arctan2(gz, gx); rng = np.random.default_rng(seed_of(name))
    rag = 1 + sum(0.05 * np.sin(an * k + rng.uniform(0, 6.28)) for k in (2, 3, 5, 9))
    m = gx ** 2 + gz ** 2 < (r * rag) ** 2
    G = np.stack([gx[m] + mid[0], np.full(m.sum(), lo), gz[m] + mid[2]], 1).astype(np.float32)
    P = np.concatenate([P, G]); N = np.concatenate([N, np.tile(np.array([0, 1, 0], np.float32), (len(G), 1))])
    C = np.concatenate([C, np.tile(np.array([150, 140, 96], np.float32), (len(G), 1))])
    return draw(name, P, C, N, cam, s, centre)


def one(job):
    dump, out, name = job
    if name.startswith('biome_'):
        import landscapes
        im = landscapes.plate(name)
    elif name.startswith(('poi_', 'arcana_')) and not os.path.exists(f'{dump}/{name}.json'):
        import places
        im = places.plate(name)
    elif name.startswith('beast_'):
        im = beast_plate(dump, name)
    else:
        im = volume_plate(dump, name)
    im.save(f'{out}/{name}.plate', 'WEBP', quality=38, method=6, alpha_quality=45)
    return name


if __name__ == '__main__':
    from multiprocessing import Pool
    args = sys.argv[1:]
    jobs = 6
    if '--jobs' in args:
        i = args.index('--jobs'); jobs = int(args[i + 1]); del args[i:i + 2]
    dump, out, names = args[0], args[1], args[2:]
    os.makedirs(out, exist_ok=True)
    if not names:
        names = sorted(f[:-5] for f in os.listdir(dump) if f.endswith('.json') and f[:-5] != 'pages')
        try:
            import landscapes, places
            names += landscapes.names() + [n for n in places.names() if n not in names]
        except ImportError:
            pass
    with Pool(jobs) as p:
        for i, n in enumerate(p.imap_unordered(one, [(dump, out, n) for n in names])):
            if i % 20 == 0:
                print(i, n, flush=True)
    print(len(names), 'plates')
