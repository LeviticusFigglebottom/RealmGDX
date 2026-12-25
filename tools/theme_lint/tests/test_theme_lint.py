"""Tests for tools/theme_lint/theme_lint.py. No conftest.py."""
from __future__ import annotations

import importlib.util
import json
import os
import sys
from pathlib import Path

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
_spec = importlib.util.spec_from_file_location("theme_lint_under_test", os.path.join(TOOL, "theme_lint.py"))
tl = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = tl
_spec.loader.exec_module(tl)

TERMS = tl.load_terms()


def found(text, suffix=".gd"):
    return [(n, cat, snip) for n, cat, _, snip in tl.scan_text(text, suffix, TERMS)]


def cats(text, suffix=".gd"):
    return [(n, cat) for n, cat, _ in found(text, suffix)]


def test_nouns_and_rules_in_literals_only():
    src = ('func build_tavern():\n'
           '\tvar t := "tavern"\n'
           '\tvar g := &"gold_coin"\n'
           '\t# a knight with a sword\n'
           '\tvar x := tavern_count\n')
    got = found(src)
    assert (2, "noun", "tavern") in got
    assert (3, "rule", "gold") in got and (3, "rule", "coin") in got
    assert all(n not in (1, 4, 5) for n, _, _ in got)


def test_word_boundaries_and_separators():
    assert cats('var a := "smithy_house"\n') == [(1, "noun")]
    assert cats('var a := "Iron-Shod Gate"\n') == [(1, "rule")]
    assert cats('var a := "ironic"\n') == []          # no partial words
    assert cats('var a := "golden"\n') == []
    assert cats('var a := "inn2"\n') == [(1, "noun")]  # digits separate


def test_other_senses_blank_only_the_neutral_phrase():
    # 'letter' as in the alphabet (c-packs' id validation messages) is not the theme's written letter
    assert cats('var e := "pack id: lower-case letters, digits and \'_\', starting with a letter"\n') == []
    assert cats('var e := "%s and %s differ only by letter case"\n') == []
    assert cats('var e := "id is not allowed (letters, digits, \'_\')"\n') == []
    # the theme's sense still counts, also next to a blanked phrase
    assert cats('var e := "A half-burned letter naming folk"\n') == [(1, "rule")]
    assert cats('var e := "a letter of marque, upper-case letters only"\n') == [(1, "rule")]

def test_res_paths_only_checked_for_theme_path():
    assert cats('const S := preload("res://world/dungeon_inn.gd")\n') == []
    assert cats('const S := "res://themes/fantasy/fantasy_adapter.gd"\n') == [(1, "path")]


def test_theme_paths_and_default_ids():
    src = 'var a := DataRoot.load_json("themes/fantasy/monsters/species.json")\nvar theme_id: String = "fantasy"\n'
    assert cats(src) == [(1, "path"), (2, "path")]
    assert cats('var p := "themes/%s/dialogue" % theme\n') == []


def test_palettes_skip_greys_and_count_hex_once():
    src = ('var a := Color(0.8, 0.6, 0.2)\n'
           'var b := Color(0.5, 0.5, 0.5)\n'
           'var c := Color("#b08a22")\n'
           'var d := ["#3a3a3c", "#e0b840"]\n'
           'var e := Color(r, g, b)\n'
           'var f := Color.WHITE\n'
           'var g := Color8(200, 10, 10)\n')
    got = cats(src)
    assert got.count((1, "palette")) == 1
    assert (2, "palette") not in got
    assert got.count((3, "palette")) == 1
    assert got.count((4, "palette")) == 2          # one per hex literal; 3a,3a,3c is not a pure grey
    assert (5, "palette") not in got and (6, "palette") not in got
    assert (7, "palette") in got


def test_hex_grey_is_skipped():
    assert cats('var d := ["#505050", "#000000ff"]\n') == []


def test_theme_branches():
    assert cats('if theme_id == "prehistoric":\n\tpass\n') == [(1, "branch")]
    assert cats('if pid == "fantasy":\n\tpass\n') == [(1, "path"), (1, "branch")]
    assert cats('if active_theme == null:\n\tpass\n') == []          # a Godot Theme, not a theme id
    assert cats('var t := active_theme_id if active_theme_id != "" else x\n') == []
    assert cats('match theme_id:\n') == [(1, "branch")]


def test_pragma_skips_line():
    assert cats('var t := "tavern"  # theme-lint: ok (save key)\n') == []


def test_comments_and_triple_quotes_gd():
    src = 'var a := """a long\ntavern text\n"""\nvar b := 1 # "tavern"\n'
    got = found(src)
    assert [c for _, c, _ in got] == ["noun"]


def test_cpp_strings_and_comments():
    src = ('// the tavern\n'
           'const char* n[] = {"dwelling", "tavern"};\n'
           '/* knight\n sword */ int x = 0;\n'
           'char c = \'a\';\n')
    assert cats(src, ".cpp") == [(2, "noun")]
    assert cats('if (theme == "fantasy") {}\n', ".cpp") == [(1, "path"), (1, "branch")]


def _tree(tmp_path: Path, files: dict) -> Path:
    for rel, text in files.items():
        p = tmp_path / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    terms = json.loads(Path(tl.TERMS).read_text(encoding="utf-8"))
    terms["scopes"] = {"core": [{"include": ["game/core"]}]}
    terms["report_only"] = {"boot": [{"include": ["game/scenes"]}]}
    (tmp_path / "terms.json").write_text(json.dumps(terms), encoding="utf-8")
    return tmp_path / "terms.json"


def test_scope_skips_tests_tools_and_test_files(tmp_path):
    terms = _tree(tmp_path, {
        "game/core/a.gd": 'var a := "tavern"\n',
        "game/core/tests/t.gd": 'var a := "tavern"\n',
        "game/core/test_b.gd": 'var a := "tavern"\n',
        "game/core/tools/cap.gd": 'var a := "tavern"\n',
        "game/scenes/s.gd": 'var a := "tavern"\n',
    })
    t = tl.load_terms(terms)
    gated = tl.scan(tmp_path, t)
    assert list(gated["core"]) == ["game/core/a.gd"] and "boot" not in gated
    full = tl.scan(tmp_path, t, report_only=True)
    assert list(full["boot"]) == ["game/scenes/s.gd"]


def test_check_fails_on_growth_and_shrink_locks_in(tmp_path, capsys):
    terms = _tree(tmp_path, {"game/core/a.gd": 'var a := "tavern"\nvar b := "gold"\n'})
    base = tmp_path / "baseline.json"
    base.write_text(json.dumps({"doc": "", "files": {}}), encoding="utf-8")
    args = ["--root", str(tmp_path), "--terms", str(terms), "--baseline", str(base)]
    assert tl.main(args + ["check"]) == 1
    assert "T01" in capsys.readouterr().out
    assert tl.main(args + ["shrink"]) == 1                       # refuses while it grew
    assert tl.main(args + ["init"]) == 0
    assert json.loads(base.read_text())["files"] == {"game/core/a.gd": {"noun": 1, "rule": 1}}
    assert tl.main(args + ["check"]) == 0
    (tmp_path / "game/core/a.gd").write_text('var a := "tavern"\n', encoding="utf-8")
    assert tl.main(args + ["check"]) == 1                        # ratchet: a lower count must be locked in
    out = capsys.readouterr().out
    assert "T02 game/core/a.gd" in out and "shrink" in out and "can only go down" in out
    assert tl.main(args + ["shrink"]) == 0
    assert json.loads(base.read_text())["total"] == 1
    (tmp_path / "game/core/a.gd").write_text('var a := "tavern"\nvar k := "knight"\n', encoding="utf-8")
    assert tl.main(args + ["check"]) == 1


def test_report_and_json(tmp_path):
    terms = _tree(tmp_path, {"game/core/a.gd": 'var a := "themes/fantasy/x.json"\n',
                             "game/scenes/s.gd": 'if pid == "fantasy":\n\tpass\n'})
    out = tmp_path / "r.md"
    assert tl.main(["--root", str(tmp_path), "--terms", str(terms), "report", "--out", str(out)]) == 0
    md = out.read_text()
    assert "| core | yes |" in md and "| boot | report only |" in md and "`game/scenes/s.gd` | 1 | branch" in md
    js = tmp_path / "f.json"
    assert tl.main(["--root", str(tmp_path), "--terms", str(terms), "json", "--out", str(js)]) == 0
    assert json.loads(js.read_text())["core"]["game/core/a.gd"][0][1] == "path"


def test_repo_terms_are_well_formed():
    doc = json.loads(Path(tl.TERMS).read_text(encoding="utf-8"))
    for name, g in doc["groups"].items():
        assert g["category"] in ("noun", "rule"), name
        assert g["terms"] and all(t == t.lower() and t.strip() == t for t in g["terms"]), name
    assert set(doc["scopes"]) == {"core", "planners", "ui"}


def test_repo_baseline_holds():
    assert tl.main(["check"]) == 0


def test_repo_lint_fails_on_a_new_hardcoded_case(tmp_path, capsys):
    """The real terms and baseline: one new fantasy noun, rule or colour in a real gated file, or a new gated
    file with one, fails the check (T01); the untouched file passes."""
    real = Path(tl.ROOT)
    rel = "game/core/chronicle_format.gd"
    src = (real / rel).read_text(encoding="utf-8")
    # The real baseline cut to this one file (T02 would flag every file absent from the scratch tree).
    args = ["--root", str(tmp_path), "--baseline", str(_scoped_baseline(tmp_path, [rel]))]

    def tree(files):
        for p in tmp_path.rglob("*.gd"):
            p.unlink()
        for r, text in files.items():
            (tmp_path / r).parent.mkdir(parents=True, exist_ok=True)
            (tmp_path / r).write_text(text, encoding="utf-8")

    tree({rel: src})
    assert tl.main(args + ["check"]) == 0, capsys.readouterr().out
    capsys.readouterr()
    for added, cat in (('const W := "longsword"\n', "noun"), ('const W := "a forge and a wagon"\n', "rule"),
                       ('const C := Color(0.8, 0.2, 0.1)\n', "palette"),
                       ('const P := "res://data/themes/fantasy/x.json"\n', "path")):
        tree({rel: src + added})
        assert tl.main(args + ["check"]) == 1, added
        out = capsys.readouterr().out
        assert "T01 %s" % rel in out and cat in out, out
    tree({rel: src + 'const W := "longsword"  # theme-lint: ok (test)\n'})
    assert tl.main(args + ["check"]) == 0
    tree({rel: src, "game/quests/new_planner.gd": 'var who := "the innkeeper"\n'})
    assert tl.main(args + ["check"]) == 1
    assert "game/quests/new_planner.gd" in capsys.readouterr().out


def _copy_real(tmp_path: Path, rels: list[str]) -> list[str]:
    real = Path(tl.ROOT)
    for r in rels:
        (tmp_path / r).parent.mkdir(parents=True, exist_ok=True)
        (tmp_path / r).write_text((real / r).read_text(encoding="utf-8"), encoding="utf-8")
    return ["--root", str(tmp_path), "--baseline", str(tl.BASELINE)]


def _scoped_baseline(tmp_path: Path, rels: list[str]) -> Path:
    """The real baseline cut down to the copied files (other files are absent from the scratch tree)."""
    doc = json.loads(Path(tl.BASELINE).read_text(encoding="utf-8"))
    files = {r: doc["files"][r] for r in rels if r in doc["files"]}
    terms = {r: doc.get("terms", {}).get(r, {}) for r in files}
    out = tmp_path / "baseline.json"
    tl.write_baseline(out, {"doc": "", "files": files, "terms": terms, "total": tl.total(files)})
    return out


def test_self_test_new_term_names_file_line_and_what_to_do(tmp_path, capsys):
    """Self-test on a scratch copy of a real core file: a new hardcoded noun fails with file:line and advice."""
    rel = "game/quests/quest_director.gd"
    args = _copy_real(tmp_path, [rel])
    base = _scoped_baseline(tmp_path, [rel])
    args = ["--root", str(tmp_path), "--baseline", str(base)]
    assert tl.main(args + ["check"]) == 0, capsys.readouterr().out
    capsys.readouterr()
    p = tmp_path / rel
    src = p.read_text(encoding="utf-8")
    p.write_text(src + 'const _SIGN := "The Goblin Tavern takes gold coin"\n', encoding="utf-8")
    line = src.count("\n") + 1
    assert tl.main(args + ["check"]) == 1
    out = capsys.readouterr().out
    assert f"T01 {rel}:{line}: noun 'tavern'" in out, out
    assert f"T01 {rel}:{line}: noun 'goblin'" in out, out
    assert "ThemeData.table()" in out and "theme-lint: ok" in out
    assert "T01 %s:%d: rule 'gold'" % (rel, line) in out              # currency word, its own category
    # The same words in a comment, a doc comment or behind the pragma are not findings.
    p.write_text(src + '# The Goblin Tavern takes gold coin\n## "The Goblin Tavern"\n'
                 'const _SIGN := "The Goblin Tavern takes gold coin"  # theme-lint: ok (test)\n', encoding="utf-8")
    assert tl.main(args + ["check"]) == 0, capsys.readouterr().out


def test_self_test_removing_a_baselined_one_asks_to_lower_the_baseline(tmp_path, capsys):
    rel = "game/quests/m5_quest_catalog.gd"
    _copy_real(tmp_path, [rel])
    base = _scoped_baseline(tmp_path, [rel])
    args = ["--root", str(tmp_path), "--baseline", str(base)]
    p = tmp_path / rel
    src = p.read_text(encoding="utf-8")
    assert '"tools_weapons"' in src
    p.write_text(src.replace('"iron": "metal",', '"ore": "metal",', 1), encoding="utf-8")
    assert tl.main(args + ["check"]) == 1
    out = capsys.readouterr().out
    assert f"T02 {rel}" in out and "theme_lint.py shrink" in out, out
    assert tl.main(args + ["shrink"]) == 0
    before = json.loads(Path(tl.BASELINE).read_text())["files"][rel]["rule"]
    assert json.loads(base.read_text())["files"][rel]["rule"] == before - 1
    assert tl.main(args + ["check"]) == 0
    p.write_text(src, encoding="utf-8")                              # putting it back is now an error
    assert tl.main(args + ["check"]) == 1
    assert f"T01 {rel}:" in capsys.readouterr().out


def test_theme_data_and_fixtures_are_not_findings(tmp_path):
    """Theme data (data/themes/<theme>/, game/themes/<theme>/), test fixtures and test files are where theme
    words belong: the gated scan does not read them."""
    tree = {
        "data/themes/fantasy/quests/names.json": '{"names": ["The Golden Goblin Tavern"]}\n',
        "data/themes/prehistoric/quests/names.json": '{"names": ["iron", "tavern"]}\n',
        "game/themes/fantasy/fantasy_theme.gd": 'const N := "tavern"\n',
        "game/themes/tests/fixtures/prehistoric/quests/names.json": '{"x": "tavern"}\n',
        "game/themes/tests/test_x.gd": 'const N := "tavern"\n',
        "game/quests/tests/helper.gd": 'const N := "tavern"\n',
        "game/world/test_gen.gd": 'const N := "tavern"\n',
        "game/themes/theme_data.gd": 'const N := "tavern"\n',
    }
    for r, text in tree.items():
        (tmp_path / r).parent.mkdir(parents=True, exist_ok=True)
        (tmp_path / r).write_text(text, encoding="utf-8")
    found = tl.scan(tmp_path, TERMS, report_only=True)
    files = sorted(rel for sf in found.values() for rel in sf)
    assert files == ["game/themes/theme_data.gd"], files        # the core theme code itself is gated


def test_repo_baseline_terms_match_counts():
    doc = json.loads(Path(tl.BASELINE).read_text(encoding="utf-8"))
    for rel, cats_ in doc["files"].items():
        per = {}
        for key, n in doc["terms"].get(rel, {}).items():
            per[key.split(":", 1)[0]] = per.get(key.split(":", 1)[0], 0) + n
        assert per == cats_, rel


# ------------------------------------------------------------------ T03: the B5 hard gate (branches)
def _write_tree(tmp_path, files):
    for r, text in files.items():
        (tmp_path / r).parent.mkdir(parents=True, exist_ok=True)
        (tmp_path / r).write_text(text, encoding="utf-8")


def test_branches_gate_clean_tree_passes(tmp_path, capsys):
    _write_tree(tmp_path, {
        "game/core/a.gd": 'func f(t):\n\tif t == ThemeData.DEFAULT_ID:\n\t\treturn 1\n',
        "game/scenes/menu/m.gd": 'var tid := pack.get("id", "")\n',
        "game/themes/prehistoric/prehistoric_pack.gd": 'const PACK_ID := "prehistoric"\n',   # a theme's own folder
    })
    assert tl.branches(tmp_path, TERMS) == []
    assert tl.main(["--root", str(tmp_path), "branches"]) == 0
    assert "0 T03 errors" in capsys.readouterr().out


def test_branches_gate_catches_planted_branch_and_named_theme(tmp_path, capsys):
    """Planted faults: a theme branch in a gated planner, one in a report-only boot scene (the old menu taglines),
    and a literal naming a non-default theme in core. The gate is absolute: all three fail it."""
    _write_tree(tmp_path, {
        "game/world/planner.gd": 'func f(theme_id):\n\tif theme_id == "prehistoric":\n\t\treturn 2\n',
        "game/scenes/menu/m.gd": 'func tag(p):\n\tmatch theme_id:\n\t\t_:\n\t\t\treturn ""\n',
        "game/core/reg.gd": 'func reg():\n\tvar order := ["steampunk"]\n',
        "game/core/ok.gd": 'var order := ["steampunk"]  # theme-lint: ok (planted pragma: a reasoned exception)\n',
    })
    errs = tl.branches(tmp_path, TERMS)
    assert any("game/world/planner.gd:2" in e and "theme branch" in e for e in errs), errs
    assert any("game/scenes/menu/m.gd:2" in e for e in errs), errs
    assert any("game/core/reg.gd:2" in e and "theme named" in e for e in errs), errs
    assert not any("game/core/ok.gd" in e for e in errs), errs
    assert tl.main(["--root", str(tmp_path), "branches"]) == 1
    assert "T03" in capsys.readouterr().out


def test_branches_gate_is_clean_on_the_repo():
    assert tl.branches(Path(tl.ROOT), TERMS) == []


def test_keys_of_the_string_table_are_not_words(tmp_path):
    """A key names a line a theme can say in its own words; planted: a key the table lacks, and the words themselves."""
    (tmp_path / "game/ui/strings").mkdir(parents=True)
    (tmp_path / "game/ui/strings/en_ui.json").write_text(json.dumps({"strings": {"shop.iron_sword": "Iron sword"}}), encoding="utf-8")
    (tmp_path / "game/ui/a.gd").write_text('var a := W.w("shop.iron_sword")\nvar b := W.w("shop.iron_mace")\nvar c := "Iron sword"\n', encoding="utf-8")
    hits = [h for scope in tl.scan(tmp_path, TERMS).values() for h in scope.get("game/ui/a.gd", [])]
    assert sorted({n for n, *_ in hits}) == [2, 3]
