"""Pillow rendering of the per-biome contact sheets, the overview sheet and the similarity matrix.

Everything is drawn with Pillow's built-in font so output is identical on any machine with the pinned
Pillow version (no system fonts).
"""
from __future__ import annotations

from PIL import Image, ImageDraw, ImageFont

from .claims import ClaimResult
from .metrics import Pair, look_stats
from .model import ROLES, Biome

BG = (24, 24, 28)
PANEL = (36, 36, 42)
INK = (232, 230, 222)
DIM = (150, 148, 140)
GOOD = (110, 190, 110)
BAD = (230, 90, 80)
WARN = (230, 180, 70)
ACCENT = (120, 170, 230)

_FONTS: dict[int, ImageFont.ImageFont] = {}


def font(size: int):
    if size not in _FONTS:
        try:
            _FONTS[size] = ImageFont.load_default(size=size)
        except (TypeError, OSError):  # Pillow built without FreeType
            _FONTS[size] = ImageFont.load_default()
    return _FONTS[size]


def _rgb(h: str):
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def _wrap(text: str, f, width: int) -> list[str]:
    lines, cur = [], ""
    for word in str(text).split():
        trial = f"{cur} {word}".strip()
        if f.getlength(trial) <= width or not cur:
            cur = trial
        else:
            lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines or [""]


class Canvas:
    def __init__(self, w: int, h: int = 6000):
        self.img = Image.new("RGB", (w, h), BG)
        self.d = ImageDraw.Draw(self.img)
        self.w = w

    def text(self, xy, s, size=14, fill=INK):
        self.d.text(xy, str(s), font=font(size), fill=fill)

    def para(self, x, y, s, width, size=14, fill=INK, gap=4) -> int:
        f = font(size)
        for line in _wrap(s, f, width):
            self.d.text((x, y), line, font=f, fill=fill)
            y += size + gap
        return y

    def badge(self, x, y, s, fill, ink=(20, 20, 20), size=11) -> int:
        f = font(size)
        w = int(f.getlength(s)) + 8
        self.d.rounded_rectangle((x, y, x + w, y + size + 6), radius=3, fill=fill)
        self.d.text((x + 4, y + 2), s, font=f, fill=ink)
        return x + w + 4

    def heading(self, x, y, s, width) -> int:
        self.text((x, y), s.upper(), 13, ACCENT)
        self.d.line((x, y + 18, x + width, y + 18), fill=(70, 70, 80))
        return y + 26

    def crop(self, h):
        return self.img.crop((0, 0, self.w, h))


def _uses(b: Biome) -> dict[str, list[str]]:
    """Where each group is used, for the swatch labels."""
    raw = b.raw
    uses: dict[str, list[str]] = {}

    def add(n, tag):
        if n:
            uses.setdefault(n, [])
            if tag not in uses[n]:
                uses[n].append(tag)

    for r in ROLES:
        add(raw["palette"]["roles"].get(r), r)
    for st in raw.get("terrain", {}).get("strata", []):
        add(st["group"], "strata")
    for gc in raw.get("ground_cover", []):
        add(gc["group"], "cover")
    for gs in b.flora_groups.values():
        for g in gs:
            add(g, "flora")
    m = raw.get("settlement", {}).get("materials", {})
    for w in m.get("walls", []):
        add(w, "walls")
    add(m.get("frame"), "frame")
    add(m.get("roof"), "roof")
    return uses


def _ordered_groups(b: Biome) -> list[str]:
    roles = [b.raw["palette"]["roles"].get(r) for r in ROLES]
    order = []
    for n in roles + list(b.raw["palette"]["groups"]) + list(b.groups):
        if n and n in b.groups and n not in order:
            order.append(n)
    return order


def draw_swatches(c: Canvas, b: Biome, x: int, y: int, width: int) -> int:
    uses = _uses(b)
    sw, sh = 40, 26
    for n in _ordered_groups(b):
        g = b.groups[n]
        src = {"local": "biome-local", "shared": "shared palette"}.get(g.source, g.source)
        c.text((x, y), n, 15, INK if g.source != "missing" else BAD)
        c.text((x, y + 17), src, 11, DIM)
        sx = x + 150
        if not g.hex:
            c.badge(sx, y + 4, "MISSING GROUP", BAD)
        for i, h in enumerate(g.hex):
            c.d.rectangle((sx + i * sw, y, sx + i * sw + sw - 2, y + sh), fill=_rgb(h))
        bx = sx + 6 * sw + 8
        bx = c.badge(bx, y + 1, g.surface, (190, 190, 200))
        if g.sway > 0:
            bx = c.badge(bx, y + 1, f"sway {g.sway:g}", (150, 200, 150))
        if g.glow:
            bx = c.badge(bx, y + 1, "GLOW", (255, 210, 90))
        tags = ", ".join(uses.get(n, ["declared, not used" if g.source == "local" else "inherited, not used"]))
        c.text((sx + 6 * sw + 8, y + 17), tags, 11, DIM)
        y += sh + 12
    return y


def draw_biome_sheet(b: Biome, claims: list[ClaimResult], near: list[Pair], poi_dark: dict[str, bool]) -> Image.Image:
    W = 1600
    c = Canvas(W)
    raw = b.raw
    # Header.
    c.d.rectangle((0, 0, W, 104), fill=PANEL)
    c.text((24, 14), raw.get("name", b.id), 30)
    meta = f"{b.id}  ·  {raw.get('family', '?')}  ·  rollout {raw.get('rollout', '?')}  ·  {b.layer}"
    if b.overlay:
        meta += "  ·  overlay"
    c.text((24, 52), meta, 14, DIM)
    c.para(24, 74, raw.get("tagline", ""), 1100, 14, INK)
    tone = raw.get("tone", {})
    for i, k in enumerate(("whimsy", "dread")):
        v = float(tone.get(k, 0))
        yy = 22 + i * 30
        c.text((1300, yy), k, 13, DIM)
        c.d.rectangle((1360, yy + 2, 1560, yy + 16), outline=(90, 90, 100))
        c.d.rectangle((1360, yy + 2, 1360 + int(200 * v), yy + 16), fill=(120, 200, 120) if k == "whimsy" else BAD)
        c.text((1566, yy), f"{v:.2f}", 12, DIM)
    ls = look_stats(b)
    c.text((1300, 82), f"look: mean L* {ls['L']:.1f}  C* {ls['C']:.1f}", 12, DIM)

    # Left column: palette.
    lx, rx = 24, 900
    y = c.heading(lx, 122, "Palette groups (roles first)", 850)
    y = draw_swatches(c, b, lx, y, 850)
    water = raw.get("water", {})
    if water.get("tint"):
        c.text((lx, y), "water", 15)
        c.d.rectangle((lx + 150, y, lx + 230, y + 26), fill=_rgb(water["tint"]))
        c.text((lx + 240, y + 6), f"{water['tint']}  {water.get('behaviour', '')}", 12, DIM)
        y += 38
    left_end = y

    # Right column.
    y = c.heading(rx, 122, "Flora", 676)
    for fl in raw.get("flora", []):
        gs = ", ".join(b.flora_groups.get(fl["species"], []))
        c.text((rx, y), f"{fl['species']}", 14)
        c.text((rx + 170, y + 1), f"{fl['op']}  ·  {fl.get('density_per_ha', '?')}/ha  ·  {gs}", 12, DIM)
        y += 20
    y = c.heading(rx, y + 8, "Ground cover", 676)
    for gc in raw.get("ground_cover", []):
        c.text((rx, y), gc["group"], 14)
        c.text((rx + 170, y + 1), f"density {gc.get('density', 0)}  ·  {gc.get('where', '')}", 12, DIM)
        y += 20
    y = c.heading(rx, y + 8, "Points of interest (weight)", 676)
    pois = raw.get("pois", [])
    mx = max([p["weight"] for p in pois] or [1])
    for p in pois:
        dark = poi_dark.get(p["poi"], False)
        c.text((rx, y), p["poi"], 13, BAD if dark else INK)
        bw = int(300 * p["weight"] / mx)
        c.d.rectangle((rx + 210, y + 3, rx + 210 + bw, y + 14), fill=BAD if dark else ACCENT)
        c.text((rx + 218 + bw, y + 1), f"{p['weight']:g}" + ("  dark" if dark else ""), 12, DIM)
        y += 19
    st = raw.get("settlement", {})
    y = c.heading(rx, y + 8, "Settlement", 676)
    m = st.get("materials", {})
    rows = [
        ("walls", ", ".join(m.get("walls", []))),
        ("frame / roof", f"{m.get('frame', '')} / {m.get('roof', '')}"),
        ("roof styles", ", ".join(f"{r['style']} ({r['weight']:g})" for r in st.get("roof_styles", []))),
        ("special", ", ".join(st.get("special_buildings", []))),
        ("layout / tier", f"{st.get('layout_bias', '')} / {st.get('max_tier', '')}"),
    ]
    for k, v in rows:
        c.text((rx, y), k, 13, DIM)
        y = c.para(rx + 120, y, v, 556, 13) + 2
    y = c.heading(rx, y + 8, "Quirks", 676)
    for q in raw.get("quirks", []):
        c.text((rx, y), f"{q['id']}  [{q.get('kind', '')}]", 14, WARN)
        y = c.para(rx + 12, y + 18, q.get("doc", ""), 664, 12, DIM) + 4
    right_end = y

    # Bottom: identity claims.
    y = max(left_end, right_end) + 10
    y = c.heading(lx, y, "distinct_from (claim) and what the numbers say", W - 48)
    y = c.para(lx, y, f"“{raw.get('distinct_from', '')}”", W - 48, 17, INK) + 6
    col = {"pass": GOOD, "fail": BAD, "check": WARN}
    for r in claims:
        bx = c.badge(lx, y, r.status.upper(), col[r.status])
        c.text((bx + 4, y), f"{r.phrase}: {r.detail}", 13, INK)
        y += 22
    if not claims:
        c.text((lx, y), "No machine-checkable words; judge the claim by eye on this sheet.", 13, DIM)
        y += 22
    y += 6
    c.text((lx, y), "Nearest biomes (palette dE2000 role-matched, lower = closer; feature Jaccard, higher = closer)", 13, DIM)
    y += 22
    for p in near:
        other = p.b if p.a == b.id else p.a
        bx = lx
        c.text((bx, y), other, 14)
        bx += 200
        c.text((bx, y), f"dE {p.palette_de:5.1f}   J {p.jaccard:.2f}   similarity {p.score:.2f}", 13, INK)
        bx += 340
        for fl in p.flags:
            bx = c.badge(bx, y, fl, WARN if fl != "look-alike" else BAD)
        y += 22
    return c.crop(y + 20)


def _card(c: Canvas, b: Biome, x: int, y: int, w: int, h: int, flagged: bool):
    c.d.rectangle((x, y, x + w, y + h), fill=PANEL, outline=BAD if flagged else (60, 60, 70), width=2)
    c.text((x + 10, y + 8), b.raw.get("name", b.id), 15)
    c.text((x + 10, y + 28), f"{b.id} · {b.raw.get('family', '')}" + (" · overlay" if b.overlay else ""), 11, DIM)
    roles = b.raw["palette"]["roles"]
    # Top ground big, then sub, cliff, accent; then a canopy strip.
    sy = y + 48
    top = b.groups.get(roles.get("top"))
    if top and top.hex:
        cw = (w - 20) // len(top.hex)
        for i, hx in enumerate(top.hex):
            c.d.rectangle((x + 10 + i * cw, sy, x + 10 + (i + 1) * cw - 1, sy + 34), fill=_rgb(hx))
    sy += 38
    seg = (w - 20) // 3
    for i, r in enumerate(("sub", "cliff", "accent")):
        g = b.groups.get(roles.get(r))
        if g and g.hex:
            cw = seg // len(g.hex)
            for j, hx in enumerate(g.hex):
                c.d.rectangle((x + 10 + i * seg + j * cw, sy, x + 10 + i * seg + (j + 1) * cw - 1, sy + 18),
                              fill=_rgb(hx))
    sy += 22
    canopy = []
    for gs in b.flora_groups.values():
        for gname in gs:
            gg = b.groups.get(gname)
            if gg:
                canopy.extend(gg.hex)
    canopy = canopy[:24]
    if canopy:
        cw = (w - 20) / len(canopy)
        for i, hx in enumerate(canopy):
            c.d.rectangle((x + 10 + int(i * cw), sy, x + 10 + int((i + 1) * cw) - 1, sy + 14), fill=_rgb(hx))
    else:
        c.text((x + 10, sy), "no flora", 11, DIM)
    sy += 18
    glows = [g for g in b.groups.values() if g.glow]
    bx = x + 10
    for g in glows[:3]:
        bx = c.badge(bx, sy, g.name, _rgb(g.hex[0]))


def draw_overview(biomes: list[Biome], flagged: set[str], cols: int = 6) -> Image.Image:
    cw, ch, pad = 300, 160, 14
    rows = (len(biomes) + cols - 1) // cols
    W = cols * (cw + pad) + pad
    H = 70 + rows * (ch + pad) + pad
    c = Canvas(W, H)
    c.text((pad, 16), f"Biome overview: {len(biomes)} biomes", 24)
    c.text((pad, 46), "Row 1: top ground. Row 2: sub, cliff, accent. Row 3: flora colours. Red frame: in a flagged pair.",
           12, DIM)
    for i, b in enumerate(biomes):
        r, k = divmod(i, cols)
        _card(c, b, pad + k * (cw + pad), 70 + r * (ch + pad), cw, ch, b.id in flagged)
    return c.img


def draw_matrix(biomes: list[Biome], pairs: list[Pair]) -> Image.Image:
    """Similarity matrix: cell colour = similarity score (bright = close); flagged pairs get a red dot."""
    n = len(biomes)
    cell, lab = 22, 150
    W = lab + n * cell + 20
    H = lab + n * cell + 60
    c = Canvas(W, H)
    idx = {b.id: i for i, b in enumerate(biomes)}
    lo = min((p.score for p in pairs), default=0.0)
    hi = max((p.score for p in pairs), default=1.0)
    span = (hi - lo) or 1.0
    for p in pairs:
        i, j = idx[p.a], idx[p.b]
        v = (p.score - lo) / span  # stretched to this set's range so close pairs stand out
        col = (int(30 + 225 * v), int(30 + 160 * v), int(40 + 60 * v))
        for (a, bb) in ((i, j), (j, i)):
            x0, y0 = lab + bb * cell, lab + a * cell
            c.d.rectangle((x0, y0, x0 + cell - 2, y0 + cell - 2), fill=col)
            if p.flags:
                c.d.ellipse((x0 + 7, y0 + 7, x0 + 13, y0 + 13), fill=BAD)
    for b in biomes:
        i = idx[b.id]
        c.text((6, lab + i * cell + 4), b.id, 11, INK)
        tmp = Image.new("RGB", (lab, cell), BG)
        ImageDraw.Draw(tmp).text((4, 4), b.id, font=font(11), fill=INK)
        c.img.paste(tmp.rotate(90, expand=True), (lab + i * cell, 0))
    c.text((lab, lab + n * cell + 12), "Bright = more similar (0.6 x palette closeness + 0.4 x feature Jaccard, stretched to this set's range). Red dot = flagged pair.",
           12, DIM)
    return c.img
