import pathlib, sys

import pytest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import audio_bus_lint as lint


def tree(tmp_path, rel, text):
    p = tmp_path / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding="utf-8")
    return lint.findings(tmp_path)


@pytest.mark.parametrize("line", [
    'AudioServer.set_bus_send(idx, &"Master")',       # the line that killed the game
    "AudioServer.add_bus()",
    "AudioServer.move_bus(1, 2)",
    "AudioServer.set_bus_effect_enabled(1, 0, false)",
    'AudioServer.call("add_bus")',
    'AudioServer.set_bus_name(1, "Music")',
    "AudioServer.set_bus_layout(l)",
    "AudioServer.remove_bus(1)",
    "AudioServer.bus_count = 5",
    "AudioServer.bus_count += 1",
    'AudioServer.set("bus_count", 5)',
])
@pytest.mark.parametrize("rel", ["game/scenes/x.gd", "game/addons/y/x.gd"])
def test_planted_call_is_found(tmp_path, rel, line):
    assert len(tree(tmp_path, rel, "func f() -> void:\n\t%s\n" % line)) == 1


@pytest.mark.parametrize("line", [
    "var n := AudioServer.bus_count",
    "if AudioServer.bus_count == 5: pass",
    "AudioServer.add_bus_effect(1, fx)",
    "AudioServer.remove_bus_effect(1, 0)",
    "AudioServer.set_bus_volume_db(1, 0.0)",
    'AudioServer.get_bus_send(1)   # not set_bus_send',
])
def test_what_is_allowed(tmp_path, line):
    assert tree(tmp_path, "game/x.gd", "func f() -> void:\n\t%s\n" % line) == []


def test_even_the_one_place_may_not_go_without_the_lock(tmp_path):
    assert tree(tmp_path, lint.HOME, "\tAudioServer.bus_count = i + 1\n\tAudioServer.set_bus_name(i, b)\n") == []
    assert len(tree(tmp_path, lint.HOME, "\tAudioServer.add_bus()\n")) == 1


def test_the_game_is_clean():
    assert lint.main([]) == 0


def test_only_the_planted_line_of_the_one_test_is_let_by(tmp_path):
    rel, line = lint.PLANTED
    assert tree(tmp_path, rel, "\t\t%s\n" % line) == []
    assert len(tree(tmp_path / "b", rel, "\t\tAudioServer.set_bus_send(2, &\"Music\")\n")) == 1
    assert len(tree(tmp_path / "c", "game/audio/tests/other.gd", "\t\t%s\n" % line)) == 1
