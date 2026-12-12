import json
import os
import time

import pytest

import m4_fixture as fx
import check_m4


def run_tree(tmp_path, files=None, contract=None):
    data, docs = fx.write_tree(str(tmp_path), files)
    if contract is not None:
        with open(os.path.join(docs, "SIM_CONTRACT.md"), "w", encoding="utf-8") as f:
            f.write(contract)
    return data, docs


def errors(rep, check=None, subject=None):
    return [f for f in rep.findings if f["severity"] == "error"
            and (check is None or f["check"] == check) and (subject is None or f["subject"] == subject)]


def strict_exit(data, docs, tmp_path):
    return check_m4.main(["--data", data, "--docs", docs, "--strict", "--quiet",
                          "--out", str(tmp_path / "r.md"), "--json", str(tmp_path / "r.json")])


# ---------------------------------------------------------------- passing fixture
def test_clean_fixture_has_no_errors(tmp_path):
    data, docs = run_tree(tmp_path)
    rep = check_m4.run(data, docs)
    assert errors(rep) == [], errors(rep)
    assert strict_exit(data, docs, tmp_path) == 0
    doc = json.loads((tmp_path / "r.json").read_text(encoding="utf-8"))
    assert len(doc["sections"]["structures"]["types"]) == 13
    assert doc["sections"]["structures"]["m4_biome_count"] == 6
    assert len(doc["sections"]["quests"]["kinds"]) == 6
    assert [g["id"] for g in doc["sections"]["goods"]["goods"]] == fx.GOODS
    assert all(a["failed"] == 0 for a in doc["sections"]["contract"]["areas"])


def test_spec_aliases_are_reported(tmp_path):
    data, docs = run_tree(tmp_path)
    rep = check_m4.run(data, docs)
    aliases = {f["subject"] for f in rep.findings if f["check"] == "structures.alias"}
    assert aliases == {"mill", "general_store", "sacred_grove"}


def test_report_is_deterministic(tmp_path):
    data, docs = run_tree(tmp_path)
    outs = []
    for i in range(2):
        check_m4.main(["--data", data, "--docs", docs, "--quiet", "--out", str(tmp_path / f"r{i}.md"),
                       "--json", str(tmp_path / f"r{i}.json")])
        outs.append(((tmp_path / f"r{i}.md").read_bytes(), (tmp_path / f"r{i}.json").read_bytes()))
    assert outs[0] == outs[1]


def test_non_strict_exits_zero_even_with_errors(tmp_path):
    files = fx.fresh()
    files["structures/types/all.json"]["types"] = [
        t for t in files["structures/types/all.json"]["types"] if t["id"] != "smithy"]
    data, docs = run_tree(tmp_path, files)
    assert check_m4.main(["--data", data, "--docs", docs, "--quiet", "--out", str(tmp_path / "r.md")]) == 0


def test_unloadable_inputs_exit_2(tmp_path):
    assert check_m4.main(["--data", str(tmp_path / "nope"), "--docs", str(tmp_path / "nope"), "--quiet"]) == 2


# ---------------------------------------------------------------- 1. structures
def test_missing_structure_fails_strict(tmp_path):
    files = fx.fresh()
    files["structures/types/all.json"]["types"] = [
        t for t in files["structures/types/all.json"]["types"] if t["id"] != "smithy"]
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    assert errors(rep, "structures.type", "smithy")
    assert strict_exit(data, docs, tmp_path) == 1


@pytest.mark.parametrize("field,value,needle", [
    ("footprint_bays", [[5, 2], [2, 4]], "footprint_bays"),
    ("footprint_bays", [[2, 60], [2, 4]], "exceeds"),
    ("role", "spaceport", "role"),
    ("tags", [], "tags"),
    ("rooms", [{"room": "ballroom", "n": 1}], "ballroom"),
    ("rooms", [{"room": "workroom", "n": [3, 1]}], "invalid n"),
    ("lite", None, "lite"),
    ("rollout", "M5", "rollout"),
])
def test_invalid_structure_fields(tmp_path, field, value, needle):
    files = fx.fresh()
    fx.find(files["structures/types/all.json"]["types"], "granary")[field] = value
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    msgs = [f["message"] for f in errors(rep, "structures.type", "granary")]
    assert any(needle in m for m in msgs), msgs


def test_empty_rooms_with_staff_is_an_error_but_bridge_is_fine(tmp_path):
    files = fx.fresh()
    fx.find(files["structures/types/all.json"]["types"], "chapel")["rooms"] = []
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    assert errors(rep, "structures.type", "chapel")
    assert not errors(rep, "structures.type", "bridge")


def test_missing_biome_signature_fails_strict(tmp_path):
    files = fx.fresh()
    files["structures/variation_matrix.json"]["biomes"]["lake"]["signature_types"] = ["fishery", "wharf"]
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    errs = errors(rep, "structures.signature", "lake")
    assert errs and "wharf" in errs[0]["message"]
    assert strict_exit(data, docs, tmp_path) == 1


def test_absence_signature_needs_exclusion(tmp_path):
    files = fx.fresh()
    files["structures/variation_matrix.json"]["biomes"]["under"]["excluded"] = []
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    assert errors(rep, "structures.signature", "under")


def test_variant_signature_needs_a_variant(tmp_path):
    files = fx.fresh()
    fx.find(files["structures/types/all.json"]["types"], "cottage")["variants"] = {}
    files["structures/variation_matrix.json"]["biomes"]["deep"]["signature_types"] = ["grove_sanctuary", "cottage:treehouse"]
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    assert errors(rep, "structures.signature", "deep")
    # a biome special counts as the variant
    files["structures/variation_matrix.json"]["biomes"]["deep"]["specials"] = {"treehouse": ["cottage", "treehouse"]}
    data, docs = run_tree(tmp_path / "b", files)
    assert not errors(check_m4.run(data, docs), "structures.signature", "deep")


def test_too_few_m4_biomes(tmp_path):
    files = fx.fresh()
    files["structures/variation_matrix.json"]["biomes"]["under"]["milestone"] = "M8"
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    assert errors(rep, "structures.biomes")


def test_ops_over_budget(tmp_path):
    files = fx.fresh()
    files["structures/_index.json"]["ops_budget"]["new_ops_by_milestone"]["M4"] = 12
    data, docs = run_tree(tmp_path, files)
    assert errors(check_m4.run(data, docs), "structures.ops")


# ---------------------------------------------------------------- 2. quests
def kind(files, kid):
    return next(k for k in files["quests/quest_kinds_m4.json"]["kinds"] if k["id"] == kid)


def test_missing_quest_clock_fails_strict(tmp_path):
    files = fx.fresh()
    kind(files, "settle_debt")["clock"]["ladder"] = "hourglass"
    data, docs = run_tree(tmp_path, files)
    assert errors(check_m4.run(data, docs), "quests.clock", "settle_debt")
    assert strict_exit(data, docs, tmp_path) == 1


def test_invisible_clock_ladder(tmp_path):
    files = fx.fresh()
    for st in files["quests/clocks.json"]["ladders"][0]["stages"]:
        st["surfaces"] = ["rumour.low"]
    data, docs = run_tree(tmp_path, files)
    assert len(errors(check_m4.run(data, docs), "quests.clock")) == 6


def test_missing_beat_fails_strict(tmp_path):
    files = fx.fresh()
    files["quests/story_templates.json"]["templates"][0]["beats"] = []
    data, docs = run_tree(tmp_path, files)
    assert len(errors(check_m4.run(data, docs), "quests.beats")) == 6
    assert strict_exit(data, docs, tmp_path) == 1


def test_unknown_template(tmp_path):
    files = fx.fresh()
    kind(files, "end_feud")["templates"] = ["nope"]
    data, docs = run_tree(tmp_path, files)
    assert errors(check_m4.run(data, docs), "quests.beats", "end_feud")


def test_six_kinds_and_moot_showcase(tmp_path):
    files = fx.fresh()
    qk = files["quests/quest_kinds_m4.json"]
    qk["kinds"] = [k for k in qk["kinds"] if k["id"] != "recover_caravan"]
    data, docs = run_tree(tmp_path, files)
    errs = errors(check_m4.run(data, docs), "quests.file") + errors(check_m4.run(data, docs), "quests.clock")
    assert {e["subject"] for e in errs} == {"quest_kinds_m4.json"} and len(errs) == 2


def test_missing_moot_outcome_and_bad_consequence(tmp_path):
    files = fx.fresh()
    kind(files, "find_missing")["outcomes"] = [{"id": "done", "consequence": "x.gone"}]
    data, docs = run_tree(tmp_path, files)
    msgs = [e["message"] for e in errors(check_m4.run(data, docs), "quests.consequences", "find_missing")]
    assert any("moot" in m for m in msgs) and any("x.gone" in m for m in msgs)


def test_missing_complications(tmp_path):
    files = fx.fresh()
    files["quests/situation_kinds.json"]["kinds"][0]["complications"] = []
    data, docs = run_tree(tmp_path, files)
    assert errors(check_m4.run(data, docs), "quests.complications", "relieve_shortage")


def test_dialogue_surface_floor(tmp_path):
    files = fx.fresh()
    files["themes/fantasy/quests/text_kinds.json"]["quest_kinds"]["clear_threat"] = {"offer": {"duty": ["a"]}}
    files["themes/fantasy/quests/text_kinds.json"]["kinds"]["threat"] = {"bark": ["b"]}
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    assert errors(rep, "quests.dialogue", "clear_threat")
    # 8 total but few giver lines is only a warning
    files["themes/fantasy/quests/text_kinds.json"]["kinds"]["threat"] = {"bark": list("abcdefg")}
    data, docs = run_tree(tmp_path / "b", files)
    rep = check_m4.run(data, docs)
    assert not errors(rep, "quests.dialogue", "clear_threat")
    assert any(f["check"] == "quests.dialogue" and f["severity"] == "warn" for f in rep.findings)


# ---------------------------------------------------------------- 3. goods
def test_missing_economy_good_fails_strict(tmp_path):
    """Drop cloth from every source: no recipe, no material, no M4 biome weight, no shop."""
    files = fx.fresh()
    files["crafting/materials.json"]["materials"] = [
        m for m in files["crafting/materials.json"]["materials"] if m["economy"]["good"] != "cloth"]
    for b in fx.BIOMES:
        files[f"biomes/{b}.json"]["settlement"]["economy"].pop("cloth")
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    checks = {e["check"] for e in errors(rep, subject="cloth")}
    assert {"goods.crafting", "goods.caravan"} <= checks
    assert strict_exit(data, docs, tmp_path) == 1


def test_good_without_noun_pool(tmp_path):
    files = fx.fresh()
    del files["themes/fantasy/quests/nouns.json"]["goods_by_tag"]["metal"]
    data, docs = run_tree(tmp_path, files)
    assert errors(check_m4.run(data, docs), "goods.price", "iron")


def test_no_price_board(tmp_path):
    files = fx.fresh()
    fx.find(files["structures/types/all.json"]["types"], "market_cross")["exterior"] = []
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    assert errors(rep, "goods.price", "price_board")
    assert any(f["check"] == "contract.local_prices" for f in errors(rep))


def test_recipe_with_unknown_good(tmp_path):
    files = fx.fresh()
    fx.find(files["structures/types/all.json"]["types"], "sawmill")["function"]["npc_recipe"]["out"] = {"planks": 1}
    data, docs = run_tree(tmp_path, files)
    assert errors(check_m4.run(data, docs), "goods.crafting", "planks")


def test_goods_list_read_from_structures_doc(tmp_path):
    data, docs = run_tree(tmp_path)
    doc = check_m4.to_json(check_m4.run(data, docs))
    assert doc["sections"]["goods"]["source"].startswith("docs/STRUCTURES.md")


# ---------------------------------------------------------------- 4. contract
def test_contract_missing_anml_chunk(tmp_path):
    data, docs = run_tree(tmp_path, contract=fx.CONTRACT.replace("`ANML` ", ""))
    rep = check_m4.run(data, docs)
    subjects = {e["check"] for e in errors(rep)}
    assert {"contract.anml", "contract.save_deltas"} <= subjects


def test_contract_knob_missing_from_schema(tmp_path):
    files = fx.fresh()
    files["config/schema.json"]["knobs"] = [
        k for k in files["config/schema.json"]["knobs"] if k["key"] != "people.schedule_jitter"]
    data, docs = run_tree(tmp_path, files)
    assert errors(check_m4.run(data, docs), "contract.schedules")


def test_contract_stream_missing_from_registry(tmp_path):
    files = fx.fresh()
    files["config/schema.json"]["rng_streams"] = [
        r for r in files["config/schema.json"]["rng_streams"] if r["enum"] != ["ECO_Price"]]
    data, docs = run_tree(tmp_path, files)
    assert errors(check_m4.run(data, docs), "contract.local_prices", "ECO_Price")


def test_contract_settlement_prices_missing(tmp_path):
    data, docs = run_tree(tmp_path, contract=fx.CONTRACT.replace("| price, price_smoothed", "| cost"))
    assert errors(check_m4.run(data, docs), "contract.local_prices", "6.4")


def test_staffed_type_without_hours(tmp_path):
    files = fx.fresh()
    fx.find(files["structures/types/all.json"]["types"], "smithy")["function"]["hours"] = "whenever"
    data, docs = run_tree(tmp_path, files)
    rep = check_m4.run(data, docs)
    assert errors(rep, "contract.schedules", "smithy")


# ---------------------------------------------------------------- the real repo
REAL_DATA = os.path.join(fx.REPO, "data")
REAL_DOCS = os.path.join(fx.REPO, "docs")


@pytest.mark.skipif(not os.path.exists(os.path.join(REAL_DATA, "quests", "quest_kinds_m4.json")),
                    reason="real repo data not present")
def test_real_repo_runs_fast_and_complete(tmp_path):
    t0 = time.perf_counter()
    rc = check_m4.main(["--data", REAL_DATA, "--docs", REAL_DOCS, "--quiet",
                        "--out", str(tmp_path / "r.md"), "--json", str(tmp_path / "r.json")])
    assert rc == 0
    assert time.perf_counter() - t0 < 5.0
    doc = json.loads((tmp_path / "r.json").read_text(encoding="utf-8"))
    assert len(doc["sections"]["structures"]["types"]) == 13
    assert len(doc["sections"]["quests"]["kinds"]) == 6
    assert len(doc["sections"]["goods"]["goods"]) == 8
    assert doc["sections"]["structures"]["m4_biome_count"] >= 6
