extends "res://tests/stories/story_play_line.gd"
## V177: a story is data. The example mod (tools/mod_lint/examples/heathland_kit) brings a short line of its own,
## "The Last Dry Peat" (data/stories/lines/last_dry_peat.json), and it is played as the great ones are: from New Journey,
## asked for at the Flagon, found by its pins, by keys and clicks, to the ending that has to be earned, and heard of a week
## later (checks P0 to P7: story_play_line.gd).
##   M1  without the mod there is no such line; with it the line is there and nothing in it is wrong
##   M2  planted: a mod's line that meets at a place that does not exist is left out, with words; the game's own stay
##   M3  with the mod switched off in the middle the story sleeps: nobody waits, it holds no place, the journal says why;
##       switched on again it goes on where it was
##   godot --headless --path game --script res://tests/modkit/test_pack_story_play.gd   (exit = failures)

const PACK := "heathland_kit"

var _mods := ""


func _init() -> void:
	line_id = "last_dry_peat"
	paths = {"share": {"want": ["take_it", "sit", "chairs", "share"], "avoid": ["no", "later", "story:leave", "close", "to_brewer", "to_old", "go_on", "hear"],
		"endings": ["shared"]}}


func world_check(p: Object, _run_v: Dictionary) -> Array:
	var e := StoryEngine.of(p.v.session)
	return [String(e.marks.get("last_dry_peat.went_to", "")) == "both", str(e.marks)]


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))


func _put(rel: String, text: String) -> void:
	var p := _mods.path_join(rel)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _next_start(on: Array) -> void:
	_put("enabled.json", JSON.stringify({"format": "realm-pack-enabled/1", "enabled": on}))
	DataPacks.reset()
	DataRoot.clear_cache()
	ThemeData.clear_cache()
	StructureRegistry.clear_cache()
	SettlementPlanner.clear_cache()
	AiData.clear_cache()
	StoryEngine.forget()


func _play() -> void:
	_mods = OS.get_user_data_dir().path_join("pack_story_mods")
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), _mods.path_join(PACK))
	OS.set_environment("REALM_MODS_DIR", _mods)
	OS.set_environment("REALM_NO_MODS", "")

	# M1
	_next_start([])
	var own := StoryEngine.line_ids()
	var shipped := Array(DirAccess.get_files_at(DataRoot.path("stories/lines"))).filter(func(f: String) -> bool: return f.ends_with(".json")).map(func(f: String) -> String: return f.get_basename())      # the game's lines grow
	_gate("M1", own.size() == shipped.size() and own.all(func(id: String) -> bool: return shipped.has(id)) and own.size() >= 12 and not own.has(line_id), "without the mod the game's own %d lines, a file each" % shipped.size(), own)
	_next_start([PACK])
	var with_it := StoryEngine.line_ids()
	_gate("M1", with_it.size() == own.size() + 1 and with_it.has(line_id) and StoryEngine.refused.is_empty(), "with it one more", [with_it, StoryEngine.refused])

	# M2
	var bad: Dictionary = StoryEngine.line(line_id).duplicate(true)
	bad["id"] = "t_broken"
	bad["stages"]["s2"]["at"] = "the_moon"
	_put("t_broken/pack.json", JSON.stringify({"format": "realm-pack/1", "id": "t_broken", "name": "Broken", "version": "1.0.0"}))
	_put("t_broken/data/stories/lines/t_broken.json", JSON.stringify(bad))
	_next_start([PACK, "t_broken"])
	_gate("M2", StoryEngine.line_ids() == with_it and str(StoryEngine.refused.get("t_broken", "")).contains("the_moon"), "planted: the broken line is left out, and it is said why", StoryEngine.refused)

	# M3
	_next_start([PACK])
	var e := StoryEngine.new()
	e.join(0)
	e.day = 10
	e.runs(0)[line_id] = {"line": line_id, "state": "active", "stage": "s2", "cast": {"old": {"name": "Osric"}}, "stage_day": 9, "clock_due": -1, "history": [], "notes": []}
	var was: Dictionary = e.journal(0)[0]
	_gate("M3", String(was["state"]) == "active" and e.ready(e.run_of(0, line_id)) and e.active_count(0) == 1, "a line in hand", was)
	_next_start([])
	e.step_day({}, 11)
	var off: Array = e.journal(0).filter(func(j: Dictionary) -> bool: return String(j["line"]) == line_id)
	_gate("M3", off.size() == 1 and String(off[0]["state"]) == "asleep" and String(off[0]["why"]).contains("switched off") and not e.ready(e.run_of(0, line_id))
		and e.active_count(0) == 0, "the mod is off: it sleeps, and the journal says so", off)
	_next_start([PACK])
	_gate("M3", String(e.run_of(0, line_id)["stage"]) == "s2" and String(e.journal(0)[0]["state"]) == "active" and e.ready(e.run_of(0, line_id)), "on again: it goes on where it was", e.journal(0))

	await super._play()
