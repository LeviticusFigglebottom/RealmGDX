import copy
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import enemies as en  # noqa: E402


def ctx():
    return (en.load(), en.load(en.GROUP), en.load(en.BEHAVIOURS), en.load(en.ARCHETYPES), en.read_code())


def codes(findings, level="error"):
    return {f.code for f in findings if f.level == level}


def test_repo_data_has_no_errors():
    assert codes(en.check(*ctx())) == set()


def test_windup_under_floor_is_an_error():
    d, *rest = ctx()
    d = copy.deepcopy(d)
    d["enemies"][0]["attacks"][0]["windup_s"] = 0.3
    assert "E02" in codes(en.check(d, *rest))


def test_feint_under_floor_is_an_error():
    d, *rest = ctx()
    d = copy.deepcopy(d)
    next(e for e in d["enemies"] if e.get("feint"))["feint"]["windup_s"] = 0.2
    assert "E02" in codes(en.check(d, *rest))


def test_unknown_pattern_attack_is_an_error():
    d, *rest = ctx()
    d = copy.deepcopy(d)
    d["enemies"][0]["pattern"] = ["no_such_attack"]
    assert "E03" in codes(en.check(d, *rest))


def test_fewer_tokens_in_a_harder_fight_is_an_error():
    d, *rest = ctx()
    d = copy.deepcopy(d)
    d["tokens"]["melee_by_difficulty"]["normal"] = 9
    assert "E04" in codes(en.check(d, *rest))


def test_pack_drift_from_behaviours_is_an_error():
    d, *rest = ctx()
    d = copy.deepcopy(d)
    d["wolf_packs"]["deepwood"]["flank_angle_deg"] = 45
    assert "E05" in codes(en.check(d, *rest))


def test_home_drift_from_code_is_an_error():
    d, *rest = ctx()
    d = copy.deepcopy(d)
    d["leash"]["wolf"]["home_xz"] = [0.0, 0.0]
    assert "E06" in codes(en.check(d, *rest))


def test_unlisted_archetype_under_floor_is_an_error():
    # The checked-in archetypes meet the floor since round two, so the fault is put back in a copy:
    # pack_hunter bite at 0.35 s and no row for it in the raise list.
    d, group, behaviours, archetypes, code = ctx()
    d = copy.deepcopy(d)
    archetypes = copy.deepcopy(archetypes)
    bite = next(a for a in archetypes["archetypes"]["pack_hunter"]["attacks"] if a["id"] == "bite")
    bite["windup_s"] = 0.35
    assert "E07" not in codes(x for x in en.check(d, group, behaviours, archetypes, code) if x.level == "error")
    d["archetype_floor"]["raise"] = [r for r in d["archetype_floor"]["raise"] if r["archetype"] != "pack_hunter"]
    assert "E07" in codes(x for x in en.check(d, group, behaviours, archetypes, code) if x.level == "error")


def test_checked_in_archetypes_meet_the_floor():
    d, group, behaviours, archetypes, code = ctx()
    floor = d["telegraph"]["windup_floor_s"]
    under = [(k, a["id"], a["windup_s"]) for k, v in archetypes["archetypes"].items() for a in v.get("attacks", [])
             if isinstance(a.get("windup_s"), (int, float)) and a["windup_s"] < floor]
    assert under == []


def test_code_reader_finds_every_enemy_and_home():
    c = en.read_code()
    for e in en.load()["enemies"]:
        if e["kind"] == "townsman":
            # No camp of the encounters has him: TownFighters gives whoever is struck in the town a fighter's body, by his
            # own health and strength, and the times of his blow are the data's alone. Asked for here is that somebody does.
            assert '"brain_id": "%s"' % e["id"] in (en.VALLEY.parent / "town_fighters.gd").read_text()
            continue
        assert e["id"] in c["enemies"], e["id"]
    assert c["enemies"]["wolf_alpha"]["hp"] == 58.0
    assert c["enemies"]["wolf_runner"]["hp"] == 46.0
    assert c["homes"]["bc_c"] == (-42.0, 172.0)
    assert c["homes"]["wp_c"] == (108.0, 136.0)


def test_wolves_only_get_their_role_attacks():
    d = en.load()
    by = {e["id"]: e for e in d["enemies"]}
    assert [a["id"] for a in en.attacks_of(d, by["wolf_alpha"])] == ["lunge"]
    assert sorted(a["id"] for a in en.attacks_of(d, by["wolf_stalker"])) == ["lunge", "nip"]


def test_sim_lock_keeps_one_swinger_and_the_gap():
    d = en.load()
    gap = d["tokens"]["gap_between_enemies_s"]
    for ids in en.ENCOUNTERS.values():
        for diff in d["tokens"]["melee_by_difficulty"]:
            w = en.sim(d, ids, diff)["windows"]
            assert w
            for (s0, e0, id0, _), (s1, e1, id1, _) in zip(w, w[1:]):
                assert s1 >= e0 - 1e-6  # never two in windup or active
                if id0 != id1:
                    assert s1 >= e0 + gap - 1e-6


def test_sim_lock_lowers_the_rate():
    d = en.load()
    for ids in en.ENCOUNTERS.values():
        assert en.sim(d, ids, "normal")["per_10s"] < en.sim(d, ids, "normal", lock=False)["per_10s"]


def test_one_lunge_at_a_time_without_the_lock():
    d = en.load()
    w = en.sim(d, en.ENCOUNTERS["wolf_pack"], "brutal", lock=False)["windows"]
    lunges = [x for x in w if x[3] == "lunge"]
    by = {e["id"]: e for e in d["enemies"]}
    rec = next(a for a in d["shared_attacks"]["wolf"] if a["id"] == "lunge")["recover_s"]
    for (s0, e0, *_), (s1, *_r) in zip(lunges, lunges[1:]):
        assert s1 >= e0 + rec - 1e-6
    assert by  # pack exists
