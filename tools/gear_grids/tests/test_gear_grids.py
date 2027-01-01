"""Tests for the parametric voxel gear: the forge's ops and mesher, the shipped forms, the export."""
import base64
import copy
import json
import math
import os
import sys

import numpy as np
import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import gear_facets  # noqa: E402
import gear_forge as forge  # noqa: E402
import gear_grids as gg  # noqa: E402

WEAPONS = {"arming_sword", "bastard_longsword", "falchion", "battle_axe", "great_dane_axe", "flanged_mace",
           "lucerne_warhammer", "ash_spear", "halberd", "rondel_dagger", "recurve_bow", "spell_staff"}
# 2026-12-21: a model for every row of weapons.json and shields.json that is a thing one holds
ARMOURY = {"great_sword", "rapier", "chopper", "belt_knife", "stiletto", "sickle", "parrying_dagger", "hatchet", "war_pick", "woodaxe",
           "club", "flail", "warhammer", "maul", "quarterstaff", "boar_spear", "glaive", "pitchfork", "billhook", "knuckles",
           "shortbow", "longbow", "crossbow", "sling", "throwing_knife", "javelin", "throwing_axe", "sling_stone", "oil_flask", "casting_net"}
YARD = {"waster"}                 # no row of its own: what a drill yard lends (ValleyGear.lend_practice_arms, AiProps)
TOOLS = {"poker", "broom", "pail", "lantern", "basket", "ladle", "sack"}         # in working hands, no arms (AiProps.FIT)
SHIELDS = {"buckler", "heater_shield", "kite_shield", "round_shield", "tower_shield", "barrel_lid", "plank_door"}
BOWS = ("recurve_bow", "shortbow", "longbow")


@pytest.fixture(scope="module")
def data():
    return gg.load_json(gg.FORMS)


@pytest.fixture(scope="module")
def volumes():
    return gg.load_json(gg.VOLUMES)


def errors(data):
    return [r for r in gg.validate(data) if r[0] == "error"]


def only(data, *names):
    d = {k: v for k, v in data.items() if k != "items"}
    d["items"] = {n: copy.deepcopy(data["items"][n]) for n in names}
    return d


def width(m, g, z, axis=1):
    """Extent in cm along an axis of the slice at height z."""
    k = int((z - m["origin"][2]) / g)
    sl = np.argwhere(m["cells"][:, :, k] != 0)
    return (sl[:, axis].max() - sl[:, axis].min() + 1) * g


# --- the mesher ---

def rebuild(qs, shape):
    """The voxel faces covered by a quad list: {(x, y, z, face): (material, count)}."""
    ax = {0: (1, 2), 1: (1, 2), 2: (0, 2), 3: (0, 2), 4: (0, 1), 5: (0, 1)}
    out = {}
    for x, y, z, w, h, f, m, _ in qs:
        a, b = ax[f]
        for i in range(w):
            for j in range(h):
                p = [x, y, z]
                p[a] += i
                p[b] += j
                assert (p[0], p[1], p[2], f) not in out, "a face is covered twice"
                out[(p[0], p[1], p[2], f)] = m
    return out


def test_quads_cover_every_open_face_once(data):
    m, _ = gg.cut_item(data["items"]["battle_axe"], "steel", facets=False)
    v = m["cells"]
    got = rebuild(m["quads"], v.shape)
    pad = np.pad(v, 1)
    want = {}
    for f, d in enumerate([(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]):
        for x, y, z in np.argwhere(v != 0):
            if pad[x + 1 + d[0], y + 1 + d[1], z + 1 + d[2]] == 0:
                want[(x, y, z, f)] = v[x, y, z]
    assert got == want


def test_merging_pays(data):
    m, _ = gg.cut_item(data["items"]["arming_sword"], "steel", facets=False)
    assert len(m["quads"]) < 0.5 * len(rebuild(m["quads"], m["cells"].shape))


def test_pack_round_trips():
    rows = [[1, 2, 3, 4, 5, 0, 6, 255], [200, 0, 9, 1, 1, 5, 0, 27]]
    raw = base64.b64decode(forge.pack(rows))
    assert len(raw) == 16
    assert [list(raw[i:i + 8]) for i in (0, 8)] == rows


# --- the faceted parts ---

def test_blade_facets_close_on_a_true_edge_and_point(data):
    item = data["items"]["arming_sword"]
    m, _ = gg.cut_item(item, "steel")
    pts = np.vstack([p for p, i in m["facets"] if m["mats"][i - 1][0] == "blade"])
    tip = pts[pts[:, 2].argmax()]
    assert tip[2] == pytest.approx(item["markers"]["Tip"][1]) and abs(tip[0]) < 0.1
    z = next(p for p in item["parts"] if p["name"] == "blade")["w"][1][0]   # the second width station (was 46 cm)
    at = pts[np.abs(pts[:, 2] - z) < 1e-6]
    assert abs(at[at[:, 1].argmin()][0]) < 1e-6, "the edge must be sharp"
    assert 0.9 < np.ptp(at[:, 0]) < 1.7


def test_facets_face_outward(data):
    """The volume under the faces of a closed faceted part is positive (signed tetrahedra)."""
    form = {"parts": [{"op": "loft", "role": "wood", "r": [[0, 2, 2], [10, 2, 2]], "s": {"k": "grain", "s": [0, 1]}}]}
    m = forge.cut(form, "steel", 1.0417, [[-4, -4, -1], [4, 4, 11]])
    vol = 0.0
    for p, _ in m["facets"]:
        for a, b, c in ((0, 1, 2), (0, 2, 3)):
            vol += np.dot(p[a], np.cross(p[b], p[c])) / 6
    assert 100 < vol < 140


def test_earclip_covers_a_concave_outline():
    q = np.array([[0, 0], [4, 0], [4, 4], [2, 1], [0, 4]], float)
    tris = gear_facets.earclip(q)
    area = sum(abs((q[b] - q[a])[0] * (q[c] - q[a])[1] - (q[b] - q[a])[1] * (q[c] - q[a])[0]) / 2 for a, b, c in tris)
    assert len(tris) == 3 and area == pytest.approx(10.0)


# --- the shipped forms ---

def test_all_items_present(data):
    assert set(data["items"]) == WEAPONS | ARMOURY | YARD | SHIELDS | TOOLS | {"arrow", "bolt", "quiver"}


def test_every_row_has_a_model(data):
    """Only bare and gauntleted fists need none."""
    def rows(o):
        if isinstance(o, dict):
            if str(o.get("id", ""))[:4] in ("wpn.", "shd."):
                yield o["id"]
            for v in o.values():
                yield from rows(v)
        elif isinstance(o, list):
            for v in o:
                yield from rows(v)
    want = set(rows(gg.load_json(gg.WEAPONS))) | set(rows(gg.load_json(gg.SHIELDS)))
    have = {it.get("data_row") for it in data["items"].values()}
    assert want - have == {"wpn.unarmed.fists", "wpn.unarmed.gauntlet"}


def test_grips_match_the_family_the_stances_were_fitted_to(data):
    def spread(n):
        m = data["items"][n]["markers"]
        return m["GripL"][1] - m["pivot"][1]
    for new, old in {"great_sword": "bastard_longsword", "woodaxe": "great_dane_axe", "maul": "great_dane_axe", "warhammer": "lucerne_warhammer",
                     "quarterstaff": "spell_staff", "boar_spear": "ash_spear", "glaive": "halberd", "pitchfork": "ash_spear", "billhook": "halberd"}.items():
        assert spread(new) == pytest.approx(spread(old)), new
        assert data["items"][new]["markers"]["pivot"] == data["items"][old]["markers"]["pivot"], new


def test_a_flail_is_as_long_as_haft_and_chain(data):
    d = only(data, "flail")
    d["items"]["flail"]["hang_cm"] -= 6
    text = " ".join(e[2] for e in errors(d))
    assert "the top is at" in text and "haft and chain end" in text


def test_new_items_say_how_they_are_held(data, volumes):
    for name in ARMOURY | YARD:
        it = volumes["items"][name]
        assert it["family"] and it["hands"] in (1, 2), name
        assert ("GripL" in it["markers"]) == (it["hands"] == 2 and it["kind"] != "bow" and name != "crossbow"), name


def test_shipped_forms_have_no_errors(data):
    assert errors(data) == []


def test_blades_taper_and_are_thin(data):
    # Heights in cm along each blade: low, middle, near the tip (the dagger's blade now ends at 51 cm).
    for name, zs in {"arming_sword": (36, 60, 80), "bastard_longsword": (48, 80, 104), "rondel_dagger": (30, 41, 50.3)}.items():
        m, g = gg.cut_item(data["items"][name], "steel", facets=False)
        w = [width(m, g, z) for z in zs]
        assert w[0] > w[1] > w[2], (name, w)
        assert width(m, g, zs[1], 0) <= gg.MAX_BLADE_THICK, name


def test_axe_bits_thin_to_the_edge(data):
    for name, z in {"battle_axe": 70, "great_dane_axe": 112}.items():
        m, g = gg.cut_item(data["items"][name], "steel", facets=False)
        k = int((z - m["origin"][2]) / g)
        sl = m["cells"][:, :, k] != 0
        ys = np.where(sl.any(0))[0]
        edge = sl[:, ys[0]].sum()
        socket = sl.sum(0).max()
        assert edge == 1 and socket >= 4, (name, edge, socket)


def test_tiers_look_different(data):
    resolve = gg.load_palettes()
    for name in WEAPONS | ARMOURY | YARD | SHIELDS:
        looks = set()
        for tier in data["role_ramps"]["tiers"]:
            m, _ = gg.cut_item(data["items"][name], tier)
            looks.add(tuple(gg.color_of(data, data["items"][name], r, s, tier, resolve) for r, s in m["mats"]))
        assert len(looks) == 5, name


@pytest.mark.parametrize("name", BOWS)
def test_bow_limbs_keep_their_length_and_the_string_holds_them(data, name):
    b = data["items"][name]["bow"]
    lengths, nocks = [], []
    for t in (0.0, 0.5, 1.0):
        line, nock, ny = forge.bow_limb(t, b)
        lengths.append(float(np.linalg.norm(np.diff(np.array(line), axis=0), axis=1).sum()))
        nocks.append(ny)
        rods, pt = forge.bow_string(data["items"][name], t)
        assert rods[0][1] == pt == rods[1][0]
    assert max(lengths) - min(lengths) < 0.02 * lengths[0]
    assert nocks[0] < nocks[1] < nocks[2] and nocks[2] - nocks[0] > 20


def test_shields_have_a_boss_and_bend_round_the_arm(data):
    for name in ("heater_shield", "kite_shield", "round_shield", "tower_shield"):
        m, g = gg.cut_item(data["items"][name], "steel", facets=False)
        v = m["cells"]
        front = [np.where(v[x, v.shape[1] // 2] != 0)[0].max() for x in (2, v.shape[0] // 2)]
        assert front[1] > front[0], name


# --- the rules catch what they are for ---

def test_length_rule(data):
    d = only(data, "falchion")
    d["items"]["falchion"]["length_vox"] += 1
    assert any("asks for" in e[2] for e in errors(d))


def test_loose_voxels(data):
    d = only(data, "falchion")
    d["items"]["falchion"]["parts"].append({"name": "loose", "op": "box", "role": "dark", "x": [-1, 1], "y": [-9, -7], "z": [10, 12], "s": 1})
    assert any("touch nothing" in e[2] for e in errors(d))


def test_fat_grip(data):
    d = only(data, "falchion")
    d["items"]["falchion"]["parts"].append({"name": "fat", "op": "loft", "role": "leather", "r": [[8, 3.6, 3.6], [24, 3.6, 3.6]], "s": 1})
    assert any("a hand closes on" in e[2] for e in errors(d))


def test_unknown_role_and_op(data):
    d = only(data, "falchion", "arming_sword")
    d["items"]["falchion"]["parts"][0]["op"] = "knit"
    d["items"]["arming_sword"]["parts"][0]["role"] = "cheese"
    text = " ".join(e[2] for e in errors(d))
    assert "knit" in text and "cheese" in text


def test_written_out_ramp():
    resolve = gg.load_palettes()
    assert resolve("#AABBCC #112233") == ["#aabbcc", "#112233"]
    with pytest.raises(KeyError):
        resolve("metal.unobtainium")


# --- the export ---

def test_export_is_current(data):
    with open(gg.VOLUMES, encoding="utf-8") as f:
        assert f.read() == gg.dump(gg.export_volumes(data))


def test_export_fields(volumes):
    assert volumes["version"] == 3
    for name, it in volumes["items"].items():
        assert set(it["tiers"]) == set(volumes["tiers"])
        n = len(it["tiers"]["steel"])
        assert n == (9 if it["kind"] == "bow" else 1), name
        for keys in it["tiers"].values():
            for k in keys:
                m = it["meshes"][k]
                raw = base64.b64decode(m["quads"])
                assert len(raw) == 8 * m["count"]
                assert max(raw[6::8], default=0) < len(it["materials"])
                fac = np.frombuffer(base64.b64decode(m["facets"]), "<i2").reshape(-1, 13)
                assert len(fac) == m["facet_count"] and (len(fac) == 0 or fac[:, 12].max() < len(it["materials"]))
        for mat in it["materials"]:
            assert set(mat["colors"]) == set(volumes["tiers"])
            assert mat["surface"] in ("METAL", "WOOD", "CLOTH", "STONE", "GLASS", "MATTE")


def test_export_markers_are_metres_from_the_pivot(data, volumes):
    it = volumes["items"]["arming_sword"]
    src = data["items"]["arming_sword"]["markers"]
    k = data["scale"]
    assert 1.10 <= k <= 1.15                   # the owner, 2026-12-17: slightly larger than life
    assert it["markers"]["Tip"] == pytest.approx([0, (src["Tip"][0] - src["pivot"][0]) * k / 100, (src["Tip"][1] - src["pivot"][1]) * k / 100])
    assert it["cell_m"] == pytest.approx(data["items"]["arming_sword"]["cell_m"] * k, abs=1e-6)
    for name in BOWS:
        bow = volumes["items"][name]
        assert len(bow["strings"]) == len(bow["nocks"]) == 9


def test_only_the_staff_glows(volumes):
    for name, it in volumes["items"].items():
        assert any(m["glow"] for m in it["materials"]) == (name == "spell_staff"), name


def test_dump_is_json(data):
    obj = gg.export_volumes(only(data, "arrow"))
    assert json.loads(gg.dump(obj)) == json.loads(json.dumps(obj))


def test_render_smoke(data, tmp_path):
    path = gg.render_all(data, str(tmp_path), scale=1.5, only={"arming_sword", "buckler"})
    assert os.path.getsize(path) > 1000
    assert math.isfinite(gg.VOX)
