"""The libraries and their sources: each fault planted in a small tree is told, for each library, and this tree holds."""
import importlib.util
from pathlib import Path

import pytest

spec = importlib.util.spec_from_file_location("dll_lint", Path(__file__).resolve().parents[1] / "dll_lint.py")
dl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(dl)


@pytest.fixture
def tree(tmp_path):
    (tmp_path / "game/bin").mkdir(parents=True)
    for name, parts in dl.SOURCES.items():
        for part in parts:
            p = tmp_path / part
            if p.suffix or p.name == "SConstruct":
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text("x")
            else:
                (p / "deep").mkdir(parents=True)
                (p / "deep/kernel.cpp").write_bytes(b"int a;\n")
        for lib in dl.files_of(name):
            (tmp_path / "game/bin" / lib).write_bytes(b"MZ" + lib.encode())
    dl.stamp(tmp_path, list(dl.SOURCES))
    return tmp_path


def told(tree):
    return [(f[:2], f[3:].split(".")[0]) for f in dl.check(tree)]


def test_a_fresh_build_holds(tree):
    assert dl.check(tree) == []


@pytest.mark.parametrize("name", list(dl.SOURCES))
def test_line_ends_are_no_change(tree, name):
    (tree / dl.SOURCES[name][0] / "deep/kernel.cpp").write_bytes(b"int a;\r\n")
    assert dl.check(tree) == []


@pytest.mark.parametrize("name,part", [(n, p) for n, parts in dl.SOURCES.items() for p in parts])
def test_changed_sources_are_told_of_their_own_library_alone(tree, name, part):
    p = tree / part
    (p / "deep/kernel.cpp" if p.is_dir() else p).write_bytes(b"int a, b;\n")
    assert told(tree) == [("D1", name)] * 2


@pytest.mark.parametrize("name", list(dl.SOURCES))
def test_a_new_source_file_is_told(tree, name):
    (tree / dl.SOURCES[name][0] / "new.h").write_bytes(b"")
    assert told(tree) == [("D1", name)] * 2


@pytest.mark.parametrize("name", list(dl.SOURCES))
def test_a_strange_library_is_told(tree, name):
    (tree / "game/bin" / dl.files_of(name)[0]).write_bytes(b"MZ other")
    assert told(tree) == [("D2", name)]


@pytest.mark.parametrize("name", list(dl.SOURCES))
def test_a_stamp_speaks_for_the_named_library_alone(tree, name):
    for n in dl.SOURCES:
        (tree / dl.SOURCES[n][0] / "new.h").write_bytes(b"")
    dl.stamp(tree, [name])
    assert set(told(tree)) == {("D1", n) for n in dl.SOURCES if n != name}


def test_a_missing_library_or_note_is_told(tree):
    (tree / "game/bin" / dl.files_of("chronicle")[1]).unlink()
    assert told(tree) == [("D3", "chronicle")]
    (tree / dl.NOTE).unlink()
    assert [f[:2] for f in dl.check(tree)] == ["D3"]


def test_this_tree_holds():
    assert dl.check(dl.ROOT) == []
