"""Tests for tools/input_lint (JOB-031).

Each unit test builds a tiny fixture actions.json and/or GDScript tree in tmp_path, breaks one
invariant, and checks exit code, error codes, and report output. No conftest.py so this suite
never clashes with sibling tools' test suites.
"""
from __future__ import annotations

import copy
import importlib.util
import json
import os
import re
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))

_spec = importlib.util.spec_from_file_location("input_lint_under_test", os.path.join(TOOL, "input_lint.py"))
assert _spec is not None and _spec.loader is not None
il = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = il
_spec.loader.exec_module(il)


def make_action(
    aid: str = "interact",
    *,
    label: str = "Interact",
    group: str = "world",
    context: str | list[str] = "world",
    default_keys: list[str] | None = None,
    gamepad: str | None = "JOY_BUTTON_X",
    mode: str = "press",
    allow_toggle: bool = False,
    remappable: bool = True,
    doc: str = "Interact with focused target.",
) -> dict:
    return {
        "id": aid,
        "label": label,
        "group": group,
        "context": context,
        "default_keys": ["KEY_E"] if default_keys is None else list(default_keys),
        "gamepad": gamepad,
        "mode": mode,
        "allow_toggle": allow_toggle,
        "remappable": remappable,
        "doc": doc,
    }


def good_table() -> dict:
    return {
        "format": "realm-input-actions/1",
        "version": 1,
        "doc": "Fixture actions table.",
        "contexts": {
            "world": "Live 3D play.",
            "dialogue": "Dialogue panel.",
            "menu": "Modal menus.",
            "debug": "Developer/demo overlays.",
        },
        "groups": {
            "movement": "Movement",
            "combat": "Combat",
            "world": "World",
            "dialogue": "Dialogue",
            "menu": "Menu",
            "debug": "Debug",
        },
        "actions": [
            make_action("move_forward", label="Move Forward", group="movement", context="world",
                        default_keys=["KEY_W"], gamepad="JOY_AXIS_LEFT_Y_NEG", mode="hold", allow_toggle=False),
            make_action("sprint", label="Sprint", group="movement", context="world",
                        default_keys=["KEY_SHIFT"], gamepad="JOY_BUTTON_LEFT_STICK", mode="hold", allow_toggle=True),
            make_action("attack", label="Attack", group="combat", context="world",
                        default_keys=["MOUSE_BUTTON_LEFT"], gamepad="JOY_AXIS_TRIGGER_RIGHT", mode="hold", allow_toggle=True),
            make_action("interact", label="Interact", group="world", context="world",
                        default_keys=["KEY_E"], gamepad="JOY_BUTTON_X", mode="press", allow_toggle=False),
            make_action("pause", label="Pause", group="menu", context="world",
                        default_keys=["KEY_ESCAPE"], gamepad="JOY_BUTTON_START", mode="press", allow_toggle=False, remappable=False),
            make_action("dialogue_close", label="Close Dialogue", group="dialogue", context="dialogue",
                        default_keys=["KEY_ESCAPE", "KEY_TAB"], gamepad="JOY_BUTTON_B", mode="press", allow_toggle=False),
            make_action("menu_back", label="Back", group="menu", context="menu",
                        default_keys=["KEY_ESCAPE"], gamepad="JOY_BUTTON_B", mode="press", allow_toggle=False),
            make_action("dev_console", label="Dev Console", group="debug", context=["world", "debug"],
                        default_keys=["KEY_QUOTELEFT"], gamepad=None, mode="toggle", allow_toggle=False),
            make_action("debug_toggle", label="Debug Toggle", group="debug", context="debug",
                        default_keys=["KEY_E"], gamepad=None, mode="toggle", allow_toggle=False),
        ],
    }


def run_cli(tmp_path, table=None, raw_text: str | None = None, scan_dirs=None, strict_raw: bool = False, extra_args=None):
    data_path = tmp_path / "actions.json"
    if raw_text is not None:
        data_path.write_text(raw_text, encoding="utf-8")
    else:
        data_path.write_text(json.dumps(table if table is not None else good_table(), indent=2), encoding="utf-8")
    out_md = tmp_path / "report.md"
    out_js = tmp_path / "report.json"
    argv = ["--data", str(data_path), "--root", str(tmp_path), "--out", str(out_md), "--json", str(out_js)]
    if scan_dirs:
        argv.append("--scan")
        argv.extend(str(d) for d in scan_dirs)
    if strict_raw:
        argv.append("--strict-raw")
    if extra_args:
        argv.extend(extra_args)
    rc = il.main(argv)
    md = out_md.read_text(encoding="utf-8") if out_md.exists() else ""
    js = json.loads(out_js.read_text(encoding="utf-8")) if out_js.exists() else {}
    return rc, md, js


def error_codes(js: dict) -> set[tuple[str, str]]:
    return {(e["code"], e["subject"]) for e in js.get("errors", [])}


# ----------------------------------------------------------------------------------------------- valid schema
def test_valid_schema_passes_and_cross_context_reuse_allowed(tmp_path):
    rc, md, js = run_cli(tmp_path)
    assert rc == 0, md
    assert js["status"] == "PASS"
    assert js["errors"] == []
    assert js["summary"]["action_count"] == 9
    assert js["summary"]["hold_toggle_actions"] == ["sprint", "attack"]
    # KEY_ESCAPE is reused across world/dialogue/menu, KEY_E across world/debug, JOY_BUTTON_B across dialogue/menu
    assert "**Status: PASS**" in md
    assert "`sprint`, `attack`" in md


# ----------------------------------------------------------------------------------------------- E01 top-level
def test_top_level_schema_errors_e01(tmp_path):
    rc, _md, js = run_cli(tmp_path, table=[])
    assert rc == 1
    assert ("E01", "$") in error_codes(js)

    bad = good_table()
    bad["format"] = "other/1"
    bad["version"] = 0
    del bad["contexts"]["debug"]
    bad["contexts"]["extra_ctx"] = "not allowed"
    bad["groups"] = {}
    bad["actions"] = []
    rc2, _md2, js2 = run_cli(tmp_path, table=bad)
    assert rc2 == 1
    codes = error_codes(js2)
    assert ("E01", "format") in codes
    assert ("E01", "version") in codes
    assert ("E01", "contexts.debug") in codes
    assert ("E01", "contexts.extra_ctx") in codes
    assert ("E01", "groups") in codes
    assert ("E01", "actions") in codes


def test_duplicate_json_key_and_bom_fail_e01(tmp_path):
    raw = "\ufeff" + '{"format": "realm-input-actions/1", "version": 1, "version": 2, "contexts": {"world": "w", "dialogue": "d", "menu": "m", "debug": "x"}, "groups": {"world": "w"}, "actions": []}'
    rc, _md, js = run_cli(tmp_path, raw_text=raw)
    assert rc == 1
    codes = error_codes(js)
    assert ("E01", "bom") in codes
    assert ("E01", "version") in codes


# ----------------------------------------------------------------------------------------------- E02/E03/E04/E05
def test_missing_and_bad_fields_e02(tmp_path):
    t = good_table()
    broken = make_action("BadName", label="", doc="   ", remappable="yes", allow_toggle="no")  # type: ignore[arg-type]
    del broken["default_keys"]
    t["actions"].append(broken)
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1
    msgs = [e["message"] for e in js["errors"] if e["code"] == "E02"]
    assert any("missing required field 'default_keys'" in m for m in msgs)
    assert any("invalid action id" in m for m in msgs)
    assert any("'label' must be a non-empty string" in m for m in msgs)
    assert any("'doc' must be a non-empty string" in m for m in msgs)
    assert any("'remappable' must be a boolean" in m for m in msgs)
    assert any("'allow_toggle' must be a boolean" in m for m in msgs)


def test_duplicate_action_id_e03(tmp_path):
    t = good_table()
    t["actions"].append(make_action("interact", default_keys=["KEY_F"], gamepad=None))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1
    assert ("E03", "interact") in error_codes(js)


def test_invalid_group_and_context_e04(tmp_path):
    t = good_table()
    t["actions"].append(make_action("a1", group="bogus_group", context="bogus_ctx", default_keys=["KEY_F"], gamepad=None))
    t["actions"].append(make_action("a2", group="world", context=["world", "world"], default_keys=["KEY_G"], gamepad=None))
    t["actions"].append(make_action("a3", group="world", context=[], default_keys=["KEY_H"], gamepad=None))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1
    codes = error_codes(js)
    assert ("E04", "a1") in codes
    assert ("E04", "a2") in codes
    assert ("E04", "a3") in codes


def test_invalid_mode_and_allow_toggle_on_non_hold_e05(tmp_path):
    t = good_table()
    t["actions"].append(make_action("bad_mode", mode="tap", default_keys=["KEY_F"], gamepad=None))
    t["actions"].append(make_action("bad_press_toggle", mode="press", allow_toggle=True, default_keys=["KEY_G"], gamepad=None))
    t["actions"].append(make_action("bad_toggle_toggle", mode="toggle", allow_toggle=True, default_keys=["KEY_H"], gamepad=None))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1
    codes = error_codes(js)
    assert ("E05", "bad_mode") in codes
    assert ("E05", "bad_press_toggle") in codes
    assert ("E05", "bad_toggle_toggle") in codes


# ----------------------------------------------------------------------------------------------- E06/E07/E08/E09
def test_invalid_and_duplicate_key_tokens_e06(tmp_path):
    t = good_table()
    t["actions"].append(make_action("empty_keys", default_keys=[], gamepad=None))
    t["actions"].append(make_action("bad_key", default_keys=["KEY_FOOBAR", "W", "MOUSE_LEFT", "KEY_NONE"], gamepad=None))
    t["actions"].append(make_action("dup_key", default_keys=["KEY_F", "KEY_F"], gamepad=None))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1
    codes = error_codes(js)
    assert ("E06", "empty_keys") in codes
    assert ("E06", "bad_key") in codes
    assert ("E06", "dup_key") in codes


def test_invalid_gamepad_token_e07(tmp_path):
    t = good_table()
    t["actions"].append(make_action("bad_pad1", default_keys=["KEY_F"], gamepad="JOY_BUTTON_Z"))
    t["actions"].append(make_action("bad_pad2", default_keys=["KEY_G"], gamepad="GAMEPAD_A"))
    t["actions"].append(make_action("bad_pad3", default_keys=["KEY_H"], gamepad=""))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1
    codes = error_codes(js)
    assert ("E07", "bad_pad1") in codes
    assert ("E07", "bad_pad2") in codes
    assert ("E07", "bad_pad3") in codes


def test_same_context_key_collision_e08(tmp_path):
    t = good_table()
    # Direct world collision on KEY_E (with interact)
    t["actions"].append(make_action("clash_world", context="world", default_keys=["KEY_E"], gamepad=None))
    # Overlap via list context: dev_console is ["world", "debug"] with KEY_QUOTELEFT
    t["actions"].append(make_action("clash_debug_list", context="debug", default_keys=["KEY_QUOTELEFT"], gamepad=None))
    # Secondary key collision inside dialogue (dialogue_close uses KEY_ESCAPE, KEY_TAB)
    t["actions"].append(make_action("clash_dialogue", group="dialogue", context="dialogue", default_keys=["KEY_TAB"], gamepad=None))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1
    codes = error_codes(js)
    assert ("E08", "clash_world") in codes
    assert ("E08", "clash_debug_list") in codes
    assert ("E08", "clash_dialogue") in codes


def test_same_context_gamepad_collision_e09(tmp_path):
    t = good_table()
    t["actions"].append(make_action("clash_pad", context="world", default_keys=["KEY_F"], gamepad="JOY_BUTTON_X"))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1
    assert ("E09", "clash_pad") in error_codes(js)


def test_missing_or_malformed_inputs_exit_2(tmp_path):
    rc_bad_json, _md, _js = run_cli(tmp_path, raw_text='{"format": ')
    assert rc_bad_json == 2

    rc_missing_data = il.main(["--data", str(tmp_path / "nope.json")])
    assert rc_missing_data == 2

    data_path = tmp_path / "ok.json"
    data_path.write_text(json.dumps(good_table()), encoding="utf-8")
    rc_missing_scan = il.main(["--data", str(data_path), "--scan", str(tmp_path / "missing_dir")])
    assert rc_missing_scan == 2


# ----------------------------------------------------------------------------------------------- raw-key scanner
def test_scanner_finds_keys_and_mouse_buttons_with_accurate_lines_and_ignores_comments_strings(tmp_path):
    src_dir = tmp_path / "game" / "scenes"
    src_dir.mkdir(parents=True)
    gd = src_dir / "sample_scene.gd"
    gd.write_text(
        "\n".join([
            "extends Node",                                                      # 1
            "# KEY_F1 in top comment should be ignored",                         # 2
            'const HELP := """',                                                 # 3
            "KEY_F2 inside triple-quoted string",                                # 4
            "MOUSE_BUTTON_MIDDLE also inside triple-quoted string",              # 5
            '"""',                                                               # 6
            "const SINGLE := '''KEY_F3'''",                                      # 7
            'const RAW_STR := r"KEY_F4 and MOUSE_BUTTON_LEFT"',                  # 8
            'const ESC := "escaped \\" KEY_F5 still string"',                    # 9
            'const SNAME := &"KEY_F6"',                                          # 10
            "",                                                                  # 11
            "func _unhandled_input(event: InputEvent) -> void:",                 # 12
            "    if event.keycode == KEY_E: # KEY_F7 ignored comment",           # 13
            "        pass",                                                      # 14
            "    elif event.keycode == KEY_G or event.keycode == KEY_H:",        # 15
            "        pass",                                                      # 16
            "    if event.button_index == MOUSE_BUTTON_RIGHT:",                  # 17
            "        pass",                                                      # 18
            "",                                                                  # 19
            "const TOP_RAW := KEY_N",                                            # 20
        ]) + "\n",
        encoding="utf-8",
    )

    # Default mode: reports hits without failing (exit 0)
    rc, md, js = run_cli(tmp_path, scan_dirs=[tmp_path / "game"])
    assert rc == 0, md
    assert js["status"] == "PASS"
    hits = js["raw_hits"]
    got = [(h["line"], h["token"], h["function"]) for h in hits]
    assert got == [
        (13, "KEY_E", "_unhandled_input"),
        (15, "KEY_G", "_unhandled_input"),
        (15, "KEY_H", "_unhandled_input"),
        (17, "MOUSE_BUTTON_RIGHT", "_unhandled_input"),
        (20, "KEY_N", "<top-level>"),
    ]
    assert "game/scenes/sample_scene.gd" in md
    assert "`KEY_E`" in md and "`MOUSE_BUTTON_RIGHT`" in md

    # --strict-raw mode: fails exit 1 when raw-key hits exist
    rc_strict, md_strict, js_strict = run_cli(tmp_path, scan_dirs=[tmp_path / "game"], strict_raw=True)
    assert rc_strict == 1
    assert js_strict["status"] == "FAIL"
    assert "**Status: FAIL**" in md_strict


def test_scanner_skips_tests_ignored_dirs_and_input_layer(tmp_path):
    root = tmp_path / "proj"
    for rel, body in (
        ("actors/player_controller.gd", "const A := [KEY_W, MOUSE_BUTTON_LEFT]\n"),
        ("core/input_map.gd", "const B := [KEY_S]\n"),
        ("core/custom_layer.gd", "const C := [KEY_D]\n"),
        ("scenes/tests/test_input.gd", "func t(): return KEY_SPACE\n"),
        (".godot/generated.gd", "func g(): return KEY_TAB\n"),
        ("bin/tool.gd", "func b(): return KEY_F1\n"),
        ("results/dump.gd", "func r(): return KEY_F2\n"),
        ("scenes/clean.gd", "func ok(): return Input.is_action_pressed(&'jump')\n"),
    ):
        p = root / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(body, encoding="utf-8")

    # Without custom --input-layer, custom_layer.gd is flagged
    rc1, _md1, js1 = run_cli(tmp_path, scan_dirs=[root], strict_raw=True)
    assert rc1 == 1
    assert [(h["file"], h["token"]) for h in js1["raw_hits"]] == [("proj/core/custom_layer.gd", "KEY_D")]
    assert sorted(js1["skipped_input_layer"]) == ["proj/actors/player_controller.gd", "proj/core/input_map.gd"]

    # With custom --input-layer, 0 raw hits -> --strict-raw passes!
    rc2, _md2, js2 = run_cli(tmp_path, scan_dirs=[root], strict_raw=True, extra_args=["--input-layer", "custom_layer.gd"])
    assert rc2 == 0
    assert js2["raw_hits"] == []
    assert js2["summary"]["files_scanned"] == 1  # only scenes/clean.gd


# ----------------------------------------------------------------------------------------------- real repo check
def test_repo_actions_table_valid_and_covers_game_and_hamlet(tmp_path):
    actions_path = os.path.join(REPO, "data", "input", "actions.json")
    if not os.path.exists(actions_path):
        pytest.skip("actions.json not present in checkout")

    out_md = tmp_path / "repo_input.md"
    out_js = tmp_path / "repo_input.json"
    rc = il.main([
        "--data", actions_path,
        "--scan", os.path.join(REPO, "game"), os.path.join(REPO, "spikes", "hamlet"),
        "--root", REPO,
        "--out", str(out_md),
        "--json", str(out_js),
    ])
    assert rc == 0, out_md.read_text(encoding="utf-8")
    js = json.loads(out_js.read_text(encoding="utf-8"))
    assert js["errors"] == []

    # Every action in player_controller.gd ACTIONS must exist in actions.json
    pc_path = os.path.join(REPO, "game", "actors", "player", "player_controller.gd")
    pc_src = open(pc_path, encoding="utf-8").read()
    m = re.search(r"const ACTIONS(?:\s*:\s*Array\[StringName\])?\s*:?=\s*[\[{](.*?)\n[\]}]", pc_src, re.S)
    assert m is not None
    pc_action_ids = set(re.findall(r'&"([a-z0-9_]+)"', m.group(1)))
    assert pc_action_ids, "Expected action IDs in PlayerController.ACTIONS"
    table = json.loads(open(actions_path, encoding="utf-8").read())
    table_ids = {a["id"] for a in table["actions"]}
    assert pc_action_ids <= table_ids, f"Missing PlayerController actions: {sorted(pc_action_ids - table_ids)}"

    # spikes/hamlet and game/ are both fully migrated off raw keys (0 raw-key sites outside the input layer).
    for rel_gd in ("spikes/hamlet/scenes/hamlet_demo.gd", "spikes/hamlet/scenes/hamlet_pause_menu.gd"):
        hits = il.scan_gdscript_file(os.path.join(REPO, rel_gd), rel_gd)
        assert not hits, f"Unexpected raw-key sites in migrated {rel_gd}: {hits}"

    # Hold-toggle actions exposed for JOB-032
    assert set(js["summary"]["hold_toggle_actions"]) == {"sprint", "crouch", "attack", "block", "yield", "spell_radial"}

    # Scanner skipped player_controller.gd and guards ALL of game/ and spikes/hamlet at 0 raw keys
    assert "game/actors/player/player_controller.gd" in js["skipped_input_layer"]
    hit_files = {h["file"] for h in js["raw_hits"]}
    assert hit_files == set(), f"Unexpected raw-key sites: {sorted(hit_files)}"
    assert not any("/tests/" in f for f in hit_files)


# ----------------------------------------------------------------------------------------------- pad layers (E07/E09-E12)
def _with(table: dict, *acts: dict) -> dict:
    t = copy.deepcopy(table)
    t["actions"].extend(acts)
    return t


def test_pad_chord_tokens_valid_and_collide_only_when_equal(tmp_path):
    t = _with(good_table(),
              make_action("spell_slot_1", label="Flame", group="combat", default_keys=["KEY_5"],
                          gamepad="JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X"),
              make_action("heavy_attack", label="Heavy", group="combat", default_keys=["KEY_6"],
                          gamepad="JOY_BUTTON_RIGHT_SHOULDER+JOY_AXIS_TRIGGER_RIGHT"))
    rc, md, js = run_cli(tmp_path, table=t)
    assert rc == 0, md   # LB+X beside plain X (interact) is a layer, not a clash
    # planted: the same chord twice in one context -> E09
    t2 = _with(t, make_action("spell_slot_2", label="Tide", group="combat", default_keys=["KEY_7"],
                              gamepad="JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X"))
    rc, _md, js = run_cli(tmp_path, table=t2)
    assert rc == 1 and ("E09", "spell_slot_2") in error_codes(js)
    # planted: malformed chords -> E07 (axis modifier, three parts, same button twice, unknown base)
    for i, bad in enumerate(["JOY_AXIS_TRIGGER_LEFT+JOY_BUTTON_X", "JOY_BUTTON_BACK+JOY_BUTTON_A+JOY_BUTTON_B",
                             "JOY_BUTTON_X+JOY_BUTTON_X", "JOY_BUTTON_BACK+KEY_E"]):
        t3 = _with(good_table(), make_action(f"bad_{i}", label="Bad", group="world", default_keys=["KEY_9"], gamepad=bad))
        rc, _md, js = run_cli(tmp_path, table=t3)
        assert rc == 1 and ("E07", f"bad_{i}") in error_codes(js), bad


def test_hold_action_on_layer_modifier_e10(tmp_path):
    t = _with(good_table(), make_action("spell_slot_1", label="Flame", group="combat", default_keys=["KEY_5"],
                                        gamepad="JOY_BUTTON_LEFT_STICK+JOY_BUTTON_A"))
    rc, _md, js = run_cli(tmp_path, table=t)   # sprint (hold) sits on L3, now a layer modifier in world
    assert rc == 1 and ("E10", "sprint") in error_codes(js)


def test_every_non_debug_action_has_standard_pad_route_e11_e12(tmp_path):
    # planted: a world action with no pad binding at all
    t = _with(good_table(), make_action("sit", label="Sit", group="movement", default_keys=["KEY_X"], gamepad=None))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1 and ("E11", "sit") in error_codes(js)
    # planted: only a paddle (not on every pad)
    t = _with(good_table(), make_action("weapon_slot_1", label="Slot 1", group="combat", default_keys=["KEY_1"],
                                        gamepad="JOY_BUTTON_PADDLE1"))
    rc, _md, js = run_cli(tmp_path, table=t)
    assert rc == 1 and ("E11", "weapon_slot_1") in error_codes(js)
    # a pad_route through bound actions is a route
    ok_act = make_action("weapon_slot_1", label="Slot 1", group="combat", default_keys=["KEY_1"], gamepad="JOY_BUTTON_PADDLE1")
    ok_act["pad_route"] = ["interact"]
    rc, md, js = run_cli(tmp_path, table=_with(good_table(), ok_act))
    assert rc == 0, md
    # planted: a route through an unbound action, and a malformed route
    bad_route = dict(ok_act, pad_route=["dev_console"])
    rc, _md, js = run_cli(tmp_path, table=_with(good_table(), bad_route))
    assert rc == 1 and ("E11", "weapon_slot_1") in error_codes(js)
    bad_route = dict(ok_act, pad_route=["no_such_action"])
    rc, _md, js = run_cli(tmp_path, table=_with(good_table(), bad_route))
    assert rc == 1 and ("E12", "weapon_slot_1") in error_codes(js)
    # debug actions need no pad route
    assert not any(code == "E11" and subj in ("dev_console", "debug_toggle") for code, subj in error_codes(js))


def test_repo_table_planted_missing_pad_binding_fails(tmp_path):
    actions_path = os.path.join(REPO, "data", "input", "actions.json")
    table = json.loads(open(actions_path, encoding="utf-8").read())
    rc, md, js = run_cli(tmp_path, table=table)
    assert rc == 0, md
    for a in table["actions"]:
        if a["id"] == "heavy_attack":
            a["gamepad"] = None
    rc, _md, js = run_cli(tmp_path, table=table)
    assert rc == 1 and ("E11", "heavy_attack") in error_codes(js)
