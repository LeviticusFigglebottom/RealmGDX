import math

import pytest

from bsheets.colour import delta_e2000, delta_e76, hex_to_lab, lab_to_lch, set_distance

# Sharma, Wu & Dalal (2005), Table 1: CIEDE2000 test data (pairs 1-3, 7, 8, 17-20, 25, 31, 34).
SHARMA = [
    ((50.0000, 2.6772, -79.7751), (50.0000, 0.0000, -82.7485), 2.0425),
    ((50.0000, 3.1571, -77.2803), (50.0000, 0.0000, -82.7485), 2.8615),
    ((50.0000, 2.8361, -74.0200), (50.0000, 0.0000, -82.7485), 3.4412),
    ((50.0000, 0.0000, 0.0000), (50.0000, -1.0000, 2.0000), 2.3669),
    ((50.0000, -1.0000, 2.0000), (50.0000, 0.0000, 0.0000), 2.3669),
    ((50.0000, 2.5000, 0.0000), (73.0000, 25.0000, -18.0000), 27.1492),
    ((50.0000, 2.5000, 0.0000), (61.0000, -5.0000, 29.0000), 22.8977),
    ((50.0000, 2.5000, 0.0000), (56.0000, -27.0000, -3.0000), 31.9030),
    ((50.0000, 2.5000, 0.0000), (58.0000, 24.0000, 15.0000), 19.4535),
    ((60.2574, -34.0099, 36.2677), (60.4626, -34.1751, 39.4387), 1.2644),
    ((22.7233, 20.0904, -46.6940), (23.0331, 14.9730, -42.5619), 2.0373),
    ((2.0776, 0.0795, -1.1350), (0.9033, -0.0636, -0.5514), 0.9082),
]


@pytest.mark.parametrize("a,b,expected", SHARMA)
def test_ciede2000_matches_sharma(a, b, expected):
    assert delta_e2000(a, b) == pytest.approx(expected, abs=1e-4)
    assert delta_e2000(b, a) == pytest.approx(expected, abs=1e-4)


def test_srgb_to_lab_known_values():
    for h, lab in [("#ffffff", (100.0, 0.0, 0.0)), ("#000000", (0.0, 0.0, 0.0)),
                   ("#ff0000", (53.2408, 80.0925, 67.2032)), ("#00ff00", (87.7347, -86.1827, 83.1793)),
                   ("#0000ff", (32.2970, 79.1875, -107.8602))]:
        got = hex_to_lab(h)
        for g, e in zip(got, lab):
            assert g == pytest.approx(e, abs=0.01), (h, got)


def test_cie76_and_lch():
    assert delta_e76((50, 0, 0), (53, 4, 0)) == pytest.approx(5.0)
    L, C, h = lab_to_lch((50, 0, 10))
    assert (L, C, h) == pytest.approx((50, 10, 90))


def test_set_distance_symmetric_and_zero_on_identity():
    a = [hex_to_lab(h) for h in ("#5c7c2c", "#66882f")]
    b = [hex_to_lab(h) for h in ("#0e0c12", "#ff5a14", "#66882f")]
    assert set_distance(a, a) == 0.0
    assert set_distance(a, b) == pytest.approx(set_distance(b, a))
    assert set_distance(a, b) > 0
    assert not math.isnan(set_distance(a, b))
