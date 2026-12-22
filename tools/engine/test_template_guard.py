"""The release build takes the template tools/engine/template.json names, or none. A pretend Godot stands in for the engine: its
"export" copies the release template it finds, so what lands in the package shows which one was used."""
import hashlib
import json
import os
import shutil
import subprocess

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(os.path.dirname(HERE), "release_pkg", "build_windows_release.ps1")
PS = shutil.which("powershell")

FAKE = r"""@echo off
if "%~1"=="--version" (echo 4.8.beta5.official.a661dfdbc& exit /b 0)
if "%~4"=="--export-release" copy /b "%APPDATA%\Godot\export_templates\4.8.beta5\windows_release_x86_64.exe" "%~6" >nul
exit /b 0
"""


@pytest.fixture
def repo(tmp_path):
    for d in ("game/bin", "data", "tools/engine", "tools/release_pkg", "appdata/Godot/export_templates/4.8.beta5"):
        (tmp_path / d).mkdir(parents=True)
    (tmp_path / "game/project.godot").write_text("config_version=5\n")
    (tmp_path / "game/export_presets.cfg").write_text("")
    (tmp_path / "appdata/Godot/export_templates/4.8.beta5/windows_release_x86_64.exe").write_bytes(b"official")
    (tmp_path / "godot.cmd").write_text(FAKE)
    (tmp_path / "patched.exe").write_bytes(b"patched")
    return tmp_path


def build(repo, plan, *args):
    (repo / "tools/engine/template.json").write_text(json.dumps(plan))
    env = dict(os.environ, APPDATA=str(repo / "appdata"))
    env.pop("REALM_RELEASE_TEMPLATE", None)
    r = subprocess.run([PS, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", SCRIPT, "-RepoRoot", str(repo), "-GodotExe", str(repo / "godot.cmd"),
                        "-OutDir", str(repo / "out"), "-SkipVerify", *args], capture_output=True, text=True, env=env)
    exe = repo / "out/RealmGDX.exe"
    return r, exe.read_bytes() if exe.exists() else None


SHA = hashlib.sha256(b"patched").hexdigest()
windows = pytest.mark.skipif(PS is None, reason="needs Windows PowerShell")


@windows
def test_official_when_the_plan_says_so(repo):
    _, exe = build(repo, {"release_template": "official", "patched_sha256": ""})
    assert exe == b"official"


@windows
def test_patched_with_the_right_hash(repo):
    _, exe = build(repo, {"release_template": "patched", "patched_sha256": SHA}, "-ReleaseTemplate", str(repo / "patched.exe"))
    assert exe == b"patched"


@windows
@pytest.mark.parametrize("args, sha, says", [
    ([], SHA, "it is not at"),
    (["-ReleaseTemplate", "nowhere.exe"], SHA, "it is not at"),
    (["-ReleaseTemplate", "OFFICIAL"], SHA, "is not the one this game ships with"),
    (["-ReleaseTemplate", "PATCHED"], "", "is not the one this game ships with"),
])
def test_refuses_and_leaves_no_package(repo, args, sha, says):
    where = {"OFFICIAL": str(repo / "appdata/Godot/export_templates/4.8.beta5/windows_release_x86_64.exe"), "PATCHED": str(repo / "patched.exe")}
    r, exe = build(repo, {"release_template": "patched", "patched_sha256": sha}, *[where.get(a, a) for a in args])
    assert r.returncode != 0 and exe is None
    assert says in " ".join((r.stdout + r.stderr).split())


@windows
def test_an_unknown_word_in_the_plan_is_refused(repo):
    r, exe = build(repo, {"release_template": "whatever", "patched_sha256": ""})
    assert r.returncode != 0 and exe is None


def test_the_credits_say_which_engine_it_is():
    """Whoever switches the plan to the patched engine says so in the credits (tools/engine/README.md has the line), and back."""
    root = os.path.dirname(os.path.dirname(HERE))
    with open(os.path.join(HERE, "template.json"), encoding="utf-8") as fh:
        plan = json.load(fh)
    with open(os.path.join(root, "CREDITS.md"), encoding="utf-8") as fh:
        said = "with one small patch of ours" in fh.read()
    assert said == (plan["release_template"] == "patched")
    if plan["release_template"] == "patched":
        assert len(plan["patched_sha256"]) == 64
