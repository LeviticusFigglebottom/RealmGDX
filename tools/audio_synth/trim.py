#!/usr/bin/env python3
"""The older files (game/audio/sounds.json) lie up to 65 dB apart and are not ours to change. This writes what the bank
adds when it plays one (data/audio/mix.json, trim_db), so that each kind of sound comes to its place in the order of
importance: a blow above the swing, a spell above both, a coin and a click under what is said.

    python3 tools/audio_synth/trim.py            writes trim_db
    python3 tools/audio_synth/trim.py --check    exit 1 when the table is not what the files and TARGETS say
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import au_kit as k  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
MIX = ROOT / "data/audio/mix.json"
# The first that fits counts. LUFS at one step's distance, as the made files of the people's layer are laid.
TARGETS = [("ui_", -26.0), ("coin", -26.0), ("page_turn", -30.0), ("wpn_swing", -25.0), ("wpn_", -20.0), ("combat_parry", -18.0), ("clang_", -18.0),
           ("hit_", -19.0), ("spell_", -16.0), ("matter_", -18.0), ("actor_", -19.0), ("groan", -22.0), ("cheer", -20.0), ("cough", -26.0), ("laugh", -23.0),
           ("trader_hum", -25.0), ("step_", -29.0), ("land_", -21.0), ("door_", -23.0), ("impact_", -19.0), ("thud_", -21.0), ("bone_", -20.0)]
NEAR = 1.5                   # what is nearer to its target than this is left as it is
MOST, LEAST = 14.0, -20.0    # beyond +14 dB only the file's own noise comes up: step_wood_3 is nothing and stays nothing
TOP_DB = -1.0
VOICE = -5.0                 # a bark comes out of ProceduralFoley at about -17: speech is heard by making room, not by shouting


def target(name: str) -> float | None:
    return next((t for head, t in TARGETS if name.startswith(head)), None)


def trim(name: str, lufs: float, peak: float) -> float:
    """What is added to a file of this loudness and true peak; 0 when it lies well or has no target."""
    to = target(name)
    if to is None or abs(to - lufs) < NEAR:
        return 0.0
    up = min(MOST, TOP_DB - peak)
    return round(max(LEAST, min(max(0.0, up), to - lufs)), 1)


def table() -> dict:
    out = {"voice": VOICE}
    for row in json.loads((ROOT / "game/audio/sounds.json").read_text(encoding="utf-8"))["sounds"]:
        if row["kind"] != "sfx" or target(row["name"]) is None:
            continue
        f = next((p for p in (ROOT / "game/audio/sfx" / f"{row['name']}.{e}" for e in ("ogg", "wav", "mp3")) if p.exists()), None)
        if f is None:
            continue
        x = k.read(f)
        t = trim(row["name"], k.lufs(x), k.peak_db(x))
        if t:
            out[row["name"]] = t
    return out


def main() -> int:
    s = MIX.read_text(encoding="utf-8")
    new = table()
    if "--check" in sys.argv[1:]:
        old = json.loads(s).get("trim_db", {})
        off = [n for n in set(old) | set(new) if abs(old.get(n, 0.0) - new.get(n, 0.0)) > 0.3]
        print("trim_db is as the files are" if not off else f"trim_db is stale for {sorted(off)[:8]}: run tools/audio_synth/trim.py")
        return int(bool(off))
    row = '"trim_db": ' + json.dumps(new)
    s = re.sub(r'"trim_db": \{[^}]*\}', row, s) if '"trim_db"' in s else s.rstrip()[:-1].rstrip() + ",\n  " + row + "\n}\n"
    json.loads(s)
    MIX.write_text(s, encoding="utf-8", newline="\n")
    print(len(new), "cues trimmed;", {n: v for n, v in list(new.items())[:12]})
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
