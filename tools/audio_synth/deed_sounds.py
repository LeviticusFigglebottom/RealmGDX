#!/usr/bin/env python3
"""The sounds of deeds: what a hand, an axe, a horse or a great body does in the open and under ground.

    python tools/audio_synth/deed_sounds.py [--only name ...] [--sheet PATH]     files, manifest, listening sheet

Asked for by the lead (docs/cloud/INBOX_AU.md, 23 December). Beside each maker stands the event it models: what touches
what, in which order, and why it sounds as long as it does. Mono, for the world, at their true pitch and loudness (1.0, 0 dB).

Two are played at a pitch the game works out, so that they end when the thing ends:
  tree_goes    made GOES_S long; the fall of a tree takes about 1.1 * sqrt(height) s, so pitch = GOES_S / that. A taller
               tree is then heard lower and slower, as it is.
  tree_crash   sqrt(10 / height): 1.41 for one of 5 m, 0.71 for one of 20 m; its second landing falls on the tree's own then.
"""
from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import animal_voices as av  # noqa: E402
import au_kit as k  # noqa: E402
import generate_sfx_pack as g  # noqa: E402
import moment_sounds as ms  # noqa: E402
import people_sounds as ps  # noqa: E402
from moment_sounds import BEAM, breath, crack, cut_to, fade, grit, groan, modes, put, ramp, stone  # noqa: E402

SR = k.SR
ROOT = Path(__file__).resolve().parents[2]
GOES_S = 3.6

# A standing bole is green and thick: its modes lie lower than a dry beam's and die sooner (the sap takes them).
BOLE = [(71, 0.055, 1.0), (128, 0.045, 0.9), (214, 0.032, 0.7), (365, 0.021, 0.5), (610, 0.013, 0.3), (1080, 0.008, 0.18)]
IRON = [(640, 0.07, 0.8), (1175, 0.055, 1.0), (1930, 0.04, 0.6), (3120, 0.022, 0.4), (4700, 0.012, 0.2)]


def tone(n: int, rows, rng, scale: float = 1.0, long: float = 1.0) -> np.ndarray:
    x = modes(n, [(f * scale, d * long, a) for f, d, a in rows], rng)
    return x / max(1e-9, float(np.max(np.abs(x))))


def leaves(n: int, rng, env: np.ndarray) -> np.ndarray:
    """A crown moving: many small dry strokes, no steady hiss; `env` 0..1 along the time."""
    return (grit(n, rng, 1900, 8200, 2600, 0.4) + 0.5 * grit(n, rng, 500, 2600, 700, 0.3)) / 0.15 * env


# ------------------------------------------------------------------ trees (claude/prod-weapons-trees)

def axe_tree(n, rng):
    """An axe goes into green standing wood: the edge parts wet fibre (a short dull bite, no splinter's crack), the whole
    bole answers low and stops at once, the crown shivers a moment later (the blow has to climb to it), one chip falls."""
    x = np.zeros(n)
    put(x, ps.burst(0.05, 700, 5200, 0.008, rng), 0.0, 0.55)
    put(x, ps.thud(120, 62, 0.13, rng, 1.6, 0.2), 0.0, 0.7)
    put(x, tone(int(0.35 * SR), BOLE, rng, rng.uniform(0.94, 1.06)), 0.001, 0.85)
    put(x, tone(int(0.2 * SR), BOLE, rng, rng.uniform(2.3, 2.7), 0.6), 0.001, 0.6)              # the slab between the cut and the bark
    put(x, ps.modes(0.2, [430, 790, 1340, 2150], [0.026, 0.02, 0.012, 0.007], rng, drift=0.06), 0.001, 0.6)
    put(x, ps.modes(0.2, [1720, 2950], [0.03, 0.018], rng), 0.001, 0.07)                    # the head's steel, choked by the wood
    put(x, leaves(int(0.36 * SR), rng, ramp(int(0.36 * SR), (0, 0), (0.25, 1), (1, 0))), 0.07, 0.035)
    put(x, ps.modes(0.05, [rng.uniform(1100, 1700), 2700], [0.007, 0.004], rng), rng.uniform(0.27, 0.36), 0.13)
    return x, 0.08


def tree_creaks(n, rng):
    """Two thirds cut through, the bole leans on what is left of it: fibres slip over each other, slowly and unevenly, one
    gives with a tick, and it stands again. The warning before the last blow."""
    f = rng.uniform(9, 13)
    x = groan((n + 0.5) / SR, [(0, f), (0.4, f * 2.3), (0.7, f * 1.5), (1, f * 0.7)], BOLE, rng, 0.5)[:n] * ramp(n, (0, 0), (0.12, 0.7), (0.55, 1), (1, 0))
    for at in np.sort(rng.uniform(0.25, 0.8, 3)):
        put(x, crack(0.15, rng), float(at) * n / SR, rng.uniform(0.18, 0.4))
    return x + leaves(n, rng, ramp(n, (0, 0), (0.6, 1), (1, 0))) * 0.03, 0.18


def tree_goes(n, rng):
    """From the last blow to the ground: the hinge of standing wood cracks; the bole leans, and as it leans faster the
    fibres tear faster (slips from 8 to 95 a second) and louder; in the last third the crown goes through the air, a rush
    that climbs with its speed. It ends at its loudest: the landing is a sound of its own and comes on that beat."""
    x = np.zeros(n)
    s = n / SR
    put(x, crack(0.9, rng), 0.0, 0.85)
    put(x, crack(0.5, rng), 0.21, 0.5)
    m = int(s * 0.9 * SR)
    tear = groan((m + 0.5) / SR, [(0, 8), (0.35, 14), (0.65, 34), (1, 95)], [(f * 0.9, d * 1.3, a) for f, d, a in BOLE], rng, 0.42)[:m]
    put(x, tear * ramp(m, (0, 0.2), (0.4, 0.6), (0.85, 1), (1, 0.75)), 0.08 * s, 0.75)
    for i in range(16):                                                # single fibres, closer and closer
        u = 1 - (1 - i / 16) ** 1.9
        put(x, crack(rng.uniform(0.1, 0.55), rng), (0.2 + 0.68 * u) * s + rng.uniform(-0.03, 0.03), 0.12 + 0.35 * u * rng.uniform(0.5, 1.0))
    air = np.zeros(n)                                                  # the crown: the faster the higher
    for lo, hi, a, b in ((90, 420, 0.42, 0.8), (380, 1500, 0.55, 1.0), (1400, 5200, 0.7, 1.0)):
        air += breath(n, rng, lo, hi) * ramp(n, (0, 0), (a, 0), (b * 0.985, 1), (1, 1)) ** 2.2
    return x + 0.95 * air + leaves(n, rng, ramp(n, (0, 0), (0.55, 0.05), (1, 1)) ** 2) * 0.10, 0.05


def tree_crash(n, rng):
    """It comes down: the boughs strike first and break (a rush of cracks inside a fifth of a second), then the bole, whose
    weight is the lowest sound of the deed; it jumps once on its boughs and lies down again a quarter of a second later; twigs and
    leaves settle after it."""
    x = np.zeros(n)
    t = np.arange(n) / SR
    for _ in range(24):
        put(x, crack(rng.uniform(0.05, 0.6), rng), 0.22 * rng.uniform() ** 1.2, rng.uniform(0.12, 0.42))
    boom = np.sin(2 * math.pi * np.cumsum(33 + 46 * np.exp(-t / 0.07)) / SR) * np.exp(-t / 0.24) * (1 - np.exp(-t / 0.004))
    b = int(0.03 * SR)
    x[b:] += 1.25 * boom[:n - b]
    put(x, tone(int(0.5 * SR), BOLE, rng, 0.8, 1.6), 0.03, 0.8)
    earth = g.sos_filter(g.colored_noise(n, "brown", rng), 50, 900, order=2)
    x += 0.5 * earth / np.max(np.abs(earth)) * np.exp(-t / 0.2) * (1 - np.exp(-t / 0.02))
    at = 0.31                                                          # the second landing, 0.28 s after the first at 10 m
    put(x, boom[: int(0.5 * SR)], at, 0.42)
    put(x, tone(int(0.4 * SR), BOLE, rng, 0.9, 1.2), at, 0.4)
    for _ in range(26):
        v = rng.uniform() ** 1.5
        put(x, crack(rng.uniform(0.02, 0.3), rng), at + 1.3 * v, 0.2 * (1 - 0.8 * v) * rng.uniform(0.3, 1))
    env = np.interp(t, [0, 0.05, 0.2, 0.3, 0.37, 0.9, n / SR], [0, 1, 0.55, 0.4, 0.65, 0.25, 0])
    return x + leaves(n, rng, env) * 0.16, 0.5


def tree_trim(n, rng):
    """A length is taken off a lying trunk: four strokes in a working rhythm, each a little deeper into the cut and so
    duller, on the last the wood parts and the length drops a hand's breadth and rolls once. Told short: in the world's own
    time it took the better part of an hour."""
    x = np.zeros(n)
    t = 0.02
    for i in range(4):
        put(x, ps.burst(0.05, 800, 6200 - 700 * i, 0.007, rng), t, 0.5)
        put(x, tone(int(0.3 * SR), BOLE, rng, 1.45 - 0.08 * i, 1.1), t, 0.6 + 0.08 * i)
        put(x, ps.thud(135, 72, 0.11, rng, 1.5, 0.25), t, 0.6)
        put(x, ps.modes(0.2, [520 - 25 * i, 930, 1560, 2500], [0.026, 0.018, 0.011, 0.006], rng, drift=0.05), t, 0.55)
        put(x, ps.grains(0.2, 6, 1100, 4200, 0.005, rng, 1.6), t + 0.05, 0.12)
        t += 0.47 * rng.uniform(0.95, 1.05)
    t -= 0.34
    put(x, crack(0.5, rng), t, 0.55)
    put(x, tone(int(0.45 * SR), BOLE, rng, 1.0, 1.5), t + 0.15, 0.75)
    put(x, ps.thud(92, 46, 0.2, rng, 1.5, 0.3), t + 0.15, 0.7)
    roll = groan(0.42, [(0, 21), (1, 9)], BOLE, rng, 0.4) * ramp(int(0.42 * SR), (0, 0.6), (1, 0))
    put(x, roll, t + 0.3, 0.3)
    return x, 0.14


# ------------------------------------------------------------------ the horse (claude/prod-weapons-horse)

def bite_hide(n, rng):
    """A wolf's jaw on a horse's flank: teeth meet through hair and hide (a snap with a soft body under it), the hide is
    pulled and slides out from between them. No splash: hide is thick."""
    x = np.zeros(n)
    put(x, ps.modes(0.05, [rng.uniform(1300, 1600), 2700, 4100], [0.006, 0.004, 0.003], rng), 0.012, 0.5)
    put(x, ps.thud(150, 70, 0.12, rng, 1.6, 0.35), 0.008, 0.8)
    put(x, ps.burst(0.08, 350, 2600, 0.016, rng, 0.002), 0.008, 0.6)
    tug = ps.stick_slip(0.17, [(0, 120), (1, 55)], [330, 720], [0.005], rng) * 0.35 + 0.5 * ps.swell(0.17, 500, 3000, 0.4, rng, "pink")
    put(x, tug, 0.09, 0.45)
    return x, 0.05


def squeal(rng, dur, f0, f1, end, rough=0.3) -> np.ndarray:
    """A horse's squeal: the folds pressed hard, so the harmonics carry high; the mouth half shut, the tone flutters."""
    return av.call(dur, [(0, f0), (0.16, f1), (0.6, f1 * 0.88), (1, end)],
                   [(0, [(1100, 560, 0.8), (2300, 760, 0.7), (3700, 1000, 0.25)]), (0.25, [(1450, 640, 1.0), (2700, 820, 0.8), (4000, 1100, 0.35)]),
                    (1, [(900, 520, 1.0), (2000, 700, 0.4), (3500, 900, 0.1)])],
                   [(0, 0), (0.1, 1.0), (0.6, 0.8), (1, 0)], rng, tilt=4.0, breath=0.26, shake_hz=rng.uniform(12, 16), shake=0.05, shake_amp=0.25,
                   rough_hz=rng.uniform(75, 95), rough=rough, jitter=0.02)


def horse_bitten(n, rng):
    """Bitten, she squeals short and high and blows: a cry that is over before the next stride."""
    x = np.zeros(n)
    put(x, squeal(rng, rng.uniform(0.4, 0.48), 700, rng.uniform(1250, 1450), 640), 0.02, 1.0)
    put(x, g._nostril_flutter(0.3, 240, 2800, 33, 0.55, rng, attack=0.05, release=0.7), 0.42, 0.42)
    return x, 0.1


def horse_throws(n, rng):
    """She throws him off and is away at once: a grunt as she bunches, the scream as she flings herself round, girth and
    saddle leather wrenched, bit and buckle. No hoof is in it (her feet are the gait's own, HorseVoice) and no fall: he
    strikes the ground at a time of his own (rider_thrown)."""
    x = np.zeros(n)
    put(x, av._grunt(rng, 92, 0.24, 0.6), 0.0, 0.6)
    put(x, squeal(rng, 0.82, 620, 1300, 470, 0.42), 0.1, 1.0)
    put(x, ps.stick_slip(0.42, [(0, 45), (0.5, 120), (1, 60)], [420, 860, 1430], [0.006], rng), 0.12, 0.3)
    for f in (0.16, 0.25, 0.4):
        put(x, ps.modes(0.12, [rng.uniform(2300, 3100), rng.uniform(3900, 5200)], [0.03, 0.015], rng), f, 0.08)
    return x, 0.1


def rider_thrown(n, rng):
    """A man with his gear comes off a horse's height onto earth: hip and shoulder nearly together, the breath driven out
    of him, buckle and scabbard after, and he slides a hand's breadth."""
    x = np.zeros(n)
    for at, a in ((0.0, 1.0), (0.075, 0.8)):
        put(x, ps.thud(88, 38, 0.26, rng, 1.8, 0.3), at, a)
        put(x, ps.burst(0.16, 160, 1500, 0.035, rng, 0.003, "pink"), at, 0.5 * a)
    put(x, av._grunt(rng, 128, 0.17, 0.35), 0.06, 0.4)
    put(x, ps.swell(0.34, 600, 3600, 0.2, rng, "pink"), 0.12, 0.28)
    for _ in range(5):
        put(x, ps.modes(0.1, [rng.uniform(1500, 3200), rng.uniform(3500, 5600)], [0.02, 0.01], rng), rng.uniform(0.03, 0.3), rng.uniform(0.05, 0.14))
    return x, 0.12


def horse_bolts(n, rng):
    """She runs from it: three hard breaths, one a stride and each shorter than the last, and a frightened cry over the
    first. Her hooves are the gait's own (HorseVoice), they are not in here."""
    x = np.zeros(n)
    put(x, squeal(rng, 0.5, 560, 980, 520, 0.2), 0.05, 0.55)
    for i, at in enumerate((0.0, 0.46, 0.88)):
        put(x, g._nostril_flutter(0.32 - 0.05 * i, 260, 3000, 30 + 3 * i, 0.4, rng, attack=0.05, release=0.75), at, 0.85 - 0.12 * i)
        put(x, av._grunt(rng, 84 + 6 * i, 0.16, 0.5), at + 0.02, 0.28)
    return x, 0.12


# ------------------------------------------------------------------ the shove, the blow into the earth (motion, weapons)

def shove_board(n, rng):
    """A shield's face driven flat against a man: planks bend and boom, the boss and rim tick, his clothes and breath give
    under it. Broad and dull: a push has no edge."""
    x = np.zeros(n)
    put(x, ps.lowpass(ps.struck("shield", "blunt", rng), 2600), 0.0, 0.9)
    put(x, ps.thud(84, 40, 0.24, rng, 1.8, 0.2), 0.004, 0.8)
    put(x, ps.swell(0.26, 500, 2800, 0.2, rng, "pink"), 0.015, 0.35)
    put(x, ps.modes(0.12, [rng.uniform(1300, 1600), 2500], [0.025, 0.014], rng), 0.002, 0.12)
    return x, 0.08


def shove_hands(n, rng):
    """No shield: a shoulder and two palms on cloth and leather. Two soft blows a few hundredths apart, no ring at all."""
    x = np.zeros(n)
    for at, a in ((0.0, 1.0), (rng.uniform(0.025, 0.045), 0.7)):
        put(x, ps.thud(104, 50, 0.18, rng, 1.5, 0.2), at, a)
        put(x, ps.burst(0.12, 240, 1900, 0.026, rng, 0.003), at, 0.5 * a)
    put(x, ps.swell(0.24, 700, 3600, 0.25, rng, "pink"), 0.02, 0.24)
    return x, 0.06


def earth_bites(n, rng):
    """A long haft's head goes into the ground and stops there: turf parts, the earth takes the weight in a tenth of a second,
    and the haft, held at one end only, shakes itself still (62 Hz and its overtones)."""
    x = np.zeros(n)
    put(x, ps.lowpass(ps.struck("earth", "edge", rng), 5200), 0.0, 0.95)
    put(x, ps.swell(0.09, 900, 5200, 0.2, rng), 0.0, 0.35)
    m = int(0.36 * SR)
    t = np.arange(m) / SR
    f = 62 * rng.uniform(0.92, 1.1)
    hum = sum(a * np.sin(2 * math.pi * f * r * t) for r, a in ((1, 1.0), (2.76, 0.6), (5.4, 0.3))) * np.exp(-t / 0.075) * (1 - np.exp(-t / 0.004))
    put(x, hum, 0.01, 0.34)
    return x, 0.08


def earth_lets_go(n, rng):
    """He draws it out: the earth holds, grates along the steel while it gives, lets go with a small dull pop where the air
    comes back, and clods drop off the blade."""
    x = np.zeros(n)
    m = int(0.27 * SR)
    drag = groan((m + 0.5) / SR, [(0, 45), (0.7, 130), (1, 170)], [(210, 0.012, 1.0), (420, 0.008, 0.7), (880, 0.005, 0.5)], rng, 0.6)[:m]
    put(x, (0.55 * drag + 1.6 * grit(m, rng, 600, 4600, 1500)) * ramp(m, (0, 0.05), (0.75, 1), (1, 0.5)), 0.0, 0.85)
    put(x, g.minnaert_bubble(rng.uniform(150, 190), 0.07), 0.262, 0.5)
    put(x, ps.thud(120, 74, 0.08, rng, 1.3, 0.2), 0.262, 0.35)
    put(x, ps.modes(0.3, [1580, 2890, 4300], [0.07, 0.05, 0.03], rng), 0.275, 0.07)          # free, the steel rings a little
    for _ in range(9):
        put(x, stone(rng.uniform(0.012, 0.04), rng), 0.33 + 0.24 * rng.uniform(), rng.uniform(0.06, 0.2))
    return x, 0.08


# ------------------------------------------------------------------ a great body comes down (creatures)

def beast_falls(n, rng):
    """Five tonnes and more on earth, from a standing height: the ground is struck once and rings low (31 Hz after a
    glide), the bulk spreads and slaps, breath is pressed out through a throat no longer held, a limb follows, dirt rains
    back. Played on the beat at which the figure's own clip strikes the ground."""
    x = np.zeros(n)
    t = np.arange(n) / SR
    boom = np.sin(2 * math.pi * np.cumsum(31 + 58 * np.exp(-t / 0.06)) / SR) * np.exp(-t / 0.34) * (1 - np.exp(-t / 0.004))
    x += 1.3 * boom
    put(x, ps.thud(72, 34, 0.4, rng, 2.0, 0.35), 0.0, 0.8)
    bulk = g.sos_filter(g.colored_noise(n, "brown", rng), 60, 1300, order=2)
    x += 0.7 * bulk / np.max(np.abs(bulk)) * np.exp(-t / 0.16) * (1 - np.exp(-t / 0.012))
    m = int(0.9 * SR)
    put(x, 0.5 * av.call(0.9, [(0, 74), (0.3, 58), (1, 41)], [(0, [(240, 180, 1.0), (620, 300, 0.5), (1300, 600, 0.12)])], [(0, 0), (0.12, 1), (0.5, 0.5), (1, 0)],
                         rng, tilt=5.0, breath=0.65, rough_hz=23, rough=0.7, jitter=0.06)[:m], 0.12, 0.55)
    at = rng.uniform(0.42, 0.55)
    put(x, ps.thud(94, 42, 0.26, rng, 1.6, 0.35), at, 0.45)
    ms.roll(x, 0.15, 1.3, 26, (0.012, 0.09), 0.2, rng)
    return x + 0.6 * grit(n, rng, 500, 3800, 900) * np.interp(t, [0, 0.06, 0.5, n / SR], [0, 1, 0.3, 0]), 0.45


def beast_drops(n, rng):
    """A bear, an ox, a horse's weight: haunch, then shoulder, then the head; no boom, the ground hardly notices."""
    x = np.zeros(n)
    at = 0.0
    for f, a in ((98, 0.8), (80, 1.0), (128, 0.45)):
        put(x, ps.thud(f, f * 0.44, 0.24, rng, 1.7, 0.3), at, a)
        put(x, ps.burst(0.18, 140, 1400, 0.04, rng, 0.005, "pink"), at, 0.45 * a)
        at += rng.uniform(0.12, 0.2)
    put(x, av._grunt(rng, 70, 0.3, 0.5), 0.1, 0.22)
    put(x, ps.swell(0.4, 500, 2800, 0.2, rng, "pink"), 0.1, 0.18)
    return x, 0.15


# ------------------------------------------------------------------ a lord's hall (claude/cloud-db-fall)

def roof_grit(n, rng):
    """The roof over him lets go of its dust before it lets go of its stones: sand and gravel run out of the joints and patter
    on the flagstones, and now and then a pebble ticks and hops. No weight in it, nothing under 500 Hz: that is what the fall
    has. A loop; the game makes it louder as the fall comes nearer."""
    x = grit(n, rng, 1500, 7800, 1500, 0.3) + 0.9 * grit(n, rng, 700, 2900, 320, 0.05)
    t = np.arange(n) / SR
    x *= 1.0 + 0.22 * np.sin(2 * math.pi * 1.7 * t + 1.0) + 0.16 * np.sin(2 * math.pi * 2.9 * t)      # it runs by gushes
    for at in np.arange(0.05, n / SR - 0.4, 0.21):
        at = at + rng.uniform(0, 0.13)
        size = rng.uniform(0.010, 0.022)
        a = rng.uniform(0.1, 0.3)
        for hop in range(3):                                           # ticks, hops, hops lower
            put(x, stone(size, rng), at, a * 0.55 ** hop)
            at += 0.075 * 0.62 ** hop
    return x, 0.0


def pillar_cracks(n, rng):
    """A stone fist goes into a stone pillar a metre thick: the knock is dull and short, the split runs up it in a fifth of a
    second (dry tears, closer and closer, higher and higher as the wedge thins), chips drop off at its foot. It stands."""
    x = np.zeros(n)
    put(x, stone(0.7, rng, 0.5), 0.0, 0.9)
    put(x, ps.thud(105, 58, 0.16, rng, 1.6, 0.25), 0.0, 0.6)
    at = 0.012
    for i in range(15):
        u = i / 14
        put(x, ps.burst(0.03, 500 + 1300 * u, 3600 + 5200 * u, 0.0035, rng, 0.0003), at, (1.0 - 0.55 * u) * rng.uniform(0.6, 1.0))
        put(x, stone(0.2 - 0.13 * u, rng), at, 0.32 * (1 - 0.6 * u))
        at += 0.021 * (1 - 0.72 * u) * rng.uniform(0.7, 1.3)
    ms.roll(x, 0.24, 0.6, 14, (0.012, 0.07), 0.3, rng)
    return x + 0.35 * grit(n, rng, 1200, 6500, 700) * ramp(n, (0, 0), (0.1, 1), (0.5, 0.5), (1, 0)), 0.15


def pillar_goes(n, rng):
    """The split pillar gives: it bursts at the middle with one hard crack, its drums grind off each other and strike the floor,
    three of them, each half a tonne, and lie. Over in a second and a third: the grit over it must be heard again before the
    roof comes."""
    x = np.zeros(n)
    t = np.arange(n) / SR
    for i in range(5):
        put(x, ps.burst(0.05, 420, 6800, 0.006, rng, 0.0003), 0.008 * i * rng.uniform(0.7, 1.3), 1.0 - 0.13 * i)
    put(x, stone(0.6, rng, 0.4), 0.0, 0.9)
    slide = g.sos_filter(g.colored_noise(n, "brown", rng), 160, 1500, order=2)
    x += 0.4 * slide / np.max(np.abs(slide)) * np.interp(t, [0, 0.05, 0.25, 0.42], [0, 1, 0.7, 0])
    for at, size, a in ((0.26, 0.55, 0.8), (0.47, 0.75, 1.0), (0.74, 0.5, 0.6)):
        at += rng.uniform(-0.015, 0.015)
        put(x, stone(size, rng, 0.45), at, a)
        put(x, ps.thud(88, 44, 0.22, rng, 1.7, 0.3), at, 0.75 * a)
    ms.roll(x, 0.3, 0.85, 26, (0.03, 0.2), 0.38, rng)
    return x + 0.5 * grit(n, rng, 900, 6000, 1100) * np.interp(t, [0, 0.25, 0.6, n / SR], [0, 1, 0.45, 0]), 0.2


def blow_dead(n, rng):
    """A blow that does nothing: the weapon comes to a dead stop on what does not give, and skids off it. One short hard knock
    between 300 and 1200 Hz that dies in a fiftieth of a second, the steel chattering dry along it for a tenth, choked in his hand.
    No ring (a parry and a shield's iron ring), no hollow board (a shield), nothing soft and no weight behind it (a wound)."""
    x = np.zeros(n)
    put(x, ps.modes(0.09, [rng.uniform(300, 340), 512, 705, 1130], [0.016, 0.012, 0.008, 0.005], rng, amps=[1.0, 0.8, 0.5, 0.35]), 0.0, 1.0)
    put(x, ps.burst(0.04, 900, 5200, 0.004, rng, 0.0004), 0.0, 0.6)
    at, gap = 0.028, 0.017
    for i in range(6):                                                 # it skids: small dry knocks, closing up
        put(x, ps.burst(0.02, 1500, 5600, 0.0028, rng, 0.0004), at, 0.5 * 0.8 ** i)
        put(x, ps.modes(0.04, [rng.uniform(620, 760), 1480], [0.006, 0.004], rng), at, 0.3 * 0.8 ** i)
        at += gap * rng.uniform(0.8, 1.2)
        gap *= 0.88
    return x, 0.05


def beast_leaps(n, rng):
    """A great beast throws itself off its ledge: a deep breath's grunt as the haunches bunch, claws rake the stone, four together,
    and let go; the stone is pushed away under it with a low shove, scales of it run down after. No landing in it."""
    x = np.zeros(n)
    m = int(0.42 * SR)
    put(x, 0.5 * av.call(0.42, [(0, 48), (0.5, 66), (1, 52)], [(0, [(230, 170, 1.0), (560, 260, 0.5), (1200, 500, 0.14)])], [(0, 0), (0.2, 1), (0.6, 0.7), (1, 0)],
                         rng, tilt=5.0, breath=0.7, rough_hz=21, rough=0.6, jitter=0.05)[:m], 0.0, 0.6)
    for i in range(4):                                                 # each claw catches and lets go some 100 times a second, faster and faster
        s = rng.uniform(0.2, 0.27)
        rake = ps.stick_slip(s, [(0, 70), (1, 190)], [640, 1270, 2350, 3900], [0.008, 0.006, 0.004, 0.003], rng)
        put(x, rake, 0.17 + 0.022 * i, 0.42)
    put(x, ps.burst(0.3, 1700, 7400, 0.09, rng, 0.05), 0.2, 0.22)
    put(x, ps.thud(70, 38, 0.3, rng, 1.8, 0.3), 0.36, 1.0)
    put(x, ps.swell(0.5, 90, 700, 0.35, rng, "pink"), 0.36, 0.4)
    ms.roll(x, 0.44, 0.6, 16, (0.012, 0.06), 0.24, rng)
    return x, 0.2


def wings_great(n, rng):
    """One beat of a wing ten metres long: the skin fills with a clap as the stroke turns, the air is driven down under it, a rush
    that swells and sinks inside half a second with nothing sharp in it, and the fold creaks as it is drawn up again."""
    x = np.zeros(n)
    put(x, ps.swell(0.62, 45, 330, 0.42, rng, "brown"), 0.02, 1.0)
    put(x, ps.swell(0.55, 240, 1500, 0.4, rng, "pink"), 0.03, 0.6)
    put(x, ps.thud(92, 55, 0.12, rng, 1.6, 0.5), 0.07, 0.55)               # the clap of the skin, slack no more
    put(x, ps.burst(0.12, 260, 2300, 0.022, rng, 0.004, "pink"), 0.07, 0.5)
    put(x, ps.swell(0.34, 500, 2600, 0.5, rng, "pink"), 0.56, 0.22)          # drawn up, half folded
    put(x, ps.stick_slip(0.22, [(0, 34), (1, 58)], [310, 720, 1250], [0.012, 0.008, 0.005], rng), 0.58, 0.12)
    return x, 0.15


# ------------------------------------------------------------------ puzzle pieces with a sound of their own (puzzle_hands.json)

def hand_tilt(n, rng):
    """The scale: a weight touches the pan, chains take it link by link, the beam goes over on its knife edge with one
    creak and knocks against its stop."""
    x = np.zeros(n)
    put(x, ps.modes(0.5, [610, 1290, 2140, 3300], [0.11, 0.08, 0.05, 0.025], rng), 0.0, 0.42)
    put(x, stone(0.09, rng), 0.0, 0.4)
    for i in range(7):
        put(x, ps.modes(0.06, [rng.uniform(1900, 2600), rng.uniform(3600, 5000)], [0.010, 0.006], rng), 0.05 + 0.045 * i + rng.uniform(0, 0.02), rng.uniform(0.1, 0.22))
    m = int(0.34 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 24), (0.6, 60), (1, 38)], [(f * 1.5, d * 0.8, a) for f, d, a in BEAM], rng, 0.4)[:m] * ramp(m, (0, 0), (0.4, 1), (1, 0.4)), 0.26, 0.3)
    put(x, cut_to(ps.lowpass(ps.struck("wood", "blunt", rng), 1800), int(0.3 * SR)), 0.6, 0.8)
    return x, 0.1


def hand_wheel(n, rng):
    """An iron wheel on a screw: rust gives with a squeal, five teeth of a pawl go by, slower at the end, and it seats."""
    x = np.zeros(n)
    m = int(0.74 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 70), (0.3, 165), (0.8, 120), (1, 60)], IRON, rng, 0.35)[:m] * ramp(m, (0, 0), (0.1, 1), (0.6, 0.55), (1, 0.1)), 0.0, 0.26)
    for i, at in enumerate((0.09, 0.21, 0.34, 0.49, 0.67)):
        put(x, ps.modes(0.12, [470 + 12 * i, 1080, 2230, 3700], [0.022, 0.016, 0.010, 0.006], rng), at, 0.6)
        put(x, ps.thud(170, 100, 0.06, rng, 1.4, 0.1), at, 0.3)
    put(x, ps.modes(0.2, [330, 720, 1510], [0.04, 0.03, 0.015], rng), 0.79, 0.65)
    put(x, ps.thud(130, 70, 0.1, rng, 1.5, 0.2), 0.79, 0.5)
    return x, 0.1


def hand_lever(n, rng):
    """A long iron lever thrown over: the pivot grates, it falls the last hand's breadth of itself and strikes its rest; a
    rod runs in the wall behind."""
    x = np.zeros(n)
    m = int(0.24 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 40), (1, 115)], IRON, rng, 0.5)[:m] * ramp(m, (0, 0.1), (0.7, 1), (1, 0.3)), 0.0, 0.3)
    f = rng.uniform(265, 305)
    ring = ps.modes(0.6, [f, f * 1.9, f * 3.3, f * 5.1, f * 7.2], [0.12, 0.085, 0.05, 0.03, 0.015], rng)
    put(x, ring, 0.25, 0.7)
    put(x, ps.thud(118, 62, 0.16, rng, 1.6, 0.2), 0.25, 0.8)
    for i in range(4):
        put(x, stone(0.12, rng), 0.36 + 0.07 * i, 0.16 * (1 - 0.2 * i))
    return x, 0.12


def hand_key(n, rng):
    """A key comes off its nail: two scrapes of thin iron, the nail springs, the ring falls against the hand."""
    x = np.zeros(n)
    for at in (0.0, 0.08):
        put(x, ps.modes(0.15, [rng.uniform(1500, 1900), rng.uniform(2900, 3500), 5200], [0.03, 0.022, 0.01], rng), at, 0.35)
    put(x, ps.modes(0.4, [2380, 3910, 6100], [0.10, 0.06, 0.03], rng), 0.14, 0.55)
    for i in range(4):
        put(x, ps.modes(0.08, [rng.uniform(2100, 3300), rng.uniform(4200, 5800)], [0.018, 0.009], rng), 0.2 + 0.05 * i + rng.uniform(0, 0.015), 0.28 - 0.05 * i)
    return x, 0.08


def hand_peg(n, rng):
    """A thing is hung on a wooden peg, or lifted off it: it rubs along the peg, catches, and knocks the board behind, which
    is hollow."""
    x = np.zeros(n)
    m = int(0.15 * SR)
    put(x, groan((m + 0.5) / SR, [(0, 90), (1, 190)], [(f * 2.6, d * 0.5, a) for f, d, a in BEAM], rng, 0.4)[:m] * ramp(m, (0, 0.2), (1, 1)), 0.0, 0.3)
    put(x, ps.modes(0.2, [rng.uniform(370, 430), 910, 1620, 2700], [0.032, 0.02, 0.011, 0.006], rng), 0.15, 0.9)
    put(x, ps.thud(180, 110, 0.06, rng, 1.4, 0.1), 0.15, 0.45)
    return x, 0.06


def hand_pipe(n, rng):
    """A great organ pipe that speaks once: the wind chiffs at its lip, the tone stands in a tenth of a second and falls as
    the wind goes. Stopped, so its odd partials are strong. The game pitches it from 0.6 to 1.7, as it does the bell: made at
    294 Hz it stays between 176 and 500 Hz, its partials under 5 kHz."""
    t = np.arange(n) / SR
    f = 294 * (1 + 0.003 * np.sin(2 * math.pi * 4.6 * t)) * (1 - 0.012 * np.clip((t - 1.1) / 0.5, 0, 1) ** 2)
    p = 2 * math.pi * np.cumsum(f) / SR
    tone_ = sum(a * np.sin(i * p + 0.4 * i) * (1 - np.exp(-t / (0.035 + 0.05 / i))) for i, a in ((1, 1.0), (2, 0.22), (3, 0.42), (4, 0.1), (5, 0.18), (7, 0.08), (9, 0.04)))
    wind = breath(n, rng, 250, 2600)
    chiff = breath(n, rng, 700, 3800) * np.exp(-t / 0.035)
    return tone_ * ramp(n, (0, 1), (0.6, 0.9), (1, 0)) + 0.35 * wind * ramp(n, (0, 1), (0.7, 0.8), (1, 0.2)) + 0.9 * chiff, 0.3


def hand_glass(n, rng):
    """A drinking glass struck at the rim. Pitched as the bell is, 0.6 to 1.7: thin, its first tone at 1050 Hz, dying by
    itself inside a second."""
    x = ps.modes(n / SR, [1050, 2440, 4310, 6550], [0.34, 0.2, 0.1, 0.05], rng, [1.0, 0.5, 0.28, 0.12], 0.003)
    y = np.zeros(n)
    put(y, x, 0.0, 1.0)
    put(y, ps.modes(n / SR, [1053.5, 2447], [0.32, 0.18], rng, [0.4, 0.2], 0.0), 0.0, 0.4)                    # not quite round: it beats
    put(y, ps.burst(0.01, 2500, 9000, 0.0015, rng), 0.0, 0.18)
    return y, 0.2


def hand_needle(n, rng):
    """A hand on a dial climbs: seven small teeth of brass, closing up, and it stays."""
    x = np.zeros(n)
    t = 0.01
    for i in range(7):
        put(x, ps.modes(0.05, [1650 + 60 * i, 3300, 5200], [0.008, 0.005, 0.003], rng), t, 0.4 + 0.05 * i)
        t += 0.085 - 0.006 * i
    put(x, ps.modes(0.3, [980, 2240, 3700], [0.07, 0.04, 0.02], rng), t, 0.7)
    return x, 0.08


def hand_strain(n, rng):
    """A blow at an old bolt: the weapon rings short, the bolt jumps in its rusted staple, flakes run down."""
    x = np.zeros(n)
    f = rng.uniform(380, 450)
    put(x, ps.burst(0.03, 1200, 8000, 0.005, rng), 0.0, 0.6)
    put(x, ps.modes(0.5, [f, f * 2.3, f * 3.8, f * 5.9], [0.05, 0.06, 0.04, 0.02], rng), 0.0, 0.7)
    put(x, ps.thud(140, 66, 0.14, rng, 1.8, 0.2), 0.0, 0.8)
    for i in range(3):
        put(x, ps.modes(0.1, [f * 1.4, f * 3.1], [0.018, 0.01], rng), 0.07 + 0.055 * i, 0.3 - 0.08 * i)
    m = int(0.4 * SR)
    put(x, grit(m, rng, 1500, 7000, 500) * ramp(m, (0, 0.4), (0.2, 1), (1, 0)), 0.08, 0.5)
    return x, 0.1


# ------------------------------------------------------------------ ladders and ropes (motion's ClimbLine)

def rung(n, rng, iron: bool):
    """One hold: a palm closes on the rung, then the sole takes it a moment later and the ladder gives under him. Wood
    knocks and creaks in its pegs, iron is wet and dull with a short ring."""
    x = np.zeros(n)
    put(x, ps.burst(0.05, 500, 3200, 0.010, rng, 0.002), 0.0, 0.3)
    at = rng.uniform(0.07, 0.1)
    if iron:
        f = rng.uniform(410, 520)
        put(x, ps.modes(0.24, [f, f * 2.4, f * 4.1, f * 6.3], [0.045, 0.035, 0.02, 0.01], rng), at, 0.5)
        put(x, ps.burst(0.06, 1500, 7000, 0.012, rng, 0.001), at, 0.22)
        put(x, ps.bubbles(0.1, 3, 700, 1900, rng), at + 0.03, 0.10)
    else:
        put(x, ps.modes(0.2, [rng.uniform(200, 250), 480, 860, 1500], [0.03, 0.022, 0.013, 0.007], rng), at, 0.7)
        if rng.uniform() < 0.7:
            m = int(0.16 * SR)
            r = rng.uniform(40, 70)
            put(x, groan((m + 0.5) / SR, [(0, r), (1, r * 0.6)], [(f * 1.9, d * 0.6, a) for f, d, a in BEAM], rng, 0.5)[:m] * ramp(m, (0, 0), (0.3, 1), (1, 0)), at + 0.03, 0.22)
    put(x, ps.thud(130, 78, 0.09, rng, 1.3, 0.25), at, 0.5)
    return x, 0.05


def rung_wood(n, rng):
    return rung(n, rng, False)


def rung_iron(n, rng):
    return rung(n, rng, True)


def rope_grip(n, rng):
    """A hand closes on hemp and his weight comes on it: fibres creak, sleeve brushes."""
    x = np.zeros(n)
    put(x, ps.burst(0.07, 600, 3400, 0.016, rng, 0.004), 0.0, 0.5)
    m = int(0.24 * SR)
    r = rng.uniform(85, 130)
    put(x, groan((m + 0.5) / SR, [(0, r), (0.5, r * 1.5), (1, r * 0.8)], [(560, 0.008, 1), (1180, 0.005, 0.7), (2150, 0.003, 0.4)], rng, 0.45)[:m] * ramp(m, (0, 0), (0.3, 1), (1, 0)), 0.06, 0.4)
    return x, 0.05


def ladder_slides(n, rng):
    """Down it with his soles outside the rails: leather and palms on wood, a steady rub that flutters. A loop."""
    t = np.arange(n) / SR
    flut = np.interp(np.arange(n), np.arange(0, n + 1500, 1500), rng.uniform(0.6, 1.0, n // 1500 + 2))
    return (breath(n, rng, 260, 1300) + 0.45 * breath(n, rng, 1300, 5200)) * flut * (1 + 0.15 * np.sin(2 * math.pi * 9.7 * t)) + 0.3 * grit(n, rng, 900, 4200, 500), None


# ------------------------------------------------------------------ a bench and who sits on it (the Flagon's hall)

SEAT = [(118, 0.05, 1.0), (207, 0.042, 0.8), (331, 0.03, 0.55), (548, 0.02, 0.35), (890, 0.012, 0.2)]


def bench_takes(n, rng):
    """Somebody lets himself down on an oak bench: thighs in wool meet the plank (broad and soft, no knock), the plank bends
    and answers low, choked by the body that lies on it; then the pegged legs take the load and give one short creak."""
    x = np.zeros(n)
    put(x, ps.burst(0.12, 220, 1900, 0.028, rng, 0.008, "pink"), 0.0, 0.9)
    put(x, ps.thud(172, 118, 0.11, rng, 1.5, 0.2), 0.004, 0.45)
    put(x, tone(int(0.3 * SR), SEAT, rng, rng.uniform(1.0, 1.12), 0.7), 0.008, 0.6)
    s = rng.uniform(0.13, 0.19)
    m = int(s * SR)
    creak = groan((m + 0.5) / SR, [(0, rng.uniform(34, 46)), (1, 19)], BEAM, rng, 0.4)[:m]
    put(x, creak * ramp(m, (0, 0), (0.2, 1), (1, 0)), rng.uniform(0.1, 0.14), 0.3)
    put(x, ps.burst(0.12, 900, 4200, 0.04, rng, 0.02, "pink"), 0.16, 0.12)            # the cloth settles
    return x, 0.06


def bench_lets_go(n, rng):
    """He gets up: the joints creak back first, faster as the load leaves them, his clothes come off the wood with a rub, and
    the freed plank springs back and rings a little longer and higher than it did under him."""
    x = np.zeros(n)
    m = int(rng.uniform(0.15, 0.2) * SR)
    creak = groan((m + 0.5) / SR, [(0, 21), (1, rng.uniform(44, 58))], BEAM, rng, 0.4)[:m]
    put(x, creak * ramp(m, (0, 0), (0.5, 1), (1, 0)), 0.0, 0.32)
    put(x, ps.burst(0.2, 700, 4600, 0.06, rng, 0.05, "pink"), 0.06, 0.4)
    put(x, tone(int(0.3 * SR), SEAT, rng, rng.uniform(1.25, 1.4), 1.2), 0.2, 0.5)
    return x, 0.06


# ------------------------------------------------------------------ the lantern in the hand (claude/prod-light)

def lantern_lit(n, rng):
    """A small glass door on a tin hinge, one stroke of a flint, a wick that takes without a rush; the door shuts."""
    x = np.zeros(n)
    put(x, ps.modes(0.1, [1900, 3350, 5100], [0.02, 0.012, 0.006], rng), 0.0, 0.35)
    put(x, ps.burst(0.05, 2400, 11000, 0.009, rng), 0.09, 0.45)
    m = int(0.2 * SR)
    put(x, breath(m, rng, 180, 1100) * ramp(m, (0, 0), (0.25, 1), (1, 0)), 0.13, 0.9)
    put(x, ps.modes(0.14, [1760, 3120, 4800], [0.03, 0.018, 0.008], rng), 0.36, 0.6)
    put(x, ps.modes(0.05, [640, 1400], [0.010, 0.006], rng), 0.365, 0.3)
    return x, 0.05


def lantern_out(n, rng):
    """The door again, a breath, the wick's thread of a hiss."""
    x = np.zeros(n)
    put(x, ps.modes(0.1, [1900, 3350, 5100], [0.02, 0.012, 0.006], rng), 0.0, 0.4)
    m = int(0.17 * SR)
    put(x, breath(m, rng, 300, 2200) * ramp(m, (0, 0), (0.3, 1), (1, 0)), 0.1, 1.0)
    h = int(0.24 * SR)
    put(x, breath(h, rng, 3000, 9500) * ramp(h, (0, 0), (0.2, 0.5), (1, 0)), 0.22, 0.6)
    put(x, ps.modes(0.1, [1760, 3120], [0.02, 0.012], rng), 0.4, 0.35)
    return x, 0.05


# ------------------------------------------------------------------ the journal's card (claude/prod-interface-build, ui/hud/task_card.gd)
# One sheet of parchment over an oak board, four times: what is done to the sheet says what became of the task. No bell and no tune, so
# that none is taken for the music or for a thing in the world; short, and under the loudness of a voice.

OAK = [(212, 0.050, 1.0), (395, 0.034, 0.8), (640, 0.022, 0.5), (1130, 0.012, 0.28), (1890, 0.007, 0.15)]


def sheet(dur: float, rng, folds: int, env, stiff: float = 1.0) -> np.ndarray:
    """Parchment moving: its thin crackle, a few sharper folds, and the low flap of its whole face."""
    n = int(dur * SR)
    e = ramp(n, *env)
    x = (grit(n, rng, 1500, 7800, 1500, 0.5) + 0.7 * breath(n, rng, 380, 1500)) / 0.15 * e
    for t in np.sort(rng.uniform(0.06, 0.88, folds)):
        f = stiff * rng.uniform(1400, 2600)
        put(x, ps.modes(0.03, [f, f * 1.9, f * 3.1], [0.005, 0.003, 0.002], rng, drift=0.08), t * dur, 0.9 * float(e[int(t * n)]))
    return x / max(1e-9, float(np.max(np.abs(x))))


def oak(rng, scale: float = 1.0, soft: float = 0.0) -> np.ndarray:
    """A knuckle or a stamp on an oak board; `soft` 1: through a sheet, without its edge."""
    x = tone(int(0.3 * SR), OAK, rng, scale)
    put(x, ps.burst(0.02, 900, 5200, 0.003, rng), 0.0, 0.35 * (1.0 - soft))
    return g.sos_filter(x, None, 5200 - 3600 * soft, order=2)


def task_begun(n, rng):
    """A sheet is unfolded and laid down, and patted flat once."""
    x = np.zeros(n)
    put(x, sheet(0.46, rng, 5, [(0, 0.15), (0.3, 1), (0.7, 0.6), (1, 0)]), 0.0, 0.55)
    put(x, oak(rng, 1.0, 0.6), 0.5, 0.8)
    return x, 0.1


def task_moved(n, rng):
    """One leaf is turned, and a quill makes one short stroke."""
    x = np.zeros(n)
    put(x, sheet(0.25, rng, 2, [(0, 0.1), (0.55, 1), (1, 0)], 1.2), 0.0, 0.6)
    m = int(0.13 * SR)
    put(x, breath(m, rng, 2300, 6800) * ramp(m, (0, 0), (0.25, 1), (0.7, 0.55), (1, 0)) * (1 + 0.5 * np.sin(g.TWO_PI * 62 * np.arange(m) / SR)), 0.31, 1.1)
    return x, 0.06


def task_done(n, rng):
    """The sheet is folded once, and a wooden stamp comes down on it, twice: the second is higher and firm."""
    x = np.zeros(n)
    put(x, sheet(0.2, rng, 3, [(0, 0.3), (0.4, 1), (1, 0)]), 0.0, 0.42)
    put(x, oak(rng, 1.12, 0.35), 0.26, 0.6)
    put(x, oak(rng, 1.5, 0.1), 0.44, 1.0)
    return x, 0.1


def task_lost(n, rng):
    """The sheet is crushed in the hand, slowly, and let fall on the board: one low knock with no edge."""
    x = np.zeros(n)
    put(x, sheet(0.55, rng, 13, [(0, 0.2), (0.2, 0.8), (0.65, 1), (1, 0)], 0.7), 0.0, 0.6)
    put(x, oak(rng, 0.66, 1.0), 0.62, 0.75)
    return x, 0.12


def quill(x: np.ndarray, at: float, dur: float, rng, up: float = 1.0) -> None:
    """One stroke of a quill, `up` over 1: a lighter one."""
    m = int(dur * SR)
    put(x, breath(m, rng, 2300 * up, 6800 * up) * ramp(m, (0, 0), (0.2, 1), (0.7, 0.55), (1, 0)) * (1 + 0.5 * np.sin(g.TWO_PI * 62 * up * np.arange(m) / SR)), at, 1.1)


def aim_done(n, rng):
    """The line on the screen, with no card: what it asked is done. One stroke of the quill beside it, and a fingertip on the board."""
    x = np.zeros(n)
    quill(x, 0.0, 0.09, rng, 1.15)
    put(x, oak(rng, 1.5, 0.75), 0.17, 1.0)
    return x, 0.08


def aim_changed(n, rng):
    """The line asks another thing now: a fingertip on it, low, and it is struck through with two strokes. (The strokes alone went under in the rain.)"""
    x = np.zeros(n)
    put(x, oak(rng, 0.85, 0.8), 0.0, 1.0)
    quill(x, 0.13, 0.11, rng)
    quill(x, 0.29, 0.15, rng, 0.85)
    return x, 0.06


def several(base: str, count: int, row: tuple) -> dict:
    return {f"{base}_{i}": row for i in range(1, count + 1)}


LOOPS = {"ladder_slides", "roof_grit"}
# name: (maker, seconds, LUFS, category, what it is)
CUES = {
    **several("axe_tree", 3, (axe_tree, 0.5, -17.0, "matter", "An axe bites into the green wood of a standing tree")),
    **several("tree_creaks", 2, (tree_creaks, 1.1, -23.0, "matter", "A tree cut two thirds through leans and creaks")),
    "tree_goes": (tree_goes, GOES_S, -16.0, "matter", "The last fibres crack, the bole leans, tears and rushes down; ends with the landing"),
    **several("tree_crash", 2, (tree_crash, 2.6, -13.0, "matter", "Boughs break, a great bole strikes the ground, jumps once, twigs settle")),
    "tree_trim": (tree_trim, 2.3, -19.0, "matter", "Four strokes and a length of a lying trunk drops off and rolls once"),
    **several("bite_hide", 2, (bite_hide, 0.32, -19.0, "combat", "Teeth close on a horse's hide and are torn off it")),
    **several("horse_bitten", 2, (horse_bitten, 0.8, -17.0, "actor", "A bitten horse squeals short and blows")),
    "horse_throws": (horse_throws, 1.0, -15.0, "actor", "A horse bunches, screams and flings her rider off, saddle leather wrenched"),
    "rider_thrown": (rider_thrown, 0.6, -17.0, "actor", "A man in his gear is thrown on the ground and loses his breath"),
    "horse_bolts": (horse_bolts, 1.3, -18.0, "actor", "A frightened horse runs: three hard breaths and a cry"),
    **several("shove_board", 2, (shove_board, 0.45, -16.0, "combat", "A shield's face is driven against a man")),
    **several("shove_hands", 2, (shove_hands, 0.32, -19.0, "combat", "Shoulder and palms against a man")),
    **several("earth_bites", 2, (earth_bites, 0.55, -17.0, "combat", "A long weapon goes into the ground and sticks, the haft shakes")),
    **several("earth_lets_go", 2, (earth_lets_go, 0.62, -22.0, "combat", "It is drawn out of the ground, clods drop from it")),
    **several("beast_falls", 2, (beast_falls, 2.0, -12.0, "actor", "A great body strikes the ground and its breath leaves it")),
    **several("beast_drops", 2, (beast_drops, 0.8, -17.0, "actor", "A heavy beast goes down: haunch, shoulder, head")),
    **several("hand_tilt", 2, (hand_tilt, 0.95, -21.0, "dungeon", "A scale's pan takes a weight, chains run, the beam knocks on its stop")),
    **several("hand_wheel", 2, (hand_wheel, 1.0, -21.0, "dungeon", "An iron wheel is turned, five teeth of its pawl go by")),
    **several("hand_lever", 2, (hand_lever, 0.75, -19.0, "dungeon", "An iron lever is thrown over and strikes its rest")),
    "hand_key": (hand_key, 0.55, -25.0, "dungeon", "A key is taken from its nail"),
    **several("hand_peg", 2, (hand_peg, 0.35, -22.0, "dungeon", "A thing is hung on a wooden peg and knocks the board")),
    "hand_pipe": (hand_pipe, 1.6, -20.0, "dungeon", "One great organ pipe speaks, made to be pitched from 0.6 to 1.7"),
    "hand_glass": (hand_glass, 1.2, -24.0, "dungeon", "A drinking glass rings, made to be pitched from 0.6 to 1.7"),
    "hand_needle": (hand_needle, 0.8, -26.0, "dungeon", "A brass hand climbs seven teeth and stays"),
    **several("hand_strain", 2, (hand_strain, 0.6, -17.0, "dungeon", "A blow at an old bolt, rust runs down")),
    **several("rung_wood", 4, (rung_wood, 0.34, -26.0, "actor", "A hand and a sole on a wooden rung")),
    **several("rung_iron", 4, (rung_iron, 0.34, -26.0, "actor", "A hand and a sole on a wet iron rung")),
    **several("rope_grip", 3, (rope_grip, 0.34, -28.0, "actor", "A hand closes on a hemp rope and it takes his weight")),
    "ladder_slides": (ladder_slides, 3.3, -27.0, "actor", "Palms and soles slide down a ladder's rails, a loop"),
    **several("bench_takes", 3, (bench_takes, 0.42, -26.0, "actor", "Somebody sits down on an oak bench, the plank takes him and a joint creaks")),
    **several("bench_lets_go", 3, (bench_lets_go, 0.5, -28.0, "actor", "Somebody gets up from an oak bench, a joint creaks and the plank springs back")),
    "lantern_lit": (lantern_lit, 0.5, -28.0, "dungeon", "A lantern's glass door, a flint, a small wick takes"),
    "lantern_out": (lantern_out, 0.5, -30.0, "dungeon", "A lantern's door, a breath, the wick goes out"),
    "task_begun": (task_begun, 0.85, -26.0, "ui", "A sheet of parchment is unfolded and laid on an oak board"),
    "task_moved": (task_moved, 0.48, -27.0, "ui", "A leaf of parchment is turned, one stroke of a quill"),
    "task_done": (task_done, 0.8, -25.0, "ui", "A sheet is folded and stamped twice with wood"),
    "task_lost": (task_lost, 0.98, -26.0, "ui", "A sheet is crushed in the hand and let fall on the board"),
    "aim_done": (aim_done, 0.46, -32.0, "ui", "One stroke of a quill and a fingertip on an oak board"),
    "aim_changed": (aim_changed, 0.5, -32.0, "ui", "A fingertip on an oak board, then two strokes of a quill"),
    "roof_grit": (roof_grit, 4.1, -23.0, "dungeon", "Grit and dust run out of a roof that will fall, small stones tick on the flags, a loop"),
    **several("pillar_cracks", 2, (pillar_cracks, 1.0, -16.0, "dungeon", "A stone pillar is struck and splits from foot to head, chips drop")),
    "pillar_goes": (pillar_goes, 1.35, -14.0, "dungeon", "A split pillar bursts and its drums strike the floor"),
    **several("blow_dead", 3, (blow_dead, 0.24, -18.0, "combat", "A weapon stops dead on what does not give and skids off")),
    **several("beast_leaps", 2, (beast_leaps, 1.15, -15.0, "actor", "A great beast rakes the stone and throws itself off it")),
    **several("wings_great", 2, (wings_great, 0.95, -16.0, "actor", "One beat of a great leather wing")),
}


# Low cut in dB below 150 Hz. A blow's first measure had nine tenths of its energy under 120 Hz, which a small loudspeaker
# does not give at all: what tells wood from earth from a shield stands between 200 and 3000 Hz. Great falls keep theirs.
LEAN = {"axe_tree": 14, "tree_creaks": 5, "tree_goes": 3, "tree_crash": 5, "tree_trim": 12, "bite_hide": 12, "horse_throws": 6, "rider_thrown": 9, "shove_board": 10, "shove_hands": 11,
        "earth_bites": 7, "earth_lets_go": 5, "beast_falls": 4, "beast_drops": 8, "hand_tilt": 9, "hand_wheel": 5, "hand_lever": 9, "hand_strain": 11, "hand_peg": 6, "rung_wood": 6, "rung_iron": 6, "bench_takes": 13, "bench_lets_go": 5,
        "roof_grit": 12, "pillar_cracks": 7, "pillar_goes": 5, "blow_dead": 10, "beast_leaps": 5, "wings_great": 4}


def make(name: str) -> np.ndarray:
    fn, s, loud, _, _ = CUES[name]
    rng = k.rng(name, "deed")
    if name in LOOPS:
        return k.level(np.mean(k.loop(lambda n: g.sos_filter(fn(n, rng)[0], 28, None, order=2), s, 0.8), axis=1), loud, -6.0)
    x, release = fn(int(round(s * SR)), rng)
    x = g.sos_filter(x, 28, None, order=2)
    lean = LEAN.get(name.rstrip("0123456789").rstrip("_"), 0)
    if lean:                                                          # (a parallel low shelf, so that no blow loses its front)
        x = x - (1 - 10 ** (-lean / 20)) * ps.lowpass(x, 150)
    x = fade(x, 0.0015, release)
    return k.level(np.mean(k.stereo(x), axis=1), loud, -4.6)        # mono is written 3 dB higher (au_kit.write)


def fall_seconds(height_m: float, dt: float = 1.0 / 60.0) -> float:
    """TreeFelling._process, for the sheet: from upright to the ground."""
    a, w, t = 0.0, 0.05, 0.0
    while a < 1.55:
        w += 1.5 * 9.8 / height_m * math.sin(max(a, 0.03)) * dt
        a += w * dt
        t += dt
    return t


def pitched(x: np.ndarray, pitch: float) -> np.ndarray:
    return np.interp(np.arange(0, x.size - 1, pitch), np.arange(x.size), x)


def runs(by: dict) -> list[dict]:
    """The deeds as the game tells them, one after the other."""
    by = {nm: np.mean(x, axis=1) * math.sqrt(2.0) for nm, x in by.items()}
    felling, t = np.zeros(int(16 * SR)), 0.0
    for i in range(5):
        put(felling, by[f"axe_tree_{1 + i % 3}"], t)
        if i >= 3:
            put(felling, by[f"tree_creaks_{i - 2}"], t + 0.12)
        t += 1.25
    put(felling, pitched(by["tree_goes"], GOES_S / fall_seconds(10.0)), t - 1.25 + 0.05)
    land = t - 1.2 + fall_seconds(10.0)
    put(felling, by["tree_crash_1"], land)
    put(felling, by["tree_trim"], land + 3.2)
    horse = np.zeros(int(6 * SR))
    for nm, at in (("bite_hide_1", 0.0), ("horse_bitten_1", 0.03), ("bite_hide_2", 1.7), ("horse_throws", 1.75), ("rider_thrown", 2.55), ("horse_bolts", 3.2)):
        put(horse, by[nm], at)
    blow = np.zeros(int(2.2 * SR))
    put(blow, by["earth_bites_1"], 0.0)
    put(blow, by["earth_lets_go_1"], 0.6)
    climb = np.zeros(int(5.2 * SR))
    for i in range(6):
        put(climb, by[f"rung_iron_{1 + i % 4}"], 0.33 * i)
        put(climb, by[f"rung_wood_{1 + i % 4}"], 2.6 + 0.33 * i)
    return [{"x": felling, "say": "a tree of 10 m: five blows, two of them with a creak, it goes, lands, a length is taken", "gap": 1.5},
            {"x": horse, "say": "a horse bitten twice, she throws him and runs", "gap": 1.5}, {"x": blow, "say": "a spear in the ground and out again", "gap": 1.0},
            {"x": climb, "say": "six rungs of iron and six of wood", "gap": 1.0}]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--sheet")
    a = ap.parse_args()
    total, rows, by = 0, [], {}
    for name, (_, s, _, cat, what) in CUES.items():
        rows.append({"name": name, "kind": "loop" if name in LOOPS else "sfx", "seconds": s, "prompt": what + ", no music", "category": cat, "ext": "ogg", "generator": "tools/audio_synth/deed_sounds.py"})
        if a.only and not name.startswith(tuple(a.only)):
            continue
        by[name] = make(name)
        total += k.write(by[name], ROOT / "game/audio/sfx" / f"{name}.ogg", 4.0, mono=True)
        m = k.measure(by[name])
        print(f"{name:16s} {m['s']:5.2f} s {m['lufs']:6.1f} LUFS peak {m['peak_db']:5.1f} centre {m['bands']['centre_hz']} Hz {m['bands']}")
    k.manifest(ROOT / "game/audio/deed_sounds.json", "What hands, axes, horses and great bodies do (trees, shoves, falls, puzzle pieces, ladders, the lantern, a lord's hall); made by tools/audio_synth/deed_sounds.py, mono.", rows)
    if a.sheet:
        sheet = [{"x": x, "say": f"{nm}, {CUES[nm][4]}", "gap": 0.7} for nm, x in by.items()]
        print(k.sheet(sheet + ([] if a.only else runs(by)), a.sheet, "Deeds: trees, a horse, a shove, a blow in the earth, a great fall, puzzle pieces, ladders, a lantern",
                      "First each sound alone, then the deeds as they run in the game."))
    print(f"{len(rows)} cues, {total} bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
