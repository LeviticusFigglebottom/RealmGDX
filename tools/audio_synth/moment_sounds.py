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
from functools import partial
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import au_kit as k  # noqa: E402
import animal_voices as av  # noqa: E402
import generate_sfx_pack as g  # noqa: E402
import people_sounds as ps  # noqa: E402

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


def ramp(n: int, *pts) -> np.ndarray:
    return np.interp(np.arange(n) / n, [p[0] for p in pts], [p[1] for p in pts])


def breath(n: int, rng, lo: float, hi: float) -> np.ndarray:
    x = g.sos_filter(g.colored_noise(n, "pink", rng), lo, hi, order=2)
    return x / np.std(x) * 0.2


def candle(rng, n: int = 9000) -> np.ndarray:
    """One flame goes: the puff that takes it, then the wet hiss of the wick."""
    puff = breath(n, rng, 160, 900) * ramp(n, (0, 0), (0.06, 1), (0.25, 0.12), (1, 0))
    hiss = breath(n, rng, 2600, 9500) * ramp(n, (0, 0), (0.12, 0.2), (0.3, 0.3), (0.6, 0.08), (1, 0))
    return puff + 0.7 * hiss


def wick_out(n, rng):
    x = np.zeros(n)
    for i in range(int(rng.integers(4, 6))):                          # a cluster: four or five, not at once
        put(x, candle(rng, int(rng.uniform(0.13, 0.2) * SR)), 0.005 + 0.045 * i + rng.uniform(0, 0.02), rng.uniform(0.45, 1.0))
    return x, 0.08


def dark_falls(n, rng):
    """The room's air goes under; what is left is a slow breath in the low, twice, too large for a man."""
    air = breath(n, rng, 70, 1500) * ramp(n, (0, 0), (0.03, 1), (0.22, 0.5), (0.42, 0.05), (1, 0.0))
    chest = breath(n, rng, 38, 150) * ramp(n, (0, 0), (0.36, 0.0), (0.52, 1.0), (0.64, 0.25), (0.8, 0.85), (1, 0))
    throat = breath(n, rng, 260, 620) * ramp(n, (0, 0), (0.4, 0.0), (0.53, 0.16), (0.64, 0.02), (0.8, 0.12), (1, 0))
    return 0.45 * air + 1.5 * chest + throat, 0.5


def wick_takes(n, rng):
    x = breath(n, rng, 140, 800) * ramp(n, (0, 0), (0.1, 0.15), (0.24, 0.8), (0.4, 0.3), (1, 0))
    x += 0.35 * breath(n, rng, 1500, 6500) * ramp(n, (0, 0), (0.05, 0.9), (0.2, 0.5), (0.5, 0.1), (1, 0))
    for _ in range(11):                                               # the wick spits as it takes
        put(x, ps.burst(0.006, 1800, 8000, 0.0012, rng), rng.uniform(0.02, 0.42), rng.uniform(0.08, 0.35))
    return x, 0.15


def heads(n, rng, turns: int, last: float, stop: bool) -> np.ndarray:
    """Stone turning on stone: each head its own weight, its own start, a slow grind with catches in it."""
    x = np.zeros(n)
    for j in range(turns):
        size = rng.uniform(0.7, 1.3)
        d = rng.uniform(0.75, 1.15)
        at = rng.uniform(0, max(0.05, last - d))
        body = [(148 / size, 0.02, 1.0), (276 / size, 0.014, 0.8), (505 / size, 0.009, 0.6), (980 / size, 0.005, 0.35), (1900 / size, 0.003, 0.16)]
        rate = rng.uniform(38, 70)
        gr = groan(d, [(0, rate * 0.5), (0.3, rate), (0.55, rate * 0.7), (0.8, rate * 1.1), (1, rate * 0.35)], body, rng, 0.55)
        env = ramp(gr.size, (0, 0), (0.15, 0.8), (0.45, 1.0), (0.52, 0.45), (0.6, 0.95), (0.9, 0.6), (1, 0))
        dust = 0.5 * grit(gr.size, rng, 1200, 5000, 700)
        put(x, (gr + dust) * env, at, rng.uniform(0.3, 1.0) ** 1.4)
    if stop:                                                          # and all stand
        put(x, stone(0.85, rng, 0.55), last - 0.02, 1.25)
        put(x, stone(0.12, rng), last + 0.16, 0.12)
    return x


def heads_turn(n, rng):
    return heads(n, rng, 10, 1.95, False), 0.12


def heads_away(n, rng):
    return heads(n, rng, 10, 1.9, True), 0.2


def bench_over(n, rng):
    x = np.zeros(n)
    m = int(0.24 * SR)
    put(x, groan(0.24, [(0, 60), (1, 130)], BEAM, rng, 0.5) * ramp(m, (0, 0), (0.6, 1), (1, 0.2)), 0.0, 0.3)
    for at, a, size in ((0.11, 0.55, 0.3), (0.23, 0.65, 0.35), (0.36, 1.0, 0.9)):             # two benches, then the long table
        put(x, ps.thud(170 - 80 * size, 62, 0.28, rng, 1.4, 0.2), at, 0.4 * a)
        put(x, ps.struck("wood", "blunt", rng), at, 0.7 * a)
        put(x, ps.struck("wood", "point", rng), at + rng.uniform(0.05, 0.09), 0.3 * a)
    for j in range(8):                                                # tin and cups after
        f = rng.uniform(900, 2100)
        cup = ps.modes(0.22, [f, f * 1.72, f * 2.61, f * 3.9], [0.05, 0.035, 0.02, 0.012], rng) if j % 2 else ps.modes(0.08, [f * 0.6, f * 1.3], [0.009, 0.006], rng)
        put(x, cup / np.max(np.abs(cup)), 0.42 + 0.075 * j + rng.uniform(0, 0.04), rng.uniform(0.08, 0.24) * (1 - 0.07 * j))
    return x, 0.12


def men_called(n, rng):
    """One calls; from the next room two answer: duller, later, not together. No words."""
    x = np.zeros(n)
    put(x, ps.shout(rng, 178.0, 1.0, 0.42), 0.0, 1.0)
    far = np.zeros(n)
    put(far, ps.shout(rng, 142.0, 1.06, 0.36), 0.66, 1.0)
    put(far, ps.shout(rng, 205.0, 0.95, 0.3), 0.88, 0.75)
    room = g.sos_filter(far, 120, 1100, order=2)
    late = np.zeros(n)
    for d, a in ((0.019, 0.5), (0.037, 0.4), (0.061, 0.28), (0.09, 0.18)):
        put(late, room, d, a)
    return x + 0.75 * (room + late), 0.2


def skin(rng, hz: float, hard: float) -> np.ndarray:
    n = int(0.75 * SR)
    t = np.arange(n) / SR
    glide = 1 + 0.12 * np.exp(-t / 0.03)
    x = sum(a * np.sin(2 * math.pi * hz * r * np.cumsum(glide) / SR) * np.exp(-t / d) for r, a, d in ((1, 1, 0.2), (1.59, 0.5, 0.11), (2.14, 0.35, 0.08), (2.65, 0.2, 0.06)))
    slap = ps.burst(0.03, 300, 1200 + 3000 * hard, 0.006, rng)
    put(x, slap / np.max(np.abs(slap)), 0.0, 0.15 + 0.5 * hard)
    return fade(x / np.max(np.abs(x)), 0.0015, 0.1)


def drum_below(n, rng):
    x = np.zeros(n)
    for at, a in ((0.03, 1.0), (0.6, 0.8), (1.17, 0.95)):
        put(x, skin(rng, 68, 0.0), at + rng.uniform(-0.01, 0.01), a)
    x = g.sos_filter(x, 30, 260, order=2)                             # through a floor of earth
    late = np.zeros(n)
    for d, a in ((0.045, 0.45), (0.11, 0.3), (0.19, 0.18)):
        put(late, x, d, a)
    return x + g.sos_filter(late, None, 160, order=2), 0.3


def drum_near(n, rng):
    x = np.zeros(n)
    for i, at in enumerate((0.0, 0.27, 0.54, 0.69, 0.96, 1.23, 1.38)):
        put(x, skin(rng, 92 if i not in (3, 6) else 121, 0.8), at + 0.004 + rng.uniform(0, 0.008), (1.0, 0.7, 0.85, 0.5, 0.95, 0.75, 1.0)[i])
    return x, 0.25


def paw(rng, w: float) -> np.ndarray:
    n = int(0.16 * SR)
    soft = ps.thud(105 - 30 * w, 52, 0.12, rng, 1.0, 0.05)
    x = np.zeros(n)
    put(x, soft, 0.0, 0.5 * w)
    x += 0.8 * grit(n, rng, 900, 5500, 2600) * ramp(n, (0, 0), (0.1, 1), (0.4, 0.35), (1, 0))
    return x


def pads_round(n, rng):
    x = np.zeros(n)
    t = 0.05
    i = 0
    while t < 2.3:                                                    # four feet at a slow walk, nearer and farther as it circles
        near = 0.55 + 0.45 * math.sin(2 * math.pi * t / 2.5 - 0.7)
        put(x, paw(rng, 1.0), t, near * (1.0 if i % 2 else 0.75))
        t += (0.13 if i % 2 else 0.27) * rng.uniform(0.9, 1.12)
        i += 1
    for at, d in ((0.35, 0.65), (1.35, 0.75)):                        # breath, through an open mouth
        b = av._grunt(rng, 58.0, d, 0.7)
        put(x, 0.22 * b + 0.3 * breath(b.size, rng, 300, 1700) * np.sin(np.linspace(0, math.pi, b.size)) ** 1.5, at, 0.8)
    return x, 0.3


def pack_comes(n, rng):
    x = np.zeros(n)
    for beast in range(4):
        t = rng.uniform(0, 0.12)
        stride = rng.uniform(0.27, 0.33)
        a = rng.uniform(0.5, 1.0)
        while t < 1.1:                                                # a gallop: four feet close together, then the leap
            for k_ in range(4):
                put(x, paw(rng, 1.2), t + 0.035 * k_ + rng.uniform(0, 0.01), a * (0.45 + 0.6 * t))
            t += stride * rng.uniform(0.94, 1.06)
        put(x, av._grunt(rng, rng.uniform(70, 110), 0.22), rng.uniform(0.3, 0.85), 0.35 * a)
    return x, 0.1


def bodies(n, rng, per_s: float, env: np.ndarray, squeaks: int) -> np.ndarray:
    """Small wet bodies: slaps of wet fur, claws on brick, and now and then one is trodden on."""
    x = np.zeros(n)
    t = 0.0
    while t < n / SR - 0.05:
        a = float(env[int(t * SR)])
        d = rng.uniform(0.02, 0.06)
        put(x, ps.burst(d, 180, rng.uniform(700, 1900), d * 0.3, rng, 0.004), t, a * rng.uniform(0.1, 0.5))
        if rng.uniform() < 0.6:
            put(x, ps.burst(0.004, 2500, 9000, 0.0009, rng), t + rng.uniform(0, 0.02), a * rng.uniform(0.05, 0.28))
        t += rng.exponential(1.0 / (per_s * (0.25 + a)))
    wet = bubbles_of(n, rng, env)
    x += 0.35 * wet
    for _ in range(squeaks):
        at = float(rng.uniform(0.15, 0.85)) * n / SR
        f = rng.uniform(2300, 3900)
        put(x, av._chirp([(0, f), (0.4, f * 1.18), (1, f * 0.8)], rng.uniform(0.04, 0.1), rng), at, 0.13 * float(env[int(at * SR)]))
    return x


def bubbles_of(n, rng, env):
    x = np.zeros(n)
    for _ in range(int(55 * n / SR)):
        at = rng.uniform(0, n / SR - 0.05)
        put(x, g.minnaert_bubble(rng.uniform(300, 1300), rng.uniform(0.012, 0.035)), at, float(env[int(at * SR)]) * rng.uniform(0.2, 0.8))
    return x


def backs_move(n, rng):
    return bodies(n, rng, 170, ramp(n, (0, 0.05), (0.35, 0.55), (0.6, 0.9), (0.85, 0.45), (1, 0.0)), 5), 0.25


def rats_come(n, rng):
    env = ramp(n, (0, 0.12), (0.4, 0.45), (0.8, 1.0), (1, 0.9))
    x = bodies(n, rng, 420, env, 24)
    rush = breath(n, rng, 120, 900) * env ** 1.5
    return x + 0.5 * rush, 0.12


# name: (maker, seconds, LUFS, what it is)
# ------------------------------------------------------------------ two lords (asked for by the creatures lane)

def ice(size: float, rng, dur: float | None = None) -> np.ndarray:
    """A piece of ice struck: brighter and drier than stone, its modes far apart, and it rings a little."""
    f0 = 620.0 / max(size, 0.02) ** 0.5
    n = int((dur or 0.07 + 0.25 * size) * SR)
    x = modes(n, [(f0 * r * rng.uniform(0.96, 1.04), (0.012 + 0.045 * size) / r ** 0.5, a) for r, a in ((1, 0.8), (1.83, 1.0), (2.71, 0.6), (4.37, 0.4), (6.2, 0.2))], rng)
    t = np.arange(n) / SR
    chip = g.sos_filter(rng.standard_normal(n), 2500, 12000, order=2)
    x += 0.5 * chip / np.std(chip) * 0.3 * np.exp(-t / 0.0025)
    return fade(x / np.max(np.abs(x)), 0.0005, 0.02)


ICE = [(212, 0.06, 0.7), (388, 0.05, 1.0), (655, 0.04, 0.9), (1130, 0.028, 0.7), (1870, 0.018, 0.45), (3050, 0.010, 0.3)]


def wight_arm_breaks(n, rng):
    """The crack runs down the arm: ticks that come faster and higher; then the dry report, and the pieces on stone."""
    x = np.zeros(n)
    t, gap = 0.0, 0.085
    while t < 0.62:
        put(x, ice(float(np.interp(t, [0, 0.62], [0.5, 0.12])), rng), t, 0.18 + 0.4 * t)
        t += gap * rng.uniform(0.6, 1.3)
        gap *= 0.86
        gap = max(gap, 0.012)
    m = int(0.35 * SR)
    u = np.arange(m) / SR
    report = np.sin(2 * math.pi * np.cumsum(120 + 1700 * np.exp(-u / 0.006)) / SR) * np.exp(-u / 0.045)
    snap = g.sos_filter(rng.standard_normal(m), 500, 9000, order=2) * np.exp(-u / 0.007)
    put(x, report + 0.8 * snap / np.max(np.abs(snap)), 0.66, 1.0)
    for size, at, a in ((0.7, 0.93, 0.8), (0.45, 1.02, 0.55), (0.35, 1.11, 0.45)):
        put(x, stone(size, rng, 0.3) * 0.5 + np.pad(ice(size, rng), (0, max(0, int(0.3 * SR) - ice(size, rng).size)))[: int(0.3 * SR)], at, a)
    for _ in range(26):
        v = rng.uniform() ** 1.6
        put(x, ice(math.exp(rng.uniform(math.log(0.03), math.log(0.22))), rng), 0.95 + 1.0 * v, 0.4 * (1 - 0.8 * v) * rng.uniform(0.4, 1.0))
    return x, 0.15


def wight_open(n, rng):
    """While he stands open: old ice under load, grating; slow, uneven, never the same strain twice."""
    s = n / SR
    x = np.zeros(n)
    at = 0.0
    while at < s:
        d = rng.uniform(0.9, 1.9)
        f = rng.uniform(16, 30)
        y = groan(d, [(0, f), (0.4, f * rng.uniform(1.3, 2.0)), (1, f * rng.uniform(0.5, 0.9))], ICE, rng, 0.5)
        put(x, y * ramp(y.size, (0, 0), (0.25, 1), (0.7, 0.8), (1, 0)), at, rng.uniform(0.5, 1.0))
        at += d * rng.uniform(0.45, 0.8)
    return x + 0.25 * grit(n, rng, 2500, 9000, 260), None


def wight_mends(n, rng):
    """Ice pushes out of ice, thick first and then thin, so it climbs; at the end the hand is set down hard."""
    x = np.zeros(n)
    m = int(0.84 * SR)
    grow = groan(0.84, [(0, 34), (0.6, 95), (1, 190)], ICE, rng, 0.3)[:m]
    thin = groan(0.84, [(0, 60), (1, 260)], [(f * 2.2, d * 0.6, a) for f, d, a in ICE], rng, 0.3)[:m]
    put(x, grow * ramp(m, (0, 0.1), (0.3, 1), (0.8, 0.5), (1, 0.2)) + 0.7 * thin * ramp(m, (0, 0), (0.45, 0.3), (0.95, 1), (1, 0.2)), 0.0, 0.55)
    for size, a in ((0.8, 0.6), (0.5, 0.5)):
        put(x, stone(size, rng, 0.2), 0.86, a)
    put(x, ice(0.5, rng, 0.16), 0.86, 0.8)
    return x, 0.02


def wight_creak(n, rng):
    f = rng.uniform(14, 22)
    y = groan(n / SR, [(0, f), (0.35, f * 1.9), (1, f * 0.6)], ICE, rng, 0.55) * ramp(n, (0, 0), (0.2, 1), (0.55, 0.5), (1, 0))
    for _ in range(int(rng.integers(1, 4))):
        put(y, ice(rng.uniform(0.08, 0.25), rng), rng.uniform(0.1, 0.55), rng.uniform(0.2, 0.45))
    return y, 0.12


def wings(n, hz: float, rng, wander: float = 0.05) -> np.ndarray:
    """One insect: a buzz whose pitch wanders."""
    t = np.arange(n) / SR
    f = hz * (1 + wander * np.sin(2 * math.pi * rng.uniform(0.25, 0.8) * t + rng.uniform(0, 6)) + 0.4 * wander * np.sin(2 * math.pi * rng.uniform(1.5, 4.0) * t + rng.uniform(0, 6)))
    p = np.cumsum(f) / SR + rng.uniform()
    return sum(np.sin(2 * math.pi * i * p) * a for i, a in ((1, 0.8), (2, 1.0), (3, 0.55), (4, 0.4), (5, 0.2), (6, 0.12)))


def queen_hum(n, rng):
    """The whole hive in one tone, low, with her own under it. A loop: it is cut when her false stroke begins."""
    t = np.arange(n) / SR
    x = np.zeros(n)
    for _ in range(26):
        x += wings(n, rng.normal(118, 5) * (2 if rng.uniform() < 0.25 else 1), rng, 0.02) * rng.uniform(0.3, 1.0)
    own = sum(np.sin(2 * math.pi * 59 * i * t + 0.3 * np.sin(2 * math.pi * 0.7 * t)) * a for i, a in ((1, 0.8), (2, 1.0), (3, 0.5), (4, 0.25)))
    x = g.sos_filter(x / np.std(x) + 0.7 * own / np.std(own), 50, 1500, order=2)
    return x * (0.85 + 0.15 * np.sin(2 * math.pi * t / 2.9)), None


def queen_wings_last(n, rng):
    """After her: single wings, fewer and fewer, each shorter than the one before; then nothing."""
    x = np.zeros(n)
    at, gap, long = 0.0, 0.10, 0.75
    while at < 5.0:
        m = int(long * rng.uniform(0.7, 1.2) * SR)
        buzz = wings(m, rng.uniform(105, 175), rng, 0.1) * ramp(m, (0, 0), (0.08, 1), (0.6, 0.6), (1, 0))
        put(x, g.sos_filter(buzz, 90, 3500, order=2), at, float(np.interp(at, [0, 5], [0.55, 0.22])))
        at += gap
        gap *= 1.34
        long = max(0.13, long * 0.86)
    return x, 0.2


# ------------------------------------------------------------------ the torch in the hand (claude/prod-light)

def flame(n, rng, size: float) -> np.ndarray:
    """A flame that eats air: a low flutter; pitch that spits in it. `size` 1 a torch well alight, 0.3 the last of it."""
    t = np.arange(n) / SR
    flut = np.interp(np.arange(n), np.arange(0, n + 1800, 1800), rng.uniform(0.35, 1.0, n // 1800 + 2))
    x = breath(n, rng, 70, 520) * flut * (1 + 0.25 * np.sin(2 * math.pi * 7.3 * t + rng.uniform(0, 6))) * (0.4 + 0.6 * size)
    x += 0.35 * breath(n, rng, 900, 4500) * flut ** 2 * size
    for _ in range(int(n / SR * (7 if size > 0.6 else 4))):
        put(x, ps.burst(0.008, 1400, 8500, 0.0015, rng), rng.uniform(0, n / SR), rng.uniform(0.05, 0.4) * (0.5 + 0.5 * size))
    return x


def torch_takes(n, rng):
    """Flint, then the pitch catches: a rush that settles into the burning."""
    x = np.zeros(n)
    for at in (0.0, 0.19):
        put(x, ps.burst(0.05, 2200, 11000, 0.009, rng), at, 0.7)
    x += flame(n, rng, 1.0) * ramp(n, (0, 0), (0.24, 0.0), (0.4, 2.2), (0.6, 1.2), (1, 0.8))
    return x, 0.25


def torch_burns(n, rng):
    return flame(n, rng, 1.0), None


def torch_gutters(n, rng):
    """The last eighth of it: it goes down, catches itself, goes down again."""
    dip = np.interp(np.arange(n), np.linspace(0, n, 25), rng.choice([0.12, 0.3, 0.9, 1.0], 25))
    return flame(n, rng, 0.35) * dip, None


def torch_dies(n, rng):
    x = flame(n, rng, 0.4) * ramp(n, (0, 1), (0.12, 0.5), (0.3, 0.0), (1, 0))
    x += 1.1 * breath(n, rng, 2200, 9000) * ramp(n, (0, 0), (0.1, 0.6), (0.3, 0.35), (1, 0))
    return x, 0.2


# ------------------------------------------------------------------ spire, ice cavern, lava depth

BRASS = [(61, 0.9, 0.9), (97, 0.8, 1.0), (163, 0.6, 0.9), (241, 0.45, 0.7), (389, 0.3, 0.5), (617, 0.2, 0.35), (1010, 0.12, 0.2), (1730, 0.06, 0.1)]


def orrery_wakes(n, rng):
    """Great brass that has stood for an age: it sticks, gives, sticks, and the rust runs off it."""
    x = groan((n + 0.5) / SR, [(0, 8), (0.25, 21), (0.55, 13), (1, 38)], BRASS, rng, 0.45) * ramp(n, (0, 0), (0.12, 1), (0.8, 0.9), (1, 0.2))
    x += 0.35 * grit(n, rng, 2500, 9000, 500) * ramp(n, (0, 0.2), (0.3, 1), (0.6, 0.4), (1, 0.1)) / 0.4
    put(x, modes(int(0.5 * SR), [(f * 1.02, d * 0.35, a) for f, d, a in BRASS], rng) * 0.22, 0.88, 1.0)
    return x, 0.12


def orrery_turns(n, rng):
    """Three rings past each other: three low tones that swell at paces that do not meet, bearings under them, a soft
    tick at uneven places. Little happens in it: it goes round for as long as he stays."""
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f, beat, a in ((58.0, 2.9, 1.0), (73.4, 2.1, 0.7), (97.8, 3.7, 0.5)):
        swell = 0.7 + 0.3 * np.sin(2 * math.pi * t / beat + rng.uniform(0, 6))
        x += a * swell * sum(np.sin(2 * math.pi * f * i * t + rng.uniform(0, 6)) / i ** 1.5 for i in (1, 2, 3, 4))
    rub = breath(n, rng, 180, 900)
    x = x / np.std(x) + 0.30 * rub / np.std(rub) * (0.7 + 0.3 * np.sin(2 * math.pi * t / 1.9))
    for at in (0.9, 4.6, 6.0, 9.7, 13.2, 14.1):                         # (asked for at 6 s round: three times that, so that no tick is awaited)
        if at * SR < n:
            put(x, modes(int(0.12 * SR), [(820, 0.02, 1), (1490, 0.013, 0.7), (2650, 0.007, 0.4)], rng), at, rng.uniform(0.35, 0.6))
    return x, None


def wall_sinks(n, rng):
    """A slab goes down into the floor and seats itself."""
    x = np.zeros(n)
    m = int(1.95 * SR)
    grind = breath(m, rng, 60, 700) * np.interp(np.arange(m), np.arange(0, m + 900, 900), rng.uniform(0.35, 1.0, m // 900 + 2))
    put(x, grind * ramp(m, (0, 0), (0.06, 1), (0.85, 0.8), (1, 0.4)) * 3.2, 0.0, 0.5)
    put(x, 0.25 * grit(m, rng, 1200, 6000, 700) / 0.4, 0.0)
    for at in np.sort(rng.uniform(0.15, 1.8, 7)):                      # it catches on its way
        put(x, stone(rng.uniform(0.4, 0.9), rng), float(at), rng.uniform(0.12, 0.3))
    put(x, stone(1.6, rng, 0.5), 1.93, 1.0)
    roll(x, 1.98, 0.35, 9, (0.02, 0.08), 0.15, rng)
    return x, 0.12


def report(m: int, top: float, floor: float, fall: float, decay: float) -> np.ndarray:
    """What a plate of ice sends along itself: the high of it arrives first, so it whistles down."""
    u = np.arange(m) / SR
    return np.sin(2 * math.pi * np.cumsum(floor + top * np.exp(-u / fall)) / SR) * np.exp(-u / decay) * (1 - np.exp(-u / 0.0008))


def ice_booms(n, rng):
    x = np.zeros(n)
    for i in range(6):                                                  # it runs away: later, lower, duller, softer
        m = int((0.5 + 0.12 * i) * SR)
        y = report(m, 2600 * 0.72 ** i, 105 - 8 * i, 0.03 + 0.012 * i, 0.10 + 0.035 * i)
        put(x, g.sos_filter(y, 40, 6000 * 0.62 ** i, order=2), 0.02 + 0.13 * i * (1 + 0.12 * i), 0.8 ** i)
    t = np.arange(n) / SR
    x += 0.7 * np.sin(2 * math.pi * (62 * t - 7 * t * t)) * np.exp(-t / 0.42) * (1 - np.exp(-t / 0.006))
    return x, 0.35


def ice_breaks(n, rng):
    x = np.zeros(n)
    t = 0.0
    while t < 0.95:                                                     # toward him: nearer is louder, brighter and quicker
        u = t / 0.95
        m = int(0.22 * SR)
        put(x, g.sos_filter(report(m, 900 + 2600 * u, 170 + 160 * u, 0.012, 0.05), 90, 1500 + 9000 * u, order=2), t, 0.10 + 0.55 * u ** 1.6)
        t += rng.uniform(0.05, 0.16) * (1.1 - 0.7 * u)
    for size, at, a in ((0.9, 0.98, 1.0), (0.6, 1.10, 0.6), (0.7, 1.27, 0.5)):
        put(x, ice(size, rng, 0.4) + 0.8 * stone(size * 1.3, rng, 0.4), at, a)
    put(x, 0.5 * groan(0.8, [(0, 30), (1, 11)], ICE, rng, 0.5), 1.05)     # the plates part
    for at, a in ((1.42, 0.8), (1.78, 0.5), (2.05, 0.28)):              # and the water under them slaps
        put(x, ps.swell(0.34, 180, 1500, 0.2, rng, "pink") + 0.8 * ps.bubbles(0.34, 12, 110, 420, rng), at, a * 0.7)
    return x, 0.2


def spit(rng) -> np.ndarray:
    """A gout of what is molten: thick, so low and short, and it hisses where it lands."""
    m = int(rng.uniform(0.09, 0.2) * SR)
    y = report(m, rng.uniform(120, 260), rng.uniform(45, 80), 0.03, 0.05)
    h = breath(m, rng, 1500, 7000) * ramp(m, (0, 0), (0.2, 1), (1, 0))
    return y + 0.7 * h


def heat(n, rng) -> np.ndarray:
    flut = np.interp(np.arange(n), np.arange(0, n + 2600, 2600), rng.uniform(0.5, 1.0, n // 2600 + 2))
    return breath(n, rng, 32, 260) * flut + 0.25 * breath(n, rng, 300, 1400) * flut ** 2


def fall_surges(n, rng):
    x = heat(n, rng) * ramp(n, (0, 0.05), (0.45, 1.0), (0.7, 0.75), (1, 0.1)) * 3.5
    for at in np.sort(rng.uniform(0.35, 1.35, 9)):
        put(x, spit(rng), float(at), rng.uniform(0.25, 0.8))
    return x, 0.25


def floor_splits(n, rng):
    x = np.zeros(n)
    m = int(0.55 * SR)
    tear = groan(0.55, [(0, 45), (0.5, 120), (1, 60)], [(f * 0.8, d * 0.5, a) for f, d, a in BEAM], rng, 0.7)
    put(x, tear * ramp(m, (0, 0.2), (0.3, 1), (1, 0.3)) + 0.5 * grit(m, rng, 400, 3200, 1500) / 0.4, 0.0, 0.8)
    for size, at, a in ((1.4, 0.12, 0.9), (1.0, 0.31, 0.7), (0.7, 0.46, 0.45)):
        put(x, g.sos_filter(stone(size, rng, 0.45), None, 1800, order=2), at, a)
    x += heat(n, rng) * ramp(n, (0, 0), (0.2, 0.05), (0.5, 1.0), (0.8, 0.9), (1, 0.4)) * 3.6
    return x, 0.3


# ------------------------------------------------------------------ puzzles worked by hand (puzzle_hands.json)

def cut_to(x: np.ndarray, n: int) -> np.ndarray:
    return x[:n] if x.size >= n else np.pad(x, (0, n - x.size))


def hand_bell(n, rng):
    """One bronze bell. The game pitches it from 0.6 to 1.7: its partials stand between 260 Hz and 4.3 kHz, so that neither
    end leaves the ear, and it has died by itself before its end at any of them."""
    return cut_to(ps.bell(520.0, 1.5, 0.12, rng), n), 0.35


def hand_fire(n, rng):
    x = breath(n, rng, 60, 420) * ramp(n, (0, 0), (0.12, 1.9), (0.3, 0.8), (1, 0.3)) + flame(n, rng, 1.0) * ramp(n, (0, 0), (0.15, 1), (1, 0.35))
    return x, 0.3


def hand_out(n, rng):
    x = breath(n, rng, 1800, 9000) * ramp(n, (0, 0), (0.05, 1), (0.35, 0.35), (1, 0)) + 0.8 * breath(n, rng, 120, 700) * ramp(n, (0, 0), (0.04, 1), (0.2, 0.15), (1, 0))
    for _ in range(7):                                                  # coals settle
        put(x, stone(rng.uniform(0.02, 0.06), rng), rng.uniform(0.15, 0.7), rng.uniform(0.03, 0.10))
    return x, 0.25


def hand_grind(n, rng):
    """One place further: it starts, runs, and falls into its notch."""
    x = np.zeros(n)
    m = int(0.52 * SR)
    r = rng.uniform(48, 64)
    gr = groan((m + 0.5) / SR, [(0, r * 0.5), (0.4, r), (1, r * 0.8)], [(150, 0.018, 1.0), (283, 0.013, 0.8), (520, 0.008, 0.6), (1010, 0.005, 0.35)], rng, 0.5)
    put(x, (gr + 0.5 * grit(m, rng, 1200, 5500, 800)) * ramp(m, (0, 0), (0.15, 1), (0.85, 0.8), (1, 0.3)), 0.0, 0.8)
    put(x, stone(rng.uniform(0.5, 0.7), rng, 0.25), 0.53, 0.9)
    return x, 0.06


def hand_metal(n, rng):
    f = rng.uniform(410, 520)
    ring = ps.modes(0.5, [f, f * 1.83, f * 2.9, f * 4.4, f * 6.1], [0.09, 0.06, 0.04, 0.022, 0.012], rng)
    x = np.zeros(n)
    put(x, ps.burst(0.03, 900, 7000, 0.004, rng) * 0.5, 0.0)
    put(x, ring / np.max(np.abs(ring)), 0.07, 0.8)
    put(x, ps.thud(150, 80, 0.12, rng, 1.3, 0.2), 0.07, 0.6)
    return x, 0.1


def hand_wood(n, rng):
    x = np.zeros(n)
    m = int(0.22 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 50), (1, 105)], BEAM, rng, 0.5) * ramp(m, (0, 0), (0.6, 1), (1, 0.3)), 0.0, 0.35)
    put(x, cut_to(ps.struck("wood", "blunt", rng), int(0.45 * SR)), 0.2, 1.0)
    return x, 0.1


def hand_water(n, rng):
    x = ps.lowpass(cut_to(ps.swell(1.5, 220, 4200, 0.35, rng, "pink"), n), 3800) * 0.8
    return x + cut_to(ps.bubbles(1.5, 46, 190, 1000, rng), n) * ramp(n, (0, 0.2), (0.4, 1), (1, 0.25)), 0.3


def hand_lift(n, rng):
    """A small weight taken up or set down: cloth of a hand, then a touch of stone and iron."""
    x = 0.12 * breath(n, rng, 500, 3500) / 0.2 * ramp(n, (0, 0), (0.25, 1), (0.6, 0.2), (1, 0))
    put(x, stone(rng.uniform(0.10, 0.18), rng), 0.13, 0.9)
    put(x, ps.modes(0.12, [rng.uniform(900, 1300), rng.uniform(2000, 2600)], [0.02, 0.012], rng), 0.135, 0.25)
    return x, 0.06


def hand_bones(n, rng):
    x = np.zeros(n)
    for j in range(13):
        put(x, bone(rng, rng.uniform(0.1, 0.45)), 0.02 + 0.5 * (j / 13) ** 1.5 + rng.uniform(0, 0.025), (1 - 0.65 * j / 13) * rng.uniform(0.4, 1.0))
    return x, 0.1


def hand_plate(n, rng):
    """It gives under the foot, scrapes down a finger's breadth and stands."""
    x = np.zeros(n)
    m = int(0.24 * SR)
    put(x, 0.7 * grit(m, rng, 700, 4500, 900) * ramp(m, (0, 0.4), (0.4, 1), (1, 0.4)) / 0.4, 0.0, 0.5)
    put(x, stone(rng.uniform(0.7, 0.9), rng, 0.35), 0.23, 1.0)
    return x, 0.08


def hand_darts(n, rng):
    """Springs, then short sharp air, seven nearly at once; the last ones strike and drop."""
    x = np.zeros(n)
    for j in range(7):
        at = 0.02 + 0.022 * j + rng.uniform(0, 0.012)
        put(x, ps.modes(0.06, [rng.uniform(700, 950), rng.uniform(1700, 2300)], [0.012, 0.007], rng), at, 0.35)
        m = int(rng.uniform(0.07, 0.1) * SR)
        put(x, g.sos_filter(rng.standard_normal(m), 2200, 9000, order=2) * np.sin(np.linspace(0, math.pi, m)) ** 2, at + 0.012, rng.uniform(0.35, 0.6))
        put(x, ice(rng.uniform(0.03, 0.06), rng), at + rng.uniform(0.13, 0.2), rng.uniform(0.15, 0.4))
    return x, 0.08


def hand_scrape(n, rng):
    """A statue goes one pace: rollers under stone, and it rocks once when it stands."""
    x = np.zeros(n)
    m = int(1.0 * SR)
    roller = groan((m + 0.5) / SR, [(0, 9), (0.3, 19), (0.8, 17), (1, 8)], [(92, 0.03, 1.0), (171, 0.022, 0.8), (330, 0.014, 0.5), (690, 0.007, 0.3)], rng, 0.35)
    put(x, (roller + 0.35 * grit(m, rng, 600, 3800, 700)) * ramp(m, (0, 0), (0.12, 1), (0.85, 0.9), (1, 0.4)), 0.0, 0.8)
    put(x, stone(1.1, rng, 0.35), 1.02, 0.9)
    put(x, stone(0.8, rng, 0.25), 1.2, 0.3)
    return x, 0.08


def hand_solved(n, rng):
    """Behind the wall: a bolt draws, a weight goes, and it settles. Dull, since stone is between."""
    x = np.zeros(n)
    put(x, hand_metal(int(0.7 * SR), rng)[0], 0.0, 0.7)
    m = int(0.8 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 14), (0.6, 27), (1, 12)], BRASS, rng, 0.4) * ramp(m, (0, 0), (0.3, 1), (1, 0.3)), 0.3, 0.6)
    put(x, stone(1.7, rng, 0.6), 1.12, 1.0)
    put(x, stone(1.1, rng, 0.4), 1.38, 0.35)
    return g.sos_filter(x, None, 1900, order=2), 0.2


def hand_no(n, rng):
    """Twice the same dull catch. Its weight stands at 200 to 700 Hz: a small loudspeaker must still say no."""
    x = np.zeros(n)
    for at, a in ((0.0, 1.0), (0.13, 0.5)):
        put(x, stone(0.22, rng, 0.15), at, 0.8 * a)
        put(x, cut_to(ps.struck("wood", "point", rng), int(0.12 * SR)), at, 0.5 * a)
        put(x, ps.thud(170, 110, 0.1, rng, 1.2, 0.1), at, 0.25 * a)
    return g.sos_filter(x, 120, 1800, order=2), 0.08


# ------------------------------------------------------------------ eight more kinds (inbox of 07:45 ET): tunnel, manor, hold, library, hollow, shrine, hive

def countermine(n, rng):
    """A charge under the next gallery: the ground lifts once (felt, 28 to 70 Hz), rock between here and there takes the
    top off it; a breath of dust is pushed through the props and grit falls."""
    t = np.arange(n) / SR
    x = 1.3 * np.sin(2 * math.pi * np.cumsum(28 + 44 * np.exp(-t / 0.07)) / SR) * np.exp(-t / 0.33) * (1 - np.exp(-t / 0.006))
    body = g.sos_filter(g.colored_noise(n, "brown", rng), 50, 420, order=2)
    x += 0.6 * body / np.max(np.abs(body)) * np.exp(-t / 0.28) * (1 - np.exp(-t / 0.012))
    put(x, 0.3 * groan(0.5, [(0, 30), (1, 14)], BEAM, rng, 0.5), 0.12)
    x += 0.7 * breath(n, rng, 180, 1600) * ramp(n, (0, 0), (0.14, 0), (0.32, 1), (0.6, 0.35), (1, 0))
    return x + 0.8 * grit(n, rng, 1500, 7000, 500) * ramp(n, (0, 0), (0.2, 0.2), (0.4, 1), (1, 0)), 0.35


def ball_breath(n, rng):
    """For one breath a full room: silk and shoes turning on boards, glasses, low talk without words; then cut off, as a
    door is shut on it. No tune: nothing in it has a pitch that stays."""
    m = int(1.27 * SR)
    x = np.zeros(n)
    room = np.zeros(m)
    room += 0.5 * breath(m, rng, 600, 4200) * (0.6 + 0.4 * np.sin(2 * math.pi * 1.6 * np.arange(m) / SR))
    for _ in range(26):
        put(room, ps.burst(0.05, 300, 2600, 0.012, rng, 0.004), rng.uniform(0, 1.2), rng.uniform(0.08, 0.3))
    for _ in range(7):
        f = rng.uniform(1900, 3600)
        put(room, ps.modes(0.3, [f, f * 2.3], [0.07, 0.03], rng), rng.uniform(0.1, 1.15), rng.uniform(0.06, 0.16))
    for i in range(9):
        hz, tract = ps.person(rng)
        v = ps.phrase(rng, hz, tract, 5)
        put(room, v / max(1e-9, float(np.max(np.abs(v)))), rng.uniform(0.02, 0.6) if i > 3 else 0.0, 0.22)
    put(x, room * ramp(m, (0, 0), (0.3, 1), (0.965, 1), (1, 0)), 0.0)
    put(x, 0.5 * ps.thud(90, 50, 0.16, rng, 1.2, 0.1), 1.26, 0.35)
    return x, 0.05


def bellows_wake(n, rng):
    """Old leather as long as a man draws one breath under the floor: iron creaks as the boards part, air is sucked in
    for a second and a half, holds, and is let go through the pipe."""
    x = np.zeros(n)
    x += breath(n, rng, 90, 700) * ramp(n, (0, 0), (0.1, 0.2), (0.5, 1), (0.6, 0.1), (0.66, 0.9), (0.85, 0.5), (1, 0)) * 1.2
    x += 0.35 * breath(n, rng, 700, 2600) * ramp(n, (0, 0), (0.45, 0.6), (0.6, 0), (0.67, 1), (1, 0))
    m = int(1.35 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 12), (0.6, 26), (1, 17)], BRASS, rng, 0.45)[:m] * ramp(m, (0, 0), (0.2, 1), (1, 0.2)), 0.05, 0.3)
    leather = groan(0.7, [(0, 60), (1, 25)], [(330, 0.008, 1), (690, 0.005, 0.7), (1400, 0.003, 0.4)], rng, 0.6)
    put(x, leather * ramp(leather.size, (0, 0), (0.3, 1), (1, 0)), 1.5, 0.16)
    return x, 0.3


def forge_takes(n, rng):
    """A forge bed takes fire from one end to the other: a low rush, then coals that tick."""
    x = breath(n, rng, 55, 480) * ramp(n, (0, 0), (0.25, 1.6), (0.5, 0.8), (1, 0.15)) + 0.3 * breath(n, rng, 500, 2600) * ramp(n, (0, 0), (0.2, 1), (1, 0.1))
    for _ in range(14):
        put(x, ps.modes(0.03, [rng.uniform(1600, 3800), rng.uniform(4200, 6500)], [0.004, 0.002], rng), rng.uniform(0.3, 0.85), rng.uniform(0.06, 0.25))
    return x, 0.2


def lamp_wakes(n, rng):
    """An oil lamp kindles by itself: a tick of glass as it warms, a small soft flame."""
    x = np.zeros(n)
    f = rng.uniform(2300, 2900)
    put(x, ps.modes(0.2, [f, f * 1.9, f * 2.8], [0.04, 0.02, 0.01], rng), 0.01, 0.3)
    m = int(0.42 * SR)
    put(x, breath(m, rng, 160, 900) * ramp(m, (0, 0), (0.25, 1), (0.6, 0.35), (1, 0)), 0.06, 1.0)
    put(x, ps.modes(0.1, [f * 1.07, f * 2.05], [0.02, 0.01], rng), rng.uniform(0.2, 0.32), 0.12)
    return x, 0.1


def glow_wakes(n, rng):
    """A light with no fire in it opens as a bud does: a skin parts, close and a little wet; small bubbles rise in it. No
    bell, no chime: nothing rings."""
    x = 0.8 * breath(n, rng, 350, 2200) * ramp(n, (0, 0), (0.35, 0.8), (0.5, 1), (1, 0))
    for i in range(9):
        put(x, g.minnaert_bubble(rng.uniform(420, 1150), rng.uniform(0.02, 0.045)), 0.04 + 0.36 * rng.uniform(), rng.uniform(0.12, 0.4))
    put(x, g.minnaert_bubble(rng.uniform(210, 270), 0.09), 0.2, 0.5)
    return x, 0.18


def chant_breaks(n, rng):
    """Low voices in one breath, without words, on one deep tone; they stop at once, together, and cloth turns."""
    x = np.zeros(n)
    m = int(1.12 * SR)
    for i in range(9):
        hz = rng.normal(92, 2.2) * (1.5 if i in (3, 6) else 1.0)
        v = av.call(1.12, [(0, hz * 0.985), (0.2, hz), (1, hz * 0.995)], [(0, [(430, 160, 1.0), (820, 220, 0.6), (2400, 500, 0.12)]), (1, [(340, 140, 1.0), (760, 220, 0.45), (2300, 500, 0.08)])],
                    [(0, 0), (0.25, 1), (0.975, 0.95), (1, 0)], rng, tilt=6.0, breath=0.14, jitter=0.012, shake_hz=4.6, shake=0.004)
        put(x, v[:m], rng.uniform(0.0, 0.015), rng.uniform(0.2, 0.34))
    for at, a in ((1.22, 1.0), (1.36, 0.8), (1.5, 0.5)):
        put(x, ps.swell(0.34, 500, 3400, 0.35, rng, "pink"), at, 0.28 * a)
    return x, 0.2


def hoods_come(n, rng):
    """Many soft shoes on stone, quick, no shout: eight people, each in a step of their own."""
    x = np.zeros(n)
    for _ in range(8):
        t, step, a = rng.uniform(0, 0.2), rng.uniform(0.2, 0.25), rng.uniform(0.4, 1.0)
        while t < 1.12:
            put(x, ps.thud(150, 90, 0.07, rng, 1.2, 0.2), t, 0.3 * a * (0.5 + 0.5 * t))
            put(x, ps.burst(0.06, 700, 4200, 0.011, rng, 0.002), t, 0.35 * a * (0.5 + 0.5 * t))
            t += step * rng.uniform(0.93, 1.07)
    return x + 0.35 * breath(n, rng, 600, 3200) * ramp(n, (0, 0.2), (1, 1)), 0.1


def comb_hums(n, rng):
    """Thousands of wings start under the floor: few and low at first, then all; the hum climbs by a third."""
    t = np.arange(n) / SR
    x = np.zeros(n)
    climb = 1 + 0.28 * np.clip(t / 2.3, 0, 1) ** 1.6
    for i in range(34):
        f = rng.normal(112, 9) * climb * (1 + 0.02 * np.sin(2 * math.pi * rng.uniform(0.6, 3) * t + rng.uniform(0, 6)))
        p = np.cumsum(f) / SR + rng.uniform()
        on = rng.uniform(0, 1.4)
        x += sum(np.sin(2 * math.pi * j * p) * a for j, a in ((1, 0.7), (2, 1.0), (3, 0.5), (4, 0.3))) * np.clip((t - on) / 0.5, 0, 1) * rng.uniform(0.3, 1)
    return g.sos_filter(x / np.std(x) * 0.2, 60, 1700, order=2) * ramp(n, (0, 0.2), (0.85, 1), (1, 0.7)), 0.12


def swarm_comes(n, rng):
    """Hard feet on wax and stone, hundreds of them, toward him; now and then a wing case opens."""
    x = np.zeros(n)
    dur, t = n / SR, 0.0
    while t < dur - 0.05:
        near = 0.25 + 0.75 * t / dur
        put(x, ps.modes(0.025, [rng.uniform(1300, 2900), rng.uniform(3200, 6200)], [0.0035, 0.002], rng), t, near * rng.uniform(0.15, 0.6))
        t += rng.exponential(1.0 / (150 + 190 * near))
    for at in rng.uniform(0.2, 1.2, 5):
        m = int(0.16 * SR)
        put(x, g.sos_filter(wings(m, rng.uniform(130, 190), rng, 0.1), 120, 4000, order=2) * ramp(m, (0, 0), (0.2, 1), (1, 0)), float(at), 0.14)
    return x + 0.3 * grit(n, rng, 700, 3000, 900) * ramp(n, (0, 0.3), (1, 1)), 0.1


LOOPS = {"orrery_turns", "wight_open", "queen_hum", "torch_burns", "torch_gutters", "pod_ripe", "gate_rises"}

# ------------------------------------------------------------------ places with a moment of their own (docs/cloud/y/GREAT_SIX.md)

def lean(x: np.ndarray, db: float) -> np.ndarray:
    """A low shelf under 150 Hz: a small loudspeaker gives nothing of what lies there, and a blow that is all below it is not heard at all."""
    return x - (1 - 10 ** (-db / 20)) * ps.lowpass(x, 150)


def mist_breathes(n, rng):
    """Two hosts of a hundred standing in mist breathe: one side in, then the other, none quite with his neighbour. No voice in it."""
    x = np.zeros(n)
    for side, at in ((0, 0.0), (1, 1.55)):
        for _ in range(26):
            m = int(rng.uniform(1.1, 1.5) * SR)
            lo = rng.uniform(260, 420)
            b = breath(m, rng, lo, lo * rng.uniform(2.6, 3.6)) * ramp(m, (0, 0), (0.42, 1), (0.55, 0.7), (1, 0))
            put(x, b, at + rng.uniform(0.0, 0.32), rng.uniform(0.1, 0.34) * (1.0 if side == 0 else 0.75))
    return x, 0.3


def hoofs_under(n, rng):
    """A horse goes at a gallop inside the hill: three beats and a gap, only what comes through two metres of earth; grit runs at the slab."""
    x = np.zeros(n)
    t, i = 0.05, 0
    while t < n / SR - 0.4:
        near = min(1.0, 0.25 + 0.75 * t / (n / SR * 0.8))
        put(x, g.sos_filter(ps.thud(74, 41, 0.22, rng, 1.9, 0.08), None, 260, order=2), t, near * (1.0 if i % 3 == 2 else 0.7))
        put(x, ps.burst(0.05, 170, 520, 0.012, rng), t, 0.3 * near)
        t += (0.13, 0.14, 0.24)[i % 3] * rng.uniform(0.95, 1.05)
        i += 1
    x += 0.10 * grit(n, rng, 1600, 6000, 260, 0.1) * ramp(n, (0, 0), (0.5, 0.3), (1, 1))
    return lean(x, 13), 0.25


def hoof_great(n, rng):
    """One hoof of a horse as long as a hillside, on turf: the ground gives first, then it rings dull, then crumbs of chalk fall."""
    x = np.zeros(n)
    put(x, ps.thud(88, 36, 0.5, rng, 2.2, 0.25), 0.0, 1.0)
    put(x, ps.burst(0.12, 190, 1100, 0.03, rng), 0.004, 0.7)
    put(x, modes(int(0.5 * SR), [(132, 0.1, 1.0), (203, 0.07, 0.6), (318, 0.04, 0.4)], rng), 0.01, 0.5)
    for _ in range(9):
        put(x, stone(rng.uniform(0.02, 0.06), rng), rng.uniform(0.16, n / SR - 0.2), rng.uniform(0.05, 0.16))
    return lean(x, 12), 0.15


def horn_steppe(n, rng):
    """A long horn of hide and wood blown from the saddle: one note leant on from below, a fall of a fifth, its breath heard."""
    x = np.zeros(n)
    y = ps.brass([(98, 0.28, 0.7), (147, 1.25, 1.0), (98, 0.75, 0.8)], "bone", rng)
    put(x, y[: n], 0.0, 0.9)
    m = min(n, y.size)
    x[:m] += 0.05 * breath(m, rng, 700, 3200) * ramp(m, (0, 1), (0.1, 0.5), (0.9, 0.6), (1, 0))
    return g.sos_filter(x, 70, 2600, order=2), 0.35


def bell_under(n, rng):
    """A church bell rung in a belfry that stands under water: its front is taken off, it swells instead, its height wavers, bubbles rise."""
    y = ps.bell(247, n / SR, 0.7, rng)[: n]
    y = np.concatenate((y, np.zeros(n - y.size)))
    t = np.arange(n) / SR
    drift = (t + 0.0011 * np.sin(2 * math.pi * 0.9 * t) + 0.0007 * np.sin(2 * math.pi * 2.3 * t)) * SR
    y = np.interp(drift, np.arange(n), y)
    y = g.sos_filter(y, 60, 760, order=2) * (1 - np.exp(-t / 0.045))
    y /= max(1e-9, float(np.max(np.abs(y))))
    for _ in range(11):
        put(y, g.minnaert_bubble(rng.uniform(260, 700), rng.uniform(0.03, 0.08)), rng.uniform(0.5, n / SR - 0.4), rng.uniform(0.03, 0.09))
    return y, 0.6


def oars_beat(n, rng):
    """Thirty oars on one beat: the blades bite (ice crumbs and slush), thirty shafts come against their pins within a tenth of a second,
    the old hull answers, water runs off as they lift."""
    x = np.zeros(n)
    m = int(0.5 * SR)
    put(x, breath(m, rng, 240, 1900) * ramp(m, (0, 0), (0.12, 1), (0.5, 0.5), (1, 0)), 0.0, 0.9)
    for _ in range(14):
        put(x, ice(rng.uniform(0.02, 0.07), rng), rng.uniform(0.0, 0.3), rng.uniform(0.03, 0.12))
    for _ in range(30):
        put(x, modes(int(0.12 * SR), [(f * rng.uniform(0.9, 1.1), d, a) for f, d, a in ((236, 0.03, 1.0), (430, 0.02, 0.8), (790, 0.011, 0.5), (1400, 0.006, 0.25))], rng), 0.3 + abs(rng.normal(0, 0.032)), rng.uniform(0.07, 0.2))
    put(x, groan(0.7, [(0, 19), (0.5, 27), (1, 16)], BEAM, rng), 0.36, 0.5)
    w = int(0.6 * SR)
    put(x, grit(w, rng, 900, 5200, 300, 0.1) * ramp(w, (0, 0), (0.15, 1), (1, 0)), 1.0, 0.6)
    return x, 0.15


def crank_click(n, rng):
    """One tooth of the lamp's crank goes by its pawl: iron, small, close; the spring under it gives back."""
    x = np.zeros(n)
    put(x, modes(n, [(1310, 0.020, 0.9), (2240, 0.014, 1.0), (3690, 0.008, 0.6), (5400, 0.004, 0.3)], rng), 0.0, 1.0)
    put(x, ps.burst(0.006, 2500, 9000, 0.001, rng), 0.0, 0.5)
    put(x, modes(int(0.1 * SR), [(412, 0.022, 1.0), (760, 0.012, 0.6)], rng), 0.018, 0.55)
    return x, 0.03


def hull_rock(n, rng):
    """A ship strikes a reef, far out: the keel's blow comes as a boom, she is lifted and set down again, her planks go one after the other."""
    x = np.zeros(n)
    for at, a in ((0.0, 1.0), (1.05, 0.7)):
        put(x, ps.thud(61, 33, 0.8, rng, 2.0, 0.2), at, a)
        put(x, groan(1.1, [(0, 24), (0.4, 38), (1, 20)], BEAM, rng, 0.5), at + 0.08, 0.7 * a)
    for _ in range(7):
        put(x, crack(rng.uniform(0.3, 0.8), rng), rng.uniform(0.1, 2.0), rng.uniform(0.15, 0.4))
    m = int(1.4 * SR)
    put(x, breath(m, rng, 160, 1100) * ramp(m, (0, 0), (0.3, 1), (1, 0)), 0.5, 0.5)
    return g.sos_filter(lean(x, 9), 30, 1900, order=2), 0.5                        # (a few hundred metres of wet air lie between)


def saw_two(n, rng):
    """One draw of a saw between two men through a standing trunk, there and back: each tooth is a small tear, the blade sings a little at
    each end, where it is let go by one and not yet taken by the other."""
    x = np.zeros(n)
    half = n / SR * 0.47
    for i, (rate, hz) in enumerate(((118, 1.0), (104, 0.92))):
        m = int(half * SR)
        t = np.arange(m) / SR
        v = np.sin(math.pi * t / half) ** 0.7                                  # how fast the blade goes
        teeth = np.maximum(0.0, np.sin(2 * math.pi * np.cumsum(rate * v) / SR)) ** 3
        raw = g.colored_noise(m, "pink", rng)
        body = sum(g.sos_filter(raw, f * hz * 0.85, f * hz * 1.18, order=2) * a for f, a in ((520, 1.0), (1150, 0.8), (2500, 0.5), (4300, 0.2)))
        put(x, body / np.std(body) * 0.2 * (0.25 + teeth) * v, 0.015 + i * n / SR * 0.5, 1.0)
        put(x, modes(int(0.2 * SR), [(873 * hz, 0.06, 1.0), (1420 * hz, 0.04, 0.5)], rng), (i + 1) * n / SR * 0.48, 0.07)
    return x, 0.05


def clapper_wood(n, rng):
    """Three boards of a leper's clapper strike once: dry, hard, without a tone one could sing."""
    x = np.zeros(n)
    for at, a, sc in ((0.0, 1.0, 1.0), (0.019, 0.7, 1.21)):
        put(x, modes(int(0.16 * SR), [(f * sc, d, b) for f, d, b in ((705, 0.018, 1.0), (1290, 0.012, 0.9), (2150, 0.008, 0.6), (3480, 0.005, 0.35))], rng), at, a)
        put(x, ps.burst(0.01, 1200, 6500, 0.002, rng), at, 0.5 * a)
    return x, 0.03


# ------------------------------------------------------------------ a pod of the blight (claude/prod-creatures-lords-p4, blight_pod)
# Swelling goes up in height and in pace for two seconds; ripe it stays up there and trembles; the burst is low and has no height at
# all. So each is told from the others by its way, not by its colour.

SKIN = [(1.0, 0.030, 1.0), (1.62, 0.022, 0.7), (2.41, 0.014, 0.4), (3.9, 0.008, 0.2)]


def wet_skin(n: int, rng, hz, slips) -> np.ndarray:
    """A wet hide that is stretched: it slips and holds, `slips` (a second) times, and each slip rings at `hz`; both may run (arrays)."""
    hz, slips = np.broadcast_to(hz, n), np.broadcast_to(slips, n)
    x = np.zeros(n)
    i = 0.0
    while i < n - 600:
        j = int(i)
        put(x, modes(int(0.1 * SR), [(hz[j] * f * rng.uniform(0.97, 1.03), d, a) for f, d, a in SKIN], rng), j / SR, rng.uniform(0.5, 1.0))
        if rng.uniform() < 0.10:
            put(x, g.minnaert_bubble(rng.uniform(1.1, 1.9) * hz[j], rng.uniform(0.015, 0.03)), j / SR, 0.7)
        i += SR / slips[j] * rng.uniform(0.8, 1.2)
    return g.sos_filter(x, 110, 5200, order=2)


def pod_swells(n, rng):
    """It takes two seconds to fill: the slips come faster and ring higher, and it is loudest where it stops."""
    x = wet_skin(n, rng, 230 * 3.1 ** ramp(n, (0, 0), (1, 1)), ramp(n, (0, 13), (1, 46)))
    return x * ramp(n, (0, 0.35), (1, 1.0)) + 0.05 * breath(n, rng, 260, 1300) * ramp(n, (0, 0.2), (1, 1)), 0.04


def pod_ripe(n, rng):
    """Full, it shakes: high and tight, twelve tremors a second, going nowhere."""
    t = np.arange(n) / SR
    x = wet_skin(n, rng, 830 + 40 * np.sin(2 * math.pi * 3.0 * t), 58.0)
    return x * (0.45 + 0.55 * np.maximum(0.0, np.sin(2 * math.pi * 12.0 * t))), None


def pod_bursts(n, rng):
    """It gives all at once: a dull clap of a wet sack, what was in it falls about in gouts."""
    x = np.zeros(n)
    put(x, ps.thud(150, 62, 0.28, rng, 2.0, 0.35), 0.0, 1.0)
    put(x, ps.burst(0.14, 160, 1700, 0.03, rng), 0.0, 1.0)
    for _ in range(13):
        put(x, ps.burst(0.05, 220, 1500, 0.011, rng, 0.003), 0.16 + rng.exponential(0.2), rng.uniform(0.1, 0.35))
    for _ in range(7):
        put(x, g.minnaert_bubble(rng.uniform(180, 420), rng.uniform(0.03, 0.06)), 0.1 + rng.exponential(0.22), rng.uniform(0.08, 0.2))
    return lean(x, 8), 0.2


# ------------------------------------------------------------------ the king of the barrow, whose name is spoken (claude/prod-dungeons-p4)

def king_hears(n, rng):
    """His name is spoken: the point of his blade goes down on the flags, the mail on him comes to rest, and a breath leaves ribs that have
    held it. No voice: he has none."""
    x = np.zeros(n)
    put(x, modes(int(0.5 * SR), [(f, d, a) for f, d, a in ((1180, 0.11, 0.8), (1960, 0.08, 1.0), (3120, 0.05, 0.5), (4870, 0.025, 0.25))], rng), 0.0, 0.5)
    put(x, stone(0.12, rng), 0.0, 0.6)
    for _ in range(70):
        t = 0.1 + 0.75 * rng.power(0.6)
        put(x, modes(int(0.04 * SR), [(rng.uniform(2300, 5200), 0.006, 1.0), (rng.uniform(5200, 8200), 0.003, 0.5)], rng), t, 0.11 * (1 - 0.8 * (t - 0.1) / 0.75))
    m = int(1.5 * SR)
    put(x, breath(m, rng, 130, 820) * ramp(m, (0, 0), (0.25, 1), (0.6, 0.5), (1, 0)), 0.5, 1.1)
    put(x, groan(0.9, [(0, 11), (1, 6)], [(174, 0.05, 1.0), (305, 0.04, 0.7), (520, 0.025, 0.4)], rng), 0.7, 0.18)
    return x, 0.35


def king_rests(n, rng):
    """One whole: he hears his name (king_hears), and a breath later he is let down where he was laid once: a hand on the stone, the weight of his mail let down link by link, his bones after it, the
    sword set along him, and then dust that had been waiting."""
    x = np.zeros(n - int(1.55 * SR))
    put(x, stone(0.1, rng), 0.0, 0.35)
    for _ in range(190):
        t = 0.25 + 1.35 * rng.beta(2.2, 2.0)
        put(x, modes(int(0.04 * SR), [(rng.uniform(1900, 4600), 0.007, 1.0), (rng.uniform(4600, 7600), 0.003, 0.4)], rng), t, rng.uniform(0.04, 0.15))
    for t in (0.62, 0.95, 1.2, 1.38, 1.62):
        put(x, bone(rng, 0.2), t, rng.uniform(0.2, 0.4))
    put(x, ps.thud(96, 58, 0.3, rng, 1.4, 0.2), 1.45, 0.55)
    put(x, modes(int(0.9 * SR), [(742, 0.22, 0.7), (1236, 0.16, 1.0), (2210, 0.09, 0.5), (3390, 0.05, 0.25)], rng), 2.15, 0.3)
    put(x, stone(0.16, rng), 2.15, 0.4)
    m = int(1.1 * SR)
    put(x, grit(m, rng, 1500, 7000, 500, 0.3) * ramp(m, (0, 0), (0.2, 1), (1, 0)), 2.3, 0.3)
    whole = np.zeros(n)
    put(whole, king_hears(int(2.3 * SR), rng)[0], 0.0, 1.0)
    put(whole, x, 1.55, 1.0)
    return whole, 0.3


def dead_kindles(n, rng):
    """A torch is struck against one who is dry as tinder: linen goes at once, with a soft push of air, then old skin and straw crackle fast."""
    x = np.zeros(n)
    put(x, ps.burst(0.05, 300, 3800, 0.012, rng), 0.0, 0.5)
    m = int(0.5 * SR)
    put(x, breath(m, rng, 65, 620) * ramp(m, (0, 0), (0.18, 1), (0.5, 0.45), (1, 0)), 0.03, 2.2)
    x += flame(n, rng, 1.0) * ramp(n, (0, 0), (0.08, 0.4), (0.25, 1.5), (1, 0.6))
    for _ in range(46):
        put(x, ps.burst(0.006, 1700, 9000, 0.0012, rng), 0.1 + rng.exponential(0.3), rng.uniform(0.1, 0.5))
    return x, 0.3


# ---------------------------------------------------------------- the great moments (docs/cloud/db/MOMENTS.md): the dead get up,
# the gallery falls, the water rises, a captive calls, the gate drops. Each has its sign, and the sign is softer than what it warns of.

def joint(rng, long: float, n: int, span: float, x: np.ndarray, at: float, a: float) -> None:
    """A few dry ends of bone find each other: a short row of ticks."""
    for i in range(n):
        put(x, bone(rng, long * rng.uniform(0.7, 1.3)), at + span * i / max(1, n) + rng.uniform(0, 0.02), a * rng.uniform(0.4, 1.0))


def grave_roll(n, rng):
    """One bone rolls on stone, far off in the next room: it knocks, rolls slower and slower, and lies."""
    x = np.zeros(n)
    at, gap, a = 0.05, 0.055, 1.0
    while at < 1.45:
        put(x, bone(rng, 0.34 if int(at * 50) % 2 else 0.28), at, a)
        at += gap * rng.uniform(0.9, 1.1)
        gap *= 1.16
        a *= 0.86
    far = g.sos_filter(x, 300, 2400, order=2)
    late = np.zeros(n)
    for d, b in ((0.043, 0.5), (0.081, 0.36), (0.13, 0.26), (0.21, 0.15)):
        put(late, far, d, b)
    return far + late, 0.3


def grave_scrape(n, rng):
    """A weapon is drawn off the stone it has lain on for an age: iron along the slab's edge, grit under it, and it is free."""
    x = np.zeros(n)
    m = int(0.62 * SR)
    drag = groan((m + 0.5) / SR, [(0, 130), (0.5, 210), (1, 320)], [(1320, 0.016, 0.8), (2470, 0.011, 1.0), (3910, 0.007, 0.6)], rng, 0.6)[:m]
    put(x, drag * ramp(m, (0, 0), (0.15, 0.8), (0.8, 1), (1, 0.2)), 0.0, 0.5)
    put(x, grit(m, rng, 900, 5200, 1100) * ramp(m, (0, 0), (0.1, 1), (1, 0.3)), 0.0, 1.6)
    put(x, modes(int(0.55 * SR), [(1180, 0.10, 0.5), (1940, 0.13, 0.9), (3120, 0.08, 0.5)], rng), 0.6, 0.4)
    put(x, stone(0.3, rng), 0.66, 0.5)                                # the slab answers
    return x, 0.2


def bones_gather(n, rng):
    """A heap of bones pulls itself together: loose ticks, closer and closer, then the long ones click home. As long as it stirs."""
    x = np.zeros(n)
    at, gap = 0.02, 0.085
    while at < 0.74:
        put(x, bone(rng, rng.uniform(0.07, 0.3)), at, rng.uniform(0.25, 0.7) * (0.45 + 0.75 * at))
        at += gap * rng.uniform(0.6, 1.3)
        gap = max(0.014, gap * 0.9)
    for i, lg in enumerate((0.42, 0.36, 0.5)):                         # hip, knee, neck
        put(x, bone(rng, lg), 0.74 + 0.07 * i, 1.0)
        put(x, stone(0.05, rng), 0.74 + 0.07 * i, 0.2)
    x += 0.12 * grit(n, rng, 900, 5000, 300) * ramp(n, (0, 0.2), (0.7, 1), (1, 0))
    return x, 0.1


def bones_settle(n, rng):
    """What held them lets go: knees first, then the whole frame goes down in itself, and the skull is last and rolls half round."""
    x = np.zeros(n)
    joint(rng, 0.34, 4, 0.22, x, 0.04, 0.5)
    for j in range(20):
        put(x, bone(rng, rng.uniform(0.1, 0.5)), 0.34 + 0.42 * (j / 20) ** 1.2 + rng.uniform(-0.02, 0.02), (1 - 0.5 * j / 20) * rng.uniform(0.4, 1.0))
        if j < 4:
            put(x, stone(0.06, rng), 0.36 + 0.06 * j, 0.25)
    for at, a in ((0.98, 0.7), (1.09, 0.4), (1.17, 0.25), (1.24, 0.14)):
        put(x, bone(rng, 0.2), at, a)
    m = int(0.7 * SR)
    put(x, breath(m, rng, 250, 1500) * ramp(m, (0, 0), (0.2, 1), (1, 0)), 0.75, 0.3)
    return x, 0.25


def prop_wedge(n, rng):
    """A blow on the wedge under a prop: wood on wood, it squeals out of its bed and falls."""
    x = np.zeros(n)
    put(x, ps.struck("wood", "blunt", rng), 0.0, 1.0)
    m = int(0.3 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 190), (0.6, 340), (1, 260)], [(f * 2.2, d * 0.5, a) for f, d, a in BEAM], rng, 0.3)[:m] * ramp(m, (0, 0), (0.2, 1), (1, 0.1)), 0.07, 0.45)
    put(x, ps.struck("wood", "point", rng), 0.46, 0.5)
    put(x, ps.struck("wood", "point", rng), 0.57, 0.22)
    return x, 0.08


def props_give(n, rng):
    """Three seconds of props that give: slow single ticks, then the beams groan higher, a crack, a worse one, and it stands open."""
    x = np.zeros(n)
    for at, a in ((0.05, 0.3), (0.42, 0.35), (0.7, 0.45), (0.92, 0.5)):
        put(x, crack(0.25, rng), at, a)
    m = int(2.1 * SR)
    put(x, groan(2.1, [(0, 11), (0.3, 20), (0.6, 30), (0.85, 42), (1, 64)], BEAM, rng, 0.35)[:m] * ramp(m, (0, 0.1), (0.5, 0.5), (1, 1.0)), 0.88, 0.5)
    for at, size, a in ((1.5, 0.6, 0.55), (2.2, 0.8, 0.75), (2.62, 0.9, 0.8), (2.88, 1.0, 0.9)):
        put(x, crack(size, rng), at, a)
    return x, 0.03                                                     # it ends open: the fall comes at once


def grit_runs(n, rng):
    """Where it will come down: sand runs out of the joints, more and more of it, pebbles hop. Nothing low in it, that is the fall's."""
    x = roof_run(n, rng) * ramp(n, (0, 0), (0.06, 0.3), (0.6, 0.7), (1, 1.0))
    return g.sos_filter(x, 620, None, order=4), 0.05


def roof_run(n: int, rng) -> np.ndarray:
    x = grit(n, rng, 1500, 7800, 1500, 0.3) + 0.9 * grit(n, rng, 800, 2900, 320, 0.05)
    for at in np.arange(0.1, n / SR - 0.35, 0.19):
        size, a = rng.uniform(0.010, 0.024), rng.uniform(0.1, 0.34)
        at = at + rng.uniform(0, 0.12)
        for hop in range(3):
            put(x, stone(size, rng), at, a * 0.55 ** hop)
            at += 0.075 * 0.62 ** hop
    return x


def room_fills(n, rng):
    """The wheel has let it in: one second of gulps under the floor (the sign), then water from the wall, thin to broad, twelve and a
    half seconds up to the ledge, and it laps there."""
    t = np.arange(n) / SR
    x = run_of_water(n, rng, np.interp(t, [0, 0.7, 1.4, 6, 11.5, 12.6, n / SR], [0, 0.05, 0.6, 1.0, 0.85, 0.25, 0.0]), np.interp(t, [0, 1, 5, 11], [0.0, 0.25, 0.8, 1.0]))
    for at, f, a in ((0.08, 150, 0.5), (0.34, 118, 0.7), (0.52, 190, 0.4), (0.78, 132, 0.8), (0.95, 205, 0.5)):
        put(x, g.minnaert_bubble(f, 0.16), at, a)
    for at in (12.4, 12.95, 13.35):
        put(x, ps.burst(0.25, 180, 1500, 0.07, rng, 0.05), at, 0.1)
    return x, 0.5


def room_drains(n, rng):
    """It runs out: the broad rush thins, and the last of it goes down the hole in gulps, each higher and shorter than the one before."""
    t = np.arange(n) / SR
    x = run_of_water(n, rng, np.interp(t, [0, 0.35, 3.5, 6.4, 6.9, n / SR], [0, 1.0, 0.85, 0.3, 0.05, 0.0]), np.interp(t, [0, 3, 6.5], [1.0, 0.8, 0.1]))
    at, d = 5.5, 0.34
    while at < 7.3:
        m = int(d * SR)
        suck = breath(m, rng, 240 + 90 * (at - 5.5), 1300) * (0.5 + 0.5 * np.sin(2 * math.pi * (21 + 6 * (at - 5.5)) * np.arange(m) / SR)) * np.sin(np.linspace(0, math.pi, m))
        put(x, suck, at, 1.0)
        put(x, g.minnaert_bubble(165 + 70 * (at - 5.5), 0.1), at + d * 0.8, 0.35)
        at += d * 1.25
        d *= 0.88
    return x, 0.25


def calls(rng, hz: float, tract: float, how: int) -> np.ndarray:
    """Somebody calls who has called for days: no word, a dry throat; twice, rising; once, long; or broken off."""
    def one(d, lo, hi, end, a):
        v = av.call(d, [(0, hz * lo), (0.3, hz * hi), (1, hz * end)], [(0, ps.mouth("o", tract)), (0.35, ps.mouth("e", tract)), (1, ps.mouth("o", tract))],
                    [(0, 0), (0.14, 1.0), (0.7, 0.75), (1, 0)], rng, tilt=5.5, breath=0.34, rough_hz=39.0, rough=0.36, jitter=0.03)
        return a * v
    rows = [[(0.0, 0.42, 1.2, 1.6, 1.35, 0.8), (0.62, 0.75, 1.3, 2.0, 1.45, 1.0)], [(0.0, 1.25, 1.15, 1.75, 1.05, 1.0)], [(0.0, 0.5, 1.3, 1.85, 1.6, 1.0), (0.66, 0.3, 1.2, 1.35, 0.95, 0.5)]][how]
    x = np.zeros(int(1.7 * SR))
    for at, *r in rows:
        put(x, one(*r), at)
    return x


CAPTIVES = ((138.0, 1.0), (205.0, 1.13), (121.0, 0.97), (224.0, 1.16))


def captive_of(name: str) -> tuple[float, float, int]:
    i = int(name.rsplit("_", 1)[1]) - 1
    return (*CAPTIVES[i], (0, 1, 2, 0)[i])


def captive_near(n, rng, name: str):
    x = np.zeros(n)
    put(x, calls(rng, *captive_of(name)), 0.0)
    wet = np.zeros(n)
    for d, a in ((0.011, 0.34), (0.019, 0.26), (0.031, 0.2), (0.052, 0.13)):      # a cell: small and hard
        put(wet, g.sos_filter(x, 200, 3200, order=2), d, a)
    return x + wet, 0.2


def captive_far(n, rng, name: str):
    """The same throat behind a wall and round a corner: what is above 900 Hz stays there, and the passage gives it back."""
    x = np.zeros(n)
    put(x, calls(rng, *captive_of(name)), 0.0)
    x = g.sos_filter(x, 130, 900, order=2)
    late = np.zeros(n)
    for d, a in ((0.037, 0.5), (0.071, 0.45), (0.118, 0.35), (0.19, 0.24), (0.31, 0.15)):
        put(late, x, d, a)
    return 0.7 * x + late, 0.35


def chain_tugs(n, rng):
    """Somebody tries his chain, and lets it be."""
    x = np.zeros(n)
    at = 0.02
    for i in range(13):
        f = rng.uniform(1500, 2900)
        put(x, ps.modes(0.14, [f, f * 1.47, f * 2.3], [0.03, 0.02, 0.012], rng), at, (0.35 + 0.65 * math.sin(math.pi * min(1, i / 7))) * rng.uniform(0.5, 1.0))
        at += rng.uniform(0.02, 0.06) if i != 6 else 0.34
    put(x, ps.thud(190, 120, 0.1, rng, 1.2, 0.2), 0.3, 0.4)
    return x, 0.1


def cage_breaks(n, rng):
    """The cage is broken by force: two blows on iron bars, the hinge tears, the door goes over on stone. All the place hears it."""
    x = np.zeros(n)
    bars = [(410, 0.16, 0.8), (655, 0.20, 1.0), (1130, 0.14, 0.7), (1870, 0.09, 0.5), (2940, 0.05, 0.3)]
    for at, a in ((0.0, 0.7), (0.46, 0.9)):
        put(x, modes(int(0.7 * SR), bars, rng), at, a)
        put(x, ps.struck("plate", "blunt", rng), at, 0.6 * a)
    m = int(0.24 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 160), (1, 420)], [(980, 0.012, 1.0), (2150, 0.008, 0.8), (3500, 0.005, 0.5)], rng, 0.4)[:m], 0.72, 0.6)
    for at, a in ((1.02, 1.0), (1.16, 0.45), (1.25, 0.25)):
        put(x, modes(int(0.8 * SR), [(f * 0.72, d * 1.3, b) for f, d, b in bars], rng), at, a)
        put(x, stone(0.5, rng), at, 0.6 * a)
    return x, 0.35


def strands(n: int, rng, points, a: float) -> np.ndarray:
    """A thick rope under load: fibre slips on fibre, dry and small."""
    return a * groan((n + 0.5) / SR, points, [(430, 0.010, 0.8), (790, 0.007, 1.0), (1460, 0.004, 0.6), (2500, 0.002, 0.3)], rng, 0.5)[:n]


def rope_taut(n, rng):
    """The sign: a rope along the wall with a gate's weight on it. It creaks, and iron ticks far up where it ends."""
    x = strands(n, rng, [(0, 26), (0.3, 48), (0.5, 21), (0.8, 55), (1, 24)], 0.8) * ramp(n, (0, 0), (0.15, 0.7), (0.32, 1), (0.5, 0.15), (0.75, 0.9), (1, 0))
    tick = np.zeros(n)
    for at in (0.72, 1.86):
        put(tick, ps.modes(0.3, [690, 1330, 2240], [0.06, 0.04, 0.02], rng), at, 0.25)
    return x + g.sos_filter(tick, None, 1800, order=2), 0.2


def rope_cut(n, rng):
    """Cut through: strands go one after another, then all at once, and the loose end whips along the wall."""
    x = np.zeros(n)
    for at, a in ((0.0, 0.5), (0.09, 0.4), (0.15, 0.6)):
        put(x, ps.burst(0.02, 900, 7000, 0.003, rng), at, a)
    put(x, ps.burst(0.05, 250, 5200, 0.011, rng), 0.21, 1.0)
    put(x, modes(int(0.3 * SR), [(148, 0.07, 1.0), (297, 0.04, 0.5)], rng), 0.21, 0.5)
    m = int(0.34 * SR)
    put(x, breath(m, rng, 700, 4200) * ramp(m, (0, 0), (0.35, 1), (1, 0)), 0.23, 0.8)
    for at, a in ((0.47, 0.4), (0.57, 0.22)):
        put(x, ps.burst(0.03, 200, 2200, 0.008, rng), at, a)
    return x, 0.1


def links(x: np.ndarray, rng, at: float, span: float, rate: tuple[float, float], a: float) -> None:
    """A chain runs over an edge, from so many links a second to so many."""
    t = 0.0
    while t < span:
        f = rng.uniform(900, 1900)
        put(x, ps.modes(0.09, [f, f * 1.52, f * 2.7], [0.02, 0.014, 0.008], rng), at + t, a * rng.uniform(0.5, 1.0))
        t += 1.0 / np.interp(t / span, [0, 1], rate) * rng.uniform(0.8, 1.2)


def gate_drops(n, rng):
    """The catch lets go, chains run faster and faster, and a gate of iron and oak comes down on its sill. It jumps once, and rings on."""
    x = np.zeros(n)
    put(x, ps.struck("plate", "point", rng), 0.0, 0.5)
    links(x, rng, 0.05, 0.48, (16, 70), 0.4)
    m = int(0.5 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 40), (1, 170)], [(f * 1.4, d * 0.5, a) for f, d, a in BEAM], rng, 0.4)[:m] * ramp(m, (0, 0), (1, 1)), 0.05, 0.4)
    for at, a in ((0.56, 1.0), (0.77, 0.34)):
        put(x, ps.thud(92, 41, 0.5, rng, 2.0, 0.25), at, 1.2 * a)
        put(x, stone(1.1, rng, 0.5), at, 0.8 * a)
        put(x, modes(int(1.2 * SR), [(182, 0.3, 0.8), (347, 0.34, 1.0), (596, 0.26, 0.8), (1040, 0.18, 0.5), (1810, 0.1, 0.3)], rng), at, 0.8 * a)
        put(x, ps.struck("wood", "blunt", rng), at, 0.5 * a)
    links(x, rng, 0.84, 0.5, (30, 7), 0.16)
    return x, 0.4


def winch_pull(n, rng):
    """One heave at the winch: the drum gives a third of a turn, four teeth go by the pawl, the chain takes the load."""
    x = np.zeros(n)
    m = int(0.9 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 15), (0.4, 31), (0.8, 24), (1, 9)], BEAM, rng, 0.3)[:m] * ramp(m, (0, 0), (0.25, 1), (0.8, 0.8), (1, 0)), 0.0, 0.5)
    for i, at in enumerate((0.16, 0.36, 0.56, 0.8)):
        put(x, ps.modes(0.12, [520 + 9 * i, 1170, 2380, 3900], [0.024, 0.017, 0.01, 0.006], rng), at + rng.uniform(-0.015, 0.015), 0.7)
        put(x, ps.thud(180, 105, 0.07, rng, 1.4, 0.1), at, 0.35)
    links(x, rng, 0.1, 0.75, (7, 9), 0.2)
    return x, 0.12


def gate_rises(n, rng):
    """The gate goes up in its grooves while the winch is worked: oak and iron along stone, slow. A loop."""
    t = np.arange(n) / SR
    x = groan((n + 0.5) / SR, [(0, 27), (0.3, 34), (0.6, 25), (1, 27)], [(f * 0.9, d, a) for f, d, a in BEAM], rng, 0.45)[:n] * 0.5
    x += 1.1 * grit(n, rng, 500, 3800, 700) * (1 + 0.3 * np.sin(2 * math.pi * 1.1 * t))
    links(x, rng, 0.0, n / SR - 0.2, (8, 8), 0.12)
    return x, 0.0


def gate_holds(n, rng):
    """Up, and the pawl falls in: it hangs, and one may go under it."""
    x = np.zeros(n)
    put(x, ps.struck("plate", "blunt", rng), 0.02, 0.6)
    put(x, ps.thud(120, 62, 0.22, rng, 1.6, 0.2), 0.03, 0.9)
    put(x, modes(int(0.8 * SR), [(347, 0.14, 1.0), (596, 0.1, 0.7), (1040, 0.07, 0.4)], rng), 0.03, 0.5)
    links(x, rng, 0.12, 0.4, (22, 6), 0.2)
    return x, 0.15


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
    **{f"wick_out_{i}": (wick_out, 0.4, -31.0, "A cluster of candles goes out: a small breath and a hiss") for i in (1, 2, 3)},
    "dark_falls": (dark_falls, 2.5, -30.0, "The last light is out: the air of the room goes under, something large breathes low"),
    "wick_takes": (wick_takes, 0.6, -28.0, "A cluster of candles is lit again"),
    "heads_turn": (heads_turn, 2.0, -22.0, "Ten stone heads begin to turn, stone on stone, not together"),
    "heads_away": (heads_away, 2.5, -21.0, "The stone heads turn away and end with one stop"),
    "bench_over": (bench_over, 1.2, -16.0, "Two benches and a long table go over, tin and cups after"),
    "men_called": (men_called, 1.5, -18.0, "A shout without words, answered from the next room"),
    "drum_below": (drum_below, 2.0, -25.0, "Three beats of a skin drum under the floor"),
    "drum_near": (drum_near, 2.0, -15.0, "The answering drum, close by and faster"),
    "pads_round": (pads_round, 2.5, -27.0, "A heavy beast circles on gravel, breathing"),
    "pack_comes": (pack_comes, 1.2, -18.0, "More than one beast, running at him"),
    "backs_move": (backs_move, 2.0, -28.0, "Hundreds of small wet bodies turn over on a ledge"),
    "rats_come": (rats_come, 2.0, -18.0, "The same bodies pour down and toward him"),
    "wight_arm_breaks": (wight_arm_breaks, 2.1, -16.0, "A crack runs down an arm of ice, then a dry report and pieces falling on stone"),
    "wight_open": (wight_open, 6.9, -24.0, "Old ice grating under load, a loop"),
    "wight_mends": (wight_mends, 1.05, -18.0, "Ice pushes out of ice, thick to thin, and a hand is set down hard"),
    **{f"wight_creak_{i}": (wight_creak, 0.8, -28.0, "Ice creaks under load as he goes") for i in (1, 2, 3, 4)},
    "queen_hum": (queen_hum, 8.3, -24.0, "The whole hive hums in one tone, a loop"),
    "queen_wings_last": (queen_wings_last, 5.4, -27.0, "Single wings, fewer and fewer, then nothing"),
    "torch_takes": (torch_takes, 1.3, -23.0, "Flint, and a torch catches"),
    "torch_burns": (torch_burns, 9.1, -30.0, "A torch burns in the hand, a loop"),
    "torch_gutters": (torch_gutters, 7.7, -33.0, "The last of a torch: it sinks and catches itself, a loop"),
    "orrery_wakes": (orrery_wakes, 1.4, -20.0, "A tall brass machine gives one long groan and lets go of its rust"),
    "orrery_turns": (orrery_turns, 17.9, -29.0, "Three great rings turn past each other, slow and heavy, a loop"),
    "wall_sinks": (wall_sinks, 2.5, -20.0, "A slab of wall goes down into the floor and seats itself"),
    "ice_booms": (ice_booms, 1.6, -19.0, "The deep ringing report of lake ice, running away"),
    "ice_breaks": (ice_breaks, 2.4, -16.0, "A crack runs toward him, plates part, black water slaps"),
    "fall_surges": (fall_surges, 1.6, -20.0, "A fall of fire swells and spits"),
    "floor_splits": (floor_splits, 2.0, -16.0, "Rock splits with a dull tear, then a low roar of heat"),
    "hand_bell": (hand_bell, 1.5, -18.0, "One bronze bell, made to be pitched from 0.6 to 1.7"),
    "hand_fire": (hand_fire, 1.4, -21.0, "A brazier catches"),
    "hand_out": (hand_out, 1.0, -25.0, "A brazier is smothered"),
    **{f"hand_grind_{i}": (hand_grind, 0.8, -20.0, "A stone ring turns one place and falls into its notch") for i in (1, 2, 3)},
    **{f"hand_metal_{i}": (hand_metal, 0.6, -21.0, "A lever is thrown, a key comes off its nail") for i in (1, 2)},
    **{f"hand_wood_{i}": (hand_wood, 0.65, -20.0, "A beam settles with a knock") for i in (1, 2)},
    "hand_water": (hand_water, 1.5, -23.0, "A basin fills and runs over"),
    **{f"hand_lift_{i}": (hand_lift, 0.35, -26.0, "A small weight is taken up or set down") for i in (1, 2, 3)},
    "hand_bones": (hand_bones, 0.75, -21.0, "A bundle of bones is laid down"),
    **{f"hand_plate_{i}": (hand_plate, 0.6, -19.0, "A stone plate sinks under a foot") for i in (1, 2)},
    "hand_darts": (hand_darts, 0.45, -17.0, "A volley of darts from the wall"),
    **{f"hand_scrape_{i}": (hand_scrape, 1.5, -20.0, "A statue is moved one pace on rollers") for i in (1, 2, 3)},
    "hand_solved": (hand_solved, 1.8, -17.0, "Something heavy unlatches behind the wall and settles"),
    "hand_no": (hand_no, 0.3, -25.0, "A dull catch: it does not move"),
    "countermine": (countermine, 1.8, -16.0, "A charge goes off under the next gallery, then a breath of dust and grit"),
    "ball_breath": (ball_breath, 1.5, -24.0, "For one breath a full ballroom, cut off"),
    "bellows_wake": (bellows_wake, 2.5, -23.0, "Large old bellows draw one breath under the floor, iron creaks"),
    **{f"forge_takes_{i}": (forge_takes, 0.9, -21.0, "A forge takes fire, a low rush, then coals") for i in (1, 2)},
    **{f"lamp_wakes_{i}": (lamp_wakes, 0.5, -29.0, "An oil lamp kindles by itself") for i in (1, 2, 3)},
    **{f"glow_wakes_{i}": (glow_wakes, 0.6, -28.0, "A light without fire opens like a bud") for i in (1, 2, 3)},
    "chant_breaks": (chant_breaks, 2.0, -20.0, "Low voices in one breath stop at once, cloth turns"),
    "hoods_come": (hoods_come, 1.2, -20.0, "Many soft shoes on stone, quick"),
    "comb_hums": (comb_hums, 2.5, -21.0, "Thousands of wings start under the floor and the hum climbs"),
    "swarm_comes": (swarm_comes, 1.5, -18.0, "Many hard feet on wax and stone, toward him"),
    "torch_dies": (torch_dies, 0.7, -29.0, "A torch goes out"),
    "mist_breathes": (mist_breathes, 3.3, -31.0, "Two hosts in the mist breathe, one and then the other, no voice"),
    "hoofs_under": (hoofs_under, 3.4, -21.0, "A horse gallops inside a hill, heard through the earth, and comes nearer"),
    **{f"hoof_great_{i}": (hoof_great, 0.9, -18.0, "One hoof of a very great horse on turf, crumbs of chalk fall") for i in (1, 2, 3)},
    "horn_steppe": (horn_steppe, 2.5, -19.0, "A long horn of hide and wood, one leant note and a fall"),
    "bell_under": (bell_under, 5.5, -22.0, "A church bell rung under water, without its front, bubbles rising"),
    **{f"oars_beat_{i}": (oars_beat, 1.7, -19.0, "Thirty oars on one beat in slush and ice, the pins knock, the hull answers") for i in (1, 2, 3)},
    **{f"crank_click_{i}": (crank_click, 0.16, -27.0, "One iron tooth of a crank goes by its pawl") for i in (1, 2, 3)},
    "hull_rock": (hull_rock, 3.2, -19.0, "A ship strikes a reef far out, is lifted and set down, planks go"),
    **{f"saw_two_{i}": (saw_two, 1.5, -23.0, "One draw of a two-handed saw through a trunk, there and back") for i in (1, 2, 3)},
    **{f"clapper_wood_{i}": (clapper_wood, 0.22, -21.0, "A leper's wooden clapper strikes once") for i in (1, 2, 3)},
    "king_rests": (king_rests, 5.2, -23.0, "He in mail hears his name: a blade's point on stone, a long breath out of dry ribs, then he is let down, bones after him, his sword along him, dust"),
    "pod_swells": (pod_swells, 2.0, -21.0, "A wet hide is stretched from within, faster and higher for two seconds"),
    "pod_ripe": (pod_ripe, 2.5, -22.0, "Stretched to its end it trembles, high and tight, a loop"),
    **{f"pod_bursts_{i}": (pod_bursts, 1.1, -16.0, "It bursts dully, and what was in it falls about") for i in (1, 2)},
    **{f"dead_kindles_{i}": (dead_kindles, 1.5, -19.0, "Dry linen and old skin catch fire at once") for i in (1, 2)},
    **{f"grave_roll_{i}": (grave_roll, 2.0, -31.0, "In the next room one bone rolls on stone, slower and slower") for i in (1, 2)},
    "grave_scrape": (grave_scrape, 1.2, -25.0, "A weapon is drawn off the stone it has lain on"),
    **{f"bones_gather_{i}": (bones_gather, 1.05, -23.0, "A heap of bones pulls itself together, quicker and quicker, and three long ones click home") for i in (1, 2, 3)},
    **{f"bones_settle_{i}": (bones_settle, 1.6, -22.0, "What held the bones lets go: knees, frame, and the skull last") for i in (1, 2, 3)},
    **{f"prop_wedge_{i}": (prop_wedge, 0.75, -19.0, "A blow knocks the wedge out from under a pit prop") for i in (1, 2)},
    "props_give": (props_give, 3.0, -21.0, "Props under load for three seconds: ticks, a groan that rises, cracks; it ends open"),
    "grit_runs": (grit_runs, 3.0, -27.0, "Sand and pebbles run out of a roof, more and more, nothing low in it"),
    "room_fills": (room_fills, 13.8, -22.0, "Gulps under the floor, then a room fills, thin to broad, and laps"),
    "room_drains": (room_drains, 7.8, -23.0, "A room runs empty, the last of it in gulps"),
    **{f"captive_far_{i}": (partial(captive_far, name=f"captive_far_{i}"), 2.3, -29.0, "Somebody calls without a word, behind a wall and round a corner") for i in (1, 2, 3, 4)},
    **{f"captive_near_{i}": (partial(captive_near, name=f"captive_near_{i}"), 1.9, -23.0, "The same throat in the same cell, close by, no word") for i in (1, 2, 3, 4)},
    **{f"chain_tugs_{i}": (chain_tugs, 1.0, -30.0, "Somebody tries his chain and lets it be") for i in (1, 2)},
    "cage_breaks": (cage_breaks, 2.1, -14.0, "Two blows on iron bars, the hinge tears, the cage's door goes over on stone"),
    **{f"rope_taut_{i}": (rope_taut, 2.4, -32.0, "A rope with a gate's weight on it creaks along the wall, iron ticks where it ends") for i in (1, 2)},
    "rope_cut": (rope_cut, 0.75, -20.0, "A thick rope is cut, strand by strand and then at once, and whips along the wall"),
    "gate_drops": (gate_drops, 2.2, -13.0, "A catch lets go, chains run, a gate of iron and oak comes down on its sill"),
    **{f"winch_pull_{i}": (winch_pull, 1.05, -23.0, "One heave at a winch: four teeth go by the pawl") for i in (1, 2, 3)},
    "gate_rises": (gate_rises, 5.3, -25.0, "A gate goes up in its grooves, slow, a loop"),
    "gate_holds": (gate_holds, 0.9, -20.0, "The pawl falls in and the gate hangs"),
}


def make(name: str) -> np.ndarray:
    fn, s, loud, _ = CUES[name]
    if name in LOOPS:
        rng = k.rng(name, "moment")
        return k.level(np.mean(k.loop(lambda n: g.sos_filter(fn(n, rng)[0], 28, None, order=2), s), axis=1), loud, -6.0)
    x, release = fn(int(round(s * SR)), k.rng(name, "moment"))
    x = fade(g.sos_filter(x, 28, None, order=2), 0.0015, release)
    y = k.level(np.mean(k.stereo(x), axis=1), loud, -4.6)        # mono is written 3 dB higher (au_kit.write)
    return y


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--sheet")
    ap.add_argument("--title", default="Moments of the dungeon kinds: catacomb, crypt, ruin hideout, warren, beast nest, sewer")
    a = ap.parse_args()
    total, rows, sheet = 0, [], []
    for name, (_, s, _, what) in CUES.items():
        rows.append({"name": name, "kind": "loop" if name in LOOPS else "sfx", "seconds": s, "prompt": what + ", no music", "category": "dungeon", "ext": "ogg", **({"long_because": "a loop that must not tire" if name in LOOPS else "as long as the basin or the room takes to fill (moments.json)"} if s > 10 else {}),
                     "generator": "tools/audio_synth/moment_sounds.py"})
        if a.only and name not in a.only:
            continue
        x = make(name)
        total += k.write(x, ROOT / "game/audio/sfx" / f"{name}.ogg", 4.0, mono=True)
        m = k.measure(x)
        print(f"{name:16s} {m['s']:5.2f} s {m['lufs']:6.1f} LUFS peak {m['peak_db']:5.1f} centre {m['bands']['centre_hz']} Hz")
        sheet += [{"x": x, "say": f"{name}, {what}", "gap": 1.2}]
    k.manifest(ROOT / "game/audio/moment_sounds.json", "What happens in a dungeon kind's own room (moments.json); made by tools/audio_synth/moment_sounds.py, mono, heard to 34 m.", rows)
    if a.sheet and a.only:
        print(k.sheet(sheet, a.sheet, a.title, "Each sound alone, in the order of the table."))
    elif a.sheet:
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
