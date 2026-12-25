"""The voices of the peoples in numbers: every people has its own, no two alike, a woman is no man, a child no grown-up, and
the files hold what the manifest says. Each rule has a fault planted that it must catch.
    python3 -B -m pytest -p no:cacheprovider tools/audio_synth/tests/test_voices.py
"""
import copy
import json
import math
import sys
from pathlib import Path

import numpy as np
import pytest

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import voices as vo  # noqa: E402

D = vo.data()
ROWS = json.loads(vo.MANIFEST.read_text(encoding="utf-8"))["sounds"]
APART = 1.2              # steps (voices.STEP): the nearest pair measured has 1.55; a people with itself 0


@pytest.fixture(scope="module")
def portraits() -> dict:
    return {p: vo.portrait(D, p) for p in D["peoples"]}


def test_every_people_of_the_world_has_a_voice():
    cultures = {json.loads(p.read_text(encoding="utf-8"))["id"] for p in (vo.ROOT / "data/cultures").glob("[a-z]*.json")}
    assert cultures == set(D["peoples"])
    assert {(r["voice"]["people"], r["voice"]["throat"]) for r in ROWS} == {(p, t) for p in D["peoples"] for t in D["throats"]}


def test_no_two_peoples_speak_alike(portraits):
    near = min((vo.apart(portraits[a], portraits[b]), a, b) for a in portraits for b in portraits if a < b)
    assert near[0] > APART, near


def test_planted_a_people_with_anothers_voice_is_caught(portraits):
    bad = copy.deepcopy(D)
    bad["peoples"]["fenfolk"] = dict(bad["peoples"]["fjordfolk"], about="a copy")
    assert vo.apart(vo.portrait(bad, "fenfolk"), portraits["fjordfolk"]) < APART


@pytest.mark.parametrize("people", ["hearthfolk", "forgefolk", "canopy_kin"])
def test_sex_and_age_are_heard(people):
    hz = {t: vo.portrait(D, people, t)["hz"] for t in ("man_1", "woman_1", "woman_2", "child")}
    st = lambda a, b: 12 * math.log2(hz[a] / hz[b])
    assert st("woman_1", "man_1") > 6 and st("child", "woman_2") > 2.5
    assert not st("woman_1", "woman_2") > 6          # planted: two women are not taken for a man and a woman


def test_moods_are_heard():
    hz = {}
    for i, (mood, syl) in enumerate(D["takes"]):
        hz.setdefault(mood, []).append(vo.measures(vo.take(D, "hearthfolk", "man_2", i))["hz"])
    m = {k: float(np.median(v)) for k, v in hz.items()}
    assert m["low"] < m["talk"] < m["call"] and m["cross"] > m["low"]


def test_the_same_throat_says_the_same_to_the_bit():
    a, b = vo.take(D, "wellfolk", "old_man", 3), vo.take(D, "wellfolk", "old_man", 3)
    assert np.array_equal(a, b) and not np.array_equal(a[:9000], vo.take(D, "wellfolk", "old_man", 4)[:9000])


def silences(x: np.ndarray, takes: list[dict]) -> list[float]:
    """How loud it is between the takes, in dB under the takes."""
    out = []
    on = np.concatenate([x[int(t["at"] * vo.SR):int((t["at"] + t["s"]) * vo.SR)] for t in takes])
    ref = float(np.sqrt(np.mean(on ** 2)))
    for t in takes:
        gap = x[int((t["at"] + t["s"] + 0.03) * vo.SR):int((t["at"] + t["s"] + D["gap_s"] - 0.03) * vo.SR)]
        out.append(20 * math.log10(float(np.sqrt(np.mean(gap ** 2))) / ref + 1e-9))
    return out


@pytest.mark.parametrize("row", ROWS[:: 9], ids=lambda r: r["name"])
def test_the_file_holds_its_takes(row):
    path = vo.OUT / f"{row['name']}.ogg"
    assert path.stat().st_size == row["voice"]["bytes"]
    x = vo.k.read(path)[:, 0]
    takes = row["voice"]["takes"]
    assert [[t["mood"], t["syl"]] for t in takes] == D["takes"]
    assert max(silences(x, takes)) < -40
    off = [dict(t, at=t["at"] + 0.4) for t in takes]
    assert max(silences(np.concatenate((x, np.zeros(vo.SR))), off)) > -40       # planted: places that are not where the takes are


def test_a_mutter_is_short_and_the_whole_is_small():
    s = [t["s"] for r in ROWS for t in r["voice"]["takes"]]
    assert max(s) < 4.0 and float(np.median(s)) < 1.7
    assert sum(r["voice"]["bytes"] for r in ROWS) < 7_500_000
