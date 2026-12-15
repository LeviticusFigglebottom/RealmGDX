"""Tests for tools/input_lint/mouse_capture_lint.py (Combat spec section 3).

Each test builds a tiny game/ tree in tmp_path. No conftest.py, same as test_input_lint.py.
"""
from __future__ import annotations

import importlib.util
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))

_spec = importlib.util.spec_from_file_location("mouse_capture_lint_under_test", os.path.join(TOOL, "mouse_capture_lint.py"))
assert _spec is not None and _spec.loader is not None
mc = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = mc
_spec.loader.exec_module(mc)


def write(root, rel, text):
    p = root / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text)


def baseline(tmp_path, writes):
    p = tmp_path / "baseline.json"
    p.write_text(json.dumps({"doc": "t", "writes": writes}))
    return p


SCENE = """extends Node
func open_panel():
\tInput.mouse_mode = Input.MOUSE_MODE_VISIBLE
func close_panel():
\tInput.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
"""


def test_finds_all_three_write_forms(tmp_path):
    write(tmp_path, "game/a.gd", SCENE + "func x():\n\tDisplayServer.mouse_set_mode(DisplayServer.MOUSE_MODE_VISIBLE)\n")
    writes, _, _ = mc.scan(tmp_path)
    assert [(w.func, w.line) for w in writes] == [("open_panel", 3), ("close_panel", 5), ("x", 7)]


def test_ignores_comments_strings_compares_and_reads(tmp_path):
    write(tmp_path, "game/a.gd", "\n".join([
        "func f():",
        "\t# Input.mouse_mode = Input.MOUSE_MODE_VISIBLE",
        "\tprint(\"Input.mouse_mode = 2\")",
        "\tif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:",
        "\t\tpass",
        "\tvar m := Input.mouse_mode",
    ]))
    writes, saves, _ = mc.scan(tmp_path)
    assert writes == []
    assert [s.line for s in saves] == [6]


def test_owner_and_tests_are_exempt(tmp_path):
    write(tmp_path, mc.OWNER, SCENE)
    write(tmp_path, "game/tests/test_menu.gd", SCENE)
    write(tmp_path, "game/ui/tests/menu_case.gd", SCENE)
    write(tmp_path, "game/ui/test_menu.gd", SCENE)
    assert mc.scan(tmp_path)[0] == []


def test_check_passes_on_baseline_and_fails_on_new_or_grown(tmp_path, capsys):
    write(tmp_path, "game/a.gd", SCENE)
    b = baseline(tmp_path, {"game/a.gd": {"open_panel": 1, "close_panel": 1}})
    assert mc.main(["--root", str(tmp_path), "--baseline", str(b), "check"]) == 0
    write(tmp_path, "game/b.gd", SCENE)
    assert mc.main(["--root", str(tmp_path), "--baseline", str(b), "check"]) == 1
    assert "M01 game/b.gd open_panel" in capsys.readouterr().out
    write(tmp_path, "game/b.gd", "")
    write(tmp_path, "game/a.gd", SCENE + "\tInput.mouse_mode = Input.MOUSE_MODE_VISIBLE\n")
    assert mc.main(["--root", str(tmp_path), "--baseline", str(b), "check"]) == 1
    assert "M02 game/a.gd close_panel: 2 cursor writes, baseline 1" in capsys.readouterr().out


def test_removed_write_is_info_and_shrink_locks_it(tmp_path, capsys):
    write(tmp_path, "game/a.gd", "func open_panel():\n\tInput.mouse_mode = Input.MOUSE_MODE_VISIBLE\n")
    b = baseline(tmp_path, {"game/a.gd": {"open_panel": 1, "close_panel": 1}})
    assert mc.main(["--root", str(tmp_path), "--baseline", str(b), "check"]) == 0
    assert "M03 game/a.gd close_panel: 0 of 1" in capsys.readouterr().out
    assert mc.main(["--root", str(tmp_path), "--baseline", str(b), "shrink"]) == 0
    assert json.loads(b.read_text())["writes"] == {"game/a.gd": {"open_panel": 1}}


def test_shrink_refuses_while_errors(tmp_path):
    write(tmp_path, "game/a.gd", SCENE)
    b = baseline(tmp_path, {})
    assert mc.main(["--root", str(tmp_path), "--baseline", str(b), "shrink"]) == 1
    assert json.loads(b.read_text())["writes"] == {}


def test_focus_and_modal_methods(tmp_path):
    write(tmp_path, mc.OWNER, "func _notification(what):\n\tif what == NOTIFICATION_APPLICATION_FOCUS_OUT:\n\t\tpass\n")
    write(tmp_path, mc.MODAL_HOSTS[0], "func open_codex():\n\tpass\nfunc close_codex():\n\tpass\n")
    _, _, focus = mc.scan(tmp_path)
    assert focus == {mc.OWNER}
    m = mc.modal_methods(tmp_path)
    assert m["open_codex"] and m["close_codex"] and not m["open_pause_menu"]


def test_report_lists_writes_and_modals(tmp_path):
    write(tmp_path, "game/a.gd", SCENE)
    w, s, f = mc.scan(tmp_path)
    md = mc.report_md(w, s, f, mc.modal_methods(tmp_path))
    assert "2 writes in 1 files" in md and "| `game/a.gd` | `open_panel` | 3 |" in md
    assert "0 of 28 method names exist today." in md


def test_repo_passes_its_own_baseline():
    assert mc.main(["check"]) == 0
