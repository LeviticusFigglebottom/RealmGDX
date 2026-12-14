"""Tests for rig_scale.py: literal non-uniform scales on characters fail, uniform ones and props don't."""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _overhaul_load import REPO, config, load, write  # noqa: E402

rs = load("rig_scale")
oc = load("overhaul_common")


def test_nonuniform_player_rig_fails(tmp_path):
    write(tmp_path, "game/scenes/valley/v.gd", "func f():\n\tplayer_actor.rig.scale = Vector3(1.26, 1.36, 1.26)\n")
    r = rs.run(str(tmp_path), config())
    assert r.status == oc.FAIL
    assert r.metrics["character_nonuniform"] == 1
    assert "v.gd:2" in r.findings[0]


def test_uniform_and_prop_scales_pass(tmp_path):
    write(tmp_path, "game/scenes/valley/v.gd",
          "func f():\n\tplayer_actor.rig.scale = Vector3(1.2, 1.2, 1.2)\n\tbarrel.scale = Vector3(1, 2, 1)\n"
          "\t# villager.scale = Vector3(1, 2, 1)\n")
    r = rs.run(str(tmp_path), config())
    assert r.status == oc.PASS
    assert r.metrics["character_nonuniform"] == 0
    assert r.metrics["other_nonuniform"] == 1


def test_max_scale_dev_flags_uniform_character_scale(tmp_path):
    write(tmp_path, "game/actors/hero.gd", "func f():\n\thero_rig.scale = Vector3(1.2, 1.2, 1.2)\n")
    assert rs.run(str(tmp_path), config()).status == oc.PASS
    assert rs.run(str(tmp_path), config(), max_scale_dev=True).status == oc.FAIL


def test_self_scale_in_character_file_counts(tmp_path):
    write(tmp_path, "game/rig/voxel_rig_x.gd", "func f():\n\tscale = Vector3(1.0, 1.1, 1.0)\n")
    assert rs.run(str(tmp_path), config()).status == oc.FAIL


def test_tscn_basis_scale(tmp_path):
    write(tmp_path, "game/actors/npc.tscn",
          '[node name="Villager" type="Node3D"]\ntransform = Transform3D(1, 0, 0, 0, 1.5, 0, 0, 0, 1, 0, 0, 0)\n')
    r = rs.run(str(tmp_path), config())
    assert r.status == oc.FAIL


def test_tests_dirs_are_ignored(tmp_path):
    write(tmp_path, "game/tests/t.gd", "func f():\n\tplayer.scale = Vector3(1, 2, 1)\n")
    assert rs.run(str(tmp_path), config()).status == oc.PASS


def test_cli_report_only_exit_codes(tmp_path):
    write(tmp_path, "game/actors/p.gd", "func f():\n\tplayer.scale = Vector3(1, 2, 1)\n")
    assert rs.main(["--root", str(tmp_path)]) == 0
    assert rs.main(["--root", str(tmp_path), "--strict"]) == 1


def test_repo_scan_runs():
    r = rs.run(REPO, config())
    assert r.status in (oc.PASS, oc.FAIL)
    assert r.metrics["files_scanned"] > 0
