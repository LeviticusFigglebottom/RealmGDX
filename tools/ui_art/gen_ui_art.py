#!/usr/bin/env python3
"""Generates the RealmGDX UI texture art (docs/UI_GODOT_AUDIT_SPEC.md 2.3 and 2.4).

    python -I -B tools/ui_art/gen_ui_art.py            # writes game/ui/textures/** and ui_art.json
    python -I -B tools/ui_art/gen_ui_art.py --check    # regenerates in memory, fails if a PNG differs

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
from PIL import Image, ImageChops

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


# ------------------------------------------------------------------------------------- grounds
TILE = 256  # du


def gen_grounds():
    n = px(TILE)
    # oxblood velvet: fine vertical nap, soft large mottle
    v = tile_fbm(n, [(8, 1.0), (32, 0.7), (128, 0.5)], 11, (1.0, 2.0)) * 1.6 + (white_noise(n, n, 12) - 0.5) * 0.35
    save("grounds/velvet", ground_rgba(TILE, VELVET, v, 0.34), tile=True)
    # hammered iron
    v = tile_fbm(n, [(16, 1.0), (64, 0.8), (4, 0.5)], 21) * 1.7 + (white_noise(n, n, 22) - 0.5) * 0.25
    save("grounds/iron", ground_rgba(TILE, rgb("#1d1f23"), v, 0.42), tile=True)
    # vellum page: long fibres along x, flecks
    v = tile_fbm(n, [(8, 1.0), (32, 0.6), (128, 0.5)], 31, (4.0, 1.0)) * 1.5 + (white_noise(n, n, 32) - 0.5) * 0.18
    save("grounds/vellum", ground_rgba(TILE, VELLUM, v, 0.085), tile=True)
    # plum leather: pebble
    v = tile_fbm(n, [(8, 1.0), (16, 0.8), (64, 0.5)], 41) * 1.8
    save("grounds/plum_leather", ground_rgba(TILE, PLUM, v, 0.30), tile=True)
    # smoked slate (crafting recess, arrival slate)
    v = tile_fbm(n, [(4, 0.8), (32, 0.8), (128, 0.6)], 51) * 1.6 + (white_noise(n, n, 52) - 0.5) * 0.3
    save("grounds/slate", ground_rgba(TILE, rgb("#23272a"), v, 0.30), tile=True)

    # culture-material detail overlays: grey + alpha, drawn over the skin's flat ground colour
    def overlay(name, field, gain):
        f = np.clip(field * gain, -1, 1)
        lum = np.where(f > 0, 1.0, 0.0)
        alpha = np.round(np.abs(f) * 48) / 48.0
        k = DRAW // OUT
        la = np.stack([lum, alpha], axis=2).reshape(n // k, k, n // k, k, 2)
        a_out = la[..., 1].mean(axis=(1, 3))
        l_out = np.where((la[..., 0] * la[..., 1]).sum(axis=(1, 3)) * 2 > la[..., 1].sum(axis=(1, 3)), 1.0, 0.0)
        img = Image.merge("LA", (Image.fromarray((l_out * 255).astype(np.uint8)), Image.fromarray((a_out * 255).astype(np.uint8))))
        save("detail/" + name, img, already_out=True, tile=True)

    ys, xs = np.mgrid[0:n, 0:n].astype(np.float64)
    overlay("vellum", tile_fbm(n, [(8, 1.0), (32, 0.6), (128, 0.5)], 61, (4.0, 1.0)) * 1.4 + (white_noise(n, n, 62) - 0.5) * 0.25, 0.42)
    overlay("leather", tile_fbm(n, [(8, 1.0), (16, 0.8), (64, 0.5)], 63) * 1.8, 0.55)
    boards = np.abs(np.mod(ys / px(48.0), 1.0) - 0.5) > 0.485
    overlay("plank", tile_fbm(n, [(8, 1.0), (32, 0.8)], 65, (8.0, 1.0)) * 1.5 - boards * 1.3, 0.5)
    overlay("slate", tile_fbm(n, [(4, 0.8), (32, 0.8), (128, 0.6)], 67) * 1.5 + (white_noise(n, n, 68) - 0.5) * 0.4, 0.5)
    overlay("plaster", tile_fbm(n, [(32, 1.0), (64, 0.7)], 69, (2.0, 1.0)) * 1.3, 0.30)
    weave = (np.sin(xs * 2 * math.pi / px(3.2)) * np.sin(ys * 2 * math.pi / px(3.2))) * 0.35
    overlay("weave", weave + tile_fbm(n, [(16, 1.0), (128, 0.6)], 71, (8.0, 1.0)) * 0.9, 0.5)
    overlay("stone", tile_fbm(n, [(8, 1.0), (16, 0.7), (64, 0.6)], 73) * 1.6 + (white_noise(n, n, 74) - 0.5) * 0.3, 0.5)
    rules = (np.abs(np.mod(ys / px(32.0), 1.0) - 0.5) > 0.49) * 1.0
    overlay("ledger", tile_fbm(n, [(8, 1.0), (32, 0.6)], 75, (4.0, 1.0)) * 1.2 - rules * 0.9, 0.42)


# ----------------------------------------------------------------------------------- hud_iron
def soft_wash(w, h, mx, my, alpha, colour=(8, 6, 5)):
    """A dark wash that fades to nothing over mx/my du on every side."""
    W, H = px(w), px(h)
    xs = np.arange(W) / DRAW
    ys = np.arange(H) / DRAW
    fx = np.clip(np.minimum(xs, w - xs) / mx, 0, 1)
    fy = np.clip(np.minimum(ys, h - ys) / my, 0, 1)
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)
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

    # crosshair: four ticks and a dot, pale with a dark rim so it reads on sky and snow
    img = new_rgba(28, 28)
    m = new_l(28, 28)
    d = D(m)
    for a in range(4):
        ang = a * math.pi / 2
        x0, y0 = 14 + math.cos(ang) * 5.0, 14 + math.sin(ang) * 5.0
        x1, y1 = 14 + math.cos(ang) * 10.5, 14 + math.sin(ang) * 10.5
        line(d, [(x0, y0), (x1, y1)], 1.5)
    circle(d, 14, 14, 1.1)
    edge = blur(m, 0.9).point(lambda v: min(255, v * 4))
    img.alpha_composite(solid(edge, (6, 5, 4), 0.85))
    img.alpha_composite(solid(m, CREAM, 0.96))
    save("hud_iron/crosshair", img)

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

    # arrival digest: a chalk slate in an oak frame (belongs to the place, not the HUD metal)
    C, Pd = 24, 48
    S_ = 2 * C + Pd
    img = new_rgba(S_, S_)
    m = new_l(S_, S_)
    rect(D(m), 2, 2, S_ - 2, S_ - 2)
    dist = dist_in(m)
    img.alpha_composite(shadow(m, 2.0, (0.5, 1.5), 0.7))
    img.alpha_composite(masked(tile_to(finish_keep(IMAGES_DRAW["grounds/slate"]), m.width, m.height), m))
    frame = band(dist, 0.0, 7.0)
    wood_n = tile_fbm(px(S_), [(px(1.0), 1.0), (px(4.0), 0.8)], 81, (6.0, 1.0))
    oak_img = emboss(frame, OAK, OAK_HI, OAK_LO, 1.4, 1.0, wood_n * 0.9)
    img.alpha_composite(oak_img)
    img.alpha_composite(solid(band(dist, 7.0, 9.5), (0, 0, 0), 0.45))
    for (rx, ry) in [(5.5, 5.5), (S_ - 5.5, 5.5), (5.5, S_ - 5.5), (S_ - 5.5, S_ - 5.5)]:
        r = new_l(S_, S_)
        circle(D(r), rx, ry, 1.4)
        put(img, r, "iron", 0.6, 1.0, sh=0.5)
    save("hud_iron/slate", img, margin=[C, C, C, C], content=[22, 18, 22, 18])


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


def gilt_frame(size_w, size_h, shape_pts, pearl_pitch=6.0, velvet=True, pearl_fn=None):
    """A carved gilt frame on velvet for any outline: outer band, pearl line, inner rule."""
    img = new_rgba(size_w, size_h)
    m = new_l(size_w, size_h)
    poly(D(m), shape_pts)
    dist = dist_in(m)
    img.alpha_composite(shadow(m, 2.4, (0.0, 1.6), 0.8))
    if velvet:
        img.alpha_composite(masked(tile_to(IMAGES_DRAW["grounds/velvet"], m.width, m.height), m))
        img.alpha_composite(solid(band(dist, 0.0, 26.0), (0, 0, 0), 0.0))
        # the velvet darkens toward the frame (worn edge shadow; never tiles)
        sh_arr = np.clip(1.0 - dist / 20.0, 0, 1) ** 2 * 0.55 * (dist > 0)
        img.alpha_composite(solid(Image.fromarray((sh_arr * 255).astype(np.uint8), "L"), (0, 0, 0), 1.0))
    put(img, band(dist, 0.0, 5.0), "gilt", 1.4, 1.0, sh=0)
    img.alpha_composite(solid(band(dist, 5.0, 10.4), rgb("#120304"), 0.9))
    put(img, band(dist, 10.4, 12.0), "gilt", 0.5, 1.1, sh=0)
    # pearls ride the groove between the two bands
    pm = new_l(size_w, size_h)
    dpm = D(pm)
    if pearl_fn is not None:
        for (cx, cy) in pearl_fn():
            circle(dpm, cx, cy, 1.55)
    put(img, pm, "pearl", 1.0, 0.9, sh=0.6, sh_blur=0.5, sh_off=(0.2, 0.5))
    return img, dist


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

    img, dist = gilt_frame(S_, S_, chamfer_pts(3, 3, S_ - 3, S_ - 3, ch), pearl_fn=pearls)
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

    img, dist = gilt_frame(W, H, shape, pearl_fn=arch_pearls)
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
    scroll_corner(dcm, 15, H - 100, 0.9)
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

    # carved plaques (buttons)
    def plaque(name, fill, kind, glow=None, press=False):
        w, h = 72, 40
        img = new_rgba(w, h)
        m = new_l(w, h)
        poly(D(m), chamfer_pts(3, 3, w - 3, h - 3, 6))
        dist = dist_in(m)
        if glow is not None:
            img.alpha_composite(solid(blur(m, 2.2), glow, 0.75))
        img.alpha_composite(shadow(m, 1.2, (0.0, 0.4 if press else 1.2), 0.75))
        n = tile_fbm(px(128), [(8, 1.0), (32, 0.7)], 111)[:px(h), :px(w)]
        img.alpha_composite(masked(from_arr(np.concatenate([np.clip(np.array(fill) / 255.0 * (1 + n[..., None] * 0.5), 0, 1), np.ones((px(h), px(w), 1))], axis=2)), m))
        # carved bevel: light from above, shade below
        bev = np.clip(1.0 - dist / 5.0, 0, 1) * (dist > 0)
        H_ = px(h)
        grad = np.linspace(-1, 1, H_)[:, None] * np.ones((1, px(w)))
        if press:
            grad = -grad
        img.alpha_composite(solid(Image.fromarray((np.clip(-grad, 0, 1) * bev * 110).astype(np.uint8), "L"), (255, 240, 210), 1.0))
        img.alpha_composite(solid(Image.fromarray((np.clip(grad, 0, 1) * bev * 190).astype(np.uint8), "L"), (0, 0, 0), 1.0))
        put(img, band(dist, 0.0, 1.6), kind, 0.5, 1.1, sh=0)
        put(img, band(dist, 3.0, 3.5), kind, 0.3, 0.8, sh=0)
        save("menu_gilt/" + name, img, margin=[14, 12, 14, 12], content=[18, 9, 18, 10])

    plaque("plaque", rgb("#2c1210"), "gilt")
    plaque("plaque_hover", rgb("#472018"), "gilt", glow=rgb("#e6bc66"))
    plaque("plaque_pressed", rgb("#1c0a09"), "gilt", press=True)
    plaque("plaque_disabled", rgb("#1c1412"), "dark_iron")
    plaque("plaque_primary", rgb("#7e1a1c"), "gilt")
    plaque("plaque_primary_hover", rgb("#a02424"), "gilt", glow=rgb("#ffd88a"))

    # cloth pennants (tabs) with a swallow tail
    def pennant(name, kind, long_, edge):
        w = 96
        h = 46 if long_ else 38
        img = new_rgba(w, 46)
        m = new_l(w, 46)
        poly(D(m), [(3, 0), (w - 3, 0), (w - 3, h - 2), (w / 2, h - 9), (3, h - 2)])
        dist = dist_in(m)
        img.alpha_composite(shadow(m, 1.4, (0.4, 1.2), 0.65))
        fold = tile_fbm(px(128), [(16, 1.0), (4, 0.5)], 121, (1.0, 8.0))[:px(46), :px(w)]
        img.alpha_composite(metal_cloth(m, kind, fold))
        if edge:
            put(img, band(dist, 1.6, 2.6), "gilt", 0.4, 1.0, sh=0)
        st = new_l(w, 46)
        for x in range(8, w - 6, 5):
            line(D(st), [(x, 3.2), (x + 2.4, 3.2)], 0.6)
        img.alpha_composite(solid(st, CREAM, 0.55))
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
    D(m).rounded_rectangle([px(1), px(3.5), px(47) - 1, px(8.5) - 1], radius=px(2.5), fill=255)
    dist = dist_in(m)
    img.alpha_composite(solid(m, rgb("#0c0203"), 0.95))
    put(img, band(dist, 0.0, 1.0), "gilt", 0.4, 1.1, sh=0)
    save("menu_gilt/slider_groove", img, margin=[6, 0, 6, 0])
    img = new_rgba(48, 12)
    m2 = new_l(48, 12)
    D(m2).rounded_rectangle([px(1.6), px(4.3), px(46.4) - 1, px(7.7) - 1], radius=px(1.7), fill=255)
    put(img, m2, "gilt", 0.8, 0.9, sh=0)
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
    fold = tile_fbm(px(128), [(16, 1.0), (4, 0.5)], 131, (8.0, 1.0))[:px(h), :px(w)]
    img.alpha_composite(shadow(tails, 1.2, (0, 1.0), 0.6))
    img.alpha_composite(metal_cloth(tails, "red_cloth", fold, dark=0.6))
    m = new_l(w, h)
    rect(D(m), 14, 3, w - 14, 29)
    img.alpha_composite(shadow(m, 1.4, (0, 1.2), 0.7))
    img.alpha_composite(metal_cloth(m, "red_cloth", fold))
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
    img.alpha_composite(shadow(m, 1.6, (0.4, 1.2), 0.7))
    img.alpha_composite(masked(tile_to(IMAGES_DRAW["grounds/vellum"], m.width, m.height), m))
    edge = np.clip(1.0 - dist / 9.0, 0, 1) ** 2 * 0.42 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((edge * 255).astype(np.uint8), "L"), rgb("#6a4a20"), 1.0))
    img.alpha_composite(solid(band(dist, 4.0, 4.5), SEPIA, 0.55))
    save("menu_gilt/leaf", img, margin=[C3, C3, C3, C3], content=[20, 16, 20, 16], ground="grounds/vellum", ground_inset=10)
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


def metal_cloth(mask, kind, fold, dark=1.0):
    cols = {"red_cloth": CLOTH_RED, "blue_cloth": CLOTH_BLUE, "green_cloth": CLOTH_GREEN}[kind]
    b = np.array(cols, dtype=np.float64) / 255.0 * dark
    col = np.clip(b[None, None, :] * (1 + fold[..., None] * 0.7), 0, 1)
    m = to_arr(mask)
    thread = (white_noise(mask.width, mask.height, 141) - 0.5) * 0.10
    col = np.clip(col + thread[..., None], 0, 1)
    return from_arr(np.concatenate([col, m[..., None]], axis=2))


# --------------------------------------------------------------------------------- forge_iron
def gen_forge_iron():
    C, Pd, ch = 44, 32, 12
    S_ = 2 * C + Pd
    m = new_l(S_, S_)
    # cut corners with iron spurs
    poly(D(m), chamfer_pts(4, 4, S_ - 4, S_ - 4, ch))
    dist = dist_in(m)
    img = new_rgba(S_, S_)
    img.alpha_composite(shadow(m, 2.6, (0.0, 1.8), 0.85))
    img.alpha_composite(masked(tile_to(IMAGES_DRAW["grounds/iron"], m.width, m.height), m))
    edge = np.clip(1.0 - dist / 16.0, 0, 1) ** 2 * 0.5 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((edge * 255).astype(np.uint8), "L"), (0, 0, 0), 1.0))
    put(img, band(dist, 0.0, 6.0), "iron", 1.6, 0.9, sh=0, seed=151)
    img.alpha_composite(solid(band(dist, 6.0, 7.4), (0, 0, 0), 0.6))
    put(img, band(dist, 9.0, 9.8), "dark_iron", 0.3, 1.0, sh=0)
    rv = new_l(S_, S_)
    drv = D(rv)
    k = 0
    while 12 + 16 * k < S_:
        x = 12 + 16 * k
        k += 1
        if ch + 6 < x < S_ - ch - 6:
            for (cx, cy) in ((x, 7), (x, S_ - 7), (7, x), (S_ - 7, x)):
                circle(drv, cx, cy, 1.7)
    put(img, rv, "steel", 1.0, 1.0, sh=0.7, sh_blur=0.5, sh_off=(0.3, 0.6))
    sp = new_l(C, C)
    dsp = D(sp)
    poly(dsp, [(1, 20), (10, 10), (20, 1), (15, 12), (26, 16), (14, 17), (12, 15), (16, 26), (12, 15)])
    poly(dsp, [(1, 20), (20, 1), (17, 14), (14, 17)])
    corner = new_rgba(C, C)
    put(corner, sp, "iron", 1.2, 1.1, sh=0.8, seed=152)
    r2 = new_l(C, C)
    circle(D(r2), 13, 13, 2.2)
    put(corner, r2, "steel", 1.2, 1.0, sh=0.6)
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

    def fbutton(name, fill, rim, glow=None, press=False):
        w, h = 72, 40
        img = new_rgba(w, h)
        m = new_l(w, h)
        poly(D(m), chamfer_pts(3, 3, w - 3, h - 3, 5))
        dist = dist_in(m)
        if glow is not None:
            img.alpha_composite(solid(blur(m, 2.2), glow, 0.7))
        img.alpha_composite(shadow(m, 1.2, (0.0, 0.4 if press else 1.2), 0.75))
        n = tile_fbm(px(128), [(8, 1.0), (32, 0.7), (4, 0.5)], 161)[:px(h), :px(w)]
        img.alpha_composite(masked(from_arr(np.concatenate([np.clip(np.array(fill) / 255.0 * (1 + n[..., None] * 0.6), 0, 1), np.ones((px(h), px(w), 1))], axis=2)), m))
        put(img, band(dist, 0.0, 2.0), rim, 0.6, 1.1, sh=0)
        rv = new_l(w, h)
        for (cx, cy) in ((8, 8), (w - 8, 8), (8, h - 8), (w - 8, h - 8)):
            circle(D(rv), cx, cy, 1.2)
        put(img, rv, "steel", 0.6, 1.0, sh=0.5, sh_blur=0.4)
        save("forge_iron/" + name, img, margin=[14, 12, 14, 12], content=[18, 9, 18, 10])

    fbutton("button", rgb("#26282c"), "iron")
    fbutton("button_hover", rgb("#3a3430"), "iron", glow=EMBER)
    fbutton("button_pressed", rgb("#18191c"), "iron", press=True)
    fbutton("button_disabled", rgb("#1c1d20"), "dark_iron")
    fbutton("button_primary", rgb("#7a3410"), "iron")
    fbutton("button_primary_hover", rgb("#a04a16"), "iron", glow=EMBER_HI)

    C3, P3 = 20, 32
    S3 = 2 * C3 + P3
    m = new_l(S3, S3)
    poly(D(m), chamfer_pts(1, 1, S3 - 1, S3 - 1, 4))
    dist = dist_in(m)
    img = new_rgba(S3, S3)
    img.alpha_composite(masked(tile_to(IMAGES_DRAW["grounds/slate"], m.width, m.height), m))
    inner = np.clip(1.0 - dist / 6.0, 0, 1) * 0.6 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((inner * 255).astype(np.uint8), "L"), (0, 0, 0), 1.0))
    put(img, band(dist, 0.0, 1.2), "dark_iron", 0.4, 1.0, sh=0)
    save("forge_iron/recess", img, margin=[C3, C3, C3, C3], content=[14, 10, 14, 10])

    for nm, act in (("tab", False), ("tab_active", True)):
        w, h = 80, 36
        img = new_rgba(w, h)
        m = new_l(w, h)
        poly(D(m), [(2, h), (2, 9), (8, 3), (w - 8, 3), (w - 2, 9), (w - 2, h)])
        dist = dist_in(m)
        n = tile_fbm(px(128), [(8, 1.0), (32, 0.7)], 171)[:px(h), :px(w)]
        fill = rgb("#3a2a20") if act else rgb("#1f2023")
        img.alpha_composite(masked(from_arr(np.concatenate([np.clip(np.array(fill) / 255.0 * (1 + n[..., None] * 0.6), 0, 1), np.ones((px(h), px(w), 1))], axis=2)), m))
        put(img, band(dist, 0.0, 1.8), "iron" if act else "dark_iron", 0.5, 1.1, sh=0)
        if act:
            e = new_l(w, h)
            rect(D(e), 10, h - 3, w - 10, h - 1.2)
            img.alpha_composite(solid(blur(e, 1.2), EMBER, 0.9))
            img.alpha_composite(solid(e, EMBER_HI, 0.9))
        save("forge_iron/" + nm, img, margin=[12, 12, 12, 6], content=[16, 8, 16, 8])


# --------------------------------------------------------------------------------- manuscript
def gen_manuscript():
    # page: vellum, ink double rule, painted vine bar with ivy leaves and gold bezants in the left margin
    L, C, Pd = 60, 30, 64
    W, H = L + Pd + C, 2 * C + Pd
    m = new_l(W, H)
    rect(D(m), 2, 2, W - 2, H - 2)
    dist = dist_in(m)
    img = new_rgba(W, H)
    img.alpha_composite(shadow(m, 2.0, (0.4, 1.4), 0.75))
    img.alpha_composite(masked(tile_to(IMAGES_DRAW["grounds/vellum"], m.width, m.height), m))
    edge = np.clip(1.0 - dist / 12.0, 0, 1) ** 2 * 0.40 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((edge * 255).astype(np.uint8), "L"), rgb("#6a4a20"), 1.0))
    img.alpha_composite(solid(band(dist, 6.0, 6.7), SEPIA, 0.7))
    img.alpha_composite(solid(band(dist, 8.2, 8.6), SEPIA, 0.5))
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
    save("manuscript/page", img, margin=[L, C, C, C], period=Pd, content=[66, 30, 34, 30], ground="grounds/vellum", ground_inset=12)

    # plain page (no vine): right-hand pages, cards
    C2, P2 = 24, 32
    S2 = 2 * C2 + P2
    m = new_l(S2, S2)
    rect(D(m), 2, 2, S2 - 2, S2 - 2)
    dist = dist_in(m)
    img = new_rgba(S2, S2)
    img.alpha_composite(shadow(m, 1.6, (0.4, 1.2), 0.7))
    img.alpha_composite(masked(tile_to(IMAGES_DRAW["grounds/vellum"], m.width, m.height), m))
    edge = np.clip(1.0 - dist / 10.0, 0, 1) ** 2 * 0.40 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((edge * 255).astype(np.uint8), "L"), rgb("#6a4a20"), 1.0))
    img.alpha_composite(solid(band(dist, 5.0, 5.6), SEPIA, 0.65))
    save("manuscript/leaf", img, margin=[C2, C2, C2, C2], content=[24, 20, 24, 20], ground="grounds/vellum", ground_inset=10)

    # book cover: plum leather, gilt-tooled line, iron corners
    C, Pd = 40, 32
    S_ = 2 * C + Pd
    m = new_l(S_, S_)
    D(m).rounded_rectangle([px(3), px(3), px(S_ - 3) - 1, px(S_ - 3) - 1], radius=px(6), fill=255)
    dist = dist_in(m)
    img = new_rgba(S_, S_)
    img.alpha_composite(shadow(m, 2.6, (0.0, 1.8), 0.85))
    img.alpha_composite(masked(tile_to(IMAGES_DRAW["grounds/plum_leather"], m.width, m.height), m))
    edge = np.clip(1.0 - dist / 14.0, 0, 1) ** 2 * 0.55 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((edge * 255).astype(np.uint8), "L"), (0, 0, 0), 1.0))
    put(img, band(dist, 6.0, 6.9), "gilt", 0.3, 1.0, sh=0)
    put(img, band(dist, 8.2, 8.6), "gilt", 0.2, 0.8, sh=0)
    cm = new_l(C, C)
    poly(D(cm), [(3, 3), (30, 3), (30, 8), (17, 17), (8, 30), (3, 30)])
    cm = ImageChops.multiply(cm, m.crop((0, 0, px(C), px(C))))
    corner = new_rgba(C, C)
    put(corner, cm, "iron", 1.4, 1.0, sh=0.7, seed=181)
    r2 = new_l(C, C)
    for (cx, cy) in ((9, 9), (24, 7), (7, 24)):
        circle(D(r2), cx, cy, 1.4)
    put(corner, r2, "steel", 0.8, 1.0, sh=0.5, sh_blur=0.4)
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

    def mbutton(name, fill, rule, glow=None):
        w, h = 72, 40
        img = new_rgba(w, h)
        m = new_l(w, h)
        rect(D(m), 3, 3, w - 3, h - 3)
        dist = dist_in(m)
        if glow is not None:
            img.alpha_composite(solid(blur(m, 2.0), glow, 0.6))
        img.alpha_composite(shadow(m, 1.0, (0.2, 0.9), 0.55))
        n = tile_fbm(px(128), [(8, 1.0), (32, 0.6)], 201, (4.0, 1.0))[:px(h), :px(w)]
        img.alpha_composite(masked(from_arr(np.concatenate([np.clip(np.array(fill) / 255.0 * (1 + n[..., None] * 0.16), 0, 1), np.ones((px(h), px(w), 1))], axis=2)), m))
        img.alpha_composite(solid(band(dist, 0.0, 0.9), rule, 0.9))
        img.alpha_composite(solid(band(dist, 2.2, 2.6), rule, 0.6))
        save("manuscript/" + name, img, margin=[12, 12, 12, 12], content=[18, 9, 18, 10])

    mbutton("button", rgb("#dccfa8"), SEPIA)
    mbutton("button_hover", rgb("#f3e8c8"), VERMILION, glow=rgb("#e6bc66"))
    mbutton("button_pressed", rgb("#c8ba92"), SEPIA)
    mbutton("button_disabled", rgb("#cfc5a6"), rgb("#8a7c5c"))
    mbutton("button_primary", VERMILION, rgb("#e6bc66"))
    mbutton("button_primary_hover", rgb("#c63a24"), rgb("#fff4cc"), glow=rgb("#ffd88a"))

    for nm, act in (("tab", False), ("tab_active", True)):
        w, h = 80, 36
        img = new_rgba(w, h)
        m = new_l(w, h)
        poly(D(m), [(2, h), (2, 7), (6, 3), (w - 6, 3), (w - 2, 7), (w - 2, h)])
        dist = dist_in(m)
        n = tile_fbm(px(128), [(8, 1.0), (32, 0.6)], 211, (4.0, 1.0))[:px(h), :px(w)]
        fill = rgb("#f0e4c2") if act else rgb("#cdbf98")
        img.alpha_composite(shadow(m, 1.0, (0.2, 0.6), 0.5))
        img.alpha_composite(masked(from_arr(np.concatenate([np.clip(np.array(fill) / 255.0 * (1 + n[..., None] * 0.16), 0, 1), np.ones((px(h), px(w), 1))], axis=2)), m))
        img.alpha_composite(solid(band(dist, 0.0, 0.8), SEPIA, 0.8))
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
    inner = np.clip(1.0 - dist / 5.0, 0, 1) * 0.3 * (dist > 0)
    img.alpha_composite(solid(Image.fromarray((inner * 255).astype(np.uint8), "L"), rgb("#6a4a20"), 1.0))
    img.alpha_composite(solid(band(dist, 0.0, 0.7), SEPIA, 0.6))
    save("manuscript/recess", img, margin=[C3, C3, C3, C3], content=[14, 10, 14, 10])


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
            if not os.path.exists(path) or open(path, "rb").read() != data:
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
