extends SceneTree
## Who stands about the town keeps the height of the place he stands at (the recruiting post, the sellswords' camp, those who might
## go along, the people of the ways down). Dug under him it is asked again; and a villain's news is news past the log's 64 lines.
##   PD1  every place told is the ground's height there, before anybody digs
##   PD2  a pit under each: every place is told at the pit's floor, at once      PDp  PLANTED: a keeper who did not hear of it is found
##   PD3  the roll writes its seventieth line: the log holds 64 and the roll says that it is news
##   godot --headless --path game --script res://tests/world/test_places_after_digging.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var lv: LivingValley
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(good: bool, id: String, what: String) -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", id, what])
	fails += int(not good)


## name -> where it says it stands
func _told() -> Dictionary:
	var out := {"post": ValleyService.of(lv).post_pos(), "camp": ValleySellswords.of(lv).camp_pos()}
	var cl := ValleyLife.of(lv).provider("companions") as ValleyCompanionLife
	for cid: String in cl.doc.get("candidates", {}):
		var p := cl.place_of(lv, cid)
		if p.is_finite():
			out["companion " + cid] = p
	var wd := ValleyWaysDown.of(lv)
	for j: Dictionary in WaysDown.jobs():
		out["way " + String(j["id"])] = wd._spot_cached(lv, String(j["id"]))
	return out


## Those not at the height of the ground where they stand: [name, told, ground].
func _off(told: Dictionary) -> Array:
	var out: Array = []
	for k: String in told:
		var p: Vector3 = told[k]
		var g := lv.world.ground_y_at(p.x, p.z)
		if absf(p.y - g) > 1e-4:
			out.append([k, p.y, g])
	return out


func _run() -> void:
	var d := OS.get_user_data_dir().path_join("places_dug")
	DirAccess.make_dir_recursive_absolute(d)
	lv = (load(VALLEY_SCENE) as PackedScene).instantiate()
	lv.valley_seed = 1
	lv.autosave_root = d
	lv.prefs_dir = d
	lv.enable_autosave = false
	lv.quick_save_base = d.path_join("quick.rlmsav")
	root.add_child(lv)
	for i in 30:
		await physics_frame
	var before := _told()
	var off := _off(before)
	var level: Array = before.keys().filter(func(k: String) -> bool: return not off.any(func(r: Array) -> bool: return r[0] == k))
	# (one who waits on a step or a floor stands above the ground: he is asked against the long way below, not against the ground)
	_ok(level.size() >= 6 and level.has("post") and level.has("camp"), "PD1", "%d of %d places are on the ground; not: %s" % [level.size(), before.size(), off])
	var e: EarthLedger = lv.world.earth.ledger if lv.world.earth != null else null
	var dug := 0
	if e != null:
		for k: String in level:
			var c := EarthLedger.cell_of(before[k])
			for i in range(-1, 2):
				for j in range(-1, 2):
					var top := e.top(c.x + i, c.z + j)
					for n in 3:
						dug += int(e.set_cell(Vector3i(c.x + i, top - 1 - n, c.z + j), 0))
	var stale := _off(before).filter(func(r: Array) -> bool: return level.has(r[0]))
	var after := _told()
	var wrong := _off(after).filter(func(r: Array) -> bool: return level.has(r[0]))
	_ok(dug > 50 and wrong.is_empty() and level.all(func(k: String) -> bool: return after[k].y < before[k].y - 0.1), "PD2",
		"%d cells dug; told otherwise than the pit's floor: %s" % [dug, wrong])
	_ok(stale.size() == level.size(), "PDp", "PLANTED: %d of %d kept as they were are found" % [stale.size(), level.size()])
	var roll := VillainRoll.new()
	for i in 70:
		roll._note(i, "v%d" % i, "risen")
	var seen := roll.noted
	roll._note(70, "last", "risen")
	_ok(roll.log.size() == 64 and String(roll.log[-1]["id"]) == "last" and roll.noted == seen + 1, "PD3", "log %d lines, %d written" % [roll.log.size(), roll.noted])
	print("PLACES AFTER DIGGING: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	root.remove_child(lv)
	lv.free()
	quit(fails)
