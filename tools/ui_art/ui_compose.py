#!/usr/bin/env python3
"""Offline compositor for the RealmGDX UI art (no Godot needed).

Draws the checked-in textures the way the game does, so contact sheets and the contrast check look at what a
player sees and not at a bare PNG:

  nine_slice()   mirrors game/ui/kit/ui_nine_slice.gd: du-sized margins, corners that shrink together when the
                 rect is smaller than they are, edge strips repeated a whole number of times, the ground laid
                 as a separate 256 du tile inside `ground_inset`, optional flat ground colour, tints, and the
                 goblin skin's four stolen corners.
  culture_*()    mirror game/ui/ui_materials.gd build_art_*_stylebox (relief tinted with the culture's metal).
  Sheet          a du-addressed canvas with text in the game's own fonts.

Sizes are design units (du); `s` is output px per du (0.8 at 720p, 1.2 at 1080p, 2.4 at 2160p).
Needs Pillow and numpy.
"""
from __future__ import annotations

import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TEX_DIR = os.path.join(ROOT, "game", "ui", "textures")
FONT_DIR = os.path.join(ROOT, "game", "fonts")
SKIN_DIR = os.path.join(ROOT, "data", "themes", "fantasy", "ui")

FONTS = {
    "body": "EBGaramond-Regular.ttf",
    "italic": "EBGaramond-Italic.ttf",
    "semi": "EBGaramond-SemiBold.ttf",
    "title": "IMFellEnglishSC-Regular.ttf",
    "label": "Cinzel-SemiBold.ttf",
}

# game/ui/ui_skin.gd STYLE_GROUPS / GROUP_FRAMES and game/ui/ui_materials.gd ART_FRAME_FOR / SCAVENGED_SOURCES
STYLE_GROUPS = {
    "neutral": "realm", "dark": "dark",
    "hearthfolk": "anglo", "fenfolk": "anglo", "clanfolk": "anglo",
    "fjordfolk": "norse", "forgefolk": "norse",
    "imperial": "latin", "wellfolk": "latin",
    "hedgefolk": "fey", "canopy_kin": "fey", "steppe_riders": "fey",
    "goblin_warren": "goblin",
}
GROUP_FRAMES = {"realm": "double_rule", "anglo": "double_rule", "norse": "knotwork", "latin": "meander",
                "fey": "stitched", "dark": "iron", "goblin": "scavenged"}
ART_FRAME_FOR = {"double_rule": "double_rule", "knotwork": "knotwork", "meander": "meander", "stitched": "stitched",
                 "stepped": "meander", "scavenged": "double_rule", "iron": "iron"}
SCAVENGED_SOURCES = [("meander", "#c9a24a"), ("knotwork", "#8f9aa6"), ("double_rule", "#a8763a"), ("stitched", "#6f8a54")]
DETAIL_MATERIALS = ("vellum", "leather", "plank", "slate", "plaster", "weave", "stone", "ledger")


def hex_rgb(h: str) -> tuple[float, float, float]:
    h = h.lstrip("#")
    return int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0


def rgb255(c) -> tuple[int, int, int]:
    return tuple(int(round(max(0.0, min(1.0, v)) * 255)) for v in c[:3])


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def lightened(c, t):
    return tuple(c[i] + (1.0 - c[i]) * t for i in range(3))


def darkened(c, t):
    return tuple(c[i] * (1.0 - t) for i in range(3))


# ------------------------------------------------------------------------------------------ WCAG
def _lin(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def luminance(c) -> float:
    return 0.2126 * _lin(c[0]) + 0.7152 * _lin(c[1]) + 0.0722 * _lin(c[2])


def contrast(a, b) -> float:
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def godot_luminance(c) -> float:
    """Color.get_luminance() (Rec. 709 on the gamma values), which the skin code uses to call a ground dark."""
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def ensure_contrast(fg, bg, target, min_ratio=4.5):
    """ui_skin.gd _ensure_contrast: walk fg toward target in 15 steps until the pair passes."""
    if contrast(fg, bg) >= min_ratio:
        return fg
    for i in range(1, 16):
        c = lerp(fg, target, i / 15.0)
        if contrast(c, bg) >= min_ratio:
            return c
    return target


def best_contrast_ink(bg):
    light, dark = hex_rgb("#f2e8d4"), hex_rgb("#171412")
    return light if contrast(light, bg) >= contrast(dark, bg) else dark


# ------------------------------------------------------------------------------------------- art
class Art:
    """The texture set: ui_art.json plus the PNGs, from disk or from the generator's memory."""

    def __init__(self, tex_dir: str = TEX_DIR, images: dict | None = None, assets: dict | None = None, ppd: int = 2):
        self.dir = tex_dir
        self._img: dict[str, Image.Image] = {}
        if images is not None:
            self.assets = assets or {}
            self.ppd = ppd
            for k, v in images.items():
                self._img[k] = v.convert("RGBA")
        else:
            with open(os.path.join(tex_dir, "ui_art.json"), encoding="utf-8") as f:
                d = json.load(f)
            self.assets = d["assets"]
            self.ppd = int(d.get("px_per_du", 2))

    def has(self, name: str) -> bool:
        return name in self.assets

    def names(self) -> list[str]:
        return sorted(self.assets)

    def meta(self, name: str) -> dict:
        return self.assets.get(name, {})

    def img(self, name: str) -> Image.Image:
        if name not in self._img:
            self._img[name] = Image.open(os.path.join(self.dir, name + ".png")).convert("RGBA")
        return self._img[name]

    def size_du(self, name: str) -> tuple[float, float]:
        sz = self.meta(name).get("size", [16, 16])
        return float(sz[0]), float(sz[1])


def _resize(img: Image.Image, w: int, h: int) -> Image.Image:
    if img.size == (w, h):
        return img
    flt = Image.LANCZOS if (w < img.width or h < img.height) else Image.BICUBIC
    return img.convert("RGBa").resize((max(1, w), max(1, h)), flt).convert("RGBA")


def tint(img: Image.Image, col) -> Image.Image:
    """Godot modulate: per-channel multiply (rgb may exceed 1 and clamps), alpha optional 4th value."""
    if col is None:
        return img
    c = list(col) + [1.0] * (4 - len(col))
    a = np.asarray(img, np.float32) * np.array(c, np.float32)[None, None, :]
    return Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8), "RGBA")


def relief_tint(metal, gain: float = 1.0, alpha: float = 1.0):
    return (metal[0] / 0.78 * gain, metal[1] / 0.78 * gain, metal[2] / 0.78 * gain, alpha)


def nine_slice(art: Art, name: str, w: float, h: float, s: float = 1.2, *, modulate=None, scale: float = 1.0,
               draw_center: bool = True, no_ground: bool = False, ground: str | None = None, ground_color=None,
               ground_modulate=None, ground_inset: float | None = None, corners=None) -> Image.Image:
    """An RGBA image of `name` drawn as a w x h du nine-slice at s px per du.
    corners: optional [(art_name, modulate)] * 4 for top-left, top-right, bottom-left, bottom-right."""
    m = art.meta(name)
    tex = art.img(name)
    ppd = art.ppd
    tw, th = tex.size
    mg = [float(v) for v in m.get("margin", [0, 0, 0, 0])]
    ml, mt, mr, mb = (v * scale for v in mg)
    kx = 1.0 if (ml + mr <= w or ml + mr <= 0) else w / (ml + mr)
    ky = 1.0 if (mt + mb <= h or mt + mb <= 0) else h / (mt + mb)
    k = min(kx, ky)
    ml, mr, mt, mb = ml * k, mr * k, mt * k, mb * k
    W, H = max(1, int(round(w * s))), max(1, int(round(h * s)))
    xs = [0, int(round(ml * s)), W - int(round(mr * s)), W]
    ys = [0, int(round(mt * s)), H - int(round(mb * s)), H]
    sxs = [0, int(round(mg[0] * ppd)), tw - int(round(mg[2] * ppd)), tw]
    sys_ = [0, int(round(mg[1] * ppd)), th - int(round(mg[3] * ppd)), th]
    period = float(m.get("period", 0.0))
    tile_x, tile_y = bool(m.get("tile_x", True)), bool(m.get("tile_y", True))

    g_name = ground if ground is not None else (m.get("ground") if not no_ground else None)
    own_ground = g_name is not None or ground_color is not None
    base = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if own_ground and draw_center:
        gi = float(m.get("ground_inset", 0.0)) if ground_inset is None else ground_inset
        x0, y0 = int(round(gi * scale * s)), int(round(gi * scale * s))
        gw, gh = W - 2 * x0, H - 2 * y0
        if gw > 0 and gh > 0:
            if ground_color is not None:
                a = 1.0 if modulate is None or len(modulate) < 4 else modulate[3]
                base.paste(Image.new("RGBA", (gw, gh), rgb255(ground_color) + (int(round(a * 255)),)), (x0, y0))
            if g_name is not None:
                gt = art.img(g_name)
                tpx = max(1, int(round(gt.width / ppd * s)))
                tpy = max(1, int(round(gt.height / ppd * s)))
                gtile = _resize(gt, tpx, tpy)
                gm = ground_modulate
                if modulate is not None:
                    mm = list(modulate) + [1.0] * (4 - len(modulate))
                    gg = list(gm) + [1.0] * (4 - len(gm)) if gm is not None else [1.0] * 4
                    gm = [gg[i] * mm[i] for i in range(4)]
                gtile = tint(gtile, gm)
                layer = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
                for ty in range(0, gh, tpy):
                    for tx in range(0, gw, tpx):
                        layer.paste(gtile, (tx, ty))
                tmp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                tmp.paste(layer, (x0, y0))
                base.alpha_composite(tmp)

    frame = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for row in range(3):
        for col in range(3):
            dw, dh = xs[col + 1] - xs[col], ys[row + 1] - ys[row]
            sw, sh = sxs[col + 1] - sxs[col], sys_[row + 1] - sys_[row]
            if dw <= 0 or dh <= 0 or sw <= 0 or sh <= 0:
                continue
            mid_x, mid_y = col == 1, row == 1
            if mid_x and mid_y and (not draw_center or own_ground):
                continue
            src_tex, mod = tex, modulate
            if not mid_x and not mid_y and corners:
                ci = (0 if row == 0 else 2) + (0 if col == 0 else 1)
                if ci < len(corners) and corners[ci] is not None:
                    src_tex, mod = art.img(corners[ci][0]), corners[ci][1]
            src = src_tex.crop((sxs[col], sys_[row], sxs[col + 1], sys_[row + 1]))
            nx = ny = 1
            if period > 0 and not (mid_x and mid_y):
                if mid_x and tile_x:
                    nx = max(1, int(round((dw / s) / (period * scale))))
                if mid_y and tile_y:
                    ny = max(1, int(round((dh / s) / (period * scale))))
            for iy in range(ny):
                for ix in range(nx):
                    px0 = xs[col] + int(round(dw * ix / nx))
                    px1 = xs[col] + int(round(dw * (ix + 1) / nx))
                    py0 = ys[row] + int(round(dh * iy / ny))
                    py1 = ys[row] + int(round(dh * (iy + 1) / ny))
                    if px1 <= px0 or py1 <= py0:
                        continue
                    frame.paste(tint(_resize(src, px1 - px0, py1 - py0), mod), (px0, py0))
    base.alpha_composite(frame)
    return base


def content_rect(art: Art, name: str, w: float, h: float, content=None) -> tuple[float, float, float, float]:
    """The du rect (x0, y0, x1, y1) text may occupy inside a w x h slice of `name` (its content margins)."""
    m = art.meta(name)
    c = content if content is not None else m.get("content", m.get("margin", [0, 0, 0, 0]))
    return float(c[0]), float(c[1]), w - float(c[2]), h - float(c[3])


# ------------------------------------------------------------------------------- culture skins
def load_skin(skin_id: str, skin_dir: str = SKIN_DIR) -> dict:
    """Colours a culture skin resolves to, as game/ui/ui_skin.gd _resolve_spec_colors does."""
    with open(os.path.join(skin_dir, skin_id + ".json"), encoding="utf-8") as f:
        raw = json.load(f)

    def pick(key, default):
        v = raw.get(key)
        if isinstance(v, dict) and str(v.get("hex", "")).startswith("#"):
            return hex_rgb(v["hex"])
        if isinstance(v, str) and v.startswith("#"):
            return hex_rgb(v)
        return hex_rgb(default)

    ground, ink = pick("ground", "#16110c"), pick("ink", "#ede6d6")
    accent, metal = pick("accent", "#7a2a22"), pick("metal", "#9e7a47")
    if "ink_muted" in raw:
        muted = pick("ink_muted", "#c4b69e")
    else:
        muted = ensure_contrast(lerp(ink, ground, 0.22), ground, ink)
    label = ensure_contrast(accent, ground, ink)
    mat = raw.get("material", {})
    kind = mat.get("kind", "vellum") if isinstance(mat, dict) else str(mat)
    if kind not in DETAIL_MATERIALS:
        kind = "vellum"
    group = STYLE_GROUPS.get(skin_id, "realm")
    disp = os.path.basename(str(raw.get("display_font", "")))
    return {"id": skin_id, "name": raw.get("display_name", skin_id), "ground": ground, "ink": ink, "muted": muted,
            "label": label, "accent": accent, "metal": metal, "material": kind, "group": group,
            "frame": GROUP_FRAMES.get(group, "double_rule"), "register": raw.get("register", ""),
            "title_font": disp if disp and os.path.exists(os.path.join(FONT_DIR, disp)) else "Cinzel-SemiBold.ttf"}


def skin_ids(skin_dir: str = SKIN_DIR) -> list[str]:
    return sorted(f[:-5] for f in os.listdir(skin_dir) if f.endswith(".json"))


def culture_panel(art: Art, skin: dict, w: float, h: float, s: float = 1.2, scav_seed: int = 0) -> Image.Image:
    """ui_materials.gd build_art_panel_stylebox."""
    is_dark = godot_luminance(skin["ground"]) < 0.3
    name = "culture/frame_" + ART_FRAME_FOR.get(skin["frame"], "double_rule")
    mod = relief_tint(skin["metal"])
    corners = None
    if skin["group"] == "goblin":
        name = "culture/frame_iron"
        mod = relief_tint(hex_rgb("#6a6458"))
        corners = []
        for i in range(4):
            fr, mt = SCAVENGED_SOURCES[(i + scav_seed) % 4]
            corners.append(("culture/frame_" + fr, relief_tint(hex_rgb(mt))))
    return nine_slice(art, name, w, h, s, modulate=mod, ground="detail/" + skin["material"],
                      ground_color=skin["ground"], ground_modulate=(1, 1, 1, 0.5 if is_dark else 0.55),
                      ground_inset=2.0, corners=corners)


def culture_button_fill(skin: dict, primary: bool, state: str = "normal"):
    ground, accent, metal = skin["ground"], skin["accent"], skin["metal"]
    is_dark = godot_luminance(ground) < 0.3
    fill = accent if primary else lerp(ground, metal, 0.16 if is_dark else 0.22)
    if state in ("hover", "focus"):
        fill = lerp(fill, (1, 1, 1), 0.10) if primary else lerp(fill, accent, 0.22)
    elif state == "pressed":
        fill = darkened(fill, 0.22)
    return fill


def culture_button(art: Art, skin: dict, w: float, h: float, s: float = 1.2, primary: bool = False,
                   state: str = "normal") -> Image.Image:
    """ui_materials.gd build_art_button_stylebox (normal, hover, focus, pressed)."""
    rim = lightened(skin["metal"], 0.25) if state in ("hover", "focus") else skin["metal"]
    return nine_slice(art, "culture/button_rim_pressed" if state == "pressed" else "culture/button_rim", w, h, s,
                      modulate=relief_tint(rim), ground_color=culture_button_fill(skin, primary, state), ground_inset=2.0)


def culture_button_inks(skin: dict):
    """(button ink, primary ink) as ui_skin.gd _apply_art_skin picks them."""
    btn = ensure_contrast(skin["ink"], culture_button_fill(skin, False), best_contrast_ink(skin["ground"]))
    return btn, best_contrast_ink(skin["accent"])


def culture_tab_ground(skin: dict):
    g = skin["ground"]
    return lightened(g, 0.10) if godot_luminance(g) < 0.3 else darkened(g, 0.06)


def culture_tab(art: Art, skin: dict, w: float, h: float, s: float = 1.2, active: bool = False) -> Image.Image:
    metal = lightened(skin["metal"], 0.2) if active else skin["metal"]
    if active:
        return nine_slice(art, "culture/tab_active", w, h, s, modulate=relief_tint(metal),
                          ground_color=culture_tab_ground(skin), ground_inset=2.0)
    return nine_slice(art, "culture/tab", w, h, s, modulate=relief_tint(metal))


# ----------------------------------------------------------------------------------- backdrop
def game_backdrop(w_px: int, h_px: int, seed: int = 5) -> Image.Image:
    """A mid-tone stand-in for the world behind the UI: dusk sky, a far ridge, meadow, soft painterly noise.
    Deterministic (integer-hash noise from art_common)."""
    import art_common as ac
    ys = np.linspace(0.0, 1.0, h_px)[:, None] * np.ones((1, w_px))
    xs = np.linspace(0.0, 1.0, w_px)[None, :] * np.ones((h_px, 1))
    n1 = ac.value_noise(w_px, h_px, max(8.0, w_px / 7.0), seed) - 0.5
    n2 = ac.value_noise(w_px, h_px, max(4.0, w_px / 28.0), seed + 1) - 0.5
    n3 = ac.value_noise(w_px, h_px, max(2.0, w_px / 110.0), seed + 2) - 0.5
    sky_top, sky_low = np.array([0.42, 0.50, 0.60]), np.array([0.74, 0.68, 0.58])
    ridge, meadow = np.array([0.30, 0.37, 0.36]), np.array([0.40, 0.42, 0.27])
    t = np.clip(ys / 0.52, 0, 1)[..., None]
    img = sky_top * (1 - t) + sky_low * t
    img = img + (n1[..., None] * 0.10 + n2[..., None] * 0.05) * (1 - t * 0.5)
    ridge_y = 0.47 + 0.07 * np.sin(xs * 9.0 + 0.7) * 0.5 + n1 * 0.10
    r_mask = np.clip((ys - ridge_y) / 0.012, 0, 1)[..., None]
    img = img * (1 - r_mask) + (ridge + n2[..., None] * 0.08) * r_mask
    m_y = 0.63 + n1 * 0.06 + 0.03 * np.sin(xs * 5.0)
    m_mask = np.clip((ys - m_y) / 0.02, 0, 1)[..., None]
    depth = np.clip((ys - 0.6) / 0.4, 0, 1)[..., None]
    img = img * (1 - m_mask) + (meadow * (1.05 - 0.25 * depth) + n2[..., None] * 0.10 + n3[..., None] * 0.08) * m_mask
    return Image.fromarray(np.clip(img * 255 + 0.5, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


# -------------------------------------------------------------------------------------- sheet
class Sheet:
    """A du-addressed canvas: panels, pieces and text at one px-per-du scale."""

    def __init__(self, art: Art, w: float, h: float, s: float = 1.2, backdrop: Image.Image | None = None):
        self.art, self.s = art, s
        self.w, self.h = w, h
        W, H = int(round(w * s)), int(round(h * s))
        self.img = backdrop.copy() if backdrop is not None else game_backdrop(W, H)
        self._fonts: dict = {}

    def font(self, key: str, size_du: float) -> ImageFont.FreeTypeFont:
        fn = FONTS.get(key, key)
        k = (fn, round(size_du * self.s, 2))
        if k not in self._fonts:
            self._fonts[k] = ImageFont.truetype(os.path.join(FONT_DIR, fn), max(4, int(round(size_du * self.s))))
        return self._fonts[k]

    def put(self, im: Image.Image, x: float, y: float) -> None:
        layer = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        layer.paste(im, (int(round(x * self.s)), int(round(y * self.s))))
        self.img.alpha_composite(layer)

    def panel(self, name: str, x: float, y: float, w: float, h: float, **kw):
        self.put(nine_slice(self.art, name, w, h, self.s, **kw), x, y)
        c = content_rect(self.art, name, w, h)
        return x + c[0], y + c[1], x + c[2], y + c[3]

    def piece(self, name: str, x: float, y: float, scale: float = 1.0, modulate=None, flip: bool = False) -> None:
        w, h = self.art.size_du(name)
        im = _resize(self.art.img(name), int(round(w * scale * self.s)), int(round(h * scale * self.s)))
        if flip:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        self.put(tint(im, modulate), x, y)

    def rect(self, x, y, w, h, colour, alpha: float = 1.0) -> None:
        im = Image.new("RGBA", (max(1, int(round(w * self.s))), max(1, int(round(h * self.s)))),
                       rgb255(colour) + (int(round(alpha * 255)),))
        self.put(im, x, y)

    def text_w(self, s_: str, font: str = "body", size: float = 19) -> float:
        return self.font(font, size).getlength(s_) / self.s

    def text(self, x: float, y: float, s_: str, font: str = "body", size: float = 19, colour=(1, 1, 1),
             anchor: str = "la", max_w: float | None = None, outline: float = 0.0, alpha: float = 1.0,
             line_h: float | None = None) -> float:
        """Draw text with its top-left (or anchor) at du (x, y); wraps to max_w du. Returns the height used (du)."""
        f = self.font(font, size)
        lines = [s_]
        if max_w is not None:
            lines = []
            for para in s_.split("\n"):
                cur = ""
                for word in para.split(" "):
                    trial = (cur + " " + word).strip()
                    if cur and f.getlength(trial) > max_w * self.s:
                        lines.append(cur)
                        cur = word
                    else:
                        cur = trial
                lines.append(cur)
        lh = line_h if line_h is not None else size * 1.28
        layer = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        col = rgb255(colour) + (int(round(alpha * 255)),)
        for i, ln in enumerate(lines):
            kw = {}
            if outline > 0:
                kw = {"stroke_width": max(1, int(round(outline * self.s))), "stroke_fill": (8, 6, 5, 235)}
            d.text((x * self.s, (y + i * lh) * self.s), ln, font=f, fill=col, anchor=anchor, **kw)
        self.img.alpha_composite(layer)
        return lh * len(lines)

    def save(self, path: str, quantize: bool = True) -> None:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        out = self.img.convert("RGB")
        if quantize:
            out = out.quantize(colors=256, method=Image.MEDIANCUT, dither=Image.NONE)
        out.save(path, optimize=True)


# -------------------------------------------------------------------------------- kit palettes
def kit_palettes(gd_path: str | None = None) -> dict:
    """The four realm-material palettes, read from game/ui/kit/ui_art.gd (PALETTES) so this never drifts
    from what the game declares. Colours come back as 0..1 rgb tuples, art names as strings."""
    import re
    gd_path = gd_path or os.path.join(ROOT, "game", "ui", "kit", "ui_art.gd")
    with open(gd_path, encoding="utf-8") as f:
        text = f.read()
    block = text[text.index("const PALETTES"):text.index("static var _meta")]
    out: dict = {}
    for m in re.finditer(r'"(\w+)":\s*\{(.*?)\n\t\},', block, re.S):
        d: dict = {}
        for kv in re.finditer(r'(\w+)\s*=\s*(?:Color\("(#[0-9a-fA-F]{6})"\)|"([^"]*)")', m.group(2)):
            d[kv.group(1)] = hex_rgb(kv.group(2)) if kv.group(2) else kv.group(3)
        out[m.group(1)] = d
    return out
