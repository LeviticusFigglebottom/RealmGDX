"""Tests for tools/input_lint/key_text_lint.py: no key's name in a player-facing sentence.

Each test builds a tiny game/ + data/ tree in tmp_path and plants a fault the lint must catch. The last test runs the
real tree and asserts the baseline is 0.
"""
from __future__ import annotations

import importlib.util
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))

_spec = importlib.util.spec_from_file_location("key_text_lint_under_test", os.path.join(TOOL, "key_text_lint.py"))
assert _spec is not None and _spec.loader is not None
kt = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = kt
_spec.loader.exec_module(kt)


def write(root, rel, text):
    p = root / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding="utf-8")


def rules(root):
    return sorted({(f.rule, f.path) for f in kt.scan(root)})


CLEAN_GD = '''extends Node
## A doc comment may say "[E] Talk" and "press Esc": comments are not drawn.
func prompt() -> String:
\t# "Press E" in a comment is fine too
\treturn "[@interact] Talk to %s" % "Marta"
func hint() -> String:
\treturn "Press [@open_travel] at a waypost · [@menu_back] to close"
func log_it() -> void:
\tprint("[E] pressed in a log line")
func ids() -> void:
\tvar a := &"E"
\tvar b := causes[0]
\tvar shift := "Shift paid %d cp"
'''


def test_clean_tree_passes(tmp_path):
    write(tmp_path, "game/ui/clean.gd", CLEAN_GD)
    write(tmp_path, "data/x/clean.json", json.dumps({"doc": "Press E (developer note)", "prompt": "[@interact] Read the notices",
                                                      "mesh": "AAAAF7AAAAF12AAAABBBBCCCCDDDDEEEEFFFFGGGGHHHHIIIIJJJJKKKK"}))
    # the allow-listed Shift-paid line is in a different file: here it must be allowed by its file entry only
    kt_allow = dict(kt.ALLOW_LINES)
    kt.ALLOW_LINES[("game/ui/clean.gd", "Shift paid")] = "test"
    try:
        assert rules(tmp_path) == []
    finally:
        kt.ALLOW_LINES.clear()
        kt.ALLOW_LINES.update(kt_allow)


def test_planted_bracket_cap_caught(tmp_path):
    write(tmp_path, "game/ui/a.gd", 'func p() -> String:\n\treturn "[E] Talk to Marta"\n')
    assert rules(tmp_path) == [("K01", "game/ui/a.gd")]


def test_planted_verb_key_caught(tmp_path):
    write(tmp_path, "game/ui/b.gd", 'var t := "Stand at the door and press E."\nvar u := "Hold Shift to run"\n')
    got = [f.rule for f in kt.scan(tmp_path)]
    assert got.count("K02") == 2   # "Hold Shift to run" is also K03 (a key before an act)


def test_planted_key_then_act_caught(tmp_path):
    write(tmp_path, "game/ui/c.gd", 'var t := "Esc to close"\nvar u := "F7 opens the routes"\n')
    assert {f.rule for f in kt.scan(tmp_path)} == {"K03"}


def test_planted_function_key_caught(tmp_path):
    write(tmp_path, "game/ui/d.gd", 'var t := "Waypost (F7)"\n')
    assert rules(tmp_path) == [("K04", "game/ui/d.gd")]


def test_planted_hotkey_field_caught(tmp_path):
    write(tmp_path, "game/ui/e.gd", 'const TABS := [{"id": &"journal", "hotkey": "J"}]\nvar p := {"key": "E", "verb": "Open"}\n')
    write(tmp_path, "data/ui/tabs.json", json.dumps({"tabs": [{"hotkey": "M"}, {"hotkey": "[@open_map]"}]}))
    got = sorted((f.rule, f.path) for f in kt.scan(tmp_path))
    assert got == [("K05", "data/ui/tabs.json"), ("K05", "game/ui/e.gd"), ("K05", "game/ui/e.gd")]


def test_planted_hint_footer_caught(tmp_path):
    write(tmp_path, "game/ui/f.gd", 'var t := "E choose · Esc close"\nvar u := "A quiet hour · the bells"\n')
    assert [f.rule for f in kt.scan(tmp_path)] == ["K06"]


def test_planted_json_prompt_caught(tmp_path):
    write(tmp_path, "data/surfacing/x.json", json.dumps({"kinds": {"a": {"texts": {"prompt": "[E] Speak with the carter"}}}}))
    assert rules(tmp_path) == [("K01", "data/surfacing/x.json")]


def test_scene_text_caught(tmp_path):
    write(tmp_path, "game/ui/s.tscn", '[node name="L" type="Label"]\ntext = "Press F5 to save"\n')
    assert ("K02", "game/ui/s.tscn") in rules(tmp_path)


def test_tests_and_tools_dirs_skipped(tmp_path):
    write(tmp_path, "game/ui/tests/test_x.gd", 'var t := "[E] Talk"\n')
    write(tmp_path, "game/ui/tools/capture_x.gd", 'var t := "[E] Talk"\n')
    assert rules(tmp_path) == []


def test_indexes_and_words_not_caught(tmp_path):
    write(tmp_path, "data/x.json", json.dumps({"a": "causes[0] and u8[2]", "b": "Return to title", "c": "Press Forward", "d": "hit 2 targets"}))
    assert rules(tmp_path) == []


def test_main_exit_codes(tmp_path):
    write(tmp_path, "game/ui/a.gd", 'var t := "[@interact] Talk"\n')
    assert kt.main(["--root", str(tmp_path), "check"]) == 0
    write(tmp_path, "game/ui/b.gd", 'var t := "[E] Talk"\n')
    assert kt.main(["--root", str(tmp_path), "check"]) == 1
    assert kt.main(["--root", str(tmp_path), "report"]) == 0


def test_real_tree_baseline_is_zero():
    from pathlib import Path
    found = kt.scan(Path(REPO))
    assert found == [], "\n".join(str(f) for f in found[:20])
