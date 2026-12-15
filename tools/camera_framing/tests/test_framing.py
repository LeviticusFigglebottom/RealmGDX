"""Tests for tools/camera_framing/framing.py. No conftest.py."""
from __future__ import annotations

import copy
import importlib.util
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
_spec = importlib.util.spec_from_file_location("camera_framing_under_test", os.path.join(TOOL, "framing.py"))
fr = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = fr
_spec.loader.exec_module(fr)

SPEC = fr.load()


def test_spec_is_structurally_clean():
    assert fr.structural(SPEC) == []


def test_explore_matches_the_spec_framing_check():
    f = fr.frame(fr.profiles(SPEC)["explore"], SPEC)
    # Camera track revision: pivot 1.40, distance 4.0, pitch -0.24, look-above tilt 0.10.
    assert abs(f["cam_height"] - 2.35) < 0.01 and abs(f["cam_back"] - 3.89) < 0.01
    assert round(f["feet_pct"]) == 6 and round(f["head_pct"]) == 45 and round(f["span_pct"]) == 39
    assert abs(f["hfov_16_9"] - 82) < 0.5


def test_screen_centre_is_the_pivot_when_centred():
    for name in ("explore", "locked", "tight"):
        p = dict(fr.profiles(SPEC)[name], tilt=0.0, shoulder=0.0)
        assert abs(fr.screen_y(p, p["pivot"]) - 50) < 1e-9
        assert abs(fr.screen_x(p, 0.0) - 50) < 1e-9
        # With the look-above tilt the pivot drops below the screen centre.
        tilted = fr.profiles(SPEC)[name]
        if tilted.get("tilt", 0.0) > 0:
            assert fr.screen_y(tilted, tilted["pivot"]) < 50


def test_shoulder_moves_hero_left():
    f = fr.frame(fr.profiles(SPEC)["aim"], SPEC)
    assert 25 < f["hero_x_pct"] < 35


def test_stretched_hero_is_taller():
    h1, h2 = fr.hero_dims(SPEC, "scale_1"), fr.hero_dims(SPEC, "stretched")
    assert abs(h2["head_top"] - 1.625 * 1.36) < 1e-9 and h2["width"] > h1["width"]


def test_crosshair_claim_is_flagged():
    # The revised spec (look-above tilt) makes the claim true: no warnings.
    assert [m for c, m in fr.findings(SPEC) if c.startswith("WARN")] == []
    # Without the tilt the screen centre sits on the hero's head and the claim is flagged again.
    flat = copy.deepcopy(SPEC)
    flat["spec"]["explore"]["tilt"] = 0.0
    warns = [m for c, m in fr.findings(flat) if c.startswith("WARN")]
    assert any("crosshair_above_head" in m for m in warns)


def test_solver_tilt_and_pivot_put_head_at_target():
    s = fr.solve(SPEC, "explore", 46)
    p = fr.profiles(SPEC)["explore"]
    h = fr.hero_dims(SPEC, "scale_1")
    assert abs(fr.screen_y(dict(p, tilt=s["tilt"]), h["head_top"]) - 46) < 0.01
    assert abs(fr.screen_y(dict(p, pivot=s["pivot"]), h["head_top"]) - 46) < 0.01
    assert s["pitch"] is None
    # A target no distance in range can reach is reported as None.
    assert fr.solve(SPEC, "explore", 40)["distance"] is None


def test_ceiling_pitch():
    cp = fr.ceiling_pitch(1.4, 2.4, 3.0)
    assert abs(1.4 - 2.4 * math.sin(cp) - 2.75) < 1e-9
    assert fr.ceiling_pitch(1.4, 2.4, 1.5) is None


def test_structural_errors(tmp_path):
    bad = copy.deepcopy(SPEC)
    del bad["spec"]["aim"]["vfov"]
    bad["claims"].append({"id": "x", "profile": "nope", "value": "feet_pct", "claimed": 1, "tol": 1, "where": "t"})
    errs = fr.structural(bad)
    assert any("aim lacks `vfov`" in e for e in errs) and any("unknown profile nope" in e for e in errs)
    p = tmp_path / "s.json"
    p.write_text(json.dumps(bad))
    assert fr.main(["--spec", str(p), "check"]) == 1


def test_report_and_images(tmp_path):
    assert fr.main(["report", "--out", str(tmp_path)]) == 0
    md = (tmp_path / "FRAMING.md").read_text()
    assert "| explore |" in md and "valley (today)" in md and "look-above offset" in md
    from PIL import Image
    assert Image.open(tmp_path / "frames.png").size[0] > 1000
    assert Image.open(tmp_path / "side.png").size == (960, 360)


def test_check_exits_zero():
    assert fr.main(["check"]) == 0
