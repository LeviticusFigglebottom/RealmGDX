import json
import os
from collections import Counter

from conftest import FIXTURE_DATA
from tgp.analysis import load_theme
from tgp.grammar import Expander, Profile, Theme, Voice, apply_mods, core_symbol_ids, learn_domains
from tgp.rng import SplitMix64

NEUTRAL = Profile("neutral", [0] * 8)
CRUEL = Profile("cruel", [0, -80, 0, 0, 0, 0, 0, 0])
KIND = Profile("kind", [0, 80, 0, 0, 0, 0, 0, 0])
HOT = Profile("hot", [0, 0, 0, 0, 0, 0, 0, 90])


def setup():
    theme, _ = load_theme(FIXTURE_DATA, "fantasy")
    with open(os.path.join(FIXTURE_DATA, "dialogue", "voice.json"), encoding="utf-8") as f:
        voice = Voice(json.load(f))
    return theme, voice, Expander(theme, voice, learn_domains(theme))


def sample(exp, root, profile, n=300, seed=1):
    r = SplitMix64.stream(seed, root, profile.id)
    return [exp.expand_line(root, profile, r) for _ in range(n)]


LEXICON = {  # the shipped lexicon.json's article and plural tables, which the game's `a` and `s` read
    "articles": {"an_before": ["a", "e", "i", "o", "u", "hon", "hour", "heir"],
                 "a_exceptions": ["one", "use", "unic", "eu", "ewe"]},
    "plural_rules": [["y$", "[^aeiou]y$", "ies"], ["s$|x$|ch$|sh$", None, "es"], ["f$", None, "ves"], ["fe$", None, "ves"]],
    "plural_irregular": {"man": "men", "wolf": "wolves"},
}


def test_modifiers():
    assert apply_mods("pig", ["s"], LEXICON) == "pigs"
    assert apply_mods("berry", ["s"], LEXICON) == "berries"
    assert apply_mods("owl", ["a"], LEXICON) == "an owl"
    assert apply_mods("smith", ["pos", "cap"], LEXICON) == "Smith's"
    assert apply_mods("berry", ["s"]) == "berrys"  # no lexicon: the GDScript's bare "+s"


def test_expansion_binding_optional_and_variables():
    theme, voice, exp = setup()
    texts = {ln.text for ln in sample(exp, "greet.generic", NEUTRAL)}
    assert "Hello, {listener.address}." in texts  # variables stay as placeholders
    assert "Good morning, friend." in texts and "Good morning." in texts  # optional clause both ways
    vows = {ln.text for ln in sample(exp, "threat.vow", NEUTRAL)}
    # binding: the same beast is reused, with the plural modifier
    assert "I'll feed you to the pig, and the pigs will thank me." in vows
    assert "I'll feed you to the pig, and the crows will thank me." not in vows


def test_same_seed_same_lines():
    _, _, exp = setup()
    a = [ln.text for ln in sample(exp, "threat.vow", HOT, seed=4)]
    b = [ln.text for ln in sample(exp, "threat.vow", HOT, seed=4)]
    c = [ln.text for ln in sample(exp, "threat.vow", HOT, seed=5)]
    assert a == b and a != c


def test_trait_predicates_gate_fragments():
    _, _, exp = setup()
    cruel = {ln.text for ln in sample(exp, "threat.vow", CRUEL)}
    kind = {ln.text for ln in sample(exp, "threat.vow", KIND)}
    neutral = {ln.text for ln in sample(exp, "threat.vow", NEUTRAL)}
    assert "Run along." in cruel and "Run along." not in kind and "Run along." not in neutral
    assert "Please go." in kind and "Please go." not in cruel


def test_tag_multipliers_shift_choice():
    _, _, exp = setup()
    cruel = Counter(ln.text for ln in sample(exp, "threat.vow", CRUEL, n=600))
    kind = Counter(ln.text for ln in sample(exp, "threat.vow", KIND, n=600))
    assert kind["You'll pay."] > 4 * max(1, cruel["You'll pay."])  # warm x50 vs warm x0.1


def test_transforms_apply_by_profile():
    _, _, exp = setup()
    hot = sample(exp, "greet.generic", HOT)
    assert any(ln.text == "Well met!" for ln in hot)
    assert all(ln.text != "Well met!" for ln in sample(exp, "greet.generic", NEUTRAL))


def test_when_scenario_flag_is_sampled():
    _, _, exp = setup()
    texts = Counter(ln.text for ln in sample(exp, "greet.open", NEUTRAL, n=400))
    fire = texts["Fire! To the well!"]
    assert 0 < fire < 400  # the fire flag is sometimes true, sometimes false


def test_unknown_symbol_static_and_runtime():
    theme, _, exp = setup()
    assert ("threat.broken", "nowhere") in theme.unknown_refs()
    assert all(sym != "threat.vow" for sym, _ in theme.unknown_refs())  # negative case
    ln = exp.expand_line("threat.broken", NEUTRAL, SplitMix64(1))
    assert ("unknown_symbol", "nowhere", "threat.broken") in ln.failures
    assert ln.text == "This goes [[nowhere]]."
    ok = exp.expand_line("greet.generic", NEUTRAL, SplitMix64(1))
    assert ok.failures == []


def test_symbol_with_modifier_resolves():
    t = Theme()
    t.add_file("a", {"symbols": {"x.body": ["hi #x.word.cap#"], "x.word": ["there"]}})
    assert t.resolve("x.word.cap") == ("x.word", ["cap"])
    assert t.unknown_refs() == []


def test_form_counting_and_floor():
    theme, _, _ = setup()
    assert theme.forms("bark.taunt") == (3, False)
    assert theme.forms("bark.idle.any") == (10, False)  # "Hm." + 3 x 3 words
    assert theme.forms("bark.idle") == (10, False)  # delegation counts the child's forms
    assert theme.forms("greet.generic")[0] == 1 + 1 + 4  # optional clause doubles
    assert theme.forms("bark.idle.rich", cap=8) == (8, True)


def test_core_symbol_ids():
    core = {}
    for f in ("topics.json", "barks.json"):
        with open(os.path.join(FIXTURE_DATA, "dialogue", f), encoding="utf-8") as fh:
            core[f] = json.load(fh)
    ids = core_symbol_ids(core)
    assert {"greet.open", "threat.vow", "bark.taunt", "bark.idle"} <= set(ids)


def test_duplicate_symbols_detected():
    t = Theme()
    t.add_file("a", {"symbols": {"x.one": ["a"]}})
    t.add_file("b", {"symbols": {"x.one": ["b"]}})
    assert t.duplicates == [("x.one", "a", "b")]
