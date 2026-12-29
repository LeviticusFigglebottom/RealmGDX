"""Tests for tools/ai_props (the voxel prop sculpts and their checker). Run: python3 -m pytest tools/ai_props/tests -q"""
import copy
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
from aip_sculpt import Sculpt, components  # noqa: E402

DOC = ap.load()
MODELS = DOC["models"]
ASKED = ["deer_stand", "stag_stand", "rabbit_sit", "bird_perch", "crow_perch", "wolf_stand", "boar_stand", "fox_stand",
         "mule_pack_stand", "cart_body", "cart_wheel", "wagon_body", "bench", "table", "stool", "crate", "basket_goods",
         "barrel", "hammer", "ladle", "broom", "basket", "lantern", "hoe", "scythe"]


def rules(doc):
    return sorted({r[1] for r in ck.check(doc)})


def tiny(**over):
    """A valid one-model document: a 2 x 2 x 2 block on the ground."""
    m = {"size": [2, 2, 2], "origin": [1, 0, 1], "kind": "goods", "stance": "ground",
         "materials": [{"name": "wood", "color": "#6b4a2c", "surface": "WOOD", "glow": False}],
         "voxels": [[x, y, z, 0] for x in range(2) for y in range(2) for z in range(2)]}
    m.update(over)
    return m


def check_one(m, name="block"):
    return sorted({r[1] for r in ck.check_model(name, m)})


# ---------------------------------------------------------------- the shipped file

def test_shipped_file_has_no_errors():
    assert ck.check(DOC) == []


def test_export_is_up_to_date():
    assert ap.dump(ap.export_doc()) == open(ap.OUT, encoding="utf-8").read().replace("\r\n", "\n")


def test_export_is_deterministic():
    assert ap.dump(ap.export_doc()) == ap.dump(ap.export_doc())


@pytest.mark.parametrize("name", ASKED)
def test_asked_for_models_exist(name):
    assert name in MODELS


@pytest.mark.parametrize("name", sorted(MODELS))
def test_every_model_passes_alone(name):
    assert ck.check_model(name, MODELS[name]) == []


@pytest.mark.parametrize("name", sorted(MODELS))
def test_every_model_is_one_face_connected_piece(name):
    assert len(components(ck.cells_of(MODELS[name]))) == 1


@pytest.mark.parametrize("fam", sorted(ck.ANIMALS))
def test_animals_have_idle_and_two_cycle_frames(fam):
    idle, cycle, others = ck.ANIMALS[fam]
    for f in (idle,) + cycle + others:
        assert "%s_%s" % (fam, f) in MODELS
    assert MODELS["%s_%s" % (fam, cycle[0])]["voxels"] != MODELS["%s_%s" % (fam, cycle[1])]["voxels"]


def test_scale_against_a_26_voxel_person():
    tall = {n: MODELS[n]["size"][1] for n in MODELS}
    assert tall["rabbit_sit"] < tall["fox_stand"] < tall["wolf_stand"] < 26 < tall["deer_stand"] < tall["stag_stand"]
    assert tall["bird_perch"] < tall["crow_perch"] < tall["fox_stand"]
    assert 26 <= tall["mule_stand"] <= 36
    assert 12 <= tall["wolf_stand"] - 4 <= 16          # about 0.8 m at the shoulder, ears above


def test_seat_and_table_heights_the_rig_expects():
    assert MODELS["bench"]["size"][1] == 7 and MODELS["stool"]["size"][1] == 7     # seat tops 7 up (ai_props.gd)
    assert MODELS["table"]["size"][1] == 12


def test_wolf_is_dark():
    for mat in MODELS["wolf_stand"]["materials"]:
        if mat["name"] in ("coat", "back", "leg", "ruff"):
            assert max(int(mat["color"][i:i + 2], 16) for i in (1, 3, 5)) < 0x58


def test_cart_keeps_the_hubs_road_traffic_uses():
    mk = MODELS["cart_body"]["markers"]
    assert mk["hub_r"] == [13, 8, 0] and mk["hub_l"] == [-13, 8, 0]
    assert MODELS["cart_wheel"]["size"][1:] == [16, 16]                              # radius 8 = 0.5 m
    assert set(DOC["assemblies"]) == {"cart", "wagon", "cart_raided", "cart_escorted"}   # the last two: aip_stations


def test_held_tools_have_the_fist_on_the_handle():
    for name in ("hammer", "ladle", "broom", "hoe", "scythe", "spear", "staff", "poker"):
        m = MODELS[name]
        o = m["origin"]
        assert [o[0], o[1], o[2]] in [v[:3] for v in m["voxels"]], name


# ---------------------------------------------------------------- grounded props (aip_stations.py)

PLACED = ["sparring_ring", "guild_strongbox", "war_council_table", "hunters_trailhead", "herbalist_glade", "hunters_blind",
          "road_patrol", "wandering_minstrel", "cart_raided",
          "belorgard_stable",     # lane prod-mount: Harrow's Stable (aip_mounts.py)
          "flagon_kitchen", "wise_bench",     # cloud W craft: the yard kitchen and the wise-woman's bench
          "weavers_loom", "potters_yard",     # W crafts two: the loom and the potter's wheel
          "counting_house", "ferry_landing",                       # W travel (valley_travel_places.gd)
          "works_scaffold", "works_rampart", "tax_notice",         # W lord play (valley_lord_places.gd)
          "hitching_rail", "hunting_post",                         # cloud WE (valley_horse_dealings.gd, valley_hunting_law.gd)
          "court_bench", "stocks"]                                 # W lord play, the court (valley_court.gd)
# The valley's waystones as standing stones (aip_waystones.py, docs/slice/polish-r4/README.md).
WAYSTONES = ["waystone_guild", "waystone_cathedral", "waystone_wayfarer", "waystone_assize", "waystone_physick"]


def test_every_grounded_prop_is_placed_from_known_models():
    assert set(DOC["placed"]) == set(PLACED) | set(WAYSTONES)
    for name in PLACED + WAYSTONES:
        for p in DOC["placed"][name]:
            m = p["model"]
            assert (m[1:] in DOC["assemblies"]) if m.startswith("@") else (MODELS[m]["stance"] == "ground"), (name, m)


@pytest.mark.parametrize("name", ["sparring_ring", "guild_strongbox", "war_council_table", "hunters_trailhead", "herbalist_glade",
                                  "hunters_blind", "patrol_barrier", "loom", "potters_wheel"])
def test_station_use_points_are_on_the_ground_inside_reach(name):
    m = MODELS[name]
    u = m["markers"]["use"]
    assert u[1] == 0
    # The mechanic opens within 2.6 m (ValleyEconomyBinding.REHOST_RADIUS_M) of the use point: it must lie within
    # the prop's own footprint or just outside it, so a player beside the prop is in reach.
    o = m["origin"]
    sx, sz = m["size"][0], m["size"][2]
    assert -o[0] - 8 <= u[0] <= sx - o[0] + 8 and -o[2] - 8 <= u[2] <= sz - o[2] + 8


def test_stations_keep_human_scale():
    tall = {n: MODELS[n]["size"][1] for n in MODELS}
    assert 12 <= tall["guild_strongbox"] <= 16                  # a chest about knee to thigh height
    assert MODELS["war_council_table"]["size"][1] >= 44         # the banner stands above a person
    assert tall["patrol_lantern_pole"] > 26 and tall["patrol_banner"] > 26
    assert tall["minstrel_hat"] <= 6 and tall["lute_case"] <= 6     # things on the ground stay low
    ring = MODELS["sparring_ring"]["size"]
    assert ring[0] >= 56 and ring[2] >= 56                      # about 4 m across: room for two to spar


# What the towns are proud of (aip_prides.py): where a live animal stands on one, clear half-widths (x, z) and height in voxels.
BEASTS = {"crow_board": (3, 1, 8), "goat_steps": (8, 6, 24), "hog_chair": (14, 9, 7), "dog_stone": (8, 5, 12), "cock_post": (6, 1, 12)}


def test_prides_stand_on_the_square_and_leave_room_for_their_beasts():
    import aip_prides
    names = [f.__name__ for f in aip_prides.MODELS]
    assert len(names) == 26 and sorted(n for (_f, _t, row) in aip_prides.SHEETS for n in row) == sorted(names)
    for n in names:
        m = MODELS[n]
        assert m["kind"] == "station" and m["stance"] == "ground" and m["markers"]["use"][2] > 0, n
        assert m["size"][0] <= (88 if n == "long_plank" else 54) and m["size"][2] <= 38 and len(m["voxels"]) < 9000, n
        assert ("beast" in m["markers"]) == (n in BEASTS), n
    for n, (rx, rz, h) in BEASTS.items():
        m = MODELS[n]
        o, (bx, by, bz) = m["origin"], m["markers"]["beast"]
        cells = {(v[0] - o[0], v[1] - o[1], v[2] - o[2]) for v in m["voxels"]}
        for x in range(bx - rx, bx + rx):
            for z in range(bz - rz, bz + rz):
                assert (x, by - 1, z) in cells, (n, "no footing", x, z)
                assert not any((x, y, z) in cells for y in range(by, by + h)), (n, "not free", x, z)


def test_trade_signs_hang_clear_of_heads_and_are_the_same_from_behind():
    import aip_fronts
    assert len(aip_fronts.SIGNS) == 25
    for f in aip_fronts.SIGNS:
        m, n = MODELS[f.__name__], f.__name__
        o = m["origin"]
        cells = {(v[0] - o[0], v[1], v[2] - o[2]): v[3] for v in m["voxels"]}
        assert m["size"][0] <= 14 and m["size"][2] <= 6 and len(cells) < 1500, n
        assert min(y for x, y, z in cells if x > 6) * 0.0625 >= 2.05, n
        for (x, y, z), mat in cells.items():
            if x >= 2 and 33 <= y <= 43:
                assert cells.get((x, y, -1 - z)) == mat, (n, x, y, z)


def test_trade_fronts_fit_against_a_wall():
    import aip_fronts
    assert len(aip_fronts.FRONTS) == 18
    for f in aip_fronts.FRONTS:
        m, n = MODELS[f.__name__], f.__name__
        o = m["origin"]
        awning = m["size"][1] > 20
        assert 32 <= m["size"][0] <= 38 and m["size"][2] <= 19 and len(m["voxels"]) < 5000, n
        assert m["size"][1] <= (43 if awning else 20) and 9 <= o[2] <= 10 and m["markers"]["use"][2] > 0, n
        if awning:                                              # between the posts the hem is over a man's head
            front = [v[1] for v in m["voxels"] if v[2] == m["size"][2] - 1 and v[1] > 28]
            assert min(front) * 0.0625 > 2.0, n


def test_raided_cart_keeps_the_live_carts_hubs():
    assert MODELS["cart_body_raided"]["markers"]["hub_r"] == MODELS["cart_body"]["markers"]["hub_r"]
    raided = {tuple(p["at"]) for p in DOC["assemblies"]["cart_raided"] if p["model"] == "cart_wheel"}
    assert raided == {(13, 8, 0)}                               # one wheel left on; the other lies broken


def test_escort_pennant_stands_on_the_cart():
    parts = {p["model"]: tuple(p["at"]) for p in DOC["assemblies"]["cart_escorted"]}
    assert parts["cart_pennant"] == (10, 14, 17)                # valley_grounded_props.gd PENNANT_CART
    assert MODELS["cart_pennant"]["size"][1] >= 32              # it shows above the load


def test_placed_rule_catches_bad_entries():
    doc = copy.deepcopy(DOC)
    doc["placed"]["road_patrol"][0]["model"] = "no_such_model"
    assert rules(doc) == ["placed"]
    doc = copy.deepcopy(DOC)
    doc["placed"]["road_patrol"][1]["at"] = [0, 3, 0]                                 # hovering
    assert rules(doc) == ["placed"]
    doc = copy.deepcopy(DOC)
    doc["placed"]["wandering_minstrel"][0]["model"] = "lantern"                     # a held tool is not a ground prop
    assert rules(doc) == ["placed"]


@pytest.mark.parametrize("name", WAYSTONES)
def test_waystone_is_a_standing_stone_placed_whole(name):
    m = MODELS[name]
    assert m["kind"] == "station" and m["stance"] == "ground"
    assert DOC["placed"][name] == [{"model": name, "at": [0, 0, 0], "turn": 0}]     # one model: one merged mesh
    assert 28 <= m["size"][1] <= 36                             # a little taller than a 26-voxel person, never a tower
    assert m["size"][0] <= 20 and m["size"][2] <= 20            # a slab on its own trodden patch, not a monument
    u = m["markers"]["use"]
    assert u[1] == 0 and u[2] > 4 and abs(u[0]) <= 2            # on the ground in front of the road face


@pytest.mark.parametrize("name", WAYSTONES)
def test_waystone_mark_is_cut_into_the_road_face(name):
    import aip_waystones
    m = MODELS[name]
    paint = aip_waystones.WAYSTONES[name][3]
    idx = [i for i, mat in enumerate(m["materials"]) if mat["name"] == paint]
    assert idx, name
    o = m["origin"]
    cells = {(v[0], v[1], v[2]) for v in m["voxels"]}
    painted = [v for v in m["voxels"] if v[3] == idx[0]]
    assert len(painted) >= 9
    for v in painted:
        assert v[2] - o[2] >= 0                                 # on the +z (road) half
        assert (v[0], v[1], v[2] + 1) not in cells             # open to the air in front: cut in, visible
        assert v[1] >= m["size"][1] // 2                        # at eye height or above, not at the foot


def test_station_kind_has_its_own_bounds():
    big = tiny(kind="station", size=[97, 2, 2], voxels=[[x, y, z, 0] for x in range(97) for y in range(2) for z in range(2)], origin=[48, 0, 1])
    assert check_one(big) == ["bounds"]
    ok = tiny(kind="station", size=[60, 2, 2], voxels=[[x, y, z, 0] for x in range(60) for y in range(2) for z in range(2)], origin=[30, 0, 1])
    assert check_one(ok) == []


def test_turn_matches_the_game_basis():
    import aip_render
    m = tiny(size=[3, 1, 1], origin=[0, 0, 0], voxels=[[0, 0, 0, 0], [1, 0, 0, 0], [2, 0, 0, 0]])
    t = aip_render.turn(m, 1)                  # Basis(UP, 90 deg): +x goes to -z
    cells = {(v[0] - t["origin"][0], v[2] - t["origin"][2]) for v in t["voxels"]}
    assert cells == {(0, -1), (0, -2), (0, -3)}


# ---------------------------------------------------------------- the checker catches what it should

def test_tiny_document_is_clean():
    assert check_one(tiny()) == []


def test_bounds():
    big = tiny(size=[17, 2, 2], voxels=[[x, y, z, 0] for x in range(17) for y in range(2) for z in range(2)], origin=[8, 0, 1])
    assert check_one(big) == ["bounds"]


def test_voxel_outside_box_and_duplicates():
    m = tiny()
    m["voxels"] = m["voxels"] + [[2, 0, 0, 0]]
    assert check_one(m) == ["shape"]
    m = tiny()
    m["voxels"] = m["voxels"] + [[0, 0, 0, 0]]
    assert check_one(m) == ["shape"]


def test_loose_box_is_reported():
    assert check_one(tiny(size=[3, 2, 2])) == ["shape"]


def test_palette_size_and_use():
    mats = [{"name": "m%d" % i, "color": "#6b4a2c", "surface": "WOOD", "glow": False} for i in range(17)]
    assert check_one(tiny(materials=mats)) == ["palette"]                           # 17 materials, 16 unused
    assert check_one(tiny(materials=mats[:2])) == ["palette"]                       # one unused


def test_palette_rejects_toy_bright_and_bad_fields():
    for bad in ({"color": "#ff2020"}, {"color": "red"}, {"surface": "PLASTIC"}, {"glow": 1}):
        mat = dict({"name": "wood", "color": "#6b4a2c", "surface": "WOOD", "glow": False}, **bad)
        assert check_one(tiny(materials=[mat])) == ["palette"], bad


def test_too_much_glow():
    m = tiny(size=[2, 2, 4], voxels=[[x, y, z, 0] for x in range(2) for y in range(2) for z in range(4)],
             materials=[{"name": "flame", "color": "#ffb84d", "surface": "MATTE", "glow": True}])
    assert check_one(m) == ["palette"]


def test_floating_single_voxel_and_small_pieces_are_crumbs():
    m = tiny(size=[2, 4, 2])
    m["voxels"] = m["voxels"] + [[0, 3, 0, 0]]
    assert check_one(m) == ["crumbs"]
    m = tiny(size=[2, 5, 2])
    m["voxels"] = m["voxels"] + [[x, 4, z, 0] for x in range(2) for z in range(2)]      # a piece of 4
    assert check_one(m) == ["crumbs"]


def test_edge_contact_is_not_connected():
    m = tiny(size=[3, 3, 2])
    m["voxels"] = m["voxels"] + [[2, 2, 0, 0]]                                      # touches by an edge only
    assert check_one(m) == ["crumbs"]


def test_detached_large_piece():
    m = tiny(size=[5, 2, 2])
    m["voxels"] = m["voxels"] + [[x, y, z, 0] for x in (3, 4) for y in range(2) for z in range(2)]
    assert check_one(m) == ["connected"]


def test_ground_contact():
    assert check_one(tiny(origin=[1, -1, 1])) == ["ground"]                         # hangs one voxel up
    assert check_one(tiny(origin=[1, 1, 1])) == ["ground"]                          # sunk one voxel
    assert check_one(tiny(origin=[1, -1, 1], stance="air")) == []
    assert check_one(tiny(origin=[1, 1, 1], stance="air")) == ["ground"]


def test_top_heavy_model_would_fall_over():
    vox = [[0, 0, 0, 0]] + [[x, 1, 0, 0] for x in range(12)]
    assert check_one(tiny(size=[12, 2, 1], origin=[0, 0, 0], voxels=vox)) == ["ground"]


def test_standing_animal_needs_four_feet_down():
    legs = [[x, 0, z, 0] for x in (0, 2) for z in (0, 4)]
    body = [[x, 1, z, 0] for x in range(3) for z in range(5)]
    m = tiny(size=[3, 2, 5], origin=[1, 0, 2], kind="animal", stance="feet", voxels=legs + body)
    assert ck.check_model("wolf_stand", m) == []
    m["voxels"] = legs[:3] + body
    assert {r[1] for r in ck.check_model("wolf_stand", m)} == {"ground"}
    m["voxels"] = legs[:1] + body
    m["stance"] = "stride"
    m["size"] = [3, 2, 5]
    assert ck.check_model("wolf_walk_a", m) == []


def test_held_grip_must_be_at_the_tool():
    assert check_one(tiny(stance="held", kind="held", origin=[1, 1, 1])) == []
    assert check_one(tiny(stance="held", kind="held", origin=[9, 1, 1])) == ["ground"]


def test_missing_frame_and_missing_model():
    doc = copy.deepcopy(DOC)
    del doc["models"]["deer_walk_b"]
    del doc["models"]["scythe"]
    assert rules(doc) == ["frames", "required"]


def test_frame_volume_drift():
    doc = copy.deepcopy(DOC)
    doc["models"]["fox_walk_a"] = copy.deepcopy(doc["models"]["wolf_walk_a"])
    assert "frames" in rules(doc)


def test_assembly_must_rest_on_the_ground_in_one_piece():
    doc = copy.deepcopy(DOC)
    doc["assemblies"]["cart"][1]["at"] = [13, 7, 0]
    assert rules(doc) == ["assembly"]
    doc = copy.deepcopy(DOC)
    doc["assemblies"]["cart"][1]["at"] = [20, 8, 0]
    assert rules(doc) == ["assembly"]
    doc = copy.deepcopy(DOC)
    del doc["assemblies"]["wagon"]
    assert rules(doc) == ["assembly"]                                               # wagon parts left unused


# ---------------------------------------------------------------- sculpting primitives

def test_lines_and_limbs_are_face_connected():
    s = Sculpt({"a": ("#6b4a2c", "WOOD")})
    s.line((0.5, 0.5, 0.5), (6.5, 9.5, 4.5), "a")
    s.limb([[0], [0]], [(10.0, 9.0, 1), (15.0, 0.5, 1)], ["a"])
    s.line((6.5, 9.5, 4.5), (0.5, 9.5, 10.5), "a")
    assert len(components(set(s.cells))) == 1


def test_drop_crumbs_removes_small_pieces_only():
    s = Sculpt({"a": ("#6b4a2c", "WOOD")})
    s.box(0, 0, 0, 3, 3, 3, "a")
    s.put(9, 9, 9, "a")
    s.box(20, 0, 0, 21, 1, 1, "a")
    assert s.drop_crumbs() == 1 and len(s.pieces()) == 2


def test_mirror_symmetry_of_animals():
    for name in ("deer_stand", "stag_stand", "wolf_stand", "boar_stand", "fox_stand", "mule_stand", "crow_perch"):
        m = MODELS[name]
        cells = {(v[0] - m["origin"][0], v[1], v[2]) for v in m["voxels"]}
        assert {(-x, y, z) for (x, y, z) in cells} == cells, name


def test_render_writes_paletted_pngs(tmp_path):
    PIL = pytest.importorskip("PIL")
    from PIL import Image
    paths = ap.render(str(tmp_path))
    assert len(paths) == len(ap.SHEETS) + 1
    for p in paths:
        with Image.open(p) as im:
            assert im.mode == "P" and im.width > 200
