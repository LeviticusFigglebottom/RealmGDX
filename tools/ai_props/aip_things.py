"""Carts, furniture, market goods and held tools as voxel sculpts (1 voxel = 1/16 m; worked tools 1/64 m, `voxel_m`).

Vehicles and furniture stand on y = 0 with their origin on the ground under the middle. Held tools: origin = the
fist, +z out of the top of the fist (the VoxelRig weapon frame); heads, blades and hanging things go toward -y.
Wood is laid board by board, each board its own tone, with one dark seam colour (STYLE_RULES J2, J4)."""
import math

from aip_sculpt import Sculpt, hash3

PAL = {
    "wood": ("#6b4a2c", "WOOD"), "wood_d": ("#523720", "WOOD"), "wood_l": ("#86683f", "WOOD"), "seam": ("#2a1c10", "WOOD"),
    "iron": ("#3a3c40", "METAL"), "iron_d": ("#2a2b2f", "METAL"), "steel": ("#7f8388", "METAL"), "tin": ("#8a8c8c", "METAL"),
    "canvas": ("#b7a784", "CLOTH"), "canvas_d": ("#9b8b69", "CLOTH"), "canvas_s": ("#847558", "CLOTH"),
    "rope": ("#a8946a", "CLOTH"), "straw": ("#a8934f", "LEAF"), "straw_d": ("#86733a", "LEAF"),
    "leather": ("#583a25", "WOOD"), "wicker": ("#96773f", "WOOD"), "wicker_d": ("#76592b", "WOOD"),
    "apple": ("#8f3a2c", "MATTE"), "green": ("#6a7d45", "LEAF"), "green_d": ("#52653a", "LEAF"),
    "turnip": ("#cbbd9f", "MATTE"), "turnip_p": ("#7b5a6a", "MATTE"), "loaf": ("#a9783f", "MATTE"), "loaf_d": ("#8a5d2c", "MATTE"),
    "sack": ("#a08f70", "CLOTH"), "sack_d": ("#84745a", "CLOTH"), "soup": ("#a4763a", "MATTE"),
    "foam": ("#d9d2bd", "MATTE"), "page": ("#cfc2a1", "CLOTH"), "red": ("#6f2a24", "CLOTH"),
    "crust": ("#7d4f24", "MATTE"), "crumb": ("#c7a873", "MATTE"), "cheese": ("#bf9a52", "MATTE"), "rind": ("#94672c", "MATTE"),
    "clay": ("#7f5a42", "MATTE"), "clay_d": ("#614433", "MATTE"), "roast": ("#6d3f27", "MATTE"), "roast_d": ("#4d2b1c", "MATTE"),
    "brass": ("#8f7440", "METAL"), "water": ("#3f5560", "GLASS"),
    "glow": ("#ffb84d", "MATTE", True), "glass": ("#c9a257", "GLASS"),
}
TONES = ("wood", "wood_d", "wood_l", "wood")


def boards(s, x0, y0, z0, x1, y1, z1, across, width, seed=0, tones=TONES, seams=False):
    """A boarded panel: the box is cut into boards `width` voxels wide across axis `across` (0 x, 1 y, 2 z); each
    board takes its own tone. With seams, the last voxel row of every board is the dark seam colour."""
    lo = (x0, y0, z0)
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                i = ((x, y, z)[across] - lo[across])
                b = i // width
                tone = tones[hash3(b, seed, 7, 3) % len(tones)]
                if seams and i % width == width - 1 and (x, y, z)[across] != (x1, y1, z1)[across]:
                    tone = "seam"
                s.put(x, y, z, tone)


def disc_cells(r, r_in=0.0):
    out = []
    n = int(math.ceil(r))
    for a in range(-n, n):
        for b in range(-n, n):
            d = math.hypot(a + 0.5, b + 0.5)
            if r_in <= d <= r:
                out.append((a, b, d))
    return out


def _thing(kind, stance="ground"):
    s = Sculpt(PAL)
    s.meta["kind"] = kind
    s.meta["stance"] = stance
    return s


# ------------------------------------------------------------------ wheels and vehicles

def wheel(r=8):
    """A spoked wheel, origin at the hub, the axle along x; two voxels thick with a longer nave."""
    s = _thing("part", "part")
    for (a, b, d) in disc_cells(r, r - 1.75):
        s.box(-1, a, b, 0, a, b, "iron_d" if d > r - 0.85 else "wood_d")            # iron tyre on the felloe
    for k in range(8 if r > 6 else 6):
        ang = k * (2 * math.pi / (8 if r > 6 else 6)) + 0.2
        for x in (-1, 0):
            s.line((x + 0.5, math.sin(ang) * 1.0, math.cos(ang) * 1.0), (x + 0.5, math.sin(ang) * (r - 1.2), math.cos(ang) * (r - 1.2)), "wood_l")
    for (a, b, d) in disc_cells(2.0):
        s.box(-2, a, b, 1, a, b, "wood")
    s.box(-2, -1, -1, 1, 0, 0, "iron")                                               # axle end and linchpin
    return s


def _sack(s, x0, y0, z0, x1, y1, z1, mat="sack", tie=True):
    s.rounded(x0, y0, z0, x1, y1, z1, mat, 1)
    if tie:
        s.box(x0 + 1, y1 - 1, (z0 + z1) // 2, x1 - 1, y1 - 1, (z0 + z1) // 2, "rope")


def _barrel_at(s, cx, y0, cz, r=3, h=9, lying=False):
    """A small cask standing at (cx, y0, cz)."""
    for y in range(h):
        rr = r + (0.5 if 1 < y < h - 2 else 0.0)
        for (a, b, d) in disc_cells(rr):
            hoop = y in (1, h - 2)
            s.put(cx + a, y0 + y, cz + b, "iron_d" if (hoop and d > rr - 1.1) else TONES[hash3(int(math.atan2(b + 0.5, a + 0.5) * 2.2), cx, cz, 5) % 3])
    for (a, b, d) in disc_cells(r - 1.1):
        s.put(cx + a, y0 + h - 1, cz + b, None)
    for (a, b, d) in disc_cells(r - 1.1):
        s.put(cx + a, y0 + h - 2, cz + b, "wood_d")


def cart_body():
    """A two-wheeled farm cart: boarded bed, staved rail sides, a load under a tarpaulin, shafts for one mule.
    The axle is at z = 0, y = 8 (wheel radius 8); hubs at x = +13 and -13."""
    s = _thing("vehicle", "part")
    y = 11
    boards(s, -10, y, -18, 9, y, 17, 0, 4, 1, seams=True)                            # bed
    for x in (-9, 7):                                                                # sills
        s.box(x, y - 2, -17, x + 1, y - 1, 16, "wood_d")
    s.box(-12, 7, -1, 11, 8, 0, "wood_d")                                            # axle tree
    s.box(-10, 9, -2, 9, 9, 1, "wood")                                               # bolster
    s.box(-12, 7, -1, -11, 8, 0, "iron")
    s.box(10, 7, -1, 11, 8, 0, "iron")
    for x in (-10, 9):                                                               # sides: a low board, staves, a top rail
        boards(s, x, y + 1, -18, x, y + 3, 17, 1, 2, 3 + x, seams=False)
        for z in (-18, -12, -6, 0, 6, 12, 17):
            s.box(x, y + 1, z, x, y + 8, z, "wood_d")
        s.box(x, y + 7, -18, x, y + 7, 17, "wood_l")
        s.box(x, y + 8, -18, x, y + 8, -18, "wood_d")
    boards(s, -9, y + 1, -18, 8, y + 4, -18, 1, 2, 9)                                # tailboard
    s.box(-9, y + 4, -18, 8, y + 4, -18, "wood_l")
    boards(s, -9, y + 1, 17, 8, y + 3, 17, 1, 2, 11)                                 # front board
    # The load: sacks, a cask, a crate of turnips, a tarpaulin roped over the back half.
    _sack(s, -8, y + 1, -16, -2, y + 5, -10)
    _sack(s, 0, y + 1, -16, 7, y + 4, -9, "sack_d")
    _sack(s, -5, y + 5, -15, 3, y + 8, -10)
    s.rounded(-9, y + 5, -17, 8, y + 9, -5, "canvas", 2)                             # tarpaulin
    s.box(-8, y + 1, -17, 7, y + 5, -6, "canvas_d")
    _sack(s, -8, y + 1, -16, -2, y + 4, -10)
    s.box(-9, y + 9, -12, 8, y + 9, -12, "rope")
    s.box(-9, y + 5, -12, -9, y + 9, -12, "rope")
    s.box(8, y + 5, -12, 8, y + 9, -12, "rope")
    s.patches("canvas", "canvas_d", 30, 3, 2)
    _barrel_at(s, -5, y + 1, 2)
    _barrel_at(s, 4, y + 1, 0)
    boards(s, -8, y + 1, 8, -1, y + 5, 14, 1, 2, 5, seams=True)                      # crate
    s.box(-7, y + 5, 9, -2, y + 5, 13, "turnip")
    for (x, z) in ((-6, 10), (-3, 12), (-4, 9)):
        s.put(x, y + 5, z, "turnip_p")
        s.put(x, y + 6, z, "green")
    _sack(s, 1, y + 1, 7, 7, y + 5, 14, "sack")
    s.box(2, y + 6, 9, 5, y + 6, 12, "green_d")                                      # a bundle of greens on the sack
    s.box(3, y + 6, 10, 4, y + 7, 11, "green")
    # Shafts, rising to the mule's shoulder; a prop stick hangs under the front.
    for x in (-9, 8):
        s.box(x, y - 1, 17, x, y, 20, "wood_l")
        s.line((x + 0.5, y + 0.5, 20.5), (x + 0.5, y + 3.5, 46.5), "wood_l")
        s.line((x + 0.5, y - 0.5, 20.5), (x + 0.5, y + 2.5, 46.5), "wood_l")
        s.box(x, y + 2, 45, x, y + 3, 46, "iron")
    s.box(-9, y, 22, 8, y, 22, "wood_d")                                             # crossbar
    s.box(-1, 2, 15, 0, y - 1, 15, "wood_d")                                         # prop stick
    s.markers = {"hub_r": (13, 8, 0), "hub_l": (-13, 8, 0), "hitch": (0, 13, 34)}
    return s


def wagon_body():
    """A four-wheeled carrier's wagon under a canvas tilt: boarded box, five hoops, a seat at the open front, a
    draught pole. Rear axle at z = -16 (wheel radius 8), front axle at z = 17 (wheel radius 6)."""
    s = _thing("vehicle", "part")
    y = 13                                                                           # bed
    boards(s, -11, y, -26, 10, y, 25, 0, 4, 2, seams=True)
    for x in (-10, 8):
        s.box(x, y - 2, -25, x + 1, y - 1, 24, "wood_d")
    s.box(-1, y - 3, -16, 0, y - 3, 17, "wood_d")                                    # reach pole
    for (z, hy) in ((-16, 8), (17, 6)):                                              # axles and bolsters
        s.box(-13, hy - 1, z - 1, 12, hy, z, "wood_d")
        s.box(-13, hy - 1, z - 1, -12, hy, z, "iron")
        s.box(11, hy - 1, z - 1, 12, hy, z, "iron")
        s.box(-10, hy + 1, z - 2, 9, y - 3, z + 1, "wood")
    for x in (-11, 10):                                                              # box sides
        boards(s, x, y + 1, -26, x, y + 7, 25, 1, 2, 5 + x, seams=True)
        for z in (-26, -16, -6, 4, 14, 25):
            s.box(x, y + 1, z, x, y + 8, z, "wood_d")
        s.box(x, y + 8, -26, x, y + 8, 25, "wood_l")
    boards(s, -10, y + 1, -26, 9, y + 6, -26, 1, 2, 7, seams=True)                   # tailboard
    boards(s, -10, y + 1, 25, 9, y + 4, 25, 1, 2, 8)                                 # footboard
    # Tilt: hoops and canvas from the tail to the seat, open at the front.
    prof = []
    for i in range(0, 91, 2):
        a = math.radians(i)
        prof.append((int(round(11 * math.cos(a))), int(round(15 * math.sin(a)))))
    prof = sorted(set(prof))
    hoops = (-25, -14, -3, 8, 18)
    for z in range(-26, 19):
        for (dx, dy) in prof:
            sag = 1 if (dy >= 12 and min(abs(z - h) for h in hoops) >= 3) else 0   # the canvas sags between hoops
            for dy2 in range(dy - sag, dy - sag + 1):
                seam = z in hoops
                mat = "canvas_d" if seam else "canvas"
                s.put(dx - 1 if dx > 0 else 0, y + 9 + dy2, z, mat)
                s.put(-dx, y + 9 + dy2, z, mat)
    # Fill gaps so the skin is face-connected: every column between successive profile points.
    for z in range(-26, 19):
        for x in range(-11, 11):
            ys = [k[1] for k in s.cells if k[0] == x and k[2] == z and k[1] >= y + 9]
            if not ys:
                continue
            for nx in (x - 1, x + 1):
                ys2 = [k[1] for k in s.cells if k[0] == nx and k[2] == z and k[1] >= y + 9]
                if ys2 and min(ys) > max(ys2) + 1:
                    for yy in range(max(ys2) + 1, min(ys)):
                        s.put(x, yy, z, "canvas_d" if z in hoops else "canvas")
    s.patches("canvas", "canvas_d", 22, 4, 5)
    s.recolor("canvas_s", lambda x, yy, z, m: yy <= y + 11 and hash3(x // 2, 0, z // 5, 9) % 100 < 35, only=("canvas", "canvas_d"))
    for (dx, dy) in prof:                                                            # tail curtain, drawn in to a dark gap
        for x in range(-dx, dx):
            if abs(x + 0.5) > 2.2 or dy > 11:
                s.put(x, y + 9 + dy, -26, "canvas_d" if (x + dy) % 4 == 0 else "canvas")
            else:
                s.put(x, y + 9 + dy, -26, "seam")
    for z in hoops:                                                                  # hoop feet down the outside of the box
        for x in (-12, 11):
            s.box(x, y + 6, z, x, y + 9, z, "wood_l")
    for z in (-20, -8, 2, 13):                                                       # lashings
        for x in (-12, 11):
            s.put(x, y + 9, z, "rope")
    # Seat, and a little of the load showing behind it.
    s.box(-10, y + 5, 20, 9, y + 5, 23, "wood_l")
    s.box(-10, y + 1, 20, -10, y + 4, 20, "wood_d")
    s.box(9, y + 1, 20, 9, y + 4, 20, "wood_d")
    s.box(-10, y + 6, 19, 9, y + 9, 19, "wood")                                      # seat back
    _barrel_at(s, -6, y + 1, 14)
    _sack(s, 0, y + 1, 11, 7, y + 6, 17)
    s.box(-9, y + 1, 21, 9, y + 1, 24, "wood_d")
    # Draught pole and swingletree.
    s.box(-1, 5, 18, 0, 6, 52, "wood_l")
    s.box(-1, 5, 51, 0, 6, 52, "iron")
    s.box(-8, 6, 27, 7, 6, 27, "wood_d")
    s.box(-8, 5, 27, -8, 6, 28, "iron")
    s.box(7, 5, 27, 7, 6, 28, "iron")
    s.box(-4, 7, 16, 3, y - 1, 18, "wood_d")                                         # fore carriage
    s.markers = {"hub_rr": (14, 8, -16), "hub_rl": (-14, 8, -16), "hub_fr": (14, 6, 17), "hub_fl": (-14, 6, 17), "hitch": (0, 6, 40)}
    return s


# ------------------------------------------------------------------ furniture and market goods

def bench():
    """A board bench: the seat top is 7 voxels up (the rig's sit pose)."""
    s = _thing("furniture")
    boards(s, -9, 6, -3, 8, 6, 2, 2, 3, 4)
    s.box(-9, 6, -1, 8, 6, -1, "seam")
    for x in (-7, 6):                                                                # board ends with a cut foot
        s.box(x, 0, -2, x, 5, 1, "wood_d")
        s.box(x, 0, -1, x, 1, 0, None)
    s.box(-6, 3, -1, 5, 4, -1, "wood")                                               # stretcher, pegged through
    s.box(-8, 3, -1, -8, 4, -1, "wood_l")
    s.box(7, 3, -1, 7, 4, -1, "wood_l")
    s.put(3, 6, 1, "wood_d")                                                         # a knot
    return s


def stool():
    s = _thing("furniture")
    for (a, b, d) in disc_cells(3.1):
        s.put(a, 6, b, "wood_l" if d > 2.2 else "wood")
        if d < 2.3:
            s.put(a, 5, b, "wood_d")
    # Four straight turned legs under the rim, tied by two crossed stretchers. A splayed leg drawn in whole
    # voxels steps sideways and reads as bent, so the legs stand plumb.
    for (x, z) in ((-2, -2), (1, -2), (-2, 1), (1, 1)):
        s.box(x, 0, z, x, 5, z, "wood_d")
    s.box(-2, 2, -2, 1, 2, -2, "wood")
    s.box(-2, 2, 1, 1, 2, 1, "wood")
    s.box(-2, 3, -2, -2, 3, 1, "wood")
    s.box(1, 3, -2, 1, 3, 1, "wood")
    return s


def table():
    """A trestle table, top 12 voxels up: a boarded top on two A-frames tied by a pegged stretcher."""
    s = _thing("furniture")
    boards(s, -14, 11, -7, 13, 11, 6, 2, 4, 6, seams=False)
    for z in (-4, 0, 3):
        s.box(-14, 11, z, 13, 11, z, "wood_d" if z else "seam")
    s.box(-12, 10, -6, -11, 10, 5, "wood_d")                                         # battens under the top
    s.box(10, 10, -6, 11, 10, 5, "wood_d")
    for x in (-11, 10):
        for z in (-6, 5):
            s.line((x + 0.5, 0.5, z + 0.5), (x + 0.5, 9.5, (-1 if z < 0 else 0) + 0.5), "wood")
        s.box(x, 0, -6, x, 0, -5, "wood")
        s.box(x, 0, 4, x, 0, 5, "wood")
        s.box(x, 4, -3, x, 4, 2, "wood_d")
    s.box(-12, 4, -1, 11, 4, 0, "wood_l")                                            # stretcher
    s.box(-13, 4, -1, -13, 5, 0, "wood_d")                                           # wedges
    s.box(12, 4, -1, 12, 5, 0, "wood_d")
    return s


def crate():
    """A slatted market crate of turnips and cabbages."""
    s = _thing("goods")
    s.box(-5, 0, -4, 4, 0, 3, "wood_d")
    for y in (1, 3, 5):
        for (x0, z0, x1, z1) in ((-5, -4, 4, -4), (-5, 3, 4, 3), (-5, -4, -5, 3), (4, -4, 4, 3)):
            s.box(x0, y, z0, x1, y + 1, z1, TONES[(y + x0 + z0) % 3])
    for y in (2, 4):
        for (x0, z0, x1, z1) in ((-5, -4, 4, -4), (-5, 3, 4, 3), (-5, -4, -5, 3), (4, -4, 4, 3)):
            s.box(x0, y, z0, x1, y, z1, "seam")
    for (x, z) in ((-5, -4), (4, -4), (-5, 3), (4, 3)):
        s.box(x, 0, z, x, 7, z, "wood_d")
    s.box(-4, 1, -3, 3, 5, 2, "turnip")
    s.blob((-2.0, 6.0, -1.0), (2.3, 2.0, 2.3), "green")                              # two cabbages
    s.blob((1.8, 5.8, 0.6), (2.1, 1.9, 2.1), "green_d")
    s.put(-2, 7, -1, "green_d")
    s.put(1, 7, 0, "green")
    for (x, z) in ((2, -3), (-4, 1), (0, 2), (3, -2)):
        s.put(x, 6, z, "turnip_p")
    s.put(-4, 6, 2, "turnip")
    s.put(3, 6, -3, "turnip")
    return s


def basket_goods():
    """A wide wicker basket of loaves and apples, standing on the ground, with a hoop handle."""
    s = _thing("goods")
    for y in range(0, 6):
        r = 3.6 + 0.35 * y
        for (a, b, d) in disc_cells(r, 0 if y == 0 else r - 1.3):
            band = (int(math.atan2(b + 0.5, a + 0.5) * 3.0 + 40) + y) % 2
            s.put(a, y, b, "wicker_d" if (band or y == 0) else "wicker")
    for (a, b, d) in disc_cells(5.4, 4.0):
        s.put(a, 5, b, "wicker_d")                                                   # rim
    for (a, b, d) in disc_cells(3.9):
        s.put(a, 4, b, "loaf_d")
    for (cx, cz, m) in ((-2, -1, "loaf"), (1, 1, "loaf"), (-1, 2, "loaf_d")):         # round loaves
        s.blob((cx + 0.5, 5.4, cz + 0.5), (1.6, 1.2, 1.6), m)
    for (x, z) in ((2, -2), (3, -1), (1, -3), (-3, -3), (2, -1)):
        s.put(x, 5, z, "apple")
    s.put(2, 6, -2, "apple")
    s.put(-3, 5, 1, "green")
    arc = [(5.2 * math.cos(math.radians(a)), 5.5 + 5.6 * math.sin(math.radians(a)), 0.5) for a in range(0, 181, 12)]
    s.polyline(arc, "wicker_d")                                                      # handle
    return s


def barrel():
    """A standing barrel, 13 voxels tall: toned staves, four iron hoops, a sunk head with a bung."""
    s = _thing("goods")
    h = 13
    for y in range(h):
        t = abs(y - (h - 1) / 2.0) / ((h - 1) / 2.0)
        r = 5.0 - 0.9 * t * t
        for (a, b, d) in disc_cells(r):
            stave = int((math.atan2(b + 0.5, a + 0.5) + math.pi) * 2.6)
            s.put(a, y, b, "iron_d" if (y in (1, 3, h - 4, h - 2) and d > r - 1.2) else TONES[hash3(stave, 1, 2, 3) % 3])
    for (a, b, d) in disc_cells(3.2):
        s.put(a, h - 1, b, None)
        s.put(a, h - 2, b, "wood_d" if (a + 40) % 3 else "wood")
    s.put(1, h - 2, -1, "seam")                                                      # bung
    return s


# ------------------------------------------------------------------ held tools (origin = the fist, +z out of the fist)

def tools():
    out = {}

    def held():
        return _thing("held", "held")

    def fine():
        """A worked tool in cells of 1/64 m, the size a person's face is cut in: at 1/16 m a blade is as thick as a
        wrist and a hammer head as big as a skull (people lane, 2026-12-21). Its haft is two cells (3.1 cm), which is what
        a closed fist holds (HandMesh.SHAPES grip), so AiProps.FIT does not have to thin it."""
        t = held()
        t.meta["voxel_m"] = 1.0 / 64.0
        return t

    s = fine()                                                         # smith's cross-peen hammer: a head the size of a fist
    s.box(-1, -1, -7, 0, 0, 19, "wood_l")
    s.box(-1, -1, -7, 0, 0, -6, "wood_d")
    s.box(-2, -4, 15, 1, 2, 18, "iron")                                # 6 x 11 x 6 cm
    for (x, z) in ((-2, 15), (1, 15), (-2, 18), (1, 18)):
        s.put(x, -4, z, None)                                          # the face's corners are dressed off
        s.put(x, 2, z, None)
    s.box(-1, -5, 16, 0, -5, 17, "steel")                              # the face, worn bright
    s.box(-2, -4, 16, 1, -4, 17, "steel")
    s.box(-1, -4, 15, 0, -4, 18, "steel")
    s.box(-2, 3, 16, 1, 3, 17, "iron_d")                               # the peen, a wedge across the haft
    s.box(-2, 4, 16, 1, 4, 16, "steel")
    s.box(-1, -1, 19, 0, 0, 19, "wood_d")                              # the wedge in the eye
    out["hammer"] = s

    s = fine()                                                         # a hatchet for kindling: one hand, a bearded blade
    s.box(-1, -1, -8, 0, 0, 13, "wood_l")
    s.box(-1, -1, -8, 0, 0, -7, "wood_d")
    s.box(-1, -4, 9, 0, 1, 12, "iron")
    s.box(-1, -6, 7, 0, -5, 13, "iron")
    s.box(-1, -7, 7, 0, -7, 13, "steel")                               # the edge, ground bright
    s.box(-2, -1, 9, 1, 0, 12, "iron_d")                               # the cheeks round the haft
    out["hatchet"] = s

    # The small things somebody takes out while the panel says so (SaidGestures; people lane, 2026-12-22).
    s = fine()                                                         # whittling knife: a short blade, its edge down
    s.box(-1, -1, -4, 0, 0, 3, "wood_d")
    s.box(-1, -1, 4, 0, 0, 4, "tin")
    s.box(-1, -1, 5, -1, 0, 10, "steel")
    s.put(-1, 0, 10, None)
    out["knife_small"] = s

    s = fine()                                                         # the stick, its end already a little fox
    s.box(-1, -1, -5, 0, 0, 4, "wood_d")
    s.box(-1, -1, 5, 0, 0, 7, "turnip")
    s.box(-2, -1, 8, 1, 1, 11, "turnip")
    s.box(-1, -2, 9, 0, -2, 10, "turnip")                                # its snout
    s.put(-2, 1, 12, "turnip")                                           # its ears
    s.put(1, 1, 12, "turnip")
    out["carving"] = s

    s = fine()                                                         # a gourd flask, held by its waist: it shows on both sides of the fist
    for z in range(-12, 8):
        r = 1.0 if -4 < z < 4 else (3.4 * math.sqrt(max(0.0, 1.0 - ((z + 8.0) / 4.8) ** 2)) if z <= -4 else 2.1 * math.sqrt(max(0.0, 1.0 - ((z - 5.5) / 2.8) ** 2)))
        for (a, b, d) in disc_cells(max(r, 1.0)):
            s.put(a, b, -z, "loaf" if z in (-8, -7) or hash3(a, b, z, 9) % 4 == 0 else "loaf_d")       # its mouth up, at the thumb
    s.box(-1, -1, -3, 0, 0, 3, "rope")
    s.box(-1, -1, -10, 0, 0, -8, "loaf_d")
    out["flask"] = s

    s = fine()                                                         # a deck of cards, squared
    s.box(-1, -2, -3, 1, 1, 3, "page")
    s.box(2, -2, -3, 2, 1, 3, "red")
    out["cards"] = s

    s = fine()                                                         # a tallow candle, lit
    s.box(-1, -1, -5, 0, 0, 7, "foam")
    s.put(-1, 0, 7, None)
    s.box(-1, -1, 8, -1, -1, 8, "seam")
    s.box(-1, -1, 9, -1, -1, 10, "glow")
    out["candle"] = s

    s = fine()                                                         # what is left of a heel of bread
    s.rounded(-2, -2, -4, 1, 1, 1, "loaf", 1)                            # the bitten end at the thumb, toward the mouth
    s.box(-1, -1, -4, 0, 0, -4, "page")
    out["morsel"] = s

    s = held()                                                         # ladle
    s.box(0, 0, -2, 0, 0, 9, "tin")
    s.put(0, 1, -2, "tin")                                             # hooked end
    s.box(-1, -3, 9, 1, -1, 11, "tin")
    s.box(0, -2, 10, 0, -1, 10, None)
    s.put(0, -2, 10, "soup")
    s.put(0, 0, 10, "tin")
    out["ladle"] = s

    s = held()                                                         # besom broom
    s.box(0, 0, -6, 0, 0, 17, "wood_l")
    s.box(-1, -1, 16, 1, 1, 17, "rope")
    for z in range(18, 26):
        w = 1 if z < 20 else 2
        for x in range(-w, w + 1):
            for y in range(-w, w + 1):
                if abs(x) + abs(y) > w + 1:
                    continue
                if z >= 24 and hash3(x, y, 0, 3) % 100 < 45 - (z - 24) * -20 and (x or y):
                    continue
                s.put(x, y, z, "straw_d" if hash3(x, y, 0, 4) % 3 == 0 else "straw")
    s.box(-1, -1, 21, 1, 1, 21, "rope")
    out["broom"] = s

    s = held()                                                         # market basket, hung from the fist by its handle
    for y in range(-9, -4):
        r = 2.9 + 0.25 * (y + 9)
        for (a, b, d) in disc_cells(r, 0 if y == -9 else r - 1.3):
            s.put(a, y, b, "wicker_d" if ((a + b + y) % 2 or y == -9) else "wicker")
    for (a, b, d) in disc_cells(2.6):
        s.put(a, -6, b, "loaf_d")
    s.put(-1, -5, -1, "apple")
    s.put(1, -5, 0, "apple")
    s.put(0, -5, 1, "green")
    s.put(-2, -5, 1, "loaf")
    s.put(-1, -5, 1, "loaf")
    for (x, y) in ((-4, -5), (-4, -4), (-4, -3), (-3, -3), (-3, -2), (-2, -2), (-2, -1), (-1, -1), (0, -1), (1, -1), (1, -2), (2, -2), (2, -3), (3, -3), (3, -4), (3, -5)):
        s.put(x, y, 0, "wicker_d")
    out["basket"] = s

    s = held()                                                         # watchman's lantern, hung from its ring
    s.box(0, -1, 0, 0, 0, 0, "iron")
    s.box(-1, -2, -1, 1, -2, 1, "iron_d")                              # cap
    s.box(-2, -3, -2, 2, -3, 2, "iron")
    s.box(-2, -10, -2, 2, -10, 2, "iron")                              # base
    for (x, z) in ((-2, -2), (2, -2), (-2, 2), (2, 2)):
        s.box(x, -9, z, x, -4, z, "iron_d")
    s.box(-1, -9, -1, 1, -4, 1, "glass")
    s.box(0, -9, 0, 0, -8, 0, "foam")                                  # candle
    s.box(0, -7, 0, 0, -6, 0, "glow")                                  # flame, and its light in the panes
    for (x, z) in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        s.box(x, -7, z, x, -6, z, "glow")
    out["lantern"] = s

    s = fine()                                                         # hoe: a thin blade a hand's span wide
    s.box(-1, -1, -26, 0, 0, 67, "wood_l")                             # the butt ends just behind the upper hand, clear of the belly
    s.box(-1, -1, 60, 0, 0, 67, "iron_d")                              # socket
    s.box(-1, -2, 65, 0, -2, 67, "iron_d")
    # The blade: 16 cm wide, 11 cm deep, one flat plate (a dish cut in cells is a flight of steps, each with its shadow).
    for i in range(7):
        w = (3, 4, 5, 5, 5, 5, 5)[i]                                   # shoulders cut away
        s.box(-w, -2 - i, 67, w - 1, -2 - i, 67, "steel" if i >= 5 else "iron")
    s.box(-1, -4, 67, 0, -2, 67, "iron_d")
    out["hoe"] = s

    s = fine()                                                         # scythe: snath and a long curved blade
    # No nibs: the two fists close on the snath itself (AiProps.FIT), and nibs where no hand takes them read as stubs.
    s.box(-1, -1, -36, 0, 0, 79, "wood_l")
    s.box(-1, -1, 20, 0, 0, 30, "wood")                                # worn where the fists take it
    s.box(-1, -1, 48, 0, 0, 58, "wood")
    s.box(-2, -2, 74, 1, 1, 79, "iron_d")                              # ring and tang
    # The blade: 72 cm, an arm's length, leaving the snath square and bending back toward the mower; 9 cm deep at the
    # heel, a point at the end. One plate, dark along its back, the edge bright on the inside of the curve.
    n = 46
    for i in range(n):
        t = i / (n - 1.0)
        back = 79 + int(round(3.0 * math.sin(min(t, 0.4) / 0.4 * math.pi * 0.5) - 21.0 * max(0.0, t - 0.22) ** 1.7 / 0.78 ** 1.7))
        deep = max(1, int(round(6.0 * (1.0 - t) ** 0.55)))
        s.box(-1, -2 - i, back - deep, -1, -2 - i, back, "iron")
        s.box(-1, -2 - i, back - deep, -1, -2 - i, back - deep + max(0, deep // 3 - 1), "steel")
    out["scythe"] = s

    s = held()                                                         # tankard
    # A staved mug held by its handle: modelled at twice the size and shown at half (AiProps.FIT), mouth toward the
    # thumb (+z), the body beyond the knuckles (-y), the handle's bar in the fist.
    for x in range(-2, 3):
        for y in range(-7, -2):
            if abs(x) == 2 and y in (-7, -3):
                continue
            rim = abs(x) == 2 or y in (-7, -3) or (abs(x) == 1 and y in (-7, -3))
            for z in range(-3, 4):
                if z == 3 and not rim:
                    s.put(x, y, z, "foam")
                elif z in (-2, 2) and (abs(x) == 2 or y in (-7, -3)):
                    s.put(x, y, z, "iron")
                else:
                    s.put(x, y, z, "wood_d" if (x + y) % 2 == 0 else "wood")
    s.box(-1, -6, 4, 1, -4, 4, "foam")                                 # the head stands above the rim
    s.box(0, -2, 2, 0, 0, 2, "iron")                                   # handle: two lugs and the bar
    s.box(0, -2, -2, 0, 0, -2, "iron")
    s.box(0, 0, -2, 0, 0, 2, "iron")
    out["tankard"] = s

    s = held()                                                         # fire poker
    s.box(0, 0, -2, 0, 0, 13, "iron")
    s.box(0, -2, 13, 0, -1, 13, "iron")
    s.put(0, 0, -2, "iron_d")
    out["poker"] = s

    s = held()                                                         # shoulder sack
    s.rounded(-3, -6, 1, 3, 1, 7, "sack", 1)
    s.box(-1, 2, 3, 1, 3, 5, "sack_d")
    s.box(-1, 2, 4, 1, 2, 4, "rope")
    s.patches("sack", "sack_d", 18, 3, 5)
    out["sack"] = s

    s = held()                                                         # wooden waster (practice sword)
    s.box(0, -1, -2, 0, 0, 0, "leather")
    s.box(-2, -1, 1, 2, 0, 1, "wood_d")
    s.box(0, -1, 2, 0, 0, 14, "wood_l")
    s.put(0, 0, 15, "wood_l")
    out["waster"] = s

    s = held()                                                         # watch spear
    s.box(0, 0, -11, 0, 0, 20, "wood")
    s.box(0, -1, 20, 0, 1, 20, "iron")
    s.box(0, 0, 21, 0, 0, 24, "steel")
    s.box(0, -1, 21, 0, 1, 22, "steel")
    out["spear"] = s

    s = fine()                                                         # ledger 
    # An open account book, 28 by 37 cm: a leather board with brass corners, two leaves of pages that rise from the
    # gutter and fall away to the edge, ruled lines of writing that end where the words did, and a ribbon.
    s.box(-9, 1, 0, 8, 1, 23, "leather")
    s.box(-1, 0, 0, 0, 0, 23, "wood_d")                                # the spine behind
    for x in (-9, 7):
        for z in (0, 22):
            s.box(x, 1, z, x + 1, 1, z + 1, "brass")
    rise = (2, 3, 4, 4, 3, 3, 2, 2)
    for side in (-1, 1):
        for k, top in enumerate(rise):
            x = k if side > 0 else -1 - k
            s.box(x, 2, 1, x, top, 22, "page")
            if 1 <= k <= 6:
                for row in range(4, 21, 2):
                    if k <= 6 - hash3(row, side, 3, 5) % 3:
                        s.put(x, top, row, "wood")                     # writing, in brown ink
    s.box(0, 2, 20, 0, 2, 23, "red")                                   # the ribbon's end in the gutter
    out["ledger"] = s

    s = held()                                                         # water pail
    # Modelled at twice the size and shown at half (AiProps.FIT; it hangs plumb, HangingProp): a staved pail, round,
    # a little wider at the mouth, two iron hoops, water inside, and an iron bail whose bar runs through the fist
    # along +z (the fist's own axis), so the hand closes round it. The origin is the bar.
    for y in range(-14, -5):
        r = 4.45 if y >= -10 else 3.95
        for x in range(-4, 5):
            for z in range(-4, 5):
                d = math.hypot(x, z)
                if d > r:
                    continue
                if y > -14 and d <= r - 1.2:
                    if y == -8:
                        s.put(x, y, z, "water")
                    continue                                           # hollow above the bottom; water below the rim
                if y in (-7, -12):
                    s.put(x, y, z, "iron")                             # hoops
                else:
                    stave = int((math.atan2(z, x) + math.pi) / (2 * math.pi) * 14)
                    s.put(x, y, z, "wood" if stave % 2 == 0 else "wood_d")
    s.box(0, 0, -2, 0, 0, 2, "iron")                                   # the bail: its bar in the fist, down to the ears
    for sz in (-1, 1):
        for (y, z) in ((0, 3), (-1, 3), (-1, 4), (-2, 4), (-2, 5), (-3, 5), (-4, 5), (-5, 5), (-6, 5)):
            s.put(0, y, sz * z, "iron")
        s.box(0, -6, sz * 5, 0, -8, sz * 5, "iron_d")                 # the ears on the rim
    out["pail"] = s

    s = held()                                                         # pilgrim's staff
    s.box(0, 0, -12, 0, 0, 14, "wood")
    s.box(0, -1, 14, 0, 0, 15, "wood_d")
    s.put(0, 1, 13, "wood_d")
    out["staff"] = s

    s = _thing("goods")                                                # bedroll for a traveller's back or a camp
    s.rounded(-5, 0, -2, 4, 3, 1, "canvas_d", 1)
    s.box(-3, 0, -2, -3, 3, 1, "rope")
    s.box(2, 0, -2, 2, 3, 1, "rope")
    out["bedroll"] = s
    return out


# ------------------------------------------------------------------ what stands on a table (origin on the board under the middle)

def table_things():
    """Food and small things at their true size, in cells of 1/64 m: a loaf is 28 cm, a cheese 25 across, a plate 22
    (TableThings lays them where DungeonKit.lay lists them; people lane, 2026-12-22)."""
    out = {}

    def laid():
        t = _thing("goods")
        t.meta["voxel_m"] = 1.0 / 64.0
        return t

    def knife(s, x, y, z):                                             # lying along z, its point away
        s.box(x, y, z, x + 1, y, z + 5, "wood_d")
        s.box(x, y, z + 6, x + 1, y, z + 12, "steel")
        s.put(x + 1, y, z + 12, None)

    def board(s, w, d):
        for x in range(-w, w):
            for z in range(-d, d):
                if abs(x + 0.5) > w - 1 and abs(z + 0.5) > d - 1:
                    continue
                s.put(x, 0, z, ("wood_l", "wood")[((z + d) // 5) % 2])

    def loaf(s, x0, x1, y0, cut=-99):
        """A long loaf from x0 to x1, its ends round, slashes across the crown; from `cut` on it is sliced off."""
        mid, half = (x0 + x1 + 1) / 2.0, (x1 - x0 + 1) / 2.0

        def inside(x, y, z):
            k = max(0.0, 1.0 - (abs(x + 0.5 - mid) / half) ** 3.2) ** 0.5
            return y >= 0 and k > 0.05 and ((z + 0.5) / (4.7 * k)) ** 2 + ((y + 0.2) / (6.6 * (0.35 + 0.65 * k))) ** 2 <= 1.0
        for x in range(max(x0, cut), x1 + 1):
            for z in range(-6, 6):
                for y in range(0, 8):
                    if not inside(x, y, z):
                        continue
                    top = not inside(x, y + 1, z)
                    rim = top or y == 0 or not inside(x, y, z - 1) or not inside(x, y, z + 1)
                    if x == cut:
                        m = "crust" if rim else "crumb"
                    elif top and abs(z + 0.5) < 3 and (x + z) % 6 == 0 and x0 + 2 < x < x1 - 2:
                        m = "crumb"
                    else:
                        m = "crust" if y > 3 or (y > 1 and hash3(x, y, z, 21) % 6 == 0) else ("loaf_d" if y == 0 else "loaf")
                    s.put(x, y0 + y, z, m)

    def round_(s, y, r, mat, r_in=0.0):
        for (a, b, d) in disc_cells(r, r_in):
            s.put(a, y, b, mat)

    def plate(s):
        round_(s, 0, 4.6, "clay_d")
        round_(s, 1, 6.9, "clay")
        round_(s, 2, 7.0, "clay_d", 6.0)

    s = laid()                                                         # a whole loaf on its board
    board(s, 11, 6)
    loaf(s, -9, 8, 1)
    out["laid_loaf"] = s

    s = laid()                                                         # one that is cut: the crumb shows, two slices lie before it
    board(s, 12, 7)
    loaf(s, -7, 10, 1, -1)
    for (cx, y) in ((-7, 1), (-5, 2)):
        for x in range(-4, 5):
            for z in range(-5, 5):
                r = (x / 3.6) ** 2 + ((z + 0.5) / 4.7) ** 2
                if r <= 1.0:
                    s.put(cx + x, y, z, "crust" if r > 0.62 else "crumb")
    out["laid_loaf_cut"] = s

    s = laid()                                                         # a cheese, a wedge cut out of it and lying by, the knife beside
    board(s, 13, 10)
    for (a, b, d) in disc_cells(7.9):
        if 10.0 < math.degrees(math.atan2(b + 0.5, a + 0.5)) < 58.0:
            continue
        for y in range(1, 6):
            s.put(a - 4, y, b - 1, "rind" if d > 6.9 or y == 1 else ("crumb" if hash3(a, y, b, 6) % 11 == 0 else "cheese"))
    for i in range(7):                                                 # the wedge, its point toward the cheese
        for x in range(-(i * 2 // 5), i * 2 // 5 + 1):
            for y in range(1, 6):
                s.put(7 + x, y, 2 + i, "rind" if i == 6 or y == 1 else "cheese")
    knife(s, 9, 1, -9)
    out["laid_cheese"] = s

    s = laid()                                                         # a joint of meat on its bone, with a turnip or two
    plate(s)
    for x in range(-6, 3):
        for y in range(0, 5):
            for z in range(-4, 4):
                if ((x + 1.5) / 4.2) ** 2 + ((y + 0.2) / 4.4) ** 2 + ((z + 0.5) / 3.6) ** 2 <= 1.0:
                    s.put(x, y + 2, z, "roast_d" if hash3(x // 2, y // 2, z // 2, 8) % 3 == 0 else "roast")
    s.box(2, 3, -1, 6, 3, 0, "foam")
    s.box(6, 3, -2, 7, 4, 1, "foam")
    s.rounded(0, 2, 3, 2, 4, 5, "turnip", 1)
    s.rounded(2, 2, -5, 4, 3, -3, "turnip", 1)
    out["laid_meat"] = s

    s = laid()                                                         # supper is over: a plate with a bone, crumbs, the knife across it
    plate(s)
    s.box(-4, 2, -2, 1, 2, -2, "foam")
    s.put(-5, 2, -3, "foam")
    s.put(-5, 2, -1, "foam")
    s.put(2, 2, 2, "crumb")
    s.put(-1, 2, 3, "crumb")
    s.put(0, 2, 1, "crust")
    knife(s, 3, 3, -5)
    out["laid_plate"] = s

    s = laid()                                                         # stew in a bowl, the spoon standing in it
    round_(s, 0, 2.8, "clay_d")
    round_(s, 1, 4.0, "clay")
    round_(s, 2, 5.0, "clay")
    round_(s, 3, 5.4, "clay", 4.4)
    round_(s, 4, 5.4, "clay_d", 4.4)
    round_(s, 3, 4.4, "soup")
    for (x, z, m) in ((-2, 1, "roast"), (1, -3, "roast"), (2, 1, "turnip"), (-1, -2, "green"), (0, 2, "green_d"), (-3, -1, "turnip")):
        s.put(x, 3, z, m)
    s.line((1.5, 3.5, 0.5), (6.5, 8.5, 2.5), "wood_l")
    out["laid_stew"] = s

    s = laid()                                                         # a die, its pips worn to one
    s.box(-1, 0, -1, 0, 1, 0, "foam")
    s.put(-1, 1, -1, "seam")
    out["laid_die"] = s

    s = laid()                                                         # a small stake: two piles leaning together
    for (x, z, n) in ((-2, -1, 4), (0, 0, 2)):
        s.box(x, 0, z, x + 1, n - 1, z + 1, "brass")
    out["laid_coins"] = s
    return out


def build():
    out = {"cart_body": cart_body(), "cart_wheel": wheel(8), "wagon_body": wagon_body(), "wagon_wheel_front": wheel(6),
           "bench": bench(), "stool": stool(), "table": table(), "crate": crate(), "basket_goods": basket_goods(),
           "barrel": barrel()}
    out.update(tools())
    out.update(table_things())
    return out


# Models that only make sense together, for the checker (ground contact) and the previews.
ASSEMBLIES = {
    "cart": [("cart_body", (0, 0, 0)), ("cart_wheel", (13, 8, 0)), ("cart_wheel", (-13, 8, 0))],
    "wagon": [("wagon_body", (0, 0, 0)), ("cart_wheel", (14, 8, -16)), ("cart_wheel", (-14, 8, -16)),
              ("wagon_wheel_front", (14, 6, 17)), ("wagon_wheel_front", (-14, 6, 17))],
}
