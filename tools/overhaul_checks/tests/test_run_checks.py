"""Tests for run_checks.py: report-only by default, --strict and --require-probes gates, summary files."""
from __future__ import annotations

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _overhaul_load import config, load, write  # noqa: E402

import pytest  # noqa: E402

rc = load("run_checks")


@pytest.fixture(autouse=True)
def _no_probe_dir_from_the_shell(monkeypatch):
    # run_checks reads OVERHAUL_PROBE_DIR as its --probe-dir default. These tests build their own repos and
    # probe dirs; a probe dir exported for the real gate run (overhaul_checks_ci.sh) must not leak into them.
    monkeypatch.delenv("OVERHAUL_PROBE_DIR", raising=False)


def clean_repo(tmp_path):
    root = tmp_path / "repo"
    c = config()
    write(root, "game/actors/hero.gd", "func f():\n\tscale = Vector3(1, 1, 1)\n")
    write(root, "game/ui/a.gd", "extends Control\n")
    pts = ", ".join(f"Vector2({x}, 0)" for x in range(0, 301, 100))
    lms = ",\n".join(f'\t"lm{i}": g.call({x}, 3)' for i, x in enumerate(range(30, 300, 60)))
    write(root, c["road_vignettes"]["static_source"],
          f'var road_defs := [\n\t{{"id": "r", "pts": [{pts}]}},\n]\nvar landmarks = {{\n{lms}\n}}\n')
    return str(root)


def cfg_file(tmp_path):
    c = config()
    c["road_vignettes"]["exclude_circles"] = []
    p = tmp_path / "cfg.json"
    p.write_text(json.dumps(c))
    return str(p)


def test_report_only_exits_zero_and_writes_summary(tmp_path):
    out = tmp_path / "out"
    code = rc.main(["--root", clean_repo(tmp_path), "--config", cfg_file(tmp_path), "--out", str(out)])
    assert code == 0
    summ = json.load(open(out / "summary.json"))
    status = {r["check"]: r["status"] for r in summ["results"]}
    assert status["rig_scale"] == "PASS" and status["road_vignettes"] == "PASS", summ
    assert status["gear_clearance"] == "NEEDS_PC"
    assert (out / "summary.md").read_text().startswith("# Overhaul quality checks (report only)")


def test_strict_passes_when_nothing_fails_but_require_probes_does_not(tmp_path):
    args = ["--root", clean_repo(tmp_path), "--config", cfg_file(tmp_path), "--out", str(tmp_path / "o")]
    assert rc.main(args + ["--strict"]) == 0
    assert rc.main(args + ["--require-probes"]) == 1


def test_strict_fails_on_fail(tmp_path, monkeypatch):
    root = clean_repo(tmp_path)
    write(root, "game/actors/hero.gd", "func f():\n\tplayer.scale = Vector3(1, 2, 1)\n")
    args = ["--root", root, "--config", cfg_file(tmp_path), "--out", str(tmp_path / "o")]
    assert rc.main(args) == 0
    assert rc.main(args + ["--strict"]) == 1
    monkeypatch.setenv("OVERHAUL_CHECKS_STRICT", "1")
    assert rc.main(args) == 1


def test_probe_dir_is_used(tmp_path):
    probes = tmp_path / "probes"
    probes.mkdir()
    (probes / "perf_valley.json").write_text(json.dumps({
        "scene": "valley", "resolution": [1920, 1080], "gpu": "x",
        "samples": [{"t": i, "draw_calls": 500, "frame_ms": 10.0} for i in range(400)]}))
    out = tmp_path / "o"
    rc.main(["--root", clean_repo(tmp_path), "--config", cfg_file(tmp_path), "--out", str(out),
             "--probe-dir", str(probes)])
    status = {r["check"]: r["status"] for r in json.load(open(out / "summary.json"))["results"]}
    assert status["perf_budget"] == "FAIL"


def test_crashing_check_exits_two(tmp_path, monkeypatch):
    def boom(*a, **k):
        raise RuntimeError("boom")
    monkeypatch.setattr(rc.rig_scale, "run", boom)
    assert rc.main(["--root", clean_repo(tmp_path), "--config", cfg_file(tmp_path), "--out", str(tmp_path / "o")]) == 2
