"""Decision 6 of job 5: sim-supplied name context variables (e.g. imperial {ordinal_f}) are filled
with stub values so full-name variety is measured on realistic names, not `{key}` gaps."""

import json
import os
import shutil
from collections import Counter

import pytest

import preview
from conftest import FIXTURE_DATA, HERE
from tgp.analysis import CONTEXT_STUBS, load_context, realise_full
from tgp.names import NameGrammar
from tgp.rng import SplitMix64

GENS = NameGrammar({"capitalize": "words", "rules": {
    "given_m": [["Marcus", 1]],
    "family_f": [["<root>ia", 1]],
    "root": [["Jul", 1], ["Corn", 1], ["Val", 1]],
}}, "gensfolk")


def test_builtin_table_has_ordinal_f():
    ctx = load_context(None)
    assert [v[0] for v in ctx["ordinal_f"]] == ["Maior", "Minor", "Tertia", "Quarta", "Quinta"]
    assert ctx == {k: [list(v) for v in vals] for k, vals in CONTEXT_STUBS.items()}
    assert load_context(None, use_stubs=False) == {}


def test_documented_stub_keys_match_shared_placeholders():
    shared = os.path.join(HERE, "..", "..", "..", "data", "cultures", "_shared.json")
    with open(shared, encoding="utf-8") as f:
        documented = json.load(f)["name_placeholders"]
    for key, vals in CONTEXT_STUBS.items():
        doc = documented["{" + key + "}"]  # every stub is a documented placeholder
        assert all(v[0] in doc for v in vals)  # ...and its values are the documented ones


def test_stub_fills_gap_and_counts_it():
    unfilled, stubbed = Counter(), Counter()
    rng = SplitMix64(7)
    names = [realise_full(GENS, "{family_f} {ordinal_f}", "f", rng, {}, unfilled, load_context(None), stubbed)
             for _ in range(300)]
    assert not unfilled and stubbed["ordinal_f"] == 300
    assert all("{" not in n for n in names)
    ordinals = Counter(n.split()[1] for n in names)
    assert set(ordinals) == {"Maior", "Minor", "Tertia", "Quarta", "Quinta"}
    assert ordinals["Maior"] > ordinals["Quinta"]  # weights are respected


def test_no_context_leaves_gap():
    unfilled, stubbed = Counter(), Counter()
    name = realise_full(GENS, "{family_f} {ordinal_f}", "f", SplitMix64(1), {}, unfilled, {}, stubbed)
    assert name.lower().endswith("{ordinal f}") and unfilled["ordinal_f"] == 1 and not stubbed  # finishing capitalises the gap


def test_grammar_rule_wins_over_stub():
    g = NameGrammar({"rules": {"ordinal_f": [["Prima", 1]], "family_f": [["Julia", 1]]}}, "t")
    out = realise_full(g, "{family_f} {ordinal_f}", "f", SplitMix64(1), {}, Counter(), load_context(None), Counter())
    assert out == "Julia Prima"


def test_stubs_are_deterministic():
    def draw(seed):
        rng = SplitMix64(seed)
        return [realise_full(GENS, "{family_f} {ordinal_f}", "f", rng, {}, Counter(), load_context(None)) for _ in range(50)]
    assert draw(3) == draw(3)
    assert draw(3) != draw(4)


def test_context_file_overrides_and_extends(tmp_path):
    p = tmp_path / "ctx.json"
    p.write_text(json.dumps({"ordinal_f": [["Secunda", 1]], "rank": ["Eques", ["Senator", 2]]}), encoding="utf-8")
    ctx = load_context(str(p))
    assert ctx["ordinal_f"] == [["Secunda", 1]]
    assert ctx["rank"] == [["Eques", 1], ["Senator", 2]]
    p.write_text(json.dumps({"rank": []}), encoding="utf-8")
    with pytest.raises(ValueError):
        load_context(str(p))


def _gens_fixture(tmp_path):
    data = tmp_path / "data"
    shutil.copytree(FIXTURE_DATA, data)
    cult = data / "cultures" / "testfolk.json"
    doc = json.loads(cult.read_text(encoding="utf-8"))
    doc["names"]["formats"] = {"full_m": "{given} {family}", "full_f": "{family} {ordinal_f}"}
    cult.write_text(json.dumps(doc), encoding="utf-8")
    return str(data)


def test_summary_and_report_use_stubs(tmp_path):
    data = _gens_fixture(tmp_path)
    s = preview.build_summary(data, 1, names=100, lines=5)
    tf = s["names"]["cultures"]["testfolk"]
    assert tf["format_placeholders_stubbed"] == {"ordinal_f": 50}
    assert "format_placeholders_without_rule" not in tf
    assert s["meta"]["context_stubs"]["ordinal_f"][0] == "Maior"
    md = preview.render(s)
    assert "filled with stub values" in md and "ordinal_f (Maior / Minor" in md

    off = preview.build_summary(data, 1, names=100, lines=5, context_stubs=False)
    tf_off = off["names"]["cultures"]["testfolk"]
    assert tf_off["format_placeholders_without_rule"] == {"ordinal_f": 50}
    assert tf_off["rules"]["full_name"]["unique"] < tf["rules"]["full_name"]["unique"]


def test_cli_context_flags(tmp_path):
    data = _gens_fixture(tmp_path)
    ctx = tmp_path / "ctx.json"
    ctx.write_text(json.dumps({"ordinal_f": [["Secunda", 1]]}), encoding="utf-8")
    out = tmp_path / "r.md"
    assert preview.main(["--data", data, "--names", "40", "--lines", "5", "--out", str(out), "--context", str(ctx)]) == 0
    full = json.loads(out.with_suffix(".json").read_text(encoding="utf-8"))
    texts = [r["text"] for r in full["names"]["cultures"]["testfolk"]["rules"]["full_name"]["most_repeated"]]
    assert any(t.endswith(" Secunda") for t in texts)
    assert preview.main(["--data", data, "--names", "40", "--lines", "5", "--out", str(out), "--no-context"]) == 0
    full = json.loads(out.with_suffix(".json").read_text(encoding="utf-8"))
    assert full["names"]["cultures"]["testfolk"]["format_placeholders_without_rule"] == {"ordinal_f": 20}
