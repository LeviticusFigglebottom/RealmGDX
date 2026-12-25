"""Planted faults for the council chamber's rules (H01..H05) of tools/town_life/town_lint.py: the shipped file is clean."""
from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_lint as tl  # noqa: E402

DOC = json.loads((tl.THEME / "council_hall.json").read_text(encoding="utf-8"))
ASKED = tl.hall_words_asked(tl.HALL_CODE.read_text(encoding="utf-8"))
MOTIONS = tl.council_motions()


def test_shipped_hall_is_clean():
    assert {"prompt_listen", "prompt_heard", "counted", "counted_not", "keeper_body", "speak_wins"} <= ASKED
    assert tl.validate_hall(DOC, MOTIONS, ASKED) == []


@pytest.mark.parametrize("code,fault", [
    ("H01", lambda d: d.update(to_hour=16)),
    ("H01", lambda d: d.pop("vote_minutes")),
    ("H02", lambda d: d["speech"].update(votes=0)),
    ("H02", lambda d: d["speech"].update(reach=90)),
    ("H03", lambda d: d["speakers"]["fund_watch"].update(nay=[])),
    ("H03", lambda d: d["speakers"].update(no_such=d["speakers"]["fund_watch"])),
    ("H04", lambda d: d["words"].pop("counted_not")),
    ("H04", lambda d: d["words"].update(prompt_listen="[E] Listen")),
    ("H05", lambda d: d.update(hearers=2)),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_hall(d, MOTIONS, ASKED)}
