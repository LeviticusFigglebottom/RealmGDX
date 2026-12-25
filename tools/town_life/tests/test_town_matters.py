"""Planted faults for the matters rules (M01-M10) of tools/town_life/town_lint.py."""
from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_lint as tl  # noqa: E402

TOP, KINDS = tl.load(tl.THEME)
DOC = json.loads((tl.THEME / "matters.json").read_text(encoding="utf-8"))


def outcome(m):
    return next(iter(m["end"]["outcomes"].values()))


def test_shipped_matters_are_clean():
    assert tl.validate_matters(DOC, TOP, KINDS) == []
    assert len(DOC["matters"]) >= 8


@pytest.mark.parametrize("code,fault", [
    ("M01", lambda m: m.pop("step")),
    ("M01", lambda m: m.update(id=DOC["matters"][1]["id"])),
    ("M02", lambda m: m["tell"].update(at=["bakery", "spaceport"])),
    ("M02", lambda m: m["end"].update(at=["inn"])),
    ("M03", lambda m: m["tell"]["sides"].pop()),
    ("M03", lambda m: m["step"]["text"].clear()),
    ("M04", lambda m: m["step"]["choices"][0].update(id="other")),
    ("M04", lambda m: outcome(m)["lose"].pop("text")),
    ("M04", lambda m: outcome(m).update(p=0.98)),
    ("M05", lambda m: outcome(m)["win"]["effects"].append({"teleport": 1})),
    ("M06", lambda m: outcome(m)["win"]["mark"].pop("about")),
    ("M06", lambda m: outcome(m)["win"]["mark"].update(prices={"bakery": -9000})),
    ("M06", lambda m: outcome(m)["win"]["mark"].update(shelves={"bakery": 3})),
    ("M07", lambda m: m["needs"].update(crises_any=["dragons"])),
    ("M08", lambda m: m["tell"].update(text="Ask {nobody}.")),
    ("M10", lambda m: m.pop("over")),
    ("M10", lambda m: m["needs"].clear()),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d["matters"][0])
    assert code in {f.split(" ")[0] for f in tl.validate_matters(d, TOP, KINDS)}


def test_m09_quiet_towns():
    d = copy.deepcopy(DOC)
    d["matters"] = [m for m in d["matters"] if m["needs"]]
    assert "M09" in {f.split(" ")[0] for f in tl.validate_matters(d, TOP, KINDS)}
