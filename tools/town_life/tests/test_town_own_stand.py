"""Planted faults for the own-business rules (O01, O02) of tools/town_life/town_lint.py: the shipped file is clean."""
from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_lint as tl  # noqa: E402

DOC = json.loads((tl.THEME / "own.json").read_text(encoding="utf-8"))
KINDS = tl.load(tl.THEME)[1]
MODELS = tl.prop_models()


def test_shipped_own_is_clean():
    assert DOC["found"]["stand"]
    assert tl.validate_own(DOC, KINDS, MODELS) == []


@pytest.mark.parametrize("code,fault", [
    ("O01", lambda f: f["kinds"].append("moon_shop")),
    ("O01", lambda f: f["stand"].pop("bakery")),
    ("O02", lambda f: f["stand"]["tailor"].append("no_such_prop")),
    ("O02", lambda f: f["stand"].update(tavern=[])),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d["found"])
    assert code in {x.split(" ")[0] for x in tl.validate_own(d, KINDS, MODELS)}
