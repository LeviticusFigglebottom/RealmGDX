"""Parity table: the preview's text shaping against the game's realiser.

Every expected value below was worked out by hand from `game/dialogue/text_grammar.gd`
(the reference), not by running the Python. When the GDScript changes, change the port in
`tgp/grammar.py` and these rows together.

`godot/parity_check.gd` runs the same rows through the real GDScript when Godot is at hand:
`python3 tools/textgen_preview/godot/export_parity.py /tmp/parity.json`, then
`godot --headless --path game --script <abs path>/tools/textgen_preview/godot/parity_check.gd -- /tmp/parity.json`.
"""

import json
import os

import pytest

from conftest import FIXTURE_DATA
from tgp.analysis import load_theme
from tgp.grammar import (POLES, Domains, Expander, Profile, Scenario, Theme, Voice, apply_mods, apply_transform,
                         end_punct, join_prefix, known_names, learn_domains, lower_first, sentence_case, tidy, time_ok)
from tgp.rng import SplitMix64

# ---------------------------------------------------------------- join helpers
# (GDScript function, input(s), expected)
HELPER_CASES = [
    # _end_punct: strip, then "." unless it ends in . ! ? * ... or a double quote
    ("_end_punct", ["Now."], "Now."),
    ("_end_punct", ["Now!"], "Now!"),
    ("_end_punct", ["Now?"], "Now?"),
    ("_end_punct", ["Now..."], "Now..."),
    ("_end_punct", ["*spits*"], "*spits*"),
    ("_end_punct", ['He said "go"'], 'He said "go"'),
    ("_end_punct", ["Now"], "Now."),
    ("_end_punct", ["  Now  "], "Now."),
    ("_end_punct", ["Now,"], "Now,."),  # a trailing comma is not an ending; _tidy turns ",." into "."
    ("_end_punct", [""], "."),
    # _sentence_case: skip leading spaces, *, ", ( and dots (pinned: standalone "...tell" -> "...Tell"),
    # and upper-case the start of any sentence after non-ellipsis '.', '!' or '?' followed by space
    ("_sentence_case", ["hello"], "Hello"),
    ("_sentence_case", ["*spits* fine"], "*Spits* fine"),
    ("_sentence_case", ['"hush," she says'], '"Hush," she says'),
    ("_sentence_case", ["...and then"], "...And then"),
    ("_sentence_case", ["...tell"], "...Tell"),  # pinned: leading dots skipped on standalone sentence
    ("_sentence_case", ["... tell"], "... Tell"),
    ("_sentence_case", ["...tell mother... tell them I..."], "...Tell mother... tell them I..."),  # mid-line ellipsis stays lower
    ("_sentence_case", ["That's... kind."], "That's... kind."),
    ("_sentence_case", ["Is that you? the crows are early."], "Is that you? The crows are early."),
    ("_sentence_case", ["gods? pfah, go home."], "Gods? Pfah, go home."),
    ("_sentence_case", ["One thing at a time. saints preserve us, well."], "One thing at a time. Saints preserve us, well."),
    ("_sentence_case", ["Stop! run!"], "Stop! Run!"),
    ("_sentence_case", ['"Go!" she said.'], '"Go!" she said.'),  # closing quote after !: attribution stays lower
    ("_sentence_case", ["(quietly) yes"], "(Quietly) yes"),
    ("_sentence_case", ["{listener.address}, hi"], "{listener.address}, hi"),  # "{" has no case
    ("_sentence_case", ["élan"], "Élan"),
    ("_sentence_case", ["***"], "***"),
    ("_sentence_case", [""], ""),
    # _lower_first: lower-case first char unless "{...}", pronoun "I" at word boundary, or a known proper name
    ("_lower_first", ["Hello there"], "hello there"),
    ("_lower_first", ["It is"], "it is"),
    ("_lower_first", ["I think so"], "I think so"),
    ("_lower_first", ["I'm off"], "I'm off"),
    ("_lower_first", ["I..."], "I..."),
    ("_lower_first", ["Ivy said so"], "ivy said so"),  # unknown token without names list is still lowered (negative control)
    ("_lower_first", ["Ivy said so", ["Ivy"]], "Ivy said so"),
    ("_lower_first", ["Ivy's purse", ["Ivy"]], "Ivy's purse"),
    ("_lower_first", ["Aaron said so", ["Aaron Wayfarer"]], "Aaron said so"),
    ("_lower_first", ["Edged blade", ["Ed"]], "edged blade"),  # word boundary: "Ed" does not protect "Edged"
    ("_lower_first", ["The sky is grey", ["The Crown"]], "the sky is grey"),  # determiner alone is not protected
    ("_lower_first", ["The Crown taxes us", ["The Crown"]], "The Crown taxes us"),
    ("_lower_first", ["{listener.name} said so"], "{listener.name} said so"),
    ("_lower_first", [""], ""),
    # _join_prefix: "..." keeps continuation; . ! ? starts a new sentence (never lowers); - : * joins with space;
    # "," joins with space + lowers mid-sentence; anything else adds ", " + lowers mid-sentence
    ("_join_prefix", ["Well.", "Go home."], "Well. Go home."),
    ("_join_prefix", ["Well.", "go home."], "Well. Go home."),
    ("_join_prefix", ["Well!", "Go home."], "Well! Go home."),
    ("_join_prefix", ["Well!", "go home."], "Well! Go home."),
    ("_join_prefix", ["Well?", "Go home."], "Well? Go home."),
    ("_join_prefix", ["Is that you?", "the crows are early."], "Is that you? The crows are early."),
    ("_join_prefix", ["One thing at a time.", "saints preserve us, well."], "One thing at a time. Saints preserve us, well."),
    ("_join_prefix", ["Let us be sensible.", "...tell me"], "Let us be sensible. ...tell me"),  # _tidy folds ". ..." -> "... "
    ("_join_prefix", ["Well...", "Go home."], "Well... Go home."),
    ("_join_prefix", ["Well...", "the crows."], "Well... the crows."),
    ("_join_prefix", ["Hm -", "Go home."], "Hm - Go home."),
    ("_join_prefix", ["Listen:", "Go home."], "Listen: Go home."),
    ("_join_prefix", ["*coughs*", "Go home."], "*coughs* Go home."),
    ("_join_prefix", ["Well,", "Go home."], "Well, go home."),
    ("_join_prefix", ["Well,", "Ivy said so.", ["Ivy"]], "Well, Ivy said so."),
    ("_join_prefix", ["Well", "Go home."], "Well, go home."),
    ("_join_prefix", ["Well", "Ivy said so.", ["Ivy"]], "Well, Ivy said so."),
    ("_join_prefix", ["  Well  ", "I said no."], "Well, I said no."),
    ("_join_prefix", ['"Truly"', "Go home."], '"Truly", go home.'),  # a closing quote is not an ending here
    ("_join_prefix", ["Well", ""], "Well, "),
    # _tidy: the final clean-up realise() runs before and after sentence casing
    ("_tidy", ["  Hello   there  "], "Hello there"),
    ("_tidy", ["Hello , there !"], "Hello, there!"),
    ("_tidy", ["Go home ."], "Go home."),
    ("_tidy", ["Wait ..."], "Wait ..."),  # a spaced ellipsis is kept
    ("_tidy", ["Now......"], "Now..."),
    ("_tidy", ["Now........."], "Now..."),
    ("_tidy", ["Now...."], "Now...."),  # four dots are not touched
    ("_tidy", ["Go... ... now"], "Go... now"),
    ("_tidy", ["Go home. ...or else"], "Go home... or else"),
    ("_tidy", ["Go home. ... or else"], "Go home... or else"),
    ("_tidy", ["Go home. ..."], "Go home..."),
    ("_tidy", ["Go home. ......or else"], "Go home... or else"),
    ("_tidy", ["Well. ...I have nothing."], "Well... I have nothing."),
    ("_tidy", ["Yes,, fine"], "Yes, fine"),
    ("_tidy", ["Yes,."], "Yes."),
    ("_tidy", ["Note:, this"], "Note: this"),
    ("_tidy", ["Stop!."], "Stop!"),
    ("_tidy", ["Why?."], "Why?"),
    ("_tidy", ["Stop!..."], "Stop!..."),  # a trailing-off exclamation is kept
    ("_tidy", ["Stop!.. now"], "Stop!.. now"),
    ("_tidy", ["Stop!. Now!."], "Stop! Now!"),
]

# ---------------------------------------------------------------- transform ops
# (op, line, expanded symbol or None when the symbol is missing, listener.address, rng draw, expected[, ctx])
OP_CASES = [
    # prefix and interject both go through _join_prefix
    ("prefix", "Go home.", "Well", "", 0.0, "Well, go home."),
    ("prefix", "Go home.", "Truly.", "", 0.0, "Truly. Go home."),
    ("prefix", "saints preserve us, well.", "One thing at a time.", "", 0.0, "One thing at a time. Saints preserve us, well."),
    ("prefix", "Ivy said so.", "Well", "", 0.0, "Well, Ivy said so.", {"fact": {"source": "Ivy"}}),
    ("prefix", "Go home.", "Look,", "", 0.0, "Look, go home."),
    ("prefix", "I said no.", "Look", "", 0.0, "Look, I said no."),
    ("prefix", "Go home.", "", "", 0.0, "Go home."),
    ("prefix", "Go home.", None, "", 0.0, "Go home."),
    ("interject", "No comma here.", "By the gods", "", 0.0, "By the gods, no comma here."),
    ("interject", "Fine, take it.", "Gods", "", 0.0, "Gods, fine, take it."),  # at the front, not after the comma
    ("interject", "Fine.", "", "", 0.0, "Fine."),
    # suffix: _end_punct(line) + " " + _sentence_case(sfx)
    ("suffix", "Go home.", "and stay there.", "", 0.0, "Go home. And stay there."),
    ("suffix", "Go home", "now", "", 0.0, "Go home. Now"),
    ("suffix", "Go home...", "or else", "", 0.0, "Go home... Or else"),
    ("suffix", "Go home.", "...or else.", "", 0.0, "Go home. ...or else."),
    ("suffix", "Go home...", "...or else.", "", 0.0, "Go home... or else."),
    ("suffix", "Go home!", "*spits*", "", 0.0, "Go home! *Spits*"),
    ("suffix", "*spits*", "fine.", "", 0.0, "*spits* Fine."),
    ("suffix", 'He said "go"', "so I went.", "", 0.0, 'He said "go" So I went.'),
    ("suffix", "Go,", "now.", "", 0.0, "Go,. Now."),
    ("suffix", "Go home.", "", "", 0.0, "Go home."),
    ("suffix", "Go home.", None, "", 0.0, "Go home."),
    # stutter_first_word: first letter of the first space-separated word, if it is a cased letter
    ("stutter_first_word", "Hello there.", None, "", 0.0, "H-Hello there."),
    ("stutter_first_word", "I'm sorry.", None, "", 0.0, "I-I'm sorry."),
    ("stutter_first_word", "A.", None, "", 0.0, "A-A."),
    ("stutter_first_word", "I said.", None, "", 0.0, "I said."),
    ("stutter_first_word", "*sniff* yes.", None, "", 0.0, "*sniff* yes."),
    ('stutter_first_word', '"No," she said.', None, "", 0.0, '"No," she said.'),
    ("stutter_first_word", "Élan.", None, "", 0.0, "É-Élan."),
    ("stutter_first_word", "30 coins.", None, "", 0.0, "30 coins."),
    # end_ellipsis: rstrip(".!?") + "..."
    ("end_ellipsis", "Now.", None, "", 0.0, "Now..."),
    ("end_ellipsis", "Now!", None, "", 0.0, "Now..."),
    ("end_ellipsis", "Now?", None, "", 0.0, "Now..."),
    ("end_ellipsis", "Now...", None, "", 0.0, "Now..."),
    ("end_ellipsis", "Now?!", None, "", 0.0, "Now..."),
    ("end_ellipsis", "Now", None, "", 0.0, "Now..."),
    ("end_ellipsis", "*spits*", None, "", 0.0, "*spits*..."),
    ("end_ellipsis", 'He said "go."', None, "", 0.0, 'He said "go."...'),
    ("end_ellipsis", "", None, "", 0.0, "..."),
    # end_exclaim: only a single final "." becomes "!" (skipped on trailing "...")
    ("end_exclaim", "Now.", None, "", 0.0, "Now!"),
    ("end_exclaim", "Now...", None, "", 0.0, "Now..."),
    ("end_exclaim", "Now?", None, "", 0.0, "Now?"),
    ("end_exclaim", "Now", None, "", 0.0, "Now"),
    ("end_exclaim", "*spits*", None, "", 0.0, "*spits*"),
    # slur: "ss" -> "sh" first, then "s " -> "sh " (no "Pashh" double-hit), then hiccup
    ("slur", "This is the best ale.", "*hic*", "", 0.0, "Thish ish the *hic* best ale."),
    ("slur", "Pass the glass.", None, "", 0.0, "Pash the glash."),
    ("slur", "Pass is a mess.", None, "", 0.0, "Pash ish a mesh."),
    ("slur", "No.", "*hic*", "", 0.0, "No."),
    ("slur", "Yes it is so.", "", "", 0.0, "Yesh it  ish so."),  # empty hiccup still adds a space; _tidy folds it
    # address: skip if the address is already in the line; draw < 0.5 puts it in front (preserving known names)
    ("address", "Go home.", None, "friend", 0.2, "Friend, go home."),
    ("address", "Ivy said so.", None, "friend", 0.2, "Friend, Ivy said so.", {"speaker": {"name": "Ivy Moss"}}),
    ("address", "Go home.", None, "friend", 0.7, "Go home, friend."),
    ("address", "Go home!", None, "friend", 0.7, "Go home, friend!"),
    ("address", "Go home?!", None, "friend", 0.7, "Go home, friend?!"),
    ("address", "Go home", None, "friend", 0.7, "Go home, friend."),
    ("address", "Go home...", None, "friend", 0.7, "Go home, friend..."),
    ("address", "Hello, friend.", None, "Friend", 0.2, "Hello, friend."),
    ("address", "Go home.", None, "", 0.2, "Go home."),
    ("address", "I said go.", None, "friend", 0.2, "Friend, I said go."),
    ("address", "*spits* go.", None, "friend", 0.7, "*spits* go, friend."),
    ("address", "*spits*", None, "friend", 0.7, "*spits*, friend."),
    ("address", "Go home.", None, "my lord", 0.2, "My lord, go home."),
    # quirk_interject: _end_punct(line) + " " + _sentence_case(tic), keeping lowercase continuation on leading "..." after "."
    ("quirk_interject", "Go home.", "*hums*", "", 0.0, "Go home. *Hums*"),
    ("quirk_interject", "Go home", "*hums*", "", 0.0, "Go home. *Hums*"),
    ("quirk_interject", "Go home.", "hm", "", 0.0, "Go home. Hm"),
    ("quirk_interject", "Go home.", "...could murder a pint.", "", 0.0, "Go home. ...could murder a pint."),
    ("quirk_interject", "Go home...", "...could murder a pint.", "", 0.0, "Go home... could murder a pint."),
    ("quirk_interject", "Go home?", "...could murder a pint.", "", 0.0, "Go home? ...Could murder a pint."),
    ("quirk_interject", "Go home.", "", "", 0.0, "Go home."),
    ("quirk_interject", "Go home.", None, "", 0.0, "Go home."),
    # an op the game does not know leaves the line alone
    ("no_such_op", "Go home.", "x", "", 0.0, "Go home."),
]

# ---------------------------------------------------------------- modifiers
LEXICON = {  # the shipped lexicon.json's article and plural tables
    "articles": {"an_before": ["a", "e", "i", "o", "u", "hon", "hour", "heir"],
                 "a_exceptions": ["one", "use", "unic", "eu", "ewe"]},
    "plural_rules": [["y$", "[^aeiou]y$", "ies"], ["s$|x$|ch$|sh$", None, "es"], ["f$", None, "ves"], ["fe$", None, "ves"]],
    "plural_irregular": {"man": "men", "wolf": "wolves"},
}
# (input, mods, expected) with LEXICON
MOD_CASES = [
    ("*spits* fine", ["cap"], "*Spits* fine"),
    ("...and so", ["cap"], "...And so"),
    ("", ["cap"], ""),
    ("", ["a"], "a "),
    ("owl", ["a"], "an owl"),
    ("hour", ["a"], "an hour"),
    ("honest man", ["a"], "an honest man"),
    ("unicorn", ["a"], "a unicorn"),
    ("one-eyed cat", ["a"], "a one-eyed cat"),
    ("pig", ["s"], "pigs"),
    ("berry", ["s"], "berries"),
    ("day", ["s"], "days"),
    ("box", ["s"], "boxes"),
    ("leaf", ["s"], "leaves"),
    ("knife", ["s"], "knives"),
    ("wolf", ["s"], "wolves"),
    ("man", ["s"], "men"),
    ("James", ["pos"], "James'"),
    ("smith", ["pos", "cap"], "Smith's"),
    ("bake", ["ed"], "baked"),
    ("walk", ["ed"], "walked"),
    ("The Mill", ["lower"], "the mill"),
    ("the old mill", ["capall"], "The Old Mill"),
    ("old_mill", ["capall"], "Old Mill"),
]

_HELPERS = {"_end_punct": end_punct, "_sentence_case": sentence_case, "_lower_first": lower_first,
            "_join_prefix": join_prefix, "_tidy": tidy}


@pytest.mark.parametrize("fn,args,expected", HELPER_CASES, ids=[f"{c[0]}:{c[1]!r}" for c in HELPER_CASES])
def test_helper_parity(fn, args, expected):
    assert _HELPERS[fn](*args) == expected


@pytest.mark.parametrize("case", OP_CASES, ids=[f"{c[0]}:{c[1]!r}:{c[2]!r}:{c[4]}" for c in OP_CASES])
def test_op_parity(case):
    op, line, sub, addr, unit, expected = case[:6]
    ctx = case[6] if len(case) > 6 else {}
    assert apply_transform(op, line, sub, address=addr, unit=unit, names=known_names(ctx)) == expected


@pytest.mark.parametrize("s,mods,expected", MOD_CASES, ids=[f"{c[0]!r}.{'.'.join(c[1])}" for c in MOD_CASES])
def test_modifier_parity(s, mods, expected):
    assert apply_mods(s, mods, LEXICON) == expected


def test_modifiers_without_lexicon_use_gdscript_defaults():
    assert apply_mods("berry", ["s"]) == "berrys"
    assert apply_mods("hour", ["a"]) == "a hour"
    assert apply_mods("owl", ["a"]) == "an owl"


# ---------------------------------------------------------------- fragment selection
# Contexts are flat dicts of dotted paths. The game's `_path` reads those as they are (it tries the
# longest dotted key first), so parity_check.gd passes the same dict to the GDScript as its ctx.

# eval_pred: (expression, ctx, expected)
PRED_CASES = [
    ("true", {}, True),
    ("false", {}, False),
    ("", {}, True),  # empty holds
    ("  true  ", {}, True),  # stripped first
    ("true and false", {}, False),
    ("false or true", {}, True),
    ("true or undefined.path", {}, True),
    ("false and undefined.path", {}, False),
    ("mood >= 10 and opinion >= 10", {"speaker.mood": 20, "rel.opinion": 5}, False),
    ("mood >= 10 and opinion >= 10", {"speaker.mood": 20, "rel.opinion": 20}, True),
    ("mood >= 50 or opinion >= 50", {"speaker.mood": 60, "rel.opinion": 0}, True),
    ("mood >= 50 or opinion >= 50", {"speaker.mood": 0, "rel.opinion": 0}, False),
    # precedence: split on " or " first, so "and" binds tighter: (a and b) or c
    ("mood >= 50 and opinion >= 50 or settlement.fire.active",
     {"speaker.mood": 0, "rel.opinion": 0, "settlement.fire.active": True}, True),
    ("mood >= 50 and opinion >= 50 or settlement.fire.active",
     {"speaker.mood": 60, "rel.opinion": 0, "settlement.fire.active": False}, False),
    ("settlement.fire.active or mood >= 50 and opinion >= 50",
     {"speaker.mood": 60, "rel.opinion": 60, "settlement.fire.active": False}, True),
    ("settlement.fire.active or mood >= 50 and opinion >= 50",
     {"speaker.mood": 60, "rel.opinion": 0, "settlement.fire.active": False}, False),
    # Godot's split keeps empty parts, and an empty part holds
    ("false or  or false", {}, True),
    ("mood >= 50 and  and true", {"speaker.mood": 0}, False),
    ("mood >= 50 and  and true", {"speaker.mood": 60}, True),
    # ...but the strip comes first, so a trailing " or" is no separator: "true or" is one unknown path
    ("true or ", {}, False),
    ("!settlement.fire.active and mood >= 0", {"speaker.mood": 0, "settlement.fire.active": False}, True),
    ("!settlement.fire.active and mood >= 0", {"speaker.mood": 0, "settlement.fire.active": True}, False),
    ("!true", {}, True),  # "!" reads the context path named "true", which is unset, so "!true" holds
    ("!false", {}, True),
    ("speaker.role in [role.guard, role.soldier] or place.building_role == tavern",
     {"speaker.role": "role.guard", "place.building_role": "temple"}, True),
    ("speaker.role in [role.guard, role.soldier] or place.building_role == tavern",
     {"speaker.role": "role.farmer", "place.building_role": "temple"}, False),
    ("place.time in [night, small_hours] and has:place.ambience:eerie",
     {"place.time": "night", "place.ambience": ["eerie"]}, True),
    ("place.time in [night, small_hours] and has:place.ambience:eerie",
     {"place.time": "night", "place.ambience": ["fair"]}, False),
    ("island.ready", {"island.ready": True}, True),  # "and" inside a word is not a separator
    ("candor.high or false", {"candor.high": False}, False),
]

# _time_ok: (fragment text, when, place.time, expected)
TIME_CASES = [
    ("Morning.", [], "morning", True),
    ("Morning.", [], "dawn", True),
    ("Morning.", [], "evening", False),
    ("Morning.", [], "", True),  # no time known: keep it
    ("Afternoon, {listener.address}!", [], "afternoon", True),
    ("Afternoon, {listener.address}!", [], "night", False),
    ("AFTERNOON!", [], "noon", True),  # case-insensitive, "!" ends the word
    ("Evening.", [], "night", True),
    ("Evening.", [], "noon", False),
    ("Good evening, friend.", [], "dusk", True),
    ("Good evening, friend.", [], "morning", False),
    ("Good morning to you.", [], "afternoon", False),
    ("Evening star's up.", [], "noon", True),  # the "evening star" exception
    ("Mornings are cold here.", [], "evening", True),  # "Mornings" is not the greeting
    ("Morning", [], "evening", True),  # nothing after the word: not an opener
    ("Morning.", ["place.time in [dawn, morning]"], "evening", True),  # a `when` already decides
    ("A fine morning.", [], "night", True),  # only openers count
]

_VERBOSITY = {"terse": {"verbosity_keep": 0.15, "chatty": 0.4}, "normal": {"verbosity_keep": 0.5},
              "chatty": {"verbosity_keep": 0.9, "chatty": 1.6}}
_VOICE_RP = {  # the shipped voice.json's shapes, cut down
    "selection": {"min_weight": 0.02},
    "role_multipliers": {"role.merchant": {"greedy": 1.3, "chatty": 1.4}, "role.child": {"gore_full": 0.0, "chatty": 1.5}},
    "place_multipliers": [
        {"when": "place.building_role == tavern", "mult": {"chatty": 1.5, "gossip": 1.6}},
        {"when": "place.time in [night, small_hours]", "mult": {"gossip": 1.2}},
        {"when": "settlement.fire.active", "mult": {"chatty": 0.2}},
    ],
    "knob_multipliers": {"dialogue.verbosity": _VERBOSITY},
    "opinion_bands": [  # data order; the game sorts hostile before wary
        {"id": "adoring", "when": "opinion >= 70", "mult": {"warm": 1.8}},
        {"id": "friendly", "when": "opinion >= 30", "mult": {"warm": 1.4}},
        {"id": "wary", "when": "opinion <= -30", "mult": {"cold": 1.6}},
        {"id": "hostile", "when": "opinion <= -70", "mult": {"cold": 2.0}},
    ],
}
_E = 1.0 / 1.5  # the variety exponent 1 / (0.5 + v) at v = 1


def _frag(t="x", w=1.0, tags=(), when=()):
    return {"t": t, "w": w, "tags": list(tags), "when": list(when), "once": False}


def _ctx(knob=None, **paths):
    """Keyword names use "__" for "." (place__time -> "place.time")."""
    ctx = {k.replace("__", "."): v for k, v in paths.items()}
    ctx["knob"] = {"dialogue.variety": 1.0, "dialogue.verbosity": "normal", **(knob or {})}
    return ctx


# fragment_weight: (id, fragment, voice, ctx, expected)
WEIGHT_CASES = [
    # role multipliers
    ("role_hit", _frag(tags=["greedy"]), _VOICE_RP, _ctx(speaker__role="role.merchant"), 1.3 ** _E),
    ("role_other", _frag(tags=["greedy"]), _VOICE_RP, _ctx(speaker__role="role.guard"), 1.0),
    ("role_unset", _frag(tags=["greedy"]), _VOICE_RP, _ctx(), 1.0),
    ("role_zero", _frag(tags=["gore_full"]), _VOICE_RP, _ctx(speaker__role="role.child"), 0.0),
    # place multipliers: every entry that holds applies
    ("place_two", _frag(tags=["gossip"]), _VOICE_RP, _ctx(place__building_role="tavern", place__time="night"),
     (1.6 * 1.2) ** _E),
    ("place_none", _frag(tags=["gossip"]), _VOICE_RP, _ctx(place__building_role="temple", place__time="noon"), 1.0),
    ("place_fire", _frag(tags=["chatty"]), _VOICE_RP, _ctx(place__building_role="tavern", settlement__fire__active=True),
     (1.5 * 0.2) ** _E),
    ("role_and_place", _frag(tags=["chatty"]), _VOICE_RP,
     _ctx(speaker__role="role.merchant", place__building_role="tavern"), (1.4 * 1.5) ** _E),
    # the chatty verbosity knob
    ("chatty_terse", _frag(tags=["chatty"]), _VOICE_RP, _ctx(knob={"dialogue.verbosity": "terse"}), 0.4 ** _E),
    ("chatty_normal", _frag(tags=["chatty"]), _VOICE_RP, _ctx(knob={"dialogue.verbosity": "normal"}), 1.0),
    ("chatty_chatty", _frag(tags=["chatty"]), _VOICE_RP, _ctx(knob={"dialogue.verbosity": "chatty"}), 1.6 ** _E),
    ("chatty_other_tag", _frag(tags=["warm"]), _VOICE_RP, _ctx(knob={"dialogue.verbosity": "chatty"}), 1.0),
    ("chatty_with_role", _frag(tags=["chatty"]), _VOICE_RP,
     _ctx(speaker__role="role.merchant", knob={"dialogue.verbosity": "chatty"}), (1.4 * 1.6) ** _E),
    # min_weight is applied after the variety exponent
    ("floor_after_exp", _frag(w=0.001), _VOICE_RP, _ctx(), 0.02),  # 0.001^(2/3) = 0.01, floored to 0.02
    ("floor_not_needed", _frag(w=0.01, tags=["chatty"]), _VOICE_RP, _ctx(knob={"dialogue.verbosity": "terse"}),
     0.004 ** _E),  # 0.0252: above the floor once flattened (the old order gave 0.02^(2/3) = 0.0737)
    ("floor_custom_v0", _frag(w=0.04), {"selection": {"min_weight": 0.05}}, _ctx(knob={"dialogue.variety": 0.0}), 0.05),
    ("floor_w_zero_untagged", _frag(w=0.0), _VOICE_RP, _ctx(), 0.02),  # the game floors an untagged w 0
    ("variety_2", _frag(tags=["greedy"]), _VOICE_RP,
     _ctx(speaker__role="role.merchant", knob={"dialogue.variety": 2.0}), 1.3 ** (1.0 / 2.5)),
    # time-of-day opener check
    ("time_drop", _frag(t="Morning."), _VOICE_RP, _ctx(place__time="evening"), 0.0),
    ("time_keep", _frag(t="Morning."), _VOICE_RP, _ctx(place__time="morning"), 1.0),
    # opinion bands in the game's order: -80 is hostile (2.0), not wary (1.6)
    ("opinion_hostile", _frag(tags=["cold"]), _VOICE_RP, _ctx(rel__opinion=-80), 2.0 ** _E),
    ("opinion_wary", _frag(tags=["cold"]), _VOICE_RP, _ctx(rel__opinion=-40), 1.6 ** _E),
    ("opinion_adoring", _frag(tags=["warm"]), _VOICE_RP, _ctx(rel__opinion=80), 1.8 ** _E),
]


class CtxScenario(Scenario):
    """A Scenario that reads a fixed game-shaped ctx instead of sampling (unknown paths are unset)."""

    def __init__(self, ctx: dict, voice: Voice):
        prof = Profile("ctx", list(ctx.get("speaker.traits", [0] * 8)), int(ctx.get("speaker.mood", 0)),
                       int(ctx.get("rel.opinion", 0)), role=str(ctx.get("speaker.role", "")))
        super().__init__(prof, voice, Domains(), SplitMix64(0))
        self.ctx = ctx

    def value(self, path):
        if path in POLES or path in ("mood", "speaker.mood", "opinion", "rel.opinion"):
            return super().value(path)
        return self.ctx.get(path)

    def _atom(self, e):
        e = e.strip()
        if e.startswith("has:"):  # the game's has:<set>:<value> against a ctx list
            rest = e[4:]
            c = rest.find(":")
            return c >= 0 and rest[c + 1:] in [str(x) for x in (self.ctx.get(rest[:c]) or [])]
        return super()._atom(e)


def selection_weight(frag, voice_doc, ctx):
    """The preview's fragment_weight for a fixed ctx: profile and knob multipliers, this line's role
    and place multipliers, then Voice.weight with the ctx's place.time."""
    voice = Voice(voice_doc, knobs=ctx.get("knob"))
    sc = CtxScenario(ctx, voice)
    mult = voice.line_multipliers(voice.tag_multipliers(sc.profile), sc.value("speaker.role"), sc.holds)
    return voice.weight(frag, mult, ctx.get("place.time", ""))


@pytest.mark.parametrize("expr,ctx,expected", PRED_CASES, ids=[f"{c[0]!r}:{c[2]}" for c in PRED_CASES])
def test_pred_parity(expr, ctx, expected):
    assert CtxScenario(ctx, Voice({})).holds(expr) is expected


@pytest.mark.parametrize("t,when,now,expected", TIME_CASES, ids=[f"{c[0]!r}@{c[2]}" for c in TIME_CASES])
def test_time_ok_parity(t, when, now, expected):
    assert time_ok(_frag(t=t, when=when), now) is expected


@pytest.mark.parametrize("cid,frag,voice,ctx,expected", WEIGHT_CASES, ids=[c[0] for c in WEIGHT_CASES])
def test_fragment_weight_parity(cid, frag, voice, ctx, expected):
    assert selection_weight(frag, voice, ctx) == pytest.approx(expected, rel=1e-12, abs=1e-15)


# ---------------------------------------------------------------- the pipeline around the ops

ALWAYS = "bold >= 0"  # true for the neutral profile


def _expander(transforms, symbols, state_transforms=True):
    t = Theme()
    t.add_file("t", {"symbols": symbols})
    voice = Voice({"transforms": {"list": transforms}})
    return Expander(t, voice, learn_domains(t), state_transforms=state_transforms)


def _line(exp, root="root", seed=1):
    return exp.expand_line(root, Profile("neutral", [0] * 8), SplitMix64(seed))


def test_ops_run_in_list_order_like_the_game():
    # timid_trail runs before hot_exclaim in voice.json; end_exclaim now skips trailing "..." (no "..!")
    exp = _expander([{"id": "trail", "when": ALWAYS, "op": "end_ellipsis", "chance": 1.0},
                     {"id": "exclaim", "when": ALWAYS, "op": "end_exclaim", "chance": 1.0}],
                    {"root": ["Now."]})
    ln = _line(exp)
    assert ln.text == "Now..."
    assert ln.transforms == ["trail"]
    # Prefix before stutter stutters the prefix's first word (list order still visible)
    exp2 = _expander([{"id": "pre", "when": ALWAYS, "op": "prefix", "symbol": "h", "chance": 1.0},
                      {"id": "stut", "when": ALWAYS, "op": "stutter_first_word", "chance": 1.0}],
                     {"root": ["Go home."], "h": ["Well"]})
    ln2 = _line(exp2)
    assert ln2.text == "W-Well, go home."
    assert ln2.transforms == ["pre", "stut"]


def test_missing_chance_means_always_like_the_game():
    exp = _expander([{"id": "trail", "when": ALWAYS, "op": "end_ellipsis"}], {"root": ["Now."]})
    assert _line(exp).text == "Now..."


def test_realise_sentence_cases_and_tidies_after_transforms():
    # suffix after a line that ends in a comma: "go,. Later." -> _tidy -> "Go. Later."
    exp = _expander([{"id": "sfx", "when": ALWAYS, "op": "suffix", "symbol": "aside", "chance": 1.0}],
                    {"root": ["go ,"], "aside": ["later."]})
    assert _line(exp).text == "Go. Later."
    # prefix ending "." before leading "...": ". ..." folds to "... " and keeps continuation casing
    exp2 = _expander([{"id": "pre", "when": ALWAYS, "op": "prefix", "symbol": "p", "chance": 1.0}],
                     {"root": ["...tell me."], "p": ["Let us be sensible."]})
    assert _line(exp2).text == "Let us be sensible... tell me."
    # quirk_interject with leading "..." after "." or end_ellipsis keeps lowercase continuation
    exp3 = _expander([{"id": "tic", "when": ALWAYS, "op": "quirk_interject", "chance": 1.0}],
                     {"root": ["Go home."], "quirk.tic": ["...could murder a pint."]}, state_transforms=True)
    assert _line(exp3).text == "Go home... could murder a pint."
    exp4 = _expander([{"id": "trail", "when": ALWAYS, "op": "end_ellipsis", "chance": 1.0},
                      {"id": "tic", "when": ALWAYS, "op": "quirk_interject", "chance": 1.0}],
                     {"root": ["Go home."], "quirk.tic": ["...could murder a pint."]}, state_transforms=True)
    assert _line(exp4).text == "Go home... could murder a pint."


def test_prefix_symbol_is_expanded_raw_then_stripped():
    # the game strips the prefix in _join_prefix, after expansion; trailing spaces never reach the line
    exp = _expander([{"id": "pre", "when": ALWAYS, "op": "prefix", "symbol": "hedge", "chance": 1.0}],
                    {"root": ["Go home."], "hedge": ["Well, #pad#"], "pad": ["  "]})
    assert _line(exp).text == "Well, go home."


def test_scale_knob_uses_quirk_tics():
    tr = [{"id": "tic", "when": ALWAYS, "op": "quirk_interject", "chance": 1.0, "scale_knob": "dialogue.quirk_tics"}]
    syms = {"root": ["Go home."], "quirk.tic": ["*hums*"]}
    exp = _expander(tr, syms)
    assert _line(exp).text == "Go home. *Hums*"
    exp.voice.knobs["dialogue.quirk_tics"] = 0.0
    assert _line(exp).text == "Go home."


def test_slur_leaves_preview_placeholders_alone():
    # the game slurs rendered text, so a {path} the preview leaves unfilled must come through whole
    exp = _expander([{"id": "drunk", "when": ALWAYS, "op": "slur", "symbol": "hic", "chance": 1.0}],
                    {"root": ["Pass the glass, {listener.address}, it is mine."], "hic": ["*hic*"]})
    assert _line(exp).text == "Pash the glash, {listener.address}, *hic* it ish mine."


def test_state_ops_stay_out_of_sampling_unless_asked():
    tr = [{"id": "drunk", "when": ALWAYS, "op": "slur", "symbol": "hic", "chance": 1.0},
          {"id": "tic", "when": ALWAYS, "op": "quirk_interject", "chance": 1.0},
          {"id": "trail", "when": ALWAYS, "op": "end_ellipsis", "chance": 1.0}]
    syms = {"root": ["This is it."], "hic": ["*hic*"], "quirk.tic": ["*hums*"]}
    assert _line(_expander(tr, syms, state_transforms=False)).text == "This is it..."
    assert _line(_expander(tr, syms, state_transforms=True)).text == "Thish ish *hic* it. *Hums*..."


def test_unknown_transform_symbol_is_reported_and_skipped():
    exp = _expander([{"id": "pre", "when": ALWAYS, "op": "prefix", "symbol": "nope", "chance": 1.0}],
                    {"root": ["Go home."]})
    ln = _line(exp)
    assert ln.text == "Go home."  # the game's expand() returns null and the op does nothing
    assert ("unknown_symbol", "nope", "transform") in ln.failures


def test_fixture_lines_have_no_runaway_ellipsis():
    theme, _ = load_theme(FIXTURE_DATA, "fantasy")
    with open(os.path.join(FIXTURE_DATA, "dialogue", "voice.json"), encoding="utf-8") as f:
        voice = Voice(json.load(f))
    voice.voice.setdefault("transforms", {})["list"] = [
        {"id": "trail", "when": ALWAYS, "op": "end_ellipsis", "chance": 1.0}]
    exp = Expander(theme, voice, learn_domains(theme))
    rng = SplitMix64(3)
    for root in ("greet.generic", "threat.vow", "bark.idle"):
        for _ in range(50):
            text = exp.expand_line(root, Profile("neutral", [0] * 8), rng).text
            assert text.endswith("...") and "...." not in text and ". ..." not in text, text


def export_cases() -> dict:
    """The tables as JSON for godot/parity_check.gd (None stays null: a missing symbol)."""
    return {"helpers": [{"fn": f, "args": a, "expected": e} for f, a, e in HELPER_CASES],
            "ops": [{"op": c[0], "line": c[1], "sub": c[2], "address": c[3], "unit": c[4], "expected": c[5],
                     "ctx": c[6] if len(c) > 6 else {}}
                    for c in OP_CASES],
            "mods": [{"s": s, "mods": m, "expected": e} for s, m, e in MOD_CASES],
            "lexicon": LEXICON,
            "preds": [{"expr": x, "ctx": c, "expected": e} for x, c, e in PRED_CASES],
            "time_ok": [{"t": t, "when": w, "now": n, "expected": e} for t, w, n, e in TIME_CASES],
            "weights": [{"id": i, "frag": f, "voice": v, "ctx": c, "expected": e} for i, f, v, c, e in WEIGHT_CASES]}
