"""The sounds of a lord's hall, measured in the shipped files: the sign and the fall lie apart, a refused blow is none of the others."""
from __future__ import annotations

import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import au_kit as k  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
SFX = ROOT / "game/audio/sfx"


def low(name: str) -> float:
    b = k.bands(k.read(SFX / f"{name}.ogg"))
    return max(b["<120"], b["120-400"])


def dies_s(x) -> float:
    """Until 95 of 100 parts of its energy have gone by."""
    import numpy as np
    e = np.cumsum(np.mean(k.stereo(x) ** 2, axis=1))
    return float(np.searchsorted(e, 0.95 * e[-1])) / k.SR


def apart(sign: float, fall: float) -> bool:
    return sign < -20.0 and fall > -6.0


def test_the_sign_is_told_from_the_fall():
    for fall in ("gallery_fall", "pillar_goes"):
        assert apart(low("roof_grit"), low(fall)), (fall, low("roof_grit"), low(fall))
    assert not apart(low("gallery_groan"), low("gallery_fall"))              # planted: the groan of before is no sign of its own


def test_the_fall_is_louder_than_the_sign():
    deeds = json.loads((ROOT / "data/audio/deeds.json").read_text("utf-8"))
    loud = {w: k.lufs(k.read(SFX / f"{deeds[w][0]}.ogg")) + deeds[w][1] for w in ("roof.grit", "roof.falls")}
    assert loud["roof.falls"] > loud["roof.grit"] + 6.0, loud


@pytest.mark.parametrize("take", (1, 2, 3))
def test_a_refused_blow_does_not_ring_and_has_no_weight(take):
    x = k.read(SFX / f"blow_dead_{take}.ogg")
    assert dies_s(x) < 0.12
    assert k.bands(x)["<120"] < -20.0


def test_planted_a_shield_and_a_wound_would_not_pass():
    ring = k.read(next(SFX.glob("clang_metal.*")))
    assert dies_s(ring) >= 0.12
