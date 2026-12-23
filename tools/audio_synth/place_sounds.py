"""Makes the sounds of the places (lane AU places): every loop of place_loops.py and every call of place_calls.py, their
manifest game/audio/place_sounds.json, and nothing else.  python tools/audio_synth/place_sounds.py [name ...] [--jobs 2]

A sound with next to nothing above 9 kHz is written at 22050 Hz; a loop is resampled in a circle so that it still closes. A loop's
file begins where the sound on both sides of the joint is alike (a loop may begin anywhere).
"""
from __future__ import annotations

import argparse
import json
import subprocess
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy import signal

import au_kit as k
import place_calls
import place_loops

ROOT = Path(__file__).resolve().parents[2]
AUDIO = ROOT / "game" / "audio"
MANIFEST = AUDIO / "place_sounds.json"
SHORTER = 0.75                     # of the lengths in LOOPS: the size of the lane
LOW_DB = -36.0                     # share of the energy above 9 kHz below which half the rate is enough
PEAK_LOOP, PEAK_CALL = -6.0, -3.0
DOC = ("The sounds of the places (lane AU places): wind, water, small life, weather, a town from afar, the air under ground (loops), and birds, "
       "beasts, thunder, what lands and dungeons do now and then (sfx). Made by tools/audio_synth/place_sounds.py. Kept beside sounds.json, as "
       "creature_sounds.json is; places_voice.gd takes them in and plays them by the recipes of data/audio/places.json.")


def loops() -> list[str]:
    return ["pl_" + n for n in place_loops.LOOPS]


def calls() -> list[str]:
    return [f"pl_{n}_{v}" for n, row in place_calls.CALLS.items() for v in range(1, row[0] + 1)]


def settle(x: np.ndarray) -> np.ndarray:
    """Turns the loop so that its joint lies where the half seconds on both sides are most alike."""
    h = k.SR // 2
    c = np.concatenate(([0.0], np.cumsum((np.concatenate((x, x[:2 * h])) ** 2).sum(axis=1))))
    at = np.arange(h, x.shape[0], 441)
    diff = np.abs(np.log((c[at + h] - c[at] + 1e-12) / (c[at] - c[at - h] + 1e-12)))
    step = np.max(np.abs(np.concatenate((x, x[:1]))[at] - x[at - 1]), axis=1) / (np.percentile(np.abs(np.diff(x, axis=0)), 99) + 1e-9)
    return np.roll(x, -int(at[int(np.argmin(diff + 0.2 * step))]), axis=0)


def make_loop(name: str) -> np.ndarray:
    s, lufs, fn, _ = place_loops.LOOPS[name]
    n = 2 * int(round(s * SHORTER * k.SR / 2))
    x = k.loop(lambda m: fn(m, k.rng("pl_" + name)), n / k.SR)
    return settle(k.level(x, lufs, PEAK_LOOP))


def make_call(name: str, v: int) -> np.ndarray:
    _, lufs, fn, _ = place_calls.CALLS[name]
    y = np.asarray(fn(k.rng(f"pl_{name}_{v}"), v), dtype=np.float64)
    hot = np.nonzero(np.abs(y) > 0.004 * np.max(np.abs(y)))[0]
    y = k.level(y[hot[0]: hot[-1] + 1], lufs, PEAK_CALL)
    n = y.shape[0]
    i, o = min(n // 8, 90), min(n // 4, int(0.03 * k.SR))
    y[:i] *= np.linspace(0, 1, i)[:, None]
    y[-o:] *= np.linspace(1, 0, o)[:, None]
    return y


def encode(x: np.ndarray, path: Path, rate: int, q: float) -> int:
    path.parent.mkdir(parents=True, exist_ok=True)
    if float(np.max(np.abs(x))) >= 1.0:
        raise ValueError(f"{path.name}: clips")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(rate), "-ac", str(x.shape[1]), "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(q), "-serial_offset", "7", str(path)],
                   input=np.round(x * 32767.0).astype("<i2").tobytes(), check=True)
    return path.stat().st_size


def make(cue: str) -> dict:
    name = cue[3:]
    if name in place_loops.LOOPS:
        x = make_loop(name)
        path = AUDIO / "amb" / f"{cue}.ogg"
        if k.bands(x)[">9k"] < LOW_DB:
            size = encode(signal.resample(x, x.shape[0] // 2, axis=0), path, k.SR // 2, 1.5)
        else:
            size = encode(x, path, k.SR, 0.0)
        row = {"name": cue, "kind": "amb", "seconds": round(x.shape[0] / k.SR, 3), "prompt": place_loops.LOOPS[name][3]}
    else:
        base, v = name.rsplit("_", 1)
        x = make_call(base, int(v))
        y = np.mean(x, axis=1)[:, None]
        path = AUDIO / "sfx" / f"{cue}.ogg"
        dull = k.bands(x)[">9k"] < LOW_DB
        size = encode(signal.resample_poly(y, 1, 2, axis=0), path, k.SR // 2, 1.5) if dull else encode(y, path, k.SR, 0.0)
        row = {"name": cue, "kind": "sfx", "seconds": round(x.shape[0] / k.SR, 3), "prompt": place_calls.CALLS[base][3]}
    return row | {"category": "place", "covers": [], "ext": "ogg", "generator": "tools/audio_synth/place_sounds.py", "bytes": size}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("names", nargs="*", help="pl_x or x; none: all")
    ap.add_argument("--jobs", type=int, default=2)
    a = ap.parse_args()
    every = loops() + calls()
    want = [c for c in every if not a.names or c in a.names or c[3:] in a.names or c[3:].rsplit("_", 1)[0] in a.names]
    old = {r["name"]: r for r in json.loads(MANIFEST.read_text(encoding="utf-8"))["sounds"]} if MANIFEST.exists() else {}
    with ProcessPoolExecutor(a.jobs) as pool:
        for row in pool.map(make, want):
            old[row["name"]] = row
            print(row["name"], row["seconds"], row["bytes"], flush=True)
    rows = [old[c] for c in every if c in old]
    k.manifest(MANIFEST, DOC, rows)
    print(f"{len(rows)} cues, {sum(r['bytes'] for r in rows)} bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
