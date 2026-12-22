import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
ROOT = os.path.normpath(os.path.join(TOOL, "..", ".."))
sys.path.insert(0, TOOL)

import plan_vignettes as pv  # noqa: E402
import realm_rng as rr  # noqa: E402

GOLDEN_PLAN = os.path.join(ROOT, "docs", "world-grammar", "valley_plan_seed1.json")
GOLDEN_RNG = os.path.join(ROOT, "docs", "world-grammar", "rng_golden.json")


def test_splitmix64_reference_vector():
    # First output of the standard SplitMix64 generator seeded with 0.
    assert rr.splitmix64(0) == 0xE220A8397B1DCDAF


def test_signed_and_unsigned_inputs_agree():
    for x in (-1, -7046029254386353131, 123456789):
        assert rr.draw_u64(x, x, rr.STREAM_WG_POI, 3, 1) == rr.draw_u64(rr.u64(x), rr.u64(x), rr.STREAM_WG_POI, 3, 1)


def test_draw_f01_range_and_chance_edges():
    vals = [rr.draw_f01(1, 2, rr.STREAM_WG_POI, k, 0) for k in range(2000)]
    assert all(0.0 <= v < 1.0 for v in vals)
    assert 0.45 < sum(vals) / len(vals) < 0.55
    assert rr.draw_chance(1, 2, 3, 4, 0, 0.0) is False
    assert rr.draw_chance(1, 2, 3, 4, 0, 1.0) is True


def test_pick_weighted_skips_zero_weights():
    w = [0.0, 1.0, 0.0, 2.0]
    picks = {rr.pick_weighted(w, 9, 9, rr.STREAM_WG_POI, k, 0) for k in range(300)}
    assert picks == {1, 3}
    assert rr.pick_weighted([], 1, 1, 1, 1) == -1
    assert rr.pick_weighted([0, 0], 1, 1, 1, 1) == 0


def test_rng_golden_file_is_current():
    assert json.load(open(GOLDEN_RNG)) == json.loads(json.dumps(pv.golden()))


def test_catalogue_shape():
    cat = json.load(open(os.path.join(ROOT, pv.CATALOGUE)))
    assert [t["n"] for t in cat["types"]] == list(range(1, 28))
    keys = [t["key"] for t in cat["types"]]
    assert len(set(keys)) == 27
    for t in cat["types"]:
        assert t["register"] in cat["registers"]
        assert set(t["zone_weights"]) == set(cat["zones"])
        assert len(t["footprint_m"]) == 2 and min(t["footprint_m"]) > 0
        assert t["hooks"]
    for k in cat["placement"]["fallback_keys"]:
        assert k in keys


def test_valley_roads_parse():
    _, roads, river, landmarks = pv.load_valley(ROOT)
    assert {r["id"] for r in roads} == {"west_bridge_mill", "east_caravan_highroad", "north_quarry_road",
                                        "south_watchtower_switchback", "east_farmland_lane", "deepwood_glade_trail"}
    assert river.length > 400
    assert landmarks["stone_bridge"] == (-66.0, 6.0)
    assert landmarks["farmland_barn"] == (112.0, 18.0)      # its line carries a comment behind the comma


def test_plan_is_deterministic_and_matches_golden():
    a = pv.build(ROOT, 1).plan_json()
    b = pv.build(ROOT, 1).plan_json()
    assert a == b
    assert json.loads(json.dumps(a)) == json.load(open(GOLDEN_PLAN))


def test_rules_hold_for_many_seeds():
    for seed in (1, 2, 3, 7, 42, 1000, 2026, 99999):
        pl = pv.build(ROOT, seed)
        errors, _, _ = pl.check()
        assert errors == [], (seed, errors)
        assert len(pl.placed) >= 12


def test_dark_places_off_and_settlement_buffer():
    for seed in (1, 2, 3):
        pl = pv.build(ROOT, seed, dark_places=False)
        assert all(v["register"] != "dark" for v in pl.placed)
    pl = pv.build(ROOT, 4)
    for v in pl.placed:
        if v["register"] == "dark":
            assert pl.settlement_edge_dist((v["x"], v["z"])) >= 200.0


def test_footprints_clear_roads_river_and_each_other():
    pl = pv.build(ROOT, 1)
    for i, v in enumerate(pl.placed):
        c = (v["x"], v["z"])
        if "water" not in pl.types[pl.by_key[v["type"]]]["needs"]:
            assert pl.river_edge(c) >= v["radius"] - 1e-6
        for o in pl.placed[i + 1:]:
            assert math.dist(c, (o["x"], o["z"])) >= v["radius"] + o["radius"]
