"""A room: early reflections by mirror images of a box, then a tail of noise whose highs die first. No comb, no ring."""
from __future__ import annotations

import math

import numpy as np
from scipy import signal

SR = 44100
C = 343.0

# size in metres, seconds until the tail is 60 dB down (low, middle, high), how much of a player is sent there
ROOMS = {
    "chamber": {"size": (7.0, 5.5, 3.2), "t60": (0.7, 0.62, 0.4), "wall": 0.62, "wet": 0.30, "pre": 0.006},
    "hall": {"size": (19.0, 9.0, 8.0), "t60": (1.6, 1.4, 0.8), "wall": 0.76, "wet": 0.36, "pre": 0.014},
    "church": {"size": (38.0, 16.0, 17.0), "t60": (3.6, 3.0, 1.4), "wall": 0.84, "wet": 0.5, "pre": 0.028},
    "cave": {"size": (26.0, 21.0, 11.0), "t60": (4.4, 3.2, 1.2), "wall": 0.80, "wet": 0.55, "pre": 0.034},
    "open": {"size": (60.0, 45.0, 30.0), "t60": (1.2, 0.9, 0.5), "wall": 0.42, "wet": 0.20, "pre": 0.02},
}


def impulse(name: str, rng: np.random.Generator) -> np.ndarray:
    """Stereo, from 0 s at the direct sound (which is not in it)."""
    r = ROOMS[name]
    lx, ly, lz = r["size"]
    lo, mid, hi = r["t60"]
    n = int((max(lo, mid) * 1.05 + 0.1) * SR)
    out = np.zeros((n, 2))
    src = np.array([lx * 0.31, ly * 0.43, 1.4])
    ears = [np.array([lx * 0.68 - 0.0, ly * 0.52 - 0.35, 1.5]), np.array([lx * 0.68, ly * 0.52 + 0.35, 1.5])]
    direct = float(np.linalg.norm(src - ears[0]))
    last = 0.0
    for ix in range(-2, 3):
        for iy in range(-2, 3):
            for iz in range(-1, 2):
                hits = abs(ix) + abs(iy) + abs(iz)
                if hits == 0 or hits > 3:
                    continue
                img = np.array([ix * lx + (src[0] if ix % 2 == 0 else lx - src[0]), iy * ly + (src[1] if iy % 2 == 0 else ly - src[1]),
                                iz * lz + (src[2] if iz % 2 == 0 else lz - src[2])])
                img = img + rng.normal(size=3) * 0.12                     # no wall is a mirror
                for e in range(2):
                    d = float(np.linalg.norm(img - ears[e]))
                    at = (d - direct) / C
                    k = int(at * SR)
                    if 0 < k < n - 40:
                        width = 6 + 5 * hits                                # a rough wall smears
                        out[k:k + width, e] += r["wall"] ** hits * direct / d * np.hanning(width) / (0.5 * width) * (1.0 if hits % 2 else -0.8)
                        last = max(last, at)
    t = np.arange(n) / SR
    tail = np.zeros((n, 2))
    noise = rng.normal(size=(n, 2))
    for f0, f1, t60 in ((60, 400, lo), (400, 2400, mid), (2400, 9000, hi)):
        band = signal.sosfilt(signal.butter(2, [f0, f1], "bandpass", output="sos", fs=SR), noise, axis=0)
        tail += band * np.exp(-6.91 * t / t60)[:, None]
    rise = np.clip((t - r["pre"]) / (0.6 * last + 0.01), 0, 1)[:, None]     # the tail grows out of the reflections
    tail *= rise
    tail *= 0.75 * math.sqrt(float(np.sum(out ** 2)) + 1e-9) / math.sqrt(float(np.sum(tail ** 2)) + 1e-9) * (1.0 + 1.2 * mid)
    out += tail
    out[-2000:] *= np.linspace(1, 0, 2000)[:, None]
    return out / math.sqrt(float(np.sum(out ** 2)) / 2.0)


def ring(ir: np.ndarray) -> float:
    """How much one tone stands out of the tail: the highest line of its spectrum over the median round it, in dB.
    Plain noise of this length gives about 9 to 12; a comb or a bare feedback delay gives 20 and more."""
    x = ir[int(0.12 * SR):, 0]
    x = x * np.exp(6.91 * np.arange(x.size) / SR / 2.0)                    # even it out, so that its end counts
    f, p = signal.welch(x, SR, nperseg=8192)
    keep = (f > 150) & (f < 6000)
    p = p[keep]
    med = signal.medfilt(p, 101)
    return float(10 * np.log10(np.max(p[50:-50] / med[50:-50])))
