import copy
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import brain_mirror  # noqa: E402
import schedules as S  # noqa: E402

BRAIN = brain_mirror.Brain()


def _model():
    return S.Model(brain=BRAIN)


def _errors(rep, code=None):
    return [t for l, c, t in rep.items if l == "error" and (code is None or c == code)]


def test_repo_data_has_no_errors():
    rep = S.check(_model(), S.load_landmarks())
    assert not _errors(rep), list(rep.lines())


def test_mirror_matches_hand_read_thresholds():
    # Spot values read by hand from npc_brain.gd evaluate_base_routine.
    assert BRAIN.routine("blacksmith", 329)["state"] == "SLEEP"
    assert BRAIN.routine("blacksmith", 330)["state"] == "DAWN_CHORES"
    assert BRAIN.routine("blacksmith", 780)["zone"] == "market_square"
    assert BRAIN.routine("blacksmith", 1080)["zone"] == "tavern"
    assert BRAIN.routine("tavernkeep", 1409)["state"] == "TAVERN_SOCIAL"
    assert BRAIN.routine("tavernkeep", 1410)["state"] == "SLEEP"
    assert BRAIN.routine("guard", 360, shift_parity=1)["state"] == "SLEEP"
    assert BRAIN.routine("guard", 359, shift_parity=1)["state"] == "PATROL_ROUTE"
    assert BRAIN.routine("farmer", 1060, pious=40)["state"] == "CHAPEL_PRAYER"
    assert BRAIN.routine("farmer", 1060, pious=39)["state"] == "MARKET_BROWSE"
    assert BRAIN.routine("merchant", 600, market_day=True)["state"] == "MARKET_BROWSE"
    assert BRAIN.routine("merchant", 450)["state"] == "WORK_SHIFT"


def test_shift_min_wraps():
    assert BRAIN.routine("blacksmith", 1430, shift_min=20)["state"] == "SLEEP"
    assert BRAIN.routine("blacksmith", 310, shift_min=20)["state"] == "DAWN_CHORES"


def test_translator_rejects_unknown_shapes():
    src = open(brain_mirror.NPC_BRAIN, encoding="utf-8").read()
    bad = src.replace('if local_min < 330 or local_min >= 1320:', 'if randf() < 0.5:', 1)
    try:
        brain_mirror.translate(bad)
    except brain_mirror.MirrorError:
        return
    raise AssertionError("translator accepted an unexpected condition")


def test_default_zones_read_from_source():
    assert BRAIN.home_zone_for("guard") == "barracks"
    assert BRAIN.work_zone_for("ferryman") == "docks"
    assert BRAIN.home_zone_for("child") == "homes_west"


def test_wrapping_window():
    assert S.in_window(10, S.parse_hm("23:30"), S.parse_hm("00:30"))
    assert S.in_window(1420, S.parse_hm("23:30"), S.parse_hm("00:30"))
    assert not S.in_window(60, S.parse_hm("23:30"), S.parse_hm("00:30"))


def test_override_wins_inside_window_only():
    m = _model()
    assert m.at("ser_aldric", S.parse_hm("06:15"))["source"] == "override"
    assert m.at("ser_aldric", S.parse_hm("08:45"))["source"] == "override"   # on his yard post (12-17)
    assert m.at("ser_aldric", S.parse_hm("14:30"))["source"] == "override"   # and until 17:30: Marta sends people to his yard (QA, 1 January)
    assert m.at("ser_aldric", S.parse_hm("19:00"))["source"] == "brain"


def test_role_rule_keeps_children_out_of_the_inn():
    m = _model()
    a = m.at("children", S.parse_hm("19:00"))
    assert a["zone"] == "homes" and a["source"] == "brain"


def test_missing_override_breaks_a_sample():
    m = _model()
    m.residents["ser_aldric"]["overrides"] = []
    assert any("ser_aldric" in t for t in _errors(S.check(m), "A05"))


def test_unmapped_brain_zone_is_an_error():
    m = _model()
    m.cast["zone_map"] = [r for r in m.cast["zone_map"] if r.get("brain_zone") != "smithy"]
    assert any("smithy" in t for t in _errors(S.check(m), "A02"))


def test_landmark_position_mismatch_is_an_error():
    m = _model()
    m.places["zones"]["forge"]["pos"] = [0, 0]
    assert _errors(S.check(m, S.load_landmarks()), "A03")


def test_inn_overflow_is_reported():
    # Settled in the data (AI track): the Flagon's hall has 14 seats, two of them kept for a player, for the 12 evening
    # drinkers, so the real model does not overflow...
    rep = S.check(_model())
    assert not any(c == "A07" and l == "warning" for l, c, t in rep.items)
    assert any(c == "A07" and l == "info" and "inn_tables: 12 of 12 seats" in t for l, c, t in rep.items)
    # ...and the check still reports it when a seat goes missing.
    m = _model()
    m.places["zones"]["inn_tables"]["seats"] = m.places["zones"]["inn_tables"]["seats"][:9]      # one of them kept
    rep = S.check(m)
    assert any(c == "A07" and l == "warning" and "inn_tables" in t and "4 stand" in t for l, c, t in rep.items)


def test_generated_files_are_current():
    m = _model()
    with open(os.path.join(S.ROOT, "docs", "ai-schedules", "DAY.md"), encoding="utf-8") as fh:
        assert fh.read() == S.day_markdown(m)
    with open(os.path.join(S.ROOT, "docs", "ai-schedules", "golden.json"), encoding="utf-8") as fh:
        assert json.load(fh) == json.loads(json.dumps(S.golden(m)))


def test_cli_check(capsys):
    assert S.main(["check"]) == 0
    assert "0 errors" in capsys.readouterr().out
