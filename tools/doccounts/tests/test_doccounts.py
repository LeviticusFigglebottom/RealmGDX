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


@pytest.mark.skipif(not os.path.isdir(os.path.join(REPO, "data", "structures")), reason="repo data not present")
def test_every_key_resolves_on_the_real_data():
    data = os.path.join(REPO, "data")
    for key in doccounts.all_keys(data):
        desc, fn = doccounts.count_spec(key, data)
        assert isinstance(fn(data), int) and fn(data) > 0, key
