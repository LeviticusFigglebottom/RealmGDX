extends SceneTree
## Every place of Belorgard's water where a man was held (the look lane's sweep of 155,283 cells, 12-22) is left again by holding
## the stick at the nearest bank, never pressing jump, once in cloth and once in plate; so is the drowned reliquary's basin.
##   OW1  the places in cloth      OW2  the same in plate      OW3  the pool under the ground, both
##   OW4  planted: without the climb a good part of them still hold him
##   godot --headless --path game --script res://tests/world/test_out_of_the_water.gd   [-- verbose=1]

const PLACES: Array[Vector2] = [
	# swum and stuck
	Vector2(-87.9, 19.1), Vector2(-153.1, 253.9), Vector2(-131.6, 240.6), Vector2(-149.4, 222.4), Vector2(-145.4, 192.1), Vector2(-69.9, -134.6), Vector2(-122.9, 180.9),
	# where those ended
	Vector2(-86.8, 24.5), Vector2(-136.1, 145.4), Vector2(-114.1, 146.3), Vector2(-73.7, -163.2),
	# counted as held
	Vector2(-72.4, -151.9), Vector2(-79.6, -144.6), Vector2(-70.9, -139.6), Vector2(-86.9, -137.6), Vector2(-78.1, -132.6), Vector2(-68.9, -128.6), Vector2(-87.9, -127.6),
	Vector2(-79.1, -122.6), Vector2(-69.9, -118.6), Vector2(-65.4, 16.4), Vector2(-58.4, 23.6), Vector2(-64.4, 31.9), Vector2(-125.9, 165.6), Vector2(-141.4, 171.1),
	Vector2(-131.6, 173.9), Vector2(-121.6, 174.9), Vector2(-139.1, 180.9), Vector2(-127.6, 183.1), Vector2(-144.9, 189.1), Vector2(-134.9, 190.1), Vector2(-125.1, 192.9),
	Vector2(-140.9, 198.4), Vector2(-131.1, 200.9), Vector2(-147.4, 206.1), Vector2(-137.6, 208.6), Vector2(-127.6, 210.4), Vector2(-145.1, 215.9), Vector2(-134.4, 218.1),
	Vector2(-149.6, 224.9), Vector2(-139.6, 226.9), Vector2(-130.1, 230.1), Vector2(-146.4, 234.4), Vector2(-136.9, 237.6), Vector2(-151.9, 243.1), Vector2(-142.4, 246.4),
	Vector2(-132.4, 246.6), Vector2(-152.9, 253.1),
	# held even with jump and forward together, before this rule
	Vector2(-119.7, 90.8), Vector2(-69.4, 5.9), Vector2(-73.8, 9.1), Vector2(-85.6, 19.3), Vector2(-93.2, 29.7), Vector2(-135.4, 141.4),
]
const PLATE_KG := 45.0
const ASIDE: Array[float] = [1.5, -1.5, 2.6, -2.6]
const FEET_M := 1.07
const MOST_S := 40.0
const OVER_M := 0.55                 # so far over the water he must stand: a shoal at a bank's foot is no way out

var _fails := 0
var _lv: LivingValley
var _a: RigActor


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_fails += 0 if c else 1


func _wait(n: int) -> void:
	for _i in n:
		await physics_frame


func _wet() -> bool:
	return _a.in_water or _a.is_swimming or _a.climbing()


## The nearest dry ground over the water's level, the way a man in the water looks for it.
func _bank(p: Vector2) -> Vector2:
	var ls := _lv.world.landscape
	for r in range(1, 160):
		for k in 48:
			var q := p + Vector2.from_angle(TAU * float(k) / 48.0) * float(r) * 0.25
			if ls.sample_grid_height(q.x, q.y) > _lv.world.water_level + 0.02:
				return q
	return Vector2.INF


## Holds the stick at `to` until he stands dry over `level` or MOST_S is over. Never jumps.
func _go(to: Vector2, level: float, over := OVER_M) -> Dictionary:
	var climbs := 0
	var was := false
	var dry := 0
	var aside := 0.0
	var beyond := (to - Vector2(_a.global_position.x, _a.global_position.z)).normalized() * 3.0
	Input.action_release(&"jump")
	Input.action_press(&"move_forward")
	var i := 0
	while i < int(MOST_S * 60.0):
		var d := to + beyond - Vector2(_a.global_position.x, _a.global_position.z)
		# held for eight seconds he swims to one side for three, then to the other, as anybody does under a jetty
		if i % 480 == 0 and i > 0:
			aside = ASIDE[mini(i / 480 - 1, ASIDE.size() - 1)]
		d = d.rotated(aside if i % 480 < 180 else 0.0)
		_lv.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
		_lv.player_ctrl.cam_pitch = -0.09
		await physics_frame
		i += 1
		if _a.climbing() and not was:
			climbs += 1
		was = _a.climbing()
		dry = dry + 1 if not _wet() and _a.is_on_floor() and _a.global_position.y > level + over else 0
		if d.length() < 0.3 or dry > 6:
			break
	Input.action_release(&"move_forward")
	await _wait(25)
	return {out = not _wet() and _a.is_on_floor() and _a.global_position.y > level + over - 0.05, s = float(i) / 60.0, climbs = climbs, at = _a.global_position}


func _round(kg: float, places: Array[Vector2]) -> Array:
	var held := []
	var longest := 0.0
	var climbs := 0
	var level: float = _lv.world.water_level
	for p in places:
		var g := _lv.world.landscape.sample_grid_height(p.x, p.y)
		_lv.world.teleport_player(_a, Vector3(p.x, maxf(g, level - FEET_M) + 0.05, p.y))
		_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
		await _wait(20)
		var bank := _bank(p)
		var r := await _go(bank, level)
		climbs += int(r.climbs)
		longest = maxf(longest, r.s)
		if not r.out:
			held.append(p)
		if not r.out or "verbose=1" in OS.get_cmdline_user_args():
			var way := (bank - p).normalized()
			var prof := ""
			for k in range(-6, 9):
				var q := bank + way * 0.25 * float(k)
				prof += "%.2f " % (_lv.world.landscape.sample_grid_height(q.x, q.y) - level)
			print("     %s (%.1f, %.1f) to (%.1f, %.1f), %.0f kg: %.1f s, %d climbs, ends at %s, wall %s %s; the bank over the water %s" % ["out  " if r.out else "HELD ", p.x, p.y, bank.x, bank.y, kg, r.s, r.climbs,
				(r.at as Vector3).snappedf(0.01), _a.is_on_wall(), _a.get_wall_normal().snappedf(0.01) if _a.is_on_wall() else Vector3.ZERO, prof])
	return [held, longest, climbs]


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var tmp := OS.get_user_data_dir().path_join("out_of_the_water")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	_lv.enable_autosave = false
	root.add_child(_lv)
	await _wait(30)
	var o := ValleyOrientation.of(_lv)
	if o != null:
		if ValleyOrientation.is_asking(_lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	_a = _lv.player_actor
	var cloth := await _round(0.0, PLACES)
	_ok("OW1", (cloth[0] as Array).is_empty(), "%d places in cloth, %d hold him, the longest %.1f s, %d climbs" % [PLACES.size(), (cloth[0] as Array).size(), cloth[1], cloth[2]])
	var plate := await _round(PLATE_KG, PLACES)
	_ok("OW2", (plate[0] as Array).is_empty(), "%d places in plate, %d hold him, the longest %.1f s, %d climbs" % [PLACES.size(), (plate[0] as Array).size(), plate[1], plate[2]])
	_a.climb_out = false
	var without := await _round(0.0, PLACES.slice(0, 16))
	_a.climb_out = true
	_ok("OW4", (without[0] as Array).size() >= 4, "planted, without the climb %d of 16 hold him" % (without[0] as Array).size())

	for kg: float in [0.0, PLATE_KG]:
		var w: Vector3 = _lv.world.dungeon_reliquary_water_world()
		var level := _lv.world.query_water_y(w)
		_lv.world.teleport_player(_a, Vector3(w.x, maxf(w.y, level - FEET_M), w.z))
		_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
		await _wait(30)
		var from := _a.global_position
		var to := Vector2.INF
		for r in range(1, 80):
			for k in 32:
				var q := Vector2(from.x, from.z) + Vector2.from_angle(TAU * float(k) / 32.0) * float(r) * 0.25
				if to == Vector2.INF and not is_finite(_lv.world.query_water_y(Vector3(q.x, from.y, q.y))):
					to = q
		var wet := _wet()
		var r := await _go(to, level, 0.02)
		_ok("OW3", wet and r.out, "the reliquary's basin at %s, %.0f kg: %s after %.1f s, %d climbs, at %s, the water %.2f" % [from.snappedf(0.1), kg, "out" if r.out else "held", r.s, r.climbs, (r.at as Vector3).snappedf(0.01), level])
	print("OUT OF THE WATER: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)
