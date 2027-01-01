"""town_report.py: each rule of the order of 31 December with a walk that breaks it."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import town_report as t  # noqa: E402


def look(at, on, talk=False):
    return {"t": at, "talk": talk, "on": on}


def src(kind, **more):
    return {"c": {"voice": "pe_murmur_few", "work": "pe_tool_anvil_3", "bed": "pl_still", "step": "pe_step_dirt_common_2"}[kind], "k": kind, "db": -40.0} | more


NEAR = src("voice", m=6.0, me=3.0, body=True)
AFAR = src("voice", m=9.0, me=8.0, body=True)


def test_a_walk_as_ordered_has_no_fault():
    rows = [look(i / 4, [src("bed"), NEAR, AFAR, src("work", m=5.0, me=4.0, body=True)]) for i in range(8)]
    assert t.faults(rows) == []
    s = t.sums(rows)
    assert s["made-up voices at once"] == "2.0 / 2 / 2" and s["% of the made-up voices without a body"] == 0.0
    assert s["sources at once: mean / 95 of 100 / most"].startswith("4.0") and s["without beds and music"].startswith("3.0")


def test_each_planted_fault_is_caught():
    assert "3 made-up voices" in t.faults([look(0, [NEAR, AFAR, NEAR])])[0]
    assert "no body" in t.faults([look(0, [src("voice")])])[0]                       # a bed made of throats: no place at all
    assert "no body" in t.faults([look(0, [src("voice", m=20.0, me=18.0, body=False)])])[0]
    assert "14.0 m" in t.faults([look(0, [src("voice", m=16.0, me=14.0, body=True)])])[0]
    talk = [look(i / 4, [src("bed"), NEAR], True) for i in range(8)]
    assert len(t.faults(talk)) == 3                                                   # the first second is its way out


def test_no_body_is_told_as_a_share():
    s = t.sums([look(0, [NEAR, src("voice")]), look(0.25, [])])
    assert s["% of the made-up voices without a body"] == 50.0 and s["% of the time a made-up voice sounds"] == 50.0


def test_what_covers_what():
    step = src("step", m=4.0, me=4.0)
    clear = t.covers([look(0, [step, src("bed") | {"db": -60.0}])])
    drowned = t.covers([look(0, [step | {"db": -60.0}, src("bed") | {"c": "pl_rain_heavy", "db": -20.0}])])
    assert clear["step"] == (0.0, "")
    assert drowned["step"] == (100.0, "pl_rain_heavy"), "and it is told by what"
    assert t.covers([look(0, [step])]) == {}, "alone nothing covers it"


def test_a_beast_without_a_body_is_counted():
    b = {"c": "wolf_growl_1", "k": "beast", "db": -40.0, "m": 5.0, "me": 5.0}
    assert t.sums([look(0, [b | {"body": False}, b | {"body": True}])])["% of the beasts' voices and steps within 15 m without a body"] == 50.0
