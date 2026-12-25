"""B01 and B02 of town_lint: the notice board of a country square, each rule with a planted fault."""
import copy
import importlib.util
import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
spec = importlib.util.spec_from_file_location("town_lint", ROOT / "tools/town_life/town_lint.py")
tl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tl)

DOC = json.loads((tl.THEME / "board.json").read_text(encoding="utf-8"))
TOP = json.loads((tl.THEME / "town_life.json").read_text(encoding="utf-8"))
DUTIES = {r["id"] for r in json.loads((tl.THEME / "duties.json").read_text(encoding="utf-8"))["duties"]}
ASKED = {"title", "carry", "find_none"}


def test_shipped_board_is_clean():
    assert tl.validate_board(DOC, TOP, DUTIES, ASKED) == []


@pytest.mark.parametrize("code,fault", [
    ("B01", lambda d: d["find"][0].update(duty="flying")),
    ("B01", lambda d: d["find"][3].update(kinds=["nothing"])),
    ("B01", lambda d: d["find"][3].pop("label")),
    ("B02", lambda d: d["crises"].pop("famine")),
    ("B02", lambda d: d["words"].pop("carry")),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_board(d, TOP, DUTIES, ASKED)}
