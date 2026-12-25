"""The plan's audit catches each planted fault and lets a clean file by."""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import au_kit as k  # noqa: E402
import level_audit as la  # noqa: E402

PLAN = {"music": [-23, -19, -1.5], "amb": [-36, -22, -3], "loop": [-34, -18, -2], "sfx": [-42, -9, -0.5]}


def bed(s=8.0):
    n = k.g.colored_noise(int(k.SR * (s + 2)), "pink", k.rng("audit"))
    return k.level(k.loop(lambda m: n[:m], s), -28.0)


def test_clean_bed_passes_and_faults_are_caught():
    x = bed()
    assert la.faults(x, "amb", PLAN)[1] == []
    assert "loudness" in la.faults(x * 4.0, "amb", PLAN)[1][0]
    assert any("joint" in b for b in la.faults(x * np.linspace(0.2, 1.6, x.shape[0])[:, None], "amb", PLAN)[1])


def test_click_and_peak():
    n = k.SR // 2
    x = k.stereo(np.sin(2 * np.pi * 300 * np.arange(n) / k.SR) * 0.3)
    ring = x * np.exp(-np.arange(n) / 2500.0)[:, None] * np.minimum(1, np.arange(n) / 200)[:, None]
    assert la.faults(ring, "sfx", PLAN)[1] == []
    assert any("click" in b for b in la.faults(x[: n - 37], "sfx", PLAN)[1])
    assert any("peak" in b for b in la.faults(ring / np.max(np.abs(ring)) * 0.999, "sfx", PLAN)[1])
