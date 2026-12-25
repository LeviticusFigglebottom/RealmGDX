extends "res://scenes/valley/tests/test_db_kinds_e2e.gd"
## V176: a kind of dungeon is data. The example mod (tools/mod_lint/examples/heathland_kit) brings one more, the old peat
## cutting (data/themes/fantasy/dungeons: kinds, site_text, moods, loot, judge, after, puzzles, one room of its own). It
## needs the wide country, so REALM_REGION=1: the region places one, the player stands at its mouth, reads what it is,
## goes in by the interact key and reads it again (checks DK1 to DK5 and their planted faults: test_db_kinds_e2e.gd).
##   PD1  without the mod the kind is not there; with it there is one kind more, its words, light and room beside it
##   PD2  planted: the same places planned without the mod hold no peat cutting
##   godot --headless --path game --script res://tests/modkit/test_pack_dungeon_e2e.gd   (exit = failures)

const PACK := "heathland_kit"
const KIND := "peat_cutting"

var _mods := ""


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))


func _next_start(on: Array) -> void:
	var f := FileAccess.open(_mods.path_join("enabled.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"format": "realm-pack-enabled/1", "enabled": on}))
	f.close()
	DataPacks.reset()
	DataRoot.clear_cache()
	ThemeData.clear_cache()
	StructureRegistry.clear_cache()
	SettlementPlanner.clear_cache()
	AiData.clear_cache()
	SiteDungeonPlanner._theme_cache = {}
	RoomBlueprints.clear_cache()


func _kinds_of(p: String) -> String:
	var rec := {"site_id": "t", "seed": 7, "kind": "", "poi": p, "origin_story": "", "biome": "temperate_meadow"}
	var out := {}
	for s in 60:
		rec["seed"] = 1000 + s
		out[SiteDungeonPlanner.choose_kind(rec, "temperate", SiteDungeonPlanner.theme_kinds(), SiteRng.new(int(rec["seed"]), 1))] = true
	return str(out.keys())


func _run() -> void:
	_mods = OS.get_user_data_dir().path_join("pack_dungeon_mods")
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), _mods.path_join(PACK))
	OS.set_environment("REALM_MODS_DIR", _mods)
	OS.set_environment("REALM_NO_MODS", "")
	_next_start([])
	var before: Dictionary = SiteDungeonPlanner.theme_kinds()["kinds"]
	var n := before.size()
	_ok(not before.has(KIND), "PD1 without the mod the game has its own %d kinds" % n)
	_ok(not _kinds_of("abandoned_mine").contains(KIND), "PD2 planted: without the mod no place becomes one")
	_next_start([PACK])
	var now: Dictionary = SiteDungeonPlanner.theme_kinds()["kinds"]
	var lib := RoomBlueprints.library()
	_ok(now.size() == n + 1 and now.has(KIND) and not SiteDungeonPlanner.mood(KIND).is_empty() and (lib.by_id as Dictionary).has("peat_adit_mouth")
		and SiteSize.kind_name({"kind": KIND}) != "", "PD1 with it one more, with its words, its light and its own room (left out: %s)" % str(lib.invalid.get("peat_adit_mouth", "nothing")))
	_ok(_kinds_of("abandoned_mine").contains(KIND), "PD2 with it an abandoned mine may be one: %s" % _kinds_of("abandoned_mine"))
	wanted = [KIND]
	await super._run()
