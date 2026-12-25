"""The kit's numbers are what they say, and each check catches a planted fault."""
import math
import sys
from pathlib import Path

import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import au_kit as k  # noqa: E402


def tone(hz, s, a):
    return a * np.sin(2 * math.pi * hz * np.arange(int(s * k.SR)) / k.SR)


def test_loudness_of_the_reference_tone():
    x = np.column_stack([tone(997.0, 5, 10 ** (-23 / 20))] * 2)       # EBU Tech 3341 case 1: -23 dBFS in both channels
    assert abs(k.lufs(x) + 23.0) < 0.15


def test_true_peak_sees_between_the_samples():
    x = np.sin(2 * math.pi * 0.25 * np.arange(k.SR) + math.pi / 4)
    assert float(np.max(np.abs(x))) < 0.72 and k.peak_db(np.column_stack((x, x))) > -0.3


def test_loop_has_no_seam_and_a_cut_one_is_caught():
    noise = k.g.colored_noise(k.SR * 12, "pink", k.rng("t"))
    assert k.loop_ok(k.loop(lambda n: noise[:n] * 0.1, 8.0))
    ramp = noise[: k.SR * 8] * np.linspace(0.02, 0.2, k.SR * 8)        # planted: louder at the end than at the start
    assert not k.loop_ok(ramp)
    step = tone(50, 8.0033, 0.3) * 1.0                                  # planted: cut in the middle of a wave
    assert k.seam(step)["step"] > 6.0


def test_a_pattern_in_a_loop_is_found():
    r = k.rng("p")
    smooth = r.standard_normal(k.SR * 20) * 0.1
    beat = smooth * (0.2 + (np.arange(smooth.size) % (2 * k.SR) < 4000))
    assert k.repeat_strength(smooth) < 0.3 < 0.8 < k.repeat_strength(beat)


def test_level_and_no_clipping(tmp_path):
    x = k.level(k.g.colored_noise(k.SR * 4, "pink", k.rng("l")), -20.0, -3.0)
    assert abs(k.lufs(x) + 20.0) < 0.6 and k.peak_db(x) < -2.3
    with pytest.raises(ValueError):
        k.write(x * 20, tmp_path / "loud.ogg")


def test_the_file_is_as_long_as_the_loop(tmp_path):
    x = k.level(k.g.colored_noise(k.SR * 3, "pink", k.rng("f")), -24.0)
    k.write(x, tmp_path / "a.ogg")
    k.write(x, tmp_path / "b.ogg")
    assert k.read(tmp_path / "a.ogg").shape[0] == x.shape[0]
    assert (tmp_path / "a.ogg").read_bytes() == (tmp_path / "b.ogg").read_bytes()
