#!/usr/bin/env python3
"""What the game's own mixer put out (heard_session.gd rec=1), measured scene by scene, and a listening sheet cut from it.

    python tools/audio_synth/play_sheet.py DIR                       a table: loudness, peak, clicks, the longest quiet
    python tools/audio_synth/play_sheet.py DIR --cut cut.json --out docs/sheet
        cut.json: {"title": .., "note": .., "rows": [[scen, words of the place, seconds into it, seconds, what is to be heard], ..]}
Exit 1 when a scene clips or clicks.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import maximum_filter1d

sys.path.insert(0, str(Path(__file__).resolve().parent))
import au_kit as k  # noqa: E402

TIMES = 16.0                 # a click: a kink this many times sharper than all within 1.5 ms before and after it
LEAST = 0.012                # and at least this large, of full scale
QUIET_DB = -65.0


def clicks(x: np.ndarray) -> list[float]:
    """Seconds at which the wave breaks: one kink that nothing round it prepares or follows. A blow or a step is no
    click: what follows it is as sharp as its first sample. (At 8 times, grains of sand and cracks of timber were taken for
    clicks; at 16 none of our 951 one-shots is, and the planted breaks still are.)"""
    d = np.max(np.abs(np.diff(k.stereo(x), 2, axis=0)), axis=1)
    if d.size < 200:
        return []
    side = maximum_filter1d(d, 60, mode="nearest")
    before, after = np.roll(side, 33), np.roll(side, -33)          # 60 wide, their near edge 3 samples away
    hit = np.flatnonzero((d > LEAST) & (d > TIMES * before) & (d > TIMES * after))
    out: list[float] = []
    for n in hit:
        if not out or n / k.SR - out[-1] > 0.01:
            out.append(round(float(n) / k.SR, 3))
    return out


def quiet_s(x: np.ndarray) -> float:
    n = k.SR // 10
    y = k.stereo(x)
    e = np.sqrt(np.mean(y[: y.shape[0] // n * n].reshape(-1, n * 2) ** 2, axis=1))
    best = run = 0
    for v in e:
        run = run + 1 if k.db(float(v)) < QUIET_DB else 0
        best = max(best, run)
    return best / 10.0


def scenes(folder: Path, scen: str) -> list[tuple[str, np.ndarray]]:
    marks = json.loads((folder / f"heard_{scen}_scenes.json").read_text(encoding="utf-8"))
    x = k.read(folder / f"heard_{scen}.wav")
    out = []
    for a, b in zip(marks, marks[1:] + [{"at_s": x.shape[0] / k.SR}]):
        out.append((a["place"] or a["scene"], x[int(a["at_s"] * k.SR): int(b["at_s"] * k.SR)]))
    return out


def cut(folder: Path, row: list) -> dict:
    scen, place, at, seconds, say = row
    for name, x in scenes(folder, scen):
        if place in name:
            y = x[int(at * k.SR): int((at + seconds) * k.SR)].copy()
            n = min(int(0.25 * k.SR), y.shape[0] // 2)
            if n == 0:
                raise SystemExit(f"{scen}: '{place}' is shorter than {at} s")
            ramp = np.sin(np.linspace(0, np.pi / 2, n))[:, None] ** 2
            y[:n] *= ramp
            y[-n:] *= ramp[::-1]
            return {"x": y, "say": say, "gap": 0.3}
    raise SystemExit(f"{scen}: no place '{place}'")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("folder", type=Path)
    ap.add_argument("--cut", type=Path)
    ap.add_argument("--out", type=Path)
    a = ap.parse_args(argv)
    if a.cut:
        doc = json.loads(a.cut.read_text(encoding="utf-8"))
        print(k.sheet([cut(a.folder, r) for r in doc["rows"]], a.out, doc["title"], doc.get("note", "")))
        return 0
    bad = 0
    print("| Run | Scene | s | LUFS | Peak dB | Quiet s | Clicks at |\n| --- | --- | --- | --- | --- | --- | --- |")
    for f in sorted(a.folder.glob("heard_*_scenes.json")):
        scen = f.name[6:-12]
        for name, x in scenes(a.folder, scen):
            if x.shape[0] < k.SR:
                continue
            c, top = clicks(x), k.peak_db(x)
            bad += len(c) + int(top > -0.1)
            print(f"| {scen} | {name} | {x.shape[0] / k.SR:.0f} | {k.lufs(x):.1f} | {top:.1f} | {quiet_s(x):.1f} | {' '.join(map(str, c[:6]))}{' ..' + str(len(c)) if len(c) > 6 else ''} |")
    return int(bad > 0)


if __name__ == "__main__":
    raise SystemExit(main())
