"""Tests for tools/integration_map/integration_map.py on small fake spike trees (tmp_path)."""
import json
import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import integration_map as im  # noqa: E402

PROJECT = "config_version=5\r\n\r\n[application]\r\n\r\nconfig/name=\"{name}\"\r\n{main}"

GAME_OPS = '''class_name CommandOps
extends RefCounted
enum Route { SIM, BUBBLE }
const BUILTIN := {
	&"move":        {"route": Route.BUBBLE, "req": ["dir"]},     # args: dir
	&"buy":         {"route": Route.SIM, "req": ["item"]},
	&"rest":        {"route": Route.SIM, "req": []},
}
static func register(name: StringName, route: Route, req: Array = [], types: Dictionary = {}) -> bool:
	return true
'''

PALETTE_A = "class_name VoxelPalette\nextends RefCounted\nvar groups := {}\n"
PALETTE_B = "class_name VoxelPalette\nextends RefCounted\nvar groups := {}\nfunc apply_biome_tint(b) -> void:\n\tpass\n"

SURFACES = '''class_name ValleySurfaces
extends RefCounted
## Reads data/quests/ignored_in_comment.json only in this comment.
var _log: Dictionary = {}  # player_slot -> entries

static func _register_ops() -> void:
	for op_spec: Array in [
		[&"market_buy",   ["good", "qty"], {}],
		[&"sleep_rest",   [],              {}],
	]:
		CommandOps.register(op_spec[0], CommandOps.Route.SIM, op_spec[1], op_spec[2])
	CommandOps.register(&"swim", CommandOps.Route.BUBBLE, ["vertical"])


func load_kinds() -> Dictionary:
	var a := _read(DataRoot.dir().path_join("quests/kinds.json"))
	var b := _read("combat/%s.json" % "weapons")
	return a


func save_snapshot(player_slot: int) -> String:
	return JSON.stringify({"slot": player_slot, "log": _log.get(player_slot, [])})


func load_snapshot(text: String) -> void:
	pass


func to_dict() -> Dictionary:
	return {"format": "realm-m4-surfaces", "version": 1}


static func from_dict(d: Dictionary) -> ValleySurfaces:
	return ValleySurfaces.new()
'''

LEDGER = '''class_name ItemLedger
extends RefCounted
const VALID_FORGE_VERBS := ["temper", "quench"]

func submit_command(player_slot: int, kind: String, args: Dictionary = {}) -> Dictionary:
	var res: Dictionary
	match kind:
		"forge_item":
			res = {}
		"equip_item":
			res = {}
	if kind in VALID_FORGE_VERBS:
		res = {}
	return res

func helper(kind: String) -> void:
	match kind:
		"not_a_command":
			pass
'''

SWIM_M5 = '''class_name SwimRules
extends RefCounted
func _init() -> void:
	CommandOps.register(&"swim", CommandOps.Route.BUBBLE, ["depth", "vertical"])
'''

GDEXT = '''[configuration]
entry_symbol = "realm_voxel_init"
compatibility_minimum = "4.8"

[libraries]
windows.debug.x86_64 = "res://bin/realm_voxel.windows.template_debug.x86_64.dll"
windows.release.x86_64 = "res://bin/realm_voxel.windows.template_release.x86_64.dll"
'''


def w(root, rel, text, binary=False):
    p = os.path.join(root, *rel.split("/"))
    os.makedirs(os.path.dirname(p), exist_ok=True)
    if binary:
        with open(p, "wb") as f:
            f.write(text)
    else:
        with open(p, "w", encoding="utf-8", newline="") as f:
            f.write(text)
    return p


def make_tree(root):
    root = str(root)
    w(root, "data/quests/kinds.json", "{}")
    w(root, "data/combat/weapons.json", "{}")
    w(root, "data/config/schema.json", "{}")
    # game/ (the target)
    w(root, "game/project.godot", PROJECT.format(name="Realm", main='run/main_scene="res://scenes/inn.tscn"\r\n'))
    w(root, "game/core/commands/command_ops.gd", GAME_OPS)
    w(root, "game/world/voxel_palette.gd", PALETTE_A)
    w(root, "game/core/commands/tests/test_commands.gd", "extends SceneTree\n")
    # spikes/m4_valley: copies of game modules plus its own surfaces
    w(root, "spikes/m4_valley/project.godot", PROJECT.format(name="M4", main=""))
    w(root, "spikes/m4_valley/core/commands/command_ops.gd", GAME_OPS)
    w(root, "spikes/m4_valley/world/voxel_palette.gd", PALETTE_A)
    w(root, "spikes/m4_valley/surfaces/valley_surfaces.gd", SURFACES)
    w(root, "spikes/m4_valley/tests/test_m4_valley.gd", "class_name TestOnly\nextends SceneTree\n")
    w(root, "spikes/m4_valley/realm_voxel.gdextension", GDEXT)
    w(root, "spikes/m4_valley/bin/realm_voxel.windows.template_debug.x86_64.dll", b"MZ\x00fake", binary=True)
    w(root, "spikes/m4_valley/tools/capture_sheet.gd", "class_name CaptureSheet\nextends SceneTree\n")
    w(root, "spikes/m4_valley/.godot/global_script_class_cache.cfg", "class_name Cached\n")
    w(root, "spikes/m4_valley/.godot/ghost.gd", "class_name Ghost\n")
    # spikes/m5_crafting: drifted palette, string dispatcher, its own swim
    w(root, "spikes/m5_crafting/project.godot", PROJECT.format(name="M5", main=""))
    w(root, "spikes/m5_crafting/world/voxel_palette.gd", PALETTE_B)
    w(root, "spikes/m5_crafting/crafting/item_ledger.gd", LEDGER)
    w(root, "spikes/m5_crafting/surfaces/swim_rules.gd", SWIM_M5)
    # a folder without project.godot is not a project
    w(root, "spikes/notes/readme.gd", "class_name NotAProject\n")
    return root


def proj(inv, name):
    return next(p for p in inv["projects"] if p["project"] == name)


@pytest.fixture
def tree(tmp_path):
    return make_tree(tmp_path / "repo")


# ---------------------------------------------------------------- inventory extraction
def test_projects_found(tree):
    inv = im.build_inventory(tree)
    assert [p["project"] for p in inv["projects"]] == ["game", "spikes/m4_valley", "spikes/m5_crafting"]
    assert inv["totals"]["spikes"] == 2
    assert proj(inv, "game")["main_scene"] == "res://scenes/inn.tscn"
    assert proj(inv, "spikes/m4_valley")["milestone"] == "M4"


def test_class_names_skip_tests_and_godot_cache(tree):
    inv = im.build_inventory(tree)
    names = [c["name"] for c in proj(inv, "spikes/m4_valley")["classes"]]
    assert names == ["CaptureSheet", "CommandOps", "ValleySurfaces", "VoxelPalette"]
    assert "TestOnly" not in inv["spike_classes"]
    assert "Ghost" not in inv["spike_classes"] and "NotAProject" not in inv["spike_classes"]
    assert inv["spike_classes"] == ["CaptureSheet", "CommandOps", "ItemLedger", "SwimRules", "ValleySurfaces",
                                    "VoxelPalette"]
    assert proj(inv, "spikes/m4_valley")["new_classes"] == ["CaptureSheet", "ValleySurfaces"]


def test_test_suites_counted_separately(tree):
    inv = im.build_inventory(tree)
    assert proj(inv, "spikes/m4_valley")["tests"] == ["tests/test_m4_valley.gd"]
    assert proj(inv, "game")["tests"] == ["core/commands/tests/test_commands.gd"]
    assert inv["totals"]["test_suites"] == 1


def test_commands_builtin_register_and_lists(tree):
    inv = im.build_inventory(tree)
    cmds = proj(inv, "spikes/m4_valley")["commands"]
    got = {(c["name"], c["kind"]) for c in cmds}
    assert {("move", "builtin"), ("buy", "builtin"), ("rest", "builtin")} <= got
    assert ("market_buy", "register-list") in got and ("sleep_rest", "register-list") in got
    assert ("swim", "register") in got
    mb = next(c for c in cmds if c["name"] == "market_buy")
    assert mb["sig"] == "good,qty" and mb["route"] == "SIM"
    mv = next(c for c in cmds if c["name"] == "move")
    assert mv["sig"] == "dir" and mv["route"] == "BUBBLE"


def test_commands_string_dispatch(tree):
    inv = im.build_inventory(tree)
    cmds = {c["name"]: c for c in proj(inv, "spikes/m5_crafting")["commands"]}
    assert {"forge_item", "equip_item", "temper", "quench"} <= set(cmds)
    assert "not_a_command" not in cmds
    assert cmds["forge_item"]["kind"] == "dispatch" and cmds["forge_item"]["sig"] == "submit_command()"


def test_data_paths(tree):
    inv = im.build_inventory(tree)
    data = proj(inv, "spikes/m4_valley")["data"]
    assert "quests/kinds.json" in data
    assert "combat/" in data  # "combat/%s.json" templated read
    assert not any("ignored_in_comment" in d for d in data)


def test_save_entries_and_formats(tree):
    inv = im.build_inventory(tree)
    p = proj(inv, "spikes/m4_valley")
    entries = {e.split(":")[1] for e in p["save_entries"]}
    assert {"save_snapshot", "load_snapshot", "to_dict", "from_dict", "load_kinds"} <= entries
    kinds = {(f["kind"], f["owner"]) for f in p["save_formats"]}
    assert ("json-snapshot", "ValleySurfaces") in kinds
    assert ("tag:realm-m4-surfaces", "ValleySurfaces") in kinds
    assert p["dict_roundtrips"] == ["ValleySurfaces"]


def test_player_slot_markers(tree):
    inv = im.build_inventory(tree)
    p = proj(inv, "spikes/m4_valley")
    assert p["slot_refs"] == 4 and p["slot_files"] == 1
    assert proj(inv, "spikes/m5_crafting")["slot_refs"] == 1


def test_per_slot_methods(tree):
    inv = im.build_inventory(tree)
    assert proj(inv, "spikes/m4_valley")["slot_api"] == ["surfaces/valley_surfaces.gd:save_snapshot"]
    assert proj(inv, "spikes/m5_crafting")["slot_api"] == ["crafting/item_ledger.gd:submit_command"]


def test_extensions_and_libraries(tree):
    inv = im.build_inventory(tree)
    p = proj(inv, "spikes/m4_valley")
    ext = p["extensions"][0]
    assert ext["entry_symbol"] == "realm_voxel_init"
    assert ext["libraries"]["windows.debug.x86_64"]["present"] is True
    assert ext["libraries"]["windows.release.x86_64"]["present"] is False
    assert len(p["libraries"]) == 1 and len(p["libraries"][0]["sha"]) == 12
    assert p["dll_builds"][0].startswith("realm_voxel@")
    assert proj(inv, "spikes/m5_crafting")["dll_builds"] == []


def test_shared_core_and_needs(tree):
    inv = im.build_inventory(tree)
    core = {r["module"]: r for r in inv["core_copies"]}
    assert core["voxel_palette"]["copies"] == 3 and core["voxel_palette"]["versions"] == 2
    assert core["command_ops"]["copies"] == 2 and core["command_ops"]["versions"] == 1
    assert proj(inv, "spikes/m4_valley")["shared_needs"] == {"core/commands": ["CommandOps"], "world": ["VoxelPalette"]}


# ---------------------------------------------------------------- clash detection
def test_command_clash_and_overlaps(tree):
    inv = im.build_inventory(tree)
    clashes = {c["name"]: c for c in inv["command_clashes"]}
    assert "swim" in clashes
    assert "different argument shape" in clashes["swim"]["reasons"]
    assert "move" not in clashes and "buy" not in clashes  # identical copies of game's BUILTIN
    overlaps = {c["name"]: c["kind"] for c in inv["command_overlaps"]}
    assert overlaps.get("market_buy") == "overlaps buy"
    assert overlaps.get("sleep_rest") == "overlaps rest"
    assert overlaps.get("equip_item") is None  # no 'equip' command anywhere in this tree


def test_class_clash_drifted_vs_identical(tree):
    inv = im.build_inventory(tree)
    cc = {c["name"]: c for c in inv["class_clashes"]}
    assert cc["VoxelPalette"]["status"] == "drifted" and cc["VoxelPalette"]["versions"] == 2
    assert cc["CommandOps"]["status"] == "identical copies"
    assert inv["totals"]["class_name_clashes"] == 1
    table = im.render_clashes(inv)
    assert "| `VoxelPalette` | 2 | game, m4_valley, m5_crafting* |" in table


def test_class_defined_twice_in_one_project(tree):
    w(tree, "spikes/m5_crafting/crafting/item_ledger_old.gd", "class_name ItemLedger\nextends RefCounted\n")
    inv = im.build_inventory(tree)
    dup = [c for c in inv["class_clashes"] if c["status"] == "defined twice in one project"]
    assert [c["name"] for c in dup] == ["ItemLedger"]


# ---------------------------------------------------------------- draft targets
def test_draft_targets(tree):
    inv = im.build_inventory(tree)
    rows = {r["name"]: r for r in im.class_rows(inv)}
    assert rows["VoxelPalette"]["target"] == "game/world/voxel_palette.gd"
    assert rows["CaptureSheet"]["target"] == im.TEST_PROJECT
    assert rows["ValleySurfaces"]["target"] == "game/surfaces/valley_surfaces.gd"
    assert rows["ItemLedger"]["target"] == "game/crafting/item_ledger.gd"
    assert rows["VoxelPalette"]["status"].startswith("in game; 1 drifted")


# ---------------------------------------------------------------- --check
def write_doc(tree, tmp_path, mutate=None):
    sec = tmp_path / "sections.md"
    assert im.main(["--root", tree, "--emit-sections", str(sec), "--quiet"]) == 0
    text = "# Plan\n\nprose\n\n" + sec.read_text(encoding="utf-8")
    if mutate:
        text = mutate(text)
    doc = tmp_path / "PLAN.md"
    doc.write_text(text, encoding="utf-8")
    return str(doc)


def test_check_ok(tree, tmp_path, capsys):
    doc = write_doc(tree, tmp_path)
    assert im.main(["--root", tree, "--check", doc]) == 0
    out = capsys.readouterr().out
    assert "check: OK" in out and "stale" not in out


def test_check_missing_class(tree, tmp_path, capsys):
    doc = write_doc(tree, tmp_path, lambda t: "\n".join(l for l in t.split("\n") if not l.startswith("| `ItemLedger`")))
    assert im.main(["--root", tree, "--check", doc]) == 1
    assert "MISSING: missing class_name: ItemLedger" in capsys.readouterr().out


def test_check_missing_spike(tree, tmp_path, capsys):
    doc = write_doc(tree, tmp_path,
                    lambda t: "\n".join(l for l in t.split("\n") if not l.startswith("| `spikes/m5_crafting`")))
    assert im.main(["--root", tree, "--check", doc]) == 1
    assert "missing project: spikes/m5_crafting" in capsys.readouterr().out


def test_check_missing_game_row(tree, tmp_path, capsys):
    doc = write_doc(tree, tmp_path, lambda t: "\n".join(l for l in t.split("\n") if not l.startswith("| `game`")))
    assert im.main(["--root", tree, "--check", doc]) == 1
    assert "missing project: game" in capsys.readouterr().out


def test_check_duplicate_class(tree, tmp_path, capsys):
    def dup(t):
        line = next(l for l in t.split("\n") if l.startswith("| `SwimRules`"))
        return t.replace(line, line + "\n" + line.replace("swim_rules.gd", "swim2.gd"))
    doc = write_doc(tree, tmp_path, dup)
    assert im.main(["--root", tree, "--check", doc]) == 1
    assert "class_name mapped 2 times: SwimRules" in capsys.readouterr().out


def test_check_bad_target_and_missing_markers(tree, tmp_path, capsys):
    doc = write_doc(tree, tmp_path, lambda t: t.replace("`game/crafting/item_ledger.gd`", "somewhere/else"))
    assert im.main(["--root", tree, "--check", doc]) == 1
    assert "bad target for ItemLedger" in capsys.readouterr().out
    bare = tmp_path / "bare.md"
    bare.write_text("# nothing here\n", encoding="utf-8")
    assert im.main(["--root", tree, "--check", str(bare)]) == 1
    assert "markers not found" in capsys.readouterr().out


def test_check_new_spike_class_fails_then_merge_keeps_choices(tree, tmp_path, capsys):
    doc = write_doc(tree, tmp_path, lambda t: t.replace("`game/surfaces/valley_surfaces.gd`",
                                                        "`game/world/valley/valley_surfaces.gd`"))
    w(tree, "spikes/m5_crafting/crafting/loot_roller.gd", "class_name LootRoller\nextends RefCounted\n")
    assert im.main(["--root", tree, "--check", doc]) == 1
    assert "missing class_name: LootRoller" in capsys.readouterr().out
    sec = tmp_path / "merged.md"
    assert im.main(["--root", tree, "--emit-sections", str(sec), "--from-doc", doc, "--quiet"]) == 0
    merged = sec.read_text(encoding="utf-8")
    assert "`game/world/valley/valley_surfaces.gd`" in merged  # lead's choice kept
    assert "| `LootRoller` | `game/crafting/loot_roller.gd` |" in merged  # new row drafted


def test_check_flags_stale_generated_section(tree, tmp_path, capsys):
    doc = write_doc(tree, tmp_path, lambda t: t.replace("| `swim` |", "| `swimming` |"))
    assert im.main(["--root", tree, "--check", doc]) == 0  # stale tables warn, they do not fail
    assert "generated section 'clashes' is stale" in capsys.readouterr().out


# ---------------------------------------------------------------- CLI outputs
def test_cli_writes_reports(tree, tmp_path):
    md, js = tmp_path / "r.md", tmp_path / "r.json"
    assert im.main(["--root", tree, "--out", str(md), "--json", str(js), "--quiet"]) == 0
    doc = json.loads(js.read_text(encoding="utf-8"))
    assert doc["totals"]["spikes"] == 2 and doc["totals"]["command_clashes"] == 1
    text = md.read_text(encoding="utf-8")
    assert "## `spikes/m4_valley` (M4)" in text and "realm_voxel@" in text


def test_cli_bad_root(tmp_path, capsys):
    assert im.main(["--root", str(tmp_path / "nowhere")]) == 2
