"""Cloud DB: what the land about a great dragon's roost shows (docs/cloud/db/MOUTHS.md), 1 voxel = 1/16 m: trees burnt standing, a
trunk burnt down, the ribs and the skull of a beast of the herd, a fence somebody gave up. Same moves and rules as aip_squares.py."""
import math

from aip_places import PAL as PLACES_PAL, _one_piece
from aip_sculpt import Sculpt, hash3
from aip_things import disc_cells

PAL = dict(PLACES_PAL)
PAL.update({"char": ("#1f1b18", "WOOD"), "char_m": ("#2c2621", "WOOD"), "bone_d": ("#a3987f", "STONE")})


def _s():
    s = Sculpt(PAL, 0.0)
    s.meta["kind"] = "station"
    s.meta["stance"] = "ground"
    return s


def _scorched(s, r, salt):
    """The ground under it: ash and black earth, ragged at the rim."""
    for (a, b, d) in disc_cells(r):
        if d < r * 0.6 or hash3(a // 2, 0, b // 2, salt) % 3:
            s.put(a, 0, b, "ash" if hash3(a // 2, 1, b // 2, salt) % 4 == 0 else "char")


def _trunk(s, high, thick, lean, salt):
    for y in range(1, high):
        t = y / float(high)
        r = thick * (1.0 - 0.55 * t) + (1.6 if y < 4 else 0.0)
        cx, cz = lean[0] * t * t, lean[1] * t * t
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            for z in range(int(cz - r) - 1, int(cz + r) + 2):
                if (x + 0.5 - cx) ** 2 + (z + 0.5 - cz) ** 2 <= r * r:
                    s.put(x, y, z, ("char", "char_m", "char", "char_l")[hash3(x // 2, y // 5, z // 2, salt) % 4])


def _bough(s, a, b, salt):
    """Two voxels thick where it leaves the trunk, one at its broken end."""
    s.polyline([a, tuple((p + q) / 2.0 + (0, 1.5, 0)[i] for i, (p, q) in enumerate(zip(a, b))), b], "char_m")
    m = tuple((p * 2 + q) / 3.0 for p, q in zip(a, b))
    s.line((a[0], a[1] - 1, a[2]), (m[0], m[1] - 1, m[2]), "char")


def burnt_tree():
    """Burnt standing: a black trunk four metres high, snapped at the top, five boughs left without a twig."""
    s = _s()
    _scorched(s, 15.0, 3)
    _trunk(s, 58, 4.6, (5.0, -3.0), 5)
    for k, (y, ang, ln, up) in enumerate(((24, 0.4, 15, 9), (31, 2.5, 14, 10), (38, 4.3, 13, 9), (44, 1.4, 11, 10), (50, 3.4, 8, 7))):
        t = y / 58.0
        cx, cz = 5.0 * t * t, -3.0 * t * t
        _bough(s, (cx, y, cz), (cx + ln * math.cos(ang), y + up, cz + ln * math.sin(ang)), k)
    return s


def burnt_snag():
    """Burnt through: a stub as high as a man, split, the rest of it lying beside it on the ground."""
    s = _s()
    _scorched(s, 17.0, 11)
    _trunk(s, 27, 4.8, (-2.0, 1.0), 9)
    s.box(-3, 18, -1, 0, 27, 1, None)
    for x in range(4, 34):
        r = 3.4 - 0.05 * x
        for y in range(0, 7):
            for z in range(3, 13):
                if (y + 0.5 - r) ** 2 + (z + 0.5 - 8 - x * 0.05) ** 2 <= r * r:
                    s.put(x, y, z, "char_m" if hash3(x // 3, y, z // 2, 7) % 3 else "char_l")
    s.box(2, 0, 3, 5, 2, 8, "char")
    return s


def herd_bones():
    """What is left of an ox: the spine along the ground, ribs on both sides, the skull with its horns a little apart, black grass."""
    s = _s()
    _scorched(s, 13.0, 17)
    for z in range(-15, 13):
        s.box(-1, 1, z, 0, 2 + (z % 3 == 0), z, "bone" if z % 3 else "bone_d")
    for k in range(6):
        z = -9 + k * 3
        r = 6.5 - abs(k - 2.5) * 0.7
        for side in (-1, 1):
            if k == 4 and side == 1:
                continue                                    # (one is gone)
            pts = [(side * r * math.sin(a), 2 + r * (1.0 - math.cos(a)) * 1.05, z) for a in (0.0, 0.5, 1.0, 1.6, 2.1)]
            for p, q in zip(pts, pts[1:]):
                s.line(p, q, "bone" if (k + side) % 2 else "bone_d")
    s.rounded(-3, 0, 13, 2, 5, 19, "bone")                      # the skull
    s.box(-2, 0, 20, 1, 3, 23, "bone_d")
    s.box(-3, 3, 19, -3, 4, 19, "dark")
    s.box(2, 3, 19, 2, 4, 19, "dark")
    s.polyline([(-3, 4, 15), (-7, 5, 15), (-9, 8, 16)], "bone_d")
    s.polyline([(2, 4, 15), (6, 5, 15), (8, 8, 16)], "bone_d")
    return s


def burnt_fence():
    """A pasture nobody goes back to: four posts, the rails burnt through between them."""
    s = _s()
    for x in range(-30, 31):
        s.box(x, 0, -2 + hash3(x // 3, 0, 1, 5) % 2, x, 0, 2, "char" if hash3(x // 2, 0, 0, 3) % 4 else "ash")
    for k, x in enumerate((-29, -10, 9, 28)):
        s.box(x, 1, -1, x + 1, (17, 14, 9, 16)[k], 0, "char_m")
    s.box(-28, 11, -1, -15, 12, -1, "char_l")
    s.box(-28, 6, -1, -10, 7, -1, "char_m")
    s.box(15, 12, -1, 28, 13, -1, "char_l")
    s.line((9, 7, -1), (2, 1, -1), "char_m")
    return s


def build():
    out = {"burnt_tree": burnt_tree(), "burnt_snag": burnt_snag(), "herd_bones": herd_bones(), "burnt_fence": burnt_fence()}
    return {k: _one_piece(s) for k, s in out.items()}


SHEETS = [("lair_land", "The land about a dragon's roost: burnt trees, bones, a fence given up", ["burnt_tree", "burnt_snag", "herd_bones", "burnt_fence"])]
