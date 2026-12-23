"""The road gauge (lane Y, ledger G137) on roads made by hand."""
import importlib.util
import json
from pathlib import Path

HERE = Path(__file__).resolve().parents[1] / "road_gauge.py"
spec = importlib.util.spec_from_file_location("road_gauge", HERE)
g = importlib.util.module_from_spec(spec)
spec.loader.exec_module(g)


def doc(times, minutes=20.0, text="[@interact] Meet the caravan"):
    return {"seed": 1, "legs": [{"leg": "A -> B", "t0": 0.0, "played_s": minutes * 60.0}],
            "events": [{"t": t * 60.0, "cat": "act", "kind": "prompt", "text": text, "leg": "A -> B"} for t in times]}


def run(tmp_path, d, *more):
    f = tmp_path / "c.json"
    f.write_text(json.dumps(d), encoding="utf-8")
    return g.main(["--strict", str(f), *more])


def test_a_good_road_passes(tmp_path):
    assert run(tmp_path, doc([5, 10, 15])) == 0


def test_an_empty_stretch_and_a_crowd_fail(tmp_path):
    assert run(tmp_path, doc([3])) == 1
    assert run(tmp_path, doc([5, 6, 12])) == 1


def test_a_family_is_one_meeting_but_a_stream_is_not():
    assert g.occasions([0, 4, 9, 14]) == [0]
    assert len(g.occasions(range(0, 120, 10))) == 6


def test_watching_a_beast_is_nothing_to_act_on(tmp_path):
    assert run(tmp_path, doc([5, 10, 15], text="[@interact] Watch the deer")) == 1


def test_planted_the_middle_taken_out_turns_red(tmp_path):
    assert run(tmp_path, doc([5, 10, 15], 22.0), "--plant") == 1
