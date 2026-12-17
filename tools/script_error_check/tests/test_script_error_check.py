"""Tests for tools/script_error_check/script_error_check.py (the CI runners' script-error rule).

The log lines are copied from real Godot 4.8-beta5 headless output. No conftest.py on purpose: other tools'
conftest files clash in one pytest run.
"""
import os
import subprocess
import sys

TOOL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if TOOL not in sys.path:
    sys.path.insert(0, TOOL)

import script_error_check as sec  # noqa: E402

SCRIPT = os.path.join(TOOL, "script_error_check.py")
REPO = os.path.dirname(os.path.dirname(TOOL))

PARSE_LOG = (
    "Godot Engine v4.8.beta5.official - https://godotengine.org\n"
    "SCRIPT ERROR: Parse Error: Expected parameter name.\n"
    "          at: GDScript::reload (res://tests/broken.gd:3)\n"
    "ERROR: Failed to load script \"res://tests/broken.gd\" with error \"Parse error\".\n"
    "   at: load (modules/gdscript/gdscript.cpp:3041)\n"
    "SUITE: 3 checks, 0 failed\n"
)
EXIT_LOG = (
    "VALLEY_LOAD_STRESS ALL_PASS passed=6 failed=0\n"
    "SCRIPT ERROR: Static variable does not exist anymore. Since the order in which static variables are destructed"
    " is arbitrary, avoid accessing them in destructors.\n"
    "          at: LoadTrace.wait_group (res://core/load_trace.gd:28)\n"
    "ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE\n"
)
CLEAN_LOG = (
    "Godot Engine v4.8.beta5.official - https://godotengine.org\n"
    "ERROR: some engine error that is not a script error\n"
    "SUITE: 12 checks, 0 failed\n"
)


def run(tmp_path, log_text, suite="test_x", allow=None):
    log = tmp_path / "suite.log"
    log.write_text(log_text, encoding="utf-8")
    al = tmp_path / "allow.txt"
    al.write_text(allow or "", encoding="utf-8")
    return subprocess.run([sys.executable, "-I", "-B", SCRIPT, "--suite", suite, "--log", str(log),
                           "--allowlist", str(al)], capture_output=True, text=True)


def test_parse_error_fires(tmp_path):
    r = run(tmp_path, PARSE_LOG)
    assert r.returncode == 1
    out = r.stdout.splitlines()
    assert len(out) == 2
    assert out[0].startswith("SCRIPT ERROR: Parse Error: Expected parameter name.")
    assert "at: GDScript::reload (res://tests/broken.gd:3)" in out[0]
    assert out[1].startswith("ERROR: Failed to load script")


def test_each_pattern_fires():
    for line in ("SCRIPT ERROR: Invalid call. Nonexistent function 'x' in base 'Nil'.",
                 "SCRIPT ERROR: Parse Error: Identifier \"Foo\" not declared in the current scope.",
                 "ERROR: Failed to load script \"res://a.gd\" with error \"Parse error\".",
                 "ERROR: Compile Error: Failed to compile depended scripts."):
        assert sec.find_errors([line + "\n"]) == [line], line


def test_clean_log_passes(tmp_path):
    r = run(tmp_path, CLEAN_LOG)
    assert r.returncode == 0 and r.stdout == ""


def test_lowercase_is_not_a_script_error():
    assert sec.find_errors(["the suite printed 'no script error here'\n", "parse error count: 0\n"]) == []


def test_missing_log_is_not_an_error(tmp_path):
    al = tmp_path / "a.txt"
    al.write_text("")
    r = subprocess.run([sys.executable, "-I", "-B", SCRIPT, "--suite", "s", "--log", str(tmp_path / "none.log"),
                        "--allowlist", str(al)], capture_output=True, text=True)
    assert r.returncode == 0


def test_allow_row_matches_suite_and_message_and_place(tmp_path):
    row = "test_valley_load_stress\tStatic variable does not exist anymore.*LoadTrace\\.wait_group\tF11 exit race\n"
    assert run(tmp_path, EXIT_LOG, "test_valley_load_stress", row).returncode == 0
    # Same error, another suite: not allowed.
    assert run(tmp_path, EXIT_LOG, "test_other", row).returncode == 1
    # Same suite, another error: not allowed.
    r = run(tmp_path, EXIT_LOG + PARSE_LOG, "test_valley_load_stress", row)
    assert r.returncode == 1 and "Parse Error" in r.stdout and "Static variable" not in r.stdout
    # The location is part of the record: a row pinned to another place does not match.
    other_place = "test_valley_load_stress\tStatic variable.*OtherThing\\.go\treason\n"
    assert run(tmp_path, EXIT_LOG, "test_valley_load_stress", other_place).returncode == 1


def test_allowlist_rows_need_three_fields(tmp_path):
    for bad in ("suite\tregex\n", "suite\tregex\t\n", "suite\t\treason\n", "*\t.*\tall of them\n",
                "suite\t(unclosed\treason\n"):
        al = tmp_path / "a.txt"
        al.write_text("# comment\n\n" + bad, encoding="utf-8")
        r = subprocess.run([sys.executable, "-I", "-B", SCRIPT, "--validate", "--allowlist", str(al)],
                           capture_output=True, text=True)
        assert r.returncode == 2, bad


def test_repo_allowlist_is_valid_and_every_row_names_a_runner_suite():
    path = os.path.join(REPO, "tools", "ci", "script_error_allowlist.txt")
    rows = sec.load_allowlist(path)
    with open(os.path.join(REPO, "tools", "ci", "run_godot_headless_ci.ps1"), encoding="utf-8-sig") as f:
        ps1 = f.read()
    for suite, _, reason in rows:
        assert f'Name = "{suite}"' in ps1, f"allow-list row for unknown suite {suite}"
        assert len(reason) >= 10, f"allow-list row for {suite} needs a real reason"
