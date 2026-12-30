"""U01 to U08 and V01 to V04 of town_lint: what makes a place unlike the others, and the quarters' names; each rule with a planted fault."""
import copy
import importlib.util
import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
spec = importlib.util.spec_from_file_location("town_lint", ROOT / "tools/town_life/town_lint.py")
tl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tl)

DOC = json.loads((tl.THEME / "characters.json").read_text(encoding="utf-8"))
ASKED = tl.characters_asked()
QUARTERS = json.loads((tl.THEME.parent / "lands/quarters.json").read_text(encoding="utf-8"))["quarters"]
KINDS = set(QUARTERS)
OUT = {k for k, q in QUARTERS.items() if "hamlet" in q["sizes"]}
NAMES = {f.parts[-3]: json.loads(f.read_text(encoding="utf-8")) for f in tl.THEME.parent.parent.glob("*/lands/quarter_names.json")}


def test_shipped_is_clean():
    assert tl.validate_characters(DOC, *ASKED) == []
    assert len(NAMES) == 2
    for d in NAMES.values():
        assert tl.validate_quarter_names(d, KINDS, OUT) == []


@pytest.mark.parametrize("code,fault", [
    ("U01", lambda d: d["customs"][0].update(hour=22)),
    ("U01", lambda d: d["customs"][0].update(hour=8)),
    ("U01", lambda d: d["customs"][1]["act"].update(minutes=90)),
    ("U02", lambda d: d["customs"][0].update(at=["dragon"])),
    ("U02", lambda d: d["customs"][0].update(off=["boredom"])),
    ("U03", lambda d: d["customs"][2].update(prompt="Look")),
    ("U03", lambda d: d["customs"][2]["act"].update(cost=9)),
    ("U03", lambda d: d["customs"][3]["act"]["effects"].append({"coin": 5})),
    ("U03", lambda d: d["customs"][5]["act"]["chance"].pop("lose_text")),
    ("U04", lambda d: d["traits"].pop("vain")),
    ("U04", lambda d: d["traits"].update(eats_hats="eats hats")),
    ("U05", lambda d: d["forms"].pop("quay")),
    ("U05", lambda d: d["middles"].update(dragon="with a dragon")),
    ("U06", lambda d: d["sight_not"].append("moon")),
    ("U07", lambda d: d["words"].pop("sight")),
    ("U08", lambda d: d["customs"].append(copy.deepcopy(d["customs"][0]))),
])
def test_planted_characters(code, fault):
    d = copy.deepcopy(DOC)
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_characters(d, *ASKED)}


@pytest.mark.parametrize("code,fault", [
    ("V01", lambda d: d["kinds"].pop("castle")),
    ("V01", lambda d: d["outlying"].pop("fold")),
    ("V02", lambda d: d["kinds"]["market"].append({"name": "the Exceedingly Long Market", "in": "in it"})),
    ("V02", lambda d: d["spare"].append({"name": "Nowhere", "in": "Nowhere"})),
    ("V03", lambda d: d["asks"].update(homes=["weather"])),
    ("V03", lambda d: d["lies"].update(bank="sea")),
    ("V04", lambda d: d["spare"].append(dict(d["spare"][0]))),
])
def test_planted_names(code, fault):
    d = copy.deepcopy(NAMES[sorted(NAMES)[0]])
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_quarter_names(d, KINDS, OUT)}
