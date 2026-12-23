#!/usr/bin/env python3
"""Three places over a day: the logs of heard_session.gd scen=round3 as one table and one picture (hour by place).

    python tools/audio_synth/day_table.py DIR [DIR ..] [--names before,after] [--png docs/x.png] [--md docs/x.md]
Each DIR holds heard_round3_<place>_<hour>.json, already measured and judged by data/audio/day_rule.json in the run itself;
the DIRs stand side by side in the picture. Beside a recording (rec=1) the scene's loudness is added. Exit 1 when a sample of
the last DIR lies outside the rule.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

PLACES = [("square", "the square"), ("wood", "a wood"), ("under", "the barrow"), ("site", "a dungeon of the country")]
ROWS = [("gap_s", "Longest time without an event, s", "{:.0f}"), ("bare", "Nothing but the bed, % of the time", "{:.0f}"),
        ("at_once", "Sounds audible at once (95 of 100)", "{:.0f}"), ("front", "Voices asking for the ear at once (95 of 100)", "{:.0f}")]
WORDS = {"gap_s": ("dead",), "bare": ("busy", "empty", "no rest"), "at_once": ("sounds audible",), "front": ("voices ask",)}
BLUES = ["#f3f8fe", "#86b6ef", "#2a78d6"]
INK, SOFT, BAD = "#0b0b0b", "#52514e", "#d03b3b"


def load(folder: Path) -> list[dict]:
    out = []
    for f in sorted(folder.glob("heard_round3_*_[0-9][0-9].json")):
        d = json.loads(f.read_text(encoding="utf-8"))
        d.pop("trace", None)
        d["measured"].pop("starts", None)
        out.append(d)
    order = [p for p, _ in PLACES]
    return sorted(out, key=lambda d: (order.index(d["place"]), d["hour"]))


def loudness(folder: Path) -> dict[str, float]:
    """scene -> LUFS, from the recordings that lie there."""
    marks = [f for f in folder.glob("heard_round3_*_scenes.json") if f.with_name(f.name.replace("_scenes.json", ".wav")).exists()]
    if not marks:
        return {}
    import play_sheet
    out = {}
    for f in marks:
        for name, x in play_sheet.scenes(folder, f.name[6:-12]):
            if x.shape[0] > play_sheet.k.SR:
                out[name] = round(play_sheet.k.lufs(x), 1)
    return out


def table(rows: list[dict], loud: dict[str, float]) -> str:
    names = dict(PLACES)
    o = ["| Place | Hour | Longest gap s | Longest rest s | Bed alone % | Events a minute | Audible at once (95 / top) | Asking for the ear (95 / top) | Music % | LUFS | Outside the rule |",
         "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
    for d in rows:
        m = d["measured"]
        o.append(f"| {names[d['place']]} | {int(d['hour']):02d} | {m['gap_s']:.1f} | {m['rest_s']:.1f} | {100 * m['bare']:.0f} | {m['events_min']:.0f} | {m['at_once']:.0f} / {m['at_once_top']:.0f} | "
                 f"{m['front']:.0f} / {m['front_top']:.0f} | {100 * m['music']:.0f} | {loud.get('%s %02d' % (d['place'], d['hour']), '')} | {'; '.join(d['outside'])} |")
    return "\n".join(o) + "\n"


def picture(sets: list[tuple[str, list[dict]]], path: Path) -> None:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.colors import LinearSegmentedColormap
    cmap = LinearSegmentedColormap.from_list("b", BLUES)
    here = [p for p, _ in PLACES if any(d["place"] == p for _, rows in sets for d in rows)]
    hours = sorted({int(d["hour"]) for _, rows in sets for d in rows})
    fig, axes = plt.subplots(len(ROWS), len(sets), figsize=(1.6 + 5.2 * len(sets), 0.6 + len(ROWS) * (0.75 + 0.42 * len(here))), squeeze=False, facecolor="#fcfcfb")
    for i, (key, title, fmt) in enumerate(ROWS):
        k = 100.0 if key == "bare" else 1.0
        top = max(k * d["measured"][key] for _, rows in sets for d in rows) or 1.0
        for j, (name, rows) in enumerate(sets):
            ax = axes[i][j]
            for d in rows:
                x, y, v = hours.index(int(d["hour"])), here.index(d["place"]), k * d["measured"][key]
                bad = any(o_.startswith(w) or w in o_ for o_ in d["outside"] for w in WORDS[key])
                ax.add_patch(plt.Rectangle((x + .04, y + .05), .92, .9, facecolor=cmap(v / top), edgecolor=BAD if bad else "none", linewidth=2.2))
                ax.text(x + .5, y + .5, fmt.format(v) + (" !" if bad else ""), ha="center", va="center", fontsize=10, color="white" if v / top > .8 else INK, fontweight="bold" if bad else "normal")
            ax.set_xlim(0, len(hours))
            ax.set_ylim(len(here), 0)
            ax.set_xticks([h + .5 for h in range(len(hours))], [f"{h:02d}" for h in hours])
            ax.set_yticks([y + .5 for y in range(len(here))], [dict(PLACES)[p] for p in here] if j == 0 else [""] * len(here))
            ax.tick_params(length=0, colors=SOFT, labelsize=9)
            for s in ax.spines.values():
                s.set_visible(False)
            ax.set_title(f"{title}" + (f": {name}" if len(sets) > 1 else ""), loc="left", fontsize=10, color=INK)
    fig.text(0.01, 0.005, "Across: hour of the day. A red frame with ! lies outside data/audio/day_rule.json for that place and hour. Measured, not heard.", fontsize=8.5, color=SOFT)
    fig.tight_layout(rect=(0, 0.025, 1, 1))
    path.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(path, dpi=110)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("folders", nargs="+", type=Path)
    ap.add_argument("--names", default="")
    ap.add_argument("--png", type=Path)
    ap.add_argument("--md", type=Path)
    a = ap.parse_args(argv)
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    names = a.names.split(",") if a.names else [f.name for f in a.folders]
    sets = [(n, load(f)) for n, f in zip(names, a.folders)]
    if not all(rows for _, rows in sets):
        print("day_table: a folder has no heard_round3_*.json", file=sys.stderr)
        return 2
    text = "\n".join(f"## {n}\n\n{table(rows, loudness(f))}" for (n, rows), f in zip(sets, a.folders))
    print(text)
    if a.md:
        a.md.write_text(text, encoding="utf-8", newline="\n")
    if a.png:
        picture(sets, a.png)
    return int(any(d["outside"] for d in sets[-1][1]))


if __name__ == "__main__":
    raise SystemExit(main())
