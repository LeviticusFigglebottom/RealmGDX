import copy
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import traffic as tr  # noqa: E402


def ctx():
    return list(tr.context())


def errors(findings):
    return {f.code for f in findings if f.level == "error"}


def test_repo_data_has_no_errors():
    assert errors(tr.check(*ctx())) == set()


def test_reader_finds_six_roads_with_spec_lengths():
    roads = tr.read_roads()
    assert set(roads) == {"west_bridge_mill", "east_caravan_highroad", "north_quarry_road",
                          "south_watchtower_switchback", "east_farmland_lane", "deepwood_glade_trail"}
    total = sum(r["length"] for r in roads.values())
    assert 1150 < total < 1300  # spec: about 1,235 m


def test_catmull_rom_passes_through_control_points():
    ctrl = [(0.0, 0.0), (10.0, 0.0), (10.0, 10.0), (0.0, 10.0)]
    poly = tr.catmull_rom(ctrl)
    for c in ctrl:
        assert min(math.dist(c, p) for p in poly) < 1e-9
    assert len(poly) == 3 * 8 + 1


def test_missing_road_is_an_error():
    c = ctx()
    c[0] = copy.deepcopy(c[0])
    c[0]["roads"] = c[0]["roads"][1:]
    assert "T02" in errors(tr.check(*c))


def test_moved_shrine_is_an_error():
    c = ctx()
    c[0] = copy.deepcopy(c[0])
    next(h for h in c[0]["hooks"] if h["contract_type"] == "shrine")["pos_xz"] = [0.0, 0.0]
    assert "T05" in errors(tr.check(*c))


def test_unknown_world_key_is_an_error_when_the_catalogue_exists():
    c = ctx()
    c[7] = {"types": [{"key": "wayside_shrine"}]}
    assert "T05" in errors(tr.check(*c))


def test_time_of_day_gap_is_an_error():
    c = ctx()
    c[0] = copy.deepcopy(c[0])
    c[0]["time_of_day"]["bands"] = c[0]["time_of_day"]["bands"][1:]
    assert "T07" in errors(tr.check(*c))


def test_moving_share_ramp_and_bands():
    # 0.15 by night since AUDIT_8 (the spec's 0.3 had families and farmers on the road at eleven; cloud WE)
    t = tr.load(tr.TRAFFIC)
    assert tr.moving_share(t, 5 * 60) == 0.15
    assert abs(tr.moving_share(t, 6 * 60) - 0.575) < 1e-9
    assert tr.moving_share(t, 12 * 60) == 1.0
    assert tr.moving_share(t, 19 * 60) == 0.6
    assert tr.moving_share(t, 23 * 60) == 0.15
    assert tr.moving_share(t, 2 * 60) == 0.15


def test_flee_value_off_the_formula_is_an_error():
    c = ctx()
    c[1] = copy.deepcopy(c[1])
    c[1]["animals"][0]["flee_m"]["walk"] = 9
    assert "W02" in errors(tr.check(*c))


def test_spook_dist_drift_from_forage_hunt_is_an_error():
    c = ctx()
    c[1] = copy.deepcopy(c[1])
    deer = next(a for a in c[1]["animals"] if a["id"] == "deer")
    deer["spook_dist"] = 20
    deer["flee_m"] = {g: tr.round_half_up(20 * c[1]["gaits"][g]["mult"]) for g in tr.GAITS}
    assert "W03" in errors(tr.check(*c))


def test_wildlife_cells_respect_keep_outs():
    w = tr.load(tr.WILDLIFE)
    lm = tr.read_landmarks()
    cells = tr.wildlife_cells(w, lm)
    assert cells["total"] == 64
    for c, ok in cells["cells"]:
        if math.dist(c, (-42.0, 172.0)) < 40:
            assert not ok


def test_slot_rule_gives_at_least_one_per_direction():
    assert tr.slots_per_direction(117, 400) == 1
    assert tr.slots_per_direction(500, 220) == 2
