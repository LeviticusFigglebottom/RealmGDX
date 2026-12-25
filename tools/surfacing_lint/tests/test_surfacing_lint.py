"""Tests for tools/surfacing_lint (JOB-033). Each test writes a tiny data tree and contract into tmp_path, breaks
one thing, and checks the exit code and the report. No conftest.py, so this suite never clashes with the other
tools' suites."""
import copy
import importlib.util
import json
import os

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))

_spec = importlib.util.spec_from_file_location("surfacing_lint_under_test", os.path.join(TOOL, "surfacing_lint.py"))
sl = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sl)

CONTRACT = """# Mini contract

<!-- enum DeedKind -->
```
DeedKind (u16, append-only)
   0 None             1 Kill             2 Theft            3 Death
```

<!-- enum EventKind -->
```
EventKind (u16, append-only)
   0 None             1 Famine           2 PriceShock       3 Deed
   4 SituationOpened  5 DebugNudge
```

**Aliases** (not separate kinds): `Arson`, `Killed` = `Deed` (3) with that `deed_kind`.
"""

JUDGEMENT = {"format": "realm-dialogue/1", "judgement": {"deeds": {"deed.Kill": {"base": -60}, "deed.Theft": {}}}}

SITUATIONS = {"format": "realm-situation-kinds", "kinds": [
    {"id": "shortage", "core_index": 0, "ladder": "standard"},
    {"id": "fire", "core_index": 1, "ladder": "hostage (short and hard)"},
]}

CLOCKS = {"format": "realm-quest-clocks", "ladders": [
    {"id": "standard", "stages": [{"id": "simmer"}, {"id": "crisis"}]},
    {"id": "hostage", "stages": [{"id": "crisis"}]},
]}


def entry(chans, urgency="background", example="Bread costs a copper more.", **extra):
    e = {"channels": list(chans), "urgency": urgency, "example": example}
    e.update(extra)
    return e


def good_table():
    return {
        "format": "realm-surfacing/1",
        "kind": "surfacing_channels",
        "doc": "test",
        "channels": {c: {"looks_like": c} for c in sl.REQUIRED_CHANNELS},
        "urgencies": {u: u for u in sl.REQUIRED_URGENCIES},
        "major_world_events": ["Famine", "PriceShock"],
        "deeds": {
            "deed.Kill": entry(["dialogue", "rumour", "on_screen_notice"], "now", "You were seen.",
                               toast_when="witnessed"),
            "deed.Theft": entry(["dialogue", "notice_board"], "next_visit", "A wanted poster."),
            "deed.Death": entry(["voxel_change", "chronicle_page"], "background", "A fresh grave."),
        },
        "situations": {
            "shortage": {"stages": {"simmer": entry(["price_board"]),
                                    "crisis": entry(["npc_behaviour", "on_screen_notice", "map_marker"], "now", "Hunger.",
                                                    toast_when="in town")},
                         "closed": entry(["price_board"])},
            "fire": {"stages": {"crisis": entry(["voxel_change", "on_screen_notice", "map_marker"], "now", "Fire!",
                                                toast_when="in town")},
                     "closed": entry(["voxel_change"])},
        },
        "world_events": {
            "event.Famine": entry(["news_on_arrival", "price_board", "map_marker"], "next_visit", "Famine in Ashford."),
            "event.PriceShock": entry(["price_board"], "background", "Salt has tripled."),
        },
        "covered_elsewhere": {"event.Deed": "deeds", "event.SituationOpened": "situations"},
        "not_surfaced": {"event.DebugNudge": "developer tool"},
    }


def write_tree(tmp_path, table=None, contract=CONTRACT, raw_table=None):
    data = tmp_path / "data"
    for rel, obj in (("dialogue/deed_surfacing.json", JUDGEMENT), ("quests/situation_kinds.json", SITUATIONS),
                     ("quests/clocks.json", CLOCKS)):
        p = data / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(json.dumps(obj), encoding="utf-8")
    tp = data / "surfacing" / "channels.json"
    tp.parent.mkdir(parents=True, exist_ok=True)
    tp.write_text(raw_table if raw_table is not None else json.dumps(table or good_table()), encoding="utf-8")
    cp = tmp_path / "SIM_CONTRACT.md"
    cp.write_text(contract, encoding="utf-8")
    return str(data), str(cp)


def run(tmp_path, table=None, strict=True, **kw):
    data, contract = write_tree(tmp_path, table, **kw)
    out = tmp_path / "report.md"
    js = tmp_path / "report.json"
    argv = ["--data", data, "--contract", contract, "--out", str(out), "--json", str(js)]
    if strict:
        argv.append("--strict")
    rc = sl.main(argv)
    report = out.read_text(encoding="utf-8") if out.exists() else ""
    findings = json.loads(js.read_text(encoding="utf-8")) if js.exists() else {}
    return rc, report, findings


def codes(findings, key="errors"):
    return {(c, item) for c, item, _msg in findings.get(key, [])}


def test_happy_path_passes_strict(tmp_path):
    rc, report, f = run(tmp_path)
    assert rc == 0, report
    assert f["errors"] == [] and f["warnings"] == []
    assert "**Status: PASS**" in report
    assert "| `price_board` | 0 | 2 | 2 | 4 |" in report


def test_missing_non_dialogue_channel_fails_strict(tmp_path):
    t = good_table()
    t["deeds"]["deed.Kill"] = entry(["dialogue"], "background", "The widow glares.")
    rc, report, f = run(tmp_path, t)
    assert rc == 1
    assert ("E03", "deed.Kill") in codes(f)
    rc2, _r, _f = run(tmp_path, t, strict=False)
    assert rc2 == 0   # without --strict it only reports


def test_dialogue_never_counts_even_if_file_says_so(tmp_path):
    t = good_table()
    t["channels"]["dialogue"]["counts_as_surfacing"] = True
    t["deeds"]["deed.Kill"] = entry(["dialogue"], "background", "The widow glares.")
    rc, _r, f = run(tmp_path, t)
    assert rc == 1 and ("E03", "deed.Kill") in codes(f)


def test_unknown_channel_id_fails(tmp_path):
    t = good_table()
    t["world_events"]["event.PriceShock"]["channels"].append("carrier_pigeon")
    rc, _r, f = run(tmp_path, t)
    assert rc == 1
    assert ("E04", "event.PriceShock") in codes(f)


def test_unknown_item_ids_fail(tmp_path):
    t = good_table()
    t["deeds"]["deed.Juggle"] = entry(["rumour"])
    t["situations"]["dragon"] = {"stages": {"simmer": entry(["rumour"])}, "closed": entry(["rumour"])}
    t["situations"]["shortage"]["stages"]["boil"] = entry(["rumour"])        # not on the 'standard' ladder here
    t["world_events"]["event.Arson"] = entry(["rumour"])                     # an alias, not an EventKind
    t["world_events"]["event.Comet"] = entry(["rumour"])
    rc, _r, f = run(tmp_path, t)
    assert rc == 1
    c = codes(f)
    for item in ("deed.Juggle", "situation.dragon", "situation.shortage/boil", "event.Arson", "event.Comet"):
        assert ("E02", item) in c, item
    msg = next(m for code, item, m in f["errors"] if item == "event.Arson")
    assert "alias" in msg


def test_unfed_channel_is_reported_but_does_not_fail(tmp_path):
    t = good_table()
    # nothing feeds chronicle_page any more
    t["deeds"]["deed.Death"] = entry(["voxel_change"], "background", "A fresh grave.")
    rc, report, f = run(tmp_path, t)
    assert rc == 0
    assert ("W01", "chronicle_page") in codes(f, "warnings")
    assert "chronicle_page" in f["unfed"]
    assert "Channels nobody feeds: `chronicle_page`" in report
    assert "**(nobody feeds this)**" in report


def test_missing_items_and_stages_fail(tmp_path):
    t = good_table()
    del t["deeds"]["deed.Theft"]                                  # a judgement key with no entry
    del t["situations"]["shortage"]["stages"]["crisis"]           # a ladder stage with no entry
    del t["situations"]["fire"]["closed"]
    del t["world_events"]["event.PriceShock"]                     # an EventKind with no entry (and a major one)
    rc, _r, f = run(tmp_path, t)
    assert rc == 1
    c = codes(f)
    for item in ("deed.Theft", "situation.shortage/crisis", "situation.fire/closed", "event.PriceShock"):
        assert ("E01", item) in c, item


def test_invalid_urgency_and_toast_rules(tmp_path):
    t = good_table()
    t["world_events"]["event.PriceShock"]["urgency"] = "soonish"
    t["deeds"]["deed.Kill"]["channels"] = ["rumour"]                         # now, but no toast
    t["deeds"]["deed.Death"]["channels"].append("on_screen_notice")          # toast, but background
    t["deeds"]["deed.Theft"]["channels"] = ["rumour"]                        # next_visit, nowhere to queue
    t["situations"]["fire"]["closed"]["example"] = "  "
    rc, _r, f = run(tmp_path, t)
    assert rc == 1
    c = codes(f)
    assert ("E05", "event.PriceShock") in c
    assert ("E07", "deed.Kill") in c
    assert ("E07", "deed.Death") in c
    assert ("E08", "deed.Theft") in c
    assert ("E06", "situation.fire/closed") in c


def test_now_without_toast_when_warns(tmp_path):
    t = good_table()
    del t["deeds"]["deed.Kill"]["toast_when"]
    rc, _r, f = run(tmp_path, t)
    assert rc == 0
    assert ("W03", "deed.Kill") in codes(f, "warnings")


def test_vocabulary_and_exemption_rows(tmp_path):
    t = good_table()
    del t["channels"]["news_on_arrival"]
    t["not_surfaced"]["event.DebugNudge"] = ""
    t["covered_elsewhere"]["event.Famine"] = "deeds"     # also mapped in world_events
    rc, _r, f = run(tmp_path, t)
    assert rc == 1
    c = codes(f)
    assert ("E09", "news_on_arrival") in c
    assert ("E10", "event.DebugNudge") in c
    assert ("E10", "event.Famine") in c


def test_notice_only_events(tmp_path):
    """A notice-feed-only event (no EventKind) passes when declared with a reason and mapped; E02 when undeclared,
    E01 when declared but unmapped, E12 when it shadows a real EventKind or has no reason."""
    t = good_table()
    t["world_events"]["event.CaptainSlain"] = entry(["notice_board", "rumour"], "next_visit", "The poster is struck through.")
    rc, _r, f = run(tmp_path, t)
    assert rc == 1 and ("E02", "event.CaptainSlain") in codes(f)
    t["notice_only_events"] = {"CaptainSlain": "raised by the session for a deed"}
    rc, _r, f = run(tmp_path, t)
    assert rc == 0, f
    del t["world_events"]["event.CaptainSlain"]
    rc, _r, f = run(tmp_path, t)
    assert rc == 1 and ("E01", "event.CaptainSlain") in codes(f)
    t["world_events"]["event.CaptainSlain"] = entry(["notice_board"], "next_visit", "x")
    t["notice_only_events"] = {"CaptainSlain": " ", "Famine": "shadows a kind"}
    rc, _r, f = run(tmp_path, t)
    assert rc == 1
    assert ("E12", "event.CaptainSlain") in codes(f) and ("E12", "event.Famine") in codes(f)


def test_malformed_json_exits_2_even_without_strict(tmp_path):
    rc, report, _f = run(tmp_path, strict=False, raw_table='{"deeds": {')
    assert rc == 2
    assert report == ""


def test_without_event_enum_major_list_is_the_source(tmp_path):
    contract = CONTRACT.split("<!-- enum EventKind -->")[0]
    t = good_table()
    t["world_events"]["event.Comet"] = entry(["rumour"])      # cannot be checked without the enum: info only
    rc, report, f = run(tmp_path, t, contract=contract)
    assert rc == 0, f
    assert "channels.json major_world_events" in report
    assert ("I04", "event.Comet") in codes(f, "info")
    t["major_world_events"].append("Plague")
    rc, _r, f = run(tmp_path, t, contract=contract)
    assert rc == 1 and ("E01", "event.Plague") in codes(f)


def write_notices(tmp_path, notices, theme="fantasy", raw=None):
    p = tmp_path / "data" / "themes" / theme / "dialogue" / "notices.json"
    p.parent.mkdir(parents=True, exist_ok=True)
    if raw is not None:
        p.write_text(raw, encoding="utf-8")
    else:
        p.write_text(json.dumps({"format": "realm-notices/1", "theme": theme, "area": "notices", "notices": notices}),
                     encoding="utf-8")
    return p


def test_map_marker_is_required_and_checked(tmp_path):
    assert "map_marker" in sl.REQUIRED_CHANNELS
    t = good_table()
    del t["channels"]["map_marker"]
    rc, _r, f = run(tmp_path, t)
    assert rc == 1
    assert ("E09", "map_marker") in codes(f)


def test_notices_happy_path_passes_strict(tmp_path):
    write_notices(tmp_path, {
        "deed.Kill": ["You were seen."],
        "situation.shortage.crisis": ["Hunger in town."],
        "situation.fire.crisis": ["Fire!"],
    })
    rc, report, f = run(tmp_path)
    assert rc == 0, report
    assert f["errors"] == [] and f["warnings"] == []


def test_notices_missing_or_empty_entry_fails_strict(tmp_path):
    write_notices(tmp_path, {
        "deed.Kill": [],
        "situation.shortage.crisis": ["  "],
    })
    rc, _r, f = run(tmp_path)
    assert rc == 1
    c = codes(f)
    assert ("E11", "deed.Kill") in c
    assert ("E11", "situation.shortage.crisis") in c
    assert ("E11", "situation.fire.crisis") in c


def test_notices_extra_non_now_key_warns(tmp_path):
    write_notices(tmp_path, {
        "deed.Kill": ["You were seen."],
        "situation.shortage.crisis": ["Hunger in town."],
        "situation.fire.crisis": ["Fire!"],
        "event.PriceShock": ["Salt tripled."],
    })
    rc, _r, f = run(tmp_path)
    assert rc == 0
    assert ("W04", "event.PriceShock") in codes(f, "warnings")


def test_theme_dialogue_without_notices_fails_strict(tmp_path):
    p = tmp_path / "data" / "themes" / "fantasy" / "dialogue" / "documents.json"
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps({"symbols": {}}), encoding="utf-8")
    rc, _r, f = run(tmp_path)
    assert rc == 1
    assert ("E11", "themes/fantasy/dialogue/notices.json") in codes(f)


def test_second_theme_layers_over_the_default_pack(tmp_path):
    """B5: a second theme's dialogue pack without notices.json speaks the default theme's toasts; an over_default
    notices.json fills only what it words. Planted faults: the default pack missing a toast still fails, and a
    second theme's notices.json that is not a layer must be whole."""
    whole = {"deed.Kill": ["You were seen."], "situation.shortage.crisis": ["Hunger."], "situation.fire.crisis": ["Fire!"]}
    write_notices(tmp_path, whole)
    g = tmp_path / "data" / "themes" / "second" / "dialogue" / "greeting.json"
    g.parent.mkdir(parents=True, exist_ok=True)
    g.write_text(json.dumps({"symbols": {}}), encoding="utf-8")
    rc, report, f = run(tmp_path)
    assert rc == 0, report
    lay = tmp_path / "data" / "themes" / "second" / "dialogue" / "notices.json"
    lay.write_text(json.dumps({"layer": "over_default", "notices": {"deed.Kill": ["Seen by the clan."]}}), encoding="utf-8")
    rc, report, f = run(tmp_path)
    assert rc == 0, report
    lay.write_text(json.dumps({"notices": {"deed.Kill": ["Seen by the clan."]}}), encoding="utf-8")
    rc, _r, f = run(tmp_path)
    assert rc == 1 and ("E11", "situation.fire.crisis") in codes(f)
    lay.unlink()
    write_notices(tmp_path, {"deed.Kill": ["You were seen."], "situation.shortage.crisis": ["Hunger."]})
    rc, _r, f = run(tmp_path)
    assert rc == 1 and ("E11", "situation.fire.crisis") in codes(f)


def test_malformed_notices_json_exits_2(tmp_path):
    write_notices(tmp_path, {}, raw='{"notices": {')
    rc, report, _f = run(tmp_path, strict=False)
    assert rc == 2
    assert report == ""


def test_repo_table_passes_strict(tmp_path):
    data = os.path.join(REPO, "data")
    contract = os.path.join(REPO, "docs", "SIM_CONTRACT.md")
    if not os.path.exists(os.path.join(data, sl.SURFACING_REL)):
        pytest.skip("no surfacing table in this checkout")
    out = tmp_path / "surf.md"
    js = tmp_path / "surf.json"
    rc = sl.main(["--data", data, "--contract", contract, "--out", str(out), "--json", str(js), "--strict"])
    assert rc == 0, out.read_text(encoding="utf-8")
    assert "Channels nobody feeds: none" in out.read_text(encoding="utf-8")
    f = json.loads(js.read_text(encoding="utf-8"))
    assert f["errors"] == [] and f["warnings"] == []
    assert "map_marker" in f["feeds"] and sum(f["feeds"]["map_marker"].values()) > 0
    assert not [row for row in f["info"] if row[0] in ("I02", "I03")]
