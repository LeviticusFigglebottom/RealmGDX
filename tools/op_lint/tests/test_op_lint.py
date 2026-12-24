"""op_lint against what the engine itself does: every case here was put to Godot by tools/perf/operator_race (24 threads at
2000 new operators at once); "open" ones crashed it, "closed" ones ran 60 to 300 rounds."""
import json
import os
import subprocess
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(os.path.dirname(HERE), "op_lint.py")
sys.path.insert(0, os.path.dirname(HERE))
import op_lint  # noqa: E402

OPEN = {
    "untyped parameters": "func f(a, b):\n\treturn a + b",
    "item of a dictionary": "func f(d: Dictionary) -> bool:\n\treturn d[1] == 2",
    "compound on an item": "func f(d: Dictionary) -> void:\n\td[1] += 1",
    "match on a value of no type": "func f(v: Variant) -> void:\n\tmatch v:\n\t\t3: pass",
    "get of a typed dictionary": "func f(d: Dictionary[int, int]) -> bool:\n\treturn d.get(1) == 2",
    "back of a typed list": "func f(l: Array[int]) -> bool:\n\treturn l.back() == 2",
    "max": "func f(a: int) -> int:\n\treturn max(a, 1) + 1",
    "var without a type": "func f(a: int) -> int:\n\tvar w = 5\n\treturn w + a",
    "member without a type": "var weak = 5\nfunc f(a: int) -> int:\n\treturn weak + a",
    "a function that does not say what it returns": "func loose():\n\treturn 5\nfunc f(a: int) -> int:\n\treturn loose() + a",
    "mixed ternary": "func f(a: int) -> float:\n\treturn (a if a > 1 else 0.5) + 1.0",
    "not": "func f(v: Variant) -> bool:\n\treturn not v",
    "minus": "func f(v: Variant) -> int:\n\treturn -v",
    "object and null": "func f(o: RefCounted) -> bool:\n\treturn o == null",
    "not an object": "func f(o: RefCounted) -> bool:\n\treturn not o",
    "in a list": "func f(v: Variant) -> bool:\n\treturn v in [1, 2]",
    "text formatting of anything": "func f(v: Variant) -> String:\n\treturn \"%s\" % v",
    "in a dictionary": "func f(v: Variant, d: Dictionary) -> bool:\n\treturn v in d",
    "keys of a dictionary": "func f(d: Dictionary) -> int:\n\tvar s := 0\n\tfor k in d:\n\t\tif k == 1:\n\t\t\ts += 1\n\treturn s",
    "in a lambda, over lines": "func f(l: Array) -> void:\n\tl.sort_custom(func(p: Array, q: Array) -> bool:\n\t\tvar x := 1\n\t\treturn p[0] < q[0])\n\tpass",
}
CLOSED = {
    "typed parameters": "func f(a: int, b: int) -> int:\n\treturn a + b",
    "decimal division, posmod": "func f(a: float, b: int) -> float:\n\treturn a / b + posmod(b, 3)",
    "is there an object": "func f(o: RefCounted) -> bool:\n\tif o:\n\t\treturn true\n\treturn is_instance_valid(o) or is_same(o, null)",
    "two empty values": "func f() -> bool:\n\treturn null == null",
    "item of a typed list": "func f(l: Array[int], p: PackedInt32Array) -> int:\n\treturn l[0] + p[1]",
    "item of a typed dictionary": "func f(d: Dictionary[int, int]) -> bool:\n\treturn d[1] == 2",
    "maxi": "func f(a: int) -> int:\n\treturn maxi(a, 1) + 1",
    "inferred": "func f(a: int) -> int:\n\tvar w := 5\n\treturn w + a",
    "casts": "func f(v: Variant, a: int) -> int:\n\treturn int(v) + (v as int) + a",
    "parts of a vector": "func f(p: Vector3) -> float:\n\treturn p.x + p[1]",
    "a constant dictionary": "const D := {k = 2, lo = Vector3i(1, 2, 3)}\nfunc f(a: int) -> int:\n\treturn D.lo.y + a + D.k",
    "text formatting": "func f(v: Variant) -> String:\n\treturn \"%s\" % str(v)",
    "has": "func f(v: Variant) -> bool:\n\treturn [1, 2].has(v)",
    "a function that says what it returns": "func tight() -> int:\n\treturn 5\nfunc f(a: int) -> int:\n\treturn tight() + a",
    "and, or": "func f(v: Variant, a: int) -> bool:\n\treturn v and a",
}


def count(tmp_path, body, start="f"):
    params = body[body.index("func f(") + 7:].split(")")[0]
    nulls = ", ".join("null" for _ in params.split(",")) if params else ""
    src = "extends RefCounted\n%s\nfunc go() -> void:\n\tWorkerThreadPool.add_task(func() -> void: %s(%s), true)\n" % (body, start, nulls)
    (tmp_path / "a.gd").write_text(src, encoding="utf-8")
    w, hits, reached, n, blind = op_lint.scan(str(tmp_path), os.path.join(op_lint.ROOT, "gdx", "extension_api.json"))
    assert not w.errors and n == 1 and not blind
    return sum(len(v) for v in hits.values())


@pytest.mark.parametrize("name", OPEN)
def test_open(tmp_path, name):
    assert count(tmp_path, OPEN[name]) >= 1


@pytest.mark.parametrize("name", CLOSED)
def test_closed(tmp_path, name):
    assert count(tmp_path, CLOSED[name]) == 0


def test_whole_number_division_is_counted_apart(tmp_path):
    """Typed or not, a release build caches them (a debug build does not): only a warmed first run or the patched template helps."""
    body = "extends RefCounted\nfunc f(a: int, v: Vector2i) -> int:\n\ta /= 2\n\treturn a / 2 + a % 3 + (v / 2).x\nfunc go() -> void:\n\tWorkerThreadPool.add_task(f.bind(1, Vector2i.ONE))\n"
    (tmp_path / "a.gd").write_text(body, encoding="utf-8")
    _, hits, *_ = op_lint.scan(str(tmp_path), os.path.join(op_lint.ROOT, "gdx", "extension_api.json"))
    kinds = [h[2] for v in hits.values() for h in v]
    assert len(kinds) == 4 and all(k.endswith(" whole") for k in kinds)


def test_only_what_workers_reach(tmp_path):
    (tmp_path / "a.gd").write_text("extends Node\nfunc main_only(a, b):\n\treturn a + b\nfunc go() -> void:\n\tpass\n", encoding="utf-8")
    _, hits, reached, n, _ = op_lint.scan(str(tmp_path), os.path.join(op_lint.ROOT, "gdx", "extension_api.json"))
    assert n == 0 and not hits


def test_through_another_class_a_bound_method_and_an_override(tmp_path):
    (tmp_path / "b.gd").write_text("class_name Base\nextends RefCounted\nfunc work(d: Dictionary) -> void:\n\tpass\n", encoding="utf-8")
    (tmp_path / "c.gd").write_text("class_name Kid\nextends Base\nfunc work(d: Dictionary) -> void:\n\td.n += 1\n", encoding="utf-8")
    (tmp_path / "a.gd").write_text("extends Node\nvar b: Base\nfunc run(k: int) -> void:\n\tb.work({})\nfunc go() -> void:\n\tWorkerThreadPool.add_group_task(run.bind(1), 4)\n", encoding="utf-8")
    _, hits, _, _, _ = op_lint.scan(str(tmp_path), os.path.join(op_lint.ROOT, "gdx", "extension_api.json"))
    assert list(hits) == ["c.gd::work"]


def test_a_name_put_together_leads_to_all_it_may_mean(tmp_path):
    """The scenic forms are called by call(StringName("_f_" + id)): not one of them was looked at."""
    (tmp_path / "b.gd").write_text("extends RefCounted\nfunc _f_one(d: Dictionary) -> void:\n\td.n += 1\nfunc _g(d: Dictionary) -> void:\n\td.n += 1\n", encoding="utf-8")
    (tmp_path / "a.gd").write_text("extends RefCounted\nfunc run(id: String) -> void:\n\tcall(StringName(\"_f_\" + id))\nfunc go() -> void:\n\tWorkerThreadPool.add_task(run.bind(\"one\"))\n", encoding="utf-8")
    _, hits, *_ = op_lint.scan(str(tmp_path), os.path.join(op_lint.ROOT, "gdx", "extension_api.json"))
    assert list(hits) == ["b.gd::_f_one"]


def test_a_namesake_that_takes_other_values_is_not_meant(tmp_path):
    """MatterRegion's sim.discharge(cell, power, s) once led to ValleyService.discharge(slot), and through it to half the game."""
    (tmp_path / "b.gd").write_text("class_name Other\nextends RefCounted\nfunc work(d: Dictionary) -> void:\n\td.n += 1\n", encoding="utf-8")
    src = "extends Node\nvar b: Variant\nfunc run() -> void:\n\tb.work(%s)\nfunc go() -> void:\n\tWorkerThreadPool.add_task(run)\n"
    for args, found in (("{}", ["b.gd::work"]), ("{}, 1", []), ("", [])):
        (tmp_path / "a.gd").write_text(src % args, encoding="utf-8")
        _, hits, _, _, _ = op_lint.scan(str(tmp_path), os.path.join(op_lint.ROOT, "gdx", "extension_api.json"))
        assert list(hits) == found, args


def test_the_name_of_a_signal_is_no_call(tmp_path):
    body = "signal ready_now\nfunc ready_now_(d: Dictionary) -> void:\n\td.n += 1\nfunc f() -> void:\n\t%s.call_deferred(&\"ready_now_\")"
    assert count(tmp_path, body % "emit_signal") == 0
    assert count(tmp_path, body % "self") == 1


def test_the_baseline_may_only_shrink(tmp_path):
    base = tmp_path / "base.json"
    g = tmp_path / "g"
    g.mkdir()
    one = "extends Node\nfunc f(d: Dictionary) -> void:\n\td.n += 1\n%sfunc go() -> void:\n\tvar id := WorkerThreadPool.add_task(f.bind({}))\n"

    def run(*args):
        return subprocess.run([sys.executable, TOOL, "--root", str(g), "--baseline", str(base), *args], capture_output=True, text=True)

    (g / "a.gd").write_text(one % "", encoding="utf-8")
    assert run().returncode == 1                       # nothing is allowed that no baseline holds
    assert run("--first").returncode == 0 and run().returncode == 0
    (g / "a.gd").write_text(one % "\td.m += 1\n", encoding="utf-8")
    r = run()
    assert r.returncode == 1 and "a.gd:4" in r.stdout
    assert run("--update").returncode == 1 and json.loads(base.read_text())["total"] == 1
    (g / "a.gd").write_text((one % "").replace("d.n += 1", "d.n = int(d.n) + 1"), encoding="utf-8")
    assert run("--update").returncode == 0 and json.loads(base.read_text())["total"] == 0


def test_cold_starts_are_listed_until_marked(tmp_path):
    g = tmp_path / "g"
    g.mkdir()
    src = "extends Node\nfunc h(i: int) -> int:\n\treturn i / 3\nfunc f(i: int) -> void:\n\th(i)\nfunc plain() -> void:\n\tpass\nfunc go() -> void:\n%s\tWorkerThreadPool.add_group_task(f, 9)\n\tWorkerThreadPool.add_task(plain)\n"

    def cold():
        return subprocess.run([sys.executable, TOOL, "--root", str(g), "--cold"], capture_output=True, text=True).stdout

    (g / "a.gd").write_text(src % "", encoding="utf-8")
    out = cold()
    assert "1 of them are not warmed (1 are group tasks" in out and "a.gd:9" in out and "plain" not in out      # through a call; not a task without any
    (g / "a.gd").write_text(src % "\t# op_lint: warmed by _ready\n", encoding="utf-8")
    assert "0 of them are not warmed" in cold() and "warmed by _ready" in cold()


def test_match_on_a_name_is_open_whatever_its_type(tmp_path):
    """PT_EXPRESSION in gdscript_compiler.cpp: the pattern's type sits in a temporary of no type. Found by a crash, not by reading."""
    g = tmp_path / "g"
    g.mkdir()
    src = "extends Node\nconst A := 1\nfunc f(i: int) -> void:\n\tmatch i:\n\t\t%s:\n\t\t\tpass\n\t\t_:\n\t\t\tpass\nfunc go() -> void:\n\tvar id := WorkerThreadPool.add_task(f.bind(1))\n"

    def run():
        return subprocess.run([sys.executable, TOOL, "--root", str(g), "--baseline", str(tmp_path / "none.json")], capture_output=True, text=True)

    for pattern, code in (("A", 1), ("TYPE_INT", 1), ("-1", 1), ("1", 0), ("1, 2", 0)):
        (g / "a.gd").write_text(src % pattern, encoding="utf-8")
        assert run().returncode == code, pattern


ASKS = {
    "a mesh's arrays": "func f(m: ArrayMesh) -> void:\n\tvar a := m.surface_get_arrays(0)",
    "a mesh of no known type": "func f(d: Dictionary) -> void:\n\tvar a: Array = d[1].surface_get_arrays(0)",
    "through another function": "func g(m: Mesh) -> PackedVector3Array:\n\treturn m.get_faces()\nfunc f(m: Mesh) -> void:\n\tvar a := g(m)",
    "a shape from a mesh": "func f(m: BoxMesh) -> void:\n\tvar s := m.create_trimesh_shape()",
    "a body from an instance": "func f(m: MeshInstance3D) -> void:\n\tm.create_trimesh_collision()",
    "a mesh into a surface tool": "func f(m: Mesh) -> void:\n\tvar s := SurfaceTool.new()\n\ts.append_from(m, 0, Transform3D())",
    "a texture's image": "func f(t: ImageTexture) -> void:\n\tvar i := t.get_image()",
    "a multimesh's row": "func f(m: MultiMesh) -> void:\n\tvar x := m.get_instance_transform(0)",
    "a multimesh's rows": "func f(m: MultiMesh) -> void:\n\tvar x := m.buffer",
    "the server itself": "func f(r: RID) -> void:\n\tvar x := RenderingServer.mesh_get_surface(r, 0)",
    "the server's texture": "func f(r: RID) -> void:\n\tvar x := RenderingServer.texture_2d_get(r)",
}
SILENT = {
    "making a mesh": "func f(a: Array) -> void:\n\tvar m := ArrayMesh.new()\n\tm.add_surface_from_arrays(3, a)\n\tvar b := m.get_aabb()",
    "a shape's own faces": "func f(s: ConcavePolygonShape3D) -> void:\n\tvar a := s.get_faces()",
    "an image's bytes": "func f(i: Image) -> void:\n\tvar a := i.get_data()",
    "a multimesh filled": "func f(m: MultiMesh, b: PackedFloat32Array) -> void:\n\tm.buffer = b\n\tm.set_instance_transform(0, Transform3D())",
    "the arrays of a box": "func f(b: BoxMesh) -> void:\n\tvar a := b.get_mesh_arrays()",
    "the layout of a format": "func f(n: int) -> void:\n\tvar a := RenderingServer.mesh_surface_get_format_index_stride(n, n)",
    "making things on the server": "func f() -> void:\n\tvar r := RenderingServer.mesh_create()\n\tRenderingServer.free_rid(r)",
}


def lint(root, body, start="f"):
    (root / "a.gd").write_text("extends Node\n%s\nfunc go() -> void:\n\tvar id := WorkerThreadPool.add_task(%s)\n" % (body, start), encoding="utf-8")
    return subprocess.run([sys.executable, TOOL, "--root", str(root), "--baseline", str(root / "none.json")], capture_output=True, text=True)


@pytest.mark.parametrize("name", ASKS)
def test_a_worker_asks_the_renderer(tmp_path, name):
    """The main thread alone answers; it hung for ever when it was waiting for that worker (test_person_foe, 2026-12-22)."""
    r = lint(tmp_path, ASKS[name])
    assert r.returncode == 1 and "READS BACK  a.gd:" in r.stdout
    assert "READS BACK" not in lint(tmp_path, ASKS[name] + "\nfunc idle() -> void:\n\tpass", "idle").stdout      # on the main thread it may


@pytest.mark.parametrize("name", SILENT)
def test_a_worker_asks_nothing(tmp_path, name):
    assert "READS BACK" not in lint(tmp_path, SILENT[name]).stdout


def test_a_job_made_from_another(tmp_path):
    """The task is the parent's run; the one that runs may be the child's (FigureModel.ArmJob)."""
    body = "class Job extends RefCounted:\n\tfunc run() -> void:\n\t\tpass\nclass Arms extends Job:\n\tvar m: Mesh\n\tfunc run() -> void:\n\t\tvar a := m.surface_get_arrays(0)\nvar j: Job"
    assert "READS BACK  a.gd:8" in lint(tmp_path, body, "j.run").stdout


def test_a_task_nobody_keeps_the_id_of(tmp_path):
    g = tmp_path / "g"
    (g / "tests").mkdir(parents=True)
    src = "extends Node\nfunc f() -> void:\n\tpass\nfunc go() -> void:\n\t%sWorkerThreadPool.add_task(f)\n"

    def run():
        return subprocess.run([sys.executable, TOOL, "--root", str(g), "--baseline", str(tmp_path / "none.json")], capture_output=True, text=True)

    (g / "tests" / "t.gd").write_text(src % "", encoding="utf-8")
    (g / "a.gd").write_text(src % "var id := ", encoding="utf-8")
    assert run().returncode == 0
    (g / "a.gd").write_text(src % "", encoding="utf-8")
    r = run()
    assert r.returncode == 1 and "UNCLAIMED a.gd:5" in r.stdout
