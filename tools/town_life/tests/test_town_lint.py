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


def test_c14_time():
    job = {"id": "x_job", "label": "Carry sacks", "hint": "An hour's carrying.", "effects": [{"coin": 3}], "once_per_day": True}
    assert "C14" in codes(planted(lambda k: k["acts"].append(dict(job))))
    assert "C14" not in codes(planted(lambda k: k["acts"].append(dict(job, minutes=60))))
    assert "C14" not in codes(planted(lambda k: k["acts"].append(dict(job, from_hour=18, until_hour=6))))
    assert "C14" in codes(planted(lambda k: k["acts"].append(dict(job, from_hour=18))))
    assert "C14" in codes(planted(lambda k: k["acts"].append(dict(job, minutes=2000))))


def test_c15_no_money_for_ever():
    game = {"id": "x_toss", "label": "Toss", "cost": 3, "chance": {"p": 0.5, "win": [{"coin": 8}], "lose": []}}
    assert "C15" in codes(planted(lambda k: k["acts"].append(dict(game))))
    assert "C15" not in codes(planted(lambda k: k["acts"].append(dict(game, once_per_day=True))))
    fair = dict(game, chance={"p": 0.35, "win": [{"coin": 8}], "lose": []})
    assert "C15" not in codes(planted(lambda k: k["acts"].append(fair)))
    sly = dict(game, chance={"p": 0.35, "friend_bp": 20, "win": [{"coin": 8}], "lose": []})     # a friend's odds: 0.55
    assert "C15" in codes(planted(lambda k: k["acts"].append(sly)))


def test_visitors():
    vis = tl.load_visitors(tl.THEME, TOP)
    assert len(vis) == 5 and tl.validate_visitors(TOP, KINDS, vis) == []
    v = next(iter(vis))
    bad = copy.deepcopy(vis)
    bad[v]["stock"][0]["id"] = KINDS[BASE]["stock"][0]["id"]
    assert "V03" in codes(tl.validate_visitors(TOP, KINDS, bad))
    bad = copy.deepcopy(vis)
    bad.pop(v)
    assert "V01" in codes(tl.validate_visitors(TOP, KINDS, bad))
    assert "V02" in codes(tl.validate_visitors(TOP, KINDS, dict(vis, **{BASE: vis[v]})))
    bad = copy.deepcopy(vis)
    bad[v]["acts"] = []
    assert "C10" in codes(tl.validate_visitors(TOP, KINDS, bad))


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


def test_c16_break_in():
    deeds = tl.deed_names()
    assert tl.check_break_in(TOP, deeds) == []

    def bad(fn):
        top = copy.deepcopy(TOP)
        fn(top["break_in"])
        return codes(tl.check_break_in(top, deeds))

    assert "C16" in bad(lambda b: b.update(watched="nobody"))
    assert "C16" in bad(lambda b: b["not_at"].append("no_such_house"))
    assert "C16" in bad(lambda b: b["act"].pop("from_hour"))
    assert "C16" in bad(lambda b: b["act"]["chance"].update(lose=[{"friend": -5}]))
    assert "C13" in bad(lambda b: b["act"]["chance"]["lose"].append({"law": "Naughtiness"}))
