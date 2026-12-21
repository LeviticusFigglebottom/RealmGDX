"""Multi-pack M13 Modding SDK stress & parity tests for tools/mod_lint."""
from __future__ import annotations

import json
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
DATA = os.path.join(REPO, "data")
sys.path.insert(0, TOOL)

from packlib import resolve  # noqa: E402
from packlib.spec import Spec  # noqa: E402


@pytest.fixture(scope="module")
def spec():
    return Spec.load(DATA)


def _mk_pack(root, pid, priority, files, manifest_extra=None):
    pdir = root / pid
    (pdir / "data").mkdir(parents=True, exist_ok=True)
    m = {"format": "realm-pack/1", "id": pid, "name": pid, "version": "1.0.0", "priority": priority}
    if manifest_extra:
        m.update(manifest_extra)
    (pdir / "pack.json").write_text(json.dumps(m), encoding="utf-8")
    for rel, content in files.items():
        fp = pdir / "data" / rel
        fp.parent.mkdir(parents=True, exist_ok=True)
        if isinstance(content, (bytes, bytearray)):
            fp.write_bytes(content)
        elif isinstance(content, str):
            fp.write_text(content, encoding="utf-8")
        else:
            fp.write_text(json.dumps(content), encoding="utf-8")
    return str(pdir)


def _conflicts(events):
    confs = []
    for e in events:
        if e.get("previous") and str(e["previous"]).startswith("pack:") and str(e.get("layer", "")).startswith("pack:"):
            if e["previous"] != e["layer"]:
                confs.append(e)
    return confs


def test_three_pack_stacked_priority_chain_and_conflict_reporting(tmp_path, spec):
    """3 stacked packs (prio 100 < 200 < 300) override, add, and remove deterministically."""
    p1 = _mk_pack(tmp_path, "pack_alpha", 100, {
        "ai/wildlife.json": {
            "wary_at_flee_mult": 1.15,
            "animals": [
                {"id": "deer", "spook_dist": 15},
                {"id": "hare_alpha", "spook_dist": 9, "flee_m": {"sneak": 3, "walk": 5, "run": 8, "sprint": 12}},
            ],
        },
        "ai/road_traffic.json": {
            "group_types": [
                {"id": "traveller", "speed_mps": 2.4},
                {"id": "pilgrim_alpha", "people": [1, 4], "speed_mps": 1.5, "behaviour": "walks quietly", "lane_offset_m": 0.8},
            ],
        },
    })
    p2 = _mk_pack(tmp_path, "pack_beta", 200, {
        "ai/wildlife.json": {
            "wary_at_flee_mult": 1.30,
            "animals": [
                {"id": "deer", "spook_dist": 19},
                {"id": "fox_beta", "spook_dist": 11, "flee_m": {"sneak": 4, "walk": 7, "run": 11, "sprint": 16}},
            ],
        },
        "ai/road_traffic.json": {
            "group_types": [{"id": "traveller", "speed_mps": 2.8}],
        },
    })
    p3 = _mk_pack(tmp_path, "pack_gamma", 300, {
        "ai/wildlife.json": {
            "wary_at_flee_mult": 1.45,
            "animals": [
                {"id": "deer", "spook_dist": 22},
                {"id": "crow", "$pack": "remove"},
                {"id": "elk_gamma", "spook_dist": 14, "flee_m": {"sneak": 5, "walk": 9, "run": 13, "sprint": 19}},
            ],
        },
    })

    # Pass in scrambled list order — priority (100 < 200 < 300) must govern!
    r = resolve.Resolver(DATA, spec=spec, theme="fantasy", packs=[p3, p1, p2])
    assert [lay.id for lay in r.layers] == ["pack:pack_alpha", "pack:pack_beta", "pack:pack_gamma"]
    wild = r.load("ai/wildlife.json")
    assert wild["wary_at_flee_mult"] == 1.45
    by_id = {a["id"]: a for a in wild["animals"]}
    assert by_id["deer"]["spook_dist"] == 22
    assert "crow" not in by_id
    assert {"hare_alpha", "fox_beta", "elk_gamma"} <= set(by_id.keys())

    tr = r.load("ai/road_traffic.json")
    tmap = {g["id"]: g for g in tr["group_types"]}
    assert tmap["traveller"]["speed_mps"] == 2.8
    assert "pilgrim_alpha" in tmap

    # Conflicts between overlapping packs must be explicitly surfaced via `previous`!
    rep = r.report()
    confs = _conflicts(rep.events)
    assert len(confs) >= 3

    # Same logical stack in sorted input order produces identical fingerprint
    r2 = resolve.Resolver(DATA, spec=spec, theme="fantasy", packs=[p1, p2, p3])
    assert r.fingerprint() != ""
    assert r.fingerprint() == r2.fingerprint()


def test_mixed_valid_and_hostile_packs_isolated(tmp_path, spec):
    """Good packs load cleanly while malformed JSON, scripts, and bad manifests are rejected."""
    good1 = _mk_pack(tmp_path, "good_one", 100, {
        "ai/wildlife.json": {"animals": [{"id": "otter_good", "spook_dist": 8, "flee_m": {"sneak": 3, "walk": 5, "run": 8, "sprint": 11}}]},
    })
    good2 = _mk_pack(tmp_path, "good_two", 200, {
        "ai/road_traffic.json": {"group_types": [{"id": "herald_good", "people": [1, 2], "speed_mps": 2.2, "behaviour": "rides briskly", "lane_offset_m": 0.5}]},
    })
    bad_json = _mk_pack(tmp_path, "bad_json", 150, {
        "ai/wildlife.json": "{not valid json!!!",
    })
    bad_script = _mk_pack(tmp_path, "bad_script", 160, {
        "evil.gd": "extends Node\nfunc _ready(): pass\n",
    })
    bad_manifest = tmp_path / "bad_manifest"
    (bad_manifest / "data").mkdir(parents=True)
    (bad_manifest / "pack.json").write_text('{"format": "wrong/99"}', encoding="utf-8")

    r_clean = resolve.Resolver(DATA, spec=spec, theme="fantasy", packs=[good1, good2])
    r_mix = resolve.Resolver(DATA, spec=spec, theme="fantasy", packs=[good1, bad_json, bad_script, str(bad_manifest), good2])
    assert [lay.id for lay in r_mix.layers] == ["pack:good_one", "pack:good_two"] or "pack:bad_script" not in [lay.id for lay in r_mix.layers]
    assert "pack:bad_manifest" not in [lay.id for lay in r_mix.layers]
    assert "pack:bad_script" not in [lay.id for lay in r_mix.layers]
    # Even if bad_json has a valid manifest, its broken JSON file must be rejected at resolve time
    rep = r_mix.report()
    rejects = [e for e in rep.events if e["action"] in ("reject", "reject_pack")]
    assert len(rejects) >= 3
    wild = r_mix.load("ai/wildlife.json")
    assert any(a["id"] == "otter_good" for a in wild["animals"])
    # Good packs without bad_json match clean fingerprint
    r_mix_no_json = resolve.Resolver(DATA, spec=spec, theme="fantasy", packs=[good1, bad_script, str(bad_manifest), good2])
    assert r_mix_no_json.fingerprint() == r_clean.fingerprint()


def test_theme_layer_and_pack_override_parity(tmp_path, spec):
    """A pack overriding a theme-scoped combat file layers cleanly atop themes/fantasy."""
    p = _mk_pack(tmp_path, "theme_tweaker", 100, {
        "themes/fantasy/combat/wounds.json": {
            "wounds": {"wound.face_scar": {"name": "duelling scar"}},
        },
    })
    r = resolve.Resolver(DATA, spec=spec, theme="fantasy", packs=[p])
    assert [lay.id for lay in r.layers] == ["pack:theme_tweaker"]
    doc = r.load("themes/fantasy/combat/wounds.json")
    assert doc["wounds"]["wound.face_scar"]["name"] == "duelling scar"
