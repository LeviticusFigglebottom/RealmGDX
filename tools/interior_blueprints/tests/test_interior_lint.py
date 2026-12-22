"""Tests for the interior blueprint lint: the shipped data is clean, the parity fixture is current, every rule
catches its planted fault, and the realiser keeps anchors, `by` chains, swaps and spots where the contract says."""
import copy
import glob
import json
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
ROOT = os.path.normpath(os.path.join(TOOL, "..", ".."))
sys.path.insert(0, TOOL)
import interior_lint as L  # noqa: E402

FIX = os.path.join(TOOL, "fixtures")


def load(name):
    with open(os.path.join(FIX, name), encoding="utf-8") as f:
        return json.load(f)


@pytest.fixture(scope="module")
def shipped():
    return L.load_json(os.path.join(ROOT, L.BP_REL))


@pytest.fixture(scope="module")
def vocab():
    return L.load_props(ROOT)


def test_shipped_data_is_clean(shipped):
    out, lint = L.lint_doc(shipped, ROOT)
    assert out == []
    assert len(shipped["blueprints"]) >= 40
    assert lint.share


def test_parity_fixture_is_current(shipped):
    with open(os.path.join(ROOT, L.PARITY_REL), encoding="utf-8") as f:
        have = json.load(f)
    assert have == json.loads(json.dumps(L.parity(shipped, ROOT)))


def test_coverage_of_the_brief(shipped):
    purposes = {p for bp in shipped["blueprints"] for p in bp["purposes"]}
    for need in ("home_room", "hall", "bedroom", "kitchen", "pantry", "store", "cellar", "shop_floor", "taproom",
                 "guest_room", "assembly_hall", "guild_hall", "great_hall", "nave", "sanctum", "shrine_room", "forge",
                 "bakehouse", "weaving_room", "joinery", "tan_shed", "brewhouse", "fish_shed", "barn_floor"):
        assert need in purposes, need
    progs = shipped["buildings"]
    for w in shipped["wealth"]["order"]:
        assert any(pg.get("home") and w in pg["wealth"] for pg in progs.values()), w
    for t in ("smith", "baker", "weaver", "farmer", "fisher", "carpenter", "tanner", "brewer"):
        assert t in shipped["trades"], t
        assert any(t in pg["trades"] for pg in progs.values()), t
    for bp in shipped["blueprints"]:
        assert len(bp["variants"]) >= 2
        assert set(shipped["vocab"]["changes"]) <= set(bp["change"])


def test_known_types_and_roles_come_from_the_game():
    k = L.known_from_repo(ROOT)
    assert "cottage" in k["types"] and "smithy" in k["types"]
    assert "farmer" in k["roles"] and "cooper" in k["roles"]


def test_base_fixture_is_clean():
    out, _ = L.lint_doc(load("base_ok.json"), ROOT, known=False)
    assert out == []


FAULTS = sorted(os.path.basename(p) for p in glob.glob(os.path.join(FIX, "I*.json")))


def test_every_rule_has_a_fault_fixture():
    rules = {f[:3] for f in FAULTS}
    assert rules == {"I%02d" % i for i in range(1, 13)}


@pytest.mark.parametrize("name", FAULTS)
def test_fault_fixture_is_caught(name):
    out, _ = L.lint_doc(load(name), ROOT, known=False)
    assert name[:3] in {r for r, _, _ in out}, out


def test_cli_check_passes_and_doc_mode_fails(capsys):
    assert L.main(["--root", ROOT, "--check"]) == 0
    assert L.main(["--root", ROOT, "--doc", os.path.join(FIX, "I08_overlap.json")]) == 1


def bp_with(props, **extra):
    bp = {"id": "t", "purposes": ["store"], "buildings": ["*"], "wealth": ["*"],
          "size": {"w": [4.0, 6.0], "d": [4.0, 6.0], "h": [2.6, 3.0]},
          "entrances": [{"side": "s", "at": 0.5, "w": 1.0, "kind": "front", "main": True}],
          "props": props, "lights": [], "work": [], "loot": [], "variants": [], "change": {}}
    bp.update(extra)
    return bp


def test_anchor_and_corner_stay_flush(vocab):
    bp = bp_with([{"id": "chest", "at": [0.3, 0.3], "facing": "s", "anchor": "wall:n"},
                  {"id": "crate", "at": [0.3, 0.3], "facing": "s", "anchor": "corner:se"}])
    for w, d in ((4.0, 4.0), (6.0, 6.0)):
        r = L.realize(bp, vocab, w, d)
        a, c = r["props"]
        assert abs(a["z"] - a["d"] / 2) < 1e-9 and abs(a["x"] - 0.3 * w) < 1e-9
        assert abs(c["x"] - (w - c["w"] / 2)) < 1e-9 and abs(c["z"] - (d - c["d"] / 2)) < 1e-9


def test_by_chain_touches_at_every_size(vocab):
    bp = bp_with([{"id": "table", "at": [0.5, 0.5], "facing": "s"},
                  {"id": "bench", "by": {"of": 0, "side": "n"}, "facing": "s"}])
    for w in (4.0, 5.0, 6.0):
        t, b = L.realize(bp, vocab, w, w)["props"]
        assert abs((t["z"] - t["d"] / 2) - (b["z"] + b["d"] / 2)) < 1e-9


def test_swap_keeps_the_place_and_remove_cascades(vocab):
    bp = bp_with([{"id": "table", "at": [0.5, 0.5], "facing": "s"},
                  {"id": "bench", "by": {"of": 0, "side": "n"}, "facing": "s"}],
                 variants=[{"id": "a", "swap": {"table": "trestle"}}, {"id": "b", "remove": ["table"]}])
    r = L.realize(bp, vocab, 4.0, 4.0, variant="a")
    assert [p["id"] for p in r["props"]] == ["trestle", "bench"]
    assert abs(r["props"][0]["x"] - 2.0) < 1e-9
    assert L.realize(bp, vocab, 4.0, 4.0, variant="b")["props"] == []


def test_spots_follow_their_prop(vocab):
    bp = bp_with([{"id": "chest", "at": [0.3, 0.3], "facing": "s", "anchor": "corner:nw"}],
                 loot=[{"kind": "chest", "of": 0, "off": 0.3}])
    for w in (4.0, 6.0):
        r = L.realize(bp, vocab, w, w)
        c = r["props"][0]
        assert r["loot"] == [(c["x"], c["z"] + c["d"] / 2 + 0.3)]


def test_facing_turns_the_footprint(vocab):
    bp = bp_with([{"id": "bench", "at": [0.5, 0.5], "facing": "e"}])
    p = L.realize(bp, vocab, 4.0, 4.0)["props"][0]
    size = vocab["bench"]["size"]
    assert (p["w"], p["d"]) == (size[1], size[0])


def test_gap_filled_by_another_prop_is_not_a_sliver():
    a = (0.0, 0.0, 1.0, 1.0)
    b = (1.7, 0.0, 2.7, 1.0)
    assert L.gap_filled(a, b, [(0.9, -0.1, 1.8, 1.1)])
    assert not L.gap_filled(a, b, [])


def test_mutating_the_shipped_data_is_caught(shipped):
    doc = copy.deepcopy(shipped)
    doc["blueprints"] = [b for b in doc["blueprints"] if "kitchen" not in b["purposes"]]
    out, _ = L.lint_doc(doc, ROOT)
    assert any(r == "I10" and "kitchen" in m for r, _, m in out)
