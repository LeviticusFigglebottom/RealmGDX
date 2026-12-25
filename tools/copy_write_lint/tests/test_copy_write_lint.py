"""copy_write_lint: every fault here is planted and must be found; every sound line must pass; the game itself is clean."""
import importlib.util
import pathlib

import pytest

spec = importlib.util.spec_from_file_location("copy_write_lint", pathlib.Path(__file__).resolve().parents[1] / "copy_write_lint.py")
lint = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lint)

LOST = [
    "(tw.adj[i] as PackedInt32Array).append(j)",                    # settlement_crowd.gd as it was
    "(grid[g] as PackedInt32Array).append(i)",
    "(d[\"words\"] as PackedStringArray)[0] = \"z\"",
    "(d.x as PackedFloat32Array)[k] += 2.0",
    "(d.x as PackedVector2Array)[k[0]] = v",
    "((d as Dictionary)[\"b\"] as PackedByteArray).resize(4)",
    "(b as PackedByteArray) . encode_u32(0, 7)",
]
SOUND = [
    "tw.adj[i].append(j)",
    "if (tw.adj[i] as PackedInt32Array).has(j):",
    "var n := (d.x as PackedInt32Array)[0]",
    "if (d.x as PackedInt32Array)[0] == 3:",
    "(d.x as Array).append(3)",                                      # an Array is shared, not copied
    "# (tw.adj[i] as PackedInt32Array).append(j)",
    "print(\"(x as PackedInt32Array).append(1)\")",
    "var a := (d.x as PackedInt32Array).size() + 1",
]


def run(tmp_path, line):
    (tmp_path / "game").mkdir()
    (tmp_path / "game" / "a.gd").write_text("func f() -> void:\n\t%s\n" % line, encoding="utf-8")
    return lint.main(["--root", str(tmp_path)])


@pytest.mark.parametrize("line", LOST)
def test_a_lost_write_is_found(tmp_path, line):
    assert run(tmp_path, line) == 1


@pytest.mark.parametrize("line", SOUND)
def test_a_sound_line_passes(tmp_path, line):
    assert run(tmp_path, line) == 0


def test_the_game_is_clean():
    assert lint.main([]) == 0
