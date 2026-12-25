"""The second worked example (examples/shore_traders): a pack without code that changes the second theme's camp. It lints
clean under its theme, brings each of the kinds docs/MODDING.md section 10 lists, holds no script, and faults are caught."""
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
KIT = os.path.join(TOOL, "examples", "shore_traders")
LINT = os.path.join(TOOL, "mod_lint.py")


def theme():
    with open(os.path.join(KIT, "pack.json"), encoding="utf-8") as f:
        return json.load(f)["themes"][0]


def run(pack):
    p = subprocess.run([sys.executable, "-I", "-B", LINT, str(pack), "--theme", theme(), "--strict"], capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


def test_lints_clean_under_its_theme_and_adds_its_rows():
    code, text = run(KIT)
    assert code == 0, text
    assert "0 errors, 0 warnings" in text
    for rid in ("shell_shelter", "suri_shore", "shell_string", "shells_for_blades", "amber"):
        assert rid in text, (rid, text)


def test_holds_no_code():
    kinds = {os.path.splitext(f)[1] for _d, _s, files in os.walk(KIT) for f in files}
    assert kinds == {".json"}, kinds


def test_planted_script_in_the_pack_is_refused(tmp_path):
    dst = tmp_path / "shore_traders"
    shutil.copytree(KIT, dst)
    (dst / "data" / "run.gd").write_text("extends Node\n", encoding="utf-8")
    code, text = run(dst)
    assert code != 0 and "run.gd" in text, text


def test_planted_row_without_id_is_refused(tmp_path):
    dst = tmp_path / "shore_traders"
    shutil.copytree(KIT, dst)
    p = dst / "data" / "themes" / theme() / "quests" / "work.json"
    doc = json.loads(p.read_text(encoding="utf-8"))
    del doc["works"][0]["id"]
    p.write_text(json.dumps(doc), encoding="utf-8")
    code, text = run(dst)
    assert code != 0, text
