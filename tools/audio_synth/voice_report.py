#!/usr/bin/env python3
"""Numbers, spectrograms and listening files for the animals' voices (lane creatures).

Reads the finished MP3s of game/audio/creature_sounds.json (and Bramble's older cues), not the synthesizer's buffers:
    python tools/audio_synth/voice_report.py --out <folder>
writes <folder>/<species>.mp3 (each of its cues in turn, 0.7 s apart), spectrograms.png and numbers.md.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import signal

SR = 44100
FMAX = 10000.0


def decode(path: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-af", "pan=mono|c0=0.5*c0+0.5*c1", "-f", "f32le", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def k_loudness(x: np.ndarray) -> float:
    """Loudness (LKFS, BS.1770 weighting) of the audible part, ungated: the cues are shorter than a gating block."""
    y = signal.lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1.0, -1.69065929318241, 0.73248077421585], x)
    y = signal.lfilter([1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621], y)
    return -0.691 + 10.0 * np.log10(max(1e-12, float(np.mean(y ** 2)) * 2.0))


def measure(x: np.ndarray) -> dict:
    env = np.sqrt(np.convolve(x ** 2, np.ones(441) / 441.0, "same"))
    on = np.nonzero(env > float(env.max()) * 10 ** (-35 / 20))[0]
    part = x[on[0]:on[-1] + 1]
    f, p = signal.welch(part, SR, nperseg=min(4096, part.size))
    c = np.cumsum(p) / np.sum(p)
    return {"s": part.size / SR, "peak": 20 * np.log10(np.max(np.abs(x))), "lk": k_loudness(part),
            "top": float(f[int(np.argmax(p))]), "cen": float(np.sum(f * p) / np.sum(p)),
            "lo": float(f[int(np.searchsorted(c, 0.1))]), "hi": float(f[min(f.size - 1, int(np.searchsorted(c, 0.9)))])}


def picture(x: np.ndarray, w: int, h: int) -> Image.Image:
    f, _, s = signal.spectrogram(x, SR, nperseg=1024, noverlap=896, window="hann")
    db = 10 * np.log10(s[f <= FMAX] + 1e-14)
    v = np.clip((db - db.max() + 62) / 62, 0, 1)
    rgb = np.stack([v ** 0.8 * 255, v ** 1.6 * 225, v ** 3 * 160 + v * 60], -1).clip(0, 255).astype(np.uint8)
    return Image.fromarray(rgb[::-1]).resize((w, h), Image.BILINEAR)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--audio", default="game/audio")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    rows: dict[str, list[str]] = {}
    for e in json.loads(Path(a.audio, "creature_sounds.json").read_text(encoding="utf-8"))["sounds"]:
        sp, kind = e["covers"][0].split(":")[1:]
        rows.setdefault("feet_and_wings" if kind == "foot" else sp, []).append(e["name"])
    rows["horse"] = ["horse_snort_1", "horse_neigh_1", "horse_neigh_2"] + rows["horse"]
    rows["rat"] = ["rat_squeak_1", "rat_squeak_2"] + rows["rat"]
    lines = ["| Cue | Length s | Peak dBFS | Loudness LUFS | Strongest Hz | Centre Hz | 80% of energy, Hz |", "| --- | --- | --- | --- | --- | --- | --- |"]
    cells = []
    for sp, names in sorted(rows.items()):
        parts = []
        for n in names:
            x = decode(Path(a.audio, "sfx", n + ".mp3"))
            m = measure(x)
            lines.append(f"| {n} | {m['s']:.2f} | {m['peak']:.1f} | {m['lk']:.1f} | {m['top']:.0f} | {m['cen']:.0f} | {m['lo']:.0f} to {m['hi']:.0f} |")
            cells.append((n, x))
            parts += [x, np.zeros(int(0.7 * SR))]
        pcm = (np.clip(np.concatenate(parts), -1, 1) * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-b:a", "128k",
                        str(out / f"{sp}.mp3")], input=pcm, check=True)
    (out / "numbers.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    w, h, cols = 230, 130, 10
    sheet = Image.new("RGB", (cols * w, (len(cells) + cols - 1) // cols * h), (12, 12, 14))
    d = ImageDraw.Draw(sheet)
    for i, (n, x) in enumerate(cells):
        ox, oy = i % cols * w, i // cols * h
        sheet.paste(picture(x, w - 4, h - 18), (ox, oy + 16))
        d.text((ox + 3, oy + 2), f"{re.sub('_', ' ', n)}  {x.size / SR:.1f}s", fill=(235, 235, 235))
    sheet.save(out / "spectrograms.png")
    print(f"{len(cells)} cues, {len(rows)} files -> {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
