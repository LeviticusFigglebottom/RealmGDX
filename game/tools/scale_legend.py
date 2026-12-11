"""Adds titles and colour keys to the raw scale maps (docs/SCALE.md, docs/WALKABILITY.md).

Inputs (one folder): walk_map_v1_raw.png, walk_map_v2_raw.png from
  SCALE_OUT=<dir> godot --headless --path game --script res://tools/scale_audit.gd -- region [v2]
and coverage_legacy_raw.png, coverage_release_raw.png from
  godot --path spikes/rig --script res://tools/scale_shots.gd -- out=<dir> [legacy]
Writes walk_map.png and collision_coverage.png (before | after, with a key) into the output folder.
Run: python game/tools/scale_legend.py <raw dir> <out dir>
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont


def font(size):
    for name in ("arial.ttf", "DejaVuSans.ttf", "segoeui.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def rgb(r, g, b):
    return (round(r * 255), round(g * 255), round(b * 255))


def pair(left, right, titles, key, note, scale=1):
    a = Image.open(left).convert("RGB")
    b = Image.open(right).convert("RGB")
    if scale != 1:
        a = a.resize((a.width * scale, a.height * scale), Image.NEAREST)
        b = b.resize((b.width * scale, b.height * scale), Image.NEAREST)
    pad = 16
    title_h = 40
    rows = (len(key) + 1) // 2
    key_h = 30 * rows + 50
    w = a.width + b.width + pad * 3
    h = title_h + max(a.height, b.height) + key_h + pad * 2
    img = Image.new("RGB", (w, h), (245, 243, 238))
    d = ImageDraw.Draw(img)
    ft = font(22)
    fk = font(17)
    d.text((pad, pad), titles[0], fill=(20, 20, 20), font=ft)
    d.text((pad * 2 + a.width, pad), titles[1], fill=(20, 20, 20), font=ft)
    img.paste(a, (pad, pad + title_h))
    img.paste(b, (pad * 2 + a.width, pad + title_h))
    y0 = pad + title_h + max(a.height, b.height) + 14
    col_w = (w - pad * 2) // 2
    for i, (c, label) in enumerate(key):
        x = pad + (i % 2) * col_w
        y = y0 + (i // 2) * 30
        if c == "outline":
            d.rectangle([x, y, x + 22, y + 22], outline=rgb(0.2, 0.5, 1.0), width=3)
        else:
            d.rectangle([x, y, x + 22, y + 22], fill=c, outline=(60, 60, 60))
        d.text((x + 32, y + 1), label, fill=(20, 20, 20), font=fk)
    d.text((pad, y0 + rows * 30 + 6), note, fill=(70, 70, 70), font=fk)
    return img


def main():
    src = Path(sys.argv[1])
    out = Path(sys.argv[2])
    walk_key = [
        (rgb(0.3, 0.75, 0.3), "capsule reachable from the spawn, open ground"),
        (rgb(0.1, 0.5, 0.15), "capsule reachable from the spawn, inside the forest"),
        (rgb(0.9, 0.75, 0.2), "capsule fits here, but cut off from the spawn"),
        (rgb(0.45, 0.35, 0.2), "forest column too tight for the capsule's centre"),
        (rgb(0.8, 0.1, 0.1), "solid in the body band (trunk, rock, wall, deep water)"),
        (rgb(0.25, 0.25, 0.25), "not standable (cliff face, steep step)"),
        ("outline", "v1 only: proto-0.1's collision rectangle"),
    ]
    pair(src / "walk_map_v1_raw.png", src / "walk_map_v2_raw.png",
         ("Before: v1 region (proto-0.1)", "After: v2 region (release)"), walk_key,
         "1 pixel = 1 voxel (1/16 m). Capsule 26 tall, radius 4.5, step 4; flood from the spawn.").save(out / "walk_map.png")
    cov_key = [
        (rgb(0.1, 0.7, 0.2), "collision, top at the voxel ground (shade = height)"),
        (rgb(0.9, 0.8, 0.1), "collision under non-solid cover (leaves, grass)"),
        (rgb(0.85, 0.1, 0.1), "NO collision: the player falls through here"),
        ((255, 255, 255), "spawn"),
    ]
    pair(src / "coverage_legacy_raw.png", src / "coverage_release_raw.png",
         ("Before: proto-0.1 export (84.8 % no collision)", "After: release (0 % no collision)"), cov_key,
         "Downward ray every 2 voxels over the 768 x 704 voxel region once the background build is done.",
         scale=2).save(out / "collision_coverage.png")


if __name__ == "__main__":
    main()
