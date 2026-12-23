"""The single sounds of the places (lane AU places): the birds and beasts of 37 biomes, what the land itself does now and
then, thunder by its distance, and the voices of the dungeon kinds. Each is `fn(r, v)`: a mono sound of variant v from
the cue's own seeded stream. The throat is animal_voices.call(). creature_sounds.json's own calls are played beside these.
"""
from __future__ import annotations

import math

import numpy as np
from scipy import signal

import animal_voices as av
import generate_sfx_pack as g
import place_loops as L

SR = g.SR
TAU = 2.0 * math.pi
Rng = np.random.Generator


def seq(parts: list[tuple[float, np.ndarray, float]], tail: float = 0.05) -> np.ndarray:
    out = np.zeros(int((max(t + s.size / SR for t, s, _ in parts) + tail) * SR) + 2)
    for t, s, a in parts:
        i = int(t * SR)
        out[i:i + s.size] += s * a
    return out


def tone(dur: float, hz: list[tuple[float, float]], harm: tuple = (1.0, 0.12, 0.03), trill: tuple = (0.0, 0.0), beat: tuple = (0.0, 0.0),
         loud: list | None = None, r: Rng | None = None, air: float = 0.0) -> np.ndarray:
    """A whistled note. trill (Hz, part of the pitch), beat (Hz, part of the loudness)."""
    n = max(64, int(dur * SR))
    t = np.arange(n) / SR
    u = t / dur
    f = np.exp(av._line([(a, math.log(b)) for a, b in hz], u)) * (1 + trill[1] * np.sin(TAU * trill[0] * t))
    ph = TAU * np.cumsum(f) / SR
    y = sum(a * np.sin((k + 1) * ph) for k, a in enumerate(harm))
    y = y * (1 - beat[1] * (0.5 + 0.5 * np.sin(TAU * beat[0] * t)))
    if air and r is not None:
        y = y + air * g.sos_filter(r.standard_normal(n), hz[0][1] * 0.7, hz[0][1] * 1.6, 2)
    return y * av._line(loud or [(0, 0), (0.15, 1), (0.7, 0.8), (1, 0)], u)


def far(x: np.ndarray, r: Rng, rt: float = 1.2, wet: float = 0.35, cut: float = 5000.0) -> np.ndarray:
    """Heard over a distance: duller, with the land's answer after it."""
    y = np.concatenate((g.sos_filter(x, None, cut, 2), np.zeros(int(rt * 0.8 * SR))))
    return np.mean(L.hall(np.column_stack((y, y)), rt, wet, r, cut * 0.7, 0.04), axis=1)


def room(x: np.ndarray, r: Rng, rt: float = 2.0, wet: float = 0.5, cut: float = 3000.0) -> np.ndarray:
    return far(x, r, rt, wet, cut)


# ------------------------------------------------------------------------------------------------ small birds
def lark(r, v):                                                    # climbs and never stops for breath
    p, t = [], 0.0
    while t < 3.6:
        k, f, d = int(r.integers(2, 7)), r.uniform(2900, 5600), r.uniform(0.035, 0.085)
        a, b = r.uniform(0.75, 1.3), r.uniform(0.7, 1.0)
        for _ in range(k):
            p.append((t, tone(d, [(0, f), (0.5, f * a), (1, f * b)], (1, 0.06)), r.uniform(0.6, 1)))
            t += d * r.uniform(1.15, 1.35)
        t += r.uniform(0.01, 0.06)
    return seq(p)


def thrush(r, v):                                                  # says each thing twice or thrice
    p, t = [], 0.0
    for _ in range(4):
        word = [(r.uniform(0.06, 0.17), r.uniform(1900, 4000), r.uniform(0.7, 1.4), r.uniform(0.02, 0.06)) for _ in range(r.integers(2, 4))]
        for _ in range(r.integers(2, 4)):
            for d, f, a, gap in word:
                p.append((t, tone(d, [(0, f), (0.6, f * a), (1, f * (a + 1) / 2)], (1, 0.15, 0.04)), 1))
                t += d + gap
            t += 0.10
        t += r.uniform(0.25, 0.5)
    return far(seq(p), r, 1.0, 0.22, 7000)


def blackbird(r, v):                                               # a flute at dusk, and a careless end
    p, t = [], 0.0
    for _ in range(r.integers(4, 6)):
        d, f = r.uniform(0.14, 0.34), r.uniform(1500, 2700)
        p.append((t, tone(d, [(0, f), (0.4, f * r.uniform(0.85, 1.2)), (1, f * r.uniform(0.8, 1.15))], (1, 0.2, 0.05), (r.uniform(5, 9), 0.012)), 1))
        t += d + r.uniform(0.03, 0.1)
    for _ in range(6):
        d, f = r.uniform(0.03, 0.06), r.uniform(4200, 6800)
        p.append((t, tone(d, [(0, f), (1, f * r.uniform(0.7, 1.3))]), 0.28))
        t += d * 1.3
    return far(seq(p), r, 1.3, 0.28, 7500)


def finch(r, v):                                                   # a handful of small glass
    p, t = [], 0.0
    for _ in range(11):
        d, f = r.uniform(0.04, 0.1), r.uniform(3400, 6600)
        p.append((t, tone(d, [(0, f), (0.5, f * r.uniform(0.85, 1.25)), (1, f * r.uniform(0.7, 1.1))], (1, 0.08), (r.choice([0, 60, 85]), 0.05)), r.uniform(0.5, 1)))
        t += d + r.uniform(0.02, 0.07)
    return seq(p)


def warbler(r, v):                                                 # falls down a stair
    n, p, t = 13, [], 0.0
    for i in range(n):
        f = 6100 * 0.945 ** i * r.uniform(0.98, 1.02)
        d = 0.06 + 0.006 * i
        p.append((t, tone(d, [(0, f * 1.12), (0.4, f), (1, f * 0.9)], (1, 0.1)), 0.5 + 0.5 * math.sin(math.pi * (i + 1) / (n + 1))))
        t += d * 1.35
    return far(seq(p), r, 0.9, 0.2, 9000)


def tit(r, v):                                                     # two notes, a saw, over and over
    hi, lo = r.uniform(4600, 5200), r.uniform(3300, 3700)
    if v > 2:                                                      # each tit has a few songs of his own: other counts, other beats
        n, beat, word = ((3, 0.27, "hl"), (3, 0.46, "hll"), (6, 0.24, "lh"))[(v - 3) % 3]
        return seq([(i * beat + j * 0.13, tone(0.10, [(0, f * 1.02), (1, f)], (1, 0.14)), 1 - 0.25 * j) for i in range(n) for j, f in enumerate(hi if c == "h" else lo for c in word)])
    return seq([(i * 0.34 + j * 0.15, tone(0.11, [(0, f * 1.02), (1, f)], (1, 0.14)), 1 - 0.3 * j) for i in range(4) for j, f in ((0, hi), (1, lo))])


def swift(r, v):                                                   # screams that go by
    return seq([(0.18 * i + r.uniform(0, 0.05), tone(r.uniform(0.35, 0.6), [(0, 5200), (0.3, 6300), (1, 4800)], (1, 0.3), (92, 0.03), (92, 0.6)), r.uniform(0.4, 1)) for i in range(5)])


def swiftlet(r, v):                                                # clicks in the dark of a cleft
    t, p = 0.0, []
    for i in range(18):
        p.append((t, L.tick(2500, 7000, 0.002, r), r.uniform(0.4, 1)))
        t += r.uniform(0.035, 0.11)
    return room(seq(p), r, 1.5, 0.4, 7000)


def chip(r, v):                                                    # a finch of the pines on the wing
    return seq([(t, tone(0.05, [(0, 3900), (0.3, 4600), (1, 2900)], (1, 0.25, 0.1)), a) for t, a in ((0, 1), (0.13, 0.8), (0.42, 1), (0.55, 0.7), (0.98, 0.6))])


def kingfisher(r, v):                                              # a thin wire of sound over the water
    return seq([(i * 0.17, tone(0.14, [(0, 6300), (0.2, 7100), (1, 6000)], (1, 0.05)), 1 - 0.12 * i) for i in range(5)])


def bee_eater(r, v):
    return seq([(i * 0.3 + r.uniform(0, 0.05), tone(0.2, [(0, 1900), (0.5, 2300), (1, 1750)], (1, 0.35, 0.12), (31, 0.06), (31, 0.6)), r.uniform(0.6, 1)) for i in range(4)])


def bunting(r, v):
    return seq([(i * 0.115, tone(0.09, [(0, 4100 + 900 * math.sin(i * 1.9)), (1, 3700 + 800 * math.sin(i * 1.9 + 1))], (1, 0.1), (45, 0.03)), r.uniform(0.6, 1)) for i in range(12)])


def woodpecker(r, v):                                              # a dead limb for a drum
    p, t, k = [], 0.0, 15 + 3 * v
    for i in range(k):
        p.append((t, L.ping(620, 0.012, r, over=((1.7, 0.5), (3.1, 0.3))), 1.0 - 0.6 * i / k))
        p.append((t, L.tick(900, 4000, 0.002, r), 0.6 - 0.36 * i / k))
        t += 0.056 - 0.0008 * i
    return far(seq(p), r, 1.3, 0.35, 5500)


def yaffle(r, v):                                                  # the green one laughs
    if v > 2:                                                      # shorter, or longer and lower, and the last ones fall away
        n, beat, up = ((7, 0.142, 1.06), (15, 0.112, 0.93))[(v - 3) % 2]
        return far(seq([(i * beat + r.uniform(0, 0.012), tone(0.09, [(0, up * (1500 - 24 * i)), (0.3, up * (2300 - 50 * i)), (1, up * (1500 - 34 * i))], (1, 0.5, 0.25)), 1 - 0.8 * i / n) for i in range(n)]), r, 1.2, 0.3)
    return far(seq([(i * 0.125, tone(0.09, [(0, 1500 - 20 * i), (0.3, 2300 - 45 * i), (1, 1500 - 30 * i)], (1, 0.5, 0.25)), 1 - 0.05 * i) for i in range(11)]), r, 1.2, 0.3)


def jay(r, v):
    def c(d):
        return av.call(d, [(0, 900), (0.3, 1100), (1, 850)], [(0, [(2100, 900, 1), (3600, 1200, 0.8)])], av.HUMP, r, tilt=2, breath=0.6, rough_hz=110, rough=0.7, jitter=0.05)
    return far(seq([(0, c(0.33), 1), (0.45, c(0.38), 0.9)]), r, 1.0, 0.25, 7000)


# ------------------------------------------------------------------------------------------------ night birds
def owl(r, v):                                                     # hoo ... hu, hu-hoooo, and the wood keeps it
    f = 760 * (1 - 0.04 * v)
    def h(d, wob):
        return tone(d, [(0, f * 0.92), (0.2, f), (1, f * 0.93)], (1, 0.10, 0.03), (0, 0), (wob, 0.55 if wob else 0), [(0, 0), (0.12, 1), (0.75, 0.8), (1, 0)], r, 0.05)
    return far(seq([(0, h(0.75, 0), 1), (2.1, h(0.12, 0), 0.4), (2.45, h(1.35, 11), 1)]), r, 2.0, 0.42, 2600)


def owlet(r, v):                                                   # the hen answers: ke-wick
    if v > 2:                                                      # once and higher; or three times, impatient
        up, at = ((1.08, ((0, 1),)), (0.94, ((0, 0.8), (0.62, 1), (1.3, 0.7))))[(v - 3) % 2]
        return far(seq([(t, tone(0.24, [(0, up * 1050), (0.35, up * 1250), (0.55, up * 2100), (1, up * 1500)], (1, 0.5, 0.2)), a) for t, a in at]), r, 1.8, 0.4, 4500)
    return far(seq([(t, tone(0.24, [(0, 1050), (0.35, 1250), (0.55, 2100), (1, 1500)], (1, 0.5, 0.2)), a) for t, a in ((0, 1), (0.9, 0.8))]), r, 1.8, 0.4, 4500)


def barn_owl(r, v):                                                # no owl's voice at all: a long tearing breath
    y = av.hiss(1.5, 1500, 5200, [(0, 0), (0.15, 0.7), (0.75, 1), (1, 0)], r) * 0.7
    y = y + 0.6 * av.call(1.5, [(0, 1400), (0.6, 1950), (1, 1700)], [(0, [(2300, 900, 1), (3600, 1000, 0.7)])], av.SWELL, r, tilt=2, breath=0.5, rough_hz=70, rough=0.8, jitter=0.09)
    return far(y, r, 1.4, 0.3, 6000)


def eagle_owl(r, v):                                               # the great one of the north: once, and again
    h = tone(0.5, [(0, 250), (0.25, 330), (1, 270)], (1, 0.25, 0.08), r=r, air=0.05)
    return far(seq([(0, h, 1), (3.0, h, 0.85)]), r, 2.4, 0.45, 1800)


def nightjar(r, v):                                                # a wheel that spins in the dark and changes gear
    n = int(6.0 * SR)
    t = np.arange(n) / SR
    gear = np.where((t % 2.7) < 1.7 + 0.2 * v, 1.0, 0.72)
    gear = signal.lfilter([0.002], [1, -0.998], gear)
    y = np.sin(TAU * np.cumsum(1750 * (0.8 + 0.2 * gear)) / SR) * np.maximum(0, np.sin(TAU * np.cumsum(19 + 19 * gear) / SR)) ** 1.5
    return far(y * np.clip(np.minimum(t, 6.0 - t) / 0.8, 0, 1), r, 1.0, 0.25, 4500)


# ------------------------------------------------------------------------------------------------ water, shore, marsh
def curlew(r, v):                                                  # the lonely one: it climbs into a bubbling
    p, t = [], 0.0
    for i in range(3 + v):
        p.append((t, tone(0.5 - 0.05 * i, [(0, 1050 + 60 * i), (0.5, 1250 + 80 * i), (1, 2050 + 120 * i)], (1, 0.18, 0.05)), 0.7 + 0.1 * i))
        t += 0.62 - 0.07 * i
    for i in range(12):
        p.append((t, tone(0.10, [(0, 1700), (0.5, 2350 - 40 * i), (1, 1600)], (1, 0.18)), 1 - 0.06 * i))
        t += 0.105
    return far(seq(p), r, 1.7, 0.35, 5000)


def bittern(r, v):                                                 # somebody blows over a jar in the reeds
    p = [(0.0, av.hiss(0.22, 150, 900, av.SNAP, r, "pink"), 0.12), (0.9, av.hiss(0.22, 150, 900, av.SNAP, r, "pink"), 0.12)]
    for i in range(2 + v % 2):
        p.append((1.4 + 1.9 * i, tone(0.9, [(0, 128), (0.2, 158), (1, 146)], (1, 0.45, 0.2, 0.08), loud=[(0, 0), (0.3, 1), (0.6, 0.7), (1, 0)], r=r, air=0.1), 1))
    return far(seq(p), r, 1.6, 0.35, 900)


def snipe(r, v):                                                   # not a voice: tail feathers in a dive
    return far(tone(1.9, [(0, 270), (0.6, 410), (1, 330)], (1, 0.5, 0.25, 0.1), (0, 0), (11, 0.95), [(0, 0), (0.5, 0.9), (0.85, 1), (1, 0)], r, 0.3), r, 1.2, 0.25, 2500)


def heron(r, v):
    return far(av.call(0.42, [(0, 300), (0.3, 350), (1, 240)], [(0, [(900, 400, 1), (1700, 600, 0.8), (2900, 800, 0.4)])], av.SNAP, r, tilt=2, breath=0.4, rough_hz=52, rough=0.8, jitter=0.05), r, 1.4, 0.3, 4000)


def duck(r, v):
    def q(d, f):
        return av.call(d, [(0, f * 1.1), (0.3, f), (1, f * 0.8)], [(0, [(800, 300, 0.7), (1500, 420, 1), (2700, 700, 0.4)])], av.SNAP, r, tilt=2.5, breath=0.2, rough_hz=90, rough=0.4)
    return far(seq([(0.22 * i, q(0.17 - 0.01 * i, 235 - 9 * i), 1 - 0.13 * i) for i in range(4 + v)]), r, 1.0, 0.2, 4500)


def gull(r, v):                                                    # long calls thrown back and up
    p, t = [], 0.0
    for i in range(3 + 2 * (v % 2)):
        d = 0.62 - 0.07 * i
        p.append((t, av.call(d, [(0, 760), (0.25, 1130), (0.7, 1000), (1, 700)], [(0, [(1200, 500, 1), (2500, 800, 0.7), (3900, 900, 0.3)])], av.HUMP, r, tilt=3, breath=0.12, rough_hz=70, rough=0.2), 1 - 0.1 * i))
        t += d + 0.12
    return far(seq(p), r, 1.5, 0.3, 5500)


def tern(r, v):
    def c(f):
        return av.call(0.3, [(0, f), (0.3, f * 1.3), (1, f * 0.8)], [(0, [(3200, 1200, 1), (4800, 1200, 0.6)])], av.SNAP, r, tilt=2, breath=0.35, rough_hz=120, rough=0.7, jitter=0.04)
    return seq([(0, c(1700), 1), (0.42, c(1600), 0.8), (0.75, c(1650), 0.6)])


def puffin(r, v):                                                  # a burrow full of them complains
    return far(av.call(1.5, [(0, 120), (0.3, 170), (0.7, 150), (1, 95)], [(0, [(420, 200, 1), (1000, 300, 0.5)]), (0.4, [(700, 260, 1), (1200, 320, 0.6)]), (1, [(380, 200, 1), (900, 300, 0.4)])], av.SWELL, r, tilt=4, breath=0.2, rough_hz=17, rough=0.5), r, 0.9, 0.25, 3000)


def wader(r, v):                                                   # piping along the tide line
    return far(seq([(i * 0.19, tone(0.13, [(0, 2500), (0.3, 3200), (1, 2700)], (1, 0.35, 0.1)), 0.6 + 0.4 * math.sin(i)) for i in range(7)]), r, 1.0, 0.25, 7500)


def ibis(r, v):
    c = av.call(0.5, [(0, 420), (0.4, 520), (1, 380)], [(0, [(850, 300, 1), (1700, 400, 0.6)])], av.HUMP, r, tilt=3, breath=0.2, rough_hz=36, rough=0.4)
    return far(seq([(0, c, 1), (0.6, c, 0.7)]), r, 1.2, 0.3, 4000)


# ------------------------------------------------------------------------------------------------ big birds
def eagle(r, v):                                                   # smaller than one thinks: thin yelps, very high up
    return far(seq([(i * 0.28, tone(0.2, [(0, 2100), (0.3, 2700), (1, 1700)], (1, 0.4, 0.2)), 1 - 0.1 * i) for i in range(5)]), r, 2.2, 0.45, 4500)


def hawk(r, v):                                                    # the long falling tear
    return far(tone(1.3, [(0, 2300), (0.15, 3300), (1, 1950)], (1, 0.35, 0.25), (62, 0.02), (62, 0.45), [(0, 0), (0.08, 1), (0.6, 0.7), (1, 0)], r, 0.3), r, 2.0, 0.4, 5500)


def kite(r, v):                                                    # mews, then shivers
    return far(seq([(0, tone(0.8, [(0, 1500), (0.3, 2300), (1, 1800)], (1, 0.25)), 1), (0.85, tone(0.7, [(0, 2100), (1, 1700)], (1, 0.25), (13, 0.10)), 0.8)]), r, 1.8, 0.35, 5000)


def raven(r, v):                                                   # deep, from the chest, and once a knock of wood
    def c(f, d):
        return av.call(d, [(0, f), (0.3, f * 1.1), (1, f * 0.85)], [(0, [(820, 300, 1), (1450, 420, 0.7), (2500, 700, 0.25)])], av.HUMP, r, tilt=3, breath=0.25, rough_hz=46, rough=0.6, jitter=0.03)
    p = [(0, c(230 - 12 * v, 0.34), 1), (0.62, c(215 - 12 * v, 0.36), 0.9)]
    if v % 2 == 0:
        p.append((1.3, L.ping(980, 0.02, r, 0.4, ((1.5, 0.4),)), 0.7))
    return far(seq(p), r, 1.7, 0.35, 3800)


def chough(r, v):
    return far(seq([(t, tone(0.33, [(0, 2700), (0.15, 3600), (1, 1500)], (1, 0.5, 0.25)), a) for t, a in ((0, 1), (0.5, 0.75))]), r, 2.0, 0.4, 6500)


def grouse(r, v):                                                  # go-back, go-back
    p, t = [], 0.0
    for i in range(9):
        p.append((t, av.call(0.11, [(0, 330), (0.4, 420), (1, 260)], [(0, [(900, 300, 1), (1600, 400, 0.6)])], av.SNAP, r, tilt=3, breath=0.2, rough_hz=60, rough=0.5), 0.5 + 0.5 * (i % 2 == 0)))
        t += 0.13 + 0.018 * i + (0.1 if i % 2 else 0)
    return far(seq(p), r, 1.2, 0.3, 4500)


def capercaillie(r, v):                                            # knocks that hurry to a cork, then a whetting
    p, t, gap = [], 0.0, 0.32
    while gap > 0.05:
        p.append((t, L.ping(1300, 0.006, r, over=((1.8, 0.7),)), 0.7))
        p.append((t + 0.055, L.ping(1050, 0.006, r, over=((1.8, 0.7),)), 0.5))
        t += gap
        gap *= 0.84
    p.append((t, L.ping(430, 0.03, r, -0.4), 1.3))
    for i in range(6):
        p.append((t + 0.12 + 0.13 * i, av.hiss(0.09, 2500, 7000, av.SNAP, r), 0.4))
    return far(seq(p), r, 1.2, 0.3, 6500)


def dove(r, v):                                                    # coo COO coo, warm stone at noon
    f = 480 - 25 * v
    return far(seq([(i * 2.05 + t, tone(d, [(0, f * 0.92), (0.3, f * k), (1, f * 0.9)], (1, 0.12), (9, 0.02), r=r, air=0.05), a)
                    for i in range(2) for t, d, k, a in ((0, 0.25, 1.0, 0.6), (0.34, 0.6, 1.12, 1), (1.05, 0.45, 0.98, 0.7))]), r, 1.0, 0.22, 2500)


def hornbill(r, v):
    return far(seq([(i * 0.42, av.call(0.27, [(0, 330 + 18 * i), (0.4, 390 + 22 * i), (1, 300 + 15 * i)], [(0, [(1050, 260, 1), (1900, 400, 0.5)])], av.HUMP, r, tilt=3, breath=0.1, rough_hz=30, rough=0.2), 0.5 + 0.1 * i) for i in range(6)]), r, 1.3, 0.3, 4500)


def parrot(r, v):
    def c(f, d):
        return av.call(d, [(0, f), (0.2, f * 1.5), (0.6, f * 1.2), (1, f * 0.8)], [(0, [(1900, 800, 1), (3300, 1000, 0.8)])], av.HUMP, r, tilt=1.5, breath=0.25, rough_hz=95, rough=0.65, jitter=0.05)
    return far(seq([(0, c(620, 0.45), 1), (0.6, c(700, 0.3), 0.8), (0.98, c(560, 0.5), 0.9)]), r, 1.2, 0.3, 6500)


def toucan(r, v):
    return far(seq([(i * 0.46, av.call(0.23, [(0, 620), (0.4, 760), (1, 560)], [(0, [(1300, 400, 1), (2300, 500, 0.4)])], av.SNAP, r, tilt=4, breath=0.12, rough_hz=60, rough=0.35), 0.8 + 0.2 * (i % 2)) for i in range(6)]), r, 1.2, 0.3, 4500)


def sandgrouse(r, v):
    return seq([(i * 0.32, tone(0.24, [(0, 1100), (0.4, 1500), (1, 1200)], (1, 0.4, 0.2), (0, 0), (24, 0.7)), 0.9 - 0.1 * i) for i in range(5)])


def ptarmigan(r, v):                                               # a stick drawn along a fence, slowing
    t, p, gap = 0.0, [], 0.03
    for i in range(26):
        p.append((t, av.call(0.03, [(0, 330), (1, 270)], [(0, [(1000, 300, 1), (1900, 500, 0.5)])], av.SNAP, r, tilt=2, breath=0.3), 1 - 0.02 * i))
        t += gap
        gap *= 1.07
    return far(seq(p), r, 1.0, 0.25, 4500)


# ------------------------------------------------------------------------------------------------ beasts
def _howl(r, d, pts, form, rough=0.0, breath=0.1):
    return av.call(d, pts, form, [(0, 0), (0.1, 0.7), (0.4, 1), (0.8, 0.8), (1, 0)], r, tilt=9, breath=breath, shake_hz=5.0, shake=0.008, rough_hz=50, rough=rough)


def coyote(r, v):                                                  # one yaps, two howl, it sounds like ten
    p, t = [], 0.0
    for i in range(6):
        p.append((t, av._bark(r, r.uniform(560, 720), 0.11, 1.4), 0.7))
        t += r.uniform(0.13, 0.22)
    for i in range(3):
        f = r.uniform(620, 900)
        p.append((t + i * r.uniform(0.3, 0.6), _howl(r, r.uniform(1.1, 1.7), [(0, f * 0.7), (0.2, f * 1.3), (0.5, f), (0.65, f * 1.25), (1, f * 0.6)], [(0, [(900, 400, 1), (1900, 600, 0.4)])]), 0.9 - 0.2 * i))
    return far(seq(p), r, 2.4, 0.5, 3600)


def hyena(r, v):                                                   # whoo-OOP, up, and up
    return far(seq([(i * 1.45, _howl(r, 1.0, [(0, 230 + 15 * i), (0.6, 290 + 20 * i), (0.85, 820 + 40 * i), (1, 640)], [(0, [(600, 300, 1), (1300, 500, 0.4)])], 0.1), 0.8 + 0.1 * i) for i in range(3)]), r, 2.2, 0.45, 3000)


def lion(r, v):                                                    # a mile away and in the ribs
    p, t = [], 0.0
    for i in range(6):
        d = 1.5 if i < 2 else 0.7
        p.append((t, av.call(d, [(0, 82), (0.3, 112), (1, 66)], [(0, [(230, 160, 1), (560, 260, 0.6), (1100, 500, 0.15)])], av.HUMP, r, tilt=4, breath=0.35, rough_hz=26, rough=0.65, jitter=0.04), 1 - 0.12 * max(0, i - 1)))
        t += d + 0.35
    return far(seq(p), r, 2.6, 0.5, 900)


def jaguar(r, v):                                                  # a saw through a wet plank
    return far(seq([(i * 0.42, av.call(0.26, [(0, 95), (0.5, 120), (1, 85)], [(0, [(350, 260, 1), (900, 500, 0.5)])], av.SNAP, r, tilt=3, breath=0.6, rough_hz=33, rough=0.8, jitter=0.06), 0.6 + 0.08 * i - 0.12 * max(0, i - 5)) for i in range(9)]), r, 1.8, 0.4, 1500)


def howler(r, v):                                                  # the monkeys nobody believes are monkeys
    return far(seq([(i * 0.9, av.call(1.2, [(0, 180), (0.4, 260), (1, 150)], [(0, [(480, 200, 1), (900, 300, 0.6)])], av.SWELL, r, tilt=3, breath=0.4, rough_hz=38, rough=0.6, jitter=0.05), 0.6 + 0.15 * i) for i in range(4)]), r, 2.0, 0.45, 2000)


def monkey(r, v):
    return far(seq([(i * 0.24 - 0.006 * i * i, av.call(0.15, [(0, 480 + 50 * i), (0.4, 780 + 60 * i), (1, 420 + 40 * i)], [(0, [(900, 300, 1), (1500, 500, 0.5)])], av.SNAP, r, tilt=7, breath=0.2), 0.4 + 0.07 * i) for i in range(9)]), r, 1.4, 0.35, 3500)


def seal(r, v):                                                    # nearly a song, nearly a complaint
    return far(_howl(r, 2.3, [(0, 210), (0.3, 330), (0.6, 290), (1, 190)], [(0, [(420, 200, 1), (900, 260, 0.4)]), (0.5, [(650, 240, 1), (1100, 300, 0.4)]), (1, [(380, 200, 1), (800, 260, 0.2)])], 0.15, 0.2), r, 1.8, 0.4, 2200)


def marmot(r, v):
    return far(seq([(i * (0.55 + 0.1 * v), tone(0.16, [(0, 2700), (0.2, 3300), (1, 2900)], (1, 0.2)), 1 - 0.1 * i) for i in range(2 + v)]), r, 2.0, 0.42, 6500)


def squirrel(r, v):
    return seq([(0.1 * i + 0.01 * i * (i - 1), av.call(0.06, [(0, 1500), (0.3, 1900), (1, 1100)], [(0, [(2300, 900, 1), (3900, 900, 0.5)])], av.SNAP, r, tilt=3, breath=0.3), 0.6 + 0.4 * (i == 0)) for i in range(8)])


def elk(r, v):                                                     # a bugle: starts as a groan, ends as a flute
    y = _howl(r, 2.6, [(0, 190), (0.2, 420), (0.35, 980), (0.75, 1150), (1, 420)], [(0, [(500, 250, 1), (1100, 400, 0.6), (2200, 600, 0.2)])], 0.1, 0.15)
    return far(seq([(0, y, 1)] + [(2.9 + 0.5 * i, av._grunt(r, 92, 0.26), 0.5) for i in range(3)]), r, 2.6, 0.5, 3500)


def toad(r, v):
    return far(tone(1.4 + 0.3 * v, [(0, 1150 - 90 * v), (1, 1180 - 90 * v)], (1, 0.3, 0.1), (0, 0), (17, 0.8), [(0, 0), (0.1, 1), (0.9, 0.9), (1, 0)]), r, 0.8, 0.2, 3500)


def bullfrog(r, v):
    return far(seq([(i * 0.75, tone(0.5, [(0, 108), (0.3, 142), (1, 118)], (1, 0.7, 0.6, 0.4, 0.2), (0, 0), (46, 0.6)), 1 - 0.2 * i) for i in range(2 + v)]), r, 1.0, 0.25, 1300)


def gecko(r, v):
    return seq([(i * 0.36, seq([(0, L.ping(2100, 0.012, r, 0.3), 0.8), (0.08, L.ping(1300, 0.03, r, -0.2), 1)]), 1 - 0.1 * i) for i in range(5)])


def rattler(r, v):
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    y = g.sos_filter(r.standard_normal(n), 4500, 12000, 2) * np.maximum(0, np.sin(TAU * 55 * t)) ** 2
    return y * av._line([(0, 0), (0.1, 1), (0.7, 0.7), (1, 0)], t / 1.6)


def bats(r, v):
    t, p = 0.0, []
    for i in range(16):
        f = r.uniform(7000, 10500)
        p.append((t, tone(0.02, [(0, f), (1, f * 0.6)], (1,)), r.uniform(0.3, 1)))
        t += r.uniform(0.03, 0.1)
    return seq(p)


def herd_far(r, v):                                                # wild horses that cross the next rise
    p = []
    for h in range(9):
        t, st = r.uniform(0, 0.4), r.uniform(0.40, 0.48)
        while t < 5.0:
            for k in (0, 0.09, 0.19):
                p.append((t + k + r.uniform(0, 0.015), L.ping(r.uniform(55, 95), 0.035, r, -0.2), r.uniform(0.4, 1)))
            t += st
    y = seq(p)
    return far(y * av._line([(0, 0), (0.45, 1), (1, 0)], np.linspace(0, 1, y.size)), r, 1.5, 0.45, 420)


def splash_far(r, v):                                              # something slid in and did not come up
    y = av.hiss(0.6, 250, 3500, [(0, 0), (0.05, 1), (0.3, 0.4), (1, 0)], r, "pink")
    return far(seq([(0, y, 1), (0.03, L.ping(150, 0.06, r, 0.5), 0.8)] + [(0.3 + r.uniform(0, 0.8), g.minnaert_bubble(r.uniform(260, 700), 0.05), 0.3) for _ in range(9)]), r, 1.0, 0.25, 4000)


def fish_jump(r, v):
    return far(seq([(0, L.ping(420, 0.02, r, 0.9), 0.8), (0.28, av.hiss(0.18, 500, 4000, av.SNAP, r, "pink"), 1), (0.3, L.ping(310, 0.03, r, 0.9), 0.8), (0.45, g.minnaert_bubble(520, 0.05), 0.4)]), r, 0.9, 0.2, 5000)


# ------------------------------------------------------------------------------------------------ what the land does
def thunder(r, v, dist):
    """Near: the tear first. Farther: only its floor, rolling round the hills. The channel is kilometres long, so it lasts."""
    s = {"near": 6.5, "mid": 8.5, "far": 10.5}[dist]
    n = int(s * SR)
    t = np.arange(n) / SR
    hits = np.zeros(n)
    k = {"near": 40, "mid": 60, "far": 80}[dist]
    at = np.sort(r.beta(1.1, {"near": 4.5, "mid": 2.9, "far": 2.0}[dist], k)) * s * 0.85
    np.add.at(hits, (at * SR).astype(int), r.uniform(0.3, 1.0, k) * np.exp(-at / (s * 0.42)) * r.choice([-1, 1], k))
    m = int(0.5 * SR)
    clap = np.cumsum(r.standard_normal(m)) * np.exp(-np.arange(m) / (0.09 * SR))
    y = g.sos_filter(signal.fftconvolve(hits, clap - clap.mean())[:n], 22, {"near": 900, "mid": 300, "far": 130}[dist], 2)
    y /= np.max(np.abs(y))
    y += 0.35 * L.noise(n, r, "brown", 22, 110, 0)[:, 0] * av._line([(0, 0), (0.12, 1), (0.5, 0.5), (1, 0)], t / s) * L.slow(n, r, 1.2, 0.2, 1)
    if dist == "near":
        for i in range(9):
            a = int((0.01 + 0.05 * i ** 1.25 + r.uniform(0, 0.02)) * SR)
            c = L.tick(300, 7000, 0.02, r) * (1 - 0.09 * i)
            y[a:a + c.size] += 0.9 * c[: n - a]
    return np.tanh(1.3 * y) * np.clip((s - t) / (s * 0.35), 0, 1) ** 1.3


def ice_crack(r, v):                                               # a whip across the lake, and its echo
    t = np.arange(int(0.8 * SR)) / SR
    y = np.sin(TAU * np.cumsum(260 + 4200 * np.exp(-t / 0.016)) / SR) * np.exp(-t / 0.09)
    return far(seq([(0, y, 1), (0, L.tick(1500, 9000, 0.004, r), 0.8), (0.17, y, 0.35)]), r, 2.6, 0.5, 6500)


def ice_boom(r, v):
    return far(seq([(0, L.ping(58 - 6 * v, 0.35, r, 0.35, ((1.6, 0.5), (2.7, 0.25))), 1), (0.02, L.creak(r, 1.4, 130), 0.25)]), r, 3.0, 0.5, 700)


def rockfall(r, v):
    p, t = [], 0.0
    for i in range(15 + 5 * v):
        p.append((t, L.ping(r.uniform(260, 1500), r.uniform(0.006, 0.02), r, over=((1.83, 0.6), (2.9, 0.4))), r.uniform(0.2, 1) * math.exp(-i / 11)))
        t += r.exponential(0.11)
    return far(seq(p), r, 2.0, 0.4, 5000)


def twig(r, v):                                                    # somebody stood there
    return far(seq([(0, L.tick(700, 6000, 0.005, r), 1), (0.004, L.ping(850, 0.007, r, over=((2.3, 0.5),)), 0.6), (r.uniform(0.15, 0.35), L.tick(900, 5000, 0.003, r), 0.35)]), r, 1.1, 0.3, 6500)


def bough(r, v):                                                   # an old limb takes the strain
    return far(L.creak(r, 1.3 + 0.4 * v, 170 - 25 * v), r, 1.3, 0.3, 3500)


def tree_fall(r, v):                                               # far off, in no wind at all
    p = [(0, L.creak(r, 1.6, 210), 0.5)] + [(1.3 + r.uniform(0, 0.8), L.tick(400, 4000, 0.02, r), r.uniform(0.3, 0.8)) for _ in range(12)]
    p += [(2.1, L.ping(62, 0.16, r, 0.2), 1.0), (2.1, av.hiss(1.1, 200, 2500, [(0, 0), (0.05, 1), (1, 0)], r, "pink"), 0.6)]
    return far(seq(p), r, 2.0, 0.5, 2200)


def leaf_gust(r, v):                                               # a breath that crosses the clearing
    return av.hiss(2.6, 900, 7000, [(0, 0), (0.45, 1), (0.6, 0.7), (1, 0)], r, "pink")


def dune_song(r, v):                                               # a slope that slides, and sings one low note
    y = tone(5.0, [(0, 88), (0.3, 96), (1, 84)], (1, 0.5, 0.3, 0.15), (3.1, 0.006), (4.3, 0.3), av.SWELL)
    return seq([(0, y, 1), (0, av.hiss(5.0, 1800, 8000, av.SWELL, r), 0.12)])


def glass_ping(r, v):
    f = r.uniform(1700, 3600)
    return seq([(0, L.ping(f, 0.22, r, over=((2.32, 0.5), (4.25, 0.25), (6.6, 0.12))), 1), (r.uniform(0.1, 0.4), L.ping(f * 1.37, 0.12, r, over=((2.32, 0.4),)), 0.4)])


def glass_break(r, v):
    return seq([(0, L.tick(1500, 11000, 0.01, r), 1)] + [(r.exponential(0.18), L.ping(r.uniform(2200, 7500), r.uniform(0.02, 0.09), r, over=((2.3, 0.4),)), r.uniform(0.2, 0.7)) for _ in range(16)])


def crystal_chime(r, v):                                           # a spire answers something that was not said
    f = [440.0, 554.4, 659.3][v % 3]
    return far(seq([(i * 0.37, L.ping(f * k, 0.7, r, over=((2.0, 0.3), (2.99, 0.2), (4.1, 0.1)), a=0.03), 1 / (1 + i)) for i, k in enumerate((1, 1.5, 2.25))]), r, 2.4, 0.4, 7000)


def geyser(r, v):
    y = av.hiss(3.6, 350, 7000, [(0, 0), (0.12, 0.3), (0.2, 1), (0.6, 0.7), (1, 0)], r, "pink")
    return far(seq([(0.2, y, 1)] + [(i * 0.13, L.ping(r.uniform(80, 170), 0.05, r, 0.8), 0.8) for i in range(6)]), r, 1.4, 0.3, 5000)


def quake(r, v):                                                   # the hill turns over in bed
    n = int(5.5 * SR)
    return L.noise(n, r, "brown", 22, 95, 0)[:, 0] * L.slow(n, r, 2.5, 0.2, 1) * av._line(av.SWELL, np.linspace(0, 1, n))


def puff(r, v):                                                    # a cap lets go of its dust
    return seq([(0, L.ping(190, 0.03, r, -0.3), 0.6), (0.01, av.hiss(0.9, 500, 4500, [(0, 0), (0.06, 1), (0.3, 0.4), (1, 0)], r, "pink"), 1)])


def moan(r, v):                                                    # wind in a skull, one hopes
    f = 196 - 22 * v
    y = _howl(r, 3.0, [(0, f * 0.86), (0.35, f * 1.12), (0.7, f), (1, f * 0.72)], [(0, [(400, 150, 1), (820, 200, 0.3)]), (0.5, [(560, 180, 1), (980, 220, 0.4)]), (1, [(360, 150, 1), (700, 200, 0.2)])], 0.0, 0.45)
    return far(y, r, 3.2, 0.75, 1300)


def murmur(r, v):                                                  # words, if one goes nearer
    n = int(2.4 * SR)
    y = L.whispers(8 * SR, r)[:, 0]
    c = np.cumsum(y ** 2)
    i = int(np.argmax(c[n:] - c[:-n]))                             # the stretch in which somebody speaks
    return room(y[i:i + n] / np.max(np.abs(y)) * av._line(av.SWELL, np.linspace(0, 1, n)), r, 2.0, 0.5, 5000)


def chain(r, v):
    return room(seq([(r.uniform(0, 1.3), L.ping(r.uniform(1300, 4200), r.uniform(0.02, 0.06), r, over=((1.47, 0.6), (2.6, 0.5))), r.uniform(0.2, 1)) for _ in range(16)]), r, 2.2, 0.5, 5000)


def bell_far(r, v):                                                # cracked, nobody pulls it
    return far(seq([(0, L.ping(233.0 * k, s, r, a=0.004), a) for k, s, a in ((0.5, 1.0, 0.6), (1.0, 0.9, 1), (1.19, 0.7, 0.7), (1.52, 0.5, 0.4), (2.03, 0.4, 0.5), (2.71, 0.25, 0.3))]), r, 3.0, 0.7, 1500)


def drip(r, v):                                                    # with the size of the hall behind it
    f = r.uniform(700, 1500)
    return room(seq([(0, L.ping(f, 0.022, r, 0.6), 1), (0.045, L.ping(f * 1.35, 0.014, r, 0.5), 0.5)]), r, 2.4, 0.42, 6500)


def plop(r, v):
    return room(seq([(0, L.ping(260, 0.04, r, 0.9), 1), (0.05, g.minnaert_bubble(520, 0.06), 0.6)]), r, 1.8, 0.45, 3500)


# ------------------------------------------------------------------------------------------------ below ground
def timber_groan(r, v):                                            # a prop that carries more than it did yesterday
    return room(seq([(0, L.creak(r, 1.8 + 0.3 * v, 92 - 9 * v), 1), (1.2, L.creak(r, 0.7, 150), 0.4)]), r, 1.6, 0.4, 2200)


def stone_settle(r, v):
    n = int(1.3 * SR)
    y = L.noise(n, r, "brown", 60, 700, 0)[:, 0] * av._line([(0, 0), (0.2, 1), (0.5, 0.3), (0.6, 0.7), (1, 0)], np.linspace(0, 1, n))
    return room(seq([(0, y / np.max(np.abs(y)), 1)] + [(r.uniform(0.6, 1.6), L.tick(700, 4000, 0.003, r), 0.3) for _ in range(9)]), r, 2.4, 0.5, 1800)


def grit(r, v):
    return room(seq([(r.beta(1.3, 2.5) * 1.8, L.tick(1300, 7000, r.uniform(0.001, 0.004), r), r.uniform(0.2, 1)) for _ in range(60)]), r, 1.0, 0.3, 6000)


def bone_fall(r, v):
    return room(seq([(sum(0.11 * 0.86 ** j for j in range(i)), L.ping(r.uniform(700, 1900), 0.009, r, over=((2.4, 0.6), (3.7, 0.3))), 1 - 0.1 * i) for i in range(8)]), r, 1.9, 0.45, 6000)


def far_knock(r, v):                                               # three, slow. Then one does not count on a fourth
    return room(seq([(i * (0.85 + 0.1 * v), L.ping(118, 0.06, r, -0.2, ((2.2, 0.5), (3.6, 0.3))), 1 - 0.2 * i) for i in range(3)]), r, 2.8, 0.7, 900)


def door_deep(r, v):
    return room(seq([(0, L.creak(r, 1.1, 230), 0.4), (1.15, L.ping(74, 0.12, r, -0.2, ((1.9, 0.6), (3.3, 0.4))), 1), (1.16, L.tick(200, 2000, 0.02, r), 0.6)]), r, 3.0, 0.65, 1300)


def breath_near(r, v):                                             # behind one, it seems
    return room(av.hiss(1.5, 300, 2600, [(0, 0), (0.35, 0.6), (0.45, 0.1), (0.6, 1), (1, 0)], r, "pink"), r, 1.0, 0.3, 4000)


def sob(r, v):                                                     # somebody was put here and forgotten
    return room(seq([(i * 0.42, av.call(0.3, [(0, 300 - 12 * i), (0.4, 340 - 14 * i), (1, 240)], [(0, [(480, 200, 1), (1200, 350, 0.3)])], av.HUMP, r, tilt=8, breath=0.6, shake_hz=8, shake=0.03), 1 - 0.15 * i) for i in range(4)]), r, 2.8, 0.75, 1500)


def rope(r, v):
    return seq([(0, L.creak(r, 1.0 + 0.2 * v, 330 - 30 * v), 1), (1.2, L.creak(r, 0.6, 390), 0.5)])


def hull(r, v):
    return room(seq([(i * 1.5, L.ping(135, 0.07, r, -0.1, ((1.8, 0.5), (2.9, 0.4))), 1 - 0.3 * i) for i in range(2)]), r, 1.7, 0.45, 1800)


def pick(r, v):                                                    # iron on stone, and nobody has worked here for years
    k = 3 + v % 2
    return room(seq([(i * 1.12, L.ping(2150, 0.05, r, over=((1.52, 0.6), (2.41, 0.4))), 1) for i in range(k)] + [(i * 1.12, L.ping(190, 0.03, r), 0.8) for i in range(k)]), r, 2.6, 0.65, 2600)


def thump_above(r, v):                                             # what falls on the other side of the earth
    return seq([(0, L.ping(46, 0.2, r, 0.2, ((1.7, 0.4),)), 1), (0.3, g.sos_filter(grit(r, v), None, 3000, 2), 0.25)])


def mandible(r, v):
    p, t = [], 0.0
    for i in range(20):
        p.append((t, L.ping(r.uniform(1800, 3300), 0.004, r, over=((1.9, 0.6),)), r.uniform(0.4, 1)))
        t += r.uniform(0.02, 0.05) + (0.25 if i % 7 == 6 else 0)
    return room(seq(p), r, 0.7, 0.3, 7000)


def growl_deep(r, v):                                              # turned over, not woken
    return room(av.call(2.4, [(0, 52), (0.4, 64), (1, 44)], [(0, [(170, 120, 1), (430, 220, 0.5), (900, 400, 0.12)])], av.SWELL, r, tilt=3, breath=0.4, rough_hz=19, rough=0.7, jitter=0.05), r, 2.6, 0.55, 900)


def coins(r, v):
    return room(seq([(r.beta(1.2, 2.2) * 1.7, L.ping(r.uniform(2600, 6200), r.uniform(0.03, 0.09), r, over=((1.58, 0.5), (2.4, 0.3))), r.uniform(0.1, 0.8)) for _ in range(34)]), r, 2.2, 0.45, 8000)


def scurry(r, v):
    p, t = [], 0.0
    for i in range(24):
        p.append((t, L.tick(900, 5000, 0.004, r), 0.05 + 0.95 * math.sin(math.pi * (i + 0.5) / 24)))
        t += r.uniform(0.04, 0.075)
    return room(seq(p), r, 0.8, 0.35, 4500)


def chatter(r, v):                                                 # small throats round the corner, quarrelling about a shoe
    p, t = [], 0.0
    for i in range(9):
        f, d = r.uniform(330, 560), r.uniform(0.08, 0.2)
        a, b = r.uniform(500, 1000), r.uniform(1300, 2300)
        p.append((t, av.call(d, [(0, f), (0.5, f * r.uniform(0.9, 1.4)), (1, f * 0.8)], [(0, [(a, 250, 1), (b, 350, 0.6)])], av.HUMP, r, tilt=5, breath=0.3, rough_hz=55, rough=0.45), r.uniform(0.5, 1)))
        t += d + r.uniform(0.02, 0.12)
    return room(seq(p), r, 1.1, 0.6, 1700)


def gurgle(r, v):
    return room(seq([(0.07 * i + r.uniform(0, 0.05), g.minnaert_bubble(r.uniform(150, 420), r.uniform(0.05, 0.12)), r.uniform(0.4, 1)) for i in range(16)]), r, 1.4, 0.4, 2500)


def whale(r, v):                                                   # a wall under the water gives by an inch
    return room(tone(3.4, [(0, 118), (0.4, 176), (0.7, 142), (1, 82)], (1, 0.5, 0.3, 0.2), (3.3, 0.02), (6.1, 0.25), av.SWELL), r, 3.4, 0.7, 800)


def lava_glop(r, v):
    return room(seq([(0, L.ping(72, 0.12, r, 0.8), 1), (0.1, av.hiss(0.8, 700, 5000, [(0, 0), (0.1, 1), (1, 0)], r, "pink"), 0.3), (0.5, L.ping(96, 0.08, r, 0.8), 0.5)]), r, 1.8, 0.4, 3500)


def fey_bells(r, v):
    p, t = [], 0.0
    for k in r.choice([1174.7, 1318.5, 1568.0, 1760.0, 2093.0, 2349.3], 6):
        p.append((t, L.ping(float(k), 0.35, r, over=((2.76, 0.35), (5.4, 0.12))), r.uniform(0.4, 1)))
        t += float(r.choice([0.18, 0.36, 0.54]))
    return room(seq(p), r, 2.8, 0.55, 8000)


def laugh_far(r, v):                                               # pleasant, and there is nobody in that direction
    return room(seq([(i * 0.17, av.call(0.13, [(0, 560 - 18 * i), (0.4, 640 - 22 * i), (1, 480 - 16 * i)], [(0, [(850, 300, 1), (1450, 350, 0.4)])], av.HUMP, r, tilt=8, breath=0.4), 1 - 0.13 * i) for i in range(6)]), r, 3.0, 0.85, 1800)


def drum_soft(r, v):
    return room(seq([(t, L.ping(66, 0.12, r, -0.25, ((1.59, 0.4), (2.14, 0.3))), a) for t, a in ((0, 1), (0.48, 0.5), (1.9, 0.9), (2.38, 0.45))]), r, 2.6, 0.6, 700)


def page(r, v):
    return room(av.hiss(0.55, 1200, 8000, [(0, 0), (0.2, 0.4), (0.5, 0.3), (0.75, 1), (1, 0)], r), r, 1.4, 0.3, 8000)


def arc(r, v):                                                     # a ward tests itself
    y = tone(1.2, [(0, 180), (0.5, 720), (1, 240)], (1, 0.5, 0.3), (41, 0.03), (23, 0.5), av.SWELL)
    return room(seq([(0, y, 1)] + [(r.uniform(0.2, 1.0), L.tick(3000, 12000, 0.002, r), 0.4) for _ in range(10)]), r, 2.0, 0.45, 6000)


def step_above(r, v):                                              # the boards know a weight
    return room(seq([(i * 0.72, L.ping(95, 0.04, r, -0.1, ((2.6, 0.4),)), 0.9 - 0.1 * i) for i in range(5)] + [(1.5, L.creak(r, 0.5, 260), 0.35)]), r, 1.4, 0.45, 1000)


def _t(d):
    return lambda r, v: thunder(r, v, d)


# name -> (how many variants, LUFS, how, what it is)
CALLS: dict[str, tuple] = {
    "lark": (6, -20, lark, "a lark climbing"), "thrush": (6, -20, thrush, "a thrush that repeats itself"),
    "blackbird": (6, -20, blackbird, "a blackbird's flute"), "finch": (6, -21, finch, "goldfinches"),
    "warbler": (5, -21, warbler, "a wren's falling stair"), "tit": (5, -21, tit, "a tit's two notes"),
    "swift": (2, -22, swift, "swifts screaming past"), "swiftlet": (2, -23, swiftlet, "swiftlets clicking in a cleft"),
    "chip": (2, -22, chip, "crossbills on the wing"), "kingfisher": (1, -22, kingfisher, "a kingfisher"),
    "bee_eater": (2, -21, bee_eater, "bee-eaters"), "bunting": (2, -21, bunting, "a snow bunting"),
    "woodpecker": (5, -20, woodpecker, "a woodpecker drumming"), "yaffle": (4, -20, yaffle, "a green woodpecker laughing"),
    "jay": (4, -20, jay, "a jay"), "owl": (5, -20, owl, "a tawny owl"), "owlet": (4, -21, owlet, "an owl's answer"),
    "barn_owl": (4, -21, barn_owl, "a barn owl's shriek"), "eagle_owl": (2, -20, eagle_owl, "a great owl of the north"),
    "nightjar": (2, -23, nightjar, "a nightjar churring"), "curlew": (3, -20, curlew, "a curlew"),
    "bittern": (2, -20, bittern, "a bittern booming"), "snipe": (2, -21, snipe, "a snipe drumming with its tail"),
    "heron": (2, -20, heron, "a heron"), "duck": (2, -21, duck, "ducks"), "gull": (3, -20, gull, "gulls"),
    "tern": (2, -21, tern, "terns"), "puffin": (2, -22, puffin, "puffins in a burrow"),
    "wader": (2, -21, wader, "oystercatchers piping"), "ibis": (2, -21, ibis, "an ibis"),
    "eagle": (2, -21, eagle, "an eagle, high up"), "hawk": (2, -20, hawk, "a hawk's falling cry"),
    "kite": (2, -21, kite, "a red kite"), "raven": (3, -20, raven, "a raven"), "chough": (2, -21, chough, "choughs at a cliff"),
    "grouse": (2, -20, grouse, "a grouse"), "capercaillie": (1, -21, capercaillie, "a capercaillie's song"),
    "dove": (2, -21, dove, "a dove"), "hornbill": (2, -21, hornbill, "a hornbill"), "parrot": (2, -20, parrot, "parrots"),
    "toucan": (2, -21, toucan, "a toucan"), "sandgrouse": (1, -22, sandgrouse, "sandgrouse"),
    "ptarmigan": (2, -21, ptarmigan, "a ptarmigan"),
    "coyote": (2, -20, coyote, "coyotes"), "hyena": (2, -20, hyena, "a hyena"), "lion": (2, -20, lion, "a lion, far"),
    "jaguar": (2, -20, jaguar, "a jaguar, sawing"), "howler": (2, -20, howler, "howler monkeys"),
    "monkey": (2, -20, monkey, "monkeys"), "seal": (2, -20, seal, "a seal"), "marmot": (2, -21, marmot, "a marmot's whistle"),
    "squirrel": (4, -22, squirrel, "a squirrel scolding"), "elk": (2, -20, elk, "an elk bugling"),
    "toad": (2, -22, toad, "a toad"), "bullfrog": (2, -20, bullfrog, "a bullfrog"), "gecko": (1, -22, gecko, "a gecko"),
    "rattler": (1, -24, rattler, "a rattlesnake"), "bats": (2, -25, bats, "bats"),
    "herd_far": (2, -22, herd_far, "a wild herd crossing the next rise"), "splash_far": (2, -21, splash_far, "something slid into the water"),
    "fish_jump": (2, -22, fish_jump, "a fish jumps"),
    "thunder_near": (3, -15, _t("near"), "thunder close by"), "thunder_mid": (3, -18, _t("mid"), "thunder over the next valley"),
    "thunder_far": (3, -22, _t("far"), "thunder far off"),
    "ice_crack": (3, -19, ice_crack, "ice cracks"), "ice_boom": (2, -20, ice_boom, "a frozen lake booms"),
    "rockfall": (3, -21, rockfall, "stones fall from a height"), "twig": (3, -23, twig, "a twig snaps"),
    "bough": (3, -22, bough, "an old bough creaks"), "tree_fall": (1, -20, tree_fall, "a tree falls far off"),
    "leaf_gust": (2, -25, leaf_gust, "a breath of wind crosses"), "dune_song": (2, -23, dune_song, "a dune sings"),
    "glass_ping": (3, -23, glass_ping, "volcanic glass rings"), "glass_break": (2, -22, glass_break, "volcanic glass breaks"),
    "crystal_chime": (3, -23, crystal_chime, "a crystal answers"), "geyser": (2, -20, geyser, "a geyser"),
    "quake": (2, -21, quake, "the ground rumbles"), "puff": (3, -24, puff, "a great mushroom sheds its spores"),
    "moan": (3, -22, moan, "a moan, or wind"), "murmur": (2, -25, murmur, "a murmur"), "chain": (2, -23, chain, "a chain"),
    "bell_far": (1, -23, bell_far, "a cracked bell nobody rings"), "drip": (4, -24, drip, "a drop in a great hall"),
    "plop": (2, -23, plop, "a stone in still water"),
    "timber_groan": (3, -21, timber_groan, "a pit prop groans"), "stone_settle": (3, -22, stone_settle, "stone settles"),
    "grit": (3, -26, grit, "grit trickles"), "bone_fall": (2, -23, bone_fall, "bones slide"),
    "far_knock": (2, -23, far_knock, "a knocking, far below"), "door_deep": (2, -21, door_deep, "a door, deep down"),
    "breath_near": (2, -26, breath_near, "a breath"), "sob": (1, -25, sob, "somebody weeps, far"),
    "rope": (2, -24, rope, "a rope under load"), "hull": (2, -23, hull, "a hull knocks at its mooring"),
    "pick": (2, -23, pick, "a pick on stone, far"), "thump_above": (3, -20, thump_above, "a blow that comes through the earth"),
    "mandible": (3, -24, mandible, "mandibles"), "growl_deep": (2, -20, growl_deep, "something large turns over"),
    "coins": (2, -24, coins, "coins slide down a heap"), "scurry": (3, -25, scurry, "small feet"),
    "chatter": (3, -24, chatter, "small voices quarrelling"), "gurgle": (3, -23, gurgle, "a drain swallows"),
    "whale": (2, -22, whale, "a drowned wall groans"), "lava_glop": (3, -21, lava_glop, "molten stone heaves"),
    "fey_bells": (3, -24, fey_bells, "little bells"), "laugh_far": (1, -26, laugh_far, "laughter, far"),
    "drum_soft": (1, -23, drum_soft, "a soft drum behind walls"), "page": (2, -26, page, "a page turns"),
    "arc": (2, -23, arc, "a ward crackles"), "step_above": (2, -24, step_above, "steps on the floor above"),
}
