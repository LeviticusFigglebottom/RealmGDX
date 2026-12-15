"""Unit and integration tests for RealmGDX Windows release packaging verifier."""
from __future__ import annotations

import json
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
    assert checks_by_name["project_godot"]["details"]["main_scene"] == "res://scenes/launcher.tscn"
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
    assert "C:\\Users\\Aaron" not in content
    assert "C:/Users/Aaron" not in content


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

    # HOW_TO_PLAY.txt and PLAY_REALMGDX.bat must be staged BEFORE Write-Sha256Manifest
    manifest_pos = content.index("Write-Sha256Manifest -StageDir")
    assert content.index("HOW_TO_PLAY.txt") < manifest_pos
    assert content.index("PLAY_REALMGDX.bat") < manifest_pos
    _assert_release_kit_hygiene(ps1, content)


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

    # All 4 playable realms + Main Menu features
    for token in (
        "LIVING VALLEY",
        "BELORGARD HAMLET",
        "SUNKEN FLAGON",
        "SUNKEN VAULT",
        "Watch History First",
        "World Codex",
        "Co-op Lobby",
        "Settings",
    ):
        assert token in content, f"HOW_TO_PLAY.txt missing realm/menu section: {token}"

    # Controls & DevConsole showcase commands
    for token in (
        "Waystones",
        "10-Screen Realm Hub",
        "4-Season Lunar Almanac",
        "Chronicle Book",
        "Photo Mode",
        "F6",
        "F9",
        "Esc",
        "pillars",
        "pillar <id>",
        "codex status",
        "calendar status",
        "audio_audit verify",
        "config_audit",
        "heraldry",
        "festivals",
        "%APPDATA%\\Godot\\app_userdata\\Realm\\saves\\",
        ".rlmsav",
    ):
        assert token in content, f"HOW_TO_PLAY.txt missing control/command/save token: {token}"

    _assert_release_kit_hygiene(guide, content)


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
        "input=122/122",
        "prefs=40",
        "--quit-after",
        "valley",
        "inn",
        "hamlet",
        "dungeon",
        "EXPORTED_EXE_SMOKE_RESULT",
    ):
        assert token in content, f"test_exported_exe_smoke.ps1 missing expected check token: {token}"
    _assert_release_kit_hygiene(smoke, content)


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

