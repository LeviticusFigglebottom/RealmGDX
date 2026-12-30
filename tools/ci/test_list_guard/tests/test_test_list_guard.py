"""Planted faults for tools/ci/test_list_guard and tools/ci/chronicle_standalone.sh."""
import json, os, subprocess, sys, textwrap

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import test_list_guard as g  # noqa: E402

REPO = os.path.normpath(os.path.join(HERE, "../../../.."))


def make_root(tmp, ps1_rows, scripts, chron):
    os.makedirs(tmp / "tools/ci", exist_ok=True)
    rows = "\n".join('    @{ Name = "%s"; Script = "%s" },' % r for r in ps1_rows)
    (tmp / "tools/ci/run_godot_headless_ci.ps1").write_text("$godotSuites = @(\n%s\n)\n" % rows)
    for rel, body in scripts.items():
        p = tmp / "game" / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(body)
    (tmp / "chronicle/tests").mkdir(parents=True, exist_ok=True)
    for name, body in chron.items():
        (tmp / "chronicle/tests" / name).write_text(body)
    return str(tmp)


GOOD = "extends SceneTree\nfunc _init():\n\tquit(0)\n"


def test_repo_is_clean():
    findings, n = g.check(REPO)
    assert n > 100 and findings == []


def test_clean_fixture(tmp_path):
    root = make_root(tmp_path, [("a", "res://t/a.gd")], {"t/a.gd": GOOD},
                     {"x_test.cpp": "int main(){}", "x.sh": "#!/bin/bash\nmake x\n"})
    assert g.check(root)[0] == []


def test_planted_faults(tmp_path):
    root = make_root(
        tmp_path,
        [("a", "res://t/a.gd"), ("a", "res://t/a.gd"), ("b", "res://t/empty.gd"), ("c", "res://t/gone.gd"),
         ("d", "res://t/noquit.gd"), ("e", "res://t/child.gd")],
        {"t/a.gd": GOOD, "t/empty.gd": "", "t/noquit.gd": "extends SceneTree\nfunc _init():\n\tpass\n",
         "t/child.gd": 'extends "res://t/a.gd"\n'},
        {"ws_test.cpp": "int main(){}", "ws.sh": "", "cm_test.cpp": "", "cm.sh": "#!/bin/bash\n# only a comment\n",
         "gone_test.cpp": ""})
    found = "\n".join(g.check(root)[0])
    assert "G2 suite name a listed 2 times" in found
    assert "t/empty.gd is empty" in found
    assert "t/gone.gd missing" in found
    assert "t/noquit.gd never calls quit()" in found
    assert "child.gd" not in found  # inherits quit() from its parent
    for n in ("ws", "cm", "gone"):
        assert "chronicle/tests/%s.sh missing, empty" % n in found


def test_a_test_in_no_list_is_seen(tmp_path):
    root = make_root(tmp_path, [("a", "res://t/test_a.gd")],
                     {"t/test_a.gd": GOOD, "t/test_lost.gd": GOOD, "t/test_known.gd": GOOD, "t/test_child.gd": 'extends "res://t/test_a.gd"\n',
                      "t/test_kit.gd": "extends RefCounted\n"}, {})
    d = tmp_path / "tools/ci/test_list_guard"
    d.mkdir()
    (d / "unlisted.json").write_text(json.dumps({"scripts": {
        "t/test_known.gd": "needs a graphics card", "t/test_a.gd": "left from before it was listed", "t/test_gone.gd": "a file that is no more"}}))
    found = g.check(root)[0]
    assert sorted(f.split(" ")[0] + " " + ("lost" if "lost" in f else "child" if "child" in f else "gone" if "gone" in f else "a") for f in found) \
        == ["G5 child", "G5 lost", "G6 a", "G6 gone"]
    (d / "unlisted.json").write_text(json.dumps({"scripts": {"t/test_lost.gd": "", "t/test_child.gd": "a run of test_a with other rules", "t/test_known.gd": "needs a graphics card"}}))
    assert [f for f in g.check(root)[0] if "without a reason" in f and "lost" in f]


def test_chronicle_standalone_planted(tmp_path):
    d = tmp_path / "tests"
    d.mkdir()
    (d / "a_test.cpp").write_text("")
    (d / "a.sh").write_text("#!/bin/bash\necho ok\n")
    (d / "b_test.cpp").write_text("")
    (d / "b.sh").write_text("#!/bin/bash\necho ok\n")
    m1 = tmp_path / "run_m1.sh"
    m1.write_text("bash tests/b.sh\n")
    sh = os.path.join(REPO, "tools/ci/chronicle_standalone.sh")
    r = subprocess.run(["bash", sh, str(d), str(m1), str(tmp_path), "--list"], capture_output=True, text=True)
    assert r.returncode == 0 and "RUN: a" in r.stdout and "SKIP: b" in r.stdout
    (d / "a.sh").write_text("")  # the planted fault: an emptied runner
    r = subprocess.run(["bash", sh, str(d), str(m1), str(tmp_path), "--list"], capture_output=True, text=True)
    assert r.returncode == 1 and "FAIL: a" in r.stdout
    (d / "a.sh").write_text("#!/bin/bash\nexit 3\n")  # a failing runner fails the run
    r = subprocess.run(["bash", sh, str(d), str(m1), str(tmp_path)], capture_output=True, text=True)
    assert r.returncode == 1 and "FAILED: a" in r.stdout


def _fake_godot(tmp_path, body):
    g = tmp_path / "godot"
    g.write_text("#!/bin/bash\n" + body)
    g.chmod(0o755)
    return str(g)


def test_runner_fails_hidden_script_errors(tmp_path):
    """Planted fault: a suite that exits 0 but prints SCRIPT ERROR fails the Linux runner (0 SCRIPT ERROR invariant)."""
    runner = os.path.join(REPO, "tools/ci/run_godot_headless_ci.sh")
    args = ["bash", runner, "--only", "test_commands", "--skip-python", "-q", "--logs", str(tmp_path)]
    bad = _fake_godot(tmp_path, 'echo "SCRIPT ERROR: Invalid call."\necho "  at: x (res://x.gd:1)"\nexit 0\n')
    r = subprocess.run(args + ["--godot", bad], capture_output=True, text=True, env=dict(os.environ, XDG_DATA_HOME=str(tmp_path)))
    assert r.returncode != 0 and "1 SCRIPT ERROR" in r.stdout
    r = subprocess.run(args + ["--godot", bad, "--allow-script-errors"], capture_output=True, text=True,
                       env=dict(os.environ, XDG_DATA_HOME=str(tmp_path)))
    assert r.returncode == 0
    good = _fake_godot(tmp_path, "echo ok\nexit 0\n")
    r = subprocess.run(args + ["--godot", good], capture_output=True, text=True, env=dict(os.environ, XDG_DATA_HOME=str(tmp_path)))
    assert r.returncode == 0, r.stdout[-500:]


def test_the_runner_gives_a_suite_the_frames_it_asks_for(tmp_path):
    """run_godot_headless_ci.sh passes --fixed-fps from the suite's own usage line, and only from there."""
    sh = open(os.path.join(REPO, "tools/ci/run_godot_headless_ci.sh"), encoding="utf-8").read()
    fn = sh[sh.index("suite_fps() {"):]
    fn = fn[: fn.index("\n}\n") + 3]
    asked = {
        "test_a.gd": ("extends SceneTree\n##   godot --headless --fixed-fps 60 --path game --script res://t/test_a.gd\n", "60"),
        "test_b.gd": ("extends SceneTree\n##   godot --headless --path game --script res://t/test_b.gd\n", ""),
        "test_c.gd": ("extends SceneTree\n## test_a runs with --fixed-fps 60, this one does not\n", ""),
        "test_d.gd": ("extends SceneTree\n# --fixed-fps 30 test_d.gd\n", ""),
    }
    for name, (body, want) in asked.items():
        p = tmp_path / name
        p.write_text(body)
        got = subprocess.run(["bash", "-c", fn + '\nsuite_fps "$1"', "x", str(p)], capture_output=True, text=True)
        assert (got.returncode, got.stdout.strip()) == (0, want), name
    assert 'suite_fps "$REPO/game/' in sh and "Get-SuiteFps $Suite.Script" in open(os.path.join(REPO, "tools/ci/run_godot_headless_ci.ps1"), encoding="utf-8-sig").read()
