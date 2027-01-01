"""Tests for tools/audio_audit (JOB-034).

Uses synthetic temp fixtures (positive + negative cases per rule) and a live integration check
against the repository's real data/, game/audio/, and data/audio/sound_requests.json.
No conftest.py, so this suite never clashes with other tools' pytest suites.
"""
from __future__ import annotations

import copy
import importlib.util
import json
import os
import shutil

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
SIBLINGS = {      # manifest beside sounds.json: its cues
    "mount_sounds.json": 20,        # prod-mount-b
    "creature_sounds.json": 125,    # creatures
    "moment_sounds.json": 113,      # AU, for the dungeon kinds' moments, two lords, the torch, places with a moment of their own, the barrow king
    "deed_sounds.json": 79,        # AU, the journal's card and the goal line, trees felled, a horse bitten, shoves, falls, puzzle pieces, ladders, the lantern, a lord's hall, a bench sat on
    "place_sounds.json": 314,       # AU places
    "people_sounds.json": 708,      # cloud AU people
    "score_sounds.json": 65,        # cloud AU, music: 39 pieces (seven of them the wild of other lands), the war's drums, the fight's two layers, 11 ballads with 12 voices
    "voice_sounds.json": 99,        # cloud AU, voices: eleven peoples, nine throats each
}

_spec = importlib.util.spec_from_file_location("audio_audit_under_test", os.path.join(TOOL, "audio_audit.py"))
aa = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(aa)


# --------------------------------------------------------------------------- minimal synthetic fixture builder
def _write_json(path: str, obj: dict) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(obj, f, indent=2)
        f.write("\n")


def _touch(path: str, content: bytes = b"ID3dummy") -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(content)


def make_fixture(tmp_path):
    """Create a minimal valid RealmGDX-like tree in tmp_path and return (paths_dict, sounds_doc, requests_doc)."""
    root = tmp_path / "repo"
    data = root / "data"
    assets = root / "game" / "audio"
    sounds_path = assets / "sounds.json"
    requests_path = data / "audio" / "sound_requests.json"
    surfaces_path = root / "spikes" / "m4_dungeon" / "surfaces" / "material_audio.gd"

    _write_json(str(data / "combat" / "families.json"), {
        "families": [{"id": "blade"}, {"id": "blunt"}],
    })
    _write_json(str(data / "combat" / "weapons.json"), {
        "melee": [{"id": "wpn.blade.arming"}],
        "ranged": [],
        "thrown": [],
        "ammo": [],
    })
    _write_json(str(data / "combat" / "gear_materials.json"), {
        "materials": [
            {"id": "gear.fiber", "used_for": ["armour"]},
            {"id": "gear.ferrous", "used_for": ["armour", "weapons"]},
            {"id": "gear.stone", "used_for": ["weapons"]},
        ],
    })
    _write_json(str(data / "magic" / "substances.json"), {
        "substances": [
            {"id": "heat", "school": "school.heat", "rollout": "M9"},
            {"id": "cold", "school": "school.cold", "rollout": "M9"},
        ],
    })
    _write_json(str(data / "magic" / "forms.json"), {
        "forms": [{"id": "bolt"}, {"id": "touch"}],
    })
    _write_json(str(data / "magic" / "interactions.json"), {
        "interactions": [{"id": "extinguish"}],
    })
    _write_json(str(data / "monsters" / "bodies.json"), {
        "plans": {"quadruped_canid": {}, "spirit": {}},
    })
    _write_json(str(data / "monsters" / "archetypes.json"), {
        "archetypes": {"wolf": {"body": "quadruped_canid"}},
    })
    _write_json(str(data / "biomes" / "_index.json"), {
        "biomes": [
            {"id": "temperate_meadow", "family": "temperate", "layer": "surface"},
            {"id": "underdeep", "family": "subterranean", "layer": "underground"},
        ],
    })

    os.makedirs(surfaces_path.parent, exist_ok=True)
    surfaces_path.write_text(
        'const SURFACE_SFX := {\n'
        '\tVoxelPalette.Surface.STONE: {step = &"step_stone", land = &"land_stone", hit = &"impact_stone"},\n'
        '\tVoxelPalette.Surface.GRASS: {step = &"step_grass", land = &"land_grass", hit = &"rustle_leaf"},\n'
        '}\n',
        encoding="utf-8",
    )

    sounds_doc = {
        "_doc": "fixture sounds",
        "sounds": [
            {"name": "amb_hall", "kind": "amb", "seconds": 22, "prompt": "Cavern room tone, loopable, no music"},
            {"name": "page_turn", "kind": "sfx", "seconds": 0.6, "prompt": "Parchment page turn, no music"},
            {"name": "step_stone_1", "kind": "sfx", "seconds": 0.5, "prompt": "Boot step on stone, no music"},
            {"name": "land_stone", "kind": "sfx", "seconds": 0.7, "prompt": "Boot landing on stone, no music"},
        ],
    }
    _write_json(str(sounds_path), sounds_doc)
    _touch(str(assets / "amb" / "amb_hall.mp3"))
    _touch(str(assets / "sfx" / "page_turn.mp3"))
    _touch(str(assets / "sfx" / "step_stone_1.mp3"))
    _touch(str(assets / "sfx" / "land_stone.mp3"))

    requests_doc = {
        "schema": "realm-audio-requests/1",
        "version": 1,
        "sounds": [
            {
                "name": "wpn_swing_blade",
                "kind": "sfx",
                "seconds": 0.5,
                "prompt": "Sword swing through air, no music",
                "category": "combat",
                "priority": 1,
                "covers": ["weapon:blade:swing"],
            },
            {
                "name": "wpn_swing_blunt",
                "kind": "sfx",
                "seconds": 0.6,
                "prompt": "Heavy mace swing through air, no music",
                "category": "combat",
                "priority": 1,
                "covers": ["weapon:blunt:swing"],
            },
            {
                "name": "hit_all",
                "kind": "sfx",
                "seconds": 0.5,
                "prompt": "Weapon hitting flesh, cloth, and steel, no music",
                "category": "combat",
                "priority": 1,
                "covers": [
                    "armour:flesh",
                    "armour:gear.fiber",
                    "armour:gear.ferrous",
                    "weapon:blade:hit",
                    "weapon:blunt:hit",
                ],
            },
            {
                "name": "combat_block",
                "kind": "sfx",
                "seconds": 0.6,
                "prompt": "Weapon blocking incoming blow, no music",
                "category": "combat",
                "priority": 1,
                "covers": ["weapon:blade:block", "weapon:blunt:block"],
            },
            {
                "name": "combat_parry",
                "kind": "sfx",
                "seconds": 0.7,
                "prompt": "Bright metallic parry clash, no music",
                "category": "combat",
                "priority": 1,
                "covers": ["weapon:blade:parry", "weapon:blunt:parry"],
            },
            {
                "name": "step_grass",
                "kind": "sfx",
                "seconds": 0.5,
                "prompt": "Boot step on meadow grass, no music",
                "category": "surface",
                "priority": 1,
                "covers": ["surface:step_grass"],
            },
            {
                "name": "ui_bundle",
                "kind": "sfx",
                "seconds": 0.4,
                "prompt": "Crisp wooden UI tap and chime, no music",
                "category": "ui",
                "priority": 1,
                "covers": [
                    "ui:panel_open",
                    "ui:panel_close",
                    "ui:hover_click",
                    "ui:coin_clink",
                    "ui:toast_notice",
                    "ui:level_unlock",
                ],
            },
            {
                "name": "spell_heat_cast",
                "kind": "sfx",
                "seconds": 0.9,
                "prompt": "Flame spell cast whoosh, no music",
                "category": "magic",
                "priority": 2,
                "covers": ["spell:heat:cast", "spell_form:bolt", "spell_form:touch"],
            },
            {
                "name": "spell_heat_impact",
                "kind": "sfx",
                "seconds": 1.0,
                "prompt": "Fire burst on stone, no music",
                "category": "magic",
                "priority": 2,
                "covers": ["spell:heat:impact"],
            },
            {
                "name": "spell_cold_cast",
                "kind": "sfx",
                "seconds": 0.9,
                "prompt": "Icy gust frost cast, no music",
                "category": "magic",
                "priority": 2,
                "covers": ["spell:cold:cast"],
            },
            {
                "name": "spell_cold_impact",
                "kind": "sfx",
                "seconds": 1.0,
                "prompt": "Crystalline ice impact snap, no music",
                "category": "magic",
                "priority": 2,
                "covers": ["spell:cold:impact"],
            },
            {
                "name": "matter_ignite",
                "kind": "sfx",
                "seconds": 1.1,
                "prompt": "Dry thatch bursting into flame, no music",
                "category": "matter",
                "priority": 2,
                "covers": ["matter:ignition", "matter:quench_steam", "matter:freeze", "matter:electric_arc", "matter:corrosion"],
            },
            {
                "name": "matter_fire_spread",
                "kind": "loop",
                "seconds": 10,
                "prompt": "Roaring spreading timber fire, loopable, no music",
                "category": "matter",
                "priority": 2,
                "covers": ["matter:fire_spread", "matter:sanctity_ward"],
            },
            {
                "name": "actor_hurt",
                "kind": "sfx",
                "seconds": 0.6,
                "prompt": "Short wounded cry, no words, no music",
                "category": "actor",
                "priority": 2,
                "covers": ["body:humanoid:hurt", "body:quadruped_canid:hurt", "body:spirit:hurt"],
            },
            {
                "name": "actor_death",
                "kind": "sfx",
                "seconds": 1.3,
                "prompt": "Fading collapse groan, no words, no music",
                "category": "actor",
                "priority": 2,
                "covers": ["body:humanoid:death", "body:quadruped_canid:death", "body:spirit:death"],
            },
            {
                "name": "amb_temperate",
                "kind": "amb",
                "seconds": 22,
                "influence": 0.45,
                "prompt": "Open meadow breeze and distant birds, seamless loop, no music",
                "category": "biome",
                "priority": 3,
                "covers": ["biome:temperate"],
            },
        ],
    }
    _write_json(str(requests_path), requests_doc)

    paths = {
        "root": root,
        "data": data,
        "assets": assets,
        "sounds": sounds_path,
        "requests": requests_path,
        "surfaces": surfaces_path,
        "out": tmp_path / "report.md",
        "json": tmp_path / "report.json",
    }
    return paths, sounds_doc, requests_doc


def _run(paths, *, strict: bool = True, with_requests: bool = True):
    argv = [
        "--data", str(paths["data"]),
        "--sounds", str(paths["sounds"]),
        "--assets", str(paths["assets"]),
        "--surfaces", str(paths["surfaces"]),
        "--out", str(paths["out"]),
        "--json", str(paths["json"]),
    ]
    if with_requests:
        argv += ["--requests", str(paths["requests"])]
    if strict:
        argv.append("--strict")
    rc = aa.main(argv)
    payload = json.loads(paths["json"].read_text(encoding="utf-8")) if paths["json"].exists() else None
    return rc, payload


def _codes(rows):
    return [r[0] for r in rows]


# --------------------------------------------------------------------------- positive tests
def test_clean_fixture_passes_strict_and_writes_reports(tmp_path):
    paths, _, _ = make_fixture(tmp_path)
    before_game = sorted(os.listdir(paths["assets"]))
    rc, payload = _run(paths, strict=True)
    assert rc == 0
    assert payload["summary"]["errors"] == 0
    assert payload["summary"]["warnings"] == 0
    assert payload["summary"]["existing_sounds"] == 4
    assert payload["summary"]["existing_base_cues"] == 4
    assert payload["summary"]["requested_sounds"] == 16
    assert payload["coverage"]["weapon_phases"]["uncovered"] == 0
    assert payload["coverage"]["spell_schools"]["uncovered"] == 0
    assert payload["coverage"]["biome_families"]["uncovered"] == 0
    # Deferred material_audio.gd cues (impact_stone, land_grass, rustle_leaf) reported as I01
    assert set(payload["uncovered"]["surfaces"]) == {"surface:impact_stone", "surface:land_grass", "surface:rustle_leaf"}
    assert "Audio coverage audit report" in paths["out"].read_text(encoding="utf-8")
    # Tool never writes into game/**
    assert sorted(os.listdir(paths["assets"])) == before_game


def test_real_repo_passes_strict(tmp_path):
    out_md = tmp_path / "real_audio.md"
    out_js = tmp_path / "real_audio.json"
    rc = aa.main([
        "--data", os.path.join(REPO, "data"),
        "--sounds", os.path.join(REPO, "game", "audio", "sounds.json"),
        "--assets", os.path.join(REPO, "game", "audio"),
        "--requests", os.path.join(REPO, "data", "audio", "sound_requests.json"),
        "--out", str(out_md),
        "--json", str(out_js),
        "--strict",
    ])
    assert rc == 0
    payload = json.loads(out_js.read_text(encoding="utf-8"))
    assert payload["summary"]["errors"] == 0
    assert payload["summary"]["warnings"] == 0
    assert payload["summary"]["existing_sounds"] == 146
    # sounds.json's 146 plus the siblings on disk; each lane pins its own number in SIBLINGS
    assert payload["summary"]["extra_sounds"] == sum(SIBLINGS.values())
    assert payload["summary"]["existing_on_disk"] == 146 + payload["summary"]["extra_sounds"]
    assert payload["summary"]["missing_assets"] == 0
    assert payload["summary"]["orphan_assets"] == 0
    assert payload["summary"]["requested_sounds"] == 0
    for key in ("weapon_phases", "armour_materials", "spell_schools", "matter_reactions", "body_types", "biome_families", "ui_cues"):
        assert payload["coverage"][key]["uncovered"] == 0, f"uncovered items in {key}"
        assert payload["coverage"][key]["existing"] == payload["coverage"][key]["total"], f"not on disk in {key}"


def test_real_repo_without_requests_reports_existing_gaps(tmp_path):
    out_js = tmp_path / "gaps_only.json"
    rc = aa.main([
        "--data", os.path.join(REPO, "data"),
        "--sounds", os.path.join(REPO, "game", "audio", "sounds.json"),
        "--assets", os.path.join(REPO, "game", "audio"),
        "--json", str(out_js),
    ])
    assert rc == 0  # all 146 assets on disk satisfy every required domain even without --requests
    payload = json.loads(out_js.read_text(encoding="utf-8"))
    assert payload["summary"]["errors"] == 0
    assert payload["summary"]["warnings"] == 0
    assert payload["summary"]["existing_sounds"] == 146
    # sounds.json's 146 plus the siblings on disk; each lane pins its own number in SIBLINGS
    assert payload["summary"]["extra_sounds"] == sum(SIBLINGS.values())
    assert payload["summary"]["existing_on_disk"] == 146 + payload["summary"]["extra_sounds"]
    assert payload["summary"]["requested_sounds"] == 0
    assert payload["coverage"]["weapon_phases"]["uncovered"] == 0
    assert payload["coverage"]["armour_materials"]["uncovered"] == 0
    assert payload["coverage"]["spell_schools"]["uncovered"] == 0
    assert payload["coverage"]["matter_reactions"]["uncovered"] == 0
    assert payload["coverage"]["body_types"]["uncovered"] == 0
    assert payload["coverage"]["biome_families"]["existing"] == 12
    assert payload["coverage"]["biome_families"]["uncovered"] == 0
    assert payload["coverage"]["ui_cues"]["existing"] == 7
    assert payload["coverage"]["surfaces"]["existing"] == payload["coverage"]["surfaces"]["total"] == 26   # A64


# --------------------------------------------------------------------------- negative tests
def test_each_sibling_manifest_has_its_pinned_number():
    folder = os.path.join(REPO, "game", "audio")
    have = {f: len(json.load(open(os.path.join(folder, f), encoding="utf-8"))["sounds"])
            for f in os.listdir(folder) if f.endswith("_sounds.json")}
    assert have == SIBLINGS


def test_a_long_one_shot_beside_the_catalogue_must_say_why(tmp_path):
    row = {"name": "x_long", "kind": "sfx", "seconds": 14.0, "prompt": "water rises, no music", "ext": "ogg"}
    os.makedirs(tmp_path / "sfx")
    (tmp_path / "sfx" / "x_long.ogg").write_bytes(b"OggS")
    (tmp_path / "sounds.json").write_text('{"sounds": []}', encoding="utf-8")
    codes = []
    for extra in ({}, {"long_because": "it lasts as long as the basin fills"}, {"long_because": "too long all the same", "seconds": 31.0}):
        rep = aa.Report()
        aa.scan_existing_assets({"sounds": []}, str(tmp_path), rep, {"x_sounds.json": {"sounds": [{**row, **extra}]}})
        codes.append([e["code"] if isinstance(e, dict) else e[0] for e in rep.errors])
    assert "E05" in codes[0] and "E05" not in codes[1] and "E05" in codes[2]


def test_duplicate_name_in_requests_fails_e02(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    req["sounds"].append(copy.deepcopy(req["sounds"][0]))
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    assert "E02" in _codes(payload["errors"])


def test_duplicate_name_in_sounds_json_fails_e02(tmp_path):
    paths, sounds, _ = make_fixture(tmp_path)
    sounds["sounds"].append(copy.deepcopy(sounds["sounds"][0]))
    _write_json(str(paths["sounds"]), sounds)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    assert "E02" in _codes(payload["errors"])


def test_collision_with_existing_sounds_json_fails_e03(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    req["sounds"].append({
        "name": "page_turn",
        "kind": "sfx",
        "seconds": 0.5,
        "prompt": "Duplicate parchment turn, no music",
        "category": "ui",
        "priority": 3,
        "covers": ["ui:parchment_turn"],
    })
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    assert any(code == "E03" and item == "page_turn" for code, item, _ in payload["errors"])


def test_missing_asset_e01_and_orphan_asset_w01(tmp_path):
    paths, _, _ = make_fixture(tmp_path)
    os.remove(paths["assets"] / "sfx" / "land_stone.mp3")
    _touch(str(paths["assets"] / "sfx" / "stray_unlisted.mp3"))
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    assert any(code == "E01" and item == "land_stone" for code, item, _ in payload["errors"])
    assert any(code == "W01" and "stray_unlisted.mp3" in item for code, item, _ in payload["warnings"])


def test_missing_no_music_in_sfx_and_amb_fails_e06(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    req["sounds"][0]["prompt"] = "Sword swing through air"
    req["sounds"][-1]["prompt"] = "Open meadow wind, loopable"
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    e06_items = [item for code, item, _ in payload["errors"] if code == "E06"]
    assert "wpn_swing_blade" in e06_items
    assert "amb_temperate" in e06_items


def test_looping_ambience_and_loop_missing_loopable_fails_e06(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    for e in req["sounds"]:
        if e["name"] == "amb_temperate":
            e["prompt"] = "Open meadow breeze and distant birds, no music"
        if e["name"] == "matter_fire_spread":
            e["prompt"] = "Roaring spreading fire, no music"
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    e06_items = [item for code, item, _ in payload["errors"] if code == "E06"]
    assert "amb_temperate" in e06_items
    assert "matter_fire_spread" in e06_items


def test_invalid_seconds_bounds_fails_e05(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    req["sounds"][0]["seconds"] = 0
    req["sounds"][-1]["seconds"] = 3.0  # amb must be >= 10s
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    e05_items = [item for code, item, _ in payload["errors"] if code == "E05"]
    assert "wpn_swing_blade" in e05_items
    assert "amb_temperate" in e05_items


def test_schema_validation_errors_e04(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    req["sounds"].append({
        "name": "BadName",
        "kind": "sfx",
        "seconds": 0.5,
        "prompt": "Bad name, no music",
        "category": "ui",
        "priority": 3,
        "covers": ["ui:hover_click"],
    })
    req["sounds"].append({
        "name": "bad_fields",
        "kind": "podcast",
        "seconds": 0.5,
        "prompt": "",
        "category": "unknown_cat",
        "priority": 9,
        "influence": 2.5,
        "covers": [],
    })
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    assert _codes(payload["errors"]).count("E04") >= 5


def test_uncovered_weapon_family_fails_e07(tmp_path):
    paths, _, _ = make_fixture(tmp_path)
    _write_json(str(paths["data"] / "combat" / "families.json"), {
        "families": [{"id": "blade"}, {"id": "blunt"}, {"id": "polearm"}],
    })
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    e07 = [item for code, item, _ in payload["errors"] if code == "E07"]
    assert "weapon:polearm:swing" in e07
    assert "weapon:polearm:parry" in e07


def test_uncovered_armour_material_fails_e07(tmp_path):
    paths, _, _ = make_fixture(tmp_path)
    _write_json(str(paths["data"] / "combat" / "gear_materials.json"), {
        "materials": [
            {"id": "gear.fiber", "used_for": ["armour"]},
            {"id": "gear.ferrous", "used_for": ["armour"]},
            {"id": "gear.bone", "used_for": ["armour"]},
        ],
    })
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    assert any(code == "E07" and item == "armour:gear.bone" for code, item, _ in payload["errors"])


def test_uncovered_spell_school_fails_e08(tmp_path):
    paths, _, _ = make_fixture(tmp_path)
    _write_json(str(paths["data"] / "magic" / "substances.json"), {
        "substances": [
            {"id": "heat", "school": "school.heat", "rollout": "M9"},
            {"id": "cold", "school": "school.cold", "rollout": "M9"},
            {"id": "rot", "school": "school.rot", "rollout": "M9"},
        ],
    })
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    e08 = [item for code, item, _ in payload["errors"] if code == "E08"]
    assert "spell:rot:cast" in e08
    assert "spell:rot:impact" in e08


def test_uncovered_body_type_fails_e09(tmp_path):
    paths, _, _ = make_fixture(tmp_path)
    _write_json(str(paths["data"] / "monsters" / "bodies.json"), {
        "plans": {"quadruped_canid": {}, "spirit": {}, "wyrm": {}},
    })
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    e09 = [item for code, item, _ in payload["errors"] if code == "E09"]
    assert "body:wyrm:hurt" in e09
    assert "body:wyrm:death" in e09


def test_uncovered_matter_biome_and_ui_fail_e10_e11(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    req["sounds"] = [
        e for e in req["sounds"]
        if e["name"] not in ("matter_fire_spread", "amb_temperate", "ui_bundle")
    ]
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    codes = set(_codes(payload["errors"]))
    assert "E10" in codes
    assert "E11" in codes


def test_invalid_cover_tag_and_non_amb_biome_fail_e12(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    for e in req["sounds"]:
        if e["name"] == "amb_temperate":
            e["kind"] = "sfx"
            e["seconds"] = 2.0
    req["sounds"][0]["covers"].append("weapon:laser:swing")
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 1
    e12 = [(item, msg) for code, item, msg in payload["errors"] if code == "E12"]
    assert any(item == "wpn_swing_blade" for item, _ in e12)
    assert any(item == "amb_temperate" and "kind='amb'" in msg for item, msg in e12)


def test_priority_order_warning_w02_and_base_shadow_w03(tmp_path):
    paths, _, req = make_fixture(tmp_path)
    # Put a P1 request after P3 and shadow step_stone_1's base cue
    req["sounds"].append({
        "name": "step_stone",
        "kind": "sfx",
        "seconds": 0.5,
        "prompt": "Stone step shadow test, no music",
        "category": "surface",
        "priority": 1,
        "covers": ["surface:step_stone"],
    })
    _write_json(str(paths["requests"]), req)
    rc, payload = _run(paths, strict=True)
    assert rc == 0  # warnings do not fail --strict
    wcodes = set(_codes(payload["warnings"]))
    assert "W02" in wcodes
    assert "W03" in wcodes


def test_missing_or_malformed_input_returns_exit_2(tmp_path):
    paths, _, _ = make_fixture(tmp_path)
    paths["requests"].write_text("{not valid json", encoding="utf-8")
    rc = aa.main([
        "--data", str(paths["data"]),
        "--sounds", str(paths["sounds"]),
        "--assets", str(paths["assets"]),
        "--requests", str(paths["requests"]),
    ])
    assert rc == 2


def test_a_surface_cue_taken_away_is_caught(tmp_path):
    """A64: 26 of 26. Planted: one cue's row gone, then its row there but its file gone; both times 25, and it is named."""
    audio = tmp_path / "audio"
    shutil.copytree(os.path.join(REPO, "game", "audio"), audio, ignore=shutil.ignore_patterns("*.import", "*.gd", "*.uid", "tests"), copy_function=os.symlink)
    man = audio / "people_sounds.json"
    doc = json.loads(man.read_text(encoding="utf-8"))
    man.unlink()

    def surfaces(rows):
        man.write_text(json.dumps({**doc, "sounds": rows}), encoding="utf-8")
        out = tmp_path / "s.json"
        aa.main(["--data", os.path.join(REPO, "data"), "--sounds", str(audio / "sounds.json"), "--assets", str(audio), "--json", str(out),
                 "--surfaces", os.path.join(REPO, "spikes", "m4_dungeon", "surfaces", "material_audio.gd")])
        p = json.loads(out.read_text(encoding="utf-8"))
        return p["coverage"]["surfaces"]["existing"], p["uncovered"]["surfaces"]

    assert surfaces(doc["sounds"]) == (26, [])
    assert surfaces([s for s in doc["sounds"] if s["name"] != "step_mud"]) == (25, ["surface:step_mud"])
    (audio / "sfx" / "clink_glass.ogg").unlink()
    assert surfaces(doc["sounds"]) == (25, ["surface:clink_glass"])
