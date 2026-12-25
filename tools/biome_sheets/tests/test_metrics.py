from conftest import FIX_BIOMES, FIX_REF

from bsheets import metrics
from bsheets.metrics import Pair, all_pairs, classify, jaccard, palette_distance
from bsheets.model import load_biomes


def _biomes():
    bs, _ = load_biomes(FIX_BIOMES, FIX_REF)
    return {b.id: b for b in bs}


def test_jaccard():
    assert jaccard({"a", "b"}, {"b", "c"}) == 1 / 3
    assert jaccard(set(), set()) == 0.0


def test_palette_distance_zero_for_self_and_absence_penalty():
    b = _biomes()
    d, per = palette_distance(b["meadow"], b["meadow"])
    assert d == 0.0
    d, per = palette_distance(b["meadow"], b["cinder"])
    assert per["canopy"] == metrics.ABSENCE_DE          # cinder has no flora
    assert d > 20


def test_lookalike_flagged_and_unlike_not():
    pairs = {(p.a, p.b): p for p in all_pairs(list(_biomes().values()))}
    twin = pairs[("meadow", "meadow_copy")]
    assert twin.palette_de < metrics.PALETTE_TWIN_DE
    assert "look-alike" in twin.flags and "palette-twin" in twin.flags and "feature-twin" in twin.flags
    assert pairs[("cinder", "meadow")].flags == []
    assert twin.shared_features == ["bld:mill", "flora:field_oak", "flora:hedge", "poi:shrine", "poi:well"]


def test_classify_thresholds():
    p = Pair("a", "b", metrics.LOOKALIKE_DE - 0.1, {}, metrics.LOOKALIKE_J, [])
    assert classify(p) == ["look-alike"]
    p = Pair("a", "b", metrics.LOOKALIKE_DE, {}, 0.99, [])
    assert classify(p) == ["feature-twin"]


def test_housekeeping_unused_and_duplicates():
    from bsheets.housekeeping import ramp_duplicates, unused_local
    bs = list(_biomes().values())
    assert unused_local(bs) == {}
    dups = ramp_duplicates(bs)
    # meadow and meadow_copy declare near-identical top ramps under different names.
    assert [(d["a"], d["b"]) for d in dups] == [("meadow.turf_meadow", "meadow_copy.turf_meadow_copy")]
    assert dups[0]["identical"] is False and dups[0]["de"] < 1.0
