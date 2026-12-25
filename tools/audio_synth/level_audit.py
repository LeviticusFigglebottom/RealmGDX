#!/usr/bin/env python3
"""Every shipped sound held to the plan (data/audio/mix.json, levels_lufs): loudness by kind, true peak, clicks at the ends,
the joint of a loop. A file of ours outside the plan is an error; the studio's older files are not ours to change and are
listed as `old` (docs/cloud/CLOUD_BRIEF_AU.md, hard limits).

    python tools/audio_synth/level_audit.py [--root .] [--out report.md] [--only prefix ...]      exit 1 on an error
"""
from __future__ import annotations

import argparse
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import au_kit as k  # noqa: E402

FOLDER = {"music": "music", "amb": "amb", "loop": "sfx", "sfx": "sfx"}
CLICK = 0.02                 # a one-shot that begins or ends above this share of full scale clicks
LANES = ("moment_sounds.json", "voice_sounds.json", "place_sounds.json", "people_sounds.json", "score_sounds.json", "deed_sounds.json")      # the manifests held to the plan


def faults(x: np.ndarray, kind: str, plan: dict) -> tuple[dict, list[str]]:
    lo, hi, top = plan[kind]
    m = k.measure(x, kind in ("amb", "loop"))
    out = []
    if not lo <= m["lufs"] <= hi:
        out.append(f"loudness {m['lufs']} outside {lo} to {hi}")
    if m["peak_db"] > top + 0.05:
        out.append(f"true peak {m['peak_db']} above {top}")
    if kind in ("amb", "loop"):
        if not k.loop_ok(x):
            out.append(f"joint: step {m['step']}, jump {m['jump_db']} dB")
    else:
        n = 32
        head, tail = float(np.max(np.abs(x[:n // 8]))), float(np.max(np.abs(x[-n:])))
        if head > CLICK * 4 or tail > CLICK:
            out.append(f"click: begins at {head:.3f}, ends at {tail:.3f}")
    return m, out


def one(job: tuple) -> tuple:
    name, kind, path, ours, plan = job
    m, bad = faults(k.read(path), kind, plan)
    return name, kind, ours, m, bad


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--out")
    ap.add_argument("--only", nargs="*")
    ap.add_argument("--jobs", type=int, default=min(4, os.cpu_count() or 2))
    a = ap.parse_args(argv)
    root = Path(a.root)
    plan = json.loads((root / "data/audio/mix.json").read_text(encoding="utf-8"))["levels_lufs"]
    jobs = []
    for man in sorted((root / "game/audio").glob("*sounds.json")):
        for e in json.loads(man.read_text(encoding="utf-8"))["sounds"]:
            if a.only and not e["name"].startswith(tuple(a.only)):
                continue
            jobs.append((e["name"], e["kind"], str(root / "game/audio" / FOLDER[e["kind"]] / f"{e['name']}.{e.get('ext', 'mp3')}"), man.name in LANES, plan))
    with ProcessPoolExecutor(a.jobs) as pool:
        rows = list(pool.map(one, jobs, chunksize=4))
    errors = [r for r in rows if r[2] and r[4]]
    old = [r for r in rows if not r[2] and r[4]]
    lines = ["| Cue | Kind | Whose | s | LUFS | Peak dB | Joint step | Joint dB | Against the plan |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
    for name, kind, ours, m, bad in sorted(rows):
        lines.append(f"| {name} | {kind} | {'AU' if ours else 'old'} | {m['s']} | {m['lufs']} | {m['peak_db']} | {m.get('step', '')} | {m.get('jump_db', '')} | {'; '.join(bad)} |")
    if a.out:
        Path(a.out).write_text("\n".join(lines) + "\n", encoding="utf-8")
    for name, _, _, _, bad in errors:
        print(f"ERROR {name}: {'; '.join(bad)}")
    print(f"level_audit: {len(rows)} files, {sum(r[2] for r in rows)} held to the plan, {len(errors)} errors, {len(old)} older files outside it (not changed)")
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
