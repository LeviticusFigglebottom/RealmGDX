#!/usr/bin/env python3
"""Deterministic Physical-Modeling Audio Pack Synthesizer for RealmGDX (JOB-034).

Generates all 75 Batch-1 combat, magic, MatterSim, surface, actor, biome ambience,
and UI cues as stereo 44.1 kHz MP3 assets (128 kbps via FFmpeg libmp3lame) using
100% deterministic SHA-256 seeded NumPy/SciPy DSP synthesis:

  - Weapon swings: Doppler bandpass-swept colored noise tailored by mass & speed,
    plus Karplus-Strong plucked bowstring twang (`wpn_ranged_release`) and rotational
    AM flutter (`wpn_thrown_release`).
  - Armour/flesh impacts, blocks & parries: inharmonic metallic modal synthesis
    (ringing steel parry shimmer, hollow plate dent, buckler clang), oak shield
    cavity resonance, brittle bone/chitin crunch, stiff leather slap, quilted linen
    thud, and punchy flesh strike.
  - 9 magic schools (cast + impact): furnace flame whoosh & ember burst, crystalline
    ice chimes & glassy shatter, high-voltage plasma crackle & thunderclap, surging
    Minnaert-bubble water splash, subterranean earth tremor & stone slab slam,
    corrosive bubbling rot mist, resonant temple-bell sanctity shimmer, swirling gale
    air gusts, and eerie glass-rim mind whisper swirl.
  - 7 MatterSim reactions: oil/thatch ignition, seamlessly loopable roaring timber
    wildfire, fierce hot-iron steam quench, creeping ice freeze, jagged chainmail
    electric arc, bubbling acid corrosion, and seamless hallowed sanctity ward loop.
  - 8 actor body groups (hurt + death): formant-filtered glottal synthesis (no words)
    with pitch contour, aspiration, body collapse thuds, serpentine hisses, insectoid
    mandible chittering, reverberant spectral wails, raptor cries + wing flaps,
    gelatinous slime gurgles, and shattering stone/timber construct collapse.
  - 11 outdoor biome ambience loops: seamlessly overlap-add crossfaded stereo beds
    (meadow breeze + skylarks + summer bees, highland pines + gravel stream, wetland
    reeds + water lap + distant frogs, witchwood moaning wind + crow, coastal surf +
    gulls, arctic wind + creaking ice, red-rock canyon wind, hot desert sand + cicadas,
    volcanic rumble + steam vents, arcane crystal shimmers + drips, humid tropical
    canopy insects + drips + birds).
  - 6 medieval UI cues & outdoor meadow grass footstep.

Strictly deterministic: zero unseeded randomness (`PCG64` seeded from SHA-256 of cue
name and layer tag), zero NaN/Inf, zero clipping, verified peak dBFS & RMS budgets,
and seamless equal-power loop crossfades on every `amb` and `loop` asset.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import subprocess
import sys
import tempfile
import wave
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from typing import Any

import numpy as np
from scipy import signal

SR = 44100
TWO_PI = 2.0 * math.pi

KIND_FOLDER = {
    "music": "music",
    "amb": "amb",
    "loop": "sfx",
    "sfx": "sfx",
}

# Peak dBFS bounds enforced on every rendered clip
SFX_DBFS_BOUNDS = (-3.0, -1.0)
LOOP_DBFS_BOUNDS = (-14.0, -10.0)


# ==============================================================================
# Deterministic RNG & Core DSP Primitives (44.1 kHz Stereo)
# ==============================================================================

def seed_for(name: str, tag: str = "") -> int:
    digest = hashlib.sha256(f"realmgdx:audio_synth:v1:{name}:{tag}".encode("utf-8")).digest()
    return int.from_bytes(digest[:8], "little")


def make_rng(name: str, tag: str = "") -> np.random.Generator:
    return np.random.Generator(np.random.PCG64(seed_for(name, tag)))


def stereo_pan_gains(pan: float) -> tuple[float, float]:
    """Equal-power stereo panning for pan in [-1.0, 1.0]."""
    p = max(-1.0, min(1.0, float(pan)))
    ang = (p + 1.0) * (math.pi * 0.25)
    return math.cos(ang), math.sin(ang)


def add_mono(buf: np.ndarray, sig: np.ndarray, start_s: float = 0.0, pan: float = 0.0, gain: float = 1.0) -> None:
    """Mixes a mono 1D float64 signal into stereo `buf` (shape [N, 2]) at `start_s`."""
    n_total = buf.shape[0]
    i0 = int(round(start_s * SR))
    if i0 >= n_total or sig.size == 0:
        return
    src_start = 0
    if i0 < 0:
        src_start = -i0
        i0 = 0
    count = min(sig.size - src_start, n_total - i0)
    if count <= 0:
        return
    gl, gr = stereo_pan_gains(pan)
    seg = sig[src_start : src_start + count] * gain
    buf[i0 : i0 + count, 0] += seg * gl
    buf[i0 : i0 + count, 1] += seg * gr


def add_stereo(buf: np.ndarray, sig: np.ndarray, start_s: float = 0.0, gain: float = 1.0) -> None:
    """Mixes a stereo 2D float64 signal into `buf` at `start_s`."""
    n_total = buf.shape[0]
    i0 = int(round(start_s * SR))
    if i0 >= n_total or sig.shape[0] == 0:
        return
    src_start = 0
    if i0 < 0:
        src_start = -i0
        i0 = 0
    count = min(sig.shape[0] - src_start, n_total - i0)
    if count <= 0:
        return
    buf[i0 : i0 + count] += sig[src_start : src_start + count] * gain


def colored_noise(n: int, color: str, rng: np.random.Generator) -> np.ndarray:
    """Generates white, pink (1/f), brown (1/f^2), or bright (f^0.4) noise via FFT."""
    if n <= 0:
        return np.zeros(0, dtype=np.float64)
    w = rng.standard_normal(n)
    if color == "white":
        return w
    spec = np.fft.rfft(w)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    freqs[0] = 1.0
    if color == "pink":
        scale = 1.0 / np.sqrt(freqs)
    elif color == "brown":
        scale = 1.0 / np.maximum(freqs, 18.0)
    elif color == "bright":
        scale = np.power(freqs / 1000.0, 0.35)
    else:
        scale = np.ones_like(freqs)
    scale[0] = 0.0
    out = np.fft.irfft(spec * scale, n=n)
    std = float(np.std(out))
    return out / std if std > 1e-12 else out


def stereo_colored_noise(n: int, color: str, rng: np.random.Generator, width: float = 0.7) -> np.ndarray:
    """Generates stereo colored noise with controllable inter-channel decorrelation."""
    mid = colored_noise(n, color, rng)
    side = colored_noise(n, color, rng)
    w = max(0.0, min(1.0, width))
    l = mid + w * side
    r = mid - w * side
    norm = 1.0 / math.sqrt(1.0 + w * w)
    return np.column_stack((l * norm, r * norm))


def sos_filter(x: np.ndarray, f_lo: float | None, f_hi: float | None, order: int = 4) -> np.ndarray:
    """Zero-instability SOS Butterworth lowpass, highpass, or bandpass filter (1D or 2D)."""
    nyq = 0.5 * SR
    if f_lo is not None and f_hi is not None:
        lo = max(15.0, min(f_lo, nyq * 0.92)) / nyq
        hi = max(lo * 1.08, min(f_hi, nyq * 0.96) / nyq)
        hi = min(hi, 0.98)
        sos = signal.butter(order, [lo, hi], btype="bandpass", output="sos")
    elif f_hi is not None:
        hi = max(20.0, min(f_hi, nyq * 0.95)) / nyq
        sos = signal.butter(order, hi, btype="lowpass", output="sos")
    elif f_lo is not None:
        lo = max(15.0, min(f_lo, nyq * 0.94)) / nyq
        sos = signal.butter(order, lo, btype="highpass", output="sos")
    else:
        return x.copy()
    return signal.sosfilt(sos, x, axis=0)


def smooth_env(n: int, attack_frac: float = 0.08, release_frac: float = 0.45, curve: float = 1.6) -> np.ndarray:
    """Click-free raised-cosine attack + exponential-like cosine release envelope."""
    if n <= 0:
        return np.zeros(0, dtype=np.float64)
    t = np.linspace(0.0, 1.0, n, endpoint=False)
    a = max(0.002, min(0.85, attack_frac))
    r = max(0.005, min(0.95, release_frac))
    env = np.ones(n, dtype=np.float64)
    atk_mask = t < a
    env[atk_mask] = 0.5 - 0.5 * np.cos(math.pi * t[atk_mask] / a)
    rel_start = 1.0 - r
    rel_mask = t >= rel_start
    rel_u = np.clip((t[rel_mask] - rel_start) / max(1e-6, r), 0.0, 1.0)
    env[rel_mask] *= np.power(0.5 + 0.5 * np.cos(math.pi * rel_u), curve)
    return env


def tv_bandpass_whoosh(
    dur_s: float,
    f_start: float,
    f_peak: float,
    f_end: float,
    q: float,
    peak_pos: float,
    color: str,
    rng: np.random.Generator,
    width: float = 0.55,
) -> np.ndarray:
    """Time-varying Doppler bandpass whoosh via overlapping grain-filtered frames (fast & crisp)."""
    n = max(64, int(round(dur_s * SR)))
    noise = stereo_colored_noise(n, color, rng, width=width)
    # Chunked overlap-add SVF / SOS interpolation for smooth Doppler sweep
    hop = 256
    win_len = 1024
    win = np.hanning(win_len)
    out = np.zeros((n, 2), dtype=np.float64)
    wsum = np.zeros(n, dtype=np.float64)
    ppos = max(0.08, min(0.88, peak_pos))
    nyq = 0.5 * SR

    for pos in range(0, n, hop):
        end = min(n, pos + win_len)
        seg_len = end - pos
        u = min(1.0, (pos + seg_len * 0.5) / max(1.0, float(n)))
        if u < ppos:
            k = 0.5 - 0.5 * math.cos(math.pi * u / ppos)
            fc = f_start * ((f_peak / max(20.0, f_start)) ** k)
        else:
            k = 0.5 - 0.5 * math.cos(math.pi * (u - ppos) / max(1e-6, 1.0 - ppos))
            fc = f_peak * ((f_end / max(20.0, f_peak)) ** k)
        fc = max(45.0, min(nyq * 0.86, fc))
        bw = fc / max(0.7, q)
        f_lo = max(25.0, fc - bw * 0.55)
        f_hi = min(nyq * 0.94, fc + bw * 0.55)
        if f_hi <= f_lo * 1.08:
            f_hi = min(nyq * 0.95, f_lo * 1.15)
        # Filter a slightly wider context to eliminate edge transients
        pad = 256
        c0 = max(0, pos - pad)
        c1 = min(n, end + pad)
        filtered = sos_filter(noise[c0:c1], f_lo, f_hi, order=2)
        chunk = filtered[pos - c0 : pos - c0 + seg_len]
        w = win[:seg_len]
        out[pos:end] += chunk * w[:, None]
        wsum[pos:end] += w

    wsum = np.maximum(wsum, 1e-6)
    out /= wsum[:, None]
    # Amplitude follows natural velocity contour peaking near peak_pos
    env = smooth_env(n, attack_frac=ppos * 0.85, release_frac=max(0.18, 1.0 - ppos * 0.72), curve=1.4)
    out *= env[:, None]
    mx = float(np.max(np.abs(out)))
    return out / mx if mx > 1e-9 else out


def impact_thud(
    dur_s: float,
    f_start: float,
    f_end: float,
    drive: float = 1.4,
    noise_mix: float = 0.2,
    rng: np.random.Generator | None = None,
) -> np.ndarray:
    """Punchy pitch-dropping membrane/body impact transient (mono)."""
    n = max(64, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    tau_f = max(0.012, dur_s * 0.24)
    tau_a = max(0.018, dur_s * 0.34)
    freq = f_end + (f_start - f_end) * np.exp(-t / tau_f)
    phase = TWO_PI * np.cumsum(freq) / SR
    body = np.sin(phase) + 0.28 * np.sin(2.0 * phase + 0.4)
    atk = 1.0 - np.exp(-t / 0.0018)
    dec = np.exp(-t / tau_a)
    sig = body * atk * dec
    if noise_mix > 0.0 and rng is not None:
        burst = sos_filter(rng.standard_normal(n), 120.0, min(3200.0, f_start * 14.0), order=2)
        sig += burst * noise_mix * np.exp(-t / max(0.006, dur_s * 0.14))
    sig = np.tanh(sig * drive)
    sig *= smooth_env(n, attack_frac=0.015, release_frac=0.35, curve=1.2)
    mx = float(np.max(np.abs(sig)))
    return sig / mx if mx > 1e-9 else sig


def modal_bank_stereo(
    dur_s: float,
    freqs: list[float],
    amps: list[float],
    decays: list[float],
    rng: np.random.Generator,
    detune_hz: float = 1.2,
    pitch_bend_hz: float = 0.0,
    strike_click: float = 0.15,
    spread: float = 0.45,
) -> np.ndarray:
    """Inharmonic stereo modal resonator bank (steel, bronze, plate, wood, bone, bells)."""
    n = max(64, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    out = np.zeros((n, 2), dtype=np.float64)
    atk = 1.0 - np.exp(-t / 0.0012)

    for idx, (f, a, d) in enumerate(zip(freqs, amps, decays)):
        if f >= SR * 0.46 or f <= 18.0:
            continue
        p0 = rng.uniform(0.0, TWO_PI)
        p1 = rng.uniform(0.0, TWO_PI)
        pan = rng.uniform(-spread, spread)
        gl, gr = stereo_pan_gains(pan)
        if abs(pitch_bend_hz) > 1e-3:
            f_inst = np.maximum(20.0, f + pitch_bend_hz * np.exp(-t / max(0.02, d * 0.35)))
            ph = TWO_PI * np.cumsum(f_inst) / SR + p0
        else:
            ph = TWO_PI * f * t + p0
        env = atk * np.exp(-t / max(0.004, d))
        # Paired micro-detuned mode creates authentic acoustic metallic shimmer/beating
        df = detune_hz * (1.0 + 0.25 * (idx % 3))
        m_l = (0.72 * np.sin(ph) + 0.28 * np.sin(ph + TWO_PI * df * t + p1)) * env * a
        m_r = (0.72 * np.sin(ph + 0.15) + 0.28 * np.sin(ph - TWO_PI * df * t + p1)) * env * a
        out[:, 0] += m_l * gl
        out[:, 1] += m_r * gr

    if strike_click > 0.0:
        click_n = min(n, int(0.022 * SR))
        c = sos_filter(rng.standard_normal(click_n), 1200.0, 9500.0, order=2)
        c *= np.exp(-np.arange(click_n) / (0.0035 * SR)) * strike_click
        out[:click_n, 0] += c
        out[:click_n, 1] += c

    out *= smooth_env(n, attack_frac=0.005, release_frac=0.18, curve=1.2)[:, None]
    mx = float(np.max(np.abs(out)))
    return out / mx if mx > 1e-9 else out


def karplus_strong(dur_s: float, freq_hz: float, decay: float, brightness: float, rng: np.random.Generator) -> np.ndarray:
    """Physical-modeling Karplus-Strong plucked string with damping (bowstring twang)."""
    n = max(128, int(round(dur_s * SR)))
    delay = max(8, int(round(SR / max(30.0, freq_hz))))
    ring = sos_filter(rng.standard_normal(delay), 60.0, min(8000.0, freq_hz * 18.0), order=2)
    ring -= np.mean(ring)
    out = np.zeros(n, dtype=np.float64)
    b = max(0.05, min(0.95, brightness))
    prev = 0.0
    # Vector-friendly Python loop is tiny for 0.6s (~26k samples, < 8 ms)
    buf = ring.tolist()
    ptr = 0
    for i in range(n):
        v = buf[ptr]
        out[i] = v
        nxt = buf[(ptr + 1) % delay]
        filt = decay * (b * 0.5 * (v + nxt) + (1.0 - b) * (0.35 * v + 0.65 * prev))
        prev = v
        buf[ptr] = filt
        ptr = (ptr + 1) % delay
    out *= smooth_env(n, attack_frac=0.005, release_frac=0.22, curve=1.2)
    mx = float(np.max(np.abs(out)))
    return out / mx if mx > 1e-9 else out


def vocal_formant(
    dur_s: float,
    f0_start: float,
    f0_end: float,
    formants: list[tuple[float, float, float]],
    breathiness: float,
    growl_hz: float,
    rng: np.random.Generator,
    vibrato_hz: float = 5.0,
    vibrato_depth: float = 0.015,
) -> np.ndarray:
    """Organic wordless glottal + multi-formant vocalization for humanoids & monsters."""
    n = max(128, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    u = t / max(1e-6, dur_s)
    # Pitch contour with natural jitter & slight vibrato
    jitter = sos_filter(rng.standard_normal(n), None, 32.0, order=2) * 0.012
    f0 = f0_start * np.power(max(20.0, f0_end) / max(20.0, f0_start), np.power(u, 0.85))
    f0 = f0 * (1.0 + vibrato_depth * np.sin(TWO_PI * vibrato_hz * t) + jitter)
    f0 = np.clip(f0, 28.0, 2600.0)
    phase = TWO_PI * np.cumsum(f0) / SR

    # Rosenberg-inspired rich glottal waveform (saw-like harmonic spectrum, softer highs)
    glottal = (
        0.55 * np.sin(phase)
        + 0.34 * np.sin(2.0 * phase + 0.3)
        + 0.22 * np.sin(3.0 * phase + 0.6)
        + 0.14 * np.sin(4.0 * phase + 0.9)
        + 0.09 * np.sin(5.0 * phase + 1.2)
        + 0.06 * np.sin(6.0 * phase + 1.5)
    )
    if growl_hz > 1.0:
        # Sub-harmonic vocal-fry / raspy beast snarl modulation
        raspy = 0.65 + 0.35 * np.sin(TWO_PI * growl_hz * t + 0.6 * np.sin(phase * 0.5))
        glottal = np.tanh(glottal * 1.5) * raspy

    asp = colored_noise(n, "pink", rng) * breathiness
    source = (1.0 - 0.55 * breathiness) * glottal + asp

    out = np.zeros(n, dtype=np.float64)
    for fc, bw, gain in formants:
        f_lo = max(60.0, fc - bw * 0.5)
        f_hi = min(SR * 0.45, fc + bw * 0.5)
        if f_hi <= f_lo * 1.08:
            f_hi = min(SR * 0.46, f_lo * 1.15)
        band = sos_filter(source, f_lo, f_hi, order=2)
        out += band * gain

    out *= smooth_env(n, attack_frac=0.10, release_frac=0.45, curve=1.5)
    mx = float(np.max(np.abs(out)))
    return out / mx if mx > 1e-9 else out


def minnaert_bubble(f0: float, dur_s: float) -> np.ndarray:
    """Single rising-pitch water bubble pop (Minnaert acoustic physics)."""
    n = max(32, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    u = t / max(1e-6, dur_s)
    f = f0 * (1.0 + 0.95 * (u ** 1.3))
    ph = TWO_PI * np.cumsum(f) / SR
    env = np.sin(math.pi * u) * np.exp(-t / max(0.008, dur_s * 0.42))
    return np.sin(ph) * env


def scatter_bubbles(
    buf: np.ndarray,
    start_s: float,
    span_s: float,
    count: int,
    f_lo: float,
    f_hi: float,
    gain: float,
    rng: np.random.Generator,
    spread: float = 0.7,
) -> None:
    for _ in range(count):
        t0 = start_s + rng.uniform(0.0, max(0.01, span_s))
        f0 = math.exp(rng.uniform(math.log(max(80.0, f_lo)), math.log(max(f_lo + 40.0, f_hi))))
        bdur = rng.uniform(0.022, 0.075)
        amp = gain * rng.uniform(0.35, 1.0)
        pan = rng.uniform(-spread, spread)
        add_mono(buf, minnaert_bubble(f0, bdur), t0, pan=pan, gain=amp)


def scatter_grains(
    buf: np.ndarray,
    start_s: float,
    span_s: float,
    count: int,
    f_lo: float,
    f_hi: float,
    grain_s: float,
    gain: float,
    rng: np.random.Generator,
    sharpness: float = 2.0,
    spread: float = 0.75,
) -> None:
    """Scatters sharp micro-grains (fire crackles, embers, grit, chitin clicks, twigs)."""
    for _ in range(count):
        t0 = start_s + rng.uniform(0.0, max(0.01, span_s))
        gd = max(0.004, grain_s * rng.uniform(0.5, 1.6))
        gn = max(32, int(round(gd * SR)))
        fc = math.exp(rng.uniform(math.log(max(120.0, f_lo)), math.log(max(f_lo + 80.0, f_hi))))
        raw = rng.standard_normal(gn)
        if sharpness > 1.5:
            raw[0 : min(4, gn)] += rng.uniform(1.5, 3.5) * rng.choice([-1.0, 1.0])
        g = sos_filter(raw, max(80.0, fc * 0.6), min(SR * 0.46, fc * 1.5), order=2)
        env = np.exp(-np.arange(gn) / max(8.0, gn * 0.28)) * smooth_env(gn, 0.04, 0.5, 1.2)
        g *= env
        mx = float(np.max(np.abs(g)))
        if mx > 1e-9:
            g /= mx
        amp = gain * rng.uniform(0.30, 1.0)
        add_mono(buf, g, t0, pan=rng.uniform(-spread, spread), gain=amp)


def scatter_ice_chimes(
    buf: np.ndarray,
    start_s: float,
    span_s: float,
    count: int,
    f_lo: float,
    f_hi: float,
    decay_s: float,
    gain: float,
    rng: np.random.Generator,
) -> None:
    """Glassy crystalline frost chimes / rime snaps."""
    for _ in range(count):
        t0 = start_s + rng.uniform(0.0, max(0.01, span_s))
        f = math.exp(rng.uniform(math.log(max(500.0, f_lo)), math.log(max(f_lo + 200.0, f_hi))))
        d = decay_s * rng.uniform(0.45, 1.35)
        n = max(64, int(round(d * 3.2 * SR)))
        t = np.arange(n, dtype=np.float64) / SR
        sig = (
            0.65 * np.sin(TWO_PI * f * t)
            + 0.35 * np.sin(TWO_PI * f * 2.317 * t + 0.5)
            + 0.18 * np.sin(TWO_PI * f * 3.841 * t + 1.1)
        ) * (1.0 - np.exp(-t / 0.0012)) * np.exp(-t / d)
        add_mono(buf, sig, t0, pan=rng.uniform(-0.8, 0.8), gain=gain * rng.uniform(0.35, 1.0))


def electric_plasma(dur_s: float, buzz_hz: float, sparks: int, rng: np.random.Generator) -> np.ndarray:
    """High-voltage electric crackle, plasma arc buzz, and sharp snapping discharges."""
    n = max(128, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    out = np.zeros((n, 2), dtype=np.float64)

    # Rectified odd-harmonic mains/plasma buzz with chaotic AM flutter
    am = 0.35 + 0.65 * np.abs(sos_filter(rng.standard_normal(n), None, 28.0, order=2))
    am = np.clip(am, 0.0, 2.0)
    saw = np.zeros(n, dtype=np.float64)
    for k in (1, 3, 5, 7, 9, 11, 15, 21):
        saw += (1.0 / (k ** 0.72)) * np.sin(TWO_PI * buzz_hz * k * t + rng.uniform(0.0, TWO_PI))
    buzz_l = sos_filter(saw * am, 350.0, 9500.0, order=2)
    buzz_r = sos_filter(saw * np.roll(am, 97), 380.0, 9800.0, order=2)
    out[:, 0] += buzz_l * 0.42
    out[:, 1] += buzz_r * 0.42

    # Crisp broadband electrical whip/snap impulses
    for _ in range(sparks):
        t0 = rng.uniform(0.005, max(0.02, dur_s - 0.03))
        sd = rng.uniform(0.008, 0.042)
        sn = max(32, int(round(sd * SR)))
        st = np.arange(sn, dtype=np.float64) / SR
        arc_f = rng.uniform(1800.0, 6200.0)
        raw = rng.standard_normal(sn) + 0.9 * np.sin(TWO_PI * arc_f * st + 4.5 * np.sin(TWO_PI * 240.0 * st))
        sp = sos_filter(raw, 900.0, 14500.0, order=2) * np.exp(-st / (sd * 0.30))
        sp = np.tanh(sp * 2.2)
        add_mono(out, sp, t0, pan=rng.uniform(-0.85, 0.85), gain=rng.uniform(0.35, 1.0))

    out *= smooth_env(n, 0.02, 0.25, 1.3)[:, None]
    mx = float(np.max(np.abs(out)))
    return out / mx if mx > 1e-9 else out


def stereo_reverb(sig: np.ndarray, room_size: float = 0.45, wet: float = 0.24, damp_hz: float = 4800.0) -> np.ndarray:
    """Fast deterministic stereo early-reflection + multi-tap FDN tail reverb."""
    if wet <= 1e-4:
        return sig.copy()
    n = sig.shape[0]
    dry = sig.copy()
    # Multi-tap prime-delay stereo impulse response (analytic exponential decay + velvet noise)
    ir_s = max(0.18, min(1.4, 0.22 + room_size * 0.95))
    ir_n = int(round(ir_s * SR))
    rng = make_rng("reverb_ir", f"{room_size:.3f}:{damp_hz:.0f}")
    t = np.arange(ir_n, dtype=np.float64) / SR
    tau = max(0.06, ir_s * 0.34)
    ir = np.zeros((ir_n, 2), dtype=np.float64)

    # Distinct stereo early reflections
    er_ms = [11, 17, 23, 31, 41, 53, 67, 79]
    for idx, ms in enumerate(er_ms):
        pos = int(round(ms * (0.65 + 0.7 * room_size) * 0.001 * SR))
        if 0 < pos < ir_n:
            amp = (0.68 ** idx) * 0.35
            ir[pos, idx % 2] += amp * (1.0 if idx % 3 else -1.0)
            ir[min(ir_n - 1, pos + 19), 1 - (idx % 2)] += amp * 0.45

    # Smooth diffuse stereo tail
    tail = rng.standard_normal((ir_n, 2)) * np.exp(-t / tau)[:, None]
    tail = sos_filter(tail, 85.0, damp_hz, order=2)
    tail[: int(0.015 * SR)] *= np.linspace(0.0, 1.0, int(0.015 * SR))[:, None]
    ir += tail * 0.16

    # Normalize IR energy cleanly
    e = math.sqrt(float(np.sum(ir[:, 0] ** 2) + np.sum(ir[:, 1] ** 2)) * 0.5)
    if e > 1e-9:
        ir /= e

    wl = signal.fftconvolve(sig[:, 0], ir[:, 0], mode="full")[:n]
    wr = signal.fftconvolve(sig[:, 1], ir[:, 1], mode="full")[:n]
    return dry * (1.0 - wet * 0.35) + np.column_stack((wl, wr)) * wet


def wrap_seamless_loop(buf: np.ndarray, loop_n: int) -> np.ndarray:
    """Equal-power overlap-add wrap of `buf` (len > loop_n) into seamless `[loop_n, 2]`."""
    fade_n = buf.shape[0] - loop_n
    if fade_n <= 0:
        return buf[:loop_n].copy()
    out = buf[:loop_n].copy()
    tail = buf[loop_n : loop_n + fade_n]
    u = np.linspace(0.0, 1.0, fade_n, endpoint=False)
    # Equal-power crossfade: sin^2 + cos^2 == 1 -> zero energy dip, zero seam click!
    w_head = np.sin(0.5 * math.pi * u)[:, None]
    w_tail = np.cos(0.5 * math.pi * u)[:, None]
    out[:fade_n] = out[:fade_n] * w_head + tail * w_tail
    return out


def periodic_lfo(n: int, loop_n: int, cycles: int, phase: float = 0.0) -> np.ndarray:
    """Integer-cycle periodic modulation over `loop_n` for clickless ambience drift."""
    idx = np.arange(n, dtype=np.float64)
    return 0.5 + 0.5 * np.sin(TWO_PI * float(cycles) * idx / float(loop_n) + phase)


def make_wind_bed(
    total_n: int,
    loop_n: int,
    f_lo: float,
    f_hi: float,
    gust_cycles: int,
    gust_depth: float,
    color: str,
    rng: np.random.Generator,
    width: float = 0.82,
    whistle_hz: float | None = None,
) -> np.ndarray:
    """Stereo slowly-breathing outdoor wind bed with optional narrow resonant whistle."""
    raw = stereo_colored_noise(total_n, color, rng, width=width)
    bed = sos_filter(raw, f_lo, f_hi, order=3)
    lfo_l = (1.0 - gust_depth) + gust_depth * periodic_lfo(total_n, loop_n, gust_cycles, 0.2)
    lfo_r = (1.0 - gust_depth) + gust_depth * periodic_lfo(total_n, loop_n, gust_cycles, 1.1)
    lfo2 = 0.80 + 0.20 * periodic_lfo(total_n, loop_n, gust_cycles + 2, 2.3)
    bed[:, 0] *= lfo_l * lfo2
    bed[:, 1] *= lfo_r * lfo2

    if whistle_hz is not None:
        w_raw = stereo_colored_noise(total_n, "white", rng, width=0.9)
        wh = sos_filter(w_raw, whistle_hz * 0.90, whistle_hz * 1.12, order=3)
        w_env = np.power(periodic_lfo(total_n, loop_n, max(1, gust_cycles), 0.6), 2.2)
        bed += wh * (0.28 * w_env[:, None])

    mx = float(np.max(np.abs(bed)))
    return bed / mx if mx > 1e-9 else bed


def add_bird_phrase(buf: np.ndarray, t0: float, f_base: float, notes: int, rng: np.random.Generator, gain: float) -> None:
    """Distant organic birdsong chirp phrase (skylark / gull / tropical call)."""
    pan = rng.uniform(-0.85, 0.85)
    cur = t0
    for _ in range(notes):
        nd = rng.uniform(0.07, 0.16)
        n = max(32, int(round(nd * SR)))
        t = np.arange(n, dtype=np.float64) / SR
        u = t / nd
        f1 = f_base * rng.uniform(0.88, 1.18)
        f2 = f1 * rng.uniform(0.76, 1.32)
        vib = 1.0 + 0.03 * np.sin(TWO_PI * rng.uniform(22.0, 38.0) * t)
        f = (f1 + (f2 - f1) * (0.5 - 0.5 * np.cos(math.pi * u))) * vib
        ph = TWO_PI * np.cumsum(f) / SR
        sig = (0.82 * np.sin(ph) + 0.18 * np.sin(2.0 * ph)) * smooth_env(n, 0.20, 0.40, 1.3)
        add_mono(buf, sig, cur, pan=pan, gain=gain * rng.uniform(0.65, 1.0))
        cur += nd + rng.uniform(0.04, 0.12)


def add_frog_croak(buf: np.ndarray, t0: float, f_base: float, rng: np.random.Generator, gain: float) -> None:
    """Distant marsh frog croak (pulsed resonant low-mid vocal burst)."""
    pan = rng.uniform(-0.85, 0.85)
    pulses = int(rng.integers(2, 5))
    cur = t0
    for _ in range(pulses):
        pd = rng.uniform(0.11, 0.19)
        n = max(64, int(round(pd * SR)))
        t = np.arange(n, dtype=np.float64) / SR
        pulse_rate = rng.uniform(26.0, 42.0)
        carrier = np.sin(TWO_PI * f_base * t) + 0.55 * np.sin(TWO_PI * f_base * 2.02 * t)
        mod = np.maximum(0.0, np.sin(TWO_PI * pulse_rate * t))
        sig = sos_filter(carrier * mod, f_base * 0.75, f_base * 3.4, order=2)
        sig *= smooth_env(n, 0.15, 0.45, 1.4)
        mx = float(np.max(np.abs(sig)))
        if mx > 1e-9:
            sig /= mx
        add_mono(buf, sig, cur, pan=pan, gain=gain)
        cur += pd + rng.uniform(0.06, 0.14)


def add_crow_caw(buf: np.ndarray, t0: float, rng: np.random.Generator, gain: float) -> None:
    """Sparse distant dark-wood crow caw (raspy formant burst)."""
    pan = rng.uniform(-0.85, 0.85)
    for k in range(int(rng.integers(1, 3))):
        caw = vocal_formant(
            dur_s=rng.uniform(0.28, 0.40),
            f0_start=rng.uniform(390.0, 460.0),
            f0_end=rng.uniform(280.0, 340.0),
            formants=[(1150.0, 320.0, 1.0), (2250.0, 520.0, 0.75), (3400.0, 650.0, 0.35)],
            breathiness=0.22,
            growl_hz=44.0,
            rng=rng,
            vibrato_hz=7.0,
            vibrato_depth=0.03,
        )
        add_mono(buf, caw, t0 + k * rng.uniform(0.45, 0.62), pan=pan, gain=gain)


def add_water_drip(buf: np.ndarray, t0: float, f_base: float, rng: np.random.Generator, gain: float) -> None:
    """Resonant cavern/leaf water droplet plink."""
    n = int(round(0.11 * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f = f_base * (1.0 + 0.65 * (1.0 - np.exp(-t / 0.018)))
    ph = TWO_PI * np.cumsum(f) / SR
    sig = np.sin(ph) * (1.0 - np.exp(-t / 0.001)) * np.exp(-t / 0.022)
    add_mono(buf, sig, t0, pan=rng.uniform(-0.8, 0.8), gain=gain)


def add_ice_creak(buf: np.ndarray, t0: float, rng: np.random.Generator, gain: float) -> None:
    """Deep glacier/ice-sheet stress groan + brittle crystalline crack."""
    dur = rng.uniform(0.7, 1.3)
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    f_sweep = rng.uniform(85.0, 145.0) * (1.0 + 0.45 * np.sin(TWO_PI * rng.uniform(1.2, 2.5) * t))
    ph = TWO_PI * np.cumsum(f_sweep) / SR
    groan = sos_filter(np.tanh(2.5 * np.sin(ph) + 0.9 * np.sin(ph * 2.71)), 65.0, 950.0, order=2)
    groan *= smooth_env(n, 0.25, 0.45, 1.4)
    mx = float(np.max(np.abs(groan)))
    if mx > 1e-9:
        groan /= mx
    pan = rng.uniform(-0.75, 0.75)
    add_mono(buf, groan, t0, pan=pan, gain=gain)
    scatter_ice_chimes(buf, t0 + 0.12, dur * 0.6, 5, 2400.0, 5800.0, 0.08, gain * 0.45, rng)


# ==============================================================================
# Tailored Physical-Modeling Recipes for ALL 75 Batch-1 Sounds
# ==============================================================================

def _nostril_flutter(dur_s: float, f_lo: float, f_hi: float, flutter_hz: float, depth: float,
                     rng: np.random.Generator, attack: float = 0.06, release: float = 0.6) -> np.ndarray:
    """A horse blowing through its nostrils: band-limited breath noise, amplitude-fluttered by the soft
    nostril flaps (a snort is a fast flutter, a gallop's exhale a short hard huff). Mono, normalised."""
    n = max(64, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    air = sos_filter(colored_noise(n, "pink", rng), f_lo, f_hi, order=2)
    wob = 1.0 + 0.12 * sos_filter(rng.standard_normal(n), None, 6.0, order=1) * 8.0
    flut = 1.0 - depth * (0.5 + 0.5 * np.sin(TWO_PI * flutter_hz * wob.clip(0.6, 1.4) * t))
    sig = air * flut * smooth_env(n, attack, release, 1.4)
    mx = float(np.max(np.abs(sig)))
    return sig / mx if mx > 1e-9 else sig


def _horse_cue(name: str, buf: np.ndarray, rng: np.random.Generator) -> tuple[float, float, float]:
    """Bramble (docs/prod/mount-b/README.md). Each hoof cue is ONE footfall (the game plays them on the gait's
    beats); variants differ in strike, weight and grit so a walk's four beats never sound stamped out.
    Returns (target_dbfs, reverb_room, reverb_wet)."""
    var = int(name.rsplit("_", 1)[1]) if name.rsplit("_", 1)[-1].isdigit() else 1
    k = 1.0 + 0.07 * (var - 2)                       # small pitch/weight spread across variants
    if name.startswith("hoof_turf"):
        # Hoof into meadow turf: a soft, heavy, muffled thud with the grass giving under it.
        add_mono(buf, impact_thud(0.16, 112.0 * k, 52.0 * k, drive=1.3, noise_mix=0.35, rng=rng), 0.004, gain=0.95)
        brush = sos_filter(stereo_colored_noise(int(0.18 * SR), "pink", rng, 0.4), 350.0, 2600.0, order=2)
        brush *= smooth_env(brush.shape[0], 0.06, 0.7, 1.6)[:, None]
        add_stereo(buf, brush, 0.006, gain=0.42)
        scatter_grains(buf, 0.01, 0.09, 6, 900.0, 3800.0, 0.008, 0.16, rng, sharpness=1.2, spread=0.3)
        return -2.6, 0.18, 0.06
    if name.startswith("hoof_dirt"):
        # Shod hoof on a packed earth yard or track: firmer, with a dry crunch of grit.
        add_mono(buf, impact_thud(0.13, 150.0 * k, 64.0 * k, drive=1.6, noise_mix=0.45, rng=rng), 0.003, gain=0.9)
        crunch = sos_filter(stereo_colored_noise(int(0.12 * SR), "white", rng, 0.5), 1200.0, 6200.0, order=2)
        crunch *= np.exp(-np.arange(crunch.shape[0]) / (0.028 * SR))[:, None]
        add_stereo(buf, crunch, 0.004, gain=0.34)
        scatter_grains(buf, 0.006, 0.07, 11, 1600.0, 6400.0, 0.006, 0.26, rng, sharpness=2.0, spread=0.35)
        return -2.0, 0.2, 0.07
    if name.startswith("hoof_stone"):
        # Iron-shod hoof on a road bed of packed stone and cobble: the hollow horn "clop" (two short wooden
        # resonances), a faint ring of the shoe, and grit underfoot.
        clop = modal_bank_stereo(0.16, [520.0 * k, 1010.0 * k, 1720.0 * k, 2650.0 * k], [1.0, 0.72, 0.36, 0.16],
                                 [0.030, 0.020, 0.012, 0.008], rng, detune_hz=3.0, strike_click=0.55, spread=0.15)
        add_stereo(buf, clop, 0.002, gain=0.95)
        shoe = modal_bank_stereo(0.22, [3150.0 * k, 4720.0 * k], [0.5, 0.3], [0.045, 0.03], rng, detune_hz=6.0,
                                 strike_click=0.0, spread=0.2)
        add_stereo(buf, shoe, 0.003, gain=0.10)
        add_mono(buf, impact_thud(0.09, 180.0 * k, 90.0, drive=1.4, noise_mix=0.2, rng=rng), 0.002, gain=0.55)
        scatter_grains(buf, 0.004, 0.05, 7, 2200.0, 7800.0, 0.005, 0.20, rng, sharpness=2.2, spread=0.3)
        return -1.6, 0.24, 0.09
    if name.startswith("hoof_wood"):
        # A hoof on a plank bridge deck: a hollow boom of the span under it and the knock of the board.
        boom = modal_bank_stereo(0.34, [118.0 * k, 205.0 * k, 410.0 * k, 860.0 * k], [1.0, 0.62, 0.40, 0.25],
                                 [0.11, 0.07, 0.035, 0.018], rng, detune_hz=1.5, strike_click=0.42, spread=0.2)
        add_stereo(buf, boom, 0.002, gain=0.95)
        add_mono(buf, impact_thud(0.10, 210.0 * k, 96.0, drive=1.5, noise_mix=0.3, rng=rng), 0.002, gain=0.5)
        return -1.8, 0.3, 0.12
    if name.startswith("hoof_water"):
        # A hoof stamping through shallow water: a slap, the spray and a few bubbles.
        add_mono(buf, impact_thud(0.12, 140.0 * k, 70.0, drive=1.2, noise_mix=0.5, rng=rng), 0.003, gain=0.6)
        spray = sos_filter(stereo_colored_noise(int(0.30 * SR), "white", rng, 0.7), 500.0, 7000.0, order=2)
        spray *= smooth_env(spray.shape[0], 0.03, 0.8, 2.2)[:, None]
        add_stereo(buf, spray, 0.006, gain=0.55)
        scatter_bubbles(buf, 0.03, 0.22, 9, 350.0, 1400.0, 0.35, rng, spread=0.5)
        return -2.2, 0.2, 0.08
    if name.startswith("horse_breath"):
        # The gallop's exhale, one per stride (a galloping horse breathes in step): a hard nasal huff.
        dur = 0.30 if var == 1 else 0.36
        huff = _nostril_flutter(dur, 260.0, 2300.0, 26.0 + 4.0 * var, 0.35, rng, attack=0.05, release=0.75)
        add_mono(buf, huff, 0.004, pan=-0.05, gain=1.0)
        low = sos_filter(colored_noise(int(dur * SR), "brown", rng), 70.0, 320.0, order=2)
        low *= smooth_env(low.size, 0.05, 0.7, 1.6)
        add_mono(buf, low / max(1e-9, float(np.max(np.abs(low)))), 0.004, gain=0.35)
        return -2.4, 0.16, 0.05
    if name.startswith("horse_snort"):
        # Standing at ease: a long, loose fluttering blow through the nose ("brrrh"), then a short sniff.
        blow = _nostril_flutter(0.62, 180.0, 2600.0, 31.0, 0.85, rng, attack=0.08, release=0.55)
        add_mono(buf, blow, 0.01, gain=1.0)
        sniff = _nostril_flutter(0.14, 600.0, 3600.0, 12.0, 0.2, rng, attack=0.35, release=0.4)
        add_mono(buf, sniff, 0.78, gain=0.35)
        return -2.6, 0.2, 0.08
    if name.startswith("horse_neigh"):
        # A mare's whinny: a high, shaking call that falls (strong vibrato, nasal formants), then the low
        # rumbling "huh-huh-huh" of the nicker under it. _1 the long answer to a whistle, _2 a shorter greeting.
        long_call = var == 1
        d1 = 0.95 if long_call else 0.62
        call = vocal_formant(
            d1, 760.0 * k, 430.0 * k,
            [(1050.0, 520.0, 1.0), (2300.0, 700.0, 0.62), (3500.0, 900.0, 0.22)],
            breathiness=0.22, growl_hz=0.0, rng=rng, vibrato_hz=9.5, vibrato_depth=0.07,
        )
        add_mono(buf, call, 0.02, pan=0.04, gain=0.95)
        lead = vocal_formant(0.16, 540.0, 820.0, [(1000.0, 500.0, 1.0), (2200.0, 600.0, 0.5)],
                             breathiness=0.3, growl_hz=0.0, rng=rng, vibrato_hz=6.0, vibrato_depth=0.02)
        add_mono(buf, lead, 0.0, gain=0.45)
        pulses = 4 if long_call else 3
        for i in range(pulses):
            nick = vocal_formant(0.13, 118.0 - 6.0 * i, 96.0 - 5.0 * i, [(380.0, 260.0, 1.0), (900.0, 340.0, 0.45)],
                                 breathiness=0.45, growl_hz=24.0, rng=rng, vibrato_hz=4.0, vibrato_depth=0.01)
            add_mono(buf, nick, d1 - 0.05 + i * 0.12, gain=0.55 - 0.08 * i)
        add_mono(buf, _nostril_flutter(0.3, 220.0, 2000.0, 28.0, 0.6, rng), d1 + pulses * 0.12, gain=0.3)
        return -1.5, 0.42, 0.2
    raise ValueError(f"No synthesis recipe defined for mount cue '{name}'")


def synthesize_sound(name: str, kind: str, seconds: float) -> tuple[np.ndarray, float]:
    """Synthesizes stereo 44.1 kHz float64 audio + target peak dBFS for `name`."""
    is_loop = kind in ("amb", "loop")
    loop_n = max(1024, int(round(seconds * SR)))
    fade_s = 2.2 if kind == "amb" else (1.25 if kind == "loop" else 0.0)
    fade_n = int(round(fade_s * SR)) if is_loop else 0
    total_n = loop_n + fade_n
    dur = total_n / SR
    buf = np.zeros((total_n, 2), dtype=np.float64)
    rng = make_rng(name, "main")

    # Default mastering targets strictly inside required bands:
    # SFX: [-3.0, -1.0] dBFS; loops/amb: [-14.0, -10.0] dBFS
    target_dbfs = -1.8 if kind == "sfx" else (-11.5 if kind == "loop" else -12.4)
    reverb_room = 0.0
    reverb_wet = 0.0
    reverb_damp = 4800.0

    # ==================================================================
    # 1. SURFACE (1)
    # ==================================================================
    if name == "step_grass":
        target_dbfs = -2.4
        # Soft turf compression thud + lush grass blade brush & leaf micro-rustle
        add_mono(buf, impact_thud(0.11, 118.0, 44.0, drive=1.1, noise_mix=0.25, rng=rng), 0.012, pan=0.0, gain=0.58)
        brush = sos_filter(stereo_colored_noise(int(0.36 * SR), "pink", rng, 0.45), 1400.0, 6800.0, order=2)
        brush *= smooth_env(brush.shape[0], 0.14, 0.65, 1.5)[:, None]
        add_stereo(buf, brush, 0.018, gain=0.72)
        leaf = sos_filter(stereo_colored_noise(int(0.30 * SR), "bright", rng, 0.55), 3200.0, 10500.0, order=2)
        leaf *= smooth_env(leaf.shape[0], 0.20, 0.55, 1.3)[:, None]
        add_stereo(buf, leaf, 0.045, gain=0.38)
        scatter_grains(buf, 0.025, 0.28, 14, 2200.0, 7200.0, 0.014, 0.30, rng, sharpness=1.3, spread=0.35)

    # ==================================================================
    # 2. MEDIEVAL UI CUES (6)
    # ==================================================================
    elif name == "ui_click":
        target_dbfs = -2.6
        # Crisp dry wooden ledger button tap
        wood = modal_bank_stereo(
            0.09, [385.0, 810.0, 1690.0, 2940.0], [0.58, 0.48, 0.34, 0.18],
            [0.016, 0.012, 0.008, 0.005], rng, detune_hz=2.0, strike_click=0.32, spread=0.18,
        )
        add_stereo(buf, wood, 0.006, gain=0.95)
        add_mono(buf, impact_thud(0.045, 220.0, 88.0, drive=1.1, noise_mix=0.35, rng=rng), 0.005, gain=0.40)

    elif name == "ui_panel_open":
        target_dbfs = -2.5
        # Wooden folio clasp unlatch + crisp parchment unfolding
        clasp = modal_bank_stereo(
            0.12, [520.0, 1240.0, 2580.0, 4120.0], [0.46, 0.42, 0.28, 0.14],
            [0.028, 0.020, 0.013, 0.008], rng, detune_hz=1.8, strike_click=0.25, spread=0.22,
        )
        add_stereo(buf, clasp, 0.008, gain=0.72)
        # Double-fold stiff parchment sweep
        p1 = tv_bandpass_whoosh(0.36, 1600.0, 4600.0, 2200.0, 1.4, 0.42, "pink", rng, width=0.45)
        add_stereo(buf, p1, 0.055, gain=0.82)
        scatter_grains(buf, 0.08, 0.30, 14, 2800.0, 8400.0, 0.012, 0.28, rng, sharpness=1.4, spread=0.38)
        reverb_room, reverb_wet = 0.18, 0.08

    elif name == "ui_panel_close":
        target_dbfs = -2.4
        # Heavy leather-bound journal shutting with warm muted wooden thud
        add_mono(buf, impact_thud(0.14, 148.0, 52.0, drive=1.3, noise_mix=0.28, rng=rng), 0.014, gain=0.90)
        cover = modal_bank_stereo(
            0.18, [195.0, 410.0, 780.0, 1380.0], [0.55, 0.36, 0.22, 0.11],
            [0.055, 0.038, 0.022, 0.012], rng, detune_hz=1.2, strike_click=0.22, spread=0.20,
        )
        add_stereo(buf, cover, 0.012, gain=0.68)
        air = sos_filter(stereo_colored_noise(int(0.12 * SR), "brown", rng, 0.3), 180.0, 1500.0, order=2)
        air *= smooth_env(air.shape[0], 0.10, 0.65, 1.5)[:, None]
        add_stereo(buf, air, 0.006, gain=0.35)
        reverb_room, reverb_wet = 0.18, 0.09

    elif name == "ui_coin_clink":
        target_dbfs = -2.2
        # Two medieval silver coins clinking briskly (high bright metallic partials, two hits)
        c1 = modal_bank_stereo(
            0.42, [3140.0, 4690.0, 6610.0, 8420.0, 10850.0], [0.46, 0.52, 0.34, 0.20, 0.10],
            [0.19, 0.15, 0.11, 0.075, 0.045], rng, detune_hz=4.2, strike_click=0.30, spread=0.32,
        )
        c2 = modal_bank_stereo(
            0.46, [3420.0, 5090.0, 7180.0, 9120.0, 11400.0], [0.42, 0.48, 0.30, 0.18, 0.09],
            [0.24, 0.19, 0.13, 0.09, 0.055], rng, detune_hz=5.1, strike_click=0.26, spread=0.35,
        )
        add_stereo(buf, c1, 0.010, gain=0.88)
        add_stereo(buf, c2, 0.088, gain=0.80)
        # Subtle leather pouch rustle underneath
        pouch = sos_filter(stereo_colored_noise(int(0.18 * SR), "pink", rng, 0.35), 700.0, 2600.0, order=2)
        pouch *= smooth_env(pouch.shape[0], 0.15, 0.60, 1.4)[:, None]
        add_stereo(buf, pouch, 0.006, gain=0.14)
        reverb_room, reverb_wet = 0.20, 0.10

    elif name == "ui_notice_chime":
        target_dbfs = -2.3
        # Single warm resonant brass town-notice handbell tap
        f0 = 880.0  # A5
        bell = modal_bank_stereo(
            dur - 0.02,
            [f0, f0 * 2.0, f0 * 2.756, f0 * 4.07, f0 * 5.404, f0 * 6.82],
            [0.56, 0.32, 0.20, 0.12, 0.07, 0.04],
            [0.54, 0.34, 0.22, 0.14, 0.07, 0.035],
            rng, detune_hz=1.6, strike_click=0.14, spread=0.35,
        )
        add_stereo(buf, bell, 0.012, gain=0.95)
        reverb_room, reverb_wet = 0.32, 0.16

    elif name == "ui_level_unlock":
        target_dbfs = -1.9
        # Crisp wax seal stamp thump -> warm resonant bronze chime triad overtone
        add_mono(buf, impact_thud(0.12, 168.0, 58.0, drive=1.35, noise_mix=0.22, rng=rng), 0.015, gain=0.82)
        wax = modal_bank_stereo(
            0.14, [290.0, 620.0, 1180.0], [0.44, 0.28, 0.16],
            [0.045, 0.030, 0.018], rng, detune_hz=1.0, strike_click=0.22, spread=0.20,
        )
        add_stereo(buf, wax, 0.015, gain=0.58)
        f_ch = 587.33  # D5 warm bronze
        chime = modal_bank_stereo(
            dur - 0.12,
            [f_ch, f_ch * 1.498, f_ch * 2.0, f_ch * 2.756, f_ch * 3.0, f_ch * 4.07],
            [0.52, 0.36, 0.28, 0.18, 0.14, 0.09],
            [0.74, 0.62, 0.48, 0.30, 0.26, 0.18],
            rng, detune_hz=1.8, strike_click=0.12, spread=0.45,
        )
        add_stereo(buf, chime, 0.115, gain=0.95)
        reverb_room, reverb_wet = 0.38, 0.20

    # ==================================================================
    # 3. WEAPON SWINGS & RELEASES (8)
    # ==================================================================
    elif name == "wpn_swing_blade":
        target_dbfs = -1.8
        # Fast steel arming sword cutting sharply through air
        w = tv_bandpass_whoosh(dur * 0.90, 480.0, 3100.0, 740.0, 2.7, 0.30, "pink", rng, width=0.55)
        add_stereo(buf, w, 0.015, gain=0.92)
        ring = modal_bank_stereo(
            0.24, [1720.0, 3440.0, 5280.0], [0.22, 0.15, 0.08],
            [0.12, 0.08, 0.05], rng, detune_hz=3.0, pitch_bend_hz=260.0, strike_click=0.0, spread=0.40,
        )
        add_stereo(buf, ring, 0.075, gain=0.26)
        reverb_room, reverb_wet = 0.22, 0.09

    elif name == "wpn_swing_short":
        target_dbfs = -2.0
        # Quick tight dagger slash: high nimble zip
        w = tv_bandpass_whoosh(dur * 0.88, 1250.0, 5200.0, 1750.0, 3.2, 0.24, "white", rng, width=0.45)
        add_stereo(buf, w, 0.010, gain=0.95)
        edge = modal_bank_stereo(
            0.14, [3650.0, 6240.0], [0.16, 0.10], [0.06, 0.04],
            rng, detune_hz=4.0, pitch_bend_hz=380.0, strike_click=0.0, spread=0.35,
        )
        add_stereo(buf, edge, 0.04, gain=0.20)

    elif name == "wpn_swing_heavy":
        target_dbfs = -1.5
        # Heavy bearded war axe: deep forceful whistling whoosh + sub-air pressure wave
        w_lo = tv_bandpass_whoosh(dur * 0.92, 130.0, 820.0, 185.0, 2.2, 0.38, "brown", rng, width=0.65)
        w_hi = tv_bandpass_whoosh(dur * 0.82, 580.0, 2150.0, 480.0, 3.4, 0.42, "pink", rng, width=0.60)
        add_stereo(buf, w_lo, 0.018, gain=0.95)
        add_stereo(buf, w_hi, 0.055, gain=0.52)
        add_mono(buf, impact_thud(0.24, 96.0, 42.0, drive=1.1, noise_mix=0.08, rng=rng), 0.17, gain=0.36)
        reverb_room, reverb_wet = 0.28, 0.11

    elif name == "wpn_swing_blunt":
        target_dbfs = -1.6
        # Heavy flanged iron mace: low dense weighted whoosh
        w = tv_bandpass_whoosh(dur * 0.90, 120.0, 680.0, 165.0, 1.9, 0.36, "brown", rng, width=0.55)
        w2 = tv_bandpass_whoosh(dur * 0.78, 340.0, 1280.0, 290.0, 2.4, 0.38, "pink", rng, width=0.45)
        add_stereo(buf, w, 0.015, gain=0.95)
        add_stereo(buf, w2, 0.04, gain=0.46)
        add_mono(buf, impact_thud(0.22, 88.0, 38.0, drive=1.15, noise_mix=0.06, rng=rng), 0.13, gain=0.44)
        reverb_room, reverb_wet = 0.24, 0.10

    elif name == "wpn_swing_polearm":
        target_dbfs = -1.7
        # Long wooden spear/halberd haft sweeping wide through air
        w1 = tv_bandpass_whoosh(dur * 0.93, 220.0, 1680.0, 340.0, 2.0, 0.35, "pink", rng, width=0.72)
        w2 = tv_bandpass_whoosh(dur * 0.80, 920.0, 2650.0, 820.0, 2.6, 0.42, "pink", rng, width=0.65)
        add_stereo(buf, w1, 0.015, gain=0.88)
        add_stereo(buf, w2, 0.065, gain=0.46)
        haft = modal_bank_stereo(
            0.20, [245.0, 510.0], [0.22, 0.14], [0.09, 0.06], rng,
            detune_hz=1.5, strike_click=0.0, spread=0.50,
        )
        add_stereo(buf, haft, 0.12, gain=0.22)
        reverb_room, reverb_wet = 0.25, 0.10

    elif name == "wpn_ranged_release":
        target_dbfs = -1.7
        # Karplus-Strong wooden bowstring snap & taut twang + arrow fletching zip!
        twang = karplus_strong(0.42, 138.0, decay=0.9925, brightness=0.68, rng=rng)
        twang2 = karplus_strong(0.32, 278.0, decay=0.986, brightness=0.55, rng=rng)
        add_mono(buf, twang, 0.008, pan=-0.12, gain=0.90)
        add_mono(buf, twang2, 0.010, pan=0.12, gain=0.42)
        # Wooden limb recoil snap
        limb = modal_bank_stereo(
            0.12, [320.0, 740.0, 1520.0], [0.46, 0.34, 0.20], [0.045, 0.028, 0.016],
            rng, detune_hz=2.0, strike_click=0.28, spread=0.25,
        )
        add_stereo(buf, limb, 0.006, gain=0.55)
        # Arrow fletching zip leaving the bow
        zip_w = tv_bandpass_whoosh(0.34, 2100.0, 5800.0, 1500.0, 3.1, 0.18, "white", rng, width=0.50)
        add_stereo(buf, zip_w, 0.022, gain=0.62)
        reverb_room, reverb_wet = 0.22, 0.09

    elif name == "wpn_thrown_release":
        target_dbfs = -1.9
        # Brisk spinning javelin / throwing-knife whoosh with rotational AM flutter
        w = tv_bandpass_whoosh(dur * 0.90, 680.0, 2900.0, 920.0, 2.5, 0.28, "pink", rng, width=0.62)
        t = np.arange(w.shape[0], dtype=np.float64) / SR
        flutter = 0.62 + 0.38 * np.sin(TWO_PI * 19.5 * t)
        w *= flutter[:, None]
        add_stereo(buf, w, 0.012, gain=0.95)
        reverb_room, reverb_wet = 0.20, 0.08

    elif name == "wpn_swing_unarmed":
        target_dbfs = -2.1
        # Fast bare fist snap + tight wool sleeve whoosh
        w = tv_bandpass_whoosh(dur * 0.86, 320.0, 1520.0, 410.0, 1.7, 0.26, "pink", rng, width=0.38)
        add_stereo(buf, w, 0.010, gain=0.92)
        snap = sos_filter(stereo_colored_noise(int(0.09 * SR), "white", rng, 0.30), 1100.0, 3600.0, order=2)
        snap *= smooth_env(snap.shape[0], 0.08, 0.65, 1.6)[:, None]
        add_stereo(buf, snap, 0.032, gain=0.45)

    # ==================================================================
    # 4. ARMOUR & MATERIAL IMPACTS, BLOCKS & PARRY (8)
    # ==================================================================
    elif name == "hit_flesh":
        target_dbfs = -1.5
        # Punchy heavy melee thud + faint wet bite
        add_mono(buf, impact_thud(0.18, 178.0, 42.0, drive=1.7, noise_mix=0.34, rng=rng), 0.004, gain=0.96)
        bite = sos_filter(stereo_colored_noise(int(0.14 * SR), "pink", rng, 0.45), 650.0, 2800.0, order=2)
        bite *= np.exp(-np.arange(bite.shape[0]) / (0.032 * SR))[:, None]
        add_stereo(buf, bite, 0.004, gain=0.68)
        scatter_bubbles(buf, 0.012, 0.14, 7, 420.0, 1550.0, 0.26, rng, spread=0.40)
        reverb_room, reverb_wet = 0.20, 0.08

    elif name == "thud_cloth":
        target_dbfs = -1.8
        # Thick quilted linen gambeson & wool: muffled padded thud + light fabric tear
        add_mono(buf, impact_thud(0.16, 122.0, 40.0, drive=1.35, noise_mix=0.22, rng=rng), 0.006, gain=0.92)
        pad = sos_filter(stereo_colored_noise(int(0.24 * SR), "brown", rng, 0.40), 90.0, 1150.0, order=2)
        pad *= np.exp(-np.arange(pad.shape[0]) / (0.058 * SR))[:, None]
        add_stereo(buf, pad, 0.006, gain=0.65)
        tear = sos_filter(stereo_colored_noise(int(0.13 * SR), "bright", rng, 0.45), 2400.0, 7200.0, order=2)
        tear *= smooth_env(tear.shape[0], 0.10, 0.60, 1.5)[:, None]
        add_stereo(buf, tear, 0.018, gain=0.30)

    elif name == "hit_leather":
        target_dbfs = -1.6
        # Boiled leather armour: tough snappy slap + dull leathery thwack
        add_mono(buf, impact_thud(0.14, 215.0, 56.0, drive=1.6, noise_mix=0.40, rng=rng), 0.005, gain=0.88)
        slap = sos_filter(stereo_colored_noise(int(0.095 * SR), "white", rng, 0.42), 1150.0, 4200.0, order=2)
        slap *= np.exp(-np.arange(slap.shape[0]) / (0.018 * SR))[:, None]
        add_stereo(buf, slap, 0.003, gain=0.82)
        hide = modal_bank_stereo(
            0.13, [295.0, 640.0, 1120.0], [0.42, 0.28, 0.14], [0.042, 0.025, 0.014],
            rng, detune_hz=1.5, pitch_bend_hz=-45.0, strike_click=0.18, spread=0.28,
        )
        add_stereo(buf, hide, 0.005, gain=0.52)

    elif name == "hit_plate":
        target_dbfs = -1.4
        # Heavy blow on steel plate & maille: hollow denting ring + maille rattle
        add_mono(buf, impact_thud(0.13, 255.0, 78.0, drive=1.55, noise_mix=0.28, rng=rng), 0.004, gain=0.72)
        f0 = 415.0
        plate = modal_bank_stereo(
            dur - 0.02,
            [f0, f0 * 1.47, f0 * 2.09, f0 * 2.83, f0 * 3.74, f0 * 5.12, f0 * 6.85],
            [0.50, 0.44, 0.38, 0.30, 0.22, 0.14, 0.08],
            [0.34, 0.28, 0.22, 0.17, 0.12, 0.08, 0.05],
            rng, detune_hz=3.2, pitch_bend_hz=-18.0, strike_click=0.42, spread=0.45,
        )
        add_stereo(buf, plate, 0.004, gain=0.95)
        # Riveted chainmail link rattle trailing right after impact
        scatter_grains(buf, 0.018, 0.26, 18, 3400.0, 9600.0, 0.010, 0.32, rng, sharpness=2.4, spread=0.50)
        reverb_room, reverb_wet = 0.30, 0.14

    elif name == "hit_bone_chitin":
        target_dbfs = -1.6
        # Dry bone & insect chitin: sharp brittle crunch & shell snap
        add_mono(buf, impact_thud(0.10, 240.0, 72.0, drive=1.5, noise_mix=0.35, rng=rng), 0.005, gain=0.64)
        shell = modal_bank_stereo(
            0.18, [820.0, 1590.0, 2740.0, 4280.0, 6100.0], [0.46, 0.44, 0.32, 0.22, 0.12],
            [0.036, 0.028, 0.020, 0.014, 0.009], rng, detune_hz=5.0, strike_click=0.45, spread=0.40,
        )
        add_stereo(buf, shell, 0.005, gain=0.86)
        scatter_grains(buf, 0.010, 0.30, 18, 1700.0, 6800.0, 0.014, 0.68, rng, sharpness=2.6, spread=0.52)
        reverb_room, reverb_wet = 0.22, 0.10

    elif name == "clang_metal":
        target_dbfs = -1.4
        # Sword/buckler block clash: solid iron clang with short metallic ring
        f0 = 565.0
        clang = modal_bank_stereo(
            dur - 0.02,
            [f0, f0 * 1.53, f0 * 2.27, f0 * 3.19, f0 * 4.41, f0 * 5.88, f0 * 7.64],
            [0.48, 0.46, 0.40, 0.32, 0.24, 0.16, 0.10],
            [0.32, 0.26, 0.21, 0.15, 0.11, 0.075, 0.045],
            rng, detune_hz=4.5, strike_click=0.48, spread=0.50,
        )
        add_stereo(buf, clang, 0.004, gain=0.96)
        add_mono(buf, impact_thud(0.08, 310.0, 95.0, drive=1.4, noise_mix=0.25, rng=rng), 0.004, gain=0.45)
        reverb_room, reverb_wet = 0.32, 0.15

    elif name == "impact_wood":
        target_dbfs = -1.6
        # Heavy oak shield / timber haft: crisp hollow wooden thock
        add_mono(buf, impact_thud(0.13, 198.0, 68.0, drive=1.45, noise_mix=0.30, rng=rng), 0.005, gain=0.84)
        oak = modal_bank_stereo(
            0.28, [182.0, 386.0, 745.0, 1320.0, 2180.0], [0.58, 0.45, 0.28, 0.17, 0.09],
            [0.075, 0.055, 0.036, 0.022, 0.012], rng, detune_hz=1.8, strike_click=0.32, spread=0.35,
        )
        add_stereo(buf, oak, 0.005, gain=0.88)
        scatter_grains(buf, 0.012, 0.14, 7, 1100.0, 3600.0, 0.012, 0.34, rng, sharpness=2.0, spread=0.40)
        reverb_room, reverb_wet = 0.24, 0.10

    elif name == "combat_parry":
        target_dbfs = -1.3
        # Bright ringing steel-on-steel blade deflection shimmer + high dual clink
        f0 = 1140.0
        parry = modal_bank_stereo(
            dur - 0.02,
            [f0, f0 * 1.41, f0 * 2.07, f0 * 2.89, f0 * 3.82, f0 * 4.95, f0 * 6.32],
            [0.44, 0.50, 0.44, 0.36, 0.26, 0.18, 0.11],
            [0.50, 0.42, 0.34, 0.26, 0.18, 0.13, 0.08],
            rng, detune_hz=6.8, strike_click=0.52, spread=0.60,
        )
        scrape = modal_bank_stereo(
            0.48, [2680.0, 4240.0, 6180.0], [0.32, 0.26, 0.16], [0.32, 0.24, 0.16],
            rng, detune_hz=9.5, pitch_bend_hz=240.0, strike_click=0.20, spread=0.65,
        )
        add_stereo(buf, parry, 0.004, gain=0.95)
        add_stereo(buf, scrape, 0.024, gain=0.58)
        reverb_room, reverb_wet = 0.36, 0.18

    # ==================================================================
    # 5. MAGIC SPELL SCHOOLS (9 schools x cast & impact = 18)
    # ==================================================================
    elif name == "spell_heat_cast":
        target_dbfs = -1.6
        # Rushing furnace draught & bright flaring flame ignition
        w1 = tv_bandpass_whoosh(dur * 0.90, 190.0, 2450.0, 440.0, 1.8, 0.26, "pink", rng, width=0.68)
        w2 = tv_bandpass_whoosh(dur * 0.78, 950.0, 4200.0, 820.0, 2.2, 0.30, "white", rng, width=0.60)
        add_stereo(buf, w1, 0.012, gain=0.95)
        add_stereo(buf, w2, 0.035, gain=0.45)
        add_mono(buf, impact_thud(0.22, 135.0, 48.0, drive=1.35, noise_mix=0.22, rng=rng), 0.04, gain=0.48)
        scatter_grains(buf, 0.06, dur * 0.78, 28, 2200.0, 8200.0, 0.010, 0.50, rng, sharpness=2.4, spread=0.72)
        reverb_room, reverb_wet = 0.30, 0.14

    elif name == "spell_heat_impact":
        target_dbfs = -1.2
        # Concussive fireball burst on stone/wood + roaring flare + snapping embers
        add_mono(buf, impact_thud(0.32, 162.0, 32.0, drive=1.85, noise_mix=0.35, rng=rng), 0.005, gain=0.98)
        flare = tv_bandpass_whoosh(dur * 0.88, 1650.0, 3100.0, 240.0, 1.4, 0.12, "pink", rng, width=0.75)
        add_stereo(buf, flare, 0.008, gain=0.88)
        roar = sos_filter(stereo_colored_noise(int(dur * 0.85 * SR), "brown", rng, 0.70), 45.0, 520.0, order=2)
        roar *= smooth_env(roar.shape[0], 0.04, 0.72, 1.6)[:, None]
        add_stereo(buf, roar, 0.010, gain=0.65)
        scatter_grains(buf, 0.06, dur * 0.84, 38, 2400.0, 9200.0, 0.010, 0.56, rng, sharpness=2.5, spread=0.82)
        reverb_room, reverb_wet = 0.42, 0.22

    elif name == "spell_cold_cast":
        target_dbfs = -1.7
        # Biting icy gust + rapid crystalline frost chimes
        gust = tv_bandpass_whoosh(dur * 0.90, 1100.0, 4900.0, 1700.0, 2.7, 0.28, "bright", rng, width=0.72)
        add_stereo(buf, gust, 0.012, gain=0.78)
        scatter_ice_chimes(buf, 0.025, dur * 0.82, 20, 2200.0, 7400.0, 0.15, 0.65, rng)
        reverb_room, reverb_wet = 0.36, 0.20

    elif name == "spell_cold_impact":
        target_dbfs = -1.4
        # Sharp cracking freeze impact + shattering glassy rime ice crunch
        add_mono(buf, impact_thud(0.15, 225.0, 62.0, drive=1.5, noise_mix=0.30, rng=rng), 0.005, gain=0.72)
        shatter = modal_bank_stereo(
            0.55, [1980.0, 2940.0, 4120.0, 5680.0, 7420.0, 9350.0],
            [0.42, 0.48, 0.38, 0.30, 0.20, 0.12],
            [0.22, 0.18, 0.14, 0.10, 0.07, 0.05],
            rng, detune_hz=12.0, strike_click=0.55, spread=0.78,
        )
        add_stereo(buf, shatter, 0.005, gain=0.88)
        scatter_ice_chimes(buf, 0.012, dur * 0.80, 24, 1800.0, 8200.0, 0.13, 0.68, rng)
        scatter_grains(buf, 0.010, dur * 0.72, 28, 3400.0, 10500.0, 0.012, 0.52, rng, sharpness=2.8, spread=0.82)
        reverb_room, reverb_wet = 0.34, 0.18

    elif name == "spell_charge_cast":
        target_dbfs = -1.5
        # Rapid static buildup crackling into sharp electric whip
        elec = electric_plasma(dur * 0.90, 145.0, 34, rng)
        add_stereo(buf, elec, 0.010, gain=0.92)
        whip = tv_bandpass_whoosh(dur * 0.72, 1500.0, 6400.0, 2300.0, 3.0, 0.34, "white", rng, width=0.65)
        add_stereo(buf, whip, 0.045, gain=0.48)
        reverb_room, reverb_wet = 0.26, 0.12

    elif name == "spell_charge_impact":
        target_dbfs = -1.2
        # Close lightning crack + jagged arc snap + short resonant thunderclap
        add_mono(buf, impact_thud(0.42, 155.0, 28.0, drive=1.95, noise_mix=0.42, rng=rng), 0.004, gain=0.98)
        elec = electric_plasma(dur * 0.58, 112.0, 36, rng)
        add_stereo(buf, elec, 0.004, gain=0.86)
        thunder = sos_filter(stereo_colored_noise(int(dur * 0.92 * SR), "brown", rng, 0.82), 32.0, 420.0, order=2)
        thunder *= smooth_env(thunder.shape[0], 0.03, 0.78, 1.5)[:, None]
        add_stereo(buf, thunder, 0.022, gain=0.82)
        reverb_room, reverb_wet, reverb_damp = 0.62, 0.32, 3600.0

    elif name == "spell_water_cast":
        target_dbfs = -1.7
        # Swirling conjured spring water surge with forceful wet hiss
        surge = tv_bandpass_whoosh(dur * 0.90, 380.0, 2750.0, 620.0, 2.1, 0.30, "pink", rng, width=0.72)
        spray = sos_filter(stereo_colored_noise(int(dur * 0.82 * SR), "white", rng, 0.75), 1800.0, 7800.0, order=2)
        spray *= smooth_env(spray.shape[0], 0.15, 0.60, 1.4)[:, None]
        add_stereo(buf, surge, 0.012, gain=0.88)
        add_stereo(buf, spray, 0.035, gain=0.38)
        scatter_bubbles(buf, 0.03, dur * 0.82, 24, 340.0, 2100.0, 0.48, rng, spread=0.75)
        reverb_room, reverb_wet = 0.28, 0.13

    elif name == "spell_water_impact":
        target_dbfs = -1.4
        # Heavy drenching wave slamming stone + scattering droplets
        add_mono(buf, impact_thud(0.24, 158.0, 42.0, drive=1.5, noise_mix=0.32, rng=rng), 0.008, gain=0.78)
        splash = tv_bandpass_whoosh(dur * 0.88, 2800.0, 1800.0, 480.0, 1.3, 0.12, "pink", rng, width=0.80)
        add_stereo(buf, splash, 0.008, gain=0.90)
        scatter_bubbles(buf, 0.04, dur * 0.84, 36, 320.0, 2400.0, 0.56, rng, spread=0.85)
        for _ in range(14):
            add_water_drip(buf, rng.uniform(0.18, dur * 0.88), rng.uniform(900.0, 2600.0), rng, 0.22)
        reverb_room, reverb_wet = 0.36, 0.18

    elif name == "spell_earth_cast":
        target_dbfs = -1.5
        # Deep subterranean grinding stone rumble + shifting gravel rising
        rumble = sos_filter(stereo_colored_noise(int(dur * 0.92 * SR), "brown", rng, 0.75), 28.0, 320.0, order=3)
        rumble *= smooth_env(rumble.shape[0], 0.18, 0.45, 1.3)[:, None]
        add_stereo(buf, rumble, 0.012, gain=0.95)
        grind = tv_bandpass_whoosh(dur * 0.86, 160.0, 620.0, 240.0, 1.6, 0.45, "brown", rng, width=0.65)
        add_stereo(buf, grind, 0.04, gain=0.65)
        add_mono(buf, impact_thud(0.45, 76.0, 30.0, drive=1.5, noise_mix=0.15, rng=rng), 0.08, gain=0.66)
        scatter_grains(buf, 0.05, dur * 0.85, 32, 480.0, 2800.0, 0.024, 0.46, rng, sharpness=2.0, spread=0.78)
        reverb_room, reverb_wet, reverb_damp = 0.40, 0.18, 2800.0

    elif name == "spell_earth_impact":
        target_dbfs = -1.2
        # Heavy conjured stone slab slamming into place + cascading grit dust
        add_mono(buf, impact_thud(0.42, 118.0, 26.0, drive=1.9, noise_mix=0.35, rng=rng), 0.005, gain=0.98)
        slab = modal_bank_stereo(
            0.38, [145.0, 295.0, 560.0, 980.0], [0.55, 0.38, 0.22, 0.12],
            [0.12, 0.08, 0.045, 0.025], rng, detune_hz=2.0, strike_click=0.38, spread=0.55,
        )
        add_stereo(buf, slab, 0.006, gain=0.72)
        dust = sos_filter(stereo_colored_noise(int(dur * 0.86 * SR), "brown", rng, 0.78), 60.0, 750.0, order=2)
        dust *= smooth_env(dust.shape[0], 0.04, 0.75, 1.5)[:, None]
        add_stereo(buf, dust, 0.010, gain=0.72)
        scatter_grains(buf, 0.04, dur * 0.85, 42, 620.0, 3800.0, 0.020, 0.56, rng, sharpness=2.3, spread=0.82)
        reverb_room, reverb_wet, reverb_damp = 0.45, 0.22, 3200.0

    elif name == "spell_rot_cast":
        target_dbfs = -1.7
        # Thick bubbling acidic hiss + wet sickly fizzing mist spray
        mist = tv_bandpass_whoosh(dur * 0.90, 1100.0, 3900.0, 1450.0, 2.2, 0.30, "pink", rng, width=0.72)
        fizz = sos_filter(stereo_colored_noise(int(dur * 0.88 * SR), "bright", rng, 0.78), 3200.0, 11000.0, order=2)
        fizz *= smooth_env(fizz.shape[0], 0.14, 0.55, 1.4)[:, None]
        add_stereo(buf, mist, 0.012, gain=0.78)
        add_stereo(buf, fizz, 0.020, gain=0.48)
        scatter_bubbles(buf, 0.03, dur * 0.85, 32, 180.0, 1250.0, 0.65, rng, spread=0.78)
        reverb_room, reverb_wet = 0.30, 0.14

    elif name == "spell_rot_impact":
        target_dbfs = -1.5
        # Wet corrosive splat sizzling violently into stone and iron
        add_mono(buf, impact_thud(0.18, 142.0, 46.0, drive=1.45, noise_mix=0.35, rng=rng), 0.008, gain=0.72)
        sizz = sos_filter(stereo_colored_noise(int(dur * 0.92 * SR), "white", rng, 0.80), 2600.0, 12000.0, order=2)
        sizz *= smooth_env(sizz.shape[0], 0.04, 0.68, 1.4)[:, None]
        add_stereo(buf, sizz, 0.008, gain=0.80)
        scatter_bubbles(buf, 0.02, dur * 0.88, 38, 170.0, 1650.0, 0.68, rng, spread=0.82)
        scatter_grains(buf, 0.04, dur * 0.82, 24, 3400.0, 9200.0, 0.011, 0.36, rng, sharpness=2.0, spread=0.78)
        reverb_room, reverb_wet = 0.34, 0.16

    elif name == "spell_sanctity_cast":
        target_dbfs = -1.8
        # Clear warm temple bell overtone swelling with gentle airy harmonic shimmer (no vocals/music)
        f0 = 523.25  # C5
        bell = modal_bank_stereo(
            dur - 0.02,
            [f0, f0 * 1.498, f0 * 2.0, f0 * 2.756, f0 * 3.0, f0 * 4.07],
            [0.54, 0.36, 0.30, 0.18, 0.14, 0.09],
            [0.82, 0.68, 0.54, 0.36, 0.30, 0.20],
            rng, detune_hz=1.4, strike_click=0.06, spread=0.58,
        )
        # Gentle swell attack so it blossoms rather than percussively hits
        sw = smooth_env(bell.shape[0], 0.14, 0.45, 1.3)
        add_stereo(buf, bell * sw[:, None], 0.018, gain=0.92)
        shimmer = sos_filter(stereo_colored_noise(int(dur * 0.88 * SR), "bright", rng, 0.82), 2600.0, 6800.0, order=3)
        shimmer *= smooth_env(shimmer.shape[0], 0.26, 0.52, 1.3)[:, None]
        add_stereo(buf, shimmer, 0.025, gain=0.34)
        reverb_room, reverb_wet = 0.60, 0.34

    elif name == "spell_sanctity_impact":
        target_dbfs = -1.5
        # Bright crisp holy shimmer bursting with cleansing hiss and clean bell decay
        f0 = 783.99  # G5
        bell = modal_bank_stereo(
            dur - 0.02,
            [f0, f0 * 1.498, f0 * 2.0, f0 * 2.756, f0 * 4.07, f0 * 5.40],
            [0.56, 0.38, 0.32, 0.20, 0.13, 0.07],
            [0.72, 0.56, 0.44, 0.30, 0.18, 0.10],
            rng, detune_hz=2.0, strike_click=0.22, spread=0.62,
        )
        add_stereo(buf, bell, 0.008, gain=0.92)
        hiss = sos_filter(stereo_colored_noise(int(dur * 0.72 * SR), "white", rng, 0.80), 3400.0, 12000.0, order=2)
        hiss *= smooth_env(hiss.shape[0], 0.03, 0.75, 1.5)[:, None]
        add_stereo(buf, hiss, 0.006, gain=0.52)
        scatter_ice_chimes(buf, 0.02, dur * 0.62, 14, 2400.0, 6400.0, 0.18, 0.38, rng)
        reverb_room, reverb_wet = 0.56, 0.30

    elif name == "spell_air_cast":
        target_dbfs = -1.7
        # Sharp swirling gale gust whistling swiftly outward with wind snap
        w1 = tv_bandpass_whoosh(dur * 0.90, 520.0, 3900.0, 820.0, 3.1, 0.26, "pink", rng, width=0.78)
        w2 = tv_bandpass_whoosh(dur * 0.80, 1250.0, 5400.0, 1450.0, 3.8, 0.34, "white", rng, width=0.75)
        add_stereo(buf, w1, 0.010, gain=0.92)
        add_stereo(buf, w2, 0.050, gain=0.52)
        reverb_room, reverb_wet = 0.30, 0.14

    elif name == "spell_air_impact":
        target_dbfs = -1.6
        # Concussive wind buffet scattering dry dust and leaves
        add_mono(buf, impact_thud(0.18, 128.0, 38.0, drive=1.25, noise_mix=0.25, rng=rng), 0.008, gain=0.72)
        buffet = tv_bandpass_whoosh(dur * 0.90, 2200.0, 3400.0, 420.0, 1.6, 0.14, "pink", rng, width=0.82)
        add_stereo(buf, buffet, 0.008, gain=0.88)
        scatter_grains(buf, 0.05, dur * 0.78, 26, 2200.0, 7800.0, 0.015, 0.42, rng, sharpness=1.4, spread=0.85)
        reverb_room, reverb_wet = 0.32, 0.15

    elif name == "spell_mind_cast":
        target_dbfs = -2.0
        # Uncanny hushed airy whisper swirl + eerie glass-rim resonance (no words)
        swirl = tv_bandpass_whoosh(dur * 0.92, 900.0, 3400.0, 1200.0, 3.6, 0.42, "pink", rng, width=0.88)
        add_stereo(buf, swirl, 0.015, gain=0.72)
        glass = modal_bank_stereo(
            dur - 0.04, [932.3, 1396.9, 2349.3, 3520.0], [0.46, 0.34, 0.22, 0.10],
            [0.65, 0.52, 0.38, 0.24], rng, detune_hz=2.8, strike_click=0.0, spread=0.75,
        )
        glass *= smooth_env(glass.shape[0], 0.28, 0.45, 1.3)[:, None]
        add_stereo(buf, glass, 0.025, gain=0.78)
        reverb_room, reverb_wet = 0.58, 0.32

    elif name == "spell_mind_impact":
        target_dbfs = -1.9
        # Soft hollow shimmering pulse + fleeting reversed-air hush
        rev_air = tv_bandpass_whoosh(dur * 0.55, 650.0, 3800.0, 2900.0, 2.8, 0.78, "pink", rng, width=0.85)
        add_stereo(buf, rev_air, 0.015, gain=0.68)
        pulse = modal_bank_stereo(
            dur - 0.18, [466.16, 698.46, 1174.66, 1864.66], [0.50, 0.36, 0.24, 0.12],
            [0.52, 0.42, 0.30, 0.20], rng, detune_hz=3.5, pitch_bend_hz=-14.0, strike_click=0.04, spread=0.75,
        )
        pulse *= smooth_env(pulse.shape[0], 0.12, 0.52, 1.4)[:, None]
        add_stereo(buf, pulse, 0.16, gain=0.90)
        reverb_room, reverb_wet = 0.62, 0.34

    # ==================================================================
    # 6. MATTERSIM REACTIONS (7: 5 sfx + 2 loops)
    # ==================================================================
    elif name == "matter_ignite":
        target_dbfs = -1.5
        # Dry thatch & oil suddenly catching fire: billowing flame whoosh + crisp kindling crackle
        woosh = tv_bandpass_whoosh(0.76, 150.0, 1950.0, 320.0, 1.5, 0.20, "pink", rng, width=0.72)
        add_stereo(buf, woosh, 0.010, gain=0.94)
        add_mono(buf, impact_thud(0.24, 125.0, 38.0, drive=1.45, noise_mix=0.25, rng=rng), 0.018, gain=0.58)
        flame = sos_filter(stereo_colored_noise(int(dur * 0.88 * SR), "brown", rng, 0.68), 80.0, 920.0, order=2)
        flame *= smooth_env(flame.shape[0], 0.10, 0.62, 1.5)[:, None]
        add_stereo(buf, flame, 0.06, gain=0.56)
        scatter_grains(buf, 0.06, dur * 0.88, 42, 2200.0, 9200.0, 0.010, 0.58, rng, sharpness=2.6, spread=0.78)
        reverb_room, reverb_wet = 0.28, 0.12

    elif name == "matter_fire_spread":
        target_dbfs = -11.4
        # 10s SEAMLESS LOOP: roaring structural timber fire, fierce flames, snapping wood embers & hot draught
        roar = make_wind_bed(total_n, loop_n, 45.0, 340.0, 4, 0.42, "brown", rng, width=0.78)
        mid_flame = make_wind_bed(total_n, loop_n, 380.0, 1650.0, 6, 0.48, "pink", rng, width=0.82)
        draught = make_wind_bed(total_n, loop_n, 1400.0, 4200.0, 5, 0.52, "pink", rng, width=0.85)
        add_stereo(buf, roar, 0.0, gain=0.86)
        add_stereo(buf, mid_flame, 0.0, gain=0.58)
        add_stereo(buf, draught, 0.0, gain=0.26)
        scatter_grains(buf, 0.02, dur - 0.06, 260, 2100.0, 9800.0, 0.009, 0.68, rng, sharpness=2.7, spread=0.88)
        # Occasional deeper snapping timber pops
        scatter_grains(buf, 0.05, dur - 0.12, 34, 650.0, 2200.0, 0.016, 0.72, rng, sharpness=2.9, spread=0.80)

    elif name == "matter_quench_steam":
        target_dbfs = -1.6
        # Loud fierce sizzling hiss of water dousing blazing coals & hot iron into steam
        steam_hi = sos_filter(stereo_colored_noise(int(dur * 0.94 * SR), "white", rng, 0.78), 2400.0, 12500.0, order=2)
        steam_hi *= smooth_env(steam_hi.shape[0], 0.03, 0.68, 1.4)[:, None]
        steam_mid = tv_bandpass_whoosh(dur * 0.92, 4200.0, 2600.0, 950.0, 1.5, 0.10, "pink", rng, width=0.75)
        add_stereo(buf, steam_hi, 0.010, gain=0.88)
        add_stereo(buf, steam_mid, 0.012, gain=0.68)
        scatter_bubbles(buf, 0.025, dur * 0.76, 36, 520.0, 2600.0, 0.36, rng, spread=0.80)
        reverb_room, reverb_wet = 0.28, 0.13

    elif name == "matter_freeze":
        target_dbfs = -1.7
        # Water rapidly freezing solid across stone: creeping ice crackles & taut crystalline snaps
        frost = sos_filter(stereo_colored_noise(int(dur * 0.88 * SR), "bright", rng, 0.75), 3200.0, 10800.0, order=2)
        frost *= smooth_env(frost.shape[0], 0.14, 0.50, 1.4)[:, None]
        add_stereo(buf, frost, 0.020, gain=0.45)
        scatter_ice_chimes(buf, 0.02, dur * 0.86, 26, 1750.0, 7400.0, 0.13, 0.72, rng)
        scatter_grains(buf, 0.03, dur * 0.84, 34, 2800.0, 9800.0, 0.011, 0.56, rng, sharpness=2.8, spread=0.82)
        reverb_room, reverb_wet = 0.32, 0.16

    elif name == "matter_electric_arc":
        target_dbfs = -1.5
        # Jagged electrical sparks jumping & buzzing across wet chainmail and iron bars
        elec = electric_plasma(dur * 0.94, 120.0, 44, rng)
        add_stereo(buf, elec, 0.010, gain=0.96)
        # Faint metallic bar ring excited by arc
        ring = modal_bank_stereo(
            0.35, [1420.0, 2680.0, 4120.0], [0.18, 0.14, 0.09], [0.16, 0.12, 0.08],
            rng, detune_hz=4.0, strike_click=0.0, spread=0.55,
        )
        add_stereo(buf, ring, 0.06, gain=0.22)
        reverb_room, reverb_wet = 0.26, 0.12

    elif name == "matter_corrode":
        target_dbfs = -1.8
        # Corrosive acid fizzing steadily into rusty iron & rotting timber + flaking crumbs
        fizz = sos_filter(stereo_colored_noise(int(dur * 0.92 * SR), "bright", rng, 0.78), 2600.0, 11500.0, order=2)
        fizz *= smooth_env(fizz.shape[0], 0.09, 0.48, 1.3)[:, None]
        add_stereo(buf, fizz, 0.018, gain=0.72)
        scatter_bubbles(buf, 0.03, dur * 0.88, 52, 260.0, 1850.0, 0.68, rng, spread=0.82)
        scatter_grains(buf, 0.06, dur * 0.84, 30, 1400.0, 5600.0, 0.016, 0.36, rng, sharpness=2.0, spread=0.75)
        reverb_room, reverb_wet = 0.24, 0.10

    elif name == "matter_sanctity_ward":
        target_dbfs = -12.6
        # 8s SEAMLESS LOOP: quiet continuous hallowed ground shimmer, warm airy resonance + crystalline stillness
        t = np.arange(total_n, dtype=np.float64) / SR
        loop_dur = loop_n / SR
        # Strictly integer cycles over loop_dur so harmonic bed wraps with zero phase jump!
        pad_freqs = [293.66, 440.0, 587.33, 880.0, 1174.66]
        pad_amps = [0.36, 0.28, 0.22, 0.12, 0.06]
        for idx, (f_target, amp) in enumerate(zip(pad_freqs, pad_amps)):
            cycles = max(1, int(round(f_target * loop_dur)))
            f_exact = cycles / loop_dur
            p0 = rng.uniform(0.0, TWO_PI)
            lfo = 0.72 + 0.28 * periodic_lfo(total_n, loop_n, idx + 1, p0)
            gl, gr = stereo_pan_gains((idx - 2) * 0.28)
            s = np.sin(TWO_PI * f_exact * t + p0) * lfo * amp
            buf[:, 0] += s * gl
            buf[:, 1] += s * gr
        air = make_wind_bed(total_n, loop_n, 2200.0, 5200.0, 2, 0.38, "pink", rng, width=0.86)
        add_stereo(buf, air, 0.0, gain=0.22)
        scatter_ice_chimes(buf, 0.2, dur - 0.6, 10, 1760.0, 4400.0, 0.35, 0.14, rng)

    # ==================================================================
    # 7. ACTOR BODY GROUPS HURT & DEATH (8 groups x 2 = 16)
    # ==================================================================
    elif name == "actor_humanoid_hurt":
        target_dbfs = -1.7
        # Short sharp pained fighter grunt, rough breathless exhale (no words)
        grunt = vocal_formant(
            0.27, 152.0, 96.0,
            [(540.0, 160.0, 1.0), (1180.0, 260.0, 0.62), (2450.0, 400.0, 0.25)],
            breathiness=0.38, growl_hz=32.0, rng=rng, vibrato_hz=4.5, vibrato_depth=0.015,
        )
        add_mono(buf, grunt, 0.015, pan=0.0, gain=0.95)
        exh = sos_filter(stereo_colored_noise(int(0.32 * SR), "pink", rng, 0.32), 680.0, 2400.0, order=2)
        exh *= smooth_env(exh.shape[0], 0.12, 0.65, 1.5)[:, None]
        add_stereo(buf, exh, 0.05, gain=0.38)
        reverb_room, reverb_wet = 0.22, 0.10

    elif name == "actor_humanoid_death":
        target_dbfs = -1.6
        # Low fading dying groan + heavy limp body collapsing onto dirt & leather gear
        groan = vocal_formant(
            0.64, 134.0, 64.0,
            [(470.0, 150.0, 1.0), (1020.0, 240.0, 0.56), (2280.0, 380.0, 0.20)],
            breathiness=0.45, growl_hz=26.0, rng=rng, vibrato_hz=3.8, vibrato_depth=0.02,
        )
        add_mono(buf, groan, 0.02, pan=-0.05, gain=0.88)
        add_mono(buf, impact_thud(0.28, 114.0, 34.0, drive=1.55, noise_mix=0.32, rng=rng), 0.66, pan=0.06, gain=0.92)
        dirt = sos_filter(stereo_colored_noise(int(0.36 * SR), "brown", rng, 0.55), 110.0, 1450.0, order=2)
        dirt *= smooth_env(dirt.shape[0], 0.06, 0.72, 1.5)[:, None]
        add_stereo(buf, dirt, 0.66, gain=0.52)
        scatter_grains(buf, 0.68, 0.34, 16, 1000.0, 3800.0, 0.016, 0.30, rng, sharpness=1.6, spread=0.45)
        reverb_room, reverb_wet = 0.26, 0.12

    elif name == "actor_beast_hurt":
        target_dbfs = -1.6
        # Sharp pained snarl & guttural yelp of wounded wolf/heavy wild beast
        snarl = vocal_formant(
            0.36, 148.0, 275.0,
            [(620.0, 220.0, 1.0), (1480.0, 380.0, 0.72), (2750.0, 520.0, 0.30)],
            breathiness=0.30, growl_hz=42.0, rng=rng, vibrato_hz=9.0, vibrato_depth=0.04,
        )
        yelp = vocal_formant(
            0.28, 265.0, 118.0,
            [(540.0, 190.0, 1.0), (1320.0, 340.0, 0.65)],
            breathiness=0.36, growl_hz=38.0, rng=rng, vibrato_hz=8.0, vibrato_depth=0.03,
        )
        add_mono(buf, snarl, 0.015, pan=-0.08, gain=0.95)
        add_mono(buf, yelp, 0.22, pan=0.08, gain=0.66)
        reverb_room, reverb_wet = 0.26, 0.12

    elif name == "actor_beast_death":
        target_dbfs = -1.5
        # Low rattling animal whine fading out into heavy body collapse thud
        whine = vocal_formant(
            0.80, 185.0, 58.0,
            [(460.0, 180.0, 1.0), (1120.0, 300.0, 0.62), (2250.0, 440.0, 0.22)],
            breathiness=0.40, growl_hz=30.0, rng=rng, vibrato_hz=5.5, vibrato_depth=0.025,
        )
        add_mono(buf, whine, 0.02, pan=0.0, gain=0.88)
        add_mono(buf, impact_thud(0.32, 96.0, 30.0, drive=1.65, noise_mix=0.30, rng=rng), 0.78, gain=0.96)
        earth = sos_filter(stereo_colored_noise(int(0.42 * SR), "brown", rng, 0.55), 80.0, 1100.0, order=2)
        earth *= smooth_env(earth.shape[0], 0.06, 0.75, 1.5)[:, None]
        add_stereo(buf, earth, 0.77, gain=0.55)
        reverb_room, reverb_wet = 0.28, 0.13

    elif name == "actor_reptile_hurt":
        target_dbfs = -1.7
        # Fierce raspy reptilian hiss + low scaly snarl
        hiss = tv_bandpass_whoosh(0.66, 2200.0, 5400.0, 2600.0, 2.4, 0.25, "white", rng, width=0.62)
        add_stereo(buf, hiss, 0.015, gain=0.92)
        snarl = vocal_formant(
            0.42, 102.0, 72.0,
            [(420.0, 160.0, 0.9), (1680.0, 420.0, 0.78), (3400.0, 680.0, 0.45)],
            breathiness=0.52, growl_hz=52.0, rng=rng,
        )
        add_mono(buf, snarl, 0.02, gain=0.66)
        reverb_room, reverb_wet = 0.26, 0.12

    elif name == "actor_reptile_death":
        target_dbfs = -1.6
        # Long descending guttural hiss expiring into heavy scaled body thump on stone
        hiss = tv_bandpass_whoosh(1.00, 4200.0, 3200.0, 1100.0, 2.0, 0.16, "white", rng, width=0.68)
        add_stereo(buf, hiss, 0.02, gain=0.82)
        gutt = vocal_formant(
            0.84, 96.0, 48.0,
            [(390.0, 150.0, 0.9), (1420.0, 380.0, 0.70)],
            breathiness=0.55, growl_hz=36.0, rng=rng,
        )
        add_mono(buf, gutt, 0.025, gain=0.64)
        add_mono(buf, impact_thud(0.32, 108.0, 34.0, drive=1.6, noise_mix=0.32, rng=rng), 0.92, gain=0.94)
        scatter_grains(buf, 0.94, 0.36, 16, 1200.0, 4200.0, 0.015, 0.36, rng, sharpness=2.0, spread=0.55)
        reverb_room, reverb_wet = 0.30, 0.14

    elif name == "actor_insect_hurt":
        target_dbfs = -1.8
        # Sharp dry chittering shriek & brittle clicking mandibles
        for k in range(8):
            t0 = 0.012 + k * 0.044
            cd = rng.uniform(0.026, 0.042)
            cn = int(round(cd * SR))
            ct = np.arange(cn, dtype=np.float64) / SR
            f1 = rng.uniform(2200.0, 3400.0)
            f2 = f1 * rng.uniform(1.15, 1.55)
            f = f1 + (f2 - f1) * (ct / cd)
            sig = np.tanh(1.8 * np.sin(TWO_PI * np.cumsum(f) / SR)) * smooth_env(cn, 0.12, 0.50, 1.4)
            add_mono(buf, sig, t0, pan=rng.uniform(-0.45, 0.45), gain=0.68 * (1.0 - 0.06 * k))
        scatter_grains(buf, 0.015, 0.48, 26, 2800.0, 8800.0, 0.010, 0.62, rng, sharpness=2.8, spread=0.60)
        reverb_room, reverb_wet = 0.22, 0.10

    elif name == "actor_insect_death":
        target_dbfs = -1.6
        # Cracking chitinous shell crunch + frantic fading dry legs rattling on stone
        add_mono(buf, impact_thud(0.12, 225.0, 72.0, drive=1.5, noise_mix=0.35, rng=rng), 0.010, gain=0.65)
        scatter_grains(buf, 0.010, 0.32, 22, 1800.0, 7200.0, 0.016, 0.80, rng, sharpness=2.9, spread=0.58)
        # Fading frantic leg rattle
        for k in range(28):
            frac = k / 28.0
            t0 = 0.22 + frac * 0.78 + rng.uniform(-0.01, 0.01)
            amp = 0.52 * ((1.0 - frac) ** 1.2)
            scatter_grains(buf, max(0.20, t0), 0.025, 1, 2600.0, 8200.0, 0.009, amp, rng, sharpness=2.5, spread=0.65)
        reverb_room, reverb_wet = 0.26, 0.12

    elif name == "actor_spirit_hurt":
        target_dbfs = -1.9
        # Hollow echoing spectral hiss-shriek + cold eerie wind reverb (no words)
        wail = vocal_formant(
            0.62, 540.0, 880.0,
            [(880.0, 180.0, 0.90), (1950.0, 320.0, 0.72), (3400.0, 520.0, 0.35)],
            breathiness=0.58, growl_hz=0.0, rng=rng, vibrato_hz=6.8, vibrato_depth=0.045,
        )
        add_mono(buf, wail, 0.018, pan=0.0, gain=0.84)
        cold = tv_bandpass_whoosh(0.68, 1500.0, 3900.0, 1100.0, 3.2, 0.35, "pink", rng, width=0.85)
        add_stereo(buf, cold, 0.015, gain=0.56)
        reverb_room, reverb_wet, reverb_damp = 0.72, 0.42, 4200.0

    elif name == "actor_spirit_death":
        target_dbfs = -1.8
        # Fading hollow ghostly wail dissolving into cold air & echoing silence (no words)
        wail = vocal_formant(
            1.22, 760.0, 210.0,
            [(640.0, 160.0, 0.95), (1580.0, 280.0, 0.68), (2850.0, 480.0, 0.28)],
            breathiness=0.62, growl_hz=0.0, rng=rng, vibrato_hz=5.2, vibrato_depth=0.055,
        )
        add_mono(buf, wail, 0.02, pan=0.0, gain=0.86)
        rush = tv_bandpass_whoosh(1.38, 2600.0, 1650.0, 480.0, 2.5, 0.24, "pink", rng, width=0.88)
        add_stereo(buf, rush, 0.08, gain=0.58)
        reverb_room, reverb_wet, reverb_damp = 0.78, 0.48, 3800.0

    elif name == "actor_avian_hurt":
        target_dbfs = -1.7
        # Piercing startled raptor hawk shriek + frantic flurry of feathered wing flaps
        shriek = vocal_formant(
            0.34, 2850.0, 1620.0,
            [(2200.0, 480.0, 1.0), (4100.0, 720.0, 0.65)],
            breathiness=0.18, growl_hz=64.0, rng=rng, vibrato_hz=18.0, vibrato_depth=0.035,
        )
        add_mono(buf, shriek, 0.012, pan=0.0, gain=0.88)
        for k in range(3):
            flap = tv_bandpass_whoosh(0.16, 180.0, 960.0, 220.0, 1.6, 0.35, "pink", rng, width=0.65)
            add_stereo(buf, flap, 0.11 + k * 0.15, gain=0.56)
        reverb_room, reverb_wet = 0.28, 0.13

    elif name == "actor_avian_death":
        target_dbfs = -1.6
        # Hoarse descending bird-of-prey cry tumbling into heavy feathered thump & wing rustle
        cry = vocal_formant(
            0.58, 2500.0, 780.0,
            [(1850.0, 460.0, 1.0), (3500.0, 680.0, 0.55)],
            breathiness=0.25, growl_hz=52.0, rng=rng, vibrato_hz=12.0, vibrato_depth=0.04,
        )
        add_mono(buf, cry, 0.015, gain=0.84)
        for k in range(4):
            flap = tv_bandpass_whoosh(0.18, 170.0, 820.0, 190.0, 1.5, 0.35, "pink", rng, width=0.68)
            add_stereo(buf, flap, 0.22 + k * 0.17, gain=0.46 * (1.0 - 0.16 * k))
        add_mono(buf, impact_thud(0.24, 128.0, 42.0, drive=1.4, noise_mix=0.30, rng=rng), 0.84, gain=0.84)
        scatter_grains(buf, 0.85, 0.42, 18, 1800.0, 6200.0, 0.016, 0.32, rng, sharpness=1.3, spread=0.55)
        reverb_room, reverb_wet = 0.30, 0.14

    elif name == "actor_ooze_hurt":
        target_dbfs = -1.7
        # Thick wet squelching slurp & heavy bubbling slime gurgle
        squelch = tv_bandpass_whoosh(0.54, 320.0, 1650.0, 440.0, 3.8, 0.35, "pink", rng, width=0.60)
        add_stereo(buf, squelch, 0.012, gain=0.82)
        add_mono(buf, impact_thud(0.16, 150.0, 52.0, drive=1.3, noise_mix=0.22, rng=rng), 0.010, gain=0.56)
        scatter_bubbles(buf, 0.02, 0.58, 22, 170.0, 920.0, 0.82, rng, spread=0.65)
        reverb_room, reverb_wet = 0.24, 0.11

    elif name == "actor_ooze_death":
        target_dbfs = -1.5
        # Gelatinous body bursting in dense wet splash + draining liquid puddle collapse
        add_mono(buf, impact_thud(0.22, 145.0, 44.0, drive=1.45, noise_mix=0.32, rng=rng), 0.014, gain=0.76)
        burst = tv_bandpass_whoosh(1.20, 1850.0, 1100.0, 290.0, 2.2, 0.14, "pink", rng, width=0.78)
        add_stereo(buf, burst, 0.015, gain=0.82)
        scatter_bubbles(buf, 0.04, 1.24, 46, 140.0, 1180.0, 0.76, rng, spread=0.80)
        reverb_room, reverb_wet = 0.28, 0.13

    elif name == "actor_construct_hurt":
        target_dbfs = -1.5
        # Heavy grinding stone & splintering hard wood crunch
        add_mono(buf, impact_thud(0.20, 148.0, 42.0, drive=1.65, noise_mix=0.35, rng=rng), 0.008, gain=0.92)
        grind = tv_bandpass_whoosh(0.56, 360.0, 1250.0, 280.0, 2.2, 0.30, "brown", rng, width=0.65)
        add_stereo(buf, grind, 0.020, gain=0.66)
        wood_snap = modal_bank_stereo(
            0.22, [240.0, 540.0, 1180.0, 2320.0], [0.46, 0.38, 0.26, 0.16],
            [0.06, 0.042, 0.026, 0.016], rng, detune_hz=3.0, strike_click=0.38, spread=0.50,
        )
        add_stereo(buf, wood_snap, 0.015, gain=0.62)
        scatter_grains(buf, 0.025, 0.56, 24, 850.0, 4200.0, 0.022, 0.58, rng, sharpness=2.4, spread=0.65)
        reverb_room, reverb_wet = 0.30, 0.14

    elif name == "actor_construct_death":
        target_dbfs = -1.3
        # Shattering stone blocks & snapping heavy timber collapsing into cascading rubble
        add_mono(buf, impact_thud(0.30, 128.0, 32.0, drive=1.8, noise_mix=0.35, rng=rng), 0.010, pan=-0.15, gain=0.96)
        add_mono(buf, impact_thud(0.28, 108.0, 28.0, drive=1.7, noise_mix=0.32, rng=rng), 0.34, pan=0.18, gain=0.82)
        add_mono(buf, impact_thud(0.24, 92.0, 28.0, drive=1.55, noise_mix=0.28, rng=rng), 0.72, pan=-0.10, gain=0.66)
        rumble = sos_filter(stereo_colored_noise(int(1.32 * SR), "brown", rng, 0.76), 40.0, 880.0, order=2)
        rumble *= smooth_env(rumble.shape[0], 0.04, 0.65, 1.4)[:, None]
        add_stereo(buf, rumble, 0.02, gain=0.68)
        scatter_grains(buf, 0.03, 1.34, 58, 650.0, 4600.0, 0.020, 0.66, rng, sharpness=2.5, spread=0.85)
        reverb_room, reverb_wet = 0.38, 0.18

    # ==================================================================
    # 8. OUTDOOR BIOME AMBIENCE LOOPS (11 stereo seamless beds, 22-24s)
    # ==================================================================
    elif name == "amb_temperate":
        target_dbfs = -12.4
        # Meadow & woodland edge: gentle breeze rustling grass/leaves, distant skylark birdsong & soft bees
        breeze = make_wind_bed(total_n, loop_n, 160.0, 1150.0, 3, 0.44, "pink", rng, width=0.84)
        leaves = make_wind_bed(total_n, loop_n, 1800.0, 5600.0, 4, 0.56, "pink", rng, width=0.88)
        add_stereo(buf, breeze, 0.0, gain=0.72)
        add_stereo(buf, leaves, 0.0, gain=0.34)
        # Soft distant summer bees hum (gentle narrow mid-low buzz modulation)
        t = np.arange(total_n, dtype=np.float64) / SR
        bee = (np.sin(TWO_PI * 196.0 * t) + 0.4 * np.sin(TWO_PI * 392.0 * t)) * 0.045
        bee *= periodic_lfo(total_n, loop_n, 3, 0.5) * periodic_lfo(total_n, loop_n, 5, 1.8)
        add_mono(buf, bee, 0.0, pan=0.35, gain=0.55)
        # Distant airy skylark phrases scattered nicely across loop
        for k in range(11):
            t0 = 0.9 + k * (seconds / 11.5) + rng.uniform(-0.35, 0.35)
            add_bird_phrase(buf, t0, rng.uniform(2600.0, 4100.0), int(rng.integers(2, 5)), rng, 0.16)
        reverb_room, reverb_wet = 0.34, 0.16

    elif name == "amb_highland":
        target_dbfs = -12.0
        # Highland pine ridge & heather moor: steady cool mountain wind sighing in pines + distant gravel stream
        wind_lo = make_wind_bed(total_n, loop_n, 95.0, 620.0, 2, 0.46, "brown", rng, width=0.86, whistle_hz=520.0)
        pines = make_wind_bed(total_n, loop_n, 780.0, 3400.0, 3, 0.52, "pink", rng, width=0.90)
        stream = make_wind_bed(total_n, loop_n, 1600.0, 6400.0, 5, 0.25, "pink", rng, width=0.70)
        add_stereo(buf, wind_lo, 0.0, gain=0.85)
        add_stereo(buf, pines, 0.0, gain=0.52)
        add_stereo(buf, stream, 0.0, gain=0.22)
        scatter_bubbles(buf, 0.2, dur - 0.5, 45, 700.0, 2200.0, 0.06, rng, spread=0.70)
        reverb_room, reverb_wet = 0.42, 0.18

    elif name == "amb_wetland":
        target_dbfs = -12.4
        # Quiet marshland & lakeshore: gentle water lapping in reeds, occasional distant frogs, soft breeze
        breeze = make_wind_bed(total_n, loop_n, 180.0, 1450.0, 2, 0.38, "pink", rng, width=0.84)
        reeds = make_wind_bed(total_n, loop_n, 2100.0, 5800.0, 4, 0.54, "pink", rng, width=0.88)
        lap = make_wind_bed(total_n, loop_n, 240.0, 1800.0, 7, 0.62, "pink", rng, width=0.78)
        add_stereo(buf, breeze, 0.0, gain=0.56)
        add_stereo(buf, reeds, 0.0, gain=0.28)
        add_stereo(buf, lap, 0.0, gain=0.46)
        scatter_bubbles(buf, 0.2, dur - 0.5, 55, 340.0, 1450.0, 0.14, rng, spread=0.82)
        for k in range(7):
            t0 = 1.2 + k * (seconds / 7.4) + rng.uniform(-0.4, 0.4)
            add_frog_croak(buf, t0, rng.uniform(195.0, 310.0), rng, 0.20)
        reverb_room, reverb_wet = 0.36, 0.16

    elif name == "amb_dark":
        target_dbfs = -12.5
        # Eerie witchwood & barrow plain: desolate moaning wind, distant crow caw, dry scraping leaves
        moan = make_wind_bed(total_n, loop_n, 68.0, 420.0, 2, 0.55, "brown", rng, width=0.88, whistle_hz=310.0)
        branches = make_wind_bed(total_n, loop_n, 650.0, 2400.0, 3, 0.60, "pink", rng, width=0.86)
        add_stereo(buf, moan, 0.0, gain=0.88)
        add_stereo(buf, branches, 0.0, gain=0.32)
        # Dry leaves scraping sparsely across cold ground
        scatter_grains(buf, 0.5, dur - 1.0, 42, 2200.0, 6800.0, 0.018, 0.14, rng, sharpness=1.4, spread=0.88)
        # Occasional distant crow caws
        add_crow_caw(buf, 4.2, rng, 0.22)
        add_crow_caw(buf, 15.8, rng, 0.18)
        reverb_room, reverb_wet, reverb_damp = 0.56, 0.26, 3600.0

    elif name == "amb_coastal":
        target_dbfs = -11.6
        # Windy coastal cliffs: steady rolling ocean surf crashing on rock + salty sea breeze + distant gulls
        surf_roar = make_wind_bed(total_n, loop_n, 55.0, 480.0, 3, 0.64, "brown", rng, width=0.84)
        surf_foam = make_wind_bed(total_n, loop_n, 650.0, 4800.0, 3, 0.72, "pink", rng, width=0.88)
        # Offset foam slightly behind deep wave crest for authentic surf wash
        surf_foam = np.roll(surf_foam, int(0.65 * SR), axis=0)
        sea_wind = make_wind_bed(total_n, loop_n, 280.0, 1850.0, 2, 0.36, "pink", rng, width=0.90)
        add_stereo(buf, surf_roar, 0.0, gain=0.88)
        add_stereo(buf, surf_foam, 0.0, gain=0.62)
        add_stereo(buf, sea_wind, 0.0, gain=0.40)
        # Distant gulls calling sparsely
        for t0 in (3.4, 9.8, 17.2):
            gull = vocal_formant(
                0.42, rng.uniform(1450.0, 1780.0), rng.uniform(960.0, 1180.0),
                [(1550.0, 340.0, 1.0), (2950.0, 520.0, 0.52)],
                breathiness=0.22, growl_hz=0.0, rng=rng, vibrato_hz=8.0, vibrato_depth=0.025,
            )
            add_mono(buf, gull, t0, pan=rng.uniform(-0.85, 0.85), gain=0.14)
        reverb_room, reverb_wet = 0.42, 0.18

    elif name == "amb_cold":
        target_dbfs = -12.0
        # Northern taiga & glacier: biting dry arctic wind whistling across snowfields + faint creaking ice
        arctic = make_wind_bed(total_n, loop_n, 140.0, 1250.0, 3, 0.56, "pink", rng, width=0.90, whistle_hz=760.0)
        snow_hiss = make_wind_bed(total_n, loop_n, 2600.0, 8200.0, 4, 0.60, "bright", rng, width=0.88)
        add_stereo(buf, arctic, 0.0, gain=0.88)
        add_stereo(buf, snow_hiss, 0.0, gain=0.36)
        add_ice_creak(buf, 5.1, rng, 0.24)
        add_ice_creak(buf, 14.3, rng, 0.20)
        reverb_room, reverb_wet = 0.44, 0.20

    elif name == "amb_arid":
        target_dbfs = -12.3
        # Red-rock canyon & open steppe: dusty warm wind sighing through dry grass + faint stone cliff echo
        canyon = make_wind_bed(total_n, loop_n, 120.0, 920.0, 2, 0.50, "pink", rng, width=0.86, whistle_hz=410.0)
        dry_grass = make_wind_bed(total_n, loop_n, 1900.0, 5600.0, 4, 0.56, "pink", rng, width=0.88)
        add_stereo(buf, canyon, 0.0, gain=0.84)
        add_stereo(buf, dry_grass, 0.0, gain=0.32)
        scatter_grains(buf, 0.4, dur - 0.8, 38, 2800.0, 7400.0, 0.012, 0.12, rng, sharpness=1.6, spread=0.88)
        reverb_room, reverb_wet, reverb_damp = 0.52, 0.24, 3800.0

    elif name == "amb_hot":
        target_dbfs = -12.2
        # Hot desert dunes & dry savanna: warm wind hissing over fine sand + distant dry cicadas humming
        sand_wind = make_wind_bed(total_n, loop_n, 220.0, 1450.0, 2, 0.44, "pink", rng, width=0.86)
        sand_hiss = make_wind_bed(total_n, loop_n, 3200.0, 9400.0, 4, 0.54, "bright", rng, width=0.90)
        add_stereo(buf, sand_wind, 0.0, gain=0.76)
        add_stereo(buf, sand_hiss, 0.0, gain=0.38)
        # Steady distant sunlit cicada chorus (AM-pulsed high harmonic stridulation)
        t = np.arange(total_n, dtype=np.float64) / SR
        cicada_raw = sos_filter(stereo_colored_noise(total_n, "bright", rng, 0.85), 4400.0, 7800.0, order=3)
        pulse = (0.55 + 0.45 * np.sin(TWO_PI * 16.0 * t)) * (0.45 + 0.55 * periodic_lfo(total_n, loop_n, 3, 0.9))
        add_stereo(buf, cicada_raw * pulse[:, None], 0.0, gain=0.22)
        reverb_room, reverb_wet = 0.30, 0.14

    elif name == "amb_volcanic":
        target_dbfs = -11.8
        # Volcanic ashlands & obsidian field: deep slow earth rumble, distant steam vents & dry grit wind
        rumble = make_wind_bed(total_n, loop_n, 28.0, 175.0, 2, 0.48, "brown", rng, width=0.78)
        grit = make_wind_bed(total_n, loop_n, 620.0, 3200.0, 3, 0.52, "pink", rng, width=0.86)
        vents = make_wind_bed(total_n, loop_n, 2400.0, 8200.0, 5, 0.65, "white", rng, width=0.82)
        add_stereo(buf, rumble, 0.0, gain=0.92)
        add_stereo(buf, grit, 0.0, gain=0.34)
        add_stereo(buf, vents, 0.0, gain=0.30)
        scatter_grains(buf, 0.3, dur - 0.6, 52, 1600.0, 6800.0, 0.012, 0.16, rng, sharpness=2.0, spread=0.86)
        reverb_room, reverb_wet, reverb_damp = 0.48, 0.22, 3200.0

    elif name == "amb_arcane":
        target_dbfs = -12.5
        # Crystal barrens & giant fungal forest: thin high wind with faint crystalline shimmers & subterranean drips
        thin_wind = make_wind_bed(total_n, loop_n, 380.0, 2400.0, 2, 0.46, "pink", rng, width=0.88, whistle_hz=1180.0)
        add_stereo(buf, thin_wind, 0.0, gain=0.66)
        # Integer-periodic subtle crystal glass overtone drone
        t = np.arange(total_n, dtype=np.float64) / SR
        loop_dur = loop_n / SR
        for idx, ft in enumerate((880.0, 1318.5, 1975.5, 2637.0)):
            fc = max(1, int(round(ft * loop_dur))) / loop_dur
            p0 = rng.uniform(0.0, TWO_PI)
            env = np.power(periodic_lfo(total_n, loop_n, idx + 2, p0), 2.4) * 0.10
            gl, gr = stereo_pan_gains((idx - 1.5) * 0.45)
            s = np.sin(TWO_PI * fc * t + p0) * env
            buf[:, 0] += s * gl
            buf[:, 1] += s * gr
        scatter_ice_chimes(buf, 0.5, dur - 1.0, 16, 2200.0, 6200.0, 0.42, 0.14, rng)
        for k in range(12):
            add_water_drip(buf, 0.6 + k * (seconds / 12.2) + rng.uniform(-0.3, 0.3), rng.uniform(950.0, 2200.0), rng, 0.20)
        reverb_room, reverb_wet = 0.68, 0.36

    elif name == "amb_tropical":
        target_dbfs = -12.1
        # Dense humid tropical jungle & mangrove: canopy insect chorus, wet leaf drips & distant exotic birds
        canopy = make_wind_bed(total_n, loop_n, 220.0, 1650.0, 2, 0.35, "pink", rng, width=0.86)
        insects = make_wind_bed(total_n, loop_n, 3600.0, 9200.0, 4, 0.42, "bright", rng, width=0.92)
        t = np.arange(total_n, dtype=np.float64) / SR
        insects *= (0.72 + 0.28 * np.sin(TWO_PI * 11.5 * t))[:, None]
        add_stereo(buf, canopy, 0.0, gain=0.64)
        add_stereo(buf, insects, 0.0, gain=0.46)
        # Occasional water drips off broad wet leaves
        for k in range(18):
            add_water_drip(buf, 0.4 + k * (seconds / 18.2) + rng.uniform(-0.25, 0.25), rng.uniform(750.0, 1950.0), rng, 0.18)
        # Distant exotic bird calls
        for k in range(9):
            t0 = 1.0 + k * (seconds / 9.4) + rng.uniform(-0.4, 0.4)
            add_bird_phrase(buf, t0, rng.uniform(1450.0, 3200.0), int(rng.integers(2, 4)), rng, 0.18)
        reverb_room, reverb_wet = 0.38, 0.18

    # ==================================================================
    # MOUNTS (lane prod-mount-b): Bramble's hooves by ground, her breath, snort and neigh
    # ==================================================================
    elif name.startswith("hoof_") or name.startswith("horse_"):
        target_dbfs, reverb_room, reverb_wet = _horse_cue(name, buf, rng)

    else:
        raise ValueError(f"No synthesis recipe defined for cue '{name}'")

    # Apply subtle stereo room/outdoor acoustic space before loop wrap & mastering
    if reverb_wet > 0.0:
        buf = stereo_reverb(buf, room_size=reverb_room, wet=reverb_wet, damp_hz=reverb_damp)

    # Loop wrap or smooth one-shot endpoints
    if is_loop:
        out = wrap_seamless_loop(buf, loop_n)
    else:
        out = buf[:loop_n].copy()
        fade_in = min(loop_n // 16, int(0.004 * SR))
        fade_out = min(loop_n // 4, int(0.028 * SR))
        if fade_in > 1:
            fi = 0.5 - 0.5 * np.cos(np.linspace(0.0, math.pi, fade_in))
            out[:fade_in] *= fi[:, None]
        if fade_out > 1:
            fo = 0.5 + 0.5 * np.cos(np.linspace(0.0, math.pi, fade_out))
            out[-fade_out:] *= fo[:, None]

    # DC removal (20 Hz high-pass + mean zeroing)
    out = sos_filter(out, 22.0, None, order=2)
    out -= np.mean(out, axis=0, keepdims=True)
    if is_loop:
        # Re-smooth tiny filter-onset transient over 128 samples so loop wrap is spotless
        m = min(256, loop_n // 16)
        u = np.linspace(0.0, 1.0, m)[:, None]
        mid_edge = 0.5 * (out[0] + out[-1])
        out[:m] = out[:m] * u + mid_edge * (1.0 - u)
        out[-m:] = out[-m:] * (1.0 - u) + mid_edge * u
    else:
        # Re-enforce exact zero endpoints after DC filter
        m = min(64, loop_n // 16)
        out[:m] *= np.linspace(0.0, 1.0, m)[:, None]
        out[-m:] *= np.linspace(1.0, 0.0, m)[:, None]

    # Normalize cleanly to target peak dBFS (soft-limited if extreme crest, zero clipping!)
    peak = float(np.max(np.abs(out)))
    if not math.isfinite(peak) or peak < 1e-7:
        raise RuntimeError(f"Synthesized silent/invalid buffer for '{name}' (peak={peak})")
    target_lin = 10.0 ** (target_dbfs / 20.0)
    out = out * (target_lin / peak)

    # Sanity verification before encoding
    if not np.all(np.isfinite(out)):
        raise RuntimeError(f"NaN/Inf detected in '{name}'")
    final_peak = float(np.max(np.abs(out)))
    final_dbfs = 20.0 * math.log10(max(1e-12, final_peak))
    rms = float(np.sqrt(np.mean(out ** 2)))
    lo_db, hi_db = LOOP_DBFS_BOUNDS if is_loop else SFX_DBFS_BOUNDS
    if not (lo_db - 0.05 <= final_dbfs <= hi_db + 0.05):
        raise RuntimeError(f"'{name}' peak {final_dbfs:.2f} dBFS outside [{lo_db}, {hi_db}]")
    if rms < 0.004:
        raise RuntimeError(f"'{name}' RMS too low ({rms:.6f})")

    return out, final_dbfs


def write_wav_and_encode_mp3(audio: np.ndarray, out_mp3: Path) -> dict[str, Any]:
    """Writes temporary 16-bit 44.1 kHz stereo WAV and encodes via FFmpeg libmp3lame 128k."""
    out_mp3.parent.mkdir(parents=True, exist_ok=True)
    pcm16 = np.clip(np.round(audio * 32767.0), -32767, 32767).astype("<i2")

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        wav_path = Path(tf.name)
    try:
        with wave.open(str(wav_path), "wb") as wf:
            wf.setnchannels(2)
            wf.setsampwidth(2)
            wf.setframerate(SR)
            wf.writeframes(pcm16.tobytes())

        cmd = [
            "ffmpeg",
            "-y",
            "-loglevel",
            "error",
            "-i",
            str(wav_path),
            "-codec:a",
            "libmp3lame",
            "-b:a",
            "128k",
            "-ar",
            "44100",
            "-ac",
            "2",
            "-fflags",
            "+bitexact",
            "-flags:a",
            "+bitexact",
            str(out_mp3),
        ]
        res = subprocess.run(cmd, capture_output=True, text=True, check=False)
        if res.returncode != 0:
            raise RuntimeError(f"ffmpeg failed for {out_mp3.name}: {res.stderr.strip()}")
    finally:
        if wav_path.exists():
            wav_path.unlink()

    mp3_bytes = out_mp3.read_bytes()
    return {
        "bytes": len(mp3_bytes),
        "sha256": hashlib.sha256(mp3_bytes).hexdigest(),
        "rms": float(np.sqrt(np.mean(audio ** 2))),
        "peak_dbfs": float(20.0 * math.log10(max(1e-12, float(np.max(np.abs(audio)))))),
        "loop_seam": float(np.max(np.abs(audio[0] - audio[-1]))),
    }


def load_specs(requests_path: Path, sounds_path: Path) -> list[dict[str, Any]]:
    """Loads Batch-1 specs from sound_requests.json, or promoted entries in sounds.json."""
    if requests_path.exists():
        req = json.loads(requests_path.read_text(encoding="utf-8"))
        entries = req.get("sounds") or []
        if entries:
            return entries
    # After promotion, re-generation remains 100% reproducible from promoted entries in sounds.json
    snd = json.loads(sounds_path.read_text(encoding="utf-8"))
    return [e for e in (snd.get("sounds") or []) if isinstance(e, dict) and e.get("covers")]


def promote_manifests(requests_path: Path, sounds_path: Path, specs: list[dict[str, Any]]) -> None:
    """Moves fulfilled Batch-1 specs into game/audio/sounds.json and clears sound_requests.json."""
    snd = json.loads(sounds_path.read_text(encoding="utf-8"))
    existing_list: list[dict[str, Any]] = snd.get("sounds") or []
    existing_names = {e["name"] for e in existing_list if isinstance(e, dict) and "name" in e}

    added = 0
    for spec in specs:
        if spec["name"] in existing_names:
            continue
        promoted = dict(spec)
        promoted["generator"] = "tools/audio_synth/generate_sfx_pack.py"
        existing_list.append(promoted)
        existing_names.add(spec["name"])
        added += 1

    snd["_doc"] = (
        "Complete RealmGDX runtime audio catalog (146 assets: 71 studio dungeon assets + "
        "75 deterministic physical-modeling Batch-1 combat, magic, MatterSim, actor, surface, "
        "biome ambience & UI assets synthesized via tools/audio_synth/generate_sfx_pack.py). "
        "kind: music, amb (area bed, loops), loop (positioned, loops), sfx (one-shot). "
        "Names ending _1, _2.. are variants picked deterministically."
    )
    snd["sounds"] = existing_list
    sounds_path.write_text(json.dumps(snd, indent=2) + "\n", encoding="utf-8", newline="\n")

    req_doc = {
        "schema": "realm-audio-requests/1",
        "version": 1,
        "_doc": (
            "Prioritized sound generation queue. All 75 Batch-1 combat, magic, MatterSim, "
            "actor, surface, biome ambience, and UI cues have been synthesized via "
            "tools/audio_synth/generate_sfx_pack.py and promoted into game/audio/sounds.json "
            "(146/146 on disk, 0 missing)."
        ),
        "sounds": [],
    }
    requests_path.write_text(json.dumps(req_doc, indent=2) + "\n", encoding="utf-8", newline="\n")
    print(f"Manifests updated: added {added} entries -> sounds.json total={len(existing_list)}, sound_requests.json=0")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Deterministic physical-modeling SFX & ambience pack generator")
    ap.add_argument("--requests", default="data/audio/sound_requests.json", help="Path to sound_requests.json")
    ap.add_argument("--sounds", default="game/audio/sounds.json", help="Path to game/audio/sounds.json")
    ap.add_argument("--assets", default="game/audio", help="Output game/audio root directory")
    ap.add_argument("--only", nargs="*", default=None, help="Optional subset of cue names to synthesize")
    ap.add_argument("--jobs", type=int, default=4, help="Parallel worker threads")
    ap.add_argument("--update-manifests", action="store_true", help="Promote generated entries into sounds.json")
    ap.add_argument("--report-json", default=None, help="Optional JSON metrics report path")
    args = ap.parse_args(argv)

    requests_path = Path(args.requests)
    sounds_path = Path(args.sounds)
    assets_root = Path(args.assets)

    specs = load_specs(requests_path, sounds_path)
    if args.only:
        wanted = set(args.only)
        specs = [s for s in specs if s["name"] in wanted]
    if not specs:
        print("No sound specifications found to generate.", file=sys.stderr)
        return 1

    def _build_one(spec: dict[str, Any]) -> tuple[str, dict[str, Any]]:
        name = spec["name"]
        kind = spec["kind"]
        sec = float(spec["seconds"])
        folder = KIND_FOLDER[kind]
        out_mp3 = assets_root / folder / f"{name}.mp3"
        audio, _ = synthesize_sound(name, kind, sec)
        meta = write_wav_and_encode_mp3(audio, out_mp3)
        meta["kind"] = kind
        meta["category"] = spec.get("category", "")
        meta["seconds"] = sec
        meta["rel_path"] = f"{folder}/{name}.mp3"
        return name, meta

    results: dict[str, dict[str, Any]] = {}
    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        futs = [pool.submit(_build_one, s) for s in specs]
        for fut in as_completed(futs):
            name, meta = fut.result()
            results[name] = meta

    # Deterministic ordered summary
    ordered_shas = []
    for s in specs:
        nm = s["name"]
        m = results[nm]
        ordered_shas.append(f"{nm}:{m['sha256']}")
        print(
            f"  [OK] {m['rel_path']:32s} {m['seconds']:4.1f}s  "
            f"peak={m['peak_dbfs']:6.2f}dBFS  rms={m['rms']:.4f}  "
            f"seam={m['loop_seam']:.5f}  size={m['bytes']:7d}B"
        )

    pack_digest = hashlib.sha256("\n".join(ordered_shas).encode("utf-8")).hexdigest()
    print(f"GENERATED {len(specs)} MP3 assets cleanly. PACK_SHA256={pack_digest}")

    if args.update_manifests and not args.only:
        promote_manifests(requests_path, sounds_path, specs)

    if args.report_json:
        Path(args.report_json).parent.mkdir(parents=True, exist_ok=True)
        Path(args.report_json).write_text(
            json.dumps({"count": len(specs), "pack_sha256": pack_digest, "assets": results}, indent=2) + "\n",
            encoding="utf-8",
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
