extends SceneTree
## Every place of Belorgard's water where a man was held (the look lane's sweep of 155,283 cells, 12-22) is left again by holding
## the stick at the nearest bank, never pressing jump, once in cloth and once in plate; so is the drowned reliquary's basin.
##   OW1  the places in cloth      OW2  the same in plate      OW3  the pool under the ground, both
##   OW4  at the river's upright banks, landings and jetties (deep water before it, no step, no slope: nothing but the climb leads up it) he
##        climbs and stands on it; planted: without the climb the very same banks hold him. The nearest banks of OW1 and OW2 can
##        mostly be left by an ordinary step, so those two alone prove no climb.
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
const FEET_M := 1.07
const MOST_S := 60.0
const WALL_M := Vector2(0.45, 0.95)     # an upright bank: more than a step and a hop, less than his reach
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


## The nearest shore, the way a man in the water looks for it: dry ground that goes on (a dyke in the mill's race has water behind it
## again), and not where he has tried in vain.
func _bank(p: Vector2, tried: Array[Vector2] = []) -> Vector2:
	var ls := _lv.world.landscape
	for r in range(1, 160):
		for k in 48:
			var way := Vector2.from_angle(TAU * float(k) / 48.0)
			var q := p + way * float(r) * 0.25
			if ls.sample_grid_height(q.x, q.y) <= _lv.world.water_level + 0.02 or tried.any(func(t: Vector2) -> bool: return t.distance_to(q) < 8.0):
				continue
			var shore := true
			for m: float in [1.0, 2.0, 3.0, 4.0]:
				shore = shore and ls.sample_grid_height(q.x + way.x * m, q.y + way.y * m) > _lv.world.water_level + 0.02
			if shore:
				return q
	return Vector2.INF


## Holds the stick at `to` until he stands dry over `level` or MOST_S is over. Never jumps.
func _go(to: Vector2, level: float, over := OVER_M, most := MOST_S) -> Dictionary:
	var climbs := 0
	var was := false
	var dry := 0
	var last := ""
	var tried: Array[Vector2] = [to]
	var beyond := (to - Vector2(_a.global_position.x, _a.global_position.z)).normalized() * 3.0
	Input.action_release(&"jump")
	Input.action_press(&"move_forward")
	var i := 0
	while i < int(most * 60.0):
		var d := to + beyond - Vector2(_a.global_position.x, _a.global_position.z)
		# ten seconds in vain (a jetty's deck over his head, a steep foot of the bank): he goes back out into the stream for five
		# and then makes for another piece of the shore, as anybody would
		if i % 900 == 600:
			var mid := Vector2.INF
			for c: Vector2 in _lv.world.landscape.river_spline:
				if c.distance_to(Vector2(_a.global_position.x, _a.global_position.z)) < mid.distance_to(Vector2(_a.global_position.x, _a.global_position.z)):
					mid = c
			to = mid
			beyond = Vector2.ZERO
			d = to - Vector2(_a.global_position.x, _a.global_position.z)
		if i % 900 == 0 and i > 0:
			var at := Vector2(_a.global_position.x, _a.global_position.z)
			to = _bank(at, tried)
			tried.append(to)
			beyond = (to - at).normalized() * 3.0
			d = to + beyond - at
		_lv.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
		_lv.player_ctrl.cam_pitch = -0.09
		await physics_frame
		i += 1
		if _a.climbing() and not was:
			climbs += 1
		if was and not _a.climbing() and not last.begins_with("1.0"):
			print("     a climb broken off: ", last)
		if was and not _a.climbing() and most < MOST_S:     # up on a dyke a metre wide he lets go of the stick
			break
		was = _a.climbing()
		if was:
			last = "%.2f of it, at %s, held %.2f, to %s" % [float(_a.climb.t) / float(_a.climb.dur), _a.global_position.snappedf(0.01), _a.climb.held, (_a.climb.land as Vector3).snappedf(0.01)]
		dry = dry + 1 if not _wet() and _a.is_on_floor() and _a.get_floor_normal().y > 0.9 and _a.global_position.y > level + over else 0
		if dry > 6 or (most < MOST_S and d.length() < 0.3):
			break
	while _a.climbing():
		await physics_frame
	Input.action_release(&"move_forward")
	await _wait(25)
	return {out = not _wet() and _a.is_on_floor() and _a.global_position.y > level + over - 0.05, s = float(i) / 60.0, climbs = climbs, at = _a.global_position, past = Vector2(_a.global_position.x, _a.global_position.z).distance_to(to + beyond) < 0.6}


## The river's upright banks, landings and jetties: WALL_M over the water within half a metre, no higher than he reaches, room to
## stand on them, and too deep before them to stand well. Each [where he pushes from, the bank].
func _to_the_bed(from: Vector2, wall: Vector2) -> bool:
	var level: float = _lv.world.water_level
	var on := wall + (wall - from).normalized() * 0.5
	for down: float in [0.2, 0.7, 1.2]:
		if root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(from.x, level - down, from.y), Vector3(on.x, level - down, on.y), 1)).is_empty():
			return false
	return true


func _room(p: Vector2, y: float) -> bool:
	var down := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.3, p.y), Vector3(p.x, y - 0.3, p.y), 1))
	if down.is_empty():                                # the map says ground, but nothing solid is there
		return false
	for aside: float in [0.0, 0.4, -0.4]:              # beside a post is room enough
		for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			var s := CapsuleShape3D.new()
			s.radius = 0.28
			s.height = 1.7
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = s
			q.collision_mask = 1
			q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x + way.x * aside, y + 0.95, p.y + way.y * aside))
			if root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return true
	return false


func _upright() -> Array:
	var out := []
	var level: float = _lv.world.water_level
	for c: Vector2 in _lv.world.landscape.river_spline:
		for k in 16:
			var way := Vector2.from_angle(TAU * float(k) / 16.0)
			for r in range(4, 80):
				var q := c + way * float(r) * 0.25
				var top: float = _lv.world.ground_y_at(q.x, q.y) - level
				if top < -0.9:
					continue
				var before := q - way * 0.4
				var far := q - way * 1.5
				var on := q + way * 0.5
				if top > WALL_M.x and top < WALL_M.y and _lv.world.ground_y_at(before.x, before.y) - level < -0.9 and _lv.world.ground_y_at(far.x, far.y) - level < -0.9 \
					and absf(_lv.world.ground_y_at(on.x, on.y) - level - top) < 0.15 and out.all(func(e: Array) -> bool: return (e[1] as Vector2).distance_to(q) > 1.5):
					if _room(q + way * 0.45, level + top):         # a net on its rack along the edge is no way out
						out.append([far, q])
				break
	return out


## Upright banks without the climb (planted) and with it; what lets him out without it has a step or a slope and proves nothing
## here: [banks tried, of them held without, of those held with the climb, climbs up those].
func _walls(kg: float) -> Array:
	var level: float = _lv.world.water_level
	var held := [0, 0]
	var climbs := 0
	var walls := _upright()
	if kg > 15.0:                                      # in plate he sinks: what does not go down to the bed he walks under
		walls = walls.filter(func(w: Array) -> bool: return _to_the_bed(w[0], w[1]))
	for w: Array in walls:
		var bars := false
		for with: bool in [false, true]:
			if with and not bars:
				break
			_a.climb_out = with
			_lv.world.teleport_player(_a, Vector3(w[0].x, level - FEET_M, w[0].y))
			_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
			await _wait(10)
			var r := await _go(w[1], level, 0.1, 7.5)
			climbs += int(r.climbs > 0)
			if not r.out and not r.past:       # (on over it, or beneath it on the bed: nothing holds him)
				held[0 if with else 1] += 1
				bars = true
			if with != (bool(r.out)) or "verbose=1" in OS.get_cmdline_user_args():
				print("     wall at (%.1f, %.1f) way %.2f,%.2f, %.2f over the water, %.0f kg, %s the climb: %s after %.1f s at %s, %d climbs" % [w[1].x, w[1].y, (w[1] - w[0]).normalized().x, (w[1] - w[0]).normalized().y,
					_lv.world.ground_y_at(w[1].x, w[1].y) - level, kg, "with" if with else "without", "out" if r.out else "held", r.s, (r.at as Vector3).snappedf(0.01), r.climbs])
	_a.climb_out = true
	return [walls.size(), held[1], held[0], climbs]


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
	for kg: float in [0.0, PLATE_KG]:
		var w := await _walls(kg)
		_ok("OW4", w[1] >= (5 if kg == 0.0 else 2), "planted, %.0f kg, without the climb: %d of %d upright banks hold him" % [kg, w[1], w[0]])
		_ok("OW4", w[2] == 0 and w[3] == w[1], "the same %d with the climb, %.0f kg: %d hold him, he climbs %d" % [w[1], kg, w[2], w[3]])
	if "only=walls" in OS.get_cmdline_user_args():
		print("OUT OF THE WATER: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
		quit(_fails)
		return
	var cloth := await _round(0.0, PLACES)
	_ok("OW1", (cloth[0] as Array).is_empty(), "%d places in cloth, %d hold him, the longest %.1f s, %d climbs" % [PLACES.size(), (cloth[0] as Array).size(), cloth[1], cloth[2]])
	var plate := await _round(PLATE_KG, PLACES)
	_ok("OW2", (plate[0] as Array).is_empty(), "%d places in plate, %d hold him, the longest %.1f s, %d climbs" % [PLACES.size(), (plate[0] as Array).size(), plate[1], plate[2]])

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
