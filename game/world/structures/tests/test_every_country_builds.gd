extends SceneTree
## Every building of the frame, dark, civic, town, city, craft and grand builders in every country they know, grown by the call the
## world uses (VoxelCraft.grow_structure): none may stop half way. A script error inside a builder leaves a wall without its upper
## windows and nobody notices, because a house still comes back. Before anything else a planted error must be heard.
##   godot --headless --path game --script res://world/structures/tests/test_every_country_builds.gd [-- only=apothecary] [planted]

const Craft := preload("res://world/grammar/voxel_craft.gd")
## The builders know these six; every other country is built as one of them (the town builder has five more of its own).
const TOWN_ONLY: Array[StringName] = [&"highland_moor", &"alpine", &"fen", &"coastal_cliffs", &"chalk_downs", &"desert_dunes"]
const THREADS := 6

var _jobs: Array = []            # [builder, type, country]
var _faults: Array = []          # per job: "" or what went wrong (each written by its own task only)
var _ear := Ear.new()


## Hears script errors, and on which thread: a building is grown whole on one.
class Ear extends Logger:
	var by_thread := {}
	var _m := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			error_type: int, _bt: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_m.lock()
		by_thread[OS.get_thread_caller_id()] = "%s:%d %s: %s %s" % [file, line, function, code, rationale]
		_m.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	## The last error on this thread since the last call, "" for none.
	func take() -> String:
		_m.lock()
		var out := String(by_thread.get(OS.get_thread_caller_id(), ""))
		by_thread.erase(OS.get_thread_caller_id())
		_m.unlock()
		return out


func _initialize() -> void:
	_run.call_deferred()


## The fault this test was written for: one shade of earth where two are asked for.
func _planted() -> int:
	var shades: Array[int] = [7]
	return shades[1]


func _grow(i: int) -> void:
	var c := String(_jobs[i][2])
	_ear.take()
	var g: Dictionary = Craft.new().grow_structure(String(_jobs[i][1]), 101, {"biome": c, "culture": String(M4BiomeData.DEFAULT_CULTURE.get(StringName(c), "hearthfolk")), "wealth": 1})
	var err := _ear.take()
	_faults[i] = err if err != "" else ("" if g.has("vol") else "nothing came back")


func _run() -> void:
	var only := ""
	var keep_plant := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
		elif a == "planted":
			keep_plant = true
	OS.add_logger(_ear)
	_planted()
	var plant := _ear.take()
	print("  [%s] a planted error is heard" % ("PASS" if plant != "" else "FAIL"))
	var builders := {"m4": M4StructureBuilder.ALL_TYPES, "m5": M5StructureBuilder.ALL_TYPES, "m7": M7StructureBuilder.ALL_TYPES,
		"town": M8TownStructureBuilder.ALL_TYPES, "city": M8CityStructureBuilder.ALL_TYPES, "m9": M9Structures.ALL_TYPES,
		"m12 craft": M12CraftCivicBuilder.ALL_TYPES, "m12 grand": M12GrandSacredBuilder.ALL_TYPES}
	for bn: String in builders:
		for t: StringName in builders[bn]:
			if only != "" and String(t) != only:
				continue
			var countries: Array[StringName] = M4BiomeData.M4_BIOMES.duplicate()
			if bn == "town":
				countries.append_array(TOWN_ONLY)
			for c: StringName in countries:
				_jobs.append([bn, String(t), String(c)])
	_faults.resize(_jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_grow, _jobs.size(), THREADS))
	OS.remove_logger(_ear)
	var broken := {}
	if keep_plant:
		broken["planted"] = [plant, "nowhere"]
	for k: int in _jobs.size():
		if String(_faults[k]) != "":
			var key := "%s %s" % [_jobs[k][0], _jobs[k][1]]
			if not broken.has(key):
				broken[key] = [_faults[k]]
			(broken[key] as Array).append(_jobs[k][2])
	for k: String in broken:
		print("  [FAIL] %s stops half way in %s: %s" % [k, ", ".join((broken[k] as Array).slice(1)), broken[k][0]])
	var ok := plant != "" and not _jobs.is_empty() and broken.is_empty()
	print("EVERY COUNTRY BUILDS: %s (%d buildings grown, %d types stop half way)" % ["PASS" if ok else "FAILED", _jobs.size(), broken.size()])
	quit(0 if ok else 1)
