"""Tests for tools/determinism_lint/raw_rng_lint.py. No conftest.py."""
from __future__ import annotations

import importlib.util
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
_spec = importlib.util.spec_from_file_location("raw_rng_lint_under_test", os.path.join(TOOL, "raw_rng_lint.py"))
rl = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = rl
_spec.loader.exec_module(rl)


def kinds(text):
    return [(n, k) for n, k, _, _ in rl.scan_text(text)]


def test_global_calls_and_array_helpers():
    src = "func f():\n\tvar a := randf()\n\tvar b := randi_range(1, 3)\n\tx.shuffle()\n\ty.pick_random()\n\trandomize()\n"
    assert kinds(src) == [(2, "global"), (3, "global"), (4, "global"), (5, "global"), (6, "global")]


def test_comments_strings_methods_and_declarations_ignored():
    src = "# randf()\nfunc seed(v):\n\tprint(\"randf()\")\n\tvar r := RealmRng.draw_f01(1, 2, 3, 4, 5)\n\tobj.randf_range(0, 1)\n"
    assert kinds(src) == []


def test_unseeded_and_seeded_generators():
    src = ("var a := RandomNumberGenerator.new()\nvar b := RandomNumberGenerator.new()\n"
           "func _ready():\n\tb.seed = 7\n\tvar x := a.randf()\n\tvar y := b.randf_range(0, 1)\n")
    got = kinds(src)
    assert (1, "unseeded") in got and (6, "seeded") in got
    assert not any(k == "unseeded" and n == 2 for n, k in got)
    assert not any(k == "seeded" and n == 5 for n, k in got)


def test_state_counts_as_seeded():
    src = "func f():\n\tvar r := RandomNumberGenerator.new()\n\tr.state = 99\n\treturn r.randi()\n"
    assert kinds(src) == [(4, "seeded")]


def write(root, rel, text):
    p = root / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text)


def test_ratchet(tmp_path, capsys):
    write(tmp_path, "game/a.gd", "func f():\n\treturn randf()\n")
    write(tmp_path, "game/tests/test_a.gd", "func f():\n\treturn randf()\n")
    b = tmp_path / "base.json"
    b.write_text(json.dumps({"doc": "t", "files": {"game/a.gd": {"global": 1}, "game/gone.gd": {"unseeded": 1}}}))
    args = ["--root", str(tmp_path), "--baseline", str(b)]
    assert rl.main(args + ["check"]) == 0
    assert "R02 game/gone.gd" in capsys.readouterr().out
    assert rl.main(args + ["shrink"]) == 0
    assert json.loads(b.read_text())["files"] == {"game/a.gd": {"global": 1}}
    write(tmp_path, "game/a.gd", "func f():\n\treturn randf() + randi()\n")
    assert rl.main(args + ["check"]) == 1
    assert "R01 game/a.gd: 2 global" in capsys.readouterr().out
    assert rl.main(args + ["shrink"]) == 1


def test_report(tmp_path):
    write(tmp_path, "game/actors/critters/x.gd", "func f():\n\treturn randf()\n")
    md = rl.report_md(rl.scan(tmp_path))
    assert "| `game/actors/critters` | 1 | 0 | 0 |" in md and "| `game/actors/critters/x.gd` | 2 | `f` | global |" in md


def test_repo_passes_its_own_baseline():
    assert rl.main(["check"]) == 0


def test_one_planted_call_turns_the_gate_red(tmp_path):
    """SPEC_LEDGER P105: the gate as CI writes it, over real files of the simulation, the world's making and the content,
    with the repository's own baseline: green as they are, red with one raw call planted in any of them."""
    import re
    import shutil
    import subprocess

    sh = (rl.ROOT / "tools/ci/data_tools_ci.sh").read_text(encoding="utf-8")
    line = re.search(r'^gate "raw_rng_lint check"\s+\$PY (.+)$', sh, re.M)
    assert line, "the gate is gone from tools/ci/data_tools_ci.sh"
    words = line[1].split()
    assert words == ["-I", "-B", "tools/determinism_lint/raw_rng_lint.py", "check"]
    real = [sorted((rl.ROOT / "game" / d).rglob("*.gd"))[0].relative_to(rl.ROOT) for d in ("people", "world/worldgen", "world/stories")]
    for rel in real:
        (tmp_path / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(rl.ROOT / rel, tmp_path / rel)

    def gate():
        return subprocess.run([sys.executable, *words[:3], "--root", str(tmp_path), *words[3:]], cwd=rl.ROOT, capture_output=True, text=True)

    assert gate().returncode == 0
    for rel in real:
        whole = (tmp_path / rel).read_text(encoding="utf-8")
        (tmp_path / rel).write_text(whole + "\n\nfunc planted() -> float:\n\treturn randf()\n", encoding="utf-8")
        red = gate()
        assert red.returncode == 1 and f"R01 {rel.as_posix()}: 1 global" in red.stdout, red.stdout
        (tmp_path / rel).write_text(whole, encoding="utf-8")
    assert gate().returncode == 0
