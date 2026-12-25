"""Tests for the rider's horse and Harrow's Stable (tools/ai_props/aip_mounts.py, lane prod-mount).
Run: python3 -m pytest tools/ai_props/tests -q"""
import importlib.util
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.abspath(os.path.join(HERE, ".."))
if TOOL not in sys.path:
    sys.path.insert(0, TOOL)
_spec = importlib.util.spec_from_file_location("ai_props", os.path.join(TOOL, "ai_props.py"))
ap = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ap)
import aip_check as ck  # noqa: E402
import aip_mounts  # noqa: E402

DOC = ap.load()
MODELS = DOC["models"]
FRAMES = ["stand", "walk_a", "walk_b", "trot_a", "trot_b", "canter_a", "canter_b", "run_a", "run_b", "graze"]
PERSON = 26                     # voxels: a standing adult (STYLE_RULES 1.3)


def _cells(m):
    o = m["origin"]
    return {(v[0] - o[0], v[1] - o[1], v[2] - o[2]): m["materials"][v[3]]["name"] for v in m["voxels"]}


@pytest.mark.parametrize("frame", FRAMES)
def test_every_gait_frame_is_shipped_clean(frame):
    name = "horse_" + frame
    assert name in MODELS
    assert ck.check_model(name, MODELS[name]) == []
    assert MODELS[name]["kind"] == "mount"


def test_horse_scale_against_a_person():
    m = MODELS["horse_stand"]
    sx, sy, sz = m["size"]
    seat = m["markers"]["saddle"]
    assert PERSON - 2 <= seat[1] <= PERSON + 4                 # the seat at about a person's height (1.6-1.9 m)
    assert 32 <= sy <= 40                                      # poll and ears about 2.0-2.5 m
    assert 36 <= sz <= 48                                      # nose to tail about 2.3-3.0 m
    assert sx <= 13                                            # stirrups included


@pytest.mark.parametrize("frame", FRAMES)
def test_saddle_marker_sits_on_the_seat(frame):
    m = MODELS["horse_" + frame]
    cells = _cells(m)
    sx, sy, sz = m["markers"]["saddle"]
    under = [y for (x, y, z), mat in cells.items() if x == sx and z == sz and y < sy]
    assert under and max(under) == sy - 1                      # the marker is the first empty cell over the seat
    assert cells[(sx, sy - 1, sz)] == "leather"


def test_horse_wears_its_colours_and_tack():
    mats = {mm["name"] for mm in MODELS["horse_stand"]["materials"]}
    for need in ("coat", "mane", "leg", "hoof", "blaze", "leather", "leather_d", "blanket", "iron"):
        assert need in mats, need


def test_gallop_is_longer_and_lower_than_the_walk():
    walk = MODELS["horse_walk_a"]["size"]
    run = MODELS["horse_run_a"]["size"]
    assert run[2] > walk[2]
    assert MODELS["horse_run_b"]["markers"]["saddle"][1] <= MODELS["horse_stand"]["markers"]["saddle"][1]


def test_stable_is_frame_first_and_fits_a_horse():
    m = MODELS["stable"]
    assert m["kind"] == "station" and ck.check_model("stable", m) == []
    mk = m["markers"]
    horse = MODELS["horse_stand"]["size"]
    assert aip_mounts.FRONT_PLATE >= horse[1] + 1               # the horse walks in under the front beam
    for k in ("stall_l", "stall_r"):
        assert mk[k][1] == 0
    assert abs(mk["stall_r"][0] - mk["stall_l"][0]) == 2 * aip_mounts.BAY
    assert aip_mounts.D_BAYS * aip_mounts.BAY >= horse[2]       # a stall is deeper than the horse is long
    assert mk["use"][1] == 0 and mk["use"][2] > 0               # the hitching rail stands before the open front


def test_stable_is_placed_as_one_model():
    assert DOC["placed"]["belorgard_stable"] == [{"model": "stable", "at": [0, 0, 0], "turn": 0}]


def test_horse_family_is_known_to_the_checker():
    assert "horse" in ck.ANIMALS and ck.MAX_SIZE["mount"][2] >= MODELS["horse_run_a"]["size"][2]
