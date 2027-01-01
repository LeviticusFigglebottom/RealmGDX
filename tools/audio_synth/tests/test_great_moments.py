"""The great moments of a dungeon (data/dungeons/db/moments.json), measured in the shipped files at the level the game plays them: a sign is
softer than what it warns of, lasts as long as the game leaves for it, and is told from it by its pitch."""
from __future__ import annotations

import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import au_kit as k  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
SFX = ROOT / "game/audio/sfx"
DEEDS = json.loads((ROOT / "data/audio/deeds.json").read_text("utf-8"))
SOFTER_DB = 4.0
SIGNS = [("graves.roll", "graves.rattle"), ("gallery.grit", "gallery.fall"), ("gallery.groan", "gallery.fall"), ("gate.rope", "gate.drops"), ("captive.chain", "captive.broken"), ("captive.far", "captive.broken")]


def takes(when: str) -> list:
    cue = DEEDS[f"moment.{when}"][0]
    files = [SFX / f"{cue}.ogg"] if (SFX / f"{cue}.ogg").exists() else sorted(SFX.glob(f"{cue}_[0-9].ogg"))
    assert files, cue
    return [k.read(f) for f in files]


def loud(when: str) -> tuple[float, float]:
    v = [k.lufs(x) + DEEDS[f"moment.{when}"][1] for x in takes(when)]
    return min(v), max(v)


def softer(sign: str, event: str, plus: float = 0.0) -> bool:
    return loud(sign)[1] + plus <= loud(event)[0] - SOFTER_DB


@pytest.mark.parametrize("sign,event", SIGNS)
def test_a_sign_is_softer_than_what_it_warns_of(sign, event):
    assert softer(sign, event), (loud(sign), loud(event))


def test_planted_a_sign_as_loud_as_its_event_is_found():
    assert not softer("gallery.grit", "gallery.fall", 20.0)
    assert not softer("gallery.fall", "gallery.grit")


def test_a_sign_is_told_from_its_event_by_ear_alone():
    for sign, event in (("gallery.grit", "gallery.fall"), ("gate.rope", "gate.drops")):
        assert k.bands(takes(sign)[0])["centre_hz"] > 2.0 * k.bands(takes(event)[0])["centre_hz"], (sign, event)
    assert k.bands(takes("gallery.grit")[0])["<120"] < -35.0


def test_each_lasts_as_long_as_the_game_leaves_for_it():
    rules = ROOT / "data/dungeons/db/moments.json"
    warn, high, up, down = 3.0, 2.0, 0.16, 0.3
    if rules.exists():
        r = json.loads(rules.read_text("utf-8"))
        warn, high, up, down = r["gallery"]["warn_s"], r["water"]["high_m"], r["water"]["rise_mps"], r["water"]["falls_mps"]
    s = lambda w: takes(w)[0].shape[0] / k.SR  # noqa: E731
    assert abs(s("gallery.groan") - warn) < 0.1 and abs(s("gallery.grit") - warn) < 0.1
    assert 0.0 <= s("water.pours") - high / up < 2.0 and 0.0 <= s("water.drains") - high / down < 2.0


def test_the_water_begins_with_its_sign():
    x = takes("water.pours")[0]
    assert k.lufs(x[: k.SR]) < k.lufs(x[4 * k.SR: 10 * k.SR]) - 2.0


def test_behind_a_wall_a_voice_has_no_edge():
    far, near = (max(k.bands(x)["1k5-4k"] for x in takes(f"captive.{w}")) for w in ("far", "near"))
    assert far < near - 6.0 and far < -18.0, (far, near)
    assert loud("captive.far")[1] < loud("captive.near")[0]


def test_the_gate_goes_up_without_a_joint():
    assert k.loop_ok(takes("gate.rises")[0])
