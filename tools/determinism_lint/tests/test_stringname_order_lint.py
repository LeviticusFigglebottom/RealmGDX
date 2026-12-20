"""Tests for tools/determinism_lint/stringname_order_lint.py. No conftest.py."""
from __future__ import annotations

import importlib.util
import os
import sys
from pathlib import Path

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
_spec = importlib.util.spec_from_file_location("stringname_order_lint_under_test", os.path.join(TOOL, "stringname_order_lint.py"))
sl = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = sl
_spec.loader.exec_module(sl)


def verdicts(tmp_path: Path, files: dict[str, str]) -> dict[int, str]:
    for rel, text in files.items():
        p = tmp_path / "game" / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    return {h["line"]: h["verdict"] for h in sl.scan(tmp_path) if h["file"] == "game/" + next(iter(files))}


def test_typed_stringname_array_and_literal_keys(tmp_path):
    src = ("func f() -> void:\n"
           "\tvar a: Array[StringName] = [&\"b\", &\"a\"]\n"
           "\ta.sort()\n"
           "\tvar d := {&\"x\": 1, &\"y\": 2}\n"
           "\tvar k := d.keys()\n"
           "\tk.sort()\n"
           "\tvar s: Array[String] = [\"b\"]\n"
           "\ts.sort()\n")
    assert verdicts(tmp_path, {"a.gd": src}) == {3: "stringname", 6: "stringname", 8: "safe"}


def test_text_comparator_is_safe_and_address_comparator_is_not(tmp_path):
    src = ("func f(names: Array[StringName]) -> void:\n"
           "\tnames.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))\n"
           "\tnames.sort_custom(func(a: StringName, b: StringName) -> bool: return a < b)\n"
           "\tnames.sort_custom(func(a, b): return a < b)\n")
    assert verdicts(tmp_path, {"a.gd": src}) == {2: "safe", 3: "stringname", 4: "stringname"}


def test_keys_filled_elsewhere_in_the_file(tmp_path):
    src = ("var _by_id := {}\n"
           "var _by_name := {}\n"
           "func add(id: int, n: StringName) -> void:\n"
           "\t_by_id[id] = true\n"
           "\t_by_name[n] = true\n"
           "func dump() -> void:\n"
           "\tvar a := _by_id.keys()\n"
           "\ta.sort()\n"
           "\tvar b := _by_name.keys()\n"
           "\tb.sort()\n")
    assert verdicts(tmp_path, {"a.gd": src}) == {8: "safe", 10: "stringname"}


def test_return_type_of_other_class_and_loop_annotation(tmp_path):
    lib = "class_name Lib\nstatic func names() -> Array[StringName]:\n\treturn []\n"
    src = ("func f(d: Dictionary) -> void:\n"
           "\tvar a := Lib.names()\n"
           "\ta.sort()\n"
           "\tvar k := d.keys()\n"
           "\tk.sort()\n"
           "\tfor x: StringName in k:\n"
           "\t\tpass\n")
    assert verdicts(tmp_path, {"a.gd": src, "lib.gd": lib}) == {3: "stringname", 5: "stringname"}


def test_redeclared_name_uses_the_later_type(tmp_path):
    src = ("func f(by: Dictionary) -> void:\n"
           "\tfor g: StringName in by:\n"
           "\t\tpass\n"
           "\tvar out := []\n"
           "\tfor i in 3:\n"
           "\t\tvar g := float(i)\n"
           "\t\tout.append(g)\n"
           "\tout.sort()\n")
    assert verdicts(tmp_path, {"a.gd": src}) == {8: "safe"}


def test_comments_and_strings_ignored(tmp_path):
    src = "func f() -> void:\n\t# names.sort()\n\tprint(\"x.sort()\")\n"
    assert verdicts(tmp_path, {"a.gd": src}) == {}


def test_check_against_baseline(tmp_path, monkeypatch):
    src = "func f() -> void:\n\tvar a: Array[StringName] = []\n\ta.sort()\n"
    (tmp_path / "game").mkdir()
    (tmp_path / "game" / "a.gd").write_text(src, encoding="utf-8")
    base = tmp_path / "baseline.json"
    monkeypatch.setattr(sl, "ROOT", tmp_path)
    monkeypatch.setattr(sl, "BASELINE", base)
    monkeypatch.setattr(sl, "scan", lambda root=tmp_path, include_tests=False, _s=sl.scan: _s(tmp_path, include_tests))
    assert sl.main(["check"]) == 1
    sl.write_baseline({"game/a.gd": 1})
    assert sl.main(["check"]) == 0
    (tmp_path / "game" / "a.gd").write_text(src.replace("a.sort()", "a.sort_custom(func(x, y): return str(x) < str(y))"), encoding="utf-8")
    assert sl.main(["check"]) == 0
    assert sl.main(["shrink"]) == 0
    assert sl.load_baseline() == {}

