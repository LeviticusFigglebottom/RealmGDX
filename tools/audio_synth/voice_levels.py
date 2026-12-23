#!/usr/bin/env python3
"""Sets the `db` of every call in data/ai/animal_voices.json so that calls of one loudness class sound equally loud.

Each call names its class in `loud`; LOUD gives the class's loudness at 2.5 m (the bank's unit distance), and the
finished MP3s are measured, so a cue that is re-made keeps its place in the mix:
    python tools/audio_synth/voice_levels.py            (add --check to only compare)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from voice_report import decode, k_loudness, np

TABLE = Path("data/ai/animal_voices.json")
SFX = Path("game/audio/sfx")
LOUD = {"far": -14.0, "loud": -19.0, "call": -22.0, "small": -27.0, "soft": -31.0, "step": -35.0}


def cue_loudness(v: dict) -> float:
    each = []
    n = int(v.get("n", 1))
    for name in [f"{v['cue']}_{i + 1}" for i in range(n)] if n > 0 else [v["cue"]]:
        x = decode(SFX / f"{name}.mp3")
        env = np.sqrt(np.convolve(x ** 2, np.ones(441) / 441.0, "same"))
        on = np.nonzero(env > float(env.max()) * 10 ** (-35 / 20))[0]
        each.append(k_loudness(x[on[0]:on[-1] + 1]))
    return sum(each) / len(each)


def main() -> int:
    doc = json.loads(TABLE.read_text(encoding="utf-8"))
    off = []
    for sp, row in doc["species"].items():
        for kind, v in row.items():
            if isinstance(v, dict) and "cue" in v:
                want = round(min(0.0, LOUD[v["loud"]] - cue_loudness(v)), 1)
                if abs(want - float(v.get("db", 99.0))) > 0.25:
                    off.append(f"{sp}/{kind}: {v.get('db')} -> {want}")
                    v["db"] = want
    if "--check" in sys.argv:
        print("\n".join(off) or "levels agree with the cues")
        return 1 if off else 0
    head = {k: v for k, v in doc.items() if k != "species"}
    lines = [json.dumps(head, indent=2, ensure_ascii=False)[:-2] + ',\n  "species": {']
    names = list(doc["species"])
    for sp in names:
        rows = [f'      {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}' for k, v in doc["species"][sp].items()]
        lines.append(f'    {json.dumps(sp)}: {{\n' + ",\n".join(rows) + "\n    }" + ("," if sp != names[-1] else ""))
    TABLE.write_text("\n".join(lines) + "\n  }\n}\n", encoding="utf-8", newline="\n")
    print(f"{len(off)} levels set")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
