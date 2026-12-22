"""The codex's landmarks and lairs that no builder makes yet, one small voxel scene each, engraved by engrave.py. Like
landscapes.py these stand for the kind of place, not for one the player can walk to."""
import numpy as np
import landscapes as LS
from landscapes import Land, S, HT, noise

C = S // 2
GROUND = {
    'grass': ('6c8a3a 7a9a44 87a650 94ae5c', '6b4a2b 7a5836 5c4026'), 'moor': ('7a7448 8a8250 6c6840', '6b4a2b 5c4026'), 'sand': ('d8b878 e2c488 cca868', 'c09858 b08a4c'),
    'snow': ('dfe6e6 ecf0ee cfdadd', '8c98a0 9aa8b0'), 'bog': ('5e6638 6c7440 525a34', '4a3a28 3e3024'), 'ash': ('5a5450 6a6460 4c4644', '4a3a34 6a3a28'),
    'dead': ('6c6450 7a7058 5c5444', '4a3c2c 3e3226'), 'rock': ('8c877c 7c7870 98938a', '6c6860 5c5854'), 'clay': ('c08a58 ca9866 b47e4e', 'a8603a bc7446 8e4a2c'), 'cave': ('565a66 4a4e58 626674', '363a44 424652'),
}


def base(name, kind, flat=2.0, water=None, water_col=None, height=None):
    L = Land(name); n = noise(L.rng, 24); f = noise(L.rng, 8); h = 15 + n * flat + f * 0.7
    if height is not None:
        zz, xx = np.mgrid[0:S, 0:S].astype(np.float32); h = h + height(xx - C, zz - C, n)
    L.ground(h, *GROUND[kind], water, water_col); L.st = L.col('6c6860 7c7870 8c877c 5c5854'); L.wd = L.col('5a3e26 6b4c30 4a3220'); L.dk = L.col('17130f')[0]
    L.bone = L.col('d8d0ba c4bca4 e8e2d0'); L.leaf = L.col('3d5c24 4d7030 648a3c 7da04c'); L.cloth = L.col('c8bc9c b8ac8c 8c2a22 6a7a8c'); L.ice = L.col('a4ccdc c4e0ea e6f2f6'); L.glow = L.col('ffd27a ffe9a8')
    L.kind = kind
    return L


def y0(L, x, z):
    return int(L.top[int(np.clip(z, 0, S - 1)), int(np.clip(x, 0, S - 1))])


def hut(L, x, z, w=22, d=18, h=14, wall=None, roof=None, ruin=False, sink=0):
    y = y0(L, x, z) - sink; wall = L.wd if wall is None else wall; roof = L.col('8c6c2c a08038 725620') if roof is None else roof
    for yy in range(h):
        for zz in range(d):
            for xx in range(w):
                if xx in (0, 1, w - 2, w - 1) or zz in (0, 1, d - 2, d - 1):
                    if ruin and yy > h * (0.35 + 0.5 * np.sin(xx * 0.7 + zz)):
                        continue
                    L.box(x - w // 2 + xx, y + yy, z - d // 2 + zz, x - w // 2 + xx + 1, y + yy + 1, z - d // 2 + zz + 1, wall[(xx // 3 + yy) % len(wall)])
    L.box(x - 3, y, z + d // 2 - 2, x + 3, y + 9, z + d // 2 + 1, L.dk)
    if not ruin:
        for k in range(d // 2 + 3):
            L.box(x - w // 2 - 2, y + h + k, z - d // 2 - 3 + k, x + w // 2 + 2, y + h + k + 1, z + d // 2 + 3 - k, roof[(k // 2) % len(roof)])


def tent(L, x, z, r=13, h=17, cs=None, round_=False):
    y = y0(L, x, z); cs = L.cloth[:2] if cs is None else cs
    for k in range(h):
        rr = r * (1 - k / h) if not round_ else (r if k < h * 0.45 else r * np.sqrt(max(0, 1 - ((k - h * 0.45) / (h * 0.58)) ** 2)))
        L.disc(x, y + k, z, rr, cs[(k // 3) % len(cs)])
    L.box(x - 2, y, z + r - 3, x + 3, y + 9, z + r + 1, L.dk)


def fire(L, x, z):
    y = y0(L, x, z)
    for a in range(9):
        L.ball(x + np.cos(a * 0.7) * 5, y, z + np.sin(a * 0.7) * 5, 1.5, L.st)
    c = L.col('f08a2c ffc05a d85a1c'); L.spire(x, z, 8, 2.6, c); L.spire(x + 2, z + 1, 5, 1.6, c)


def mound(L, x, z, r, h, cs=None):
    y = y0(L, x, z) - 2; cs = L.col('6c8a3a 7a9a44 87a650') if cs is None else cs
    L.ball(x, y, z, r, cs, h / r, 0.05)


def mouth(L, x, z, r, h, rock=None, moss=True, face=1.0):
    rock = L.st if rock is None else rock
    y = y0(L, x, z)
    L.ball(x, y, z, r, rock, h / r, 0.16); L.ball(x - r * 0.5, y, z - r * 0.4, r * 0.7, rock, 1.2 * h / r, 0.16); L.ball(x + r * 0.6, y, z - r * 0.3, r * 0.6, rock, h / r, 0.16)
    for k in range(int(r * 0.6)):
        for yy in range(int(h * 0.52)):
            w = r * 0.34 * np.sqrt(max(0, 1 - (yy / (h * 0.55)) ** 2)); L.box(int(x - w), y + yy, int(z + r * 0.45) + k, int(x + w) + 1, y + yy + 1, int(z + r * 0.45) + k + 1, 0 if k > 2 else L.dk)
    if moss:
        L.ball(x, y + h * 0.78, z - 2, r * 0.62, L.leaf[1:3], 0.35, 0.4)


def ribs(L, x, z, n=8, r=15, gap=8, along=1):
    y = y0(L, x, z); L.rod((x - n * gap / 2, y + 2, z), (x + n * gap / 2, y + 4, z), 2.2, 1.6, L.bone)
    for i in range(n):
        q = r * (0.62 + 0.38 * np.sin((i + 0.8) / n * np.pi)); px = x - n * gap / 2 + (i + 0.5) * gap
        for s in (-1, 1):
            pts = [(px, y + 3 + q * 1.15 * np.sin(t), z + s * q * (1 - np.cos(t)) * 0.9) for t in np.linspace(0, 2.3, 7)]
            for a, b in zip(pts, pts[1:]):
                L.rod(a, b, 1.3, 1.1, L.bone)


def skull(L, x, z, r=9):
    y = y0(L, x, z); L.ball(x, y + r * 0.7, z, r, L.bone, 0.85, 0.05); L.ball(x + r, y + r * 0.45, z + 2, r * 0.62, L.bone, 0.8, 0.05)
    for s in (-1, 1): L.ball(x + r * 0.62, y + r * 1.0, z + s * r * 0.5 + 2, max(1.2, r * 0.16), [L.dk])


def ship(L, x, z, n=74, broken=True, cs=None, ice=False):
    cs = L.wd if cs is None else cs; y = y0(L, x, z) - 3
    for i in range(n):
        t = (i / (n - 1)) * 2 - 1; w = 12 * np.sqrt(max(0, 1 - abs(t) ** 2.4)); lift = 9 * abs(t) ** 3
        if broken and 0.05 < t < 0.24: continue
        for yy in range(16):
            ww = w * (0.45 + 0.55 * min(1, yy / 9))
            if broken and yy > 9 + 5 * np.sin(i * 0.5): continue
            for s in (-1, 1): L.box(int(x + t * n / 2), int(y + yy + lift), int(z + s * ww), int(x + t * n / 2) + 1, int(y + yy + lift) + 1, int(z + s * ww) + 2, cs[(yy // 3) % len(cs)])
            if yy == 6: L.box(int(x + t * n / 2), int(y + yy + lift), int(z - ww), int(x + t * n / 2) + 1, int(y + yy + lift) + 1, int(z + ww), cs[i // 4 % len(cs)])
    L.rod((x - 12, y, z), (x - (26 if broken else 12), y + 52, z + (6 if broken else 0)), 1.6, 1.0, cs)
    L.rod((x - 30, y + 36, z), (x + 4, y + 40, z), 0.9, 0.9, cs)


def graves(L, n=22, gap=14):
    for x, z in L.spots(n, gap):
        y = y0(L, x, z); t = int(L.rng.integers(6, 11)); L.box(x - 3, y - 1, z - 1, x + 3, y + t, z + 1, L.st[int(L.rng.integers(4))])


def pool(L, x, z, r, cs, rim=None):
    y = y0(L, x, z)
    for k in range(5): L.disc(x, y + 4 - k, z, r + 3 - k * 0.6, 0)
    L.disc(x, y - 1, z, r + 1, cs[0]); L.disc(x, y - 1, z, r * 0.6, cs[-1])
    if rim is not None:
        for a in np.arange(0, 6.28, 0.32): L.ball(x + np.cos(a) * (r + 2), y, z + np.sin(a) * (r + 2), L.rng.uniform(1.6, 3.2), rim)


def tower(L, x, z, r=12, h=58, cs=None, ruin=True):
    y = y0(L, x, z) - 2; cs = L.st if cs is None else cs
    gz, gx = np.mgrid[0:S, 0:S]; d = np.hypot(gx - x, gz - z); a = np.arctan2(gz - z, gx - x)
    for k in range(h):
        m = (d < r) & (d > r - 3)
        if ruin: m &= k < h * (0.62 + 0.36 * np.sin(a * 2 + 1.2))
        L.v[y + k][m] = cs[((k // 4) + (a[m] * 3).astype(int)) % len(cs)]
    L.box(x - 3, y + 2, z + r - 3, x + 4, y + 13, z + r + 1, L.dk)
    for k in (24, 40): L.box(x - 1, y + k, z + r - 3, x + 2, y + k + 6, z + r + 1, L.dk)


def steps(L, x, z, n=6, w=66, cs=None):
    y = y0(L, x, z) - 1; cs = L.st if cs is None else cs
    for k in range(n):
        q = w // 2 - k * 5; L.box(x - q, y + k * 7, z - q, x + q, y + k * 7 + 7, z + q, cs[k % len(cs)])
    for k in range(n * 7): L.box(x - 5, y + k, z + w // 2 - k * 5 // 7 - 2, x + 5, y + k + 1, z + w // 2 - k * 5 // 7 + 2, cs[1])
    t = y + n * 7; L.box(x - 7, t, z - 7, x + 7, t + 12, z + 7, cs[2]); L.box(x - 3, t, z + 5, x + 3, t + 9, z + 8, L.dk)


def altar(L, x, z, top=None, stain=True):
    y = y0(L, x, z); L.box(x - 12, y, z - 8, x + 12, y + 4, z + 8, L.st[0]); L.box(x - 9, y + 4, z - 5, x + 9, y + 11, z + 5, L.st[1]); L.box(x - 11, y + 11, z - 7, x + 11, y + 14, z + 7, L.st[2])
    if stain: L.box(x - 4, y + 13, z - 4, x + 5, y + 14, z + 7, L.col('5a1a14')[0])
    for s in (-1, 1):
        L.rod((x + s * 20, y, z), (x + s * 20, y + 18, z), 1.6, 1.4, L.st); L.ball(x + s * 20, y + 20, z, 2.6, L.col('f08a2c ffc05a'))


def crates(L, x, z, n=7):
    for i in range(n):
        a, b = x + int(L.rng.integers(-14, 15)), z + int(L.rng.integers(-10, 11)); q = int(L.rng.integers(3, 5)); y = y0(L, a, b); L.box(a - q, y, b - q, a + q, y + q * 2, b + q, L.wd[i % 3]); L.box(a - q, y + q, b - q, a + q, y + q + 1, b + q, L.wd[2])


def sea(name, shore='rock', flat=1.0):
    return base(name, shore, flat, 11, '5a93a8 6ca4b6 7ab0c0', lambda x, z, n: np.where(x + 10 * np.sin(z / 18.0) < -4, 5.0, -9.0))


def build(b):
    n = 'poi_' + b
    G = LS.Land
    if b == 'fairy_ring':
        L = base(n, 'grass'); cap, stem = L.col('8e2f26 b04438 d08070'), L.col('e4dcc4')
        for a in np.arange(0, 6.28, 0.42): L.shroom(int(C + np.cos(a) * 40), int(C + np.sin(a) * 40), int(L.rng.integers(9, 15)), cap, stem)
        for x, z in ((48, 40), (160, 46), (28, 110), (182, 118)): L.broad(x, z, 36, L.leaf, L.wd)
        L.tufts(700, L.col('8fae52 e8d24a'), 2)
    elif b == 'giant_tree' or b == 'hanging_tree':
        L = base(n, 'grass' if b == 'giant_tree' else 'dead')
        if b == 'giant_tree': L.broad(C, C, 88, L.leaf, L.wd, 0.02, 0.5); [L.rod((C, y0(L, C, C) + 8, C), (C + np.cos(a) * 26, y0(L, C, C) - 1, C + np.sin(a) * 26), 4, 1.5, L.wd) for a in np.arange(0, 6.28, 0.8)]; hut(L, 158, 150, 14, 12, 9)
        else:
            L.bare(C, C, 92, L.col('3a2e26 4a3a30'), 1.2)
            for dx, h in ((-24, 30), (14, 26), (30, 34)): L.rod((C + dx, y0(L, C, C) + 46, C + 3), (C + dx, y0(L, C, C) + 46 - h, C + 3), 0.6, 0.6, L.col('a08a5c'))
    elif b in ('waterfall_grotto', 'inverted_waterfall'):
        L = base(n, 'grass'); w = L.col('9cc8d8 c4e2ec e4f2f6')
        if b == 'waterfall_grotto':
            mouth(L, C, 78, 50, 62); L.box(C - 8, 12, 98, C + 8, 60, 102, w[1]); [L.box(C - 8 + i, 12, 101, C - 7 + i, 58 - i % 5, 103, w[i % 3]) for i in range(16)]; pool(L, C, 130, 24, L.col('5a93a8 7ab0c0'), L.st); L.tufts(1300, L.leaf, 4)
        else:
            pool(L, C, 126, 26, L.col('5a93a8 7ab0c0'), L.st); [L.ball(C, 92 - k, 100, 34 * (1 - k / 30.0) ** 0.7, L.st, 0.25, 0.2) for k in range(24)]; L.ball(C, 93, 100, 34, L.col('6c8a3a 7a9a44'), 0.08); [L.box(C - 5 + i, 14, 118, C - 4 + i, 78 - i % 4, 121, w[i % 3]) for i in range(10)]; L.top[88, 112] = 94; L.conifer(112, 88, 14, L.leaf, L.wd)
    elif b == 'beehive_garden':
        L = base(n, 'grass', 1.0); L.tufts(4200, L.col('e8d24a d85a4a c878b0 e8e4d8 7a9a44'), 4); sk = L.col('c4a256 b08e44 9c7c38')
        for x, z in L.spots(11, 30, None, 34): y = y0(L, x, z); L.box(x - 7, y, z - 6, x + 7, y + 7, z + 6, L.wd[0]); L.ball(x, y + 12, z, 8, sk, 1.0, 0.03); L.box(x - 2, y + 8, z + 7, x + 2, y + 10, z + 9, L.dk)
    elif b == 'troll_bridge':
        L = base(n, 'moor', 1.5, 11, '4c6a70 5a7a80', lambda x, z, m: -12.0 * (np.abs(x + 6 * np.sin(z / 16.0)) < 30))
        for x in range(C - 46, C + 47):
            k = (x - C) / 46.0; t = int(19 + 20 * np.sqrt(max(0, 1 - k * k * 0.85)))
            u = int(8 + 22 * np.sqrt(max(0, 1 - (k / 0.62) ** 2))) if abs(k) < 0.62 else 8
            L.box(x, u, C - 11, x + 1, t, C + 11, L.st[(x // 4) % 4])
            for s in (-11, 9): L.box(x, t, C + s, x + 1, t + 6, C + s + 2, L.st[(x // 3) % 4])
        L.ball(C - 4, 15, C + 8, 4, L.col('5a6a44 6e7c50')); [L.box(C - 6 + d, 16, C + 11, C - 5 + d, 17, C + 13, L.glow[0]) for d in (0, 4)]
    elif b in ('ruined_tower', 'necromancer_tower', 'wreckers_light'):
        L = base(n, 'grass' if b == 'ruined_tower' else 'dead') if b != 'wreckers_light' else sea(n)
        if b == 'ruined_tower': tower(L, C, C, 17, 74); [L.rock(x, z, 4, L.st) for x, z in L.spots(16, 12, lambda x, z: np.hypot(x - C, z - C) > 24)]; L.tufts(900, L.leaf, 3)
        elif b == 'necromancer_tower': tower(L, C, C, 14, 78, L.col('2e2a34 3a3442 24202a'), False); L.ball(C, 94, C, 6, L.col('8ad0c0 c8f0e4')); [L.spire(C + int(np.cos(a) * 13), C + int(np.sin(a) * 13), 88, 2.0, L.col('24202a 3a3442')) for a in np.arange(0, 6.28, 1.05)]; [L.bare(x, z, 24, L.col('3a2e26 2e2420'), 1.4) for x, z in L.spots(9, 30, lambda x, z: np.hypot(x - C, z - C) > 34)]; graves(L, 12)
        else: L.rod((66, 18, C), (66, 74, C), 2.0, 1.6, L.wd); L.rod((66, 72, C), (82, 72, C), 1.2, 1.2, L.wd); L.ball(82, 66, C, 5, L.glow); ship(L, 146, 128, 60); [L.rock(x, z, 7, L.st) for x, z in ((120, 90), (138, 76), (112, 150), (170, 90))]
    elif b in ('cave_mouth', 'monster_lair', 'wolf_den', 'oracle_cave', 'troll_den', 'ice_cave', 'lava_tube', 'geode_grotto', 'smugglers_cove'):
        k = {'ice_cave': 'snow', 'lava_tube': 'ash', 'monster_lair': 'dead'}.get(b, 'grass'); L = base(n, k) if b != 'smugglers_cove' else sea(n)
        rock = L.ice if b == 'ice_cave' else L.col('3a3230 4a403c 2e2826') if b == 'lava_tube' else L.col('8a7a9a 9c8cac 74668a') if b == 'geode_grotto' else None
        big = (34, 34) if b == 'wolf_den' else (54, 62); at = (C, 84) if b != 'smugglers_cove' else (72, 92); mouth(L, *at, *big, rock, b in ('cave_mouth', 'wolf_den', 'oracle_cave', 'smugglers_cove'))
        fz = int(at[1] + big[0] * 0.8)
        if b in ('monster_lair', 'wolf_den'): [L.rod((x, y0(L, x, z), z), (x + 5, y0(L, x, z) + 2, z + 3), 0.9, 1.2, L.bone) for x, z in L.spots(16, 8, lambda x, z: z > fz and abs(x - C) < 50)]; skull(L, C + 26, fz + 16, 6)
        if b == 'wolf_den': [L.rod((C, 46, 84), (C + np.cos(a) * 34, 14, 84 + np.sin(a) * 30), 2.4, 1.2, L.wd) for a in np.arange(0.2, 3.1, 0.5)]; L.top[78, C] = 46; L.broad(C, 78, 46, L.leaf, L.wd)
        if b == 'oracle_cave': [L.rod((C + s * 24, 15, fz + 8), (C + s * 24, 34, fz + 8), 2, 1.6, L.st) or L.ball(C + s * 24, 37, fz + 8, 3, L.glow) for s in (-1, 1)]; pool(L, C, fz + 24, 9, L.col('5a93a8 9cc8d8'), L.st)
        if b == 'geode_grotto': [L.spire(int(C + r1), int(fz - 4 + r2), int(L.rng.integers(8, 24)), 2.4, L.col('c890e0 e4b8f4 a470c0'), 0.25) for r1, r2 in L.rng.normal(0, 13, (26, 2))]
        if b == 'lava_tube': [L.box(C - 8 + i % 5, 14, fz + i * 2, C + 2 + i % 7, 16, fz + i * 2 + 2, L.col('f08a2c ffc05a')[i % 2]) for i in range(24)]
        if b == 'ice_cave': [L.spire(x, z, int(L.rng.integers(8, 20)), 2.4, L.ice, 0.1) for x, z in L.spots(14, 14)]
        if b == 'smugglers_cove': crates(L, 74, 152, 9); ship(L, 146, 146, 44, False)
        if b == 'cave_mouth': [L.conifer(x, z, 34, L.leaf, L.wd) for x, z in L.spots(7, 26, lambda x, z: abs(x - C) > 60)]
    elif b in ('bandit_camp', 'nomad_camp'):
        L = base(n, 'grass' if b == 'bandit_camp' else 'moor')
        if b == 'bandit_camp': [tent(L, x, z, 14, 18) for x, z in ((70, 84), (134, 78), (150, 132))]; crates(L, 84, 140)
        else: [tent(L, x, z, 17, 20, L.col('d8ccb0 c8b896 a83a2c'), True) for x, z in ((70, 74), (132, 70), (160, 120), (56, 130))]
        fire(L, C, 116)
    elif b == 'hot_spring':
        L = base(n, 'snow'); pool(L, C, C + 4, 34, L.col('5ab0b0 8ad4cc'), L.st); [L.ball(C + a, 30 + i * 7, C + c, 7 + i, L.col('f4f6f4 e8eeee'), 0.7, 0.8, 0.55) for i, (a, c) in enumerate(((-12, 0), (-6, 4), (10, -8), (14, 2)))]; [L.conifer(x, z, 34, L.col('2f4a3e 4a665a d2dad4'), L.wd) for x, z in L.spots(9, 24, lambda x, z: np.hypot(x - C, z - C) > 58)]
    elif b in ('shipwreck', 'pirate_gibbets', 'frozen_ship'):
        L = sea(n, 'sand' if b != 'pirate_gibbets' else 'rock') if b != 'frozen_ship' else base(n, 'snow', 1.0)
        if b == 'pirate_gibbets':
            for x, z in ((66, 60), (76, 106), (66, 152)): L.rod((x, 14, z), (x, 60, z), 1.6, 1.4, L.wd); L.rod((x, 58, z), (x + 18, 58, z), 1.2, 1.0, L.wd); L.rod((x + 16, 58, z), (x + 16, 48, z), 0.5, 0.5, L.st); L.ball(x + 16, 40, z, 5, L.col('4a4a4c 5a4a3a'), 1.7, 0.2, 0.3)
        else: ship(L, C + (18 if b == 'shipwreck' else 0), C + 8, 96, b == 'shipwreck'); [L.spire(x, z, int(L.rng.integers(8, 22)), 3, L.ice, 0.2) for x, z in L.spots(16, 18)] if b == 'frozen_ship' else crates(L, 62, 150)
    elif b == 'fishing_weir':
        L = base(n, 'grass', 1.5, 12, '5a93a8 6ca4b6 7ab0c0', lambda x, z, m: -11.0 * (np.abs(x + 12 * np.sin(z / 26.0)) < 42)); [L.rod((C - 44 + abs(i) * 2, 6, C + i * 2), (C - 44 + abs(i) * 2, 20, C + i * 2), 0.8, 0.8, L.wd) for i in range(-22, 23)]; [L.rod((C + 44 - abs(i) * 2, 6, C + i * 2), (C + 44 - abs(i) * 2, 20, C + i * 2), 0.8, 0.8, L.wd) for i in range(-22, 23)]; hut(L, 40, 60, 18, 14, 11); L.tufts(900, L.leaf, 5)
    elif b == 'peat_cuttings':
        L = base(n, 'bog', 1.0); [L.box(50 + i * 22, 6 + i, 50, 70 + i * 22, 40, 160, 0) for i in range(5)]; pt = L.col('3a2a1e 4a3626'); [[L.box(48 + i * 22, y0(L, 48, 60), 56 + j * 12, 52 + i * 22, y0(L, 48, 60) + 6 + j % 3, 64 + j * 12, pt[(i + j) % 2]) for j in range(8)] for i in range(5)]; hut(L, 170, 60, 16, 14, 9, L.col('4a5a2c 5c6a34'))
    elif b == 'chalk_figure':
        L = base(n, 'grass', 1.5, None, None, lambda x, z, m: np.clip(-(z - 50) * 0.42, 0, 60)); ck = L.col('f0ece0 e4dfd0')
        def dab(px, pz, r):
            gz, gx = np.mgrid[0:S, 0:S]; m = np.hypot(gx - px, (gz - pz)) < r; zz, xx = np.nonzero(m); [L.v.__setitem__((L.top[z, x] - 1 - d, z, x), ck[(x + z) % 2]) for x, z in zip(xx, zz) for d in (0, 1)]
        for a, c in (((60, 110), (140, 104)), ((140, 104), (166, 74)), ((166, 74), (184, 84)), ((64, 112), (54, 158)), ((78, 112), (84, 160)), ((126, 108), (122, 158)), ((138, 106), (150, 156)), ((60, 110), (34, 128))):
            for t in np.linspace(0, 1, 26): dab(a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t, 6.5 if a[1] < 111 and c[1] < 112 else 3.6)
    elif b == 'tor':
        L = base(n, 'moor'); [[L.box(x - q + k, 14 + k * 11, z - q // 2, x + q - k * 2, 24 + k * 11, z + q // 2, L.st[(k + i) % 4]) for k in range(t)] for i, (x, z, q, t) in enumerate(((C, C, 26, 6), (62, 120, 16, 3), (156, 86, 18, 4)))]; [L.rock(x, z, 5, L.st) for x, z in L.spots(16, 14)]
    elif b in ('mammoth_graveyard', 'dragon_skeleton', 'fossil_bed', 'bone_pit', 'giant_grave'):
        L = base(n, {'mammoth_graveyard': 'snow', 'dragon_skeleton': 'sand', 'fossil_bed': 'clay', 'bone_pit': 'dead'}.get(b, 'grass'))
        if b == 'mammoth_graveyard': [ribs(L, x, z, 6, 13, 7) for x, z in ((72, 76), (140, 130))]; [[L.rod((x, 14, z), (x + 14 * s, 34, z + 4), 2.4, 1.6, L.bone) or L.rod((x + 14 * s, 34, z + 4), (x + 8 * s, 48, z + 8), 1.6, 0.7, L.bone) for s in (-1, 1)] for x, z in ((140, 70), (76, 140))]
        elif b == 'dragon_skeleton': ribs(L, C + 6, C, 10, 30, 10); skull(L, 176, C, 14); [L.ball(46 - i * 5, 16, C + i * 2, 4 - i * 0.4, L.bone) for i in range(8)]; tent(L, C + 6, C + 40, 9, 12)
        elif b == 'fossil_bed': [[L.ball(x + np.cos(a) * a * 1.6, 17, z + np.sin(a) * a * 1.6, 1.6 + a * 0.12, L.bone) for a in np.arange(1, 14, 0.35)] for x, z in ((74, 80), (144, 132))]; ribs(L, 140, 74, 5, 10, 7); ribs(L, 70, 146, 5, 9, 7)
        elif b == 'bone_pit': [L.ball(C, 18, C, 34 - k, [0], 0.4) for k in (0,)]; [L.rod((C + a, 9, C + c), (C + a + d, 13, C + c + e), 1.2, 1.4, L.bone) for a, c, d, e in np.column_stack([L.rng.normal(0, 13, (46, 2)), L.rng.normal(0, 7, (46, 2))])]; skull(L, C + 20, C + 26, 7); ribs(L, C - 26, C + 34, 5, 9, 6)
        else: [L.rock(int(C + np.cos(a) * 66 * r), int(C + np.sin(a) * 26 * r), 6, L.st) for r in (1, 0.7, 0.4) for a in np.arange(0, 6.28, 0.33 / r)]; L.rod((C - 40, 20, C + 24), (C - 62, 26, C + 46), 3.4, 2.8, L.bone); skull(L, C + 62, C + 10, 13)
    elif b == 'ice_shrine':
        L = base(n, 'snow'); [L.spire(int(C + np.cos(a) * 34), int(C + np.sin(a) * 34), 44, 4, L.ice, 0.02) for a in np.arange(0, 6.28, 0.7)]; L.box(C - 9, 14, C - 9, C + 9, 48, C + 9, L.ice[1]); L.box(C - 4, 18, C + 8, C + 4, 40, C + 10, L.col('6a8aa0 8a7a6a')[1]); steps(L, C, C, 1, 40, L.ice); L.box(C - 8, 21, C - 8, C + 8, 56, C + 8, L.ice[2])
    elif b == 'cliff_dwellings':
        L = base(n, 'clay', 1.0, None, None, lambda x, z, m: np.where(z < -14, 66.0, 0.0)); wall = L.col('d8a874 c89864 b88854')
        L.box(34, 38, 74, 176, 66, 96, 0)
        for i in range(8): h = 12 + (i * 7) % 12; L.box(38 + i * 17, 38, 76, 53 + i * 17, 38 + h, 92, wall[i % 3]); L.box(43 + i * 17, 38, 91, 47 + i * 17, 45, 93, L.dk)
        for x in (70, 140): [L.rod((x + s * 3, 14, 98), (x + s * 3, 40, 92), 0.8, 0.8, L.wd) for s in (-1, 1)]; [L.rod((x - 3, 16 + k * 4, 97 - k), (x + 3, 16 + k * 4, 97 - k), 0.6, 0.6, L.wd) for k in range(6)]
    elif b == 'natural_arch':
        L = base(n, 'clay'); cs = L.col('a8603a bc7446 8e4a2c d09464')
        for t in np.linspace(0, np.pi, 90): L.ball(C + np.cos(t) * 48, 14 + np.sin(t) * 58, C, 13 + 6 * abs(np.cos(t)) ** 2, cs, 1.0, 0.12)
        [L.rock(x, z, 6, cs) for x, z in L.spots(12, 18)]
    elif b == 'slot_canyon':
        L = base(n, 'clay', 1.0, 10, '5a8c94 6a9ca2', lambda x, z, m: np.where(np.abs(x + 14 * np.sin(z / 20.0)) > 9, 58.0 + 3 * m, -9.0))
    elif b == 'kurgan':
        L = base(n, 'moor'); mound(L, C, 92, 58, 34, L.col('8a8250 7a7448 98905c')); L.box(C - 7, 14, 148, C + 7, 42, 156, L.st[1]); L.ball(C, 46, 152, 7, L.st); L.tufts(1600, L.col('b0a05a bcac66'), 4)
    elif b == 'termite_cathedral':
        L = base(n, 'sand'); cl = L.col('a8683c b87848 945830'); [L.spire(int(C + a), int(C + c), int(h), r, cl, 0.02) for a, c, h, r in ((0, 0, 80, 15), (-15, 7, 56, 10), (15, 5, 62, 11), (3, 16, 42, 9), (-9, -11, 66, 10), (28, 16, 26, 6), (-28, 16, 22, 6))]; L.tufts(1500, L.col('c8b670 b8a45c'), 5)
    elif b in ('waterhole', 'mirage_pool'):
        L = base(n, 'sand'); pool(L, C, C + 6, 40, L.col('5a93a8 8ac0d0') if b == 'waterhole' else L.col('a8d8e4 d4f0f4')); lf = L.col('6a7a30 7c8a3c'); [L.palm(x, z, 34, lf, L.wd) for x, z in L.spots(6 if b == 'waterhole' else 3, 26, lambda x, z: 46 < np.hypot(x - C, z - C - 6) < 72)]; L.tufts(900, L.col('b0a05a 7a8a40'), 4, lambda x, z: np.hypot(x - C, z - C - 6) < 62) if b == 'waterhole' else None
    elif b == 'buried_city':
        L = base(n, 'sand', 4.0); w = L.col('d8c8a0 c8b48c e4d8b8'); dome = L.col('4a8a94 5a9ca4 3a7a84')
        for i, (x, z) in enumerate(L.spots(15, 24)): y = y0(L, x, z); q = int(L.rng.integers(7, 12)); h = int(L.rng.integers(5, 26)); L.box(x - q, y - 6, z - q, x + q, y + h, z + q, w[i % 3]); L.ball(x, y + h, z, q * 0.9, dome if i % 3 == 0 else w, 0.8, 0.03) if i % 2 == 0 else L.box(x - 2, y + h - 7, z + q - 1, x + 2, y + h - 2, z + q + 1, L.dk)
        L.rod((150, 10, 60), (154, 74, 60), 4, 3.4, w); L.ball(154, 76, 60, 5, dome)
    elif b in ('sulfur_vent', 'blight_heart'):
        L = base(n, 'ash' if b == 'sulfur_vent' else 'dead'); cs = L.col('e0c83c c8a830 f0e070') if b == 'sulfur_vent' else L.col('4a2c4a 6a3a5a 8a4a6a')
        if b == 'sulfur_vent': [(L.ball(x, 14, z, r, cs, 0.9, 0.2), L.ball(x, 14 + r * 0.9, z, r * 0.4, [L.dk])) for x, z, r in ((C, C, 22), (62, 126, 12), (150, 80, 14), (140, 146, 9))]; [L.ball(C + a, 40 + i * 9, C, 7 + i * 2, L.col('ece8d4 dcd8c0'), 0.8, 0.8, 0.6) for i, a in enumerate((0, 4, 10, 18))]
        else: L.spire(C, C, 74, 15, cs, 0.06); [L.rod((C, 18, C), (C + np.cos(a) * 62, 14, C + np.sin(a) * 62), 4, 1, cs) for a in np.arange(0, 6.28, 0.57)]; [L.bare(x, z, 22, L.col('2e2420 3a2e26'), 1.6) for x, z in L.spots(10, 28, lambda x, z: np.hypot(x - C, z - C) > 40)]
    elif b in ('obsidian_quarry', 'glass_garden'):
        L = base(n, 'ash'); g = L.col('1e1a26 3c3650 5a5478') if b == 'obsidian_quarry' else L.col('8ab8a8 b4dccc 5a8a80')
        if b == 'obsidian_quarry': [L.box(60 + k * 9, 8, 60 + k * 9, 150 - k * 9, 40, 150 - k * 9, 0) for k in range(1)]; [L.box(60 + i * 9, 8, 60, 69 + i * 9, 8 + 6 * (abs(i - 4) % 4), 70, g[i % 3]) for i in range(10)]; [L.spire(x, z, int(L.rng.integers(8, 22)), 3, g, 0.2) for x, z in L.spots(20, 12)]; crates(L, 160, 150)
        else: [[L.rod((x, 13, z), (x + np.cos(a) * 9, 13 + h, z + np.sin(a) * 9), 1.4, 0.8, g) or L.rod((x + np.cos(a) * 9, 13 + h, z + np.sin(a) * 9), (x + np.cos(a) * 19, 13 + h * 0.72, z + np.sin(a) * 19), 0.9, 0.5, g) for a in np.arange(0, 6.28, 1.05)] for x, z, h in [(x, z, int(L.rng.integers(18, 44))) for x, z in L.spots(16, 24)]]
    elif b in ('mushroom_hollow', 'spore_shrine'):
        L = base(n, 'cave'); cap, stem = L.col('8a3a4a b05a62 d08a88'), L.col('d8ccb4 c0b498')
        if b == 'mushroom_hollow': L.shroom(C, C, 74, cap, stem); L.rod((C, 12, C), (C, 50, C), 15, 9, stem); L.box(C - 4, 14, C + 9, C + 4, 28, C + 16, L.dk); [L.box(C + s - 2, 34, C + 7, C + s + 2, 39, C + 13, L.glow[0]) for s in (-5, 5)]
        else: altar(L, C, C, None, False); L.shroom(C, C - 14, 46, L.col('3a6a7c 5a9aa8 8accd0'), stem)
        [L.shroom(x, z, int(L.rng.integers(9, 26)), L.col('9a7a3a c0a05a e0c88a') if i % 2 else L.col('3a6a7c 5a9aa8 8accd0'), stem) for i, (x, z) in enumerate(L.spots(14, 20, lambda x, z: np.hypot(x - C, z - C) > 44))]
    elif b == 'resonance_spire':
        L = base(n, 'rock'); L.spire(C, C, 90, 10, L.col('8ad0dc b4e6ec 6ab4c8')); [L.spire(int(C + np.cos(a) * 26), int(C + np.sin(a) * 26), int(18 + 14 * np.sin(a * 3) ** 2), 3.5, L.col('8ad0dc b4e6ec'), 0.12) for a in np.arange(0, 6.28, 0.6)]
    elif b == 'skyshard_isle':
        L = base(n, 'grass'); [L.ball(C, 74 - k, C - 8, 40 * (1 - k / 36.0) ** 0.75, L.st, 0.25, 0.2) for k in range(32)]; L.ball(C, 75, C - 8, 40, L.col('6c8a3a 7a9a44 87a650'), 0.07); L.top[C - 60:C + 60, C - 60:C + 60] = 77; hut(L, C - 10, C - 10, 18, 14, 9); L.broad(C + 20, C - 6, 22, L.leaf, L.wd); [L.rod((C + s * 26, 66, C + 8), (C + s * 58, 14, C + 46), 0.9, 0.9, L.col('4a4a4c 5a5c60')) for s in (-1, 1)]
    elif b == 'sinkhole':
        L = base(n, 'grass'); gz, gx = np.mgrid[0:S, 0:S]; d = np.hypot(gx - C, gz - C); m = d < 46; L.v[3:, m] = 0; L.v[:3, m] = L.col('3a6a7c')[0]; rim = (d < 52) & ~m; L.v[:15, rim] = L.st[1]; L.tufts(1300, L.leaf, 4, lambda x, z: np.hypot(x - C, z - C) > 48); [L.broad(x, z, 30, L.leaf, L.wd) for x, z in L.spots(8, 26, lambda x, z: np.hypot(x - C, z - C) > 62)]
    elif b in ('sunken_temple', 'overgrown_ziggurat'):
        L = base(n, 'grass', 1.5, 14 if b == 'sunken_temple' else None, '5a8a80 6a9a90', (lambda x, z, m: -9.0 + 0 * x) if b == 'sunken_temple' else None); L.water[:] = False; steps(L, C, C - 6, 6 if b != 'sunken_temple' else 5, 96)
        for x, z in L.spots(34, 9, lambda x, z: abs(x - C) < 52 and abs(z - C + 6) < 52): t = np.nonzero(L.v[:, z, x])[0].max(); L.ball(x, t, z, 4, L.leaf, 0.5, 0.5)
        if b != 'sunken_temple': [L.broad(x, z, 40, L.leaf, L.wd) for x, z in L.spots(10, 24, lambda x, z: np.hypot(x - C, z - C) > 66)]
        else: L.tufts(1000, L.leaf, 5, lambda x, z: np.hypot(x - C, z - C) > 72)
    elif b in ('drowned_village', 'stilt_village_ruin', 'plague_village'):
        wet = b != 'plague_village'; L = base(n, 'bog' if wet else 'dead', 1.0, 14 if wet else None, '5a7a80 6a8a90', (lambda x, z, m: -8.0 + 0 * x) if wet else None); L.water[:] = False
        for i, (x, z) in enumerate(L.spots(7, 42, None, 34)):
            if b == 'drowned_village': L.top[z, x] = 6; hut(L, x, z, 24, 18, 12)
            elif b == 'stilt_village_ruin': [L.rod((x + a, 4, z + c), (x + a, 26, z + c), 1.0, 1.0, L.wd) for a in (-10, 10) for c in (-8, 8)]; L.box(x - 13, 25, z - 11, x + 13, 27, z + 11, L.wd[1]); L.top[z, x] = 27; hut(L, x, z, 20, 16, 10, None, None, i % 2 == 0)
            else: hut(L, x, z, 24, 18, 13, L.col('d8ccb0 c8b896')); y = y0(L, x, z); [L.box(x + 5 + k, y + 3 + k, z + 8, x + 7 + k, y + 5 + k, z + 11, L.cloth[2]) or L.box(x + 11 - k, y + 3 + k, z + 8, x + 13 - k, y + 5 + k, z + 11, L.cloth[2]) for k in range(7)]
    elif b == 'floodgate':
        L = base(n, 'grass', 1.0, 24, '5a93a8 6ca4b6 7ab0c0', lambda x, z, m: np.where(np.abs(x) < 34, np.where(z < 0, -4.0, -11.0), 14.0)); L.v[12:24, C + 4:, C - 34:C + 34] = 0
        [L.box(C + x - 5, 4, C - 6, C + x + 5, 52, C + 6, L.st[i % 4]) for i, x in enumerate((-34, 0, 34))]; [L.box(C + s - 12, 8, C - 1, C + s + 12, 34, C + 2, L.wd[0]) for s in (-17, 17)]; L.box(C - 40, 50, C - 7, C + 40, 54, C + 7, L.wd[1]); [L.box(C + s - 3, 10, C + 2, C + s + 3, 24, C + 4, L.col('c4e2ec')[0]) for s in (-17, 17)]
    elif b == 'battlefield':
        L = LS.build('biome_warscar'); L.bone = L.col('d8d0ba c4bca4 e8e2d0'); L.wd = L.col('5a3e26 6b4c30 4a3220'); crates(L, C, 130, 5)
    elif b == 'sacrificial_altar':
        L = base(n, 'dead'); altar(L, C, C); [L.box(x - 4, 13, z - 3, x + 4, 13 + int(L.rng.integers(22, 36)), z + 3, L.st[i % 4]) for i, (x, z) in enumerate([(int(C + np.cos(a) * 50), int(C + np.sin(a) * 50)) for a in np.arange(0, 6.28, 0.7)])]
    elif b == 'bog_body_site':
        L = base(n, 'bog', 1.2, 12, '4a5a4c 566858', lambda x, z, m: 1.6 * m); L.water[:] = False; L.box(C - 26, 9, C - 14, C + 26, 40, C + 14, 0); sk = L.col('5a4230 6a4e38 4a3626'); L.ball(C - 16, 12, C, 5, sk); L.rod((C - 12, 11, C), (C + 6, 11, C + 2), 4.2, 3.2, sk); L.rod((C + 6, 11, C + 2), (C + 20, 11, C - 4), 2.4, 1.6, sk); L.rod((C - 6, 11, C + 3), (C + 4, 11, C + 9), 1.6, 1.2, sk); L.tufts(3600, L.col('a8965a 8c8248 6a7440'), 6, lambda x, z: abs(x - C) > 30 or abs(z - C) > 18)
    elif b in LAIRS:
        k, f = LAIRS[b]; L = base(n, k) if b not in ('sea_cave', 'skerry', 'channel', 'deep_water', 'deep_channel') else sea(n); f(L)
    else:
        raise KeyError(b)
    return L


def _water(L, r=52, cs='4c7a90 5a8a9e 6a9aae'):
    pool(L, C, C, r, L.col(cs), L.st); L.tufts(1500, L.leaf, 5, lambda x, z: np.hypot(x - C, z - C) > r + 4)


def _web(L):
    w = L.col('e8e6de d4d2ca'); [L.bare(x, z, 44, L.wd, 1.2) for x, z in ((60, 70), (150, 74), (64, 146), (150, 140))]
    for a in np.arange(0, 6.28, 0.52): L.rod((C, 46, C), (C + np.cos(a) * 46, 26 + 22 * abs(np.sin(a)), C + np.sin(a) * 40), 0.5, 0.5, w)
    for r in (12, 22, 32, 42): [L.rod((C + np.cos(a) * r, 46 - r * 0.3, C + np.sin(a) * r * 0.87), (C + np.cos(a + 0.52) * r, 46 - r * 0.3, C + np.sin(a + 0.52) * r * 0.87), 0.5, 0.5, w) for a in np.arange(0, 6.28, 0.52)]
    [L.ball(x, 22, z, 5, w, 1.6) for x, z in ((90, 130), (126, 82))]


def _nest(L, y=16, r=20):
    for a in np.arange(0, 6.28, 0.12): L.rod((C + np.cos(a) * r, y, C + np.sin(a) * r), (C + np.cos(a + 0.5) * (r + 3), y + 5 + 2 * np.sin(a * 5), C + np.sin(a + 0.5) * (r + 3)), 1.2, 0.8, L.wd)
    [L.ball(C + dx, y + 5, C + dz, 5.5, L.col('e8e0c8 d4c8a8'), 1.25, 0.03) for dx, dz in ((-6, 0), (6, -3), (1, 7))]


def _burrows(L):
    for x, z in L.spots(9, 34): mound(L, x, z, 15, 11, L.col('7a5836 8a6844 6b4a2b')); y = y0(L, x, z); L.ball(x, y + 3, z + 12, 5, [L.dk], 0.8, 0.02)


LAIRS = {
    'bog_pool': ('bog', lambda L: _water(L, 46, '4a5a4c 566858 606e5a')), 'lake': ('grass', lambda L: _water(L, 62)), 'loch': ('moor', lambda L: _water(L, 62, '3a5a70 4a6a80')), 'spring_pool': ('grass', lambda L: _water(L, 34, '6ab0c0 8ad0dc')),
    'frozen_lake': ('snow', lambda L: _water(L, 60, 'a4ccdc c4e0ea')), 'pool': ('grass', lambda L: _water(L, 40)), 'cave_river': ('cave', lambda L: _water(L, 48, '3a6a7c 4a8494')), 'cenote': ('grass', lambda L: _water(L, 40, '3a8a94 5aaab0')), 'wallow': ('bog', lambda L: _water(L, 30, '5c4630 6a5238')),
    'web_hollow': ('dead', _web), 'eyrie': ('rock', lambda L: ([L.box(C - 30 + k, 13 + k * 7, C - 28 + k, C + 30 - k, 21 + k * 7, C + 28 - k, L.st[k % 4]) for k in range(6)], _nest(L, 56, 17))), 'rookery': ('dead', lambda L: (L.bare(C, C, 78, L.wd, 1.2), _nest(L, 15, 12))),
    'hive': ('grass', lambda L: (L.bare(C - 24, C, 80, L.wd, 1.0), [L.ball(C + 6, 60 - k * 5, C + 6, 17 - abs(k - 3) * 2.6, L.col('c8a048 b48c3c e0bc64'), 0.45, 0.05) for k in range(8)])), 'warren': ('grass', _burrows), 'rat_warren': ('dead', _burrows), 'burrow': ('grass', _burrows),
    'kopje': ('sand', lambda L: [L.ball(C + a, 14 + h, C + c, q, L.st, 0.85, 0.08) for a, h, c, q in ((0, 6, 0, 26), (-24, 2, 14, 18), (26, 2, 10, 17), (4, 28, 0, 17), (-10, 26, 8, 13))]),
    'skerry': ('rock', lambda L: [L.ball(x, 10, z, q, L.st, 0.9, 0.16) for x, z, q in ((150, 90, 18), (128, 130, 12), (164, 140, 14), (134, 62, 10))]),
}


def names():
    return ['poi_' + n for n in ('fairy_ring giant_tree hanging_tree waterfall_grotto inverted_waterfall beehive_garden troll_bridge ruined_tower necromancer_tower wreckers_light cave_mouth monster_lair wolf_den oracle_cave '
        'ice_cave lava_tube geode_grotto smugglers_cove bandit_camp nomad_camp hot_spring shipwreck pirate_gibbets frozen_ship fishing_weir peat_cuttings chalk_figure tor mammoth_graveyard dragon_skeleton fossil_bed bone_pit '
        'giant_grave ice_shrine cliff_dwellings natural_arch slot_canyon kurgan termite_cathedral waterhole mirage_pool buried_city sulfur_vent blight_heart obsidian_quarry glass_garden mushroom_hollow spore_shrine '
        'resonance_spire skyshard_isle sinkhole sunken_temple overgrown_ziggurat drowned_village stilt_village_ruin plague_village floodgate battlefield sacrificial_altar bog_body_site').split()] + ['poi_' + n for n in LAIRS] + list(SPELLS) + list(JARS)


# ---- magic: seven schools and seven shapes of a spell on a standing stone, reagents in a jar, brews in a flask
HUE = {'heat': 'f08a2c ffc05a d85a1c', 'cold': '9cd8ec d4f0f8 6ab8dc', 'charge': 'e8e070 fff8b0 b8a8f0', 'water': '4a90b8 7ac0dc a8dcec', 'earth': '8a6a3c a8844c 6c8a3a', 'rot': '6a7a2c 8a9a3c 5a3a5a', 'sanctity': 'f4e4a0 fff6d0 e0c060'}
JAR = {'dream': 'b890d8 d8b8f0', 'ember': 'f08a2c ffc05a', 'frost': '9cd8ec e4f6fa', 'grave': '6a6458 8a8474', 'lens': 'd8ecf0 b0d4dc', 'oil': '8a5a1c b07a2c', 'ore': '7a7c84 a0a4ac', 'relic': 'e0c060 f4e4a0', 'salt': 'f0eee8 dcd8d0', 'spore': '7a9a3c a8b85a', 'storm': 'b8a8f0 e8e070',
       'bomb': 'd85a1c 3a2a22', 'decoction': '6a8a3c 8aa85a', 'extract': '8a2c3a b04a5a', 'flask': '4a90b8 7ac0dc', 'powder': 'c8b088 e0ccaa', 'tincture': '9a5ab0 c08ad4', 'oil_': 'b07a2c d8a040'}


def plinth(L, r=30):
    L.disc(C, 15, C, r + 4, L.st[0]); L.disc(C, 16, C, r + 4, L.st[1]); [L.disc(C, 17 + k, C, r, L.st[1 + k % 3]) for k in range(6)]; return 23


def spell(kind, key):
    L = base('spell_' + key, 'moor'); y = plinth(L); cs = L.col(HUE[key]) if kind == 'school' else L.col('b8a8f0 e4dcff 8a7ad8')
    if key == 'heat': [L.spire(C + a, C + c, h, w, cs) for a, c, h, w in ((0, 0, 58, 11), (-13, 6, 34, 7), (13, 4, 40, 8), (3, 14, 26, 6))]
    elif key == 'cold': [L.spire(int(C + np.cos(a) * d), int(C + np.sin(a) * d), h, 4.5, cs, 0.10) for d, h in ((0, 60), (12, 38), (20, 22)) for a in np.arange(0, 6.28, 6.28 if d == 0 else 1.05)]
    elif key == 'charge':
        for s in (-1, 1): L.rod((C + s * 20, y, C), (C + s * 20, y + 34, C), 3, 2, L.st)
        pts = [(C - 20 + i * 5, y + 34 + (9 if i % 2 else -5) + 4 * np.sin(i), C + (4 if i % 2 else -3)) for i in range(9)]; [L.rod(a, b, 1.7, 1.7, cs) for a, b in zip(pts, pts[1:])]; [L.rod(pts[i], (pts[i][0] + 6, pts[i][1] + 17, C), 1.0, 0.6, cs) for i in (2, 5, 7)]
    elif key == 'water': [L.disc(C, y + k, C, 8 + 15 * abs(np.sin(k * 0.115)) ** 1.5, cs[(k // 3) % 3]) for k in range(44)]; [L.ball(C + np.cos(a) * 26, y + 30 + 8 * np.sin(a * 3), C + np.sin(a) * 26, 2.6, cs) for a in np.arange(0, 6.28, 0.6)]
    elif key == 'earth': [L.ball(C + a, y + h, C + c, q, L.st, 0.9, 0.2) for a, h, c, q in ((0, 8, 0, 18), (3, 26, -2, 13), (-2, 40, 1, 9))]; L.ball(C - 2, y + 48, C, 9, cs, 0.4, 0.3); L.top[C, C] = y + 48; L.conifer(C, C, 20, L.leaf, L.wd)
    elif key == 'rot': [L.shroom(int(C + a), int(C + c), int(y - 14 + h), cs, L.col('c8c0a0 a8a080')) for a, c, h in ((0, 0, 40), (-15, 8, 24), (14, 6, 30), (4, 18, 16), (-8, -14, 28))]; skull(L, C + 10, C + 24, 6)
    elif key == 'sanctity': [L.rod((C, y + 34, C), (C + np.cos(a) * 25, y + 34 + np.sin(a) * 25, C), 1.4, 0.8, cs) for a in np.arange(0, 6.28, 0.524)]; L.ball(C, y + 34, C, 10, cs); L.rod((C, y, C), (C, y + 26, C), 2.4, 2.0, L.st)
    elif key == 'touch': L.rod((C - 26, y + 6, C), (C + 4, y + 26, C), 5, 4, L.col('d6a47e b88462')); L.ball(C + 10, y + 30, C, 8, L.col('d6a47e b88462')); L.ball(C + 19, y + 34, C, 6, cs)
    elif key == 'bolt': L.rod((C - 34, y + 22, C), (C + 28, y + 30, C), 1.4, 3.6, cs); L.ball(C + 30, y + 30, C, 6.5, cs); L.spire(C, C, 8, 3, L.st)
    elif key == 'cone': [L.rod((C - 28, y + 22, C), (C + 28, y + 22 + 20 * np.sin(a), C + 20 * np.cos(a)), 1.2, 1.6, cs) for a in np.arange(0, 6.28, 0.35)]
    elif key == 'wave': [L.box(C - 30, y, C - 26 + i * 6, C + 30, int(y + 6 + 26 * np.exp(-((i - 5) / 2.0) ** 2)), C - 20 + i * 6, cs[i % 3]) for i in range(9)]
    elif key == 'rune': [L.rod((C + np.cos(a) * 24, y + 1, C + np.sin(a) * 24), (C + np.cos(a + 0.2) * 24, y + 1, C + np.sin(a + 0.2) * 24), 1.6, 1.6, cs) for a in np.arange(0, 6.28, 0.2)]; [L.rod((C + np.cos(a) * 22, y + 1, C + np.sin(a) * 22), (C + np.cos(a + 2.51) * 22, y + 1, C + np.sin(a + 2.51) * 22), 1.3, 1.3, cs) for a in np.arange(-1.57, 4.7, 1.257)]
    elif key == 'ward': [[L.box(C - 26 + c * 9 + (k % 2) * 4, y + k * 7, C - 2, C - 19 + c * 9 + (k % 2) * 4, y + 6 + k * 7, C + 3, cs[(c + k) % 3]) for c in range(6)] for k in range(7)]
    elif key == 'aura': [L.ball(C + np.cos(a) * 27 * np.cos(e), y + 24 + 26 * np.sin(e), C + np.sin(a) * 27 * np.cos(e), 1.5, cs) for e in np.arange(-0.8, 1.5, 0.3) for a in np.arange(0, 6.28, 0.26)]; L.rod((C, y, C), (C, y + 24, C), 4.5, 4, L.cloth[2:]); L.ball(C, y + 31, C, 5, L.col('d6a47e b88462'))
    return L


def jar(key, flask):
    L = base('jar_' + key, 'cave'); y = plinth(L, 34); cs = L.col(JAR[key]); gl = L.col('c4dcd8 dcecea'); n = 40 if not flask else 34
    for k in range(n):
        r = 17 if not flask else (6 + 15 * np.sin(min(k / 24.0, 1) * np.pi) ** 0.7 if k < 24 else 6)
        gz, gx = np.mgrid[0:S, 0:S]; d = np.hypot(gx - C, gz - C); fill = k < (n * 0.62 if not flask else 17)
        L.v[y + k][d < r] = 0; L.v[y + k][(d < r) & (d > r - (1.2 if not fill else 99))] = 0
        m = d < r; L.v[y + k][m] = cs[(k // 3) % 2] if fill else gl[k // 4 % 2]
    [L.disc(C, y + n + k, C, 8 if flask else 13, L.wd[k % 3]) for k in range(6)]
    [L.ball(C + a, y + 2, C + c, q, cs, 0.8, 0.3) for a, c, q in ((25, 10, 4), (-24, 14, 3), (20, 22, 3))]
    return L


SPELLS = {'arcana_school_' + k: ('school', k) for k in HUE} | {'arcana_form_' + k: ('form', k) for k in ('touch', 'bolt', 'cone', 'wave', 'rune', 'ward', 'aura')}
JARS = {'arcana_reagent_reagent_' + k: (k, False) for k in ('dream', 'ember', 'frost', 'grave', 'lens', 'oil', 'ore', 'relic', 'salt', 'spore', 'storm')} | {'arcana_formula_' + k: ('oil_' if k == 'oil' else k, True) for k in ('bomb', 'decoction', 'extract', 'flask', 'oil', 'powder', 'tincture')}


# How much of the plot a small subject keeps round it (landscapes.py draws 0.49 of the side).
PLOT = {0.36: 'bandit_camp ruined_tower hanging_tree giant_tree ice_shrine sacrificial_altar kurgan resonance_spire termite_cathedral bog_body_site blight_heart giant_grave nomad_camp fossil_bed tor',
        0.30: 'eyrie hive rookery kopje bone_pit spring_pool wallow bog_pool cenote web_hollow', 0.42: 'necromancer_tower wolf_den mammoth_graveyard mushroom_hollow inverted_waterfall skyshard_isle dragon_skeleton pool'}


def plate(name):
    if name in SPELLS or name in JARS:
        L = spell(*SPELLS[name]) if name in SPELLS else jar(*JARS[name])
        L.plot, L.whole = 0.23, name in SPELLS
        return LS.plate(name, L)
    L = build(name[4:])
    L.plot = next((k for k, v in PLOT.items() if name[4:] in v.split()), 0.49)
    return LS.plate(name, L)
