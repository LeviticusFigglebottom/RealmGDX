"""What a teacher would mark in red, as code. Every rule can be broken on purpose by the score, but only where it says so.

    range       every note lies where the instrument plays well
    density     no hand plays more notes a second than it can; all together not more than the piece's limit
    ends        a phrase rests on 1, 3 or 5 of the mode ("/"), or asks on 2, 4, 5 or 7 ("/?"); the piece ends on 1, with a bass on 1
    leaps       after a leap of more than a fifth the tune turns back, or it was a chord's own step
    parallels   no fifths or octaves in a row between the tune and the bass (style "organum" may)
    dissonance  a second, seventh or tritone against the bass is a passing note, a held-over one, or marked with !
    harmony     a chord with a false fifth in a figure is written as one ("2d")
    bounds      60 to 150 s (a tavern tune 35 s and more), four sections or more, two or more different ones, silence at the end
"""
from __future__ import annotations

from collections import defaultdict
from fractions import Fraction as Fr

import score as sc

ROUGH = {1, 2, 6, 10, 11}
LEADING = ("tune", "second")


def midi_of(name: str) -> int:
    return sc.NAMES[name[0].upper()] + {"b": -1, "#": 1}.get(name[1:-1], 0) + 12 * (int(name[-1]) + 1)


def by_player(p: sc.Piece) -> dict[str, list]:
    out = defaultdict(list)
    for n in p.notes:
        out[n.player].append(n)
    return out


def where(p: sc.Piece, n: sc.Note) -> str:
    b = int(n.at / p.bar)
    name = next((s for s, a, z in p.sections if a <= b < z), "?")
    first = next((a for s, a, z in p.sections if a <= b < z), 0)
    return f"{name} bar {b - first + 1}, {n.player} {sc.name_of(n.midi) if n.step is not None else n.drum}"


def ranges(p: sc.Piece) -> list[str]:
    out = []
    ins = sc.common("instruments")["instruments"]
    for player, notes in by_player(p).items():
        spec = ins[p.players[player]["instrument"]]
        lo, hi = (midi_of(v) for v in spec["range"])
        for n in notes:
            if n.step is not None and not lo <= n.midi <= hi:
                out.append(f"range: {where(p, n)} is outside {spec['range'][0]} to {spec['range'][1]}")
    return out


def density(p: sc.Piece) -> list[str]:
    out = []
    ins = sc.common("instruments")["instruments"]
    for player, notes in by_player(p).items():
        most = ins[p.players[player]["instrument"]]["most_a_second"]
        ts = sorted({round(n.t, 4) for n in notes})
        for i, t in enumerate(ts):
            k = sum(1 for u in ts[i:i + 40] if u < t + 1.0 - 1e-6)
            if k > most:
                out.append(f"density: {player} plays {k} notes in the second from {t:.1f} s, {most} is its most")
                break
    limit = float(p.doc.get("most_a_second", 16))
    ts = sorted(n.t for n in p.notes)
    worst = max((sum(1 for u in ts[i:i + 80] if u < t + 2.0) / 2.0 for i, t in enumerate(ts)), default=0)
    if worst > limit:
        out.append(f"density: {worst:.1f} notes a second together, the limit is {limit:g}")
    return out


def lines(p: sc.Piece, part: str) -> list[list]:
    """One list of notes for each time a section is played, taken from the first player who has the part."""
    out = []
    for _, a, z in p.sections:
        here = [n for n in p.notes if n.part == part and p.bar * a <= n.at < p.bar * z]
        if here:
            who = here[0].player
            out.append(top([n for n in here if n.player == who], part))
    return out


def top(notes: list, part: str) -> list:
    """Of a chord the outer note: the highest of a tune, the lowest of a bass."""
    best: dict = {}
    for n in notes:
        o = best.get(n.at)
        if o is None or (n.midi < o.midi if part == "bass" else n.midi > o.midi):
            best[n.at] = n
    return [best[k] for k in sorted(best)]


def ends(p: sc.Piece) -> list[str]:
    out = []
    for part in ("tune",):
        for line in lines(p, part):
            if not any(n.end for n in line):
                out.append(f"ends: {where(p, line[0])}: a tune without the end of a phrase")
            for n in line:
                if n.end:
                    deg = n.step % 7 + 1
                    ok = (1, 3, 5) if n.end == "/" else (1, 2, 3, 4, 5, 7)
                    if deg not in ok or n.alter in ("b", "#"):
                        out.append(f"ends: {where(p, n)}: a phrase {'rests' if n.end == '/' else 'asks'} on {n.alter}{deg}")
    last_bar = p.bar * (len(p.bars) - 2)
    final = [n for n in p.notes if n.step is not None and n.at + n.dur > last_bar]
    if not final:
        return out + ["ends: nothing sounds in the last bar"]
    low = min(final, key=lambda n: n.midi)
    tune = [n for n in p.notes if n.part == "tune"]
    home = p.doc.get("ends_on", 1)
    if low.step % 7 + 1 != home:
        out.append(f"ends: the lowest note of the end is {low.step % 7 + 1}, not {home}")
    if tune and max(tune, key=lambda n: n.at).step % 7 + 1 not in ((1,) if home == 1 else (home, 1, 3, 5)):
        out.append("ends: the tune's last note is not its home")
    return out


def leaps(p: sc.Piece) -> list[str]:
    out = []
    for part in LEADING:
        for line in lines(p, part):
            for i in range(len(line) - 1):
                a, b = line[i], line[i + 1]
                d = b.midi - a.midi
                if abs(d) <= 7 or a.end or b.end or b.meant:
                    continue
                if abs(d) > 12:
                    out.append(f"leaps: {where(p, b)}: {d:+.0f} semitones")
                    continue
                if i + 2 >= len(line):
                    continue
                e = line[i + 2].midi - b.midi
                if d % 12 == 0 and abs(e) <= 5 or e == 0:              # an octave called and answered; the note said again
                    continue
                if e * d > 0 or abs(e) > 7:
                    out.append(f"leaps: {where(p, b)}: a leap of {d:+.0f} goes on by {e:+.0f}")
    return out


def sounding(line: list, at: Fr):
    for n in line:
        if n.at <= at < n.at + n.dur:
            return n
    return None


def pairs(p: sc.Piece, upper: str, lower: str = "bass"):
    for _, a, z in p.sections:
        up = [n for n in p.notes if n.part == upper and p.bar * a <= n.at < p.bar * z]
        lo = [n for n in p.notes if n.part == lower and p.bar * a <= n.at < p.bar * z]
        if up and lo:
            yield top([n for n in up if n.player == up[0].player], upper), top([n for n in lo if n.player == lo[0].player], lower)


def parallels(p: sc.Piece) -> list[str]:
    if p.doc.get("style") == "organum":
        return []
    out = []
    for up, lo in pairs(p, "tune"):
        moments = sorted({n.at for n in lo} | {n.at for n in up})
        prev = None
        for t in moments:
            u, b = sounding(up, t), sounding(lo, t)
            if u is None or b is None:
                prev = None
                continue
            gap = int(round(u.midi - b.midi)) % 12
            if prev and gap in (0, 7) and prev[2] == gap and u.midi != prev[0] and b.midi != prev[1] and not u.meant \
                    and (u.midi - prev[0]) * (b.midi - prev[1]) > 0:
                out.append(f"parallels: {where(p, u)}: {'fifths' if gap == 7 else 'octaves'} with the bass")
            prev = (u.midi, b.midi, gap)
    return out


def dissonance(p: sc.Piece) -> list[str]:
    out = []
    for upper in LEADING:
        for up, lo in pairs(p, upper):
            for t in sorted({n.at for n in up} | {n.at for n in lo}):
                u, b = sounding(up, t), sounding(lo, t)
                if u is None or b is None or u.meant or b.meant:
                    continue
                if int(round(abs(u.midi - b.midi))) % 12 not in ROUGH:
                    continue
                i = up.index(u)
                before, after = up[i - 1] if i else None, up[i + 1] if i + 1 < len(up) else None
                step_in = before is not None and abs(u.step - before.step) == 1
                step_out = after is not None and abs(after.step - u.step) == 1
                if u.at == t and u.dur <= 1 and (step_in and step_out or u.dur <= Fr(1, 2) and (step_in or step_out)):
                    continue                                          # passing by, or a neighbour
                if u.at < t and step_out:
                    continue                                          # held over, and goes down or up a step
                j = lo.index(b)
                if b.at == t and b.dur <= 1 and j and j + 1 < len(lo) and abs(lo[j - 1].step - b.step) == 1 and abs(lo[j + 1].step - b.step) == 1:
                    continue                                          # the bass passes
                if p.doc.get("drone") and b.dur >= p.bar and u.dur <= 1 and (step_in or step_out):
                    continue                                          # over a lying drone
                out.append(f"dissonance: {where(p, u)} against {sc.name_of(b.midi)}")
    return out


def bounds(p: sc.Piece) -> list[str]:
    out = []
    lo, hi = p.doc.get("seconds", (60, 150))
    if not lo <= p.seconds <= hi:
        out.append(f"bounds: {p.seconds:.0f} s, planned {lo} to {hi}")
    if not p.doc.get("sign") and (len(p.sections) < p.doc.get("sections_least", 4) or len({s for s, _, _ in p.sections}) < 2):
        out.append("bounds: a piece needs a form: four sections, two of them different")
    return out


def harmony(p: sc.Piece) -> list[str]:
    """A broken or held chord whose fifth is not one, in a figure: only where the chord line says so ("2d")."""
    out = []
    sections = sc.sections_of(p.doc)
    used = {e["sec"] for e in p.doc["order"] for v in e.values() if isinstance(v, str) and v.startswith("@")}
    for name in sorted(used):
        for at, _, root, kind in sc.chords(sections[name]["chords"], p.bar):
            gap = sc.semitones(root + 4, "", p.mode) - sc.semitones(root, "", p.mode)
            if gap != 7 and kind != "d":
                out.append(f"harmony: {name} bar {int(at / p.bar) + 1}: the chord on {root + 1} has a fifth of {gap} semitones")
    return out


ALL = (ranges, density, ends, leaps, parallels, dissonance, harmony, bounds)


def check(p: sc.Piece) -> list[str]:
    out = []
    for f in ALL:
        out += f(p)
    seen = []
    for v in out:
        if v not in seen:
            seen.append(v)
    return seen


if __name__ == "__main__":
    import sys
    bad = 0
    import render
    for name in sys.argv[1:] or render.every():
        try:
            piece = render.piece(name)
            found = check(piece)
        except sc.ScoreError as e:
            found, piece = [str(e)], None
        print(f"{name}: {piece.seconds if piece else 0:.0f} s, {len(piece.notes) if piece else 0} notes, {len(found)} faults")
        for f in found:
            print("   ", f)
        bad += len(found)
    sys.exit(1 if bad else 0)
