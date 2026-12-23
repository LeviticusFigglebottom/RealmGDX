extends SceneTree
## Everything on the valley's fixed lists finds clear ground: the props, the travel places, the waystones, the lord's places, the stable, the
## plots, the post by the jetty. On three home lands and a rolled one of today, and on one from before the natural slopes. A finder says
## "no clear ground for ..." when it gives up; that word is heard here, and the lists are counted too.
##   godot --headless --path game --script res://tests/saves/test_every_place_stands.gd
## Planted, each run: every spot kept clear of things; the finders must be heard giving up.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const REST_M := 0.101             # how far a thing's origin or use point may lie under the ground there (ValleyGroundedProps.LEVEL_M)


class Ear extends Logger:
	var heard: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		var said := rationale if rationale != "" else code
		if said.contains("no clear ground for"):
			_lock.lock()
			heard.append(said)
			_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var ear := Ear.new()
	OS.add_logger(ear)
	var tmp := OS.get_user_data_dir().path_join("every_place")
	DirAccess.make_dir_recursive_absolute(tmp)
	var rolled := randi_range(1000, 2000000000)
	for row: Array in [[1, ValleySession.GROUND_REV], [7, ValleySession.GROUND_REV], [42, ValleySession.GROUND_REV], [rolled, ValleySession.GROUND_REV], [1, 1]]:
		var name := "home land %d of ground %d" % row
		ear.heard.clear()
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": int(row[0]), "home_land_seed": int(row[0]), "home_land_rev": int(row[1])})
		var hs := lv.find_children("*", "ValleyHomestead", true, false)
		var plots := 0
		if not hs.is_empty():
			var h := hs[0] as ValleyHomestead
			plots = ((ValleyHomestead.cfg().get("plot", {}) as Dictionary).get("sites", []) as Array).size()
			for i in plots:
				h._ensure_site(i)
		_ok(ear.heard.is_empty(), "%s: no finder gives up %s" % [name, str(ear.heard)])
		var missing: Array[String] = []
		var ill: Array[String] = []
		var stood := 0
		for n: Node in lv.find_children("*", "", true, false):
			if not n is ValleyGroundedProps:
				continue
			var gp := n as ValleyGroundedProps
			for spec: Dictionary in _list(gp):
				var id := String(spec["id"])
				if not gp.placed.has(id):
					missing.append(id)
					continue
				stood += 1
				var rec: Dictionary = gp.placed[id]
				var at: Vector3 = rec["pos"]
				var use: Vector3 = rec["use"]
				if absf(at.y - lv.world.ground_y_at(at.x, at.z)) > REST_M or absf(use.y - lv.world.ground_y_at(use.x, use.z)) > REST_M \
						or (rec["samples"] as Array).any(func(s: Vector3) -> bool: return at.y > lv.world.terrain_y_at(s.x, s.z) + 0.01):
					ill.append(id)
		var stable: Vector3 = ValleyMounts.of(lv).stable.get("pos", Vector3.INF)
		_ok(missing.is_empty() and stood >= 20 and plots >= 3 and stable.is_finite(), "%s: %d things of the lists stand, %d plots and the stable %s" % [name, stood, plots, str(missing)])
		_ok(ill.is_empty(), "%s: each on the ground, none floats %s" % [name, str(ill)])
		if int(row[0]) == 42:
			_planted(lv, ear)
		await Lib.close(self, lv)
	OS.remove_logger(ear)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


static func _list(gp: ValleyGroundedProps) -> Array[Dictionary]:
	if gp is ValleyWaystoneStones:
		return ValleyWaystoneStones.STONE_SPECS
	if gp is ValleyTravelPlaces:
		return (gp as ValleyTravelPlaces)._specs()
	return ValleyGroundedProps.SPECS


func _planted(lv: LivingValley, ear: Ear) -> void:
	var gp := ValleyGroundedProps.of(lv)
	ear.heard.clear()
	var was := gp.world.water_level
	var field := lv.world.landscape.voxel_field
	gp.world.water_level = 1000.0
	field.water_level = 1000.0              # the whole valley under water: no spot is clear
	gp.clear()
	gp.build(lv.world, false)
	gp.world.water_level = was
	field.water_level = was
	_ok(ear.heard.size() == ValleyGroundedProps.SPECS.size() and gp.placed.is_empty(), "planted: a valley with no clear spot is heard, %d words" % ear.heard.size())
