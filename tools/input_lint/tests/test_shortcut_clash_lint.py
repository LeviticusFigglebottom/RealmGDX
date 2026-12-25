"""Tests for tools/input_lint/shortcut_clash_lint.py (Combat spec 1.12).

Each test builds a tiny game/ tree and actions.json in tmp_path. No conftest.py.
"""
from __future__ import annotations

import importlib.util
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)

_spec = importlib.util.spec_from_file_location("shortcut_clash_lint_under_test", os.path.join(TOOL, "shortcut_clash_lint.py"))
assert _spec is not None and _spec.loader is not None
sl = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = sl
_spec.loader.exec_module(sl)


def act(aid, keys, ctx="world"):
    return {"id": aid, "context": ctx, "default_keys": keys}


ACTIONS = [act("move_forward", ["KEY_W"]), act("sprint", ["KEY_SHIFT"]), act("toggle_help", ["KEY_F1"]),
           act("quick_save", ["KEY_F5"]), act("attack", ["MOUSE_BUTTON_LEFT"]), act("menu_confirm", ["KEY_ENTER"], "menu"),
           act("camera_zoom_in", ["MOUSE_BUTTON_WHEEL_UP"])]


def tree(tmp_path, files, actions=ACTIONS):
    for rel, text in files.items():
        p = tmp_path / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text)
    (tmp_path / "data/input").mkdir(parents=True, exist_ok=True)
    (tmp_path / "data/input/actions.json").write_text(json.dumps({"actions": actions}))
    return tmp_path


SPECS = '''const _SPECS: Array[Dictionary] = [
\t{"action": &"v_book", "keys": [{"name": "F1"}]},
\t{"action": &"v_line", "keys": [
\t\t{"name": "F8"},
\t\t{"name": "W", "shift": true},
\t]},
]
func _ensure():
\tfor spec: Dictionary in _SPECS:
\t\tvar action_id: StringName = spec["action"]
\t\tInputMap.add_action(action_id, 0.2)
\t\tfor kd in spec["keys"]:
\t\t\tvar kc: Key = OS.find_keycode_from_string(String(kd.get("name", "")))
'''

MAP_AND_ROWS = '''const _LOCAL: Dictionary = {
\t&"orbit": "MOUSE_BUTTON_LEFT",
}
const _ROWS: Array = [
\t[&"view_a", "KEY_F5", &"a"],
\t[&"view_b", "KEY_F5", &"b"],
]
const _CANON: Array[StringName] = [&"camera_zoom_in", &"not_in_table"]
static func _ensure():
\tvar ib := InputBinder.new(true)
\tfor act: StringName in _CANON:
\t\tvar def := ib.get_action_def(String(act))
\t\tif def.is_empty():
\t\t\tcontinue
\t\tInputMap.add_action(act)
\tfor a: StringName in _LOCAL.keys():
\t\tInputMap.add_action(a)
\t\tvar ev := InputBinder.key_token_to_event(String(_LOCAL[a]))
\tfor entry: Array in _ROWS:
\t\tInputMap.add_action(entry[0])
\t\tvar ev2 := InputBinder.key_token_to_event(String(entry[1]))
'''

SINGLES = '''const ACTION_TRAVEL := &"open_travel"
const HOTKEY := "F7"
const FEATURES: Array[StringName] = [&"feat_1", &"feat_2"]
static func a():
\tInputMap.add_action(ACTION_TRAVEL)
\tvar kc: Key = OS.find_keycode_from_string(HOTKEY)
static func b():
\tfor i in FEATURES.size():
\t\tvar act := FEATURES[i]
\t\tInputMap.add_action(act)
\t\tvar ev := InputBinder.key_token_to_event("KEY_F%d" % (i + 1))
static func c():
\tfor only: StringName in [&"open_market"]:
\t\tInputMap.add_action(only)
'''


def test_spec_dicts_with_modifiers(tmp_path):
    sc = sl.scan(tree(tmp_path, {"game/v.gd": SPECS}))
    got = {(b.action, b.label) for b in sc.bindings}
    assert got == {("v_book", "KEY_F1"), ("v_line", "KEY_F8"), ("v_line", "Shift+KEY_W")}
    assert sc.unresolved == [] and sc.keyless == []


def test_clash_codes(tmp_path):
    root = tree(tmp_path, {"game/v.gd": SPECS, "game/s.gd": MAP_AND_ROWS})
    clashes, missing = sl.analyse(sl.scan(root), ACTIONS)
    codes = {(c, b.action) for c, b, _ in clashes}
    assert ("C01", "v_book") in codes          # F1 = toggle_help
    assert ("C02", "v_line") in codes          # Shift held for sprint, W = move_forward
    assert ("C01", "orbit") in codes           # left click = attack
    assert ("C03", "view_b") in codes          # F5 twice in one file
    assert [m[3] for m in missing] == ["not_in_table"]


def test_singles_fkeys_and_keyless(tmp_path):
    sc = sl.scan(tree(tmp_path, {"game/u.gd": SINGLES}))
    got = {(b.action, b.key) for b in sc.bindings}
    assert got == {("open_travel", "KEY_F7"), ("feat_1", "KEY_F1"), ("feat_2", "KEY_F2")}
    assert [k[2] for k in sc.keyless] == ["open_market"]


def test_menu_screens_compare_against_menu_keys(tmp_path):
    src = 'const SEL := &"pick"\nstatic func e():\n\tInputMap.add_action(SEL)\n\tvar ev := InputBinder.key_token_to_event("MOUSE_BUTTON_LEFT")\n'
    root = tree(tmp_path, {"game/ui/screens/m.gd": src})
    assert sl.analyse(sl.scan(root), ACTIONS)[0] == []


def test_comments_and_tests_ignored(tmp_path):
    root = tree(tmp_path, {"game/tests/test_v.gd": SPECS, "game/c.gd": "# InputMap.add_action(&\"x\")\n"})
    sc = sl.scan(root)
    assert sc.bindings == [] and sc.unresolved == []


def test_check_baseline_ratchet_and_shrink(tmp_path, capsys):
    root = tree(tmp_path, {"game/v.gd": SPECS})
    b = tmp_path / "base.json"
    b.write_text(json.dumps({"doc": "t", "hidden": {"game/v.gd": ["v_book", "v_line", "v_old"]}}))
    args = ["--root", str(root), "--baseline", str(b)]
    assert sl.main(args + ["check"]) == 0
    out = capsys.readouterr().out
    assert "H04 game/v.gd v_old" in out and "C02" in out
    assert sl.main(args + ["shrink"]) == 0
    assert json.loads(b.read_text())["hidden"] == {"game/v.gd": ["v_book", "v_line"]}
    (root / "game/w.gd").write_text(SINGLES)
    assert sl.main(args + ["check"]) == 1
    assert "H01 game/w.gd open_travel" in capsys.readouterr().out
    assert sl.main(args + ["shrink"]) == 1


def test_missing_canonical_id_is_an_error(tmp_path, capsys):
    root = tree(tmp_path, {"game/s.gd": MAP_AND_ROWS})
    b = tmp_path / "base.json"
    b.write_text(json.dumps({"doc": "t", "hidden": {"game/s.gd": ["orbit", "view_a", "view_b"]}}))
    assert sl.main(["--root", str(root), "--baseline", str(b), "check"]) == 1
    assert "H02 game/s.gd" in capsys.readouterr().out


def test_report_sections(tmp_path):
    root = tree(tmp_path, {"game/v.gd": SPECS, "game/u.gd": SINGLES})
    md = sl.report_md(sl.scan(root), ACTIONS)
    assert "## Clashes" in md and "Shift+KEY_W" in md and "`open_market` (not in actions.json)" in md


def test_repo_passes_its_own_baseline():
    assert sl.main(["check"]) == 0


# ---- H05: a debug-only action in a walked scene (photo mode took the next-spell key)

H05_ACTIONS = ACTIONS + [act("spell_radial", ["KEY_TAB"]), act("debug_freecam", ["KEY_TAB"], "debug")]
READ_BY_CONST = 'const PHOTO := &"debug_freecam"\nfunc _unhandled_input(event):\n\tif event.is_action_pressed(PHOTO):\n\t\tpass\n'


def loose(tmp_path, text, actions=H05_ACTIONS, rel="game/ui/hud.gd"):
    return sl.ungated_debug_reads(actions, tree(tmp_path, {rel: text}, actions))


def test_debug_action_read_in_a_walked_scene_is_an_error(tmp_path, capsys):
    found = loose(tmp_path, READ_BY_CONST)
    assert [(f[1], f[2], f[3]) for f in found] == [(3, "debug_freecam", ["spell_radial"])]
    base = tmp_path / "base.json"
    base.write_text(json.dumps({"hidden": {}}))
    assert sl.main(["--root", str(tmp_path), "--baseline", str(base), "check"]) == 1
    assert "H05 game/ui/hud.gd:3" in capsys.readouterr().out


def test_debug_action_read_by_name_and_through_a_helper(tmp_path):
    assert loose(tmp_path, 'func f(event):\n\tif _action_pressed(event, &"debug_freecam"):\n\t\tpass\n')


def test_gated_or_world_actions_are_fine(tmp_path):
    line = 'func f(event):\n\tif _dev_shortcuts and _action_pressed(event, &"debug_freecam"):\n\t\tpass\n'
    early = 'func f(event):\n\tif not _dev_shortcuts:\n\t\treturn\n\tif event.is_action_pressed(&"debug_freecam"):\n\t\tpass\n'
    assert loose(tmp_path, line) == [] and loose(tmp_path, early) == []
    world = [dict(a, context=["world", "debug"], default_keys=["KEY_MINUS"]) if a["id"] == "debug_freecam" else a for a in H05_ACTIONS]
    assert loose(tmp_path, READ_BY_CONST, world) == []


def test_a_gate_in_another_function_does_not_count(tmp_path):
    text = 'func g():\n\tif not _dev_shortcuts:\n\t\treturn\n\n\nfunc f(event):\n\tif event.is_action_pressed(&"debug_freecam"):\n\t\tpass\n'
    assert len(loose(tmp_path, text)) == 1


def test_the_repository_has_none_and_the_old_photo_mode_is_caught():
    actions = sl.load_actions()
    assert sl.ungated_debug_reads(actions) == []
    old = [dict(a, context="debug", default_keys=["KEY_TAB"]) if a["id"] == "debug_freecam_toggle" else a for a in actions]
    found = sl.ungated_debug_reads(old)
    assert any(f[0] == "game/ui/world_hud_orchestrator.gd" and f[3] == ["spell_radial"] for f in found)
