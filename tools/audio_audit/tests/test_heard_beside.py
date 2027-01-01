"""heard_beside.py: what the game asks for must have a file and come through the music and the rain; each check with a planted fault."""
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np
import pytest

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "audio_audit"))
import heard_beside as hb  # noqa: E402

RNG = np.random.default_rng(3)


@pytest.fixture(scope="module")
def bench() -> hb.Bench:
    return hb.Bench(ROOT)


def tone(hz: float, amp: float, s: float = 0.5) -> np.ndarray:
    return amp * np.sin(2 * np.pi * hz * np.arange(int(s * hb.k.SR)) / hb.k.SR)


def test_shipped_rows_are_heard():
    r = subprocess.run([sys.executable, "-B", str(ROOT / "tools/audio_audit/heard_beside.py")], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_row_is_whole():
    for r in hb.rows_of(ROOT):
        assert r["why"] and r["at_m"] > 0 and r["beside"], r


def test_planted_no_row_and_no_file(bench):
    assert bench.row({"when": "no.such.deed", "at_m": 1, "beside": ["music"]})["faults"] == ["no row in deeds.json"]
    assert bench.row({"cue": "no_such_cue", "reach": 20, "at_m": 1, "beside": ["music"]})["faults"] == ["no file for no_such_cue"]
    assert bench.row({"when": "site.locked", "at_m": 1, "beside": []})["faults"] == ["nothing to hear it beside"]


def test_planted_too_quiet_and_too_far(bench):
    row = {"cue": "beast_falls", "reach": 90.0, "at_m": 12, "beside": ["rain"]}
    assert not bench.row(row)["faults"]
    assert bench.row(row | {"db": -45.0})["faults"], "45 dB less is drowned"
    assert bench.row(row | {"at_m": 95})["faults"], "out of reach is not heard"


def test_noise_under_noise_is_drowned_and_over_it_is_not():
    rain = hb.steady(hb.spectrum(RNG.normal(0, 0.05, hb.k.SR)))
    under, over = (hb.loudest(hb.spectrum(RNG.normal(0, a, hb.k.SR // 2))) for a in (0.02, 0.2))
    assert hb.stands_out(under, rain) < 0 < hb.NEED_DB < hb.stands_out(over, rain)


def test_a_tone_counts_by_its_one_band():
    rain = hb.steady(hb.spectrum(RNG.normal(0, 0.05, hb.k.SR)))
    assert hb.stands_out(hb.loudest(hb.spectrum(tone(1000, 0.2))), rain) > hb.NEED_DB
    assert hb.stands_out(hb.loudest(hb.spectrum(tone(1000, 0.01))), rain) < 0


def test_planted_a_hiss_where_the_music_ends_is_no_proof():
    cue = np.full(hb.CENTRES.size, 1e-9)
    cue[8:14] = 1e-3
    mask = np.full(hb.CENTRES.size, 1e-14)
    mask[8:14] = 1e-2
    assert hb.stands_out(cue, mask) < 0
    assert hb.stands_out(np.full(hb.CENTRES.size, 1e-8), np.full(hb.CENTRES.size, 1e-14)) < 0, "nor is what nobody hears in a quiet room"


def test_the_way_takes_more_the_farther():
    near, far = hb.way(2.5, 30.0), hb.way(20.0, 30.0)
    assert abs(near[10] - 20 * np.log10(1 - 2.5 / 30)) < 1e-9
    assert np.all(far < near) and far[-1] < far[10], "far off it is duller too"
    assert np.all(hb.way(30.0, 30.0) < -100)


def test_several_files_the_weakest_counts(bench):
    assert len(hb.files_of(bench.audio, "beast_falls")) == 2
    assert not hb.files_of(bench.audio, "beast_fall"), "a name's beginning is not the name"


def test_rows_files_are_json_objects():
    for f in (ROOT / "game/audio/tests/heard_beside").glob("*.json"):
        assert set(json.loads(f.read_text("utf-8"))) == {"rows"}, f.name


def called(when: str, code: str) -> bool:
    """Whether the game names the deed: whole ("site.key"), or by its beginning with the rest joined on, and then only in a line
    that asks the bridge (told, told_loop, deed, deed_loop). Another table's words may begin alike."""
    if f'"{when}"' in code:
        return True
    parts = when.split(".")
    heads = [re.escape(".".join(parts[:i]) + ".") for i in range(1, len(parts))]
    return bool(heads) and re.search(r'\b(?:told|told_loop|deed|deed_loop)\([^\n]*"(?:' + "|".join(heads) + r')"', code) is not None


# Tables of which the game reads the deeds' names: DbBossLive._hear, LordVoices. Never deeds.json itself.
NAMED_IN = ("data/themes/fantasy/dungeons/boss_sounds.json", "data/ai/animal_voices.json")


def test_every_deed_is_asked_for_by_the_game():
    code = "\n".join([f.read_text("utf-8", errors="replace") for f in (ROOT / "game").rglob("*.gd") if "tests" not in f.parts and "tools" not in f.parts]
                     + [(ROOT / t).read_text("utf-8") for t in NAMED_IN])
    lost = [r["when"] for r in hb.rows_of(ROOT) if "when" in r and not called(r["when"], code)]
    assert not lost, lost
    assert not called("unheard.of.deed", code), "planted: a deed nobody asks for is found"
    assert not called("no.such.deed", code), "planted: a deed nobody asks for is found"
    assert not called("no.such.deed", 'var body := TownSchools.word("no." + no)'), "planted: another table's words are no call"
    assert called("light.out.torch", 'WorldAudioBridge.told(host, "light.out." + kind)')
