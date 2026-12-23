"""Planted faults for tools/town_life/town_lint.py: the shipped catalogue is clean, and each code catches its fault."""
from __future__ import annotations

import copy
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_lint as tl  # noqa: E402

TOP, KINDS = tl.load(tl.THEME)
TYPES = tl.structure_types()
BASE = "general_shop"


def run(top=None, kinds=None, **kw):
    return tl.validate(top if top is not None else TOP, kinds if kinds is not None else KINDS, types=TYPES, **kw)


def planted(fn):
    kinds = copy.deepcopy(KINDS)
    fn(kinds[BASE])
    return run(kinds=kinds)


def codes(found):
    return {f.split(" ")[0] for f in found}


def test_shipped_catalogue_is_clean():
    assert run() == []


def test_c01_id():
    assert "C01" in codes(planted(lambda k: k.update(id="other")))


def test_c02_missing_key():
    assert "C02" in codes(planted(lambda k: k.pop("hours")))
    top = copy.deepcopy(TOP)
    top.pop("restock")
    assert "C02" in codes(run(top=top))


def test_c03_stock():
    assert "C03" in codes(planted(lambda k: k["stock"][0].update(qty=[5, 2])))
    assert "C03" in codes(planted(lambda k: k["stock"][0].update(price=0)))


def test_c04_effect():
    assert "C04" in codes(planted(lambda k: k["acts"][0].setdefault("effects", []).append({"teleport": 1})))
    assert "C04" in codes(planted(lambda k: k["stock"][0]["use"].update(fly=True)))


def test_c05_act():
    assert "C05" in codes(planted(lambda k: k["acts"][0]["chance"].update(p=1.5)))
    assert "C05" in codes(planted(lambda k: k["acts"].append({"id": "x", "label": "Nothing"})))


def test_c06_hours():
    assert "C06" in codes(planted(lambda k: k.update(hours={"open": 8, "close": 30})))


def test_c07_duplicate():
    assert "C07" in codes(planted(lambda k: k["stock"].append(copy.deepcopy(k["stock"][0]))))


def test_c08_wealth():
    assert "C08" in codes(planted(lambda k: k["wealth"].pop()))


def test_c09_crisis():
    assert "C09" in codes(planted(lambda k: k["crisis"].update(dragons={})))
    assert "C09" in codes(planted(lambda k: k["acts"][0].update(crises=["dragons"])))
    assert "C09" not in codes(planted(lambda k: k["acts"][0].update(crises=["plague"])))


def test_c10_fun():
    assert "C10" in codes(planted(lambda k: k.update(acts=k["acts"][:1])))


def test_c11_coverage():
    assert "C11" in codes(run(min_kinds=len(KINDS) + 1))


def test_c12_host_type():
    assert "C12" in codes(planted(lambda k: k["types"].append("spaceport")))


def test_c13_deed_names():
    deeds = tl.deed_names()
    assert deeds[0] and deeds[1]
    assert tl.check_deeds(KINDS, deeds) == []
    kinds = copy.deepcopy(KINDS)
    kinds[BASE]["thief"]["chance"]["lose"].append({"law": "theft_lowercase"})
    assert "C13" in codes(tl.check_deeds(kinds, deeds))
    kinds = copy.deepcopy(KINDS)
    kinds[BASE]["lord"]["effects"].append({"standing": "tax_collected"})
    assert "C13" in codes(tl.check_deeds(kinds, deeds))
