"""Unit and integration tests for RealmGDX Windows release packaging verifier."""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

import pytest

TOOLS_DIR = Path(__file__).resolve().parents[1]
REPO_ROOT = Path(__file__).resolve().parents[3]
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import verify_release_readiness as vrr  # noqa: E402


def _write(path: Path, text: str) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")
    return path


def _make_valid_repo(root: Path) -> Path:
    """Create a minimal synthetic RealmGDX repo that passes all strict checks."""
    _write(
        root / "game" / "project.godot",
        (
            "config_version=5\n\n"
            "[application]\n"
            'config/name="Realm"\n'
            'run/main_scene="res://scenes/launcher.tscn"\n'
            'config/features=PackedStringArray("4.8", "Forward Plus")\n'
        ),
    )

    _write(
        root / "game" / "export_presets.cfg",
        (
            "[preset.0]\n"
            'name="Windows Desktop"\n'
            'platform="Windows Desktop"\n'
            "runnable=true\n"
            'export_filter="all_resources"\n'
            'include_filter="*.json, *.txt"\n'
            'exclude_filter="tests/*, */tests/*, tools/*, */tools/*, *.uid, *.import"\n'
            'export_path="../dist/windows/RealmGDX.exe"\n\n'
            "[preset.0.options]\n"
            'binary_format/architecture="x86_64"\n'
            'ssh_remote_deploy/host=""\n'
        ),
    )

    _write(
        root / "game" / "chronicle.gdextension",
        (
            "[configuration]\n"
            'entry_symbol = "chronicle_init"\n'
            'compatibility_minimum = "4.3"\n\n'
            "[libraries]\n"
            'windows.debug.x86_64 = "res://bin/chronicle.windows.template_debug.x86_64.dll"\n'
            'windows.release.x86_64 = "res://bin/chronicle.windows.template_debug.x86_64.dll"\n'
        ),
    )

    dll = root / "game" / "bin" / "chronicle.windows.template_debug.x86_64.dll"
    dll.parent.mkdir(parents=True, exist_ok=True)
    dll.write_bytes(b"MZ" + b"\x00" * 62)

    for scene_id, rel_scene in vrr.PLAYABLE_SCENES.items():
        script_rel = f"scenes/{scene_id}_stub.gd"
        _write(root / "game" / script_rel, f"extends Node\n# stub for {scene_id}\n")
        _write(
            root / rel_scene,
            (
                "[gd_scene load_steps=2 format=3]\n"
                f'[ext_resource type="Script" path="res://{script_rel}" id="1"]\n'
                f'[node name="{scene_id.title()}" type="Node"]\n'
                'script = ExtResource("1")\n'
            ),
        )

    for rel_json in vrr.REQUIRED_DATA_FILES:
        _write(root / rel_json, json.dumps({"ok": True, "file": rel_json}) + "\n")

    for name in ("neutral.json", "dark.json", "hearthfolk.json"):
        _write(
            root / "data" / "themes" / "fantasy" / "ui" / name,
            json.dumps({"id": name[:-5], "ground": "#1c1712"}) + "\n",
        )

    for name in ("_index.json", "hearthfolk.json", "fjordfolk.json"):
        _write(
            root / "data" / "cultures" / name,
            json.dumps({"id": name[:-5]}) + "\n",
        )

    for name in (
        "valley_clock.json",
        "belorgard_places.json",
        "belorgard_residents.json",
        "combat_enemies.json",
        "road_traffic.json",
        "wildlife.json",
    ):
        _write(
            root / "data" / "ai" / name,
            json.dumps({"schema": "realm-ai/1", "id": name[:-5]}) + "\n",
        )

    return root


# ---------------------------------------------------------------------------
# Synthetic positive & determinism tests
# ---------------------------------------------------------------------------


def test_synthetic_valid_repo_passes_strict(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    out_json = tmp_path / "out" / "report.json"
    out_md = tmp_path / "out" / "report.md"

    rc = vrr.main(
        ["--root", str(repo), "--strict", "--quiet", "--json", str(out_json), "--out", str(out_md)]
    )
    assert rc == 0
    report = json.loads(out_json.read_text(encoding="utf-8"))
    assert report["ok"] is True
    assert report["summary"]["errors"] == 0
    assert report["summary"]["warnings"] == 0
    assert report["summary"]["checks_passed"] == report["summary"]["checks_total"] == 6
    assert len(report["report_sha256"]) == 64

    md = out_md.read_text(encoding="utf-8")
    assert "# RealmGDX Windows Release Readiness Report" in md
    assert "`PASS`" in md


def test_audit_is_bit_deterministic(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    r1 = vrr.run_audit(repo)
    r2 = vrr.run_audit(repo)
    assert r1 == r2
    assert r1["report_sha256"] == r2["report_sha256"]


# ---------------------------------------------------------------------------
# Synthetic negative controls
# ---------------------------------------------------------------------------


def test_negative_missing_chronicle_dll_fails(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    (repo / "game" / "bin" / "chronicle.windows.template_debug.x86_64.dll").unlink()

    rc = vrr.main(["--root", str(repo), "--strict", "--quiet"])
    report = vrr.run_audit(repo)
    assert rc == 1
    assert report["ok"] is False
    assert any(
        f["check"] == "gdextensions" and f["severity"] == "error" and "missing on disk" in f["message"]
        for f in report["findings"]
    )


def test_negative_corrupt_non_pe_dll_fails(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    (repo / "game" / "bin" / "chronicle.windows.template_debug.x86_64.dll").write_bytes(b"NOT_A_DLL")

    report = vrr.run_audit(repo)
    assert report["ok"] is False
    assert any(
        f["check"] == "gdextensions" and f["severity"] == "error" and "PE (MZ)" in f["message"]
        for f in report["findings"]
    )


def test_negative_missing_gdextension_descriptor_fails(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    (repo / "game" / "chronicle.gdextension").unlink()

    report = vrr.run_audit(repo)
    assert report["ok"] is False
    assert any(
        f["check"] == "gdextensions" and "chronicle.gdextension" in f["subject"]
        for f in report["findings"]
    )


def test_negative_missing_main_scene_fails(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    (repo / "game" / "scenes" / "launcher.tscn").unlink()

    rc = vrr.main(["--root", str(repo), "--strict", "--quiet"])
    report = vrr.run_audit(repo)
    assert rc == 1
    assert any(
        f["check"] == "project_godot" and "run/main_scene" in f["message"]
        for f in report["findings"]
    )


def test_negative_hardcoded_windows_user_path_in_export_preset_fails(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    preset = repo / "game" / "export_presets.cfg"
    preset.write_text(
        preset.read_text(encoding="utf-8").replace(
            'export_path="../dist/windows/RealmGDX.exe"',
            'export_path="C:/Users/Someone/Desktop/RealmGDX.exe"',
        ),
        encoding="utf-8",
    )

    rc = vrr.main(["--root", str(repo), "--strict", "--quiet"])
    report = vrr.run_audit(repo)
    assert rc == 1
    assert any(
        f["check"] == "hygiene" and "windows_drive_path" in f["message"]
        for f in report["findings"]
    )


def test_negative_leaked_secret_and_unix_home_path_fail(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    preset = repo / "game" / "export_presets.cfg"
    preset.write_text(
        preset.read_text(encoding="utf-8")
        + 'custom_template/release="/home/dev/templates/win.exe"\n'
        + 'codesign/password="super_secret_pw"\n',
        encoding="utf-8",
    )

    report = vrr.run_audit(repo)
    assert report["ok"] is False
    msgs = [f["message"] for f in report["findings"] if f["check"] == "hygiene"]
    assert any("linux_home_path" in m for m in msgs)
    assert any("nonempty_credential_key" in m for m in msgs)


def test_negative_invalid_preset_arch_and_bad_filters_fail(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    _write(
        repo / "game" / "export_presets.cfg",
        (
            "[preset.0]\n"
            'name="Windows Desktop"\n'
            'platform="Windows Desktop"\n'
            "runnable=true\n"
            'export_filter="all_resources"\n'
            'include_filter=""\n'
            'exclude_filter="*.gd, *.json"\n'
            'export_path="../dist/windows/RealmGDX.exe"\n\n'
            "[preset.0.options]\n"
            'binary_format/architecture="x86_32"\n'
        ),
    )

    report = vrr.run_audit(repo)
    assert report["ok"] is False
    preset_errors = [f["message"] for f in report["findings"] if f["check"] == "export_presets"]
    assert any("x86_64" in m for m in preset_errors)
    assert any("missing required dev/test exclusion" in m for m in preset_errors)
    assert any("strips required runtime asset" in m for m in preset_errors)
    assert any("include_filter" in m for m in preset_errors)


def test_negative_missing_playable_scene_and_broken_script_ref_fail(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    (repo / "game" / "scenes" / "valley" / "living_valley.tscn").unlink()
    (repo / "game" / "scenes" / "inn_stub.gd").unlink()

    report = vrr.run_audit(repo)
    assert report["ok"] is False
    scene_msgs = [f["message"] for f in report["findings"] if f["check"] == "playable_scenes"]
    assert any("valley" in m for m in scene_msgs)
    assert any("missing ext_resource" in m for m in scene_msgs)


def test_negative_invalid_data_json_fails(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    (repo / "data" / "config" / "schema.json").write_text("{not valid json", encoding="utf-8")
    (repo / "data" / "surfacing" / "channels.json").unlink()

    report = vrr.run_audit(repo)
    assert report["ok"] is False
    data_msgs = [f["message"] for f in report["findings"] if f["check"] == "data_roots"]
    assert any("Invalid JSON" in m and "schema.json" in m for m in data_msgs)
    assert any("Missing required data file" in m and "channels.json" in m for m in data_msgs)


def test_negative_missing_root_returns_exit_2(tmp_path: Path) -> None:
    rc = vrr.main(["--root", str(tmp_path / "does_not_exist"), "--strict", "--quiet"])
    assert rc == 2


# ---------------------------------------------------------------------------
# Real-repo strict verification
# ---------------------------------------------------------------------------


def test_real_repo_passes_strict_audit() -> None:
    proc = subprocess.run(
        [
            sys.executable,
            "-B",
            str(TOOLS_DIR / "verify_release_readiness.py"),
            "--root",
            str(REPO_ROOT),
            "--strict",
            "--format",
            "json",
        ],
        capture_output=True,
        text=True,
        check=False,
    )
    assert proc.returncode == 0, f"stderr={proc.stderr}\nstdout={proc.stdout}"
    report = json.loads(proc.stdout)
    assert report["ok"] is True
    assert report["summary"]["errors"] == 0
    assert report["summary"]["checks_passed"] == 6

    checks_by_name = {c["name"]: c for c in report["checks"]}
    # the program's first scene is a page that stands while the launcher is read behind it, and puts it in (PERF, 295e8e7845)
    assert checks_by_name["project_godot"]["details"]["main_scene"] == "res://scenes/first_page.tscn"
    page = (REPO_ROOT / "game" / "scenes" / "first_page.gd").read_text(encoding="utf-8")
    assert 'const LAUNCHER := "res://scenes/launcher.tscn"' in page
    assert checks_by_name["export_presets"]["details"]["architecture"] == "x86_64"
    assert "chronicle.gdextension" in checks_by_name["gdextensions"]["details"]["extensions"]
    assert len(checks_by_name["playable_scenes"]["details"]["scenes"]) == 7
    assert checks_by_name["hygiene"]["details"]["hits"] == 0


def _assert_release_kit_hygiene(path: Path, content: str) -> None:
    """Verify a release kit file has zero hardcoded personal paths or leaked secrets."""
    for lineno, line in enumerate(content.splitlines(), start=1):
        for pat_name, rx in vrr.ABS_PATH_PATTERNS:
            assert not rx.search(line), f"{path.name}:{lineno} matched {pat_name}: {line!r}"
        for pat_name, rx in vrr.SECRET_PATTERNS:
            assert not rx.search(line), f"{path.name}:{lineno} matched {pat_name}: {line!r}"
    assert "C:\\Users\\" not in content
    assert "C:/Users/" not in content


def test_build_windows_release_script_exists_and_clean() -> None:
    ps1 = TOOLS_DIR / "build_windows_release.ps1"
    assert ps1.is_file()
    content = ps1.read_text(encoding="utf-8")
    assert "verify_release_readiness.py" in content
    assert "--export-release" in content
    assert "MANIFEST.sha256" in content
    assert "export_templates" in content
    assert "HOW_TO_PLAY.txt" in content
    assert "PLAY_REALMGDX.bat" in content
    assert r"data\l10n\ui_en.json" in content
    assert r"data\ai\combat_enemies.json" in content
    assert r"data\combat\profiles.json" in content
    assert r"data\combat\voxel_gear_volumes.json" in content
    assert r"data\world\roadside_vignettes.json" in content
    assert "chronicle*.dll" in content
    assert "realm_voxel*.dll" in content
    assert "[switch]$SmokeTest" in content
    assert "test_exported_exe_smoke.ps1" in content

    # One word in the pack and in the data folder: written before the export, taken away after it, and before the manifest.
    page = (TOOLS_DIR.parent.parent / "game" / "scenes" / "first_page.gd").read_text(encoding="utf-8")
    assert 'const STAMP := "data_stamp.txt"' in page
    assert content.index("WriteAllText($packStamp") < content.index("--export-release $PresetName") < content.index("Remove-Item -LiteralPath $packStamp")
    assert content.index('"data_stamp.txt"), $dataStamp') < content.index("Write-Sha256Manifest -StageDir")

    # HOW_TO_PLAY.txt and PLAY_REALMGDX.bat must be staged BEFORE Write-Sha256Manifest
    manifest_pos = content.index("Write-Sha256Manifest -StageDir")
    assert content.index("HOW_TO_PLAY.txt") < manifest_pos
    assert content.index("PLAY_REALMGDX.bat") < manifest_pos
    _assert_release_kit_hygiene(ps1, content)


# The guide names the keys and buttons the game starts with. Each row below is a line of its tables: the actions it is
# about, the cell as it must read (built from the actions' defaults in data/input/actions.json, so a changed default
# or a wrong word in the guide both fail), and the words beside it. `{0}` is the first action's first key, `{0.2}` its
# second. guide_faults() is the check; test_guide_check_catches_planted_faults proves it can fail.
KEY_WORDS = {
    "KEY_SHIFT": "Shift", "KEY_CTRL": "Ctrl", "KEY_ALT": "Alt", "KEY_SPACE": "Space", "KEY_ENTER": "Enter",
    "KEY_TAB": "Tab", "KEY_ESCAPE": "Esc", "KEY_COMMA": ",", "KEY_PERIOD": ".", "KEY_SEMICOLON": ";",
    "KEY_APOSTROPHE": "'", "KEY_BACKSLASH": "\\", "KEY_EQUAL": "=", "KEY_MINUS": "-", "KEY_BRACKETLEFT": "[", "KEY_BRACKETRIGHT": "]",
    "KEY_PAGEUP": "Page Up", "KEY_PAGEDOWN": "Page Down",
    "KEY_UP": "arrow up", "KEY_DOWN": "arrow down", "KEY_LEFT": "arrow left", "KEY_RIGHT": "arrow right",
    "MOUSE_BUTTON_LEFT": "Left mouse", "MOUSE_BUTTON_RIGHT": "Right mouse", "MOUSE_BUTTON_MIDDLE": "Middle mouse",
    "MOUSE_BUTTON_XBUTTON1": "Mouse button 4", "MOUSE_BUTTON_XBUTTON2": "Mouse button 5",
    "MOUSE_BUTTON_WHEEL_UP": "wheel up", "MOUSE_BUTTON_WHEEL_DOWN": "wheel down",
}
PAD_WORDS = {
    "JOY_BUTTON_A": "A", "JOY_BUTTON_B": "B", "JOY_BUTTON_X": "X", "JOY_BUTTON_Y": "Y",
    "JOY_BUTTON_LEFT_SHOULDER": "LB", "JOY_BUTTON_RIGHT_SHOULDER": "RB",
    "JOY_AXIS_TRIGGER_LEFT": "LT", "JOY_AXIS_TRIGGER_RIGHT": "RT",
    "JOY_BUTTON_BACK": "View", "JOY_BUTTON_START": "Menu",
    "JOY_BUTTON_LEFT_STICK": "Left stick press", "JOY_BUTTON_RIGHT_STICK": "Right stick press",
    "JOY_BUTTON_DPAD_UP": "D-pad up", "JOY_BUTTON_DPAD_DOWN": "D-pad down",
    "JOY_BUTTON_DPAD_LEFT": "D-pad left", "JOY_BUTTON_DPAD_RIGHT": "D-pad right",
    "JOY_AXIS_RIGHT_Y_NEG": "Right stick up", "JOY_AXIS_RIGHT_Y_POS": "Right stick down",
    "JOY_AXIS_RIGHT_X_NEG": "Right stick left", "JOY_AXIS_RIGHT_X_POS": "Right stick right",
    "JOY_AXIS_LEFT_Y_NEG": "Left stick up", "JOY_AXIS_LEFT_Y_POS": "Left stick down",
    "JOY_AXIS_LEFT_X_NEG": "Left stick left", "JOY_AXIS_LEFT_X_POS": "Left stick right",
}
WASD = ["move_forward", "move_left", "move_back", "move_right"]
LOOK = ["look_up", "look_down", "look_left", "look_right"]
QUICK = ["weapon_slot_1", "weapon_slot_2", "weapon_slot_3", "weapon_slot_4", "spell_slot_1", "spell_slot_2", "spell_slot_3"]
WAR_BAND = ["warband_follow", "warband_hold", "warband_charge", "warband_fall_back"]
TALK_PICKS = [f"dialogue_choice_{i}" for i in range(1, 10)]

GUIDE_KEY_ROWS = [
    (WASD, "{0} {1} {2} {3}", "Walk"),
    (["sprint"], "{0} (hold)", "Sprint"),
    (["crouch"], "{0} or {0.2} (hold)", "Crouch, sneak"),
    (["jump"], "{0}", "Jump, climb over a ledge"),
    (["sit"], "{0}", "Sit down, stand up"),
    (["toggle_view"], "{0}", "First or third person"),
    (["lock_on"], "{0}", "Lock on to a foe, or let go"),
    (["lock_on_switch_left", "lock_on_switch_right"], "{0} {1}", "Lock on to the next foe to the left or right"),
    (["attack"], "{0}", "Attack: tap for a quick blow, hold for a heavy one"),
    (["heavy_attack"], "{0}", "Heavy attack"),
    (["block"], "{0} (hold)", "Block; block just as a blow lands to parry it"),
    (["dodge"], "{0} or {0.2}", "Dodge"),
    (["shove"], "{0}", "Shove, bash with a shield"),
    (["swap_weapon"], "{0}", "Next weapon"),
    (["toggle_style"], "{0}", "Change fighting style"),
    (["stance_cycle", "stance_guard", "stance_flow", "stance_press"], "{0}", "Next stance; {1}, {2} and {3} pick Guard, Flow or Press"),
    (["yield"], "{0} (hold)", "Yield"),
    (QUICK, "{0} to {6}", "Use what you put there"),
    (["use_quick_item"], "{0}", "Eat, drink or bind a wound"),
    (["cast_bolt"], "{0}", "Cast (staff in hand; a touch up close)"),
    (["spell_slot_1", "spell_slot_2", "spell_slot_3"], "{0} {1} {2}", "Flame, Tide, Storm, once you have a staff"),
    (["spell_radial"], "{0}", "Next spell"),
    (["interact"], "{0}", "Use, talk, open, take"),
    (["steal"], "{0}", "Take what is not yours (in the Sunken Flagon)"),
    (["rest_wait"], "{0}", "Wait and let time pass"),
    (["call_horse"], "{0}", "Whistle for your horse"),
    (["dig_tool"], "{0}", "Take out your spade or pick"), (["build_mode"], "{0}", "Build, with a mallet and a saw in your pack"),
    (WAR_BAND, "{0} {1} {2} {3}", "Shout to your war band, once you lead one: follow, hold, charge, fall back"),
    (["open_journal"], "{0}", "Journal"), (["open_inventory"], "{0}", "Inventory"), (["open_map"], "{0}", "Map"),
    (["open_market"], "{0}", "Market"), (["open_crafting"], "{0}", "Crafting"), (["open_chronicle"], "{0}", "Chronicle"),
    (["open_character"], "{0}", "Character"), (["open_companions"], "{0}", "Companions"),
    (["open_council"], "{0}", "Council"), (["open_crime"], "{0}", "Standing"),
    (["open_chronicle_book"], "{0}", "Chronicle book"), (["open_worldline"], "{0}", "Your Worldline"),
    (["open_ledger"], "{0}", "Realm Ledger"),
    (["menu_tab_prev", "menu_tab_next"], "{0.2} {1.2} or {0} {1}", "Previous or next page while a book is open"),
    (["menu_scroll_up", "menu_scroll_down"], "{0}, {1}", "Scroll a long page"),
    (["map_closer", "map_farther"], "{0} {1}", "On the map: closer, farther"),
    (["map_to_me"], "{0}", "On the map: back to where you stand"),
    (["menu_back"], "{0}", "Close the open book or window"),
    (["open_travel"], "{0}", "The waypost: travel to another place"),
    (["toggle_help"], "{0}", "The first keys; again: every key; again: away"),
    (["quick_save"], "{0}", "Quick save"), (["quick_load"], "{0}", "Load your quick save"),
    (["debug_freecam_toggle", "menu_back"], "{0}", "Photo mode; {1} to leave it"),
    (["pause"], "{0}", "Pause: Resume, Journal & Map, Settings,"),
    (TALK_PICKS, "{0} to {8}", "Choose what to say"),
    (["dialogue_prev", "dialogue_next", "dialogue_confirm"], "{0.2} {1.2} or arrows", "Move through the choices; {2} or {2.2} to choose"),
    (["dialogue_close"], "{0} or {0.2}", "Say farewell"),
]
# Defaults a row words loosely ("Arrow keys", "Mouse wheel"): the exact tokens those words stand for.
GUIDE_GROUP_KEYS = {
    "Arrow keys Look with the keyboard": {"look_up": "KEY_UP", "look_down": "KEY_DOWN", "look_left": "KEY_LEFT", "look_right": "KEY_RIGHT"},
    "Mouse wheel Camera closer or further": {"camera_zoom_in": "MOUSE_BUTTON_WHEEL_UP", "camera_zoom_out": "MOUSE_BUTTON_WHEEL_DOWN"},
    "W S or arrows": {"dialogue_prev": "KEY_UP", "dialogue_next": "KEY_DOWN"},
}
GUIDE_PAD_ROWS = [
    (["sprint"], "{0}", "Sprint (hold)"), (["lock_on"], "{0}", "Lock on to a foe, or let go"),
    (["jump"], "{0}", "Jump, climb over a ledge"), (["dodge"], "{0}", "Dodge"),
    (["interact"], "{0}", "Use, talk, open, take"), (["stance_cycle"], "{0}", "Next stance"),
    (["attack"], "{0}", "Attack: tap for a quick blow, hold for a heavy one"), (["block"], "{0}", "Block (hold)"),
    (["use_quick_item"], "{0}", "Eat, drink or bind a wound from the quick bar"), (["crouch"], "{0}", "Crouch (hold)"),
    (["swap_weapon"], "{0}", "Next weapon"), (["spell_radial"], "{0}", "Next spell"), (["pause"], "{0}", "Pause"),
    (["cast_bolt"], "{0} (tap)", "Cast"), (["shove"], "{0} (tap)", "Shove"),
    (["open_inventory"], "{0} (tap)", "Inventory, and from there every other page"),
    (["toggle_style"], "{0}", "Change fighting style"), (["stance_guard"], "{0}", "Guard stance"),
    (["stance_flow"], "{0}", "Flow stance"), (["stance_press"], "{0}", "Press stance"),
    (["yield"], "{0}", "Yield (keep holding)"),
    (["lock_on_switch_left"], "{0}", "Lock on to the next foe to the left"),
    (["lock_on_switch_right"], "{0}", "Lock on to the next foe to the right"),
    (["quick_load"], "{0}", "Load your quick save"), (["heavy_attack"], "{0}", "Heavy attack"),
    (["call_horse"], "{0}", "Whistle for your horse"), (["sit"], "{0}", "Sit down, stand up"),
    (["dig_tool"], "{0}", "Take out your spade or pick"), (["build_mode"], "{0}", "Build"),
    (["steal"], "{0}", "Take what is not yours (in the Sunken Flagon)"),
    (["warband_follow"], "{0}", "War band: follow"), (["warband_hold"], "{0}", "War band: hold"),
    (["warband_charge"], "{0}", "War band: charge"), (["warband_fall_back"], "{0}", "War band: fall back"),
    (["rest_wait"], "{0}", "Wait and let time pass"), (["toggle_view"], "{0}", "First or third person"),
    (["debug_freecam_toggle"], "{0}", "Photo mode"),
    (["open_map"], "{0}", "Map"), (["open_journal"], "{0}", "Journal"), (["open_character"], "{0}", "Character"),
    (["open_companions"], "{0}", "Companions"), (["open_chronicle"], "{0}", "Chronicle"),
    (["toggle_help"], "{0}", "Reminder of the controls"), (["open_chronicle_book"], "{0}", "Chronicle book"),
    (["open_worldline"], "{0}", "Your Worldline"), (["open_market"], "{0}", "Market"),
    (["open_crafting"], "{0}", "Crafting"), (["open_council"], "{0}", "Council"), (["open_crime"], "{0}", "Standing"),
    (["open_travel"], "{0}", "The waypost"), (["open_ledger"], "{0}", "Realm Ledger"), (["quick_save"], "{0}", "Quick save"),
]
GUIDE_GROUP_PADS = {
    "Left stick Walk": {"move_forward": "JOY_AXIS_LEFT_Y_NEG", "move_back": "JOY_AXIS_LEFT_Y_POS", "move_left": "JOY_AXIS_LEFT_X_NEG", "move_right": "JOY_AXIS_LEFT_X_POS"},
    "Right stick Look": {"look_up": "JOY_AXIS_RIGHT_Y_NEG", "look_down": "JOY_AXIS_RIGHT_Y_POS", "look_left": "JOY_AXIS_RIGHT_X_NEG", "look_right": "JOY_AXIS_RIGHT_X_POS"},
    "LB + A, X or Y Fifth, sixth and seventh place on the quick bar": {
        "spell_slot_1": "JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_A", "spell_slot_2": "JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X", "spell_slot_3": "JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_Y"},
    "RB + Right stick up or down Camera closer or further": {
        "camera_zoom_in": "JOY_BUTTON_RIGHT_SHOULDER+JOY_AXIS_RIGHT_Y_NEG", "camera_zoom_out": "JOY_BUTTON_RIGHT_SHOULDER+JOY_AXIS_RIGHT_Y_POS"},
    "The d-pad moves, A chooses, B goes back. LB and RB turn the pages, and the right stick scrolls a long one.": {
        "menu_up": "JOY_BUTTON_DPAD_UP", "menu_down": "JOY_BUTTON_DPAD_DOWN", "menu_left": "JOY_BUTTON_DPAD_LEFT",
        "menu_right": "JOY_BUTTON_DPAD_RIGHT", "menu_confirm": "JOY_BUTTON_A", "menu_back": "JOY_BUTTON_B",
        "menu_tab_prev": "JOY_BUTTON_LEFT_SHOULDER", "menu_tab_next": "JOY_BUTTON_RIGHT_SHOULDER",
        "menu_scroll_up": "JOY_AXIS_RIGHT_Y_NEG", "menu_scroll_down": "JOY_AXIS_RIGHT_Y_POS",
        "dialogue_prev": "JOY_BUTTON_DPAD_UP", "dialogue_next": "JOY_BUTTON_DPAD_DOWN",
        "dialogue_confirm": "JOY_BUTTON_A", "dialogue_close": "JOY_BUTTON_B"},
    "RT and LT bring it closer and farther, Left stick press goes back to you": {
        "map_closer": "JOY_AXIS_TRIGGER_RIGHT", "map_farther": "JOY_AXIS_TRIGGER_LEFT", "map_to_me": "JOY_BUTTON_LEFT_STICK"},
}
# Player actions the guide leaves out, each with its reason. Anything else missing from the tables is a fault.
GUIDE_LEFT_OUT = {
    "companion_order": "no scene answers this action; the valley's companion cards give the orders",
    "map_select_site": "a click on the map, which the mouse does anyway",
    "menu_up": "arrow keys in menus go without saying", "menu_down": "the same", "menu_left": "the same", "menu_right": "the same",
    "menu_confirm": "named as fixed keys in section 6", "menu_secondary": "each page names it", "menu_tertiary": "each page names it",
}
GUIDE_PAD_LEFT_OUT = {a: "optional paddles; D-pad left walks the weapons" for a in QUICK[:4]}
# Keys named in the story sections (1 to 3), and the action each must be the default of.
GUIDE_PROSE_KEYS = {
    "E": "interact", "J": "open_journal", "M": "open_map", "N": "rest_wait", "L": "open_chronicle", "F11": "open_chronicle_book",
    "F8": "open_worldline", "I": "open_inventory", ";": "open_market", "'": "open_crafting", "K": "open_character",
    "P": "open_companions", "O": "open_council", "U": "open_crime", "F7": "open_travel", "F1": "toggle_help", "G": "cast_bolt",
}


def _key_word(token):
    return KEY_WORDS.get(token, token.removeprefix("KEY_"))


def _pad_word(token):
    return " + ".join(PAD_WORDS.get(part, part) for part in token.split("+"))


def _filled(template, names):
    return re.sub(r"\{(\d+)(?:\.(\d))?\}", lambda m: names[int(m[1])][int(m[2] or 1) - 1] if len(names[int(m[1])]) >= int(m[2] or 1) else "<none>", template)


def _section(guide, number):
    """The words of section `number`, runs of spaces and line ends made one space (tables become "cell words")."""
    found = re.search(rf"\n{number}\. [^\n]+\n-+\n(.*?)(?=\n-{{70,}}\n\d\. |\Z)", guide, re.S)
    return " " + " ".join(found[1].split()) + " " if found else ""


def guide_faults(guide, actions):
    """Every way the guide's keys and buttons differ from the defaults in actions.json; [] when it tells the truth."""
    faults = []
    acts = {a["id"]: a for a in actions}
    keys = {i: [_key_word(k) for k in a.get("default_keys") or []] for i, a in acts.items()}
    pads = {i: [_pad_word(a["gamepad"])] if a.get("gamepad") else [] for i, a in acts.items()}
    said = {"keys": set(GUIDE_LEFT_OUT), "pad": set(GUIDE_LEFT_OUT) | set(GUIDE_PAD_LEFT_OUT)}
    for kind, section, rows, groups, names in (
        ("keys", _section(guide, 4), GUIDE_KEY_ROWS, GUIDE_GROUP_KEYS, keys),
        ("pad", _section(guide, 5), GUIDE_PAD_ROWS, GUIDE_GROUP_PADS, pads),
    ):
        if not section:
            faults.append(f"the guide has no {kind} section")
        for ids, cell, words in rows:
            missing = [i for i in ids if i not in acts]
            if missing:
                faults.append(f"unknown action {missing}")
                continue
            want = " ".join(f"{_filled(cell, [names[i] for i in ids])} {_filled(words, [names[i] for i in ids])}".split())
            if f" {want}" not in section:
                faults.append(f"{kind} {'/'.join(ids)}: the guide does not say '{want}'")
            said[kind].update(ids)
        for words, tokens in groups.items():
            if words not in section:
                faults.append(f"{kind}: the guide does not say '{words}'")
            for action_id, token in tokens.items():
                have = acts[action_id].get("default_keys") if kind == "keys" else [acts[action_id].get("gamepad")]
                if token not in have:
                    faults.append(f"{kind} {action_id}: '{words}' means {token}, actions.json has {have}")
                said[kind].add(action_id)
        for action_id, act in acts.items():
            if act["group"] != "debug" and action_id not in said[kind] and (kind == "keys" or act.get("gamepad")):
                faults.append(f"{kind} {action_id}: not in the guide")
    prose = "".join(_section(guide, n) for n in (1, 2, 3))
    named = set(re.findall(r"\((?:hold )?([A-Z]|F\d+|[;'])\)", prose)) | set(re.findall(r"\b[Pp]ress ([A-Z]|F\d+)\b", prose))
    named |= set(re.findall(r"\b([A-Z]|F\d+) (?:casts|opens|rents)\b", prose)) - {"A"}
    for key in sorted(named):
        action_id = GUIDE_PROSE_KEYS.get(key)
        if action_id is None:
            faults.append(f"prose names the key {key}, which stands for no action here")
        elif key not in keys[action_id]:
            faults.append(f"prose names {key} for {action_id}, actions.json has {keys[action_id]}")
    return faults


# Things the guide must not promise: surfaces hidden from the release (docs/RELEASE_BUILD.md section 0),
# developer tools, and stale numbers from the 2026-12-13 guide.
GUIDE_FORBIDDEN = (
    "18 Grounded Landmarks",
    "Interactive RPG Stations",
    "Roadside Encounters",
    "Wilderness Exploration Sites",
    "Developer Console",
    "DevConsole",
    "Perf Telemetry",
    "PSEUDO",
    "pillar <id>",
    "GOLD_60FPS",
    "79 remappable",
    "35 live preferences",
    "Quick Deeds",
)


def _bakes_checked_before_export(ps1: str) -> bool:
    """The check of the baked creatures runs after the import and before the export, and its red stops the build."""
    parts = ps1.split("check_bakes.gd\"\n", 1)
    return (
        len(parts) == 2
        and "--import --path" in parts[0]
        and "--export-release $PresetName" in parts[1]
        and parts[1].startswith("if ($LASTEXITCODE -ne 0) {\n    throw ")
    )


def test_no_package_with_stale_creature_bakes() -> None:
    ps1 = (TOOLS_DIR / "build_windows_release.ps1").read_text(encoding="utf-8").replace("\r\n", "\n")
    assert _bakes_checked_before_export(ps1)
    assert (REPO_ROOT / "game" / "tools" / "creatures" / "check_bakes.gd").is_file()
    # planted: without the call, and with its answer unread
    assert not _bakes_checked_before_export(ps1.replace("check_bakes.gd", "nothing.gd"))
    assert not _bakes_checked_before_export(ps1.replace("check_bakes.gd\"\nif ($LASTEXITCODE -ne 0)", "check_bakes.gd\"\nif ($false)"))


def test_how_to_play_guide_exists_complete_and_clean() -> None:
    guide = TOOLS_DIR / "HOW_TO_PLAY.txt"
    assert guide.is_file()
    content = guide.read_text(encoding="utf-8")
    assert len(content.strip()) > 1000

    # Launch methods & CLI overrides
    for token in (
        "RealmGDX.exe",
        "PLAY_REALMGDX.bat",
        "--scene valley",
        "--scene hamlet",
        "--scene inn",
        "--scene dungeon",
        "--continue",
        "--check-boot",
    ):
        assert token in content, f"HOW_TO_PLAY.txt missing launch token: {token}"

    # The journey flow and the places a player reaches
    for token in (
        "Continue",
        "New Journey",
        "Load Journey",
        "Settings",
        "Begin Journey",
        "LIVING VALLEY",
        "Halungard Hamlet",
        "Sunken Flagon",
        "Sunken Vault",
        "HOLLOWBONE BARROW",
        "Co-op",
        "Save Journey",
        "Return to Title",
    ):
        assert token in content, f"HOW_TO_PLAY.txt missing journey/place token: {token}"

    # Saves
    for token in ("%APPDATA%\\Godot\\app_userdata\\Realm\\saves\\", ".rlmsav", "F5", "F9", "Esc"):
        assert token in content, f"HOW_TO_PLAY.txt missing save token: {token}"

    for bad in GUIDE_FORBIDDEN:
        assert bad not in content, f"HOW_TO_PLAY.txt promises something the release does not have: {bad}"

    # Talking to the valley's and the hamlet's people (WS3, merged in e4388e9; talk-face: they stop and turn to you):
    # E to talk, topics, ties, rumours with their source, quest givers, the dialogue keys, and the deeds' next day.
    for token in (
        "The people themselves",
        "press E",
        "turn to you",
        "go back about their day",
        "Halungard Hamlet will talk with you",
        "rumours",
        "who told them",
        "I'll take it on.",
        "number (1 to 9)",
        "the d-pad moves and A chooses",
        "into what people say to you the next day",
        "hear it from their own lips",
    ):
        assert token in content, f"HOW_TO_PLAY.txt missing villager-talk token: {token}"

    _assert_release_kit_hygiene(guide, content)


def _guide_and_actions():
    guide = (TOOLS_DIR / "HOW_TO_PLAY.txt").read_text(encoding="utf-8")
    return guide, json.loads((REPO_ROOT / "data" / "input" / "actions.json").read_text(encoding="utf-8"))["actions"]


def test_how_to_play_keys_match_default_bindings() -> None:
    """Every key and pad button the guide names is the default in data/input/actions.json, and none is left out."""
    guide, actions = _guide_and_actions()
    assert guide_faults(guide, actions) == []


def test_guide_check_catches_planted_faults() -> None:
    guide, actions = _guide_and_actions()

    def plant(old: str, new: str) -> str:
        assert guide.count(old) >= 1, old
        return "\n".join(guide_faults(guide.replace(old, new, 1), actions))

    assert "jump" in plant("    Space               Jump", "    Enter               Jump")
    assert "crouch" in plant("C or Ctrl (hold)", "C (hold)        ")          # a second key left out
    assert "call_horse" in plant("RB + A  ", "LB + A  ")                      # the wrong held button
    assert "key Z" in plant("Press F7 to open", "Press Z to open")               # a key in a sentence that is no key
    moved = json.loads(json.dumps(actions))
    for act in moved:
        if act["id"] == "interact":
            act["default_keys"] = ["KEY_F"]
        if act["id"] == "open_map":
            act["gamepad"] = "JOY_BUTTON_BACK+JOY_BUTTON_A"
    found = "\n".join(guide_faults(guide, moved))
    assert "keys interact" in found and "prose names E" in found and "pad open_map" in found
    extra = actions + [{"id": "new_deed", "group": "world", "default_keys": ["KEY_F10"], "gamepad": None}]
    assert guide_faults(guide, extra) == ["keys new_deed: not in the guide"]


def test_how_to_play_settings_match_the_game() -> None:
    """What the guide says of Settings: ranges, preset names, the actions that can be held or toggled, the fixed keys."""
    guide, actions = _guide_and_actions()
    words = _section(guide, 6)
    prefs = {p["key"]: p for p in json.loads((REPO_ROOT / "data" / "config" / "client_prefs.json").read_text(encoding="utf-8"))["prefs"]}
    for key, line in (("accessibility.text_size", "Text Size (under Accessibility): from {}% to {}%."),
                      ("display.ui_scale", "Interface Scale (under Display & Graphics): from {}% to {}%.")):
        lo, hi = (round(v * 100) for v in prefs[key]["range"])
        assert line.format(lo, hi) in words, key
    for preset in sorted((REPO_ROOT / "data" / "input" / "presets").glob("*.json")):
        assert f'"{json.loads(preset.read_text(encoding="utf-8"))["label"]}"' in words, preset.name
    toggles = {a["id"] for a in actions if a.get("allow_toggle") and a.get("mode") == "hold"}
    assert toggles == {"sprint", "crouch", "attack", "block", "yield", "spell_radial"}   # the wheel only steps: not named
    assert "Sprint, crouch, the held attack, block and yield" in words
    fixed = {a["id"] for a in actions if a.get("remappable") is False and a["group"] != "debug"}
    assert fixed == {"pause", "menu_confirm", "menu_back", "dialogue_close", "map_select_site", *TALK_PICKS}
    page = (REPO_ROOT / "game" / "ui" / "settings_controls_page.gd").read_text(encoding="utf-8")
    table = json.loads((REPO_ROOT / "game" / "ui" / "strings" / "en_ui.json").read_text(encoding="utf-8"))["strings"]
    shown = {table.get(k) for k in re.findall(r'"(settings\.[a-z0-9_.]+)"', page)}   # the page's words stand in the table
    for button in ("Add", "Clear", "Default", "Reset All"):
        assert f'"{button}"' in words and button in shown, button
    for answer in ("Swap", "Replace", "Cancel"):
        assert answer in words and f'"{answer}"' in page, answer


def test_play_realmgdx_batch_launcher_exists_and_clean() -> None:
    bat = TOOLS_DIR / "PLAY_REALMGDX.bat"
    assert bat.is_file()
    content = bat.read_text(encoding="utf-8")
    assert "@echo off" in content
    assert "%~dp0RealmGDX.exe" in content
    assert 'start ""' in content
    assert "%*" in content
    assert "--scene" in content
    assert "--continue" in content
    _assert_release_kit_hygiene(bat, content)


def test_exported_exe_smoke_script_exists_and_clean() -> None:
    smoke = TOOLS_DIR / "test_exported_exe_smoke.ps1"
    assert smoke.is_file()
    content = smoke.read_text(encoding="utf-8")
    for token in (
        "[string]$StageDir",
        "RealmGDX.exe",
        "RealmGDX.pck",
        "chronicle*.dll",
        "realm_voxel*.dll",
        "HOW_TO_PLAY.txt",
        "PLAY_REALMGDX.bat",
        "MANIFEST.sha256",
        "--check-boot",
        "REALM_LAUNCHER_BOOT_CHECK",
        "input=([1-9]\\d*)/\\1",
        "client_prefs.json",
        "prefs=$prefsWant",
        "--leave-after",
        "REALM_SCENE_STANDS",
        "valley",
        "inn",
        "hamlet",
        "dungeon",
        "EXPORTED_EXE_SMOKE_RESULT",
    ):
        assert token in content, f"test_exported_exe_smoke.ps1 missing expected check token: {token}"
    _assert_release_kit_hygiene(smoke, content)


def test_exported_exe_smoke_flow_probe_option() -> None:
    """-FlowProbe walks title -> New Journey -> valley -> save -> Continue in the exported game and gates on its log."""
    smoke = (TOOLS_DIR / "test_exported_exe_smoke.ps1").read_text(encoding="utf-8")
    for token in (
        "[switch]$FlowProbe",
        "[switch]$FlowProbeWindowed",
        "[int]$FlowProbeMaxErrors = 0",
        "--flow-probe",
        "REALM_FLOW_PROBE_RESULT PASS",
        "Measure-FlowProbeLog",
        '"flow_probe"',
        "SCRIPT ERROR",
        "RawLines",
    ):
        assert token in smoke, f"test_exported_exe_smoke.ps1 missing flow-probe token: {token}"
    # The seven existing checks keep their names.
    for check in ("staged_files", "manifest_sha256", "exe_check_boot", "scene_$sceneId"):
        assert check in smoke
    build = (TOOLS_DIR / "build_windows_release.ps1").read_text(encoding="utf-8")
    assert "[switch]$FlowProbe" in build
    assert "-FlowProbe" in build

    probe = REPO_ROOT / "game" / "scenes" / "release_flow_probe.gd"
    assert probe.is_file()
    probe_src = probe.read_text(encoding="utf-8")
    assert 'const ARG_ENABLE := "--flow-probe"' in probe_src
    assert "REALM_FLOW_PROBE_RESULT" in probe_src
    # Shipped (scenes/ is not excluded by the export filter) and inert unless the user argument is given.
    launcher = (REPO_ROOT / "game" / "scenes" / "launcher.gd").read_text(encoding="utf-8")
    assert 'preload("res://scenes/release_flow_probe.gd")' in launcher
    assert "attach_if_requested(self, OS.get_cmdline_user_args())" in launcher
    presets = (REPO_ROOT / "game" / "export_presets.cfg").read_text(encoding="utf-8")
    assert "scenes/*" not in presets.split("exclude_filter=", 1)[1].splitlines()[0].replace("scenes/test/*", "")
    _assert_release_kit_hygiene(probe, probe_src)


def test_negative_missing_ai_table_or_combat_profile_fails_strict(tmp_path: Path) -> None:
    repo = _make_valid_repo(tmp_path)
    (repo / "data" / "ai" / "combat_enemies.json").unlink()
    (repo / "data" / "combat" / "profiles.json").write_text("{not valid json", encoding="utf-8")

    rc = vrr.main(["--root", str(repo), "--strict", "--quiet"])
    report = vrr.run_audit(repo)
    assert rc == 1
    assert report["ok"] is False
    msgs = [f["message"] for f in report["findings"] if f["check"] == "data_roots" and f["severity"] == "error"]
    assert any("combat_enemies.json" in m for m in msgs)
    assert any("profiles.json" in m for m in msgs)

