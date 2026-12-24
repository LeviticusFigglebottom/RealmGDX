#!/usr/bin/env python3
"""The voices of the peoples: a mutter without words, by people, throat and mood (data/audio/voices.json).

    python3 -B tools/audio_synth/voices.py [people ...] [--jobs 2]     makes the files and game/audio/voice_sounds.json
    python3 -B tools/audio_synth/voices.py --manifest                  writes the manifest from what is there

One file holds one throat's takes with silence between them; the manifest says where each begins and how long it is, so
that the game plays from a place in it. A throat is a glottal source (harmonics that fall with the pitch's own jitter)
through five resonances in a row, as they lie in a mouth that moves from sound to sound; stops are a closed mouth and a
burst, hisses are noise in their band, a breath goes through the same mouth. The same name gives the same samples.
Nobody here can hear: measures() says how far two peoples lie apart, in numbers.
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy import signal

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import au_kit as k  # noqa: E402

ROOT = HERE.parents[1]
DATA = ROOT / "data/audio/voices.json"
OUT = ROOT / "game/audio/sfx"
MANIFEST = ROOT / "game/audio/voice_sounds.json"
SR = k.SR
CR = 250                                                 # the mouth's own rate: places a second
# Vowels: F1, F2, F3 of a grown man.
VOWEL = {"a": (730, 1200, 2500), "ae": (640, 1650, 2450), "e": (470, 1850, 2520), "i": (300, 2200, 2950), "o": (470, 860, 2400), "oo": (600, 950, 2450),
         "u": (330, 800, 2250), "y": (310, 1750, 2200), "oe": (430, 1550, 2300), "x": (520, 1430, 2450)}
LONG = {"aa": "a", "ii": "i", "uu": "u"}
#          F1, F2, F3, how loud the voice is, seconds
VOICED = {"m": (260, 1050, 2200, 0.32, 0.065), "n": (270, 1500, 2500, 0.32, 0.06), "ng": (280, 1900, 2500, 0.28, 0.07), "l": (360, 1250, 2750, 0.5, 0.055), "r": (420, 1250, 1700, 0.5, 0.055),
          "rr": (430, 1300, 2000, 0.55, 0.095), "w": (310, 680, 2250, 0.4, 0.055), "j": (290, 2150, 2900, 0.42, 0.05), "v": (300, 1100, 2300, 0.25, 0.06), "z": (290, 1650, 2550, 0.22, 0.07),
          "zh": (300, 1800, 2400, 0.22, 0.07), "th": (300, 1350, 2550, 0.16, 0.065)}
#          F2 the mouth comes from, burst's band, closed for, breath after, voiced
STOP = {"p": (850, 500, 1800, 0.055, 0.022, 0), "t": (1750, 2800, 6500, 0.05, 0.026, 0), "k": (1700, 1400, 3200, 0.055, 0.032, 0), "q": (1150, 900, 2100, 0.06, 0.02, 0),
        "b": (850, 400, 1500, 0.05, 0.004, 1), "d": (1700, 2300, 5200, 0.042, 0.004, 1), "g": (1650, 1200, 2700, 0.05, 0.006, 1)}
#          noise band, how loud, seconds
HISS = {"s": (4300, 8800, 0.16, 0.085), "sh": (2200, 5600, 0.18, 0.085), "f": (1800, 8500, 0.06, 0.075), "th": (1600, 7000, 0.045, 0.065), "kh": (1000, 2700, 0.13, 0.075), "h": (0, 0, 0.0, 0.055),
        "v": (1500, 6500, 0.03, 0.06), "z": (4300, 8800, 0.07, 0.07), "zh": (2200, 5400, 0.09, 0.07)}


def data() -> dict:
    return json.loads(DATA.read_text(encoding="utf-8"))


def draw(rng: np.random.Generator, weights: dict) -> str:
    names = [n for n, w in weights.items() if w > 0]
    w = np.array([weights[n] for n in names], dtype=float)
    return names[int(np.searchsorted(np.cumsum(w) / w.sum(), rng.random(), side="right").clip(0, len(names) - 1))]


class Mouth:
    """What the mouth does along a phrase: points in time for the resonances, the voice's and the breath's loudness; hisses."""

    def __init__(self) -> None:
        self.t = 0.03
        self.points: list[tuple] = []                    # (t, f1, f2, f3, voice, breath)
        self.hisses: list[tuple] = []                    # (t, s, lo, hi, amp)
        self.trills: list[tuple] = []                    # (from, to)
        self.beats: list[tuple] = []                     # (t, semitones above the line, weight)

    def put(self, f: tuple, voice: float, breath: float, s: float, ease: float = 0.012) -> None:
        self.points += [(self.t + min(ease, s * 0.3), *f, voice, breath), (self.t + s - min(ease, s * 0.3), *f, voice, breath)]
        self.t += s


def consonant(m: Mouth, c: str, nxt: tuple, closing: bool, rng: np.random.Generator) -> None:
    j = float(rng.uniform(0.85, 1.15))
    if c in STOP:
        f2, lo, hi, shut, air, voiced = STOP[c]
        if c in "kg" and nxt[1] > 1600:                  # the back of the tongue comes forward before a bright vowel
            f2, lo, hi = 2150, 1900, 4000
        m.put((200, 0.5 * (f2 + nxt[1]), nxt[2]), 0.10 * voiced, 0.0, shut * j)
        if closing and rng.random() < 0.55:              # a stop at the end is often not let go
            return
        m.hisses.append((m.t, 0.016 if voiced else 0.02, lo, hi, 0.10 if voiced else 0.2))
        if air > 0.01:
            m.put((0.6 * nxt[0] + 120, 0.6 * nxt[1] + 0.4 * f2, nxt[2]), 0.0, 0.5, air * j)
        return
    if c in HISS:
        lo, hi, amp, s = HISS[c]
        s *= j
        if hi:
            m.hisses.append((m.t, s, lo, hi, amp))
        v = VOICED.get(c)
        m.put(v[:3] if v else (0.8 * nxt[0], nxt[1], nxt[2]), v[3] if v else 0.0, 0.55 if c == "h" else 0.05, s)
        return
    f1, f2, f3, a, s = VOICED[c]
    if c == "rr":
        m.trills.append((m.t, m.t + s * j))
    m.put((f1, 0.75 * f2 + 0.25 * nxt[1], f3), a, 0.02, s * j)


def phrase(people: dict, syllables: int, mood: dict, rng: np.random.Generator, rate: float) -> Mouth:
    m = Mouth()
    stress = people["stress"]
    shift = int(rng.integers(len(stress))) if syllables > 2 else 0
    # As in a vowel's harmony, a phrase leans to some of the vowels: takes of one throat are not all alike.
    lean = {v: w * float(rng.uniform(0.4, 1.8)) for v, w in people["vowels"].items()}
    syl = 1.0 / (people["rate"] * rate)
    for i in range(syllables):
        last = i == syllables - 1
        weight = float(stress[(i + shift) % len(stress)])
        name = draw(rng, lean)
        f = VOWEL[LONG.get(name, name)]
        f = (f[0] * people.get("open", 1.0) * float(rng.uniform(0.95, 1.05)), f[1] * float(rng.uniform(0.96, 1.04)), f[2])
        if weight < 0.9:                                 # an unstressed vowel is only on its way to the middle
            c = VOWEL["x"]
            f = tuple(0.72 * a + 0.28 * b for a, b in zip(f, c))
        t0 = m.t
        for c in [c for c in draw(rng, people["onsets"]).split(".") if c]:
            consonant(m, c, f, False, rng)
        spent = m.t - t0
        long_ = (1.3 if name in LONG else 1.0) * (1.45 if last else 1.0) * weight
        s = max(0.05, syl * long_ - 0.75 * spent)
        m.beats.append((m.t + 0.35 * s, people["accent"] * (weight - 1.0) * 2.2 + float(rng.normal(0, 0.45)), weight))
        amp = (0.72 + 0.28 * min(1.4, weight)) * (0.82 if last else 1.0)
        m.put(f, amp, 0.0, s, 0.02)
        if rng.random() < people["coda"]:
            for c in [c for c in draw(rng, people["codas"]).split(".") if c]:
                consonant(m, c, f, True, rng)
    m.points.append((m.t + 0.05, *m.points[-1][1:4], 0.0, 0.12))
    m.t += 0.09
    return m


def ease(points: list[tuple], col: int, at: np.ndarray) -> np.ndarray:
    xs = np.array([p[0] for p in points])
    ys = np.array([p[col] for p in points], dtype=float)
    i = np.clip(np.searchsorted(xs, at, side="right") - 1, 0, xs.size - 2)
    w = np.clip((at - xs[i]) / np.maximum(1e-4, xs[i + 1] - xs[i]), 0, 1)
    w = 0.5 - 0.5 * np.cos(math.pi * w)
    return ys[i] * (1 - w) + ys[i + 1] * w


def slow(n: int, hz: float, rng: np.random.Generator) -> np.ndarray:
    """A line that wanders `hz` times a second, about -1 to 1, at the mouth's rate."""
    m = max(4, int(n / CR * hz * 2) + 4)
    return np.interp(np.arange(n), np.linspace(0, n, m), rng.normal(size=m)) * 0.6


def through(f: np.ndarray, res: list[tuple[np.ndarray, float]]) -> np.ndarray:
    """How loud a tone of frequency f (time x tones) comes out of the resonances in a row."""
    out = np.ones_like(f)
    for fc, bw in res:
        fc = fc[:, None]
        out *= fc * fc / np.sqrt((fc * fc - f * f) ** 2 + (bw * f) ** 2)
    return out


def speak(m: Mouth, hz: float, tract: float, tilt: float, breath: float, rough: float, shake: float, line, rng: np.random.Generator,
          sung: tuple[np.ndarray, np.ndarray] | None = None) -> np.ndarray:
    """The sound of what the mouth does. `line(u)` is the melody of speech in semitones; `sung`: (Hz, loudness) at every
    sample instead, for tools/music_synth."""
    n = int(m.t * SR)
    nc = int(math.ceil(m.t * CR)) + 1
    tc = np.arange(nc) / CR
    pts = [(0.0, *m.points[0][1:4], 0.0, 0.0)] + m.points + [(m.t + 0.01, *m.points[-1][1:4], 0.0, 0.0)]
    fs = [ease(pts, c, tc) * tract for c in (1, 2, 3)]
    res = [(fs[0], 85.0), (np.maximum(fs[1], fs[0] + 200), 105.0), (np.maximum(fs[2], fs[1] + 250), 160.0), (np.full(nc, 3400.0 * tract), 260.0), (np.full(nc, 4350.0 * tract), 380.0)]
    voice, air = ease(pts, 4, tc), ease(pts, 5, tc)
    for a, b in m.trills:
        on = (tc >= a) & (tc < b)
        voice[on] *= 0.25 + 0.75 * (np.sin(2 * math.pi * 27.0 * (tc[on] - a) + 1.2) > -0.25)
    voice = signal.sosfiltfilt(signal.butter(1, 45.0, output="sos", fs=CR), voice).clip(0)
    semi = line(tc / m.t) + 0.35 * slow(nc, 3.0, rng) + 12 * 0.006 * slow(nc, 25.0, rng)
    for t, up, _w in m.beats:
        semi += up * np.exp(-((tc - t) / 0.075) ** 2)
    semi -= 0.8 * (1 - np.clip(voice / 0.5, 0, 1))       # a closed mouth lets the folds down a little
    if shake:
        semi += 12 * math.log2(1 + shake) * np.sin(2 * math.pi * 5.4 * tc + 0.8 * slow(nc, 1.0, rng))
    f0c = hz * 2 ** (semi / 12)
    if sung is not None:
        at = np.minimum((tc * SR).astype(int), sung[0].size - 1)
        f0c, voice = sung[0][at], voice * sung[1][at]
        res[0] = (np.maximum(fs[0], 1.03 * f0c), 85.0)   # on a high note the jaw drops until the mouth is not under it
    t = np.arange(n) / SR
    f0 = np.interp(t, tc, f0c)
    ph = 2 * math.pi * np.cumsum(f0) / SR
    count = int(min(90, 9500 / float(np.min(f0c))))
    h = np.arange(1, count + 1)[None, :]
    freq = f0c[:, None] * h
    # Softer is duller: the folds close less sharply.
    fall = (tilt + 5.0 * (1 - np.clip(voice, 0, 1)))[:, None]
    amp = through(freq, res) * 10 ** (-fall * np.log2(h) / 20) * np.clip((10500 - freq) / 1500, 0, 1) * voice[:, None]
    rough_c = np.interp(t, tc, slow(nc, 60.0, rng))
    out = np.zeros(n)
    for i in range(count):
        out += np.interp(t, tc, amp[:, i]) * np.sin((i + 1) * ph + 0.22 * (i + 1) ** 1.6)
    if rough > 0:                                        # every other beat of the folds is weaker, and not evenly
        out *= 1.0 - rough * (0.5 + 0.5 * np.sin(0.5 * ph + 1.4 * rough_c)) * 0.9
    # Breath: noise through the same mouth, shaped frame by frame; it pulses with the folds.
    want = breath * voice + 0.35 * air
    size, hop = 512, 128
    noise = np.concatenate((np.zeros(size), rng.normal(size=n), np.zeros(size)))
    win = np.hanning(size + 1)[:-1]
    f = np.fft.rfftfreq(size, 1 / SR)
    wet = np.zeros(noise.size)
    starts = np.arange(0, noise.size - size, hop)
    at = np.clip((starts - size / 2) / SR, 0, m.t) * CR
    rows = np.clip(at, 0, nc - 1)
    ri = rows.astype(int)
    mouth_ = through(np.tile(np.maximum(f, 40.0), (ri.size, 1)), [(a[ri], b * 1.6) for a, b in res]) * want[ri][:, None] * (np.maximum(f, 200) / 1000) ** 0.3 * (f < 9000)
    for s, g_ in zip(starts, mouth_):
        wet[s:s + size] += np.fft.irfft(np.fft.rfft(noise[s:s + size] * win) * g_) * 0.66
    wet = wet[size:size + n] * (0.7 + 0.3 * np.sin(ph))
    rms = lambda q: float(np.sqrt(np.mean(np.square(q)))) + 1e-9
    out = out + wet * rms(out) / rms(wet) * 0.8 * rms(want) / rms(voice)      # breath 1.0 would be as strong as the folds
    ref = float(np.sqrt(np.mean(out ** 2))) + 1e-9
    out /= ref * 5.0
    for a, s, lo, hi, amp_ in m.hisses:
        c = int((s + 0.02) * SR)
        x = signal.sosfilt(signal.butter(2, [lo * tract ** 0.5, min(11000.0, hi * tract ** 0.5)], "bandpass", output="sos", fs=SR), rng.normal(size=c))
        u = np.arange(c) / c
        x *= np.minimum(1, u / 0.25) * np.minimum(1, (1 - u) / 0.35) if s > 0.03 else np.exp(-np.arange(c) / (0.35 * s * SR)) * np.minimum(1, np.arange(c) / 40)
        i = int(a * SR)
        z = min(n, i + c)
        if z > i:
            out[i:z] += x[: z - i] * amp_
    e = int(0.012 * SR)
    out[:e] *= np.linspace(0, 1, e)
    out[-e:] *= np.linspace(1, 0, e)
    return out


def take(d: dict, people: str, throat: str, i: int) -> np.ndarray:
    """One take, at its level, mono."""
    pe, th = d["peoples"][people], d["throats"][throat]
    mood_name, syllables = d["takes"][i]
    mo = d["moods"][mood_name]
    rng = k.rng(f"voice_{people}_{throat}_{i}")
    m = phrase(pe, syllables, mo, rng, th.get("rate", 1.0) * mo.get("rate", 1.0) * float(rng.uniform(0.94, 1.06)))
    span = float(mo.get("range", 1.0)) * (0.75 + 0.05 * syllables)
    mel = np.array(pe["melody"], dtype=float) * span + rng.normal(0, 0.35, 4)
    mel[3] += mo.get("end", 0.0)
    turn = float(rng.uniform(0, 6.28))
    steps = bool(pe.get("step"))

    def line(u: np.ndarray) -> np.ndarray:
        y = np.interp(u, [0, 0.33, 0.67, 1.0], mel) + pe["wave"] * span * np.sin(2 * math.pi * u * syllables / 2.0 + turn)
        if steps:                                        # in steps, each a syllable long
            w = np.floor(u * syllables) / max(1, syllables)
            y = 0.35 * y + 0.65 * np.interp(w, [0, 0.33, 0.67, 1.0], mel) + 1.6 * np.sin(5.1 * w * syllables + turn)
        return y

    x = speak(m, pe["hz"][th["sex"]] * th["hz"] * 2 ** (mo.get("hz", 0.0) / 12), pe["tract"] * th["tract"], 6.0 + mo.get("tilt", 0.0),
              pe["breath"] + th.get("breath", 0.0) + mo.get("breath", 0.0), min(0.6, pe["rough"] + th.get("rough", 0.0) + mo.get("rough", 0.0)), th.get("shake", 0.0), line, rng)
    x = signal.sosfilt(signal.butter(2, 70.0, "highpass", output="sos", fs=SR), x)
    return x


def level_to(x: np.ndarray, lufs: float, peak: float) -> np.ndarray:
    n = x.size
    pad = np.concatenate((x, np.zeros(max(0, int(0.45 * SR) - n))))
    y = np.mean(k.level(pad, lufs, peak - 3.0), axis=1)[:n] * math.sqrt(2.0)
    e = int(0.012 * SR)
    y[:e] *= np.linspace(0, 1, e)
    y[-e:] *= np.linspace(1, 0, e)
    return y


def throat_file(d: dict, people: str, throat: str) -> tuple[np.ndarray, list[dict]]:
    gap = np.zeros(int(d["gap_s"] * SR))
    parts, takes, at = [np.zeros(int(0.04 * SR))], [], int(0.04 * SR)
    for i, (mood, syl) in enumerate(d["takes"]):
        x = level_to(take(d, people, throat, i), d["lufs"] + d["moods"][mood].get("db", 0.0), d["peak_db"])
        takes.append({"mood": mood, "syl": syl, "at": round(at / SR, 3), "s": round(x.size / SR, 3)})
        parts += [x, gap]
        at += x.size + gap.size
    return np.concatenate(parts), takes


def write(x: np.ndarray, path: Path, rate: int, quality: float) -> int:
    import subprocess
    pcm = np.round(np.clip(x, -0.98, 0.98) * 32767.0).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    "-ar", str(rate), "-c:a", "libvorbis", "-q:a", str(quality), "-serial_offset", "7", str(path)], input=pcm, check=True)
    return path.stat().st_size


def one(job: tuple[str, str]) -> tuple[str, dict]:
    d = data()
    people, throat = job
    x, takes = throat_file(d, people, throat)
    name = f"vo_{people}_{throat}"
    size = write(x, OUT / f"{name}.ogg", d["sample_rate"], d["quality"])
    th = d["throats"][throat]
    return name, {"name": name, "kind": "sfx", "seconds": round(x.size / SR, 2), "prompt": f"One throat of the {people} ({throat.replace('_', ' ')}) mutters {len(takes)} phrases without words, silence between them",
                  "category": "voice", "covers": [f"voice:{people}:{throat}"], "ext": "ogg", "generator": "tools/audio_synth/voices.py", "long_because": "fifteen phrases in one file, played one at a time",
                  "voice": {"people": people, "throat": throat, "sex": th["sex"], "age": th["age"], "bytes": size, "takes": takes}}


# ------------------------------------------------------------------------------------------------ numbers in place of ears

def pitch_of(x: np.ndarray, lo: float = 60.0, hi: float = 520.0) -> np.ndarray:
    """The pitch in frames of 40 ms, 0 where nothing is voiced (autocorrelation)."""
    y = signal.resample_poly(x, 1, 4)
    sr = SR // 4
    size, hop = int(0.04 * sr), int(0.01 * sr)
    out = []
    top = float(np.max(np.abs(y))) + 1e-9
    for s in range(0, y.size - size, hop):
        w = y[s:s + size] - np.mean(y[s:s + size])
        if np.sqrt(np.mean(w ** 2)) < 0.06 * top:
            out.append(0.0)
            continue
        ac = np.fft.irfft(np.abs(np.fft.rfft(w * np.hanning(size), 4 * size)) ** 2)
        a, b = int(sr / hi), min(size - 1, int(sr / lo))
        i = a + int(np.argmax(ac[a:b]))
        out.append(sr / i if ac[i] > 0.35 * ac[0] else 0.0)
    return np.array(out)


def measures(x: np.ndarray) -> dict:
    """What tells one voice from another without ears: the middle and the span of the pitch, how bright it is, how much is voiced."""
    p = pitch_of(x)
    v = p[p > 0]
    f, s = signal.welch(x, SR, nperseg=2048)
    s = s + 1e-15
    low, high = float(np.sum(s[(f > 80) & (f < 1000)])), float(np.sum(s[(f >= 1000) & (f < 4000)]))
    hiss = float(np.sum(s[(f >= 4000) & (f < 10000)]))
    return {"hz": float(np.median(v)) if v.size else 0.0, "span": float(np.percentile(12 * np.log2(v / np.median(v)), 90) - np.percentile(12 * np.log2(v / np.median(v)), 10)) if v.size > 4 else 0.0,
            "bright_db": 10 * math.log10(high / low), "hiss_db": 10 * math.log10(hiss / low), "voiced": float(np.mean(p > 0))}


def portrait(d: dict, people: str, throat: str = "man_1") -> dict:
    """A people in numbers, over the plain takes of one throat: what `apart` compares."""
    xs = [take(d, people, throat, i) for i, (m, _s) in enumerate(d["takes"]) if m == "talk"]
    out = measures(np.concatenate(xs))
    out["syl_s"] = sum(s for m, s in d["takes"] if m == "talk") / (sum(x.size for x in xs) / SR)
    return out


STEP = {"hz": 1.5, "span": 1.5, "bright_db": 3.0, "hiss_db": 5.0, "voiced": 0.1, "syl_s": 0.6}      # what counts as one step of difference (hz: semitones)


def apart(a: dict, b: dict) -> float:
    """How many steps lie between two voices: the root of the squares."""
    return math.sqrt(sum(((12 * math.log2(a[q] / b[q]) if q == "hz" else a[q] - b[q]) / s) ** 2 for q, s in STEP.items()))


def sheets() -> None:
    d = data()
    rows = []
    for p in d["peoples"]:
        x = np.concatenate([level_to(take(d, p, t, i), d["lufs"], d["peak_db"]) for t, i in (("man_1", 4), ("woman_2", 3), ("man_1", 7))])
        rows.append({"x": x, "say": f"{p}: a man, a woman, the man asks", "gap": 0.7})
    k.sheet(rows, ROOT / "docs/cloud/au/sheets/voices/peoples", "Voices 1: the peoples", "One man and one woman of each people. A mutter without words: no word is meant. Are they told apart, is one of them comic?")
    rows = []
    for t in d["throats"]:
        rows.append({"x": np.concatenate([level_to(take(d, "hearthfolk", t, i), d["lufs"], d["peak_db"]) for i in (3, 4)]), "say": f"hearthfolk, {t.replace('_', ' ')}", "gap": 0.5})
    for i, (m, s) in enumerate(d["takes"]):
        if m != "talk":
            rows.append({"x": level_to(take(d, "hearthfolk", "woman_1", i), d["lufs"] + d["moods"][m].get("db", 0), d["peak_db"]), "say": f"one woman, {m}, {s} syllables", "gap": 0.5})
    for i in (1, 3, 5):
        rows.append({"x": level_to(take(d, "fjordfolk", "man_2", i), d["lufs"], d["peak_db"]), "say": f"one man of the fjordfolk, phrase {i}: is it the same man", "gap": 0.6})
    k.sheet(rows, ROOT / "docs/cloud/au/sheets/voices/persons", "Voices 2: persons, ages and moods", "Nine throats of one people, then one woman in her moods, then one man three times.")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("peoples", nargs="*")
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--manifest", action="store_true")
    ap.add_argument("--sheets", action="store_true")
    a = ap.parse_args(argv)
    if a.sheets:
        sheets()
        return 0
    d = data()
    have = {r["name"]: r for r in json.loads(MANIFEST.read_text(encoding="utf-8"))["sounds"]} if MANIFEST.exists() else {}
    jobs = [] if a.manifest else [(p, t) for p in (a.peoples or d["peoples"]) for t in d["throats"]]
    with ProcessPoolExecutor(a.jobs) as ex:
        for name, row in ex.map(one, jobs):
            have[name] = row
            print(name, row["seconds"], row["voice"]["bytes"], flush=True)
    rows = [have[f"vo_{p}_{t}"] for p in d["peoples"] for t in d["throats"] if f"vo_{p}_{t}" in have]
    doc = "The voices of the peoples (lane AU): made by tools/audio_synth/voices.py after data/audio/voices.json, played by game/audio/world/folk_voices.gd. takes: where in the file a phrase begins and how long it is."
    MANIFEST.write_text('{\n "_doc": ' + json.dumps(doc) + ',\n "sounds": [\n' + ",\n".join("  " + json.dumps(r, ensure_ascii=False) for r in rows) + "\n ]\n}\n", encoding="utf-8", newline="\n")
    print(f"{len(rows)} files, {sum(r['voice']['bytes'] for r in rows) / 1e6:.2f} MB, {sum(r['seconds'] for r in rows):.0f} s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
