#!/usr/bin/env python3
"""The sounds of people (cloud AU, lane people): steps by ground and weight, blows by what was struck, doors, tools,
crowds, bells, horns and drums. Everything is made here from noise, resonances and a voice model; nothing is recorded
and nothing is read from another sound.

    python3 -B tools/audio_synth/people_sounds.py                 write game/audio/sfx/pe_*.ogg and people_sounds.json
    python3 -B tools/audio_synth/people_sounds.py --only pe_step pe_run  only the cues that begin so
    python3 -B tools/audio_synth/people_sounds.py --manifest      only the manifest

A cue's name is pe_<group>_<what>_<n>; `n` counts its variants, which come from the name's own seed and so are the same
every time. Levels are set by group (LUFS over the loudest 0.4 s and a peak they may not pass); how loud each plays in
the world is data/audio/people.json.
"""
from __future__ import annotations

import argparse
import functools
import json
import math
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy import signal

sys.path.insert(0, str(Path(__file__).resolve().parent))
import animal_voices as av  # noqa: E402
import au_kit as k  # noqa: E402
import generate_sfx_pack as g  # noqa: E402

SR = g.SR
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game/audio/sfx"
MANIFEST = ROOT / "game/audio/people_sounds.json"
Rng = np.random.Generator


# ------------------------------------------------------------------ small parts (all mono)

def nsec(s: float) -> int:
    return max(1, int(round(s * SR)))


def blank(s: float) -> np.ndarray:
    return np.zeros(nsec(s))


def put(buf: np.ndarray, x: np.ndarray, at: float = 0.0, gain: float = 1.0) -> None:
    i = int(round(at * SR))
    if i < 0:
        x, i = x[-i:], 0
    c = min(x.size, buf.size - i)
    if c > 0:
        buf[i:i + c] += x[:c] * gain


def norm(x: np.ndarray) -> np.ndarray:
    return x / max(1e-9, float(np.max(np.abs(x))))


def modes(dur: float, freqs, decays, rng: Rng, amps=None, drift: float = 0.02) -> np.ndarray:
    """A struck body: damped tones, each a little off its place, so that no two blows ring alike."""
    t = np.arange(nsec(dur)) / SR
    out = np.zeros(t.size)
    for i, (f, d) in enumerate(zip(freqs, decays)):
        f = f * (1.0 + rng.normal(0.0, drift))
        a = (amps[i] if amps is not None else 1.0 / (1 + 0.45 * i)) * rng.uniform(0.6, 1.0)
        if f < SR * 0.45:
            out += a * np.sin(g.TWO_PI * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    return norm(out * (1.0 - np.exp(-t / 0.0006)))


def burst(dur: float, lo: float, hi: float, tau: float, rng: Rng, rise: float = 0.001, color: str = "white") -> np.ndarray:
    n = nsec(dur)
    t = np.arange(n) / SR
    return norm(g.sos_filter(g.colored_noise(n, color, rng), lo, hi, order=2) * (1.0 - np.exp(-t / rise)) * np.exp(-t / tau))


def swell(dur: float, lo: float, hi: float, peak: float, rng: Rng, color: str = "white") -> np.ndarray:
    n = nsec(dur)
    u = np.arange(n) / n
    e = np.where(u < peak, np.sin(0.5 * math.pi * u / peak), np.cos(0.5 * math.pi * np.maximum(0.0, u - peak) / (1 - peak)) ** 1.6)
    return norm(g.sos_filter(g.colored_noise(n, color, rng), lo, hi, order=2) * e)


def grains(dur: float, count: int, lo: float, hi: float, grain: float, rng: Rng, front: float = 1.0) -> np.ndarray:
    """Small hard things that knock on each other; `front` above 1 crowds them to the beginning."""
    out = blank(dur)
    for _ in range(count):
        at = dur * 0.9 * rng.random() ** front
        f = math.exp(rng.uniform(math.log(lo), math.log(hi)))
        gd = grain * rng.uniform(0.5, 1.6)
        x = burst(gd * 3, f * 0.7, min(f * 1.5, 16000), gd, rng, 0.0003)
        put(out, x, at, rng.uniform(0.25, 1.0) * (1.0 - 0.5 * at / dur))
    return norm(out)


def thud(f0: float, f1: float, dur: float, rng: Rng, drive: float = 1.4, noise: float = 0.15) -> np.ndarray:
    return g.impact_thud(dur, f0 * rng.uniform(0.94, 1.06), f1 * rng.uniform(0.94, 1.06), drive, noise, rng)


def bubbles(dur: float, count: int, lo: float, hi: float, rng: Rng) -> np.ndarray:
    out = blank(dur)
    for _ in range(count):
        put(out, g.minnaert_bubble(math.exp(rng.uniform(math.log(lo), math.log(hi))), rng.uniform(0.02, 0.07)), dur * 0.85 * rng.random(), rng.uniform(0.3, 1.0))
    return norm(out)


def stick_slip(dur: float, rate, body, taus, rng: Rng, shape=((0, 0.0), (0.15, 1.0), (0.7, 0.8), (1, 0.0)), rough: float = 0.12) -> np.ndarray:
    """A hinge, a bow, a rope: it catches and lets go `rate` times a second (points over 0..1) and each time knocks on a
    body with the given tones."""
    n = nsec(dur)
    u = np.arange(n) / n
    f = av._line(list(rate), u) * (1.0 + rough * norm(g.sos_filter(rng.standard_normal(n), None, 14.0, order=2)))
    ph = np.cumsum(f) / SR
    hit = np.diff(np.floor(ph), prepend=0.0) > 0
    x = np.where(hit, rng.uniform(0.35, 1.0, n), 0.0)
    m = np.arange(nsec(max(taus) * 5)) / SR
    ir = sum(np.sin(g.TWO_PI * b * m) * np.exp(-m / max(taus)) / (1 + 0.3 * i) for i, b in enumerate(body))
    y = signal.fftconvolve(x, ir)[:n] + 0.15 * signal.fftconvolve(x, burst(0.02, 1500, 7000, 0.003, rng))[:n]
    return norm(y * av._line(list(shape), u))


def lowpass(x: np.ndarray, hz: float) -> np.ndarray:
    return g.sos_filter(x, None, hz, order=2)


def tail(x: np.ndarray, floor_db: float = -52.0, fade: float = 0.012) -> np.ndarray:
    """Cut where nothing is left to hear, and end in silence."""
    a = np.abs(x)
    over = np.flatnonzero(a > float(np.max(a)) * 10 ** (floor_db / 20))
    end = min(x.size, (int(over[-1]) if over.size else x.size) + nsec(fade))
    y = x[:end].copy()
    f = min(nsec(fade), y.size // 3)
    y[-f:] *= np.linspace(1.0, 0.0, f) ** 1.5
    return y


# ------------------------------------------------------------------ steps

GROUNDS = ["stone", "wood", "dirt", "mud", "metal", "glass", "cloth", "grass", "water", "snow", "sand", "gravel", "leaves"]
FEW = ["metal", "glass", "cloth"]                       # seldom underfoot: one weight, fewer variants


def touch(ground: str, w: float, hard: float, rng: Rng, toe: bool) -> np.ndarray:
    """One part of a foot (heel or toe) meets the ground. `w` 0 light .. 1 common .. 2 heavy; `hard` 1 a walk, 1.6 a run."""
    out = blank(0.55)
    low = (0.45 + 0.35 * w) * (0.55 if toe else 1.0) * hard
    top = (0.8 + 0.12 * w) * (0.75 if toe else 1.0)
    f = 1.0 - 0.13 * (w - 1.0)
    j = rng.uniform(0.8, 1.2)
    if ground == "stone":
        put(out, thud(150 * f, 72 * f, 0.09, rng, 1.6), 0, 0.55 * low)
        put(out, modes(0.09, [780 * f, 1650, 2900, 4300], [0.011, 0.008, 0.005, 0.003], rng, drift=0.08), 0, 0.5 * top * hard)
        put(out, burst(0.05, 1200, 6500, 0.006, rng), 0, 0.4 * top)
        put(out, grains(0.10, rng.integers(3, 7), 2400, 8000, 0.003, rng), 0.012, 0.16 * j)
    elif ground == "wood":
        put(out, thud(135 * f, 78 * f, 0.13, rng, 1.5), 0, 0.7 * low)
        put(out, modes(0.28, [118 * f, 205 * f, 335 * f, 560, 910], [0.055, 0.05, 0.035, 0.022, 0.012], rng, drift=0.06), 0, 0.62 * low)
        put(out, burst(0.04, 700, 3800, 0.007, rng), 0, 0.3 * top)
        if rng.random() < 0.22 + 0.12 * w:
            put(out, stick_slip(0.16, [(0, 90 * j), (1, 150 * j)], [420, 760, 1300], [0.006], rng), 0.05, 0.13)
    elif ground == "dirt":
        put(out, thud(105 * f, 55 * f, 0.12, rng, 1.3, 0.3), 0, 0.85 * low)
        put(out, burst(0.12, 180, 1700, 0.024, rng, 0.003, "pink"), 0, 0.5 * top)
        put(out, grains(0.12, rng.integers(4, 9), 1300, 5200, 0.004, rng), 0.008, 0.16 * j)
    elif ground == "mud":
        put(out, thud(88 * f, 48 * f, 0.15, rng, 1.3, 0.25), 0, 0.8 * low)
        put(out, burst(0.18, 250, 1500, 0.05, rng, 0.008, "pink"), 0.004, 0.55 * top)
        put(out, bubbles(0.2, rng.integers(4, 8), 260, 1100, rng), 0.02, 0.3)
        if toe:                                          # the ground lets go of the sole
            put(out, g.minnaert_bubble(210 * j, 0.09), 0.05, 0.42)
            put(out, swell(0.13, 500, 2600, 0.65, rng), 0.03, 0.26)
    elif ground == "metal":
        put(out, thud(140 * f, 80 * f, 0.08, rng), 0, 0.45 * low)
        put(out, modes(0.5, [312, 702, 1190, 2050, 3120], [0.10, 0.085, 0.06, 0.035, 0.02], rng, drift=0.05), 0, 0.5 * top)
        put(out, burst(0.03, 1500, 7000, 0.004, rng), 0, 0.3)
    elif ground == "glass":
        put(out, thud(120, 70, 0.08, rng), 0, 0.4 * low)
        put(out, grains(0.2, rng.integers(10, 18), 2800, 9500, 0.004, rng, 1.5), 0, 0.5)
        for _ in range(rng.integers(3, 6)):
            f0 = rng.uniform(2600, 7600)
            put(out, modes(0.12, [f0, f0 * 1.52, f0 * 2.3], [0.022, 0.014, 0.008], rng), rng.uniform(0, 0.11), 0.2)
    elif ground == "cloth":
        put(out, thud(98 * f, 60 * f, 0.10, rng, 1.2, 0.05), 0, 0.7 * low)
        put(out, burst(0.10, 140, 900, 0.022, rng, 0.006, "pink"), 0, 0.42 * top)
    elif ground == "grass":
        put(out, thud(92 * f, 52 * f, 0.10, rng, 1.2, 0.2), 0, 0.6 * low)
        put(out, swell(0.17 * j, 1500, 7200, 0.3, rng), 0, 0.28 * top)
        put(out, grains(0.15, rng.integers(5, 10), 2200, 7800, 0.005, rng), 0.004, 0.17)
    elif ground == "water":
        put(out, thud(100 * f, 58 * f, 0.09, rng), 0, 0.35 * low)
        put(out, burst(0.24, 420, 5200, 0.045, rng, 0.004), 0, 0.5 * top * hard)
        put(out, swell(0.3, 900, 7500, 0.25, rng), 0.02, 0.22 * hard)
        put(out, bubbles(0.36, rng.integers(8, 15), 420, 2600, rng), 0.02, 0.36)
    elif ground == "snow":
        put(out, thud(84 * f, 50 * f, 0.10, rng, 1.2, 0.1), 0, 0.5 * low)
        n = nsec(0.17 * j)
        crush = g.sos_filter(rng.standard_normal(n), 700, 3300, order=2) * (0.35 + np.abs(g.sos_filter(rng.standard_normal(n), None, 190.0, order=2)) * 9.0)
        put(out, norm(crush * np.sin(math.pi * np.arange(n) / n) ** 0.7), 0.003, 0.5 * top)
        put(out, grains(0.16, 12, 1500, 4600, 0.004, rng), 0.005, 0.2)
    elif ground == "sand":
        put(out, thud(86 * f, 52 * f, 0.10, rng, 1.1, 0.1), 0, 0.6 * low)
        put(out, swell(0.2 * j, 700, 4600, 0.22, rng, "pink"), 0, 0.5 * top)
        put(out, swell(0.16, 3000, 9000, 0.3, rng), 0.03, 0.12)
    elif ground == "gravel":
        put(out, thud(118 * f, 66 * f, 0.09, rng), 0, 0.45 * low)
        put(out, grains(0.2, int(rng.integers(15, 24) * hard), 1300, 6800, 0.004, rng, 1.7), 0, 0.62 * top)
        put(out, burst(0.12, 900, 5200, 0.03, rng, 0.004), 0, 0.25)
    elif ground == "leaves":
        put(out, thud(90 * f, 52 * f, 0.10, rng, 1.2, 0.1), 0, 0.5 * low)
        put(out, swell(0.22 * j, 1900, 9000, 0.28, rng), 0, 0.26 * top)
        put(out, grains(0.24, int(rng.integers(18, 30) * hard), 1800, 8800, 0.0035, rng, 1.4), 0.002, 0.42 * top)
    return out


def step(ground: str, w: float, kind: str, rng: Rng) -> np.ndarray:
    out = blank(0.75)
    if kind == "land":                                   # both feet, the knees give, the load settles
        put(out, touch(ground, w + 0.7, 1.9, rng, False), 0.0, 1.0)
        put(out, touch(ground, w + 0.4, 1.5, rng, True), rng.uniform(0.018, 0.04), 0.85)
        put(out, thud(78, 40, 0.16, rng, 1.5, 0.1), 0.004, 0.5)
    elif kind == "run":                                  # the ball of the foot first, hard, and away
        put(out, touch(ground, w, 1.6, rng, False), 0.0, 1.0)
        put(out, touch(ground, w, 1.1, rng, True), rng.uniform(0.028, 0.05), 0.5)
    else:                                                # heel, roll, toe
        roll = rng.uniform(0.075, 0.115) * (1.0 + 0.12 * (w - 1.0))
        put(out, touch(ground, w, 1.0, rng, False), 0.0, 1.0)
        put(out, touch(ground, w, 0.85, rng, True), roll, rng.uniform(0.45, 0.7))
        if ground in ("stone", "gravel", "dirt", "sand") and rng.random() < 0.4:
            put(out, swell(0.07, 1500, 6000, 0.5, rng), roll * 0.4, 0.06)   # the sole drags
    return out


def pull(rng: Rng) -> np.ndarray:
    """Mud lets go of a sole. The foot lifts and the wet ground clings: air is drawn in under it through a slit that opens, so the hiss rises in
    pitch and in strength until the seal breaks; it breaks with a small hollow pop (the boot's print, a cup open upwards), and drops fall back."""
    out = blank(0.5)
    dur = rng.uniform(0.13, 0.19)
    n = nsec(dur)
    u = np.arange(n) / n
    f = av._line([(0, rng.uniform(260, 340)), (0.7, rng.uniform(620, 820)), (1, rng.uniform(1000, 1350))], u)
    ph = np.cumsum(f) / SR
    air = g.sos_filter(rng.standard_normal(n), None, 260.0, order=2)
    lips = (np.diff(np.floor(np.cumsum(rng.uniform(38, 55) * (1 + 1.6 * u)) / SR), prepend=0.0) > 0).astype(float)      # the slit flutters: it opens and claps shut
    flap = signal.lfilter([1.0], [1.0, -math.exp(-1.0 / (0.006 * SR))], lips)
    suck = norm(air) * np.sin(g.TWO_PI * ph) * (0.35 + norm(flap)) + 0.25 * norm(g.sos_filter(rng.standard_normal(n), 700, 2600, order=2))
    put(out, norm(suck * np.minimum(1.0, (1.0 - u) / 0.05) * u ** 1.6), 0.0, 0.75)
    at = dur * 0.96
    put(out, g.minnaert_bubble(rng.uniform(260, 360), 0.03), at, 0.5)
    put(out, thud(rng.uniform(170, 210), 110, 0.05, rng, 1.1, 0.0), at, 0.25)
    put(out, bubbles(0.16, int(rng.integers(2, 4)), 700, 1900, rng), at + 0.05, 0.05)
    return out


def gear(what: str, rng: Rng) -> np.ndarray:
    """What a body carries speaks with every other step."""
    out = blank(0.5)
    if what == "leather":
        put(out, stick_slip(rng.uniform(0.14, 0.24), [(0, 95), (0.5, rng.uniform(120, 190)), (1, 100)], [510, 930, 1700], [0.004], rng), 0.01, 0.5)
        put(out, burst(0.05, 300, 1500, 0.012, rng, 0.004), 0.0, 0.3)
    elif what == "mail":
        for _ in range(rng.integers(16, 26)):
            f = rng.uniform(2700, 7600)
            put(out, modes(0.08, [f, f * 1.47], [0.012, 0.007], rng), 0.24 * rng.random() ** 1.4, rng.uniform(0.15, 0.6))
        put(out, swell(0.2, 2500, 8000, 0.3, rng), 0.0, 0.2)
    elif what == "plate":
        for _ in range(rng.integers(2, 4)):
            f = rng.uniform(520, 1100)
            put(out, modes(0.16, [f, f * 1.71, f * 2.63, f * 4.1], [0.022, 0.018, 0.012, 0.007], rng), rng.uniform(0, 0.12), rng.uniform(0.3, 0.8))
        put(out, burst(0.06, 1200, 5500, 0.01, rng), 0.0, 0.25)
    else:                                                # a pack: straps, a pot against a buckle
        put(out, thud(130, 80, 0.09, rng, 1.2, 0.3), 0.0, 0.5)
        put(out, stick_slip(0.16, [(0, 70), (1, 110)], [380, 720], [0.006], rng), 0.03, 0.3)
        put(out, modes(0.1, [1900, 3300], [0.018, 0.012], rng, drift=0.1), rng.uniform(0.02, 0.1), 0.18)
    return out


# ------------------------------------------------------------------ blows

STRUCK = ["flesh", "cloth", "leather", "mail", "plate", "wood", "shield", "stone", "earth", "bone"]
WEAPONS = ["edge", "blunt", "point", "fist"]


def struck(mat: str, wpn: str, rng: Rng) -> np.ndarray:
    """What is hit says most of it, the weapon the rest: an edge slices and rings, a mace is all weight, a point ticks."""
    out = blank(0.9)
    mass = {"edge": 0.75, "blunt": 1.25, "point": 0.6, "fist": 0.8}[wpn]
    bite = {"edge": 1.0, "blunt": 0.55, "point": 0.85, "fist": 0.2}[wpn]
    dark = {"edge": 1.0, "blunt": 0.8, "point": 1.12, "fist": 0.85}[wpn]
    j = rng.uniform(0.9, 1.1)
    hard = mat in ("plate", "stone", "mail", "bone", "shield")
    if mat == "flesh":
        put(out, thud(128 * dark, 52, 0.17, rng, 1.7, 0.25), 0, 0.95 * mass)
        put(out, burst(0.10, 260, 1700 * dark, 0.022, rng, 0.001), 0, 0.85)
        put(out, swell(0.10 * j, 700, 3400, 0.25, rng), 0.006, 0.45 * bite)
        put(out, bubbles(0.12, 5, 380, 1500, rng), 0.02, 0.22 * bite)
    elif mat == "cloth":
        put(out, thud(105 * dark, 56, 0.16, rng, 1.3, 0.1), 0, 0.9 * mass)
        put(out, burst(0.12, 260, 2300, 0.03, rng, 0.003), 0, 0.7)
        put(out, swell(0.13 * j, 1800, 6000, 0.2, rng), 0.004, 0.32 * bite)
    elif mat == "leather":
        put(out, thud(150 * dark, 74, 0.13, rng, 1.6, 0.2), 0, 0.8 * mass)
        put(out, modes(0.14, [260 * j, 455, 720, 1180], [0.022, 0.017, 0.012, 0.008], rng, drift=0.07), 0, 0.55)
        put(out, burst(0.06, 700, 4600, 0.009, rng), 0, 0.55 * (0.5 + 0.5 * bite))
        put(out, stick_slip(0.10, [(0, 160), (1, 90)], [540, 980], [0.004], rng), 0.03, 0.12)
    elif mat == "mail":
        put(out, thud(125 * dark, 62, 0.14, rng, 1.5, 0.15), 0, 0.75 * mass)
        put(out, burst(0.05, 1500, 8000, 0.008, rng), 0, 0.5)
        for _ in range(34):
            f = rng.uniform(2300, 8200)
            put(out, modes(0.12, [f, f * 1.5], [rng.uniform(0.01, 0.035), 0.01], rng), 0.16 * rng.random() ** 2.0, rng.uniform(0.08, 0.38))
    elif mat == "plate":
        f = 345 * j * dark
        put(out, thud(150, 78, 0.10, rng, 1.6), 0, 0.6 * mass)
        put(out, modes(0.8, [f, f * 2.13, f * 3.21, f * 4.77, f * 6.9, f * 9.4], [0.10, 0.13, 0.095, 0.07, 0.04, 0.025], rng, [0.8, 1, 0.8, 0.6, 0.45, 0.3], 0.04), 0, 0.72)
        put(out, burst(0.03, 1800, 9000, 0.005, rng), 0, 0.6)
        put(out, modes(0.2, [f * 1.4, f * 3.7], [0.03, 0.02], rng), rng.uniform(0.03, 0.06), 0.18)      # the plates settle
    elif mat == "wood":
        put(out, thud(140 * dark, 82, 0.11, rng, 1.6), 0, 0.6 * mass)
        put(out, modes(0.3, [196 * j, 418, 735, 1290, 2100], [0.035, 0.028, 0.02, 0.013, 0.007], rng, drift=0.06), 0, 0.8)
        put(out, burst(0.04, 1100, 6500, 0.006, rng), 0, 0.45 * bite)
        put(out, grains(0.14, 6, 1300, 5200, 0.004, rng, 1.6), 0.006, 0.28 * bite)
    elif mat == "shield":
        put(out, thud(112 * dark, 64, 0.17, rng, 1.6), 0, 0.8 * mass)
        put(out, modes(0.45, [98 * j, 172, 288, 455, 770, 1210], [0.09, 0.075, 0.055, 0.04, 0.024, 0.014], rng, drift=0.05), 0, 0.85)
        put(out, burst(0.04, 900, 5200, 0.007, rng), 0, 0.45)
        put(out, modes(0.3, [1480 * j, 2630, 4100], [0.05, 0.035, 0.02], rng), 0.002, 0.13 + 0.1 * bite)  # rim and boss
    elif mat == "stone":
        put(out, thud(170, 92, 0.07, rng, 1.6), 0, 0.45 * mass)
        put(out, modes(0.12, [1250 * j, 2480, 3920, 5600], [0.012, 0.01, 0.007, 0.005], rng, drift=0.09), 0, 0.7)
        put(out, burst(0.05, 1800, 10000, 0.007, rng), 0, 0.6)
        put(out, grains(0.4, 12, 1600, 7600, 0.004, rng, 1.8), 0.02, 0.24)                 # chips fall
    elif mat == "earth":
        put(out, thud(98 * dark, 46, 0.18, rng, 1.5, 0.35), 0, 1.0 * mass)
        put(out, burst(0.14, 160, 1700, 0.034, rng, 0.002, "pink"), 0, 0.6)
        put(out, grains(0.42, 18, 900, 4600, 0.005, rng, 1.8), 0.03, 0.22)                 # clods come down
    elif mat == "bone":
        put(out, thud(145 * dark, 80, 0.09, rng, 1.5), 0, 0.5 * mass)
        for i in range(3 if wpn == "blunt" else 2):
            f = rng.uniform(640, 980)
            put(out, modes(0.09, [f, f * 2.05, f * 3.3, f * 4.6], [0.012, 0.009, 0.006, 0.004], rng, drift=0.05), i * rng.uniform(0.008, 0.026), 0.8 / (1 + 0.6 * i))
        put(out, burst(0.03, 1500, 8000, 0.005, rng), 0, 0.5)
        put(out, grains(0.2, 6, 1400, 4200, 0.005, rng, 1.4), 0.03, 0.25)
    if wpn == "edge":
        put(out, burst(0.05, 3000, 11000, 0.011, rng), 0, 0.3)
        f = rng.uniform(1650, 2050)
        ring = 0.30 if hard else 0.07
        put(out, modes(0.7, [f, f * 1.83, f * 2.71, f * 3.9], [0.16, 0.13, 0.09, 0.05], rng), 0.001, ring)
    elif wpn == "blunt":
        put(out, thud(82, 38, 0.2, rng, 1.8, 0.1), 0, 0.55)
    elif wpn == "point":
        put(out, burst(0.02, 2200, 9000, 0.003, rng), 0, 0.4)
    elif wpn == "fist":
        out = lowpass(out, 2300)
        put(out, burst(0.03, 500, 2600, 0.006, rng), 0, 0.3)
    return out


def arrow(mat: str, rng: Rng) -> np.ndarray:
    """The head goes in, then the shaft shakes itself still."""
    out = blank(0.9)
    put(out, struck(mat, "point", rng), 0, 0.9)
    f = {"wood": 82, "shield": 74, "earth": 58, "stone": 118}.get(mat, 66) * rng.uniform(0.9, 1.12)
    n = nsec(0.42)
    t = np.arange(n) / SR
    if mat == "stone":                                   # glances off: the shaft clatters away
        for i in range(3):
            put(out, modes(0.09, [610, 1290, 2100], [0.014, 0.01, 0.006], rng, drift=0.1), 0.09 + 0.1 * i + rng.uniform(0, 0.03), 0.3 / (1 + 0.4 * i))
        put(out, modes(0.3, [3100, 4700], [0.07, 0.04], rng), 0.002, 0.2)
    else:
        amt = {"wood": 0.42, "shield": 0.38, "earth": 0.14}.get(mat, 0.05)
        hum = (np.sin(g.TWO_PI * f * t) + 0.6 * np.sin(g.TWO_PI * f * 2.76 * t) + 0.35 * np.sin(g.TWO_PI * f * 5.4 * t)) * np.exp(-t / 0.085)
        put(out, norm(hum * (1 - np.exp(-t / 0.004))), 0.008, amt)
    return out


def weight_layer(rng: Rng) -> np.ndarray:
    out = blank(0.5)
    put(out, thud(76, 34, 0.3, rng, 1.9, 0.08), 0, 1.0)
    put(out, burst(0.16, 90, 520, 0.05, rng, 0.004, "brown"), 0, 0.5)
    return out


def fall(rng: Rng) -> np.ndarray:
    """A body goes down: knee, hip, shoulder, and what it wore."""
    out = blank(1.3)
    at = 0.0
    for a in (0.6, 1.0, 0.7):
        put(out, thud(95, 44, 0.2, rng, 1.6, 0.25), at, a)
        put(out, burst(0.16, 200, 1700, 0.04, rng, 0.006, "pink"), at, 0.45 * a)
        at += rng.uniform(0.11, 0.21)
    put(out, swell(0.35, 700, 3500, 0.2, rng), at - 0.1, 0.16)
    return out


# ------------------------------------------------------------------ breaking and burning

BREAKS = ["wood", "thatch", "stone", "glass", "metal", "earth", "cloth", "ice"]
BURNS = ["wood", "thatch", "cloth", "leaf", "pitch", "coal"]


def breaking(mat: str, rng: Rng) -> np.ndarray:
    """A piece of a house or a thing gives way: the crack, then what falls of it."""
    out = blank(2.2)
    if mat == "wood":                                    # fibres first, then the beam
        for i in range(rng.integers(4, 7)):
            put(out, struck("wood", "point", rng), 0.05 * i + rng.uniform(0, 0.03), 0.3 + 0.12 * i)
        put(out, stick_slip(0.3, [(0, 60), (1, 210)], [310, 690, 1240], [0.008], rng), 0.0, 0.35)
        put(out, modes(0.5, [118, 231, 402, 760], [0.09, 0.07, 0.04, 0.02], rng), 0.3, 0.9)
        for _ in range(5):
            put(out, modes(0.25, [rng.uniform(260, 520), rng.uniform(700, 1300)], [0.03, 0.018], rng), rng.uniform(0.5, 1.4), rng.uniform(0.15, 0.4))
    elif mat == "thatch":
        put(out, swell(0.9, 900, 7500, 0.25, rng), 0, 0.7)
        put(out, grains(1.0, 60, 1600, 7000, 0.005, rng, 1.4), 0, 0.4)
        put(out, thud(80, 45, 0.25, rng, 1.2, 0.2), 0.55, 0.45)
    elif mat == "stone":
        put(out, struck("stone", "blunt", rng), 0, 0.9)
        for i in range(12):
            a = 0.12 + 1.5 * rng.random() ** 1.5
            put(out, thud(rng.uniform(110, 190), 60, 0.09, rng), a, rng.uniform(0.15, 0.5) * (1 - 0.4 * a))
            put(out, modes(0.08, [rng.uniform(700, 1500), rng.uniform(2000, 3600)], [0.012, 0.007], rng), a, rng.uniform(0.15, 0.45))
        put(out, burst(1.4, 200, 2400, 0.4, rng, 0.05, "pink"), 0.1, 0.25)
    elif mat == "glass":
        put(out, burst(0.05, 2500, 13000, 0.008, rng), 0, 0.8)
        for _ in range(34):
            f = rng.uniform(2100, 8800)
            put(out, modes(0.2, [f, f * 1.58, f * 2.4], [rng.uniform(0.02, 0.06), 0.02, 0.01], rng), 1.1 * rng.random() ** 2.2, rng.uniform(0.1, 0.45))
    elif mat == "metal":
        f = rng.uniform(160, 210)
        put(out, stick_slip(0.4, [(0, 90), (1, 40)], [f * 2, f * 4.3, f * 7.1], [0.02], rng), 0, 0.5)
        put(out, modes(1.4, [f, f * 2.32, f * 3.9, f * 6.1, f * 9.0], [0.35, 0.3, 0.2, 0.12, 0.06], rng), 0.36, 0.9)
        put(out, modes(0.7, [f * 1.3, f * 3.1, f * 5.2], [0.14, 0.1, 0.06], rng), 0.75, 0.4)
    elif mat == "earth":
        put(out, thud(74, 34, 0.5, rng, 1.6, 0.4), 0, 0.9)
        put(out, burst(1.2, 120, 1500, 0.35, rng, 0.03, "pink"), 0, 0.7)
        put(out, grains(1.5, 40, 700, 3600, 0.007, rng, 1.6), 0.1, 0.35)
    elif mat == "cloth":                                 # it tears
        n = nsec(0.55)
        rip = g.sos_filter(rng.standard_normal(n), 1100, 7000, order=2) * (0.3 + 0.7 * (signal.sawtooth(g.TWO_PI * np.cumsum(av._line([(0, 70), (1, 150)], np.arange(n) / n)) / SR) > 0.2))
        put(out, norm(rip * np.sin(math.pi * np.arange(n) / n) ** 0.5), 0, 0.8)
        put(out, burst(0.15, 200, 1400, 0.04, rng, 0.005, "pink"), 0.5, 0.4)
    elif mat == "ice":
        put(out, burst(0.04, 1800, 9000, 0.006, rng), 0, 0.7)
        put(out, modes(0.7, [410, 1130, 1960, 3170, 5020], [0.05, 0.09, 0.07, 0.05, 0.03], rng, drift=0.08), 0, 0.7)
        for _ in range(16):
            f = rng.uniform(900, 3800)
            put(out, modes(0.12, [f, f * 1.9], [0.02, 0.01], rng), 0.05 + 0.9 * rng.random() ** 1.7, rng.uniform(0.1, 0.4))
    return out


def burning(mat: str, rng: Rng) -> np.ndarray:
    """Two and a half seconds of a fire, told by what it eats; it swells and sinks, so that one laid on the next is a fire."""
    d = 3.2
    n = nsec(d)
    flicker = 0.55 + 0.45 * norm(g.sos_filter(rng.standard_normal(n), None, 7.0, order=2))
    out = blank(d)
    lo, hi, roar, snaps, f0, f1, gl = {"wood": (90, 520, 0.5, 26, 700, 5200, 0.006), "thatch": (260, 3600, 0.8, 90, 2600, 9500, 0.003), "cloth": (70, 700, 0.75, 6, 900, 3000, 0.005),
                                      "leaf": (500, 6500, 0.45, 60, 1500, 8800, 0.004), "pitch": (45, 330, 1.0, 12, 350, 1500, 0.012), "coal": (60, 260, 0.35, 16, 3200, 9000, 0.0025)}[mat]
    put(out, norm(g.sos_filter(g.colored_noise(n, "pink", rng), lo, hi, order=2) * flicker), 0, roar)
    put(out, grains(d * 0.95, snaps, f0, f1, gl, rng), 0.02, 0.7)
    if mat == "wood":
        for _ in range(3):                               # a knot bursts
            put(out, struck("wood", "point", rng), rng.uniform(0.2, d - 0.6), rng.uniform(0.3, 0.7))
    elif mat == "leaf":                                  # sap hisses
        for _ in range(3):
            put(out, swell(rng.uniform(0.3, 0.7), 2800, 9500, 0.3, rng), rng.uniform(0, d - 0.8), 0.35)
    elif mat == "pitch":
        put(out, bubbles(d, 40, 110, 480, rng), 0, 0.5)
    elif mat == "coal":
        for _ in range(4):
            f = rng.uniform(2400, 4800)
            put(out, modes(0.2, [f, f * 1.7], [0.03, 0.02], rng), rng.uniform(0, d - 0.3), 0.3)
    u = np.arange(n) / n
    return out * np.minimum(1, np.minimum(u / 0.12, (1 - u) / 0.2))


def surface(cue: str, rng: Rng) -> np.ndarray:
    """The cue game/surfaces/material_audio.gd names for a surface, one of its own each: what is heard where this lane's
    layer does not stand (the inn, the vault's own scene) and the game asks by the old name."""
    act, _, what = cue.partition("_")
    if cue == "clink_glass":
        out = blank(0.6)
        f = 2350 * rng.uniform(0.97, 1.03)
        put(out, modes(0.55, [f, f * 1.61, f * 2.52, f * 3.66], [0.11, 0.08, 0.05, 0.03], rng, drift=0.01), 0, 0.8)
        put(out, burst(0.02, 3000, 12000, 0.003, rng), 0, 0.4)
        return out
    if cue == "rustle_leaf":
        out = blank(0.6)
        put(out, swell(0.42, 1800, 9000, 0.35, rng), 0, 0.6)
        put(out, grains(0.4, 34, 2200, 9000, 0.004, rng), 0.01, 0.45)
        return out
    if act == "impact":
        out = struck("earth" if what in ("dirt", "mud") else what, "blunt", rng)
        if what == "mud":                                # it splashes and closes again
            put(out, bubbles(0.45, 22, 240, 1300, rng), 0.03, 0.7)
            put(out, burst(0.3, 700, 3600, 0.07, rng, 0.006), 0.0, 0.5)
        return out
    return step(what, 1.0, "land" if act == "land" else "walk", rng)


SURFACE = ["impact_stone", "land_dirt", "impact_dirt", "step_mud", "land_mud", "impact_mud", "step_metal", "land_metal", "step_glass", "land_glass", "clink_glass", "step_cloth", "land_cloth", "land_grass", "rustle_leaf"]


def swimmer(what: str, rng: Rng) -> np.ndarray:
    """A body and the water: he goes in (`splash`), his head goes under (`submerge`), he comes up or out (`surface`)."""
    if what == "splash":
        out = blank(1.5)
        put(out, thud(95, 42, 0.26, rng, 1.3, 0.1), 0.0, 0.55)
        put(out, burst(0.16, 350, 5200, 0.035, rng, 0.004), 0.0, 0.8)            # the skin of the water breaks
        put(out, swell(0.75, 500, 6500, 0.22, rng, "pink"), 0.05, 0.75)          # the crown goes up
        put(out, bubbles(0.8, 34, 170, 900, rng), 0.09, 0.6)                     # the hole closes
        put(out, grains(0.95, 46, 1400, 6000, 0.005, rng), 0.36, 0.38)           # the drops come down
        return out
    if what == "submerge":
        out = blank(1.4)
        put(out, swell(0.4, 300, 2600, 0.3, rng, "pink"), 0.0, 0.7)
        put(out, bubbles(1.15, 46, 110, 620, rng), 0.12, 1.0)
        return lowpass(out, 1500)
    out = blank(1.3)
    put(out, swell(0.34, 400, 6200, 0.35, rng, "pink"), 0.0, 0.9)                # it runs off him
    put(out, bubbles(0.5, 14, 260, 1200, rng), 0.04, 0.45)
    put(out, grains(0.9, 38, 1200, 5200, 0.006, rng, 1.6), 0.18, 0.5)
    return out


def bones(what: str, rng: Rng) -> np.ndarray:
    """Dry bones hung on each other: struck, they clack once and rattle; `fall`: they come apart on the floor."""
    end = what == "fall"
    out = blank(1.7 if end else 0.7)

    def bone(size: float) -> np.ndarray:
        f = rng.uniform(620, 980) / size
        return modes(0.09, [f, f * 2.3, f * 3.9, f * 5.7], [0.022 * size, 0.014, 0.009, 0.005], rng, [1.0, 0.75, 0.5, 0.3], 0.05)

    put(out, bone(1.5), 0.0, 1.0)
    put(out, burst(0.012, 1500, 9000, 0.002, rng), 0.0, 0.5)
    t, gap = 0.03, 0.03
    for i in range(16 if end else 7):
        put(out, bone(rng.uniform(0.6, 1.5)), t, rng.uniform(0.3, 0.8) * (0.96 if end else 0.8) ** i)
        gap *= rng.uniform(1.0, 1.2) if end else rng.uniform(1.0, 1.25)
        t += gap * rng.uniform(0.6, 1.3)
    if end:                                                                      # the skull rolls out last
        for at, a in ((1.02, 0.5), (1.17, 0.32), (1.27, 0.2), (1.34, 0.12)):
            put(out, bone(1.9), at, a)
    return out


# ------------------------------------------------------------------ doors

IRON = [1180.0, 2240.0, 3370.0, 5100.0]


def latch(rng: Rng, heavy: float = 1.0) -> np.ndarray:
    out = blank(0.22)
    for i, at in enumerate((0.0, rng.uniform(0.035, 0.07))):
        put(out, modes(0.10, [f / heavy for f in IRON], [0.016 * heavy, 0.012, 0.008, 0.005], rng, drift=0.08), at, 0.7 - 0.2 * i)
        put(out, modes(0.08, [310 / heavy, 640], [0.014, 0.01], rng), at, 0.5)
    return out


def door(what: str, rng: Rng) -> np.ndarray:
    out = blank(3.6)
    if what == "open":
        put(out, latch(rng), 0.0, 0.7)
        d = rng.uniform(0.55, 0.95)
        a = rng.uniform(75, 120)
        put(out, stick_slip(d, [(0, a), (0.35, a * rng.uniform(1.5, 2.2)), (1, a * 1.2)], [390, 830, 1480, 2300], [0.007], rng), 0.14, 0.34)
        put(out, swell(d, 120, 700, 0.5, rng, "pink"), 0.12, 0.2)
        put(out, thud(105, 66, 0.12, rng), 0.14 + d, 0.22)
    elif what == "shut":
        d = rng.uniform(0.3, 0.5)
        put(out, stick_slip(d, [(0, 150), (1, 85)], [390, 830, 1480], [0.007], rng, ((0, 0), (0.5, 0.6), (1, 0.1))), 0.0, 0.2)
        put(out, thud(98, 52, 0.2, rng, 1.7, 0.2), d, 1.0)
        put(out, modes(0.35, [88, 151, 262, 430], [0.06, 0.05, 0.035, 0.02], rng, drift=0.05), d, 0.7)
        put(out, latch(rng), d + rng.uniform(0.02, 0.05), 0.55)
    elif what == "locked":
        at = 0.0
        for i in range(3):
            put(out, modes(0.2, [118, 214, 370, 640], [0.03, 0.026, 0.02, 0.012], rng, drift=0.06), at, 0.8 - 0.12 * i)
            put(out, thud(115, 76, 0.09, rng), at, 0.5)
            put(out, latch(rng, 1.2), at + 0.012, 0.5)
            at += rng.uniform(0.12, 0.2)
    elif what == "gate_open":                            # two leaves of oak and iron on stone
        put(out, thud(74, 40, 0.3, rng, 1.8), 0.0, 0.7)
        put(out, latch(rng, 2.0), 0.02, 0.6)
        put(out, stick_slip(2.7, [(0, 26), (0.3, 48), (0.7, 60), (1, 34)], [142, 318, 610, 1120], [0.013], rng, rough=0.25), 0.25, 0.6)
        put(out, swell(2.7, 60, 420, 0.5, rng, "brown"), 0.25, 0.35)
        put(out, thud(66, 34, 0.35, rng, 1.6), 3.0, 0.5)
    elif what == "gate_shut":
        put(out, stick_slip(1.5, [(0, 55), (0.6, 44), (1, 24)], [142, 318, 610, 1120], [0.013], rng, rough=0.25), 0.0, 0.5)
        put(out, thud(68, 30, 0.6, rng, 2.0, 0.3), 1.5, 1.0)
        put(out, modes(0.9, [52, 91, 149, 238, 402], [0.17, 0.14, 0.1, 0.06, 0.035], rng), 1.5, 0.8)
        put(out, latch(rng, 2.2), 1.62, 0.5)
        put(out, thud(110, 60, 0.2, rng, 1.5), 1.95, 0.6)  # the bar drops
    elif what == "hatch_open":
        put(out, modes(0.3, [92, 170, 330], [0.04, 0.03, 0.02], rng), 0.0, 0.4)
        put(out, stick_slip(0.9, [(0, 60), (0.6, 110), (1, 70)], [240, 520, 980], [0.009], rng), 0.05, 0.45)
        put(out, thud(86, 44, 0.3, rng, 1.6, 0.2), 1.05, 0.8)
        put(out, burst(0.3, 100, 900, 0.07, rng, 0.01, "pink"), 1.05, 0.3)
    elif what == "hatch_shut":
        put(out, stick_slip(0.45, [(0, 110), (1, 70)], [240, 520, 980], [0.009], rng), 0.0, 0.3)
        put(out, thud(82, 40, 0.4, rng, 1.8, 0.25), 0.45, 1.0)
        put(out, modes(0.6, [64, 117, 205, 350], [0.12, 0.09, 0.055, 0.03], rng), 0.45, 0.9)
    elif what == "grate":
        put(out, stick_slip(0.9, [(0, 34), (0.5, 60), (1, 42)], [690, 1370, 2210, 3480], [0.022], rng), 0.0, 0.5)
        put(out, modes(0.8, [212, 498, 905, 1510, 2420], [0.16, 0.14, 0.1, 0.07, 0.04], rng), 0.92, 0.8)
        put(out, thud(105, 60, 0.15, rng), 0.92, 0.5)
    elif what == "flap":
        put(out, swell(0.42, 260, 2600, 0.35, rng, "pink"), 0.0, 0.8)
        put(out, burst(0.12, 200, 1500, 0.03, rng, 0.004, "pink"), 0.3, 0.6)
    elif what == "knock":
        for i in range(3):
            put(out, modes(0.2, [142, 262, 455, 810], [0.03, 0.026, 0.018, 0.01], rng, drift=0.04), i * 0.21 + rng.uniform(0, 0.02), 0.9)
            put(out, thud(140, 90, 0.07, rng), i * 0.21, 0.5)
    return out


# ------------------------------------------------------------------ tools: the blow alone, at 0 s; the hands give the time

def tool(what: str, rng: Rng) -> np.ndarray:
    out = blank(1.6)
    j = rng.uniform(0.96, 1.04)
    if what == "anvil":                                  # hot iron on the anvil: dull first, then the anvil's own ring
        put(out, thud(180, 95, 0.07, rng, 1.6), 0, 0.5)
        put(out, burst(0.03, 1500, 9000, 0.004, rng), 0, 0.6)
        put(out, modes(1.5, [1385 * j, 2310 * j, 3645 * j, 5120 * j, 6930 * j], [0.28, 0.36, 0.2, 0.12, 0.06], rng, [0.55, 1, 0.65, 0.4, 0.22], 0.006), 0, 0.62)
        if rng.random() < 0.6:
            put(out, modes(0.5, [2310 * j, 3645 * j, 5120 * j], [0.12, 0.09, 0.05], rng, drift=0.006), rng.uniform(0.09, 0.13), 0.16)  # it bounces
    elif what == "quench":
        put(out, burst(1.5, 1400, 11000, 0.4, rng, 0.03), 0, 0.8)
        put(out, bubbles(1.2, 45, 180, 1100, rng), 0.02, 0.45)
    elif what == "stoke":
        put(out, modes(0.4, [820 * j, 1770, 2930], [0.06, 0.045, 0.03], rng), 0, 0.3)
        put(out, grains(0.6, 26, 500, 3600, 0.007, rng, 1.2), 0.02, 0.7)
        put(out, swell(0.7, 120, 900, 0.4, rng, "pink"), 0, 0.35)
    elif what == "sweep":
        put(out, swell(rng.uniform(0.5, 0.62), 1300, 7800, 0.42, rng), 0, 0.8)
        put(out, grains(0.5, 26, 2200, 8200, 0.004, rng), 0.03, 0.26)
    elif what == "hoe":
        put(out, thud(110, 58, 0.14, rng, 1.5, 0.3), 0, 0.9)
        put(out, modes(0.2, [1540 * j, 2870], [0.03, 0.02], rng), 0, 0.14)
        put(out, grains(0.3, 14, 1200, 5200, 0.005, rng, 1.4), 0.02, 0.3)
    elif what == "spade":
        put(out, swell(0.24, 700, 5200, 0.25, rng), 0, 0.75)
        put(out, thud(100, 60, 0.1, rng), 0.05, 0.5)
        put(out, modes(0.25, [1180 * j, 2310], [0.05, 0.03], rng), 0.02, 0.13)
        put(out, thud(90, 46, 0.16, rng, 1.3, 0.4), 0.72, 0.6)                             # and the earth is thrown
        put(out, grains(0.35, 20, 700, 3600, 0.006, rng, 1.5), 0.72, 0.35)
    elif what == "scythe":
        x = np.mean(g.tv_bandpass_whoosh(0.72, 900, 4200, 1500, 1.3, 0.5, "white", rng), axis=1)
        put(out, x, 0, 0.7)
        put(out, grains(0.55, 34, 2400, 8600, 0.004, rng), 0.1, 0.35)
    elif what == "pell":                                 # a practice cut on a post
        put(out, struck("wood", "edge", rng), 0, 0.9)
    elif what == "pack":
        put(out, thud(118, 66, 0.12, rng, 1.4, 0.3), 0, 0.7)
        put(out, modes(0.2, [172 * j, 330, 590], [0.03, 0.022, 0.014], rng), 0, 0.5)
        put(out, swell(0.3, 500, 3500, 0.3, rng, "pink"), 0.05, 0.25)
    elif what == "saw":                                  # one stroke
        d = rng.uniform(0.42, 0.52)
        n = nsec(d)
        t = np.arange(n) / SR
        teeth = 0.5 + 0.5 * signal.sawtooth(g.TWO_PI * np.cumsum(av._line([(0, 60), (0.5, 130), (1, 70)], np.arange(n) / n)) / SR)
        put(out, norm(g.sos_filter(rng.standard_normal(n), 900, 5600, order=2) * teeth * np.sin(math.pi * t / d) ** 0.7), 0, 0.8)
        put(out, modes(0.4, [330 * j, 720], [0.06, 0.04], rng), 0.02, 0.16)
    elif what == "axe":
        put(out, struck("wood", "edge", rng), 0, 0.9)
        put(out, modes(0.5, [152 * j, 287, 510], [0.08, 0.06, 0.03], rng), 0, 0.55)
        if rng.random() < 0.4:
            put(out, grains(0.4, 7, 800, 3200, 0.007, rng), 0.12, 0.35)                    # it splits
    elif what == "mortar":
        put(out, modes(0.25, [640 * j, 1420, 2650], [0.035, 0.026, 0.014], rng, drift=0.05), 0, 0.5)
        put(out, swell(0.42, 700, 4200, 0.4, rng), 0.05, 0.4)
    elif what == "loom":                                 # shuttle, then the beater twice
        put(out, swell(0.17, 900, 5200, 0.5, rng), 0, 0.3)
        put(out, modes(0.15, [520, 960], [0.018, 0.012], rng), 0.17, 0.4)
        for a in (0.42, 0.62):
            put(out, thud(125, 80, 0.1, rng), a, 0.7)
            put(out, modes(0.2, [165 * j, 305, 560, 940], [0.028, 0.022, 0.014, 0.008], rng), a, 0.7)
    elif what == "well":                                 # the windlass, and the bucket far down
        put(out, stick_slip(1.15, [(0, 34), (0.5, 46), (1, 36)], [280, 610, 1130], [0.01], rng, rough=0.3), 0, 0.5)
        for a in np.arange(0.05, 1.15, 0.16):
            put(out, modes(0.06, [900, 1700], [0.01, 0.007], rng, drift=0.06), float(a), 0.2)
    elif what == "pour":
        put(out, burst(0.5, 350, 3800, 0.14, rng, 0.02), 0, 0.5)
        put(out, bubbles(1.3, 60, 320, 1900, rng), 0, 0.7)
    elif what == "plane":
        d = rng.uniform(0.5, 0.65)
        put(out, swell(d, 1600, 8200, 0.35, rng), 0, 0.7)
        put(out, swell(d, 260, 900, 0.4, rng, "pink"), 0, 0.3)
        put(out, modes(0.1, [430, 890], [0.014, 0.01], rng), d, 0.2)
    elif what == "quern":                                # one turn of the hand stone
        n = nsec(1.3)
        u = np.arange(n) / n
        x = g.sos_filter(g.colored_noise(n, "pink", rng), 180, 2600, order=2) * (0.55 + 0.45 * np.sin(g.TWO_PI * u - 1.2)) * (0.5 + np.abs(g.sos_filter(rng.standard_normal(n), None, 60, order=2)) * 6)
        put(out, norm(x * np.sin(math.pi * u) ** 0.4), 0, 0.8)
        put(out, grains(1.2, 30, 1500, 5200, 0.004, rng), 0.03, 0.16)
    elif what == "quill":
        d = rng.uniform(0.3, 0.5)
        n = nsec(d)
        x = g.sos_filter(rng.standard_normal(n), 2600, 9000, order=2) * np.abs(np.sin(g.TWO_PI * rng.uniform(3.5, 6.0) * np.arange(n) / SR)) ** 0.5
        put(out, norm(x * np.sin(math.pi * np.arange(n) / n) ** 0.4), 0, 0.6)
    elif what == "mug":
        put(out, modes(0.2, [720 * j, 1630, 2700], [0.03, 0.02, 0.012], rng, drift=0.05), 0, 0.5)
        put(out, thud(160, 100, 0.06, rng), 0, 0.5)
    elif what == "sew":
        put(out, swell(0.4, 1500, 5200, 0.6, rng), 0, 0.5)
    return out


# ------------------------------------------------------------------ voices without words

VOWEL = {"a": (760, 1250, 2550), "e": (480, 1850, 2550), "i": (320, 2250, 2950), "o": (480, 880, 2450), "u": (340, 760, 2300), "x": (560, 1450, 2450)}


def mouth(v: str, tract: float) -> list[tuple[float, float, float]]:
    a, b, c = VOWEL[v]
    return [(a * tract, 110, 1.0), (b * tract, 150, 0.55), (c * tract, 230, 0.26)]


def phrase(rng: Rng, hz: float, tract: float, syl: int, mood: str = "talk") -> np.ndarray:
    """So many syllables from one throat: its pitch, its length of throat, its pace; vowels glide, consonants are gaps
    and breaths. No word is meant or can be made out."""
    pace = rng.uniform(0.135, 0.20) * {"talk": 1.0, "call": 1.35, "laugh": 0.85, "low": 1.15}[mood]
    dur = syl * pace + 0.12
    pitch, loud, mouths = [], [(0.0, 0.0)], []
    lift = {"talk": 1.0, "call": 1.45, "laugh": 1.35, "low": 0.92}[mood]
    for i in range(syl):
        t = (i + 0.35) * pace / dur
        fall_ = 1.0 + 0.16 * (0.5 - i / max(1, syl - 1))
        up = rng.uniform(0.9, 1.18) if mood != "laugh" else 1.25 - 0.09 * i
        pitch.append((t, hz * lift * fall_ * up))
        v = "a" if mood == "laugh" else str(rng.choice(list("aeioux")))
        mouths.append((t, mouth(v, tract)))
        loud += [(t, rng.uniform(0.6, 1.0)), (min(0.985, (i + 0.92) * pace / dur), rng.uniform(0.02, 0.22) if mood != "laugh" else 0.0)]
    pitch = [(0.0, pitch[0][1] * 0.95)] + pitch + [(1.0, pitch[-1][1] * rng.uniform(0.75, 0.95))]
    mouths = [(0.0, mouths[0][1])] + mouths + [(1.0001, mouths[-1][1])]
    loud.append((1.0, 0.0))
    x = av.call(dur, pitch, mouths, loud, rng, tilt=6.5 if mood != "call" else 4.5, breath=0.10 if mood != "low" else 0.25, jitter=0.012)
    if mood != "laugh":
        for i in range(syl):
            if rng.random() < 0.4:                       # a breath through the teeth
                put(x, burst(0.07, 2600 * tract, 7500, 0.018, rng, 0.012), i * pace, rng.uniform(0.04, 0.12))
    return x


def person(rng: Rng) -> tuple[float, float]:
    """(pitch, throat): man, woman or child."""
    r = rng.random()
    if r < 0.45:
        return rng.uniform(88, 142), rng.uniform(0.92, 1.02)
    if r < 0.88:
        return rng.uniform(168, 245), rng.uniform(1.08, 1.2)
    return rng.uniform(255, 340), rng.uniform(1.25, 1.38)


@functools.lru_cache(maxsize=2)
def throats(tag: str, n: int) -> list[np.ndarray]:
    """`n` different people, a phrase each (kept, so that a loop of a hundred can be laid from them)."""
    out = []
    for i in range(n):
        rng = k.rng(f"throat_{tag}_{i}")
        hz, tr = person(rng)
        mood = "talk" if rng.random() < (0.93 if tag != "inn" else 0.75) else ("laugh" if tag == "inn" or rng.random() < 0.5 else "call")
        out.append(phrase(rng, hz, tr, int(rng.integers(3, 9)) if mood != "laugh" else int(rng.integers(4, 7)), mood))
    return out


def crowd(name: str, seconds: float, talking: float, near: float, tag: str = "crowd", extra: str = "") -> np.ndarray:
    """`talking` voices at once for `seconds`. Each throat is heard, then made another's by its pitch and its throat
    (resampled) before it comes again, never within 20 s of itself; far ones are duller and fainter."""
    rng = k.rng(name)
    n = nsec(seconds)
    out = np.zeros(n)
    pool = throats(tag, 90)
    last = np.full(len(pool), -99.0)
    t = -2.0
    mean = float(np.mean([p.size for p in pool])) / SR
    while t < seconds:
        t += rng.exponential(mean / talking)
        i = int(rng.integers(len(pool)))
        for _ in range(8):
            if t - last[i] > 20.0:
                break
            i = int(rng.integers(len(pool)))
        last[i] = t
        x = pool[i]
        r = rng.uniform(0.84, 1.18)
        x = np.interp(np.arange(0, x.size - 1, r), np.arange(x.size), x)
        far = rng.random() ** near
        x = lowpass(x, 7500 - 6000 * far) * (1.0 - 0.72 * far)
        put(out, x, t, 1.0)
    if extra == "market":                                # a hawker now and then, crates, coin
        for _ in range(int(seconds / 5.5)):
            hz, tr = person(rng)
            put(out, lowpass(phrase(rng, hz, tr, int(rng.integers(2, 5)), "call"), 3200), rng.uniform(0, seconds - 2), rng.uniform(0.5, 0.9))
        for _ in range(int(seconds / 3.5)):
            put(out, lowpass(tool(str(rng.choice(["pack", "mug"])), rng), 2600), rng.uniform(0, seconds - 2), rng.uniform(0.2, 0.5))
    elif extra == "inn":
        for _ in range(int(seconds / 1.7)):
            put(out, lowpass(tool("mug", rng), 3600), rng.uniform(0, seconds - 2), rng.uniform(0.2, 0.7))
        for _ in range(int(seconds / 6)):
            put(out, lowpass(gear("pack", rng), 2500), rng.uniform(0, seconds - 1), 0.4)
    elif extra == "low":                                 # so dull that nobody takes it for words
        out = lowpass(lowpass(out, 620), 620)
    elif extra == "battle":
        for _ in range(int(seconds * 3.2)):
            m, w = str(rng.choice(["plate", "shield", "mail", "shield", "wood"])), str(rng.choice(["edge", "blunt", "point"]))
            far = rng.random()
            put(out, lowpass(struck(m, w, rng), 4200 - 3000 * far), rng.uniform(0, seconds - 1), 0.75 * (1 - 0.7 * far))
        for _ in range(int(seconds * 1.1)):
            hz, tr = rng.uniform(110, 190), rng.uniform(0.92, 1.05)
            put(out, lowpass(shout(rng, hz, tr), 3000), rng.uniform(0, seconds - 1.5), rng.uniform(0.3, 0.9))
        put(out, crowd_roar(seconds, rng), 0, 0.5)
    return norm(out)


def shout(rng: Rng, hz: float, tract: float, dur: float = 0.0) -> np.ndarray:
    d = dur or rng.uniform(0.4, 1.0)
    v = str(rng.choice(["a", "o", "e"]))
    return av.call(d, [(0, hz * 1.3), (0.25, hz * rng.uniform(1.8, 2.4)), (1, hz * 1.2)], [(0, mouth("u", tract)), (0.2, mouth(v, tract)), (1, mouth(v, tract))],
                   [(0, 0), (0.12, 1.0), (0.6, 0.85), (1, 0)], rng, tilt=4.0, breath=0.2, rough_hz=46.0, rough=0.3, jitter=0.02)


def crowd_roar(seconds: float, rng: Rng) -> np.ndarray:
    n = nsec(seconds)
    x = sum(g.sos_filter(g.colored_noise(n, "pink", rng), lo, hi, order=2) * a for lo, hi, a in ((280, 620, 1.0), (800, 1500, 0.6), (2000, 2900, 0.2)))
    return norm(x * (0.6 + 0.4 * norm(g.sos_filter(rng.standard_normal(n), None, 0.5, order=2))))


def march(seconds: float, feet: int, rng: Rng) -> np.ndarray:
    """A host on the road: feet near the same step, harness, shafts, a cart."""
    out = blank(seconds)
    beat = 0.56
    kits = [lowpass(step("dirt", 2.0, "walk", rng), 1500) for _ in range(12)]
    mails = [lowpass(gear("mail", rng), 4200) for _ in range(6)] + [lowpass(gear("leather", rng), 2500) for _ in range(4)]
    b = 0
    while b * beat < seconds:
        for _ in range(feet):
            put(out, kits[int(rng.integers(12))], b * beat + rng.normal(0, 0.055), rng.uniform(0.2, 0.7))
        for _ in range(3):
            put(out, mails[int(rng.integers(10))], b * beat + rng.uniform(0, 0.4), rng.uniform(0.1, 0.3))
        b += 1
    for _ in range(int(seconds / 4)):
        put(out, stick_slip(0.8, [(0, 30), (0.5, 48), (1, 28)], [260, 540, 990], [0.01], rng), rng.uniform(0, seconds - 1), 0.25)
    return norm(out)


# ------------------------------------------------------------------ bells, horns, drums

def bell(hz: float, dur: float, soft: float, rng: Rng) -> np.ndarray:
    """A church bell: hum, prime, tierce (the minor third that makes it a bell), quint, nominal and above. `soft` 0 a
    full swing .. 1 a leathered clapper."""
    part = [(0.5, 1.0, 0.55), (1.0, 0.62, 0.8), (1.198, 0.5, 0.75), (1.503, 0.28, 0.4), (2.0, 0.34, 1.0), (2.514, 0.18, 0.5), (2.662, 0.16, 0.45), (3.011, 0.14, 0.55), (4.166, 0.09, 0.4),
            (5.433, 0.06, 0.28), (6.796, 0.045, 0.18), (8.215, 0.03, 0.12)]
    t = np.arange(nsec(dur)) / SR
    out = np.zeros(t.size)
    long_ = dur * 0.42
    for i, (r, d, a) in enumerate(part):
        f = hz * r * (1.0 + rng.normal(0, 0.0012))
        if f > 12000:
            continue
        a = a * (1.0 - soft) ** (0.28 * i) * rng.uniform(0.9, 1.1)
        beat = 1.0 + 0.12 * np.sin(g.TWO_PI * (0.35 + 0.23 * i) * t + rng.uniform(0, 6.28))
        out += a * beat * np.sin(g.TWO_PI * f * t + rng.uniform(0, 6.28)) * np.exp(-t / (long_ * d))
    out *= 1.0 - np.exp(-t / (0.0012 + 0.004 * soft))
    put(out, burst(0.05, 700, 6500 * (1 - 0.6 * soft), 0.008, rng), 0, 1.1 * (1 - soft))
    return norm(out)


def brass(notes: list[tuple[float, float, float]], kind: str, rng: Rng) -> np.ndarray:
    """Lips on a horn. notes: (Hz, seconds, loudness). The louder, the more of the upper tones (what tells a horn from a
    flute); the note is reached from below and never stands quite still."""
    tone = {"ox": (5.0, 7, 0.10, 0.0), "lur": (4.0, 9, 0.06, 0.0), "brass": (2.2, 16, 0.04, 0.0), "bone": (2.8, 12, 0.18, 0.5),
            "conch": (6.5, 6, 0.16, 0.0), "willow": (5.2, 7, 0.22, 0.0), "reed": (3.2, 12, 0.07, 0.22), "nafir": (1.8, 18, 0.05, 0.08)}[kind]
    slope, count, air, rough = tone
    dur = sum(d for _, d, _ in notes) + 0.35
    n = nsec(dur)
    f, amp = np.zeros(n), np.zeros(n)
    at = 0
    for i, (hz, d, a) in enumerate(notes):
        c = nsec(d)
        t = np.arange(c) / SR
        if hz > 0:
            f[at:at + c] = hz * (1.0 - 0.07 * np.exp(-t / 0.035))
            e = np.minimum(1, t / 0.045) * np.minimum(1, (d - t) / 0.06) * (0.85 + 0.15 * np.sin(math.pi * t / d))
            amp[at:at + c] = a * np.clip(e, 0, 1)
        elif at:
            f[at:at + c] = f[at - 1]
        at += c
    f[at:] = f[at - 1]
    lip = norm(g.sos_filter(rng.standard_normal(n), None, 9.0, order=2))
    f = lowpass(np.concatenate((np.full(4000, f[0]), f)), 45.0)[4000:] * (1.0 + 0.006 * lip)
    amp = np.maximum(0, lowpass(amp, 30.0))
    ph = g.TWO_PI * np.cumsum(f) / SR
    out = np.zeros(n)
    for h in range(1, count + 1):
        out += np.sin(h * ph + 0.3 * h) * 10 ** (-slope * (h - 1) * (1.55 - amp) / 20) * np.clip((9500 - f * h) / 900, 0, 1)
    if rough:
        out = np.tanh(out * 1.4) * (1.0 - rough * 0.5 * (1 + np.sin(g.TWO_PI * 38 * np.arange(n) / SR + 2 * lip)))
    out = out * amp
    out += g.sos_filter(rng.standard_normal(n), 400, 3500, order=2) * amp * air
    out = g.sos_filter(out, 90, None, order=2)
    wet = np.zeros(n)                                    # the land gives a little of it back
    for ms, a in ((140, 0.16), (230, 0.12), (370, 0.08)):
        put(wet, lowpass(out, 1500), ms / 1000, a)
    return norm(out + wet)


HORNS = {"ox": 156.0, "lur": 117.0, "brass": 233.0, "bone": 98.0, "conch": 220.0, "willow": 185.0, "reed": 104.0, "nafir": 262.0, "pipes": 233.0}


def war_pipes(hz: float, notes: list[tuple[float, float]], rng: Rng) -> np.ndarray:
    """Two drones and a chanter that never stops for breath: the notes run into each other, with a quick higher one between."""
    dur = sum(d for _, d in notes)
    n = nsec(dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for r, a in ((0.5, 0.5), (1.0, 0.34)):
        out += a * signal.sawtooth(g.TWO_PI * hz * r * t * (1 + 0.0012 * np.sin(4.3 * t + r)), 0.4)
    f = np.zeros(n)
    at = 0
    for r, d in notes:
        c = nsec(d)
        f[at:at + c] = hz * r
        f[at:at + nsec(0.035)] = hz * r * 1.5
        at += c
    f[at:] = f[at - 1]
    out += 0.6 * signal.sawtooth(g.TWO_PI * np.cumsum(f) / SR, 0.2)
    out = g.sos_filter(out, 180, 4200, order=2) * np.minimum(1, t / 0.12) * np.minimum(1, (dur - t) / 0.12)
    return norm(out + 0.02 * g.sos_filter(rng.standard_normal(n), 600, 4000, order=2))


def horn(kind: str, call: int, rng: Rng) -> np.ndarray:
    b = HORNS[kind] * rng.uniform(0.985, 1.015)
    if kind == "pipes":
        return war_pipes(b, [[(2.0, 0.9), (2.25, 0.25), (2.5, 0.9), (3.0, 1.2)], [(3.0, 0.5), (2.5, 0.25), (2.0, 0.5), (2.25, 0.25), (2.0, 1.3)], [(2.0, 0.3), (2.5, 0.3), (3.0, 0.3), (3.33, 0.3), (3.0, 1.5)]][call], rng)
    if kind in ("conch", "willow", "reed", "nafir"):
        seq = {"conch": [[(b, 2.6, 0.9)], [(b, 0.9, 0.8), (0, 0.25, 0), (b, 1.9, 1.0)], [(b, 0.5, 0.8), (b * 1.06, 1.9, 1.0), (b, 0.5, 0.7)]],
               "willow": [[(b, 0.6, 0.7), (b * 1.5, 0.5, 0.9), (b * 1.25, 1.5, 0.85)], [(b * 1.5, 1.0, 0.9), (b * 1.25, 0.35, 0.8), (b, 1.3, 0.75)], [(b * 1.25, 0.35, 0.8), (b * 1.5, 0.35, 0.9), (b * 1.75, 1.6, 0.95)]],
               "reed": [[(b, 2.8, 0.9)], [(b * 1.12, 1.1, 0.9), (b, 1.9, 0.95)], [(b, 1.0, 0.85), (0, 0.3, 0), (b, 1.0, 0.9), (0, 0.3, 0), (b, 1.0, 0.95)]],
               "nafir": [[(b, 0.16, 0.8), (b, 0.16, 0.85), (b * 1.5, 2.0, 1.0)], [(b * 1.5, 1.6, 1.0), (b * 1.33, 0.2, 0.85), (b, 1.0, 0.85)], [(b * 1.5, 0.14, 0.85), (b * 1.5, 0.14, 0.85), (b * 1.5, 0.14, 0.9), (b * 2, 1.9, 1.0)]]}[kind][call]
        return brass(seq, kind, rng)
    if kind == "brass":
        seq = [[(b, 0.24, 0.8), (b * 1.5, 0.24, 0.85), (b * 2, 1.3, 1.0)], [(b * 1.5, 0.18, 0.8), (b * 1.5, 0.18, 0.8), (b * 1.5, 0.18, 0.85), (b * 2, 1.1, 1.0), (0, 0.15, 0), (b * 1.5, 0.9, 0.8)],
               [(b * 2, 0.7, 1.0), (b * 1.5, 0.5, 0.8), (b, 1.3, 0.75)]][call]
    elif kind == "bone":
        seq = [[(b, 1.9, 1.0)], [(b, 0.35, 0.9), (0, 0.1, 0), (b, 0.35, 0.95), (0, 0.1, 0), (b * 1.06, 1.3, 1.0)], [(b * 1.5, 0.5, 0.9), (b, 1.6, 1.0)]][call]
    else:
        seq = [[(b, 2.3, 0.95)], [(b, 0.8, 0.8), (b * 1.5, 1.7, 1.0)], [(b, 0.55, 0.9), (0, 0.16, 0), (b, 0.55, 0.9), (0, 0.16, 0), (b, 1.5, 1.0)]][call]
    return brass(seq, kind, rng)


def drum(kind: str, rng: Rng) -> np.ndarray:
    out = blank(1.1)
    f = {"war": 62.0, "skin": 118.0}[kind] * rng.uniform(0.97, 1.03)
    long_ = {"war": 0.24, "skin": 0.12}[kind]
    put(out, modes(1.0, [f, f * 1.59, f * 2.14, f * 2.65, f * 3.2], [long_, long_ * 0.6, long_ * 0.4, long_ * 0.3, long_ * 0.2], rng, drift=0.006), 0, 0.9)
    put(out, thud(f * 2.1, f, 0.2, rng, 1.5, 0.2), 0, 0.8)
    put(out, burst(0.05, 300, 3200, 0.009, rng), 0, 0.35)
    return out


def call(people: str, rng: Rng) -> np.ndarray:
    """One stroke (or one breath) of what a people without church bells tells its hours with. What each is made of is in cues()."""
    if people == "fjordfolk":                            # a long horn from the headland, one held breath, not a war cry
        b = HORNS["lur"] * rng.uniform(0.99, 1.01)
        return brass([(b, 0.5, 0.55), (b * 1.5, 2.6, 0.62)], "lur", rng)
    if people == "short":                                # the same horn, one short breath
        return brass([(HORNS["lur"] * 1.5, 0.62, 0.8)], "lur", rng)
    rows = {"clanfolk": (1.6, [(612, 0.16, 1.0), (1040, 0.24, 0.9), (1655, 0.19, 0.6), (2480, 0.12, 0.4), (3900, 0.05, 0.2)]),          # folded iron, no cast bell: quick and cracked
            "wellfolk": (6.0, [(311, 1.9, 1.0), (312.4, 1.8, 0.7), (851, 1.1, 0.5), (1610, 0.55, 0.22), (2580, 0.2, 0.08)]),                # a bronze bowl on water
            "hedgefolk": (1.0, [(498, 0.10, 1.0), (733, 0.13, 0.8), (1322, 0.08, 0.5), (2210, 0.04, 0.25)]),                                 # a copper pan, hung, and a wooden spoon
            "forgefolk": (5.0, [(205, 1.5, 0.9), (565, 1.25, 1.0), (1108, 0.8, 0.6), (1831, 0.42, 0.35), (2735, 0.2, 0.2)]),                # a hung iron bar
            "goblin_warren": (0.8, [(377, 0.05, 0.8), (911, 0.10, 1.0), (1467, 0.08, 0.8), (2633, 0.05, 0.5), (4100, 0.03, 0.3)]),           # a pot lid
            "canopy_kin": (0.9, [(147, 0.10, 1.0), (402, 0.05, 0.5), (760, 0.02, 0.25)])}                                                    # a slit log
    if people == "steppe_riders":                        # one great skin on a frame: the whole camp has it under its feet
        out = blank(1.6)
        f = 76.0 * rng.uniform(0.98, 1.02)
        put(out, modes(1.5, [f, f * 1.59, f * 2.14, f * 2.65], [0.34, 0.2, 0.13, 0.09], rng, drift=0.006), 0, 0.9)
        put(out, thud(f * 2.0, f, 0.24, rng, 1.5, 0.2), 0, 0.8)
        put(out, burst(0.05, 200, 1900, 0.010, rng), 0, 0.3)
        return out
    dur, row = rows[people]
    out = blank(dur)
    put(out, modes(dur - 0.02, [f for f, _, _ in row], [d for _, d, _ in row], rng, [a for _, _, a in row], drift=0.004), 0, 0.9)
    stick = {"clanfolk": (1200, 7000, 0.003), "wellfolk": (250, 1500, 0.012), "hedgefolk": (500, 3600, 0.005), "forgefolk": (900, 7500, 0.004), "goblin_warren": (1200, 8000, 0.004), "canopy_kin": (250, 1700, 0.007)}[people]
    put(out, burst(0.05, *stick, rng), 0, 0.5)
    if people == "hedgefolk":                            # the spoon itself, and the pan swings back on it
        for at, a in ((0.0, 0.7), (0.19, 0.25)):
            put(out, modes(0.1, [870, 1930], [0.012, 0.006], rng), at, a)
    if people == "wellfolk":                             # drops, as it is struck
        for at in (0.35, 0.62, 1.1):
            put(out, g.minnaert_bubble(rng.uniform(700, 1300), 0.05), at + rng.uniform(0, 0.1), 0.08)
    return out


def alarm(what: str, rng: Rng) -> np.ndarray:
    if what == "pipes":                                  # a drone and three quick notes over it
        n = nsec(3.0)
        t = np.arange(n) / SR
        out = np.zeros(n)
        for hz, a in ((117.0, 0.5), (233.0, 0.35)):
            out += a * signal.sawtooth(g.TWO_PI * hz * t * (1 + 0.001 * np.sin(5 * t)), 0.4)
        chant = np.repeat([466, 587, 466, 587, 466, 698, 587, 466], nsec(3.0) // 8 + 1)[:n]
        out += 0.6 * signal.sawtooth(g.TWO_PI * np.cumsum(chant) / SR, 0.2)
        return norm(g.sos_filter(out, 200, 4200, order=2) * np.minimum(1, t / 0.08) * np.minimum(1, (3.0 - t) / 0.1))
    if what == "shout":
        return shout(rng, rng.uniform(120, 220), rng.uniform(0.95, 1.15), rng.uniform(0.8, 1.2))
    out = blank(1.4)                                     # iron on iron, quick to tell from a smith's work: no hot metal under it
    put(out, modes(1.3, [935, 2110, 3480, 5230], [0.4, 0.34, 0.2, 0.1], rng, drift=0.008), 0, 0.8)
    put(out, burst(0.03, 1500, 9000, 0.004, rng), 0, 0.7)
    return out


# ------------------------------------------------------------------ the list: name, how, seconds told, level

def cues() -> list[dict]:
    """Every cue: name, `make` (a list naming the function and its words), loudness, prompt, category, covers."""
    out: list[dict] = []

    def add(base: str, count: int, make: list, lufs: float, prompt: str, cat: str, covers: list | None = None, kind: str = "sfx", peak: float = -2.5, q: float = 3.0) -> None:
        for i in range(count):
            out.append({"name": f"{base}_{i + 1}" if count > 1 or kind == "sfx" else base, "make": make, "lufs": lufs, "prompt": prompt, "category": cat,
                        "covers": covers or [], "kind": kind, "peak": peak, "q": q, "i": i})

    words = {"stone": "laid stone", "wood": "floor boards", "dirt": "beaten earth", "mud": "mud that holds the sole", "metal": "an iron grating", "glass": "broken glass", "cloth": "a rug", "grass": "turf",
             "water": "water over the foot", "snow": "snow", "sand": "sand", "gravel": "gravel", "leaves": "dry leaves"}
    for gr in GROUNDS:
        few = gr in FEW
        for wn, w in (("light", 0.0), ("common", 1.0), ("heavy", 2.0)):
            if few and wn != "common":
                continue
            add(f"pe_step_{gr}_{wn}", 4 if wn != "common" else 5, ["step", gr, w, "walk"], {"light": -33.0, "common": -29.0, "heavy": -26.0}[wn], f"A {wn} step on {words[gr]}, heel then toe", "surface", [f"step:{gr}:{wn}"])
        add(f"pe_run_{gr}", 4, ["step", gr, 1.0, "run"], -25.0, f"A running foot on {words[gr]}", "surface", [f"run:{gr}"])
        add(f"pe_land_{gr}", 4 if not few else 4, ["step", gr, 1.0, "land"], -21.0, f"Two feet come down on {words[gr]}", "surface", [f"land:{gr}"])
    add("pe_pull_mud", 4, ["pull"], -29.0, "Mud lets go of a boot: it sucks, rises and pops", "surface", ["pull:mud"])
    for w_, p in (("leather", "straps and a jerkin creak"), ("mail", "rings of mail"), ("plate", "plates knock together"), ("pack", "a loaded pack shifts")):
        add(f"pe_gear_{w_}", 5, ["gear", w_], -33.0, f"With a step: {p}", "surface", [f"gear:{w_}"])

    for m in STRUCK:
        for w_ in WEAPONS:
            add(f"pe_hit_{w_}_{m}", 3, ["struck", m, w_], -19.0 if m not in ("cloth", "earth") else -21.0, f"{w_} on {m}", "combat", [f"hit:{w_}:{m}"], peak=-1.5)
    for m in ("flesh", "wood", "shield", "earth", "stone"):
        add(f"pe_arrow_{m}", 4, ["arrow", m], -21.0, f"An arrow strikes {m}", "combat", [f"arrow:{m}"], peak=-1.5)
    add("pe_weight", 4, ["weight_layer"], -20.0, "The weight behind a hard blow", "combat")
    add("pe_fall", 4, ["fall"], -21.0, "A body goes down", "combat")

    for m in BREAKS:
        add(f"pe_break_{m}", 3, ["breaking", m], -18.0, f"Something of {m} breaks and falls", "matter", [f"break:{m}"], peak=-1.5)
    for m in BURNS:
        add(f"pe_burn_{m}", 4, ["burning", m], -25.0, f"Fire eats {m}, three seconds", "matter", [f"burn:{m}"], peak=-3.0, q=2.5)
    for c in SURFACE:
        out.append({"name": c, "make": ["surface", c], "lufs": {"step": -27.0, "land": -21.0, "clin": -23.0, "rust": -29.0}.get(c[:4], -19.0), "prompt": f"The surface's own cue: {c.replace('_', ' ')}", "category": "surface",
                    "covers": [f"surface:{c}"], "kind": "sfx", "peak": -2.0, "q": 3.0, "i": 0})

    # What the game asks for by an old name and had no file: made by ProceduralFoley in the frame that asked, 13 to 24 ms each.
    for base, n, mk, l, p in (("water_splash", 3, ["swimmer", "splash"], -19.0, "Somebody goes into the water"), ("water_submerge", 2, ["swimmer", "submerge"], -23.0, "His head goes under"),
                              ("water_surface", 3, ["swimmer", "surface"], -22.0, "He comes up out of the water"), ("actor_skeleton_hurt", 3, ["bones", "struck"], -20.0, "A skeleton is struck: a clack and a rattle"),
                              ("actor_skeleton_death", 2, ["bones", "fall"], -19.0, "A skeleton comes apart on the floor")):
        add(base, n, mk, l, p, "combat" if mk[0] == "bones" else "surface", [f"cue:{base}"], peak=-2.0)

    for d, n, l in (("open", 4, -25), ("shut", 4, -21), ("locked", 3, -23), ("gate_open", 2, -20), ("gate_shut", 2, -17), ("hatch_open", 3, -22), ("hatch_shut", 3, -19), ("grate", 3, -21), ("flap", 3, -28), ("knock", 3, -22)):
        add(f"pe_door_{d}", n, ["door", d], float(l), f"A door: {d.replace('_', ' ')}", "door", [f"door:{d}"])

    for d, n, l in (("anvil", 6, -19), ("quench", 2, -25), ("stoke", 3, -27), ("sweep", 5, -31), ("hoe", 5, -25), ("spade", 4, -26), ("scythe", 4, -28), ("pell", 4, -22), ("pack", 4, -27), ("saw", 6, -25),
                    ("axe", 5, -20), ("mortar", 5, -29), ("loom", 4, -26), ("well", 3, -27), ("pour", 2, -28), ("plane", 5, -28), ("quern", 4, -27), ("quill", 4, -38), ("mug", 5, -30), ("sew", 3, -40)):
        add(f"pe_tool_{d}", n, ["tool", d], float(l), f"Hands at work: {d}, one stroke", "tool", [f"tool:{d}"])

    for i in range(36):
        out.append({"name": f"pe_babble_{i + 1}", "make": ["babble"], "lufs": -27.0, "prompt": "Someone speaks a few syllables without words, a throat of their own", "category": "crowd", "covers": ["crowd:voice"], "kind": "sfx", "peak": -4.0,
                    "q": 2.0, "i": i})
    add("pe_laugh", 6, ["laugh"], -26.0, "Someone laughs", "crowd", ["crowd:laugh"], peak=-4.0, q=2.0)
    add("pe_cheer", 3, ["cheer"], -22.0, "A few dozen people cheer", "crowd", ["crowd:cheer"], peak=-3.0, q=2.0)
    for nm, sec, talk, near, tag, ex, l, p in (("10", 23.0, 2.6, 0.9, "crowd", "", -28, "ten people talk"), ("30", 29.0, 7.0, 0.6, "crowd", "", -26, "thirty people talk"), ("100", 30.0, 22.0, 0.35, "crowd", "", -24, "a hundred people"),
                                              ("market", 29.0, 11.0, 0.5, "crowd", "market", -24, "market day: buyers, hawkers, crates"), ("inn", 27.0, 7.0, 0.8, "inn", "inn", -25, "an inn at evening: talk, mugs, laughter"),
                                              ("council", 26.0, 2.1, 0.5, "crowd", "", -29, "a council: one speaks, some murmur"), ("battle", 29.0, 4.0, 0.3, "crowd", "battle", -20, "a battle: shields, shouting")):
        add(f"pe_crowd_{nm}", 1, ["crowd", sec, talk, near, tag, ex], float(l), f"Without words, a loop: {p}", "crowd", [f"crowd:{nm}"], "loop", -4.0, 2.0)
    for nm, sec, talk, p in (("few", 28.4, 1.15, "two or three who stand together"), ("some", 27.6, 2.4, "half a dozen who stand together")):
        add(f"pe_murmur_{nm}", 1, ["crowd", sec, talk, 0.9, "crowd", "low"], -29.0, f"A low murmur without a word, a loop: {p}", "crowd", [f"murmur:{nm}"], "loop", -4.0, 2.0)
    add("pe_march", 1, ["march", 25.2, 26], -22.0, "A host on the road, a loop: feet, harness, carts", "war", ["war:march"], "loop", -4.0, 2.0)

    for nm, hz, dur in (("small", 740.0, 5.0), ("town", 392.0, 8.0), ("great", 196.0, 9.9)):
        add(f"pe_bell_{nm}", 3, ["bell", hz, dur, 0.0], -17.0, f"A {nm} bell, one stroke", "bell", [f"bell:{nm}"], peak=-2.0, q=2.5)
        add(f"pe_toll_{nm}", 2, ["bell", hz, dur, 0.62], -20.0, f"A {nm} bell with a leathered clapper, one stroke", "bell", [f"toll:{nm}"], peak=-2.0, q=2.5)
    for h in HORNS:
        for c in range(3):
            out.append({"name": f"pe_horn_{h}_{c + 1}", "make": ["horn", h, c], "lufs": -17.0, "prompt": f"A war horn ({h}), call {c + 1}", "category": "war", "covers": [f"horn:{h}"], "kind": "sfx", "peak": -2.0, "q": 3.0, "i": c})
    for who, what, n, l in (("fjordfolk", "a long horn, one held breath", 2, -20.0), ("short", "a long horn, one short breath", 2, -19.0), ("clanfolk", "a hand bell of folded iron", 3, -20.0), ("steppe_riders", "a great skin drum", 3, -19.0),
                            ("wellfolk", "a bronze bowl that floats, struck once", 3, -21.0), ("canopy_kin", "a hollow log with a slit", 3, -19.0), ("hedgefolk", "a hung copper pan and a wooden spoon", 3, -21.0),
                            ("forgefolk", "a hung iron bar", 3, -19.0), ("goblin_warren", "a pot lid", 3, -19.0)):
        add(f"pe_call_{who}", n, ["call", who], l, f"What tells the hour where there are no church bells: {what}", "bell", [f"call:{who}"], peak=-2.0, q=2.5)
    for d in ("war", "skin"):
        add(f"pe_drum_{d}", 4, ["drum", d], -18.0, f"One stroke on a {d} drum", "war", [f"drum:{d}"], peak=-2.0)
    add("pe_alarm_iron", 3, ["alarm", "iron"], -18.0, "Iron struck on iron to call help", "bell", ["alarm:iron"], peak=-2.0)
    add("pe_alarm_pipes", 1, ["alarm", "pipes"], -20.0, "Pipes call help", "bell", ["alarm:pipes"], peak=-3.0)
    add("pe_alarm_shout", 4, ["alarm", "shout"], -20.0, "Someone shouts for help, no word", "bell", ["alarm:shout"], peak=-3.0)
    return out


def make(c: dict) -> np.ndarray:
    """The samples of one cue, at its level."""
    fn, *a = c["make"]
    rng = k.rng(c["name"])
    if fn in ("crowd", "march"):
        sec = float(a[0])

        def body(n: int) -> np.ndarray:
            s = n / SR
            return crowd(c["name"], s, a[1], a[2], a[3], a[4]) if fn == "crowd" else march(s, a[1], rng)
        # (a march closes on its own beat: 25.2 s is 45 steps of 0.56 s)
        x = np.mean(k.loop(body, sec), axis=1)
        jumps = [(k.seam(np.roll(x, -i * SR // 4))["jump_db"], i) for i in range(int(sec) * 4)]
        x = np.roll(x, -min(jumps)[1] * SR // 4)         # a round thing begins anywhere: where it is as loud before as after
        return finish(x, c, False)
    if fn == "babble":
        hz, tr = person(rng)
        x = phrase(rng, hz, tr, int(rng.integers(2, 8)), "low" if rng.random() < 0.25 else "talk")
    elif fn == "laugh":
        hz, tr = person(rng)
        x = phrase(rng, hz, tr, int(rng.integers(3, 7)), "laugh")
    elif fn == "cheer":
        x = blank(2.4)
        for _ in range(34):
            hz, tr = person(rng)
            put(x, lowpass(shout(rng, hz * 0.85, tr, rng.uniform(0.7, 1.6)), rng.uniform(1500, 4200)), rng.uniform(0, 0.7), rng.uniform(0.2, 0.7))
        x *= np.minimum(1, (2.4 - np.arange(x.size) / SR) / 0.5)
    else:
        x = {"step": step, "pull": pull, "gear": gear, "struck": struck, "arrow": arrow, "weight_layer": weight_layer, "fall": fall, "door": door, "tool": tool, "bell": bell, "horn": horn, "drum": drum, "call": call, "alarm": alarm, "breaking": breaking, "burning": burning, "surface": surface, "swimmer": swimmer, "bones": bones}[fn](*a, rng)
    return finish(x, c, True)


BODY = {"surface": 0.62, "combat": 0.72, "door": 0.5, "tool": 0.5}     # how much of the lowest octave is taken out


def finish(x: np.ndarray, c: dict, one_shot: bool) -> np.ndarray:
    x = np.nan_to_num(x)
    if c["category"] in BODY:                            # what a blow was struck on is told by the middle, not by the boom
        x = x - BODY[c["category"]] * signal.sosfiltfilt(signal.butter(1, 170.0 / (0.5 * SR), output="sos"), np.concatenate((np.zeros(400), x)))[400:]
    if one_shot:
        x = tail(g.sos_filter(np.concatenate((np.zeros(64), x)), 28.0, None, order=2)[64:], -58.0 if c["category"] == "bell" else -52.0)
        x[:24] *= np.linspace(0, 1, 24)
    n = x.size
    pad = np.concatenate((x, np.zeros(max(0, nsec(0.41) - n))))
    y = np.mean(k.level(pad, c["lufs"], c["peak"]), axis=1)[:n] * math.sqrt(2.0)
    a = np.abs(y)                                        # (in one channel the peak stands 3 dB higher than in two)
    y = np.where(a > 0.6, np.sign(y) * (0.6 + 0.27 * np.tanh((a - 0.6) / 0.27)), y)
    if one_shot:                                         # level() takes the mean away: no step at either end
        f = min(200, n // 6)
        y[-f:] *= np.linspace(1, 0, f)
        y[:16] *= np.linspace(0, 1, 16)
    return y


def one(c: dict) -> tuple[str, int, float]:
    x = make(c)
    b = k.write(k.stereo(x), OUT / f"{c['name']}.ogg", c["q"], mono=True)
    return c["name"], b, x.size / SR


def write_manifest(rows: list[dict], seconds: dict) -> None:
    k.manifest(MANIFEST, "Sounds of people (cloud AU, lane people): steps, blows, doors, tools, crowds, bells, horns. Made by tools/audio_synth/people_sounds.py; played by "
               "game/audio/world/people_voice.gd after data/audio/people.json. Kept beside sounds.json so that the pinned catalogue of 146 is unchanged.",
               [{"name": c["name"], "kind": c["kind"], "seconds": round(seconds[c["name"]], 2), "prompt": c["prompt"] + ", close, no music", "category": c["category"], "priority": 2, "covers": c["covers"], "ext": "ogg",
                 "generator": "tools/audio_synth/people_sounds.py"} for c in rows])


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--only", nargs="*", default=[""])
    ap.add_argument("--manifest", action="store_true")
    ap.add_argument("--jobs", type=int, default=2)
    a = ap.parse_args(argv)
    rows = cues()
    names = [c["name"] for c in rows]
    assert len(set(names)) == len(names), "a name twice"
    secs = {s["name"]: s["seconds"] for s in json.loads(MANIFEST.read_text(encoding="utf-8"))["sounds"]} if MANIFEST.exists() else {}
    if not a.manifest:
        todo = [c for c in rows if c["name"].startswith(tuple(a.only))]
        with ProcessPoolExecutor(a.jobs) as ex:
            for i, (n, b, s) in enumerate(ex.map(one, todo, chunksize=4)):
                secs[n] = s
                if i % 50 == 0:
                    print(i, n, b, flush=True)
    if all(n in secs for n in names):
        write_manifest(rows, secs)
    print(len(rows), "cues,", sum((OUT / f"{n}.ogg").stat().st_size for n in names if (OUT / f"{n}.ogg").exists()), "bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
