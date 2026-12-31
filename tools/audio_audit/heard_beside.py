"""Does what the game asks for come through beside the music and the rain? Measured, not heard.

    python3 tools/audio_audit/heard_beside.py [--root .] [--out report.md]          exit 1 when a sound is missing or drowned

Rows: game/audio/tests/heard_beside/*.json, {"rows": [{"when", "at_m", "beside": ["music", "rain"], "why"}]}. `when` is a row of
data/audio/deeds.json; or `cue`, `db`, `reach` stand in the row itself for a sound another layer plays. More, when wanted:
  "music": "fight"        the piece that plays then (default: every piece of PIECES must be passed)
  "roof": true            the rain is the one on the roof
  "need_db": 6            how far it must stand out (default NEED_DB)

The cue as it reaches the ear: its file, the bank's trim, the row's dB, and Godot's own law for the pool's players (unit size
2.5 m, inverse distance, the taper to `reach`, the shelf above 5 kHz). Its loudest FRAME_S against the masker's usual loud
frame (LOUD of them are quieter), in thirds of an octave. It comes through when in WIDE bands side by side it stands
`need_db` over the masker, or, for a bell and what else is one tone, in a single band TONE_DB more. Of a cue with several files the weakest counts. The mix desk's room for danger is not reckoned
in, so the figure is on the careful side out of a fight; walls and the player's own sliders are not in it either.
"""
from __future__ import annotations

import argparse
import json
import math
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "audio_synth"))
import au_kit as k  # noqa: E402

UNIT_M, SHELF_HZ, SHELF_DB = 2.5, 5000.0, -24.0
FRAME_S = 0.1
LOUD = 0.9
WIDE = 3
TONE_DB = 6.0
OWN_DB = 15.0                  # only bands that carry the cue: this near to its strongest. A hiss at 12 kHz over a music that ends there is no proof
ROOM_DB = -66.0                # a band of the masker is never taken for quieter: a living room and the ear's own threshold
NEED_DB = 3.0
PIECES = ("fight", "town", "home", "wild", "road_day", "dungeon")
CENTRES = 1000.0 * 2.0 ** (np.arange(-14, 13) / 3.0)            # 39 Hz to 16 kHz
RAIN = {False: (("pl_rain_steady", 0.0), ("pl_rain_leaf", -1.0)), True: (("pl_rain_roof", 0.0),)}


def spectrum(x: np.ndarray) -> np.ndarray:
    """Frames by thirds of an octave: power of both ears together."""
    y = k.stereo(np.asarray(x, dtype=np.float64))
    n = int(FRAME_S * k.SR)
    if y.shape[0] < n:
        y = np.vstack((y, np.zeros((n - y.shape[0], 2))))
    hop = n // 2
    at = np.arange(0, y.shape[0] - n + 1, hop)
    win = np.hanning(n)
    f = np.fft.rfftfreq(n, 1.0 / k.SR)
    edge = np.append(CENTRES * 2 ** (-1 / 6), CENTRES[-1] * 2 ** (1 / 6))
    where = np.digitize(f, edge) - 1
    out = np.zeros((at.size, CENTRES.size))
    for i, a in enumerate(at):
        p = np.sum(np.abs(np.fft.rfft(y[a:a + n] * win[:, None], axis=0)) ** 2, axis=1) * 2.0 / (n * float(np.sum(win ** 2)))
        out[i] = np.bincount(where[(where >= 0) & (where < CENTRES.size)], p[(where >= 0) & (where < CENTRES.size)], CENTRES.size)
    return out


def loudest(p: np.ndarray) -> np.ndarray:
    return p[int(np.argmax(np.sum(p, axis=1)))]


def steady(p: np.ndarray) -> np.ndarray:
    return np.quantile(p, LOUD, axis=0)


def way(dist: float, reach: float) -> np.ndarray:
    """What the way to the ear takes, in dB a band."""
    if reach > 0 and dist >= reach:
        return np.full(CENTRES.size, -200.0)
    db = min(3.0, -20.0 * math.log10(max(dist, 0.01) / UNIT_M))
    lin = 10 ** (db / 20.0) * (1.0 - dist / reach if reach > 0 else 1.0)
    return 20.0 * math.log10(lin) + (CENTRES >= SHELF_HZ) * (1.0 - min(1.0, lin)) * SHELF_DB


def stands_out(cue: np.ndarray, mask: np.ndarray) -> float:
    """dB by which the best WIDE bands side by side (the weakest of them counting), or one band less TONE_DB, stand over the masker."""
    c = 10 * np.log10(np.maximum(cue, 1e-14))
    d = c - np.maximum(10 * np.log10(np.maximum(mask, 1e-14)), ROOM_DB)
    d[c < np.max(c) - OWN_DB] = -99.0
    return float(max(np.max(d) - TONE_DB, max(np.min(d[i:i + WIDE]) for i in range(d.size - WIDE + 1))))


def files_of(audio: Path, cue: str) -> list[Path]:
    """The files the bank picks from: `cue` itself, or cue_1, cue_2 ..."""
    pat = re.compile(re.escape(cue) + r"(_\d+)?\.(ogg|mp3|wav)$")
    return sorted(f for d in ("sfx", "amb") for f in (audio / d).glob(cue + "*") if pat.fullmatch(f.name))


@lru_cache(maxsize=None)
def frames(path: str) -> np.ndarray:
    return spectrum(k.read(path))


def scaled(p: np.ndarray, db: float) -> np.ndarray:
    return p * 10 ** (db / 10.0)


class Bench:
    def __init__(self, root: Path) -> None:
        self.audio = root / "game" / "audio"
        self.deeds = json.loads((root / "data/audio/deeds.json").read_text("utf-8"))
        self.trim = json.loads((root / "data/audio/mix.json").read_text("utf-8")).get("trim_db", {})
        self.gain = json.loads((root / "data/audio/score.json").read_text("utf-8"))["gain_db"]

    def rain(self, roof: bool) -> np.ndarray:
        return sum(scaled(steady(frames(str(self.audio / "amb" / f"{c}.ogg"))), db) for c, db in RAIN[roof])

    def music(self, piece: str) -> dict[str, np.ndarray]:
        """Each file of a piece by itself (a town's music is its people's)."""
        got = sorted((self.audio / "music").glob(f"sc_{piece}*.ogg")) if piece == "town" else [self.audio / "music" / f"sc_{piece}.ogg"]
        db = float(self.gain.get(piece, self.gain["_default"]))
        return {f"music {f.stem[3:]}": scaled(steady(frames(str(f))), db) for f in got}

    def row(self, r: dict) -> dict:
        when = r.get("when", r.get("cue", "?"))
        deed = self.deeds.get(r["when"]) if "when" in r else [r["cue"], r.get("db", 0.0), r["reach"]]
        out = {"when": when, "at_m": r["at_m"], "faults": [], "over": {}}
        if not isinstance(deed, list) or len(deed) < 3:
            out["faults"].append("no row in deeds.json")
            return out
        cue, db, reach = str(deed[0]), float(deed[1]), float(deed[2])
        out["cue"] = cue
        got = files_of(self.audio, cue)
        if not got:
            out["faults"].append(f"no file for {cue}")
            return out
        ear = [scaled(loudest(frames(str(f))), db + float(self.trim.get(f.stem, self.trim.get(cue, 0.0)))) * 10 ** (way(float(r["at_m"]), reach) / 10.0) for f in got]
        maskers = {}
        for m in r.get("beside", []):
            if m == "music":
                for piece in [r["music"]] if "music" in r else PIECES:
                    maskers |= self.music(piece)
            elif m == "rain":
                maskers["rain on the roof" if r.get("roof") else "rain"] = self.rain(bool(r.get("roof")))
            else:
                out["faults"].append(f"unknown masker {m}")
        if not maskers:
            out["faults"].append("nothing to hear it beside")
        need = float(r.get("need_db", NEED_DB))
        overs = {name: min(stands_out(e, mask) for e in ear) for name, mask in maskers.items()}
        towns = sorted((v, n) for n, v in overs.items() if n.startswith("music town_"))
        for name, over in overs.items():
            if name.startswith("music town_") and name != towns[0][1]:
                continue                                       # of ten peoples' music the hardest is told
            out["over"][name] = round(over, 1)
            if over < need:
                out["faults"].append(f"{name}: {over:.1f} dB, {need:.0f} wanted")
        return out


def rows_of(root: Path) -> list[dict]:
    out = []
    for f in sorted((root / "game/audio/tests/heard_beside").glob("*.json")):
        out += [r | {"part": f.stem} for r in json.loads(f.read_text("utf-8"))["rows"]]
    return out


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", type=Path, default=ROOT)
    ap.add_argument("--out", type=Path, help="write the table here")
    a = ap.parse_args(argv)
    rows = rows_of(a.root)
    if not rows:
        print("heard_beside: no rows")
        return 1
    with ProcessPoolExecutor() as pool:
        got = list(pool.map(Bench(a.root).row, rows, chunksize=8))
    text = ["| Asked for | Sound | At m | Stands over, dB | Faults |", "| --- | --- | --- | --- | --- |"]
    text += [f"| {g['when']} | {g.get('cue', '')} | {g['at_m']} | {', '.join(f'{n} {v}' for n, v in g['over'].items())} | {'; '.join(g['faults'])} |" for g in got]
    if a.out:
        a.out.write_text("\n".join(text) + "\n", "utf-8", newline="\n")
    bad = [g for g in got if g["faults"]]
    for g in bad:
        print(f"FAULT {g['when']} ({g.get('cue', '?')}) at {g['at_m']} m: {'; '.join(g['faults'])}")
    print(f"heard_beside: {len(got)} rows, {len(bad)} faults")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
