"""T01 to T03 of town_lint: signs and counters before the doors (towns/fronts.json), each with a planted fault."""
import copy
import importlib.util
import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
spec = importlib.util.spec_from_file_location("town_lint", ROOT / "tools/town_life/town_lint.py")
tl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tl)

DOC = json.loads((tl.THEME / "fronts.json").read_text(encoding="utf-8"))
_, KINDS = tl.load(tl.THEME)
MODELS = tl.prop_models()


def test_shipped_fronts_are_clean():
    assert tl.validate_fronts(DOC, KINDS, MODELS) == []


@pytest.mark.parametrize("code,fault", [
    ("T01", lambda d: d["kinds"].update(circus={"sign": "sign_inn"})),
    ("T02", lambda d: d["kinds"]["inn"].update(sign="sign_moon")),
    ("T02", lambda d: d.update(poor="front_nothing")),
    ("T03", lambda d: d["kinds"].pop("bakery")),
    ("T04", lambda d: d["own_sign"]["bank"].remove("bank_house")),
    ("T04", lambda d: d["own_sign"]["bank"].append("village_hall")),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_fronts(d, KINDS, MODELS)}
