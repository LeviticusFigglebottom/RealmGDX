"""The makers of the score, measured: tuning, attack, decay, the room, the rules of composition, the files on disk.
Every rule has a fault planted that it must catch.     python3 -B -m pytest -p no:cacheprovider tools/music_synth/tests
"""
import copy
import json
import math
import sys
from pathlib import Path

import numpy as np
import pytest
from scipy import signal

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent), str(HERE.parent.parent / "audio_synth")]

import au_kit as k          # noqa: E402
import checks               # noqa: E402
import instruments as ins   # noqa: E402
import render               # noqa: E402
import room                 # noqa: E402
import score as sc          # noqa: E402

SR = ins.SR
SPECS = sc.common("instruments")["instruments"]
MANIFEST = {r["name"]: r for r in json.loads(render.MANIFEST.read_text(encoding="utf-8"))["sounds"]}
RULES = json.loads((sc.ROOT / "data" / "audio" / "score.json").read_text(encoding="utf-8"))
TUNED = [n for n, s in SPECS.items() if s["kind"] != "drum"]


def one(name, midi, seconds=1.6, vel=0.62, **over):
    n = sc.Note(at=sc.Fr(0), dur=sc.Fr(1), step=0, vel=vel)
    n.midi, n.t, n.s = midi, 0.1, seconds
    y = ins.play([n], int((seconds + 1.5) * SR), dict(SPECS[name], **over), render.rng("t", name), render.rng("wood", name))
    return y if y.ndim == 1 else y.mean(axis=1)


def cents_off(y, midi):
    """The pitch between 0.35 and 1.35 s: the strongest line near each of the first partials, against where it should be."""
    x = y[int(0.45 * SR):int(1.45 * SR)] * np.hanning(SR)
    p = np.abs(np.fft.rfft(x, 8 * SR))
    f0 = ins.hz(midi)
    out = []
    for h in (1, 2, 3):
        lo, hi = int(8 * f0 * h * 2 ** (-60 / 1200)), int(8 * f0 * h * 2 ** (60 / 1200)) + 1
        i = lo + int(np.argmax(p[lo:hi]))
        a, b, c = np.log(p[i - 1:i + 2] + 1e-12)
        at = (i + 0.5 * (a - c) / (a - 2 * b + c + 1e-12)) / 8
        out.append((p[i], 1200 * math.log2(at / (f0 * h))))
    return max(out)[1]


@pytest.mark.parametrize("name", TUNED)
def test_in_tune(name):
    lo, hi = (checks.midi_of(v) for v in SPECS[name]["range"])
    for midi in (lo + 3, (lo + hi) // 2, hi - 3):
        off = cents_off(one(name, midi), midi)
        assert abs(off) < 14, f"{name} at {sc.name_of(midi)}: {off:+.1f} cents"


def test_in_tune_planted():
    assert abs(cents_off(one("lute", 57 + 0.3), 57)) > 14


def test_a_string_dies_and_a_breath_does_not():
    def fall(y):
        e = lambda a: 10 * math.log10(np.mean(y[int(a * SR):int((a + 0.1) * SR)] ** 2) + 1e-12)
        return e(0.2) - e(1.4)
    assert fall(one("lute", 57)) > 9 and fall(one("harp", 57)) > 5
    assert abs(fall(one("fiddle", 69))) < 4 and abs(fall(one("flute", 74))) < 4
    assert fall(one("lute", 57, ring=60.0, damp=0.0)) < 9          # planted: a string without loss


def attack_ms(y):
    e = np.sqrt(np.convolve(y[int(0.05 * SR):int(0.8 * SR)] ** 2, np.ones(220) / 220, "same"))
    top = np.max(e)
    return 1000 * (np.argmax(e > 0.8 * top) - np.argmax(e > 0.1 * top)) / SR


def test_attacks():
    """Plucked at once, bowed and blown in tens of milliseconds, voices slowest."""
    a = {n: attack_ms(one(n, m)) for n, m in (("lute", 57), ("fiddle", 69), ("horn", 57), ("choir", 64))}
    assert a["lute"] < 15 < a["fiddle"] < 140 and 15 < a["horn"] < 160 and a["choir"] > a["lute"] * 3, a


def test_louder_is_brighter():
    for name, midi in (("horn", 57), ("fiddle", 69), ("lute", 57)):
        assert k.bands(one(name, midi, vel=0.95))["centre_hz"] > 1.08 * k.bands(one(name, midi, vel=0.25))["centre_hz"], name


def test_vibrato_comes_late():
    y = one("fiddle", 69, 2.0)
    ph = np.unwrap(np.angle(signal.hilbert(signal.sosfiltfilt(signal.butter(4, [380, 520], "bandpass", output="sos", fs=SR), y))))
    f = np.convolve(np.diff(ph) * SR / 2 / np.pi, np.ones(800) / 800, "same")
    c = 1200 * np.log2(np.maximum(f, 1) / 440)
    early, late = np.std(c[int(0.22 * SR):int(0.36 * SR)]), np.std(c[int(1.0 * SR):int(1.7 * SR)])
    assert late > 5 and late > 1.8 * early, (early, late)


def test_no_room_rings():
    for name in room.ROOMS:
        ir = room.impulse(name, render.rng("room", name))
        assert room.ring(ir) < 15, name
        assert abs(math.log2((np.sum(ir[:, 0] ** 2) + 1e-9) / np.sum(ir[:, 1] ** 2))) < 0.6, f"{name}: one ear only"
    ir = room.impulse("hall", render.rng("room", "hall"))             # planted: a bare feedback delay
    comb = signal.lfilter([1.0], [1.0] + [0.0] * 220 + [-0.97], ir, axis=0)
    assert room.ring(comb) > 15


# ---- composition ----------------------------------------------------------------------------------------------------

@pytest.mark.parametrize("name", render.every())
def test_every_piece_is_well_made(name):
    assert checks.check(render.piece(name)) == []


def spoilt(section, part, old, new, base="home"):
    doc = copy.deepcopy(sc.load(base))
    assert old in doc["sections"][section][part]
    doc["sections"][section][part] = doc["sections"][section][part].replace(old, new, 1)
    return checks.check(sc.build(doc))


@pytest.mark.parametrize("rule,args", [
    ("range", ("A", "tune", "(1'q. 7e 6q)", "(1''q. 7'e 6'q)")),
    ("ends", ("A", "tune", "1h. /", "2h. /")),
    ("leaps", ("A", "tune", "1q (5h | 6q 5)", "1q (6h | 1'q 5)")),
    ("parallels", ("A", "bass", "4,h. | 3,h 1,q", "4,h. | 1,h 1,q")),
    ("dissonance", ("A", "bass", "7,h. |", "1h. |")),
    ("harmony", ("A", "chords", "1 4:1_1:2", "6 4:1_1:2")),
])
def test_planted_in_the_notes(rule, args):
    if rule == "parallels":                                            # 1' over 4, then 6... : write two plain fifths
        doc = copy.deepcopy(sc.load("home"))
        doc["sections"]["coda"]["tune"] = "5h. | 6h. | 1q (5h | 6q 5) 2 | 1h. /"
        doc["sections"]["coda"]["bass"] = "1,h. | 2,h. | 1,h. | 4,q 5,h | 1,h. /"
        found = checks.check(sc.build(doc))
    else:
        found = spoilt(*args)
    assert any(f.startswith(rule) for f in found), found


def test_planted_density_and_bounds():
    doc = copy.deepcopy(sc.load("home"))
    doc["bpm"] = 400
    found = checks.check(sc.build(doc))
    assert any(f.startswith("density") for f in found) and any(f.startswith("bounds") for f in found)


def test_a_marked_dissonance_is_allowed_and_an_unmarked_one_is_not():
    assert checks.check(render.piece("dread")) == []
    doc = copy.deepcopy(sc.load("dread"))
    doc["sections"]["A"]["tune"] = doc["sections"]["A"]["tune"].replace("!", "")
    assert any(f.startswith("dissonance") for f in checks.check(sc.build(doc)))


def test_bars_are_counted():
    with pytest.raises(sc.ScoreError):
        sc.read("1q 2 3 | 1q 2 |", sc.Fr(3))
    with pytest.raises(sc.ScoreError):
        sc.read("1q 2 8 |", sc.Fr(3))


def steps(text):
    return [n.step for n in sc.read(text.replace("|", " "), None, where="motif")[0]]


def test_a_motif_can_be_called_by_name():
    notes, whole = sc.read("{home^2*2<~}", None, {"home": "1q 5h 6q 5q 3q 2q 1h"})
    assert [n.step for n in notes] == [-(s + 2) for s in (0, 1, 2, 4, 5, 4, 0)] and whole == 18 and notes[0].dur == 4


def plain(line):
    """Without the notes that are only said again."""
    return [s for i, s in enumerate(line) if i == 0 or s != line[i - 1]]


def test_the_motifs_are_one_family():
    m = {n: (steps(v["notes"]), v["kin"]) for n, v in sc.common("motifs")["motifs"].items()}
    home = m["home"][0]
    assert home == [0, 4, 5, 4, 2, 1, 0]
    assert m["loss"][0] == [7 - s for s in home]                       # upside down, from the octave
    assert [s % 7 for s in m["road"][0]] == [s % 7 for s in home[::-1]]    # backwards; the last note an octave up
    assert m["dread"][0] == home[:-1] and "b5" in sc.common("motifs")["motifs"]["dread"]["notes"]
    assert m["council"][0] == home[:-1]
    for n in ("court", "holy", "war"):
        assert plain(m[n][0]) == home, n
    assert m["loss"][0] != home and m["road"][0] != home                # planted: the test can tell them apart


def test_the_pieces_are_made_of_them():
    """Each piece's tune holds its motif, note after note."""
    m = {n: plain(steps(v["notes"])) for n, v in sc.common("motifs")["motifs"].items()}
    where = {"home": "home", "home_night": "home", "victory": "home", "loss": "council", "road_day": "road", "road_night": "road", "death": "loss", "dread": "dread", "court": "court",
             "war": "war", "holy": "holy", "vault": "holy", "council": "council"}
    def holds(piece, motif):
        q = plain([n.step for n in sc.read(sc.sections_of(sc.load(piece))["A" if piece != "home_night" else "coda"]["tune"], render.piece(piece).bar)[0]])
        want = m[motif][:6]
        return any([s - q[i] + want[0] for s in q[i:i + len(want)]] == want for i in range(len(q)))
    for piece, motif in where.items():
        assert holds(piece, motif), (piece, motif)
    assert not holds("home", "loss") and not holds("death", "home")    # planted


def test_every_people_has_its_own_music():
    have = {p.stem for p in (sc.ROOT / "data" / "cultures").glob("[a-z]*.json")}
    rows = sc.common("cultures")["cultures"]
    assert have == set(rows)
    cells = ([0, 4], [4, 5, 4], [5, 4, 2], [2, 1, 0])
    seen = {}
    for name, c in rows.items():
        s = steps(c["motif"])
        assert 4 <= len(s) <= 8, name
        assert any(s[i:i + len(c_)] == c_ for c_ in cells for i in range(len(s))), f"{name}: nothing of home in {s}"
        tune = steps((c["sections"] if name != "hearthfolk" else sc.load("home")["sections"])["A"]["tune"].replace("/?", "").replace("/", ""))
        assert any(tune[i:i + len(s)] == s for i in range(len(tune))), f"{name}: its motif is not in its tune"
        assert c["mode"] in sc.MODES and c["rhythm"] and c["ensemble"]["lead"] in SPECS
        seen.setdefault((c["mode"], c["meter"], c["ensemble"]["lead"], c["ensemble"]["figure"]), []).append(name)
    assert all(len(v) == 1 for v in seen.values()), seen
    assert not any([0, 1, 2, 3, 4, 5][i:i + len(c_)] == c_ for c_ in cells for i in range(6))     # planted: a scale is no kin


def test_any_score_can_be_given_to_another_people():
    """The jig of the feast for all of them: it can be read and built, by their mode and their instruments."""
    for people in sc.common("cultures")["cultures"]:
        p = sc.build(sc.for_people(sc.load("feast"), people))
        assert p.mode == sc.common("cultures")["cultures"][people]["mode"] and len(p.notes) > 500


# ---- the sound of a whole piece -------------------------------------------------------------------------------------

def test_the_same_seed_gives_the_same_samples():
    a, b = (render.sound("tavern_jig")[1]["main"] for _ in range(2))
    assert np.array_equal(np.round(a * 32767), np.round(b * 32767))
    p = render.piece("tavern_jig")
    p.doc["seed"] = 999
    c = render.finish(p, render.mix(p))["main"]
    assert not np.array_equal(np.round(a * 32767), np.round(c * 32767))


def novelty(x):
    m = np.mean(x, axis=1) if x.ndim == 2 else x
    _, _, s = signal.stft(m, SR, nperseg=1024, noverlap=1024 - 441, padded=False, boundary=None)
    d = np.maximum(0, np.diff(np.log(1e-4 + np.abs(s)), axis=1)).sum(axis=0)
    return d - signal.medfilt(d, 41)


def lag_ms(nov, times):
    """By how much the written beginnings must be moved to lie on the measured ones."""
    best = (-1e9, 0)
    for lag in range(-20, 21):
        i = np.round((np.asarray(times) - 0.5 * 1024 / SR) * 100).astype(int) + lag
        i = i[(i >= 0) & (i < nov.size)]
        v = float(np.mean(np.maximum(0, nov[i])))
        best = max(best, (v, -abs(lag), lag)) if len(best) == 3 else (v, -abs(lag), lag)
    return best[2] * 10


def written(name, row):
    """The beginnings of notes by the manifest's bar lines, of the players that begin quickly enough to be measured (no
    voices, no drones: they swell for a fifth of a second)."""
    p = render.piece(name)
    slow = {q for q, v in p.players.items() if dict(SPECS[v["instrument"]], **v.get("as", {})).get("attack", 0.0) >= 0.15}
    bars = row["score"]["bars_ms"]
    every = {q for q in p.players}
    out = set()
    for n in p.notes:
        if n.player not in slow or slow == every:
            b = min(int(n.at / p.bar), len(bars) - 2)
            inside = (n.t - p.bars[b]) / (p.bars[b + 1] - p.bars[b])
            out.add(round((bars[b] + (bars[b + 1] - bars[b]) * inside) / 1000, 4))
    return sorted(out)


@pytest.mark.parametrize("name", render.every())
def test_the_file_fits_its_bars_and_its_plan(name):
    row = MANIFEST[render.file_of(name)]
    p = render.piece(name)
    x = k.read(render.OUT / (row["name"] + ".ogg"))
    s = row["score"]
    assert abs(x.shape[0] / SR - row["seconds"]) < 0.05
    bars = s["bars_ms"]
    assert len(bars) == len(p.bars) and all(abs(b / 1000 - (q + render.LEAD)) < 0.002 for b, q in zip(bars, p.bars)), "rendered from another score"
    assert all(b > a for a, b in zip(bars, bars[1:])) and bars[-1] / 1000 < row["seconds"]
    assert s["exits"] and s["exits"][-1] == len(bars) - 1
    # the onsets that are measured lie on the lines, at the beginning and at the end
    nov = novelty(x)
    t = written(name, row)
    half = len(t) // 2
    for part in (t[:half], t[half:]):
        assert -30 <= lag_ms(nov, part) <= 70, f"{name}: {lag_ms(nov, part)} ms off"
    lufs, peak = k.lufs(x if not p.doc.get("mono") else x), k.peak_db(x)
    assert abs(lufs - p.doc["lufs"]) < 1.0 and -23.6 <= lufs <= -18.4, f"{name}: {lufs:.1f} LUFS, the plan is {p.doc['lufs']}"
    assert peak <= -1.5 and np.max(np.abs(x)) < 0.98, f"{name}: peak {peak:.1f} dB"
    quiet = np.max(np.abs(x[-SR // 20:]))
    assert quiet < 0.01, "it is cut off"


def test_planted_bars_and_loudness():
    row = MANIFEST["sc_home"]
    x = k.read(render.OUT / "sc_home.ogg")
    nov, t = novelty(x), written("home", row)
    assert -30 <= lag_ms(nov, t) <= 70
    assert not -30 <= lag_ms(nov, [v + 0.15 for v in t]) <= 70
    half = len(t) // 2
    assert not -30 <= lag_ms(nov, [v * 1.002 for v in t[half:]]) <= 70, "a tempo a fifth of a percent off is seen at the end"
    assert abs(k.lufs(x * 1.3) - (-22.0)) > 1.0


def test_the_layers_fit_on_top():
    row = MANIFEST["sc_war"]
    assert row["score"]["layers"] == ["drums"]
    a, b = k.read(render.OUT / "sc_war.ogg"), k.read(render.OUT / "sc_war_drums.ogg")
    assert abs(a.shape[0] - b.shape[0]) < 64
    n = min(a.shape[0], b.shape[0])
    both = k.peak_db(a[:n] + b[:n])
    assert both < 2.0, both                                             # played at -5 dB and more below full (score.json gain_db)
    assert both + RULES["gain_db"]["war"] < -1.5


def test_every_state_has_its_pieces_and_the_pauses_are_long():
    ids = {r["score"]["id"] for r in MANIFEST.values() if "score" in r}
    for name, st in RULES["states"].items():
        for pid in st["pieces"]:
            if "{people}" in pid:
                for people in sc.common("cultures")["cultures"]:
                    assert people == "hearthfolk" or pid.replace("{people}", people) in ids
            elif "{land}" in pid:
                for land in sc.common("lands")["lands"]:
                    assert pid.replace("{land}", land) in ids
                assert pid.split("@")[0] in ids
            else:
                assert pid in ids, f"{name}: {pid} is not there"
    for name in ("home", "town", "road", "road_night", "wild", "home_night"):
        assert RULES["states"][name]["pause_s"][0] >= 180, name
    assert "no_such_piece" not in ids                                   # planted
    for t in RULES["tavern"]["tunes"]:
        assert t in ids
    for people in sc.common("cultures")["cultures"]:
        assert RULES["tavern"]["ballad"].replace("{people}", people) in ids


def test_every_kind_of_country_is_one_lands():
    """No family of biomes belongs to two lands, and none is named that the world has not."""
    index = json.loads((sc.ROOT / "data/biomes/_index.json").read_text(encoding="utf-8"))["biomes"]
    families = {b["family"] for b in index}
    named = [f for w in sc.common("lands")["lands"].values() for f in w["families"]]
    assert len(named) == len(set(named)) and set(named) == families - {"temperate"}
    assert len(set(named + ["cold"])) != len(named + ["cold"])          # planted: one twice


def test_nothing_lies_about():
    names = {p.stem for p in render.OUT.glob("sc_*.ogg")}
    assert names == set(MANIFEST)
    assert sum(p.stat().st_size for p in render.OUT.glob("sc_*.ogg") if not any(q in p.name for q in ("ballad", "fight_", "wild_"))) < 13.5e6
    assert sum(p.stat().st_size for p in render.OUT.glob("sc_ballad_*.ogg")) < 6.0e6       # eleven songs, their twelve voices; one plays at a time
    assert sum(p.stat().st_size for p in render.OUT.glob("sc_wild_*.ogg")) < 4.0e6


def test_the_tune_is_not_buried():
    """Where a tune leads it stands no more than 7 LU under everything else together (two loud pieces, played again)."""
    for name in ("war", "feast"):
        low = {s: d for s, _, d in render.balance(name)}
        assert min(low.values()) > -7.0, (name, low)
    p = render.piece("home")                                            # planted: a flute that whispers
    p.players["flute"]["gain"] = -14
    alone = sum(render.mix(p, "flute").values())
    rest = sum(render.mix(p).values()) - alone
    i, j = int(p.bars[4] * SR), int(p.bars[12] * SR)
    assert k.lufs(alone[i:j]) - k.lufs(rest[i:j]) < -7.0


# ---- voices and layers ----------------------------------------------------------------------------------------------

def test_the_fight_without_its_layers_is_as_thin_as_it_was():
    """The limit of the whole went from 30 to 35 with the layers of peril: the four players alone are held to 30."""
    p = render.piece("fight")
    alone = [n for n in p.notes if "layer" not in p.players[n.player]]
    p.doc["most_a_second"] = 30
    p.notes = alone
    assert checks.density(p) == []
    p.notes = render.piece("fight").notes
    assert checks.density(p) != []                     # planted: with every layer the old limit is passed


BALLADS = [n for n in render.every() if n.startswith("ballad@")]


@pytest.mark.parametrize("name", BALLADS)
def test_a_ballad_is_sung_on_its_notes(name):
    """The voice in the shipped file stands on the tune: the middle of every long note, by autocorrelation, in cents."""
    import voices
    row = MANIFEST[render.file_of(name)]["score"]
    p = render.piece(name)
    who = row["layers"][0]
    x = np.mean(k.read(render.OUT / f"{render.file_of(name)}_{who}.ogg"), axis=1)
    off = []
    for n in [q for q in p.notes if q.player == who and q.s > 0.7][:14]:
        a = int((n.t + render.LEAD + 0.3 * n.s) * SR)
        pitch = voices.pitch_of(x[a:a + int(0.3 * SR)], 80.0, 900.0)
        pitch = pitch[pitch > 0]
        if pitch.size > 3:
            c = 1200 * math.log2(float(np.median(pitch)) / ins.hz(n.midi))
            off.append((c + 600) % 1200 - 600)
    assert len(off) >= 6 and float(np.median(np.abs(off))) < 35, off
    assert not float(np.median(np.abs(np.array(off) + 100))) < 35     # planted: a voice a semitone off is seen
    assert len(row["lines_ms"]) >= 4 and all(a < b for a, b in row["lines_ms"])
