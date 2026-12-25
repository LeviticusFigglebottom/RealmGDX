"""Tests for ground_confetti.py on small synthetic voxel dumps."""
from __future__ import annotations

import gzip
import os
import sys

import numpy as np
import pytest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _overhaul_load import config, load  # noqa: E402

gcf = load("ground_confetti")
oc = load("overhaul_common")

NX, NY, NZ = 40, 24, 40
GRASS, STONE, FLOWER = 1, 2, 3
HDR = {"target": "test", "nx": NX, "ny": NY, "nz": NZ, "voxel_m": 0.0625,
       "groups": {"grass": [GRASS], "stone": [STONE], "flora": [FLOWER]}}


def flat(h=8):
    ground = np.full((NZ, NX), h, dtype=np.int32)
    vol = np.zeros((NY, NZ, NX), dtype=np.uint8)
    vol[: h + 1] = GRASS
    return ground, vol


def dump(tmp_path, ground, vol, name="t.rvxd", **kw):
    p = str(tmp_path / name)
    gcf.write_dump(p, HDR, ground, vol, **kw)
    return p


def test_needs_pc_without_dumps():
    assert gcf.evaluate([], config()).status == oc.NEEDS_PC


def test_clean_flat_ground_passes(tmp_path):
    g, v = flat()
    r = gcf.evaluate([dump(tmp_path, g, v)], config())
    assert r.status == oc.PASS, r.findings


def test_single_island_on_ground_fails(tmp_path):
    g, v = flat()
    v[9, 10, 10] = FLOWER
    r = gcf.evaluate([dump(tmp_path, g, v)], config())
    w = r.metrics["worlds"][0]
    assert r.status == oc.FAIL and w["single_islands"] == 1
    assert w["top_groups"][0][0] == "flora"


def test_report_only_target_is_noted_not_failed(tmp_path):
    g, v = flat()
    v[9, 10, 10] = FLOWER
    p = str(tmp_path / "region.rvxd")
    gcf.write_dump(p, dict(HDR, target="region"), g, v)
    r = gcf.evaluate([p], config())
    w = r.metrics["worlds"][0]
    assert r.status == oc.PASS and w["single_islands"] == 1 and w["report_only"]
    assert not r.findings and any("report only" in n for n in r.notes)


def test_tiny_cluster_is_counted_and_big_prop_is_not(tmp_path):
    g, v = flat()
    v[9, 5, 5] = v[9, 5, 6] = STONE                     # 2-voxel pebble
    v[9:14, 20:24, 20:24] = STONE                        # an 80-voxel boulder
    w = gcf.evaluate([dump(tmp_path, g, v)], config()).metrics["worlds"][0]
    assert w["tiny_clusters"] == 1 and w["single_islands"] == 0


def test_airborne_speck_is_reported_not_gated(tmp_path):
    g, v = flat()
    v[22, 30, 30] = FLOWER
    r = gcf.evaluate([dump(tmp_path, g, v)], config())
    assert r.status == oc.PASS
    assert r.metrics["worlds"][0]["airborne_specks"] == 1


def test_terrain_bump_and_pit(tmp_path):
    g, v = flat()
    g[10, 10] = 9
    v[9, 10, 10] = GRASS
    g[20, 20] = 7
    v[8, 20, 20] = 0
    r = gcf.evaluate([dump(tmp_path, g, v)], config())
    assert r.metrics["worlds"][0]["terrain_bumps"] == 2
    assert r.status == oc.FAIL


def test_fine_step_share():
    g, v = flat()
    g[:, 20:] = 9      # one 1-voxel step line
    r = gcf.analyse(HDR, g, v, config())
    assert r["fine_step_share"] == 1.0
    g2, v2 = flat()
    g2[:, 20:] = 12    # a 4-voxel (0.25 m) terrace
    assert gcf.analyse(HDR, g2, v2, config())["fine_step_share"] == 0.0


def test_heightfield_world_fails(tmp_path):
    p = str(tmp_path / "valley.rvxd")
    gcf.write_dump(p, {**HDR, "target": "valley", "terrain_kind": "heightfield"}, None, None)
    r = gcf.evaluate([p], config())
    assert r.status == oc.FAIL and "not voxels" in r.findings[0]


def test_uncompressed_and_gzip_round_trip(tmp_path):
    g, v = flat()
    v[9, 3, 3] = FLOWER
    for comp in (True, False):
        h, g2, v2 = gcf.read_dump(dump(tmp_path, g, v, name=f"c{comp}.rvxd", compress=comp))
        assert h["target"] == "test" and (g2 == g).all() and (v2 == v).all()


def test_godot_container_is_rejected_with_advice(tmp_path):
    p = tmp_path / "bad.rvxd"
    p.write_bytes(b"GCPF" + b"\0" * 32)
    with pytest.raises(ValueError, match="COMPRESSION_GZIP"):
        gcf.read_dump(str(p))


def test_size_mismatch_is_an_error(tmp_path):
    p = tmp_path / "short.rvxd"
    p.write_bytes(gzip.compress(b'{"format": "rvxd/1", "nx": 4, "ny": 4, "nz": 4}\n' + b"\0" * 10))
    with pytest.raises(ValueError, match="payload bytes"):
        gcf.read_dump(str(p))
