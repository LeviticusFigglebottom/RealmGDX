"""Tests for tools/gear_grids/gear_grids.py. Run: python3 -m pytest tools/gear_grids/tests -q"""
import copy
import importlib.util
import os

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("gear_grids", os.path.join(HERE, "..", "gear_grids.py"))
gg = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(gg)

DATA = gg.load_json(gg.GRIDS)
SPEC_ITEMS = {
    "arming_sword", "bastard_longsword", "falchion", "battle_axe", "great_dane_axe",
    "flanged_mace", "lucerne_warhammer", "ash_spear", "halberd", "rondel_dagger",
    "recurve_bow", "spell_staff", "buckler", "heater_shield", "kite_shield",
}


def _errors(data):
    return [r for r in gg.validate(data) if r[0] == "error"]


def test_all_spec_items_present():
    assert set(DATA["items"]) == SPEC_ITEMS


def test_shipped_grids_have_no_errors():
    assert _errors(DATA) == []


def test_spec_lengths():
    want = {"arming_sword": 14, "bastard_longsword": 17, "falchion": 14, "battle_axe": 13,
            "great_dane_axe": 20, "flanged_mace": 12, "lucerne_warhammer": 24, "ash_spear": 26,
            "halberd": 28, "rondel_dagger": 8, "recurve_bow": 18, "spell_staff": 24}
    for iid, n in want.items():
        item = DATA["items"][iid]
        assert item["length_vox"] == n
        assert len(item["rows"]) - item.get("trim_rows", 0) == n


def test_shield_sizes():
    for iid, wh in {"buckler": [7, 7], "heater_shield": [9, 12], "kite_shield": [11, 17]}.items():
        rows = DATA["items"][iid]["rows"]
        assert [len(rows[0]), len(rows)] == wh


def test_glow_cap_and_staff_glow():
    vox, _ = gg.expand(DATA["items"]["spell_staff"], DATA["legend"])
    assert sum(1 for c in vox.values() if c == "*") == 3


def test_thickness_rules():
    leg = DATA["legend"]
    sword, _ = gg.expand(DATA["items"]["arming_sword"], leg)
    assert {k[0] for k in sword if k[2] == 4} == {0, 1}          # guard 2 thick
    assert {k[0] for k in sword if k[2] == 8} == {0}             # blade 1 thick
    axe, _ = gg.expand(DATA["items"]["battle_axe"], leg)
    assert {k[0] for k in axe if k[1] == 4 and k[2] == 10} == {0, 1, 2}   # eye 3
    mace, _ = gg.expand(DATA["items"]["flanged_mace"], leg)
    head = [k for k in mace if 8 <= k[2] <= 11]
    assert max(k[0] for k in head) - min(k[0] for k in head) + 1 == 5     # 5 x 5 head
    luc, _ = gg.expand(DATA["items"]["lucerne_warhammer"], leg)
    assert {k[0] for k in luc if k[1] == 0 and k[2] == 18} == {0, 2}      # prongs


def test_trims_kept_out_of_volume():
    leg = DATA["legend"]
    vox, trims = gg.expand(DATA["items"]["rondel_dagger"], leg)
    assert trims == [(1, 8)]
    assert max(k[2] for k in vox) == 7
    vox, trims = gg.expand(DATA["items"]["recurve_bow"], leg)
    assert len(trims) == 14 and all(y == 5 for y, _ in trims)


def test_shield_back_and_relief():
    vox = gg.expand_shield(DATA["items"]["buckler"])
    assert {k for k in vox if k[2] == -1} == {(3, 2, -1), (3, 3, -1), (3, 4, -1)}
    assert vox[(3, 3, 1)] == "E"     # boss proud


def test_length_rule_catches_a_wrong_length():
    bad = copy.deepcopy(DATA)
    bad["items"]["arming_sword"]["rows"].insert(0, "..E..")
    bad["items"]["arming_sword"]["length_vox"] = 15
    msgs = [m for _, i, m in _errors(bad) if i == "arming_sword"]
    assert any("reach rule gives 14" in m for m in msgs)


def test_unknown_char_and_ragged_rows():
    bad = copy.deepcopy(DATA)
    bad["items"]["falchion"]["rows"][0] = ".EZ.."
    bad["items"]["halberd"]["rows"][0] = "....E."
    errs = {i: m for _, i, m in _errors(bad)}
    assert "legend" in errs["falchion"]
    assert "widths" in errs["halberd"]


def test_one_hand_blade_cap():
    bad = copy.deepcopy(DATA)
    bad["items"]["arming_sword"]["rows"][3] = "EEFs."
    assert any("one-handed cap" in m for _, i, m in _errors(bad) if i == "arming_sword")


def test_glow_cap():
    bad = copy.deepcopy(DATA)
    bad["items"]["spell_staff"]["rows"][4] = ".K*K."
    assert any("glow voxels" in m for _, i, m in _errors(bad) if i == "spell_staff")


def test_pivot_in_air_is_an_error():
    bad = copy.deepcopy(DATA)
    bad["items"]["ash_spear"]["markers"]["pivot"] = [0, 3.5]
    assert any("pivot" in m for _, i, m in _errors(bad) if i == "ash_spear")


def test_export_is_current_and_round_trips():
    out = gg.export_volumes(DATA)
    with open(gg.VOLUMES, encoding="utf-8") as f:
        assert f.read() == gg.dump(out), "run: python3 tools/gear_grids/gear_grids.py export"
    sword = out["items"]["arming_sword"]
    vox, _ = gg.expand(DATA["items"]["arming_sword"], DATA["legend"])
    assert len(sword["voxels"]) == len(vox)
    for x, y, z, mi in sword["voxels"]:
        assert sword["materials"][mi]["char"] == vox[(x, y, z)]
    assert all(min(v[a] for v in out["items"]["buckler"]["voxels"]) >= 0 for a in range(3))


def test_every_role_resolves_for_every_tier():
    resolve = gg.load_palettes()
    for iid, item in DATA["items"].items():
        vox, _ = gg.expand(item, DATA["legend"])
        for tier in DATA["role_ramps"]["tiers"]:
            for c in set(vox.values()):
                h = gg.color_of(DATA, item, c, tier, resolve)
                assert h.startswith("#") and len(h) == 7, (iid, tier, c)


def test_render_smoke(tmp_path):
    path = gg.render_all(DATA, str(tmp_path), "steel", 4)
    assert os.path.getsize(path) > 1000
