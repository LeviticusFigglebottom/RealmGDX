"""The sounds of people: the list and the files agree, variants are not copies, and what was struck can be told by the sound."""
import json
import sys
from pathlib import Path

import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import au_kit as k  # noqa: E402
import people_sounds as p  # noqa: E402

CUES = {c["name"]: c for c in p.cues()}
EDGES = [60, 150, 300, 600, 1200, 2400, 4800, 9600]


def feel(x):
    """What the ear has to go by: how the energy lies over seven bands, how long it rings, how it begins."""
    s = np.abs(np.fft.rfft(x, 65536)) ** 2
    f = np.fft.rfftfreq(65536, 1 / k.SR)
    b = np.array([np.sum(s[(f >= a) & (f < c)]) for a, c in zip(EDGES, EDGES[1:])]) + 1e-12
    e = np.cumsum(x ** 2)
    ring = np.searchsorted(e, 0.9 * e[-1]) / k.SR
    return np.concatenate((10 * np.log10(b / b.sum()).clip(-45), [np.log2(ring + 0.005) * 9]))


def confused(kind, things, fault=None):
    """Each variant against the mean of every thing's OTHER variants: how many are nearest to another thing than their own."""
    v = {t: [feel(p.make(CUES[(fault or {}).get(n, n)])) for n in sorted(c for c in CUES if c.startswith(kind % t + "_") and c[len(kind % t) + 1:].isdigit())] for t in things}
    wrong = []
    for t in things:
        for i, x in enumerate(v[t]):
            d = {u: np.linalg.norm(x - np.mean([y for j, y in enumerate(v[u]) if u != t or j != i], axis=0)) for u in things}
            if min(d, key=d.get) != t:
                wrong.append((t, i + 1, min(d, key=d.get)))
    return wrong


def test_manifest_and_list_agree():
    names = [s["name"] for s in json.loads(p.MANIFEST.read_text(encoding="utf-8"))["sounds"]]
    assert names == list(CUES)
    assert not [n for n in names if not (p.OUT / f"{n}.ogg").exists()]
    assert sum((p.OUT / f"{n}.ogg").stat().st_size for n in names) < 12_000_000


@pytest.mark.parametrize("weapon", p.WEAPONS)
def test_a_blow_tells_what_it_struck(weapon):
    wrong = confused(f"pe_hit_{weapon}_%s", p.STRUCK)
    assert len(wrong) <= 3, wrong                        # of thirty


def test_planted_mail_that_sounds_like_flesh_is_caught():
    fault = {f"pe_hit_edge_{m}_{i}": f"pe_hit_edge_flesh_{i}" for i in (1, 2, 3) for m in ("mail", "plate")}
    assert len(confused("pe_hit_edge_%s", p.STRUCK, fault)) > 3


def test_a_step_tells_its_ground():
    wrong = confused("pe_step_%s_common", p.GROUNDS)
    assert len(wrong) <= 8, wrong                        # of sixty-five; turf, leaves and sand lie near each other


@pytest.mark.parametrize("base", ["pe_step_stone_common", "pe_hit_edge_plate", "pe_tool_anvil", "pe_babble"])
def test_variants_are_not_copies(base):
    xs = [p.make(CUES[f"{base}_{i}"]) for i in (1, 2, 3)]

    def like(a, b):
        n = max(a.size, b.size) * 2
        c = np.fft.irfft(np.fft.rfft(a, n) * np.conj(np.fft.rfft(b, n)))
        return float(np.max(np.abs(c)) / np.sqrt(np.sum(a ** 2) * np.sum(b ** 2)))
    assert max(like(xs[0], xs[1]), like(xs[1], xs[2])) < 0.97
    assert like(xs[0], xs[0]) > 0.99                     # planted: a copy is seen


def test_same_name_same_samples():
    c = CUES["pe_door_open_2"]
    assert np.array_equal(p.make(c), p.make(c))


def test_what_breaks_and_what_burns_is_told_by_the_sound():
    assert len(confused("pe_break_%s", p.BREAKS)) <= 2
    assert len(confused("pe_burn_%s", p.BURNS)) <= 2
    fault = {f"pe_break_{m}_{i}": f"pe_break_wood_{i}" for i in (1, 2, 3) for m in ("stone", "glass")}      # planted
    assert len(confused("pe_break_%s", p.BREAKS, fault)) > 2


def test_each_surface_cue_is_its_own():
    xs = {c: feel(p.make(CUES[c])) for c in p.SURFACE}
    near = [(a, b) for a in xs for b in xs if a < b and np.linalg.norm(xs[a] - xs[b]) < 3.0]
    assert not near, near
    assert np.linalg.norm(feel(p.make(CUES["land_mud"])) - xs["land_mud"]) < 3.0        # planted: a cue against itself is near


def draws(x):
    """Suction or splash? In the band a wet hiss lies in (500-2600 Hz): dB by which the 80 ms before the loudest moment outdo the 80 ms after it."""
    y = np.concatenate((np.zeros(4000), p.g.sos_filter(x, 500, 2600, order=2) ** 2, np.zeros(4000)))
    top, w = int(np.argmax(np.convolve(y, np.ones(400), "same"))), int(0.08 * p.SR)
    return 10 * np.log10((y[top - w - 200: top - 200].mean() + 1e-9) / (y[top + 200: top + 200 + w].mean() + 1e-9))


def test_mud_lets_go_of_a_foot_with_a_pull_not_a_splash():
    got = [(round(draws(x), 1), round(draws(x[::-1]), 1)) for x in (p.make(CUES[f"pe_pull_mud_{i}"]) for i in (1, 2, 3, 4))]
    assert min(a for a, _ in got) > 5.0, got                                   # it draws, louder and louder, and lets go
    assert max(b for _, b in got) < 0.0, got                                   # planted: the same backwards is a splash
    steps = [round(draws(p.make(CUES[f"pe_step_mud_common_{i}"])), 1) for i in (1, 2, 3, 4)]
    assert max(steps) < 5.0, steps                                             # ... and so is the step in mud by itself: this is why the pull is there
    print(got, steps)
