"""Q01 to Q06 of town_lint: what a quarter is made of (lands/quarters.json), each rule with a planted fault; and the page says what the data say."""
import copy
import importlib.util
import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]


def module(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / f"tools/town_life/{name}.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


tl, page = module("town_lint"), module("quarters_page")
DOC = json.loads((tl.THEME.parent / "lands" / "quarters.json").read_text(encoding="utf-8"))
_, KINDS = tl.load(tl.THEME)
TYPES = tl.structure_types()


def test_shipped_quarters_are_clean():
    assert tl.validate_quarters(DOC, KINDS, TYPES) == []


def test_the_page_says_what_the_data_say():
    text = page.PAGE.read_text(encoding="utf-8")
    assert page.page(text) == text
    assert page.page(text.replace("trees go in and beams come out", "nothing")) == text


@pytest.mark.parametrize("code,fault", [
    ("Q01", lambda d: d["quarters"]["heart"]["may"].append("moon_house")),
    ("Q02", lambda d: d["quarters"]["games"].update(kinds=["tavern"])),
    ("Q03", lambda d: [q["kinds"].remove("bank") for q in d["quarters"].values() if "bank" in q["kinds"]]),
    ("Q03", lambda d: d["quarters"]["heart"]["kinds"].append("lighthouse")),
    ("Q04", lambda d: d["quarters"]["fold"].update(common=[])),
    ("Q04", lambda d: d["quarters"]["landing"]["jetty"].update(free_m=0.2)),
    ("Q05", lambda d: d["sizes"]["town"]["always"].append("harbour")),
    ("Q05", lambda d: d["peoples"]["imperial"].pop("clan")),
    ("Q05", lambda d: d["sizes"]["village"]["outlying_from"].append("harbour")),
    ("Q01", lambda d: d["sizes"]["village"]["must"].append(["moon_house"])),
    ("Q06", lambda d: d["quarters"]["noble"]["may"].append("tannery")),
    ("Q09", lambda d: d["quarters"]["market"]["common"].append("moon_well")),
    ("Q08", lambda d: d["gates"].update(imperial="gate_moon")),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_quarters(d, KINDS, TYPES)}


def test_a_small_village_serves_every_need():
    """The lead's condition: a village laid in quarters is sure of a bed, a shop and a hall alone; no need of the first hours may ask for more."""
    duties, matters = (json.loads((tl.THEME / f).read_text(encoding="utf-8")) for f in ("duties.json", "matters.json"))
    assert tl.validate_small_place(duties, matters) == []
    lone = copy.deepcopy(duties)
    next(r for r in lone["duties"] if r["id"] == "healer")["kinds"] = ["hospital", "apothecary"]
    assert tl.validate_small_place(lone, matters) == ["Q07 service healer: ['hospital', 'apothecary']"]
    far = copy.deepcopy(matters)
    far["matters"][0]["step"]["at"] = ["smith"]
    assert len(tl.validate_small_place(duties, far)) == 1
