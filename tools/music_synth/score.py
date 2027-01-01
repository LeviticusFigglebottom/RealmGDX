"""The score: a readable text of notes (data/music/scores/*.json) becomes a list of notes in seconds.

The note language (docs/MUSIC.md has it in full). Pitches are degrees of the piece's mode, so that a piece can be
moved, or given to another people, without being written again:

    1q 5h | 6q 5 3 | 2q 1h /        degree, octave marks ' and , , length, bars; a length stays until the next one
    b3  #7  n6                      a step altered against the mode (n: nothing of the mode's own colour, as in major)
    x s e q h w   .   3             32nd .. whole, dotted, triplet
    -q                              a rest
    [1 3 5]h                        several at once
    ( 1e 2 3 )                      one bow or one breath
    1q>  1q_  1q!  1q~              accent, short, a dissonance that is meant, a graced note
    <mf> <p>                        loudness from here; <..f> grows or fades until the next mark
    /  /?                           end of a phrase (rest on 1, 3 or 5); a phrase that asks (2, 4, 5, 7 as well)
    {home} {home^2} {home*2} {home<} {home~}   a motif: moved by steps, longer, backwards, upside down
    Dq Te Ke Rq                     drums: deep, edge, soft, roll
"""
from __future__ import annotations

import json
import math
import re
from dataclasses import dataclass, field, replace
from fractions import Fraction as Fr
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "data" / "music"

MODES = {
    "ionian": (0, 2, 4, 5, 7, 9, 11), "dorian": (0, 2, 3, 5, 7, 9, 10), "phrygian": (0, 1, 3, 5, 7, 8, 10),
    "lydian": (0, 2, 4, 6, 7, 9, 11), "mixolydian": (0, 2, 4, 5, 7, 9, 10), "aeolian": (0, 2, 3, 5, 7, 8, 10),
    "hijaz": (0, 1, 4, 5, 7, 8, 10), "dorian_sharp4": (0, 2, 3, 6, 7, 9, 10),
}
MAJOR = MODES["ionian"]
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SHARP = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "G#", "A", "Bb", "B"]
LEN = {"x": Fr(1, 8), "s": Fr(1, 4), "e": Fr(1, 2), "q": Fr(1), "h": Fr(2), "w": Fr(4)}
DYN = {"ppp": 0.16, "pp": 0.26, "p": 0.38, "mp": 0.5, "mf": 0.62, "f": 0.77, "ff": 0.92}
TOKEN = re.compile(r"""\s*(?:
    (?P<bar>\|)|(?P<ask>/\?)|(?P<end>/)|(?P<open>\()|(?P<close>\))|(?P<dyn><\.{0,2}[pmf]+>)|(?P<motif>\{[^}]+\})|
    (?P<chord>\[[^\]]+\])(?P<clen>[xseqhw]\.{0,2}3?)?(?P<cmark>[>_!~]*)|
    (?P<note>[b\#n]?[1-7][',]*|-|[DTKR])(?P<len>[xseqhw]\.{0,2}3?)?(?P<mark>[>_!~]*))""", re.X)


class ScoreError(ValueError):
    pass


@dataclass
class Note:
    at: Fr                              # beats (quarters) from the start of its text
    dur: Fr
    step: int | None = None             # degree counted from the tonic, 0 = degree 1 of the player's octave
    alter: str = ""
    drum: str = ""
    vel: float = 0.5
    slur: bool = False                  # bound to the note before
    accent: bool = False
    short: bool = False
    meant: bool = False                 # a dissonance the score asks for
    grace: bool = False
    phrase: int = 0
    end: str = ""                       # "/" or "/?" when a phrase ends with it
    midi: float = 0.0
    player: str = ""
    part: str = ""
    t: float = 0.0                      # seconds, filled in by the performance
    s: float = 0.0
    dyn_set: bool = True


def length(text: str) -> Fr:
    d = LEN[text[0]]
    dots = text.count(".")
    d = d * (2 - Fr(1, 2 ** dots))
    return d * Fr(2, 3) if text.endswith("3") else d


def pitch(text: str) -> tuple[int, str]:
    m = re.fullmatch(r"([b#n]?)([1-7])([',]*)", text)
    if not m:
        raise ScoreError(f"no pitch: {text!r}")
    return int(m[2]) - 1 + 7 * (m[3].count("'") - m[3].count(",")), m[1]


def semitones(step: int, alter: str, mode: str) -> int:
    scale = MAJOR if alter == "n" else MODES[mode]
    return 12 * (step // 7) + scale[step % 7] + {"b": -1, "#": 1}.get(alter, 0)


def turned(notes: list[Note], how: str) -> list[Note]:
    """{home^2*2<~}: steps up, times longer, backwards, upside down."""
    out = [replace(n) for n in notes]
    for op, num in re.findall(r"([\^*<~])(-?\d*(?:/\d+)?)", how):
        if op == "^":
            for n in out:
                n.step = n.step + int(num) if n.step is not None else None
        elif op == "*":
            for n in out:
                n.at, n.dur = n.at * Fr(num), n.dur * Fr(num)
        elif op == "<":
            whole = max(n.at + n.dur for n in out)
            out = sorted((replace(n, at=whole - n.at - n.dur) for n in out), key=lambda n: n.at)
        elif op == "~":
            for n in out:
                n.step = -n.step if n.step is not None else None
    return out


def read(text: str, bar: Fr | None, motifs: dict[str, str] | None = None, level: float = 0.5, where: str = "") -> tuple[list[Note], Fr]:
    """The notes of one text and how long it is. Bars are checked against the meter (None: a motif, which has none)."""
    notes: list[Note] = []
    at, last, i, bar_at, in_slur, first_in_slur, phrase = Fr(0), Fr(1), 0, Fr(0), False, False, 0
    dyn, marks = level, []              # (index of the first note, level, "ramp" or "")
    text = text.strip()
    while i < len(text):
        m = TOKEN.match(text, i)
        if not m or m.end() == i:
            if not text[i:].strip():
                break
            raise ScoreError(f"{where}: cannot read {text[i:i + 24]!r}")
        i = m.end()
        if m["bar"]:
            if bar is not None and at - bar_at != bar:
                raise ScoreError(f"{where}: bar of {at - bar_at} beats, meter has {bar}: ...{text[max(0, i - 40):i]}")
            bar_at = at
        elif m["ask"] or m["end"]:
            if not notes:
                raise ScoreError(f"{where}: a phrase ends before it began")
            notes[-1].end = "/?" if m["ask"] else "/"
            phrase += 1
        elif m["open"]:
            in_slur, first_in_slur = True, True
        elif m["close"]:
            in_slur = False
        elif m["dyn"]:
            name = m["dyn"].strip("<>").lstrip(".")
            if name not in DYN:
                raise ScoreError(f"{where}: no loudness {name!r}")
            marks.append((len(notes), DYN[name], ".." in m["dyn"]))
            if ".." not in m["dyn"]:
                dyn = DYN[name]
        elif m["motif"]:
            name = re.match(r"\{\s*(\w+)", m["motif"])[1]
            if name not in (motifs or {}):
                raise ScoreError(f"{where}: no motif {name!r}")
            part, _ = read(motifs[name].replace("|", " "), None, motifs, dyn, name)
            part = turned(part, m["motif"][1:-1].strip()[len(name):])
            whole = max(n.at + n.dur for n in part)
            for n in part:
                notes.append(replace(n, at=n.at + at, vel=dyn, phrase=phrase, end=""))
                if bar is not None and (n.at + at + n.dur - bar_at) >= bar:
                    bar_at += bar * ((n.at + at + n.dur - bar_at) // bar)
            at += whole
            if text[i:].lstrip().startswith("|") and at == bar_at:
                bar_at -= bar
        else:
            chord = m["chord"]
            ln, mk = (m["clen"], m["cmark"]) if chord else (m["len"], m["mark"])
            last = length(ln) if ln else last
            names = chord[1:-1].split() if chord else [m["note"]]
            for name in names:
                n = Note(at=at, dur=last, vel=dyn, phrase=phrase, accent=">" in mk, short="_" in mk, meant="!" in mk, grace="~" in mk)
                if name == "-":
                    break
                if name in "DTKR":
                    n.drum = name
                else:
                    n.step, n.alter = pitch(name)
                n.slur = in_slur and not first_in_slur
                notes.append(n)
            if in_slur:
                first_in_slur = False
            at += last
    if bar is not None and (at - bar_at) not in (0, bar):
        raise ScoreError(f"{where}: ends in the middle of a bar ({at - bar_at} beats)")
    for k, (a, lv, ramp) in enumerate(marks):            # <..f>: from the level before to lv, until the next mark
        if ramp:
            b = marks[k + 1][0] if k + 1 < len(marks) else len(notes)
            lo = marks[k - 1][1] if k else level
            for j in range(a, b):
                notes[j].vel = lo + (lv - lo) * (j - a + 1) / max(1, b - a)
            for j in range(b, len(notes)):
                if k + 1 >= len(marks):
                    notes[j].vel = lv
    return notes, at


def chords(text: str, bar: Fr) -> list[tuple[Fr, Fr, int, str]]:
    """'1 4:2_1:1 7o': a chord a bar, or several with their beats. o: no third; M: major third; s: fourth for third; d: a diminished chord, meant."""
    out, at = [], Fr(0)
    for b in text.replace("|", " ").split():
        parts = b.split("_")
        for p in parts:
            m = re.fullmatch(r"([1-7])([oMsmd]?)(?::([\d./]+))?", p)
            if not m:
                raise ScoreError(f"no chord: {p!r}")
            d = Fr(m[3]) if m[3] else bar / len(parts)
            out.append((at, d, int(m[1]) - 1, m[2]))
            at += d
        if at % bar:
            raise ScoreError(f"chords do not fill the bar: {b!r}")
    return out


def figure(pattern: str, line: str, bar: Fr, level: float, low_from: int = 4) -> list[Note]:
    """A broken or held chord: r t f are root, third, fifth; capitals an octave higher; r+f+T at once; - rests; = holds."""
    out: list[Note] = []
    steps = pattern.split()
    d = bar / len(steps)
    for at, dur, root, kind in chords(line, bar):
        base = root - 7 if root >= low_from else root
        first = int((at % bar) / d) if len(steps) > 1 else 0
        count = max(1, math.ceil(dur / d))
        for k in range(count):
            tok = steps[(first + k) % len(steps)]
            t0, ln = at + k * d, min(d, dur - k * d)
            if tok == "=":
                for n in out:
                    if n.at + n.dur == t0 and n.at >= at:
                        n.dur += ln
                continue
            for ch in tok.split("+"):
                if ch == "-":
                    continue
                low = ch.endswith(",")
                c = ch.rstrip(",")
                deg = {"r": 0, "t": 2, "f": 4}[c.lower()] + (7 if c.isupper() else 0) - (7 if low else 0)
                alter = ""
                if c.lower() == "t":
                    if kind == "o":
                        deg += 2
                    elif kind == "s":
                        deg += 1
                    elif kind in ("M", "m"):
                        alter = kind
                out.append(Note(at=t0, dur=ln, step=base + deg, alter=alter, vel=level * (1.06 if k == 0 else 0.94)))
    return out


# ---- the piece -------------------------------------------------------------------------------------------------------

@dataclass
class Piece:
    id: str
    doc: dict
    mode: str
    tonic: int
    bar: Fr
    beat: Fr                            # what a listener counts: a quarter, or a dotted quarter in 6/8
    notes: list[Note] = field(default_factory=list)
    bars: list[float] = field(default_factory=list)       # seconds of every bar line, the last one is the end
    beats: list[float] = field(default_factory=list)
    exits: list[int] = field(default_factory=list)        # bars at which a phrase has ended in the leading part
    marks: dict[str, int] = field(default_factory=dict)   # section name -> its first bar
    sections: list[tuple[str, int, int]] = field(default_factory=list)
    players: dict[str, dict] = field(default_factory=dict)
    seconds: float = 0.0


def load(name: str) -> dict:
    path = Path(name) if str(name).endswith(".json") else DATA / "scores" / f"{name}.json"
    return json.loads(path.read_text(encoding="utf-8"))


def common(name: str) -> dict:
    return json.loads((DATA / f"{name}.json").read_text(encoding="utf-8"))


def for_land(doc: dict, land: str) -> dict:
    """The same score as one kind of country has it (data/music/lands.json): its key, pace and players."""
    w = common("lands")["lands"][land]
    out = json.loads(json.dumps(doc))
    for key in ("title", "about", "tonic", "mode", "seed"):
        out[key] = w[key]
    out["bpm"] = round(out["bpm"] * w["pace"], 1)
    for name, own in w["players"].items():
        out["players"][name].update(own)
    out["land"] = land
    return out


def for_people(doc: dict, people: str) -> dict:
    """The same score played by another people: its mode, its tonic, its instruments by the role of each player."""
    c = common("cultures")["cultures"][people]
    out = json.loads(json.dumps(doc))
    if "take" in out:                                     # one small thing of theirs (work, rite): its own players, pace and lines
        part = json.loads(json.dumps(c[out.pop("take")]))
        out.pop("use", None)
        for key in ("meter", "mode", "tonic"):
            out[key] = c[key]
        woman = any(p["instrument"] == "singer_woman" for p in out["players"].values())
        out.update({key: part[key] for key in ("title", "about", "bpm", "tonic", "players", "figures", "sections") if key in part})
        if woman and "tonic_woman" in part:
            out["tonic"] = part["tonic_woman"]
        for p in out["players"].values():
            if p["instrument"].startswith("singer"):
                p["as"] = {"people": people}
        for entry in out["order"]:
            for player in [q for q in entry if q in ("one", "low", "drum", "bell") and q not in out["players"]]:
                del entry[player]
        out["people"] = people
        return out
    if out.pop("use", None) == "culture":                 # the arrangement is the score's, the tune is the people's
        for key in ("meter", "bpm", "mode", "tonic", "title", "about", "seed", "players", "sections", "drone", "room", "lufs", "order", "style"):
            if key in c:
                out[key] = c[key]
        out["figures"] = {**out.get("figures", {}), **c.get("figures", {})}
        for entry in out["order"]:                        # a people has not every player the arrangement names
            for player in [q for q in entry if q in ("lead", "other", "second", "bass", "fig", "pad", "drum", "bells") and q not in out["players"]]:
                del entry[player]
        if "ballad" in c and "slower" in doc:            # a song for one voice: its own hand, key and pace
            b = c["ballad"]
            out["bpm"] = round(out["bpm"] * float(doc["slower"]) * float(b.get("pace", 1.0)), 1)
            for key in ("title", "about", "order", "room", "lufs", "seed"):
                out[key] = json.loads(json.dumps(doc[key]))
            out["title"], out["about"] = b["title"], b["about"]
            out["tonic"] = b.get("tonic", doc["tonic"])
            out["figures"] = dict(b["figures"])
            out["players"] = json.loads(json.dumps({**doc["players"], **b["players"]}))
            out.pop("drone", None)
            singers = b["singers"]
            for player in ("man", "woman"):
                if player in singers:
                    out["players"][player]["as"] = {"people": people}
                else:
                    out["players"].pop(player)
            for entry in out["order"]:
                for player in [q for q in entry if q in doc["cast"] and q not in out["players"]]:
                    del entry[player]
        out["people"] = people
        return out
    out["mode"], out["tonic"] = c["mode"], c["tonic"]
    hands = {**c["ensemble"], **(c.get("tavern", {}) if str(doc["id"]).startswith("tavern_") else {})}
    for p in out["players"].values():
        new = hands.get(p.get("role", ""))
        if new:
            p["instrument"] = new
    out["people"] = people
    return out


def under(tune: list[Note], bass: list[Note], mode: str, bar: Fr) -> list[Note]:
    """A second voice made from the tune ("&under"): a third or a sixth below, or a chord's note between, moving as little
    as it can, never a fifth or an octave after the same with the tune, never rough against the bass. Short notes off
    the beat are left to the tune alone."""
    out: list[Note] = []
    prev, prev_gap = None, None
    for n in tune:
        if n.step is None or n.at % 1 and n.dur <= Fr(1, 2) and out and n.end == "":
            if out[-1].at + out[-1].dur == n.at and not any(out[-1].at < b.at < n.at + n.dur for b in bass):
                out[-1].dur += n.dur
            continue
        low = next((b for b in bass if b.at <= n.at < b.at + b.dur), None)
        best = None
        for d in (-3, -7, -5) if n.end == "/" and n.step % 7 == 0 else (-2, -5, -4, -7, -3):
            s = n.step + d
            gap = (semitones(n.step, n.alter, mode) - semitones(s, "", mode)) % 12
            if gap in (1, 2, 6, 10, 11):
                continue
            if low is not None and (semitones(s, "", mode) - semitones(low.step, low.alter, mode)) % 12 in (1, 2, 5, 6, 10, 11):
                continue
            if prev is not None and gap in (0, 7) and prev_gap == gap and s != prev:
                continue
            cost = abs(s - prev) if prev is not None else abs(d + 2)
            cost += {-2: 0, -5: 0.4, -4: 1.6, -7: 2.5, -3: 1.8}[d] + (4 if prev is not None and abs(s - prev) > 4 else 0)
            if best is None or cost < best[0]:
                best = (cost, s, gap)
        if best is None:
            if out and out[-1].at + out[-1].dur == n.at and low is not None:
                prev = None
            continue
        out.append(Note(at=n.at, dur=n.dur, step=best[1], vel=n.vel * 0.85, slur=n.slur, phrase=n.phrase, end=n.end))
        prev, prev_gap = best[1], best[2]
    return out


def sections_of(doc: dict) -> dict:
    """A section may be another score's: "A": "home/A", or {"from": "home/A", "chords": ...} with lines of its own."""
    out = {}
    for name, sec in doc["sections"].items():
        if isinstance(sec, dict) and "from" in sec:
            other, theirs = sec["from"].split("/")
            sec = {**load(other)["sections"][theirs], **{k: v for k, v in sec.items() if k != "from"}}
        if isinstance(sec, str):
            other, theirs = sec.split("/")
            sec = load(other)["sections"][theirs]
        out[name] = sec
    return out


def build(doc: dict, name: str = "") -> Piece:
    """Lays the sections one after another, gives every note its pitch and its second."""
    num, den = (int(v) for v in doc["meter"].split("/"))
    bar = Fr(num * 4, den)
    beat = Fr(3, 2) if den == 8 and num % 3 == 0 else Fr(1, 2) if den == 8 else Fr(1)
    tonic = NAMES[doc["tonic"][0]] + {"b": -1, "#": 1}.get(doc["tonic"][1:], 0)
    motifs = {k: v["notes"] for k, v in common("motifs")["motifs"].items()}
    motifs.update(doc.get("motifs", {}))
    p = Piece(name or doc["id"], doc, doc["mode"], tonic, bar, beat, players=doc["players"])
    order = [dict(o) for o in doc["order"]]
    sections = sections_of(doc)
    at, plan, phrase0 = Fr(0), [], 0                       # plan: (first beat, last beat, bpm, slows to, over bars)
    for entry in order:
        sec_name = entry["sec"]
        sec = sections[sec_name]
        n_bars = int(sec["bars"])
        whole = bar * n_bars
        level = DYN[entry.get("dyn", "mf")]
        used = 0
        for player, part in entry.items():
            if player in ("sec", "dyn", "bpm", "rit", "rit_bars", "key", "mark"):
                continue
            if player not in p.players:
                raise ScoreError(f"{p.id}: no player {player!r}")
            soft = 1.0
            if part.endswith("-"):                          # "second-": this one a shade softer
                part, soft = part[:-1], 0.82
            shift = 0
            if "^" in part or "_" in part:                  # "tune^" an octave higher, "tune_" lower
                shift = 7 * (part.count("^") - part.count("_"))
                part = part.strip("^_")
            where = f"{p.id}/{sec_name}/{part}"
            if part.startswith("@"):
                notes = figure(doc["figures"][part[1:]], sec["chords"], bar, level * soft)
            elif part == "&under":
                tune, _ = read(sec["tune"], bar, motifs, level * soft, where)
                low, _ = read(sec["bass"], bar, motifs, level, where)
                notes = under(tune, low, p.mode, bar)
                part = "second"
            elif part.startswith("%"):
                one, ln = read(doc["figures"][part[1:]], bar, motifs, level * soft, where)
                notes = []
                for k in range(math.ceil(whole / ln)):
                    notes += [replace(n, at=n.at + ln * k) for n in one if n.at + ln * k < whole]
            else:
                if part not in sec:
                    raise ScoreError(f"{where}: the section has no such part")
                notes, ln = read(sec[part], bar, motifs, level * soft, where)
                if ln != whole:
                    raise ScoreError(f"{where}: {ln / bar} bars, the section has {n_bars}")
            info = p.players[player]
            for n in notes:
                n.at += at
                n.player, n.part = player, part
                n.phrase += phrase0
                if n.step is not None:
                    n.step += shift + 7 * (int(entry.get("key", 0)) // 7)
                    alter = n.alter
                    semi = semitones(n.step, "" if alter in ("M", "m") else alter, p.mode)
                    if alter in ("M", "m"):                 # the third of a chord made major or minor
                        semi = semitones(n.step - 2, "", p.mode) + (4 if alter == "M" else 3)
                    n.midi = 12 * (int(info["octave"]) + 1) + tonic + semi
            used = max([used] + [n.phrase for n in notes])
            p.notes += notes
        phrase0 = used + 1
        first = int(at / bar)
        p.sections.append((entry.get("mark", sec_name), first, first + n_bars))
        p.marks.setdefault(entry.get("mark", sec_name), first)
        plan.append((at, at + whole, float(entry.get("bpm", doc["bpm"])), float(entry.get("rit", 1.0)), bar * int(entry.get("rit_bars", 2))))
        at += whole
    ends = sorted({n.at + n.dur for n in p.notes if n.end})
    p.exits = sorted({math.ceil(e / bar) for e in ends})
    seconds = clock(plan, ends, beat)
    p.notes.sort(key=lambda n: (n.at, n.player, n.midi))
    for n in p.notes:
        n.t = seconds(n.at)
        n.s = seconds(n.at + n.dur) - n.t
    p.bars = [seconds(bar * k) for k in range(int(at / bar) + 1)]
    p.beats = [seconds(beat * k) for k in range(int(at / beat) + 1)]
    p.seconds = p.bars[-1]
    return p


def clock(plan: list, ends: list[Fr], beat: Fr):
    """Beats to seconds: the tempo of each section, its slowing at the end, and a small breath at each phrase's end."""
    step = Fr(1, 8)
    last = plan[-1][1]
    table = [0.0]
    near = [float(e) for e in ends]
    j = 0
    for k in range(int(last / step)):
        b = float(k * step)
        while plan[j][1] <= k * step:
            j += 1
        a, z, bpm, to, over = plan[j]
        slow = 1.0
        if to != 1.0 and b >= float(z - over):
            slow = 1.0 + (to - 1.0) * (b - float(z - over)) / float(over)
        for e in near:
            if 0.0 < e - b <= float(beat):
                slow *= 0.95
                break
        table.append(table[-1] + float(step) * 60.0 / (bpm * slow * float(beat)))
        # bpm counts the beat a listener counts
    def at(x: Fr) -> float:
        f = float(x / step)
        i = min(int(f), len(table) - 2)
        return table[i] + (table[i + 1] - table[i]) * (f - i)
    return at


def name_of(midi: float) -> str:
    m = int(round(midi))
    return f"{SHARP[m % 12]}{m // 12 - 1}"


def spelled(piece: Piece, part: str = "tune", bars: int = 8) -> str:
    """The notes by name, for a reader."""
    out, last = [], -1
    lead = [n for n in piece.notes if n.part == part and n.at < piece.bar * bars + min(m.at for m in piece.notes if m.part == part)]
    players = {n.player for n in lead}
    who = sorted(players)[0] if players else ""
    for n in lead:
        if n.player != who:
            continue
        b = int(n.at / piece.bar)
        if b != last and last >= 0:
            out.append("|")
        last = b
        out.append(name_of(n.midi))
    return " ".join(out)
