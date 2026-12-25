"""Planted faults for the fair's rules (F01..F06) of tools/town_life/town_lint.py: the shipped file is clean."""
from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_lint as tl  # noqa: E402

DOC = json.loads((tl.THEME / "fair.json").read_text(encoding="utf-8"))
TOP, KINDS = tl.load(tl.THEME)
VIS = tl.load_visitors(tl.THEME, TOP)
FOLK = {r["key"] for r in json.loads((tl.ROOT / "data/ai/belorgard_residents.json").read_text(encoding="utf-8"))["residents"]}
MODELS = tl.prop_models()


def test_shipped_fair_is_clean():
    assert tl.validate_fair(DOC, VIS, KINDS, FOLK, MODELS) == []


@pytest.mark.parametrize("code,fault", [
    ("F01", lambda d, v: v["map_seller"].pop("rare")),
    ("F01", lambda d, v: v["map_seller"]["rare"].update(qty=[2, 5])),
    ("F01", lambda d, v: v["map_seller"]["rare"].update(id=v["pepper_pedlar"]["stock"][0]["id"])),
    ("F01", lambda d, v: v["map_seller"]["rare"].update(use={"keep": "x"})),
    ("F02", lambda d, v: d["hours"].update(until=7)),
    ("F02", lambda d, v: d["seasons"].pop()),
    ("F03", lambda d, v: d["butts"]["marks"][2].update(points=1)),
    ("F04", lambda d, v: d["butts"]["rivals"].update(nobody=3)),
    ("F04", lambda d, v: d["ring"]["rivals"]["orin_forge"].update(habit="sleeper")),
    ("F05", lambda d, v: d["prize"].update(sum=4000)),
    ("F05", lambda d, v: d.update(entry=0)),
    ("F06", lambda d, v: d["words"].pop("hit_peg")),
    ("F06", lambda d, v: d["stand"]["ring"].append("a_thing_nobody_made")),
])
def test_planted(code, fault):
    d, v = copy.deepcopy(DOC), copy.deepcopy(VIS)
    fault(d, v)
    assert code in {f.split(" ")[0] for f in tl.validate_fair(d, v, KINDS, FOLK, MODELS)}


def test_the_council_sits_after_the_games():
    sits = json.loads((tl.THEME / "council_hall.json").read_text(encoding="utf-8"))["from_hour"]
    assert tl.validate_fair(DOC, VIS, KINDS, FOLK, MODELS, sits) == []
    assert "F02" in {f.split(" ")[0] for f in tl.validate_fair(DOC, VIS, KINDS, FOLK, MODELS, DOC["hours"]["until"] - 1)}
