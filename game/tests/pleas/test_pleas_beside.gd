extends SceneTree
## Cloud PR: whoever stands beside another in one of the board's matters (the robber by the wagons, the one who holds somebody) can be walked up to
## and spoken with, at every place they may stand. A worker of the Old Empire went to the robber at the river bend seven mornings running, and the key
## gave him the driver each time (a life of sixty days, cloud PR, 1 January 2027).
##   PB1  at each of their places, three spots round it: open ground, and the key names them when he stands there
##   PB2  PLANTED (ValleyPleas.planted_three): the three places there were, and by the bridge both on one spot: caught
##   godot --headless --path game --script res://tests/pleas/test_pleas_beside.gd [-- preset=old_empire seed=1]   (exit = failures)

const LJ := preload("res://tests/life/life_journey.gd")
const KINDS := ["missing_person", "caravan_missing"]

var _failed := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var preset := "old_empire"
	var seed_val := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("preset="):
			preset = a.trim_prefix("preset=")
		elif a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
	var j := await LJ.begin(self, "pleas_beside", preset, seed_val)
	if not bool(j.ok):
		_ok("PB0", false, "New Journey", j.error)
		quit(1)
		return
	var v: LivingValley = j.v
	var vp := ValleyLife.of(v).provider("pleas") as ValleyPleas
	var places: Array = []
	for k: String in KINDS:
		for role: String in PleaBook.data()["kinds"][k]["people"]:
			for at: String in (PleaBook.data()["kinds"][k]["people"][role] as Dictionary).get("at", []):
				if role in ["x", "d"] and not at in places:
					places.append(at)
	var bad: Array = []
	var was: Array = []
	var n := 0
	for at: String in places:
		var c := ValleyStories.anchor_pos(at)
		LJ.stand(v, c)
		for _i in 90:
			await physics_frame
		vp._spots.clear()
		var first := Vector3.INF
		for k in 3:
			var o := vp._by_anchor(v, at, k)
			ValleyPleas.planted_three = true
			var old := vp.beside(v, o, c)
			ValleyPleas.planted_three = false
			var to := vp.beside(v, o, c)
			n += 1
			if Vector2(old.x - o.x, old.z - o.z).length() < 2.0 or not ValleyPleas._clear(v, ValleyPleas._residents(v), old, o):
				was.append([at, k])
			if k > 0 and Vector2(o.x - first.x, o.z - first.z).length() < 1.0:
				bad.append([at, k, "two matters at one spot", o])
			if k == 0:
				first = o
			if not ValleyPleas._clear(v, ValleyPleas._residents(v), to, o) or Vector2(to.x - o.x, to.z - o.z).length() < 2.0:
				bad.append([at, k, c, o, to, v.world.landscape.call(&"_query_river_info", o.x, o.z), v.world.water_level_at(o.x, o.z), v.world.ground_y_at(to.x, to.z), v.world.landscape.call(&"_is_building_clear", to.x, to.z)])
	_ok("PB1", n >= 12 and bad.is_empty(), "%d spots at %d places: open ground beside each" % [n, places.size()], [places, bad])
	_ok("PB2", not was.is_empty(), "PLANTED: as it was, some stood where nobody can come, or both on one spot", was)
	await LJ.finish(self, j)
	print("PLEAS BESIDE: %d failed" % _failed)
	quit(_failed)
