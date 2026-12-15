#!/usr/bin/env python3
"""Palette-reduce UI audit screenshots for the repo (docs/visual-audit/ui/before, after).

A 1920x1080 RGB capture is 2-4 MB; as a 256-colour PNG it is 250-450 KB and still shows layout, type and
contrast, which is what the audit images are for.

  python -I -B tools/ui_art/quantize_shots.py <out dir> <png> [<png> ...]
  python -I -B tools/ui_art/quantize_shots.py <out dir> --map <src.png>=<name.png> [...]

Each source is written to <out dir> under its own name, or under the name given after '='. Deterministic:
median-cut palette, no dithering.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image


def quantize(src: Path, dst: Path) -> int:
    img = Image.open(src).convert("RGB")
    pal = img.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    dst.parent.mkdir(parents=True, exist_ok=True)
    pal.save(dst, optimize=True)
    return dst.stat().st_size


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 2
    out = Path(argv[0])
    args = [a for a in argv[1:] if a != "--map"]
    total = 0
    for a in args:
        src_s, _, name = a.partition("=")
        src = Path(src_s)
        if not src.is_file():
            print(f"quantize_shots: missing {src}")
            return 1
        total += quantize(src, out / (name or src.name))
    print(f"quantize_shots: {len(args)} images, {total // 1024} KB -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
