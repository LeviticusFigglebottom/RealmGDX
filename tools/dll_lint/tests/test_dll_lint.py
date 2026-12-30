"""The library and its sources: each fault planted in a small tree is told, and this tree holds."""
import importlib.util
from pathlib import Path

import pytest

spec = importlib.util.spec_from_file_location("dll_lint", Path(__file__).resolve().parents[1] / "dll_lint.py")
dl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(dl)


@pytest.fixture
def tree(tmp_path):
    (tmp_path / "gdx/src/region").mkdir(parents=True)
    (tmp_path / "game/bin").mkdir(parents=True)
    (tmp_path / "gdx/SConstruct").write_text("x")
    (tmp_path / "gdx/src/region/kernel.cpp").write_bytes(b"int a;\n")
    for lib in dl.LIBS:
        (tmp_path / "game/bin" / lib).write_bytes(b"MZ" + lib.encode())
    dl.stamp(tmp_path)
    return tmp_path


def test_a_fresh_build_holds(tree):
    assert dl.check(tree) == []


def test_line_ends_are_no_change(tree):
    (tree / "gdx/src/region/kernel.cpp").write_bytes(b"int a;\r\n")
    assert dl.check(tree) == []


def test_changed_sources_are_told(tree):
    (tree / "gdx/src/region/kernel.cpp").write_bytes(b"int a, b;\n")
    assert [f[:2] for f in dl.check(tree)] == ["D1", "D1"]


def test_a_new_source_file_is_told(tree):
    (tree / "gdx/src/new.h").write_bytes(b"")
    assert [f[:2] for f in dl.check(tree)] == ["D1", "D1"]


def test_a_strange_library_is_told(tree):
    (tree / "game/bin" / dl.LIBS[0]).write_bytes(b"MZ other")
    assert [f[:2] for f in dl.check(tree)] == ["D2"]


def test_a_missing_library_or_note_is_told(tree):
    (tree / "game/bin" / dl.LIBS[1]).unlink()
    assert [f[:2] for f in dl.check(tree)] == ["D3"]
    (tree / dl.NOTE).unlink()
    assert [f[:2] for f in dl.check(tree)] == ["D3"]


def test_this_tree_holds():
    assert dl.check(dl.ROOT) == []
