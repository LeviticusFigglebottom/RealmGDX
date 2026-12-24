"""Planted faults: each loot_lint rule L01-L09 catches a fault planted in a copy of the shipped loot data."""
import copy
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import loot_lint as L  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
BASE = L.load_docs(ROOT)


def rules_of(docs):
    return {r for r, _m in L.lint(docs)}


def test_shipped_clean():
    assert L.lint(copy.deepcopy(BASE)) == []


def _no_unique(d):
    for u in d["cat"]["uniques"].values():
        if "vault_library" in u.get("kinds", []):
            u["kinds"] = [k for k in u["kinds"] if k != "vault_library"]


def _shower(d):
    d["cat"]["goods"]["bandits"]["goods"][0]["count"] = [1, 60]


FAULTS = {
    "L01 missing cap": ("L01", lambda d: d["rules"]["caps"].pop("room_things")),
    "L01 site cap over the ceiling": ("L01", lambda d: d["rules"]["caps"]["site_cp"].__setitem__(5, 9999)),
    "L02 a room with four draws": ("L02", lambda d: d["rules"]["rooms"]["hoard"].__setitem__("draws", 4)),
    "L02 a room with three goods stacks": ("L02", lambda d: d["rules"]["rooms"]["cache"].__setitem__("goods", 3)),
    "L03 a junk shower (60 of a good)": ("L03", _shower),
    "L03 a good nobody trades": ("L03", lambda d: d["cat"]["goods"]["beasts"]["goods"][0].__setitem__("id", "victim_belongings")),
    "L03 a dweller's coin past the room cap": ("L03", lambda d: d["cat"]["goods"]["bandits"].__setitem__("cp", 5.0)),
    "L04 a boss hoard past boss_cp_max": ("L04", lambda d: d["cat"]["boss_hoards"]["cave"].__setitem__("cp", [300, 900])),
    "L04 a dragon past the ceiling": ("L04", lambda d: d["cat"]["boss_hoards"]["dragon_roost"].__setitem__("cp", [2000, 99999])),
    "L04 a boss hoard of six things": ("L04", lambda d: d["cat"]["boss_hoards"]["lair"].__setitem__("things", 6)),
    "L05 a kind with no boss hoard": ("L05", lambda d: d["cat"]["boss_hoards"].pop("oubliette")),
    "L05 a kind with no unique": ("L05", _no_unique),
    "L05 a faction with no dwellers": ("L05", lambda d: d["cat"]["dwellers"]["by_faction"].pop("vermin")),
    "L06 a value outside its band": ("L06", lambda d: d["cat"]["uniques"]["u_gutterking"].__setitem__("value", 90.0)),
    "L06 a unique with no maker": ("L06", lambda d: d["cat"]["uniques"]["u_coalbiter"].__setitem__("maker", "")),
    "L06 a true line that does not say who did it": ("L06", lambda d: d["cat"]["history"]["h_slain"].__setitem__("line", "It killed {victim}.")),
    "L06 no line for a world without a killing": ("L06", lambda d: d["cat"]["history"].pop("h_plain")),
    "L06 an unknown tool": ("L06", lambda d: d["cat"]["tools"]["t_lantern"].__setitem__("tool", "x_ray")),
    "L07 an unknown base": ("L07", lambda d: d["cat"]["uniques"]["u_sorrowmere"].__setitem__("base", "wpn.blade.laser")),
    "L07 a set of one base twice": ("L07", lambda d: d["cat"]["sets"]["delver"]["pieces"][2].__setitem__("base", "arm.coif")),
    "L08 an owner nobody knows": ("L08", lambda d: d["cat"]["keepsakes"]["k_marsh_ring"].__setitem__("owners", ["nobody_at_all"])),
    "L08 no sold line": ("L08", lambda d: d["cat"]["keepsakes"]["k_reed_badge"].__setitem__("sold_line", "")),
    "L09 a book teaching a beast that is not": ("L09", lambda d: d["cat"]["lore"]["l_mound_kings"].__setitem__("book_teaches", "no_such_beast")),
}


@pytest.mark.parametrize("name", sorted(FAULTS))
def test_planted_fault(name):
    rule, plant = FAULTS[name]
    d = copy.deepcopy(BASE)
    plant(d)
    assert rule in rules_of(d), name
