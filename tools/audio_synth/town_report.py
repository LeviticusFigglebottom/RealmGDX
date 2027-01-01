#!/usr/bin/env python3
"""What a walk through a town sounds like, in numbers (game/tools/audio/town_walk.gd wrote it). Nobody has to listen.

    python tools/audio_synth/town_report.py DIR [DIR2 ...] [--md OUT.md]        one column a walk, side by side
    python tools/audio_synth/town_report.py DIR --cut cut.json --out docs/sheet  a listening sheet cut from the walks
        cut.json: {"title": .., "note": .., "rows": [[DIR or "", town, second, seconds, what is to be heard], ..]}

A source: a player whose sound stands above -62 LUFS at his ear, by HeardGauge's estimate. A made-up voice: a throat without
words, alone or by the dozen, in a loop as well. Without a body: no person that is drawn stands within 2.2 m of it, or it
has no place at all.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import au_kit as k  # noqa: E402
from play_sheet import clicks  # noqa: E402

BACKGROUND = ("bed", "music")
GONE_M = 10.0
SEEN_M = 15.0                  # a stag that roars forty metres off in a wood need not be there to be seen; one beside him must


def looks(path: Path) -> list[dict]:
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


def pct(a: float, b: float) -> float:
    return round(100.0 * a / b, 1) if b else 0.0


def many(ns: list[int]) -> str:
    return f"{np.mean(ns):.1f} / {np.percentile(ns, 95):.0f} / {max(ns)}" if ns else "-"


def has_body(s: dict) -> bool:
    return bool(s.get("body", False))


def sums(rows: list[dict]) -> dict:
    """The numbers of one walk's looks; those under a talk are counted apart."""
    out: dict = {}
    walk = [r for r in rows if not r["talk"]]
    talk = [r for r in rows if r["talk"]]
    voice = [s for r in walk for s in r["on"] if s["k"] == "voice"]
    out["looks, s"] = f"{len(rows)}, {rows[-1]['t'] - rows[0]['t']:.0f}" if rows else "0"
    out["sources at once: mean / 95 of 100 / most"] = many([len(r["on"]) for r in walk])
    out["without beds and music"] = many([sum(s["k"] not in BACKGROUND for s in r["on"]) for r in walk])
    out["made-up voices at once"] = many([sum(s["k"] == "voice" for s in r["on"]) for r in walk])
    out["% of the time a made-up voice sounds"] = pct(sum(any(s["k"] == "voice" for s in r["on"]) for r in walk), len(walk))
    out["% of the made-up voices without a body"] = pct(sum(not has_body(s) for s in voice), len(voice))
    placed = [s for s in voice if "me" in s]
    out["farthest made-up voice from him, m"] = max((s["me"] for s in placed), default=0.0)
    out["trades at once (work, by place)"] = many([len({(round(s["m"])) for s in r["on"] if s["k"] == "work"}) for r in walk])
    out["others' steps at once"] = many([sum(s["k"] == "step" and s.get("me", 0) > 1.5 for s in r["on"]) for r in walk])
    out["kinds under a talk"] = ", ".join(sorted({s["k"] for r in talk[4:] for s in r["on"]})) or ("nothing" if talk else "no talk")
    by: dict[str, int] = {}
    for r in walk:
        for s in r["on"]:
            by[s["c"].rstrip("0123456789").rstrip("_")] = by.get(s["c"].rstrip("0123456789").rstrip("_"), 0) + 1
    beasts = [s for r in walk for s in r["on"] if s["k"] == "beast" and s.get("me", 99.0) <= SEEN_M]
    out["% of the beasts' voices and steps within 15 m without a body"] = pct(sum(not has_body(s) for s in beasts), len(beasts))
    out["covered by the rest, % of a kind's looks (mostly by)"] = ", ".join(f"{key} {v:.0f}{f' ({c})' if c else ''}" for key, (v, c) in covers(walk).items())
    out["most often"] = ", ".join(f"{c} {pct(n, len(walk)):.0f}%" for c, n in sorted(by.items(), key=lambda q: -q[1])[:12])
    return out


def bands_of(cue: str, sfx: Path = Path(__file__).resolve().parents[2] / "game" / "audio") -> np.ndarray | None:
    """The cue's shape in thirds of an octave, its whole at 0 dB; None when it is no file (a player with a stream of its own)."""
    if cue not in _BANDS:
        sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "audio_audit"))
        import heard_beside as hb
        f = next((q for d in ("sfx", "amb", "music") for q in sorted((sfx / d).glob(f"{cue}*")) if q.suffix in (".ogg", ".mp3", ".wav")), None)
        e = None if f is None else np.mean(hb.spectrum(k.read(f)[: 12 * k.SR]), axis=0)
        _BANDS[cue] = None if e is None else e / max(1e-12, float(e.sum()))
    return _BANDS[cue]


_BANDS: dict[str, np.ndarray | None] = {}
UNDER_DB = 3.0                 # a source is covered when in no band of its own it stands so far over all the others together


def covers(rows: list[dict]) -> dict:
    """What covers what, look by look: of each kind of source that stands at a place, in how many of its looks it is covered by the rest,
    and by which cue most of all. By the loudness at his ear and the shape of the files; it says nothing of a sound that swells and sinks."""
    n: dict[str, int] = {}
    under: dict[str, int] = {}
    by: dict[str, dict[str, int]] = {}
    for r in rows:
        on = [(s, b) for s in r["on"] if (b := bands_of(s["c"])) is not None]
        if len(on) < 2:
            continue
        p = np.array([b * 10 ** (s["db"] / 10) for s, b in on])
        base = np.array([s["c"].rstrip("0123456789").rstrip("_") for s, _ in on])
        for i, (s, b) in enumerate(on):
            if s["k"] in BACKGROUND or "m" not in s:
                continue
            own = b > b.max() * 10 ** -1.5
            n[s["k"]] = n.get(s["k"], 0) + 1
            others = base != base[i]                                       # (the stroke before it, of the same bell, covers nothing)
            if not others.any():
                continue
            if np.max(p[i][own] / np.maximum(p[others][:, own].sum(axis=0), 1e-15)) < 10 ** (UNDER_DB / 10):
                under[s["k"]] = under.get(s["k"], 0) + 1
                rest = p[:, own].sum(axis=1)
                rest[~others] = 0
                c = on[int(np.argmax(rest))][0]["c"]
                by.setdefault(s["k"], {})[c] = by.setdefault(s["k"], {}).get(c, 0) + 1
    return {key: (pct(under.get(key, 0), n[key]), max(by[key], key=lambda c: by[key][c]) if key in by else "") for key in sorted(n)}


def loud(path: Path) -> dict:
    x = k.read(path)
    n = 3 * k.SR
    short = [k.lufs(x[i: i + n]) for i in range(0, x.shape[0] - n, n)]
    c = clicks(x)
    return {"loudness, LUFS": round(k.lufs(x), 1), "3 s windows: 10 / 50 / 90 of 100, LUFS": " / ".join(f"{np.percentile(short, q):.1f}" for q in (10, 50, 90)),
            "true peak, dB": round(k.peak_db(x), 1), "clicks": len(c)}


def faults(rows: list[dict]) -> list[str]:
    """What the order of 31 December forbids, look by look."""
    out = []
    quiet_since = None
    for r in rows:
        v = [s for s in r["on"] if s["k"] == "voice"]
        if len(v) > 2:
            out.append(f"{r['t']:.1f} s: {len(v)} made-up voices at once")
        for s in v:
            if not has_body(s):
                out.append(f"{r['t']:.1f} s: {s['c']} with no body at it")
            elif s["me"] > GONE_M + 0.5:
                out.append(f"{r['t']:.1f} s: {s['c']} {s['me']} m from him")
        quiet_since = (quiet_since if quiet_since is not None else r["t"]) if r["talk"] else None
        if quiet_since is not None and r["t"] - quiet_since > 1.0:
            out += [f"{r['t']:.1f} s: {s['c']} under a talk" for s in r["on"] if s["k"] in ("voice", "work", "step", "door")]
    return out


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("folders", nargs="+", type=Path)
    ap.add_argument("--md", type=Path)
    ap.add_argument("--cut", type=Path)
    ap.add_argument("--out", type=Path)
    a = ap.parse_args(argv)
    if a.cut:
        doc = json.loads(a.cut.read_text(encoding="utf-8"))
        rows = []
        for folder, town, at, seconds, say in doc["rows"]:
            x = k.read(Path(folder or a.folders[0]) / f"walk_{town}.wav")[int(at * k.SR): int((at + seconds) * k.SR)].copy()
            n = min(int(0.25 * k.SR), x.shape[0] // 2)
            ramp = np.sin(np.linspace(0, np.pi / 2, n))[:, None] ** 2
            x[:n] *= ramp
            x[-n:] *= ramp[::-1]
            rows.append({"x": x, "say": say, "gap": 0.6})
        print(k.sheet(rows, a.out, doc["title"], doc.get("note", "")))
        return 0
    cols: dict[str, dict] = {}
    for folder in a.folders:
        for f in sorted(folder.glob("walk_*.jsonl")):
            rows = looks(f)
            bad = faults(rows)
            cols[f"{folder.name}, {f.stem[5:]}"] = sums(rows) | (loud(f.with_suffix(".wav")) if f.with_suffix(".wav").exists() else {}) | {"looks against the order": len(bad)}
            for line in bad[:6]:
                print(f"{folder.name} {f.stem}: {line}", file=sys.stderr)
    keys = list(dict.fromkeys(key for c in cols.values() for key in c))
    text = "| | " + " | ".join(cols) + " |\n| --- |" + " --- |" * len(cols) + "\n" + "\n".join(f"| {key} | " + " | ".join(str(c.get(key, "")) for c in cols.values()) + " |" for key in keys) + "\n"
    print(text)
    if a.md:
        a.md.write_text(text, encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
