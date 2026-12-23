#!/usr/bin/env python3
"""The sounds of the dungeon kinds' moments (data/themes/fantasy/dungeons/moments.json; asked for by the dungeons lane).

    python tools/audio_synth/moment_sounds.py [--only name ...] [--sheet DIR]     files, manifest, listening sheet

Three things make them: a struck stone (a few short, dull modes and a crushed contact), timber under load (stick and
slip: small uneven slips drive the beam's own modes) and water over rock (bubbles over a rush). Mono, for the world.
"""
from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import au_kit as k  # noqa: E402
import generate_sfx_pack as g  # noqa: E402

SR = k.SR
ROOT = Path(__file__).resolve().parents[2]


def put(buf: np.ndarray, x: np.ndarray, at: float, gain: float = 1.0) -> None:
    i = int(at * SR)
    n = min(x.size, buf.size - i)
    if n > 0:
        buf[i:i + n] += x[:n] * gain


def fade(x: np.ndarray, a: float = 0.002, r: float = 0.08) -> np.ndarray:
    n, m = max(2, int(a * SR)), max(2, min(int(r * SR), x.size // 2))
    x = x.copy()
    x[:n] *= 0.5 - 0.5 * np.cos(np.linspace(0, math.pi, n))
    x[-m:] *= 0.5 + 0.5 * np.cos(np.linspace(0, math.pi, m))
    return x


def modes(n: int, rows: list[tuple[float, float, float]], rng) -> np.ndarray:
    """Damped modes: (Hz, seconds to 1/e, strength)."""
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f, d, a in rows:
        out += a * np.sin(2 * math.pi * f * t + rng.uniform(0, 0.6)) * np.exp(-t / d)
    return out


def stone(size: float, rng, dur: float | None = None) -> np.ndarray:
    """A stone of `size` metres struck: the larger the lower and the longer. Stone is dull: its modes die in 5 to 40 ms."""
    f0 = 260.0 / max(size, 0.02) ** 0.62
    dur = dur or 0.09 + 0.5 * size
    n = int(dur * SR)
    rows = [(f0 * r * rng.uniform(0.94, 1.06), (0.010 + 0.05 * size) / r ** 0.7, a) for r, a in ((1, 1.0), (1.61, 0.7), (2.33, 0.55), (3.4, 0.35), (4.9, 0.2))]
    x = modes(n, rows, rng)
    crush = g.sos_filter(rng.standard_normal(n), min(f0 * 1.2, 3000), min(f0 * 9, 11000), order=2)
    t = np.arange(n) / SR
    x += 0.55 * crush / np.std(crush) * 0.35 * np.exp(-t / (0.004 + 0.02 * size))
    if size > 0.15:                                                  # the floor answers a heavy one
        x += 0.9 * min(size, 1.0) * np.sin(2 * math.pi * (58 * t - 14 * t * t)) * np.exp(-t / (0.05 + 0.08 * size)) * (1 - np.exp(-t / 0.004))
    return fade(x / np.max(np.abs(x)), 0.0006, 0.03)


def roll(buf: np.ndarray, at: float, span: float, count: int, sizes: tuple[float, float], gain: float, rng, power: float = 1.8) -> None:
    """Stones that go on falling and rolling, thinning out."""
    for _ in range(count):
        u = rng.uniform() ** power
        s = math.exp(rng.uniform(math.log(sizes[0]), math.log(sizes[1])))
        put(buf, stone(s, rng), at + u * span, gain * (1 - 0.8 * u) * (s / sizes[1]) ** 0.45 * rng.uniform(0.4, 1.0))


def grit(n: int, rng, lo: float = 1800, hi: float = 9000, rate: float = 900.0, body: float = 0.25) -> np.ndarray:
    """Sand and gravel running: thousands of small contacts, not a steady hiss."""
    hits = (rng.uniform(size=n) < rate / SR) * rng.exponential(1.0, n) * rng.choice([-1.0, 1.0], n)
    x = g.sos_filter(hits + body * 0.02 * rng.standard_normal(n), lo, hi, order=2)
    return x / max(1e-9, np.std(x)) * 0.1


def groan(dur: float, slip_hz: list[tuple[float, float]], beam: list[tuple[float, float, float]], rng, rough: float = 0.35) -> np.ndarray:
    """Wood that gives: slips at an uneven, wandering rate, each strikes the beam's modes. `slip_hz`: (0..1, Hz) points."""
    n = int(dur * SR)
    hits = np.zeros(n)
    t = 0.0
    xs, ys = [p[0] for p in slip_hz], [p[1] for p in slip_hz]
    while t < dur:
        i = int(t * SR)
        if i < n:
            hits[i] += rng.uniform(0.5, 1.0) * (1.0 if rng.uniform() > 0.12 else 1.8)
        t += (1.0 / float(np.interp(t / dur, xs, ys))) * (1.0 + rough * rng.uniform(-1, 1))
    ir = modes(int(0.35 * SR), beam, rng)
    m = 1 << (hits.size + ir.size).bit_length()
    x = np.fft.irfft(np.fft.rfft(hits, m) * np.fft.rfft(ir, m), m)[:n]
    return x / max(1e-9, np.max(np.abs(x)))


BEAM = [(94, 0.09, 0.8), (173, 0.07, 1.0), (311, 0.05, 0.8), (468, 0.035, 0.6), (742, 0.022, 0.4), (1190, 0.014, 0.25), (2100, 0.007, 0.12)]


def crack(size: float, rng) -> np.ndarray:
    """A timber cracks: a run of tears a few ms apart, then the beam rings short."""
    n = int(0.45 * SR)
    x = np.zeros(n)
    t = 0.0
    for j in range(int(5 + 6 * size)):
        m = int(0.02 * SR)
        tear = g.sos_filter(rng.standard_normal(m), 260, 3800, order=2) * np.exp(-np.arange(m) / (0.0022 * SR))
        put(x, tear / np.max(np.abs(tear)), t, rng.uniform(0.35, 1.0) * (1 - 0.06 * j))
        t += rng.uniform(0.003, 0.022)
    ring = modes(n, [(f * (1.15 - 0.3 * size), d * 1.3, a) for f, d, a in BEAM], rng)
    x += 0.75 * ring / np.max(np.abs(ring))
    return fade(x / np.max(np.abs(x)), 0.0006, 0.1)


def bone(rng, long: float = 0.3) -> np.ndarray:
    """Dry bone: hollow, higher than wood, gone in 15 ms."""
    n = int(0.12 * SR)
    f = 520.0 * (0.3 / long) ** 0.8 * rng.uniform(0.85, 1.2)
    x = modes(n, [(f, 0.013, 1.0), (f * 2.4, 0.009, 0.7), (f * 4.1, 0.006, 0.45), (f * 6.9, 0.003, 0.25)], rng)
    c = g.sos_filter(rng.standard_normal(n), 1500, 8000, order=2) * np.exp(-np.arange(n) / (0.0014 * SR))
    return fade(x / np.max(np.abs(x)) + 0.4 * c / np.max(np.abs(c)), 0.0005, 0.03)


def run_of_water(n: int, rng, strength: np.ndarray, broad: np.ndarray) -> np.ndarray:
    """Water over rock. `strength` 0..1 and `broad` 0..1 (thin trickle to a broad calm rush) along the time."""
    lo = g.sos_filter(g.colored_noise(n, "pink", rng), 90, 700, order=2)
    hi = g.sos_filter(g.colored_noise(n, "pink", rng), 700, 5200, order=2)
    slow = g.sos_filter(rng.standard_normal(n), None, 1.6, order=2)
    slow = 1.0 + 0.35 * slow / np.max(np.abs(slow))
    x = strength * slow * (lo / np.std(lo) * 0.13 * broad + hi / np.std(hi) * 0.05 * (0.45 + 0.55 * broad))
    t = 0.0
    dur = n / SR
    while t < dur - 0.1:
        i = int(t * SR)
        s, b = float(strength[i]), float(broad[i])
        f = math.exp(rng.uniform(math.log(420 - 230 * b), math.log(2300 - 1300 * b)))
        put(x, g.minnaert_bubble(f, rng.uniform(0.02, 0.05) * (1 + b)), t, s * rng.uniform(0.03, 0.2) * (1.0 - 0.45 * b))
        t += rng.exponential(1.0 / (18 + 60 * s))
    return x


def gallery_groan(n, rng):
    x = np.zeros(n)
    put(x, groan(1.8, [(0, 14), (0.35, 26), (0.7, 19), (1, 44)], BEAM, rng) * np.linspace(0.35, 1.0, int(1.8 * SR)) ** 1.4, 0.0, 0.5)
    for at, size, a in ((0.22, 0.5, 0.5), (0.86, 0.8, 0.75), (1.47, 1.0, 1.0)):
        put(x, crack(size, rng), at, a)
    sand = grit(n, rng) * np.interp(np.arange(n) / n, [0, 0.2, 1], [0.0, 0.25, 1.0])
    return x + 0.4 * sand, 0.03                                        # it ends open: the fall comes at once


def gallery_fall(n, rng):
    x = np.zeros(n)
    t = np.arange(n) / SR
    boom = np.sin(2 * math.pi * np.cumsum(34 + 52 * np.exp(-t / 0.09)) / SR) * np.exp(-t / 0.30) * (1 - np.exp(-t / 0.003))
    x += 1.15 * boom
    for _ in range(9):
        put(x, stone(rng.uniform(0.35, 0.9), rng), rng.uniform(0, 0.16), rng.uniform(0.4, 0.8))
    mass = g.sos_filter(g.colored_noise(n, "brown", rng), 45, 1400, order=2)
    x += 0.5 * mass / np.max(np.abs(mass)) * np.exp(-t / 0.38) * (1 - np.exp(-t / 0.01))
    roll(x, 0.14, 2.1, 95, (0.04, 0.42), 0.62, rng)
    x += 1.6 * grit(n, rng, 900, 6500, 1600) * np.interp(t, [0, 0.12, 0.9, 3.0], [0, 1, 0.35, 0.0])
    return x, 0.5


def stone_drop(n, rng):
    x = np.zeros(n)
    put(x, stone(rng.uniform(0.22, 0.3), rng, 0.45), 0.0)
    at, gap, a = 0.0, rng.uniform(0.15, 0.2), 0.34
    for _ in range(3):                                                 # it bounces, each time sooner and weaker
        at += gap
        put(x, stone(rng.uniform(0.16, 0.24), rng), at, a)
        gap *= 0.6
        a *= 0.5
    roll(x, 0.03, 0.4, 9, (0.015, 0.05), 0.22, rng)
    return x, 0.1


def rubble_pull(n, rng):
    x = np.zeros(n)
    drag = int(0.42 * SR)
    scrape = groan(0.42, [(0, 90), (0.5, 150), (1, 70)], [(340, 0.006, 1), (720, 0.004, 0.8), (1500, 0.003, 0.6), (2900, 0.002, 0.4)], rng, 0.7)
    x[:drag] += 0.5 * scrape * np.sin(np.linspace(0, math.pi, drag)) ** 0.7
    x[:drag] += 0.9 * grit(drag, rng, 700, 5000, 1200) * np.sin(np.linspace(0, math.pi, drag))
    put(x, stone(rng.uniform(0.18, 0.24), rng), rng.uniform(0.36, 0.44), 0.7)
    roll(x, 0.34, 0.4, 16, (0.015, 0.07), 0.45, rng, 1.2)
    return x, 0.1


def crew_lift(n, rng):
    x = np.zeros(n)
    for j in range(6):                                                 # six necks, nearly together, over old dry joints
        at = 0.28 + 0.07 * j + rng.uniform(-0.05, 0.05)
        for i in range(int(rng.integers(4, 7))):
            put(x, bone(rng, rng.uniform(0.05, 0.1)), at + i * rng.uniform(0.045, 0.085), rng.uniform(0.12, 0.4))
        put(x, bone(rng, 0.22), at + 0.42 + rng.uniform(0, 0.1), rng.uniform(0.35, 0.6))
    cloth = g.sos_filter(g.colored_noise(n, "pink", rng), 500, 3200, order=2)
    x += 0.05 * cloth / np.std(cloth) * np.sin(np.linspace(0, math.pi, n)) ** 3
    return x, 0.25


def crew_over(n, rng):
    x = np.zeros(n)
    drag = int(0.55 * SR)
    plank = groan(0.55, [(0, 46), (0.6, 75), (1, 58)], [(f * 1.5, d * 0.6, a) for f, d, a in BEAM], rng, 0.55)
    x[:drag] += 0.33 * plank * np.sin(np.linspace(0, math.pi, drag))
    for _ in range(8):
        put(x, bone(rng, rng.uniform(0.15, 0.45)), rng.uniform(0.08, 0.6), rng.uniform(0.15, 0.4))
    for j in range(17):                                                # over the side and on the stone, a heap in half a second
        at = 0.66 + 0.55 * (j / 17) ** 1.25 + rng.uniform(-0.02, 0.02)
        put(x, bone(rng, rng.uniform(0.1, 0.5)), at, (1 - 0.6 * j / 17) * rng.uniform(0.45, 1.0))
        if j < 5:
            put(x, stone(0.05, rng), at, 0.25)
    return x, 0.12


def tide_turn(n, rng):
    t = np.arange(n) / n
    x = run_of_water(n, rng, np.interp(t, [0, 0.15, 0.55, 1], [0, 0.35, 1.0, 0.0]), np.interp(t, [0, 1], [0.0, 0.35]))
    gulp = np.zeros(n)
    for at, f, a in ((0.2, 210, 0.35), (0.47, 165, 0.5), (0.63, 240, 0.25)):    # air driven out under the rock
        put(gulp, g.minnaert_bubble(f, 0.13), at, a)
    return x + 0.6 * gulp, 0.3


def tide_rise(n, rng):
    t = np.arange(n) / n
    x = run_of_water(n, rng, np.interp(t, [0, 0.08, 0.6, 0.88, 1], [0, 0.4, 1.0, 0.75, 0.0]), np.interp(t, [0, 0.15, 0.75, 1], [0.0, 0.15, 1.0, 1.0]))
    lap = np.sin(2 * math.pi * 0.42 * np.arange(n) / SR + 1.7 * np.sin(2 * math.pi * 0.11 * np.arange(n) / SR))
    return x * (1 + 0.22 * lap * np.clip(t * 2 - 0.6, 0, 1)), 1.2


def hull_lift(n, rng):
    x = np.zeros(n)
    big = [(f * 0.62, d * 1.9, a) for f, d, a in BEAM]
    m = int(1.75 * SR)
    long = groan(1.75, [(0, 21), (0.3, 38), (0.7, 55), (1, 27)], big, rng, 0.16)
    x[:m] += long * np.sin(np.linspace(0, math.pi, m)) ** 0.8
    sand = grit(m, rng, 500, 3500, 1500) * np.interp(np.arange(m) / m, [0, 0.15, 0.6, 1], [0, 1, 0.5, 0])
    x[:m] += 0.8 * sand
    for at, hz, a in ((1.55, 120, 0.3), (1.95, 95, 0.22), (2.3, 135, 0.16)):                    # ropes take the load
        r = groan(0.32, [(0, hz), (1, hz * 1.5)], [(610, 0.008, 1), (1270, 0.005, 0.7), (2300, 0.003, 0.4)], rng, 0.4)
        put(x, r * np.sin(np.linspace(0, math.pi, r.size)), at, a)
    slow = groan(1.1, [(0, 17), (0.5, 11), (1, 7)], big, rng, 0.45)
    put(x, slow * np.linspace(1, 0.15, slow.size), 1.85, 0.42)
    return x, 0.35


# name: (maker, seconds, LUFS, what it is)
CUES = {
    "gallery_groan": (gallery_groan, 1.8, -20.0, "Props under load: a groan that rises, three cracks of thick timber, grit running; it ends open"),
    "gallery_fall": (gallery_fall, 3.0, -13.0, "A passage comes down: one blow, stones rolling out, dust settling"),
    **{f"stone_drop_{i}": (stone_drop, 0.7, -19.0, "A head-sized stone falls on stone and bounces out") for i in (1, 2, 3)},
    **{f"rubble_pull_{i}": (rubble_pull, 0.8, -23.0, "A stone dragged out of a heap by hand, small ones after it") for i in (1, 2, 3)},
    "crew_lift": (crew_lift, 1.6, -28.0, "Six dead rowers lift their heads together: dry, small and close"),
    "crew_over": (crew_over, 1.5, -20.0, "Bones over a plank side, a clatter on stone"),
    "tide_turn": (tide_turn, 1.2, -26.0, "The first water runs in under rock"),
    "tide_rise": (tide_rise, 14.0, -23.0, "A basin fills: it starts thin and ends broad and calm"),
    "hull_lift": (hull_lift, 3.0, -21.0, "An old hull comes off the sand: one long groan, then ropes and slow wood"),
}


def make(name: str) -> np.ndarray:
    fn, s, loud, _ = CUES[name]
    x, release = fn(int(round(s * SR)), k.rng(name, "moment"))
    x = fade(g.sos_filter(x, 28, None, order=2), 0.0015, release)
    y = k.level(np.mean(k.stereo(x), axis=1), loud, -4.6)        # mono is written 3 dB higher (au_kit.write)
    return y


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--sheet")
    a = ap.parse_args()
    total, rows, sheet = 0, [], []
    for name, (_, s, _, what) in CUES.items():
        rows.append({"name": name, "kind": "sfx", "seconds": s, "prompt": what + ", no music", "category": "dungeon", "ext": "ogg", **({"long_because": "as long as the basin takes to fill (moments.json rise_s)"} if s > 10 else {}),
                     "generator": "tools/audio_synth/moment_sounds.py"})
        if a.only and name not in a.only:
            continue
        x = make(name)
        total += k.write(x, ROOT / "game/audio/sfx" / f"{name}.ogg", 4.0, mono=True)
        m = k.measure(x)
        print(f"{name:16s} {m['s']:5.2f} s {m['lufs']:6.1f} LUFS peak {m['peak_db']:5.1f} centre {m['bands']['centre_hz']} Hz")
        sheet += [{"x": x, "say": f"{name}, {what}", "gap": 1.2}]
    k.manifest(ROOT / "game/audio/moment_sounds.json", "What happens in a dungeon kind's own room (moments.json); made by tools/audio_synth/moment_sounds.py, mono, heard to 34 m.", rows)
    if a.sheet:
        seq = [dict(r) for r in sheet]
        by = {r["say"].split(",")[0]: r["x"] for r in sheet}
        t = sum(r["x"].shape[0] / SR + r["gap"] for r in seq) + 2.0
        run = [("gallery_groan", 0.0), ("gallery_fall", 1.8)] + [(f"stone_drop_{i}", 4.4 + 0.65 * i) for i in (1, 2, 3)] + [(f"rubble_pull_{i}", 7.5 + 1.1 * i) for i in (1, 2, 3)] \
            + [("crew_lift", 14.0), ("crew_over", 15.6), ("crew_over", 17.1), ("tide_turn", 21.0), ("tide_rise", 22.2), ("hull_lift", 34.5)]
        seq += [{"x": by[nm], "at": t + d, "say": f"{nm}, in its place in the run of the moment"} for nm, d in run]
        print(k.sheet(seq, a.sheet, "Moments of the dungeon kinds: mine, barrow, cove", "First each sound alone, then the three moments as they run in the game. Asked for by the dungeons lane."))
    print(f"{len(rows)} cues, {total} bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
