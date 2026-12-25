"""doccounts: marker parsing, stale detection, exit codes, and the real repo's keys."""
import json
import os
import subprocess
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
SCRIPT = os.path.join(TOOL, "doccounts.py")
sys.path.insert(0, TOOL)

import doccounts  # noqa: E402


def C(key, value):
    return f"<!-- count: {key} -->{value}<!-- /count -->"


def write(path, obj):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        if isinstance(obj, str):
            f.write(obj)
        else:
            json.dump(obj, f)


@pytest.fixture
def repo(tmp_path):
    """A tiny data tree: 3 structure types in 2 groups, 2 biomes, 3 POIs (1 dark), 2 story + 1 dark template."""
    d = tmp_path / "data"
    write(str(d / "structures/types/rural.json"), {"types": [{"id": "cottage"}, {"id": "barn"}]})
    write(str(d / "structures/types/dark.json"), {"types": [{"id": "gibbet"}]})
    write(str(d / "biomes/_index.json"), {"biomes": [{"id": "meadow"}, {"id": "tundra"}]})
    write(str(d / "biomes/_pois.json"), {"pois": [{"id": "a", "dark": False}, {"id": "b", "dark": True},
                                                  {"id": "c"}]})
    write(str(d / "quests/story_templates.json"), {"templates": [{"id": "x"}, {"id": "y"}]})
    write(str(d / "quests/dark_templates.json"), {"templates": [{"id": "z"}]})
    (tmp_path / "docs").mkdir()

    def make(doc_text, name="A.md"):
        write(str(tmp_path / "docs" / name), doc_text)
        return str(tmp_path / "docs"), str(d)
    return make


def run(docs, data, *extra):
    return subprocess.run([sys.executable, SCRIPT, "--docs", docs, "--data", data, *extra],
                          capture_output=True, text=True, encoding="utf-8")


def claims(docs, data):
    return doccounts.check(doccounts.scan_docs(docs), data)


def test_matching_counts_pass(repo):
    docs, data = repo(
        f"**{C('structures.types', 3)} building types** (rural {C('structures.types.rural', 2)}, "
        f"dark {C('structures.types.dark', 1)}).\n"
        f"The registry has **{C('biomes', 2)} biomes**, {C('biomes.pois', 3)} POIs, "
        f"{C('biomes.pois.dark', 'one')} dark.\n"
        f"| {C('quests.templates.story', 2)} beat templates | {C('quests.templates.dark', 1)} dark |\n")
    cs = claims(docs, data)
    assert len(cs) == 8
    assert [c.problem for c in cs if c.problem] == []
    r = run(docs, data)
    assert r.returncode == 0, r.stdout + r.stderr
    assert "0 stale, 0 marker errors" in r.stdout


def test_stale_count_fails(repo):
    docs, data = repo(f"line one\n**{C('structures.types', 129)} building types**\n")
    (c,) = claims(docs, data)
    assert c.stale and c.line == 2 and c.doc_value == 129 and c.data_value == 3
    r = run(docs, data)
    assert r.returncode == 1
    assert "STALE docs/A.md:2 structures.types" in r.stdout and "the data has 3" in r.stdout


def test_number_words_are_compared(repo):
    docs, data = repo(f"There are {C('quests.templates.story', 'Three')}.\n")
    (c,) = claims(docs, data)
    assert c.doc_value == 3 and c.stale


def test_unknown_key_and_bad_value_are_errors(repo):
    docs, data = repo(f"{C('structures.palaces', 4)} and {C('biomes', 'many')} and {C('structures.types.nope', 1)}\n")
    probs = [c.problem for c in claims(docs, data)]
    assert any("unknown count key 'structures.palaces'" in p for p in probs)
    assert any("not a whole number" in p for p in probs)
    assert any("unknown count key 'structures.types.nope'" in p for p in probs)
    assert run(docs, data).returncode == 1


def test_unclosed_and_stray_markers_are_errors(repo):
    docs, data = repo("<!-- count: biomes -->2 biomes\nand a stray <!-- /count --> here\n")
    probs = [(c.line, c.problem) for c in claims(docs, data)]
    assert (1, "count marker is not closed on the same line") in probs
    assert (2, "closing count marker without an opening one") in probs


def test_code_spans_and_fences_are_ignored(repo):
    docs, data = repo(f"Tag counts like `{C('structures.types', 129)}`.\n```\n{C('biomes', 99)}\n```\n"
                      f"Real: {C('biomes', 2)}\n")
    cs = claims(docs, data)
    assert [(c.key, c.problem) for c in cs] == [("biomes", "")]


def test_data_file_missing_is_an_error(repo, tmp_path):
    docs, data = repo(f"{C('biomes.pois', 3)}\n")
    os.remove(os.path.join(data, "biomes", "_pois.json"))
    (c,) = claims(docs, data)
    assert c.problem.startswith("cannot compute 'biomes.pois'")


def test_new_group_file_counts_in_total(repo):
    docs, data = repo(f"{C('structures.types', 4)} types, {C('structures.types.commerce', 1)} commerce\n")
    write(os.path.join(data, "structures/types/commerce.json"), {"types": [{"id": "stall"}]})
    assert [c.problem for c in claims(docs, data)] == ["", ""]


def test_list_and_bad_usage(repo, tmp_path):
    docs, data = repo("no markers\n")
    r = run(docs, data, "--list")
    assert r.returncode == 0 and "structures.types.rural" in r.stdout and "biomes.pois.dark" in r.stdout
    assert run(str(tmp_path / "nope"), data).returncode == 2


# ------------------------------------------------------------------ dialogue and culture counters
def add_dialogue_and_cultures(d):
    """A tiny dialogue pack (2 theme files + a lexicon without symbols) and a 3-culture registry."""
    th = d / "themes/fantasy/dialogue"
    write(str(th / "greeting.json"), {"symbols": {
        "greet.open": ["#greet.generic#", {"t": "#greet.hostile#", "when": ["rel.opinion <= -70"]}],
        "greet.generic": ["Hello.", "Hi.", {"t": "Well met.", "w": 2}],
        "greet.hostile": ["Clear off."],
        "address.kin": ["cousin"], "address.liege": ["my lord"], "address.any": ["you"],
        "deeds.what.Kill": ["you killed {fact.victim}"], "deeds.what.Theft": "you stole",
    }})
    write(str(th / "refusal.json"), {"symbols": {
        "refusal.any": [
            "No.",
            {"t": "#refusal.night#", "when": ["refusal.reason == night"]},
            {"t": "#refusal.grief#", "when": ["refusal.reason==grief", "speaker.mood < 0"]},
            {"t": "Not at night, I said.", "when": ["refusal.reason == night"]},
            {"t": "Ask the priest.", "when": ["has:speaker.quirks:fear", "place.weather in [rain, fog]"]},
        ],
        "refusal.night": ["It's late."], "refusal.night_why": ["Wolves."],
        "refusal.grief": ["Not today."], "refusal.grief_why": ["We buried her."], "refusal.grief_open": ["..."],
    }})
    write(str(th / "lexicon.json"), {"format": "lexicon", "articles": {}})
    write(str(d / "dialogue/barks.json"), {"triggers": [{"id": "a"}, {"id": "b"}, {"id": "c"}],
                                           "idle_roles": ["guard", "farmer"]})
    write(str(d / "dialogue/documents.json"), {"generators": [{"id": "ballad"}, {"id": "epitaph"}]})
    write(str(d / "dialogue/deed_surfacing.json"), {"judgement": {"deeds": {"deed.Kill": {}, "deed.Theft": {},
                                                                           "deed.Gift": {}}}})
    write(str(d / "dialogue/attitudes.json"), {"haggle": {"offer_bands": [{"id": "fair"}, {"id": "insult"}]}})
    cultures = [{"id": "hearthfolk", "kind": "people", "rollout": "v1"},
                {"id": "fjordfolk", "kind": "people", "rollout": "M8"},
                {"id": "goblin_warren", "kind": "monster_tribe", "rollout": "v1"}]
    write(str(d / "cultures/_index.json"), {"cultures": cultures})
    for c in cultures:
        write(str(d / f"cultures/{c['id']}.json"), {"id": c["id"]})
    write(str(d / "cultures/_shared.json"), {
        "trait_order": ["bold", "kind", "honest"], "values": {"thrift": {}, "valour": {}},
        "policy_tags": {"tolls": {}, "tithes": {}, "curfew": {}},
        "epithet_triggers": [{"tag": "slayer"}, {"tag": "slayer"}, {"tag": "burner"}]})
    write(str(d / "cultures/_religion.json"), {"domains": {"fire": {}, "sea": {}, "grave": {}, "hearth": {}}})
    write(str(d / "cultures/_myth.json"), {"beats": [{"id": "before"}, {"id": "maker"}]})
    write(str(d / "themes/fantasy/cultures/_myth.json"), {"samples": ["a", "b", "c"]})


EXPECTED = {
    "dialogue.symbols": 14, "dialogue.fragments": 21,
    "dialogue.file.greeting.symbols": 8, "dialogue.file.greeting.fragments": 11,
    "dialogue.file.refusal.symbols": 6, "dialogue.file.refusal.fragments": 10,
    "dialogue.children.address": 2,          # address.any is a catch-all, not a form of address
    "dialogue.children.deeds.what": 2, "dialogue.children.refusal": 5,
    "dialogue.children.greet": 2,            # greet.open and greet.hostile; greet.generic is a catch-all
    "dialogue.cases.refusal.any": 3,         # night (twice, counted once), grief, has:speaker.quirks:fear
    "dialogue.symbol.greet.generic": 3, "dialogue.symbol.deeds.what.Theft": 1,
    "dialogue.refusal_reasons": 2,
    "dialogue.core.bark_triggers": 3, "dialogue.core.idle_roles": 2, "dialogue.core.document_generators": 2,
    "dialogue.core.judged_deeds": 3, "dialogue.core.offer_bands": 2,
    "cultures.files": 3, "cultures.kind.people": 2, "cultures.kind.monster_tribe": 1,
    "cultures.rollout.v1": 2, "cultures.rollout.M8": 1,
    "cultures.traits": 3, "cultures.values": 2, "cultures.policy_tags": 3, "cultures.epithet_tags": 2,
    "cultures.religion.domains": 4, "cultures.myth.beats": 2, "cultures.myth.samples": 3,
}


def test_dialogue_and_culture_counters(repo, tmp_path):
    docs, data = repo("none\n")
    add_dialogue_and_cultures(tmp_path / "data")
    for key, want in EXPECTED.items():
        spec = doccounts.count_spec(key, data)
        assert spec is not None, key
        assert spec[1](data) == want, (key, spec[1](data), want)


def test_dialogue_and_culture_counts_in_a_doc(repo, tmp_path):
    docs, data = repo(f"| greeting.json | {C('dialogue.file.greeting.symbols', 8)} | "
                      f"{C('dialogue.file.greeting.fragments', 12)} |\n"
                      f"**{C('cultures.kind.people', 'Two')} human cultures plus "
                      f"{C('cultures.kind.monster_tribe', 'one')} monster tribe.**\n"
                      f"{C('dialogue.refusal_reasons', 'Twelve')} refusal reasons.\n")
    add_dialogue_and_cultures(tmp_path / "data")
    got = [(c.key, c.problem) for c in claims(docs, data)]
    assert got == [("dialogue.file.greeting.symbols", ""),
                   ("dialogue.file.greeting.fragments", "stale: the doc says 12, the data has 11"),
                   ("cultures.kind.people", ""), ("cultures.kind.monster_tribe", ""),
                   ("dialogue.refusal_reasons", "stale: the doc says 12, the data has 2")]


@pytest.mark.parametrize("key", [
    "dialogue.file.lexicon.symbols",        # no symbols in the lexicon
    "dialogue.file.nope.symbols", "dialogue.file.greeting.lines",
    "dialogue.children.nope", "dialogue.children.greet.generic",   # no greet.generic.<leaf> symbols
    "dialogue.children.", "dialogue.cases.greet.generic",          # a symbol with no when-cases
    "dialogue.cases.nope", "dialogue.symbol.nope",
    "cultures.kind.dragons", "cultures.rollout.M99",
])
def test_dynamic_keys_that_name_nothing_are_unknown(repo, tmp_path, key):
    docs, data = repo(f"{C(key, 1)}\n")
    add_dialogue_and_cultures(tmp_path / "data")
    (c,) = claims(docs, data)
    assert c.problem == f"unknown count key '{key}' (see --list)"


def test_dialogue_keys_without_dialogue_data_are_unknown(repo):
    docs, data = repo(f"{C('dialogue.file.greeting.symbols', 1)}\n")
    (c,) = claims(docs, data)
    assert c.problem.startswith("unknown count key")


def test_fixed_dialogue_key_with_missing_data_is_an_error(repo):
    docs, data = repo(f"{C('dialogue.symbols', 1)} {C('cultures.values', 2)}\n")
    probs = [c.problem for c in claims(docs, data)]
    assert probs[0].startswith("cannot compute 'dialogue.symbols'")
    assert probs[1].startswith("cannot compute 'cultures.values'")


def test_a_data_edit_is_seen_in_the_same_process(repo, tmp_path):
    """doccounts caches parsed files; an edit must still show (the cache is keyed on size and mtime)."""
    docs, data = repo(f"{C('dialogue.file.refusal.symbols', 6)}\n")
    add_dialogue_and_cultures(tmp_path / "data")
    assert [c.problem for c in claims(docs, data)] == [""]
    path = os.path.join(data, "themes/fantasy/dialogue/refusal.json")
    with open(path, encoding="utf-8") as f:
        obj = json.load(f)
    obj["symbols"]["refusal.law"] = ["The Duke is lovely. Go away."]
    write(path, obj)
    (c,) = claims(docs, data)
    assert c.stale and c.data_value == 7


def test_list_all_adds_per_symbol_keys(repo, tmp_path):
    docs, data = repo("no markers\n")
    add_dialogue_and_cultures(tmp_path / "data")
    short = run(docs, data, "--list").stdout
    full = run(docs, data, "--list", "--all").stdout
    assert "dialogue.file.greeting.fragments" in short and "dialogue.children.address" in short
    assert "cultures.rollout.v1" in short
    assert "dialogue.symbol.greet.generic" not in short and "dialogue.cases.refusal.any" not in short
    assert "dialogue.symbol.greet.generic" in full and "dialogue.cases.refusal.any" in full


@pytest.mark.skipif(not os.path.isdir(os.path.join(REPO, "data", "structures")), reason="repo data not present")
def test_every_key_resolves_on_the_real_data():
    data = os.path.join(REPO, "data")
    keys = doccounts.all_keys(data, everything=True)
    assert "dialogue.file.greeting.symbols" in keys and "cultures.kind.people" in keys
    for key in keys:
        desc, fn = doccounts.count_spec(key, data)
        assert isinstance(fn(data), int) and fn(data) > 0, key


@pytest.mark.skipif(not os.path.isdir(os.path.join(REPO, "data", "themes")), reason="repo data not present")
def test_pack_totals_add_up_on_the_real_data():
    data = os.path.join(REPO, "data")
    stems = doccounts._dialogue_files(data)
    assert "lexicon" not in stems and "greeting" in stems
    for what in ("symbols", "fragments"):
        total = doccounts.count_spec(f"dialogue.{what}", data)[1](data)
        parts = sum(doccounts.count_spec(f"dialogue.file.{s}.{what}", data)[1](data) for s in stems)
        assert total == parts, what
