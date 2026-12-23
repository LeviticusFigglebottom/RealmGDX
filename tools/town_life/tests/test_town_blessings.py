"""Planted faults for the blessings rules (B01..B03) of tools/town_life/town_lint.py: the shipped file is clean."""
from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_lint as tl  # noqa: E402

DOC = json.loads((tl.THEME / "blessings.json").read_text(encoding="utf-8"))
NAMED = tl.blessings_named(tl.load(tl.THEME)[1])


def test_shipped_blessings_are_clean():
    assert {"temple/pray", "wayshrine", "n:shrine", "wayside/pray"} <= set(NAMED)
    assert tl.validate_blessings(DOC, NAMED) == []


@pytest.mark.parametrize("code,fault", [
    ("B01", lambda d: d["kinds"]["road"].pop("hours")),
    ("B01", lambda d: d["kinds"]["altar"].update(said="")),
    ("B02", lambda d: d["kinds"]["road"].pop("stamina_bp")),
    ("B02", lambda d: d["kinds"]["altar"].update(luck_bp=500)),
    ("B03", lambda d: d["kinds"].pop("frost")),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_blessings(d, NAMED)}
