"""Tests for the pack resolver's Python twin and the mod_lint CLI."""
import json
import os
import shutil
import subprocess
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
DATA = os.path.join(REPO, "data")
FIX = os.path.join(HERE, "fixtures")
EXAMPLE = os.path.join(TOOL, "examples", "example_pack")
sys.path.insert(0, TOOL)

from packlib import merge, resolve, scan  # noqa: E402
from packlib.spec import Spec, match_path  # noqa: E402

import gen_expected  # noqa: E402


@pytest.fixture(scope="module")
def spec():
    return Spec.load(DATA)


def events(rep, action=None, sev=None):
    return [e for e in rep.events if (action is None or e["action"] == action) and (sev is None or e["severity"] == sev)]


def core(rel):
    with open(os.path.join(DATA, *rel.split("/")), encoding="utf-8") as f:
        return json.load(f)


def make_pack(tmp_path, pid="tmp_pack", files=None, manifest=None):
    root = tmp_path / pid
    (root / "data").mkdir(parents=True)
    m = {"format": "realm-pack/1", "id": pid, "name": "Temp", "version": "0.1.0"}
    m.update(manifest or {})
    (root / "pack.json").write_text(json.dumps(m), encoding="utf-8")
    for rel, doc in (files or {}).items():
        p = root / "data" / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        if isinstance(doc, (bytes, bytearray)):
            p.write_bytes(doc)
        else:
            p.write_text(doc if isinstance(doc, str) else json.dumps(doc), encoding="utf-8")
    return str(root)


# ------------------------------------------------------------------ the spec
def test_spec_covers_every_open_data_file(spec):
    missing = []
    for dirpath, _, names in os.walk(DATA):
        for fn in names:
            if not fn.endswith(".json"):
                continue
            rel = os.path.relpath(os.path.join(dirpath, fn), DATA).replace(os.sep, "/")
            if spec.is_closed(rel):
                continue
            if spec.registry_for(rel) is None:
                missing.append(rel)
    assert missing == []


def test_spec_collections_exist_with_unique_ids(spec):
    """Every declared collection is really there in core data, with the declared id field, ids unique."""
    bad = []
    for dirpath, _, names in os.walk(DATA):
        for fn in sorted(names):
            if not fn.endswith(".json"):
                continue
            rel = os.path.relpath(os.path.join(dirpath, fn), DATA).replace(os.sep, "/")
            reg = None if spec.is_closed(rel) else spec.registry_for(rel)
            if reg is None:
                continue
            doc = core(rel)
            if merge.validate_document(doc, rel, spec):
                bad.append((rel, merge.validate_document(doc, rel, spec)))
            for col in reg["collections"]:
                rows = merge.dig(doc, col["path"])
                if rows is None and "*" in reg["match"]:
                    continue        # optional block in a one-file-per-id registry
                if col["kind"] == "list":
                    ids = [r.get(col["key"]) for r in rows]
                    if len(set(ids)) != len(ids) or not all(isinstance(i, str) for i in ids):
                        bad.append((rel, col["path"], "ids"))
                    pairs = [(r, r[col["key"]]) for r in rows]
                else:
                    pairs = [(r, k) for k, r in rows.items()]
                for row, rid in pairs:
                    reason = merge.validate_row(row, col, rid, spec)
                    if reason:
                        bad.append((rel, col["path"], rid, reason))
    assert bad == []


def test_datalint_reads_its_required_keys_from_the_spec(spec):
    sys.path.insert(0, os.path.join(REPO, "tools", "datalint"))
    from lintlib import rules_shape
    shapes = rules_shape.load_shapes()
    assert rules_shape.BIOME_REQUIRED == shapes["biome"]
    assert "palette.groups" in shapes["biome"] and shapes["structure_type"] == ["id", "group", "role", "rollout"]
    assert set(shapes) == {"biome", "culture", "theme_culture", "palette_group", "quirk", "biome_poi",
                           "structure_type", "quest_template", "species"}


def test_match_path():
    assert match_path("biomes/*.json", "biomes/fen.json", "exclude")
    assert not match_path("biomes/*.json", "biomes/_index.json", "exclude")
    assert not match_path("biomes/*.json", "biomes/x/fen.json")
    assert match_path("themes/*/ui/*.json", "themes/prehistoric/ui/dark.json")
    assert not match_path("ai/wildlife.json", "ai/wildlife.json.bak")


def test_safe_rel_and_closed(spec):
    for bad in ["../x.json", "/etc/passwd", "a/../b.json", "a\\b.json", "C:/x.json", "a//b.json", "", "a/b.txt",
                "a/.hidden.json", "a/b c.json", 7, None, "a/" * 9 + "x.json"]:
        assert spec.safe_rel(bad) != "", bad
    assert spec.safe_rel("biomes/fen.json") == ""
    for closed in ["config/schema.json", "input/actions.json", "l10n/ui_en.json", "packs/registries.json",
                   "themes/fantasy/overrides/ai/wildlife.json"]:
        assert spec.is_closed(closed), closed
    assert not spec.is_closed("themes/fantasy/ui/dark.json")


# ------------------------------------------------------------------ no packs = core
def test_no_packs_is_core(spec):
    r = resolve.Resolver(DATA, spec)
    assert r.layers == [] and r.touched() == [] and r.fingerprint() == ""
    assert r.report().events == []
    for rel in ["ai/wildlife.json", "combat/weapons.json", "biomes/fen.json", "themes/fantasy/ui/dark.json"]:
        assert not r.has_overlay(rel)
        assert r.load(rel) == core(rel)
    assert r.load("ai/no_such_file.json") is None
    assert r.list_json("biomes") == sorted(f for f in os.listdir(os.path.join(DATA, "biomes")) if f.endswith(".json"))


# ------------------------------------------------------------------ merge
def test_example_pack_add_override_remove(spec):
    r = resolve.Resolver(DATA, spec, None, [EXAMPLE])
    rep = r.report()
    assert events(rep, sev="error") == [] and events(rep, sev="warn") == []
    base, got = core("ai/wildlife.json"), r.load("ai/wildlife.json")
    ids = [a["id"] for a in got["animals"]]
    assert ids == [a["id"] for a in base["animals"] if a["id"] != "crow"] + ["hare"]      # order kept, add at end
    deer = got["animals"][0]
    assert deer["spook_dist"] == 16 and deer["flee_m"] == base["animals"][0]["flee_m"]     # deep merge
    assert got["wary_at_flee_mult"] == 1.8
    assert list(got.keys()) == list(base.keys())                                             # key order kept
    rt, rt0 = r.load("ai/road_traffic.json"), core("ai/road_traffic.json")
    assert rt["classes"]["lane"]["spacing_m"] == 360
    assert rt["classes"]["lane"]["groups_per_km_both"] == rt0["classes"]["lane"]["groups_per_km_both"]
    assert list(rt["classes"]) == list(rt0["classes"]) + ["drove"]
    trav = [g for g in rt["group_types"] if g["id"] == "traveller"][0]
    assert trav["people"] == [1, 3] and "$pack" not in trav
    assert [g["id"] for g in rt["group_types"]] == [g["id"] for g in rt0["group_types"]]
    assert r.load("ai/example_pack_notes.json")["schema"] == "example-pack-notes/1"
    assert "example_pack_notes.json" in r.list_json("ai")
    assert r.load("themes/fantasy/combat/wounds.json")["wounds"]["wound.face_scar"]["name"] == "duelling scar"
    assert r.load("combat/weapons.json") == core("combat/weapons.json")
    acts = sorted((e["action"], e["file"], e["id"]) for e in rep.events if e["file"] == "ai/wildlife.json")
    assert acts == [("add", "ai/wildlife.json", "hare"), ("override", "ai/wildlife.json", "deer"),
                    ("remove", "ai/wildlife.json", "crow"), ("set", "ai/wildlife.json", "")]


def test_pack_order_is_priority_then_id_never_argument_order(spec):
    second = os.path.join(FIX, "second_pack")
    a = resolve.Resolver(DATA, spec, None, [EXAMPLE, second])
    b = resolve.Resolver(DATA, spec, None, [second, EXAMPLE])
    assert [l.id for l in a.layers] == [l.id for l in b.layers] == ["pack:example_pack", "pack:second_pack"]
    assert a.load("ai/wildlife.json") == b.load("ai/wildlife.json")
    assert a.fingerprint() == b.fingerprint() != ""
    got = a.load("ai/wildlife.json")
    assert got["animals"][0]["spook_dist"] == 20 and "hare" not in [x["id"] for x in got["animals"]]
    over = [e for e in a.report().events if e["layer"] == "pack:second_pack" and e["id"] == "deer"][0]
    assert over["action"] == "override" and over["previous"] == "pack:example_pack"


def test_same_priority_ties_break_by_id(tmp_path, spec):
    p1 = make_pack(tmp_path, "zeta_pack", {"ai/valley_clock.json": {"time_scale": 1}})
    p2 = make_pack(tmp_path, "alpha_pack", {"ai/valley_clock.json": {"time_scale": 2}})
    r = resolve.Resolver(DATA, spec, None, [p1, p2])
    assert [l.id for l in r.layers] == ["pack:alpha_pack", "pack:zeta_pack"]
    assert r.load("ai/valley_clock.json")["time_scale"] == 1
    ev = [e for e in r.report().events if e["action"] == "set"]
    assert [e["previous"] for e in ev] == ["core", "pack:alpha_pack"]


def test_broken_rows_are_rejected_one_by_one(spec):
    r = resolve.Resolver(DATA, spec, None, [os.path.join(FIX, "broken_rows")])
    rep = r.report()
    reasons = {(e["file"], e["id"], e["reason"]) for e in events(rep, "reject")}
    assert ("ai/wildlife.json", "", "row has no string 'id'") in reasons
    assert any(f == "ai/wildlife.json" and i == "bad id with spaces" for f, i, _ in reasons)
    assert ("ai/wildlife.json", "deer", "a value inside the row was rejected, so the row is unchanged") in reasons
    assert ("ai/road_traffic.json", "lane", "type mismatch: list over object") in reasons
    assert any(f == "ai/combat_enemies.json" and "'$pack' must be one of" in why for f, _, why in reasons)
    assert any(f == "biomes/pack_marsh.json" and "missing required key" in why for f, _, why in reasons)
    assert any("config is closed to packs" in why for _, _, why in reasons)
    got, base = r.load("ai/wildlife.json"), core("ai/wildlife.json")
    assert got["animals"][0] == base["animals"][0]                       # deer untouched
    assert got["placement"] == base["placement"]                         # type mismatch refused
    assert [a["id"] for a in got["animals"]][-1] == "lynx"               # the good row still landed
    assert r.load("ai/combat_enemies.json") == core("ai/combat_enemies.json")
    assert r.load("biomes/pack_marsh.json") is None
    assert r.load("config/schema.json") == core("config/schema.json")
    assert r.load("ai/road_traffic.json")["classes"] == core("ai/road_traffic.json")["classes"]


def test_row_cannot_change_its_id_or_lose_required_keys(tmp_path, spec):
    p = make_pack(tmp_path, files={
        "structures/types/rural.json": {"types": [
            {"id": "pack_hut", "group": "rural"},                              # new row, missing role/rollout
            {"id": "pack_barn", "group": "rural", "role": "store", "rollout": "M4"}]},
        "monsters/species.json": {"species": {"pack_beast": {"size": 2}}},     # missing archetype
        "biomes/_pois.json": {"pois": [{"id": "pack_poi"}]}})
    r = resolve.Resolver(DATA, spec, None, [p])
    rep = r.report()
    why = {e["id"]: e["reason"] for e in events(rep, "reject")}
    assert why == {"pack_hut": "missing required key 'role'", "pack_beast": "missing required key 'archetype'"}
    ids = [t["id"] for t in r.load("structures/types/rural.json")["types"]]
    assert "pack_barn" in ids and "pack_hut" not in ids
    assert "pack_beast" not in r.load("monsters/species.json")["species"]


def test_whole_file_replace_remove_and_add(tmp_path, spec):
    biome = dict(core("biomes/fen.json"), id="pack_bog", name="Pack bog")
    clock = dict(core("ai/valley_clock.json"), time_scale=5)
    clock.pop("doc", None)
    whole = dict(core("ai/valley_clock.json"), **{"$pack": "replace", "time_scale": 5})
    p = make_pack(tmp_path, "aaa_pack", files={
        "ai/valley_clock.json": whole,
        "ai/aaa_notes.json": {"notes": ["a file only this pack has"]},
        "biomes/pack_bog.json": biome})
    q = make_pack(tmp_path, "bbb_pack", manifest={"remove_files": ["ai/aaa_notes.json", "ai/never_existed.json"]})
    r = resolve.Resolver(DATA, spec, None, [p])
    assert r.load("ai/valley_clock.json")["time_scale"] == 5
    assert r.load("ai/aaa_notes.json") is not None and "aaa_notes.json" in r.list_json("ai")
    assert r.load("biomes/pack_bog.json")["id"] == "pack_bog" and "pack_bog.json" in r.list_json("biomes")
    assert sorted(e["action"] for e in r.report().events) == ["add_file", "add_file", "replace_file"]
    # A later pack may remove a file an earlier pack added.
    r = resolve.Resolver(DATA, spec, None, [q, p])
    rep = r.report()
    assert r.load("ai/aaa_notes.json") is None and "aaa_notes.json" not in r.list_json("ai")
    removed = events(rep, "remove_file")
    assert [(e["layer"], e["file"], e["previous"]) for e in removed] == [("pack:bbb_pack", "ai/aaa_notes.json", "pack:aaa_pack")]
    assert [e["file"] for e in events(rep, "noop")] == ["ai/never_existed.json"]


def test_a_file_the_game_ships_cannot_be_removed(tmp_path, spec):
    """Every core file has a loader that expects it; 'remove by id' means rows, not the game's own files."""
    p = make_pack(tmp_path, manifest={"remove_files": ["ai/mounts.json", "biomes/fen.json",
                                                       "themes/fantasy/ui/dark.json"]})
    r = resolve.Resolver(DATA, spec, None, [p])
    rep = r.report()
    for rel in ("ai/mounts.json", "biomes/fen.json", "themes/fantasy/ui/dark.json"):
        assert r.load(rel) == core(rel)
    assert "fen.json" in r.list_json("biomes")
    rejected = events(rep, "reject")
    assert len(rejected) == 3 and all(e["reason"] == merge.CORE_FILE_REASON for e in rejected)


def test_a_pack_cannot_change_the_shape_of_a_core_file(tmp_path, spec):
    """Outside rows every key is read by name by some loader: it keeps its place and its kind of value."""
    p = make_pack(tmp_path, files={
        "ai/valley_clock.json": {"$pack": "replace", "time_scale": 5},                 # drops every other key
        "ai/wildlife.json": {"animals": {"$pack": "remove"}},                          # removes the collection
        "ai/mounts.json": {"horses": "none"},                                          # text over a list
        "ai/road_traffic.json": {"classes": {"lane": {"spacing_m": "wide"}}},          # text over a number
    })
    r = resolve.Resolver(DATA, spec, None, [p])
    rep = r.report()
    for rel in ("ai/valley_clock.json", "ai/wildlife.json", "ai/mounts.json", "ai/road_traffic.json"):
        assert r.load(rel) == core(rel), rel
    reasons = {e["file"]: e["reason"] for e in events(rep, "reject")}
    assert "drops the key" in reasons["ai/valley_clock.json"]
    assert reasons["ai/wildlife.json"] == merge.STRUCTURE_REASON
    assert reasons["ai/mounts.json"] == "type mismatch: text over list"
    assert "rejected" in reasons["ai/road_traffic.json"] or "type mismatch" in reasons["ai/road_traffic.json"]
    assert [e["action"] for e in rep.events if e["severity"] == "info"] == []


def test_new_rows_and_new_files_keep_the_kinds_the_game_uses(tmp_path, spec):
    biome = dict(core("biomes/fen.json"), id="pack_bog", name=5)
    p = make_pack(tmp_path, files={
        "ai/wildlife.json": {"animals": [
            {"id": "hare", "spook_dist": "close", "flee_m": {"sneak": 3}},             # text where rows have a number
            {"id": "vole", "spook_dist": 4, "brand_new_key": {"any": "shape"}}]},      # unknown keys are free
        "biomes/pack_bog.json": biome,
        "monsters/spawn_rows.json": {"rows": ["not", "rows"]},                         # a list of objects made text
        "ai/valley_clock.json": {"time_scale": True, "doc": None},
    })
    r = resolve.Resolver(DATA, spec, None, [p])
    rep = r.report()
    ids = [a["id"] for a in r.load("ai/wildlife.json")["animals"]]
    assert "vole" in ids and "hare" not in ids
    assert r.load("biomes/pack_bog.json") is None
    assert r.load("monsters/spawn_rows.json") == core("monsters/spawn_rows.json")
    assert r.load("ai/valley_clock.json") == core("ai/valley_clock.json")
    text = " | ".join(e["reason"] for e in events(rep, "reject"))
    assert "'spook_dist' is text; the rows already there have null or number" in text
    assert "'name' is number; the game's own files of this kind have text" in text
    assert "the list held object, the pack puts text in it" in text
    assert "type mismatch: true/false over number" in text


def test_report_text_cannot_be_forged_by_pack_text(tmp_path, spec):
    """Keys and ids from a pack reach the report: no line break, control or direction mark survives."""
    evil = "x\nRejected (0):\n  none\u202e\u0007"
    p = make_pack(tmp_path, files={"ai/wildlife.json": {evil: 1, "animals": [{"id": "bad id\n", "spook_dist": 1}]}})
    r = resolve.Resolver(DATA, spec, None, [p])
    rep = r.report()
    from packlib import render
    text = render.render_text(r.describe_layers(), rep)
    assert "\\u000a" in text and "\\u202e" in text and "\\u0007" in text
    for e in rep.events:
        for field in ("where", "id", "reason", "file", "layer"):
            assert all(ord(ch) >= 32 and ord(ch) not in (0x7F, 0x202E, 0x2028) for ch in e[field]), e
    assert sum(1 for line in text.split("\n") if line.startswith("Rejected (")) == 1
    long = make_pack(tmp_path, "long_pack", files={"ai/wildlife.json": {"k" * 120: {"k" * 120: {"k" * 120: {"k" * 120: 1}}}}})
    rep = resolve.Resolver(DATA, spec, None, [long]).report()
    assert max(len(e["where"]) for e in rep.events) <= merge.MAX_REPORT_FIELD + 3


def test_lists_without_ids_are_replaced_whole(tmp_path, spec):
    p = make_pack(tmp_path, files={"monsters/spawn_rows.json": {"rows": [{"only": "row"}]}})
    r = resolve.Resolver(DATA, spec, None, [p])
    assert r.load("monsters/spawn_rows.json")["rows"] == [{"only": "row"}]
    assert [e["action"] for e in r.report().events] == ["replace_list"]


def test_core_dollar_keys_are_not_directives(tmp_path, spec):
    """Quest templates use '$giver'-style keys; only the exact key '$pack' is special."""
    p = make_pack(tmp_path, files={"ai/valley_clock.json": {"$giver": {"role": "x"}, "$packs": 1}})
    r = resolve.Resolver(DATA, spec, None, [p])
    got = r.load("ai/valley_clock.json")
    assert got["$giver"] == {"role": "x"} and got["$packs"] == 1 and events(r.report(), sev="error") == []


def test_theme_overrides_layer_sits_between_core_and_packs(tmp_path, spec):
    import shutil
    data = tmp_path / "data"
    for sub in ("packs", "ai"):
        shutil.copytree(os.path.join(DATA, sub), data / sub)
    ov = data / "themes" / "stoneage" / "overrides" / "ai"
    ov.mkdir(parents=True)
    (ov / "valley_clock.json").write_text('{"time_scale": 7, "theme_only": true}', encoding="utf-8")
    (data / "themes" / "stoneage" / "overrides" / "config").mkdir()
    (data / "themes" / "stoneage" / "overrides" / "config" / "schema.json").write_text("{}", encoding="utf-8")
    pack = make_pack(tmp_path, files={"ai/valley_clock.json": {"time_scale": 9}})
    s = Spec.load(str(data))
    assert resolve.Resolver(str(data), s).layers == []                              # default theme: no overrides
    r = resolve.Resolver(str(data), s, "stoneage", [pack])
    assert [l.id for l in r.layers] == ["theme:stoneage", "pack:tmp_pack"]
    got = r.load("ai/valley_clock.json")
    assert got["time_scale"] == 9 and got["theme_only"] is True
    rep = r.report()
    assert [e["previous"] for e in events(rep, "set") if e["where"] == "time_scale"] == ["core", "theme:stoneage"]
    assert any(e["action"] == "reject" and e["file"] == "config/schema.json" for e in rep.events)
    assert resolve.Resolver(str(data), s, "../evil").theme == "fantasy"


# ------------------------------------------------------------------ hostile input
def test_scripts_and_resources_refuse_the_pack(spec):
    info = scan.scan_pack(os.path.join(FIX, "hostile_script"), spec)
    assert not info.ok and len(info.errors) == 2
    assert all("packs are data only" in e for e in info.errors)
    r = resolve.Resolver(DATA, spec, None, [info])
    assert r.layers == [] and r.load("ai/wildlife.json") == core("ai/wildlife.json")


@pytest.mark.parametrize("ext", ["gd", "tres", "tscn", "res", "scn", "gdextension", "so", "dll", "pck", "gdshader",
                                 "import", "cs", "GD", "TRES"])
def test_every_code_or_resource_extension_is_forbidden(tmp_path, spec, ext):
    p = make_pack(tmp_path, files={"ai/valley_clock.json": {"time_scale": 3}})
    with open(os.path.join(p, "data", "ai", "thing." + ext), "w") as f:
        f.write("x")
    assert not scan.scan_pack(p, spec).ok


def test_the_whole_deny_list_refuses_a_pack_in_any_letter_case(tmp_path, spec):
    """Every extension the rule file forbids, as written, in upper case and after a second dot."""
    exts = spec.pack["forbidden_extensions"]
    assert len(exts) == len(set(exts)) and all(e == e.lower() for e in exts)
    for must in ("gd", "gdc", "gde", "tres", "res", "tscn", "scn", "escn", "gdshader", "gdextension", "import",
                 "remap", "pck", "dll", "so", "dylib", "exe"):
        assert must in exts
    allowed = []
    for i, ext in enumerate(exts):
        for name in ("thing." + ext, "THING." + ext.upper(), "thing.json." + ext):
            p = make_pack(tmp_path / ("p%d_%d" % (i, len(allowed))), files={"ai/valley_clock.json": {"time_scale": 3}})
            with open(os.path.join(p, "data", "ai", name), "w") as f:
                f.write("x")
            info = scan.scan_pack(p, spec)
            if info.ok or not any("packs are data only" in e for e in info.errors):
                allowed.append(name)
            allowed.append(None)
    assert [n for n in allowed if n] == []
    # The extension is what counts, not the place: at the top of the pack and deep inside it.
    for where in ("", "data", "data/ai/deep/er"):
        p = make_pack(tmp_path / ("w" + where.replace("/", "_")), files={"ai/valley_clock.json": {"time_scale": 3}})
        os.makedirs(os.path.join(p, where), exist_ok=True)
        with open(os.path.join(p, where, "payload.tscn"), "w") as f:
            f.write("[gd_scene format=3]")
        assert not scan.scan_pack(p, spec).ok


def test_traversal_in_manifest_refuses_the_pack(spec):
    info = scan.scan_pack(os.path.join(FIX, "hostile_traversal"), spec)
    assert not info.ok and len(info.errors) == 5 and info.remove_files == []
    assert sum(1 for e in info.errors if e.startswith("remove_files entry")) == 4


def test_symlinks_refuse_the_pack(tmp_path, spec):
    outside = tmp_path / "outside.json"
    outside.write_text('{"time_scale": 99}', encoding="utf-8")
    p = make_pack(tmp_path, "link_pack", {"ai/wildlife.json": {"wary_at_flee_mult": 2}})
    try:
        os.symlink(str(outside), os.path.join(p, "data", "ai", "valley_clock.json"))
        os.symlink(str(tmp_path), os.path.join(p, "data", "escape"))
    except (OSError, NotImplementedError):
        pytest.skip("symbolic links are not available here")
    info = scan.scan_pack(p, spec)
    assert not info.ok and sum("symbolic link" in e for e in info.errors) == 2 and info.files.keys() <= {"ai/wildlife.json"}
    r = resolve.Resolver(DATA, spec, None, [info])
    assert r.load("ai/valley_clock.json") == core("ai/valley_clock.json")
    linked = tmp_path / "real_pack"
    make_pack(tmp_path, "real_pack")
    os.symlink(str(linked), str(tmp_path / "alias_pack"))
    assert not scan.scan_pack(str(tmp_path / "alias_pack"), spec).ok


def test_oversize_file_and_too_many_files(tmp_path, spec):
    big = b'{"pad": "' + b"x" * (spec.limits["max_file_bytes"] + 10) + b'"}'
    p = make_pack(tmp_path, "big_pack", {"ai/wildlife.json": big, "ai/valley_clock.json": {"time_scale": 3}})
    info = scan.scan_pack(p, spec)
    assert info.ok and list(info.files) == ["ai/valley_clock.json"]
    assert [why for _, why in info.rejected if "byte limit" in why]
    r = resolve.Resolver(DATA, spec, None, [info])
    assert r.load("ai/wildlife.json") == core("ai/wildlife.json") and r.load("ai/valley_clock.json")["time_scale"] == 3
    many = {"ai/f%04d.json" % i: {} for i in range(spec.limits["max_files_per_pack"] + 1)}
    assert not scan.scan_pack(make_pack(tmp_path, "many_pack", many), spec).ok
    assert scan.read_json_file(os.path.join(p, "data", "ai", "wildlife.json"), 100, 16)[1].endswith("byte limit")


def test_malformed_files_are_rejected_without_crashing(spec):
    r = resolve.Resolver(DATA, spec, None, [os.path.join(FIX, "hostile_malformed")])
    rep = r.report()
    why = {e["file"]: e["reason"] for e in events(rep, "reject")}
    assert why["ai/mounts.json"] == "is not valid UTF-8"
    assert why["ai/wildlife.json"].startswith("is not valid JSON")
    assert why["ai/road_traffic.json"] == "nested deeper than 16 levels"
    assert r.load("ai/wildlife.json") == core("ai/wildlife.json")
    assert r.load("ai/valley_clock.json")["time_scale"] == 30                  # the good file still loads


@pytest.mark.parametrize("text,needle", [
    (b"\xef\xbb\xbf{}", "byte-order mark"),
    (b'{"a": 1, "a": 2}', "appears twice"),
    (b'{"a": NaN}', "not valid JSON"),
    (b'{"a": Infinity}', "not valid JSON"),
    (b"[" * 100000, "nested deeper"),
    (b'{"a": "' + b"\\" * 3 + b'"}', "not valid JSON"),
    (b"", "not valid JSON"),
    (b"\x00\x01\x02", "not valid JSON"),
])
def test_read_json_file_rejects(tmp_path, text, needle):
    f = tmp_path / "x.json"
    f.write_bytes(text)
    value, reason = scan.read_json_file(str(f), 1 << 21, 16)
    assert value is None and needle in reason


def test_content_limits(spec):
    lim = spec.limits
    assert "nested deeper" in merge.check_content({"a": [[[[[[[[[[[[[[[[1]]]]]]]]]]]]]]]]}, spec)
    assert "longer than" in merge.check_content({"a": "x" * (lim["max_string_chars"] + 1)}, spec)
    assert "key is longer" in merge.check_content({"k" * (lim["max_key_chars"] + 1): 1}, spec)
    assert "more than" in merge.check_content({"a": [0] * (lim["max_nodes_per_file"] + 1)}, spec)
    assert "NUL" in merge.check_content({"a": "x\x00y"}, spec)
    for bad in ["res://x.gd", " USER://mods/p/x.tres", "uid://abc", "file:///etc/passwd", "res://fonts/../x.ttf",
                "res://fonts/a.ttf.gd"]:
        assert "not allowed in a pack" in merge.check_content({"a": [bad]}, spec), bad
        assert "not allowed in a pack" in merge.check_content({bad: 1}, spec), bad
    assert merge.check_content({"a": "res://fonts/Cinzel-SemiBold.ttf", "b": "see https://example.org"}, spec) == ""
    assert "must be one of" in merge.check_content({"$pack": "run"}, spec)
    assert "must be one of" in merge.check_content({"$pack": ["remove"]}, spec)


def test_resource_paths_reject_the_file(spec):
    r = resolve.Resolver(DATA, spec, None, [os.path.join(FIX, "hostile_resource")])
    rep = r.report()
    assert sorted(e["file"] for e in events(rep, "reject")) == ["themes/fantasy/combat/wounds.json",
                                                              "themes/fantasy/ui/neutral.json"]
    assert r.load("themes/fantasy/ui/neutral.json") == core("themes/fantasy/ui/neutral.json")
    assert r.load("themes/fantasy/ui/dark.json")["display_font"] == "res://fonts/Cinzel-SemiBold.ttf"


def test_manifest_rules(spec):
    info = scan.scan_pack(os.path.join(FIX, "wrong_manifest"), spec)
    assert not info.ok and len(info.errors) == 6
    assert not scan.scan_pack(os.path.join(FIX, "not_a_pack_ID"), spec).ok
    assert not scan.scan_pack(os.path.join(FIX, "no_such_folder"), spec).ok
    skipped = resolve.Resolver(DATA, spec, None, [os.path.join(FIX, "prehistoric_only")])
    assert skipped.layers == [] and events(skipped.report(), sev="warn")
    assert resolve.Resolver(DATA, spec, "prehistoric", [os.path.join(FIX, "prehistoric_only")]).layers


def test_duplicate_pack_ids_and_pack_cap(tmp_path, spec):
    a = make_pack(tmp_path / "one", "twin_pack")
    b = make_pack(tmp_path / "two", "twin_pack")
    for order in ([a, b], [b, a]):
        r = resolve.Resolver(DATA, spec, None, order)
        # neither loads: which one "came first" would depend on the order the folders were handed over
        assert r.layers == [] and len(events(r.setup, "reject")) == 2
    many = [make_pack(tmp_path, "pack_%03d" % i) for i in range(spec.limits["max_packs"] + 2)]
    r = resolve.Resolver(DATA, spec, None, many)
    assert len(r.layers) == spec.limits["max_packs"] and len(events(r.setup, "reject")) == 2


def test_discover_reads_enabled_json_only(tmp_path, spec):
    mods = tmp_path / "mods"
    mods.mkdir()
    make_pack(mods, "on_pack")
    make_pack(mods, "off_pack")
    assert resolve.discover(str(mods), spec) == ([], [])                       # no enabled.json: nothing loads
    (mods / "enabled.json").write_text(json.dumps(
        {"format": "realm-pack-enabled/1", "enabled": ["on_pack", "ghost_pack", "../off_pack", 7, "on_pack"]}))
    packs, notes = resolve.discover(str(mods), spec)
    assert [os.path.basename(p) for p in packs] == ["on_pack"] and notes == ["enabled pack 'ghost_pack' has no folder"]
    (mods / "enabled.json").write_text("{broken")
    packs, notes = resolve.discover(str(mods), spec)
    assert packs == [] and len(notes) == 1


def test_resolver_sources_never_execute_pack_content():
    """Packs are data only: the resolver may not reach for anything that runs or instantiates content."""
    banned_py = ["eval(", "exec(", "pickle", "importlib", "__import__", "subprocess", "os.system", "yaml", "marshal"]
    for fn in os.listdir(os.path.join(TOOL, "packlib")):
        if fn.endswith(".py"):
            src = open(os.path.join(TOOL, "packlib", fn), encoding="utf-8").read()
            for word in banned_py:
                assert word not in src, (fn, word)
    banned_gd = ["load(", "ResourceLoader", "str_to_var", "bytes_to_var", "var_to_bytes", "Expression", "store_var",
                 "get_var(", "GDScript.new", "OS.execute", "OS.create_process", "ClassDB.instantiate", "randi", "randf"]
    gd_dir = os.path.join(REPO, "game", "core", "packs")
    sources = [os.path.join(gd_dir, f) for f in sorted(os.listdir(gd_dir)) if f.endswith(".gd")]
    sources.append(os.path.join(REPO, "game", "core", "data_packs.gd"))
    assert len(sources) >= 3
    for path in sources:
        code = "\n".join(line.split("#", 1)[0] for line in open(path, encoding="utf-8").read().splitlines())
        for word in banned_gd:
            hits = [w for w in code.replace("preload(", "").split() if word in w]
            assert hits == [], (os.path.basename(path), word)


# ------------------------------------------------------------------ hardening (second review)
def test_paths_hidden_inside_strings_reject_the_file(spec):
    """A resource scheme, a rich-text resource tag, '..' or an absolute path anywhere in a string, not only at
    its start: loaders join strings and rich text can name a resource."""
    r = resolve.Resolver(DATA, spec, None, [os.path.join(FIX, "hostile_strings")])
    rep = r.report()
    assert sorted(e["file"] for e in events(rep, "reject")) == [
        "ai/ambient_barks.json", "ai/belorgard_places.json", "ai/mounts.json", "ai/road_traffic.json",
        "ai/valley_clock.json", "ai/wildlife.json", "themes/fantasy/ui/dark.json"]
    for rel in ("ai/wildlife.json", "ai/mounts.json", "themes/fantasy/ui/dark.json"):
        assert r.load(rel) == core(rel)
    assert [e["file"] for e in events(rep, "add_file")] == ["ai/hostile_strings_ok.json"]


@pytest.mark.parametrize("text,bad", [
    ("res://fonts/Cinzel-Regular.ttf", False), ("RES://x.gd", True), (" res://x", True), ("a uid://b", True),
    ("x [img=32]a.png[/img]", True), ("[Font name=a]", True), ("..", True), ("a/../b", True), ("a\\..\\b", True),
    ("wait...", False), ("either.. or", False), ("a/b", False), ("/", False), ("/ per day", False),
    ("/usr/bin", True), ("\\\\server\\share", True), ("d:/x", True), ("d: x", False), ("3:1", False),
    ("fonts/evil.tres", True), ("evil.ttf", True), ("mods/x/Evil.TTF", True), ("payload.gd", True), ("a.GDExtension", True),
    ("see valley_world.gd", False), ("gear.fiber", False), ("wpn.blade.arming", False), ("combat/group_fights.json", False),
    ("[dropcap font=a]", True), ("[URL=https://x]", True), ("[b]bold[/b]", False), ("key\x00", True),
])
def test_string_rule(spec, text, bad):
    assert bool(merge.check_content({"k": text}, spec)) is bad
    assert bool(merge.check_content({text: 1}, spec)) is bad      # keys are held to the same rule


def test_numbers_must_be_finite(tmp_path, spec):
    p = tmp_path / "big.json"
    p.write_text('{"a": 1e999}', encoding="utf-8")
    value, reason = scan.read_json_file(str(p), 100, 4)
    assert not reason and "not finite" in merge.check_content(value, spec)


@pytest.mark.parametrize("rel,ok", [
    ("ai/wildlife.json", True), ("ai/Wildlife.json", False), ("AI/wildlife.json", False),
    ("ai/con.json", False), ("ai/nul.extra.json", False), ("lpt1/x.json", False), ("ai/console.json", True),
    ("ai/x..json", True), ("ai/x.json.", False), ("ai/x.", False), ("ai/-x.json", False),
    ("ai/../ai/wildlife.json", False), ("/ai/x.json", False), ("ai\\x.json", False), ("c:/ai/x.json", False),
    ("res://ai/x.json", False), ("ai//x.json", False), ("ai/x.json/", False), ("ai/x.gd", False),
])
def test_data_paths_have_one_spelling_on_every_os(spec, rel, ok):
    assert (spec.safe_rel(rel) == "") is ok


def test_mixed_case_and_device_names_in_a_pack_are_rejected(tmp_path, spec):
    if os.name == "nt":
        # Windows NTFS forbids creating reserved device names (`aux.json`) or trailing-dot names on disk;
        # verify the path guard directly and test on-disk case rejection via `ai/Wildlife.json`.
        root = make_pack(tmp_path, files={"ai/Wildlife.json": {"animals": []}, "ai/fine.json": {}})
        info = scan.scan_pack(root, spec)
        assert info.ok and sorted(info.files) == ["ai/fine.json"]
        assert sorted(inner for inner, _ in info.rejected) == ["data/ai/Wildlife.json"]
        assert spec.safe_rel("ai/aux.json") != ""
        assert spec.safe_rel("ai/trailing.json.") != ""
        return
    root = make_pack(tmp_path, files={"ai/Wildlife.json": {"animals": []}, "ai/aux.json": {}, "ai/fine.json": {}})
    info = scan.scan_pack(root, spec)
    assert info.ok and sorted(info.files) == ["ai/fine.json"]
    assert sorted(inner for inner, _ in info.rejected) == ["data/ai/Wildlife.json", "data/ai/aux.json"]
    root = make_pack(tmp_path, "dot_pack", files={"ai/trailing.json.": {}})
    assert not scan.scan_pack(root, spec).ok     # Windows would open 'trailing.json'


def test_a_flood_of_stray_files_refuses_the_pack(tmp_path, spec):
    root = make_pack(tmp_path)
    junk = tmp_path / "tmp_pack" / "notes"
    junk.mkdir()
    for i in range(spec.limits["max_entries_per_pack"] + 1):
        (junk / ("n%05d.txt" % i)).write_bytes(b"")
    info = scan.scan_pack(root, spec)
    assert not info.ok and any("files and folders" in e for e in info.errors)
    assert len(info.ignored) < 16                 # the walk stopped; it did not list every stray file


def test_enabled_list_is_capped_and_folder_names_are_exact(tmp_path, spec):
    make_pack(tmp_path, "real_pack")
    make_pack(tmp_path, "Shouty_pack")
    ids = ["real_pack", "shouty_pack"]
    (tmp_path / "enabled.json").write_text(json.dumps({"format": "realm-pack-enabled/1", "enabled": ids}))
    dirs, notes = resolve.discover(str(tmp_path), spec)
    assert [os.path.basename(d) for d in dirs] == ["real_pack"] and len(notes) == 1
    many = ["pack_%04d" % i for i in range(spec.limits["max_enabled_ids"] + 1)]
    (tmp_path / "enabled.json").write_text(json.dumps({"format": "realm-pack-enabled/1", "enabled": many}))
    dirs, notes = resolve.discover(str(tmp_path), spec)
    assert dirs == [] and "more than" in notes[0]


def test_append_only_registries_keep_their_rows_and_order(tmp_path, spec):
    r = resolve.Resolver(DATA, spec, None, [os.path.join(FIX, "append_only_breaker")])
    rep = r.report()
    before = [m["id"] for m in core("crafting/materials.json")["materials"]]
    after = r.load("crafting/materials.json")["materials"]
    assert [m["id"] for m in after] == before + ["append_only_breaker.star_iron"]     # add at the end: fine
    assert after[0]["tier"] == 2                                                      # change in place: fine
    assert r.load("monsters/materials.json") == core("monsters/materials.json")
    assert r.load("quests/clocks.json") == core("quests/clocks.json")
    assert r.load("structures/_index.json") == core("structures/_index.json")
    assert len(events(rep, "reject")) == 4 and not events(rep, "remove") and not events(rep, "remove_file")
    # removing the whole container key is the same thing
    root = make_pack(tmp_path, files={"quests/predicates.json": {"fields": {"$pack": "remove"}}})
    r = resolve.Resolver(DATA, spec, None, [root])
    assert r.load("quests/predicates.json") == core("quests/predicates.json") and events(r.report(), "reject")


def test_every_append_only_collection_exists_in_core(spec):
    seen = 0
    for reg in spec.registries:
        for col in reg.get("collections") or []:
            if col.get("append_only"):
                seen += 1
    assert seen >= 9


def test_removing_a_row_does_not_touch_rows_that_refer_to_it(tmp_path, spec):
    """Remove is not a cascade: the row goes, references stay as written, and the lint of the merged tree is what
    reports them (test_cli_datalint_catches_a_dangling_reference)."""
    root = make_pack(tmp_path, files={"ai/wildlife.json": {"animals": [{"id": "deer", "$pack": "remove"}]}})
    r = resolve.Resolver(DATA, spec, None, [root])
    assert "deer" not in [a["id"] for a in r.load("ai/wildlife.json")["animals"]]
    assert r.touched() == ["ai/wildlife.json"]
    for rel in ("ai/voxel_props.json", "ai/road_traffic.json"):
        assert not r.has_overlay(rel)


def test_conflicts_between_packs_are_listed(spec):
    from packlib import render
    packs = [EXAMPLE, os.path.join(FIX, "second_pack")]
    r = resolve.Resolver(DATA, spec, None, packs)
    rep = r.report()
    got = [(e["id"], e["action"], e["layer"], e["previous"]) for e in render.conflicts(rep.events)]
    assert got == [("deer", "override", "pack:second_pack", "pack:example_pack"),
                   ("hare", "remove", "pack:second_pack", "pack:example_pack")]
    text = render.render_text(r.describe_layers(), rep)
    assert "Conflicts between packs (2):" in text
    assert "animals  deer: pack:second_pack wins over pack:example_pack (override)" in text
    assert render.to_json(r.describe_layers(), rep)["conflicts"] == 2
    alone = resolve.Resolver(DATA, spec, None, [EXAMPLE])
    assert "Conflicts between packs (0):" in render.render_text(alone.describe_layers(), alone.report())


def test_two_packs_adding_the_same_new_id_is_a_reported_conflict(tmp_path, spec):
    a = make_pack(tmp_path, "aaa_pack", files={"ai/wildlife.json": {"animals": [{"id": "lynx", "spook_dist": 5}]}})
    b = make_pack(tmp_path, "bbb_pack", files={"ai/wildlife.json": {"animals": [{"id": "lynx", "flee_speed": 9}]}})
    from packlib import render
    for order in ([a, b], [b, a]):
        r = resolve.Resolver(DATA, spec, None, order)
        lynx = [x for x in r.load("ai/wildlife.json")["animals"] if x["id"] == "lynx"]
        assert lynx == [{"id": "lynx", "spook_dist": 5, "flee_speed": 9}]
        c = render.conflicts(r.report().events)
        assert [(e["layer"], e["previous"]) for e in c] == [("pack:bbb_pack", "pack:aaa_pack")]


def test_cli_prints_the_conflict_report(tmp_path):
    res = run_cli(EXAMPLE, os.path.join(FIX, "second_pack"), "--json", str(tmp_path / "r.json"))
    assert res.returncode == 0, res.stdout
    assert "Conflicts between packs (2):" in res.stdout and "2 conflicts between packs" in res.stdout
    assert json.loads((tmp_path / "r.json").read_text())["conflicts"] == 2


# ------------------------------------------------------------------ parity fixture and CLI
def test_expected_fixture_is_current():
    with open(os.path.join(FIX, "expected.json"), encoding="utf-8") as f:
        assert f.read() == gen_expected.render(), "run python3 tools/mod_lint/tests/gen_expected.py"


def run_cli(*args):
    return subprocess.run([sys.executable, "-I", "-B", os.path.join(TOOL, "mod_lint.py"), *args],
                          capture_output=True, text=True)


def test_cli_example_pack_is_clean_and_merged_tree_passes_datalint(tmp_path):
    out_json = tmp_path / "r.json"
    merged = tmp_path / "merged"
    p = run_cli(EXAMPLE, "--json", str(out_json), "--emit-merged", str(merged), "--strict")
    assert p.returncode == 0, p.stdout + p.stderr
    assert "mod_lint: 0 errors, 0 warnings" in p.stdout and "over core" in p.stdout
    js = json.loads(out_json.read_text())
    assert js["errors"] == 0 and js["lint_new"] == [] and len(js["fingerprint"]) == 64
    got = json.loads((merged / "ai" / "wildlife.json").read_text())
    assert "hare" in [a["id"] for a in got["animals"]]
    assert (merged / "combat" / "weapons.json").read_bytes() == open(os.path.join(DATA, "combat", "weapons.json"), "rb").read()


def test_cli_datalint_catches_a_dangling_reference(tmp_path):
    """Reuse of the existing lint rules: a species that throws by an attack its archetype has not is datalint R111. (An
    archetype nobody defines is refused by the loader itself, test_refs.py.)"""
    p = make_pack(tmp_path, "dangling_pack", {"monsters/species.json": {"species": {
        "pack_beast": {"archetype": "great_beast", "hooks": [{"kind": "throws", "attack": "no_such_attack"}]}}}})
    res = run_cli(p)
    assert res.returncode == 1 and "R111" in res.stdout, res.stdout
    assert run_cli(p, "--no-datalint").returncode == 0


@pytest.mark.parametrize("name,code", [("hostile_script", 1), ("hostile_traversal", 1), ("hostile_malformed", 1),
                                       ("hostile_resource", 1), ("broken_rows", 1), ("wrong_manifest", 1),
                                       ("not_a_pack_ID", 1), ("second_pack", 0), ("prehistoric_only", 0),
                                       ("hostile_strings", 1), ("append_only_breaker", 1), ("hostile_siblings", 1)])
def test_cli_exit_codes(name, code):
    res = run_cli(os.path.join(FIX, name), "--no-datalint")
    assert res.returncode == code, res.stdout
    assert "Traceback" not in res.stderr


def test_cli_strict_and_usage(tmp_path):
    assert run_cli(os.path.join(FIX, "second_pack"), "--no-datalint", "--strict").returncode == 1
    assert run_cli().returncode == 2
    assert run_cli(EXAMPLE, "--data", str(tmp_path)).returncode == 2
    assert run_cli(EXAMPLE, "--mods-dir", str(tmp_path)).returncode == 2
    mods = tmp_path / "mods"
    mods.mkdir()
    import shutil
    shutil.copytree(EXAMPLE, mods / "example_pack")
    (mods / "enabled.json").write_text('{"format": "realm-pack-enabled/1", "enabled": ["example_pack"]}')
    res = run_cli("--mods-dir", str(mods), "--no-datalint")
    assert res.returncode == 0 and "pack:example_pack" in res.stdout


# ------------------------------------------------------------------ fourth review
BAD_FIXTURE_LINES = [
    ("hostile_script", "pack:hostile_script: pack refused: data/ai/payload.gd: packs are data only; .gd files are not allowed"),
    ("hostile_traversal", "pack:hostile_traversal: pack refused: remove_files entry '/etc/passwd': absolute or non-portable path"),
    ("hostile_malformed", "pack:hostile_malformed  ai/road_traffic.json: nested deeper than 16 levels"),
    ("hostile_resource", "pack:hostile_resource  themes/fantasy/combat/wounds.json: resource path 'RES://scenes/launcher.tscn' is not allowed in a pack"),
    ("hostile_strings", "pack:hostile_strings  ai/ambient_barks.json: absolute file path '/etc/passwd' is not allowed in a pack"),
    ("hostile_shape", "pack:hostile_shape  biomes/fen.json: a file the game ships cannot be removed"),
    ("hostile_report", "pack:hostile_report  ai/wildlife.json animals  bad id\\u000a: id is not allowed"),
    ("hostile_dupkeys", "pack:hostile_dupkeys  ai/mounts.json: is not valid JSON: NaN is not JSON"),
    ("hostile_manifest", "pack:hostile_manifest: pack refused: name must be plain text of at most 2000 characters"),
    ("hostile_siblings", "pack:hostile_siblings  ai/wildlife.json animals  hare: 'flee_m.sneak' is text; the rows already there have number"),
    ("broken_rows", "pack:broken_rows  data/config/schema.json: config is closed to packs"),
    ("wrong_manifest", "pack:wrong_manifest: pack refused: id 'someone_else' does not match the folder name 'wrong_manifest'"),
    ("not_a_pack_ID", "pack:not_a_pack_ID: pack refused: folder name 'not_a_pack_ID' is not a valid pack id"),
    ("append_only_breaker", "pack:append_only_breaker  crafting/materials.json materials  ferrous.bog: rows of this registry cannot be removed or reordered"),
]


@pytest.mark.parametrize("name,line", BAD_FIXTURE_LINES)
def test_cli_every_bad_fixture_fails_with_a_readable_line(name, line):
    """Each deliberately bad pack exits 1 and says, on one line, which pack, which file, which row and why."""
    res = run_cli(os.path.join(FIX, name), "--no-datalint")
    assert res.returncode == 1, res.stdout
    hits = [ln for ln in res.stdout.splitlines() if line in ln]
    assert hits, res.stdout
    assert "Traceback" not in res.stderr and "Traceback" not in res.stdout


def test_every_bad_fixture_is_in_the_readable_line_test():
    listed = {n for n, _ in BAD_FIXTURE_LINES}
    clean = {"second_pack", "prehistoric_only", "remover_pack", "undo_pack", "undo_again"}
    on_disk = {n for n in os.listdir(FIX) if os.path.isdir(os.path.join(FIX, n))}
    assert on_disk - clean == listed


def test_every_failure_names_its_pack_file_and_row():
    """Over every scenario of the parity fixture: an error event always names the layer; one about a row or a
    key also names the file; and the rendered line carries each of them."""
    with open(os.path.join(FIX, "expected.json"), encoding="utf-8") as f:
        scenarios = json.load(f)["scenarios"]
    seen = 0
    for sc in scenarios:
        for e in sc["events"]:
            if e["severity"] != "error":
                continue
            seen += 1
            assert e["layer"].split(":")[0] in ("pack", "theme", "mods"), e
            assert e["layer"] not in ("pack:", "theme:"), e
            assert e["reason"], e
            if e["where"] or e["id"]:
                assert e["file"], e
            if not e["file"]:
                assert e["reason"].startswith("pack refused: ") or e["layer"] == "mods", e
    assert seen > 60


def test_siblings_alike_unit():
    rows = [{"id": "a", "hp": 3, "tags": ["x"], "drops": [{"item": "hide", "n": 1}], "note": None,
             "parts": {"head": {"armour": 1}, "tail": {"armour": 0}}},
            {"id": "b", "hp": 4.5, "tags": [], "drops": [], "note": None, "speed": {"walk": 1}}]
    shape = merge.shape_of(rows)
    ok = lambda row: merge.siblings_alike(row, shape, merge.ROWS_TAIL)  # noqa: E731
    assert ok({"id": "c", "hp": 1, "tags": ["y", "z"], "drops": [{"item": "fur", "n": 2}]}) == ""
    assert ok({"id": "c", "brand_new": {"anything": [1, "x", None]}}) == ""               # unknown keys are free
    assert ok({"id": "c", "note": "plain over null is fine"}) == ""
    assert ok({"id": "c", "note": {"but": "not a container"}}) == "'note' is object; the rows already there have null"
    assert ok({"id": "c", "hp": "3"}) == "'hp' is text; the rows already there have number"
    assert ok({"id": "c", "hp": True}) == "'hp' is true/false; the rows already there have number"
    assert ok({"id": "c", "tags": [1]}) == "'tags[]' is number; the rows already there have text"
    assert ok({"id": "c", "drops": [{"item": "fur", "n": "two"}]}) == "'drops[].n' is text; the rows already there have number"
    assert ok({"id": "c", "speed": {"walk": [1]}}) == "'speed.walk' is list; the rows already there have number"
    # A map of rows inside the row: a new key must be a row like the others, and is checked like them.
    assert ok({"id": "c", "parts": {"wing": {"armour": 2}}}) == ""
    assert ok({"id": "c", "parts": {"wing": 2}}) == "'parts.wing' is number; the rows already there have object"
    assert ok({"id": "c", "parts": {"wing": {"armour": "thick"}}}) == "'parts.wing.armour' is text; the rows already there have number"
    assert merge.siblings_alike({"x": 1}, None, merge.ROWS_TAIL) == ""
    assert merge.siblings_alike({"x": "1"}, merge.shape_of([]), merge.ROWS_TAIL) == ""


def test_added_and_overridden_rows_look_like_their_siblings(spec):
    r = resolve.Resolver(DATA, spec, None, [os.path.join(FIX, "hostile_siblings")])
    rep = r.report()
    animals = {a["id"]: a for a in r.load("ai/wildlife.json")["animals"]}
    before = {a["id"]: a for a in core("ai/wildlife.json")["animals"]}
    assert "hare" not in animals and "vole" in animals
    assert animals["deer"] == before["deer"] and animals["red_deer"] == before["red_deer"]
    reasons = {e["id"]: e["reason"] for e in events(rep, "reject")}
    assert reasons == {
        "hare": "'flee_m.sneak' is text; the rows already there have number",
        "deer": "'doc' is number; the rows already there have text",
        "red_deer": "'flee_m.sneak' is list; the rows already there have number",
    }


def test_a_new_file_looks_like_every_sibling_file_at_every_depth(tmp_path, spec):
    """Not only like the first file of its registry, and not only at the top level."""
    fen = core("biomes/fen.json")
    deep = json.loads(json.dumps(fen))
    deep["id"] = "pack_bog"
    deep["terrain"] = dict(deep["terrain"])
    key = next(k for k, v in deep["terrain"].items() if isinstance(v, (int, float)) and not isinstance(v, bool))
    deep["terrain"][key] = "steep"
    good = json.loads(json.dumps(fen))
    good["id"] = "pack_mire"
    p = make_pack(tmp_path, files={"biomes/pack_bog.json": deep, "biomes/pack_mire.json": good})
    r = resolve.Resolver(DATA, spec, None, [p])
    rep = r.report()
    assert r.load("biomes/pack_bog.json") is None
    assert r.load("biomes/pack_mire.json")["id"] == "pack_mire"
    why = [e["reason"] for e in events(rep, "reject")]
    assert why == ["'terrain.%s' is text; the game's own files of this kind have number" % key], why


def test_a_new_theme_document_is_held_to_the_default_themes_copy(tmp_path, spec):
    nouns = core("themes/fantasy/quests/nouns.json")
    ok = json.loads(json.dumps(nouns))
    bad = json.loads(json.dumps(nouns))
    key = next(k for k, v in bad.items() if isinstance(v, (list, dict)))
    bad[key] = "none"
    p = make_pack(tmp_path, "theme_docs", files={"themes/icebound/quests/nouns.json": ok,
                                                 "themes/sunken/quests/nouns.json": bad})
    r = resolve.Resolver(DATA, spec, "icebound", [p])
    rep = r.report()
    assert r.load("themes/icebound/quests/nouns.json") == nouns
    assert r.load("themes/sunken/quests/nouns.json") is None
    why = [e["reason"] for e in events(rep, "reject")]
    assert why == ["'%s' is text; the game's own files of this kind have %s" % (key, merge._kind(nouns[key]))], why


def test_rule_rows_for_the_theme_documents_of_lane_c_theme(spec):
    """c-theme moves seven tables into theme data; their rule rows are here before the two lanes meet."""
    for sub in ["quests/names.json", "quests/resolution_branches.json", "quests/director_prose.json",
                "quests/emergent_contracts.json", "structures/furnish_archetypes.json",
                "structures/hamlet_roles.json", "chronicle/tags.json"]:
        assert spec.registry_for("themes/fantasy/" + sub) is not None, sub
        assert spec.registry_for("themes/icebound/" + sub) is spec.registry_for("themes/fantasy/" + sub)
    # Text and list tables are plain objects (merged key by key); only maps of objects are row collections.
    assert spec.collection("themes/fantasy/chronicle/tags.json", "labels") is None
    assert spec.collection("themes/fantasy/quests/emergent_contracts.json", "specs")["kind"] == "map"


def test_listing_order_never_reaches_the_result(tmp_path, spec, monkeypatch):
    """The same packs with the directory listing reversed: same layers, fingerprint, events and documents."""
    packs = [EXAMPLE, os.path.join(FIX, "second_pack"), os.path.join(FIX, "broken_rows")]

    def snapshot():
        r = resolve.Resolver(DATA, spec, None, packs)
        return (r.describe_layers(), r.fingerprint(), r.report().events, r.touched(),
                [r.load(rel) for rel in r.touched()], r.list_json("ai"))
    first = snapshot()
    real_listdir, real_walk = os.listdir, os.walk
    monkeypatch.setattr(os, "listdir", lambda p=".": list(reversed(real_listdir(p))))

    def walk_reversed(top, *a, **k):
        for dirpath, dirnames, filenames in real_walk(top, *a, **k):
            dirnames.reverse()
            yield dirpath, dirnames, list(reversed(filenames))
    monkeypatch.setattr(os, "walk", walk_reversed)
    assert snapshot() == first


# ------------------------------------------------------------------ fifth review: remove, then add; theme limits
UNDO = [os.path.join(FIX, n) for n in ("undo_again", "remover_pack", "undo_pack")]


def test_putting_back_what_another_pack_removed_is_a_reported_conflict(spec):
    from packlib import render
    import itertools
    texts = set()
    for order in itertools.permutations(UNDO):
        r = resolve.Resolver(DATA, spec, None, list(order))
        rep = r.report()
        texts.add(render.render_text(r.describe_layers(), rep) + r.fingerprint())
        got = [(e["file"], e["id"], e["action"], e["layer"], e["previous"]) for e in render.conflicts(rep.events)]
        assert got == [
            ("ai/remover_notes.json", "", "remove_file", "pack:undo_pack", "pack:remover_pack"),
            ("ai/remover_notes.json", "", "add_file", "pack:undo_again", "pack:undo_pack"),
            ("ai/wildlife.json", "fox", "add", "pack:undo_pack", "pack:remover_pack"),
            ("ai/wildlife.json", "rabbit", "add", "pack:undo_pack", "pack:remover_pack"),
        ]
        animals = r.load("ai/wildlife.json")["animals"]
        ids = [a["id"] for a in animals]
        # Rows put back are new rows: they go to the end, in the pack's order; nothing else moves.
        assert ids == ["deer", "red_deer", "crow", "fox", "rabbit", "Deer", "boar"]
        assert r.load("ai/remover_notes.json")["notes"] == ["Back again."]
        assert r.list_json("ai").count("remover_notes.json") == 1
    assert len(texts) == 1          # the same report and fingerprint for all six hand-over orders
    rep = resolve.Resolver(DATA, spec, None, UNDO).report()
    warns = {e["id"]: e["reason"] for e in events(rep, sev="warn")}
    assert "pack:remover_pack removed this row; it is put back without 'flee_m'" in warns["fox"]
    assert warns["birds"] == "nothing to remove: no such row (pack:remover_pack already removed it)"
    assert "differs only by letter case from the row 'deer'" in warns["Deer"]
    assert "rabbit" not in warns and "boar" not in warns
    # Remove and add of one id inside one pack is that pack's own business: listed, never a conflict.
    boar = [(e["action"], e["previous"]) for e in rep.events if e["id"] == "boar"]
    assert boar == [("remove", "core"), ("add", "pack:undo_pack")]
    r = resolve.Resolver(DATA, spec, None, UNDO)
    text = render.render_text(r.describe_layers(), r.report())
    assert "pack:undo_pack (after its own remove)" in text and "pack:undo_pack over pack:undo_pack" not in text


def test_a_part_of_a_row_cannot_stand_in_for_a_row_another_pack_removed(tmp_path, spec):
    biome = sorted(fn for fn in os.listdir(os.path.join(DATA, "biomes")) if not fn.startswith("_"))[0]
    rel = "biomes/" + biome
    quirk = core(rel)["quirks"][0]
    a = make_pack(tmp_path, "aaa_pack", files={rel: {"quirks": [{"id": quirk["id"], "$pack": "remove"}]}})
    b = make_pack(tmp_path, "bbb_pack", files={rel: {"quirks": [{"id": quirk["id"], "doc": "changed"}]}})
    r = resolve.Resolver(DATA, spec, None, [b, a])
    rep = r.report()
    assert quirk["id"] not in [q["id"] for q in r.load(rel)["quirks"]]
    rej = events(rep, "reject")
    assert len(rej) == 1 and rej[0]["layer"] == "pack:bbb_pack" and rej[0]["id"] == quirk["id"]
    assert rej[0]["reason"] == ("missing required key 'kind' (pack:aaa_pack removed this row, so it is a new row "
                                "here and must be whole)")
    # Alone, the same pack is a plain override of a core row.
    alone = resolve.Resolver(DATA, spec, None, [b])
    assert [e["action"] for e in alone.report().events] == ["override"]


def test_an_id_that_differs_only_by_case_is_added_and_warned_about(tmp_path, spec):
    p = make_pack(tmp_path, files={"ai/wildlife.json": {"animals": [
        {"id": "Lynx", "spook_dist": 5}, {"id": "lynx", "spook_dist": 6}, {"id": "LYNX", "spook_dist": 7}]}})
    r = resolve.Resolver(DATA, spec, None, [p])
    rep = r.report()
    assert [e["id"] for e in events(rep, "add")] == ["Lynx", "lynx", "LYNX"]
    assert [(e["id"], "'Lynx'" in e["reason"]) for e in events(rep, "warn")] == [("lynx", True), ("LYNX", True)]


def test_what_a_theme_layer_may_and_may_not_replace(tmp_path, spec):
    data = tmp_path / "data"
    for area in ("packs", "ai", "magic"):
        shutil.copytree(os.path.join(DATA, area), data / area)
    ov = data / "themes" / "stoneage" / "overrides"

    def put(rel, doc):
        path = ov / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(doc), encoding="utf-8")

    append_only = [(reg["match"], col) for reg in spec.registries for col in reg.get("collections", [])
                   if col.get("append_only") and reg["match"].startswith("magic/") and col["kind"] == "list"]
    ao_rel, ao_col = append_only[0]
    ao_first = resolve.Resolver(str(data), spec, None, []).load(ao_rel)
    for part in ao_col["path"].split("."):
        ao_first = ao_first[part]
    put("ai/wildlife.json", {"animals": [{"id": "deer", "spook_dist": 30}, {"id": "crow", "$pack": "remove"},
                                         {"id": "aurochs", "spook_dist": 9}]})
    put("config/schema.json", {})                                   # closed folder
    put("packs/registries.json", {"limits": {"max_packs": 9999}})   # the rule file itself
    put("themes/fantasy/quests/nouns.json", {"x": 1})               # another theme's documents
    put("ai/Valley_Clock.json", {"time_scale": 99})                 # a second spelling of a core path
    nested = {}
    cur = nested
    for part in ao_col["path"].split(".")[:-1]:
        cur[part] = {}
        cur = cur[part]
    cur[ao_col["path"].split(".")[-1]] = [{ao_col["key"]: ao_first[0][ao_col["key"]], "$pack": "remove"}]
    put(ao_rel, nested)
    (ov / "ai" / "evil.gd").write_text("extends Node", encoding="utf-8")   # never read: not a .json file

    r = resolve.Resolver(str(data), spec, "stoneage", [])
    rep = r.report()
    ids = [a["id"] for a in r.load("ai/wildlife.json")["animals"]]
    assert "crow" not in ids and ids[-1] == "aurochs"                    # add, override, remove: as a pack does
    assert [a for a in r.load("ai/wildlife.json")["animals"] if a["id"] == "deer"][0]["spook_dist"] == 30
    assert {e["layer"] for e in rep.events} == {"theme:stoneage"}
    refused = {e["file"]: e["reason"] for e in events(rep, "reject")}
    for rel in ("config/schema.json", "packs/registries.json", "themes/fantasy/quests/nouns.json"):
        assert refused[rel] == "a theme cannot override this path"
    assert refused["ai/Valley_Clock.json"] == "a theme cannot override this path"
    assert merge.APPEND_ONLY_REASON in refused[ao_rel]
    assert r.touched() == sorted(["ai/wildlife.json", ao_rel])
    assert r.load("ai/valley_clock.json") == core("ai/valley_clock.json")
    # A theme has no manifest, so no remove_files: every file the game ships is still there.
    assert all(not layer.remove_files for layer in r.layers)
    # A change by the theme is never a "conflict between packs"; a pack over the theme is not one either.
    from packlib import render
    p = make_pack(tmp_path, files={"ai/wildlife.json": {"animals": [{"id": "deer", "spook_dist": 31}]}})
    both = resolve.Resolver(str(data), spec, "stoneage", [p])
    assert render.conflicts(both.report().events) == []
    assert [e["previous"] for e in both.report().events if e["id"] == "deer"] == ["core", "theme:stoneage"]


def test_a_broken_pack_is_dropped_with_a_reason_and_the_rest_still_load(tmp_path, spec):
    good = make_pack(tmp_path, "good_pack", files={"ai/wildlife.json": {"animals": [{"id": "lynx", "spook_dist": 5}]}})
    bad = {
        "bad_json": make_pack(tmp_path, "bad_json"),
        "bad_script": make_pack(tmp_path, "bad_script", files={"ai/wildlife.json": {"animals": []}}),
        "bad_empty": str(tmp_path / "bad_empty"),
        "bad_type": make_pack(tmp_path, "bad_type"),
    }
    with open(os.path.join(bad["bad_json"], "pack.json"), "w", encoding="utf-8") as f:
        f.write("{\"format\": \"realm-pack/1\", ")                  # cut off in the middle
    for ext in ("tres", "tscn", "gd", "res"):
        with open(os.path.join(bad["bad_script"], "data", "ai", "thing." + ext), "w", encoding="utf-8") as f:
            f.write("[gd_resource type=\"Resource\" load_steps=2 format=3]")
    os.mkdir(bad["bad_empty"])
    with open(os.path.join(bad["bad_type"], "pack.json"), "w", encoding="utf-8") as f:
        f.write("[1, 2, 3]")
    r = resolve.Resolver(DATA, spec, None, [bad["bad_script"], good, bad["bad_json"], bad["bad_empty"], bad["bad_type"],
                                           str(tmp_path / "not_there")])
    rep = r.report()
    assert [layer["id"] for layer in r.describe_layers()] == ["core", "pack:good_pack"]
    assert "lynx" in [a["id"] for a in r.load("ai/wildlife.json")["animals"]]
    why = {}
    for e in events(rep, "reject"):
        why.setdefault(e["layer"], []).append(e["reason"])
    assert set(why) == {"pack:bad_json", "pack:bad_script", "pack:bad_empty", "pack:bad_type", "pack:not_there"}
    assert all(reason.startswith("pack refused: ") for reasons in why.values() for reason in reasons)
    assert sorted(why["pack:bad_script"]) == sorted(
        "pack refused: data/ai/thing.%s: packs are data only; .%s files are not allowed" % (e, e)
        for e in ("tres", "tscn", "gd", "res"))
    assert any("pack.json is not valid JSON" in x for x in why["pack:bad_json"])
    assert any("pack.json cannot read" in x for x in why["pack:bad_empty"])
    assert any("pack.json is not a JSON object" in x for x in why["pack:bad_type"])
    assert why["pack:not_there"] == ["pack refused: not a folder"]
    # Refused packs add nothing to the fingerprint: the data is exactly what the good pack alone gives.
    assert r.fingerprint() == resolve.Resolver(DATA, spec, None, [good]).fingerprint()


def test_a_change_inside_what_another_pack_replaced_whole_is_a_conflict(tmp_path, spec):
    from packlib import render
    traffic = core("ai/road_traffic.json")
    road = dict(traffic["roads"][0])
    scalar = next(k for k, v in traffic.items() if isinstance(v, dict) and k not in ("classes",)
                  and all(not isinstance(x, (dict, list)) for x in v.values()))
    inner = next(iter(traffic[scalar]))
    whole = dict(traffic[scalar])
    whole["$pack"] = "replace"
    a = make_pack(tmp_path, "aaa_pack", files={"ai/road_traffic.json": {scalar: whole, "roads": [dict(road, **{"$pack": "replace"})]}})
    b = make_pack(tmp_path, "bbb_pack", files={"ai/road_traffic.json": {scalar: {inner: traffic[scalar][inner]}}})
    for order in ([a, b], [b, a]):
        r = resolve.Resolver(DATA, spec, None, order)
        got = [(e["where"], e["action"], e["layer"], e["previous"]) for e in render.conflicts(r.report().events)]
        assert got == [(scalar + "." + inner, "set", "pack:bbb_pack", "pack:aaa_pack")]
    alone = resolve.Resolver(DATA, spec, None, [b])
    assert [e["previous"] for e in alone.report().events] == ["core"]
