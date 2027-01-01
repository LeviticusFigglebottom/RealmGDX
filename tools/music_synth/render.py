"""Plays the scores: python3 tools/music_synth/render.py [home road_day ...] [--all] [--calibrate] [--wav DIR]

Reads data/music, writes game/audio/music/sc_<id>.ogg and game/audio/score_sounds.json (with the bar lines of each file,
in milliseconds). The same score and the same seed give the same samples, to the bit, on the same numpy and scipy.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from dataclasses import replace
from pathlib import Path

import numpy as np
from scipy import signal

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "audio_synth")]

import au_kit as k            # noqa: E402
import instruments as ins     # noqa: E402
import room as rm             # noqa: E402
import score as sc            # noqa: E402

SR = ins.SR
LEAD = 0.08                             # seconds before the first bar line
OUT = sc.ROOT / "game" / "audio" / "music"
MANIFEST = sc.ROOT / "game" / "audio" / "score_sounds.json"


def rng(*key: object) -> np.random.Generator:
    return np.random.default_rng(int.from_bytes(hashlib.sha256("|".join(str(v) for v in key).encode()).digest()[:8], "little"))


def every() -> list[str]:
    """Every piece the game has: a score, or a score as another people plays it (town@fjordfolk)."""
    return list(sc.common("plan")["pieces"])


def piece(name: str) -> sc.Piece:
    base, _, people = name.partition("@")
    doc = sc.load(base)
    if people:
        doc = sc.for_land(doc, people) if people in sc.common("lands")["lands"] else sc.for_people(doc, people)
    return sc.build(doc, name)


def file_of(name: str) -> str:
    return "sc_" + name.replace("@", "_")


def perform(p: sc.Piece, player: str) -> list[sc.Note]:
    """Hands, not a clock: a phrase swells and comes to rest, the first beat weighs more, nobody is quite on time."""
    seed = p.doc.get("seed", 1)
    r = rng(seed, p.id, player, "hands")
    mine = [replace(n) for n in p.notes if n.player == player]
    spec = sc.common("instruments")["instruments"][p.players[player]["instrument"]]
    is_drum = spec["kind"] == "drum"
    loose = float(p.players[player].get("loose_ms", 5.0 if is_drum else 9.0)) / 1000
    groups: dict[int, list[sc.Note]] = {}
    for n in mine:
        groups.setdefault(n.phrase, []).append(n)
    for g in groups.values():
        a, z = g[0].t, max(n.t + n.s for n in g)
        mid = float(np.mean([n.midi for n in g]))
        for n in g:
            x = (n.t - a) / max(0.1, z - a)
            n.vel *= 0.90 + 0.17 * math.sin(math.pi * min(1.0, x ** 0.85))
            if not is_drum and n.part == "tune":
                n.vel *= 1.0 + max(-0.12, min(0.16, 0.011 * (n.midi - mid)))
    wander, last_t, out = 0.0, -1.0, []
    for n in mine:
        if n.t != last_t:
            wander = 0.75 * wander + 0.5 * r.normal() * loose
            shift = wander + 0.45 * r.normal() * loose
            last_t = n.t
        at_beat = (n.at % p.bar) / p.beat
        n.vel *= 1.07 if at_beat == 0 else 1.0 if at_beat.denominator == 1 else 0.93
        n.vel = min(1.05, n.vel * (1.0 + 0.05 * r.normal()))
        n.t = max(0.0, n.t + LEAD + shift + (0.004 * r.random() if n.step is not None else 0.0))
        if n.grace and n.step is not None:                            # the note above, quickly, before it
            g = 0.075
            up = sc.semitones(n.step + 1, "", p.mode) - sc.semitones(n.step, "", p.mode)
            out.append(replace(n, t=n.t, s=g, midi=n.midi + up, vel=n.vel * 0.85, grace=False))
            n.t, n.s, n.slur, n.vel = n.t + g, max(0.05, n.s - g), True, n.vel * 0.95
        out.append(n)
    return out


def mix(p: sc.Piece, only: str = "") -> dict[str, np.ndarray]:
    """The dry players in their places and the room round them. Layers apart ("main", and what the score names)."""
    seed = p.doc.get("seed", 1)
    room = p.doc.get("room", "hall")
    wet = rm.ROOMS[room]["wet"]
    tail = max(rm.ROOMS[room]["t60"]) * 0.9 + 0.8
    total = int((LEAD + p.seconds + tail) * SR)
    ir = rm.impulse(room, rng("room", room))
    specs = sc.common("instruments")["instruments"]
    layers: dict[str, list[np.ndarray]] = {}
    for player, info in p.players.items():
        if only and player != only:
            continue
        notes = perform(p, player)
        if not notes:
            continue
        spec = dict(specs[info["instrument"]], **info.get("as", {}))
        y = ins.play(notes, total, spec, rng(seed, p.id, player, "strings"), rng("wood", info["instrument"]))
        gain = 10 ** (float(info.get("gain", 0.0)) / 20)
        pan = float(info.get("pan", 0.0))
        if y.ndim == 1:
            a = (pan + 1) * math.pi / 4
            y = np.column_stack((y * math.cos(a), y * math.sin(a)))
        y = y * gain
        far = float(info.get("far", 1.0))                              # 1 stands with the others, 2 at the back of the room
        dry, send = layers.setdefault(info.get("layer", "main"), [np.zeros((total, 2)), np.zeros((total, 2))])
        dry += y * min(1.0, 1.15 - 0.15 * far)
        send += y * wet * far
    out = {}
    for name, (dry, send) in layers.items():
        x = dry + signal.fftconvolve(send, ir, axes=0)[:total]
        x = signal.sosfilt(signal.butter(2, 32, "highpass", output="sos", fs=SR), x, axis=0)
        fade = int(0.9 * SR)
        x[-fade:] *= np.cos(np.linspace(0, math.pi / 2, fade))[:, None] ** 2
        out[name] = x
    return out


def soft(x: np.ndarray, top_db: float) -> np.ndarray:
    top = 10 ** (top_db / 20)
    knee = 0.62 * top
    a = np.abs(x)
    return np.where(a > knee, np.sign(x) * (knee + (top - knee) * np.tanh((a - knee) / (top - knee))), x)


def finish(p: sc.Piece, parts: dict[str, np.ndarray]) -> dict[str, np.ndarray]:
    """To the loudness of the plan; the layers by one and the same step, so that they fit when they lie together."""
    if p.doc.get("sign"):                                              # heard from one place: measured as the one channel it is written in
        parts = {n: np.repeat(np.mean(x, axis=1)[:, None], 2, axis=1) for n, x in parts.items()}
    want = float(p.doc.get("lufs", -23.0))
    top = float(p.doc.get("peak_db", -3.0))
    gain = 1.0
    for _ in range(5):
        whole = soft(parts["main"] * gain, top)
        d = want - k.lufs(whole)
        gain *= 10 ** (d / 20)
        if abs(d) < 0.05:
            break
    own = p.doc.get("layer_lufs", {})                                  # a layer may have a loudness of its own (a voice over any people's hands)
    out = {}
    for n, x in parts.items():
        y, over = x * gain, top if n == "main" else top - 1.0
        for _ in range(4 if n in own else 0):
            y = y * 10 ** ((own[n] - k.lufs(soft(y, over))) / 20)
        out[n] = soft(y, over)
    return out


def sound(name: str) -> tuple[sc.Piece, dict[str, np.ndarray]]:
    p = piece(name)
    return p, finish(p, mix(p))


def encode(x: np.ndarray, path: Path, mono: bool, rate: int, quality: float, spread: bool = True) -> int:
    path.parent.mkdir(parents=True, exist_ok=True)
    y = np.mean(x, axis=1)[:, None] * (math.sqrt(2.0) if spread else 1.0) if mono else x
    y = np.clip(y, -0.98, 0.98)
    pcm = np.round(y * 32767.0).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(y.shape[1]), "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-ar", str(rate), "-c:a", "libvorbis", "-q:a", str(quality), "-serial_offset", "7", str(path)],
                   input=pcm, check=True)
    return path.stat().st_size


def balance(name: str) -> list[tuple[str, str, float]]:
    """Section by section: by how many LU the tune stands above (or under) everything else together."""
    p = piece(name)
    whole = mix(p)
    every_ = sum(whole.values())
    alone: dict[str, np.ndarray] = {}
    out = []
    for sec, a, z in p.sections:
        who = {n.player for n in p.notes if n.part == "tune" and p.bar * a <= n.at < p.bar * z}
        if not who:
            continue
        for q in who - set(alone):
            alone[q] = sum(mix(p, q).values())
        i, j = int((p.bars[a] + LEAD) * SR), int((p.bars[z] + LEAD) * SR)
        tune = sum(alone[q] for q in who)[i:j]
        rest = every_[i:j] - tune
        out.append((sec, "+".join(sorted(who)), k.lufs(tune) - k.lufs(rest)))
    return out


def rows(p: sc.Piece, parts: dict[str, np.ndarray]) -> list[dict]:
    """The manifest's lines for this piece. Bars, exits and marks are for the voice of the score in the game."""
    out = []
    d = p.doc
    for layer, x in parts.items():
        name = file_of(p.id) + ("" if layer == "main" else "_" + layer)
        row = {"name": name, "kind": "music", "seconds": round(x.shape[0] / SR, 2), "prompt": f"{d['title']}: {d['about']}", "category": "score",
               "covers": [f"score:{p.id}" + ("" if layer == "main" else ":" + layer)], "ext": "ogg", "generator": "tools/music_synth/render.py"}
        if layer == "main":
            row["score"] = {"id": p.id, "mode": f"{d['tonic']} {d['mode']}", "meter": d["meter"], "beats_a_bar": int(p.bar / p.beat), "lufs": d.get("lufs", -23.0),
                            "bars_ms": [round((b + LEAD) * 1000) for b in p.bars], "exits": p.exits,
                            "marks": [[s, a, z] for s, a, z in p.sections], "layers": [n for n in parts if n != "main"]}
            sung = [n for n in p.notes if p.players[n.player]["instrument"].startswith("singer")]
            if sung:                                                   # when each sung line begins and ends: words can be shown with it
                one_ = sorted({n.phrase for n in sung})
                row["score"]["lines_ms"] = [[round((min(n.t for n in sung if n.phrase == q) + LEAD) * 1000), round((max(n.t + n.s for n in sung if n.phrase == q) + LEAD) * 1000)] for q in one_]
            if "loop" in d:                                            # from the end of one section back to the start of another
                a, z, e = d["loop"]
                row["score"]["loop"] = {"from": p.marks[a], "to": next(q for s, _, q in reversed(p.sections) if s == z), "end": p.marks[e]}
        out.append(row)
    return out


def make(name: str) -> tuple[str, list[dict], str]:
    p, parts = sound(name)
    plan = sc.common("plan")
    q = plan["encode"]
    told = []
    lines = rows(p, parts)
    for row, (layer, x) in zip(lines, parts.items()):
        mono = bool(p.doc.get("mono", False))
        size = encode(x, OUT / (row["name"] + ".ogg"), mono, q["rate"], q["quality_mono"] if mono else q["quality"])
        told.append(f"{row['name']}: {row['seconds']} s, {k.lufs(x):.1f} LUFS, peak {k.peak_db(x):.1f} dB, {size // 1024} KiB")
    return name, lines, "\n".join(told)


def calibrate() -> None:
    """Every instrument plays the same scale at mf; its trim brings that to -23 LUFS."""
    path = sc.DATA / "instruments.json"
    text = path.read_text(encoding="utf-8")
    doc = json.loads(text)
    import re
    import checks
    for name, spec in doc["instruments"].items():
        lo, hi = (checks.midi_of(v) for v in spec["range"])
        mid = (lo + hi) // 2
        notes = []
        for i, st in enumerate((0, 2, 4, 5, 7, 5, 4, 2, 0)):
            n = sc.Note(at=sc.Fr(i), dur=sc.Fr(1), step=0, vel=0.62)
            n.midi, n.t, n.s = mid - 3 + st, 0.1 + i * 0.6, 0.6
            if spec["kind"] == "drum":
                n.drum = "DTKTDTKTD"[i]
            notes.append(n)
        y = ins.play(notes, int(7 * SR), dict(spec, trim_db=0.0), rng("calibrate", name), rng("wood", name))
        trim = -23.0 - k.lufs(y)
        text = re.sub(r'("%s":\s*\{"kind": "\w+")(, "trim_db": [-\d.]+)?' % name, lambda m: f'{m[1]}, "trim_db": {trim:.1f}', text)
        print(name, round(trim, 1))
    path.write_text(text, encoding="utf-8", newline="\n")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--calibrate", action="store_true")
    ap.add_argument("--jobs", type=int, default=2)
    ap.add_argument("--balance", action="store_true", help="how far the tune stands above the others, section by section; writes nothing")
    a = ap.parse_args()
    if a.balance:
        with ProcessPoolExecutor(max_workers=a.jobs) as pool:
            names_ = a.names or every()
            for name, found in zip(names_, pool.map(balance, names_)):
                print(name, "  ".join(f"{s}({w}) {d:+.1f}" for s, w, d in found), flush=True)
        return 0
    if a.calibrate:
        calibrate()
        return 0
    names = every() if a.all else a.names
    have: dict[str, list[dict]] = {}
    if MANIFEST.exists():
        for row in json.loads(MANIFEST.read_text(encoding="utf-8"))["sounds"]:
            have.setdefault(row["covers"][0].split(":")[1], []).append(row)
    with ProcessPoolExecutor(max_workers=a.jobs) as pool:
        for name, lines, told in pool.map(make, names):
            have[name] = lines
            print(told, flush=True)
    order = [n for n in every() if n in have]
    text = ",\n".join("  " + json.dumps(r, ensure_ascii=False) for n in order for r in have[n])
    doc = "The score (tools/music_synth): pieces written in data/music and played by our own instruments. Taken in by score_voice.gd; bars_ms are the bar lines in the file, exits the bars at which a phrase has ended, loop from, to and end are bars."
    MANIFEST.write_text('{\n "_doc": ' + json.dumps(doc) + ',\n "sounds": [\n' + text + "\n ]\n}\n", encoding="utf-8", newline="\n")
    size = sum((OUT / (r["name"] + ".ogg")).stat().st_size for n in order for r in have[n])
    print(f"{sum(len(have[n]) for n in order)} files, {size / 1e6:.2f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
