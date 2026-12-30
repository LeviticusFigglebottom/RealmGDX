"""member_lint on the shape that damaged the title's memory, and on its cures."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import member_lint  # noqa: E402
import op_lint  # noqa: E402

# VoxelPalette.made_of as it was until 30 December, and the craft's tasks that share one palette.
PALETTE = """class_name Pal
extends RefCounted
var groups := {}
var _roles := {}
func _init() -> void:
	groups[&"oak"] = [1]
func made_of(part: StringName) -> StringName:
	if not _roles.has(part):
		var got := StringName()
		for g: Variant in groups:
			got = StringName(String(g))
		_roles[part] = got
	return _roles[part]
"""
CRAFT = """extends RefCounted
var pal := Pal.new()
func go() -> void:
	WorkerThreadPool.add_group_task(_one, 8)
func _one(i: int) -> void:
	pal.made_of(&"beam")
"""


def bad(tmp_path, known=None, **files):
    for n, src in files.items():
        (tmp_path / (n + ".gd")).write_text(src, encoding="utf-8")
    w, _, reached, _, _ = op_lint.scan(str(tmp_path), os.path.join(op_lint.ROOT, "gdx", "extension_api.json"))
    return [x.split("  ")[1] for x in member_lint.check(str(tmp_path), w, reached, w.births, str(known or tmp_path / "none.json"))[0]]


def test_the_palette_that_noted_what_it_had_looked_up(tmp_path):
    assert bad(tmp_path, pal=PALETTE, craft=CRAFT) == ["made_of _roles"]


def test_its_cure(tmp_path):
    only_reads = PALETTE.replace("\t\t_roles[part] = got\n\treturn _roles[part]", "\t\treturn got\n\treturn _roles[part]")
    assert only_reads != PALETTE
    settle = "func settle() -> void:\n\t_roles[&\"beam\"] = &\"oak\"\n"
    assert bad(tmp_path, pal=only_reads + settle, craft=CRAFT.replace("func go() -> void:\n", "func go() -> void:\n\tpal.settle()\n")) == []


def test_under_a_lock(tmp_path):
    locked = PALETTE.replace("\tif not _roles", "\t_m.lock()\n\tif not _roles").replace("\treturn _roles[part]", "\tvar o: StringName = _roles[part]\n\t_m.unlock()\n\treturn o")
    assert bad(tmp_path, pal=locked.replace("var _roles", "var _m := Mutex.new()\nvar _roles"), craft=CRAFT) == []


def test_written_after_the_lock_is_let_go(tmp_path):
    late = PALETTE.replace("\tif not _roles", "\t_m.lock()\n\t_m.unlock()\n\tif not _roles").replace("var _roles", "var _m := Mutex.new()\nvar _roles")
    assert bad(tmp_path, pal=late, craft=CRAFT) == ["made_of _roles"]


def test_a_branch_that_unlocks_and_leaves_keeps_the_lock_for_the_rest(tmp_path):
    src = ("extends RefCounted\nvar _m := Mutex.new()\nvar q := []\nfunc go() -> void:\n\tWorkerThreadPool.add_task(_work)\nfunc _work() -> void:\n"
           "\t_m.lock()\n\tif q.is_empty():\n\t\t_m.unlock()\n\t\treturn\n\tq.pop_front()\n\t_m.unlock()\n")
    maker = "extends RefCounted\nvar a := preload(\"res://a.gd\").new()\n"
    assert bad(tmp_path, a=src, b=maker + "func f() -> void:\n\tpreload(\"res://a.gd\").new()\n") == []
    assert bad(tmp_path, a=src.replace("\t\treturn\n", "\t\tprint(1)\n"), b=maker + "func f() -> void:\n\tpreload(\"res://a.gd\").new()\n") == ["_work q"]


def test_an_object_the_task_makes_itself(tmp_path):
    own = "extends RefCounted\nfunc go() -> void:\n\tWorkerThreadPool.add_group_task(_one, 8)\nfunc _one(i: int) -> void:\n\tvar pal := Pal.new()\n\tpal.made_of(&\"beam\")\n"
    assert bad(tmp_path, pal=PALETTE, craft=own) == []


def test_a_node_is_everybodys(tmp_path):
    src = "extends Node3D\nvar seen: Dictionary = {}\nfunc go() -> void:\n\tWorkerThreadPool.add_task(_work)\nfunc _work() -> void:\n\tseen[1] = 2\n"
    assert bad(tmp_path, a=src) == ["_work seen"]
    assert bad(tmp_path, a=src.replace("_work() -> void:\n\tseen[1] = 2", "_work() -> void:\n\tvar o := {seen = 2}\n\tvar p: int = seen[1]")) == []


def test_an_inner_class(tmp_path):
    src = ("extends RefCounted\nclass Kit:\n\tvar rows := []\n\tfunc put() -> void:\n\t\trows.append(1)\nvar kit: Kit\nfunc go() -> void:\n\tkit = Kit.new()\n"
           "\tWorkerThreadPool.add_group_task(_one, 8)\nfunc _one(i: int) -> void:\n\tkit.put()\n")
    assert bad(tmp_path, a=src) == ["put rows"]


def test_answered_for(tmp_path):
    mark = "var _roles := {}      # op_lint: own ok, one task has it"
    assert bad(tmp_path, pal=PALETTE.replace("var _roles := {}", mark), craft=CRAFT) == []
    assert bad(tmp_path, pal=PALETTE.replace("var _roles := {}", mark.replace(", one task has it", "")), craft=CRAFT) == ["made_of _roles"]
    k = tmp_path / "k.json"
    k.write_text(json.dumps({"judged": {"pal.gd::made_of _roles": "why"}, "unread": []}), encoding="utf-8")
    assert bad(tmp_path, k, pal=PALETTE, craft=CRAFT) == []
