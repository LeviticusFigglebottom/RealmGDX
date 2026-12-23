"""Planted faults: each validator rule B01-B10 catches a fault planted in a copy of the shipped catacomb data."""
import copy
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import blueprint_lint as L  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))


def base_docs():
    play, props, kinds, files = L.load_docs(ROOT, "fantasy", [])
    return play, props, kinds, {"catacomb.json": copy.deepcopy(files["catacomb.json"])}


def rules_for(docs, where_has=""):
    ctx, _, _ = L.lint(ROOT, docs=docs)
    return {r for (r, w, m) in ctx.errors if where_has in w and not (r == "B08" and ("shared" in w or w != "catacomb" and ":" not in w))}


def bp(docs, bid):
    return [b for b in docs[3]["catacomb.json"]["blueprints"] if b["id"] == bid][0]


def test_shipped_catacomb_clean():
    assert rules_for(base_docs(), "catacomb") == set()


def test_b01_missing_key_and_unknown_prop():
    d = base_docs()
    del bp(d, "catacomb_family_vault")["variants"]
    assert "B01" in rules_for(d, "catacomb_family_vault")
    d = base_docs()
    bp(d, "catacomb_priest_cell")["props"].append({"prop": "no_such_prop", "at": [0.5, 0.5]})
    assert "B01" in rules_for(d, "catacomb_priest_cell")


def test_b02_point_outside():
    d = base_docs()
    bp(d, "catacomb_priest_cell")["loot"].append({"at": [1.3, 0.5], "kind": "x"})
    assert "B02" in rules_for(d, "catacomb_priest_cell")


def test_b03_low_ceiling_and_narrow_door():
    d = base_docs()
    bp(d, "catacomb_priest_cell")["size"]["h"] = [2.4, 3.0]
    assert "B03" in rules_for(d, "catacomb_priest_cell")
    d = base_docs()
    bp(d, "catacomb_priest_cell")["entrances"][0]["w"] = 1.0
    assert "B03" in rules_for(d, "catacomb_priest_cell")


def test_b04_fight_square_lost():
    d = base_docs()
    bp(d, "catacomb_ossuary_stacks")["props"].append({"prop": "sarcophagus", "at": [0.5, 0.5], "facing": "s"})
    assert "B04" in rules_for(d, "catacomb_ossuary_stacks")


def test_b05_entrance_walled_off():
    d = base_docs()
    b = bp(d, "catacomb_bell_room")  # a palisade across the room cuts the west door off from the main door
    b["props"] += [{"prop": "palisade", "at": [x / 10, 0.62]} for x in range(0, 11, 2)]
    assert "B05" in rules_for(d, "catacomb_bell_room")


def test_b06_prop_in_doorway():
    d = base_docs()
    bp(d, "catacomb_priest_cell")["props"].append({"prop": "crate", "at": [0.5, 0.95]})
    assert "B06" in rules_for(d, "catacomb_priest_cell")


def test_b07_overlap_and_wall():
    d = base_docs()
    bp(d, "catacomb_embalmers")["props"].append({"prop": "crate", "at": [0.5, 0.1]})
    assert "B07" in rules_for(d, "catacomb_embalmers")
    d = base_docs()
    bp(d, "catacomb_embalmers")["props"].append({"prop": "long_table", "at": [0.99, 0.5], "facing": "s"})
    assert "B07" in rules_for(d, "catacomb_embalmers")


def test_b08_purpose_without_blueprint():
    d = base_docs()
    d[3]["catacomb.json"]["programme"]["rooms"].append({"purpose": "scriptorium", "count": [0, 1], "zone": "mid", "roles": ["room"]})
    assert "B08" in rules_for(d, "catacomb")


def test_b09_bad_reuse_faction_and_near_pair():
    d = base_docs()
    d[3]["catacomb.json"]["programme"]["reuse"]["drowned"] = {"chapel": "pool"}
    assert "B09" in rules_for(d, "catacomb")
    d = base_docs()
    d[3]["catacomb.json"]["programme"]["near"].append(["chapel", "forge"])
    assert "B09" in rules_for(d, "catacomb")


def test_b10_cramped_boss():
    d = base_docs()
    bp(d, "catacomb_saint_crypt")["size"] = {"w": [12, 14], "d": [12, 14], "h": [4, 5]}
    assert "B10" in rules_for(d, "catacomb_saint_crypt")


def test_wall_slot_no_room():
    d = base_docs()
    bp(d, "catacomb_priest_cell")["change"]["age"]["add"] = [{"prop": "headframe", "at": "wall"}] * 3
    assert "B07" in rules_for(d, "catacomb_priest_cell")


def test_extra_pack_row_added_and_checked(tmp_path):
    p = tmp_path / "catacomb.json"
    row = copy.deepcopy(bp(base_docs(), "catacomb_priest_cell"))
    row["id"] = "mod_cell"
    row["size"]["h"] = [2.0, 2.5]
    import json
    p.write_text(json.dumps({"format": "realm-dungeon-blueprints", "blueprints": [row]}))
    ctx, bps, _ = L.lint(ROOT, "fantasy", [str(p)])
    assert any(b["id"] == "mod_cell" for b in bps)
    assert any(r == "B03" and "mod_cell" in w for (r, w, m) in ctx.errors)


def test_b09_unknown_occupant_faction():
    d = base_docs()
    bp(d, "catacomb_priest_cell")["change"]["occupant"]["cultt"] = {"add": []}
    assert "B09" in rules_for(d, "catacomb_priest_cell")


def test_b01_prop_clash(tmp_path):
    import json
    p = tmp_path / "catacomb.json"
    p.write_text(json.dumps({"format": "realm-dungeon-blueprints", "props": {"pillar": {"size": [5, 5, 1], "blocks": True, "cover": "", "light": False, "climb": False}}, "blueprints": []}))
    ctx, _, _ = L.lint(ROOT, "fantasy", [str(p)])
    assert any(r == "B01" and "pillar" in m for (r, w, m) in ctx.errors)


def test_b11_prop_in_clear_disc():
    d = base_docs()
    bp(d, "catacomb_ossuary_stacks")["props"].append({"prop": "plinth", "at": [0.5, 0.5]})
    assert "B11" in rules_for(d, "catacomb_ossuary_stacks")


def test_b12_too_big_for_the_generator():
    d = base_docs()
    bp(d, "catacomb_priest_cell")["size"] = {"w": [10.5, 12], "d": [10.5, 12], "h": [3, 4]}
    assert "B12" in rules_for(d, "catacomb_priest_cell")


def test_min_side_props_only_in_bigger_rooms():
    _, props, _, _ = base_docs()
    pl = [{"prop": "crate", "at": [0.2, 0.2], "min_side": 11.0}]
    assert L.expand_props(pl, props, 9, 9) == []
    assert len(L.expand_props(pl, props, 12, 12)) == 1
