#!/usr/bin/env python3
"""Generates the RealmGDX UI texture art (docs/UI_GODOT_AUDIT_SPEC.md 2.3 and 2.4).

    python -I -B tools/ui_art/gen_ui_art.py            # writes game/ui/textures/** and ui_art.json
    python -I -B tools/ui_art/gen_ui_art.py --check    # regenerates in memory, fails if a PNG's pixels differ

Four realm materials, drawn as art and cut as nine-slices (never a flat box with a border):
  hud_iron    dark forged iron for the HUD: crest, enamel bars with spear points, diamond sockets, blade compass,
              soft washes for text, crosshair and lock-on marker, drawn weapon icons
  forge_iron  the same metal as a riveted, cut-cornered plate (crafting)
  menu_gilt   carved gilt frames with a pearl line and corner scrollwork on oxblood velvet, the pause arch,
              carved plaques, cloth pennants, gems (pause, settings, journeys, character)
  manuscript  a vellum page with a painted vine bar and gold bezants, a plum leather cover, an illuminated
              initial ground (journal, map, codex)
plus tileable grounds and the eight culture-material detail overlays the per-culture skins tint at run time.

Sizes are design units (du): the game canvas is 900 du tall. PNGs are 2 px per du. ui_art.json records, for
each texture, its size, nine-slice margins and edge tile period in du; game/ui/kit/ui_art.gd reads it.
Deterministic: integer-hash noise only. Needs Pillow, numpy and scipy (developer tool; the PNGs are checked in).
"""
from __future__ import annotations

import argparse
import io
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_common import *  # noqa: E402,F401,F403
import art_common as ac  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT_DIR = os.path.join(ROOT, "game", "ui", "textures")

# palette ------------------------------------------------------------------------------------------
IRON, IRON_HI, IRON_LO = rgb("#4a4e55"), rgb("#b4bcc6"), rgb("#0b0c0f")
IRON_DARK = rgb("#17181b")
RECESS = rgb("#0a0908")
EMBER, EMBER_HI = rgb("#e2742a"), rgb("#ffc46a")
GILT, GILT_HI, GILT_LO = rgb("#c8a060"), rgb("#fff4cc"), rgb("#553610")
VELVET = rgb("#210709")
CREAM = rgb("#f2e6c8")
PEARL, PEARL_HI, PEARL_LO = rgb("#e9dfc8"), rgb("#ffffff"), rgb("#7c705c")
RUBY, RUBY_HI, RUBY_LO = rgb("#b01c2c"), rgb("#ff8a8a"), rgb("#3a060c")
EMERALD, EMERALD_HI, EMERALD_LO = rgb("#1f8a4a"), rgb("#9af0b8"), rgb("#06301a")
SAPPHIRE, SAPPHIRE_HI, SAPPHIRE_LO = rgb("#2a4c9a"), rgb("#a8c4ff"), rgb("#0a163a")
VELLUM = rgb("#e9dcb9")
SEPIA = rgb("#3a2a1a")
LAPIS, VERMILION = rgb("#23408e"), rgb("#b9331f")
PLUM = rgb("#3b1c30")
IVY, IVY_HI, IVY_LO = rgb("#4a6a2e"), rgb("#8cae54"), rgb("#1e3012")
OAK, OAK_HI, OAK_LO = rgb("#6a4526"), rgb("#a87a48"), rgb("#2a1808")
WAX, WAX_HI, WAX_LO = rgb("#8e1c1c"), rgb("#e06a5a"), rgb("#3a0808")
CLOTH_RED, CLOTH_BLUE, CLOTH_GREEN = rgb("#7a1d1d"), rgb("#27406e"), rgb("#2e5a36")

ASSETS: dict[str, dict] = {}
IMAGES: dict[str, Image.Image] = {}


def save(name: str, img: Image.Image, already_out: bool = False, **meta) -> None:
    out = img if already_out else finish(img)
    IMAGES[name] = out
    m = {"size": [out.width / OUT, out.height / OUT]}
    m.update(meta)
    ASSETS[name] = m


def metal(mask, depth=1.0, strength=1.0, kind="iron", seed=7):
    cols = {"iron": (IRON, IRON_HI, IRON_LO), "gilt": (GILT, GILT_HI, GILT_LO), "pearl": (PEARL, PEARL_HI, PEARL_LO),
            "ruby": (RUBY, RUBY_HI, RUBY_LO), "emerald": (EMERALD, EMERALD_HI, EMERALD_LO),
            "sapphire": (SAPPHIRE, SAPPHIRE_HI, SAPPHIRE_LO), "oak": (OAK, OAK_HI, OAK_LO),
            "wax": (WAX, WAX_HI, WAX_LO), "ivy": (IVY, IVY_HI, IVY_LO), "ember": (EMBER, EMBER_HI, rgb("#5a1c06")),
            "dark_iron": (rgb("#2a2c31"), rgb("#7c848e"), rgb("#050506")),
            "steel": (rgb("#9aa2ac"), rgb("#f4f8ff"), rgb("#30343a")),
            "leather": (rgb("#5a3a22"), rgb("#96683e"), rgb("#1e1008")),
            "cream": (CREAM, rgb("#ffffff"), rgb("#8a7c5c")),
            "red_cloth": (CLOTH_RED, rgb("#b84a3a"), rgb("#2e0808")),
            "blue_cloth": (CLOTH_BLUE, rgb("#5a7ab0"), rgb("#0c1830")),
            "green_cloth": (CLOTH_GREEN, rgb("#5e9a66"), rgb("#0e2412")),
            "vellum": (VELLUM, rgb("#fff8e0"), rgb("#8a7a54")),
            "glass": (rgb("#7a3a3a"), rgb("#ffb0a0"), rgb("#2a0a0a")),
            # neutral relief: the game multiplies it by a culture's metal colour
            "tint": (rgb("#c8c8c8"), rgb("#ffffff"), rgb("#484848")),
            }[kind]
    w, h = mask.size
    grain = (white_noise(w, h, seed) - 0.5) * (0.22 if kind in ("iron", "dark_iron") else 0.08)
    return emboss(mask, cols[0], cols[1], cols[2], depth, strength, grain)


def put(img, mask, kind="iron", depth=1.0, strength=1.0, sh=0.55, sh_blur=1.2, sh_off=(0.5, 0.9), seed=7):
    """Shadow + embossed metal for one mask."""
    if sh > 0:
        img.alpha_composite(shadow(mask, sh_blur, sh_off, sh))
    img.alpha_composite(metal(mask, depth, strength, kind, seed))
    return img


def gem(img, cx, cy, r, kind="ruby", claws=True):
    m = new_l(img.width / DRAW, img.height / DRAW)
    d = D(m)
    if claws:
        s = new_l(img.width / DRAW, img.height / DRAW)
        ds = D(s)
        circle(ds, cx, cy, r + 1.1)
        for k in range(4):
            a = math.pi / 4 + k * math.pi / 2
            circle(ds, cx + math.cos(a) * (r + 0.6), cy + math.sin(a) * (r + 0.6), 0.9)
        put(img, s, "gilt", 0.6)
    circle(d, cx, cy, r)
    put(img, m, kind, r * 0.7, 0.9, sh=0.0)
    hl = new_l(img.width / DRAW, img.height / DRAW)
    circle(D(hl), cx - r * 0.3, cy - r * 0.35, r * 0.28)
    img.alpha_composite(solid(blur(hl, 0.2), (255, 255, 255), 0.75))


# ------------------------------------------------------------------------------ shared craft
def L(arr: np.ndarray) -> Image.Image:
    """0..1 float array -> L image."""
    return Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "L")


def du_size(img: Image.Image) -> tuple[float, float]:
    return img.width / DRAW, img.height / DRAW


def periodic(tile_fn, period_du: float, w_px: int, h_px: int) -> np.ndarray:
    """A field that repeats every period_du in x and y, cut to w x h px. Frame edges repeat at their slice
    period, so anything drawn along an edge from this field meets itself with no seam."""
    p = px(period_du)
    t = tile_fn(p)
    return np.tile(t, (h_px // p + 1, w_px // p + 1))[:h_px, :w_px]


def rows_noise(h_px: int, w_px: int, seed: int, soft: float = 0.8) -> np.ndarray:
    """Noise that changes only down the image (the same along x): file marks on a bar, threads in cloth, the
    figure of a planed board. The stretched middle of a three-slice button may carry this and nothing else,
    because anything that varies along x would smear when the button is drawn wide."""
    from scipy import ndimage
    col = ac._hash(np.zeros(h_px, dtype=np.int64), np.arange(h_px, dtype=np.int64), seed) - 0.5
    col = ndimage.gaussian_filter1d(col, soft, mode="reflect")
    col = col / max(float(col.std()), 1e-9)
    return np.repeat(col[:, None], w_px, axis=1)


def cap_mask(w_px: int, h_px: int, cap_du: float) -> np.ndarray:
    """1 at the left and right ends of a button, falling to 0 before the stretch zone starts at cap_du."""
    xs = np.arange(w_px) / DRAW
    d = np.minimum(xs, w_px / DRAW - xs)
    t = np.clip(1.0 - d / (cap_du - 1.0), 0.0, 1.0)
    return np.repeat((t * t * (3 - 2 * t))[None, :], h_px, axis=0)


def ground_ring(ground: str, m: Image.Image, dist: np.ndarray, inset: float, feather: float = 4.0) -> Image.Image:
    """The frame's own ground, baked only under the frame: solid out to the inset where the game starts its
    256 du ground tile, then fading to clear, so the tile shows through the middle with no seam and no
    stretched or repeated grain."""
    g = tile_to(IMAGES_DRAW[ground], m.width, m.height)
    fade = np.clip(1.0 - (dist - (inset + 1.0)) / feather, 0, 1) * (dist > 0)
    return masked(g, ImageChops.multiply(m, L(fade)))


def outer_shadow(m: Image.Image, blur_du: float, off_du, alpha: float, colour=(0, 0, 0)) -> Image.Image:
    """A drop shadow that stops at the shape's own edge. Frames whose middle is left clear for the game's
    ground tile must not carry their shadow under that middle."""
    return masked(shadow(m, blur_du, off_du, alpha, colour), ImageChops.invert(m))


def gadroon(dist: np.ndarray, a: float, b: float, pitch: float) -> np.ndarray:
    """Ribbed moulding (0..1 height) in the band a..b du from the edge: ribs run across the band and repeat
    every `pitch` du along it, whichever way the edge runs. The tangent comes from the distance field."""
    gy, gx = np.gradient(dist)
    nrm = np.hypot(gx, gy) + 1e-9
    ys, xs = np.mgrid[0:dist.shape[0], 0:dist.shape[1]].astype(np.float64) / DRAW
    t = xs * (-gy / nrm) + ys * (gx / nrm)
    rib = 0.5 + 0.5 * np.cos(2 * math.pi * t / pitch)
    return to_arr(band(dist, a, b)) * (0.30 + 0.70 * rib)


def ink_rule(img, dist, a: float, b: float, colour, alpha: float, seed: int, period_du: float = 0.0) -> None:
    """A ruled ink line that has soaked into the page a little: a soft feathered halo under a line whose
    weight wavers. period_du > 0 lets the waver repeat with the edge strip; 0 keeps it even (stretch-safe)."""
    w, h = img.size
    line_m = to_arr(band(dist, a, b))
    halo = to_arr(blur(band(dist, a - 0.2, b + 0.2), 0.55))
    if period_du > 0:
        n = periodic(lambda p: unit(wrap_blur(white_noise(p, p, seed) - 0.5, 2.4, 2.4)), period_du, w, h)
        line_m = line_m * np.clip(0.80 + n * 0.22, 0.45, 1.0)
        halo = halo * np.clip(0.75 + n * 0.35, 0.3, 1.2)
    img.alpha_composite(solid(L(halo), colour, alpha * 0.30))
    img.alpha_composite(solid(L(line_m), colour, alpha))


def foxing(img, m, spots, colour=(122, 84, 40)) -> None:
    """A few brown age spots (du x, y, radius, strength), kept to corners so no edge strip repeats them."""
    w, h = du_size(img)
    for (cx, cy, r, a) in spots:
        sm = new_l(w, h)
        circle(D(sm), cx, cy, r)
        img.alpha_composite(solid(ImageChops.multiply(blur(sm, r * 0.55), m), colour, a))


def edge_shade(img, dist, reach: float, strength: float, colour=(0, 0, 0), power: float = 2.0) -> None:
    """The ground darkens toward the frame (shadow and years of handling). Alpha only, so it never tiles."""
    a = np.clip(1.0 - dist / reach, 0, 1) ** power * strength * (dist > 0)
    img.alpha_composite(solid(L(a), colour, 1.0))


def worn_edge(img, dist, a: float, b: float, colour, seed: int, period_du: float = 0.0, strength: float = 0.6,
              keep: float = 0.45) -> None:
    """Bright wear along a metal arris: a broken highlight where hands and cloth have rubbed the edge.
    period_du > 0 makes the breaks repeat with the edge strip; 0 gives an even line (stretch-safe)."""
    w, h = img.size
    if period_du > 0:
        n = periodic(lambda p: unit(wrap_blur(white_noise(p, p, seed) - 0.5, 1.6, 1.6)), period_du, w, h)
        gate = np.clip(n * 0.55 + keep, 0, 1)
    else:
        gate = np.full((h, w), keep + 0.2)
    img.alpha_composite(solid(L(to_arr(band(dist, a, b)) * gate), colour, strength))


def rivets(img, pts, r: float, kind: str = "steel", seat: float = 0.6) -> None:
    """Domed rivet heads: a dark seat pressed into the plate, the dome lit from the upper left, a pin-point
    of light on its shoulder."""
    w, h = du_size(img)
    if seat > 0:
        s_ = new_l(w, h)
        for (cx, cy) in pts:
            circle(D(s_), cx, cy, r + 0.9)
        img.alpha_composite(solid(blur(s_, 0.35), (0, 0, 0), seat))
    m = new_l(w, h)
    for (cx, cy) in pts:
        circle(D(m), cx, cy, r)
    put(img, m, kind, r * 0.6, 1.0, sh=0.6, sh_blur=0.5, sh_off=(0.35, 0.6))
    hl = new_l(w, h)
    for (cx, cy) in pts:
        circle(D(hl), cx - r * 0.32, cy - r * 0.36, r * 0.24)
    img.alpha_composite(solid(blur(hl, 0.12), (255, 255, 255), 0.6))


def taper_rule(w: float, h: float, y: float, half: float, x0: float, x1: float, tip: float) -> Image.Image:
    """Mask of a hairline that tapers to a point over `tip` du at each end (the text-link rule)."""
    m = new_l(w, h)
    poly(D(m), [(x0, y), (x0 + tip, y - half), (x1 - tip, y - half), (x1, y), (x1 - tip, y + half), (x0 + tip, y + half)])
    return m


CARD = dict(margin=[20, 20, 20, 20], content=[14, 12, 14, 12])
LINK = dict(margin=[16, 0, 16, 8], content=[6, 4, 6, 9])


# ------------------------------------------------------------------------------------- grounds
TILE = 256  # du


def gen_grounds():
    """Tileable grounds, 256 du. Each is built from a small physical model of its material (nap, hammer blows,
    fibre and pores, pebbles and creases, cleavage and chalk) rather than from a stretched cloud."""
    n = px(TILE)

    # oxblood velvet: a short fine nap (pile catches the light in tiny upright strokes) over soft crushed patches
    nap = unit(wrap_blur(white_noise(n, n, 12) - 0.5, 2.6, 0.55))
    crush = tile_fbm(n, [(64, 1.0), (256, 0.8)], 11)
    v = nap * 0.20 + crush * 1.15 + (white_noise(n, n, 13) - 0.5) * 0.22
    save("grounds/velvet", ground_rgba(TILE, VELVET, v, 0.36), tile=True)

    # hammered iron: dished hammer blows lit from the upper left, forge scale and pits
    v = hammered(n, 21, 64.0)
    save("grounds/iron", ground_rgba(TILE, rgb("#1d1f23"), np.clip(v, -1.6, 1.6), 0.34), tile=True)

    # vellum page: fine hair-side fibre, clustered pores, a slow warm mottle
    v = vellum_field(n, 31)
    save("grounds/vellum", ground_rgba(TILE, VELLUM, v, 0.060), tile=True)

    # plum leather: pebble grain with creases
    v = pebbled(n, 41, 16.0)
    save("grounds/plum_leather", ground_rgba(TILE, PLUM, np.clip(v, -1.5, 1.5), 0.30), tile=True)

    # smoked slate (crafting recess, arrival slate): fine speckle, faint cleavage along the bed, wiped chalk
    v = slate_field(n, 51)
    save("grounds/slate", ground_rgba(TILE, rgb("#23272a"), v, 0.26), tile=True)

    # culture-material detail overlays: black or white flecks with alpha, drawn over the skin's flat ground
    # colour. White flecks are kept much weaker than black ones: over a dark ground a white fleck is a far
    # larger step than a black fleck over a light one, and the same tile serves both.
    def overlay(name, field, gain, white=0.38):
        f = np.clip(field * gain, -1, 1)
        f = np.where(f > 0, f * white, f)
        lum = np.where(f > 0, 1.0, 0.0)
        alpha = np.round(np.abs(f) * 64) / 64.0
        k = DRAW // OUT
        la = np.stack([lum, alpha], axis=2).reshape(n // k, k, n // k, k, 2)
        a_out = la[..., 1].mean(axis=(1, 3))
        l_out = np.where((la[..., 0] * la[..., 1]).sum(axis=(1, 3)) * 2 > la[..., 1].sum(axis=(1, 3)), 1.0, 0.0)
        img = Image.merge("LA", (Image.fromarray((l_out * 255).astype(np.uint8)), Image.fromarray((a_out * 255).astype(np.uint8))))
        save("detail/" + name, img, already_out=True, tile=True)

    ys, xs = np.mgrid[0:n, 0:n].astype(np.float64)
    overlay("vellum", vellum_field(n, 61, mottle=0.45, pores=0.7), 0.30)
    overlay("leather", pebbled(n, 63, 16.0), 0.36)
    # plank: boards every 48 du, grain along x that bends round one knot, a dark seam between boards
    board = np.floor(ys / px(48.0))
    bd = np.mod(ys, px(48.0))
    seam = np.exp(-(np.minimum(bd, px(48.0) - bd) / 1.7) ** 2)
    kx, ky = n * 0.63, px(48.0) * 2.5
    dx = np.minimum(np.abs(xs - kx), n - np.abs(xs - kx))
    knot_r = np.hypot(dx / 2.6, ys - ky)
    bend = np.exp(-(knot_r / px(7.0)) ** 2)
    grain_y = ys + bend * (ys - ky) * 1.4
    rings = np.sin(grain_y * 2 * math.pi / px(2.0) + tile_fbm(n, [(n / 8.0, 1.0)], 66, (4.0, 1.0)) * 9.0 + board * 1.9)
    grain = unit(wrap_blur(white_noise(n, n, 65) - 0.5, 0.6, 26.0)) * 0.55 + rings * 0.16 * (0.6 + 0.4 * tile_fbm(n, [(n / 4.0, 1.0)], 64, (4.0, 1.0)))
    knot = -np.exp(-(knot_r / px(2.6)) ** 2) * 0.9
    overlay("plank", grain * 0.8 + knot - np.clip(seam, 0, 1) * 1.5 + (_hash_rows(board, 67) - 0.5) * 0.35, 0.42)
    overlay("slate", slate_field(n, 67), 0.44)
    # plaster: broad soft trowel strokes and a little sand
    trowel = tile_fbm(n, [(16, 1.0), (64, 0.9), (256, 0.5)], 69, (4.0, 1.0)) * 1.3
    overlay("plaster", trowel + unit(wrap_blur(white_noise(n, n, 70) - 0.5, 0.8, 0.8)) * 0.16, 0.17)
    # weave: warp and weft at 3.2 du pitch, each thread rounded, with slubs and uneven dye
    pitch = px(3.2)
    over = (np.floor(xs / pitch) + np.floor(ys / pitch)) % 2 == 0
    warp = np.cos((np.mod(xs / pitch, 1.0) - 0.5) * math.pi)
    weft = np.cos((np.mod(ys / pitch, 1.0) - 0.5) * math.pi)
    thread = np.where(over, warp * 0.9 - 0.25 * (1 - weft), weft * 0.9 - 0.25 * (1 - warp)) - 0.55
    slub = unit(wrap_blur(white_noise(n, n, 72) - 0.5, 0.5, 30.0)) * 0.22 + unit(wrap_blur(white_noise(n, n, 73) - 0.5, 30.0, 0.5)) * 0.16
    overlay("weave", thread * 0.62 + slub + tile_fbm(n, [(128, 1.0)], 71) * 0.5, 0.46)
    # stone: pitted, with faint chisel marks at 45 degrees
    idx = (xs + ys).astype(np.int64) % n
    line_n = ac._hash(idx // 3, np.zeros_like(idx), 77) - 0.5
    stone = hammered(n, 73, 40.0) * 0.55 + tile_fbm(n, [(32, 1.0), (128, 0.8)], 74) * 0.9 + line_n * 0.20 * (tile_fbm(n, [(128, 1.0)], 78) + 0.5)
    overlay("stone", stone, 0.40)
    # ledger: paper fibre and ruled lines every 32 du, the ink a little uneven
    rule_d = (np.mod(ys / px(32.0), 1.0) - 0.5) * px(32.0)
    rules = np.exp(-(rule_d / 1.4) ** 2) * (0.75 + 0.25 * unit(wrap_blur(white_noise(n, n, 79) - 0.5, 0.5, 12.0)))
    overlay("ledger", vellum_field(n, 75, mottle=0.4, pores=0.5) * 0.8 - rules * 2.2, 0.30)


def _hash_rows(rows: np.ndarray, seed: int) -> np.ndarray:
    return ac._hash(rows.astype(np.int64), np.zeros_like(rows, dtype=np.int64), seed)


def vellum_field(n: int, seed: int, mottle: float = 1.25, pores: float = 1.3) -> np.ndarray:
    """Calfskin: fibre, pores gathered in drifts, a slow mottle. Zero mean."""
    fib = fibre(n, seed, 20.0, 0.7)
    f1, _, hid = worley(n, 16.0, seed + 3, 0.95)
    drift = tile_fbm(n, [(64, 1.0), (256, 0.7)], seed + 5)
    pore = np.exp(-(f1 / 0.16) ** 2) * np.clip(drift * 3.0 + 0.25, 0.0, 1.0) * (hid > 0.35)
    cloud = tile_fbm(n, [(128, 1.0), (512, 0.8), (32, 0.35)], seed + 7)
    v = fib * 0.30 + cloud * mottle - pore * pores + (white_noise(n, n, seed + 9) - 0.5) * 0.22
    return v - v.mean()


def slate_field(n: int, seed: int) -> np.ndarray:
    speck = unit(wrap_blur(white_noise(n, n, seed) - 0.5, 0.7, 0.7)) * 0.30
    bed = unit(wrap_blur(white_noise(n, n, seed + 1) - 0.5, 0.8, 40.0)) * 0.28
    cloud = tile_fbm(n, [(128, 1.0), (32, 0.5)], seed + 2)
    chalk = np.clip(tile_fbm(n, [(64, 1.0), (256, 0.8)], seed + 3, (2.0, 1.0)) * 2.4 - 0.25, 0.0, 1.0) * 0.5
    v = speck + bed + cloud * 0.9 + chalk
    return v - v.mean()


# ----------------------------------------------------------------------------------- hud_iron
def soft_wash(w, h, mx, my, alpha, colour=(8, 6, 5)):
    """A dark wash that fades to nothing over mx/my du on every side."""
    W, H = px(w), px(h)
    xs = np.arange(W) / DRAW
    ys = np.arange(H) / DRAW
    fx = np.clip(np.minimum(xs, w - xs) / mx, 0, 1)
    fy = np.clip(np.minimum(ys, h - ys) / my, 0, 1)
    # a slow shoulder (smoothstep, then raised to 1.6): half-way out the wash is already down to a third, so
    # no edge can be found by eye even on a small panel
    fx = (fx * fx * (3 - 2 * fx)) ** 1.6
    fy = (fy * fy * (3 - 2 * fy)) ** 1.6
    a = np.outer(fy, fx) * alpha
    arr = np.zeros((H, W, 4))
    arr[..., 0], arr[..., 1], arr[..., 2] = colour[0] / 255, colour[1] / 255, colour[2] / 255
    arr[..., 3] = a
    return from_arr(arr)


def gen_hud_iron():
    # text wash (nine-slice, fades on every side)
    save("hud_iron/wash", soft_wash(96, 64, 30, 20, 0.66), margin=[32, 22, 32, 22])
    # caption pill: a wash that is solid through the text band, with a hair of iron under it
    img = soft_wash(120, 37, 30, 7, 0.80)
    m = new_l(120, 37)
    rect(D(m), 22, 33.2, 98, 34.0)
    fade = soft_wash(120, 37, 40, 0.01, 1.0).split()[3]
    img.alpha_composite(solid(ImageChops.multiply(m, fade), GILT, 0.65))
    save("hud_iron/caption_pill", img, margin=[44, 8, 44, 8])

    # enamel bar track: iron groove, glyph-stud seat on the left, spear point on the right
    w, h = 80, 16
    img = new_rgba(w, h)
    m = new_l(w, h)
    poly(D(m), [(3, 3), (64, 3), (72, 5.2), (79, 8), (72, 10.8), (64, 13), (3, 13), (1, 11), (1, 5)])
    dist = dist_in(m)
    img.alpha_composite(shadow(m, 1.2, (0.4, 0.8), 0.7))
    img.alpha_composite(solid(m, RECESS, 0.92))
    put(img, band(dist, 0.0, 1.5), "iron", 0.5, 1.2, sh=0)
    tip = new_l(w, h)
    poly(D(tip), [(64, 3), (72, 5.2), (79, 8), (72, 10.8), (64, 13), (66.5, 8)])
    put(img, tip, "steel", 0.9, 1.0, sh=0)
    save("hud_iron/bar_track", img, margin=[6, 4, 18, 4], fill_inset=[3.2, 5.0, 17.0, 5.0])
    # enamel fill: white with a glassy highlight; tinted per bar by modulate
    f = np.ones((px(6), px(8), 4))
    yy = np.linspace(0, 1, px(6))
    lumv = 0.72 + 0.28 * np.exp(-((yy - 0.28) / 0.2) ** 2) - 0.25 * yy
    f[..., 0] = f[..., 1] = f[..., 2] = lumv[:, None]
    save("hud_iron/bar_fill", from_arr(np.clip(f, 0, 1)), margin=[1, 1, 1, 1])
    # hatch for "recovering" stamina and the pale "just lost" health ghost
    hsz = px(8)
    ys, xs = np.mgrid[0:px(6), 0:hsz]
    hat = ((xs + ys) // px(1.0)) % 2
    f = np.ones((px(6), hsz, 4))
    f[..., 3] = 0.25 + 0.55 * hat
    save("hud_iron/bar_hatch", from_arr(f), tile=True)

    # glyph studs (colour is never the only signal): heart, chevrons, star
    def stud(name, draw_glyph):
        img = new_rgba(18, 18)
        m = new_l(18, 18)
        poly(D(m), [(9, 1), (17, 9), (9, 17), (1, 9)])
        put(img, m, "dark_iron", 1.0, 1.0)
        dist = dist_in(m)
        put(img, band(dist, 0.0, 1.1), "iron", 0.4, 1.0, sh=0)
        g = new_l(18, 18)
        draw_glyph(D(g))
        img.alpha_composite(solid(g, CREAM, 0.95))
        save("hud_iron/" + name, img)

    def heart(d):
        circle(d, 7.3, 7.7, 2.0)
        circle(d, 10.7, 7.7, 2.0)
        poly(d, [(5.5, 8.6), (12.5, 8.6), (9, 13.0)])

    def chev(d):
        line(d, [(6, 6.2), (9, 9), (6, 11.8)], 1.3)
        line(d, [(9.6, 6.2), (12.6, 9), (9.6, 11.8)], 1.3)

    def star(d):
        pts = []
        for i in range(8):
            a = -math.pi / 2 + i * math.pi / 4
            r = 4.6 if i % 2 == 0 else 1.7
            pts.append((9 + r * math.cos(a), 9 + r * math.sin(a)))
        poly(d, pts)

    stud("stud_heart", heart)
    stud("stud_chevron", chev)
    stud("stud_star", star)

    # crest: forged shield with the hearth arch and flame
    w, h = 64, 76
    img = new_rgba(w, h)
    m = new_l(w, h)
    outline = [(8, 6), (32, 2), (56, 6), (58, 34)] + bezier((58, 34), (56, 60), (32, 74))[1:] + bezier((32, 74), (8, 60), (6, 34))[1:]
    poly(D(m), outline)
    dist = dist_in(m)
    img.alpha_composite(shadow(m, 2.0, (0.6, 1.4), 0.75))
    img.alpha_composite(masked(tile_to(finish_keep(IMAGES_DRAW["grounds/iron"]), m.width, m.height), m))
    put(img, band(dist, 0.0, 3.2), "iron", 1.2, 1.1, sh=0)
    put(img, band(dist, 4.6, 5.4), "gilt", 0.4, 1.0, sh=0)
    g = new_l(w, h)
    dg = D(g)
    arch = [(20, 54), (20, 34)] + bezier((20, 34), (20, 20), (32, 20), 12)[1:] + bezier((32, 20), (44, 20), (44, 34), 12)[1:] + [(44, 54)]
    line(dg, arch, 3.0)
    line(dg, [(16, 55), (48, 55)], 3.0)
    put(img, g, "iron", 0.8, 1.2, sh=0.5)
    fl = new_l(w, h)
    flame = bezier((32, 26), (24, 40), (27, 48), 10) + bezier((27, 48), (32, 53), (37, 48), 8)[1:] + bezier((37, 48), (41, 40), (35, 36), 8)[1:] + bezier((35, 36), (35, 31), (32, 26), 8)[1:]
    poly(D(fl), flame)
    img.alpha_composite(solid(blur(fl, 2.4), EMBER, 0.55))
    put(img, fl, "ember", 1.6, 0.9, sh=0)
    for (rx, ry) in [(12, 11), (52, 11), (32, 8)]:
        r = new_l(w, h)
        circle(D(r), rx, ry, 1.5)
        put(img, r, "steel", 0.6, 1.0, sh=0.5)
    save("hud_iron/crest", img)

    # diamond sockets
    def socket(name, size, active):
        img = new_rgba(size, size)
        c = size / 2
        r = size / 2 - (7 if active else 3)
        m = new_l(size, size)
        poly(D(m), [(c, c - r), (c + r, c), (c, c + r), (c - r, c)])
        dist = dist_in(m)
        if active:
            img.alpha_composite(solid(blur(m, 3.6), EMBER, 0.85))
            img.alpha_composite(solid(blur(m, 1.4), EMBER_HI, 0.5))
        img.alpha_composite(shadow(m, 1.6, (0.5, 1.2), 0.7))
        img.alpha_composite(solid(m, RECESS, 0.94))
        put(img, band(dist, 0.0, 2.6), "iron", 1.0, 1.1, sh=0)
        put(img, band(dist, 3.4, 4.0), "ember" if active else "dark_iron", 0.3, 1.0, sh=0)
        save("hud_iron/" + name, img)

    socket("socket", 52, False)
    socket("socket_active", 72, True)

    # iron rail under the sockets
    img = new_rgba(48, 8)
    m = new_l(48, 8)
    rect(D(m), 0, 2.5, 48, 5.5)
    put(img, m, "iron", 0.6, 1.2, sh=0.5, sh_off=(0, 0.8))
    save("hud_iron/rail", img, margin=[8, 0, 8, 0])

    # compass: a thin blade with a point at each end; a gilt notch marks the heading
    w, h = 128, 28
    img = new_rgba(w, h)
    img.alpha_composite(soft_wash(w, h, 40, 12, 0.55))
    m = new_l(w, h)
    poly(D(m), [(2, 22.5), (14, 21.2), (114, 21.2), (126, 22.5), (114, 23.8), (14, 23.8)])
    put(img, m, "iron", 0.7, 1.3, sh=0.6, sh_off=(0, 0.8))
    save("hud_iron/compass_blade", img, margin=[44, 0, 44, 0])
    img = new_rgba(16, 12)
    m = new_l(16, 12)
    poly(D(m), [(2, 1.5), (14, 1.5), (8, 10.5)])
    put(img, m, "gilt", 1.0, 1.1, sh=0.7)
    save("hud_iron/compass_notch", img)

    # key cap
    img = new_rgba(28, 26)
    m = new_l(28, 26)
    poly(D(m), chamfer_pts(2, 2, 26, 23, 3))
    dist = dist_in(m)
    img.alpha_composite(shadow(m, 1.0, (0.3, 0.9), 0.7))
    img.alpha_composite(solid(m, rgb("#1b1c20"), 0.96))
    put(img, band(dist, 0.0, 1.3), "iron", 0.5, 1.1, sh=0)
    save("hud_iron/keycap", img, margin=[9, 9, 9, 9])

    # iron ring sigil (toasts)
    img = new_rgba(26, 26)
    m = new_l(26, 26)
    ring(D(m), 13, 13, 9.5, 2.6)
    put(img, m, "iron", 0.9, 1.2, sh=0.7)
    e = new_l(26, 26)
    poly(D(e), [(13, 8.6), (17.4, 13), (13, 17.4), (8.6, 13)])
    put(img, e, "ember", 1.0, 0.9, sh=0)
    save("hud_iron/ring", img)

    # crosshair: four ticks and a dot, pale, with a firm dark rim of one unit and a short soft edge, so that one of the two stands off
    # from meadow, wood, snow and sky alike. Laid out in texture pixels, the same all round; the HUD cuts it into strips of 8 x 10.
    m = Image.new("L", (28 * OUT, 28 * OUT), 0)
    mid, half = 14 * OUT, OUT
    d = ImageDraw.Draw(m)
    d.rectangle((mid - half, 3 * OUT // 2, mid + half - 1, 7 * OUT), fill=255)      # (at full draw a clear pixel stays round the dot, at 1280 too)
    for turn in (Image.ROTATE_90, Image.ROTATE_180, Image.ROTATE_270):
        m = ImageChops.lighter(m, m.transpose(turn))
    d = ImageDraw.Draw(m)
    d.rectangle((mid - 3 * half // 2, mid - half, mid + 3 * half // 2 - 1, mid + half - 1), fill=255)
    d.rectangle((mid - half, mid - 3 * half // 2, mid + half - 1, mid + 3 * half // 2 - 1), fill=255)
    near = m.filter(ImageFilter.MaxFilter(2 * OUT + 1))
    soft = m.filter(ImageFilter.MaxFilter(2 * OUT + 3)).point(lambda v: v * 45 // 100)
    img = Image.new("RGBA", m.size, (0, 0, 0, 0))
    for mask, col, k in ((ImageChops.lighter(near, soft), (6, 5, 4), 0.94), (m, CREAM, 0.96)):
        lay = Image.new("RGBA", m.size, tuple(col[:3]) + (0,))
        lay.putalpha(mask.point(lambda v, k=k: int(v * k)))
        img.alpha_composite(lay)
    save("hud_iron/crosshair", img, already_out=True)

    # lock-on marker: four iron thorns around an ember
    img = new_rgba(44, 44)
    m = new_l(44, 44)
    d = D(m)
    for a in range(4):
        ang = math.pi / 4 + a * math.pi / 2
        ca, sa = math.cos(ang), math.sin(ang)
        tipp = (22 + ca * 7.5, 22 + sa * 7.5)
        b1 = (22 + ca * 19 - sa * 3.6, 22 + sa * 19 + ca * 3.6)
        b2 = (22 + ca * 19 + sa * 3.6, 22 + sa * 19 - ca * 3.6)
        poly(d, [tipp, b1, b2])
    put(img, m, "iron", 1.1, 1.2, sh=0.8, sh_blur=1.0)
    e = new_l(44, 44)
    circle(D(e), 22, 22, 3.0)
    img.alpha_composite(solid(blur(e, 2.2), EMBER, 0.9))
    put(img, e, "ember", 1.2, 0.9, sh=0)
    save("hud_iron/lock_on", img)

    # engraved flourish (left; mirror for the right) for the target name and the place name
    img = new_rgba(72, 20)
    m = new_l(72, 20)
    d = D(m)
    poly(d, [(2, 10), (46, 8.9), (52, 10), (46, 11.1)])
    line(d, spiral(58, 10, 6.5, 1.2, math.pi, 1.4), 1.3)
    poly(d, [(52, 10), (56, 6.4), (60, 10), (56, 13.6)])
    put(img, m, "iron", 0.7, 1.3, sh=0.7, sh_blur=0.9)
    save("hud_iron/flourish", img)
    img = new_rgba(72, 20)
    put(img, m, "gilt", 0.7, 1.2, sh=0.75, sh_blur=0.9)
    save("hud_iron/flourish_gilt", img)

    # boss / target frame: iron horns at each end of the health groove
    img = new_rgba(40, 24)
    m = new_l(40, 24)
    d = D(m)
    horn = bezier((38, 12), (20, 12), (6, 2), 16) + bezier((6, 2), (16, 9.5), (38, 15.5), 16)
    poly(d, horn)
    horn2 = [(x, 24 - y) for x, y in horn]
    poly(d, horn2)
    put(img, m, "iron", 1.0, 1.2, sh=0.7)
    save("hud_iron/horn", img)

    gen_icons()

    # arrival digest: a chalk slate in an oak frame (belongs to the place, not the HUD metal). The slate is a
    # ground tile; each rail's grain runs along the rail and is constant along it, so the rails may stretch.
    C, Pd = 24, 48
    S_ = 2 * C + Pd
    img = new_rgba(S_, S_)
    m = new_l(S_, S_)
    rect(D(m), 2, 2, S_ - 2, S_ - 2)
    dist = dist_in(m)
    img.alpha_composite(outer_shadow(m, 2.0, (0.5, 1.5), 0.7))
    img.alpha_composite(ground_ring("grounds/slate", m, dist, 9, 2.0))
    frame = band(dist, 0.0, 7.0)
    n_ = px(S_)
    ys, xs = np.mgrid[0:n_, 0:n_]
    side = np.minimum(xs, n_ - 1 - xs) < np.minimum(ys, n_ - 1 - ys)
    wood_n = np.where(side, rows_noise(n_, n_, 81, 0.9).T, rows_noise(n_, n_, 82, 0.9)) * 0.42
    img.alpha_composite(emboss(frame, OAK, OAK_HI, OAK_LO, 1.4, 1.0, wood_n))
    worn_edge(img, dist, 0.1, 0.9, OAK_HI, 83, 0.0, 0.35, keep=0.3)
    img.alpha_composite(solid(band(dist, 7.0, 9.5), (0, 0, 0), 0.45))
    edge_shade(img, np.clip(dist - 7.0, 0, None), 9.0, 0.38)
    # mitre lines and an iron nail at each corner
    mit = new_l(S_, S_)
    for (x0, y0, x1, y1) in ((2, 2, 9, 9), (S_ - 2, 2, S_ - 9, 9), (2, S_ - 2, 9, S_ - 9), (S_ - 2, S_ - 2, S_ - 9, S_ - 9)):
        line(D(mit), [(x0, y0), (x1, y1)], 0.45)
    img.alpha_composite(solid(mit, OAK_LO, 0.75))
    rivets(img, [(5.5, 5.5), (S_ - 5.5, 5.5), (5.5, S_ - 5.5), (S_ - 5.5, S_ - 5.5)], 1.4, "iron", seat=0.5)
    save("hud_iron/slate", img, margin=[C, C, C, C], content=[22, 18, 22, 18], ground="grounds/slate", ground_inset=9)

    # card: a dark panel the HUD can lay over the world (the wash is see-through; this is not), a hairline of
    # drawn iron round it; the chosen one carries an ember line and brighter iron
    for nm, sel in (("card", False), ("card_selected", True)):
        S2 = 64
        m = new_l(S2, S2)
        poly(D(m), chamfer_pts(2, 2, S2 - 2, S2 - 2, 4))
        dist = dist_in(m)
        img = new_rgba(S2, S2)
        img.alpha_composite(shadow(m, 2.4 if sel else 1.6, (0.0, 1.0), 0.75, colour=(226, 116, 42) if sel else (0, 0, 0)))
        img.alpha_composite(solid(m, rgb("#15110e") if sel else rgb("#0c0b0a"), 0.93))
        if sel:
            img.alpha_composite(solid(L(np.clip(1.0 - dist / 8.0, 0, 1) ** 2 * 0.30 * (dist > 0)), EMBER, 1.0))
        put(img, band(dist, 0.0, 1.5 if sel else 1.1), "iron" if sel else "dark_iron", 0.5, 1.15, sh=0)
        if sel:
            put(img, band(dist, 2.8, 3.3), "ember", 0.3, 0.9, sh=0)
            tick = new_l(S2, S2)
            for (sx, sy) in ((7.0, 7.0), (S2 - 7.0, 7.0), (7.0, S2 - 7.0), (S2 - 7.0, S2 - 7.0)):
                poly(D(tick), [(sx, sy - 2.0), (sx + 2.0, sy), (sx, sy + 2.0), (sx - 2.0, sy)])
            put(img, tick, "ember", 0.7, 1.0, sh=0.5, sh_blur=0.5)
        save("hud_iron/" + nm, img, **CARD)

    # text link: words on a small wash with a gilt hair under them (as the caption pill); lit, the hair brightens
    for nm, strength, glow_a in (("link", 0.8, 0.0), ("link_hover", 1.3, 0.5)):
        LW, LH = 64, 28
        img = soft_wash(LW, LH, 9, 5, 0.94)
        if glow_a > 0:
            img.alpha_composite(soft_wash(LW, LH, 20, 10, glow_a * 0.5, colour=(226, 116, 42)))
        put(img, taper_rule(LW, LH, LH - 5.2, 0.6, 4, LW - 4, 10), "gilt", 0.3, strength, sh=0.8, sh_blur=0.7, sh_off=(0.0, 0.6))
        save("hud_iron/" + nm, img, **LINK)


IMAGES_DRAW: dict[str, Image.Image] = {}


def finish_keep(img):
    return img


def gen_icons():
    """Drawn weapon icons, 48 du, upright pictures (the socket turns, the picture does not)."""
    def icon(name, build):
        img = new_rgba(48, 48)
        build(img)
        save("hud_iron/icon_" + name, img)

    def rot(img, deg):
        return img.rotate(deg, resample=Image.BICUBIC, center=(img.width / 2, img.height / 2))

    def sword(img):
        t = new_rgba(48, 48)
        b = new_l(48, 48)
        poly(D(b), [(24, 2), (26.6, 6), (26.2, 31), (21.8, 31), (21.4, 6)])
        put(t, b, "steel", 1.0, 1.0, sh=0.7)
        f = new_l(48, 48)
        line(D(f), [(24, 6), (24, 29)], 0.5)
        t.alpha_composite(solid(f, rgb("#50565e"), 0.8))
        g = new_l(48, 48)
        poly(D(g), [(15, 31), (33, 31), (34.5, 33), (33, 35), (15, 35), (13.5, 33)])
        put(t, g, "gilt", 0.8, 1.1, sh=0.6)
        gr = new_l(48, 48)
        rect(D(gr), 22.2, 35, 25.8, 42.5)
        put(t, gr, "leather", 0.7, 1.0, sh=0.5)
        p = new_l(48, 48)
        circle(D(p), 24, 44.2, 2.4)
        put(t, p, "gilt", 0.9, 1.1, sh=0.5)
        img.alpha_composite(rot(t, -38))

    def axe(img):
        t = new_rgba(48, 48)
        h = new_l(48, 48)
        rect(D(h), 22.6, 5, 25.4, 45)
        put(t, h, "oak", 0.7, 1.0, sh=0.6)
        b = new_l(48, 48)
        blade = [(25.4, 8)] + bezier((25.4, 8), (36, 6), (40, 3), 10)[1:] + bezier((40, 3), (44, 13), (40, 23), 12)[1:] + bezier((40, 23), (36, 20), (25.4, 19), 10)[1:]
        poly(D(b), blade)
        put(t, b, "steel", 1.2, 1.0, sh=0.7)
        c = new_l(48, 48)
        rect(D(c), 21.6, 8, 26.4, 19)
        put(t, c, "iron", 0.6, 1.0, sh=0.4)
        img.alpha_composite(rot(t, -24))

    def bow(img):
        t = new_rgba(48, 48)
        s = new_l(48, 48)
        line(D(s), [(17, 5), (17, 43)], 0.6)
        t.alpha_composite(solid(s, CREAM, 0.9))
        b = new_l(48, 48)
        line(D(b), bezier((17, 5), (40, 24), (17, 43), 28), 2.6)
        put(t, b, "oak", 0.9, 1.1, sh=0.7)
        g = new_l(48, 48)
        line(D(g), [(27.6, 21), (28.6, 27)], 3.2)
        put(t, g, "leather", 0.5, 1.0, sh=0)
        a = new_l(48, 48)
        line(D(a), [(8, 24), (40, 24)], 1.0)
        put(t, a, "oak", 0.4, 1.0, sh=0.6)
        hd = new_l(48, 48)
        poly(D(hd), [(45, 24), (39, 21), (39, 27)])
        poly(D(hd), [(8, 24), (4, 21), (7, 24), (4, 27)])
        put(t, hd, "steel", 0.6, 1.0, sh=0.5)
        img.alpha_composite(rot(t, 18))

    def staff(img):
        t = new_rgba(48, 48)
        s = new_l(48, 48)
        line(D(s), [(24, 14), (24, 46)], 2.6)
        line(D(s), spiral(24, 10, 7.0, 7.0, math.pi * 0.5, 0.78, 24), 2.4)
        put(t, s, "oak", 0.9, 1.1, sh=0.7)
        o = new_l(48, 48)
        circle(D(o), 24, 10, 3.6)
        t.alpha_composite(solid(blur(o, 2.6), rgb("#7ab0ff"), 0.8))
        put(t, o, "sapphire", 1.6, 0.9, sh=0)
        img.alpha_composite(rot(t, -20))

    def shield(img):
        m = new_l(48, 48)
        circle(D(m), 24, 24, 19)
        dist = dist_in(m)
        img.alpha_composite(shadow(m, 1.6, (0.5, 1.2), 0.7))
        wood_n = tile_fbm(px(48), [(px(1.0), 1.0), (px(4.0), 0.8)], 91, (1.0, 6.0))
        img.alpha_composite(emboss(m, OAK, OAK_HI, OAK_LO, 3.0, 0.5, wood_n * 0.8))
        pl = new_l(48, 48)
        for x in (15, 21, 27, 33):
            line(D(pl), [(x, 5), (x, 43)], 0.5)
        img.alpha_composite(solid(ImageChops.multiply(pl, m), (20, 10, 4), 0.7))
        put(img, band(dist, 0.0, 2.6), "iron", 0.9, 1.1, sh=0)
        b = new_l(48, 48)
        circle(D(b), 24, 24, 5.2)
        put(img, b, "steel", 2.2, 0.9, sh=0.6)

    def draught(img):
        m = new_l(48, 48)
        d = D(m)
        circle(d, 24, 30, 12)
        rect(d, 20.5, 9, 27.5, 21)
        dist = dist_in(m)
        img.alpha_composite(shadow(m, 1.6, (0.5, 1.2), 0.7))
        img.alpha_composite(emboss(m, rgb("#8a2a2a"), rgb("#ff9a8a"), rgb("#2a0808"), 3.4, 0.6))
        put(img, band(dist, 0.0, 1.2), "steel", 0.5, 1.0, sh=0)
        c = new_l(48, 48)
        rect(D(c), 19.5, 5, 28.5, 10.5)
        put(img, c, "oak", 0.8, 1.0, sh=0.5)
        hl = new_l(48, 48)
        circle(D(hl), 19.5, 26, 2.4)
        img.alpha_composite(solid(blur(hl, 0.6), (255, 255, 255), 0.6))

    def fist(img):
        m = new_l(48, 48)
        d = D(m)
        for i, x in enumerate((13, 19.4, 25.8, 32.2)):
            d.rounded_rectangle([x * DRAW, (14 - (1 if i in (1, 2) else 0)) * DRAW, (x + 5.8) * DRAW, 30 * DRAW], radius=px(2.4), fill=255)
        d.rounded_rectangle([13 * DRAW, 22 * DRAW, 38 * DRAW, 38 * DRAW], radius=px(4), fill=255)
        d.rounded_rectangle([8 * DRAW, 24 * DRAW, 20 * DRAW, 32 * DRAW], radius=px(3.4), fill=255)
        put(img, m, "leather", 1.4, 1.0, sh=0.7)

    icon("sword", sword)
    icon("axe", axe)
    icon("bow", bow)
    icon("staff", staff)
    icon("shield", shield)
    icon("draught", draught)
    icon("fist", fist)


# ---------------------------------------------------------------------------------- menu_gilt
def scroll_corner(d, ox, oy, s=1.0):
    """Corner scrollwork (mask) growing from the corner at (ox, oy) toward +x, +y."""
    line(d, spiral(ox + 11 * s, oy + 11 * s, 6.0 * s, 1.0 * s, math.pi * 1.25, 1.35), 1.5 * s)
    line(d, bezier((ox + 15 * s, oy + 6.5 * s), (ox + 22 * s, oy + 3.5 * s), (ox + 30 * s, oy + 5 * s), 12), 1.3 * s)
    line(d, bezier((ox + 6.5 * s, oy + 15 * s), (ox + 3.5 * s, oy + 22 * s), (ox + 5 * s, oy + 30 * s), 12), 1.3 * s)
    poly(d, leaf(ox + 20 * s, oy + 5.2 * s, 9 * s, 3.6 * s, 0.35))
    poly(d, leaf(ox + 5.2 * s, oy + 20 * s, 9 * s, 3.6 * s, math.pi / 2 - 0.35))
    poly(d, leaf(ox + 14 * s, oy + 14 * s, 8 * s, 3.4 * s, math.pi / 4))
    circle(d, ox + 31.5 * s, oy + 5.2 * s, 1.1 * s)
    circle(d, ox + 5.2 * s, oy + 31.5 * s, 1.1 * s)


def gilt_patina(w_px: int, h_px: int, period_du: float, seed: int) -> np.ndarray:
    """Slow dulling of the gilding (it is leaf over carved wood, rubbed thin in places), repeating with the edge."""
    f = periodic(lambda p: tile_fbm(p, [(p / 4.0, 1.0), (p / 16.0, 0.5)], seed), period_du, w_px, h_px)
    return f * 0.30 + (white_noise(w_px, h_px, seed + 1) - 0.5) * 0.05


def gilt_frame(size_w, size_h, shape_pts, pearl_fn=None, period=48.0, velvet_img=None):
    """A carved gilt frame for any outline: a moulding with a gadrooned (ribbed) run between two plain
    fillets, a dark groove carrying a line of pearls, and an inner rule. velvet_img None leaves the middle
    clear for the game's velvet ground tile (only a ring of velvet is baked under the frame); an image bakes
    that velvet across the whole shape (the pause arch, which is not a rectangle the game can fill)."""
    img = new_rgba(size_w, size_h)
    m = new_l(size_w, size_h)
    poly(D(m), shape_pts)
    dist = dist_in(m)
    img.alpha_composite(outer_shadow(m, 2.4, (0.0, 1.6), 0.8))
    if velvet_img is None:
        img.alpha_composite(ground_ring("grounds/velvet", m, dist, 12))
    else:
        img.alpha_composite(masked(velvet_img, m))
    # the velvet darkens toward the frame (shadow of the moulding; alpha only, so it never tiles)
    edge_shade(img, dist, 22.0, 0.58)
    pat = gilt_patina(px(size_w), px(size_h), period, 205)
    img.alpha_composite(emboss(band(dist, 0.0, 5.0), GILT, GILT_HI, GILT_LO, 1.4, 1.0, pat))
    ribs = gadroon(dist, 1.3, 3.7, 3.0)
    img.alpha_composite(solid(band(dist, 1.3, 3.7), GILT_LO, 0.42))
    img.alpha_composite(emboss(L(ribs), GILT, GILT_HI, GILT_LO, 0.42, 1.15, pat * 0.6))
    worn_edge(img, dist, 0.1, 0.8, GILT_HI, 206, period, 0.42, keep=0.3)
    img.alpha_composite(solid(band(dist, 5.0, 10.4), rgb("#120304"), 0.92))
    img.alpha_composite(emboss(band(dist, 10.4, 12.0), GILT, GILT_HI, GILT_LO, 0.5, 0.8, pat))
    # pearls ride the groove between the two bands
    pm = new_l(size_w, size_h)
    dpm = D(pm)
    if pearl_fn is not None:
        for (cx, cy) in pearl_fn():
            circle(dpm, cx, cy, 1.55)
    put(img, pm, "pearl", 1.0, 0.9, sh=0.6, sh_blur=0.5, sh_off=(0.2, 0.5))
    return img, dist


def arch_velvet(w_du: float, h_du: float, period_du: float) -> Image.Image:
    """Velvet for the pause arch. The arch's middle strip repeats down the column every period_du, so this
    velvet repeats down the image at that period too: nap and crushed patches meet themselves with no seam."""
    W, H, P = px(w_du), px(h_du), px(period_du)
    from scipy import ndimage
    nap = ndimage.gaussian_filter(white_noise(W, P, 212) - 0.5, sigma=(2.6, 0.55), mode="wrap")
    nap = nap / max(float(nap.std()), 1e-9)
    crush = (value_noise(W, P, P / 2.0, 211, (W // (P // 2) + 2, 2)) - 0.5) \
        + (value_noise(W, P, P / 4.0, 213, (W // (P // 4) + 2, 4)) - 0.5) * 0.6
    v = nap * 0.20 + crush * 0.75 + (white_noise(W, P, 214) - 0.5) * 0.22
    v = np.tile(v, (H // P + 1, 1))[:H, :]
    col = (np.array(VELVET) / 255.0)[None, None, :] * (1.0 + v[..., None] * 0.36)
    return from_arr(np.concatenate([np.clip(col, 0, 1), np.ones((H, W, 1))], axis=2))


def gen_menu_gilt():
    # window frame: chamfered, nine-slice, edges tile every 48 du (8 pearls)
    C, Pd, ch = 48, 48, 14
    S_ = 2 * C + Pd

    def pearls():
        out = []
        g = 7.7
        k = 0
        while 3 + 6 * k < S_:
            x = 3 + 6 * k
            k += 1
            if ch + 4 < x < S_ - ch - 4:
                out += [(x, g), (x, S_ - g), (g, x), (S_ - g, x)]
        for t in (0.25, 0.75):
            a, b = ch + 3.2, 3.2
            for (sx, sy) in ((0, 0), (1, 0), (0, 1), (1, 1)):
                px_, py_ = b + (a - b) * t + 3.2, a - (a - b) * t + 3.2
                px_ = px_ if sx == 0 else S_ - px_
                py_ = py_ if sy == 0 else S_ - py_
                out.append((px_, py_))
        return out

    img, dist = gilt_frame(S_, S_, chamfer_pts(3, 3, S_ - 3, S_ - 3, ch), pearl_fn=pearls, period=Pd)
    cm = new_l(C, C)
    scroll_corner(D(cm), 13.5, 13.5, 0.86)
    corner = new_rgba(C, C)
    put(corner, cm, "gilt", 0.7, 1.1, sh=0.7, sh_blur=0.8)
    four_corners(img, corner)
    save("menu_gilt/frame", img, margin=[C, C, C, C], period=Pd, content=[40, 40, 40, 40], ground="grounds/velvet", ground_inset=12)

    # the same frame, bare (no velvet centre shading baked): used for small cards
    C2 = 20
    S2 = 2 * C2 + 24
    m = new_l(S2, S2)
    poly(D(m), chamfer_pts(2, 2, S2 - 2, S2 - 2, 5))
    dist = dist_in(m)
    img = new_rgba(S2, S2)
    img.alpha_composite(shadow(m, 1.4, (0.0, 1.0), 0.7))
    img.alpha_composite(solid(m, rgb("#170506"), 0.96))
    put(img, band(dist, 0.0, 1.8), "gilt", 0.6, 1.1, sh=0)
    put(img, band(dist, 3.2, 3.8), "gilt", 0.3, 0.9, sh=0)
    save("menu_gilt/card", img, margin=[C2, C2, C2, C2], content=[14, 12, 14, 12])

    # the chosen card: the same cut, a heavier gilt moulding, a warm glow inside the rim, gilt studs in the corners
    m = new_l(S2, S2)
    poly(D(m), chamfer_pts(2, 2, S2 - 2, S2 - 2, 5))
    dist = dist_in(m)
    img = new_rgba(S2, S2)
    img.alpha_composite(shadow(m, 2.2, (0.0, 1.0), 0.8, colour=(230, 170, 70)))
    img.alpha_composite(solid(m, rgb("#2c0a0c"), 0.97))
    glow_in = np.clip(1.0 - dist / 9.0, 0, 1) ** 2 * 0.36 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((glow_in * 255).astype(np.uint8), "L"), rgb("#e6b25a"), 1.0))
    put(img, band(dist, 0.0, 2.6), "gilt", 0.9, 1.25, sh=0)
    put(img, band(dist, 4.0, 4.7), "gilt", 0.3, 1.0, sh=0)
    studs = new_l(S2, S2)
    for (sx, sy) in ((7.5, 7.5), (S2 - 7.5, 7.5), (7.5, S2 - 7.5), (S2 - 7.5, S2 - 7.5)):
        poly(D(studs), [(sx, sy - 2.4), (sx + 2.4, sy), (sx, sy + 2.4), (sx - 2.4, sy)])
    put(img, studs, "gilt", 0.8, 1.3, sh=0.6, sh_blur=0.6)
    save("menu_gilt/card_selected", img, margin=[C2, C2, C2, C2], content=[14, 12, 14, 12])

    # text link: a hairline gilt rule under the words, tapering at both ends; brighter with a glow when pointed at
    for nm, strength, glow_a in (("link", 0.75, 0.0), ("link_hover", 1.25, 0.5)):
        LW, LH = 64, 28
        img = new_rgba(LW, LH)
        if glow_a > 0:
            img.alpha_composite(soft_wash(LW, LH, 20, 10, glow_a * 0.6, colour=(230, 188, 102)))
        m = new_l(LW, LH)
        poly(D(m), [(4, LH - 5.2), (14, LH - 5.9), (LW - 14, LH - 5.9), (LW - 4, LH - 5.2), (LW - 14, LH - 4.5), (14, LH - 4.5)])
        put(img, m, "gilt", 0.3, strength, sh=0.8, sh_blur=0.7, sh_off=(0.0, 0.6))
        save("menu_gilt/" + nm, img, margin=[16, 0, 16, 8], content=[6, 4, 6, 9])

    # pause arch: pointed crown, pointed foot; three-slice vertically at a fixed 400 du width
    W, TOP, MID, BOT = 400, 168, 48, 96
    H = TOP + MID + BOT
    crown = bezier((4, 150), (4, 44), (200, 4), 40)
    crown_r = [(W - x, y) for x, y in reversed(crown)]
    shape = crown + crown_r[1:] + [(W - 4, H - 60), (200, H - 4), (4, H - 60)]

    def arch_pearls():
        out = []
        y = 156
        while y < H - 64:
            out += [(7.7 + 4, y), (W - 7.7 - 4, y)]
            y += 6
        return out

    img, dist = gilt_frame(W, H, shape, pearl_fn=arch_pearls, period=MID, velvet_img=arch_velvet(W, H, MID))
    # pearls along the crown and foot follow the groove by distance
    pm = new_l(W, H)
    dpm = D(pm)
    groove = np.abs(dist - 7.7) < 0.6
    ys, xs = np.nonzero(groove)
    pts = sorted(set((int(x // px(1.0)), int(y // px(1.0))) for x, y in zip(xs, ys)))
    taken: list[tuple[float, float]] = []
    for (gx, gy) in pts:
        if 156 <= gy <= H - 66:
            continue
        if all((gx - tx) ** 2 + (gy - ty) ** 2 >= 36 for tx, ty in taken):
            taken.append((gx, gy))
            circle(dpm, gx + 0.5, gy + 0.5, 1.55)
    put(img, pm, "pearl", 1.0, 0.9, sh=0.6, sh_blur=0.5, sh_off=(0.2, 0.5))
    cm = new_l(W, H)
    dcm = D(cm)
    scroll_corner(dcm, 15, H - BOT + 3.5, 0.8)   # wholly inside the foot slice: the strip above it repeats
    put(img, cm, "gilt", 0.7, 1.1, sh=0.7, sh_blur=0.8)
    img.alpha_composite(mirror_h(metal(cm, 0.7, 1.1, "gilt")))
    gem(img, 200, 22, 5.0, "ruby")
    gem(img, 200, H - 22, 3.4, "sapphire")
    save("menu_gilt/arch", img, margin=[0, TOP, 0, BOT], period=MID, tile_x=False, content=[44, 150, 44, 84])
    # the same arch for dark places (crypts, rot sites; UI_STYLE dark override): the gilt tarnished to cold
    # silver-iron and the velvet gone to near black, the gems left burning
    a = np.asarray(img).astype(np.float32)
    lum = (a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114)[..., None]
    cold = lum * np.array([0.74, 0.80, 0.90], np.float32) * 0.82
    rgbf = a[..., :3]
    sat = (rgbf.max(axis=2) - rgbf.min(axis=2))[..., None] / 255.0
    is_gem = ((sat > 0.55) & (lum > 60.0)).astype(np.float32)   # ruby and sapphire keep their colour
    out_rgb = cold * (1.0 - is_gem) + rgbf * is_gem
    dark = np.concatenate([np.clip(out_rgb, 0, 255), a[..., 3:4]], axis=2).astype(np.uint8)
    save("menu_gilt/arch_dark", Image.fromarray(dark, "RGBA"), margin=[0, TOP, 0, BOT], period=MID, tile_x=False, content=[44, 150, 44, 84])

    # carved plaques (buttons): lacquered wood in a gilt rim, a small gilt lozenge carved at each end. The
    # middle is the same along x (tone and figure run top to bottom only), so a plaque of any width is clean.
    def plaque(name, top, bottom, kind, glow=None, press=False, gloss=0.0):
        w, h = 72, 40
        img = new_rgba(w, h)
        m = new_l(w, h)
        poly(D(m), chamfer_pts(3, 3, w - 3, h - 3, 6))
        dist = dist_in(m)
        if glow is not None:
            img.alpha_composite(solid(blur(m, 2.2), glow, 0.75))
        img.alpha_composite(shadow(m, 1.2, (0.0, 0.4 if press else 1.2), 0.75))
        W_, H_ = px(w), px(h)
        t = np.linspace(0.0, 1.0, H_)[:, None, None]
        col = (np.array(top) / 255.0)[None, None, :] * (1 - t) + (np.array(bottom) / 255.0)[None, None, :] * t
        col = np.repeat(col, W_, axis=1)
        figure = rows_noise(H_, W_, 111, 1.6) * 0.045
        sheen = np.exp(-((np.linspace(0, 1, H_) - 0.30) / 0.13) ** 2)[:, None] * gloss
        col = np.clip(col * (1.0 + figure[..., None]) + sheen[..., None] * np.array([1.0, 0.86, 0.78])[None, None, :], 0, 1)
        img.alpha_composite(masked(from_arr(np.concatenate([col, np.ones((H_, W_, 1))], axis=2)), m))
        # carved bevel: light from above, shade below
        bev = np.clip(1.0 - dist / 5.0, 0, 1) * (dist > 0)
        grad = np.linspace(-1, 1, H_)[:, None] * np.ones((1, W_))
        if press:
            grad = -grad
        img.alpha_composite(solid(L(np.clip(-grad, 0, 1) * bev * 0.43), (255, 240, 210), 1.0))
        img.alpha_composite(solid(L(np.clip(grad, 0, 1) * bev * 0.75), (0, 0, 0), 1.0))
        put(img, band(dist, 0.0, 1.7), kind, 0.5, 1.1, sh=0)
        put(img, band(dist, 3.0, 3.5), kind, 0.3, 0.8, sh=0)
        orn = new_l(w, h)
        for ox in (9.4, w - 9.4):
            poly(D(orn), [(ox, h / 2 - 2.5), (ox + 2.0, h / 2), (ox, h / 2 + 2.5), (ox - 2.0, h / 2)])
            circle(D(orn), ox, h / 2 - 5.0, 0.7)
            circle(D(orn), ox, h / 2 + 5.0, 0.7)
        put(img, orn, kind, 0.5, -1.0 if press else 1.1, sh=0.6, sh_blur=0.5, sh_off=(0.2, 0.5))
        save("menu_gilt/" + name, img, margin=[14, 12, 14, 12], content=[18, 9, 18, 10])

    plaque("plaque", rgb("#32140f"), rgb("#260f0d"), "gilt")
    plaque("plaque_hover", rgb("#4e241a"), rgb("#3e1b15"), "gilt", glow=rgb("#e6bc66"))
    plaque("plaque_pressed", rgb("#1a0908"), rgb("#200c0a"), "gilt", press=True)
    plaque("plaque_disabled", rgb("#1e1513"), rgb("#1a1311"), "dark_iron")
    plaque("plaque_primary", rgb("#7a181a"), rgb("#6a1416"), "gilt", gloss=0.055)
    plaque("plaque_primary_hover", rgb("#961f20"), rgb("#84191b"), "gilt", glow=rgb("#ffd88a"), gloss=0.06)

    # cloth pennants (tabs) with a swallow tail. Woven cloth hanging from the rod: threads run across (the same
    # along x, so a wide tab is clean), shade under the rod, the two selvedges curling back, an eyelet each side.
    def pennant(name, kind, long_, edge):
        w = 96
        h = 46 if long_ else 38
        img = new_rgba(w, 46)
        m = new_l(w, 46)
        poly(D(m), [(3, 0), (w - 3, 0), (w - 3, h - 2), (w / 2, h - 9), (3, h - 2)])
        dist = dist_in(m)
        img.alpha_composite(shadow(m, 1.4, (0.4, 1.2), 0.65))
        img.alpha_composite(metal_cloth(m, kind, hang=h))
        if edge:
            put(img, band(dist, 1.6, 2.6), "gilt", 0.4, 1.0, sh=0)
        hem = new_l(w, 46)
        rect(D(hem), 3, 2.9, w - 3, 3.4)
        img.alpha_composite(solid(ImageChops.multiply(hem, m), CREAM, 0.5))
        rivets(img, [(8.0, 5.6), (w - 8.0, 5.6)], 1.15, "gilt", seat=0.45)
        save("menu_gilt/" + name, img, margin=[12, 8, 12, 16], content=[14, 8, 14, 15])

    pennant("pennant", "blue_cloth", False, False)
    pennant("pennant_hover", "green_cloth", False, False)
    pennant("pennant_active", "red_cloth", True, True)

    # gilt rod the pennants hang from, a sapphire at each end
    img = new_rgba(64, 14)
    m = new_l(64, 14)
    rect(D(m), 6, 5, 58, 9)
    put(img, m, "gilt", 1.0, 1.2, sh=0.6)
    gem(img, 6, 7, 3.2, "sapphire")
    gem(img, 58, 7, 3.2, "sapphire")
    save("menu_gilt/rod", img, margin=[14, 0, 14, 0])

    # slider groove and ruby grabber; emerald switch
    img = new_rgba(48, 12)
    m = new_l(48, 12)
    D(m).rounded_rectangle([px(1), px(2.6), px(47) - 1, px(9.4) - 1], radius=px(3.4), fill=255)
    dist = dist_in(m)
    img.alpha_composite(shadow(m, 0.8, (0.0, 0.5), 0.55))
    img.alpha_composite(solid(m, rgb("#0c0203"), 0.97))
    put(img, band(dist, 0.0, 1.1), "gilt", 0.4, 1.1, sh=0)
    save("menu_gilt/slider_groove", img, margin=[6, 0, 6, 0])
    img = new_rgba(48, 12)
    m2 = new_l(48, 12)
    D(m2).rounded_rectangle([px(2.0), px(3.8), px(46.0) - 1, px(8.2) - 1], radius=px(2.2), fill=255)
    put(img, m2, "gilt", 1.0, 1.0, sh=0)
    save("menu_gilt/slider_fill", img, margin=[6, 0, 6, 0])
    for nm, kd in (("gem_ruby", "ruby"), ("gem_emerald", "emerald"), ("gem_sapphire", "sapphire")):
        img = new_rgba(24, 24)
        gem(img, 12, 12, 7.0, kd)
        save("menu_gilt/" + nm, img)
    for nm, on in (("switch_on", True), ("switch_off", False)):
        img = new_rgba(56, 28)
        m = new_l(56, 28)
        D(m).rounded_rectangle([px(2), px(4), px(54) - 1, px(24) - 1], radius=px(10), fill=255)
        dist = dist_in(m)
        img.alpha_composite(shadow(m, 1.0, (0, 0.8), 0.6))
        img.alpha_composite(solid(m, rgb("#0c0203"), 0.95))
        put(img, band(dist, 0.0, 1.6), "gilt", 0.6, 1.1, sh=0)
        if on:
            gem(img, 42, 14, 6.4, "emerald", claws=False)
        else:
            k = new_l(56, 28)
            circle(D(k), 14, 14, 6.0)
            put(img, k, "dark_iron", 1.6, 1.0, sh=0.4)
        save("menu_gilt/" + nm, img)

    # laurel sprig (points right; mirror for the other side)
    img = new_rgba(36, 22)
    m = new_l(36, 22)
    d = D(m)
    line(d, bezier((2, 14), (16, 15), (34, 8), 14), 0.9)
    for i in range(5):
        t = 0.12 + i * 0.19
        bx, by = 2 + 32 * t, 14.2 - 5.5 * t * t
        poly(d, leaf(bx, by, 8.5, 3.6, -0.75))
        poly(d, leaf(bx, by, 8.0, 3.4, 0.55))
    put(img, m, "gilt", 0.6, 1.1, sh=0.7, sh_blur=0.7)
    save("menu_gilt/laurel", img)

    # soft glow behind the chosen line
    img = soft_wash(96, 40, 40, 16, 0.42, colour=(230, 188, 102))
    save("menu_gilt/line_glow", img, margin=[40, 16, 40, 16])

    # medallion: the hearth arch and flame in a laurel wreath
    img = new_rgba(104, 104)
    m = new_l(104, 104)
    circle(D(m), 52, 52, 33)
    dist = dist_in(m)
    img.alpha_composite(shadow(m, 2.4, (0, 1.6), 0.8))
    img.alpha_composite(solid(m, rgb("#2a0a0c"), 1.0))
    put(img, band(dist, 0.0, 4.0), "gilt", 1.2, 1.0, sh=0)
    put(img, band(dist, 5.6, 6.4), "gilt", 0.3, 0.9, sh=0)
    w_ = new_l(104, 104)
    dw = D(w_)
    for i in range(22):
        a = math.pi * 0.62 + i * (math.pi * 1.76 / 21)
        if abs(a - math.pi * 1.5) < 0.12:
            continue
        bx, by = 52 + math.cos(a) * 41, 52 + math.sin(a) * 41
        tang = a + math.pi / 2 * (1 if a < math.pi * 1.5 else -1)
        poly(dw, leaf(bx, by, 10, 4.2, tang - 0.5 * (1 if a < math.pi * 1.5 else -1)))
        poly(dw, leaf(bx, by, 9, 3.8, tang + 0.6 * (1 if a < math.pi * 1.5 else -1)))
    put(img, w_, "gilt", 0.7, 1.1, sh=0.7, sh_blur=0.8)
    g = new_l(104, 104)
    dg = D(g)
    arch = [(40, 70), (40, 52)] + bezier((40, 52), (40, 38), (52, 38), 12)[1:] + bezier((52, 38), (64, 38), (64, 52), 12)[1:] + [(64, 70)]
    line(dg, arch, 3.0)
    line(dg, [(36, 71), (68, 71)], 3.0)
    put(img, g, "gilt", 0.8, 1.1, sh=0.5)
    fl = new_l(104, 104)
    flame = bezier((52, 44), (45, 56), (47.5, 63), 10) + bezier((47.5, 63), (52, 68), (56.5, 63), 8)[1:] + bezier((56.5, 63), (60, 56), (55, 52), 8)[1:] + bezier((55, 52), (55, 48), (52, 44), 8)[1:]
    poly(D(fl), flame)
    img.alpha_composite(solid(blur(fl, 2.4), EMBER, 0.5))
    put(img, fl, "ember", 1.6, 0.9, sh=0)
    save("menu_gilt/medallion", img)

    # red cloth ribbon with folded tails (nine-slice horizontally)
    w, h = 120, 38
    img = new_rgba(w, h)
    tails = new_l(w, h)
    dt = D(tails)
    poly(dt, [(2, 12), (22, 12), (22, 36), (2, 36), (9, 24)])
    poly(dt, [(w - 2, 12), (w - 22, 12), (w - 22, 36), (w - 2, 36), (w - 9, 24)])
    img.alpha_composite(shadow(tails, 1.2, (0, 1.0), 0.6))
    img.alpha_composite(metal_cloth(tails, "red_cloth", dark=0.6, seed=131))
    m = new_l(w, h)
    rect(D(m), 14, 3, w - 14, 29)
    img.alpha_composite(shadow(m, 1.4, (0, 1.2), 0.7))
    img.alpha_composite(metal_cloth(m, "red_cloth", seed=133))
    dist = dist_in(m)
    put(img, band(dist, 1.6, 2.2), "gilt", 0.3, 0.9, sh=0)
    save("menu_gilt/ribbon", img, margin=[30, 0, 30, 0], content=[34, 5, 34, 11])

    # parchment leaf (pages inside gilt windows) and a velvet recess for rows
    C3, P3 = 20, 32
    S3 = 2 * C3 + P3
    m = new_l(S3, S3)
    rect(D(m), 2, 2, S3 - 2, S3 - 2)
    dist = dist_in(m)
    img = new_rgba(S3, S3)
    img.alpha_composite(outer_shadow(m, 1.6, (0.4, 1.2), 0.7))
    img.alpha_composite(ground_ring("grounds/vellum", m, dist, 3, 2.0))
    edge_shade(img, dist, 10.0, 0.40, rgb("#6a4a20"))
    foxing(img, m, [(7.5, 9.0, 2.2, 0.22), (S3 - 9.0, S3 - 6.5, 1.8, 0.20), (S3 - 6.0, 11.0, 1.2, 0.16)])
    ink_rule(img, dist, 4.0, 4.5, SEPIA, 0.62, 231)
    save("menu_gilt/leaf", img, margin=[C3, C3, C3, C3], content=[20, 16, 20, 16], ground="grounds/vellum", ground_inset=3)
    m = new_l(S3, S3)
    poly(D(m), chamfer_pts(1, 1, S3 - 1, S3 - 1, 4))
    dist = dist_in(m)
    img = new_rgba(S3, S3)
    img.alpha_composite(solid(m, rgb("#0e0304"), 0.78))
    inner = np.clip(1.0 - dist / 5.0, 0, 1) * 0.5 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((inner * 255).astype(np.uint8), "L"), (0, 0, 0), 1.0))
    put(img, band(dist, 0.0, 0.9), "gilt", 0.3, 0.8, sh=0)
    save("menu_gilt/recess", img, margin=[C3, C3, C3, C3], content=[14, 10, 14, 10])

    # wax seal
    img = new_rgba(44, 44)
    m = new_l(44, 44)
    pts = []
    for i in range(40):
        a = i * 2 * math.pi / 40
        r = 17.5 + 1.6 * math.sin(a * 7) + 0.9 * math.sin(a * 3 + 1)
        pts.append((22 + r * math.cos(a), 22 + r * math.sin(a)))
    poly(D(m), pts)
    put(img, m, "wax", 2.2, 0.9, sh=0.7)
    r_ = new_l(44, 44)
    ring(D(r_), 22, 22, 11, 1.4)
    poly(D(r_), [(22, 15), (25, 22), (22, 29), (19, 22)])
    put(img, r_, "wax", 0.7, 1.3, sh=0)
    save("menu_gilt/wax_seal", img)

    # scrollbar grabber
    img = new_rgba(10, 32)
    m = new_l(10, 32)
    D(m).rounded_rectangle([px(2.5), px(1), px(7.5) - 1, px(31) - 1], radius=px(2.5), fill=255)
    put(img, m, "gilt", 1.0, 0.9, sh=0.4)
    save("menu_gilt/scroll_grabber", img, margin=[0, 8, 0, 8])


def metal_cloth(mask, kind, dark=1.0, hang=None, seed=141):
    """Woven cloth with no stretch-sensitive detail: weft threads as fine rows, a slow change of dye down the
    piece, shade at the top where it hangs from the rod, and the two side edges rolling away from the light."""
    cols = {"red_cloth": CLOTH_RED, "blue_cloth": CLOTH_BLUE, "green_cloth": CLOTH_GREEN}[kind]
    b = np.array(cols, dtype=np.float64) / 255.0 * dark
    W_, H_ = mask.size
    thread = rows_noise(H_, W_, seed, 0.6) * 0.07 + rows_noise(H_, W_, seed + 1, 6.0) * 0.06
    ys = (np.arange(H_) / DRAW)[:, None] * np.ones((1, W_))
    tone = np.zeros((H_, W_))
    if hang is not None:
        tone -= np.exp(-(ys / 5.0) ** 2) * 0.32                       # under the rod
        tone += np.exp(-((ys - hang * 0.45) / (hang * 0.3)) ** 2) * 0.10   # the belly catches the light
    xs = (np.arange(W_) / DRAW)[None, :] * np.ones((H_, 1))
    wd = W_ / DRAW
    left, right = np.exp(-((xs - 3.0) / 4.0) ** 2), np.exp(-((wd - 3.0 - xs) / 4.0) ** 2)
    tone += left * 0.16 - right * 0.30          # lit from the upper left: near edge bright, far edge in shade
    tone -= (np.exp(-((xs - 9.5) / 1.6) ** 2) + np.exp(-((wd - 9.5 - xs) / 1.6) ** 2)) * 0.10   # a crease in from each edge
    col = np.clip(b[None, None, :] * (1 + (thread + tone)[..., None]), 0, 1)
    return from_arr(np.concatenate([col, to_arr(mask)[..., None]], axis=2))


# --------------------------------------------------------------------------------- forge_iron
def gen_forge_iron():
    """The HUD's metal as furniture: a hammered plate with a riveted band, forged gussets over the cut corners,
    bars for buttons. Everything is lit from the upper left; the hearth glow is the one warm light, from below."""
    C, Pd, ch = 44, 32, 12
    S_ = 2 * C + Pd
    m = new_l(S_, S_)
    poly(D(m), chamfer_pts(4, 4, S_ - 4, S_ - 4, ch))
    dist = dist_in(m)
    img = new_rgba(S_, S_)
    img.alpha_composite(outer_shadow(m, 2.6, (0.0, 1.8), 0.85))
    img.alpha_composite(ground_ring("grounds/iron", m, dist, 10))
    edge_shade(img, dist, 20.0, 0.62)
    # the band: hammered, the blows repeating with the edge strip so the strip tiles
    hammer = periodic(lambda p: hammered(p, 151, p / 4.0), Pd, px(S_), px(S_))
    bandm = band(dist, 0.0, 6.4)
    img.alpha_composite(emboss(bandm, rgb("#40444b"), IRON_HI, IRON_LO, 1.5, 0.95, np.clip(hammer * 0.42, -0.7, 0.7)))
    worn_edge(img, dist, 0.1, 1.0, rgb("#c9d0d8"), 153, Pd, 0.50)
    worn_edge(img, dist, 5.3, 6.3, rgb("#9aa2ac"), 154, Pd, 0.28, keep=0.25)
    img.alpha_composite(solid(band(dist, 6.4, 8.0), (0, 0, 0), 0.70))
    put(img, band(dist, 9.2, 10.0), "dark_iron", 0.3, 1.0, sh=0)
    pts = []
    k = 0
    while 12 + 16 * k < S_:
        x = 12 + 16 * k
        k += 1
        if ch + 14 < x < S_ - ch - 14:
            pts += [(x, 7.2), (x, S_ - 7.2), (7.2, x), (S_ - 7.2, x)]
    rivets(img, pts, 1.75)
    # forged gusset over each cut corner: wraps the edge, a spur pointing in, one large rivet and two small
    sp = new_l(C, C)
    dsp = D(sp)
    poly(dsp, [(2.6, 16.6), (16.6, 2.6), (36, 2.6), (36, 9.4), (27, 10.2), (20.5, 13.5), (13.5, 20.5), (10.2, 27),
               (9.4, 36), (2.6, 36)])
    poly(dsp, [(13.5, 20.5), (20.5, 13.5), (27.5, 27.5)])
    gdist = dist_in(sp)
    corner = new_rgba(C, C)
    corner.alpha_composite(shadow(sp, 1.4, (0.5, 1.1), 0.8))
    gh = hammered(px(64), 152, px(64) / 8.0)[:px(C), :px(C)]
    corner.alpha_composite(emboss(sp, rgb("#4a4e55"), IRON_HI, IRON_LO, 1.3, 1.05, np.clip(gh * 0.40, -0.7, 0.7)))
    worn_edge(corner, gdist, 0.1, 0.9, rgb("#d2d8e0"), 155, 0.0, 0.55, keep=0.5)
    rivets(corner, [(12.6, 12.6)], 2.7)
    rivets(corner, [(30.5, 6.2), (6.2, 30.5)], 1.5)
    four_corners(img, corner)
    save("forge_iron/plate", img, margin=[C, C, C, C], period=Pd, content=[36, 36, 36, 36], ground="grounds/iron", ground_inset=10)

    # hearth glow from below (drawn inside the plate at low alpha)
    W, H = px(256), px(128)
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float64)
    g = np.exp(-(((xs - W / 2) / (W * 0.24)) ** 2)) * np.clip((ys / H), 0, 1) ** 2.2
    arr = np.zeros((H, W, 4))
    arr[..., 0], arr[..., 1], arr[..., 2] = 0.95, 0.46, 0.14
    arr[..., 3] = g * 0.55
    save("forge_iron/hearth_glow", from_arr(arr))

    def bar_fill(w, h, top, bottom, seed, cap=13.0, hammer_amt=0.30, file_amt=0.06):
        """A forged bar: file marks along its length (the same along x, so the middle may stretch), the tone
        running top to bottom, hammer blows only at the two ends."""
        W_, H_ = px(w), px(h)
        t = np.linspace(0.0, 1.0, H_)[:, None, None]
        col = (np.array(top) / 255.0)[None, None, :] * (1 - t) + (np.array(bottom) / 255.0)[None, None, :] * t
        col = np.repeat(col, W_, axis=1)
        marks = rows_noise(H_, W_, seed, 0.7) * file_amt
        ham = hammered(px(64), seed + 1, px(64) / 8.0)
        ham = np.tile(ham, (H_ // ham.shape[0] + 1, W_ // ham.shape[1] + 1))[:H_, :W_]
        v = marks + np.clip(ham, -1.4, 1.4) * hammer_amt * cap_mask(W_, H_, cap)
        col = np.clip(col * (1.0 + v[..., None]), 0, 1)
        return from_arr(np.concatenate([col, np.ones((H_, W_, 1))], axis=2))

    def fbutton(name, top, bottom, rim, glow=None, press=False, rim_hi=None):
        w, h = 72, 40
        img = new_rgba(w, h)
        m = new_l(w, h)
        poly(D(m), chamfer_pts(3, 3, w - 3, h - 3, 5))
        dist = dist_in(m)
        if glow is not None:
            img.alpha_composite(solid(blur(m, 2.2), glow, 0.7))
        img.alpha_composite(shadow(m, 1.2, (0.0, 0.4 if press else 1.2), 0.75))
        img.alpha_composite(masked(bar_fill(w, h, top, bottom, 161, file_amt=0.03 if "primary" in name else 0.06), m))
        # the face is dished a little: shade gathers under the top-left rim, light on the lower right
        if press:
            edge_shade(img, dist, 7.0, 0.5)
        else:
            edge_shade(img, dist, 5.0, 0.32)
        put(img, band(dist, 0.0, 2.2), rim, 0.7, -1.0 if press else 1.1, sh=0)
        if rim_hi is not None and not press:
            worn_edge(img, dist, 0.1, 0.8, rim_hi, 162, 0.0, 0.45, keep=0.35)
        img.alpha_composite(solid(band(dist, 2.2, 3.0), (0, 0, 0), 0.5))
        rivets(img, [(9.0, h / 2), (w - 9.0, h / 2)], 1.55, "dark_iron" if rim == "dark_iron" else "steel", seat=0.5)
        save("forge_iron/" + name, img, margin=[14, 12, 14, 12], content=[18, 9, 18, 10])

    fbutton("button", rgb("#2d2f34"), rgb("#1f2125"), "iron", rim_hi=rgb("#c9d0d8"))
    fbutton("button_hover", rgb("#433a34"), rgb("#2e2925"), "iron", glow=EMBER, rim_hi=rgb("#ffd9a0"))
    fbutton("button_pressed", rgb("#17181b"), rgb("#1c1d20"), "iron", press=True)
    fbutton("button_disabled", rgb("#1f2023"), rgb("#1a1b1e"), "dark_iron")
    # the main bar has been in the fire: dull red at the top edge, brightest low down, never a flat orange
    fbutton("button_primary", rgb("#5a2410"), rgb("#8e3e16"), "iron", rim_hi=rgb("#ffd9a0"))
    fbutton("button_primary_hover", rgb("#6e2c12"), rgb("#a64a18"), "iron", glow=EMBER_HI, rim_hi=rgb("#fff0c8"))

    # a well cut into the plate: smoked slate, laid by the game as a ground tile so it never stretches
    C3, P3 = 20, 32
    S3 = 2 * C3 + P3
    m = new_l(S3, S3)
    poly(D(m), chamfer_pts(1, 1, S3 - 1, S3 - 1, 4))
    dist = dist_in(m)
    img = new_rgba(S3, S3)
    img.alpha_composite(ground_ring("grounds/slate", m, dist, 3, 2.0))
    edge_shade(img, dist, 7.0, 0.62, power=1.4)
    put(img, band(dist, 0.0, 1.3), "dark_iron", 0.4, -1.0, sh=0)
    save("forge_iron/recess", img, margin=[C3, C3, C3, C3], content=[14, 10, 14, 10], ground="grounds/slate", ground_inset=3)

    for nm, act in (("tab", False), ("tab_active", True)):
        w, h = 80, 36
        img = new_rgba(w, h)
        m = new_l(w, h)
        poly(D(m), [(2, h), (2, 9), (8, 3), (w - 8, 3), (w - 2, 9), (w - 2, h)])
        dist = dist_in(m)
        top, bottom = (rgb("#4a3324"), rgb("#33261d")) if act else (rgb("#25262a"), rgb("#1b1c1f"))
        img.alpha_composite(masked(bar_fill(w, h, top, bottom, 171, cap=11.0, hammer_amt=0.22), m))
        edge_shade(img, dist, 5.0, 0.30)
        put(img, band(dist, 0.0, 1.9), "iron" if act else "dark_iron", 0.6, 1.1, sh=0)
        if act:
            worn_edge(img, dist, 0.1, 0.8, rgb("#ffd9a0"), 172, 0.0, 0.4, keep=0.3)
            e = new_l(w, h)
            rect(D(e), 10, h - 3, w - 10, h - 1.2)
            img.alpha_composite(solid(blur(e, 1.2), EMBER, 0.9))
            img.alpha_composite(solid(e, EMBER_HI, 0.9))
        save("forge_iron/" + nm, img, margin=[12, 12, 12, 6], content=[16, 8, 16, 8])

    # card: a thin strapped panel for one of a set; the chosen one is strapped in brighter iron and lit by embers
    for nm, sel in (("card", False), ("card_selected", True)):
        S2 = 64
        m = new_l(S2, S2)
        poly(D(m), chamfer_pts(2, 2, S2 - 2, S2 - 2, 5))
        dist = dist_in(m)
        img = new_rgba(S2, S2)
        img.alpha_composite(shadow(m, 2.2 if sel else 1.4, (0.0, 1.0), 0.8, colour=(226, 116, 42) if sel else (0, 0, 0)))
        img.alpha_composite(solid(m, rgb("#231a17") if sel else rgb("#16171a"), 0.97))
        if sel:
            glow_in = np.clip(1.0 - dist / 9.0, 0, 1) ** 2 * 0.34 * (dist > 0)
            img.alpha_composite(solid(L(glow_in), EMBER, 1.0))
        else:
            edge_shade(img, dist, 6.0, 0.35)
        put(img, band(dist, 0.0, 2.6 if sel else 1.8), "iron" if sel else "dark_iron", 0.8, 1.15, sh=0)
        if sel:
            worn_edge(img, dist, 0.1, 0.8, rgb("#ffd9a0"), 173, 0.0, 0.5, keep=0.4)
            put(img, band(dist, 4.0, 4.6), "ember", 0.3, 0.9, sh=0)
        else:
            img.alpha_composite(solid(band(dist, 1.8, 2.6), (0, 0, 0), 0.45))
        rivets(img, [(7.5, 7.5), (S2 - 7.5, 7.5), (7.5, S2 - 7.5), (S2 - 7.5, S2 - 7.5)], 1.7 if sel else 1.3, seat=0.5)
        save("forge_iron/" + nm, img, **CARD)

    # text link: words over a drawn-iron hairline; pointed at, the line takes the ember
    for nm, kind, glow_a in (("link", "iron", 0.0), ("link_hover", "ember", 0.5)):
        LW, LH = 64, 28
        img = new_rgba(LW, LH)
        if glow_a > 0:
            img.alpha_composite(soft_wash(LW, LH, 20, 10, glow_a * 0.6, colour=(226, 116, 42)))
        put(img, taper_rule(LW, LH, LH - 5.2, 0.75, 4, LW - 4, 10), kind, 0.3, 1.2, sh=0.8, sh_blur=0.7, sh_off=(0.0, 0.6))
        save("forge_iron/" + nm, img, **LINK)


# --------------------------------------------------------------------------------- manuscript
def gen_manuscript():
    # page: vellum, ink double rule, painted vine bar with ivy leaves and gold bezants in the left margin
    LM, C, Pd = 60, 30, 64   # the vine side keeps a 60 du margin
    W, H = LM + Pd + C, 2 * C + Pd
    m = new_l(W, H)
    rect(D(m), 2, 2, W - 2, H - 2)
    dist = dist_in(m)
    img = new_rgba(W, H)
    img.alpha_composite(outer_shadow(m, 2.0, (0.4, 1.4), 0.75))
    img.alpha_composite(ground_ring("grounds/vellum", m, dist, 3, 2.0))
    edge_shade(img, dist, 13.0, 0.40, rgb("#6a4a20"))
    # thumbed edges: the stain is uneven, and repeats with the edge strip so it tiles
    grime = periodic(lambda p: tile_fbm(p, [(p / 4.0, 1.0), (p / 16.0, 0.6)], 241), Pd, px(W), px(H))
    img.alpha_composite(solid(L(np.clip(1.0 - dist / 8.0, 0, 1) ** 2 * np.clip(grime * 2.2 + 0.25, 0, 1) * 0.30 * (dist > 0)), rgb("#5a3c18"), 1.0))
    foxing(img, m, [(9.0, 8.0, 2.6, 0.20), (W - 8.0, H - 9.5, 2.2, 0.20), (W - 12.0, 7.0, 1.3, 0.16), (13.0, H - 6.5, 1.5, 0.16)])
    ink_rule(img, dist, 6.0, 6.7, SEPIA, 0.74, 242, Pd)
    ink_rule(img, dist, 8.2, 8.6, SEPIA, 0.52, 243, Pd)
    # vine bar: a painted lapis-and-vermilion bar with a gold edge; the ivy winds around it
    bar = new_l(W, H)
    rect(D(bar), 26, 0, 31, H)
    bar_cl = ImageChops.multiply(bar, inset(dist, 12.0))
    seg = np.zeros((px(H), px(W), 4))
    ys = np.mgrid[0:px(H), 0:px(W)][0] / DRAW
    blue = (np.mod(ys, 32.0) < 16.0)
    seg[..., 0] = np.where(blue, LAPIS[0], VERMILION[0]) / 255
    seg[..., 1] = np.where(blue, LAPIS[1], VERMILION[1]) / 255
    seg[..., 2] = np.where(blue, LAPIS[2], VERMILION[2]) / 255
    seg[..., 3] = 1
    img.alpha_composite(masked(from_arr(seg), bar_cl))
    gl = new_l(W, H)
    rect(D(gl), 25.2, 0, 26.2, H)
    rect(D(gl), 30.8, 0, 31.8, H)
    put(img, ImageChops.multiply(gl, inset(dist, 12.0)), "gilt", 0.3, 1.0, sh=0)
    pen = new_l(W, H)
    dpen = D(pen)
    y = 4.0
    while y < H:
        circle(dpen, 28.5, y, 0.7)
        y += 8.0
    img.alpha_composite(solid(ImageChops.multiply(pen, inset(dist, 12.0)), (255, 255, 255), 0.85))
    vine = new_l(W, H)
    dv = D(vine)
    stem = [(28.5 + 9.5 * math.sin((yy / 64.0) * 2 * math.pi), yy) for yy in np.arange(0, H + 1, 1.0)]
    line(dv, stem, 1.1)
    leaves = new_l(W, H)
    dl = D(leaves)
    bez = new_l(W, H)
    db = D(bez)
    for k in range(-1, 3):
        y0 = k * 64.0
        for (yy, side) in ((y0 + 16, 1), (y0 + 48, -1)):
            xx = 28.5 + 9.5 * math.sin((yy / 64.0) * 2 * math.pi)
            poly(dl, leaf(xx, yy, 10, 6.4, (0 if side > 0 else math.pi) - 0.5))
            poly(dl, leaf(xx, yy, 7.5, 5.0, (0 if side > 0 else math.pi) + 0.9))
        for (yy, bx) in ((y0 + 2, 43.5), (y0 + 34, 15.0)):
            circle(db, bx, yy, 2.1)
            line(dv, [(28.5, yy), (bx, yy)], 0.6)
    clip = inset(dist, 11.0)
    img.alpha_composite(solid(ImageChops.multiply(vine, clip), rgb("#2c3c16"), 0.95))
    put(img, ImageChops.multiply(leaves, clip), "ivy", 1.0, 0.9, sh=0.45, sh_blur=0.6)
    put(img, ImageChops.multiply(bez, clip), "gilt", 1.2, 1.0, sh=0.5, sh_blur=0.5)
    save("manuscript/page", img, margin=[LM, C, C, C], period=Pd, content=[66, 30, 34, 30], ground="grounds/vellum", ground_inset=3)

    # plain page (no vine): right-hand pages, cards
    C2, P2 = 24, 32
    S2 = 2 * C2 + P2
    m = new_l(S2, S2)
    rect(D(m), 2, 2, S2 - 2, S2 - 2)
    dist = dist_in(m)
    img = new_rgba(S2, S2)
    img.alpha_composite(outer_shadow(m, 1.6, (0.4, 1.2), 0.7))
    img.alpha_composite(ground_ring("grounds/vellum", m, dist, 3, 2.0))
    edge_shade(img, dist, 11.0, 0.40, rgb("#6a4a20"))
    foxing(img, m, [(8.5, 7.5, 2.4, 0.20), (S2 - 7.5, S2 - 9.0, 2.0, 0.20), (S2 - 11.0, 6.5, 1.2, 0.15)])
    ink_rule(img, dist, 5.0, 5.6, SEPIA, 0.68, 244)
    save("manuscript/leaf", img, margin=[C2, C2, C2, C2], content=[24, 20, 24, 20], ground="grounds/vellum", ground_inset=3)

    # book cover: plum leather, gilt-tooled line, iron corners
    C, Pd = 40, 32
    S_ = 2 * C + Pd
    m = new_l(S_, S_)
    D(m).rounded_rectangle([px(3), px(3), px(S_ - 3) - 1, px(S_ - 3) - 1], radius=px(6), fill=255)
    dist = dist_in(m)
    img = new_rgba(S_, S_)
    img.alpha_composite(outer_shadow(m, 2.6, (0.0, 1.8), 0.85))
    img.alpha_composite(ground_ring("grounds/plum_leather", m, dist, 10))
    edge_shade(img, dist, 16.0, 0.58)
    # scuffed board edges: the leather is rubbed pale where the book is handled
    worn_edge(img, dist, 0.2, 1.6, rgb("#8a6078"), 251, Pd, 0.40, keep=0.2)
    # gilt tooling: two fillets with a roll of dots between them, pressed in with a heated wheel
    put(img, band(dist, 5.4, 6.2), "gilt", 0.3, 1.0, sh=0)
    put(img, band(dist, 9.0, 9.4), "gilt", 0.2, 0.8, sh=0)
    roll = (gadroon(dist, 7.0, 8.2, 4.0) > 0.86).astype(np.float64) * to_arr(band(dist, 7.0, 8.2))
    put(img, L(wrap_blur(roll, 0.6, 0.6) * 1.6), "gilt", 0.25, 0.9, sh=0)
    cm = new_l(C, C)
    poly(D(cm), [(3, 3), (30, 3), (30, 8), (17, 17), (8, 30), (3, 30)])
    cm = ImageChops.multiply(cm, m.crop((0, 0, px(C), px(C))))
    corner = new_rgba(C, C)
    corner.alpha_composite(shadow(cm, 1.2, (0.4, 0.9), 0.7))
    gh = hammered(px(64), 181, px(64) / 8.0)[:px(C), :px(C)]
    corner.alpha_composite(emboss(cm, rgb("#4a4e55"), IRON_HI, IRON_LO, 1.3, 1.0, np.clip(gh * 0.38, -0.7, 0.7)))
    worn_edge(corner, dist_in(cm), 0.1, 0.9, rgb("#d2d8e0"), 182, 0.0, 0.5, keep=0.5)
    rivets(corner, [(9, 9), (24, 7), (7, 24)], 1.45)
    four_corners(img, corner)
    save("manuscript/cover", img, margin=[C, C, C, C], period=Pd, content=[20, 20, 20, 20], ground="grounds/plum_leather", ground_inset=10)

    # illuminated initial ground: quartered lapis and vermilion, white penwork, gold-leaf border
    S4 = 60
    img = new_rgba(S4, S4)
    m = new_l(S4, S4)
    rect(D(m), 3, 3, S4 - 3, S4 - 3)
    dist = dist_in(m)
    img.alpha_composite(shadow(m, 1.2, (0.3, 0.9), 0.6))
    q = np.zeros((px(S4), px(S4), 4))
    ys, xs = np.mgrid[0:px(S4), 0:px(S4)]
    blue = ((xs < px(S4 / 2)) ^ (ys < px(S4 / 2)))
    n = (white_noise(px(S4), px(S4), 191) - 0.5) * 0.08
    for i in range(3):
        q[..., i] = np.clip(np.where(blue, LAPIS[i], VERMILION[i]) / 255 + n, 0, 1)
    q[..., 3] = 1
    img.alpha_composite(masked(from_arr(q), m))
    pw = new_l(S4, S4)
    dpw = D(pw)
    for (cx, cy) in ((16.5, 16.5), (43.5, 16.5), (16.5, 43.5), (43.5, 43.5)):
        line(dpw, spiral(cx, cy, 7.0, 1.0, 0.0, 1.5, 40), 0.55)
        for a in range(4):
            circle(dpw, cx + 9.0 * math.cos(a * math.pi / 2 + math.pi / 4), cy + 9.0 * math.sin(a * math.pi / 2 + math.pi / 4), 0.7)
    img.alpha_composite(solid(pw, (255, 255, 255), 0.8))
    put(img, band(dist, 0.0, 3.0), "gilt", 0.9, 1.0, sh=0)
    save("manuscript/initial", img)

    def page_fill(w, h, colour, seed, amt=0.035):
        """Parchment for a part that stretches: tone runs top to bottom only."""
        W_, H_ = px(w), px(h)
        col = np.repeat(np.repeat((np.array(colour) / 255.0)[None, None, :], H_, axis=0), W_, axis=1)
        v = rows_noise(H_, W_, seed, 1.4) * amt
        return from_arr(np.concatenate([np.clip(col * (1 + v[..., None]), 0, 1), np.ones((H_, W_, 1))], axis=2))

    def mbutton(name, fill, rule, glow=None, press=False, gold=False):
        """A penned cartouche: a ruled box whose ink has bled a little, a pen flourish at each end. The main
        button is a vermilion panel with a gold-leaf rule and white penwork, as an illuminator would paint it."""
        w, h = 72, 40
        img = new_rgba(w, h)
        m = new_l(w, h)
        rect(D(m), 3, 3, w - 3, h - 3)
        dist = dist_in(m)
        if glow is not None:
            img.alpha_composite(solid(blur(m, 2.0), glow, 0.6))
        img.alpha_composite(shadow(m, 1.0, (0.2, 0.3 if press else 0.9), 0.55))
        img.alpha_composite(masked(page_fill(w, h, fill, 201), m))
        edge_shade(img, dist, 6.0, 0.30 if press else 0.16, rgb("#4a3010"))
        if gold:
            put(img, band(dist, 0.0, 1.3), "gilt", 0.4, 1.1, sh=0)
            img.alpha_composite(solid(band(dist, 2.4, 2.8), rule, 0.75))
        else:
            ink_rule(img, dist, 0.0, 1.0, rule, 0.92, 202)
            ink_rule(img, dist, 2.3, 2.7, rule, 0.62, 203)
        orn = new_l(w, h)
        d = D(orn)
        for sgn, ox in ((1, 8.6), (-1, w - 8.6)):
            poly(d, [(ox, h / 2 - 2.2), (ox + 1.7, h / 2), (ox, h / 2 + 2.2), (ox - 1.7, h / 2)])
            line(d, bezier((ox, h / 2 - 3.2), (ox + sgn * 3.4, h / 2 - 5.6), (ox + sgn * 1.0, h / 2 - 8.2), 10), 0.55)
            line(d, bezier((ox, h / 2 + 3.2), (ox + sgn * 3.4, h / 2 + 5.6), (ox + sgn * 1.0, h / 2 + 8.2), 10), 0.55)
            circle(d, ox + sgn * 1.0, h / 2 - 8.6, 0.65)
            circle(d, ox + sgn * 1.0, h / 2 + 8.6, 0.65)
        if gold:
            img.alpha_composite(solid(orn, (255, 250, 236), 0.9))
        else:
            img.alpha_composite(solid(blur(orn, 0.35), rule, 0.3))
            img.alpha_composite(solid(orn, rule, 0.85))
        save("manuscript/" + name, img, margin=[12, 12, 12, 12], content=[18, 9, 18, 10])

    mbutton("button", rgb("#dccfa8"), SEPIA)
    mbutton("button_hover", rgb("#f3e8c8"), VERMILION, glow=rgb("#e6bc66"))
    mbutton("button_pressed", rgb("#c8ba92"), SEPIA, press=True)
    mbutton("button_disabled", rgb("#cfc5a6"), rgb("#8a7c5c"))
    mbutton("button_primary", rgb("#b02f1c"), rgb("#f6d990"), gold=True)
    mbutton("button_primary_hover", rgb("#bf3722"), rgb("#fff4cc"), glow=rgb("#ffd88a"), gold=True)

    for nm, act in (("tab", False), ("tab_active", True)):
        w, h = 80, 36
        img = new_rgba(w, h)
        m = new_l(w, h)
        poly(D(m), [(2, h), (2, 7), (6, 3), (w - 6, 3), (w - 2, 7), (w - 2, h)])
        dist = dist_in(m)
        fill = rgb("#f0e4c2") if act else rgb("#cdbf98")
        img.alpha_composite(shadow(m, 1.0, (0.2, 0.6), 0.5))
        img.alpha_composite(masked(page_fill(w, h, fill, 211), m))
        edge_shade(img, dist, 6.0, 0.16 if act else 0.26, rgb("#4a3010"))
        ink_rule(img, dist, 0.0, 0.8, SEPIA, 0.82, 212)
        if act:
            e = new_l(w, h)
            rect(D(e), 2.8, 3.8, w - 2.8, 6.4)
            img.alpha_composite(solid(ImageChops.multiply(e, m), VERMILION, 0.95))
        save("manuscript/" + nm, img, margin=[12, 12, 12, 6], content=[16, 9, 16, 7])

    C3, P3 = 20, 32
    S3 = 2 * C3 + P3
    m = new_l(S3, S3)
    rect(D(m), 1, 1, S3 - 1, S3 - 1)
    dist = dist_in(m)
    img = new_rgba(S3, S3)
    img.alpha_composite(solid(m, rgb("#cdbf98"), 0.55))
    edge_shade(img, dist, 5.0, 0.30, rgb("#6a4a20"), power=1.0)
    ink_rule(img, dist, 0.0, 0.7, SEPIA, 0.62, 221)
    save("manuscript/recess", img, margin=[C3, C3, C3, C3], content=[14, 10, 14, 10])

    # card: a slip of cleaner parchment laid on the page; the chosen one is rubricated (a red rule inside the
    # ink one) with a gold bezant at each corner
    for nm, sel in (("card", False), ("card_selected", True)):
        S2 = 64
        m = new_l(S2, S2)
        rect(D(m), 2, 2, S2 - 2, S2 - 2)
        dist = dist_in(m)
        img = new_rgba(S2, S2)
        img.alpha_composite(shadow(m, 2.0 if sel else 1.2, (0.2, 0.9), 0.6 if sel else 0.5, colour=(150, 96, 30) if sel else (40, 26, 10)))
        img.alpha_composite(solid(m, rgb("#f6edd4") if sel else rgb("#eee2c2"), 0.97))
        edge_shade(img, dist, 7.0, 0.20, rgb("#6a4a20"))
        ink_rule(img, dist, 0.0, 0.8, SEPIA, 0.80, 222)
        if sel:
            ink_rule(img, dist, 2.4, 3.3, VERMILION, 0.92, 223)
            ink_rule(img, dist, 4.4, 4.7, SEPIA, 0.5, 224)
            bz = new_l(S2, S2)
            for (bx, by) in ((6.6, 6.6), (S2 - 6.6, 6.6), (6.6, S2 - 6.6), (S2 - 6.6, S2 - 6.6)):
                circle(D(bz), bx, by, 2.1)
            put(img, bz, "gilt", 1.2, 1.0, sh=0.5, sh_blur=0.5)
        else:
            ink_rule(img, dist, 2.6, 2.9, SEPIA, 0.45, 225)
        save("manuscript/" + nm, img, **CARD)

    # text link: a pen stroke under the words, pressed harder at the ends; pointed at, it is rubric red on a gold wash
    for nm, colour, glow_a in (("link", SEPIA, 0.0), ("link_hover", VERMILION, 0.5)):
        LW, LH = 64, 28
        img = new_rgba(LW, LH)
        if glow_a > 0:
            img.alpha_composite(soft_wash(LW, LH, 20, 10, glow_a * 0.55, colour=(230, 188, 102)))
        stroke = taper_rule(LW, LH, LH - 5.2, 0.62, 4, LW - 4, 9)
        dots = new_l(LW, LH)
        circle(D(dots), 5.2, LH - 5.2, 0.9)
        circle(D(dots), LW - 5.2, LH - 5.2, 0.9)
        img.alpha_composite(solid(blur(lmax(stroke, dots), 0.5), colour, 0.30))
        img.alpha_composite(solid(lmax(stroke, dots), colour, 0.9))
        save("manuscript/" + nm, img, **LINK)


# -------------------------------------------------------------------------------------- driver
# ----------------------------------------------------------------------------------- culture frames
def gen_culture():
    """Frames and small parts for the culture skins, as neutral relief (white metal, black shadow). The game
    tints each with the culture's metal colour and lays it over the culture's ground colour and material detail.
    Every frame is 96 du square: 32 du corners, 32 du edge period, so corners from different frames fit together
    (the goblin skin takes one corner from each)."""
    C, Pd = 32, 32
    S_ = 2 * C + Pd

    def base(rules):
        m = new_l(S_, S_)
        rect(D(m), 2, 2, S_ - 2, S_ - 2)
        dist = dist_in(m)
        img = new_rgba(S_, S_)
        img.alpha_composite(masked(shadow(m, 2.2, (0.0, 1.4), 0.7), ImageChops.invert(m)))
        # worn inner edge: the ground darkens toward the frame and never tiles
        edge = np.clip(1.0 - dist / 14.0, 0, 1) ** 2 * 0.42 * (dist > 0)
        img.alpha_composite(solid(Image.fromarray((edge * 255).astype(np.uint8), "L"), (0, 0, 0), 1.0))
        for (a0, a1, depth) in rules:
            put(img, band(dist, a0, a1), "tint", depth, 1.0, sh=0.5, sh_blur=0.6, sh_off=(0.2, 0.5))
        return img, dist

    def finish_frame(name, img, corner_mask, edge_mask=None, corner_depth=0.8):
        if edge_mask is not None:
            put(img, edge_mask, "tint", 0.6, 1.0, sh=0.6, sh_blur=0.5, sh_off=(0.2, 0.5))
        corner = new_rgba(C, C)
        put(corner, corner_mask, "tint", corner_depth, 1.1, sh=0.7, sh_blur=0.7)
        four_corners(img, corner)
        save("culture/frame_" + name, img, margin=[C, C, C, C], period=Pd, content=[30, 30, 30, 30])

    def edges(fn):
        """Mask for the four edge strips from fn(d, t, flip) drawn along the top edge (t = du along the edge);
        the other three are rotations."""
        top = new_l(S_, S_)
        fn(D(top))
        out = top
        for k in (1, 2, 3):
            out = lmax(out, top.rotate(90 * k))
        return out

    # anglo: double rule with brass scrollwork
    img, dist = base([(2.0, 4.4, 0.8), (7.0, 8.0, 0.4)])
    cm = new_l(C, C)
    scroll_corner(D(cm), 8.0, 8.0, 0.62)
    finish_frame("double_rule", img, cm)

    # norse: two interlaced strands in a channel, a ring knot in each corner
    img, dist = base([(2.0, 3.6, 0.6), (11.4, 12.4, 0.4)])

    def knot_edge(d):
        for ph in (0.0, math.pi):
            pts = [(x / 4.0, 7.5 + 2.4 * math.sin(2 * math.pi * (x / 4.0) / 16.0 + ph)) for x in range(C * 4 - 24, (C + Pd) * 4 + 25)]
            line(d, pts, 1.5)
    em = edges(knot_edge)
    cm = new_l(C, C)
    dcm = D(cm)
    ring(dcm, 13.0, 13.0, 7.0, 1.7)
    line(dcm, [(13, 3.5), (22.5, 13), (13, 22.5), (3.5, 13)], 1.6, closed=True)
    circle(dcm, 13.0, 13.0, 1.8)
    line(dcm, [(20, 7.5), (26, 7.5)], 1.5)
    line(dcm, [(7.5, 20), (7.5, 26)], 1.5)
    finish_frame("knotwork", img, cm, em)

    # latin: Greek key in a channel, a keyed square with a boss in each corner
    img, dist = base([(2.0, 3.4, 0.6), (11.6, 12.6, 0.4)])

    def key_edge(d):
        x = float(C)
        while x < C + Pd - 0.1:
            line(d, [(x, 10.0), (x, 5.2), (x + 6.0, 5.2), (x + 6.0, 8.0), (x + 3.0, 8.0)], 1.2)
            line(d, [(x, 10.0), (x + 8.0, 10.0)], 1.2)
            x += 8.0
    em = edges(key_edge)
    cm = new_l(C, C)
    dcm = D(cm)
    line(dcm, [(5, 5), (20, 5), (20, 20), (5, 20)], 1.5, closed=True)
    line(dcm, [(9, 9), (16, 9), (16, 16), (9, 16), (9, 12.5), (12.5, 12.5)], 1.3)
    line(dcm, [(20, 7.5), (30, 7.5)], 1.2)
    line(dcm, [(7.5, 20), (7.5, 30)], 1.2)
    finish_frame("meander", img, cm, em)

    # fey and wild: a fine rule with hand stitches, thorn sprigs in the corners
    img, dist = base([(3.0, 4.0, 0.4)])

    def stitch_edge(d):
        x = C + 2.0
        while x < C + Pd:
            line(d, [(x, 9.4), (x + 3.6, 6.6)], 1.1)
            x += 8.0
    em = edges(stitch_edge)
    cm = new_l(C, C)
    dcm = D(cm)
    line(dcm, bezier((5, 5), (14, 9), (27, 6.5), 14), 1.3)
    line(dcm, bezier((5, 5), (9, 14), (6.5, 27), 14), 1.3)
    for (lx, ly, ang) in ((13, 7.2, -0.9), (20, 7.4, 0.8), (7.2, 13, 2.5), (7.4, 20, 0.8)):
        poly(dcm, leaf(lx, ly, 6.0, 2.4, ang))
    poly(dcm, [(5, 5), (12.5, 10.5), (10.5, 12.5)])
    circle(dcm, 28.2, 6.6, 1.2)
    circle(dcm, 6.6, 28.2, 1.2)
    finish_frame("stitched", img, cm, em)

    # dark: a plain iron band with rivets, cut plates over the corners
    img, dist = base([(2.0, 6.0, 1.2), (8.2, 9.0, 0.3)])

    def rivet_edge(d):
        for x in (C + 8.0, C + 24.0):
            circle(d, x, 4.0, 1.25)
    em = edges(rivet_edge)
    cm = new_l(C, C)
    dcm = D(cm)
    poly(dcm, [(1.5, 1.5), (19, 1.5), (19, 6.5), (6.5, 6.5), (6.5, 19), (1.5, 19)])
    poly(dcm, [(6.5, 6.5), (13, 6.5), (6.5, 13)])
    finish_frame("iron", img, cm, em, corner_depth=1.1)
    rv = new_rgba(S_, S_)
    rm = new_l(S_, S_)
    for (cx, cy) in ((4.2, 4.2), (S_ - 4.2, 4.2), (4.2, S_ - 4.2), (S_ - 4.2, S_ - 4.2)):
        circle(D(rm), cx, cy, 1.5)
    put(rv, rm, "tint", 0.8, 1.0, sh=0.6, sh_blur=0.4, sh_off=(0.2, 0.4))
    IMAGES["culture/frame_iron"] = Image.alpha_composite(IMAGES["culture/frame_iron"], finish(rv))

    # small parts cut for every culture: a raised rim (buttons), a sunk well (lists, slots), a tab, a rule
    def part(name, w, h, mg, build, **meta):
        img = new_rgba(w, h)
        build(img, w, h)
        save("culture/" + name, img, margin=[mg, mg, mg, mg], **meta)

    def rim(img, w, h, press=False):
        m = new_l(w, h)
        poly(D(m), chamfer_pts(1.5, 1.5, w - 1.5, h - 1.5, 3.0))
        dist = dist_in(m)
        img.alpha_composite(masked(shadow(m, 1.4, (0.0, 0.3 if press else 1.0), 0.6), ImageChops.invert(m)))
        put(img, band(dist, 0.0, 1.5), "tint", 0.6, -1.0 if press else 1.0, sh=0)
        put(img, band(dist, 2.6, 3.1), "tint", 0.25, 0.8, sh=0)
        lit = np.clip(1.0 - dist / 6.0, 0, 1) * (dist > 3.2) * (0.22 if press else 0.0)
        img.alpha_composite(solid(Image.fromarray((lit * 255).astype(np.uint8), "L"), (0, 0, 0), 1.0))

    part("button_rim", 48, 24, 8, lambda i, w, h: rim(i, w, h), content=[14, 6, 14, 7])
    part("button_rim_pressed", 48, 24, 8, lambda i, w, h: rim(i, w, h, True), content=[14, 7, 14, 6])

    def well(img, w, h):
        m = new_l(w, h)
        rect(D(m), 1, 1, w - 1, h - 1)
        dist = dist_in(m)
        sh_arr = np.clip(1.0 - dist / 7.0, 0, 1) ** 1.6 * 0.6 * (dist > 0)
        img.alpha_composite(solid(m, (0, 0, 0), 0.20))
        img.alpha_composite(solid(Image.fromarray((sh_arr * 255).astype(np.uint8), "L"), (0, 0, 0), 1.0))
        put(img, band(dist, 0.0, 1.0), "tint", 0.3, -0.9, sh=0)
    part("recess", 48, 48, 10, well, content=[10, 8, 10, 8])

    def tab(img, w, h, active=False):
        m = new_l(w, h)
        poly(D(m), [(1.5, h), (1.5, 6), (6, 1.5), (w - 6, 1.5), (w - 1.5, 6), (w - 1.5, h)])
        dist = dist_in(m)
        if not active:
            img.alpha_composite(solid(m, (0, 0, 0), 0.28))
        put(img, lsub(band(dist, 0.0, 1.4), Image.fromarray((np.tile((np.arange(px(h)) > px(h - 1.6))[:, None], (1, px(w))) * 255).astype(np.uint8), "L")),
            "tint", 0.5, 1.0, sh=0)
        if active:
            um = new_l(w, h)
            rect(D(um), 8, 3.4, w - 8, 4.6)
            put(img, um, "tint", 0.3, 1.0, sh=0)
    part("tab", 48, 26, 10, lambda i, w, h: tab(i, w, h), content=[14, 6, 14, 4])
    part("tab_active", 48, 26, 10, lambda i, w, h: tab(i, w, h, True), content=[14, 6, 14, 4])

    def rule(img, w, h):
        m = new_l(w, h)
        d = D(m)
        rect(d, 10, 2.6, w - 10, 3.4)
        poly(d, [(w / 2 - 3.2, 3), (w / 2, 0.6), (w / 2 + 3.2, 3), (w / 2, 5.4)])
        circle(d, 7, 3, 1.1)
        circle(d, w - 7, 3, 1.1)
        put(img, m, "tint", 0.3, 1.0, sh=0.5, sh_blur=0.4, sh_off=(0.1, 0.4))
    img = new_rgba(96, 6)
    rule(img, 96, 6)
    save("culture/rule", img, margin=[40, 0, 40, 0])

    def bar(img, w, h, fill=False):
        m = new_l(w, h)
        rect(D(m), 1, 1, w - 1, h - 1)
        dist = dist_in(m)
        if fill:
            put(img, inset(dist, 1.4), "tint", 1.2, 0.7, sh=0)
        else:
            img.alpha_composite(solid(m, (0, 0, 0), 0.5))
            put(img, band(dist, 0.0, 1.0), "tint", 0.3, -0.9, sh=0)
    part("bar_track", 32, 12, 4, lambda i, w, h: bar(i, w, h))
    part("bar_fill", 32, 12, 4, lambda i, w, h: bar(i, w, h, True))


def build_all():
    ASSETS.clear()
    IMAGES.clear()
    IMAGES_DRAW.clear()
    orig_save = globals()["save"]

    def save_keep(name, img, already_out=False, **meta):
        if name.startswith("grounds/"):
            IMAGES_DRAW[name] = img
        orig_save(name, img, already_out, **meta)

    globals()["save"] = save_keep
    try:
        gen_grounds()
        gen_hud_iron()
        gen_menu_gilt()
        gen_forge_iron()
        gen_manuscript()
        gen_culture()
    finally:
        globals()["save"] = orig_save


def png_bytes(img: Image.Image) -> bytes:
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=True)
    return buf.getvalue()


def _same_pixels(on_disk: bytes, fresh: bytes) -> bool:
    """True when two PNG files decode to the same size, mode and pixels.

    The check compares pixels, not file bytes: zlib and Pillow versions compress the same pixels to different
    bytes, so a byte compare reported 103 of 123 textures as changed on a PC whose textures were pixel-identical
    to the ones generated in the cloud."""
    if on_disk == fresh:
        return True
    import io
    try:
        a = Image.open(io.BytesIO(on_disk))
        b = Image.open(io.BytesIO(fresh))
        a.load()
        b.load()
    except Exception:
        return False
    return a.size == b.size and a.mode == b.mode and a.tobytes() == b.tobytes()


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true", help="fail if a checked-in PNG or ui_art.json differs")
    ap.add_argument("--out", default=OUT_DIR)
    a = ap.parse_args(argv)
    build_all()
    meta = json.dumps({"px_per_du": OUT, "assets": dict(sorted(ASSETS.items()))}, indent=1, sort_keys=True) + "\n"
    bad = 0
    for name, img in sorted(IMAGES.items()):
        path = os.path.join(a.out, name + ".png")
        data = png_bytes(img)
        if a.check:
            if not os.path.exists(path) or not _same_pixels(open(path, "rb").read(), data):
                print("DIFFERS: " + name)
                bad += 1
        else:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
    jpath = os.path.join(a.out, "ui_art.json")
    if a.check:
        if not os.path.exists(jpath) or open(jpath, encoding="utf-8").read() != meta:
            print("DIFFERS: ui_art.json")
            bad += 1
        print("ui_art: %d textures, %d differ" % (len(IMAGES), bad))
        return 1 if bad else 0
    with open(jpath, "w", encoding="utf-8", newline="\n") as f:
        f.write(meta)
    print("ui_art: wrote %d textures to %s" % (len(IMAGES), a.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
