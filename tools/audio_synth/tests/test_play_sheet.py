"""The table and the cuts of a recorded session: a break in the wave is found, a blow is not taken for one."""
import json
import sys
from pathlib import Path

import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import au_kit as k  # noqa: E402
import play_sheet as p  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]


def tone(seconds: float) -> np.ndarray:
    t = np.arange(int(seconds * k.SR)) / k.SR
    return k.stereo(0.2 * np.sin(2 * np.pi * 220 * t))


def test_planted_a_cut_in_the_wave_is_a_click():
    x = tone(1.0)
    assert p.clicks(x) == []
    x[20050:] = 0.0
    assert [round(c, 1) for c in p.clicks(x)] == [0.5]
    rain = 0.05 * k.read(ROOT / "game/audio/amb/pl_rain_heavy.ogg")[: k.SR]
    rain[20000:] += 0.1                                       # a player stopped in the middle of its wave, in rain
    assert [round(c, 2) for c in p.clicks(rain)] == [0.45]


@pytest.mark.parametrize("name", ["pe_step_stone_light_1", "gallery_fall", "gallery_groan", "pl_rockfall_3", "pl_rain_heavy"])
def test_a_sound_of_ours_is_none(name):
    f = next((ROOT / "game/audio").rglob(name + ".ogg"))
    x = np.zeros((k.SR // 2, 2))
    y = k.read(f)
    assert p.clicks(np.vstack((x, y[: 4 * k.SR])) if "rain" not in name else y) == []


def test_quiet_is_counted():
    assert p.quiet_s(np.vstack((tone(1.0), np.zeros((2 * k.SR, 2)), tone(1.0)))) == pytest.approx(2.0, abs=0.11)


def test_a_sheet_is_cut_from_the_right_scene(tmp_path):
    import scipy.io.wavfile as w
    x = np.vstack((np.zeros((k.SR, 2)), tone(2.0)))
    w.write(tmp_path / "heard_t.wav", k.SR, (x * 32767).astype(np.int16))
    (tmp_path / "heard_t_scenes.json").write_text(json.dumps([{"scene": "t", "place": "still", "at_s": 0.0}, {"scene": "t", "place": "loud", "at_s": 1.0}]))
    assert k.db(np.abs(p.cut(tmp_path, ["t", "still", 0.1, 0.5, ""])["x"]).max()) < -60
    assert k.db(np.abs(p.cut(tmp_path, ["t", "loud", 0.1, 0.8, ""])["x"]).max()) > -20
    with pytest.raises(SystemExit):
        p.cut(tmp_path, ["t", "nowhere", 0, 1, ""])
