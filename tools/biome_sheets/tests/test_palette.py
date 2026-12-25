import os

from conftest import FIX_BIOMES, FIX_REF

from bsheets.model import load_biomes
from bsheets.palette import Resolver, load_reference, load_shared


def test_reference_parsed_per_kit():
    kits = load_reference(FIX_REF)
    assert set(kits["common"]) == {"dirt", "stone"}
    assert kits["overworld"]["bush"].sway == 0.4
    assert kits["matter"]["hmoss"].sway == 0.95            # HANG_SWAY constant resolved
    assert kits["dungeon"]["ember"].glow is True             # `dungeon or matter` block lands in both kits
    assert kits["matter"]["ember"].glow is True
    assert kits["overworld"]["grass"].surface == "GRASS"
    assert kits["matter"]["sand"].hex[0] == "#a08a5a"


def test_resolution_order_local_shared_reference():
    res = Resolver(load_reference(FIX_REF), load_shared(os.path.join(FIX_BIOMES, "_shared_palette.json")))
    biome = {"palette": {"groups": {"stone": {"hex": ["#010101", "#020202", "#030303"], "sway": 0, "glow": False,
                                              "surface": "STONE"}}, "inherit": []}}
    assert res.resolve(biome, "stone").source == "local"     # a local group overrides the reference
    assert res.resolve(biome, "shingle").source == "shared"
    assert res.resolve(biome, "sand").source == "ref:overworld"   # overworld beats the matter kit's sand
    assert res.resolve(biome, "sand").hex[0] == "#c2a86c"
    assert res.resolve(biome, "hmoss").source == "ref:matter"
    assert res.resolve(biome, "nope").source == "missing"


def test_biome_inherits_and_uses_are_resolved():
    biomes, _ = load_biomes(FIX_BIOMES, FIX_REF)
    assert [b.id for b in biomes] == ["cinder", "meadow", "meadow_copy"]   # `_` files are not biomes
    cinder = {b.id: b for b in biomes}["cinder"]
    assert cinder.groups["ember"].glow and cinder.groups["ember"].source == "ref:matter"
    assert cinder.groups["shingle"].source == "shared"      # pulled in by the settlement roof
    assert cinder.overlay is True
    assert not cinder.missing
    meadow = {b.id: b for b in biomes}["meadow"]
    assert meadow.flora_groups["field_oak"] == ["bark", "oakleaf"]
    assert set(meadow.missing) == {"bark", "oakleaf"}       # the fixture reference has no oak groups
