"""Fragment selection in the expander: role and place multipliers, the `chatty` knob, the time-of-day
opener check, min_weight after the variety exponent, and boolean `when` predicates.

The one-call parity rows for the same rules are in test_game_parity.py; these tests run them through
`Expander` the way the report does, each with a negative control.
"""

import json
import re
from collections import Counter

from tgp.analysis import load_profiles
from tgp.grammar import (Domains, Expander, Profile, Scenario, Theme, Voice, eval_bool, learn_domains,
                         ordered_opinion_bands, time_ok)
from tgp.rng import SplitMix64

NEUTRAL = Profile("neutral", [0] * 8)


def _exp(symbols, voice=None, knobs=None, extra=()):
    t = Theme()
    t.add_file("t", {"symbols": symbols})
    v = Voice(voice or {}, knobs=knobs)
    return Expander(t, v, learn_domains(t, extra), transforms=False)


def _texts(exp, root="root", profile=NEUTRAL, n=400, seed=7):
    rng = SplitMix64(seed)
    return [exp.expand_line(root, profile, rng).text for _ in range(n)]


# ---------------------------------------------------------------- boolean `when`


def test_true_false_and_or_gate_fragments():
    exp = _exp({"root": [{"t": "A.", "when": ["true"]}, {"t": "B.", "when": ["false"]},
                         {"t": "C.", "when": ["false or true"]}, {"t": "D.", "when": ["true and false"]}]})
    assert set(_texts(exp)) == {"A.", "C."}


def test_and_binds_tighter_than_or_in_fragments():
    # (mood >= 50 and opinion >= 50) or opinion <= -50: true for the hater, false for the merely glad
    syms = {"root": [{"t": "Yes.", "when": ["mood >= 50 and opinion >= 50 or opinion <= -50"]}, "No."]}
    exp = _exp(syms)
    assert "Yes." in _texts(exp, profile=Profile("hater", [0] * 8, 0, -60))
    assert "Yes." not in _texts(exp, profile=Profile("glad", [0] * 8, 60, 0))


def test_or_stops_at_the_first_true_part():
    seen = []

    def atom(p):
        seen.append(p)
        return p == "a"

    assert eval_bool("a or b or c", atom) and seen == ["a"]
    seen.clear()
    assert not eval_bool("x and a", atom) and seen == ["x"]


def test_domains_learn_the_parts_of_boolean_predicates():
    d = Domains()
    for e in ("place.time in [dawn] or settlement.fire.active and mood >= 10", "true", "false", "!x.y and has:a:b"):
        d.learn(e)
    assert d.strings["place.time"] == {"dawn"}
    assert d.numbers["mood"] == {10.0}
    assert d.flags == {"settlement.fire.active", "x.y"}
    assert d.has == {"has:a:b"}
    assert "true" not in d.flags and "false" not in d.flags


# ---------------------------------------------------------------- role multipliers


def test_role_multiplier_reaches_picks():
    voice = {"role_multipliers": {"role.child": {"crude": 0.0}, "role.noble": {"crude": 3.0}}}
    syms = {"root": [{"t": "Crude.", "tags": ["crude"]}, "Plain."]}
    exp = _exp(syms, voice)
    child = Counter(_texts(exp, profile=Profile("child", [0] * 8, role="role.child")))
    noble = Counter(_texts(exp, profile=Profile("noble", [0] * 8, role="role.noble")))
    farmer = Counter(_texts(exp, profile=Profile("farmer", [0] * 8, role="role.farmer")))  # no table: control
    assert child["Crude."] == 0
    assert noble["Crude."] > farmer["Crude."] > 0


def test_profile_role_also_answers_when_predicates():
    syms = {"root": [{"t": "Halt.", "when": ["speaker.role == role.guard"]}, "Hello."]}
    exp = _exp(syms)
    assert "Halt." in _texts(exp, profile=Profile("g", [0] * 8, role="role.guard"))
    assert "Halt." not in _texts(exp, profile=Profile("f", [0] * 8, role="role.farmer"))


def test_role_is_sampled_per_line_when_the_profile_has_none():
    # with no profile role, the sampler draws speaker.role, and the same draw feeds the multipliers
    voice = {"role_multipliers": {"role.child": {"crude": 0.0}}}
    syms = {"root": ["#who# #say#"],
            "who": [{"t": "[child]", "when": ["speaker.role == role.child"]},
                    {"t": "[guard]", "when": ["speaker.role == role.guard"]},
                    {"t": "[smith]", "when": ["speaker.role == role.smith"]},
                    {"t": "[noble]", "when": ["speaker.role == role.noble"]}, "[other]"],
            "say": [{"t": "crude.", "tags": ["crude"]}, "plain."]}
    lines = _texts(_exp(syms, voice), n=800)
    assert any(x.startswith("[child]") for x in lines)
    assert not any(x == "[child] crude." for x in lines)
    assert any(x.endswith("crude.") for x in lines)


def test_load_profiles_reads_an_optional_role(tmp_path):
    p = tmp_path / "p.json"
    p.write_text(json.dumps([{"id": "g", "traits": [0] * 8, "role": "role.guard"}, {"id": "n", "traits": [0] * 8}]))
    g, n = load_profiles(str(p))
    assert g.role == "role.guard" and n.role == ""
    sc = Scenario(g, Voice({}), Domains(), SplitMix64(1))
    assert sc.value("speaker.role") == "role.guard"


# ---------------------------------------------------------------- place multipliers


def test_place_multipliers_apply_when_their_predicate_holds():
    syms = {"root": [{"t": "Gossip.", "tags": ["gossip"]}, "Plain."]}
    on = _exp(syms, {"place_multipliers": [{"when": "true", "mult": {"gossip": 0.0}}]})
    off = _exp(syms, {"place_multipliers": [{"when": "false", "mult": {"gossip": 0.0}}]})
    assert "Gossip." not in _texts(on)
    assert "Gossip." in _texts(off)


def test_every_holding_place_multiplier_applies():
    v = Voice({"place_multipliers": [{"when": "true", "mult": {"gossip": 2.0}},
                                     {"when": "true", "mult": {"gossip": 3.0}},
                                     {"when": "false", "mult": {"gossip": 100.0}}]})
    assert v.line_multipliers({}, "", lambda e: eval_bool(e, lambda a: False)) == {"gossip": 6.0}


def test_place_predicates_are_learned_for_the_sampler():
    # run_dialogue feeds place_multipliers' `when` to the domains, so a tavern is sometimes drawn
    voice = {"place_multipliers": [{"when": "place.building_role == tavern", "mult": {"gossip": 0.0}}]}
    syms = {"root": [{"t": "Gossip.", "tags": ["gossip"]}, "Plain."]}
    exp = _exp(syms, voice, extra=["place.building_role == tavern"])
    assert "place.building_role" in exp.domains.strings
    lines = _texts(exp, n=800)
    assert "Gossip." in lines and "Plain." in lines


# ---------------------------------------------------------------- the chatty knob


def test_chatty_verbosity_knob():
    verb = {"terse": {"verbosity_keep": 0.15, "chatty": 0.0}, "normal": {"verbosity_keep": 0.5},
            "chatty": {"verbosity_keep": 0.9, "chatty": 4.0}}
    voice = {"knob_multipliers": {"dialogue.verbosity": verb}}
    syms = {"root": [{"t": "On and on.", "tags": ["chatty"]}, "Short."]}
    terse = Counter(_texts(_exp(syms, voice, {"dialogue.verbosity": "terse"})))
    normal = Counter(_texts(_exp(syms, voice, {"dialogue.verbosity": "normal"})))
    chatty = Counter(_texts(_exp(syms, voice, {"dialogue.verbosity": "chatty"})))
    assert terse["On and on."] == 0
    assert chatty["On and on."] > normal["On and on."] > 0


def test_verbosity_keep_is_not_a_tag_multiplier():
    voice = {"knob_multipliers": {"dialogue.verbosity": {"terse": {"verbosity_keep": 0.15, "chatty": 0.4}}}}
    m = Voice(voice, {"dialogue.verbosity": "terse"}).tag_multipliers(NEUTRAL)
    assert m == {"chatty": 0.4}


# ---------------------------------------------------------------- time-of-day openers

_CLOCK = {"clock": [{"t": "[%s]" % t, "when": ["place.time == %s" % t]}
                    for t in ("dawn", "morning", "noon", "afternoon", "dusk", "evening", "night", "small_hours")]
          + ["[unknown]"]}
_GREETS = {"morning": {"dawn", "morning"}, "afternoon": {"noon", "afternoon"}, "evening": {"dusk", "evening", "night"}}


def test_time_of_day_openers_follow_place_time():
    exp = _exp({"root": ["#clock# #greet#"], "greet": ["Morning.", "Afternoon.", "Evening.", "Hello."], **_CLOCK})
    pairs = [re.match(r"\[(\w+)\] (\w+)\.", x).groups() for x in _texts(exp, n=1200)]
    for when, word in pairs:
        if word.lower() in _GREETS and when != "unknown":
            assert when in _GREETS[word.lower()], (when, word)
    assert ("unknown", "Morning") in pairs  # the sampler's catch-all time keeps the line, like no time at all
    assert ("night", "Evening") in pairs and ("night", "Hello") in pairs


def test_time_of_day_check_skips_fragments_with_when():
    exp = _exp({"root": ["#clock# #greet#"],
                "greet": [{"t": "Morning.", "when": ["true"]}, "Hello."], **_CLOCK})
    assert any(x.startswith("[night] Morning") for x in _texts(exp, n=1200))


def test_all_time_dropped_falls_back_to_the_first_unconditioned_fragment():
    # the game's expand(): no candidate left, so the first fragment without `when` is used as is
    exp = _exp({"root": ["#clock# #greet#"], "greet": ["Morning.", "Evening."], **_CLOCK})
    lines = _texts(exp, n=1200)
    assert "[noon] Morning." in lines and "[noon] Evening." not in lines


def test_time_ok_calls_now_only_for_openers():
    calls = []

    def now():
        calls.append(1)
        return "noon"

    assert time_ok({"t": "Hello.", "when": []}, now) and calls == []
    assert not time_ok({"t": "Morning.", "when": []}, now) and calls == [1]


# ---------------------------------------------------------------- min_weight and the variety exponent


def test_min_weight_is_applied_after_the_variety_exponent():
    v = Voice({"selection": {"min_weight": 0.02}}, {"dialogue.variety": 1.0})
    assert v.weight({"t": "x", "w": 0.001, "tags": [], "when": []}, {}) == 0.02
    assert abs(v.weight({"t": "x", "w": 0.004, "tags": [], "when": []}, {}) - 0.004 ** (1 / 1.5)) < 1e-15
    # the old order (floor, then flatten) gave 0.02 ** (1 / 1.5) = 0.0737 for both
    assert v.weight({"t": "x", "w": 1.0, "tags": ["gone"], "when": []}, {"gone": 0.0}) == 0.0


def test_rare_fragment_is_as_rare_as_the_floor_says():
    # one fragment at the floor among a weight-1 one: about 2% of picks after the fix, not 7%
    v = {"selection": {"min_weight": 0.02}}
    syms = {"root": [{"t": "Rare.", "w": 0.0001}, "Common."]}
    c = Counter(_texts(_exp(syms, v), n=4000))
    assert 0.005 < c["Rare."] / 4000 < 0.04


# ---------------------------------------------------------------- opinion band order


def test_opinion_bands_use_the_games_order():
    bands = [{"id": "adoring"}, {"id": "friendly"}, {"id": "wary"}, {"id": "hostile"}, {"id": "odd"}]
    assert [b["id"] for b in ordered_opinion_bands(bands)] == ["hostile", "adoring", "wary", "friendly", "odd"]
    voice = Voice({"opinion_bands": [{"id": "wary", "when": "opinion <= -30", "mult": {"cold": 1.6}},
                                     {"id": "hostile", "when": "opinion <= -70", "mult": {"cold": 2.0}}]})
    assert voice.tag_multipliers(Profile("h", [0] * 8, 0, -80)) == {"cold": 2.0}
    assert voice.tag_multipliers(Profile("w", [0] * 8, 0, -40)) == {"cold": 1.6}
