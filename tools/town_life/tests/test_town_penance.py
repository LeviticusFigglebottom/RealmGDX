"""Planted faults for towns/penance.json (town_lint P01-P04)."""
from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_lint as tl  # noqa: E402

DOC = json.loads((tl.THEME / "penance.json").read_text(encoding="utf-8"))
KINDS = tl.load(tl.THEME)[0]["kinds_order"]


def bad(fn):
    d = copy.deepcopy(DOC)
    fn(d)
    return {f.split(" ")[0] for f in tl.validate_penance(d, KINDS)}


def test_shipped_is_clean():
    assert tl.validate_penance(DOC, KINDS) == []


def test_planted():
    assert bad(lambda d: d["at"].append("nowhere")) == {"P01"}
    assert bad(lambda d: d["alms"].update(share=1.4)) == {"P02"}
    assert bad(lambda d: d["alms"].update(share=0.9)) == {"P02"}
    assert bad(lambda d: d["words"].pop("unheard")) == {"P03"}
    assert bad(lambda d: d["weight"].pop()) == {"P04"}
