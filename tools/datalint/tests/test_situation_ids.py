"""R112 details the generic case runner cannot express: exact counts, paths and the R106 hand-over."""
from conftest import lint

RESP = "data/monsters/sim_responses.json"


def _r112(tree, patch):
    return [f for f in lint(tree({"patch": patch})) if f.rule == "R112"]


def test_one_finding_per_bad_list_item_with_its_index(tree):
    found = _r112(tree, {RESP: {"responses": [{"id": "raid", "situations": ["shortage", "plauge", "feud", "x y"]}]}})
    assert sorted(f.where for f in found) == ["$.responses[0].situations[1]", "$.responses[0].situations[3]"]
    assert all(f.severity == "error" and f.file == "monsters/sim_responses.json" for f in found)


def test_r106_no_longer_double_reports_situations_lists(tree):
    findings = lint(tree({"patch": {RESP: {"responses": [{"id": "raid", "situations": ["plauge"]}]}}}))
    assert [f.rule for f in findings if "plauge" in f.subject] == ["R112"]


def test_doc_sibling_is_never_read(tree):
    patch = {RESP: {"responses": [{"id": "raid", "situation": "feud",
                                   "situation_doc": "threat (plague: …)", "situations_doc": ["not", "ids"]}]}}
    assert _r112(tree, patch) == []
