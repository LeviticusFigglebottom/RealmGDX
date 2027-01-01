"""Tests for tools/client_prefs/client_prefs.py and data/config/client_prefs.json (JOB-032)."""
from __future__ import annotations

import copy
import json
import math
import os
import re
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, os.pardir))
import client_prefs as CP  # noqa: E402

REPO = os.path.abspath(os.path.join(HERE, os.pardir, os.pardir, os.pardir))
REAL_SCHEMA = os.path.join(REPO, "data", "config", "client_prefs.json")
REAL_WORLD_SCHEMA = os.path.join(REPO, "data", "config", "schema.json")
REAL_DOCS = os.path.join(REPO, "docs", "CLIENT_PREFS.md")
REAL_PLAYER_PREFS_GD = os.path.join(REPO, "game", "scenes", "inn", "player_prefs.gd")

EXPECTED_HOLD_ACTIONS = ["sprint", "crouch", "attack", "block", "yield", "spell_radial"]


def minimal_schema() -> dict:
    return {
        "format": "realm-client-prefs-schema",
        "schema_version": 1,
        "doc": "Minimal test client prefs schema.",
        "groups": [
            {"id": "input", "label": "Input", "doc": "Input prefs."},
            {"id": "display", "label": "Display", "doc": "Display prefs."},
            {"id": "save", "label": "Save", "doc": "Host save prefs."},
        ],
        "prefs": [
            {
                "key": "input.mouse_sensitivity",
                "type": "float",
                "default": 1.0,
                "range": [0.2, 4.0],
                "step": 0.05,
                "unit": "x",
                "group": "input",
                "scope": "per_player",
                "per_player": True,
                "legacy_key": "mouse_sensitivity",
                "doc": "Mouse look multiplier.",
            },
            {
                "key": "input.toggle_sprint",
                "type": "bool",
                "default": False,
                "group": "input",
                "scope": "per_player",
                "per_player": True,
                "action_id": "sprint",
                "doc": "Toggle sprint instead of holding.",
            },
            {
                "key": "display.window_mode",
                "type": "enum",
                "default": "borderless",
                "values": ["windowed", "borderless", "fullscreen"],
                "group": "display",
                "scope": "per_player",
                "per_player": True,
                "doc": "Window presentation mode.",
            },
            {
                "key": "save.autosave_slots",
                "type": "int",
                "default": 3,
                "range": [1, 10],
                "step": 1,
                "unit": "slots",
                "group": "save",
                "scope": "host",
                "per_player": False,
                "doc": "Rotating autosave slot count.",
            },
        ],
    }


def write_json(path, obj) -> str:
    p = str(path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(obj, fh, indent=2)
        fh.write("\n")
    return p


def rules_of(findings) -> set[str]:
    return {f.rule for f in findings}


# -------------------------------------------------------------------------------------- real repo tests
def test_real_schema_valid_and_zero_world_collisions():
    schema, dups = CP.load_json(REAL_SCHEMA)
    world_keys = CP.load_world_keys(REAL_WORLD_SCHEMA)
    findings = CP.validate_schema(schema, dup_keys=dups, world_keys=world_keys)
    assert findings == []

    prefs = schema["prefs"]
    per_player = [p for p in prefs if p["scope"] == "per_player"]
    host = [p for p in prefs if p["scope"] == "host"]
    assert len(prefs) == 50      # + records.play_log (ledger A88), graphics.quality, gameplay.blow_marks, audio.passing_voices, gameplay.journal_detail
    assert len(per_player) == 44
    assert len(host) == 6
    assert all(p["per_player"] is True for p in per_player)
    assert all(p["per_player"] is False for p in host)

    pref_keys = {p["key"] for p in prefs}
    assert pref_keys.isdisjoint(world_keys)


def test_real_legacy_prefs_match_player_prefs_gd():
    schema, _ = CP.load_json(REAL_SCHEMA)
    by_key = {p["key"]: p for p in schema["prefs"]}
    gd = open(REAL_PLAYER_PREFS_GD, encoding="utf-8").read()

    # Extract exact constants and clamp bounds from game/scenes/inn/player_prefs.gd
    m_styles = re.search(r"const STYLES\s*:=\s*(\[[^\]]+\])", gd)
    m_cameras = re.search(r"const CAMERAS\s*:=\s*(\[[^\]]+\])", gd)
    m_gore = re.search(r"const GORE\s*:=\s*(\[[^\]]+\])", gd)
    m_clamp = re.search(r"clampf\([^,]+,\s*([0-9.]+),\s*([0-9.]+)\)", gd)
    assert m_styles and m_cameras and m_gore and m_clamp

    assert by_key["gameplay.combat_style"]["values"] == json.loads(m_styles.group(1))
    assert by_key["gameplay.combat_style"]["default"] == "simple"
    assert by_key["gameplay.combat_style"]["legacy_key"] == "combat.style"

    assert by_key["camera.perspective"]["values"] == json.loads(m_cameras.group(1))
    assert by_key["camera.perspective"]["default"] == "third_person"
    assert by_key["camera.perspective"]["legacy_key"] == "camera"

    assert by_key["gameplay.gore"]["values"] == json.loads(m_gore.group(1))
    assert by_key["gameplay.gore"]["default"] == "full"      # the owner wants blood and gore (2026-12-29, lane weapons)
    assert by_key["gameplay.gore"]["legacy_key"] == "content.gore"

    assert by_key["input.mouse_sensitivity"]["default"] == 1.0
    assert by_key["input.mouse_sensitivity"]["range"] == [
        float(m_clamp.group(1)),
        float(m_clamp.group(2)),
    ]
    assert by_key["input.mouse_sensitivity"]["legacy_key"] == "mouse_sensitivity"


def test_real_hold_action_ids_match_job031(tmp_path):
    schema, _ = CP.load_json(REAL_SCHEMA)
    action_prefs = [p for p in schema["prefs"] if "action_id" in p]
    assert [p["action_id"] for p in action_prefs] == EXPECTED_HOLD_ACTIONS
    assert [p["key"] for p in action_prefs] == [f"input.toggle_{a}" for a in EXPECTED_HOLD_ACTIONS]

    # Verify cross-check succeeds against a JOB-031 actions.json (list shape with explicit toggleable flags)
    actions_list = {
        "actions": [
            {"id": "move_forward", "mode": "hold", "toggleable": False},
            {"id": "jump", "mode": "press", "toggleable": False},
            *[{"id": a, "mode": "hold", "toggleable": True} for a in EXPECTED_HOLD_ACTIONS],
        ]
    }
    ap_list = write_json(tmp_path / "actions_list.json", actions_list)
    info_list = CP.parse_actions_file(ap_list)
    assert CP.validate_schema(schema, actions_info=info_list) == []

    # Verify cross-check also succeeds with mode="hold_or_toggle" and dict shape
    actions_dict = {
        "actions": {
            "jump": {"mode": "press"},
            **{a: {"mode": "hold_or_toggle"} for a in EXPECTED_HOLD_ACTIONS},
        }
    }
    ap_dict = write_json(tmp_path / "actions_dict.json", actions_dict)
    info_dict = CP.parse_actions_file(ap_dict)
    assert CP.validate_schema(schema, actions_info=info_dict) == []


def test_real_host_save_defaults_match_saves_md():
    schema, _ = CP.load_json(REAL_SCHEMA)
    by_key = {p["key"]: p for p in schema["prefs"]}

    assert by_key["save.autosave_slots"]["scope"] == "host"
    assert by_key["save.autosave_slots"]["per_player"] is False
    assert by_key["save.autosave_slots"]["default"] == 3
    assert by_key["save.autosave_slots"]["range"] == [1, 10]

    assert by_key["save.autosave_interval_min"]["scope"] == "host"
    assert by_key["save.autosave_interval_min"]["default"] == 15
    assert by_key["save.autosave_interval_min"]["range"] == [0, 120]

    assert by_key["save.autosave_min_gap_s"]["scope"] == "host"
    assert by_key["save.autosave_min_gap_s"]["default"] == 60
    assert by_key["save.autosave_min_gap_s"]["range"] == [10, 600]

    for trig in ("save.autosave_on_travel", "save.autosave_on_sleep", "save.autosave_on_dungeon_entry"):
        assert by_key[trig]["type"] == "bool"
        assert by_key[trig]["default"] is True
        assert by_key[trig]["scope"] == "host"
        assert by_key[trig]["per_player"] is False


def test_real_docs_up_to_date_and_lf_deterministic():
    rc = CP.main(["--schema", REAL_SCHEMA, "--check-docs", REAL_DOCS, "--quiet"])
    assert rc == 0

    raw = open(REAL_DOCS, "rb").read()
    assert not raw.startswith(b"\xef\xbb\xbf")
    assert b"\r\n" not in raw

    schema, _ = CP.load_json(REAL_SCHEMA)
    assert CP.render_docs(schema) == CP.render_docs(schema)


# -------------------------------------------------------------------------------------- positive fixtures
def test_minimal_valid_schema_and_enum_toggle_supported():
    s = minimal_schema()
    s["prefs"].append(
        {
            "key": "input.toggle_crouch",
            "type": "enum",
            "default": "hold",
            "values": ["hold", "toggle"],
            "group": "input",
            "scope": "per_player",
            "per_player": True,
            "action_id": "crouch",
            "doc": "Hold or toggle crouch.",
        }
    )
    assert CP.validate_schema(s, world_keys={"world.seed", "combat.style"}) == []


def test_validate_value_and_resolve_defaults():
    s = minimal_schema()
    by_key = {p["key"]: p for p in s["prefs"]}

    assert CP.validate_value(by_key["input.toggle_sprint"], True)[0] is True
    assert CP.validate_value(by_key["input.toggle_sprint"], 1)[0] is False

    assert CP.validate_value(by_key["save.autosave_slots"], 1)[0] is True
    assert CP.validate_value(by_key["save.autosave_slots"], 10)[0] is True
    assert CP.validate_value(by_key["save.autosave_slots"], 0)[0] is False
    assert CP.validate_value(by_key["save.autosave_slots"], True)[0] is False
    assert CP.validate_value(by_key["save.autosave_slots"], 3.0)[0] is False

    assert CP.validate_value(by_key["input.mouse_sensitivity"], 0.2)[0] is True
    assert CP.validate_value(by_key["input.mouse_sensitivity"], 4.0)[0] is True
    assert CP.validate_value(by_key["input.mouse_sensitivity"], 4.01)[0] is False
    assert CP.validate_value(by_key["input.mouse_sensitivity"], math.nan)[0] is False
    assert CP.validate_value(by_key["input.mouse_sensitivity"], False)[0] is False

    assert CP.validate_value(by_key["display.window_mode"], "fullscreen")[0] is True
    assert CP.validate_value(by_key["display.window_mode"], "invalid")[0] is False

    assert CP.resolve_defaults(s, scope="host") == {"save.autosave_slots": 3}
    assert set(CP.resolve_defaults(s, scope="per_player")) == {
        "input.mouse_sensitivity",
        "input.toggle_sprint",
        "display.window_mode",
    }


def test_cli_write_check_docs_and_json_report(tmp_path):
    schema_p = write_json(tmp_path / "data" / "config" / "client_prefs.json", minimal_schema())
    write_json(tmp_path / "data" / "config" / "schema.json", {"knobs": [{"key": "world.seed"}]})
    write_json(
        tmp_path / "data" / "input" / "actions.json",
        {"actions": [{"id": "sprint", "mode": "hold", "toggleable": True}]},
    )
    docs_p = str(tmp_path / "docs" / "CLIENT_PREFS.md")
    report_p = str(tmp_path / "report.json")

    assert CP.main(["--schema", schema_p, "--write-docs", docs_p, "--json", report_p]) == 0
    assert CP.main(["--schema", schema_p, "--check-docs", docs_p, "--quiet"]) == 0

    report = json.load(open(report_p, encoding="utf-8"))
    assert report["pref_count"] == 4
    assert report["per_player_count"] == 3
    assert report["host_count"] == 1
    assert report["doc_status"] == "written"
    assert report["errors"] == []


# -------------------------------------------------------------------------------------- negative fixtures
def test_negative_world_schema_collision(tmp_path):
    s = minimal_schema()
    s["prefs"][0]["key"] = "combat.style"
    findings = CP.validate_schema(s, world_keys={"combat.style", "start.season"})
    assert "CP10" in rules_of(findings)

    # Also catches collision against requested_aliases via load_world_keys
    world_p = write_json(
        tmp_path / "schema.json",
        {"knobs": [{"key": "time.start_season"}], "requested_aliases": {"start.season": "time.start_season"}},
    )
    s2 = minimal_schema()
    s2["prefs"][0]["key"] = "start.season"
    findings2 = CP.validate_schema(s2, world_keys=CP.load_world_keys(world_p))
    assert "CP10" in rules_of(findings2)


def test_negative_default_out_of_range_and_wrong_type():
    s_hi = minimal_schema()
    s_hi["prefs"][0]["default"] = 5.0
    assert "CP08" in rules_of(CP.validate_schema(s_hi))

    s_lo = minimal_schema()
    s_lo["prefs"][3]["default"] = 0
    assert "CP08" in rules_of(CP.validate_schema(s_lo))

    s_bool_as_int = minimal_schema()
    s_bool_as_int["prefs"][3]["default"] = True
    assert "CP08" in rules_of(CP.validate_schema(s_bool_as_int))

    s_float_as_int = minimal_schema()
    s_float_as_int["prefs"][3]["default"] = 3.5
    assert "CP08" in rules_of(CP.validate_schema(s_float_as_int))


def test_negative_bad_enum():
    s_bad_def = minimal_schema()
    s_bad_def["prefs"][2]["default"] = "maximized"
    assert "CP08" in rules_of(CP.validate_schema(s_bad_def))

    s_dup_vals = minimal_schema()
    s_dup_vals["prefs"][2]["values"] = ["borderless", "borderless"]
    assert "CP07" in rules_of(CP.validate_schema(s_dup_vals))

    s_single_val = minimal_schema()
    s_single_val["prefs"][2]["values"] = ["borderless"]
    assert "CP07" in rules_of(CP.validate_schema(s_single_val))

    s_enum_range = minimal_schema()
    s_enum_range["prefs"][2]["range"] = [0, 1]
    assert "CP07" in rules_of(CP.validate_schema(s_enum_range))


def test_negative_scope_and_per_player_mismatch():
    s1 = minimal_schema()
    s1["prefs"][0]["per_player"] = False
    assert "CP05" in rules_of(CP.validate_schema(s1))

    s2 = minimal_schema()
    s2["prefs"][3]["per_player"] = True
    assert "CP05" in rules_of(CP.validate_schema(s2))

    s3 = minimal_schema()
    s3["prefs"][0]["scope"] = "world"
    assert "CP05" in rules_of(CP.validate_schema(s3))

    s4 = minimal_schema()
    s4["prefs"][0]["per_player"] = "yes"
    assert "CP05" in rules_of(CP.validate_schema(s4))


def test_negative_duplicates_and_duplicate_json_keys(tmp_path):
    s_dup_key = minimal_schema()
    s_dup_key["prefs"].append(copy.deepcopy(s_dup_key["prefs"][0]))
    assert "CP03" in rules_of(CP.validate_schema(s_dup_key))

    s_dup_legacy = minimal_schema()
    s_dup_legacy["prefs"][2]["legacy_key"] = "mouse_sensitivity"
    assert "CP03" in rules_of(CP.validate_schema(s_dup_legacy))

    s_dup_action = minimal_schema()
    s_dup_action["prefs"].append(
        {
            "key": "input.toggle_sprint_alt",
            "type": "bool",
            "default": False,
            "group": "input",
            "scope": "per_player",
            "per_player": True,
            "action_id": "sprint",
            "doc": "Duplicate action link.",
        }
    )
    assert "CP03" in rules_of(CP.validate_schema(s_dup_action))

    raw_dup = tmp_path / "dup.json"
    raw_dup.write_text('{"format": "realm-client-prefs-schema", "format": "realm-client-prefs-schema"}\n', encoding="utf-8")
    obj, dups = CP.load_json(str(raw_dup))
    assert dups
    assert "CP01" in rules_of(CP.validate_schema(obj, dup_keys=dups))


def test_negative_required_unknown_group_type_and_bounds():
    s_unknown_field = minimal_schema()
    s_unknown_field["prefs"][2]["options"] = ["a", "b"]
    assert "CP02" in rules_of(CP.validate_schema(s_unknown_field))

    s_bad_key = minimal_schema()
    s_bad_key["prefs"][0]["key"] = "MouseSensitivity"
    assert "CP02" in rules_of(CP.validate_schema(s_bad_key))

    s_bad_group = minimal_schema()
    s_bad_group["prefs"][0]["group"] = "nonexistent"
    assert "CP04" in rules_of(CP.validate_schema(s_bad_group))

    s_empty_group = minimal_schema()
    s_empty_group["groups"].append({"id": "unused", "label": "Unused", "doc": "No prefs."})
    assert "CP04" in rules_of(CP.validate_schema(s_empty_group))

    s_bad_type = minimal_schema()
    s_bad_type["prefs"][0]["type"] = "string"
    assert "CP06" in rules_of(CP.validate_schema(s_bad_type))

    s_bool_range = minimal_schema()
    s_bool_range["prefs"][1]["range"] = [0, 1]
    assert "CP07" in rules_of(CP.validate_schema(s_bool_range))

    s_inverted_range = minimal_schema()
    s_inverted_range["prefs"][0]["range"] = [4.0, 0.2]
    assert "CP07" in rules_of(CP.validate_schema(s_inverted_range))

    s_bad_step = minimal_schema()
    s_bad_step["prefs"][3]["step"] = 20
    assert "CP07" in rules_of(CP.validate_schema(s_bad_step))


def test_negative_stale_and_missing_docs(tmp_path, capsys):
    schema_p = write_json(tmp_path / "client_prefs.json", minimal_schema())
    docs_p = str(tmp_path / "CLIENT_PREFS.md")

    # Missing docs -> exit 1
    assert CP.main(["--schema", schema_p, "--check-docs", docs_p]) == 1
    assert "not found" in capsys.readouterr().out

    # Write fresh, then mutate -> stale -> exit 1
    assert CP.main(["--schema", schema_p, "--write-docs", docs_p, "--quiet"]) == 0
    with open(docs_p, "a", encoding="utf-8", newline="\n") as fh:
        fh.write("manual stale line\n")
    assert CP.main(["--schema", schema_p, "--check-docs", docs_p]) == 1
    assert "out of date" in capsys.readouterr().out


def test_negative_actions_cross_check(tmp_path):
    # Unknown action_id
    s_unknown = minimal_schema()
    s_unknown["prefs"][1]["action_id"] = "teleport"
    ap = write_json(
        tmp_path / "actions.json",
        {
            "actions": [
                {"id": "sprint", "mode": "hold", "toggleable": True},
                {"id": "jump", "mode": "press", "toggleable": False},
                {"id": "move_forward", "mode": "hold", "toggleable": False},
            ]
        },
    )
    info = CP.parse_actions_file(ap)
    f_unknown = CP.validate_schema(s_unknown, actions_info=info)
    assert "CP11" in rules_of(f_unknown)
    assert any("not found" in f.message for f in f_unknown)

    # Existing action_id that is NOT toggleable (e.g. jump or non-toggleable hold move_forward)
    s_non_toggle = minimal_schema()
    s_non_toggle["prefs"][1]["action_id"] = "move_forward"
    f_non_toggle = CP.validate_schema(s_non_toggle, actions_info=info)
    assert "CP11" in rules_of(f_non_toggle)
    assert any("not a toggleable hold action" in f.message for f in f_non_toggle)

    # Toggleable hold action missing from client_prefs
    ap_extra = write_json(
        tmp_path / "actions_extra.json",
        {
            "actions": [
                {"id": "sprint", "mode": "hold", "toggleable": True},
                {"id": "crouch", "mode": "hold", "toggleable": True},
            ]
        },
    )
    f_missing = CP.validate_schema(minimal_schema(), actions_info=CP.parse_actions_file(ap_extra))
    assert "CP11" in rules_of(f_missing)
    assert any("crouch" in f.message for f in f_missing)


def test_negative_action_id_constraints():
    s_host = minimal_schema()
    s_host["prefs"][1]["scope"] = "host"
    s_host["prefs"][1]["per_player"] = False
    assert "CP09" in rules_of(CP.validate_schema(s_host))

    s_int = minimal_schema()
    s_int["prefs"][1]["type"] = "int"
    s_int["prefs"][1]["default"] = 1
    s_int["prefs"][1]["range"] = [0, 2]
    assert "CP09" in rules_of(CP.validate_schema(s_int))


def test_cli_exit_2_on_bad_inputs(tmp_path):
    assert CP.main(["--schema", str(tmp_path / "missing.json")]) == 2

    bad_json = tmp_path / "bad.json"
    bad_json.write_text("{not valid json", encoding="utf-8")
    assert CP.main(["--schema", str(bad_json)]) == 2

    bom_json = tmp_path / "bom.json"
    bom_json.write_bytes(b"\xef\xbb\xbf" + json.dumps(minimal_schema()).encode("utf-8"))
    assert CP.main(["--schema", str(bom_json)]) == 2

    good_p = write_json(tmp_path / "good.json", minimal_schema())
    assert CP.main(["--schema", good_p, "--actions", str(tmp_path / "no_actions.json")]) == 2
    assert CP.main(["--schema", good_p, "--check-docs", "a.md", "--write-docs", "b.md"]) == 2
