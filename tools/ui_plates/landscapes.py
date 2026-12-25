"""The codex's landscapes: one small voxel country per biome (data/biomes), engraved by engrave.py. The shapes here stand
for the kind of country, not for a place: nothing in the game is built from them."""
import zlib
import numpy as np
from scipy import ndimage as ndi

S, HT = 208, 110      # the plot, and how high it may stand


def noise(rng, scale, octaves=3):
    out = np.zeros((S, S), np.float32); amp = 1.0
    for _ in range(octaves):
        n = ndi.gaussian_filter(rng.standard_normal((S, S)), scale, mode='wrap'); out += amp * n / max(n.std(), 1e-6)
        scale = max(scale / 2, 1); amp *= 0.45
    return out


class Land:
    def __init__(self, name):
        self.rng = np.random.default_rng(zlib.crc32(name.encode()))
        self.v = np.zeros((HT, S, S), np.uint8)
        self.pal = [np.array([0, 0, 0])]
        self.top = np.zeros((S, S), int)

    def col(self, hexes):
        """Palette ids for a list of '#rrggbb'."""
        out = []
        for h in hexes.split():
            self.pal.append(np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)])); out.append(len(self.pal) - 1)
        return np.array(out)

    def ground(self, height, top, under, water=None, water_col=None, cap=None):
        """height: [z, x] in voxels. top/under: colour lists. cap: (height above, colours) for snow and the like."""
        h = np.clip(height, 6, HT - 40).astype(int); self.top = h
        t, u = self.col(top), self.col(under)
        n = noise(self.rng, 5, 2)
        pick = np.clip(((n + 1.6) / 3.2 * len(t)).astype(int), 0, len(t) - 1)
        y = np.arange(HT)[:, None, None]
        band = (y // 4 + (n * 0.9).astype(int)[None]) % len(u)
        self.v[:] = np.where(y < h[None], u[band], 0)
        zz, xx = np.mgrid[0:S, 0:S]
        for d in range(2):
            self.v[np.maximum(h - 1 - d, 0), zz, xx] = t[pick]
        steep = np.maximum(np.abs(np.gradient(h.astype(float))[0]), np.abs(np.gradient(h.astype(float))[1])) > 2.6
        for d in range(2):
            self.v[np.maximum(h - 1 - d, 0)[steep], zz[steep], xx[steep]] = u[(h[steep] // 4) % len(u)]
        if cap is not None:
            c = self.col(cap[1]); m = (h > cap[0] + n * 3) & (~steep | (h > cap[0] + 14))
            for d in range(3):
                self.v[np.maximum(h - 1 - d, 0)[m], zz[m], xx[m]] = c[pick[m] % len(c)]
        self.water = np.zeros((S, S), bool)
        if water is not None:
            w = self.col(water_col or '6f9bb0 7fa9bb'); m = h < water; self.water = m
            for yy in range(1, water):
                mm = m & (h <= yy); self.v[yy][mm] = w[(pick[mm] + yy) % len(w)]

    def box(self, x0, y0, z0, x1, y1, z1, c):
        x0, y0, z0 = max(x0, 0), max(y0, 0), max(z0, 0)
        self.v[y0:max(y1, 0), z0:max(z1, 0), x0:max(x1, 0)] = c

    def ball(self, x, y, z, r, cs, squash=1.0, rough=0.25, hollow=0.0):
        r2 = int(np.ceil(r * 1.4)) + 1
        for yy in range(max(0, int(y - r2)), min(HT, int(y + r2) + 1)):
            z0, z1, x0, x1 = max(0, int(z - r2)), min(S, int(z + r2) + 1), max(0, int(x - r2)), min(S, int(x + r2) + 1)
            if z0 >= z1 or x0 >= x1:
                continue
            zz, xx = np.mgrid[z0:z1, x0:x1]
            d = np.sqrt((xx - x) ** 2 + (zz - z) ** 2 + ((yy - y) / squash) ** 2)
            m = d < r * (1 + rough * (self.rng.random(d.shape) - 0.5))
            if hollow:
                m &= self.rng.random(d.shape) > hollow
            sl = self.v[yy, z0:z1, x0:x1]
            lit = np.clip(((yy - y) / max(r * squash, 1) * 0.5 + 0.5) * len(cs) + self.rng.random(d.shape) * 0.9 - 0.45, 0, len(cs) - 1).astype(int)
            sl[m] = np.array(cs)[lit][m]

    def rod(self, a, b, r0, r1, cs):
        a, b = np.array(a, float), np.array(b, float); n = int(np.linalg.norm(b - a) * 2) + 2
        for i in range(n):
            t = i / (n - 1); p = a + (b - a) * t; r = r0 + (r1 - r0) * t; k = int(np.ceil(r))
            for dy in range(-k, k + 1):
                for dz in range(-k, k + 1):
                    for dx in range(-k, k + 1):
                        if dx * dx + dy * dy + dz * dz <= r * r + 0.3:
                            q = (p + (dx, dy, dz)).round().astype(int)
                            if 0 <= q[0] < S and 0 <= q[1] < HT and 0 <= q[2] < S:
                                self.v[q[1], q[2], q[0]] = cs[(q[1] + q[0]) % len(cs)]

    def spots(self, n, gap, where=None, border=16):
        got = []
        for _ in range(n * 30):
            x, z = self.rng.integers(border, S - border, 2)
            if np.hypot(x - S / 2, z - S / 2) > S * 0.43 or self.water[z, x] or (where is not None and not where(x, z)):
                continue
            if all((x - a) ** 2 + (z - b) ** 2 > gap * gap for a, b in got):
                got.append((int(x), int(z)))
                if len(got) >= n:
                    break
        return got

    # ---- things that grow and stand
    def conifer(self, x, z, h, leaf, bark):
        y = self.top[z, x]; self.rod((x, y - 2, z), (x, y + h, z), 1.4, 0.6, bark)
        for i in range(int(h * 0.25), h + 3):
            t = 1 - (i - h * 0.25) / (h * 0.78 + 3); r = (h * 0.26) * t + ((i // 4) % 2) * 1.6 * t
            if r > 0.4:
                self.ball(x, y + i, z, r, leaf, 0.35, 0.5, 0.06)

    def broad(self, x, z, h, leaf, bark, lean=0.12, spread=0.42):
        y = self.top[z, x]; tx, tz = x + self.rng.normal(0, h * lean), z + self.rng.normal(0, h * lean)
        self.rod((x, y - 2, z), (tx, y + h * 0.62, tz), max(1.2, h * 0.055), 1.0, bark)
        for _ in range(6):
            a = self.rng.uniform(0, 6.28); q = h * spread * self.rng.uniform(0.25, 0.75)
            self.ball(tx + np.cos(a) * q, y + h * self.rng.uniform(0.62, 0.92), tz + np.sin(a) * q, h * self.rng.uniform(0.17, 0.25), leaf, 0.8, 0.35, 0.05)
        self.ball(tx, y + h * 0.82, tz, h * 0.26, leaf, 0.8, 0.35, 0.05)

    def bare(self, x, z, h, bark, twist=1.0):
        y = self.top[z, x]; p = np.array([x, y - 2, z], float)
        def limb(p, d, l, r, depth):
            q = p + d * l; self.rod(p, q, r, r * 0.6, bark)
            if depth:
                for _ in range(2 if depth < 3 else 3):
                    e = d + self.rng.normal(0, 0.55 * twist, 3); e[1] = abs(e[1]) * 0.7 + 0.15; e /= np.linalg.norm(e); limb(q, e, l * 0.66, r * 0.62, depth - 1)
        limb(p, np.array([self.rng.normal(0, 0.12 * twist), 1, self.rng.normal(0, 0.12 * twist)]), h * 0.42, max(1.4, h * 0.06), 3)

    def palm(self, x, z, h, leaf, bark):
        y = self.top[z, x]; tx, tz = x + self.rng.normal(0, h * 0.16), z + self.rng.normal(0, h * 0.16)
        self.rod((x, y - 2, z), (tx, y + h, tz), 1.5, 1.0, bark)
        for i in range(9):
            a = i * 0.7 + self.rng.uniform(0, 0.3); m = (tx + np.cos(a) * h * 0.24, y + h * 1.06, tz + np.sin(a) * h * 0.24)
            e = (tx + np.cos(a) * h * 0.44, y + h * 0.80, tz + np.sin(a) * h * 0.44)
            self.rod((tx, y + h, tz), m, 1.1, 1.2, leaf); self.rod(m, e, 1.2, 0.6, leaf)

    def cactus(self, x, z, h, c):
        y = self.top[z, x]; self.rod((x, y - 1, z), (x, y + h, z), 2.2, 1.9, c)
        for s in (-1, 1):
            k = h * self.rng.uniform(0.35, 0.6); self.rod((x, y + k, z), (x + s * 5, y + k, z), 1.5, 1.5, c); self.rod((x + s * 5, y + k, z), (x + s * 5, y + k + h * 0.3, z), 1.5, 1.3, c)

    def shroom(self, x, z, h, capc, stem):
        y = self.top[z, x]; self.rod((x, y - 1, z), (x, y + h, z), max(1.4, h * 0.08), max(1.1, h * 0.06), stem)
        r = h * 0.42
        for i in range(int(r * 0.7)):
            rr = r * np.sqrt(max(0, 1 - (i / (r * 0.7)) ** 2)); self.disc(x, int(y + h + i), z, rr, capc[min(len(capc) - 1, int(i / (r * 0.7) * len(capc)))])

    def disc(self, x, y, z, r, c):
        if not 0 <= y < HT:
            return
        zz, xx = np.mgrid[0:S, 0:S]; self.v[y][(xx - x) ** 2 + (zz - z) ** 2 < r * r] = c

    def spire(self, x, z, h, r, cs, lean=0.0):
        y = self.top[min(z, S - 1), min(x, S - 1)]; dx, dz = self.rng.normal(0, lean, 2) * h
        self.rod((x, y - 3, z), (x + dx, y + h, z + dz), r, max(0.5, r * 0.12), cs)

    def rock(self, x, z, r, cs):
        self.ball(x, self.top[z, x] + r * 0.15, z, r, cs, 0.75, 0.25)

    def tufts(self, n, cs, h=3, where=None):
        for _ in range(n):
            x, z = self.rng.integers(6, S - 6, 2)
            if np.hypot(x - S / 2, z - S / 2) > S * 0.46 or self.water[z, x] or (where is not None and not where(x, z)):
                continue
            y = self.top[z, x]
            for k in range(self.rng.integers(1, h + 1)):
                if y + k < HT:
                    self.v[y + k, z, x] = cs[self.rng.integers(len(cs))]


LEAF, PINE, BARK = '3d5c24 4d7030 648a3c 7da04c', '24402a 2f5236 3e6644 527c54', '5a3e26 6b4c30'
GRASS, SOIL, STONE = '6c8a3a 7a9a44 87a650 94ae5c', '6b4a2b 7a5836 5c4026', '6c6860 7c7870 8c877c 5c5854'
SNOW = 'dfe6e6 ecf0ee cfdadd'


def build(name):
    b = name[6:]
    L = Land(name); r = L.rng
    zz, xx = np.mgrid[0:S, 0:S].astype(np.float32); u, w = xx / S, zz / S
    roll = noise(r, 26); fine = noise(r, 9)
    back = np.clip(1 - w * 1.15, 0, 1)             # the far side stands higher, so the picture has a horizon
    mid = lambda x, z: z > S * 0.30
    front = lambda x, z: z > S * 0.55
    river = np.abs(u - 0.5 - 0.17 * np.sin(w * 5.2 + 0.6) - 0.05 * np.sin(w * 13)) * S
    if b in ('temperate_meadow', 'birch_hills', 'chalk_downs', 'steppe', 'savanna', 'blossom_vale', 'mixed_forest', 'deepwood', 'jungle', 'warscar', 'blighted_land', 'witchwood', 'necropolis_plain', 'highland_moor'):
        h = 14 + roll * (2.0 if b in ('steppe', 'savanna', 'warscar', 'necropolis_plain') else 5.0) + back * (24 if b in ('birch_hills', 'chalk_downs', 'highland_moor') else 9) + fine * 0.8
        top = {'steppe': 'b0a05a bcac66 a39250', 'savanna': 'c0a050 cbae5e b08e40', 'warscar': '7a6848 6a5a3e 8a7a56', 'blighted_land': '5c5a46 6a6448 4c4a3a', 'witchwood': '4c5a34 58663c 404c2c',
               'necropolis_plain': '7c7c62 8a8a70 6e6e56', 'highland_moor': '7a6a5a 8a6a7c 6c7044 7c7c4c', 'chalk_downs': '8aa055 9ab060 a8ba70', 'deepwood': '4c6428 58702e 405622', 'jungle': '3f6a26 4c7a2e 5a8a36'}.get(b, GRASS)
        if b == 'temperate_meadow':
            h = np.minimum(h, 8 + river * 0.62); L.ground(h, top, SOIL, 11)
        elif b == 'chalk_downs':
            h = np.where(w > 0.62 + 0.05 * np.sin(u * 9), np.minimum(h, 9 + roll), h + 12); L.ground(h, top, 'e8e4d6 dcd6c6 f0ece0', 8)
        else:
            L.ground(h, top, 'e8e4d6 dcd6c6' if b == 'chalk_downs' else SOIL)
        n, gap, lo, hi = {'birch_hills': (26, 15, 26, 38), 'blossom_vale': (15, 24, 26, 36), 'mixed_forest': (30, 16, 26, 44), 'deepwood': (26, 19, 40, 56), 'jungle': (30, 17, 34, 58), 'witchwood': (17, 21, 30, 44),
                          'blighted_land': (13, 25, 24, 38), 'savanna': (6, 44, 30, 36), 'temperate_meadow': (7, 34, 26, 36), 'chalk_downs': (4, 40, 20, 26), 'highland_moor': (3, 50, 18, 24)}.get(b, (0, 10, 10, 20))
        leaf = L.col({'birch_hills': '8a9a34 a0ac44 b8bc58 c8c86a', 'blossom_vale': 'd694a8 e4aebc f0c8d0 f6dce0', 'savanna': '6a7a30 7c8a3c 8c9a4a', 'jungle': '24521c 2f6424 3e7a2e 549240', 'deepwood': '2a4a1c 375c26 487030'}.get(b, LEAF))
        bark = L.col('e4dfd0 cfc8b6 3a3228' if b == 'birch_hills' else '3a2e26 4a3a30' if b in ('witchwood', 'blighted_land') else BARK)
        pine = L.col(PINE)
        for i, (x, z) in enumerate(L.spots(n, gap)):
            t = int(r.integers(lo, hi))
            if b in ('witchwood', 'blighted_land'):
                L.bare(x, z, t, bark, 1.5)
            elif b == 'savanna':
                L.rod((x, L.top[z, x] - 2, z), (x + 3, L.top[z, x] + t * 0.6, z), 1.7, 1.2, bark)
                for k in range(5):
                    a = k * 1.26; L.ball(x + 3 + np.cos(a) * 8, L.top[z, x] + t * 0.68, z + np.sin(a) * 8, 8, leaf, 0.32, 0.3)
            elif b == 'mixed_forest' and i % 2:
                L.conifer(x, z, t, pine, bark)
            elif b == 'jungle' and i % 3 == 0:
                L.palm(x, z, int(t * 0.7), leaf, bark)
            else:
                L.broad(x, z, t, leaf, bark, 0.06 if b == 'birch_hills' else 0.12, 0.26 if b == 'birch_hills' else 0.42)
        tuft = L.col({'temperate_meadow': 'e8d24a d85a4a e8e4d8 7a9a44 8fae52', 'highland_moor': '9a5a8a b07aa0 7c7c4c', 'steppe': 'c8b670 b8a45c', 'savanna': 'd8bc68 c8a850', 'blossom_vale': 'f0c8d0 e8d24a 8fae52', 'witchwood': '7a5a8a 58663c'}.get(b, top))
        L.tufts({'temperate_meadow': 1800, 'highland_moor': 2600, 'steppe': 2600, 'savanna': 2200}.get(b, 900), tuft, 5 if b in ('steppe', 'savanna') else 1 if b == 'temperate_meadow' else 2)
        st = L.col(STONE)
        if b == 'highland_moor':
            for i in range(7):
                a = i * 0.9; x, z = int(S * 0.5 + np.cos(a) * 24), int(S * 0.62 + np.sin(a) * 20); L.box(x - 3, L.top[z, x] - 2, z - 2, x + 3, L.top[z, x] + int(r.integers(14, 22)), z + 2, st[i % 4])
        if b == 'necropolis_plain':
            for x, z in L.spots(46, 12):
                y = L.top[z, x]; t = int(r.integers(6, 11)); L.box(x - 3, y - 1, z - 1, x + 3, y + t, z + 1, st[int(r.integers(4))])
            for x, z in L.spots(3, 60, mid, 34):
                y = L.top[z, x]; L.box(x - 12, y - 2, z - 12, x + 12, y + 18, z + 12, st[2]); L.box(x - 3, y, z + 11, x + 3, y + 11, z + 13, L.col('1c1812')[0])
                for k in range(8): L.box(x - 13 + k, y + 18 + k, z - 14, x + 13 - k, y + 19 + k, z + 14, st[0])
        if b == 'warscar':
            wd, ir, cl = L.col('5a3e26 6b4c30'), L.col('55585c 70747a'), L.col('8c2a22 2f4a7a')
            for x, z in L.spots(26, 13):
                y = L.top[z, x]; L.rod((x, y - 1, z), (x + r.normal(0, 7), y + int(r.integers(9, 18)), z + r.normal(0, 7)), 0.8, 0.6, wd)
            for i, (x, z) in enumerate(L.spots(5, 40, mid, 26)):
                y = L.top[z, x]; L.rod((x, y, z), (x + 3, y + 30, z), 1.0, 0.8, wd)
                for k in range(12): L.box(x + 3, y + 17 + k, z, x + 15 - (k % 5), y + 18 + k, z + 1, cl[i % 2])
            for x, z in L.spots(7, 26):
                L.ball(x, L.top[z, x] + 6, z, 9, [0], 0.7, 0.1)
            for x, z in L.spots(16, 14): L.rock(x, z, 3, ir)
    elif b in ('alpine', 'pine_upland', 'taiga', 'tundra', 'glacier', 'karst', 'skyshard_reach'):
        peak = {'alpine': 46, 'pine_upland': 26, 'taiga': 14, 'tundra': 8, 'glacier': 26, 'karst': 8, 'skyshard_reach': 8}[b]
        ridge = np.abs(noise(r, 20, 3)); h = 13 + roll * 2.4 + (back ** 1.2) * (peak + peak * (1.3 - np.minimum(ridge, 1.3))) + fine
        if b in ('taiga', 'tundra', 'glacier'):
            top, cap, wat = ('c9d2cf dbe2df b4c0bc', None, 11 if b == 'tundra' else None) if b != 'taiga' else ('8a9a78 a8b098 d2dad4', None, None)
            if b == 'glacier':
                h = np.where(np.abs(((u + w * 0.3) * 9) % 1 - 0.5) < 0.09, h - 9, h); L.ground(h, 'e6eef0 d4e4ea f2f6f6', '9cc4d4 b4d6e2 86b4c8')
            else:
                if wat: h = np.minimum(h, 9 + river * 0.5)
                L.ground(h, top, '6c6860 7c7870', wat, 'a8c8d4 bcd6de')
        elif b == 'skyshard_reach':
            L.ground(h * 0.55, GRASS, STONE)
        else:
            L.ground(h, GRASS, STONE, None, None, (46, SNOW) if b == 'alpine' else None)
        pine, bark = L.col(PINE if b != 'taiga' else '2f4a3e 4a665a 9ab0a8 d2dad4'), L.col(BARK)
        for x, z in L.spots({'alpine': 16, 'pine_upland': 40, 'taiga': 34, 'karst': 10, 'tundra': 0, 'glacier': 0, 'skyshard_reach': 8}[b], 13, lambda x, z: L.top[z, x] < 44):
            L.conifer(x, z, int(r.integers(24, 40)), pine, bark)
        st = L.col(STONE)
        if b == 'karst':
            lf = L.col(LEAF)
            for x, z in L.spots(9, 34, None, 22):
                t = int(r.integers(34, 66)); rr = r.uniform(8, 13)
                for k in range(-4, t): L.ball(x + 2 * np.sin(k * 0.12), L.top[z, x] + k, z, rr * (1 - 0.25 * (k / t) ** 3) * (0.94 + 0.08 * np.sin(k * 0.5)), st[[1, 2, 0]] if k < t - 4 else lf, 0.3, 0.12)
        if b == 'skyshard_reach':
            gr, lf = L.col(GRASS), L.col(LEAF)
            for x, z, y, rr in ((60, 80, 62, 26), (142, 66, 74, 22), (108, 138, 50, 18), (170, 130, 58, 12), (30, 142, 48, 11)):
                for k in range(int(rr * 1.2)): L.ball(x + r.normal(0, 0.7), y - k, z + r.normal(0, 0.7), rr * (1 - k / (rr * 1.25)) ** 0.8, st[[0, 1, 2]], 0.25, 0.25)
                L.ball(x, y + 1, z, rr, gr, 0.09, 0.1); L.top[z, x] = y + 2; L.broad(x, z, 24, lf, bark)
        if b in ('tundra', 'glacier', 'alpine'):
            for x, z in L.spots(16, 18, front): L.rock(x, z, r.uniform(2.5, 6), L.col('c4dce6 e4f0f4 a4ccdc') if b == 'glacier' else st)
        if b == 'glacier':
            ic = L.col('a4ccdc c4e0ea e6f2f6')
            for x, z in L.spots(12, 22, mid): L.spire(x, z, int(r.integers(14, 34)), r.uniform(3, 6), ic, 0.12)
        if b == 'tundra': L.tufts(1500, L.col('a85a3a 8a8a4c b89a5c'), 2)
    elif b in ('badlands', 'redrock_canyon', 'desert_dunes', 'oasis', 'ashlands', 'obsidian_fields', 'crystal_barrens'):
        if b in ('desert_dunes', 'oasis'):
            d = np.sin((u * 1.0 + w * 2.6) * 6.0 + roll * 0.7); h = 13 + 7 * np.maximum(d, -0.3) ** 1 + back * 10
            if b == 'oasis':
                pond = np.hypot((u - 0.5) * 1.0, (w - 0.62) * 1.25) * S; h = np.minimum(h, 7 + pond * 0.28)
            L.ground(h, 'd8b878 e2c488 cca868', 'c09858 b08a4c', 11 if b == 'oasis' else None, '4a8a94 5a9ca4')
        elif b in ('badlands', 'redrock_canyon'):
            m = np.clip((roll + 0.2 + back * 1.4) * 3.0, 0, 1); h = 10 + fine * 0.7 + m * (30 if b == 'badlands' else 48)
            if b == 'redrock_canyon': h = np.minimum(h, 7 + np.maximum(river - 9, 0) * 2.6 + fine)
            L.ground(h, 'c08a58 ca9866 b47e4e', 'a8603a bc7446 8e4a2c d09464 9a5634', 10 if b == 'redrock_canyon' else None, '5a8c94 6a9ca2')
        else:
            h = 11 + roll * 1.6 + fine * 0.8 + back * (30 if b == 'ashlands' else 12) * np.clip(1.2 - np.abs(noise(r, 24)), 0, 1.2)
            L.ground(h, {'ashlands': '5a5450 6a6460 4c4644', 'obsidian_fields': '3a3640 46424e 2e2a34', 'crystal_barrens': '8c8696 9c96a6 7c7686'}[b], {'ashlands': '4a3a34 6a3a28', 'obsidian_fields': '2a2630 38343e', 'crystal_barrens': '6c6678 7c7688'}[b])
            crack = np.abs(noise(r, 13, 1)) < 0.07
            if b == 'ashlands':
                c = L.col('f08a2c ffc05a d85a1c'); m = crack & (w > 0.2); L.v[L.top[m] - 1, zz[m].astype(int), xx[m].astype(int)] = c[r.integers(0, 3, m.sum())]
            cs = L.col({'ashlands': '3a3230 4a403c', 'obsidian_fields': '1e1a26 3c3650 5a5478', 'crystal_barrens': '8ad0dc b4e6ec d8a8e4 6ab4c8'}[b])
            for x, z in L.spots(26 if b != 'ashlands' else 9, 15, None, 18):
                if b == 'ashlands': L.bare(x, z, int(r.integers(18, 28)), cs, 1.2)
                else:
                    for _ in range(3): L.spire(int(np.clip(x + r.integers(-5, 6), 8, S - 8)), int(np.clip(z + r.integers(-5, 6), 8, S - 8)), int(r.integers(10, 38)), r.uniform(1.8, 4.6), cs, 0.22)
        if b in ('badlands', 'desert_dunes', 'redrock_canyon'):
            ca = L.col('4c6a34 5c7c3e 6e8e4a')
            for x, z in L.spots(8, 24, lambda x, z: L.top[z, x] < 24 and z > S * 0.4): L.cactus(x, z, int(r.integers(12, 22)), ca)
            for x, z in L.spots(14, 14, front): L.rock(x, z, r.uniform(2, 5), L.col('a8603a bc7446 d09464'))
        if b == 'oasis':
            lf, bk = L.col('3f6a26 5a8a36 76a448'), L.col('8a6a44 7a5a38')
            for x, z in L.spots(13, 14, lambda x, z: 26 < np.hypot(x - S / 2, (z - S * 0.62) * 1.25) < 62): L.palm(x, z, int(r.integers(24, 38)), lf, bk)
            L.tufts(1500, lf, 4, lambda x, z: np.hypot(x - S / 2, (z - S * 0.62) * 1.25) < 44)
    elif b in ('fen', 'salt_marsh', 'mangrove', 'river_delta', 'lakeland', 'archipelago', 'coastal_cliffs'):
        lake = noise(r, 17 if b in ('fen', 'salt_marsh', 'mangrove') else 25, 2)
        h = {'fen': 11 + lake * 1.5, 'salt_marsh': 10.5 + lake * 1.4, 'mangrove': 9.6 + lake * 1.8, 'river_delta': 14 - 7 * (np.abs(np.sin((u * 3.2 + 0.5 * np.sin(w * 6)) * 3.14)) < 0.36) + back * 7 + roll,
             'lakeland': 11 + lake * 6.5 + back * 12, 'archipelago': 3 + np.maximum(lake, -0.4) * 13, 'coastal_cliffs': np.where(u + 0.10 * np.sin(w * 8) + 0.05 * roll < 0.56, 46 + roll * 3, 4 + fine)}[b]
        water = 10
        L.ground(h, {'salt_marsh': '9a9a5c a8a86a 8a8a50', 'fen': '6a7440 78824a 5c6638', 'mangrove': '6a6a3c 5a5a34', 'coastal_cliffs': GRASS}.get(b, GRASS), 'c8bca0 b4a88c 9c907a' if b == 'coastal_cliffs' else 'c8b078 b89c64' if b == 'archipelago' else SOIL,
                 water, {'fen': '5c6e5c 6a7c66', 'mangrove': '5a7a68 688a74', 'salt_marsh': '8aa8ac 9ab6b8'}.get(b, '5a93a8 6ca4b6 7ab0c0'))
        lf, bk = L.col(LEAF), L.col(BARK)
        if b in ('fen', 'salt_marsh', 'river_delta', 'lakeland'):
            L.tufts(5200 if b != 'lakeland' else 1200, L.col('a8965a 8c8248 c0ac70 6a7440'), 8 if b == 'fen' else 6, lambda x, z: L.top[z, x] < 14)
        n = {'fen': 7, 'salt_marsh': 2, 'river_delta': 10, 'lakeland': 24, 'archipelago': 0, 'coastal_cliffs': 9, 'mangrove': 0}[b]
        for i, (x, z) in enumerate(L.spots(n, 18, lambda x, z: L.top[z, x] > 11)):
            if b == 'fen': L.bare(x, z, int(r.integers(22, 34)), bk)
            elif b == 'lakeland' and i % 3: L.conifer(x, z, int(r.integers(24, 36)), L.col(PINE), bk)
            else: L.broad(x, z, int(r.integers(22, 32)), lf, bk)
        if b == 'archipelago':
            for x, z in L.spots(15, 16, lambda x, z: L.top[z, x] > 12): L.palm(x, z, int(r.integers(20, 32)), lf, bk)
        if b == 'mangrove':
            L.water[:] = False
            for x, z in L.spots(20, 20, None, 20):
                y = 10
                for k in range(7):
                    a = k * 0.9; L.rod((x + np.cos(a) * 8, y - 4, z + np.sin(a) * 8), (x, y + 9, z), 0.8, 1.0, bk)
                L.top[z, x] = y + 7; L.broad(x, z, int(r.integers(20, 30)), lf, bk)
        if b == 'coastal_cliffs':
            st = L.col('9c907a b4a88c c8bca0'); L.water[:] = False
            for x, z in ((150, 60), (168, 118), (140, 156)):
                L.top[z, x] = 6
                for k in range(int(r.integers(16, 34))): L.ball(x, 6 + k, z, 7 - k * 0.12, st, 0.4, 0.2)
    else:                                            # under the earth: a vault cut open towards the reader
        h = 12 + roll * 2.4 + fine; fung = b == 'fungal_forest'
        L.ground(h, '5a4e62 6a5c70 4a4054' if fung else '4a4e58 565a66 3e424c', '3a3444 463e50' if fung else '363a44 424652', 11 if b == 'underdeep' else None, '3a6a7c 4a8494')
        st = L.col('4a4456 5a5266 3a3444' if fung else '444854 525664 363a44')
        wall = np.clip(((0.17 - w) * 9), 0, 1); hw = (wall * 82 + (wall > 0) * noise(r, 10) * 6).astype(int)
        y = np.arange(HT)[:, None, None]; m = (y < hw[None]) & (y < HT - 4); L.v[m] = st[(np.broadcast_to(y, m.shape)[m] // 5) % 3]
        for x, z in L.spots(15, 17, lambda x, z: z < S * 0.5): L.spire(x, z, int(r.integers(12, 46)), r.uniform(3, 6), st, 0.03)
        if fung:
            caps = [L.col('8a3a4a b05a62 d08a88'), L.col('3a6a7c 5a9aa8 8accd0'), L.col('9a7a3a c0a05a e0c88a')]; stem = L.col('d8ccb4 c0b498')
            for i, (x, z) in enumerate(L.spots(30, 17)): L.shroom(x, z, int(r.integers(10, 40)), caps[i % 3], stem)
            L.tufts(900, L.col('8accd0 d8ccb4'), 3)
        else:
            cr = L.col('7ae0e8 a8f0f0 4ab4c4')
            for x, z in L.spots(14, 22):
                for _ in range(3): L.spire(int(np.clip(x + r.integers(-4, 5), 6, S - 6)), int(np.clip(z + r.integers(-4, 5), 6, S - 6)), int(r.integers(6, 18)), r.uniform(1.2, 2.6), cr, 0.3)
            for x, z in L.spots(10, 22): L.shroom(x, z, int(r.integers(8, 18)), L.col('5a9aa8 8accd0'), L.col('b0b4bc'))
    return L


NAMES = '''alpine archipelago ashlands badlands birch_hills blighted_land blossom_vale chalk_downs coastal_cliffs crystal_barrens deepwood
desert_dunes fen fungal_forest glacier highland_moor jungle karst lakeland mangrove mixed_forest necropolis_plain oasis obsidian_fields
pine_upland redrock_canyon river_delta salt_marsh savanna skyshard_reach steppe taiga temperate_meadow tundra underdeep warscar witchwood'''.split()


def names():
    return ['biome_' + n for n in NAMES]


def plate(name, L=None):
    import engrave as E
    L = L or build(name)
    vox = L.v.copy()
    # a worn round plot, open to the reader
    gz, gx = np.mgrid[0:S, 0:S]; an = np.arctan2(gz - S / 2, gx - S / 2)
    rag = 1 + sum(0.02 * np.sin(an * k + L.rng.uniform(0, 6.28)) for k in (2, 3, 5, 8, 13))
    q = S * getattr(L, 'plot', 0.49)
    out = ((gx - S / 2) / q) ** 2 + ((gz - S / 2) / q) ** 2 > rag ** 2
    # the ground ends at the rim; a crown that leans over it stays whole
    vox[(np.arange(HT)[:, None, None] < L.top[None] + 1) & out[None]] = 0; vox[:3] = 0
    if L.water.any():
        vox[:14][:, out & L.water] = 0
    keep = ndi.binary_dilation(~out, iterations=16); vox[:, ~keep] = 0
    if getattr(L, 'plot', 0.49) < 0.49 and not name.endswith('hanging_tree') and not getattr(L, 'whole', False):    # what stood on the ground cut away goes with it
        lab, n = ndi.label(vox > 0, np.ones((3, 3, 3))); big = np.bincount(lab.ravel()) >= 500; big[0] = False; vox[~big[lab]] = 0
    pal = np.array([p for p in L.pal] + [[0, 0, 0]] * (256 - len(L.pal)), np.float32)
    cam = E.camera(30, 24)
    ys, zs, xs = np.nonzero(vox)
    s, centre = E.fit(np.stack([xs, ys, zs], 1)[::7].astype(np.float32), cam, 0.90)
    P, C, N = E.voxel_points(vox, pal, s, cam)
    return E.draw(name, P, C, N, cam, s, centre)
