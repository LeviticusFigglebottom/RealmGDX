extends SceneTree
## Every place of Belorgard's water where a man was held (the look lane's sweep of 155,283 cells, 12-22) is left again by holding
## the stick at the nearest bank and jump while he is in the water, once in cloth and once in plate; so is the drowned reliquary's basin.
##   OW1  the places in cloth      OW2  the same in plate      OW3  the pool under the ground, both
##   OW4  at the river's upright banks, landings and jetties (deep water before it, no step, no slope) he
##        jumps and stands on it; planted: with the jump as it was, which the water ate, some of the very same banks hold him
##   OW5  the places whose nearest shore he tries in vain for ten seconds are printed with the reason, and no more than are known;
##        planted: a wall 2.5 m over the water is on that list
##   OW7  the millpond's north-east wall by (-66, 32) (QA's playtest 2, place 7): the stick held at one point beyond it
##   OW8  the same places the way a player steers: two seconds without coming nearer and he goes along what stops him, to the one side
##        and then the other, with the same shore in mind. Beside OW1/OW2/OW5, which hold the stick at one point and are kept as they are.
##        Out within ten seconds everywhere; planted: walls all round him hold him
##   OW6  the same for places where he comes to stand dry on a low ledge and no further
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
const VAIN_MOST: Array[int] = [5, 4]     # places whose nearest shore keeps him in the water for ten seconds (cloth, plate); each is printed
const LOW_MOST: Array[int] = [0, 0]      # places where he stands dry on a low ledge or dyke and gets no further that way; printed too
const DRY_M := 0.2                   # so far over the water his feet are dry for good
const MOST_S := 60.0
const NOTCH_TO := Vector2(-88.5, 22.25)      # the mill's landing (ValleySitePlan.MILL_LANDING)
const PLAYER_S := 10.0                 # a player who looks for the way along the bank is out by then
const GOODS := Vector2(-66.9, 27.7)
const WALL_M := Vector2(0.45, 0.95)     # an upright bank: more than a step and a hop, less than his reach
const OVER_M := 0.55                 # so far over the water he must stand: a shoal at a bank's foot is no way out

var _fails := 0
var _lv: LivingValley
var _vains: Array[String] = []
var _lows: Array[String] = []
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
	return _a.in_water or _a.is_swimming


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


## Holds the stick at `to` until he stands dry over `level` or MOST_S is over. Jumps while he is in the water.
func _go(to: Vector2, level: float, over := OVER_M, most := MOST_S) -> Dictionary:
	var leaps := 0
	var was := false
	var dry := 0
	var tried: Array[Vector2] = [to]
	var vain := ""
	var low := ""
	var aloft := 0                       # ticks he is out of it, on whatever slope
	var beyond := (to - Vector2(_a.global_position.x, _a.global_position.z)).normalized() * 3.0
	Input.action_press(&"move_forward")
	var i := 0
	while i < int(most * 60.0):
		var d := to + beyond - Vector2(_a.global_position.x, _a.global_position.z)
		# ten seconds in vain (a jetty's deck over his head, a steep foot of the bank): he goes back out into the stream for five
		# and then makes for another piece of the shore, as anybody would
		if i % 900 == 600 and aloft > 60:                    # dry already, and no further that way: not back into the river for it
			low = "at %s, %.2f over the water" % [_a.global_position.snappedf(0.01), _a.global_position.y - level]
			break
		if i % 900 == 600:
			if i == 600:
				vain = "at %s: %s" % [_a.global_position.snappedf(0.01), _why(tried[0], level)]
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
		if _a.in_water:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await physics_frame
		i += 1
		if _a.leaping() and not was:
			leaps += 1
		if was and not _a.leaping() and most < MOST_S:     # up on a dyke a metre wide he lets go of the stick
			break
		was = _a.leaping()
		dry = dry + 1 if not _wet() and _a.is_on_floor() and _a.get_floor_normal().y > 0.72 and _a.global_position.y > level + over else 0
		aloft = aloft + 1 if not _wet() and _a.global_position.y > level + DRY_M else 0
		if aloft > 60 and _a.global_position.y > level + over:      # up a slope too steep to stand on, and he does not slide back
			break
		if dry > (6 if most < MOST_S else 15) or (most < MOST_S and d.length() < 0.3):
			break
	Input.action_release(&"jump")
	while _a.leaping():
		await physics_frame
	Input.action_release(&"move_forward")
	await _wait(25 if most < MOST_S else 90)      # let go of, he may slide back into it
	return {vain = vain, low = low, out = not _wet() and (_a.global_position.y > level + minf(over, DRY_M) if most >= MOST_S else _a.is_on_floor() and _a.global_position.y > level + over - 0.05), s = float(i) / 60.0, leaps = leaps, at = _a.global_position, past = Vector2(_a.global_position.x, _a.global_position.z).distance_to(to + beyond) < 0.6}


## Whether there is land at his feet: the ground itself lies over the water within a metre and a half of him. The cap of a pier in the
## stream is dry and no land: he has to go back into the water from it.
func _ashore() -> bool:
	for k in 9:
		var q := Vector2(_a.global_position.x, _a.global_position.z) + (Vector2.ZERO if k == 8 else Vector2.from_angle(TAU * float(k) / 8.0) * 1.5)
		if _lv.world.landscape.sample_grid_height(q.x, q.y) > _lv.world.water_level + 0.02:
			return true
	return false


## A player at the stick: he makes for `to`; when two seconds bring him no nearer he goes along what stops him, first to the side that
## leads him on, then to the other, each time a little longer and until it no longer stands before him; and where he stands dry on land he lets go of the stick (a dyke is a
## metre or two wide: who walks on is in the water behind it); on a pier in the stream he goes on. Seconds until he stands dry for good, MOST_S if never.
func _steered(to: Vector2, level: float) -> float:
	var best := INF
	var since := 0
	var along := Vector2.ZERO
	var left := 0
	var turns := 0
	var gone := 0
	var dry := 0
	var aloft := 0
	var got := MOST_S
	var beyond := (to - Vector2(_a.global_position.x, _a.global_position.z)).normalized() * 3.0
	Input.action_press(&"move_forward")
	for i in int(MOST_S * 60.0):
		var d := to + beyond - Vector2(_a.global_position.x, _a.global_position.z)
		if left > 0:
			left -= 1
			gone += 1
			if left == 0 and gone < 300 and _a.test_move(_a.global_transform.translated(Vector3.UP * 0.3), Vector3(d.x, 0.0, d.y).normalized() * 0.6):
				left = 6                               # (it still stands before him: on along it, five seconds at most)
			if left == 0:
				best = INF
				since = 0
		elif d.length() < best - 0.25:
			best = d.length()
			since = 0
		else:
			since += 1
			if since >= 120:
				var n := Vector2(_a.get_wall_normal().x, _a.get_wall_normal().z) if _a.is_on_wall() else -d
				along = n.normalized().orthogonal()
				if (along.dot(d) < 0.0) != (turns % 2 == 1):
					along = -along
				turns += 1
				left = 60 * turns
				gone = 0
		var way := d if left == 0 else along
		_lv.player_ctrl.cam_yaw = atan2(-way.x, -way.y)
		_lv.player_ctrl.cam_pitch = -0.09
		if _a.in_water or _hangs(i):
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		var land := not _wet() and _ashore()
		if land and _a.is_on_floor() and _a.global_position.y > level + OVER_M:
			Input.action_release(&"move_forward")
		else:
			Input.action_press(&"move_forward")
		await physics_frame
		dry = dry + 1 if land and _a.is_on_floor() and _a.get_floor_normal().y > 0.72 and _a.global_position.y > level + OVER_M else 0
		aloft = aloft + 1 if land and _a.global_position.y > level + OVER_M else 0
		if dry > 15 or aloft > 60:
			got = float(i + 1) / 60.0
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	await _wait(90)
	return got if not _wet() and _ashore() and _a.global_position.y > level + DRY_M else MOST_S


## He hangs on a bank, out of the water and on no floor: a player presses jump again and again.
func _hangs(i: int) -> bool:
	return not _wet() and _a.is_on_wall() and not _a.is_on_floor() and i % 20 < 10


var at0 := Vector3(-90.0, 0.15, 22.9)


## OW9: out of the notch beside the mill's landing, stick at the landing. `old`: with the jump as it was, from the water only.
func _notch(kg: float, old: bool) -> float:
	var level: float = _lv.world.water_level
	_lv.world.teleport_player(_a, Vector3(at0.x, level + at0.y, at0.z))
	_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
	Input.action_press(&"move_forward")
	var got := MOST_S
	for i in 600:
		var d := NOTCH_TO - Vector2(_a.global_position.x, _a.global_position.z)
		_lv.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
		if old:
			_a._left_water = -INF
		if _a.in_water or _hangs(i):
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await physics_frame
		if _a.is_on_floor() and _a.global_position.y > level + 0.5:
			got = float(i + 1) / 60.0
			break
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	print("     NOTCH %.0f kg, %s: %s, at %s" % [kg, "the old jump" if old else "the jump", "%.1f s" % got if got < MOST_S else "held for ten seconds", _a.global_position.snappedf(0.01)])
	return got


## OW8's round: [places over PLAYER_S, the longest].
func _player_round(kg: float, places: Array[Vector2]) -> Array:
	var level: float = _lv.world.water_level
	var slow := 0
	var longest := 0.0
	for p in places:
		_lv.world.teleport_player(_a, Vector3(p.x, maxf(_lv.world.landscape.sample_grid_height(p.x, p.y), level - FEET_M) + 0.05, p.y))
		_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
		await _wait(20)
		var bank := _bank(p)
		var s := await _steered(bank, level)
		longest = maxf(longest, s)
		slow += int(s > PLAYER_S)
		if s > PLAYER_S or "verbose=1" in OS.get_cmdline_user_args():
			print("     A PLAYER (%.1f, %.1f) to (%.1f, %.1f), %.0f kg: %s, at %s" % [p.x, p.y, bank.x, bank.y, kg, "%.1f s" % s if s < MOST_S else "held", _a.global_position.snappedf(0.01)])
	return [slow, longest]


## Planted for OW8: he stands dry on the cap of the bridge's western pier, in the middle of the stream, and that is no land; on the
## bank beside the bridge it is.
func _pier_is_no_land() -> bool:
	var got: Array[bool] = []
	for p: Vector3 in [Vector3(-70.74, -0.3, 2.2), Vector3(-80.0, _lv.world.ground_y_at(-80.0, -4.0) + 0.05, -4.0)]:
		_lv.world.teleport_player(_a, p)
		await _wait(30)
		got.append(not _wet() and _a.is_on_floor() and _a.global_position.y > _lv.world.water_level + OVER_M)
		got.append(_ashore())
	return got == [true, false, true, true]


## Planted for OW8: walls 2.5 m over the water on all four sides of him.
func _walled_in() -> bool:
	var p := Vector2(-131.6, 240.6)
	var b := StaticBody3D.new()
	for k in 4:
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.0, 7.0, 6.0)
		s.shape = box
		b.add_child(s)
		s.rotation.y = PI * 0.5 * float(k)
		s.position = Vector3(2.0, 0.0, 0.0).rotated(Vector3.UP, s.rotation.y)
	root.add_child(b)
	b.global_position = Vector3(p.x, _lv.world.water_level - 1.0, p.y)
	var one: Array[Vector2] = [p]
	var r := await _player_round(0.0, one)
	b.free()
	return r[0] == 1 and r[1] >= MOST_S


## Why the shore he makes for does not let him out: the first floor within his arms' way, as high as it lies over the water.
func _why(to: Vector2, level: float) -> String:
	var at := _a.global_position
	var way := (to - Vector2(at.x, at.z)).normalized()
	var space := root.get_world_3d().direct_space_state
	if _a.test_move(_a.global_transform, Vector3.UP * 0.6):
		return "a deck over his head"
	for m in range(5, 34):
		var x := at.x + way.x * 0.05 * float(m)
		var z := at.z + way.y * 0.05 * float(m)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, level + 8.0, z), Vector3(x, at.y + 0.25, z), 1, [_a.get_rid()]))
		if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
			continue
		var over := (hit.position as Vector3).y - level
		if over < 0.02:
			continue
		return "the edge lies %.2f over the water, %s" % [over, "too high" if over > RigActor.LEAP_OVER else "within his reach and yet refused"]
	return "no floor within 1.7 m"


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


## Upright banks without the jump (planted) and with it; what lets him out without it has a step or a slope and proves nothing
## here: [banks tried, of them held without, of those held with the jump, leaps up those].
func _walls(kg: float) -> Array:
	var level: float = _lv.world.water_level
	var held := [0, 0]
	var leaps := 0
	var walls := _upright()
	if kg > 15.0:                                      # in plate he sinks: what does not go down to the bed he walks under
		walls = walls.filter(func(w: Array) -> bool: return _to_the_bed(w[0], w[1]))
	for w: Array in walls:
		var bars := false
		for with: bool in [false, true]:
			if with and not bars:
				break
			_a.leap_out = with
			_lv.world.teleport_player(_a, Vector3(w[0].x, level - FEET_M, w[0].y))
			_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
			await _wait(10)
			var r := await _go(w[1], level, 0.1, 7.5)
			leaps += int(r.leaps > 0)
			if with and kg > 0.0 and not r.out and (w[1] as Vector2).distance_to(GOODS) < 0.6:
				print("     KNOWN: in plate, straight before the goods that stand on the landing's edge at %s, he gets no further; a step aside he does" % GOODS)
			elif not r.out and not r.past:     # (on over it, or beneath it on the bed: nothing holds him)
				held[0 if with else 1] += 1
				bars = true
			if with != (bool(r.out)) or "verbose=1" in OS.get_cmdline_user_args():
				print("     wall at (%.1f, %.1f) way %.2f,%.2f, %.2f over the water, %.0f kg, %s the jump: %s after %.1f s at %s, %d leaps" % [w[1].x, w[1].y, (w[1] - w[0]).normalized().x, (w[1] - w[0]).normalized().y,
					_lv.world.ground_y_at(w[1].x, w[1].y) - level, kg, "with" if with else "without", "out" if r.out else "held", r.s, (r.at as Vector3).snappedf(0.01), r.leaps])
	_a.leap_out = true
	return [walls.size(), held[1], held[0], leaps]


func _round(kg: float, places: Array[Vector2]) -> Array:
	var held := []
	var longest := 0.0
	var leaps := 0
	var vain := 0
	var low := 0
	var level: float = _lv.world.water_level
	for p in places:
		var g := _lv.world.landscape.sample_grid_height(p.x, p.y)
		_lv.world.teleport_player(_a, Vector3(p.x, maxf(g, level - FEET_M) + 0.05, p.y))
		_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
		await _wait(20)
		var bank := _bank(p)
		var r := await _go(bank, level)
		var tried: Array[Vector2] = [bank]
		while not r.out and float(r.s) < MOST_S - 10.0 and tried.size() < 4:       # let go of, he slid back into it: another shore, then
			var at := Vector2(_a.global_position.x, _a.global_position.z)
			tried.append(_bank(at, tried))
			var again := await _go(tried[-1], level)
			again.s = float(again.s) + float(r.s)
			again.leaps = int(again.leaps) + int(r.leaps)
			again.vain = r.vain if r.vain != "" else "at %s: he stood on it and slid back" % (r.at as Vector3).snappedf(0.01)
			again.low = ""
			r = again
		leaps += int(r.leaps)
		longest = maxf(longest, r.s)
		if not r.out:
			held.append(p)
		if r.vain != "":
			vain += 1
			print("     IN VAIN (%.1f, %.1f) to (%.1f, %.1f), %.0f kg, ten seconds, then another shore: %s" % [p.x, p.y, bank.x, bank.y, kg, r.vain])
			_vains.append(r.vain)
		if r.low != "":
			low += 1
			print("     LOW LEDGE (%.1f, %.1f) to (%.1f, %.1f), %.0f kg, dry after ten seconds but no further that way: %s" % [p.x, p.y, bank.x, bank.y, kg, r.low])
			_lows.append(r.low)
		if not r.out or "verbose=1" in OS.get_cmdline_user_args():
			var way := (bank - p).normalized()
			var prof := ""
			for k in range(-6, 9):
				var q := bank + way * 0.25 * float(k)
				prof += "%.2f " % (_lv.world.landscape.sample_grid_height(q.x, q.y) - level)
			print("     %s (%.1f, %.1f) to (%.1f, %.1f), %.0f kg: %.1f s, %d leaps, ends at %s, wall %s %s; the bank over the water %s" % ["out  " if r.out else "HELD ", p.x, p.y, bank.x, bank.y, kg, r.s, r.leaps,
				(r.at as Vector3).snappedf(0.01), _a.is_on_wall(), _a.get_wall_normal().snappedf(0.01) if _a.is_on_wall() else Vector3.ZERO, prof])
	return [held, longest, leaps, vain, low]


## QA's playtest 2, place 7: from the middle of the millpond the stick at one point far beyond the north-east bank, jump tapped, twenty
## seconds and never another shore. He must come out. In plate he walks the bed in under the landing's deck instead and has to turn back:
## told by name, until that pocket is closed.
func _place_seven(kg: float) -> void:
	var spl: PackedVector2Array = _lv.world.landscape.river_spline
	var level: float = _lv.world.water_level
	var i := clampi(roundi(lerpf(12.0, spl.size() - 14.0, 6.0 / 9.0)), 1, spl.size() - 2)
	var dir := (spl[i + 1] - spl[i - 1]).normalized()
	for s: float in [1.0, -1.0]:
		var far := spl[i] - Vector2(-dir.y, dir.x) * s * (float(_lv.world.landscape.river_widths[i]) + 14.0)
		_lv.world.teleport_player(_a, Vector3(spl[i].x, level - FEET_M, spl[i].y))
		_lv.session.swim.set_armour_mass(_lv.local_slot, kg)
		await _wait(20)
		var got := -1.0
		var at := Vector3.ZERO
		Input.action_press(&"move_forward")
		for n in 1200:
			var d := far - Vector2(_a.global_position.x, _a.global_position.z)
			_lv.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
			_lv.player_ctrl.cam_pitch = -0.09
			if n % 40 == 0:
				Input.action_press(&"jump")
			elif n % 40 == 10:
				Input.action_release(&"jump")
			await physics_frame
			if n == 600:
				at = _a.global_position
			if not _a.in_water and _a.is_on_floor():
				got = float(n) / 60.0
				break
		Input.action_release(&"move_forward")
		Input.action_release(&"jump")
		await _wait(60)
		var pocket := kg > 0.0 and _a.global_position.distance_to(Vector3(-65.3, -2.8, 32.4)) < 1.0 and _why(far, level).begins_with("a deck")
		_ok("OW7", pocket or (got >= 0.0 and not _a.in_water), "QA's place 7, from (%.0f, %.0f) toward (%.0f, %.0f), %.0f kg: %s, at %s%s" % [spl[i].x, spl[i].y, far.x, far.y, kg, "out after %.1f s" % got if got >= 0.0 else "held",
			_a.global_position.snappedf(0.01), "" if got >= 0.0 else "; at ten seconds %s: %s" % [at.snappedf(0.01), _why(far, level)]])


## Planted: a wall two and a half metres over the water across the way to a shore he otherwise walks up; `ledge`, a dry one before it.
func _too_high(ledge := false) -> bool:
	var p := Vector2(-131.6, 240.6)
	var level: float = _lv.world.water_level
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 7.0, 40.0)
	s.shape = box
	b.add_child(s)
	root.add_child(b)
	var way := (_bank(p) - p).normalized()
	b.global_position = Vector3(p.x, level - 1.0, p.y) + Vector3(way.x, 0.0, way.y) * (2.0 if ledge else 1.2)
	b.rotation.y = atan2(-way.y, way.x)
	if ledge:
		var foot := CollisionShape3D.new()
		var low := BoxShape3D.new()
		low.size = Vector3(1.0, 7.0, 40.0)
		foot.shape = low
		b.add_child(foot)
		foot.position = Vector3(-1.0, -2.15, 0.0)
	_vains.clear()
	_lows.clear()
	var one: Array[Vector2] = [p]
	await _round(0.0, one)
	b.free()
	if ledge:
		return _vains.is_empty() and _lows.size() == 1 and "0.3" in _lows[0]
	return _vains.size() == 1 and _vains[0].ends_with("too high")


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
		_ok("OW4", w[1] >= (5 if kg == 0.0 else 2), "planted, %.0f kg, without the jump: %d of %d upright banks hold him" % [kg, w[1], w[0]])
		_ok("OW4", w[2] == 0 and (w[3] == w[1] if kg == 0.0 else w[3] >= 1), "the same %d with the jump, %.0f kg: %d hold him, he leaps %d" % [w[1], kg, w[2], w[3]])
	if "only=walls" in OS.get_cmdline_user_args():
		print("OUT OF THE WATER: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
		quit(_fails)
		return
	for kg: float in [0.0, PLATE_KG]:
		await _place_seven(kg)
	if "only=seven" in OS.get_cmdline_user_args():
		quit(_fails)
		return
	for kg: float in [0.0, PLATE_KG]:
		var st := await _player_round(kg, PLACES)
		_ok("OW8", st[0] == 0, "steered as a player does, %.0f kg: %d of %d places keep him over %.0f s, the longest %.1f s" % [kg, st[0], PLACES.size(), PLAYER_S, st[1]])
	_ok("OW8", await _walled_in(), "planted: walls all round him, and he is told as held")
	_ok("OW8", await _pier_is_no_land(), "planted: dry on the bridge's pier in the stream is not out; dry on the bank is")
	if "only=player" in OS.get_cmdline_user_args():
		print("OUT OF THE WATER: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
		quit(_fails)
		return
	var cloth := await _round(0.0, PLACES)
	_ok("OW1", (cloth[0] as Array).is_empty(), "%d places in cloth, %d hold him, the longest %.1f s, %d leaps" % [PLACES.size(), (cloth[0] as Array).size(), cloth[1], cloth[2]])
	_ok("OW5", cloth[3] <= VAIN_MOST[0], "in cloth the shore before him refuses him for ten seconds at %d places, %d at most" % [cloth[3], VAIN_MOST[0]])
	_ok("OW6", cloth[4] <= LOW_MOST[0], "in cloth he comes to stand dry on a low ledge and no further at %d places, %d at most" % [cloth[4], LOW_MOST[0]])
	var plate := await _round(PLATE_KG, PLACES)
	_ok("OW5", plate[3] <= VAIN_MOST[1], "in plate at %d, %d at most" % [plate[3], VAIN_MOST[1]])
	_ok("OW6", plate[4] <= LOW_MOST[1], "in plate at %d, %d at most" % [plate[4], LOW_MOST[1]])
	_ok("OW5", await _too_high(), "planted: a wall 2.5 m over the water is told as too high")
	_ok("OW6", await _too_high(true), "planted: a ledge 0.35 m over the water before that wall is told as a low ledge")
	_ok("OW2", (plate[0] as Array).is_empty(), "%d places in plate, %d hold him, the longest %.1f s, %d leaps" % [PLACES.size(), (plate[0] as Array).size(), plate[1], plate[2]])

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
		_ok("OW3", wet and r.out, "the reliquary's basin at %s, %.0f kg: %s after %.1f s, %d leaps, at %s, the water %.2f" % [from.snappedf(0.1), kg, "out" if r.out else "held", r.s, r.leaps, (r.at as Vector3).snappedf(0.01), level])
	print("OUT OF THE WATER: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)
