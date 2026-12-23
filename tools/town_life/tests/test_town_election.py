"""Planted faults for the election day's rules (E01..E07) of tools/town_life/town_lint.py: the shipped file is clean."""
from __future__ import annotations

import copy
import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_lint as tl  # noqa: E402

DOC = json.loads((tl.THEME / "election.json").read_text(encoding="utf-8"))
REFS = tl.election_refs()


def test_shipped_election_is_clean():
    assert len(REFS["must"]) > 30
    assert tl.validate_election(DOC, REFS) == []


@pytest.mark.parametrize("code,fault", [
    ("E01", lambda d: d["cycle"].update(offset=6)),
    ("E01", lambda d: d["cycle"].update(offset=5)),
    ("E01", lambda d: d["cycle"].update(offset=7)),
    ("E01", lambda d: d["cycle"].update(every_days=15)),
    ("E02", lambda d: d["hours"].update(count=8)),
    ("E02", lambda d: d["hours"].update(until=20)),
    ("E03", lambda d: d["pledges"].pop("low_levy")),
    ("E03", lambda d: d["pledges"]["low_levy"].update(motion="free_ale")),
    ("E04", lambda d: d["people"].update(nobody={"traits": {"bold": 1}})),
    ("E04", lambda d: d["people"]["baker"]["traits"].update(tall=10)),
    ("E04", lambda d: d.update(voters=6)),
    ("E04", lambda d: [p.pop("stands", None) for p in d["people"].values()]),
    ("E05", lambda d: d["pleas"].update(free_ale={"label": "x", "care": "y"})),
    ("E06", lambda d: d["words"].pop("prompt_clerk")),
    ("E06", lambda d: d["words"].update(nobody_asks="x")),
    ("E07", lambda d: d["limits"].update(bribes=99)),
    ("E07", lambda d: d["offer"].update(base=5)),
    ("E07", lambda d: d.update(already_bp=0)),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_election(d, REFS)}
