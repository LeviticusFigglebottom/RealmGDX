extends SceneTree
## Everything on the valley's fixed lists finds clear ground: the props, the travel places, the waystones, the lord's places, the stable, the
## plots. On twenty-one home lands of today, one of them rolled, and on one from before the natural slopes; seven or eight in one running valley, as a load of
## another journey lays them (this file, _b and _c). The ferry stands by its jetty, as near the water as it always did. A finder says
## "no clear ground for ..." when it gives up; that word is heard here, and the lists are counted too.
##   godot --headless --path game --script res://tests/saves/test_every_place_stands.gd
## Planted, each run: every spot kept clear of things; the finders must be heard giving up.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const LANDS: Array[int] = [1, 7, 42, 918273, 55120011, 1700000321, 1075298205]
const LATE_S := 5.0               # the travel places and the lord's come with their keepers' next look at the town
const JETTY_FOOT := Vector2(-57.0, 30.25)      # the landward end of its boards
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


## The home lands this run lays: [number, ground rev]. The first is opened, the others are loaded into it.
func _lands() -> Array:
	return LANDS.map(func(n: int) -> Array: return [n, ValleySession.GROUND_REV])


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var ear := Ear.new()
	OS.add_logger(ear)
	var tmp := OS.get_user_data_dir().path_join("every_place")
	DirAccess.make_dir_recursive_absolute(tmp)
	var rows := _lands()
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": int(rows[0][0])})
	for row: Array in rows:
		var name := "home land %d of ground %d" % row
		if rows.find(row) > 0:
			ear.heard.clear()
			lv.session.home_land_seed = int(row[0])
			lv.session.home_land_rev = int(row[1])
			lv._rebuild_world_for_hamlet(0)
			ValleyEconomyBinding.of(lv).after_world_ready()
			for _i in 12:
				await physics_frame
		var late := int(LATE_S * Engine.physics_ticks_per_second)
		while late > 0 and not (_moved_in(lv, ValleyLordPlaces.find_lord(lv)) and _moved_in(lv, ValleyTravelPlaces.ensure(lv))):
			await physics_frame
			late -= 1
		_ok(late > 0, "%s: the travel places and the lord's stand on it within %.0f s" % [name, LATE_S])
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
		_ok(missing.is_empty() and stood >= 17 and plots >= 3 and stable.is_finite(), "%s: %d things of the lists stand, %d plots and the stable %s" % [name, stood, plots, str(missing)])
		_ok(ill.is_empty(), "%s: each on the ground, none floats %s" % [name, str(ill)])
		var ferry: Vector3 = (ValleyTravelPlaces.ensure(lv).placed.get("ferry_landing", {}) as Dictionary).get("pos", Vector3.INF)
		_ok(ferry.is_finite() and Vector2(ferry.x, ferry.z).distance_to(JETTY_FOOT) < (3.0 if int(row[1]) >= VoxelTerrainField.SLOPES_REV else 9.0) and ferry.y < lv.world.water_level + 1.7, "%s: the ferry's landing at %s, by the jetty and the water" % [name, str(ferry.snappedf(0.01))])
		if int(row[0]) == 42:
			_planted(lv, ear)
	await Lib.close(self, lv)
	OS.remove_logger(ear)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


static func _moved_in(lv: LivingValley, places: ValleyTravelPlaces) -> bool:
	return places != null and places.is_built_for(lv.world)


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
