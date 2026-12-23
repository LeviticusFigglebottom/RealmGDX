"""plan_kinds_lint: the shipped data drops nothing, and each way of dropping a building is caught when planted."""
import copy
import importlib.util
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
_spec = importlib.util.spec_from_file_location("plan_kinds_lint", ROOT / "tools/worldgen/plan_kinds_lint.py")
lint = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(lint)

SETTLEMENTS = json.loads((ROOT / "data/structures/settlements.json").read_text(encoding="utf-8"))
RULES = json.loads((ROOT / "data/world/settlement_rules.json").read_text(encoding="utf-8"))
SIZED, SKIP = lint.sized_kinds(ROOT)


def bad(settlements=SETTLEMENTS, rules=RULES, sized=SIZED, skip=SKIP):
    return lint.findings(settlements, rules, sized, skip)[0]


def test_shipped_data_drops_nothing():
    assert bad() == []


def test_a_kind_no_builder_knows():
    s = copy.deepcopy(SETTLEMENTS)
    s["kinds"]["port"]["required"].append("dry dock")
    assert any('"dock"' in b for b in bad(settlements=s))


def test_a_builder_loses_its_size():
    assert any('"shipyard"' in b for b in bad(sized={k: v for k, v in SIZED.items() if k != "shipyard"}))


def test_a_word_loses_its_stand_in():
    r = copy.deepcopy(RULES)
    del r["plan_words"]["customs"]
    assert any('"customs"' in b for b in bad(rules=r))


def test_a_stand_in_without_a_size():
    r = copy.deepcopy(RULES)
    r["plan_words"]["customs"] = "custom_palace"
    assert any("custom_palace" in b for b in bad(rules=r))


def test_a_skipped_kind_needs_a_reason():
    assert any('"barn"' in b for b in bad(skip=SKIP + ["barn"]))


def test_words_are_read_as_the_chronicle_reads_them():
    known = set(SIZED)
    assert lint.words_of("customs (toll_house variant)", known) == ["customs"]
    assert lint.words_of("stone_keep|citadel|concentric_castle", known) == ["stone_keep", "citadel", "concentric_castle"]
    assert lint.words_of("craft x8..15", known) == ["craft"]
    assert lint.words_of("herder_camp xN", known) == ["herder_camp"]
    # the Chronicle only counts "xN": with a blank between, the word it hands on is the "N"
    assert lint.words_of("herder_camp x N", known) == ["N"]
    assert lint.words_of("guildhall x2+", known) == ["guildhall"]
