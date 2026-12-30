"""The loops of the places (lane AU places): wind by what it blows through, water, insects, weather, a town from afar, and
the air under ground. Each is `fn(n, r)`: n samples of stereo from the cue's own seeded stream; place_sounds.py closes the
loop, sets the loudness and writes the file. The lengths in LOOPS are all different, so that two layers never line up.
"""
from __future__ import annotations

import math

import numpy as np
from scipy import signal

import animal_voices as av
import generate_sfx_pack as g

SR = g.SR
TAU = 2.0 * math.pi
Rng = np.random.Generator


# ------------------------------------------------------------------------------------------------ what all are made of
def slow(n: int, r: Rng, hz: float, lo: float = 0.0, hi: float = 1.0, sharp: float = 1.0) -> np.ndarray:
    """A line that wanders between lo and hi, about `hz` turns a second, never the same twice. `sharp` > 1: mostly low."""
    m = max(8, int(n / SR * hz * 4) + 8)
    p = r.uniform(0.0, 1.0, m)
    p = np.convolve(p, [0.25, 0.5, 0.25], "same")
    p = (p - p.min()) / max(1e-9, p.max() - p.min())
    x = np.linspace(1.0, m - 2.0, n)
    i = x.astype(int)
    u = x - i
    u = u * u * (3.0 - 2.0 * u)
    return lo + (hi - lo) * (p[i] * (1.0 - u) + p[i + 1] * u) ** sharp


def noise(n: int, r: Rng, color: str, lo: float | None, hi: float | None, width: float = 0.8, order: int = 2) -> np.ndarray:
    y = g.sos_filter(g.stereo_colored_noise(n, color, r, width), lo, hi, order)
    return y / (float(np.std(y)) + 1e-12)


def shape(x: np.ndarray, gain, win: int = 2048) -> np.ndarray:
    """A filter that moves: gain(f [bins,1], t [1,frames] seconds) -> linear gains."""
    out = np.empty_like(x)
    for c in range(x.shape[1]):
        f, t, z = signal.stft(x[:, c], SR, nperseg=win, noverlap=win * 3 // 4)
        _, y = signal.istft(z * gain(f[:, None], t[None, :]), SR, nperseg=win, noverlap=win * 3 // 4)
        out[:, c] = np.pad(y, (0, max(0, x.shape[0] - y.size)))[: x.shape[0]]
    return out / (float(np.std(out)) + 1e-12)


def peak(f: np.ndarray, at, q: float) -> np.ndarray:
    return 1.0 / (1.0 + ((f - at) * q / np.maximum(at, 1.0)) ** 2)


def at_frames(line: np.ndarray, t: np.ndarray) -> np.ndarray:
    return line[np.clip((t * SR).astype(int), 0, line.size - 1)]


def spray(n: int, r: Rng, grains: list[np.ndarray], per_s: float, env: np.ndarray | None = None, soft: float = 0.25,
          spread: float = 0.9) -> np.ndarray:
    """Many small sounds at random moments and places: each grain convolved with its own train of impulses."""
    out = np.zeros((n, 2))
    for gr in grains:
        k = r.poisson(per_s * n / SR / len(grains))
        if k == 0:
            continue
        at = r.integers(0, n, k)
        a = r.uniform(0.0, 1.0, k) ** 2 * (1.0 - soft) + soft
        if env is not None:
            a = a * env[at]
        pan = (r.uniform(-spread, spread, k) + 1.0) * math.pi / 4
        tr = np.zeros((n, 2))
        np.add.at(tr, (at, 0), a * np.cos(pan))
        np.add.at(tr, (at, 1), a * np.sin(pan))
        out += signal.fftconvolve(tr, gr[:, None], axes=0)[:n]
    return out


def ping(f: float, s: float, r: Rng, rise: float = 0.0, over: tuple = (), a: float = 0.0008) -> np.ndarray:
    t = np.arange(int(s * 5 * SR)) / SR
    ph = TAU * f * (t + rise * s * (1.0 - np.exp(-t / s)))
    y = np.sin(ph + r.uniform(0, TAU))
    for k, amp in over:
        y = y + amp * np.sin(ph * k + r.uniform(0, TAU))
    return y * np.exp(-t / s) * (1.0 - np.exp(-t / a))


def tick(lo: float, hi: float, s: float, r: Rng) -> np.ndarray:
    m = max(48, int(s * 6 * SR))
    y = g.sos_filter(r.standard_normal(m), lo, hi, 2) * np.exp(-np.arange(m) / (s * SR))
    return y / (float(np.max(np.abs(y))) + 1e-9)


def hall(x: np.ndarray, rt: float, wet: float, r: Rng, damp: float = 3500.0, pre: float = 0.02) -> np.ndarray:
    """A room of `rt` seconds round the sound: noise that dies away, the highs sooner."""
    m = int(rt * 1.1 * SR)
    t = np.arange(m)[:, None] / SR
    ir = r.standard_normal((m, 2)) * 10.0 ** (-3.0 * t / rt)
    ir = 0.6 * g.sos_filter(ir, 90.0, damp, 2) + 0.4 * g.sos_filter(ir, 90.0, damp * 0.4, 2)
    ir[: int(0.01 * SR)] *= np.linspace(0, 1, int(0.01 * SR))[:, None]
    ir = np.vstack((np.zeros((int(pre * SR), 2)), ir))
    ir /= math.sqrt(float(np.sum(ir ** 2)) / 2)
    return x * (1.0 - 0.6 * wet) + signal.fftconvolve(x, ir, axes=0)[: x.shape[0]] * wet


def put(out: np.ndarray, s: np.ndarray, t: float, pan: float = 0.0, gain: float = 1.0) -> None:
    g.add_mono(out, s, t, pan, gain)


# ------------------------------------------------------------------------------------------------ wind
def _wind(n: int, r: Rng, color: str, lo: float, hi: float, swell: float, hz: float = 0.16, width: float = 0.85) -> tuple:
    """Air and its own slow breath (the big gusts are the game's: the rule turns the layer up and down)."""
    y = noise(n, r, color, lo, hi, width)
    e = slow(n, r, hz, 1.0 - swell, 1.0)
    e2 = 0.75 * e + 0.25 * np.roll(e, int(0.35 * SR))      # it comes over from one side
    y[:, 0] *= e
    y[:, 1] *= e2
    return y, e


def wind_leaf(n: int, r: Rng) -> np.ndarray:
    y, e = _wind(n, r, "pink", 260, 5200, 0.55, 0.22)
    y = shape(y, lambda f, t: 0.35 + peak(f, 1500 + 900 * at_frames(e, t), 1.3))
    leaves = spray(n, r, [tick(1800, 7500, r.uniform(0.004, 0.012), r) for _ in range(12)], 420, e ** 2)
    return 0.7 * y + 0.55 * leaves / np.std(leaves) + 0.35 * noise(n, r, "brown", 60, 260) * e[:, None]


def wind_needle(n: int, r: Rng) -> np.ndarray:                # the sough: no single leaf, one long breath
    y, e = _wind(n, r, "pink", 180, 3600, 0.6, 0.13)
    y = shape(y, lambda f, t: 0.10 + peak(f, 520 + 620 * at_frames(e, t), 1.9) + 0.35 * peak(f, 2300 + 500 * at_frames(e, t), 3.0))
    return y * (0.4 + 0.6 * e[:, None]) + 0.4 * noise(n, r, "brown", 50, 200)


def wind_grass(n: int, r: Rng) -> np.ndarray:
    y, e = _wind(n, r, "white", 1900, 9500, 0.7, 0.35, 1.0)
    runs = slow(n, r, 1.6, 0.35, 1.0)
    return y * (runs * e)[:, None] + 0.5 * noise(n, r, "pink", 160, 900) * slow(n, r, 0.2, 0.4, 1.0)[:, None]


def wind_reed(n: int, r: Rng) -> np.ndarray:                  # dry stems that knock and rasp
    y, e = _wind(n, r, "white", 1300, 6500, 0.75, 0.3, 1.0)
    k = [ping(r.uniform(650, 1900), r.uniform(0.004, 0.011), r, over=((2.6, 0.5),)) for _ in range(14)]
    knock = spray(n, r, k, 38, e ** 3)
    return y * e[:, None] * 0.8 + 0.9 * knock / np.std(knock) * 0.5 + 0.4 * noise(n, r, "pink", 200, 700)


def wind_rock(n: int, r: Rng) -> np.ndarray:                  # it breaks on edges: low, with a hollow that comes and goes
    y, e = _wind(n, r, "brown", 60, 1800, 0.55, 0.15)
    hole = slow(n, r, 0.1, 240, 430)
    moan = shape(noise(n, r, "pink", 120, 1200, 0.5), lambda f, t: peak(f, at_frames(hole, t), 16))
    return y + 0.42 * moan * (slow(n, r, 0.12, 0, 1, 2.2) * e)[:, None] + 0.12 * noise(n, r, "white", 1500, 6000) * (e ** 2)[:, None]


def wind_dune(n: int, r: Rng) -> np.ndarray:                  # sand that runs over the crest
    y, e = _wind(n, r, "white", 3200, 12000, 0.85, 0.24, 1.0)
    grain = spray(n, r, [tick(4000, 13000, r.uniform(0.0006, 0.002), r) for _ in range(8)], 1500, e ** 2)
    return 0.6 * y * e[:, None] + 0.35 * grain / np.std(grain) + 0.55 * noise(n, r, "brown", 50, 420) * slow(n, r, 0.1, 0.5, 1)[:, None]


def wind_canyon(n: int, r: Rng) -> np.ndarray:                # a long throat: a few notes the walls keep
    y, e = _wind(n, r, "pink", 70, 2200, 0.6, 0.12, 0.6)
    drift = slow(n, r, 0.07, 0.94, 1.07)
    def walls(f, t):
        d = at_frames(drift, t)
        return 0.10 + peak(f, 146 * d, 13) + 0.7 * peak(f, 231 * d, 16) + 0.45 * peak(f, 377 * d, 18) + 0.2 * peak(f, 640 * d, 14)
    return hall(shape(y, walls) * e[:, None], 2.6, 0.5, r, 1800.0, 0.06)


def wind_ice(n: int, r: Rng) -> np.ndarray:                   # thin and high, over a hard skin
    y, e = _wind(n, r, "white", 700, 7000, 0.7, 0.2)
    p, q = slow(n, r, 0.16, 1150, 1900), slow(n, r, 0.12, 2300, 3300)
    y = shape(y, lambda f, t: 0.10 + 0.8 * peak(f, at_frames(p, t), 20) + 0.5 * peak(f, at_frames(q, t), 26))
    rime = spray(n, r, [tick(6000, 14000, 0.0009, r) for _ in range(6)], 260, e ** 2)
    return y * (e ** 1.5)[:, None] + 0.25 * rime / np.std(rime) + 0.5 * noise(n, r, "brown", 60, 300)


def wind_bare(n: int, r: Rng) -> np.ndarray:                  # winter branches: a hiss of twigs, wood that rubs
    y, e = _wind(n, r, "pink", 300, 2600, 0.65, 0.2)
    out = shape(y, lambda f, t: 0.2 + peak(f, 700 + 500 * at_frames(e, t), 3.0)) * e[:, None]
    for _ in range(int(n / SR / 5.0)):
        put(out, creak(r, r.uniform(0.35, 0.9), r.uniform(190, 420)), r.uniform(0, n / SR), r.uniform(-0.8, 0.8), r.uniform(0.4, 1.0))
    twigs = spray(n, r, [tick(1500, 5200, 0.004, r) for _ in range(8)], 14, e ** 2)
    return out + 0.8 * twigs


def creak(r: Rng, s: float, hz: float) -> np.ndarray:
    """Wood that sticks and slips: a train of small knocks whose rate climbs and falls, through the body of the beam."""
    n = int(s * SR)
    u = np.arange(n) / n
    rate = hz * 0.14 * (0.6 + 0.8 * np.sin(math.pi * u) + 0.25 * np.interp(u, np.linspace(0, 1, 7), r.uniform(-1, 1, 7)))
    ph = np.cumsum(np.maximum(rate, 4.0)) / SR
    hit = np.diff(np.floor(ph), prepend=0.0) * r.uniform(0.6, 1.0, n)
    body = np.zeros(int(0.05 * SR))
    for k, a in ((1.0, 1.0), (2.3, 0.6), (3.9, 0.35)):
        b = a * ping(hz * k, 0.010 / k ** 0.5, r)[: body.size]
        body[: b.size] += b
    y = signal.fftconvolve(hit, body)[:n] * np.sin(math.pi * u) ** 0.7
    return y / (float(np.max(np.abs(y))) + 1e-9)


def wind_gale(n: int, r: Rng) -> np.ndarray:                  # the weight of a storm: felt more than heard
    y, e = _wind(n, r, "brown", 35, 900, 0.5, 0.3)
    b, _ = _wind(n, r, "pink", 300, 3000, 0.7, 0.45)
    h = slow(n, r, 0.22, 380, 760)
    howl = shape(noise(n, r, "pink", 200, 1800, 0.5), lambda f, t: peak(f, at_frames(h, t), 11))
    return y + 0.35 * b * e[:, None] + 0.3 * howl * (e ** 3)[:, None]


def wind_dead(n: int, r: Rng) -> np.ndarray:                  # air with nothing in it to rustle
    y, e = _wind(n, r, "brown", 40, 700, 0.7, 0.09, 0.4)
    h = slow(n, r, 0.06, 98, 131)
    low = shape(noise(n, r, "pink", 50, 500, 0.3), lambda f, t: peak(f, at_frames(h, t), 22) + 0.5 * peak(f, 1.5 * at_frames(h, t), 26))
    return y * e[:, None] + 0.55 * low * slow(n, r, 0.08, 0.1, 1, 1.5)[:, None]


def wind_high(n: int, r: Rng) -> np.ndarray:                  # the open sky under one's feet
    y, e = _wind(n, r, "white", 900, 11000, 0.5, 0.1, 1.0)
    up = slow(n, r, 0.12, 1.0, 1.8)
    y = shape(y, lambda f, t: 0.15 + 0.6 * peak(f, 1400 * at_frames(up, t), 4) + 0.4 * peak(f, 4200 * at_frames(up, t), 5))
    return y * e[:, None] + 0.5 * noise(n, r, "brown", 40, 160)


def still(n: int, r: Rng) -> np.ndarray:                      # open country with no wind: far off, soft, never nothing
    return noise(n, r, "brown", 60, 700, 0.9) * slow(n, r, 0.1, 0.6, 1)[:, None] + 0.10 * noise(n, r, "pink", 900, 5000, 1.0)


# ------------------------------------------------------------------------------------------------ water
def _waves(n: int, r: Rng, every: tuple, low: float, crash: float, fizz: float, rise: float) -> np.ndarray:
    out = np.zeros((n, 2))
    rum, mid, hi = noise(n, r, "brown", 35, 260, 0.6), noise(n, r, "pink", 250, 3200, 0.8), noise(n, r, "white", 2600, 11000, 1.0)
    er, em, eh = np.full(n, 0.12), np.full(n, 0.05), np.full(n, 0.05)
    t = -4.0
    tt = np.arange(n) / SR
    while t < n / SR + 1:
        a = r.uniform(0.45, 1.0)
        d = tt - t
        er += a * np.where(d < 0, np.exp(d / (rise * 1.2)), np.exp(-np.maximum(d, 0) / 1.5))
        em += a * np.where(d < 0, np.exp(d / (rise * 0.28)), np.exp(-np.maximum(d, 0) / 0.95))
        back = d - 0.5
        eh += a * np.where(back < 0, np.exp(back / 0.45), np.exp(-np.maximum(back, 0) / 2.3))
        t += r.uniform(*every)
    out += low * rum * er[:, None] + crash * mid * em[:, None] + fizz * hi * eh[:, None]
    return out


def surf(n: int, r: Rng) -> np.ndarray:
    return _waves(n, r, (5.5, 9.5), 1.0, 0.8, 0.30, 2.0)


def surf_far(n: int, r: Rng) -> np.ndarray:                   # over the flats: one long murmur that lifts and drops
    return g.sos_filter(_waves(n, r, (4.0, 8.0), 1.0, 0.6, 0.1, 3.0), 60, 900, 2)


def lap(n: int, r: Rng) -> np.ndarray:                        # small water against a shore
    e = slow(n, r, 0.9, 0.0, 1.0, 2.0)
    e2 = slow(n, r, 0.7, 0.0, 1.0, 2.2)
    y = noise(n, r, "pink", 250, 1900, 1.0) * np.column_stack((e, e2)) * 0.5
    b = spray(n, r, [ping(r.uniform(320, 1100), r.uniform(0.012, 0.035), r, 0.9) for _ in range(20)], 11, 0.2 + e)
    return y + 0.9 * b + 0.12 * noise(n, r, "brown", 60, 300)


def marsh(n: int, r: Rng) -> np.ndarray:                      # standing water: gas that comes up, slow and singly
    b = np.zeros((n, 2))
    t = 0.0
    while t < n / SR:
        f, pan = r.uniform(140, 520), r.uniform(-0.9, 0.9)
        for i in range(r.integers(1, 6)):
            put(b, g.minnaert_bubble(f * (1 + 0.08 * i), r.uniform(0.04, 0.11)), t + i * r.uniform(0.07, 0.16), pan, r.uniform(0.3, 1.0))
        t += r.exponential(1.1)
    seep = noise(n, r, "pink", 500, 2600, 1.0) * slow(n, r, 0.25, 0.1, 1.0, 2)[:, None]
    return b * 1.2 + 0.10 * seep + 0.10 * noise(n, r, "brown", 50, 260)


def mangrove(n: int, r: Rng) -> np.ndarray:                   # tide between roots: shrimps that snap, mud that pops, a drip
    snap = spray(n, r, [tick(2500, 9000, r.uniform(0.0005, 0.0016), r) for _ in range(10)], 26, slow(n, r, 0.4, 0.2, 1))
    pop = spray(n, r, [ping(r.uniform(260, 800), r.uniform(0.008, 0.02), r, 1.4) for _ in range(12)], 5)
    drip = spray(n, r, [ping(r.uniform(1100, 2300), 0.014, r, 0.5) for _ in range(8)], 2.2)
    slosh = noise(n, r, "pink", 160, 1100, 1.0) * np.column_stack((slow(n, r, 0.45, 0, 1, 2), slow(n, r, 0.4, 0, 1, 2)))
    return 0.8 * snap + pop + 0.5 * drip + 0.32 * slosh


def river(n: int, r: Rng) -> np.ndarray:                      # broad and slow: the whole bank, no single stone
    y = noise(n, r, "pink", 130, 1500, 0.9) * slow(n, r, 0.3, 0.75, 1.0)[:, None]
    b = spray(n, r, [ping(r.uniform(260, 900), r.uniform(0.015, 0.05), r, 0.6) for _ in range(24)], 60, slow(n, r, 0.5, 0.3, 1))
    return y + 0.7 * b / np.std(b) * 0.5 + 0.12 * noise(n, r, "white", 2500, 8000)


def falls_near(n: int, r: Rng) -> np.ndarray:                 # a river that comes down on stone, a few strides off: no single drop, a wall of them
    y = 0.9 * noise(n, r, "brown", 55, 420, 0.7) * slow(n, r, 0.4, 0.8, 1.0)[:, None]            # the weight of it in the pool
    for _ in range(7):                                         # it does not fall in one sheet: strands that thicken and thin, each where it lands
        pan, lo = r.uniform(-0.9, 0.9), r.uniform(280, 900)
        s = noise(n, r, "pink", lo, lo * r.uniform(5, 9), 0.0)[:, 0] * slow(n, r, r.uniform(0.7, 2.2), 0.35, 1.0)
        y += 0.42 * s[:, None] * np.array([math.sqrt(0.5 * (1 - pan)), math.sqrt(0.5 * (1 + pan))])[None, :] * math.sqrt(2.0)
    b = spray(n, r, [ping(r.uniform(140, 620), r.uniform(0.02, 0.06), r, 0.5) for _ in range(26)], 110, slow(n, r, 0.6, 0.5, 1))      # air beaten under and coming up
    h = noise(n, r, "white", 3200, 11000, 0.95) * slow(n, r, 0.35, 0.6, 1.0)[:, None]                                                    # the spray
    return y + 0.4 * b / np.std(b) + 0.2 * h


def falls_far(n: int, r: Rng) -> np.ndarray:                  # the same from a mile of meadow away: air and ground have kept all but the roar
    y = noise(n, r, "brown", 60, 520, 0.45) * slow(n, r, 0.22, 0.82, 1.0)[:, None] + 0.25 * noise(n, r, "pink", 200, 800, 0.5) * slow(n, r, 0.5, 0.6, 1.0)[:, None]
    return hall(y, 1.8, 0.35, r, 900.0, 0.03)


def fountain(n: int, r: Rng) -> np.ndarray:                   # the spring of the oasis: thin, bright, close
    b = spray(n, r, [ping(r.uniform(700, 2600), r.uniform(0.008, 0.028), r, 0.7) for _ in range(30)], 85, slow(n, r, 0.8, 0.5, 1))
    return b / np.std(b) + 0.35 * noise(n, r, "white", 1800, 9000) + 0.2 * noise(n, r, "pink", 300, 900)


def drips(n: int, r: Rng) -> np.ndarray:                      # wet leaves, hours after the rain
    e = slow(n, r, 0.2, 0.3, 1.0)
    a = spray(n, r, [tick(900, 4200, r.uniform(0.002, 0.006), r) for _ in range(12)], 7, e)
    b = spray(n, r, [ping(r.uniform(600, 1700), r.uniform(0.008, 0.02), r, 0.6) for _ in range(10)], 2.4, e)
    return a + b + 0.03 * noise(n, r, "pink", 200, 2500, 1.0)


# ------------------------------------------------------------------------------------------------ small life
def _chirpers(n: int, r: Rng, count: int, hz: tuple, pulses: tuple, pulse_hz: tuple, every: tuple, dur: float) -> np.ndarray:
    out = np.zeros((n, 2))
    secs = n / SR
    for i in range(count):
        f, p, ph, ev = r.uniform(*hz), int(r.integers(pulses[0], pulses[1] + 1)), r.uniform(*pulse_hz), r.uniform(*every)
        m = int(p / ph * SR)
        t = np.arange(m) / SR
        tone = np.sin(TAU * f * t) * np.abs(np.sin(math.pi * ph * t)) ** (1.0 / max(dur, 0.2)) * np.linspace(0.6, 1.0, m)
        near = r.uniform(0.12, 1.0) ** 1.6
        pan = r.uniform(-0.95, 0.95)
        on = slow(n, r, 0.10, -0.5, 1.4)                       # one falls silent, another begins
        t0 = r.uniform(0, ev)
        while t0 < secs:
            a = float(np.clip(on[min(n - 1, int(t0 * SR))], 0, 1))
            if a > 0.02:
                put(out, tone, t0, pan, near * a * r.uniform(0.8, 1.0))
            t0 += ev * r.uniform(0.92, 1.12)
    return out


def crickets(n: int, r: Rng) -> np.ndarray:
    y = _chirpers(n, r, 15, (3900, 5100), (2, 4), (26, 34), (0.36, 0.9), 0.6)
    hush = noise(n, r, "white", 4300, 6500, 1.0) * slow(n, r, 0.12, 0.5, 1)[:, None]
    return y / np.std(y) + 0.22 * hush


def crickets_dry(n: int, r: Rng) -> np.ndarray:                # warm open land: longer trills, lower
    y = _chirpers(n, r, 11, (2700, 3700), (9, 26), (32, 46), (1.1, 2.7), 0.7)
    return y / np.std(y) + 0.15 * noise(n, r, "white", 2800, 5200, 1.0)


def cicadas(n: int, r: Rng) -> np.ndarray:                     # heat: the pulsing saw that swells tree by tree
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for i in range(7):
        c = r.uniform(4200, 7600)
        y = g.sos_filter(r.standard_normal(n), c * 0.86, c * 1.14, 2)
        rate = r.uniform(38, 72)
        y *= 0.25 + np.maximum(0, np.sin(TAU * rate * t + 2.0 * np.sin(TAU * r.uniform(0.2, 0.5) * t))) ** 2
        y *= np.clip(slow(n, r, 0.12, -0.6, 1.3), 0, 1) ** 1.5
        g.add_mono(out, y / (np.std(y) + 1e-9), 0, r.uniform(-0.9, 0.9), r.uniform(0.3, 1.0))
    return out


def grasshoppers(n: int, r: Rng) -> np.ndarray:                # a summer meadow by day: dry short rasps
    out = np.zeros((n, 2))
    for i in range(9):
        c, pan, near = r.uniform(5200, 9500), r.uniform(-0.95, 0.95), r.uniform(0.15, 1.0) ** 1.5
        rate = r.uniform(18, 30)
        t0 = r.uniform(0, 5)
        while t0 < n / SR:
            s = r.uniform(0.4, 1.7)
            m = int(s * SR)
            t = np.arange(m) / SR
            y = g.sos_filter(r.standard_normal(m), c * 0.8, min(16000, c * 1.3), 2) * (0.5 + 0.5 * signal.sawtooth(TAU * rate * t, 0.2)) ** 2
            put(out, y * np.sin(math.pi * np.linspace(0, 1, m)) ** 0.6, t0, pan, near)
            t0 += s + r.exponential(4.0)
    return out / np.std(out) + 0.12 * noise(n, r, "white", 5000, 12000, 1.0)


def _wings(n: int, r: Rng, hz: float, pan: np.ndarray, near: np.ndarray, breath: float = 0.2) -> np.ndarray:
    f = hz * (1 + 0.05 * (slow(n, r, 2.2) - 0.5) + 0.10 * (near - 0.5))
    ph = TAU * np.cumsum(f) / SR
    y = sum(np.sin(k * ph + k * k) / k ** 1.15 for k in range(1, 12)) + breath * g.sos_filter(r.standard_normal(n), hz, hz * 14, 2)
    a = (pan + 1) * math.pi / 4
    return np.column_stack((y * np.cos(a), y * np.sin(a))) * near[:, None]


def bees(n: int, r: Rng) -> np.ndarray:                        # they come to the flower, stay, go
    out = np.zeros((n, 2))
    for i in range(9):
        out += _wings(n, r, r.uniform(165, 245), slow(n, r, 0.3, -1, 1), np.clip(slow(n, r, 0.22, -0.9, 1.2), 0, 1) ** 1.7 * r.uniform(0.3, 1.0))
    return out + 0.05 * noise(n, r, "pink", 300, 3000)


def flies(n: int, r: Rng) -> np.ndarray:
    out = np.zeros((n, 2))
    for i in range(8):
        out += _wings(n, r, r.uniform(150, 215) * (1 if i % 3 else 1.6), slow(n, r, 1.1, -1, 1), np.clip(slow(n, r, 0.6, -0.7, 1.0), 0, 1) ** 1.4 * r.uniform(0.3, 1), 0.5)
    return out


def frogs(n: int, r: Rng) -> np.ndarray:                       # the pond: each has his note and his pause
    out = np.zeros((n, 2))
    for i in range(11):
        f, pan, near = r.uniform(420, 950), r.uniform(-0.95, 0.95), r.uniform(0.12, 1) ** 1.5
        rate, on = r.uniform(28, 52), slow(n, r, 0.09, -0.4, 1.3)
        t0, ev = r.uniform(0, 2), r.uniform(0.7, 1.9)
        while t0 < n / SR:
            s = r.uniform(0.16, 0.42)
            m = int(s * SR)
            t = np.arange(m) / SR
            y = sum(a * np.sin(TAU * f * k * t * (1 + 0.05 * t / s)) for k, a in ((1, 1.0), (2, 0.6), (3, 0.3), (4.1, 0.12)))
            y = y * np.maximum(0, np.sin(math.pi * rate * t)) ** 1.6 * np.sin(math.pi * t / s) ** 0.5
            a = float(np.clip(on[min(n - 1, int(t0 * SR))], 0, 1))
            put(out, y, t0, pan, near * a)
            t0 += s + ev * r.uniform(0.6, 1.8)
    return hall(out, 0.7, 0.18, r)


def frogs_hot(n: int, r: Rng) -> np.ndarray:                   # tree frogs of the hot wet lands: pips and creaks, crowded
    out = _chirpers(n, r, 14, (1500, 3300), (1, 3), (9, 17), (0.3, 0.8), 0.5)
    low = frogs(n, r)
    return out / np.std(out) + 0.45 * low / np.std(low)


def jungle_hum(n: int, r: Rng) -> np.ndarray:                  # a wall of insects, several notes that beat
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for i in range(9):
        c = r.uniform(3000, 9000)
        y = g.sos_filter(r.standard_normal(n), c * 0.96, c * 1.04, 2)
        y *= 0.55 + 0.45 * np.sin(TAU * r.uniform(8, 60) * t)
        g.add_mono(out, y / np.std(y), 0, r.uniform(-1, 1), r.uniform(0.3, 1))
    e = np.column_stack((slow(n, r, 0.15, 0.55, 1), slow(n, r, 0.15, 0.55, 1)))
    return out * e + 0.35 * noise(n, r, "white", 5000, 11000, 1.0)


# ------------------------------------------------------------------------------------------------ strange lands
def ash(n: int, r: Rng) -> np.ndarray:                          # the hill that is not asleep: a floor of thunder, cinders that tick
    y = noise(n, r, "brown", 24, 130, 0.4) * slow(n, r, 0.2, 0.35, 1.0, 1.5)[:, None]
    c = spray(n, r, [tick(1500, 8000, r.uniform(0.001, 0.004), r) for _ in range(10)], 16, slow(n, r, 0.3, 0.1, 1, 2))
    return y + 0.45 * c + 0.10 * noise(n, r, "pink", 300, 2500)


def vents(n: int, r: Rng) -> np.ndarray:                        # steam that whistles through a crack
    y = noise(n, r, "white", 1200, 9000, 0.5) * np.column_stack((slow(n, r, 0.35, 0.1, 1, 2), slow(n, r, 0.3, 0.1, 1, 2)))
    p = slow(n, r, 0.3, 2100, 2900)
    w = shape(noise(n, r, "white", 900, 6000, 0.3), lambda f, t: peak(f, at_frames(p, t), 14))
    mud = spray(n, r, [ping(r.uniform(90, 220), r.uniform(0.03, 0.07), r, 0.9) for _ in range(10)], 3.0)
    return y + 0.3 * w * slow(n, r, 0.4, 0, 1, 3)[:, None] + 1.6 * mud


def glass_wind(n: int, r: Rng) -> np.ndarray:                   # wind among blades of black glass
    y, e = _wind(n, r, "white", 500, 5000, 0.7, 0.2)
    fr = r.uniform(1900, 6800, 14)
    y = shape(y, lambda f, t: 0.12 + sum(peak(f, x, 60) for x in fr[:6]))
    c = spray(n, r, [ping(f, r.uniform(0.03, 0.12), r, over=((2.32, 0.4), (3.9, 0.15))) for f in fr], 6, e ** 3)
    return y * e[:, None] + 1.1 * c


def crystal_hum(n: int, r: Rng) -> np.ndarray:                  # the stones answer each other: slow beating partials
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for i, f in enumerate((110.0, 164.6, 220.7, 277.0, 370.9, 494.6, 742.0, 1108.0)):
        for d in (-1, 1):
            a = slow(n, r, 0.10, 0, 1, 1.6) / (1 + 0.45 * i)
            g.add_mono(out, np.sin(TAU * (f + d * r.uniform(0.1, 0.5)) * t + r.uniform(0, 6)) * a, 0, d * r.uniform(0.2, 0.9))
    return out + 0.10 * noise(n, r, "white", 3000, 9000, 1.0) * slow(n, r, 0.2, 0.2, 1)[:, None]


def blight(n: int, r: Rng) -> np.ndarray:                       # ground that breathes and should not
    t = np.arange(n) / SR
    br = 0.5 + 0.5 * np.sin(TAU * t / 6.1 + 0.6 * np.sin(TAU * t / 23.0))
    y = shape(noise(n, r, "pink", 70, 1600, 0.6), lambda f, u: peak(f, 170 + 240 * at_frames(br, u), 5) + 0.05)
    wet = spray(n, r, [ping(r.uniform(110, 420), r.uniform(0.02, 0.05), r, 0.7) for _ in range(12)], 6, br)
    grind = noise(n, r, "brown", 30, 90, 0.2) * slow(n, r, 0.5, 0, 1, 2)[:, None]
    return y * (0.15 + br ** 2)[:, None] + 0.9 * wet + 0.5 * grind


def _choir(n: int, r: Rng, roots: list[float], count: int, move: float, vowel: float) -> np.ndarray:
    """Voices with no words, each on its own note for a while, sliding late to the next."""
    out = np.zeros((n, 2))
    for i in range(count):
        steps = int(n / SR / move) + 3
        notes = np.repeat(r.choice(roots, steps), 2)
        x = np.sort(np.concatenate((np.arange(steps) * move + r.uniform(-1, 1), np.arange(steps) * move + move * 0.82)))
        f = np.exp(np.interp(np.arange(0, n, 64) / SR, x, np.log(notes)))
        f = np.interp(np.arange(n), np.arange(0, n, 64), f)
        f = f * (1 + 0.004 * np.sin(TAU * r.uniform(4.2, 5.4) * np.arange(n) / SR + r.uniform(0, 6)) + 0.006 * (slow(n, r, 3.0) - 0.5)) * r.uniform(0.996, 1.004)
        ph = TAU * np.cumsum(f) / SR
        y = np.zeros(n)
        for k in range(1, 16):
            fk = f * k
            y += np.sin(k * ph + k * k * 0.4) * (0.9 / (1 + ((fk - 320 * vowel) / 90) ** 2) + 0.5 / (1 + ((fk - 760 * vowel) / 130) ** 2) + 0.05 / k)
        g.add_mono(out, y * slow(n, r, 0.13, 0.05, 1), 0, r.uniform(-0.8, 0.8))
    return out / np.std(out)


def grave_air(n: int, r: Rng) -> np.ndarray:                    # wind that nearly has a voice
    y, e = _wind(n, r, "brown", 50, 600, 0.6, 0.1, 0.5)
    v = hall(_choir(n, r, [73.4, 87.3, 98.0, 110.0], 5, 6.0, 0.9), 3.2, 0.95, r, 900.0, 0.05)
    return y + 0.30 * v / np.std(v) * slow(n, r, 0.09, 0, 1, 2)[:, None]


def spores(n: int, r: Rng) -> np.ndarray:                       # caps that sigh, a glow that hums
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for f in (174.0, 261.5, 349.0):
        g.add_mono(out, np.sin(TAU * f * t + 0.8 * np.sin(TAU * 0.31 * t)) * slow(n, r, 0.12, 0, 0.5, 2), 0, r.uniform(-0.6, 0.6))
    for _ in range(int(n / SR / 1.6)):
        s = r.uniform(0.25, 0.7)
        put(out, av.hiss(s, r.uniform(250, 500), r.uniform(1100, 2600), [(0, 0), (0.1, 1), (0.4, 0.4), (1, 0)], r, "pink"), r.uniform(0, n / SR), r.uniform(-0.9, 0.9), r.uniform(0.2, 0.8))
    return out + 0.08 * noise(n, r, "pink", 200, 1500, 1.0)


def whispers(n: int, r: Rng) -> np.ndarray:                     # leaves, or not: breath with the rhythm of speech
    out = np.zeros((n, 2))
    for i in range(5):
        y = r.standard_normal(n)
        a = np.clip(slow(n, r, 4.5, -0.4, 1.1), 0, 1) * np.clip(slow(n, r, 0.18, -1.3, 1.0), 0, 1)
        f1 = slow(n, r, 3.5, 900, 2600)
        z = shape(np.column_stack((y, y)), lambda f, t: peak(f, at_frames(f1, t), 5) + 0.5 * peak(f, 2.1 * at_frames(f1, t), 6), 1024)
        g.add_mono(out, z[:, 0] * a, 0, r.uniform(-0.95, 0.95))
    return hall(out, 0.9, 0.35, r) + 0.03 * noise(n, r, "pink", 300, 3000)


# ------------------------------------------------------------------------------------------------ weather
def _drops(r: Rng, lo: float, hi: float, s: tuple, k: int = 14) -> list[np.ndarray]:
    return [tick(f, f * 2.4, r.uniform(*s), r) for f in np.geomspace(lo, hi, k)]


def rain_light(n: int, r: Rng) -> np.ndarray:                   # one hears the drops
    y = spray(n, r, _drops(r, 900, 5000, (0.0015, 0.005)), 95, slow(n, r, 0.3, 0.5, 1))
    return y / np.std(y) + 0.38 * noise(n, r, "white", 2200, 11000, 1.0)


def rain_steady(n: int, r: Rng) -> np.ndarray:
    e = slow(n, r, 0.25, 0.75, 1.0)
    y = spray(n, r, _drops(r, 600, 4600, (0.0015, 0.006)), 900, e)
    return (y / np.std(y) + 0.9 * noise(n, r, "pink", 700, 12000, 1.0) * e[:, None]) + 0.12 * noise(n, r, "brown", 80, 400)


def rain_heavy(n: int, r: Rng) -> np.ndarray:                   # it stands in sheets that walk
    e, e2 = slow(n, r, 0.4, 0.6, 1.0), slow(n, r, 0.4, 0.6, 1.0)
    y = noise(n, r, "pink", 220, 9500, 1.0) * np.column_stack((e, e2))
    d = spray(n, r, _drops(r, 350, 2600, (0.003, 0.009)), 1600, e)
    return y + 0.7 * d / np.std(d) + 0.35 * noise(n, r, "brown", 50, 250)


def rain_leaf(n: int, r: Rng) -> np.ndarray:                    # under trees: big slow drops on broad leaves
    e = slow(n, r, 0.4, 0.4, 1.0)
    y = spray(n, r, [tick(f, f * 2.0, r.uniform(0.004, 0.012), r) for f in np.geomspace(380, 2400, 16)], 120, e)
    return y / np.std(y) + 0.4 * noise(n, r, "pink", 900, 6500, 1.0) * e[:, None]


def rain_water(n: int, r: Rng) -> np.ndarray:                   # on a pond: each drop rings
    y = spray(n, r, [ping(f, r.uniform(0.006, 0.016), r, 0.8) for f in np.geomspace(900, 5200, 26)], 260, slow(n, r, 0.3, 0.6, 1))
    return y / np.std(y) + 0.35 * noise(n, r, "white", 2500, 9000, 1.0)


def rain_roof(n: int, r: Rng) -> np.ndarray:                    # from beneath: boards, dull, with a gutter that runs
    e = slow(n, r, 0.3, 0.65, 1.0)
    y = spray(n, r, [ping(f, r.uniform(0.006, 0.02), r, over=((2.7, 0.4),)) for f in np.geomspace(130, 850, 22)], 420, e)
    gut = spray(n, r, [ping(r.uniform(400, 1000), r.uniform(0.012, 0.03), r, 0.8) for _ in range(12)], 9)
    return y / np.std(y) + 0.5 * noise(n, r, "brown", 90, 1100, 0.9) * e[:, None] + 0.16 * gut / np.std(gut)


def snow_hush(n: int, r: Rng) -> np.ndarray:                    # flakes on snow: the softest thing there is
    f = spray(n, r, [tick(3000, 9000, 0.0012, r) for _ in range(8)], 130, slow(n, r, 0.3, 0.3, 1))
    return 0.5 * f / np.std(f) + noise(n, r, "pink", 250, 1400, 1.0) * slow(n, r, 0.12, 0.5, 1)[:, None]


def blizzard(n: int, r: Rng) -> np.ndarray:
    y, e = _wind(n, r, "pink", 120, 6500, 0.6, 0.35)
    a, b = slow(n, r, 0.28, 420, 980), slow(n, r, 0.2, 900, 1700)
    y = shape(y, lambda f, t: 0.16 + peak(f, at_frames(a, t), 9) + 0.5 * peak(f, at_frames(b, t), 13))
    ice = noise(n, r, "white", 5000, 14000, 1.0) * (slow(n, r, 0.8, 0.2, 1) * e)[:, None]
    return y * e[:, None] + 0.25 * ice + 0.6 * noise(n, r, "brown", 35, 200)


def sandstorm(n: int, r: Rng) -> np.ndarray:
    y, e = _wind(n, r, "white", 2200, 13000, 0.6, 0.5, 1.0)
    gr = spray(n, r, [tick(3000, 12000, r.uniform(0.0005, 0.002), r) for _ in range(10)], 2600, e ** 2)
    low, e2 = _wind(n, r, "brown", 40, 700, 0.5, 0.25)
    return 0.6 * y * e[:, None] + 0.5 * gr / np.std(gr) + 1.1 * low


# ------------------------------------------------------------------------------------------------ a town from afar; a room
def _babble(n: int, r: Rng, count: int, lift: float, busy: float) -> np.ndarray:
    """People talking who cannot be understood: `count` throats, each with its own pauses, all far."""
    out = np.zeros((n, 2))
    for i in range(count):
        f0 = r.choice([r.uniform(95, 140), r.uniform(170, 240)]) * lift
        f = f0 * slow(n, r, 1.3, 0.85, 1.25)
        ph = TAU * np.cumsum(f) / SR
        f1, f2 = slow(n, r, 3.8, 300, 750), slow(n, r, 3.8, 900, 1900)
        y = np.zeros(n)
        for k in range(1, 11):
            fk = f * k
            y += np.sin(k * ph + k * k) / k ** 0.5 * (1 / (1 + ((fk - f1) / 90) ** 2) + 0.5 / (1 + ((fk - f2) / 140) ** 2))
        syl = np.clip(slow(n, r, 4.2, -0.35, 1.15), 0, 1)
        turn = np.clip(slow(n, r, 0.3, busy - 1.6, busy), 0, 1)
        g.add_mono(out, y * syl * turn, 0, r.uniform(-0.8, 0.8), r.uniform(0.3, 1.0))
    return out / (np.std(out) + 1e-9)


def town_day(n: int, r: Rng) -> np.ndarray:                     # work and talk over the roofs, no single word or tool
    b = _babble(n, r, 16, 1.0, 0.9)
    k = spray(n, r, [ping(r.uniform(180, 520), r.uniform(0.012, 0.04), r, over=((2.1, 0.5),)) for _ in range(12)], 2.2, slow(n, r, 0.4, 0.1, 1, 2))
    w = noise(n, r, "brown", 60, 500) * slow(n, r, 0.3, 0.4, 1)[:, None]
    return g.sos_filter(hall(b + 0.8 * k + 0.5 * w, 1.1, 0.7, r, 1700.0), None, 1500, 2)


def town_market(n: int, r: Rng) -> np.ndarray:                  # more throats, higher, never all quiet
    b = _babble(n, r, 34, 1.12, 1.25)
    cl = spray(n, r, [ping(r.uniform(700, 1900), r.uniform(0.01, 0.03), r, over=((2.76, 0.5),)) for _ in range(12)], 4.5)
    return g.sos_filter(hall(b + 0.35 * cl, 1.0, 0.6, r, 2300.0), None, 2300, 2)


def town_evening(n: int, r: Rng) -> np.ndarray:                 # doors stand open, somebody laughs far off
    b = _babble(n, r, 9, 1.05, 0.55)
    return g.sos_filter(hall(b + 0.35 * noise(n, r, "brown", 60, 350), 1.3, 0.75, r, 1300.0), None, 1050, 2)


def town_night(n: int, r: Rng) -> np.ndarray:                   # embers, a beam, one low voice that stops
    y = noise(n, r, "brown", 50, 380, 0.7) * slow(n, r, 0.1, 0.5, 1)[:, None]
    for _ in range(3):
        put(y, creak(r, 0.6, r.uniform(150, 260)), r.uniform(0, n / SR), r.uniform(-0.7, 0.7), 0.5)
    return y + 0.12 * _babble(n, r, 2, 0.9, 0.1)


def town_siege(n: int, r: Rng) -> np.ndarray:                   # shouting, running, a far heavy beat of nothing one can name
    b = _babble(n, r, 26, 1.45, 1.1)
    th = spray(n, r, [ping(r.uniform(42, 85), r.uniform(0.09, 0.2), r) for _ in range(8)], 0.9, slow(n, r, 0.2, 0.3, 1))
    roar = noise(n, r, "brown", 50, 420) * slow(n, r, 0.35, 0.3, 1)[:, None]
    return g.sos_filter(hall(b * slow(n, r, 0.3, 0.3, 1)[:, None] + 2.2 * th + roar, 1.6, 0.75, r, 1500.0), None, 1700, 2)


def hearth(n: int, r: Rng) -> np.ndarray:
    fl = noise(n, r, "brown", 60, 650, 0.5) * slow(n, r, 2.6, 0.4, 1)[:, None]
    e = slow(n, r, 0.7, 0.05, 1, 2.5)
    cr = spray(n, r, [tick(r.uniform(700, 2400), r.uniform(3500, 9000), r.uniform(0.0008, 0.004), r) for _ in range(18)], 34, e)
    po = spray(n, r, [tick(400, 2600, r.uniform(0.005, 0.012), r) for _ in range(6)], 0.9)
    return 0.55 * fl + 1.5 * cr + 2.0 * po + 0.06 * noise(n, r, "white", 2500, 9000)


def room_timber(n: int, r: Rng) -> np.ndarray:                  # a house in wind: it works in its joints
    y = noise(n, r, "brown", 45, 260, 0.6) * slow(n, r, 0.15, 0.4, 1)[:, None] * 0.6
    for _ in range(int(n / SR / 4)):
        put(y, creak(r, r.uniform(0.3, 1.1), r.uniform(120, 300)), r.uniform(0, n / SR), r.uniform(-0.8, 0.8), r.uniform(0.3, 1.0))
    return y


# ------------------------------------------------------------------------------------------------ under ground
def cave_air(n: int, r: Rng) -> np.ndarray:                     # a large hollow: low, wide, a mouth somewhere
    y = noise(n, r, "brown", 35, 420, 0.8) * slow(n, r, 0.08, 0.5, 1)[:, None]
    p = slow(n, r, 0.05, 74, 96)
    return hall(y + 0.5 * shape(noise(n, r, "pink", 40, 300, 0.4), lambda f, t: peak(f, at_frames(p, t), 9)), 3.0, 0.4, r, 800.0)


def crypt_air(n: int, r: Rng) -> np.ndarray:                    # shut in, dry, small: hardly a sound, and that is the sound
    y = shape(noise(n, r, "pink", 50, 900, 0.3), lambda f, t: peak(f, 118, 7) + 0.4 * peak(f, 287, 11) + 0.02)
    return y * slow(n, r, 0.07, 0.45, 1)[:, None]


def deep_drone(n: int, r: Rng) -> np.ndarray:                   # the weight of the hill
    y = np.zeros((n, 2))
    for f in (41.2, 55.0, 61.7, 82.6):
        y += shape(noise(n, r, "pink", 28, 200, 0.3), lambda q, t, f=f: peak(q, f, 24), 8192) * slow(n, r, 0.07, 0.1, 1)[:, None]
    return y


def far_water(n: int, r: Rng) -> np.ndarray:                    # it falls somewhere below, round two corners
    y = noise(n, r, "pink", 140, 1300, 0.6) * slow(n, r, 0.2, 0.75, 1)[:, None]
    b = spray(n, r, [ping(r.uniform(220, 700), r.uniform(0.02, 0.05), r, 0.5) for _ in range(12)], 20)
    return hall(y + 0.5 * b / np.std(b), 2.4, 0.8, r, 1100.0, 0.05)


def draught(n: int, r: Rng) -> np.ndarray:                      # a gap under a door, two rooms away
    p, a = slow(n, r, 0.14, 330, 620), slow(n, r, 0.13, 0, 1, 1.8)
    y = shape(noise(n, r, "pink", 120, 2600, 0.5), lambda f, t: 0.05 + peak(f, at_frames(p, t), 12) + 0.3 * peak(f, 2.4 * at_frames(p, t), 14))
    return hall(y * (0.1 + a)[:, None], 1.6, 0.35, r, 2200.0)


def ice_deep(n: int, r: Rng) -> np.ndarray:                     # the ice carries every strain a long way: falling pings, a floor of groans
    y = noise(n, r, "brown", 30, 200, 0.5) * slow(n, r, 0.1, 0.4, 1)[:, None] * 0.7
    for _ in range(int(n / SR / 2.2)):
        s = r.uniform(0.2, 0.7)
        t = np.arange(int(s * SR)) / SR
        f = r.uniform(300, 900) + r.uniform(900, 2800) * np.exp(-t / 0.03)
        put(y, np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t / (s * 0.2)), r.uniform(0, n / SR), r.uniform(-0.9, 0.9), r.uniform(0.2, 0.9))
    return hall(y, 2.8, 0.5, r, 5000.0, 0.03)


def hive(n: int, r: Rng) -> np.ndarray:                         # thousands behind the wall, and it answers steps
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for i in range(16):
        out += _wings(n, r, r.uniform(92, 205), np.full(n, r.uniform(-0.9, 0.9)), slow(n, r, 0.4, 0.25, 1), 0.1)
    out = g.sos_filter(out, 70, 900, 2) * (0.7 + 0.3 * np.sin(TAU * t / 3.7 + np.sin(TAU * t / 11.0)))[:, None]
    legs = spray(n, r, [tick(2200, 7000, r.uniform(0.0008, 0.002), r) for _ in range(10)], 55, slow(n, r, 0.6, 0, 1, 2))
    return out / np.std(out) + 0.35 * legs / np.std(legs) * 0.6


def fire_below(n: int, r: Rng) -> np.ndarray:                   # stone that runs: slow swallows in a roar
    y = noise(n, r, "brown", 26, 300, 0.5) * slow(n, r, 0.35, 0.5, 1)[:, None]
    gl = spray(n, r, [ping(r.uniform(48, 150), r.uniform(0.05, 0.13), r, 0.7) for _ in range(12)], 1.7)
    return y + 1.5 * gl + 0.12 * noise(n, r, "pink", 900, 5000) * slow(n, r, 0.9, 0, 1, 2)[:, None]


def chant(n: int, r: Rng) -> np.ndarray:                        # almost there: five men behind much stone
    v = _choir(n, r, [98.0, 98.0, 110.0, 116.5, 130.8, 146.8], 6, 4.4, 1.15)
    return g.sos_filter(hall(v, 3.6, 1.0, r, 1000.0, 0.09), 80, 900, 2)


def sewer_flow(n: int, r: Rng) -> np.ndarray:                   # a gutter in a brick pipe
    y = noise(n, r, "pink", 260, 2600, 0.6) * slow(n, r, 0.6, 0.6, 1)[:, None]
    b = spray(n, r, [ping(r.uniform(300, 1200), r.uniform(0.01, 0.03), r, 0.7) for _ in range(20)], 40)
    y = shape(y + 0.8 * b / np.std(b), lambda f, t: 0.25 + peak(f, 190, 5) + 0.8 * peak(f, 410, 6) + 0.5 * peak(f, 835, 7))
    return hall(y, 1.3, 0.45, r, 2600.0)


def fey_air(n: int, r: Rng) -> np.ndarray:                      # beautiful, and a little too long
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for f in (293.7, 440.0, 587.3, 659.3, 880.0, 1174.7):
        a = slow(n, r, 0.16, 0, 1, 2.5)
        g.add_mono(out, (np.sin(TAU * f * 1.0015 * t) + 0.3 * np.sin(TAU * f * 2.003 * t)) * a * (440 / f) ** 0.5, 0, r.uniform(-0.8, 0.8))
    c = spray(n, r, [ping(f, 0.25, r, over=((2.76, 0.3),)) for f in (1760, 2349, 2637, 3520, 3951)], 0.8)
    return hall(out * 0.5 + 0.8 * c + 0.02 * noise(n, r, "white", 2000, 9000), 2.6, 0.6, r, 6000.0)


def sea_cave(n: int, r: Rng) -> np.ndarray:                     # the swell comes in, fills the hole, sucks out
    y = _waves(n, r, (6.0, 8.5), 1.0, 0.5, 0.12, 1.6)
    y = shape(y, lambda f, t: 0.35 + 1.4 * peak(f, 92, 5) + 0.7 * peak(f, 205, 6))
    return hall(y, 2.2, 0.55, r, 1900.0)


def library(n: int, r: Rng) -> np.ndarray:                      # wool-quiet: wards that hold their breath, candles
    y = noise(n, r, "brown", 60, 300, 0.4) * 0.5
    t = np.arange(n) / SR
    for f in (207.6, 311.1, 415.5):
        g.add_mono(y, np.sin(TAU * f * t + np.sin(TAU * 0.17 * t)) * slow(n, r, 0.08, 0, 0.35, 2.5), 0, r.uniform(-0.5, 0.5))
    return y + 0.5 * spray(n, r, [tick(1500, 6000, 0.002, r) for _ in range(6)], 1.6)


def manor(n: int, r: Rng) -> np.ndarray:                        # an empty house that is not empty: the clock, the flue
    y = draught(n, r) * 0.45 + 0.5 * noise(n, r, "brown", 45, 220, 0.5)
    a, b = ping(1250, 0.006, r, over=((2.4, 0.6),)), ping(980, 0.008, r, over=((2.4, 0.6),))
    fade = np.clip(slow(n, r, 0.07, -0.4, 1.0), 0, 1)
    for i in range(int(n / SR)):
        put(y, a if i % 2 else b, i * 1.0 + r.uniform(-0.004, 0.004), 0.35, 0.8 * float(fade[min(n - 1, i * SR)]))
    return y


def drowned(n: int, r: Rng) -> np.ndarray:                      # water on all sides, pressed
    y = noise(n, r, "brown", 28, 260, 0.7) * slow(n, r, 0.12, 0.6, 1)[:, None]
    p = slow(n, r, 0.08, 130, 210)
    y = y + 0.5 * shape(noise(n, r, "pink", 60, 600, 0.4), lambda f, t: peak(f, at_frames(p, t), 18))
    for _ in range(int(n / SR / 2.6)):
        t0, pan, f = r.uniform(0, n / SR), r.uniform(-0.8, 0.8), r.uniform(160, 380)
        for i in range(r.integers(4, 12)):
            put(y, g.minnaert_bubble(f * r.uniform(0.8, 1.5), r.uniform(0.03, 0.08)), t0 + i * r.uniform(0.03, 0.09), pan, r.uniform(0.2, 0.7))
    return g.sos_filter(y, None, 1400, 2)


def arcane(n: int, r: Rng) -> np.ndarray:                       # a tower that is still switched on
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for i, f in enumerate((138.6, 207.9, 277.2, 415.8)):
        y = signal.sawtooth(TAU * f * t + 1.5 * np.sin(TAU * 0.23 * t + i), 0.5) * (0.6 + 0.4 * np.sin(TAU * (1.7 + 0.3 * i) * t))
        g.add_mono(out, y * slow(n, r, 0.12, 0.1, 1), 0, (-1) ** i * 0.6, 1 / (1 + i))
    s = spray(n, r, [ping(r.uniform(2200, 5200), r.uniform(0.02, 0.07), r) for _ in range(10)], 3.5, slow(n, r, 0.4, 0, 1, 2))
    return hall(out + 0.6 * s, 1.8, 0.4, r, 4500.0) + 0.05 * noise(n, r, "pink", 200, 2000)


def lair_breath(n: int, r: Rng) -> np.ndarray:                  # something large sleeps in the next hall
    t = np.arange(n) / SR
    ph = t / 5.3 + 0.10 * np.sin(TAU * t / 19.0)
    u = ph % 1.0
    inn = np.clip(np.sin(math.pi * u / 0.4), 0, 1) * (u < 0.4)
    ex = np.clip(np.sin(math.pi * (u - 0.46) / 0.5), 0, 1) * (u > 0.46) * (u < 0.96)
    a = shape(noise(n, r, "pink", 70, 1400, 0.4), lambda f, q: peak(f, 420, 3))
    b = shape(noise(n, r, "pink", 40, 800, 0.4), lambda f, q: peak(f, 160, 3))
    rat = 0.55 + 0.45 * np.sin(TAU * 21 * t + 2 * slow(n, r, 3))
    return hall(0.35 * a * inn[:, None] + b * (ex * rat)[:, None] + 0.10 * noise(n, r, "brown", 40, 300), 2.2, 0.5, r, 1500.0)


def sleepers(n: int, r: Rng) -> np.ndarray:                     # four who sleep in one room, none in step: in through the nose, out through the mouth, one of them rough
    t = np.arange(n) / SR
    out = 0.05 * noise(n, r, "brown", 50, 260)
    for period, pan, loud, nose, mouth, rough in ((4.1, -0.7, 1.0, 1150, 430, 0.0), (4.9, 0.55, 0.8, 980, 360, 0.0), (3.6, 0.1, 0.55, 1400, 520, 0.0), (5.6, -0.25, 0.9, 820, 250, 0.75)):
        u = (t / period + r.uniform(0, 1) + 0.06 * np.sin(TAU * t / r.uniform(13, 21))) % 1.0
        inn = np.where(u < 0.36, np.sin(math.pi * u / 0.36), 0.0) ** 1.5
        ex = np.where((u > 0.42) & (u < 0.86), np.sin(math.pi * (u - 0.42) / 0.44), 0.0) ** 1.2
        a = np.mean(shape(noise(n, r, "pink", 300, 3200, 0.2), lambda f, q, c=nose: peak(f, c, 3)), axis=1)
        b = np.mean(shape(noise(n, r, "pink", 90, 1500, 0.2), lambda f, q, c=mouth: peak(f, c, 2.5)), axis=1)
        flap = 1.0 - rough * (0.5 + 0.5 * np.sin(TAU * 27.0 * t + 3.0 * slow(n, r, 2.0)))      # the soft palate, twenty odd times a second
        g.add_mono(out, loud * slow(n, r, 0.15, 0.6, 1.0) * (0.4 * a * inn * flap + b * ex), 0, pan)
    return hall(out, 0.9, 0.25, r, 2600.0)


def burrow(n: int, r: Rng) -> np.ndarray:                       # small busy hands in the next tunnel, earth that trickles
    dig = np.clip(slow(n, r, 2.4, -0.3, 1), 0, 1) * np.clip(slow(n, r, 0.25, -0.7, 1), 0, 1)
    y = noise(n, r, "pink", 300, 2300, 0.5) * dig[:, None]
    tr = spray(n, r, [tick(900, 4000, r.uniform(0.001, 0.004), r) for _ in range(10)], 40, slow(n, r, 0.4, 0, 1, 3))
    mut = g.sos_filter(_babble(n, r, 5, 1.7, 0.4), 250, 1300, 2)
    return hall(0.5 * y + 0.8 * tr + 0.22 * mut + 0.3 * noise(n, r, "brown", 50, 300), 0.6, 0.35, r, 1400.0)


# name -> (seconds, LUFS, how it is made, what it is)
LOOPS: dict[str, tuple] = {
    "wind_leaf": (23.0, -26, wind_leaf, "wind in broad leaves, a summer wood"),
    "wind_needle": (29.0, -26, wind_needle, "the long sough of wind in pines"),
    "wind_grass": (19.0, -28, wind_grass, "wind running through long grass"),
    "wind_reed": (17.0, -27, wind_reed, "dry reeds that rasp and knock in wind"),
    "wind_rock": (31.0, -26, wind_rock, "wind over bare rock, a hollow moan now and then"),
    "wind_dune": (21.0, -28, wind_dune, "sand running over a dune's crest"),
    "wind_canyon": (27.0, -26, wind_canyon, "wind in a canyon, the walls keep a few low notes"),
    "wind_ice": (25.0, -28, wind_ice, "thin high wind over ice, rime ticking"),
    "wind_bare": (22.0, -28, wind_bare, "winter branches, twigs, wood that rubs"),
    "wind_gale": (33.0, -24, wind_gale, "the low weight of a storm wind"),
    "wind_dead": (37.0, -28, wind_dead, "hollow wind over land where nothing grows"),
    "wind_high": (26.0, -28, wind_high, "thin rushing air of great height"),
    "still": (18.0, -34, still, "open country without wind, soft and far"),
    "surf": (41.0, -24, surf, "surf that breaks and draws back"),
    "surf_far": (34.0, -28, surf_far, "the sea heard across the flats"),
    "lap": (20.0, -30, lap, "lake water lapping on a shore"),
    "marsh": (28.0, -30, marsh, "marsh gas bubbling up through standing water"),
    "mangrove": (24.0, -29, mangrove, "tide between mangrove roots, snapping shrimps, mud that pops"),
    "river": (16.0, -28, river, "a broad slow river from its bank"),
    "falls_near": (23.6, -23, falls_near, "a waterfall from its foot: a broad crash with spray"),
    "falls_far": (37.4, -26, falls_far, "a waterfall over the land: a low dull roar"),
    "fountain": (13.6, -29, fountain, "a spring that runs into a basin"),
    "drips": (30.0, -33, drips, "drops falling from wet leaves"),
    "crickets": (22.5, -31, crickets, "crickets of a cool night"),
    "crickets_dry": (26.5, -31, crickets_dry, "long dry trills of a warm night"),
    "cicadas": (27.5, -29, cicadas, "cicadas in the heat, tree after tree"),
    "grasshoppers": (24.5, -33, grasshoppers, "grasshoppers in a summer meadow"),
    "bees": (21.5, -32, bees, "bees at flowers, coming and going"),
    "flies": (15.0, -31, flies, "flies over something dead"),
    "frogs": (32.0, -29, frogs, "a pond of frogs, each with his pause"),
    "frogs_hot": (23.5, -29, frogs_hot, "tree frogs of hot wet land"),
    "jungle_hum": (19.5, -30, jungle_hum, "a wall of jungle insects"),
    "ash": (30.5, -28, ash, "a restless mountain, cinders that tick"),
    "vents": (22.2, -29, vents, "steam from cracks, mud that boils"),
    "glass_wind": (25.5, -29, glass_wind, "wind among blades of black glass"),
    "crystal_hum": (35.0, -30, crystal_hum, "standing crystals humming to each other"),
    "blight": (36.6, -28, blight, "sick ground that breathes"),
    "grave_air": (38.0, -30, grave_air, "wind over graves that nearly has a voice"),
    "spores": (28.5, -31, spores, "great mushrooms that sigh and glow"),
    "whispers": (31.5, -33, whispers, "whispering in a wood, leaves or not"),
    "rain_light": (17.5, -30, rain_light, "light rain, single drops"),
    "rain_steady": (20.5, -26, rain_steady, "steady rain on open ground"),
    "rain_heavy": (23.8, -22.6, rain_heavy, "heavy rain in sheets"),
    "rain_leaf": (18.5, -27, rain_leaf, "rain through a canopy, big drops on leaves"),
    "rain_water": (14.5, -28, rain_water, "rain on standing water"),
    "rain_roof": (21.2, -27, rain_roof, "rain on the roof, heard from inside"),
    "snow_hush": (26.8, -36, snow_hush, "snow falling: a hush"),
    "blizzard": (29.5, -23, blizzard, "a blizzard, howling, ice in the air"),
    "sandstorm": (24.2, -23, sandstorm, "a sandstorm"),
    "town_day": (33.5, -29, town_day, "a town at work, heard whole from afar"),
    "town_market": (27.2, -27, town_market, "a market day heard whole from afar"),
    "town_evening": (31.4, -32, town_evening, "a town in the evening, few voices"),
    "town_night": (25.4, -36, town_night, "a town asleep"),
    "town_siege": (28.8, -26, town_siege, "a town under siege, heard whole from afar"),
    "hearth": (19.2, -29, hearth, "a hearth fire, near"),
    "room_timber": (39.0, -35, room_timber, "a timber house working in its joints"),
    "cave_air": (32.4, -30, cave_air, "the air of a great cave"),
    "crypt_air": (24.8, -36, crypt_air, "the shut air of a crypt"),
    "deep_drone": (36.0, -34, deep_drone, "the weight of the hill"),
    "far_water": (21.8, -31, far_water, "water falling somewhere below"),
    "draught": (27.8, -33, draught, "a draught from two rooms away"),
    "ice_deep": (30.2, -31, ice_deep, "ice under strain, pings that travel"),
    "hive": (20.8, -28, hive, "a hive behind the walls"),
    "fire_below": (26.2, -28, fire_below, "molten stone below"),
    "chant": (40.0, -36, chant, "a chant that is almost there"),
    "sewer_flow": (18.2, -29, sewer_flow, "a gutter running in a brick pipe"),
    "fey_air": (29.2, -32, fey_air, "notes in the air of a fey hollow"),
    "sea_cave": (35.5, -27, sea_cave, "the swell filling a sea cave"),
    "library": (34.5, -36, library, "a warded library, wool-quiet"),
    "manor": (30.4, -34, manor, "an empty house, its clock and its flue"),
    "drowned": (33.4, -30, drowned, "deep water pressing on all sides"),
    "arcane": (25.8, -31, arcane, "the hum of a wizard's tower"),
    "lair_breath": (42.0, -30, lair_breath, "something large asleep in the next hall"),
    "sleepers": (43.0, -34, sleepers, "a few who sleep in one room, each at his own breath"),
    "burrow": (22.8, -31, burrow, "small hands digging in the next tunnel"),
}
