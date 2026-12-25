"""Tests for tools/config_fuzz (JOB-024). Run on their own (tool conftests clash in one pytest call):

    python3 -m pytest -q tools/config_fuzz/tests

Most tests need no compiled chronicle_cli: a small fake CLI stands in for it, so the detection paths (rule
mismatch, bad exit code, crash, invariant violation, thread-dependent hash) are tested on purpose. One test runs
the real CLI when chronicle/build/linux/chronicle_cli exists.
"""
import json, os, shutil, stat, sys, textwrap

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import fuzz_configs as fz  # noqa: E402

ROOT = fz.DEFAULT_ROOT
REAL_CLI = os.path.join(ROOT, "chronicle", "build", "linux", "chronicle_cli")


@pytest.fixture(scope="module")
def sc():
    return fz.Schema(ROOT)


def by_id(cases):
    return {c["id"]: c for c in cases}


# ------------------------------------------------------------------------------------------------ generation
def test_same_seed_same_configs(sc):
    a, _ = fz.build_cases(sc, 1, 25)
    b, _ = fz.build_cases(sc, 1, 25)
    assert json.dumps(a, sort_keys=True) == json.dumps(b, sort_keys=True)
    c, _ = fz.build_cases(sc, 2, 25)
    fa = [x["record"] for x in a if x["lane"] == "fuzz"]
    fc = [x["record"] for x in c if x["lane"] == "fuzz"]
    assert fa != fc


def test_lanes_present(sc):
    cases, notes = fz.build_cases(sc, 1, 5, {"settlements_expected": 40, "area_cap": 10})
    lanes = {c["lane"] for c in cases}
    assert {"preset", "example", "fuzz", "matrix", "corner", "single", "threshold", "derived", "negative"} <= lanes
    assert sum(c["lane"] == "preset" for c in cases) == len(sc.presets)
    ids = [c["id"] for c in cases]
    assert len(ids) == len(set(ids)), "case ids must be unique"
    if "death.permadeath" not in sc.knobs:
        assert any("death.permadeath" in n for n in notes)


def test_generated_values_respect_schema(sc):
    rnd = fz.random.Random(5)
    for _ in range(20):
        for key in sc.fuzz_keys:
            k = sc.knobs[key]
            v = fz.gen_value(sc, key, rnd)
            if k["type"] in ("int", "float"):
                assert k["range"][0] <= v <= k["range"][1], (key, v)
                assert "e" not in json.dumps(v), (key, v)          # never exponent spelling
            if k["type"] == "int":
                assert isinstance(v, int)
                if "divides" in k:
                    assert k["divides"] % v == 0
                if "multiple_of" in k:
                    assert v % k["multiple_of"] == 0
            if k["type"] == "enum":
                assert v in k["options"] and v not in k.get("unavailable", [])


def test_corners_avoid_unavailable_options(sc):
    cases, _ = fz.build_cases(sc, 1, 0)
    for c in cases:
        if c["lane"] == "corner":
            for key, v in c["record"]["overrides"].items():
                if sc.knobs[key]["type"] == "enum":
                    assert v in sc.options(key), (c["id"], key, v)


# ------------------------------------------------------------------------------------------------ lint
def test_lint_accepts_generated_and_rejects_negative_fixtures(sc):
    cases, _ = fz.build_cases(sc, 3, 15, {"settlements_expected": 40, "area_cap": 10})
    cases = [c for c in cases if c["lane"] in ("fuzz", "corner", "derived", "negative")]
    scratch, paths = fz.make_scratch(ROOT, cases)
    try:
        per, other = fz.run_lint(ROOT, scratch)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    assert not [l for l in other if l.startswith("ERROR")], other[:5]
    for c in cases:
        errs = [m for s, m in per.get(c["file"], []) if s == "ERROR"]
        if c["lane"] == "negative":
            if c["expect"] == "lint_error":
                assert errs, f"{c['id']} must be flagged by config_lint"
            else:
                assert not errs, (c["id"], errs)
        else:
            assert not errs, (c["id"], errs)


def test_out_of_range_fixture_is_flagged(sc):
    key = "settlement.density" if "settlement.density" in sc.knobs else next(k for k in sc.fuzz_keys if sc.knobs[k]["type"] == "float")
    case = {"id": "neg", "lane": "negative", "kind": "record", "expect": "lint_error",
            "record": fz.record(sc.default_preset, {key: sc.knobs[key]["range"][1] * 10 + 1}, "t")}
    scratch, _ = fz.make_scratch(ROOT, [case])
    try:
        per, _ = fz.run_lint(ROOT, scratch)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    assert any(s == "ERROR" and key in m for s, m in per.get(case["file"], []))


def test_make_scratch_fallback_when_symlink_fails(sc, monkeypatch):
    def fail_symlink(*args, **kwargs):
        raise OSError(1314, "A required privilege is not held by the client")

    monkeypatch.setattr(fz.os, "symlink", fail_symlink)
    all_cases, _ = fz.build_cases(sc, 1, 3)
    cases = [c for c in all_cases if c["lane"] == "fuzz"][:2] + [c for c in all_cases if c["lane"] == "negative"][:2]
    scratch, paths = fz.make_scratch(ROOT, cases)
    try:
        assert os.path.isdir(os.path.join(scratch, "tools"))
        assert os.path.isdir(os.path.join(scratch, "docs"))
        assert os.path.isdir(os.path.join(scratch, "chronicle", "tools"))
        assert not os.path.exists(os.path.join(scratch, "captures"))
        assert not os.path.exists(os.path.join(scratch, "reference", "engine"))
        per, other = fz.run_lint(ROOT, scratch)
        twin = fz.load_twin(scratch)
        assert isinstance(twin.hits_for(paths[cases[0]["id"]], []), list)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    assert not [l for l in other if l.startswith("ERROR")], other[:5]
    for c in cases:
        errs = [m for s, m in per.get(c["file"], []) if s == "ERROR"]
        if c["lane"] == "negative" and c["expect"] == "lint_error":
            assert errs, f"{c['id']} must be flagged by config_lint"
        else:
            assert not errs, (c["id"], errs)


# ------------------------------------------------------------------------------------------------ comparisons
def test_twin_compare_agreement_and_mismatch():
    ok = {"rc": 0, "hits": ["R12_magic_off_but_configured:info"], "config_error": "", "notes": []}
    assert fz.twin_compare(["R12_magic_off_but_configured:info"], ok) == []
    assert "rule hits differ" in fz.twin_compare([], ok)
    err = {"rc": 1, "hits": ["R06_too_few_biomes:error"], "config_error": "", "notes": []}
    assert fz.twin_compare(["R06_too_few_biomes:error"], err) == []
    assert any("expected 1" in p for p in fz.twin_compare(["R06_too_few_biomes:error"], dict(err, rc=0)))
    assert fz.twin_compare([], dict(ok, rc=-11, hits=[])) == ["cli exit -11"]
    assert any("rejected" in p for p in fz.twin_compare([], dict(ok, rc=1, hits=[], config_error="config error: x")))


SIM_OK = textwrap.dedent("""\
    chronicle_cli preset=custom(old_empire) seed=1 years=10 threads=1 settlements=40 provinces=13 realms=3
    year=0   tick=0          H=0x0000000000000001 KNOB=1
    year=10  tick=5184000    H=0x0000000000000002 KNOB=1
    sites world: 40 settlements, 10 buildings; history founded 1; ruined dwellings 0 vs settlement.ruined 0 (off by 0 in 0 towns); lot overlaps 0; invariant violations 0
    """)


def test_parse_sim_and_problems():
    a = fz.parse_sim(0, SIM_OK, "")
    assert a["hashes"] == ["y0:0x0000000000000001", "y10:0x0000000000000002"]
    assert a["settlements"] == 40 and a["world"]["invariant_violations"] == 0
    assert fz.sim_problems(a, a) == []
    bad = fz.parse_sim(0, SIM_OK.replace("invariant violations 0", "invariant violations 3"), "")
    assert "t4: invariant_violations 3" in fz.sim_problems(a, bad)
    other = fz.parse_sim(0, SIM_OK.replace("0x0000000000000002", "0x0000000000000009"), "")
    assert "hash differs between 1 and 4 threads" in fz.sim_problems(a, other)
    crash = fz.parse_sim(-6, "", "terminate called\n")
    assert any(p.startswith("t1: exit -6") for p in fz.sim_problems(crash, a))


# ------------------------------------------------------------------------------------------------ end to end
FAKE = r'''#!{py}
import os, signal, sys
mode = os.environ.get("FAKE_MODE", "agree")
a = sys.argv[1:]
if "--rules" in a:
    if mode == "crash":
        os.kill(os.getpid(), signal.SIGSEGV)
    if mode == "wrong":
        print("rule R01_stagnant_empire [warn] made up")
    if mode == "badexit":
        sys.exit(3)
    print("rules: 0 error, 0 warn, 0 adjust, 0 info")
    sys.exit(0)
t = a[a.index("--threads") + 1]
h = "0x00000000000000%02x" % (int(t) if mode == "nondet" else 7)
inv = 2 if mode == "invariants" else 0
print("chronicle_cli preset=x seed=1 years=2 threads=%s settlements=5 provinces=1" % t)
print("year=0   tick=0          H=0x0000000000000001 KNOB=1")
print("year=2   tick=1036800    H=%s KNOB=1" % h)
print("sites world: 5 settlements, 9 buildings; history founded 1; ruined dwellings 0 vs settlement.ruined 0 (off by 0 in 0 towns); lot overlaps 0; invariant violations %d" % inv)
'''


@pytest.fixture
def fake_cli(tmp_path):
    if os.name == "nt":
        script = tmp_path / "fake_cli.py"
        script.write_text(FAKE.replace("{py}", sys.executable), encoding="utf-8")
        cmd = tmp_path / "fake_cli.cmd"
        cmd.write_text(f'@echo off\r\n"{sys.executable}" "%~dp0fake_cli.py" %*\r\n', encoding="utf-8")
        return str(cmd)
    p = tmp_path / "fake_cli"
    p.write_text(FAKE.replace("{py}", sys.executable), encoding="utf-8")
    p.chmod(p.stat().st_mode | stat.S_IXUSR)
    return str(p)


def run_fake(fake_cli, tmp_path, monkeypatch, mode, lanes="preset", sims=0):
    monkeypatch.setenv("FAKE_MODE", mode)
    out = tmp_path / f"r_{mode}.json"
    rc = fz.main(["--seed", "1", "--samples", "2", "--sim-samples", str(sims), "--sim-years", "2", "--cli", fake_cli,
                  "--out", str(out), "--lanes", lanes, "--jobs", "4"])
    return rc, json.loads(out.read_text())


def test_fake_cli_agreeing_passes(fake_cli, tmp_path, monkeypatch):
    rc, rep = run_fake(fake_cli, tmp_path, monkeypatch, "agree", sims=2)
    assert rc == 0 and rep["summary"]["ok"]
    assert rep["twin"]["agree"] == rep["twin"]["cases"] == 6
    assert len(rep["sims"]) == 2 and not any(s["problems"] for s in rep["sims"])


def test_rule_mismatch_is_detected(fake_cli, tmp_path, monkeypatch):
    rc, rep = run_fake(fake_cli, tmp_path, monkeypatch, "wrong")
    assert rc == 1
    assert rep["twin"]["mismatches"] and all("rule hits differ" in m["problems"] for m in rep["twin"]["mismatches"])


def test_nonzero_cli_exit_is_detected(fake_cli, tmp_path, monkeypatch):
    rc, rep = run_fake(fake_cli, tmp_path, monkeypatch, "badexit")
    assert rc == 1 and all(m["problems"] == ["cli exit 3"] for m in rep["twin"]["mismatches"])


def test_cli_crash_is_detected(fake_cli, tmp_path, monkeypatch):
    rc, rep = run_fake(fake_cli, tmp_path, monkeypatch, "crash")
    prob = rep["twin"]["mismatches"][0]["problems"][0]
    if os.name == "nt":
        assert rc == 1 and prob.startswith("cli exit ") and prob not in ("cli exit 0", "cli exit 1")
    else:
        assert rc == 1 and prob.startswith("cli exit -")


def test_sim_invariants_and_nondeterminism_are_detected(fake_cli, tmp_path, monkeypatch):
    rc, rep = run_fake(fake_cli, tmp_path, monkeypatch, "invariants", sims=1)
    assert rc == 1 and any("invariant_violations 2" in p for p in rep["sims"][0]["problems"])
    rc, rep = run_fake(fake_cli, tmp_path, monkeypatch, "nondet", sims=1)
    assert rc == 1 and "hash differs between 1 and 4 threads" in rep["sims"][0]["problems"]


def test_report_is_deterministic(fake_cli, tmp_path, monkeypatch):
    monkeypatch.setenv("FAKE_MODE", "agree")
    outs = []
    for i in range(2):
        out = tmp_path / f"d{i}.json"
        fz.main(["--seed", "4", "--samples", "4", "--sim-samples", "1", "--sim-years", "2", "--cli", fake_cli, "--out", str(out),
                 "--lanes", "preset,fuzz,negative", "--jobs", str(2 + 2 * i)])
        outs.append(out.read_bytes())
    assert outs[0] == outs[1]


@pytest.mark.skipif(os.name == "nt" or not os.path.isfile(REAL_CLI),
                    reason="Linux chronicle_cli not built or running on Windows (cd chronicle && make build/linux/chronicle_cli)")
def test_real_cli_small_run(tmp_path):
    out = tmp_path / "real.json"
    rc = fz.main(["--seed", "9", "--samples", "10", "--sim-samples", "2", "--sim-years", "2", "--cli", REAL_CLI,
                  "--out", str(out), "--lanes", "preset,example,fuzz,derived,negative"])
    rep = json.loads(out.read_text())
    assert rc == 0, rep["twin"]["mismatches"][:3]
    assert rep["twin"]["agree"] == rep["twin"]["cases"]
