"""The per-realm rise measure of the Rise and fall table (world_vitality.realm_rises, run F of docs/WORLD_VITALITY.md).

Each case is a planted history over decades ({year: {realm: settlements}}); the measure must count a real rise,
and must not count a one-decade flash, a realm that was never small, or a realm that never held a town.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import world_vitality as wv  # noqa: E402


def hist(*rows):
    """rows: one dict per decade from year 10."""
    return {str(10 * (i + 1)): r for i, r in enumerate(rows)}


def test_a_small_realm_that_rises_and_holds_counts():
    h = hist({"A": 2, "B": 8, "C": 10}, {"A": 5, "B": 7, "C": 8}, {"A": 9, "B": 6, "C": 5}, {"A": 10, "B": 5, "C": 5})
    rose, top, names = wv.realm_rises(h)
    assert rose and top and names == ["A"]


def test_a_one_decade_flash_does_not_count():
    h = hist({"A": 2, "B": 8, "C": 10}, {"A": 10, "B": 5, "C": 5}, {"A": 2, "B": 8, "C": 10}, {"A": 2, "B": 9, "C": 9})
    assert wv.realm_rises(h, hold=2)[0] is False
    assert wv.realm_rises(h, hold=1)[0] is True      # the looser reading sees it


def test_a_realm_that_was_never_small_does_not_count():
    h = hist({"A": 6, "B": 7, "C": 7}, {"A": 10, "B": 5, "C": 5}, {"A": 11, "B": 5, "C": 4})
    assert wv.realm_rises(h)[0] is False


def test_a_realm_founded_later_counts_from_its_first_town():
    h = hist({"B": 10, "C": 10}, {"A": 1, "B": 10, "C": 9}, {"A": 9, "B": 6, "C": 5}, {"A": 9, "B": 6, "C": 5})
    assert wv.realm_rises(h)[0] is True
    h0 = hist({"B": 10, "C": 10}, {"B": 10, "C": 10})
    assert wv.realm_rises(h0)[0] is False


def test_enough_realms_rule_matches_the_doc():
    assert wv.RISE_FROM == 0.25 and wv.RISE_TO == 0.4 and wv.RISE_HOLD == 2 and wv.RISE_MIN_REALMS == 4
