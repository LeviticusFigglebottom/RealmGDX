"""--player (world_vitality.py): somebody who does nothing lives in every world of the soak; the default soak is as it was.

The planted faults: a player who never comes, one who leaves, and one whose coming changes nothing.
"""
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import world_vitality as wv  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
CLI = os.environ.get("CHRONICLE_CLI", os.path.join(ROOT, "chronicle/build/linux/chronicle_cli"))
LIVING = ["politics.model=living", "economy.model=living"]


class Ran:
    """subprocess.run in place of the CLI: keeps the command, answers with a summary."""
    def __init__(self, slot: str = ""):
        self.cmds, self.slot = [], slot

    def __call__(self, cmd, **_kw):
        self.cmds.append(cmd)
        self.returncode, self.stdout = 0, self.slot + "\n--- summary at year 9 ---\n"
        return self


def script_of(cmd):
    with open(cmd[cmd.index("--players") + 1], encoding="utf-8") as fh:
        return fh.read()


def test_without_the_option_every_command_is_as_it_was(monkeypatch):
    ran = Ran()
    monkeypatch.setattr(wv.subprocess, "run", ran)
    head = ["cli", "--preset", os.path.join("r", "data/config/presets", "dark_age.json"), "--seed", "3", "--years", "9",
            "--quiet", "--summary", "--prices", "all", "--threads", "2"]
    for probe in [None] + list(wv.PROBES):
        wv.run_cli("cli", "r", "dark_age", 3, 9, probe)
        assert ran.cmds[-1] == head + (wv.PROBES[probe] if probe else ["--realms-every"])


def test_with_it_he_is_in_every_run_and_every_small_cause_is_still_there(monkeypatch):
    ran = Ran("  slot 1 person 0x1 active loc #1")
    monkeypatch.setattr(wv.subprocess, "run", ran)
    for probe in [None] + list(wv.PROBES):
        wv.run_cli("cli", "r", "dark_age", 3, 9, probe, player=True)
        cmd = ran.cmds[-1]
        assert cmd.count("--players") == 1 and script_of(cmd).startswith("y0 1 join s1\n")
        own = wv.PROBES.get(probe, [])
        if own[:1] == ["--players"]:
            assert script_of(cmd) == wv.STANDING_SCRIPT + script_of(own)
        else:
            assert script_of(cmd) == wv.STANDING_SCRIPT and all(x in cmd for x in own)


@pytest.mark.parametrize("slot", ["", "  slot 1 person 0x1 left loc #1", "  slot 0 person 0x1 active loc #1"])
def test_a_player_who_is_not_there_at_the_end_is_caught(monkeypatch, slot):
    monkeypatch.setattr(wv.subprocess, "run", Ran(slot))
    with pytest.raises(RuntimeError, match="nobody was in the world"):
        wv.run_cli("cli", "r", "dark_age", 3, 9, None, player=True)


def test_an_option_that_changes_nothing_is_caught():
    r = {"turns": {"famines": 4}, "lost": 2, "peopled": 20, "pop": 900}
    with pytest.raises(RuntimeError, match="changed nothing"):
        wv.toll({"dark_age": [(r, dict(r))]}, ["dark_age"], 300)
    assert "| `dark_age` | 4 / 4 | 2 / 90 | 20 / 20 | 900 / 900 |" in wv.toll({"dark_age": [(r, dict(r, lost=90))]}, ["dark_age"], 300)


@pytest.mark.skipif(not os.path.exists(CLI), reason="needs the built chronicle_cli")
def test_in_the_real_chronicle_he_costs_the_roads_their_carts(monkeypatch):
    monkeypatch.setattr(wv, "SETS", LIVING)
    without, with_him = (wv.run_cli(CLI, ROOT, "dark_age", 1, 20, None, player=p) for p in (False, True))
    assert with_him["lost"] > without["lost"]
    monkeypatch.setattr(wv, "with_player", lambda probe: [])          # planted: the option does nothing
    with pytest.raises(RuntimeError):
        wv.run_cli(CLI, ROOT, "dark_age", 1, 20, None, player=True)
