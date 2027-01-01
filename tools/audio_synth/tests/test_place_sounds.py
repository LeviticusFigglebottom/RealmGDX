"""The sounds of the places and the recipes that mix them: loops that close and do not repeat, no clipping, 37 lands and 27
underworlds of which no two are the same, and the same sums as in the game. Each check catches a planted fault."""
import copy
import json
import sys
from pathlib import Path

import numpy as np
import pytest

HERE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(HERE))
import au_kit as k  # noqa: E402
import place_loops  # noqa: E402
import place_mix as m  # noqa: E402
import place_sheets  # noqa: E402

D = m.load()
ROWS = json.loads((m.AUDIO / "place_sounds.json").read_text(encoding="utf-8"))["sounds"]
AMB = [r["name"] for r in ROWS if r["kind"] == "amb"]
SFX = [r["name"] for r in ROWS if r["kind"] == "sfx"]
BIOMES = list(D["biomes"])
KINDS = list(D["dungeons"])
# au_kit.repeat_strength looks from half a second on: there every slow swell is like itself. A pattern a listener would
# notice is still there four seconds later; a swell is not. Below 0.7 of the loop's own variance is no pattern.
FROM_S, MOST = 4.0, 0.7


def repeats(x: np.ndarray) -> float:
    """repeat_strength from FROM_S on. A loop whose loudness hardly moves (under 1 dB) has no pattern to notice."""
    e = 10 * np.log10(np.mean(np.mean(k.stereo(x) ** 2, axis=1)[: x.shape[0] // 4410 * 4410].reshape(-1, 4410), axis=1) + 1e-9)
    return k.repeat_strength(x, FROM_S) if float(np.std(e)) > 1.0 else 0.0


@pytest.mark.parametrize("name", AMB)
def test_a_loop_closes_and_does_not_repeat(name):
    x = m.sound(name)
    assert k.loop_ok(x), k.seam(x)
    assert repeats(x) < MOST
    assert k.peak_db(x) <= -3.0 and -36.6 <= k.lufs(x) <= -21.5


def test_planted_a_cut_loop_and_a_beat_are_caught():
    x = m.sound("pl_surf")
    assert not k.loop_ok(np.vstack((x[: x.shape[0] // 3] * 0.2, x[x.shape[0] // 3:])))
    n = np.arange(m.sound("pl_rain_steady").shape[0])
    assert repeats(m.sound("pl_rain_steady") * (0.1 + (n % (3 * k.SR) < 9000))[:, None]) > MOST


def test_loops_never_line_up():
    s = sorted(r["seconds"] for r in ROWS if r["kind"] == "amb")
    assert min(b - a for a, b in zip(s, s[1:])) > 0.04        # two that begin together are apart after one round


@pytest.mark.parametrize("name", SFX)
def test_a_call_begins_and_ends_in_silence(name):
    x = k.read(m.AUDIO / "sfx" / f"{name}.ogg")
    assert k.peak_db(x) <= -0.5
    assert float(np.max(np.abs(x[:4]))) < 0.08 and float(np.max(np.abs(x[-32:]))) < 0.02       # level_audit's bounds


def test_size_and_every_cue_is_used():
    assert sum(r["bytes"] for r in ROWS) < 12_500_000
    used = {r["cue"] for part in ("layers", "calls") for r in D[part].values()} | {"pl_thunder_near", "pl_thunder_mid", "pl_thunder_far"}
    assert set(AMB) | {n.rsplit("_", 1)[0] for n in SFX} <= used
    for r in ROWS:
        assert (m.AUDIO / ("amb" if r["kind"] == "amb" else "sfx") / f"{r['name']}.ogg").stat().st_size == r["bytes"]
    assert set(AMB) == {"pl_" + n for n in place_loops.LOOPS}


# ------------------------------------------------------------------------------------------------ no two alike
NEAREST = 0.75        # apart(): see place_mix. The nearest pair measured is above it; two of one recipe have 0


@pytest.mark.parametrize("places", [BIOMES, KINDS], ids=["biomes", "dungeons"])
def test_no_two_places_sound_the_same(places):
    assert len(places) == (40 if places is BIOMES else 30)
    near = min((m.apart(v), pair, v) for pair, v in m.likeness(D, places).items())
    assert near[0] > NEAREST, near


def test_planted_a_copied_recipe_is_caught():
    bad = copy.deepcopy(D)
    bad["dungeons"]["under:sewer"] = bad["dungeons"]["under:warren"]
    assert m.apart(m.likeness(bad, KINDS)[("under:sewer", "under:warren")]) < 0.01
    bad["biomes"]["fen"] = bad["biomes"]["lakeland"]
    assert m.apart(m.likeness(bad, ["lakeland", "fen"])[("lakeland", "fen")]) < NEAREST


def moved(d: dict, place: str) -> float:
    """How much of a place changes between a summer noon and a summer night: its calls (0..1) and its bed (6 dB count as 1)."""
    day, night = (m._place_facts(d, place, {"hour": h, "season": "summer"}) for h in (13.0, 1.0))
    a, b = m.calls(d, place, day, "summer"), m.calls(d, place, night, "summer")
    calls = sum(abs(a.get(n, 0) - b.get(n, 0)) for n in set(a) | set(b)) / max(sum(a.values()), sum(b.values()))
    return calls + float(np.mean(np.abs(m.bed(d, place, day, "summer") - m.bed(d, place, night, "summer")))) / 6.0


@pytest.mark.parametrize("place", [b for b in BIOMES if b != "underdeep"])
def test_night_is_not_day(place):
    assert moved(D, place) > 0.35


def test_planted_a_land_without_hours_is_caught():
    bad = copy.deepcopy(D)
    for part in ("layers", "calls"):
        for r in bad[part].values():
            r["by"] = [c for c in r.get("by", []) if c[0] not in ("hour", "sun", "night", "temp")]
    assert moved(bad, "temperate_meadow") < 0.05


@pytest.mark.parametrize("place", BIOMES)
def test_every_land_has_its_hours_and_its_year(place):
    y = m.year(D, place)
    assert y["season"] >= 0.08 and y["night"] >= 0.10, (place, round(y["season"], 3), round(y["night"], 3))


def test_planted_a_land_without_its_turn_is_caught():
    bad = copy.deepcopy(D)
    for place in ("glacier", "desert_dunes", "ashlands", "underdeep"):
        del bad["biomes"][place]["turn"]
        assert m.year(bad, place)["season"] < 0.08
    assert m.year(bad, "underdeep")["night"] < 0.10


# ------------------------------------------------------------------------------------------------ a room's own air
ROOMS = json.loads((m.AUDIO / "world" / "tests" / "composed_rooms.json").read_text(encoding="utf-8"))["places"]
ROOM_NEAREST = 0.25        # apart() of two rooms of one place whose rows are not the same. Rooms lie wall to wall and share a kind: less than two kinds differ


def known_by(room: dict) -> list[str]:                       # SoundFacts.room_names
    return [room["label"].lower().replace("'", "").replace(" ", "_"), *room["things"]]


def room_faults(d: dict) -> list[str]:
    out = []
    for key, a in d["airs"].items():
        for part in ("layers", "calls"):
            out += [f"{key}: no {part[:-1]} {n}" for n in a.get(part, {}) if n not in d[part]]
        if set(a) - {"what", "bed", "say", "layers", "calls"} or not a.get("what"):
            out.append(f"{key}: a word nobody reads, or no `what`")
    return out


def room_apart(d: dict, place: str, a: tuple[str, float], b: tuple[str, float]) -> float:
    beds, says = [], []
    for air, asleep in (a, b):
        x = m.facts(d, {"asleep": asleep}, 20.0)
        beds.append(m.bed(d, place, x, "summer", air=air))
        c = m.calls(d, place, x, air=air)
        says.append({n: g / (sum(c.values()) or 1.0) for n, g in c.items()})
    use = np.maximum(*beds) > max(float(np.max(b_)) for b_ in beds) - 45.0
    return m.apart((float(np.mean(np.abs(beds[0] - beds[1])[use])), 1.0 - sum(min(says[0].get(n, 0.0), says[1].get(n, 0.0)) for n in says[0])))


def nearest_rooms(d: dict, place: str) -> tuple:
    own = sorted({(m.air_of(d, place, known_by(r)), float(r.get("asleep", 0))) for r in ROOMS[place]})
    return min((room_apart(d, place, a, b), a, b) for i, a in enumerate(own) for b in own[i + 1:] if a[0] != b[0])


def test_the_rows_of_the_rooms_name_what_there_is():
    assert room_faults(D) == []
    bad = copy.deepcopy(D)
    bad["airs"]["ship"]["layers"]["no_such"] = 1
    assert room_faults(bad) == ["ship: no layer no_such"]


@pytest.mark.parametrize("place", list(ROOMS))
def test_two_rooms_of_a_place_are_told_apart(place):
    near = nearest_rooms(D, place)
    assert near[0] > ROOM_NEAREST, near
    without = [r["label"] for r in ROOMS[place] if not m.air_of(D, place, known_by(r))]
    assert without or place == "under:smugglers_cove"          # silence is a part of it: in a cove the sea is in every room


def test_planted_two_rooms_with_one_air_are_caught():
    bad = copy.deepcopy(D)
    bad["airs"]["ashring"] = dict(bad["airs"]["the_ember_room"])
    assert nearest_rooms(bad, "under:barrow")[0] < 0.01


@pytest.mark.parametrize("place", list(ROOMS))
def test_a_room_is_never_much_louder_than_its_kind_and_a_loop_keeps_its_pitch(place):
    def loud(air, asleep):
        return 10 * np.log10(np.sum(10 ** (m.bed(D, place, m.facts(D, {"asleep": asleep}, 20.0), "summer", air=air) / 10)))
    kind = m.layers(D, place)
    for r in ROOMS[place]:
        air = m.air_of(D, place, known_by(r))
        assert loud(air, 1.0) < loud("", 0.0) + 2.0, r["label"]
        assert len(m.heard(D, m.gains(D, place, m.facts(D, {"asleep": 1.0}, 20.0), air=air))) <= 6, r["label"]
        for n, w in m.layers(D, place, air).items():
            assert n not in kind or w[1] == kind[n][1], (r["label"], n)


def test_a_room_without_a_row_is_as_its_kind_and_no_room_is_above_ground():
    assert m.air_of(D, "under:barrow", ["the_lamp_room", "lamptree"]) == "" == m.air_of(D, "jungle", ["ship"])
    assert m.air_of(D, "under:barrow", ["ribs", "the_ember_room"]) == "the_ember_room"
    x = m.facts(D, {}, 20.0)
    for place in ROOMS:
        assert m.gains(D, place, x) == m.gains(D, place, x, air=m.air_of(D, place, ["what_nobody_wrote_down"]))
    assert m.gains(D, "under:barrow", x) != m.gains(D, "under:barrow", x, air="ship")          # planted: a room with a row is not


def test_the_sleepers_are_heard_only_while_they_sleep():
    def there(f):
        return "sleepers" in m.gains(D, "under:barrow", m.facts(D, f, 20.0), air="the_low_shelves")
    assert there({"asleep": 1.0}) and there({"asleep": 0.34}) and not there({}) and not there({"asleep": 1.0, "hush": 1.0})


# ------------------------------------------------------------------------------------------------ loudness of the whole
def test_the_loudest_weather_does_not_clip():
    top = {}
    for w in ("clear", "storm", "blizzard", "sandstorm"):
        for p in BIOMES:
            x = m.facts(D, {"hour": 14.0, "wind": 1.0, "rain": 0.95 if w in ("storm", "blizzard") else 0.0, "temp": -5.0 if w == "blizzard" else 25.0,
                            "woods": 1.0, "town": 1.0, "people": 300}, 3.0) | {"gust": 1.3}
            top[p, w] = sum(g * float(np.max(np.abs(m.sound(D["layers"][n]["cue"])))) for n, g in m.heard(D, m.gains(D, p, x, "summer", w), x["town"]).items())
    worst = max(top, key=top.get)                     # where all peaks together would be highest: that one is mixed and measured
    for p, w in (worst, ("jungle", "storm"), ("coastal_cliffs", "storm")):
        rain = 0.95 if w in ("storm", "blizzard") else 0.0
        y = place_sheets.render(D, p, 12.0, lambda t: {"hour": 14.0, "wind": 1.0, "rain": rain, "temp": 25.0, "woods": 1.0, "lightning": 0.9}, "summer", w, thunder=[(1.0, 0.3)])
        assert k.peak_db(y) < -1.0, (p, w, k.peak_db(y))
        assert k.peak_db(y * 8) > -1.0                # planted: 18 dB more would be caught


def test_weather_is_heard_and_a_wall_dulls_it():
    def loud(f, w):
        return 10 * np.log10(np.sum(10 ** (m.bed(D, "temperate_meadow", m.facts(D, f, 5.0), "summer", w) / 10)))
    calm, light, heavy = loud({"wind": 0.2}, "clear"), loud({"wind": 0.25, "rain": 0.3}, "rain"), loud({"wind": 0.4, "rain": 0.94}, "storm")
    assert light > calm + 1.0 and heavy > light + 4.0, (calm, light, heavy)
    g = [m.gains(D, "temperate_meadow", m.facts(D, {"wind": 0.25, "rain": 0.62, "roof": r, "walls": r}), "summer", "rain") for r in (0, 1)]
    assert g[1]["rain_steady"] < 0.4 * g[0]["rain_steady"] and "rain_roof" in g[1] and "rain_roof" not in g[0]


def test_the_game_was_given_the_same_numbers():
    want = m.agree_rows(D)
    assert json.loads(m.AGREE.read_text(encoding="utf-8"))["rows"] == json.loads(json.dumps(want)), "python tools/audio_synth/place_mix.py agree"
    bad = copy.deepcopy(D)
    bad["rule"]["gust"]["depth"] = 0.7
    assert m.agree_rows(bad) != want
