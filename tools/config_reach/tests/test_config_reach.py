"""Tests for tools/config_reach/config_reach.py (a fake repo per test). No conftest.py."""
from __future__ import annotations

import importlib.util
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
_spec = importlib.util.spec_from_file_location("config_reach_under_test", os.path.join(TOOL, "config_reach.py"))
cr = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = cr
_spec.loader.exec_module(cr)

PS1 = '''$godotSuites = @(
    @{ Name = "test_live"; Script = "res://tests/test_live.gd" },
)
if ($Profile -eq "full") {
    $godotSuites += @(
        @{ Name = "test_full_only"; Script = "res://tests/test_full_only.gd" },
    )
}
'''
WORLDGEN = '''void resolve_params(World& w, const Knobs& k, u64 seed) {
    P.x = k.fixed(KnobId::world_drawn, FX_ONE);
    static const struct { Stream s; KnobId k; } kBind[] = {
        {Stream::A, KnobId::world_bound},
    };
}
'''


def make_repo(tmp_path, knobs, gd=None, tests=None):
    root = tmp_path
    (root / "data/config").mkdir(parents=True)
    (root / "data/config/schema.json").write_text(json.dumps({"knobs": knobs}), encoding="utf-8")
    (root / "tools/ci").mkdir(parents=True)
    (root / "tools/ci/run_godot_headless_ci.ps1").write_text(PS1, encoding="utf-8")
    (root / "chronicle/src").mkdir(parents=True)
    (root / "chronicle/src/worldgen.cpp").write_text(WORLDGEN, encoding="utf-8")
    (root / "game/tests").mkdir(parents=True)
    (root / "game/scenes/menu").mkdir(parents=True)
    for rel, text in (gd or {}).items():
        p = root / "game" / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    for rel, text in (tests or {}).items():
        (root / "game/tests" / rel).write_text(text, encoding="utf-8")
    return str(root)


def knob(key, reach, tier="advanced", **kw):
    d = {"key": key, "type": "float", "default": 1.0, "tier": tier, "group": "world", "reach": reach}
    d.update(kw)
    return d


def codes(res):
    return sorted(e.split(" ")[0] for e in res["errors"])


def test_clean_repo_passes(tmp_path):
    root = make_repo(tmp_path, [
        knob("world.live_one", "live", proof=["res://tests/test_live.gd"]),
        knob("world.drawn", "chronicle"),
        knob("world.unread", "pending"),
    ], gd={"scenes/valley/reader.gd": 'var v = k.get("world.live_one")\n'},
        tests={"test_live.gd": 'const K := "world.live_one"\n'})
    res = cr.check(root)
    assert res["errors"] == []
    assert res["counts"] == {"live": 1, "chronicle": 1, "pending": 1, "offered": 2, "options": 0, "region_live": 0, "offered_region": 2}


def test_missing_or_bad_reach_is_r1(tmp_path):
    root = make_repo(tmp_path, [knob("world.a", None), knob("world.b", "maybe")])
    assert codes(cr.check(root)) == ["R1", "R1"]


def test_live_needs_proof_in_core_list_that_names_the_knob(tmp_path):
    root = make_repo(tmp_path, [
        knob("world.no_proof", "live"),
        knob("world.missing", "live", proof=["res://tests/nope.gd"]),
        knob("world.full_only", "live", proof=["res://tests/test_full_only.gd"]),
        knob("world.unnamed", "live", proof=["res://tests/test_live.gd"]),
    ], gd={"magic/reader.gd": '"world.no_proof" "world.missing" "world.full_only" "world.unnamed"\n'},
        tests={"test_live.gd": "# nothing here\n", "test_full_only.gd": 'const K := "world.full_only"\n'})
    errs = cr.check(root)["errors"]
    assert any("world.no_proof" in e and e.startswith("R2") for e in errs)
    assert any("world.missing" in e and "does not exist" in e for e in errs)
    assert any("world.full_only" in e and "core list" in e for e in errs)
    assert any("world.unnamed" in e and "never mentions" in e for e in errs)


def test_live_knob_read_only_by_menu_tests_or_registries_is_r3(tmp_path):
    root = make_repo(tmp_path, [knob("world.menu_only", "live", proof=["res://tests/test_live.gd"])],
                     gd={"scenes/menu/schema_config.gd": '"world.menu_only"\n',
                         "core/config_override_validator.gd": '"world.menu_only"\n',
                         "magic/tests/test_x.gd": '"world.menu_only"\n'},
                     tests={"test_live.gd": '"world.menu_only"\n'})
    assert codes(cr.check(root)) == ["R3"]


def test_chronicle_must_be_drawn_not_only_bound(tmp_path):
    root = make_repo(tmp_path, [knob("world.drawn", "chronicle"), knob("world.bound", "chronicle")])
    errs = cr.check(root)["errors"]
    assert len(errs) == 1 and errs[0].startswith("R4 world.bound")


def test_macro_writes_must_be_offered(tmp_path):
    root = make_repo(tmp_path, [
        knob("world.drawn", "chronicle"),
        knob("world.unread", "pending"),
        knob("world.slider", "chronicle", type="macro", writes=[{"at": 0, "set": {"world.drawn": 1}}]),
        knob("world.bad_slider", "chronicle", type="macro", writes=[{"at": 0, "set": {"world.unread": 1}}]),
    ])
    errs = cr.check(root)["errors"]
    assert len(errs) == 1 and errs[0].startswith("R4 world.bad_slider")


def test_pending_with_proof_is_r5_and_pending_with_reader_warns(tmp_path):
    root = make_repo(tmp_path, [knob("world.p", "pending", proof=["res://tests/test_live.gd"]), knob("world.drawn", "pending")],
                     gd={"ai/x.gd": '"world.p"\n'})
    res = cr.check(root)
    assert codes(res) == ["R5"]
    assert len(res["warnings"]) == 2


def test_hidden_knobs_are_never_offered(tmp_path):
    root = make_repo(tmp_path, [knob("world.drawn", "chronicle", tier="hidden")])
    res = cr.check(root)
    assert res["errors"] == [] and res["counts"]["offered"] == 0


def test_cli_exit_codes(tmp_path):
    good = make_repo(tmp_path / "good", [knob("world.drawn", "chronicle")])
    bad = make_repo(tmp_path / "bad", [knob("world.drawn", "nope")])
    assert cr.main(["check", "--root", good]) == 0
    assert cr.main(["check", "--root", bad]) == 1
    out = tmp_path / "r.json"
    assert cr.main(["report", "--root", good, "--json", str(out)]) == 0
    assert json.loads(out.read_text())["counts"]["chronicle"] == 1


def test_real_schema_is_clean():
    root = os.path.abspath(os.path.join(TOOL, "..", ".."))
    res = cr.check(root)
    assert res["errors"] == [], res["errors"]
    assert res["counts"]["offered"] >= 60
    for k in ("world.size", "biomes.target_count", "world.dungeon_density"):
        row = next(r for r in res["rows"] if r["key"] == k)
        assert row["reach"] == "pending" and not row["offered"]


def test_hidden_knob_without_reach_is_pending_with_a_warning(tmp_path):
    # Another lane may append a hidden enum knob (e.g. start.place) without `reach`: the check stays green.
    root = make_repo(tmp_path, [knob("world.drawn", "chronicle"),
                                {"key": "start.place", "type": "enum", "default": "hub", "tier": "hidden", "group": "start",
                                 "values": {"hub": 0, "hamlet_1": 1}}])
    res = cr.check(root)
    assert res["errors"] == []
    assert res["counts"]["pending"] == 1 and res["counts"]["offered"] == 1
    assert any(w.startswith("W2 start.place") for w in res["warnings"])


def test_shown_knob_without_reach_is_still_r1(tmp_path):
    root = make_repo(tmp_path, [{"key": "start.place", "type": "enum", "default": "hub", "tier": "basic", "group": "start"}])
    assert codes(cr.check(root)) == ["R1"]


def test_region_reach_needs_a_core_proof_and_a_world_reader(tmp_path):
    root = make_repo(tmp_path, [
        knob("world.size", "pending", reach_region="live", proof_region=["res://tests/test_live.gd"]),
        knob("world.no_reader", "pending", reach_region="live", proof_region=["res://tests/test_live.gd"]),
        knob("world.no_proof", "pending", reach_region="live"),
        knob("world.bad", "pending", reach_region="maybe"),
        knob("world.stray", "pending", proof_region=["res://tests/test_live.gd"]),
    ], gd={"world/region/inputs.gd": '"world.size" "world.no_proof"\n', "ai/x.gd": '"world.no_reader"\n'},
        tests={"test_live.gd": '"world.size" "world.no_reader"\n'})
    res = cr.check(root)
    errs = res["errors"]
    assert sorted(e.split(" ")[1].rstrip(":") for e in errs) == ["world.bad", "world.no_proof", "world.no_reader", "world.stray"]
    assert all(e.startswith("R6") for e in errs)
    row = next(r for r in res["rows"] if r["key"] == "world.size")
    assert not row["offered"] and row["offered_region"]
    assert not any(w.startswith("W1 world.size") for w in res["warnings"])
    assert res["counts"]["region_live"] == 3


def test_a_prefix_built_key_counts_as_read(tmp_path):
    root = make_repo(tmp_path, [knob("settlement.rural_spread", "pending", reach_region="live", proof_region=["res://tests/test_live.gd"])],
                     gd={"world/settlement/planner.gd": 'var get_k := func(k): return o.get("settlement." + k)\nvar v = get_k.call("rural_spread")\n'},
                     tests={"test_live.gd": '"settlement.rural_spread"\n'})
    assert cr.check(root)["errors"] == []


def test_real_schema_region_knobs():
    root = os.path.abspath(os.path.join(TOOL, "..", ".."))
    rows = {r["key"]: r for r in cr.check(root)["rows"]}
    for k in ("world.size", "biomes.target_count", "world.dungeon_density", "settlement.density", "world.climate"):
        assert rows[k]["reach_region"] == "live" and rows[k]["offered_region"]


# ---- choices (SPEC_LEDGER G058, G091: a single value nothing reads is as dead as a whole rule)

def choice(key, options, default, reach="live", **kw):
    d = {"key": key, "type": "enum", "options": options, "default": default, "tier": "advanced", "group": "world", "reach": reach}
    if reach == "live":
        d["proof"] = ["res://tests/test_live.gd"]
    d.update(kw)
    return d


def choice_repo(tmp_path, knobs, reader, oop=None):
    root = make_repo(tmp_path, knobs, gd={"scenes/valley/reader.gd": reader}, tests={"test_live.gd": 'const K := ["world.mode"]\n'})
    if oop is not None:
        os.makedirs(os.path.join(root, "data/ui"))
        with open(os.path.join(root, "data/ui/out_of_play.json"), "w", encoding="utf-8") as f:
            json.dump(oop, f)
    return root


READER = 'match k.get("world.mode"):\n\t"slow": pass\n'


def test_planted_dead_choice_is_r7(tmp_path):
    root = choice_repo(tmp_path, [choice("world.mode", ["plain", "slow", "arcade"], "plain")], READER)
    res = cr.check(root)
    assert codes(res) == ["R7"] and "'arcade'" in res["errors"][0]


def test_a_dead_choice_left_out_with_a_reason_passes_and_without_one_does_not(tmp_path):
    k = [choice("world.mode", ["plain", "slow", "arcade"], "plain")]
    ok = choice_repo(tmp_path / "a", k, READER, {"knob_options": {"world.mode": {"arcade": "a third style, not written yet"}}})
    assert cr.check(ok)["errors"] == []
    assert cr.check(ok)["rows"][0]["options"] == ["plain", "slow"]
    assert codes(cr.check(choice_repo(tmp_path / "b", k, READER, {"knob_options": {"world.mode": {"arcade": ""}}}))) == ["R8"]


def test_a_rule_with_one_choice_left_must_go_as_a_whole(tmp_path):
    root = choice_repo(tmp_path, [choice("world.mode", ["plain", "slow"], "plain")], 'k.get("world.mode")\n',
                       {"knob_options": {"world.mode": {"slow": "nobody reads this one yet"}}})
    assert codes(cr.check(root)) == ["R7"]


def test_choices_read_by_number_must_have_numbers_of_their_own(tmp_path):
    vals = {"low": 0.5, "high": 2.0, "higher": 2.0}
    root = choice_repo(tmp_path, [choice("world.mode", ["mid", "low", "high", "higher"], "mid", values=vals)], 'k.num("world.mode")\n')
    assert codes(cr.check(root)) == ["R7", "R7"]


def test_out_of_play_entries_must_name_rules_and_waits_must_be_on_the_page(tmp_path):
    k = [choice("world.mode", ["plain", "slow"], "plain"), knob("world.drawn", "chronicle")]
    root = choice_repo(tmp_path, k, READER, {"knobs": {"world.gone": "read by nobody at all"},
                                             "knob_needs": {"world.drawn": {"when": {"world.mode": ["fast"]}, "why": "drawn only when it is fast"}}})
    assert codes(cr.check(root)) == ["R8", "R8"]
    root = choice_repo(tmp_path / "ok", k, READER, {"knob_needs": {"world.drawn": {"when": {"world.mode": ["slow"]}, "why": "drawn only when slow"}}})
    assert cr.check(root)["errors"] == []


def test_a_country_rule_is_offered_with_the_country_only(tmp_path):
    root = choice_repo(tmp_path, [knob("world.drawn", "chronicle")], READER, {"country_knobs": {"world.drawn": "the open country only"}})
    row = cr.check(root)["rows"][0]
    assert not row["offered"] and row["offered_region"]


# ------------------------------------------------------------------ the page's words (R9 to R11)

def words_repo(tmp_path, knobs, words, gd=None):
    root = make_repo(tmp_path, knobs, gd=gd or {"scenes/valley/reader.gd": 'var v = k.get("world.live_one")\n'},
                     tests={"test_live.gd": 'const K := "world.live_one"\n'})
    (tmp_path / cr.WORDS).write_text(json.dumps(words), encoding="utf-8")
    return root


def word_codes(tmp_path, rules, first=(), knobs=None):
    ks = knobs or [knob("world.live_one", "live", proof=["res://tests/test_live.gd"]), knob("world.drawn", "chronicle")]
    res = cr.check(words_repo(tmp_path, ks, {"rules": rules, "first_page": list(first)}))
    return [e for e in res["errors"] if e.startswith(("R9", "R10"))]


GOOD = {"world.live_one": {"seen": "valley", "line": "How many wolves come out of the wood at you."},
        "world.drawn": {"seen": "chronicle", "line": "How many towns the old days knew."}}


def test_every_offered_setting_has_its_line(tmp_path):
    assert word_codes(tmp_path, GOOD) == []


def test_planted_setting_without_a_line_is_r9(tmp_path):
    got = word_codes(tmp_path, {"world.live_one": GOOD["world.live_one"]})
    assert len(got) == 1 and got[0].startswith("R9 world.drawn")


def test_planted_line_with_a_key_or_a_file_in_it_is_r9(tmp_path):
    bad = dict(GOOD, **{"world.live_one": {"seen": "valley", "line": "Scales monsters.pressure (data/monsters)."}})
    got = word_codes(tmp_path, bad)
    assert len(got) == 1 and got[0].startswith("R9 world.live_one")


def test_planted_history_setting_that_claims_the_valley_is_r10(tmp_path):
    for i, row in enumerate(({"seen": "valley", "line": "How many towns the old days knew."},
                             {"seen": "chronicle", "line": "How many towns you see in the valley."})):
        d = tmp_path / str(i)
        d.mkdir()
        got = word_codes(d, dict(GOOD, **{"world.drawn": row}))
        assert len(got) == 1 and got[0].startswith("R10 world.drawn"), row


def test_the_first_page_holds_eight_a_player_meets(tmp_path):
    ks = [knob(f"a.k{i}", "live", proof=["res://tests/test_live.gd"]) for i in range(8)]
    rules = {k["key"]: {"seen": "valley", "line": "How many wolves come out of the wood at you."} for k in ks}
    ch = [{"value": 0.0, "text": "None"}, {"value": 1.0, "text": "Some"}]
    first = [{"key": k["key"], "name": "Wolves", "choices": ch} for k in ks]
    by = {k["key"]: ["x.gd"] for k in ks}
    oop = {k: {} for k in ("knobs", "knob_options", "country_knobs", "knob_needs")}
    ks = [dict(k, range=[0.0, 2.0]) for k in ks]
    run = lambda f, r=rules: [e.split(" ")[0] for e in cr.word_errors({"rules": r, "first_page": f}, ks, by, oop)]
    assert run(first) == []
    assert run(first[:7]) == ["R11"]                                                   # planted: one short
    assert run(first[:7] + [dict(first[7], choices=[ch[0], {"value": 0.5, "text": "x"}])]) == ["R11"]   # no default among them
    assert run(first[:7] + [dict(first[7], choices=ch + [{"value": 9.0, "text": "x"}])]) == ["R11"]     # out of range
    met = dict(rules, **{"a.k7": {"seen": "realm", "line": "How many wolves come out of the wood at you."}})
    assert run(first, met) == ["R11"]                                                  # planted: not met walking


def test_real_words_are_whole():
    root = os.path.abspath(os.path.join(TOOL, "..", ".."))
    res = cr.check(root)
    assert [e for e in res["errors"] if e.startswith(("R9", "R10", "R11"))] == []
    doc = cr.words_of(root)
    assert len(doc["first_page"]) == 8 and sum(1 for r in res["rows"] if r["offered"]) <= len(doc["rules"])


def _off(root, rows):
    p = os.path.join(root, "tools/config_reach")
    os.makedirs(p)
    with open(os.path.join(p, "off_schema_keys.json"), "w", encoding="utf-8") as f:
        json.dump({"keys": rows}, f)


def test_r12_a_key_read_in_code_stands_in_the_schema(tmp_path):
    """Planted: a key out of the overrides, one behind a constant and one a data file names, none in the schema."""
    gd = {"world/a.gd": 'var v = ov.get("world.drawn", 1.0)\nvar w = _K.overrides_of(s).get("world.lost", 1.0)\n'
                        'const PAY_KNOB := "world.pay"\n# ov.get("world.told")\nLoadTrace.add("world.timer", 1)\n'}
    root = make_repo(tmp_path, [knob("world.drawn", "chronicle")], gd)
    (tmp_path / "data/road.json").write_text('{"knob_key": "world.named"}', encoding="utf-8")
    bad = [e for e in cr.check(root)["errors"] if e.startswith("R12")]
    assert [e.split(":")[0] for e in bad] == ["R12 world.lost", "R12 world.named", "R12 world.pay"]
    why = "kept on the game's side for now"
    _off(root, {"world.lost": why, "world.named": why, "world.pay": why})
    assert not [e for e in cr.check(root)["errors"] if e.startswith("R12")]


def test_r12_the_list_only_shrinks(tmp_path):
    root = make_repo(tmp_path, [knob("world.drawn", "chronicle")], {"world/a.gd": 'var v = ov.get("world.lost", 1)\n'})
    _off(root, {"world.lost": "short", "world.gone": "nothing reads it any more", "world.drawn": "the schema has it"})
    bad = [e for e in cr.check(root)["errors"] if e.startswith("R12")]
    assert len(bad) == 3 and any("world.gone" in e for e in bad) and any("world.drawn" in e for e in bad)
