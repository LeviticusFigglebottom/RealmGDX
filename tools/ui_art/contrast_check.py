#!/usr/bin/env python3
"""WCAG contrast checker for the RealmGDX UI art (docs/UI_GODOT_AUDIT_SPEC.md 2.3, task "contrast").

    python -I -B tools/ui_art/contrast_check.py                       # print the report, exit 1 if any pair < 4.5:1
    python -I -B tools/ui_art/contrast_check.py --write docs/visual-audit/ui/contrast.md

For every text colour the kit declares (PALETTES and the button/tab inks in game/ui/kit/ui_art.gd, parsed from the
source so they cannot drift) and every culture skin (data/themes/fantasy/ui/*.json), the text colour is composited
against the ACTUAL texture pixels under the text: the nine-slice is assembled at a realistic size, the ground tile
and the skin's detail overlay are laid in as the game lays them, and the text box (the stylebox's content rect) is
scanned with a word-sized window (24 x 10 du, about one word of 16 px type). The reported background is the worst
window: the lightest for dark text, the darkest for light text. The average is never used. Text over HUD washes
(which are translucent) is tested over a bright sky, the worst case for light text.
Disabled text is reported but exempt (WCAG 1.4.3 inactive components). Deterministic; needs Pillow and numpy.
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TEX = os.path.join(ROOT, "game", "ui", "textures")
SKINS = os.path.join(ROOT, "data", "themes", "fantasy", "ui")
UI_ART_GD = os.path.join(ROOT, "game", "ui", "kit", "ui_art.gd")
PX = 2  # pixels per design unit
WIN_DU = (24, 10)
MIN_RATIO = 4.5
SKY = (200, 210, 222)  # a bright world behind translucent HUD pieces: the worst case for light text


def hexc(s: str) -> tuple[int, int, int]:
    s = s.lstrip("#")
    return int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16)


def _lin(c: np.ndarray) -> np.ndarray:
    c = c / 255.0
    return np.where(c <= 0.03928, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lum_rgb(rgb) -> float:
    r, g, b = (float(_lin(np.array(float(v)))) for v in rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def lum_img(a: np.ndarray) -> np.ndarray:
    l = _lin(a[..., :3].astype(np.float64))
    return 0.2126 * l[..., 0] + 0.7152 * l[..., 1] + 0.0722 * l[..., 2]


def ratio(l1: float, l2: float) -> float:
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


def load(name: str) -> np.ndarray:
    return np.asarray(Image.open(os.path.join(TEX, name + ".png")).convert("RGBA"), dtype=np.float64)


def over(top: np.ndarray, bottom: np.ndarray) -> np.ndarray:
    """Straight-alpha 'over' of two RGBA float arrays (0..255); the result is RGBA."""
    ta, ba = top[..., 3:4] / 255.0, bottom[..., 3:4] / 255.0
    oa = ta + ba * (1 - ta)
    rgb = (top[..., :3] * ta + bottom[..., :3] * ba * (1 - ta)) / np.maximum(oa, 1e-9)
    return np.concatenate([rgb, oa * 255.0], axis=-1)


def solid(w: int, h: int, rgb) -> np.ndarray:
    a = np.empty((h, w, 4))
    a[..., :3] = rgb
    a[..., 3] = 255
    return a


def tile_to(tile: np.ndarray, w: int, h: int, scale: float = 1.0) -> np.ndarray:
    if scale != 1.0:
        t = Image.fromarray(tile.astype(np.uint8), "RGBA").resize(
            (max(1, int(tile.shape[1] * scale)), max(1, int(tile.shape[0] * scale))), Image.BILINEAR)
        tile = np.asarray(t, dtype=np.float64)
    ny, nx = -(-h // tile.shape[0]), -(-w // tile.shape[1])
    return np.tile(tile, (ny, nx, 1))[:h, :w]


def nine_slice(tex: np.ndarray, margin, w: int, h: int) -> np.ndarray:
    """Stretch nine-slice of `tex` (margins in px: l, t, r, b) to w x h px; the centre is included."""
    ml, mt, mr, mb = margin
    th, tw = tex.shape[:2]
    ml, mr = min(ml, w // 2), min(mr, w // 2)
    mt, mb = min(mt, h // 2), min(mb, h // 2)
    xs, ys = [0, ml, w - mr, w], [0, mt, h - mb, h]
    sx, sy = [0, margin[0], tw - margin[2], tw], [0, margin[1], th - margin[3], th]
    out = np.zeros((h, w, 4))
    for r in range(3):
        for c in range(3):
            dw, dh = xs[c + 1] - xs[c], ys[r + 1] - ys[r]
            sw, sh = sx[c + 1] - sx[c], sy[r + 1] - sy[r]
            if dw <= 0 or dh <= 0 or sw <= 0 or sh <= 0:
                continue
            piece = Image.fromarray(tex[sy[r]:sy[r + 1], sx[c]:sx[c + 1]].astype(np.uint8), "RGBA")
            piece = piece.resize((dw, dh), Image.BILINEAR if (dw != sw or dh != sh) else Image.NEAREST)
            out[ys[r]:ys[r + 1], xs[c]:xs[c + 1]] = np.asarray(piece, dtype=np.float64)
    return out


def worst_windows(lum: np.ndarray, win_px: tuple[int, int]) -> tuple[float, float]:
    """(darkest, lightest) mean luminance over every win_px window of lum (an integral image)."""
    wx, wy = min(win_px[0], lum.shape[1]), min(win_px[1], lum.shape[0])
    ii = np.pad(lum, ((1, 0), (1, 0))).cumsum(0).cumsum(1)
    s = ii[wy:, wx:] - ii[:-wy, wx:] - ii[wy:, :-wx] + ii[:-wy, :-wx]
    m = s / (wx * wy)
    return float(m.min()), float(m.max())


class Surface:
    def __init__(self, name: str, rgba: np.ndarray, content, note: str = ""):
        self.name, self.note = name, note
        l, t, r, b = (int(round(v * PX)) for v in content)
        h, w = rgba.shape[:2]
        box = rgba[t:max(t + 1, h - b), l:max(l + 1, w - r)]
        self.lum = lum_img(box)
        self.alpha_min = float(box[..., 3].min())
        self.lo, self.hi = worst_windows(self.lum, (WIN_DU[0] * PX, WIN_DU[1] * PX))


def check(surface: Surface, fg_rgb, alpha: float = 1.0):
    """Worst-case ratio of the text colour fg over the surface; fg with alpha is blended over the worst window."""
    out = []
    for bg_l in (surface.lo, surface.hi):
        if alpha < 1.0:
            # blend in sRGB space approximately via luminance of the blended colour over a grey of that luminance
            g = 255.0 * (bg_l ** (1 / 2.2))
            mixed = tuple(alpha * v + (1 - alpha) * g for v in fg_rgb)
            out.append(ratio(lum_rgb(mixed), bg_l))
        else:
            out.append(ratio(lum_rgb(fg_rgb), bg_l))
    return min(out)


# ---- the kit -------------------------------------------------------------------------------------------------------

def parse_palettes() -> dict[str, dict]:
    src = open(UI_ART_GD, encoding="utf-8").read()
    body = src[src.index("const PALETTES"):]
    body = body[:body.index("static var")]
    pal: dict[str, dict] = {}
    for m in re.finditer(r'"(\w+)": \{(.*?)\n\t\},', body, re.S):
        d: dict = {}
        for k, v in re.findall(r'(\w+) = (Color\("#\w+"\)|"[\w/]+")', m.group(2)):
            d[k] = hexc(re.search(r"#(\w+)", v).group(1)) if v.startswith("Color") else v.strip('"')
        pal[m.group(1)] = d
    return pal


def parse_inks() -> dict[str, str]:
    """The literal inks the theme builder uses for buttons, tabs and popups on the page material."""
    src = open(UI_ART_GD, encoding="utf-8").read()
    ink = {}
    m = re.search(r'var btn_ink := ink_c if mat != "manuscript" else Color\("(#\w+)"\)', src)
    ink["manuscript_btn"] = m.group(1) if m else "#2a1c10"
    m = re.search(r'var tab_ink: Color = Color\("(#\w+)"\) if mat != "manuscript" else Color\("(#\w+)"\)', src)
    ink["tab"], ink["manuscript_tab"] = (m.group(1), m.group(2)) if m else ("#f6ecd2", "#2a1c10")
    return ink


def meta() -> dict:
    return json.load(open(os.path.join(TEX, "ui_art.json"), encoding="utf-8"))["assets"]


def slice_surface(name: str, backdrop, size_du=None, ground_alpha: float = 1.0, extra_ground: str | None = None) -> Surface:
    """The texture `name` as the game draws it, over `backdrop` (rgb), with its own ground if the meta names one."""
    m = meta()[name]
    tex = load(name)
    mg = m.get("margin", [0, 0, 0, 0])
    content = m.get("content", mg)
    tw, th = tex.shape[1] // PX, tex.shape[0] // PX
    if size_du is None:
        size_du = (tw, th)
        if "ground" in m or max(mg) * 2 + 60 > tw:
            size_du = (max(tw, mg[0] + mg[2] + 80), max(th, mg[1] + mg[3] + 40))
    w, h = int(size_du[0] * PX), int(size_du[1] * PX)
    canvas = solid(w, h, backdrop)
    if "ground" in m:
        ins = int(m.get("ground_inset", 0) * PX)
        g = load(m["ground"])
        gl = tile_to(g, w - 2 * ins, h - 2 * ins)
        canvas[ins:h - ins, ins:w - ins] = over(gl, canvas[ins:h - ins, ins:w - ins])
    ns = nine_slice(tex, [int(v * PX) for v in mg], w, h)
    if "ground" in m:
        # the game skips the centre cell when the style owns a ground
        ml, mt, mr, mb = (int(v * PX) for v in mg)
        ns[mt:h - mb, ml:w - mr, 3] = 0
    canvas = over(ns, canvas)
    return Surface(name, canvas, [min(c, w // 2 - 2) for c in content], "%dx%d du" % size_du)


def culture_surface(skin: dict, overlays: dict[str, np.ndarray]) -> Surface:
    gr = hexc(skin["ground"]["hex"])
    kind = skin["material"]["kind"]
    is_dark = lum_rgb(gr) < 0.3
    w, h = 400 * PX, 220 * PX
    canvas = solid(w, h, gr)
    ov = overlays[kind].copy()
    ov[..., 3] *= 0.5 if is_dark else 0.55
    canvas = over(tile_to(ov, w, h, 0.5), canvas)
    return Surface("skin:" + skin["id"], canvas, [0, 0, 0, 0], "ground %s, detail/%s" % (skin["ground"]["hex"], kind))


def kit_cases() -> list[dict]:
    pal, inks = parse_palettes(), parse_inks()
    rows: list[dict] = []

    def add(group, where, surf, fgs, exempt=False):
        for label, rgb, a in fgs:
            r = check(surf, rgb, a)
            rows.append(dict(group=group, where=where, text=label, fg=rgb, alpha=a, bg_dark=surf.lo, bg_light=surf.hi,
                             ratio=r, exempt=exempt, tex=surf.name, note=surf.note))

    for mat, p in pal.items():
        ink, muted, accent, pink = p["ink"], p["muted"], p["accent"], p["primary_ink"]
        ground = p["ground"]
        man = mat == "manuscript"
        btn_ink = hexc(inks["manuscript_btn"]) if man else ink
        tab_ink = hexc(inks["manuscript_tab"] if man else inks["tab"])
        panel_back = SKY if mat == "hud_iron" else ground
        base = {"menu_gilt": "menu_gilt", "forge_iron": "forge_iron", "manuscript": "manuscript", "hud_iron": "hud_iron"}[mat]
        text3 = [("ink", ink, 1.0), ("muted", muted, 1.0), ("accent", accent, 1.0)]
        # panels
        panel = {"menu_gilt": ["menu_gilt/frame", "menu_gilt/recess"],
                 "forge_iron": ["forge_iron/plate", "forge_iron/recess"],
                 "manuscript": ["manuscript/page", "manuscript/leaf", "manuscript/recess"],
                 "hud_iron": ["hud_iron/wash", "hud_iron/slate", "hud_iron/caption_pill", "hud_iron/keycap"]}[mat]
        for t in panel:
            if t not in meta():
                continue
            fgs = text3
            if t.endswith("leaf") and mat == "menu_gilt":
                continue
            if t.endswith("/recess") and not man:
                fgs = text3
            add(mat, t, slice_surface(t, panel_back), fgs)
        if mat == "menu_gilt":  # the loose vellum leaf on the gilt screens carries manuscript ink
            man_p = pal["manuscript"]
            add(mat, "menu_gilt/leaf", slice_surface("menu_gilt/leaf", man_p["ground"]),
                [("ink", man_p["ink"], 1.0), ("muted", man_p["muted"], 1.0), ("accent", man_p["accent"], 1.0)])
        # cards, text links, lit links
        card_back = SKY if mat == "hud_iron" else ground
        for st in ("card", "card_selected"):
            add(mat, "%s/%s" % (base, st), slice_surface("%s/%s" % (base, st), card_back), text3)
        lit = accent if man else pink
        add(mat, base + "/link", slice_surface(base + "/link", card_back), [("link ink", ink, 1.0)])
        add(mat, base + "/link_hover", slice_surface(base + "/link_hover", card_back), [("lit link ink", lit, 1.0)])
        # buttons
        if mat != "hud_iron":
            b = p["button"]
            states = [("", btn_ink, False), ("_hover", btn_ink, False), ("_pressed", btn_ink, False),
                      ("_primary", pink, False), ("_primary_hover", pink, False)]
            for suf, c, _ in states:
                add(mat, b + suf, slice_surface(b + suf, p["button_ground"]), [("button ink", c, 1.0)])
            add(mat, b + "_disabled", slice_surface(b + "_disabled", p["button_ground"]),
                [("disabled ink (muted @0.6)", muted, 0.6)], exempt=True)
            tb = p["tab"]
            names = [tb + s for s in ("", "_active", "_hover") if (tb + s) in meta()]
            for n in names:
                add(mat, n, slice_surface(n, ground), [("tab ink", tab_ink, 1.0)])
        else:
            for n in ("forge_iron/button", "forge_iron/button_hover", "forge_iron/button_pressed"):
                add(mat, n + " (HUD buttons)", slice_surface(n, SKY), [("button ink", ink, 1.0)])
    # the pause arch: menu lines in ink, the chosen line in the lit ink over the line glow
    for arch in ("menu_gilt/arch", "menu_gilt/arch_dark"):
        s = slice_surface(arch, pal["menu_gilt"]["ground"], size_du=(300, 560)) if arch in meta() else None
        if s is not None:
            add("menu_gilt", arch, s, [("menu line", pal["menu_gilt"]["ink"], 1.0),
                                       ("muted", pal["menu_gilt"]["muted"], 1.0)])
    return rows


def skin_cases() -> list[dict]:
    overlays = {k: load("detail/" + k) for k in ("vellum", "leather", "plank", "slate", "plaster", "weave", "stone", "ledger")}
    rows = []
    for path in sorted(glob.glob(os.path.join(SKINS, "*.json"))):
        skin = json.load(open(path, encoding="utf-8"))
        s = culture_surface(skin, overlays)
        for label, key in (("ink", "ink"), ("ink_muted", "ink_muted"), ("accent", "accent")):
            rgb = hexc(skin[key]["hex"])
            rows.append(dict(group="skins", where=skin["id"], text=label, fg=rgb, alpha=1.0, bg_dark=s.lo, bg_light=s.hi,
                             ratio=check(s, rgb), exempt=False, tex=s.name, note=s.note))
    return rows


def run() -> list[dict]:
    return kit_cases() + skin_cases()


def hx(rgb) -> str:
    return "#%02x%02x%02x" % tuple(int(round(v)) for v in rgb)


def report(rows: list[dict]) -> str:
    fails = [r for r in rows if r["ratio"] < MIN_RATIO and not r["exempt"]]
    exempt = [r for r in rows if r["ratio"] < MIN_RATIO and r["exempt"]]
    lines = ["# UI contrast report", "",
             "Generated by `tools/ui_art/contrast_check.py` (deterministic; rerun it to refresh). WCAG 2.1 relative-luminance "
             "contrast of every declared text colour over the **actual texture pixels** under the text box, worst-case "
             "window (24 x 10 du, about a word), never the average. Threshold %.1f:1." % MIN_RATIO, "",
             "- Pairs checked: **%d** (kit: %d, culture skins: %d)" % (
                 len(rows), sum(r["group"] != "skins" for r in rows), sum(r["group"] == "skins" for r in rows)),
             "- Pairs under %.1f:1: **%d**" % (MIN_RATIO, len(fails)),
             "- Disabled-state pairs under %.1f:1 (exempt, WCAG 1.4.3 inactive components): %d" % (MIN_RATIO, len(exempt)),
             "- Lowest passing ratio: **%.2f:1** (%s, %s)" % (
                 min((r for r in rows if not r["exempt"]), key=lambda r: r["ratio"])["ratio"],
                 min((r for r in rows if not r["exempt"]), key=lambda r: r["ratio"])["where"],
                 min((r for r in rows if not r["exempt"]), key=lambda r: r["ratio"])["text"]), "",
             "Method: the nine-slice is assembled at a realistic size, its ground tile (and, for culture skins, the "
             "`detail/<material>` overlay at 0.5 / 0.55 alpha) laid in as `ui_nine_slice.gd` and `ui_materials.gd` do, "
             "then every word-sized window of the text box is measured; the table gives the darkest and lightest window "
             "luminance and the ratio against whichever is worse for that text colour. HUD pieces are translucent, so they "
             "are measured over a bright sky (#c8d2de), the worst case for light text. Text colours are parsed from "
             "`game/ui/kit/ui_art.gd` and `data/themes/fantasy/ui/*.json`, so the report cannot drift from the game.", ""]
    if fails:
        lines += ["## Failures", "", "| Where | Text | Colour | Worst ratio |", "|---|---|---|---|"]
        for r in fails:
            lines.append("| %s | %s | %s | %.2f |" % (r["where"], r["text"], hx(r["fg"]), r["ratio"]))
        lines.append("")
    else:
        lines += ["## Failures", "", "None.", ""]
    lines += ["## All pairs", "", "| Group | Where | Text | Colour | Darkest bg L | Lightest bg L | Worst ratio | |",
              "|---|---|---|---|---|---|---|---|"]
    for r in rows:
        flag = "FAIL" if (r["ratio"] < MIN_RATIO and not r["exempt"]) else ("exempt" if r["ratio"] < MIN_RATIO else "ok")
        lines.append("| %s | %s | %s | %s%s | %.3f | %.3f | %.2f | %s |" % (
            r["group"], r["where"], r["text"], hx(r["fg"]), (" @%.1f" % r["alpha"]) if r["alpha"] < 1 else "",
            r["bg_dark"], r["bg_light"], r["ratio"], flag))
    return "\n".join(lines) + "\n"


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--write", help="write the Markdown report to this path")
    a = ap.parse_args(argv)
    rows = run()
    text = report(rows)
    if a.write:
        os.makedirs(os.path.dirname(os.path.abspath(a.write)), exist_ok=True)
        with open(a.write, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
    fails = [r for r in rows if r["ratio"] < MIN_RATIO and not r["exempt"]]
    for r in fails:
        print("FAIL %-34s %-16s %s %.2f:1" % (r["where"], r["text"], hx(r["fg"]), r["ratio"]))
    print("contrast: %d pairs, %d under %.1f:1" % (len(rows), len(fails), MIN_RATIO))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
