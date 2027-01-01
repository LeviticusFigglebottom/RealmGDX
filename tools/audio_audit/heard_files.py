"""The files behind what a player hears, measured: loudness for HeardGauge, and the joint of every loop.

    python3 tools/audio_audit/heard_files.py levels             writes game/tools/audio/file_levels.json (LUFS a file)
    python3 tools/audio_audit/heard_files.py levels --new       the same, measuring only what the list lacks (a file changed under its old name needs the whole)
    python3 tools/audio_audit/heard_files.py joints DIR         reads what game/tools/audio/dump_loops.gd mixed, prints a table

Joint: Godot's own decoder has played the loop over its end. `hole_ms` is how long the loudness round the joint stays
HOLE_DB under what stands before and after it; `step` the largest jump between two samples there against the usual one.
"""
from __future__ import annotations

import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "audio_synth"))
import au_kit as k  # noqa: E402

AUDIO = ROOT / "game" / "audio"
LEVELS = ROOT / "game" / "tools" / "audio" / "file_levels.json"
HOLE_DB = 12.0
WIN_S = 0.004


def level_of(f: Path) -> float:
    x = k.read(f)
    return round(k.lufs(x), 1) if x.size else -200.0


def files() -> list[Path]:
    return sorted(p for d in ("amb", "music", "sfx") for p in (AUDIO / d).iterdir() if p.suffix in (".mp3", ".ogg", ".wav"))


def levels(known: dict | None = None) -> dict:
    known = known or {}
    new = [f for f in files() if f.name not in known]
    with ProcessPoolExecutor() as pool:
        got = {f.name: v for f, v in zip(new, pool.map(level_of, new, chunksize=16))}
    return {f.name: got.get(f.name, known.get(f.name)) for f in files()}


def unlisted(known: dict) -> list[str]:
    """Shipped sounds HeardGauge has no loudness for: it would guess, and a low bed comes out 14 dB too loud."""
    return [f.name for f in files() if f.name not in known]


def joint(x: np.ndarray, rate: float, at_s: float) -> dict:
    """The second on both sides of the joint at `at_s`."""
    y = k.stereo(np.asarray(x, dtype=np.float64))
    c, w = int(at_s * rate), int(WIN_S * rate)
    a, b = max(0, c - int(rate)), min(y.shape[0], c + int(rate))
    near = y[a:b]
    n = near.shape[0] // w
    e = 10 * np.log10(np.mean(near[: n * w].reshape(n, w, 2) ** 2, axis=(1, 2)) + 1e-12)
    mid = (c - a) // w
    around = float(np.median(np.concatenate((e[max(0, mid - 125): mid - 25], e[mid + 25: mid + 125]))))
    low = e < around - HOLE_DB
    lo = hi = 0
    hits = [i for i in range(max(0, mid - 20), min(n, mid + 20)) if low[i]]
    if hits:
        i = min(hits, key=lambda q: abs(q - mid))
        lo = hi = i
        while lo > 0 and low[lo - 1]:
            lo -= 1
        while hi < n - 1 and low[hi + 1]:
            hi += 1
        hole = (hi - lo + 1) * WIN_S * 1000
    else:
        hole = 0.0
    d = np.abs(np.diff(near, axis=0)).max(axis=1)
    usual = float(np.percentile(d, 99)) + 1e-9
    m = c - a
    step = float(d[max(0, m - int(0.06 * rate)): m + int(0.06 * rate)].max()) / usual
    h = int(0.5 * rate)
    side = [k.db(float(np.sqrt(np.mean(s ** 2)))) for s in (near[max(0, m - h - int(0.06 * rate)): m - int(0.06 * rate)], near[m + int(0.06 * rate): m + int(0.06 * rate) + h])]
    return {"hole_ms": round(hole), "depth_db": round(around - float(e[max(0, mid - 20): mid + 20].min()), 1), "step": round(step, 1), "jump_db": round(abs(side[0] - side[1]), 1)}


def joints(folder: Path) -> list[dict]:
    out = []
    for r in json.loads((folder / "loops.json").read_text()):
        x = np.fromfile(folder / f"{r['name']}.f32", dtype="<f4").reshape(-1, 2)
        one = x[: int(r["length_s"] * r["rate"])]
        out.append(r | joint(x, r["rate"], r["length_s"]) | {"lufs": round(k.lufs(one), 1), "repeat": round(k.repeat_strength(one), 2)})
    return out


if __name__ == "__main__":
    if sys.argv[1:2] == ["joints"]:
        print("| Loop | s | LUFS | hole ms | depth dB | step | jump dB | repeat |\n| --- | --- | --- | --- | --- | --- | --- | --- |")
        for j in joints(Path(sys.argv[2])):
            print(f"| {j['name']} | {j['length_s']:.1f} | {j['lufs']} | {j['hole_ms']} | {j['depth_db']} | {j['step']} | {j['jump_db']} | {j['repeat']} |")
    else:
        t = levels(json.loads(LEVELS.read_text(encoding="utf-8"))["lufs"] if "--new" in sys.argv else None)
        LEVELS.write_text(json.dumps({"_doc": "LUFS of every shipped sound, for HeardGauge. Made by tools/audio_audit/heard_files.py levels.", "lufs": t}, indent=1) + "\n", encoding="utf-8", newline="\n")
        print(f"{len(t)} files, {min(t.values())} to {max(t.values())} LUFS")
