#!/usr/bin/env python3
"""Self test for tools/voice_lint: a planted fault per rule (V01-V07) in a temp tree that the lint catches, a clean
file it passes, the pragma, the baseline (more fails, fewer is a note), and CT's hide list.

    python3 -I -B tools/voice_lint/test_voice_lint.py        (stdlib unittest; also runs under pytest)
"""
from __future__ import annotations

import io
import json
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import voice_lint as vl  # noqa: E402

SCOPE = {
    "include_gd": ["game/**/*.gd"],
    "include_json": ["data/themes/*/dialogue/*.json", "data/ai/*.json"],
    "exclude": ["game/hidden"],
    "people": [{"file": "data/ai/residents.json", "how": "json"},
               {"file": "game/party.gd", "how": "gd_catalog"}],
    "misspellings_fallback": {"Belongard": "Belorgard"},
    "pool_files": ["data/themes/*/dialogue/barks.json"],
}

CLEAN_GD = '''extends Node
## A clean file: nothing here may be found.
const ICON := "res://ui/icons/coin_TODO_x.png"


func prompt(n: int) -> String:
	push_error("SOME LOUD ERROR [oath_broken] with crime_id=%d" % n)
	var d := {"royal_mint_sim": 1}
	if d.has("cottage_ne"):
		print("RoyalMintSim says 40 cp")
	return "Work at the smithy (6 hours, about %s)" % VoiceWords.money(18)


func toast() -> String:
	return "The watch found false coins on you at Eastgate. They took them and fined you."
'''

CLEAN_JSON = {"doc": "ALL CAPS DOC TEXT with raw_id and 40 cp and day(s)", "symbols": {
    "bark.idle": ["Fine morning.", "Mind the cart.", "Rain later, I'd say.", "Good day to you."],
    "greet.open": ["Well met.", "Morning to you."]}, "tags": ["snake_case_tag"]}


def write(root: Path, rel: str, text: str) -> None:
    p = root / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding="utf-8")


def rules_in(found: dict, rel: str) -> list[str]:
    return sorted({r for _, r, _ in found.get(rel, [])})


class VoiceLintTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        (self.root / "tools" / "voice_lint").mkdir(parents=True)
        self.scope_path = self.root / "tools" / "voice_lint" / "scope.json"
        self.scope_path.write_text(json.dumps(SCOPE), encoding="utf-8")
        self.base = self.root / "tools" / "voice_lint" / "baseline.json"
        write(self.root, "game/clean.gd", CLEAN_GD)
        write(self.root, "data/themes/fantasy/dialogue/clean.json", json.dumps(CLEAN_JSON, indent=1))
        write(self.root, "data/ai/residents.json", json.dumps({"residents": [
            {"name": "Mastersmith Orin Ash", "speaker": "Orin Ash"},
            {"name": "Watch (generated)", "name_pool": ["Watchman Hale Dunmore"]}]}, indent=1))
        write(self.root, "game/party.gd", 'var defs := [\n\t{\n\t\t"companion_id": "comp_a",\n\t\t"name": "Ser Alden of Oakhaven",\n\t},\n]\n')

    def tearDown(self):
        self.tmp.cleanup()

    def scan(self):
        return vl.scan(self.root, json.loads(self.scope_path.read_text(encoding="utf-8")))

    def run_main(self, *args) -> tuple[int, str]:
        buf = io.StringIO()
        with redirect_stdout(buf):
            rc = vl.main(["--root", str(self.root), "--baseline", str(self.base), "--scope", str(self.scope_path), *args])
        return rc, buf.getvalue()

    # ------------------------------------------------------------------ clean
    def test_clean_files_pass(self):
        found = self.scan()
        self.assertEqual(found, {}, found)

    # ------------------------------------------------------------------ one planted fault per rule
    def plant(self, rel: str, text: str) -> list[str]:
        write(self.root, rel, text)
        return rules_in(self.scan(), rel)

    def test_v01_all_caps(self):
        self.assertEqual(self.plant("game/a.gd", 'func f():\n\tlabel.text = "COUNTERFEIT COINS DETECTED at the gate"\n'),
                         ["V01"])

    def test_v02_raw_id(self):
        self.assertEqual(self.plant("game/a.gd", 'func f():\n\treturn "Word spreads [oath_broken_degradation] of you"\n'),
                         ["V02"])
        self.assertEqual(self.plant("game/b.gd", 'func f():\n\treturn "Backed live by LockpickTrapStealthSim today"\n'),
                         ["V02"])

    def test_v03_units(self):
        self.assertEqual(self.plant("game/a.gd", 'func f(t):\n\treturn "The forge glows at %d°C now" % t\n'), ["V03"])
        self.assertEqual(self.plant("game/b.gd", 'func f():\n\treturn "A bell of Cu-Sn bronze rings true"\n'), ["V03"])

    def test_v04_money(self):
        self.assertEqual(self.plant("game/a.gd", 'func f(n):\n\treturn "You were fined %d cp at the gate" % n\n'), ["V04"])
        self.assertEqual(self.plant("data/themes/fantasy/dialogue/m.json",
                                    json.dumps({"lines": {"pay": "That will be {n} silver, friend."}})), ["V04"])

    def test_v05_twins_and_misspelling(self):
        write(self.root, "data/ai/residents.json", json.dumps({"residents": [
            {"name": "Mastersmith Orin Ash", "speaker": "Orin Ash"},
            {"name": "Watch (generated)", "name_pool": ["Watchman Alden Holt"]}]}, indent=1))
        found = self.scan()
        self.assertEqual(rules_in(found, "data/ai/residents.json"), ["V05"])
        self.assertEqual(rules_in(found, "game/party.gd"), ["V05"])
        self.assertEqual(self.plant("game/a.gd", 'func f():\n\treturn "The road to Belongard is long"\n'), ["V05"])

    def test_v05_canon_list(self):
        write(self.root, "data/names/canon.json", json.dumps({
            "format": "realm-names-canon/1", "places": {}, "people": ["Orin Ash", "Hale Dunmore"],
            "misspellings": {"Draidorr": "Draidor"}}))
        found = self.scan()
        self.assertIn("not on canon: Ser Alden of Oakhaven", [s for _, _, s in found.get("game/party.gd", [])])
        self.assertEqual(self.plant("game/a.gd", 'func f():\n\treturn "The road to Draidorr is long"\n'), ["V05"])

    def test_v06_plural_and_key(self):
        self.assertEqual(self.plant("game/a.gd", 'func f(n):\n\treturn "Next draw in %d day(s) from now" % n\n'), ["V06"])
        self.assertEqual(self.plant("game/b.gd", 'func f(n):\n\treturn "[E] Speak with %s" % n\n'), ["V06"])

    def test_v07_one_line_pool(self):
        self.assertEqual(self.plant("data/themes/fantasy/dialogue/barks.json",
                                    json.dumps({"symbols": {"bark.idle.guard": ["Move along, you."]}})), ["V07"])
        self.assertEqual(self.plant("game/a.gd", 'var c := {\n\t"barks": {\n\t\t"loyal": "My blade is yours, friend.",\n\t},\n}\n'),
                         ["V07"])

    # ------------------------------------------------------------------ pragma, scope, hide list
    def test_pragma_and_excluded_folder(self):
        self.assertEqual(self.plant("game/a.gd",
                                    'func f():\n\treturn "LOUD AND PROUD HERE"  # voice-lint: ok (a sign painted so)\n'), [])
        self.assertEqual(self.plant("game/hidden/x.gd", 'func f():\n\treturn "LOUD AND PROUD HERE"\n'), [])
        self.assertEqual(self.plant("game/tests/test_x.gd", 'func f():\n\treturn "LOUD AND PROUD HERE"\n'), [])

    def test_ct_hide_list_is_read(self):
        write(self.root, "game/crafting/luthiers/luthier_organ_sim.gd", 'func f():\n\treturn "PIPE VOICING SOUR REJECTED"\n')
        write(self.root, "game/ui/world_hud_orchestrator.gd",
              'const D = [\n\t{"id": "luthiers", "title": "L", "script": "res://crafting/luthiers/luthier_organ_sim.gd"},\n]\n')
        self.assertIn("V01", rules_in(self.scan(), "game/crafting/luthiers/luthier_organ_sim.gd"))
        write(self.root, "data/ui/out_of_play.json", json.dumps({"pillar_sims": {"luthiers": {}}, "house_sims": {}}))
        self.assertEqual(rules_in(self.scan(), "game/crafting/luthiers/luthier_organ_sim.gd"), [])

    # ------------------------------------------------------------------ baseline
    def test_baseline_more_fails_fewer_notes(self):
        write(self.root, "game/a.gd", 'func f():\n\treturn "ONE TWO THREE words"\n')
        rc, _ = self.run_main("init")
        self.assertEqual(rc, 0)
        rc, out = self.run_main("check")
        self.assertEqual(rc, 0, out)
        write(self.root, "game/a.gd", 'func f():\n\treturn "ONE TWO THREE words"\nfunc g():\n\treturn "FOUR FIVE SIX words"\n')
        rc, out = self.run_main("check")
        self.assertEqual(rc, 1, out)
        self.assertIn("V01 game/a.gd:4", out)
        rc, out = self.run_main("shrink")
        self.assertEqual(rc, 1, out)
        write(self.root, "game/a.gd", 'func f():\n\treturn "Quiet words now"\n')
        rc, out = self.run_main("check")
        self.assertEqual(rc, 0, out)
        self.assertIn("NOTE", out)
        rc, out = self.run_main("shrink")
        self.assertEqual(rc, 0, out)
        self.assertEqual(json.loads(self.base.read_text(encoding="utf-8"))["total"], 0)

    def test_report(self):
        write(self.root, "game/a.gd", 'func f():\n\treturn "ONE TWO THREE words"\n')
        out = self.root / "docs" / "r.md"
        rc, _ = self.run_main("report", "--out", str(out))
        self.assertEqual(rc, 0)
        text = out.read_text(encoding="utf-8")
        self.assertIn("| V01 |", text)
        self.assertIn("`game/a.gd`", text)


if __name__ == "__main__":
    unittest.main(verbosity=1)
