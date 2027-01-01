"""The game's files of the menu's pictures, from what res://scenes/menu/tools/menu_pictures.gd took.

    python tools/menu_pictures/pack.py <dir of the taken pictures> [id ...]

For every row of game/scenes/menu/pictures/pictures.json whose <id>.png lies there: <id>.jpg for the cards, and for a row with
"title": true also <id>_large.jpg and <id>_near.jpg (how near everything is, white = 3 m from the lens, linear). Needs Pillow.
"""
import json
import pathlib
import sys

from PIL import Image, ImageFilter

GAME = pathlib.Path(__file__).resolve().parents[2] / "game" / "scenes" / "menu" / "pictures"
CARD = (768, 432)
NEAR = (640, 360)


def linear(v: int) -> int:
    """The camera wrote nearness as a colour of the screen (sRGB); the title's shader wants the number."""
    c = v / 255.0
    return round(255.0 * (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4))


def pack(taken: pathlib.Path, only: list[str]) -> int:
    done = 0
    for row in json.loads((GAME / "pictures.json").read_text(encoding="utf-8"))["pictures"]:
        pid = row["id"]
        src = taken / f"{pid}.png"
        if (only and pid not in only) or not src.exists():
            continue
        img = Image.open(src).convert("RGB")
        img.resize(CARD, Image.LANCZOS).save(GAME / f"{pid}.jpg", quality=88, optimize=True)
        if row.get("title"):
            img.save(GAME / f"{pid}_large.jpg", quality=90, optimize=True)
            near = Image.open(taken / f"{pid}_near.png").convert("L").resize(NEAR, Image.LANCZOS)
            # A little wider than the things themselves, so that an edge moves with what it belongs to.
            near.filter(ImageFilter.MaxFilter(3)).point([linear(v) for v in range(256)]).save(GAME / f"{pid}_near.jpg", quality=95)
        done += 1
        print("packed", pid)
    return done


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    if pack(pathlib.Path(sys.argv[1]), sys.argv[2:]) == 0:
        sys.exit("nothing packed: no <id>.png of the list lies there")
