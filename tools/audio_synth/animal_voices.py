"""The voices and footfalls of the animals (lane creatures, docs/prod/creatures/README.md).

Every call is one model of a throat: a full harmonic series (the folds) weighted by formants that move while the mouth
opens and shuts, plus breath through the same formants. `call()` is that throat; each recipe below gives it a
species' pitch line, mouth, shake and roughness. Deterministic: the only randomness is the cue's own seeded stream.
Cues live in game/audio/creature_sounds.json and are made by
    python tools/audio_synth/generate_sfx_pack.py --requests none --sounds game/audio/creature_sounds.json
"""
from __future__ import annotations

import math

import numpy as np

import generate_sfx_pack as g

SR = g.SR
TWO_PI = 2.0 * math.pi
Mouth = list[tuple[float, float, float]]          # (centre Hz, width Hz, gain) a formant


def _line(points: list[tuple[float, float]], u: np.ndarray) -> np.ndarray:
    """A smooth line through (time 0..1, value) points (cosine between neighbours)."""
    xs = [p[0] for p in points]
    ys = [p[1] for p in points]
    k = np.clip(np.searchsorted(xs, u, side="right") - 1, 0, len(xs) - 2)
    x0 = np.take(xs, k)
    x1 = np.take(xs, k + 1)
    w = np.clip((u - x0) / np.maximum(1e-6, x1 - x0), 0.0, 1.0)
    w = 0.5 - 0.5 * np.cos(math.pi * w)
    return np.take(ys, k) * (1.0 - w) + np.take(ys, k + 1) * w


def _mouth_at(mouths: list[tuple[float, Mouth]], u: np.ndarray) -> list[tuple[np.ndarray, ...]]:
    if len(mouths) == 1:
        mouths = [mouths[0], (1.0001, mouths[0][1])]
    return [tuple(_line([(t, m[i][j]) for t, m in mouths], u) for j in range(3)) for i in range(len(mouths[0][1]))]


def call(dur: float, pitch: list[tuple[float, float]], mouths: list[tuple[float, Mouth]], loud: list[tuple[float, float]],
         rng: np.random.Generator, tilt: float = 9.0, breath: float = 0.12, shake_hz: float = 0.0, shake: float = 0.0,
         shake_amp: float = 0.0, rough_hz: float = 0.0, rough: float = 0.0, jitter: float = 0.008) -> np.ndarray:
    """One call. `tilt` is how fast the harmonics fall (dB an octave); `shake` the bleat's tremble (pitch, and
    `shake_amp` loudness); `rough` a low rattle in the folds."""
    n = max(256, int(round(dur * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    u = t / dur
    wander = g.sos_filter(rng.standard_normal(n), None, 18.0, order=2)
    wander /= max(1e-9, float(np.max(np.abs(wander))))
    trem = np.sin(TWO_PI * shake_hz * t + 0.7 * wander)
    f0 = _line(pitch, u) * (1.0 + jitter * wander + shake * trem)
    phase = TWO_PI * np.cumsum(f0) / SR
    mouth = _mouth_at(mouths, u)

    def through(f: np.ndarray) -> np.ndarray:
        a = np.full(n, 0.012)
        for fc, bw, gain in mouth:
            a = a + gain / (1.0 + ((f - fc) / np.maximum(20.0, 0.5 * bw)) ** 2)
        return a

    out = np.zeros(n)
    for h in range(1, 61):
        fh = f0 * h
        if float(np.min(fh)) > 9500.0:
            break
        fade = np.clip((10500.0 - fh) / 1000.0, 0.0, 1.0)
        out += np.sin(h * phase + 0.35 * h * h) * through(fh) * fade * 10.0 ** (-tilt * math.log2(h) / 20.0)
    out /= max(1e-9, float(np.max(np.abs(out))))
    if rough > 0.0:
        rattle = 0.5 + 0.5 * np.sin(TWO_PI * rough_hz * t + 2.2 * wander)
        out *= 1.0 - rough * rattle
        out = np.tanh(out * (1.0 + 1.5 * rough))
    if breath > 0.0:
        air = np.zeros(n)
        noise = g.colored_noise(n, "pink", rng)
        for fc, bw, gain in mouth:
            c, w = float(np.mean(fc)), float(np.mean(bw))
            air += g.sos_filter(noise, max(60.0, c - w), c + w, order=2) * float(np.mean(gain))
        out = out * (1.0 - 0.5 * breath) + air / max(1e-9, float(np.max(np.abs(air)))) * breath
    out *= _line(loud, u) * (1.0 - shake_amp * (0.5 + 0.5 * trem))
    edge = min(n // 4, int(0.006 * SR))
    out[:edge] *= np.linspace(0.0, 1.0, edge)
    out[-edge:] *= np.linspace(1.0, 0.0, edge)
    return out / max(1e-9, float(np.max(np.abs(out))))


def hiss(dur: float, lo: float, hi: float, loud: list[tuple[float, float]], rng: np.random.Generator,
         color: str = "white") -> np.ndarray:
    n = max(64, int(round(dur * SR)))
    s = g.sos_filter(g.colored_noise(n, color, rng), lo, hi, order=2) * _line(loud, np.arange(n) / n)
    return s / max(1e-9, float(np.max(np.abs(s))))


HUMP = [(0.0, 0.0), (0.2, 1.0), (0.65, 0.85), (1.0, 0.0)]
SNAP = [(0.0, 0.0), (0.12, 1.0), (0.45, 0.55), (1.0, 0.0)]
SWELL = [(0.0, 0.0), (0.35, 0.8), (0.6, 1.0), (1.0, 0.0)]


def _grunt(rng, hz, dur=0.2, rough=0.55):
    return call(dur, [(0, hz * 1.15), (0.4, hz), (1, hz * 0.8)],
                [(0, [(300, 220, 1.0), (760, 320, 0.55), (1500, 600, 0.18)])],
                HUMP, rng, tilt=5.0, breath=0.4, rough_hz=34.0, rough=rough, jitter=0.05)


def _bark(rng, hz, dur=0.17, b=1.0):
    return call(dur, [(0, hz * 0.8), (0.28, hz * 1.25), (1, hz * 0.62)],
                [(0, [(430 * b, 260, 0.7), (1050 * b, 420, 0.7), (2300 * b, 800, 0.25)]),
                 (0.35, [(820 * b, 360, 1.0), (1500 * b, 520, 0.8), (2900 * b, 900, 0.35)]),
                 (1, [(420 * b, 260, 0.8), (1000 * b, 420, 0.4), (2300 * b, 800, 0.12)])],
                SNAP, rng, tilt=4.5, breath=0.3, rough_hz=62.0, rough=0.35, jitter=0.03)


def _cluck(rng, hz, dur=0.075):
    return call(dur, [(0, hz * 1.3), (0.3, hz), (1, hz * 0.7)],
                [(0, [(980, 420, 1.0), (2100, 700, 0.5), (3600, 900, 0.16)])], SNAP, rng, tilt=6.0, breath=0.18, jitter=0.02)


def _caw(rng, hz, dur=0.34):
    return call(dur, [(0, hz * 0.92), (0.25, hz), (1, hz * 0.8)],
                [(0, [(1250, 420, 1.0), (1900, 520, 0.8), (3300, 900, 0.4)])],
                HUMP, rng, tilt=3.0, breath=0.35, rough_hz=78.0, rough=0.6, jitter=0.03)


def _chirp(f, dur, rng):
    return call(dur, f, [(0, [(4200, 5200, 1.0)])], HUMP, rng, tilt=24.0, breath=0.02, jitter=0.004)


def animal_cue(name: str, buf: np.ndarray, rng: np.random.Generator) -> tuple[float, float, float]:
    """Fills `buf`; returns (target_dbfs, reverb_room, reverb_wet)."""
    base, _, tail = name.rpartition("_")
    var = int(tail)
    k = {1: 1.0, 2: 0.91, 3: 1.08}.get(var, 1.0)           # the same animal's next breath, or its neighbour's
    long_k = {1: 1.0, 2: 1.15, 3: 0.88}.get(var, 1.0)

    def add(s, t0=0.01, gain=1.0, pan=0.0):
        g.add_mono(buf, s, t0, pan=pan, gain=gain)

    # ---------------------------------------------------------------- Bramble and the mules
    if base == "horse_neigh":                        # a mare's whinny: up, a shaking fall, then the nicker under it
        d = 1.0 if var == 1 else 0.66                # _1 the long answer to a whistle, _2 a short greeting
        add(call(d, [(0, 560), (0.18, 1010 * k), (0.45, 900 * k), (1, 430 * k)],
                 [(0, [(720, 380, 1.0), (1800, 560, 0.3), (3200, 900, 0.1)]),
                  (0.2, [(1120, 460, 1.0), (2300, 680, 0.75), (3700, 1000, 0.35)]),
                  (1, [(620, 360, 1.0), (1500, 520, 0.35), (3000, 900, 0.1)])],
                 [(0, 0), (0.14, 1.0), (0.7, 0.8), (1, 0)], rng, tilt=4.5, breath=0.18, shake_hz=10.0, shake=0.055,
                 shake_amp=0.3, rough_hz=80.0, rough=0.12))
        pulses = 4 if var == 1 else 3
        for i in range(pulses):
            add(call(0.12, [(0, 146 - 5 * i), (1, 118 - 4 * i)], [(0, [(330, 240, 1.0), (900, 380, 0.4), (2100, 700, 0.12)])],
                     HUMP, rng, tilt=7.0, breath=0.35, rough_hz=27.0, rough=0.4), d - 0.04 + i * 0.125, 0.55 - 0.08 * i)
        add(g._nostril_flutter(0.28, 220.0, 2000.0, 28.0, 0.6, rng), d + pulses * 0.125, 0.28)
        return -1.5, 0.42, 0.18
    if base == "horse_nicker":                       # a low fluttering greeting, lips shut
        for i in range(6):
            add(call(0.12, [(0, 150 * k + 14 * math.sin(i)), (1, (122 - 3 * i) * k)],
                     [(0, [(330, 240, 1.0), (900, 380, 0.4), (2100, 700, 0.12)])],
                     HUMP, rng, tilt=7.0, breath=0.35, rough_hz=27.0, rough=0.4),
                0.02 + 0.13 * i * (1.0 + 0.04 * i), [0.5, 0.85, 1.0, 0.9, 0.65, 0.4][i])
        add(g._nostril_flutter(0.3, 200.0, 1900.0, 27.0, 0.7, rng), 0.92, 0.22)
        return -2.4, 0.2, 0.08
    if base == "horse_alarm":                        # the hard blow of a horse that has seen something
        add(g._nostril_flutter(0.5, 240.0, 3000.0, 34.0, 0.5, rng, attack=0.04, release=0.7), 0.01, 1.0)
        add(call(0.42, [(0, 520), (0.3, 880), (1, 600)], [(0, [(1050, 520, 1.0), (2300, 700, 0.5)])], SNAP, rng,
                 tilt=8.0, breath=0.4, shake_hz=11.0, shake=0.05), 0.06, 0.3)
        return -1.6, 0.3, 0.12
    if base == "horse_squeal":                       # hurt
        add(call(0.75, [(0, 760), (0.2, 1380), (0.7, 1150), (1, 620)],
                 [(0, [(1300, 620, 1.0), (2600, 800, 0.7), (3900, 1000, 0.3)])],
                 HUMP, rng, tilt=5.0, breath=0.25, shake_hz=13.0, shake=0.06, rough_hz=90.0, rough=0.25))
        return -1.4, 0.35, 0.15
    if base == "mule_bray":                          # the breath in, the breath out, winding down
        at = 0.02
        for amp in (0.75, 1.0, 0.8):
            add(call(0.30, [(0, 560 * k), (0.6, 780 * k), (1, 700 * k)], [(0, [(1100, 420, 1.0), (2300, 600, 0.5)])],
                     SWELL, rng, tilt=8.0, breath=0.45, rough_hz=70.0, rough=0.3), at, 0.6 * amp)
            add(call(0.36, [(0, 330 * k), (0.3, 270 * k), (1, 205 * k)],
                     [(0, [(620, 260, 1.0), (1150, 380, 0.75), (2500, 700, 0.3)])], HUMP, rng, tilt=3.5, breath=0.2,
                     rough_hz=44.0, rough=0.5), at + 0.31, amp)
            at += 0.72
        return -1.8, 0.38, 0.15

    # ---------------------------------------------------------------- the farm
    if base == "cow_moo":                            # mouth shut, then open: mmm-ooo-uh
        shut = [(230, 160, 1.0), (700, 260, 0.14), (2100, 600, 0.02)]
        wide = [(430, 200, 1.0), (880, 280, 0.6), (2300, 600, 0.12)]
        half = [(320, 180, 1.0), (760, 260, 0.35), (2200, 600, 0.05)]
        add(call(1.55 * long_k, [(0, 98 * k), (0.25, 118 * k), (0.6, 142 * k), (1, 92 * k)],
                 [(0, shut), (0.22, shut), (0.5, wide), (0.8, wide), (1.0, half)],
                 [(0, 0), (0.12, 0.45), (0.5, 1.0), (0.82, 0.8), (1, 0)], rng, tilt=4.5, breath=0.1, rough_hz=23.0,
                 rough=0.12, jitter=0.012))
        return -2.0, 0.42, 0.16
    if base == "cow_low":                            # to somebody she knows: quiet, through the nose
        add(call(0.85, [(0, 92), (0.5, 108), (1, 84)], [(0, [(220, 150, 1.0), (640, 240, 0.12), (1900, 500, 0.02)])],
                 SWELL, rng, tilt=6.0, breath=0.16, rough_hz=21.0, rough=0.25))
        return -2.8, 0.25, 0.08
    if base == "cow_bawl":                           # hurt or frightened
        add(call(1.0, [(0, 170), (0.25, 265), (0.7, 240), (1, 130)],
                 [(0, [(380, 200, 1.0), (900, 300, 0.5), (2300, 700, 0.1)]),
                  (0.3, [(680, 280, 1.0), (1250, 360, 0.8), (2700, 800, 0.35)]),
                  (1, [(420, 220, 1.0), (900, 300, 0.4), (2300, 700, 0.1)])],
                 HUMP, rng, tilt=3.0, breath=0.2, rough_hz=40.0, rough=0.35, jitter=0.02))
        return -1.6, 0.42, 0.16
    if base in ("sheep_baa", "sheep_alarm"):
        alarm = base == "sheep_alarm"
        hz = (262 if alarm else 188) * k
        add(call((0.5 if alarm else 0.82) * long_k, [(0, hz * 0.9), (0.15, hz * 1.06), (0.7, hz), (1, hz * 0.84)],
                 [(0, [(330, 220, 1.0), (1000, 400, 0.2), (2500, 700, 0.1)]),
                  (0.16, [(720, 300, 1.0), (1650, 460, 0.75), (2650, 700, 0.45)]),
                  (1, [(600, 300, 1.0), (1500, 460, 0.5), (2600, 700, 0.25)])],
                 [(0, 0), (0.12, 1.0), (0.75, 0.75), (1, 0)], rng, tilt=3.0, breath=0.16, shake_hz=8.2 * k, shake=0.028,
                 shake_amp=0.5))
        return -2.2, 0.36, 0.13
    if base in ("goat_bleat", "goat_alarm"):
        alarm = base == "goat_alarm"
        hz = (470 if alarm else 318) * k
        add(call((0.55 if alarm else 0.66) * long_k, [(0, hz * 0.86), (0.2, hz * 1.1), (0.75, hz), (1, hz * 0.8)],
                 [(0, [(520, 260, 1.0), (1400, 420, 0.4), (3000, 800, 0.15)]),
                  (0.18, [(980, 340, 1.0), (1980, 520, 0.85), (3300, 900, 0.45)]),
                  (1, [(820, 340, 1.0), (1800, 520, 0.5), (3200, 900, 0.2)])],
                 [(0, 0), (0.1, 1.0), (0.7, 0.8), (1, 0)], rng, tilt=3.5, breath=0.14, shake_hz=12.5 * k, shake=0.04,
                 shake_amp=0.6))
        return -2.2, 0.34, 0.12
    if base in ("pig_grunt", "boar_grunt"):
        hz = (92 if base == "pig_grunt" else 66) * k
        at = 0.01
        for _ in range(2 + var):
            add(_grunt(rng, hz * rng.uniform(0.92, 1.1), rng.uniform(0.12, 0.2)), at, rng.uniform(0.65, 1.0))
            at += rng.uniform(0.2, 0.29)
        return -2.4, 0.2, 0.07
    if base in ("pig_squeal", "boar_squeal"):
        lo = 0.72 if base == "boar_squeal" else 1.0
        add(call(0.72, [(0, 620 * lo), (0.15, 1250 * lo), (0.6, 1480 * lo), (1, 780 * lo)],
                 [(0, [(1400 * lo, 600, 1.0), (2700 * lo, 800, 0.8), (4200 * lo, 1100, 0.4)])],
                 HUMP, rng, tilt=3.5, breath=0.2, rough_hz=105.0, rough=0.45, jitter=0.04))
        return -1.8, 0.32, 0.11
    if base == "boar_snort":                         # a boar that stands and faces: one hard whoof
        add(hiss(0.26, 160, 2300, SNAP, rng, "pink"), 0.01, 0.9)
        add(_grunt(rng, 84, 0.28, 0.7), 0.0, 0.8)
        return -1.8, 0.28, 0.1

    # ---------------------------------------------------------------- the yard
    if base == "hen_cluck":
        at = 0.01
        for _ in range(3 + var):
            add(_cluck(rng, 560 * k * rng.uniform(0.93, 1.07)), at, rng.uniform(0.6, 1.0))
            at += rng.uniform(0.15, 0.26)
        return -2.6, 0.18, 0.06
    if base == "hen_croon":                          # settling down: a long soft rising creak
        add(call(0.9, [(0, 430), (0.6, 520), (1, 610)], [(0, [(900, 420, 1.0), (1900, 600, 0.3)])], SWELL, rng,
                 tilt=8.0, breath=0.12, rough_hz=19.0, rough=0.5))
        return -2.9, 0.18, 0.06
    if base == "hen_alarm":                          # buk buk buk, b-GAWK
        for i in range(4):
            add(_cluck(rng, 620 + 25 * i), 0.01 + 0.14 * i, 0.5 + 0.1 * i)
        add(call(0.42, [(0, 620), (0.25, 1080), (0.6, 960), (1, 560)],
                 [(0, [(1150, 480, 1.0), (2400, 800, 0.8), (3900, 1000, 0.35)])], HUMP, rng,
                 tilt=3.0, breath=0.22, rough_hz=88.0, rough=0.35), 0.60)
        return -1.8, 0.3, 0.11
    if base == "cock_crow":                          # four notes, as long as the crow in his clip
        mouth = [(0, [(1050, 460, 1.0), (2150, 620, 0.85), (3500, 900, 0.4)])]
        for t0, d, p, a in [(0.02, 0.17, [(0, 520), (0.5, 640), (1, 600)], 0.7),
                            (0.23, 0.20, [(0, 700), (0.5, 860), (1, 800)], 0.85),
                            (0.47, 0.30, [(0, 820), (0.4, 1010), (1, 900)], 1.0),
                            (0.80, 0.98, [(0, 900), (0.15, 1060), (0.55, 930), (1, 520)], 0.95)]:
            add(call(d, [(u, f * k) for u, f in p], mouth, [(0, 0), (0.12, 1.0), (0.6, 0.8), (1, 0)], rng, tilt=3.0,
                     breath=0.14, rough_hz=72.0, rough=0.18, jitter=0.012), t0, a)
        return -1.8, 0.5, 0.2
    if base == "wing_flap":                          # a hen's short stiff wings
        for i in range(6):
            add(hiss(0.07, 180, 2600, SNAP, rng, "pink"), 0.01 + 0.095 * i + rng.uniform(0, 0.01),
                rng.uniform(0.6, 1.0), rng.uniform(-0.3, 0.3))
        return -2.8, 0.15, 0.05
    if base == "wing_flutter":                       # small birds getting up together
        at = 0.0
        while at < 0.75:
            add(hiss(0.032, 700, 5200, SNAP, rng, "pink"), at, (1.0 - at) * rng.uniform(0.5, 1.0), rng.uniform(-0.6, 0.6))
            at += rng.uniform(0.018, 0.036)
        return -2.8, 0.15, 0.05
    if base == "dog_bark":
        for i in range({1: 2, 2: 1, 3: 3}[var]):
            add(_bark(rng, 330 * k * rng.uniform(0.95, 1.06)), 0.01 + i * 0.29 + rng.uniform(0, 0.03), [1.0, 0.85, 0.95][i])
        return -1.8, 0.38, 0.14
    if base == "dog_whine":                          # pleased to see you
        add(call(0.42, [(0, 760), (0.5, 1120), (1, 880)], [(0, [(1000, 500, 1.0), (2200, 600, 0.25)])], SWELL, rng,
                 tilt=13.0, breath=0.12), 0.01, 0.8)
        add(call(0.34, [(0, 900), (0.4, 1240), (1, 780)], [(0, [(1100, 500, 1.0), (2300, 600, 0.25)])], SWELL, rng,
                 tilt=13.0, breath=0.12), 0.52, 1.0)
        return -2.9, 0.2, 0.07
    if base in ("dog_yelp", "wolf_yelp"):
        lo = 0.74 if base == "wolf_yelp" else 1.0
        for i, d in enumerate([0.2, 0.26]):
            add(call(d, [(0, 620 * lo), (0.2, 1350 * lo), (1, 560 * lo)],
                     [(0, [(1100, 480, 1.0), (2300, 700, 0.6), (3600, 900, 0.2)])], SNAP, rng,
                     tilt=6.0, breath=0.18, jitter=0.02), 0.01 + 0.27 * i, 1.0 - 0.3 * i)
        return -1.8, 0.35, 0.13
    if base == "cat_meow":
        add(call(0.62 * long_k, [(0, 470 * k), (0.35, 720 * k), (0.7, 640 * k), (1, 430 * k)],
                 [(0, [(420, 260, 1.0), (2300, 500, 0.35), (3400, 800, 0.1)]),
                  (0.4, [(950, 360, 1.0), (1700, 480, 0.8), (3500, 900, 0.3)]),
                  (1, [(480, 280, 1.0), (1000, 400, 0.4), (3200, 800, 0.08)])],
                 [(0, 0), (0.25, 0.85), (0.5, 1.0), (1, 0)], rng, tilt=6.0, breath=0.1))
        return -2.5, 0.24, 0.08
    if base == "cat_purr":                           # in and out, 26 pulses a second
        n = int(2.3 * SR)
        t = np.arange(n) / SR
        pulse = np.maximum(0.0, np.sin(TWO_PI * 26.0 * t + 0.4 * np.sin(TWO_PI * 0.9 * t))) ** 3
        purr = g.sos_filter(g.colored_noise(n, "pink", rng), 70.0, 620.0, order=2) * pulse
        purr *= 0.35 + 0.65 * np.abs(np.sin(math.pi * t / 1.15)) ** 0.6
        add(purr / float(np.max(np.abs(purr))) * _line([(0, 0), (0.1, 1), (0.88, 1), (1, 0)], t / 2.3))
        return -2.9, 0.1, 0.03
    if base == "cat_hiss":
        add(hiss(0.62, 1900, 9000, [(0, 0), (0.1, 1.0), (0.5, 0.6), (1, 0)], rng))
        return -2.4, 0.18, 0.06
    if base == "cat_yowl":                           # trodden on
        add(call(0.6, [(0, 640), (0.2, 1180), (0.6, 1020), (1, 560)],
                 [(0, [(1200, 480, 1.0), (2400, 700, 0.9), (3900, 1000, 0.4)])], HUMP, rng, tilt=3.5, breath=0.25,
                 rough_hz=64.0, rough=0.4))
        return -1.8, 0.32, 0.11

    # ---------------------------------------------------------------- the wilds
    if base == "deer_bleat":
        add(call(0.36 * long_k, [(0, 430 * k), (0.4, 520 * k), (1, 400 * k)],
                 [(0, [(700, 320, 1.0), (1700, 480, 0.4), (3000, 700, 0.12)])], SWELL, rng, tilt=7.0, breath=0.22,
                 shake_hz=14.0, shake=0.015))
        return -2.9, 0.4, 0.15
    if base == "deer_alarm":                         # the blow: a sharp whistle of breath, then the bark
        add(hiss(0.22, 900, 5200, SNAP, rng, "pink"), 0.01, 0.8)
        add(_bark(rng, 410, 0.2, 1.1), 0.03, 0.7)
        return -2.0, 0.45, 0.17
    if base == "deer_cry":                           # hurt
        add(call(0.55, [(0, 620), (0.25, 900), (1, 520)], [(0, [(1050, 420, 1.0), (2200, 620, 0.7), (3500, 900, 0.3)])],
                 HUMP, rng, tilt=5.0, breath=0.2, shake_hz=15.0, shake=0.02, rough_hz=60.0, rough=0.2))
        return -1.9, 0.42, 0.16
    if base == "stag_roar":                          # the rut's bellow, from the chest, with a groan after it
        add(call(1.7, [(0, 108), (0.2, 152), (0.65, 136), (1, 82)],
                 [(0, [(330, 200, 1.0), (760, 280, 0.4), (2000, 600, 0.08)]),
                  (0.25, [(540, 240, 1.0), (980, 320, 0.75), (2300, 700, 0.22)]),
                  (1, [(300, 200, 1.0), (700, 280, 0.35), (1900, 600, 0.05)])],
                 [(0, 0), (0.15, 1.0), (0.65, 0.85), (1, 0)], rng, tilt=2.5, breath=0.22, rough_hz=31.0, rough=0.5,
                 jitter=0.02))
        add(_grunt(rng, 78, 0.24), 1.8, 0.5)
        return -1.8, 0.6, 0.24
    if base == "fox_bark":                           # three dry yaps at night
        for i in range(3):
            add(_bark(rng, 520 * k * (1.0 - 0.04 * i), 0.14, 1.3), 0.01 + 0.3 * i, 1.0 - 0.1 * i)
        return -2.2, 0.5, 0.2
    if base == "fox_scream":
        add(call(0.85, [(0, 560), (0.3, 1040), (0.7, 930), (1, 480)],
                 [(0, [(1250, 460, 1.0), (2500, 700, 0.85), (3900, 1000, 0.35)])], HUMP, rng, tilt=3.0, breath=0.35,
                 rough_hz=58.0, rough=0.5, jitter=0.03))
        return -1.9, 0.5, 0.2
    if base == "rabbit_thump":                       # a hind foot on the ground: look out
        for i in range(2):
            add(g.impact_thud(0.13, 150.0, 58.0, drive=1.3, noise_mix=0.3, rng=rng), 0.01 + 0.23 * i, 1.0 - 0.15 * i)
        return -2.4, 0.16, 0.05
    if base == "rabbit_squeal":
        add(call(0.4, [(0, 1250), (0.3, 1780), (1, 1200)], [(0, [(1800, 900, 1.0), (3600, 1200, 0.6)])], HUMP, rng,
                 tilt=6.0, breath=0.2, shake_hz=17.0, shake=0.04))
        return -2.2, 0.3, 0.1
    if base == "crow_caw":
        n = {1: 2, 2: 3, 3: 1}[var]
        for i in range(n):
            add(_caw(rng, 470 * k * rng.uniform(0.97, 1.03), 0.34 if i < n - 1 else 0.42), 0.01 + i * 0.5, 1.0 - 0.1 * i)
        return -2.0, 0.5, 0.2
    if base == "crow_alarm":
        for i in range(5):
            add(_caw(rng, 560 * rng.uniform(0.96, 1.05), 0.17), 0.01 + i * 0.2, rng.uniform(0.8, 1.0))
        return -1.9, 0.5, 0.2
    if base == "bird_song":                          # a phrase of a songbird: whistles, a turn, a trill
        at = 0.02
        top = 3300.0 * k
        for _ in range(4 + var):
            a, b = top * rng.uniform(0.78, 1.2), top * rng.uniform(0.78, 1.25)
            d = rng.uniform(0.07, 0.17)
            add(_chirp([(0, a), (0.5, (a + b) * 0.5 * rng.uniform(0.95, 1.1)), (1, b)], d, rng), at, rng.uniform(0.6, 1.0))
            at += d + rng.uniform(0.03, 0.09)
        for i in range(5 + 2 * var):
            add(_chirp([(0, top * 1.22), (1, top * 0.96)], 0.042, rng), at, 0.75 - 0.05 * i)
            at += 0.062
        return -2.9, 0.45, 0.17
    if base == "bird_alarm":
        for i in range(5):
            add(_chirp([(0, 5200), (0.3, 4300), (1, 3500)], 0.045, rng), 0.01 + 0.105 * i, 0.9)
            add(hiss(0.02, 2500, 8000, SNAP, rng), 0.01 + 0.105 * i, 0.25)
        return -2.8, 0.35, 0.12

    # ---------------------------------------------------------------- the things that bite
    if base == "wolf_howl":
        add(call(2.9 if var == 1 else 2.5,
                 [(0, 250 * k), (0.12, 390 * k), (0.2, 455 * k), (0.62, 440 * k), (0.8, 400 * k), (1, 285 * k)],
                 [(0, [(360, 220, 1.0), (900, 320, 0.25), (2400, 600, 0.04)]),
                  (0.2, [(480, 240, 1.0), (980, 340, 0.4), (2500, 600, 0.06)]),
                  (1, [(360, 220, 1.0), (850, 320, 0.15), (2300, 600, 0.02)])],
                 [(0, 0), (0.12, 0.7), (0.3, 1.0), (0.7, 0.85), (1, 0)], rng, tilt=9.0, breath=0.07, shake_hz=5.2,
                 shake=0.006, jitter=0.01))
        return -2.0, 0.85, 0.36
    if base == "wolf_growl":                         # as it gathers itself to spring
        add(call(0.95 * long_k, [(0, 74 * k), (0.6, 86 * k), (1, 96 * k)],
                 [(0, [(380, 240, 1.0), (1050, 400, 0.6), (2400, 800, 0.22)])],
                 [(0, 0), (0.25, 0.6), (0.8, 1.0), (1, 0)], rng, tilt=2.5, breath=0.35, rough_hz=37.0, rough=0.7,
                 jitter=0.05))
        return -2.0, 0.28, 0.1
    if base == "wolf_snarl":                         # the spring itself
        add(call(0.42, [(0, 150 * k), (0.25, 245 * k), (1, 130 * k)],
                 [(0, [(720, 320, 1.0), (1500, 480, 0.85), (2900, 900, 0.5)])], SNAP, rng, tilt=2.0, breath=0.4,
                 rough_hz=52.0, rough=0.6, jitter=0.05))
        return -1.6, 0.28, 0.1
    if base == "wolf_whimper":                       # its last
        for i, (d, hz, a) in enumerate([(0.4, 760, 1.0), (0.36, 640, 0.7), (0.5, 500, 0.45)]):
            add(call(d, [(0, hz), (0.3, hz * 1.12), (1, hz * 0.66)], [(0, [(820, 400, 1.0), (1900, 600, 0.25)])], SWELL,
                     rng, tilt=10.0, breath=0.3), 0.01 + 0.48 * i, a)
        return -2.4, 0.4, 0.15
    if base == "rat_screech":
        add(call(0.3, [(0, 2100), (0.3, 2900), (1, 1900)], [(0, [(2700, 1300, 1.0), (5200, 1600, 0.6)])], HUMP, rng,
                 tilt=5.0, breath=0.25, rough_hz=120.0, rough=0.35, jitter=0.04))
        return -2.2, 0.3, 0.11
    if base == "bat_chitter":
        at = 0.01
        for _ in range(7):
            add(_chirp([(0, 7200 * rng.uniform(0.92, 1.05)), (1, 4300)], 0.024, rng), at, rng.uniform(0.5, 1.0),
                rng.uniform(-0.4, 0.4))
            at += rng.uniform(0.035, 0.08)
        return -2.9, 0.4, 0.16
    if base == "spider_hiss":                        # rearing: breath through a shell, and the fangs ticking
        add(hiss(0.85, 1300, 6800, [(0, 0), (0.3, 0.7), (0.75, 1.0), (1, 0)], rng), 0.01, 0.8)
        g.scatter_grains(buf, 0.08, 0.7, 22, 2200.0, 7200.0, 0.008, 0.55, rng, sharpness=2.6, spread=0.3)
        return -2.2, 0.35, 0.14
    if base == "spider_shriek":
        add(call(0.45, [(0, 1500), (0.2, 2150), (1, 980)], [(0, [(2100, 900, 1.0), (4200, 1400, 0.8)])], SNAP, rng,
                 tilt=3.0, breath=0.5, rough_hz=96.0, rough=0.65, jitter=0.06))
        g.scatter_grains(buf, 0.02, 0.4, 16, 2600.0, 8200.0, 0.008, 0.5, rng, sharpness=2.6, spread=0.3)
        return -1.8, 0.35, 0.14

    if base == "stone_grate":                        # a slab, or one who sleeps like a slab, moves: the weight, and over it a dry scrape
        n = int(1.2 * SR)
        u = np.arange(n) / n
        slow = g.sos_filter(rng.standard_normal(n), None, 9.0, order=2)
        slow = np.clip(0.62 + 0.55 * slow / max(1e-9, float(np.max(np.abs(slow)))), 0.0, None)     # it goes by jerks
        loud = _line([(0, 0), (0.12, 1.0), (0.55, 0.75), (0.8, 0.9), (1, 0)], u)
        low = g.sos_filter(g.colored_noise(n, "brown", rng), 30.0, 210.0, order=3)
        add(low / max(1e-9, float(np.max(np.abs(low)))) * loud, 0.01, 0.95)
        add(g.impact_thud(0.42, 66.0, 28.0, drive=1.5, noise_mix=0.12, rng=rng), 0.07, 0.6)
        teeth = np.zeros(n)                          # grain against grain: the edge catches and lets go, 70 to 130 times a second
        t0 = 0.0
        while t0 < 1.19:
            i = int(t0 * SR)
            m = min(n - i, int(0.012 * SR))
            teeth[i:i + m] += np.exp(-np.arange(m) / (0.0028 * SR)) * rng.uniform(0.45, 1.0)
            t0 += rng.uniform(1.0 / 130.0, 1.0 / 70.0)
        dry = g.sos_filter(rng.standard_normal(n) * (0.18 + teeth), 420.0, 1900.0, order=3)
        dry = dry / max(1e-9, float(np.max(np.abs(dry)))) * loud * slow
        add(dry, 0.02, 1.6)
        return -2.0, 0.42, 0.14

    # ---------------------------------------------------------------- the open country (the beasts of the lands)
    # AU: hardly any echo of their own. A comb's tail holds the last pitch, so a chirp or a hoot rang on like glass between
    # its notes; out of doors the place gives the echo (game/audio/world/places_voice.gd).
    if base == "seal_bark":                          # from a rock in the surf: gruff, wet, through a thick neck
        for i in range(2 + var):
            hz = 215 * k * (1.0 + 0.05 * math.sin(i * 2.0))
            add(call(0.33, [(0, hz * 0.85), (0.3, hz * 1.3), (1, hz * 0.8)],
                     [(0, [(380, 240, 1.0), (900, 380, 0.4), (2100, 700, 0.12)]),
                      (0.3, [(640, 300, 1.0), (1250, 460, 0.8), (2500, 800, 0.3)]),
                      (1, [(360, 240, 1.0), (850, 360, 0.3), (2000, 700, 0.08)])],
                     HUMP, rng, tilt=3.0, breath=0.3, rough_hz=46.0, rough=0.6, jitter=0.03), 0.01 + 0.44 * i, 1.0 - 0.1 * i)
        return -2.0, 0.5, 0.18
    if base == "seal_growl":
        add(call(1.1, [(0, 88), (0.5, 118), (1, 80)], [(0, [(340, 220, 1.0), (880, 360, 0.5), (2100, 700, 0.2)])], SWELL, rng,
                 tilt=3.0, breath=0.45, rough_hz=29.0, rough=0.7, jitter=0.04))
        return -2.2, 0.3, 0.1
    if base == "snake_rattle":                       # some sixty strokes a second on dry horn, up at once and held: go no nearer
        n = int(2.3 * SR)
        u = np.arange(n) / n
        s = np.zeros(n)
        at, rate = 0.0, 44.0
        while at < 2.28:
            i = int(at * SR)
            m = min(n - i, int(0.014 * SR))
            s[i:i + m] += np.exp(-np.arange(m) / (0.0031 * SR)) * rng.uniform(0.65, 1.0)
            rate = min(62.0, rate + 1.3)
            at += rng.uniform(0.94, 1.06) / rate
        dry = g.sos_filter(rng.standard_normal(n) * s, 3000.0, 9800.0, order=2)
        low = g.sos_filter(rng.standard_normal(n) * s, 900.0, 2400.0, order=2)
        dry = dry / max(1e-9, float(np.max(np.abs(dry)))) + 0.22 * low / max(1e-9, float(np.max(np.abs(low))))
        add(dry * _line([(0, 0), (0.07, 0.8), (0.3, 1.0), (0.88, 0.95), (1, 0)], u))
        return -2.2, 0.16, 0.05
    if base == "adder_hiss":                         # out, long; in, short; out again
        add(hiss(0.95, 1100, 6200, [(0, 0), (0.12, 0.8), (0.6, 1.0), (1, 0)], rng), 0.01, 1.0)
        add(hiss(0.3, 800, 3600, SWELL, rng, "pink"), 1.02, 0.35)
        add(hiss(0.7, 1100, 6200, [(0, 0), (0.15, 1.0), (0.5, 0.7), (1, 0)], rng), 1.36, 0.8)
        return -2.6, 0.12, 0.04
    if base == "frog_croak":                         # a bubble of skin: each note a rattle of its own
        at = 0.01
        for i in range({1: 4, 2: 3, 3: 6}[var]):
            hz = 640 * k * rng.uniform(0.97, 1.03)
            add(call(0.13, [(0, hz * 0.86), (0.6, hz * 1.14), (1, hz * 1.02)], [(0, [(760 * k, 300, 1.0), (1750 * k, 420, 0.75), (3000, 700, 0.12)])],
                     HUMP, rng, tilt=4.0, breath=0.05, rough_hz=64.0, rough=0.85, jitter=0.01), at, rng.uniform(0.75, 1.0))
            at += 0.2 + rng.uniform(0.0, 0.05)
        return -2.6, 0.3, 0.05
    if base == "toad_trill":                         # AU: one clear note cut into forty a second, held as long as the breath lasts
        hz = 1340 * k                                # (a toad's trill stands at 1.1 to 1.8 kHz; at 330 Hz it was a door)
        add(call(1.35 * long_k, [(0, hz * 0.94), (0.15, hz), (1, hz * 1.02)], [(0, [(1400, 420, 1.0), (2800, 700, 0.12)])],
                 [(0, 0), (0.18, 0.75), (0.85, 1.0), (1, 0)], rng, tilt=14.0, breath=0.04, rough_hz=38.0 * k, rough=0.95, jitter=0.006))
        return -2.7, 0.3, 0.04
    if base == "coyote_yip":                         # yaps that trip over each other, and a howl that breaks
        at = 0.01
        for i in range(3 + var):
            add(_bark(rng, (610 + 45 * i) * k, 0.12, 1.35), at, 0.6 + 0.06 * i)
            at += rng.uniform(0.15, 0.24)
        add(call(1.45, [(0, 560 * k), (0.16, 1010 * k), (0.42, 900 * k), (0.5, 1160 * k), (0.8, 980 * k), (1, 620 * k)],
                 [(0, [(620, 300, 1.0), (1500, 420, 0.4), (2900, 700, 0.1)]), (0.3, [(980, 340, 1.0), (1900, 500, 0.6), (3100, 800, 0.2)]),
                  (1, [(600, 300, 1.0), (1400, 420, 0.3), (2800, 700, 0.05)])],
                 [(0, 0), (0.12, 1.0), (0.7, 0.85), (1, 0)], rng, tilt=8.0, breath=0.08, shake_hz=7.5, shake=0.02, jitter=0.012), at + 0.04, 1.0)
        return -2.0, 0.5, 0.09
    if base == "camel_groan":                        # he complains, with water in his throat
        add(call(1.75 * long_k, [(0, 104 * k), (0.3, 138 * k), (0.65, 122 * k), (1, 84 * k)],
                 [(0, [(320, 200, 1.0), (760, 280, 0.35), (2100, 600, 0.08)]), (0.35, [(560, 260, 1.0), (1080, 360, 0.75), (2300, 700, 0.25)]),
                  (1, [(300, 200, 1.0), (720, 280, 0.3), (2000, 600, 0.04)])],
                 [(0, 0), (0.18, 0.9), (0.6, 1.0), (1, 0)], rng, tilt=3.0, breath=0.2, rough_hz=16.5, rough=0.62, jitter=0.03))
        return -2.1, 0.4, 0.14
    if base == "musk_ox_roar":                       # out of a barrel under a blanket
        add(call(1.35 * long_k, [(0, 54 * k), (0.3, 74 * k), (0.7, 68 * k), (1, 48 * k)],
                 [(0, [(230, 160, 1.0), (560, 240, 0.4), (1500, 600, 0.08)]), (0.3, [(330, 200, 1.0), (720, 300, 0.6), (1700, 700, 0.18)]),
                  (1, [(210, 160, 1.0), (520, 240, 0.25), (1400, 600, 0.04)])],
                 [(0, 0), (0.2, 1.0), (0.7, 0.8), (1, 0)], rng, tilt=2.6, breath=0.35, rough_hz=24.0, rough=0.6, jitter=0.03))
        return -1.9, 0.45, 0.16
    if base == "elephant_rumble":                    # more in the ribs than in the ear
        add(call(2.7, [(0, 23 * k), (0.35, 31 * k), (0.7, 28 * k), (1, 21 * k)],
                 [(0, [(105, 90, 1.0), (260, 160, 0.5), (620, 260, 0.16)])], [(0, 0), (0.25, 0.9), (0.7, 1.0), (1, 0)], rng, tilt=1.6, breath=0.1,
                 jitter=0.02))
        return -1.9, 0.5, 0.18
    if base == "elephant_trumpet":                   # breath forced through two metres of trunk
        add(call(1.35, [(0, 300), (0.14, 470), (0.5, 640), (0.75, 590), (1, 360)],
                 [(0, [(820, 420, 1.0), (1700, 700, 0.6), (3000, 1100, 0.3)]), (0.4, [(1250, 560, 1.0), (2300, 900, 0.95), (3900, 1300, 0.6)]),
                  (1, [(760, 420, 1.0), (1600, 700, 0.5), (2900, 1100, 0.15)])],
                 [(0, 0), (0.1, 0.9), (0.6, 1.0), (1, 0)], rng, tilt=1.2, breath=0.32, rough_hz=41.0, rough=0.5, jitter=0.03))
        add(_grunt(rng, 62, 0.4, 0.6), 1.36, 0.35)
        return -1.5, 0.6, 0.22
    if base == "marten_chatter":
        at = 0.01
        for i in range(9):
            add(_bark(rng, 960 * rng.uniform(0.94, 1.08), 0.06, 1.8), at, rng.uniform(0.7, 1.0))
            at += rng.uniform(0.075, 0.1)
        add(call(0.45, [(0, 700), (0.4, 1050), (1, 640)], [(0, [(1500, 600, 1.0), (3000, 900, 0.7)])], HUMP, rng, tilt=4.0, breath=0.4,
                 rough_hz=70.0, rough=0.6), at + 0.05, 0.8)
        return -2.3, 0.35, 0.12
    if base == "otter_chirp":                        # one whistles, where are you
        for i in range(1 + var):
            add(_chirp([(0, 2500 * k), (0.45, 3700 * k), (1, 3000 * k)], 0.17, rng), 0.01 + 0.34 * i, 1.0 - 0.12 * i)
        return -2.7, 0.25, 0.04
    if base == "squirrel_chatter":                   # it scolds from behind the trunk
        at = 0.01
        for i in range(8):
            add(call(0.05, [(0, 1750), (0.4, 1500), (1, 1050)], [(0, [(1900, 800, 1.0), (3600, 1100, 0.6)])], SNAP, rng, tilt=4.0, breath=0.35,
                     rough_hz=140.0, rough=0.4), at, rng.uniform(0.6, 1.0))
            at += rng.uniform(0.085, 0.14)
        add(call(0.55, [(0, 1450), (0.25, 1850), (1, 1150)], [(0, [(2000, 800, 1.0), (3800, 1100, 0.5)])], HUMP, rng, tilt=5.0, breath=0.3,
                 rough_hz=95.0, rough=0.6), at + 0.05, 0.9)
        return -2.6, 0.35, 0.13
    if base == "swan_call":                          # a short horn through the nose, twice
        for i, f in enumerate([1.0, 0.86]):
            add(call(0.38, [(0, 420 * f), (0.3, 560 * f), (1, 470 * f)], [(0, [(900, 300, 1.0), (1750, 420, 0.8), (3100, 800, 0.25)])], HUMP, rng,
                     tilt=4.0, breath=0.12, rough_hz=52.0, rough=0.25), 0.01 + 0.52 * i, 1.0 - 0.15 * i)
        return -2.2, 0.35, 0.06
    if base == "swan_hiss":
        add(hiss(1.0, 700, 5200, [(0, 0), (0.15, 0.9), (0.6, 1.0), (1, 0)], rng, "pink"))
        add(_grunt(rng, 150, 0.22, 0.5), 0.92, 0.3)
        return -2.5, 0.2, 0.07
    if base == "hedgehog_snuffle":
        at = 0.01
        for i in range(9):
            add(hiss(rng.uniform(0.05, 0.09), 900, 5200, HUMP, rng, "pink"), at, rng.uniform(0.4, 1.0))
            at += rng.uniform(0.11, 0.2)
        return -2.9, 0.1, 0.03
    if base == "monkey_howl":                        # from the top of the tree, for the whole valley
        at = 0.01
        for i in range(4):
            add(call(0.2, [(0, 290 + 40 * i), (0.6, 430 + 60 * i), (1, 340 + 40 * i)], [(0, [(520, 260, 1.0), (1000, 360, 0.6)])], HUMP, rng, tilt=6.0,
                     breath=0.15), at, 0.5 + 0.13 * i)
            at += 0.27
        add(call(0.95, [(0, 480), (0.25, 860), (0.7, 780), (1, 420)], [(0, [(860, 340, 1.0), (1700, 520, 0.7), (3000, 800, 0.25)])], HUMP, rng,
                 tilt=3.0, breath=0.42, shake_hz=9.0, shake=0.03, rough_hz=38.0, rough=0.6, jitter=0.03), at, 1.0)      # AU: a howler roars, it does not sing
        return -1.9, 0.5, 0.09
    if base == "jaguar_saw":                         # a saw in wet wood, in and out
        at = 0.01
        for i in range(6):
            add(call(0.24, [(0, 66), (0.4, 78), (1, 58)], [(0, [(300, 200, 1.0), (820, 360, 0.7), (1900, 800, 0.35)])], HUMP, rng, tilt=2.0,
                     breath=0.6, rough_hz=30.0, rough=0.7, jitter=0.05), at, 0.6 + 0.4 * math.sin(math.pi * (i + 0.5) / 6))
            add(hiss(0.13, 500, 2600, HUMP, rng, "pink"), at + 0.25, 0.25)
            at += 0.42
        return -2.0, 0.55, 0.2
    if base == "tapir_whistle":                      # so thin, for so much animal
        add(_chirp([(0, 1900), (0.3, 3100), (0.55, 2700), (0.75, 3000), (1, 2000)], 0.75, rng), 0.01, 1.0)
        return -2.8, 0.3, 0.05
    if base == "gull_cry":
        for i in range(2 + 2 * (var - 1)):
            f = (1.0 - 0.05 * i) * k
            add(call(0.36 if i else 0.62, [(0, 820 * f), (0.25, 1340 * f), (0.7, 1120 * f), (1, 760 * f)],
                     [(0, [(1500, 460, 1.0), (2700, 700, 0.8), (4200, 1000, 0.3)])], HUMP, rng, tilt=2.5, breath=0.14, rough_hz=70.0, rough=0.2),
                0.01 + (0.7 if i else 0.0) + 0.42 * max(0, i - 1), 1.0 - 0.09 * i)
        return -2.0, 0.35, 0.06
    if base == "owl_hoot":                           # hoo; and after a breath, hu-hu-hoo
        hz = 345 * k
        for t0, d, a in ([(0.01, 0.62, 0.9), (1.35, 0.12, 0.5), (1.55, 0.12, 0.6), (1.78, 0.85, 1.0)] if var == 1 else [(0.01, 0.7, 1.0), (1.0, 0.7, 0.75)]):
            add(call(d, [(0, hz * 0.84), (0.3, hz), (0.7, hz * 0.96), (1, hz * 0.78)],      # AU: it swells up and sinks; held level it was a flute
                     [(0, [(400, 260, 1.0), (900, 300, 0.05)])], HUMP, rng, tilt=22.0,
                     breath=0.05, shake_hz=11.0, shake=0.004, shake_amp=0.15 if d > 0.5 else 0.0), t0, a)
        return -2.6, 0.5, 0.1
    if base == "hawk_cry":
        add(call(1.05, [(0, 2100), (0.1, 3050), (0.5, 2800), (1, 1850)], [(0, [(2900, 1100, 1.0), (5200, 1500, 0.5)])], [(0, 0), (0.08, 1.0), (0.6, 0.8), (1, 0)],
                 rng, tilt=5.0, breath=0.3, rough_hz=88.0, rough=0.45, jitter=0.012))
        return -2.2, 0.45, 0.08
    if base == "parrot_squawk":
        for i in range(3):
            add(call(0.24, [(0, 880), (0.2, 1500), (1, 940)], [(0, [(1700, 600, 1.0), (3100, 900, 0.9), (4600, 1200, 0.4)])], SNAP, rng, tilt=2.0,
                     breath=0.3, rough_hz=92.0, rough=0.65, jitter=0.04), 0.01 + 0.31 * i, 1.0 - 0.12 * i)
        return -2.0, 0.3, 0.05
    if base == "step_shell":                         # a crab goes sideways over stones
        g.scatter_grains(buf, 0.004, 0.16, 9, 2200.0, 6800.0, 0.006, 0.8, rng, sharpness=2.2, spread=0.3)
        return -3.0, 0.08, 0.03
    if base == "shell_tick":                         # a beetle's joints
        at = 0.01
        for i in range(7):
            g.scatter_grains(buf, at, 0.012, 2, 3000.0, 8200.0, 0.005, rng.uniform(0.5, 1.0), rng, sharpness=2.6, spread=0.1)
            at += rng.uniform(0.045, 0.13)
        return -3.0, 0.12, 0.04

    # ---------------------------------------------------------------- feet
    if base == "step_cloven":                        # one small split hoof on turf: sheep, goats, pigs, deer
        add(g.impact_thud(0.08, 190.0 * k, 88.0 * k, drive=1.2, noise_mix=0.35, rng=rng), 0.003, 0.9)
        add(hiss(0.07, 700, 3600, SNAP, rng, "pink"), 0.006, 0.3)
        return -2.8, 0.12, 0.04
    if base == "step_heavy":                         # a cow's foot: slow, soft and a long way down
        add(g.impact_thud(0.2, 92.0 * k, 42.0 * k, drive=1.4, noise_mix=0.25, rng=rng), 0.003, 1.0)
        add(hiss(0.16, 300, 2200, HUMP, rng, "pink"), 0.012, 0.3)
        return -2.6, 0.16, 0.05
    if base == "step_paw":                           # a dog at a trot: pads, and a little claw
        add(g.impact_thud(0.06, 170.0 * k, 90.0 * k, drive=1.0, noise_mix=0.3, rng=rng), 0.002, 0.7)
        g.scatter_grains(buf, 0.004, 0.02, 3, 2400.0, 5200.0, 0.005, 0.22, rng, sharpness=1.8, spread=0.1)
        return -3.0, 0.1, 0.03
    raise ValueError(f"No synthesis recipe defined for animal cue '{name}'")
