"""The listening sheets: python3 tools/music_synth/sheets.py OUTDIR [motifs home dread war tavern peoples]

Each about two minutes, cut from the rendered files at their bar lines; the text beside it gives mode, form and notes.
"""
from __future__ import annotations

import json
import re
import sys
from fractions import Fraction as Fr
from pathlib import Path

import numpy as np

import render
import score as sc

k, SR = render.k, render.SR
ROWS = {r["name"]: r for r in json.loads(render.MANIFEST.read_text(encoding="utf-8"))["sounds"]}

ON = {"home": ("flute", 5, "D", "dorian", 88), "road": ("fiddle", 4, "G", "mixolydian", 130), "loss": ("choir", 4, "D", "aeolian", 66), "dread": ("low_fiddle", 3, "D", "phrygian", 63),
      "court": ("horn", 3, "F", "ionian", 92), "war": ("horn", 3, "D", "phrygian", 112), "holy": ("choir", 4, "D", "dorian", 100), "council": ("low_fiddle", 3, "A", "aeolian", 80)}


def motif(text: str, instrument: str, octave: int, tonic: str, mode: str, bpm: float, seed: str, **own) -> tuple[np.ndarray, str]:
    notes, whole = sc.read(text.replace("|", " "), None)
    num = int(whole * 2)
    beat = Fr(3, 2) if num % 3 == 0 else Fr(1, 2)
    doc = {"id": seed, "title": seed, "seed": seed, "tonic": tonic, "mode": mode, "meter": f"{num}/8", "bpm": bpm / float(beat), "room": "hall", "lufs": -22,
           "players": {"one": {"instrument": instrument, "octave": octave, **own}}, "sections": {"A": {"bars": 1, "tune": text.replace("|", " ")}},
           "order": [{"sec": "A", "one": "tune", "dyn": "mf", "rit": 0.85, "rit_bars": 1}]}
    p = sc.build(doc)
    x = render.finish(p, render.mix(p))["main"]
    return x, " ".join(sc.name_of(n.midi) for n in p.notes)


def cut(name: str, a: int, z: int, layer: str = "", tail: float = 0.9) -> np.ndarray:
    """Bars a (counted from 0) up to z of a rendered piece."""
    row = ROWS[render.file_of(name)]
    x = k.read(render.OUT / f"{row['name']}{'_' + layer if layer else ''}.ogg")
    b = row["score"]["bars_ms"]
    i, j = int(max(0, b[a] - 40) / 1000 * SR), min(x.shape[0], int((b[min(z, len(b) - 1)] / 1000 + tail) * SR))
    y = x[i:j].copy()
    n = int(0.03 * SR)
    y[:n] *= np.linspace(0, 1, n)[:, None]
    n = int(tail * SR)
    y[-n:] *= np.linspace(1, 0, n)[:, None] ** 1.5
    return y


def about(name: str, part: str = "tune") -> str:
    p = render.piece(name)
    d = p.doc
    form = " ".join(s for s, _, _ in p.sections)
    first = next(b for s, b, _ in p.sections if s == "A")
    at = p.bar * first
    q = [n for n in p.notes if n.part == part and at <= n.at < at + p.bar * 8]
    who = q[0].player
    out, last = [], None
    for n in q:
        if n.player != who:
            continue
        b = int(n.at / p.bar)
        if last is not None and b != last:
            out.append("|")
        last = b
        out.append(sc.name_of(n.midi) + ("(!)" if n.meant else ""))
    players = ", ".join(sorted({v["instrument"].replace("_", " ") for v in d["players"].values()}))
    return (f"**{d['title']}** (`{name}`, {p.seconds:.0f} s): {d['about']}. {d['tonic']} {d['mode']}, {d['meter']}, {d['bpm']} beats a minute; form: {form}; played by {players}.\n\n"
            f"First strain, tune ({p.players[who]['instrument'].replace('_', ' ')}): `{' '.join(out)}`\n")


def rows_of(spec: list) -> tuple[list, str]:
    rows, names = [], []
    for name, a, z, say in spec:
        rows.append({"x": cut(name, a, z), "say": say, "gap": 1.0})
        if name not in names:
            names.append(name)
    return rows, "\n".join(about(n) for n in names)


def bar_of(name: str, mark: str, more: int = 0) -> int:
    return next(a for s, a, _ in ROWS[render.file_of(name)]["score"]["marks"] if s == mark) + more


def sheet_motifs(out: Path) -> None:
    rows, text = [], []
    says = sc.common("motifs")["motifs"]
    for n in ("home", "road", "council", "court", "holy", "war", "loss", "dread"):
        x, names = motif(says[n]["notes"], *ON[n], seed="motif-" + n)
        rows.append({"x": x, "say": f"{n} on the {ON[n][0].replace('_', ' ')}, {says[n]['says']}", "gap": 0.5})
        text.append(f"- `{n}` ({says[n]['kin']}), {ON[n][2]} {ON[n][3]}: {names}")
    for n, c in sc.common("cultures")["cultures"].items():
        if n == "hearthfolk":
            continue
        lead = c["players"]["lead"]
        beat = 1.5 if c["meter"] == "6/8" else 0.5 if c["meter"].endswith("8") else 1.0
        x, names = motif(c["motif"], lead["instrument"], lead["octave"], c["tonic"], c["mode"], c["bpm"] * beat, seed="people-" + n)
        rows.append({"x": x, "say": f"the {n.replace('_', ' ')} on the {lead['instrument'].replace('_', ' ')}, {c['rhythm']}", "gap": 0.3})
        text.append(f"- `{n}`, {c['tonic']} {c['mode']}, {c['meter']}: {names}")
    k.sheet(rows, out / "1_motifs", "Music 1: the motifs, one after another", "The question: is it one family, and does one know home again in `dread` (false fifth, last step missing) and in `loss` (upside down)?\n\n" + "\n".join(text))


def pieces(out: Path, file: str, title: str, question: str, spec: list, more=None) -> None:
    rows, text = rows_of(spec)
    if more:
        rows += more
    print(file, k.sheet(rows, out / file, title, question + "\n\n" + text))


def sheet_home(out: Path) -> None:
    b = bar_of
    pieces(out, "2_home_and_road", "Music 2: home and road", "The question: does it have phrases that breathe and an ending, and is the road's tune heard as home's going the other way?",
           [("home", b("home", "A2"), b("home", "B", 8), "home by day, tune with its second voice, then the middle part"), ("home", b("home", "coda"), 99, "its ending"),
            ("road_day", b("road_day", "A2"), b("road_day", "A2", 8), "the road by day, the tune"), ("road_day", b("road_day", "C"), b("road_day", "C", 8), "the middle, where home is remembered"),
            ("road_night", b("road_night", "A"), b("road_night", "A", 8), "the road by night, the same tune in the minor"), ("home_night", b("home_night", "A2", 0), 99, "home by night, the last strain and the ending")])


def sheet_dread(out: Path) -> None:
    b = bar_of
    pieces(out, "3_dread_and_dungeon", "Music 3: dread, dungeon, vault, and the holy place they are made from", "The question: is it dark without being noise, and is home heard in the false fifth?",
           [("dread", b("dread", "veil"), b("dread", "A", 4), "dread, the veil and the false fifth, twice"), ("dread", b("dread", "B"), b("dread", "B", 4), "home whole, far away"),
            ("dread", b("dread", "coda"), 99, "the end of it"), ("dungeon", b("dungeon", "A"), b("dungeon", "A", 4), "below, a low string begins a tune"),
            ("holy", b("holy", "A2"), b("holy", "A2", 4), "the wayside chant in fifths"), ("vault", b("vault", "A2"), b("vault", "A2", 4), "the same chant in the vault, in the darkest mode")])


def sheet_war(out: Path) -> None:
    b = bar_of
    a, z = b("war", "A"), b("war", "A", 4)
    both = cut("war", z, b("war", "C"))
    drums = cut("war", z, b("war", "C"), "drums")
    n = min(len(both), len(drums))
    row = {"x": both[:n] + drums[:n], "say": "the drums enter at a bar line as the blades do", "gap": 1.0}
    rows, text = rows_of([("war", a, z, "war at the gate, without the big drums"), ("war", b("war", "ending"), 99, "its ending"),
                          ("fight", 0, b("fight", "A2"), "a fight in the lane"), ("fight", b("fight", "ending"), 99, "how it stops"),
                          ("death", b("death", "A", 0), b("death", "A", 4), "a death, home upside down"), ("death", b("death", "B"), b("death", "B", 4), "the fiddle remembers it the right way up"),
                          ("council", b("council", "A2"), b("council", "A2", 6), "the council, it asks and is answered"), ("victory", b("victory", "A2"), 99, "home comes back bright")])
    k.sheet(rows[:1] + [row] + rows[1:], out / "4_war_death_council", "Music 4: war, a fight, a death, the council, victory",
            "The question: does danger drive without being loud, and does the death sound like grief and not like danger?\n\n" + text)


def sheet_tavern(out: Path) -> None:
    b = bar_of
    far = render.ins.lowpass(np.mean(cut("tavern_ale", 0, 6), axis=1), 620, 2) * 10 ** (-7 / 20)
    pieces(out, "5_tavern", "Music 5: the tavern's lute", "The question: is it one man with a lute who could sit there, and would one like him to go on?",
           [("tavern_reel", 0, 8, "the reel"), ("tavern_jig", 0, 16, "the jig"), ("tavern_song", 0, 8, "the slow song"), ("tavern_ale", 8, 16, "the ale chorus"), ("tavern_round", 8, 16, "the round")],
           [{"x": k.stereo(far), "say": "the ale chorus from outside the door", "gap": 0.5}])


def sheet_peoples(out: Path) -> None:
    rows, text = [], []
    for n in sc.common("cultures")["cultures"]:
        if n != "hearthfolk":
            name = "town@" + n
            a = bar_of(name, "A2")
            bars = 4
            rows.append({"x": cut(name, a, a + bars), "say": f"{n.replace('_', ' ')}, {render.piece(name).doc['title']}", "gap": 0.6})
            text.append(about(name))
    k.sheet(rows, out / "6_peoples", "Music 6: ten peoples, four bars of each town", "The question: can they be told apart, and do they all belong to one world?\n\n" + "\n".join(text))


def together(name: str, a: int, z: int, layers: list[str]) -> np.ndarray:
    parts = [cut(name, a, z)] + [cut(name, a, z, q) for q in layers]
    n = min(map(len, parts))
    return sum(q[:n] for q in parts)


def sheet_ballads(out: Path) -> None:
    rows, text = [], []
    for n in sc.common("cultures")["cultures"]:
        name = "ballad@" + n
        row = ROWS[render.file_of(name)]["score"]
        a = bar_of(name, "A")
        bars = 6 if row["meter"] in ("6/8", "3/4", "7/8", "5/8") else 3
        for who in row["layers"]:
            rows.append({"x": together(name, a, a + bars, [who])[: int(9.2 * SR)], "say": f"{n.replace('_', ' ')}, a {who} sings, {render.piece(name).doc['title']}", "gap": 0.4})
        text.append(about(name))
    for r in rows:
        r["x"][-int(0.6 * SR):] *= np.linspace(1, 0, int(0.6 * SR))[:, None]
    print(k.sheet(rows, out / "7_ballads", "Music 7: a ballad of each people, its first line", "The question: is it a person who sings in a tavern (no word is meant), or a machine? One that is not worth keeping can be left out by its row in `cultures.json`.\n\n" + "\n".join(text)))


def sheet_peril(out: Path) -> None:
    a, z = bar_of("fight", "A2"), bar_of("fight", "A2", 8)
    rows = [{"x": together("fight", a, z, q), "say": say, "gap": 0.8} for q, say in (([], "one foe, the four players alone"), (["hard"], "three foes, a war drum and a sawing string with them"), (["hard", "dire"], "five or half his blood gone, the horn too"))]
    print(k.sheet(rows, out / "8_fight_by_peril", "Music 8: the same eight bars of the fight, by how bad it is", "The question: is it the same fight grown worse, and is the third not merely louder?"))


def sheet_lands(out: Path) -> None:
    rows, text = [], []
    for name in ["wild"] + ["wild@" + q for q in sc.common("lands")["lands"]]:
        a = bar_of(name, "B")
        rows.append({"x": cut(name, a, a + 3), "say": f"{render.piece(name).doc['title']}, {name}", "gap": 0.6})
        text.append(about(name))
    print(k.sheet(rows, out / "9_lands", "Music 9: the wild of eight kinds of country, three bars of each", "The question: is it one tune in eight countries, and does each belong to its land?\n\n" + "\n".join(text)))


if __name__ == "__main__":
    target = Path(sys.argv[1])
    for one in sys.argv[2:] or ["motifs", "home", "dread", "war", "tavern", "peoples", "ballads", "peril", "lands"]:
        globals()["sheet_" + one](target)
        print(one)
