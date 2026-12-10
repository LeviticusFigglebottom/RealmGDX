import json
import os

from conftest import FIXTURE_DATA
from tgp.names import NameGrammar, finish
from tgp.rng import SplitMix64


def grammar(name="testfolk"):
    with open(os.path.join(FIXTURE_DATA, "themes", "fantasy", "cultures", name + ".json"), encoding="utf-8") as f:
        return NameGrammar(json.load(f)["names"], name)


def test_finish_rules():
    assert finish("coll ~mac alastach", "words") == "Coll mac Alastach"
    assert finish("~the  kingdom ~of_dun", "words") == "the Kingdom of Dun"
    assert finish("baaaad", None) == "baad"  # runs of 3+ identical letters cut to two
    assert finish("tilu-piko", "words") == "Tilu-Piko"


def test_same_seed_same_names():
    g = grammar()
    a = [g.realise("given_m", r).text for r in [SplitMix64.stream(5, "x")] for _ in range(100)]
    b = [g.realise("given_m", r).text for r in [SplitMix64.stream(5, "x")] for _ in range(100)]
    c = [g.realise("given_m", r).text for r in [SplitMix64.stream(6, "x")] for _ in range(100)]
    assert a == b
    assert a != c


def test_expansion_covers_grammar():
    g = grammar()
    r = SplitMix64(1)
    seen = {g.realise("given_m", r).text for _ in range(400)}
    assert seen == {"Alan", "Alric", "Bernan", "Bernric", "Coran", "Corric", "Bob"}


def test_context_key_and_default_fallback():
    g = grammar()
    r = SplitMix64(1)
    ford = {g.realise("settlement", r, {"found": "ford"}).text for _ in range(50)}
    mine = {g.realise("settlement", r, {"found": "mine"}).text for _ in range(50)}  # no pre_mine -> pre_default
    assert ford == {"Fordby", "Fordton"}
    assert mine == {"Ashby", "Ashton"}
    assert g.context_values("found") == ["default", "ford"]


def test_forbid_causes_redraw():
    g = grammar()
    r = SplitMix64(3)
    draws = [g.realise("family", r) for _ in range(300)]
    assert all("zz" not in d.text.lower() for d in draws if d.accepted)
    assert any(d.attempts > 1 for d in draws)  # "...buzz" was rejected and redrawn


def test_forced_keep_after_8_attempts():
    g = NameGrammar({"min_len": 3, "max_len": 8, "forbid": ["x"], "rules": {"given_m": [["Rex", 1]]}}, "t")
    d = g.realise("given_m", SplitMix64(1))
    assert d.text == "Rex" and d.attempts == 8 and d.accepted is False


def test_length_limits():
    g = NameGrammar({"min_len": 3, "max_len": 4, "rules": {"n": [["Ab", 1], ["Abcde", 1], ["Abc", 1]]}}, "t")
    r = SplitMix64(9)
    draws = [g.realise("n", r) for _ in range(200)]
    assert {d.text for d in draws if d.accepted} == {"Abc"}
    assert all(d.attempts == 8 for d in draws if not d.accepted)  # forced keeps only after 8 tries


def test_unknown_refs_positive_and_negative():
    assert grammar("testfolk").unknown_refs() == []
    bad = grammar("brokenfolk").unknown_refs()
    assert ("given_m", "nope") in bad
    assert ("settlement", "missing_default") in bad


def test_unknown_ref_reported_at_runtime():
    g = grammar("brokenfolk")
    d = g.realise("given_m", SplitMix64(1), check=False)
    assert ("unknown_symbol", "nope") in d.failures


def test_dead_terminals():
    assert ("fam_b", "buzz", "zz") in grammar("testfolk").dead_terminals()
    assert ("g_root", "Nuur", "uu") in grammar("brokenfolk").dead_terminals()
    clean = NameGrammar({"forbid": ["uu", "^x"], "rules": {"a": [["Xan", 1], ["Tor", 1]]}}, "t")
    assert clean.dead_terminals() == []  # anchored patterns are not judged on terminals


def test_form_space_and_enumeration():
    g = grammar()
    assert g.form_space("given_m") == 7
    assert g.enumerate_forms("given_f") == {"Anna", "Bella", "Cora", "Della"}
    assert g.enumerate_forms("given_m", cap=3) is None
