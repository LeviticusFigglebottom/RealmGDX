#!/usr/bin/env python3
"""Shared drawing helpers for the RealmGDX UI art generator (tools/ui_art/gen_ui_art.py).

Everything is deterministic: noise comes from an integer hash of the pixel coordinates, never from a
random module. Art is drawn at DRAW px per design unit (du) and written at OUT px per du (2x), so a
texture stays sharp up to 3840x2160 (2.4 px per du).
"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

DRAW = 4   # px per du while drawing
OUT = 2    # px per du in the PNG


def px(du: float) -> int:
    return int(round(du * DRAW))


def new_l(w_du: float, h_du: float, fill: int = 0) -> Image.Image:
    return Image.new("L", (px(w_du), px(h_du)), fill)


def new_rgba(w_du: float, h_du: float, fill=(0, 0, 0, 0)) -> Image.Image:
    return Image.new("RGBA", (px(w_du), px(h_du)), fill)


def rgb(hex_str: str) -> tuple[int, int, int]:
    h = hex_str.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


# ----------------------------------------------------------------------------------------- noise
def _hash(ix: np.ndarray, iy: np.ndarray, seed: int) -> np.ndarray:
    """Integer hash -> float in [0, 1). Pure function of (ix, iy, seed)."""
    h = (ix.astype(np.uint32) * np.uint32(374761393) + iy.astype(np.uint32) * np.uint32(668265263)
         + np.uint32((seed * 2246822519) & 0xFFFFFFFF))
    h = (h ^ (h >> np.uint32(13))) * np.uint32(1274126177)
    h = h ^ (h >> np.uint32(16))
    return (h & np.uint32(0xFFFFFF)).astype(np.float64) / float(0x1000000)


def value_noise(w: int, h: int, cell: float, seed: int, period: tuple[int, int] | None = None,
                stretch: tuple[float, float] = (1.0, 1.0)) -> np.ndarray:
    """Smooth value noise in [0, 1], w x h px. `period` (in cells) makes it tile."""
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float64)
    fx = xs / (cell * stretch[0])
    fy = ys / (cell * stretch[1])
    x0 = np.floor(fx).astype(np.int64)
    y0 = np.floor(fy).astype(np.int64)
    tx = fx - x0
    ty = fy - y0
    tx = tx * tx * (3.0 - 2.0 * tx)
    ty = ty * ty * (3.0 - 2.0 * ty)

    def g(ix, iy):
        if period is not None:
            ix = np.mod(ix, period[0])
            iy = np.mod(iy, period[1])
        return _hash(ix, iy, seed)

    a = g(x0, y0)
    b = g(x0 + 1, y0)
    c = g(x0, y0 + 1)
    d = g(x0 + 1, y0 + 1)
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def white_noise(w: int, h: int, seed: int) -> np.ndarray:
    ys, xs = np.mgrid[0:h, 0:w]
    return _hash(xs, ys, seed)


def tile_fbm(size: int, cells: list[tuple[float, float]], seed: int,
             stretch: tuple[float, float] = (1.0, 1.0)) -> np.ndarray:
    """Tileable fractal noise, zero mean, unit-ish range. cells = [(cell_px, weight), ...]; every cell size
    (times stretch) must divide `size`."""
    out = np.zeros((size, size))
    tot = 0.0
    for i, (cell, wgt) in enumerate(cells):
        per = (max(1, int(round(size / (cell * stretch[0])))), max(1, int(round(size / (cell * stretch[1])))))
        out += wgt * (value_noise(size, size, cell, seed + i * 101, per, stretch) - 0.5)
        tot += wgt
    return out / max(tot, 1e-6)


# ----------------------------------------------------------------------------------- compositing
def to_arr(img: Image.Image) -> np.ndarray:
    return np.asarray(img).astype(np.float64) / 255.0


def from_arr(a: np.ndarray) -> Image.Image:
    return Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8), "RGBA" if a.ndim == 3 else "L")


def over(dst: Image.Image, src: Image.Image, at=(0, 0)) -> Image.Image:
    """Alpha-composite src onto dst at a pixel offset (dst is modified and returned)."""
    layer = Image.new("RGBA", dst.size, (0, 0, 0, 0))
    layer.paste(src, at)
    dst.alpha_composite(layer)
    return dst


def solid(mask: Image.Image, colour, alpha: float = 1.0) -> Image.Image:
    """An RGBA layer of one colour with the mask as alpha."""
    r, g, b = colour
    a = mask.point(lambda v: int(v * alpha))
    return Image.merge("RGBA", (Image.new("L", mask.size, r), Image.new("L", mask.size, g),
                                Image.new("L", mask.size, b), a))


def blur(img: Image.Image, du: float) -> Image.Image:
    return img.filter(ImageFilter.GaussianBlur(du * DRAW))


def shadow(mask: Image.Image, blur_du: float = 1.5, off_du=(0.6, 1.0), alpha: float = 0.6, colour=(0, 0, 0)) -> Image.Image:
    m = ImageChops.offset(blur(mask, blur_du), px(off_du[0]), px(off_du[1]))
    return solid(m, colour, alpha)


def emboss(mask: Image.Image, base, hi, lo, depth_du: float = 1.2, strength: float = 1.0,
           grain: np.ndarray | None = None, light=(-0.6, -0.8)) -> Image.Image:
    """Turn a white-on-black mask into carved metal: a height field from the blurred mask, lit from the upper
    left, coloured base -> hi on lit slopes and base -> lo on shaded ones."""
    m = to_arr(mask)
    hgt = to_arr(blur(mask, depth_du))
    gy, gx = np.gradient(hgt)
    lit = -(gx * light[0] + gy * light[1])        # > 0 on slopes facing the light
    lit = np.clip(lit * 28.0 * strength / max(depth_du, 0.2) * 0.5, -1.0, 1.0)
    if grain is not None:
        lit = np.clip(lit + grain, -1.0, 1.0)
    base_a = np.array(base, dtype=np.float64) / 255.0
    hi_a = np.array(hi, dtype=np.float64) / 255.0
    lo_a = np.array(lo, dtype=np.float64) / 255.0
    up = np.clip(lit, 0, 1)[..., None]
    dn = np.clip(-lit, 0, 1)[..., None]
    col = base_a * (1 - up) * (1 - dn) + hi_a * up + lo_a * dn * (1 - up)
    out = np.concatenate([col, m[..., None]], axis=2)
    return from_arr(out)


def finish(img: Image.Image) -> Image.Image:
    """Downsample DRAW -> OUT px per du with premultiplied alpha (no dark fringes)."""
    k = DRAW // OUT
    a = to_arr(img.convert("RGBA"))
    h, w = a.shape[0] // k * k, a.shape[1] // k * k
    a = a[:h, :w]
    pm = a.copy()
    pm[..., :3] *= a[..., 3:4]
    pm = pm.reshape(h // k, k, w // k, k, 4).mean(axis=(1, 3))
    al = pm[..., 3:4]
    out = pm.copy()
    out[..., :3] = np.where(al > 1e-6, pm[..., :3] / np.maximum(al, 1e-6), 0.0)
    return from_arr(out)


# --------------------------------------------------------------------------------------- shapes
def D(img: Image.Image) -> ImageDraw.ImageDraw:
    return ImageDraw.Draw(img)


def P(pts):
    """du points -> px points."""
    return [(x * DRAW, y * DRAW) for x, y in pts]


def line(d: ImageDraw.ImageDraw, pts, w_du: float, fill=255, closed: bool = False):
    p = P(pts)
    if closed:
        p = p + [p[0], p[1]]
    d.line(p, fill=fill, width=max(1, int(round(w_du * DRAW))), joint="curve")


def poly(d: ImageDraw.ImageDraw, pts, fill=255):
    d.polygon(P(pts), fill=fill)


def circle(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill=255):
    d.ellipse([(cx - r) * DRAW, (cy - r) * DRAW, (cx + r) * DRAW, (cy + r) * DRAW], fill=fill)


def ring(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, w_du: float, fill=255):
    d.ellipse([(cx - r) * DRAW, (cy - r) * DRAW, (cx + r) * DRAW, (cy + r) * DRAW], outline=fill,
              width=max(1, int(round(w_du * DRAW))))


def rect(d: ImageDraw.ImageDraw, x0, y0, x1, y1, fill=255):
    d.rectangle([x0 * DRAW, y0 * DRAW, x1 * DRAW - 1, y1 * DRAW - 1], fill=fill)


def chamfer_pts(x0, y0, x1, y1, c):
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def spiral(cx, cy, r0, r1, a0, turns, steps=64):
    """Polyline of a spiral from radius r0 at angle a0 (radians) to r1 after `turns` turns."""
    pts = []
    for i in range(steps + 1):
        t = i / steps
        a = a0 + turns * 2 * math.pi * t
        r = r0 + (r1 - r0) * t
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def leaf(cx, cy, length, width, angle):
    """A pointed leaf polygon (du), base at (cx, cy), pointing along `angle`."""
    pts = []
    n = 10
    for i in range(n + 1):
        t = i / n
        w = math.sin(math.pi * t) * width * 0.5
        pts.append((t * length, -w))
    for i in range(n, -1, -1):
        t = i / n
        w = math.sin(math.pi * t) * width * 0.5
        pts.append((t * length, w))
    ca, sa = math.cos(angle), math.sin(angle)
    return [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]


def mirror_h(img: Image.Image) -> Image.Image:
    return img.transpose(Image.FLIP_LEFT_RIGHT)


def mirror_v(img: Image.Image) -> Image.Image:
    return img.transpose(Image.FLIP_TOP_BOTTOM)


def four_corners(img: Image.Image, corner: Image.Image) -> Image.Image:
    """Stamp a top-left corner piece into all four corners, mirrored."""
    w, h = img.size
    cw, ch = corner.size
    over(img, corner, (0, 0))
    over(img, mirror_h(corner), (w - cw, 0))
    over(img, mirror_v(corner), (0, h - ch))
    over(img, mirror_v(mirror_h(corner)), (w - cw, h - ch))
    return img


def ground_rgba(size_du: float, base, noise: np.ndarray, amp: float, alpha: float = 1.0) -> Image.Image:
    """A coloured ground from a zero-mean noise field (noise * amp is a relative luminance change)."""
    n = px(size_du)
    assert noise.shape == (n, n), (noise.shape, n)
    b = np.array(base, dtype=np.float64) / 255.0
    col = b[None, None, :] * (1.0 + noise[..., None] * amp)
    a = np.full((n, n, 1), alpha)
    return from_arr(np.concatenate([np.clip(col, 0, 1), a], axis=2))


def tile_to(img_tile: Image.Image, w: int, h: int, ox: int = 0, oy: int = 0) -> Image.Image:
    out = Image.new("RGBA", (w, h))
    tw, th = img_tile.size
    for y in range(-((oy % th)), h, th):
        for x in range(-((ox % tw)), w, tw):
            out.paste(img_tile, (x, y))
    return out


def masked(img: Image.Image, mask: Image.Image) -> Image.Image:
    """img with its alpha multiplied by mask."""
    r, g, b, a = img.split()
    return Image.merge("RGBA", (r, g, b, ImageChops.multiply(a, mask)))


# ------------------------------------------------------------------------- distance-field bands
def dist_in(mask: Image.Image) -> np.ndarray:
    """Distance (du) from each inside pixel to the shape's edge; 0 outside."""
    from scipy import ndimage
    return ndimage.distance_transform_edt(np.asarray(mask) > 127) / DRAW


def band(dist: np.ndarray, a: float, b: float) -> Image.Image:
    """Anti-aliased mask of the pixels whose inside distance is in [a, b] du."""
    m = np.clip((dist - a) * DRAW + 0.5, 0, 1) * np.clip((b - dist) * DRAW + 0.5, 0, 1) * (dist > 0)
    return Image.fromarray((m * 255).astype(np.uint8), "L")


def inset(dist: np.ndarray, a: float) -> Image.Image:
    m = np.clip((dist - a) * DRAW + 0.5, 0, 1)
    return Image.fromarray((m * 255).astype(np.uint8), "L")


def bezier(p0, p1, p2, n=24):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in [i / n for i in range(n + 1)]]


def lmax(a: Image.Image, b: Image.Image) -> Image.Image:
    return ImageChops.lighter(a, b)


def lsub(a: Image.Image, b: Image.Image) -> Image.Image:
    return ImageChops.subtract(a, b)
