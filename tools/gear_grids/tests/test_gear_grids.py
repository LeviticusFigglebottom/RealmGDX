"""Tests for tools/gear_grids/gear_grids.py. Run: python3 -m pytest tools/gear_grids/tests -q"""
import copy
import importlib.util
import os
import re

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("gear_grids", os.path.join(HERE, "..", "gear_grids.py"))
gg = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(gg)

DATA = gg.load_json(gg.GRIDS)
LEG = DATA["legend"]
SPEC_ITEMS = {
    "arming_sword", "bastard_longsword", "falchion", "battle_axe", "great_dane_axe",
    "flanged_mace", "lucerne_warhammer", "ash_spear", "halberd", "rondel_dagger",
    "recurve_bow", "spell_staff", "buckler", "heater_shield", "kite_shield",
}
ITEMS = SPEC_ITEMS | {"arrow"}
TIERS = ["iron", "steel", "bronze", "silvered", "masterwork_gilt"]
HEX = re.compile(r"^#[0-9a-f]{6}$")


def _errors(data):
    return [r for r in gg.validate(data) if r[0] == "error"]


def _vox(iid, frame=None):
    return gg.expand(DATA["items"][iid], LEG, frame)[0]


def test_all_items_present():
    assert set(DATA["items"]) == ITEMS


def test_shipped_grids_have_no_errors():
    assert _errors(DATA) == []


def test_spec_lengths():
    want = {"arming_sword": 14, "bastard_longsword": 17, "falchion": 14, "battle_axe": 13,
            "great_dane_axe": 20, "flanged_mace": 12, "lucerne_warhammer": 24, "ash_spear": 26,
            "halberd": 28, "rondel_dagger": 8, "recurve_bow": 18, "spell_staff": 24, "arrow": 9}
    for iid, n in want.items():
        item = DATA["items"][iid]
        assert item["length_vox"] == n
        assert len(item["rows"]) - item.get("trim_rows", 0) == n
        assert max(k[2] for k in _vox(iid)) == n - 1 and min(k[2] for k in _vox(iid)) == 0


def test_shield_sizes():
    for iid, wh in {"buckler": [7, 7], "heater_shield": [9, 12], "kite_shield": [11, 17]}.items():
        rows = DATA["items"][iid]["rows"]
        assert [len(rows[0]), len(rows)] == wh


def test_glow_cap_and_staff_glow():
    assert sum(1 for c in _vox("spell_staff").values() if c == "*") == 3


# --- silhouettes -----------------------------------------------------------

def test_swords_have_fuller_guard_grip_pommel():
    for iid, blade_w, guard_w in (("arming_sword", 3, 5), ("bastard_longsword", 3, 7)):
        vox = _vox(iid)
        item = DATA["items"][iid]
        base = int(item["markers"]["Base"][1])
        guard_z = base - 1
        fuller = {k for k, c in vox.items() if c == "F"}
        assert len(fuller) >= 6 and {k[0] for k in fuller} == {1}       # one dark centre line...
        assert not any((0, k[1], k[2]) in vox or (2, k[1], k[2]) in vox for k in fuller)   # ...seen from both flats
        guard = {k[1] for k, c in vox.items() if k[2] == guard_z and LEG[c]["role"] == "fitting"}
        blade = {k[1] for k in vox if k[2] == base + 2}
        assert len(guard) == guard_w and len(blade) == blade_w and guard_w > blade_w
        assert all(LEG[c]["role"] == "leather" or c == "b" for k, c in vox.items() if 0 < k[2] < guard_z)
        assert {LEG[c]["role"] for k, c in vox.items() if k[2] == 0} == {"fitting"}
    assert DATA["items"]["bastard_longsword"]["length_vox"] > DATA["items"]["arming_sword"]["length_vox"]


def test_falchion_widens_and_is_clipped():
    vox = _vox("falchion")
    width = lambda z: len({k[1] for k, c in vox.items() if k[2] == z and LEG[c]["role"] == "blade"})
    assert [width(z) for z in (5, 7, 9, 13)] == [2, 3, 4, 1]
    assert DATA["items"]["falchion"]["markers"]["Tip"] == [0, 14.0]


def test_mace_head_is_flanged_in_plus_and_x():
    vox = _vox("flanged_mace")
    sec = {(k[0], k[1]): c for k, c in vox.items() if k[2] == 10}
    assert all(sec.get(p) == "E" for p in ((0, 2), (4, 2), (2, 0), (2, 4)))        # + flanges reach 2
    assert all(sec.get(p) == "E" for p in ((1, 1), (1, 3), (3, 1), (3, 3)))        # x flanges
    assert all(p not in sec for p in ((0, 0), (0, 4), (4, 0), (4, 4), (0, 1), (1, 0)))
    assert len({(k[0], k[1]) for k in vox if k[2] == 11}) < len(sec)               # tapers
    assert len({(k[0], k[1]) for k in vox if k[2] == 8}) < len(sec)


def test_pole_heads_are_different_and_three_thick():
    luc = _vox("lucerne_warhammer")
    assert {k[0] for k in luc if k[1] == 0 and k[2] in (18, 20)} == {0, 2}         # four prongs at the corners
    assert (1, 0, 19) not in luc and luc[(1, 6, 18)] == "E"                        # beak droops
    hal = _vox("halberd")
    assert hal[(1, 4, 27)] == "E" and hal[(1, 6, 21)] == "E" and hal[(1, 0, 22)] == "E"   # spike, fluke, blade
    for iid in ("battle_axe", "great_dane_axe", "halberd", "lucerne_warhammer"):
        lo, hi = DATA["items"][iid]["head_rows"]
        head = [k for k in _vox(iid) if lo <= k[2] <= hi]
        assert max(k[0] for k in head) - min(k[0] for k in head) + 1 == 3
    axe, dane = _vox("battle_axe"), _vox("great_dane_axe")
    assert (1, 0, 7) in axe and (1, 3, 8) not in axe                               # beard hangs clear of the haft
    assert sum(1 for c in dane.values() if LEG[c]["role"] == "blade") > sum(1 for c in axe.values() if LEG[c]["role"] == "blade")


def test_spear_leaf_and_staff_cage():
    spear = _vox("ash_spear")
    assert {k[0] for k in spear if k[1] == 1 and k[2] == 22} == {0, 1, 2}          # raised midrib
    assert spear[(1, 0, 22)] == "E" and spear[(1, 2, 22)] == "E"
    staff = _vox("spell_staff")
    assert {c for k, c in staff.items() if k[2] >= 20} == {"K", "C", "*"}
    assert all(k[0] == 1 for k, c in staff.items() if c == "*")
    assert not any((x, 2, z) in staff for x in (0, 2) for z in (20, 21, 22))       # the glow shows on both flats
    assert len({k[0] for k in staff if k[2] == 20}) == 3                           # the cage is not flat
    assert len({k[1] for k in staff if 2 <= k[2] <= 18}) == 3                      # the haft drifts


def test_arrow():
    vox = _vox("arrow")
    assert vox[(0, 1, 8)] == "E" and {k[1] for k in vox if k[2] == 0} == {0, 1, 2}
    assert all(LEG[c]["role"] == "yew" for k, c in vox.items() if k[1] == 1 and k[2] < 8)
    assert DATA["items"]["arrow"]["markers"]["pivot"] == [1, 0.0]


# --- trims and bow frames ----------------------------------------------------

def test_trims_kept_out_of_volume():
    vox, trims = gg.expand(DATA["items"]["rondel_dagger"], LEG)
    assert trims == [(1, 8)]
    assert max(k[2] for k in vox) == 7
    cells = gg.trim_cells(DATA["items"]["rondel_dagger"], LEG)
    assert cells == {(3, 3, 16): "E"}                # one half-cell on top of the blade voxel (1, 1, 7)


def test_bow_frames_and_string():
    bow = DATA["items"]["recurve_bow"]
    assert set(bow["frames"]) == {"half", "full"}
    nock_col = {None: 5, "half": 6, "full": 6}       # the tips flex +1 y when drawn
    nock_y = {None: 5, "half": 7.5, "full": 10}
    for frame in (None, "half", "full"):
        vox = _vox("recurve_bow", frame)
        assert max(k[1] for k in vox if k[2] == 16) == nock_col[frame]
        assert max(k[1] for k in vox if k[2] == 1) == nock_col[frame]
        assert gg.frame_item(bow, frame)["markers"]["StringNock"] == [nock_y[frame], 9.0]
        cells = gg.trim_cells(bow, LEG, frame)
        assert {k[0] for k in cells} == {1}                                      # one half-voxel thick, on the centre plane
        assert {k[2] for k in cells} == set(range(4, 32))                        # nock to nock, no gaps
        assert len(cells) == 28                                                  # one cell per half-row: two straight segments
        hy = [y for _, y, z in sorted(cells, key=lambda k: k[2])]
        assert hy[0] == hy[-1] == 2 * nock_col[frame] + 1
        assert max(hy) == int(2 * nock_y[frame] + 1) and hy[13] == hy[14] == max(hy)
        assert hy[:14] == sorted(hy[:14]) and hy[14:] == sorted(hy[14:], reverse=True)
        assert not any((x // 2, y // 2, z // 2) in vox for x, y, z in cells)
    assert gg.trim_cells(bow, LEG)                                               # rest: a straight line
    assert len({k[1] for k in gg.trim_cells(bow, LEG)}) == 1


# --- shields -------------------------------------------------------------------

def test_shield_layers():
    buckler = gg.expand_shield(DATA["items"]["buckler"])
    assert {k for k in buckler if k[2] == -1} == {(3, 2, -1), (3, 3, -1), (3, 4, -1)}   # grip bar
    assert buckler[(3, 3, 2)] == "E"                                                     # domed boss
    assert all(LEG[buckler[(x, y, 0)]]["role"] == "blade"
               for (x, y, d) in buckler if d == 0 and any((x + dx, y + dy, 0) not in buckler
                                                          for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))))  # rim
    for iid in ("heater_shield", "kite_shield"):
        item = DATA["items"][iid]
        vox = gg.expand_shield(item)
        front = {(x, y): c for (x, y, d), c in vox.items() if d == 1}
        back = {(x, y): c for (x, y, d), c in vox.items() if d == 0}
        straps = {(x, y): c for (x, y, d), c in vox.items() if d == -1}
        assert set(front) == set(back)                                           # the board is 2 deep everywhere
        assert {LEG[c]["role"] for c in back.values()} <= {"oak", "fitting"}     # the back is wood, not paint
        assert sum(1 for c in back.values() if LEG[c]["role"] == "oak") > len(back) // 2
        assert {LEG[c]["role"] for c in front.values()} >= {"field", "charge", "fitting"}
        assert {LEG[c]["role"] for c in straps.values()} == {"leather"}
        ys = sorted({y for _, y in straps})
        assert len(ys) == 2                                                      # two enarmes
        sx, sy = item["markers"]["StrapCenter"]
        assert sy == (ys[0] + ys[1]) / 2 and min(x for x, _ in straps) <= sx <= max(x for x, _ in straps)
        rim = {p for p in front if any((p[0] + dx, p[1] + dy) not in front for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
        assert all(LEG[front[p]]["role"] == "fitting" for p in rim)
    heater = gg.expand_shield(DATA["items"]["heater_shield"])
    assert max(k[2] for k in heater) - min(k[2] for k in heater) + 1 == 3        # straps + 2-deep board, nothing proud


# --- the checker catches mistakes ------------------------------------------------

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
    bad["items"]["arming_sword"]["rows"][3] = "EEFSS"
    assert any("one-handed cap 3" in m for _, i, m in _errors(bad) if i == "arming_sword")
    bad = copy.deepcopy(DATA)
    bad["items"]["falchion"]["blade_cap"] = 5
    assert any("blade_cap 5" in m for _, i, m in _errors(bad) if i == "falchion")
    bad = copy.deepcopy(DATA)
    del bad["items"]["falchion"]["blade_cap"]
    assert any("one-handed cap 3" in m for _, i, m in _errors(bad) if i == "falchion")


def test_glow_cap():
    bad = copy.deepcopy(DATA)
    bad["items"]["spell_staff"]["rows"][4] = "KB*BK"
    assert any("glow voxels" in m for _, i, m in _errors(bad) if i == "spell_staff")


def test_pivot_in_air_is_an_error():
    bad = copy.deepcopy(DATA)
    bad["items"]["ash_spear"]["markers"]["pivot"] = [0, 3.5]
    assert any("pivot" in m for _, i, m in _errors(bad) if i == "ash_spear")
    bad = copy.deepcopy(DATA)
    bad["items"]["buckler"]["markers"]["pivot"] = [0, 0, -1]
    assert any("pivot" in m for _, i, m in _errors(bad) if i == "buckler")


def test_floating_voxels_and_bad_layers_are_errors():
    bad = copy.deepcopy(DATA)
    bad["items"]["halberd"]["rows"][3] = "E...S.."
    bad["items"]["halberd"]["rows"][4] = ".SsKK.."
    assert any("face-connected" in m for _, i, m in _errors(bad) if i == "halberd")
    bad = copy.deepcopy(DATA)
    bad["items"]["heater_shield"]["layers"]["straps"][11] = "L........"
    assert any("no board in front" in m for _, i, m in _errors(bad) if i == "heater_shield")
    bad = copy.deepcopy(DATA)
    del bad["items"]["kite_shield"]["markers"]["StrapCenter"]
    del bad["items"]["heater_shield"]["layers"]["back"]
    errs = {i: m for _, i, m in _errors(bad)}
    assert "StrapCenter" in errs["kite_shield"] and "layers.back" in errs["heater_shield"]
    bad = copy.deepcopy(DATA)
    bad["items"]["flanged_mace"]["sections"][0]["rows"] = ["..s.."]
    assert any("sections[0]" in m for _, i, m in _errors(bad) if i == "flanged_mace")


def test_string_must_end_on_the_marker_and_miss_the_limbs():
    bad = copy.deepcopy(DATA)
    bad["items"]["recurve_bow"]["frames"]["full"]["markers"]["StringNock"] = [9, 9.0]
    assert any("frame full" in m and "StringNock" in m for _, i, m in _errors(bad) if i == "recurve_bow")
    bad = copy.deepcopy(DATA)
    bad["items"]["recurve_bow"]["string"]["nocks"] = [[4, 16.0], [4, 2.0]]
    bad["items"]["recurve_bow"]["string"]["nock_point"] = [4, 9.0]
    bad["items"]["recurve_bow"]["markers"]["StringNock"] = [4, 9.0]
    assert any("inside voxel" in m for _, i, m in _errors(bad) if i == "recurve_bow")


# --- export schema (game/rig/gear/voxel_gear.gd depends on exactly this) -------------

OUT = gg.export_volumes(DATA)
SURFACES = {"METAL", "WOOD", "CLOTH", "STONE", "GLASS", "MATTE"}


def test_export_is_current():
    with open(gg.VOLUMES, encoding="utf-8") as f:
        assert f.read() == gg.dump(OUT), "run: python3 tools/gear_grids/gear_grids.py export"
    with open(gg.VOLUMES, "rb") as f:
        assert b"\r\n" not in f.read()


def test_export_top_level():
    assert OUT["version"] == 2 and OUT["id"] == "voxel_gear_volumes"
    assert "game/rig/gear/voxel_gear.gd" in OUT["status"] and "game/rig/gear/voxel_gear.gd" in OUT["doc"]
    assert "grid units" in OUT["doc"] and "HALF-voxel" in OUT["doc"]
    assert OUT["tiers"] == TIERS and set(OUT["surfaces"]) == SURFACES
    assert OUT["voxel_m"] == 0.0625 and OUT["trim_voxel_m"] == 0.03125
    assert OUT["trim_offset_vox"] == [-0.25, -0.25, 0.0]
    assert set(OUT["items"]) == ITEMS


def test_export_item_fields():
    for iid, e in OUT["items"].items():
        assert {"kind", "axes", "size", "markers", "socket", "materials", "voxels", "trim"} <= set(e), iid
        assert "trim_1_32" not in e
        assert isinstance(e["trim"], list)
        assert ("frames" in e) == (iid == "recurve_bow")
        n = len(e["materials"])
        frames = [e] + list(e.get("frames", {}).values())
        for fr in frames:
            assert fr["voxels"] and len({tuple(v[:3]) for v in fr["voxels"]}) == len(fr["voxels"]), iid
            for x, y, z, mi in fr["voxels"]:
                assert 0 <= x < fr["size"][0] and 0 <= y < fr["size"][1] and 0 <= z < fr["size"][2] and 0 <= mi < n, iid
            for x, y, z, mi in fr["trim"]:
                assert 0 <= x < 2 * fr["size"][0] and 0 <= y < 2 * fr["size"][1] and 0 <= z < 2 * fr["size"][2] and 0 <= mi < n, iid
        used = {v[3] for fr in frames for v in fr["voxels"] + fr["trim"]}
        assert used == set(range(n)), iid                                         # no unused material
    assert [iid for iid, e in OUT["items"].items() if e["trim"]] == ["rondel_dagger", "recurve_bow"]


def test_export_materials_surface_and_colors():
    want = {"blade": "METAL", "dark": "METAL", "fitting": "METAL", "wood": "WOOD", "yew": "WOOD", "oak": "WOOD",
            "leather": "WOOD", "cord": "CLOTH", "field": "CLOTH", "charge": "CLOTH", "trim": "CLOTH",
            "horn": "STONE", "crystal": "GLASS", "glow": "MATTE"}
    seen = set()
    for iid, e in OUT["items"].items():
        for m in e["materials"]:
            assert set(m) == {"char", "role", "shade", "glow", "surface", "colors"}, iid
            assert m["surface"] == want[m["role"]] and m["surface"] in SURFACES
            assert list(m["colors"]) == TIERS
            assert all(HEX.match(h) for h in m["colors"].values()), (iid, m)
            seen.add(m["role"])
    assert seen == set(want)                                                      # every role is exercised


def test_export_colors_resolve_ramps_variants_and_overrides():
    mat = lambda iid, ch: next(m for m in OUT["items"][iid]["materials"] if m["char"] == ch)
    pal = gg.load_json(gg.PALETTES)["ramps"]
    # The feel pass dulled the kit: steel and iron blades take the /grey variant, their fittings tarnished
    # pewter and scaled iron (no brass); the heater's rim is blackened and its field the weathered shade.
    e = mat("arming_sword", "E")["colors"]
    assert e["steel"] == pal["metal.steel"]["variants"]["grey"][0] and e["iron"] == pal["metal.iron"]["variants"]["grey"][0]
    assert e["silvered"] == pal["metal.silver"]["hex"][0] and e["masterwork_gilt"] == pal["metal.steel"]["hex"][0]
    assert mat("arming_sword", "F")["colors"]["steel"] == pal["metal.steel"]["variants"]["grey"][3]
    k = mat("battle_axe", "K")["colors"]
    assert k["steel"] == pal["metal.steel"]["variants"]["blackened"][1]            # the /blackened variant
    assert k["bronze"] == pal["metal.bronze"]["hex"][1]
    b = mat("arming_sword", "B")["colors"]
    assert b["steel"] == pal["metal.silver"]["variants"]["tarnish"][1]
    assert mat("arming_sword", "G")["colors"]["steel"] == pal["metal.silver"]["variants"]["tarnish"][0]
    assert mat("arming_sword", "b")["colors"]["iron"] == pal["metal.iron"]["variants"]["scaled"][2]
    assert b["masterwork_gilt"] == pal["metal.gold"]["hex"][1] and b["silvered"] == pal["metal.silver"]["hex"][1]
    resolve = gg.load_palettes()
    assert resolve("world:brass")[:2] == ["#c49c4a", "#9a7632"]                   # world: ramps, stored dark to light, come back lit first
    assert mat("heater_shield", "n")["colors"]["steel"] == "#6c261c"              # people:madder shade 2 (weathered)
    assert mat("heater_shield", "g")["colors"]["iron"] == "#b5a78a"               # role_overrides: people:undyed shade 1
    assert mat("heater_shield", "B")["colors"]["steel"] == pal["metal.steel"]["variants"]["blackened"][1]  # fitting -> dark
    assert mat("kite_shield", "n")["colors"]["steel"] == "#1e264c"                # role_overrides: people:indigo, shade 2
    assert mat("kite_shield", "u")["colors"]["steel"] == "#cfc2a4"                # people:undyed shade 0
    assert mat("kite_shield", "B")["colors"]["steel"] == pal["metal.steel"]["variants"]["blackened"][1]   # fitting -> dark
    assert mat("heater_shield", "O")["colors"]["steel"] == pal["wood.oak"]["hex"][1]
    assert mat("spell_staff", "*")["colors"]["steel"] == pal["glow.storm"]["hex"][0]
    assert mat("spell_staff", "*")["glow"] is True
    assert mat("recurve_bow", "H")["colors"]["steel"] == pal["bone"]["hex"][2]
    assert mat("rondel_dagger", "E")["colors"]["steel"] == pal["metal.steel"]["variants"]["grey"][0]   # the trim point is blade steel


def test_shade_clamps_to_the_ramp_length():
    data = copy.deepcopy(DATA)
    data["legend"]["*"]["shade"] = 7
    out = gg.export_volumes(data)
    m = next(m for m in out["items"]["spell_staff"]["materials"] if m["char"] == "*")
    assert m["colors"]["steel"] == gg.load_json(gg.PALETTES)["ramps"]["glow.storm"]["hex"][-1]


def test_missing_palette_group_fails_the_export():
    data = copy.deepcopy(DATA)
    data["role_ramps"]["fixed"]["field"] = "people:no_such_dye"
    with pytest.raises(KeyError, match="no_such_dye"):
        gg.export_volumes(data)
    data = copy.deepcopy(DATA)
    data["role_ramps"]["tiers"]["iron"]["fitting"] = "world:no_such_group"
    with pytest.raises(KeyError, match="no_such_group"):
        gg.export_volumes(data)
    data = copy.deepcopy(DATA)
    data["role_ramps"]["tiers"]["steel"]["dark"] = "metal.steel/no_such_variant"
    with pytest.raises(KeyError, match="no_such_variant"):
        gg.export_volumes(data)


def test_export_voxels_round_trip():
    for iid, e in OUT["items"].items():
        vox, _ = gg.expand(DATA["items"][iid], LEG)
        shift = 1 if e["kind"] == "shield" else 0                                # shields: z = depth + 1
        got = {(x, y, z - shift): e["materials"][mi]["char"] for x, y, z, mi in e["voxels"]}
        assert got == vox, iid


def test_export_trim_is_in_half_voxels():
    dagger = OUT["items"]["rondel_dagger"]
    assert [v[:3] for v in dagger["trim"]] == [[3, 3, 16]]
    assert dagger["materials"][dagger["trim"][0][3]]["char"] == "E"
    bow = OUT["items"]["recurve_bow"]
    linen = [i for i, m in enumerate(bow["materials"]) if m["role"] == "trim"]
    for fr in (bow, bow["frames"]["half"], bow["frames"]["full"]):
        assert len(fr["trim"]) == 28 and {v[3] for v in fr["trim"]} == set(linen) and {v[0] for v in fr["trim"]} == {1}
    assert {v[1] for v in bow["trim"]} == {11}
    assert max(v[1] for v in bow["frames"]["full"]["trim"]) == 21


def test_export_bow_frames():
    bow = OUT["items"]["recurve_bow"]
    assert list(bow["frames"]) == ["half", "full"]
    for name, fr in bow["frames"].items():
        assert set(fr) == {"size", "markers", "voxels", "trim"}
        assert fr["markers"]["pivot"] == bow["markers"]["pivot"]
        assert fr["voxels"] != bow["voxels"]
    assert bow["markers"]["StringNock"] == [5, 9.0]
    assert bow["frames"]["half"]["markers"]["StringNock"] == [7.5, 9.0]
    assert bow["frames"]["full"]["markers"]["StringNock"] == [10, 9.0]
    assert bow["frames"]["full"]["markers"]["StringNock"][0] - bow["markers"]["pivot"][0] == 8
    assert bow["size"] == [1, 6, 18] and bow["frames"]["full"]["size"] == [1, 11, 18]


def test_export_shields():
    sizes = {"buckler": [7, 7, 4], "heater_shield": [9, 12, 3], "kite_shield": [11, 17, 4]}
    for iid, size in sizes.items():
        e = OUT["items"][iid]
        assert e["size"] == size
        assert "z = depth + 1" in e["axes"] and all("z %d = " % z in e["axes"] for z in range(size[2]))
        assert min(v[2] for v in e["voxels"]) == 0
        assert "ShieldCenter" in e["markers"]
    assert OUT["items"]["buckler"]["markers"]["pivot"] == [3, 3, -1]
    assert OUT["items"]["heater_shield"]["markers"]["StrapCenter"] == [4, 6.5]
    assert OUT["items"]["kite_shield"]["markers"]["StrapCenter"] == [5, 9.5]
    for iid in ("heater_shield", "kite_shield"):
        e = OUT["items"][iid]
        role = lambda v: e["materials"][v[3]]["role"]
        assert {role(v) for v in e["voxels"] if v[2] == 0} == {"leather"}
        assert "oak" in {role(v) for v in e["voxels"] if v[2] == 1}
        assert "field" in {role(v) for v in e["voxels"] if v[2] == 2}
        assert "oak" in e["axes"] and "strap" in e["axes"]


def test_export_arrow():
    arrow = OUT["items"]["arrow"]
    assert arrow["kind"] == "arrow" and arrow["size"] == [1, 3, 9]
    assert arrow["markers"]["pivot"] == [1, 0.0]
    head = [v for v in arrow["voxels"] if v[2] == 8]
    assert len(head) == 1 and arrow["materials"][head[0][3]]["char"] == "E"


def test_every_role_resolves_for_every_tier():
    resolve = gg.load_palettes()
    for iid, item in DATA["items"].items():
        vox, _ = gg.expand(item, LEG)
        for tier in DATA["role_ramps"]["tiers"]:
            for c in set(vox.values()):
                h = gg.color_of(DATA, item, c, tier, resolve)
                assert h.startswith("#") and len(h) == 7, (iid, tier, c)


def test_render_smoke(tmp_path):
    path = gg.render_all(DATA, str(tmp_path), "steel", 4)
    assert os.path.getsize(path) > 1000
    assert os.path.exists(os.path.join(str(tmp_path), "recurve_bow_full.png"))
    assert os.path.exists(os.path.join(str(tmp_path), "heater_shield_back.png"))
    path = gg.render_all(DATA, str(tmp_path), "masterwork_gilt", 4, "gilt.png")
    assert path.endswith("gilt.png") and os.path.getsize(path) > 1000
