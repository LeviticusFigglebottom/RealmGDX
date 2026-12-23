"""The ceiling bands of world_vitality.py (docs/VISION.md 4.2 "Markets move"): what holds, what misses, planted faults."""
import importlib.util
import os

_P = os.path.join(os.path.dirname(__file__), "..", "world_vitality.py")
_spec = importlib.util.spec_from_file_location("world_vitality", _P)
wv = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(wv)


def held(year, share, goods=None):
    return dict(wv.ceiling_checks(year, share, goods or {"iron": share}))


def test_opening_years_are_held_to_two_in_five():
    assert held(2, 0.39) == {"opening_ceiling": True}
    assert held(6, 0.56) == {"opening_ceiling": False}      # what every preset opened with before 2026-12-23
    assert held(10, 0.41) == {"opening_ceiling": False}


def test_centuries_are_held_to_a_quarter_and_to_every_good():
    assert held(100, 0.2, {"iron": 0.2, "grain": 0.1}) == {"market_ceiling": True, "good_at_ceiling": True}
    assert held(200, 0.2, {"iron": 0.6, "grain": 0.0}) == {"market_ceiling": True, "good_at_ceiling": False}   # iron pinned alone
    assert held(300, 0.3, {"iron": 0.3})["market_ceiling"] is False
    assert held(50, 0.9) == {}


def test_the_floor_bands_are_as_they_were():
    assert wv.BANDS["max_glut_share"] == 0.5 and wv.BANDS["max_tool_floor_share"] == 0.5 and wv.BANDS["seed_tolerance"] == 1
