"""Each rule of seats_lint with a planted fault."""
import copy
import importlib.util
import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
spec = importlib.util.spec_from_file_location("seats_lint", ROOT / "tools/town_life/seats_lint.py")
sl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sl)
DOC = json.loads(sl.SEATS.read_text(encoding="utf-8"))
RULES = sl.rules()


def test_shipped_seats_are_clean():
    assert sl.validate(DOC, RULES) == []


@pytest.mark.parametrize("code,fault", [
    ("S01", lambda s: s.pop("fenfolk")),
    ("S02", lambda s: s["imperial"]["items"][0].__setitem__(0, "moon_house")),
    ("S03", lambda s: s["imperial"]["items"][1].__setitem__(1, -2.0)),
    ("S04", lambda s: s["hearthfolk"]["items"][1].__setitem__(1, -22.0)),
    ("S05", lambda s: s["hearthfolk"]["items"][1].__setitem__(1, -1.0)),
    ("S05", lambda s: s["hearthfolk"].update(gates=[2])),
    ("S06", lambda s: s["wellfolk"]["serves"].pop("store")),
    ("S07", lambda s: s["clanfolk"]["ring"].reverse()),
    ("S07", lambda s: s["clanfolk"].update(gates=[])),
    ("S08", lambda s: s["clanfolk"].update(ring=copy.deepcopy(s["canopy_kin"]["ring"]))),
    ("S08", lambda s: s["clanfolk"].update(name="the Castle")),
    ("S09", lambda s: s["fjordfolk"]["arms"][0].__setitem__(0, 0.0)),
    ("S10", lambda s: s["fjordfolk"].update(approach="")),
])
def test_planted(code, fault):
    """In a great seat."""
    d = copy.deepcopy(DOC)
    fault(d["seats"])
    assert code in {f.split(" ")[0] for f in sl.validate(d, RULES)}


@pytest.mark.parametrize("code,fault", [
    ("S01", lambda s: s.pop("fenfolk")),
    ("S04", lambda s: s["imperial"]["items"][0].__setitem__(2, -12.0)),
    ("S05", lambda s: s["imperial"].update(gates=[1])),
    ("S06", lambda s: s["clanfolk"]["items"].pop()),
    ("S08", lambda s: s["clanfolk"].update(ring=copy.deepcopy(s["canopy_kin"]["ring"]))),
])
def test_planted_small(code, fault):
    d = copy.deepcopy(DOC)
    fault(d["small"])
    assert code in {f.split(" ")[0] for f in sl.validate(d, RULES)}
