"""The command line: exit codes, baseline, JSON report, contract parsing."""
import json
import os
import subprocess
import sys

from conftest import TOOL

SCRIPT = os.path.join(TOOL, "datalint.py")


def run_cli(tree, *extra):
    cmd = [sys.executable, SCRIPT, os.path.join(tree, "data"), "--contract", os.path.join(tree, "contract.md"),
           "--schema", os.path.join(tree, "schema.json"), *extra]
    return subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8")


BAD = {"patch": {"data/cultures/hillfolk.json": {"seeding": {"homeland_biomes": {"swamp": 1}}}}}
WARN_ONLY = {"patch": {"data/monsters/loot.json": {"items": {"pelt": {"material": "silk"}}}}}


def test_exit_zero_when_clean(tree):
    r = run_cli(tree())
    assert r.returncode == 0, r.stdout + r.stderr
    assert "0 errors" in r.stdout


def test_exit_one_on_errors(tree):
    r = run_cli(tree(BAD))
    assert r.returncode == 1
    assert "R101" in r.stdout and "== ERROR" in r.stdout


def test_warnings_do_not_fail(tree):
    r = run_cli(tree(WARN_ONLY))
    assert r.returncode == 0, r.stdout
    assert "1 warnings" in r.stdout


def test_bad_usage_exits_two(tmp_path):
    r = subprocess.run([sys.executable, SCRIPT, str(tmp_path / "nope")], capture_output=True, text=True)
    assert r.returncode == 2


def test_baseline_hides_known_errors_and_reports_stale(tree, tmp_path):
    t = tree(BAD)
    base = str(tmp_path / "baseline.json")
    assert run_cli(t, "--write-baseline", base).returncode == 0
    with open(base, encoding="utf-8") as f:
        assert any("R101" in k for k in json.load(f)["known"])
    r = run_cli(t, "--baseline", base)
    assert r.returncode == 0, r.stdout
    assert "hidden by the baseline" in r.stdout
    # once the data is fixed the entry is reported as stale
    import shutil
    shutil.rmtree(t)
    r = run_cli(tree(), "--baseline", base)
    assert r.returncode == 0 and "no longer found" in r.stdout


def test_json_report_and_rule_filter(tree, tmp_path):
    out = str(tmp_path / "r.json")
    r = run_cli(tree(BAD), "--json", out, "--rules", "R101")
    assert r.returncode == 1
    with open(out, encoding="utf-8") as f:
        data = json.load(f)
    assert {f["rule"] for f in data["findings"]} == {"R101"}


def test_contract_parser(tree):
    from lintlib.contract import parse_contract
    c = parse_contract(os.path.join(tree(), "contract.md"))
    assert {"MON_Hunt", "MON_LairGrowth", "QST_Callback", "WG_Calendar"} <= set(c.streams)
    assert c.streams["MON_LairGrowth"] == 0x0102
    assert c.enum("DeedKind") == {"None": 0, "Kill": 1, "Theft": 2, "Death": 3}
    assert c.enum("SituationKind") == {"shortage": 0, "feud": 1}
    assert "Killed" in c.event_aliases
