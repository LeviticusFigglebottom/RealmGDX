"""Planted faults for skill_trees_lint: a clean fixture passes; each fault is caught by its code."""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import skill_trees_lint as L  # noqa: E402

ATTRS = ["a1", "a2", "a3", "a4", "a5", "a6"]


def _w(root, rel, obj):
    p = os.path.join(root, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        if isinstance(obj, str):
            f.write(obj)
        else:
            json.dump(obj, f)


def build(root, mutate=None):
    skills = {a: [f"{a}_s{i}" for i in range(3)] for a in ATTRS}
    rules = {"rules": {"tiers": 2}, "attributes": [{"id": a, "skills": skills[a]} for a in ATTRS],
             "effect_keys": {
                 "k.mul": {"op": "mul", "min": 0.5, "max": 1.5, "consumer": "game/c.gd", "scopes": ["self", "band"]},
                 "k.add": {"op": "add", "min": 0, "max": 10, "consumer": "game/c.gd", "scopes": ["self"]}}}
    files = {}
    for a in ATTRS:
        for s in skills[a]:
            perks = []
            for t in (1, 2):
                perks.append({"id": f"{s}_{t}a", "tier": t, "side": "a", "effects": [{"key": "k.mul", "value": 1.2}]})
                perks.append({"id": f"{s}_{t}b", "tier": t, "side": "b", "effects": [{"key": "k.add", "value": 3}]})
            files[s] = {"skill": {}, "sources": {f"{s}_use": {"skill": s, "xp": 10, "hook": "game/h.gd"}}, "perks": perks}
    words = {"attributes": {a: {"name": a, "doc": "d"} for a in ATTRS}}
    if mutate:
        mutate(rules, files, words)
    _w(root, "data/progression/skill_trees/rules.json", rules)
    hook_text = "\n".join(f'use("{sid}")' for f in files.values() for sid in f.get("sources", {}))
    _w(root, "game/h.gd", hook_text)
    _w(root, "game/c.gd", 'fx(slot, "k.mul") fx(slot, "k.add")')
    _w(root, "data/combat/perks.json", {"perks": [{"id": "old_25"}]})
    for s, f in files.items():
        _w(root, f"data/progression/skill_trees/{s}.json", f)
        pw = {p["id"]: {"name": p["id"], "doc": "d"} for p in f["perks"]}
        for th in ("fantasy", "prehistoric"):
            _w(root, f"data/themes/{th}/progression/skill_trees/{s}.json", {"skill": {"name": s, "doc": "d"}, "perks": pw})
    for th in ("fantasy", "prehistoric"):
        _w(root, f"data/themes/{th}/progression/skill_trees/rules.json", words)
    return root


def codes(root):
    return {f["code"] for f in L.lint(str(root))}


def test_clean(tmp_path):
    assert L.lint(str(build(tmp_path))) == []


def test_real_data_clean():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
    assert L.lint(root) == []


def _first(files):
    return files[sorted(files)[0]]


def test_st01_attribute_count(tmp_path):
    assert "ST01" in codes(build(tmp_path, lambda r, f, w: r["attributes"].pop()))


def test_st02_missing_side(tmp_path):
    assert "ST02" in codes(build(tmp_path, lambda r, f, w: _first(f)["perks"].pop()))


def test_st03_no_effect(tmp_path):
    def m(r, f, w):
        _first(f)["perks"][0]["effects"] = []
    assert "ST03" in codes(build(tmp_path, m))


def test_st03_legacy_unknown(tmp_path):
    def m(r, f, w):
        _first(f)["perks"][0]["legacy"] = "nope_25"
    assert "ST03" in codes(build(tmp_path, m))


def test_st04_unregistered(tmp_path):
    def m(r, f, w):
        _first(f)["perks"][0]["effects"] = [{"key": "k.ghost", "value": 1.3}]
    assert "ST04" in codes(build(tmp_path, m))


def test_st05_scope(tmp_path):
    def m(r, f, w):
        _first(f)["perks"][1]["effects"] = [{"key": "k.add", "value": 3, "scope": "town"}]
    assert "ST05" in codes(build(tmp_path, m))


def test_st06_bounds(tmp_path):
    def m(r, f, w):
        _first(f)["perks"][0]["effects"] = [{"key": "k.mul", "value": 2.0}]
    assert "ST06" in codes(build(tmp_path, m))


def test_st07_token_bonus(tmp_path):
    def m(r, f, w):
        _first(f)["perks"][0]["effects"] = [{"key": "k.mul", "value": 1.02}]
    assert "ST07" in codes(build(tmp_path, m))


def test_st08_same_thing_bigger(tmp_path):
    def m(r, f, w):
        _first(f)["perks"][1]["effects"] = [{"key": "k.mul", "value": 1.3}]
    assert "ST08" in codes(build(tmp_path, m))


def test_st09_consumer_never_reads(tmp_path):
    def m(r, f, w):
        r["effect_keys"]["k.add"]["token"] = "k.add_never_read"
    assert "ST09" in codes(build(tmp_path, m))


def test_st10_source_not_hooked(tmp_path):
    def m(r, f, w):
        _first(f)["sources"]["x_use"] = {"skill": sorted(f)[0], "xp": 5, "hook": "game/h.gd", "token": "absent_token"}
    assert "ST10" in codes(build(tmp_path, m))


def test_st11_words(tmp_path):
    def m(r, f, w):
        w["attributes"].pop("a1")
    assert "ST11" in codes(build(tmp_path, m))


def test_st12_duplicate_id(tmp_path):
    def m(r, f, w):
        ks = sorted(f)
        f[ks[1]]["perks"][0]["id"] = f[ks[0]]["perks"][0]["id"]
    assert "ST12" in codes(build(tmp_path, m))
