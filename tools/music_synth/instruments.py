"""The instruments: strings, wind, skins, metal and voices, each from a model of how it sounds, none from a sample.

    pluck      a string as a delay with a loss in it (extended Karplus-Strong): tuned to the cent, its body behind it
    bowed      the stick and slip of a string as a saw whose teeth are uneven, bow noise at each slip, a body of many modes
    wind       flute (few partials, breath round them), shawm (narrow pulse, two formants), horn (brighter as it is louder)
    organ      ranks of pipes with their chiff
    singer     one voice, syllables without words, by people (tools/audio_synth/voices.py)
    choir      many voices, each a little out, through the mouth's formants
    drum       a round skin's modes, falling a little in pitch, and the hand's or stick's knock
    bell       hum, prime, tierce, quint, nominal, each a pair that beats

A player's line is rendered whole, not note by note, so that a slur is one bow and a breath is a breath.
Randomness only from the generator that is handed in.
"""
from __future__ import annotations

import math

import numpy as np
from scipy import signal

SR = 44100
CR = 100                                # samples between two points of a control curve


def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def lowpass(x: np.ndarray, f: float, order: int = 1) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, min(f, SR * 0.45), output="sos", fs=SR), x)


def bandpass(x: np.ndarray, lo: float, hi: float, order: int = 1) -> np.ndarray:
    return signal.sosfilt(signal.butter(order, [lo, hi], "bandpass", output="sos", fs=SR), x)


def slow_noise(n: int, rate_hz: float, rng: np.random.Generator) -> np.ndarray:
    """A curve of n samples that wanders about 0 with deviation 1."""
    m = max(4, int(n / SR * rate_hz) + 4)
    return np.interp(np.arange(n) * rate_hz / SR, np.arange(m), rng.normal(size=m))


# ---- bodies ---------------------------------------------------------------------------------------------------------

def body(spec: dict, rng: np.random.Generator) -> np.ndarray:
    """A wooden body as an impulse response: the modes that are named (Hz, Q, strength) and a thicket above them."""
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    ir = np.zeros(n)
    for f, q, a in spec.get("modes", []):
        ir += a * np.exp(-math.pi * f / q * t) * np.sin(2 * math.pi * f * t) * (2 * math.pi * f / q / SR)
    lo, hi, count = spec.get("thicket", (700, 6500, 46))
    hill = spec.get("hill", 2600)
    for k in range(count):
        f = lo * (hi / lo) ** ((k + rng.uniform(0.1, 0.9)) / count)
        q = rng.uniform(16, 34)
        a = spec.get("thick", 0.5) * rng.uniform(0.4, 1.3) * math.exp(-0.5 * (math.log2(f / hill) / 1.1) ** 2) * rng.choice((-1, 1))
        ir += a * np.exp(-math.pi * f / q * t) * np.sin(2 * math.pi * f * t) * (2 * math.pi * f / q / SR)
    ir[0] += spec.get("direct", 0.35)
    return ir


# ---- plucked --------------------------------------------------------------------------------------------------------

def string(f: float, seconds: float, vel: float, sp: dict, rng: np.random.Generator) -> np.ndarray:
    """One string, plucked once. The loop holds a loss filter of one sample's delay and a four-tap fraction."""
    n = max(64, int(seconds * SR))
    period = SR / f
    soft = sp["damp"] * (0.75 + 0.5 * (1.0 - vel))                    # loss of the high partials each turn
    b = min(0.48, soft * (f / 220.0) ** -0.35)
    w = 2 * math.pi * f / SR
    keep = 1.0 - b + b * math.cos(w)
    t60 = sp["ring"] * (f / 220.0) ** -0.45
    g = min(0.99995, 10 ** (-3.0 / (f * t60)) / keep)
    d = period - 1.0
    m = int(d) - 1
    x = d - m
    frac = [(-(x - 1) * (x - 2) * (x - 3)) / 6, (x * (x - 2) * (x - 3)) / 2, (-x * (x - 1) * (x - 3)) / 2, (x * (x - 1) * (x - 2)) / 6]
    taps = np.convolve(frac, [b / 2, 1 - b, b / 2]) * g
    a = np.zeros(m + taps.size)
    a[0] = 1.0
    a[m:m + taps.size] -= taps
    width = max(3, int(sp["soft_ms"] / 1000 * SR * (1.35 - 0.7 * vel)))
    exc = np.zeros(int(period) + width + 8)
    pulse = np.hanning(width + 2)[1:-1]
    exc[:width] += pulse / pulse.sum()
    at = max(1, int(period * sp["place"] * rng.uniform(0.92, 1.08)))  # the finger's place: a comb
    exc[at:at + width] -= pulse[: max(0, exc.size - at)] / pulse.sum()
    nail = rng.normal(size=int(period)) * sp["nail"] / math.sqrt(period)
    exc[: nail.size] += nail * np.linspace(1, 0, nail.size)
    e = np.zeros(n)
    k = min(n, exc.size)
    e[:k] = exc[:k]
    y = signal.lfilter([1.0], a, e)
    return y * math.sqrt(period / 200.0)


def plucked(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    out = np.zeros(total + SR * 6)
    for n in notes:
        f = hz(n.midi)
        ring = n.s + sp.get("after", 0.5) if not sp.get("free") else max(n.s + 1.0, min(5.5, sp["ring"] * (f / 220) ** -0.45))
        ring = min(ring, 6.0)
        y = string(f * 2 ** (rng.normal() * 1.2 / 1200), ring, n.vel, sp, rng)
        if sp.get("course"):                                           # two strings to a course, a hair apart
            late = int(rng.uniform(0.0012, 0.0035) * SR)
            up = 2.0 if n.midi < sp.get("octave_below", 0) else 1.0
            z = string(f * up * 2 ** (rng.uniform(1.5, 3.2) / 1200), ring, n.vel * 0.85, sp, rng) * (0.55 if up > 1 else 0.8)
            y[late:] += z[: y.size - late]
        k = int(min(ring, max(0.06, n.s if not sp.get("free") else ring)) * SR)
        if k < y.size:                                                 # the finger leaves or the next note takes the string
            y[k:] *= np.exp(-np.arange(y.size - k) / (sp.get("stop", 0.09) * SR))
        fade = min(441, y.size)
        y[-fade:] *= np.linspace(1, 0, fade)
        y *= (0.25 + 0.75 * n.vel) ** 1.4 * sp["loud"]
        at = int(n.t * SR)
        out[at:at + y.size] += y[: out.size - at]
    return out


# ---- held lines -----------------------------------------------------------------------------------------------------

def lanes(notes: list) -> list[list]:
    """Notes that sound at once go to different strings or people."""
    out: list[list] = []
    for n in sorted(notes, key=lambda v: (v.t, -v.midi)):
        for ln in out:
            if ln[-1].t + ln[-1].s <= n.t + 0.045:
                ln.append(n)
                break
        else:
            out.append([n])
    return out


def curves(line: list, total: int, sp: dict, rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Pitch in Hz, strength 0..1 and 'how new the note is' for one player's line, at audio rate."""
    m = total // CR + 2
    t = np.arange(m) * CR / SR
    cents = np.zeros(m)
    amp = np.zeros(m)
    fresh = np.zeros(m)
    midi = np.full(m, line[0].midi, dtype=np.float64)
    att, rel = sp["attack"], sp["release"]
    vib_hz = sp.get("vib_hz", 5.4) * rng.uniform(0.95, 1.05)
    phase = np.cumsum(2 * math.pi * (vib_hz + 0.35 * slow_noise(m, 1.0 * CR, rng)) * CR / SR)
    for i, n in enumerate(line):
        nxt = line[i + 1] if i + 1 < len(line) else None
        tied = nxt is not None and nxt.slur and nxt.t - (n.t + n.s) < 0.06
        t1 = nxt.t if tied else n.t + n.s * (0.45 if n.short else 1.0) - (0.0 if n.short else min(0.05, 0.12 * n.s) * sp.get("lift", 1.0))
        i0, i1 = np.searchsorted(t, n.t), np.searchsorted(t, t1)
        i2 = np.searchsorted(t, nxt.t) if nxt is not None else m
        if n.slur and i:                                               # the finger falls: a glide of a few hundredths
            glide = min(sp.get("glide", 0.03), 0.4 * n.s)
            j = max(2, int(glide * SR / CR))
            j0 = max(0, i0 - j // 3)
            seg = np.linspace(0, 1, j)
            seg = seg * seg * (3 - 2 * seg)
            z = min(m, j0 + j)
            midi[j0:z] = line[i - 1].midi + (n.midi - line[i - 1].midi) * seg[: z - j0]
            midi[z:] = n.midi
        else:
            midi[i0:] = n.midi
            scoop = sp.get("scoop", 0.0) * rng.uniform(0.6, 1.3)
            k = np.arange(i0, min(m, i0 + int(0.09 * SR / CR)))
            cents[k] -= scoop * np.exp(-(k - i0) * CR / SR / 0.025)
        cents[i0:i2] += rng.normal() * sp.get("intune", 2.5)
        k = np.arange(i0, max(i0 + 1, min(i2, m)))
        age = (k - i0) * CR / SR
        late = sp.get("vib_after", 0.28)
        if n.s > late + 0.12:                                          # the vibrato comes late, and grows
            grow = np.clip((age - late) / 0.45, 0, 1)
            cents[k] += sp.get("vib", 12.0) * (0.6 + 0.7 * n.vel) * grow * np.sin(phase[k])
        v = n.vel * (1.16 if n.accent else 1.0)
        a = att * (0.6 if n.accent else 1.0) * (1.25 - 0.5 * n.vel)
        a = min(a, 0.5 * max(0.03, t1 - n.t))
        e = np.zeros(m)
        j = np.arange(i0, min(m, i1 + 1))
        x = (j - i0) * CR / SR
        ln = max(0.05, t1 - n.t)
        swell = 1.0 + sp.get("swell", 0.16) * np.sin(math.pi * np.clip(x / ln, 0, 1)) * min(1.0, ln / 1.2) - sp.get("fall", 0.12) * np.clip(x / ln, 0, 1)
        rise = 1.0 if n.slur and i else 1.0 - np.exp(-(x / a) ** 1.4 * 2.2)
        e[j] = v * swell * rise
        if n.accent:
            e[j] *= 1.0 + 0.35 * np.exp(-x / 0.07)
        if not tied:
            q = np.arange(j[-1] + 1 if j.size else i0, min(m, i1 + 1 + int(rel * 7 * SR / CR)))
            e[q] = (e[j[-1]] if j.size else 0.0) * np.exp(-(q - i1) * CR / SR / rel)
        if tied:                                                       # one breath: no gap, a slight give at the change
            e[max(0, i1 - 1):min(m, i1 + 2)] *= 0.94
        amp = np.maximum(amp, e)
        fresh[j] = np.maximum(fresh[j], np.exp(-x / 0.045) * (0.35 if n.slur else 1.0) * v)
    cents += sp.get("drift", 2.5) * slow_noise(m, 0.7 * CR, rng)
    amp *= 1.0 + 0.045 * slow_noise(m, 4.0 * CR, rng)
    w = np.arange(total) / CR
    kk = np.arange(m)
    f = hz(0.0) * 2.0 ** (np.interp(w, kk, midi + cents / 100.0) / 12.0)
    return f, np.maximum(0.0, np.interp(w, kk, amp)), np.interp(w, kk, fresh)


def tooth(phase: np.ndarray, dt: np.ndarray) -> np.ndarray:
    """A saw without aliases (polyBLEP)."""
    p = phase % 1.0
    y = 2.0 * p - 1.0
    a = p < dt
    x = p[a] / dt[a]
    y[a] -= x + x - x * x - 1.0
    b = p > 1.0 - dt
    x = (p[b] - 1.0) / dt[b]
    y[b] -= x * x + x + x + 1.0
    return y


def uneven(phase: np.ndarray, size: float, rng: np.random.Generator) -> np.ndarray:
    """A value for each turn of the string: no two slips are the same."""
    turn = phase.astype(np.int64)
    v = 1.0 + size * rng.normal(size=int(turn[-1]) + 2)
    return v[turn]


def by_strength(bright: np.ndarray, amp: np.ndarray, dull_hz: float, sp: dict) -> np.ndarray:
    """Softer is duller, not only quieter."""
    a = np.clip(amp, 0, 1.1) ** sp.get("opens", 1.2)
    return lowpass(bright, dull_hz) * (1.0 - 0.85 * a) + bright * (0.85 * a)


def bowed(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    out = np.zeros(total)
    for line in lanes(notes):
        r = np.random.default_rng(rng.integers(1 << 62))
        f, amp, fresh = curves(line, total, sp, r)
        dt = f / SR
        phase = np.cumsum(dt)
        saw = tooth(phase, dt) * uneven(phase, sp.get("rough", 0.05), r)
        slip = (phase % 1.0) < 0.16
        hair = bandpass(r.normal(size=total), 900, 7000) * (0.25 + 1.2 * slip)
        y = by_strength(saw, amp, sp.get("dull_hz", 900.0), sp) * amp
        y += hair * amp * sp.get("hair", 0.02) * (1.0 + 4.0 * fresh)
        if sp.get("buzz"):                                             # the hurdy-gurdy's loose bridge: only on accents
            y += bandpass(tooth(phase, dt) ** 3, 1200, 5200) * np.clip(fresh - 0.35, 0, 1) * sp["buzz"]
        out += y
    return out


def flute(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    out = np.zeros(total)
    for line in lanes(notes):
        r = np.random.default_rng(rng.integers(1 << 62))
        f, amp, fresh = curves(line, total, sp, r)
        ph = 2 * math.pi * np.cumsum(f / SR)
        a = np.clip(amp, 0, 1.2)
        y = np.sin(ph) + (0.10 + 0.34 * a + 0.25 * fresh) * np.sin(2 * ph + 0.3) + (0.05 + 0.20 * a) * np.sin(3 * ph + 1.1)
        y += 0.06 * a * np.sin(4 * ph) + 0.035 * a * a * np.sin(5 * ph)
        air = lowpass(r.normal(size=total), 90.0, 2) * 9.0
        hiss = bandpass(r.normal(size=total), 1400, 6500)
        breath = air * (np.sin(ph * 1.003) + 0.7 * np.sin(2 * ph)) * 0.22 + hiss * 0.30
        out += y * amp + breath * (amp + 0.8 * fresh) * sp.get("breath", 0.1)
    return out


def shawm(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    out = np.zeros(total)
    for line in lanes(notes):
        r = np.random.default_rng(rng.integers(1 << 62))
        f, amp, fresh = curves(line, total, sp, r)
        dt = f / SR
        phase = np.cumsum(dt)
        w = sp.get("duty", 0.2)
        reed = (tooth(phase, dt) - tooth(phase + w, dt)) * uneven(phase, 0.03, r)
        y = by_strength(reed, amp, 1500.0, sp) * amp + bandpass(r.normal(size=total), 1500, 6000) * 0.02 * fresh
        out += y
    return out


def horn(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    """The louder, the more of the upper partials: that is what makes brass brass."""
    out = np.zeros(total)
    for line in lanes(notes):
        r = np.random.default_rng(rng.integers(1 << 62))
        f, amp, fresh = curves(line, total, sp, r)
        ph = 2 * math.pi * np.cumsum(f / SR)
        steep = sp.get("dark", 1.5) - 1.05 * np.clip(amp, 0, 1.1)       # how fast the partials fall
        edge = np.exp(-steep)
        level, whole = np.ones(total), np.zeros(total)
        top = float(np.min(f[amp > 0.01])) if np.any(amp > 0.01) else 200.0
        for k in range(1, 19):
            if k * top > 9000:
                break
            whole += level * np.sin(k * ph + 0.4 * k * k % 3)
            level = level * edge
        whole *= 1.0 - 0.6 * edge
        out += whole * amp + bandpass(r.normal(size=total), 500, 3000) * 0.012 * (amp + fresh)
    return out


def organ(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    out = np.zeros(total + SR)
    ranks = sp.get("ranks", [[1, 1.0], [2, 0.42], [3, 0.12]])
    sway = 1.0 + 0.012 * slow_noise(out.size, 3.0, rng)                 # the bellows
    for n in notes:
        ln = int((n.s * (0.5 if n.short else 0.97)) * SR)
        size = ln + int(0.25 * SR)
        t = np.arange(size) / SR
        env = (1 - np.exp(-(t / sp["attack"]) ** 1.5 * 2)) * np.where(t < ln / SR, 1.0, np.exp(-(t - ln / SR) / sp["release"]))
        y = np.zeros(size)
        for mult, a in ranks:
            f = hz(n.midi) * mult * 2 ** (rng.normal() * 1.4 / 1200)
            ph = 2 * math.pi * f * t + rng.uniform(0, 6.28)
            y += a * (np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.16 * np.sin(3 * ph) + 0.05 * np.sin(5 * ph))
            y += a * 0.5 * np.sin(2 * ph * 1.004) * np.exp(-t / 0.035)
        y += bandpass(rng.normal(size=size), hz(n.midi) * 1.5, min(9000, hz(n.midi) * 7)) * (0.018 + 0.35 * np.exp(-t / 0.03))
        at = int(n.t * SR)
        z = min(out.size, at + size)
        out[at:z] += (y * env * (0.45 + 0.55 * n.vel) * sway[at:at + size])[: z - at] if at + size <= out.size else (y * env)[: z - at] * (0.45 + 0.55 * n.vel)
    return out[:total]


VOWELS = {                                                             # formants: Hz, width, strength
    "ah": [(700, 95, 1.0), (1150, 110, 0.55), (2650, 170, 0.16), (3300, 220, 0.09)],
    "oh": [(460, 80, 1.0), (820, 95, 0.42), (2500, 160, 0.07), (3200, 220, 0.04)],
    "oo": [(330, 65, 1.0), (700, 90, 0.22), (2400, 160, 0.03), (3100, 220, 0.015)],
    "mm": [(250, 60, 1.0), (1100, 160, 0.05), (2200, 220, 0.02)],
}


def formants(x: np.ndarray, vowel: str, size: float) -> np.ndarray:
    out = 0.0 * x
    for f, w, a in VOWELS[vowel]:
        f = f * size
        r = math.exp(-math.pi * w / SR)
        b = [1.0 - r, 0.0, -(1.0 - r)]
        out = out + a * signal.lfilter(b, [1.0, -2 * r * math.cos(2 * math.pi * f / SR), r * r], x, axis=0)
    return out


def choir(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    """Stereo: the singers stand in a half circle."""
    out = np.zeros((total, 2))
    for line in lanes(notes):
        dry = np.zeros((total, 2))
        for v in range(int(sp.get("voices", 7))):
            r = np.random.default_rng(rng.integers(1 << 62))
            mine = dict(sp, vib_hz=r.uniform(4.6, 5.9), vib=sp.get("vib", 14) * r.uniform(0.5, 1.3), intune=6.0, drift=6.0, attack=sp["attack"] * r.uniform(0.7, 1.5))
            f, amp, _ = curves(line, total, mine, r)
            late = int(r.uniform(0, 0.045) * SR)
            dt = f / SR
            y = lowpass(tooth(np.cumsum(dt) + r.uniform(), dt), 900.0 + 500.0 * r.uniform())
            y = np.roll(y * amp, late)
            y[:late] = 0
            y += 0.01 * r.normal(size=total) * np.roll(amp, late)
            pan = 0.5 + 0.42 * math.sin((v - 3) * 1.1)
            dry += y[:, None] * np.array([math.cos(pan * math.pi / 2), math.sin(pan * math.pi / 2)])
        middle = float(np.mean([n.midi for n in line]))
        out += formants(dry, sp.get("vowel", "ah"), 0.93 + 0.0065 * (middle - 50))
    return out


# ---- struck ---------------------------------------------------------------------------------------------------------

SKIN = [(1.0, 1.0, 1.0), (1.593, 0.75, 0.62), (2.135, 0.5, 0.45), (2.295, 0.38, 0.4), (2.653, 0.34, 0.33), (2.917, 0.24, 0.3), (3.156, 0.2, 0.24), (3.5, 0.18, 0.2), (3.6, 0.12, 0.18), (4.06, 0.1, 0.15)]


def stroke(kind: str, vel: float, sp: dict, rng: np.random.Generator) -> np.ndarray:
    f0, ring = sp["hz"], sp["ring"]
    n = int((ring * 2.2 + 0.1) * SR)
    t = np.arange(n) / SR
    centre = {"D": 1.0, "T": 0.16, "K": 0.35}[kind]
    y = np.zeros(n)
    bend = 1.0 + sp.get("bend", 0.05) * vel * np.exp(-t / 0.035)
    for k, (m, a, d) in enumerate(SKIN):
        a = a if k == 0 else a * (1.0 - 0.55 * centre + 0.25 * (vel - 0.5))
        a = a * centre if k == 0 else a * (0.45 + 0.55 * (1 - centre)) if kind == "D" else a * (0.7 if kind == "T" else 0.35)
        f = f0 * m * rng.uniform(0.994, 1.006)
        y += a * np.exp(-t / (ring * d * (0.42 if kind == "K" else 1.0) / 2.3)) * np.sin(2 * math.pi * np.cumsum(f * bend) / SR + rng.uniform(0, 0.4))
    knock = bandpass(rng.normal(size=n), sp.get("knock_lo", 300), sp.get("knock_hi", 3800)) * np.exp(-t / (0.006 if kind != "D" else 0.011))
    y += knock * {"D": 0.5, "T": 1.5, "K": 0.6}[kind] * sp.get("knock", 1.0) * (0.4 + vel)
    y *= 1.0 - np.exp(-t / 0.0007)
    return y * np.minimum(1.0, (n - np.arange(n)) / 400.0)


def drum(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    out = np.zeros(total + SR * 6)
    for n in notes:
        hits = [(n.t, n.drum, n.vel * (1.2 if n.accent else 1.0))]
        if n.drum == "R":
            step = sp.get("roll", 0.075)
            count = max(2, int(n.s / step))
            hits = [(n.t + k * n.s / count + rng.normal() * 0.004, "K" if k % 2 else "T" if sp.get("light") else "D", n.vel * (0.35 + 0.65 * k / count)) for k in range(count)]
        for t, kind, v in hits:
            y = stroke(kind, min(1.1, v), sp, rng) * (0.12 + 0.88 * min(1.15, v)) ** 1.5
            at = max(0, int(t * SR))
            out[at:at + y.size] += y[: out.size - at]
    return out


BELL = [(0.5, 0.32, 1.9), (1.0, 0.8, 1.0), (1.19, 0.42, 0.75), (1.5, 0.2, 0.55), (2.0, 0.6, 0.45), (2.52, 0.16, 0.28), (3.01, 0.2, 0.22), (4.1, 0.13, 0.13), (5.4, 0.07, 0.08)]


def bell(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    out = np.zeros(total + SR * 8)
    tuned = sp.get("partials", BELL)
    for n in notes:
        f = hz(n.midi)
        ring = sp["ring"] * (f / 600.0) ** -0.6
        size = int(min(7.5, ring * 1.6) * SR)
        t = np.arange(size) / SR
        y = np.zeros(size)
        for m, a, d in tuned:
            if f * m > 14000:
                continue
            for side in (-1, 1):
                y += 0.5 * a * (0.35 + 0.65 * n.vel) ** (0.4 * m) * np.exp(-6.9 * t / (ring * d)) * np.sin(2 * math.pi * f * m * 2 ** (side * rng.uniform(0.5, 1.6) / 1200) * t)
        y += bandpass(rng.normal(size=size), 2000, 8000) * np.exp(-t / 0.004) * 0.25 * n.vel
        y *= np.minimum(1.0, t / 0.0012) * np.minimum(1.0, (size - np.arange(size)) / 2000.0) * (0.3 + 0.7 * n.vel) ** 1.4
        at = int(n.t * SR)
        out[at:at + size] += y[: out.size - at]
    return out


def singer(notes: list, total: int, sp: dict, rng: np.random.Generator) -> np.ndarray:
    """One person who sings without words: the throat of tools/audio_synth/voices.py on this line's pitch. Every note that is
    not bound to the one before has a syllable of its people's sounds; a bound one keeps its vowel."""
    import voices as vo
    people = vo.data()["peoples"][sp.get("people", "hearthfolk")]
    vowels = {v: w for v, w in people["vowels"].items() if v != "x"}
    soft = {c: w for c, w in people["onsets"].items() if c.split(".")[0] in ("m", "n", "l", "r", "w", "j", "v", "b", "d", "g", "h", "rr", "")} | {"l": 2, "n": 1}
    out = np.zeros(total)
    for line in lanes(notes):
        f, amp, _ = curves(line, total, sp, rng)
        m = vo.Mouth()
        mouth = (500.0, 1500.0, 2500.0)
        for i, n in enumerate(line):
            end = line[i + 1].t if i + 1 < len(line) else n.t + n.s
            if not n.slur or i == 0:
                name = vo.draw(rng, vowels)
                mouth = vo.VOWEL[vo.LONG.get(name, name)]
                m.t = max(n.t - 0.035, m.points[-1][0] + 0.004 if m.points else 0.0)
                on = vo.draw(rng, soft)
                if on:
                    vo.consonant(m, on.split(".")[-1], mouth, False, rng)
            m.t = max(m.t, n.t)
            m.put(mouth, 0.95, 0.0, max(0.05, min(end - 0.04, n.t + n.s + 0.3) - m.t), 0.03)
        m.t = total / SR
        y = vo.speak(m, 0.0, sp["tract"] * people["tract"], 6.0 + sp.get("dull", 1.0), 0.6 * people["breath"] + 0.03, 0.5 * people["rough"], 0.0, lambda u: 0.0 * u + 1.0, rng, (f, amp))
        out[: y.size] += y[:total]
    return out


KINDS = {"singer": singer, "plucked": plucked, "bowed": bowed, "flute": flute, "shawm": shawm, "horn": horn, "organ": organ, "choir": choir, "drum": drum, "bell": bell}


def play(notes: list, total: int, sp: dict, rng: np.random.Generator, wood: np.random.Generator) -> np.ndarray:
    """A whole part on one instrument, `total` samples, mono or stereo (the choir)."""
    y = KINDS[sp["kind"]](notes, total, sp, rng)
    y = y[:total] if y.shape[0] >= total else np.concatenate((y, np.zeros((total - y.shape[0],) + y.shape[1:])))
    if "body" in sp:
        y = signal.fftconvolve(y, body(sp["body"], wood))[:total]
    if "low_cut" in sp:
        y = signal.sosfilt(signal.butter(2, sp["low_cut"], "highpass", output="sos", fs=SR), y, axis=0)
    if "high_cut" in sp:
        y = signal.sosfilt(signal.butter(2, sp["high_cut"], output="sos", fs=SR), y, axis=0)
    return y * 10 ** (sp.get("trim_db", 0.0) / 20.0)
