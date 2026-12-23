import copy
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import profiles as P  # noqa: E402


def _doc():
    return P.load_json(P.PROFILES)


def _check(doc):
    return P.check(doc, P.load_weapons_json(), P.load_fallback_weapons(), P.load_json(P.FEEDBACK))


def _codes(rep, level="error"):
    return [c for l, c, _ in rep.items if l == level]


def test_repo_file_has_no_errors():
    rep = _check(_doc())
    assert rep.count("error") == 0, list(rep.lines())


def test_roundi_is_half_away_from_zero():
    assert P.roundi(2.5) == 3
    assert P.roundi(-2.5) == -3
    assert P.roundi(14.56) == 15
    assert P.roundi(0.49) == 0


def test_spec_summary_line_holds():
    doc = _doc()
    for fam, (tot, stam, parry_ms, if_ms) in P.SPEC_SUMMARY_TP.items():
        p = doc["families"][fam]["tp"]
        assert p["light"]["w"] + p["light"]["a"] + p["light"]["r"] == tot
        assert p["stamina"]["light"] == stam
        assert P.ms(p["parry_f"], 60) == parry_ms
        assert P.ms(p["dodge"]["iframes_f"], 60) == if_ms


def test_summary_mismatch_is_an_error():
    doc = _doc()
    doc["families"]["dagger"]["tp"]["light"]["w"] = 10
    assert "P04" in _codes(_check(doc))


def test_fp_longer_than_tp_is_an_error():
    doc = _doc()
    doc["families"]["polearm"]["fp"]["heavy"]["r"] = 40
    assert "P05" in _codes(_check(doc))


def test_fp_hyper_armour_is_an_error():
    doc = _doc()
    doc["families"]["two_hand_heavy"]["fp"]["hyper_armour"] = {"active": ["heavy"]}
    assert "P05" in _codes(_check(doc))


def test_a_view_protects_no_better_than_the_other():
    old = {"parry_f": 7, "block": {"chip": 0.08, "stamina": 10}}
    for k, v in old.items():
        doc = _doc()
        doc["families"]["one_hand_shield"]["fp"][k] = v
        assert "P05" in _codes(_check(doc)), k
    doc = _doc()
    doc["families"]["one_hand_shield"]["fp"]["dodge"]["iframes_f"] = 6
    assert "P05" in _codes(_check(doc))
    doc = _doc()
    doc["shared"]["fp"]["dodge_stamina"] = 12
    assert "P06" in _codes(_check(doc))
    doc = _doc()
    doc["profiles"]["fp"]["block_arc_deg"] = 140
    assert "P06" in _codes(_check(doc))
    for by in P.resolve_all(_doc())["archetypes"].values():
        assert by["fp"]["parry_ms"] == by["tp"]["parry_ms"] and by["fp"]["block"] == by["tp"]["block"]
        assert by["fp"]["dodge"]["iframes_ms"] == by["tp"]["dodge"]["iframes_ms"]


def test_chain_outside_recovery_is_an_error():
    doc = _doc()
    doc["families"]["one_hand_shield"]["tp"]["chain_from_f"] = 25
    assert "P03" in _codes(_check(doc))


def test_members_must_match_archetypes():
    doc = _doc()
    doc["families"]["dagger"]["members"] = ["rondel_dagger", "stiletto"]
    assert "P02" in _codes(_check(doc))


def test_reach_follows_the_measured_tip():
    doc = _doc()
    for a in doc["archetypes"]:
        if a["key"] == "ash_spear":
            a["reach_m"] = 3.15
    assert "P07" in _codes(_check(doc))


def test_thrust_reach_is_compared_with_the_thrusts_and_not_the_cuts():
    doc = _doc()
    sword = next(a for a in doc["archetypes"] if a["key"] == "arming_sword")
    assert sword["thrust_reach_m"] > sword["reach_m"] + 0.1
    sword["thrust_reach_m"] = sword["reach_m"]
    assert "P07" in _codes(_check(doc))
    del sword["thrust_reach_m"]
    assert "P07" in _codes(_check(doc))


def test_unknown_weapon_is_an_error():
    doc = _doc()
    doc["archetypes"][0]["weapon_id"] = "wpn.blade.nonesuch"
    assert "P07" in _codes(_check(doc))


def test_warhammer_mismatch_is_reported_as_warning():
    # Settled by the camera and combat track: weapons.json now says two-handed, so the repo file is clean...
    rep = _check(_doc())
    assert not any("lucerne_warhammer" in t for l, c, t in rep.items if l == "warning" and c == "P07")
    # ...and a weapons table that disagrees is still reported.
    weapons = copy.deepcopy(P.load_weapons_json())
    wid = next(a["weapon_id"] for a in _doc()["archetypes"] if a["key"] == "lucerne_warhammer")
    weapons[wid]["hands"] = 1
    rep = P.check(_doc(), weapons, P.load_fallback_weapons(), P.load_json(P.FEEDBACK))
    texts = [t for l, c, t in rep.items if l == "warning" and c == "P07"]
    assert any("lucerne_warhammer" in t for t in texts)


def test_resolve_applies_multipliers():
    res = P.resolve_all(_doc())["archetypes"]
    falchion = res["falchion"]["tp"]
    # 16/6/20 * 0.91 -> 15/5/18; poise 14 * 0.90 -> 13; parry 10 * 0.90 -> 9
    assert (falchion["light"]["w"], falchion["light"]["a"], falchion["light"]["r"]) == (15, 5, 20)
    assert falchion["poise"]["light"] == 13
    assert falchion["parry_f"] == 9
    longsword = res["bastard_longsword"]["tp"]
    # 26/8/30 * 0.78 -> 20/6/23; parry 6 * 2.0 -> 12 f = 200 ms
    assert (longsword["light"]["w"], longsword["light"]["a"], longsword["light"]["r"]) == (23, 8, 27)
    assert longsword["parry_ms"] == 200
    bow = res["recurve_bow"]["tp"]
    assert bow["draw_full_f"] == 51 and bow["parry_f"] == 0


def test_resolved_file_is_current():
    path = os.path.join(P.ROOT, "docs", "combat-profiles", "resolved.json")
    assert P.load_json(path) == json.loads(json.dumps(P.resolve_all(_doc())))


def test_resolved_md_is_current():
    path = os.path.join(P.ROOT, "docs", "combat-profiles", "RESOLVED.md")
    with open(path, encoding="utf-8") as fh:
        assert fh.read() == P.markdown_table(P.resolve_all(_doc()))


def test_fallback_parser_reads_all_twelve():
    fb = P.load_fallback_weapons()
    for a in _doc()["archetypes"]:
        assert a["weapon_id"] in fb
    assert fb["wpn.blunt.warhammer"]["reach_m"] == 1.25
    assert fb["wpn.polearm.lucerne"]["reach_m"] == 1.9
    assert fb["wpn.ranged.longbow"]["draw_time"] == 0.85


def test_cli_check_exit_code(capsys):
    assert P.main(["check"]) == 0
    out = capsys.readouterr().out
    assert "0 errors" in out


def test_hit_cone_no_wider_than_the_tip_sweeps():
    doc = _doc()
    doc["families"]["staff"]["arc_deg"] = 150
    assert "P07" in _codes(_check(doc))
    doc = _doc()
    del doc["families"]["dagger"]["arc_deg"]
    assert "P07" in _codes(_check(doc))


def test_reach_is_checked_against_the_measurement_file():
    measured = copy.deepcopy(P.load_json(P.MEASURED)["archetypes"])
    measured["great_dane_axe"]["reach_m"] = 1.9
    rep = P.check(_doc(), P.load_weapons_json(), P.load_fallback_weapons(), P.load_json(P.FEEDBACK), measured)
    assert any(c == "P07" and "great_dane_axe" in t for l, c, t in rep.items if l == "error")
    res = P.resolve_all(_doc())["archetypes"]
    assert res["arming_sword"]["tp"]["arc_deg"] == 140 and res["arming_sword"]["tp"]["reach_m"] == 1.4
    assert "arc_deg" not in res["recurve_bow"]["tp"]
