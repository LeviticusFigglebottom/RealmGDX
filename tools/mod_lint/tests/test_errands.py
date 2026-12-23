"""Errands with steps (order V88): the shelf's own ten are sound, a pack may add one, and each planted fault is refused.
The same faults are planted for the game's twin in game/tests/errands/test_errand_shelf.gd."""
import copy
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
sys.path.insert(0, TOOL)

from packlib import errands  # noqa: E402


def load(rel):
    with open(os.path.join(REPO, "data", *rel.split("/")), encoding="utf-8") as f:
        return json.load(f)


DOC = load("quests/errands.json")
KNOWN = errands.people(load("ai/belorgard_residents.json"))
PLANTED = load("../game/tests/errands/planted_faults.json")["faults"]


def plant(doc, fault):
    """{"errand": id, "at": [path], "set": value | "drop": true}"""
    out = copy.deepcopy(doc)
    cur = next(r for r in out["errands"] if r["id"] == fault["errand"])
    for k in fault["at"][:-1]:
        cur = cur[k]
    if fault.get("drop"):
        del cur[fault["at"][-1]]
    else:
        cur[fault["at"][-1]] = fault["set"]
    return out


def test_the_ten_are_sound():
    assert len([r for r in DOC["errands"] if "steps" in r]) == 10
    assert errands.faults(DOC, KNOWN) == []


def test_every_planted_fault_is_named():
    assert len(PLANTED) >= 15
    for f in PLANTED:
        found = errands.faults(plant(DOC, f), KNOWN)
        assert any(f["says"] in x for x in found), (f, found)


def lint(tmp_path, rows):
    pack = tmp_path / "small_favours"
    (pack / "data" / "quests").mkdir(parents=True)
    (pack / "pack.json").write_text(json.dumps({"format": "realm-pack/1", "id": "small_favours", "name": "Small favours", "version": "1.0.0"}))
    (pack / "data" / "quests" / "errands.json").write_text(json.dumps({"errands": rows}))
    p = subprocess.run([sys.executable, "-I", "-B", os.path.join(TOOL, "mod_lint.py"), str(pack), "--no-datalint", "--strict"], capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


def test_a_pack_may_add_one_with_steps(tmp_path):
    row = copy.deepcopy(DOC["errands"][0])
    row["id"] = "another_cheese"
    code, text = lint(tmp_path, [row])
    assert code == 0, text


def test_a_pack_with_a_choice_that_is_none_is_refused(tmp_path):
    row = copy.deepcopy(DOC["errands"][0])
    row["id"] = "another_cheese"
    del row["choice"]["ways"]["b"]
    code, text = lint(tmp_path, [row])
    assert code != 0 and "another_cheese choice: no choice to make" in text, text
