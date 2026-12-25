"""Voxel sculpting primitives for tools/ai_props (pure Python, no dependencies).

A Sculpt is a sparse {(x, y, z): material name} map in whole voxels, 1 voxel = 1/16 m. x is across, y is up,
z is along (animals face +z). Shapes are sampled at voxel centres, so a shape centred on x = 0 comes out an even
number of voxels wide and one centred on x = 0.5 an odd number; either way it is mirror-symmetric.
"""
import math


def hash3(x, y, z, salt=0):
    h = (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (salt * 2654435761)
    h &= 0xFFFFFFFF
    h ^= h >> 13
    h = (h * 0x5BD1E995) & 0xFFFFFFFF
    h ^= h >> 15
    return h


def rot2(p, pivot, deg):
    """Rotates the side-plane point p = (z, y) about pivot; + lifts the +z end (nose up, or a leg swung forward
    when it hangs below its pivot)."""
    a = math.radians(deg)
    dz = p[0] - pivot[0]
    dy = p[1] - pivot[1]
    return (pivot[0] + dz * math.cos(a) - dy * math.sin(a), pivot[1] + dz * math.sin(a) + dy * math.cos(a))


def lerp(a, b, t):
    return a + (b - a) * t


class Sculpt:
    """Later strokes overwrite earlier ones. `palette` maps a material name to (hex, surface[, glow])."""

    def __init__(self, palette, cx=0.0):
        self.palette = palette
        self.cx = cx                    # the mirror plane: 0.0 (even widths) or 0.5 (odd widths)
        self.cells = {}
        self.markers = {}
        self.meta = {}

    # ------------------------------------------------------------ single cells and boxes
    def put(self, x, y, z, mat):
        k = (int(x), int(y), int(z))
        if mat is None:
            self.cells.pop(k, None)
        else:
            self.cells[k] = mat

    def get(self, x, y, z):
        return self.cells.get((x, y, z))

    def box(self, x0, y0, z0, x1, y1, z1, mat):
        for x in range(int(min(x0, x1)), int(max(x0, x1)) + 1):
            for y in range(int(min(y0, y1)), int(max(y0, y1)) + 1):
                for z in range(int(min(z0, z1)), int(max(z0, z1)) + 1):
                    self.put(x, y, z, mat)

    def rounded(self, x0, y0, z0, x1, y1, z1, mat, cut=1):
        """A box with its twelve edges knocked off by `cut` voxels."""
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    near = sorted((min(x - x0, x1 - x), min(y - y0, y1 - y), min(z - z0, z1 - z)))
                    if near[0] + near[1] < cut:
                        continue
                    self.put(x, y, z, mat)

    # ------------------------------------------------------------ soft forms
    def blob(self, c, r, mat, power=2.0):
        """An ellipsoid (power 2) or a rounder-cornered block (power 3 to 4) centred on c = (x, y, z), radii r.
        mat is a name or a function (nx, ny, nz) -> name of the normalised position inside the blob."""
        cx, cy, cz = c
        rx, ry, rz = (max(v, 0.3) for v in r)
        fn = mat if callable(mat) else None
        for x in range(int(math.floor(cx - rx)) - 1, int(math.ceil(cx + rx)) + 1):
            nx = (x + 0.5 - cx) / rx
            if abs(nx) > 1.0:
                continue
            for y in range(int(math.floor(cy - ry)) - 1, int(math.ceil(cy + ry)) + 1):
                ny = (y + 0.5 - cy) / ry
                if abs(ny) > 1.0:
                    continue
                for z in range(int(math.floor(cz - rz)) - 1, int(math.ceil(cz + rz)) + 1):
                    nz = (z + 0.5 - cz) / rz
                    if abs(nx) ** power + abs(ny) ** power + abs(nz) ** power <= 1.0:
                        self.put(x, y, z, fn(nx, ny, nz) if fn else mat)

    def sweep(self, stations, mat, power=2.0, rz=None, step=0.3):
        """A body swept along the side plane. stations = [(z, y, rx, r)]: centre, half-width across and radius in
        the side plane. Stamps a blob every `step` voxels, so the form is solid however the path bends."""
        for i in range(len(stations) - 1):
            a = stations[i]
            b = stations[i + 1]
            n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / step))
            for k in range(n + 1):
                t = k / float(n)
                r = lerp(a[3], b[3], t)
                self.blob((self.cx, lerp(a[1], b[1], t), lerp(a[0], b[0], t)), (lerp(a[2], b[2], t), r, rz or r), mat, power)

    # ------------------------------------------------------------ lines and limbs (face-connected)
    def _walk(self, prev, cur):
        """The cells from prev to cur moving one axis at a time, so a line never joins by an edge alone."""
        out = []
        p = list(prev)
        for axis in (1, 2, 0):
            while p[axis] != cur[axis]:
                p[axis] += 1 if cur[axis] > p[axis] else -1
                out.append(tuple(p))
        return out

    def line(self, a, b, mat):
        """A one-voxel line from a to b = (x, y, z) in voxel-centre coordinates, face-connected."""
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]), abs(b[2] - a[2])) * 3) + 1
        prev = None
        for i in range(n + 1):
            t = i / float(n)
            cur = (int(math.floor(lerp(a[0], b[0], t))), int(math.floor(lerp(a[1], b[1], t))), int(math.floor(lerp(a[2], b[2], t))))
            if prev is None:
                self.put(cur[0], cur[1], cur[2], mat)
            elif cur != prev:
                for c in self._walk(prev, cur):
                    self.put(c[0], c[1], c[2], mat)
            prev = cur

    def polyline(self, pts, mat):
        for i in range(len(pts) - 1):
            self.line(pts[i], pts[i + 1], mat)

    def limb(self, x_cells, joints, mats):
        """A leg in the side plane. x_cells = the x columns it fills at each joint ([[x, ...], ...], one list per
        joint, the nearer joint's list is used along a segment); joints = [(z, y, depth)] voxel-centre points with
        the leg's depth along z; mats = one material per segment, or a function (segment, t) -> material."""
        prev = None
        for i in range(len(joints) - 1):
            a = joints[i]
            b = joints[i + 1]
            n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 4) + 1
            for k in range(n + 1):
                t = k / float(n)
                d = lerp(a[2], b[2], t)
                di = max(1, int(round(d)))
                zc = lerp(a[0], b[0], t)
                y = int(math.floor(lerp(a[1], b[1], t)))
                z0 = int(math.floor(zc - di * 0.5 + 0.5)) if di % 2 == 0 else int(math.floor(zc)) - di // 2
                xs = x_cells[i] if t < 0.5 else x_cells[i + 1]
                mat = mats(i, t) if callable(mats) else mats[i]
                cur = (y, z0)
                if prev is not None and prev[0] != y and prev[1] != z0:
                    for x in xs:
                        for dz in range(di):
                            self.put(x, prev[0], z0 + dz, mat)
                for x in xs:
                    for dz in range(di):
                        self.put(x, y, z0 + dz, mat)
                prev = cur

    # ------------------------------------------------------------ colour passes
    def recolor(self, mat_to, pred, only=None):
        """Sets mat_to where pred(x, y, z, mat) holds (and the material is in `only`, when given)."""
        for k, m in list(self.cells.items()):
            if (only is None or m in only) and pred(k[0], k[1], k[2], m):
                self.cells[k] = mat_to

    def patches(self, a, b, percent, scale=3, salt=0):
        """Turns patches of material a into b: blocky value-noise patches `scale` voxels across (STYLE_RULES J1/J4:
        broad darker patches, never per-voxel pepper)."""
        for k, m in list(self.cells.items()):
            if m == a and hash3(k[0] // scale, k[1] // scale, (k[2] + (k[1] // scale) * 2) // (scale * 2), salt) % 100 < percent:
                self.cells[k] = b

    def skin(self, x, y, z, direction):
        """The outermost filled cell from (x, y, z) walking `direction` until the sculpt ends; None if none."""
        last = None
        cur = (x, y, z)
        for _ in range(64):
            if cur in self.cells:
                last = cur
            elif last is not None:
                break
            cur = (cur[0] + direction[0], cur[1] + direction[1], cur[2] + direction[2])
        return last

    # ------------------------------------------------------------ structure
    def mirror_x(self):
        """Copies the sculpt to the other side of the mirror plane."""
        m = int(round(2 * self.cx)) - 1
        for (x, y, z), mat in list(self.cells.items()):
            self.cells[(m - x, y, z)] = mat

    def merge(self, other, dx=0, dy=0, dz=0):
        for (x, y, z), mat in other.cells.items():
            self.cells[(x + dx, y + dy, z + dz)] = mat
        return self

    def pieces(self):
        """Face-connected pieces, largest first."""
        return components(set(self.cells))

    def drop_crumbs(self, at_most=4):
        """Removes every face-connected piece of `at_most` voxels or fewer; returns how many voxels went."""
        gone = 0
        for comp in self.pieces()[1:]:
            if len(comp) <= at_most:
                for k in comp:
                    del self.cells[k]
                gone += len(comp)
        return gone

    def ground(self):
        """Moves the sculpt so its lowest voxel sits on y = 0."""
        y0 = min(k[1] for k in self.cells)
        if y0:
            self.cells = {(x, y - y0, z): m for (x, y, z), m in self.cells.items()}
        return self

    def export(self):
        xs = [k[0] for k in self.cells]
        ys = [k[1] for k in self.cells]
        zs = [k[2] for k in self.cells]
        x0, y0, z0 = min(xs), min(ys), min(zs)
        size = [max(xs) - x0 + 1, max(ys) - y0 + 1, max(zs) - z0 + 1]
        names = sorted({m for m in self.cells.values()})
        index = {n: i for i, n in enumerate(names)}
        vox = sorted([[k[0] - x0, k[1] - y0, k[2] - z0, index[m]] for k, m in self.cells.items()])
        mats = []
        for n in names:
            ent = self.palette[n]
            mats.append({"name": n, "color": ent[0], "surface": ent[1], "glow": bool(len(ent) > 2 and ent[2])})
        # origin = the sculpt's own (0, 0, 0) in volume coordinates: the loader moves it to the mesh origin.
        out = {"size": size, "origin": [-x0, -y0, -z0], "materials": mats, "voxels": vox}
        out.update(self.meta)
        if self.markers:
            out["markers"] = {k: [v[0], v[1], v[2]] for k, v in sorted(self.markers.items())}
        return out


FACES = ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))


def components(cells, neighbours=FACES):
    """Connected pieces of a set of (x, y, z) cells, largest first (ties: lowest cell first)."""
    left = set(cells)
    parts = []
    while left:
        seed = left.pop()
        comp = [seed]
        stack = [seed]
        while stack:
            x, y, z = stack.pop()
            for d in neighbours:
                nb = (x + d[0], y + d[1], z + d[2])
                if nb in left:
                    left.discard(nb)
                    comp.append(nb)
                    stack.append(nb)
        parts.append(comp)
    parts.sort(key=lambda p: (-len(p), min(p)))
    return parts
