import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import land_lint as L  # noqa: E402


def kinds(text):
    return [k for _, k in L.scan_gd(text)]


def test_the_repo_holds():
    assert L.main([]) == 0


def test_planted_a_province_read_by_itself():
    src = 'var p: Dictionary = ch.get_provinces()[0]\nvar b := String(p.get("biome", ""))\n'
    assert kinds(src) == ["chronicle"]
    assert kinds('const LandOf := preload("x")\n' + src) == []


def test_planted_a_climate_turned_into_a_land():
    assert kinds('var b: String = CLIMATE_WEATHER["cold"]') == ["climate"]
    assert kinds('var c := String(rules.get("world.climate", ""))') == ["climate"]


def test_planted_everywhere_is_the_meadow():
    assert kinds('var b := "temperate_meadow"') == ["meadow"]
    assert kinds('var b := "temperate_meadow"    # land: ok, the granary\'s own timber') == []
    assert kinds('var b := "temperate_meadow"    # land: ok') == ["meadow"]
    assert kinds('## "temperate_meadow" in a comment') == []


def test_planted_one_land_for_every_journey():
    assert L.scan_json('{"rent_days": 90, "biome": "temperate_meadow"}') == [(1, "fixed")]


def test_more_is_told_from_fewer():
    assert L.grown({"a.gd": {"meadow": 2}}, {"a.gd": {"meadow": 1}}) == ["a.gd: meadow 2, was 1"]
    assert L.grown({"a.gd": {"meadow": 1}}, {"a.gd": {"meadow": 2}}) == []
    assert L.grown({"new.gd": {"climate": 1}}, {}) == ["new.gd: climate 1, was 0"]
