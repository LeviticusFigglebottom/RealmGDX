"""python -I -B tools/combat_reach/tests/test_combat_reach.py"""
import importlib.util
import sys
from pathlib import Path

spec = importlib.util.spec_from_file_location("combat_reach", Path(__file__).resolve().parents[1] / "combat_reach.py")
cr = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cr)

CODE = ['var a = CombatData.combat("vitals").get("hp", 0)\nvar b = row.stamina\n# "bleed" is only spoken of here\n']
DOC = {"vitals": {"hp": 1, "stamina": 2, "doc": "x", "bleed": {"hp": 3}}}
bad = 0


def ok(cond: bool, what: str) -> None:
    global bad
    bad += not cond
    print(("PASS " if cond else "FAIL ") + what)


def run(docs, lists):
    return cr.check(docs, CODE, {"files": {}, "keys": {}, **lists})


ok(len(run(DOC, {})) == 1 and "bleed" in run(DOC, {})[0], "planted: a value nobody reads is found, a remark does not count as reading")
ok(run(DOC, {"keys": {"vitals": {"owed": ["bleed"]}}}) == [], "owed and listed: no fault")
ok(len(run(DOC, {"keys": {"vitals": {"owed": ["bleed", "hp"]}}})) == 1, "planted: listed as owed and read all the same: take it off")
ok(len(run(DOC, {"keys": {"vitals": {"owed": ["bleed", "gone"]}}})) == 1, "planted: listed and no longer in the file")
ok(any("no script loads it" in f for f in run({**DOC, "crowds": {"a": 1}}, {"keys": {"vitals": {"owed": ["bleed"]}}})), "planted: a file nobody loads")
ok(any("loaded now" in f for f in run(DOC, {"files": {"vitals": "x"}})), "planted: a file called unread that is loaded")
sys.exit(1 if bad else 0)
