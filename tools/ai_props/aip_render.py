"""Preview sheets for the voxel props (needs Pillow): front, side and three-quarter views of the exported data,
beside a 26-voxel person for scale. Pure Python; it draws what data/ai/voxel_props.json holds, not the game's
mesh, lighting or material."""
import importlib.util
import os

HERE = os.path.dirname(os.path.abspath(__file__))
GRASS = (92, 108, 66)
GROUND = (74, 88, 54)
PAPER = (58, 62, 56)
INK = (232, 228, 214)
PERSON = "#8d8478"


def _gear_grids():
    spec = importlib.util.spec_from_file_location("gear_grids", os.path.join(HERE, "..", "gear_grids", "gear_grids.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def _rgb(hexcol):
    return tuple(int(hexcol[i:i + 2], 16) for i in (1, 3, 5))


def _mul(rgb, f):
    return tuple(max(0, min(255, int(c * f))) for c in rgb)


def person():
    """The villager block-out from STYLE_RULES 1.3 (13 x 26 x 8), as a model dict standing on y = 0."""
    vox = []

    def box(x0, y0, z0, x1, y1, z1):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    vox.append([x, y, z, 0])
    box(2, 0, 1, 4, 8, 5)
    box(8, 0, 1, 10, 8, 5)
    box(1, 8, 1, 11, 17, 6)
    box(0, 10, 2, 1, 17, 5)
    box(11, 10, 2, 12, 17, 5)
    box(3, 18, 0, 9, 25, 6)
    return {"size": [13, 26, 8], "origin": [6, 0, 4], "materials": [{"name": "person", "color": PERSON, "surface": "MATTE", "glow": False}],
            "voxels": [list(v) for v in sorted(set(map(tuple, vox)))]}


def place(parts):
    """One model dict from several: parts = [(model, (dx, dy, dz))], offsets in voxels from the first part's origin."""
    cells = {}
    mats = []
    for model, off in parts:
        base = len(mats)
        mats.extend(model["materials"])
        o = model["origin"]
        for x, y, z, m in model["voxels"]:
            cells[(x - o[0] + off[0], y - o[1] + off[1], z - o[2] + off[2])] = base + m
    x0 = min(k[0] for k in cells)
    y0 = min(k[1] for k in cells)
    z0 = min(k[2] for k in cells)
    size = [max(k[i] for k in cells) - (x0, y0, z0)[i] + 1 for i in range(3)]
    return {"size": size, "origin": [-x0, -y0, -z0], "materials": mats,
            "voxels": [[k[0] - x0, k[1] - y0, k[2] - z0, m] for k, m in sorted(cells.items())]}


def turn(model, quarters):
    """The model turned about y by quarter turns, the way Basis(UP, q * 90 deg) turns it in the game (+z to +x):
    the cell at (i, j) from the origin goes to (j, -i - 1)."""
    q = quarters & 3
    if q == 0:
        return model
    o = model["origin"]
    cells = {}
    for x, y, z, m in model["voxels"]:
        i, j = x - o[0], z - o[2]
        for _ in range(q):
            i, j = j, -i - 1
        cells[(i, y - o[1], j)] = m
    x0 = min(k[0] for k in cells)
    y0 = min(k[1] for k in cells)
    z0 = min(k[2] for k in cells)
    size = [max(k[i] for k in cells) - (x0, y0, z0)[i] + 1 for i in range(3)]
    return dict(model, size=size, origin=[-x0, -y0, -z0],
                voxels=[[k[0] - x0, k[1] - y0, k[2] - z0, m] for k, m in sorted(cells.items())])


def ortho(model, view, scale, ground=True, silhouette=None):
    """view 'side' looks along -x (the head, +z, on the right); 'front' looks along -z. Returns (image, baseline y
    in pixels of the model's y = 0, x in pixels of the model's origin)."""
    from PIL import Image, ImageDraw
    cells = {(v[0], v[1], v[2]): v[3] for v in model["voxels"]}
    sx, sy, sz = model["size"]
    cols = [_rgb(m["color"]) for m in model["materials"]]
    glow = [bool(m.get("glow")) for m in model["materials"]]
    w = (sz if view == "side" else sx) * scale
    img = Image.new("RGBA", (w, sy * scale), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    best = {}
    for (x, y, z), m in cells.items():
        key = (z, y) if view == "side" else (sx - 1 - x, y)
        depth = x if view == "side" else z
        if key not in best or depth > best[key][0]:
            best[key] = (depth, (x, y, z), m)
    far = (sx if view == "side" else sz) - 1
    for (u, y), (depth, c, m) in best.items():
        if silhouette is not None:
            col = silhouette
        else:
            f = max(0.7, 1.0 - 0.035 * (far - depth))
            if (c[0], c[1] + 1, c[2]) not in cells:
                f *= 1.10
            if (c[0], c[1] - 1, c[2]) not in cells:
                f *= 0.86
            col = _mul(cols[m], 1.2 if glow[m] else f)
        px = u * scale
        py = (sy - 1 - y) * scale
        dr.rectangle([px, py, px + scale - 1, py + scale - 1], fill=col + (255,))
    o = model["origin"]
    return img, (sy - o[1]) * scale, ((o[2] if view == "side" else sx - o[0]) * scale)


def iso(model, scale, gg=None):
    gg = gg or _gear_grids()
    colors = {i: m["color"] for i, m in enumerate(model["materials"])}
    glow = {i for i, m in enumerate(model["materials"]) if m.get("glow")}
    cells = {(v[2], v[0], v[1]): v[3] for v in model["voxels"]}
    return gg.render_iso(cells, colors, scale, glow)


def triptych(model, scale, on_ground=True, with_person=True, gg=None):
    """Front, side and three-quarter views on grass, each with the person beside it when asked."""
    from PIL import Image, ImageDraw
    pad = 2 * scale
    man = person()
    tiles = []
    for view in ("front", "side"):
        img, base, _ = ortho(model, view, scale)
        pm, pbase, _ = ortho(man, view, scale)
        above = max(base, pbase if with_person else 0)
        below = max(img.height - base, 0)
        w = img.width + (pm.width + pad if with_person else 0)
        tile = Image.new("RGBA", (w + 2 * pad, above + below + 2 * pad), GRASS + (255,))
        if on_ground:
            ImageDraw.Draw(tile).rectangle([0, pad + above, tile.width, tile.height], fill=GROUND + (255,))
        x = pad
        if with_person:
            tile.alpha_composite(pm, (x, pad + above - pbase))
            x += pm.width + pad
        tile.alpha_composite(img, (x, pad + above - base))
        tiles.append(tile)
    parts = [(model, (0, 0, 0))]
    if with_person:
        parts.append((man, (model["size"][0] - model["origin"][0] + 10, 0, 0)))
    q = iso(place(parts) if with_person else model, max(3, int(scale * 0.8)), gg)
    tile = Image.new("RGBA", (q.width + 2 * pad, q.height + 2 * pad), GRASS + (255,))
    tile.alpha_composite(q, (pad, pad))
    tiles.append(tile)
    return tiles


def sheet(title, rows, path, note=""):
    """rows = [(label, [tile, tile, tile])]. Writes a 256-colour PNG."""
    from PIL import Image, ImageDraw
    gap = 10
    head = 30
    label_h = 16
    col_w = [max(r[1][i].width for r in rows) for i in range(3)]
    width = sum(col_w) + gap * 4
    height = head + sum(max(t.height for t in r[1]) + label_h + gap for r in rows) + gap
    img = Image.new("RGBA", (max(width, 420), height), PAPER + (255,))
    dr = ImageDraw.Draw(img)
    dr.text((gap, 6), title, fill=INK + (255,))
    if note:
        dr.text((gap, 17), note, fill=_mul(INK, 0.75) + (255,))
    y = head
    for label, tiles in rows:
        row_h = max(t.height for t in tiles)
        dr.text((gap, y), label, fill=INK + (255,))
        x = gap
        for i, t in enumerate(tiles):
            bg = Image.new("RGBA", (col_w[i], row_h), GRASS + (255,))
            img.alpha_composite(bg, (x, y + label_h))
            img.alpha_composite(t, (x + (col_w[i] - t.width) // 2, y + label_h + row_h - t.height))
            x += col_w[i] + gap
        y += row_h + label_h + gap
    save(img, path)
    return path


def save(img, path):
    from PIL import Image
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    img.convert("RGB").quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(path, optimize=True)


def lineup(models, path, scale=5, title="side silhouettes at one scale, beside a 26-voxel person"):
    """Every named model's side view at one scale on one ground line, in colour and as a flat silhouette."""
    from PIL import Image, ImageDraw
    man = person()
    pad = 3 * scale
    entries = [("person", man)] + list(models)
    per_row = []
    row = []
    w = pad
    for name, m in entries:
        tw = max(m["size"][2] * scale, 6 * len(name)) + pad
        if w + tw > 1800 and row:
            per_row.append(row)
            row = []
            w = pad
        row.append((name, m))
        w += tw
    per_row.append(row)
    bands = []
    for row in per_row:
        tall = max(m["size"][1] - m["origin"][1] for _, m in row) * scale
        for sil in (None, (24, 26, 24)):
            band = Image.new("RGBA", (1800, tall + 2 * pad + 14), (GRASS if sil is None else (196, 190, 172)) + (255,))
            dr = ImageDraw.Draw(band)
            base = pad + tall
            dr.rectangle([0, base, band.width, band.height], fill=(GROUND if sil is None else (150, 144, 128)) + (255,))
            x = pad
            for name, m in row:
                im, b, _ = ortho(m, "side", scale, silhouette=sil)
                band.alpha_composite(im, (x, base - b))
                dr.text((x, base + 2), name, fill=(INK if sil is None else (30, 30, 30)) + (255,))
                x += max(im.width, 6 * len(name)) + pad
            bands.append(band)
    img = Image.new("RGBA", (1800, 22 + sum(b.height for b in bands)), PAPER + (255,))
    ImageDraw.Draw(img).text((8, 5), title, fill=INK + (255,))
    y = 22
    for b in bands:
        img.alpha_composite(b, (0, y))
        y += b.height
    save(img, path)
    return path
