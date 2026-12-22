extends SceneTree
## Nobody who falls into Belorgard's water is held there. Every quarter metre of river, pond, race and weir is asked, then the
## doubtful places are swum with the real controls.
##   SG1  from every place in the water dry ground is within REACH_M. A swimmer's feet hang FEET_M under the water; a jump at a bank
##        takes him up CLIMB_M (SG4 has him do it), on land he takes ledges of LEDGE_M; and the dry ground must lead on to the country
##        beside the river (a weir's crest alone is none). Listed, not failed: where he cannot get out within REACH_M without a jump
##   SG2  the farthest of them and those by bridge, weir, race and jetty, swum: the hero ends dry, over the water's level
##   SG3  planted: with steps of a tenth of a metre the same count finds traps
##   SG4  a jump from the water at the landing's edge, away from its steps, brings him up as well
##   godot --headless --path game --script res://tests/world/test_swimmer_gets_out.gd
## WIP, RED (2026-12-22, on 501c5344b): SG1 89,791 of 171,038 cells held; SG2 12 of 15 swims stuck, forward and jump held together.
## Do not trust SG1's count yet: it lets nobody wade up a bank over half a metre from water less than 0.8 m deep, though a jump may do it.
## The swims are real, but each follows the count's own way out and not the nearest bank. Where they stuck (x, feet y, z; water at -1.6):
##   under the bridge (-69.4, -2.67, 5.9), its west pier (-73.8, -2.12, 9.1), inside the weir (-85.6, -2.10, 19.3), the wheel's
##   race (-93.2, -2.32, 29.7), the river's west shore (-119.7, -2.47, 90.8) from four starts, (-119.8, -2.49, 91.3),
##   (-120.0, -2.44, 92.0), (-121.3, -2.49, 95.4), (-135.4, -2.16, 141.4). Out: the bridge's east pier, outside the weir, the jetty.
## To be judged again with the hero's own climb out of the water (claude/fix-swim-climb).

const CELL := 0.25
const FEET_M := 1.07
const STEP_M := 0.251
const REACH_M := 30.0
const CLIMB_M := 1.6                 # feet to a bank half a metre over the water
const LEDGE_M := 0.51
const LAND_M := 7.0                  # so far beyond the river's edge the country begins
const NAMED := {"under the bridge": Vector2(-66.0, 6.0), "bridge, west pier": Vector2(-76.0, 9.5), "bridge, east pier": Vector2(-56.0, 9.5),
	"inside the weir": Vector2(-88.0, 18.8), "outside the weir": Vector2(-90.5, 26.0), "the wheel's race": Vector2(-93.9, 30.0), "the jetty": Vector2(-66.0, 33.5)}

var _fails := 0
var _lv: LivingValley
var _n := Vector2i.ZERO
var _o := Vector2.ZERO
var _h := PackedFloat32Array()       # ground
var _w := PackedFloat32Array()       # water's level, -1000 where dry
var _edge := PackedFloat32Array()


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_fails += 0 if c else 1


func _wait(n: int) -> void:
	for _i in n:
		await physics_frame


func _at(i: int) -> Vector2:
	return _o + Vector2(float(i % _n.x) + 0.5, float(i / _n.x) + 0.5) * CELL


func _index(p: Vector2) -> int:
	var c := Vector2i(((p - _o) / CELL).floor())
	return clampi(c.y, 0, _n.y - 1) * _n.x + clampi(c.x, 0, _n.x - 1)


## Where the feet are at a cell: on the ground, or hanging in the water over it.
func _feet(i: int) -> float:
	return maxf(_h[i], _w[i] - FEET_M)


func _read() -> void:
	var ls := _lv.world.landscape
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for k in ls.river_spline.size():
		lo = lo.min(ls.river_spline[k])
		hi = hi.max(ls.river_spline[k])
	lo = (lo - Vector2.ONE * 34.0).max(Vector2.ONE * -254.0)
	hi = (hi + Vector2.ONE * 34.0).min(Vector2.ONE * 254.0)
	_o = lo
	_n = Vector2i(((hi - lo) / CELL).ceil())
	_h.resize(_n.x * _n.y)
	_w.resize(_n.x * _n.y)
	_edge.resize(_n.x * _n.y)
	for j in _n.y:
		for i in _n.x:
			var k := j * _n.x + i
			var p := _at(k)
			_edge[k] = ls._query_river_info(p.x, p.y).x
			_w[k] = -1000.0
			_h[k] = INF
			if _edge[k] > LAND_M + 1.0:
				continue
			_h[k] = ls.sample_grid_height(p.x, p.y)
			var wy := _lv.world.query_water_y(Vector3(p.x, _h[k], p.y))
			if is_finite(wy) and wy > _h[k] + 0.05:
				_w[k] = wy
			elif p.y > -176.0 and _h[k] < _lv.world.water_level:
				_w[k] = _lv.world.water_level              # under the river's level: no dry ground, whatever is asked of it


## Distance (m) from every cell to the nearest of `from`, going the way a body goes (toward them), and the next cell on that way.
func _flood(from: PackedInt32Array, step: float, climb: float) -> Array:
	var dist := PackedInt32Array()
	dist.resize(_h.size())
	dist.fill(-1)
	var next := PackedInt32Array()
	next.resize(_h.size())
	next.fill(-1)
	var q := from.duplicate()
	for k: int in from:
		dist[k] = 0
	var at := 0
	while at < q.size():
		var k := q[at]
		at += 1
		var x := k % _n.x
		var top := _feet(k)
		for d: int in [-1, 1, -_n.x, _n.x]:
			var m := k + d
			if m < 0 or m >= _h.size() or (absi(d) == 1 and m / _n.x != k / _n.x) or dist[m] >= 0 or not is_finite(_h[m]):
				continue
			if top - _feet(m) > (climb if _w[m] > _h[m] + FEET_M * 0.75 else step):
				continue                               # too high to step from there to here
			dist[m] = dist[k] + 1
			next[m] = k
			q.append(m)
	return [dist, next]


func _out(step: float, climb: float) -> Array:
	var land := PackedInt32Array()
	for k in _h.size():
		if _w[k] < -999.0 and is_finite(_h[k]) and _edge[k] > LAND_M:
			land.append(k)
	var from_land: PackedInt32Array = _flood(land, step, climb)[0]
	var dry := PackedInt32Array()
	for k in _h.size():
		if _w[k] < -999.0 and from_land[k] >= 0:
			dry.append(k)
	return _flood(dry, step, climb)


func _held(dist: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in _h.size():
		if _w[k] > -999.0 and (dist[k] < 0 or float(dist[k]) * CELL > REACH_M):
			out.append(k)
	return out


## The held cells as places 10 m apart, the count of cells round each.
func _places(cells: PackedInt32Array) -> Array:
	var out := []
	for k in cells:
		var p := _at(k)
		var known := false
		for r: Array in out:
			if (r[0] as Vector2).distance_to(p) < 10.0:
				r[1] = int(r[1]) + 1
				known = true
				break
		if not known:
			out.append([p, 1])
	return out


func _wet() -> bool:
	var st := _lv.session.swim.state_of(_lv.local_slot)
	return bool(st.get("in_water", false)) or bool(st.get("swimming", false))


func _go(to: Vector2, near: float, most: int, jump := false) -> void:
	var a := _lv.player_actor
	for _i in most:
		var d := to - Vector2(a.global_position.x, a.global_position.z)
		if d.length() < near:
			return
		_lv.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
		_lv.player_ctrl.cam_pitch = -0.09
		Input.action_press(&"move_forward")
		if jump:
			Input.action_press(&"jump")
		else:
			Input.action_release(&"jump")
		await physics_frame
		if jump and not _wet() and a.is_on_floor():
			return


func _stop() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	await _wait(40)


## Swims from a cell along its way out; true when he stands dry.
func _swim(k: int, next: PackedInt32Array) -> bool:
	var a := _lv.player_actor
	var p := _at(k)
	_lv.world.teleport_player(a, Vector3(p.x, _feet(k) + 0.05, p.y))
	await _wait(20)
	var c := k
	while next[c] >= 0:
		for _s in 3:
			c = next[c] if next[c] >= 0 else c
		await _go(_at(c), 0.45, 240, true)
	var on := _at(c)
	var away := (on - _at(k)).normalized() * 0.6
	await _go(on + away, 0.3, 90)
	await _stop()
	return not _wet() and a.is_on_floor() and a.global_position.y > _lv.world.water_level


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var tmp := OS.get_user_data_dir().path_join("swimmer_gets_out")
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

	var t0 := Time.get_ticks_msec()
	_read()
	var way := _out(LEDGE_M, CLIMB_M)
	var dist: PackedInt32Array = way[0]
	var next: PackedInt32Array = way[1]
	var wet := 0
	for k in _w.size():
		wet += 1 if _w[k] > -999.0 else 0
	var held := _held(dist)
	print("       %d cells of water, asked in %d ms" % [wet, Time.get_ticks_msec() - t0])
	for r: Array in _places(held):
		var k := _index(r[0])
		print("     held (%.1f, %.1f): %d cells, way out %s, water %.2f over ground %.2f" % [r[0].x, r[0].y, r[1], "none" if dist[k] < 0 else "%.0f m" % (float(dist[k]) * CELL), _w[k], _h[k]])
	_ok("SG1", wet > 20000 and held.is_empty(), "%d of %d cells hold a swimmer" % [held.size(), wet])
	var steep := _held(_out(STEP_M, STEP_M)[0])
	for r: Array in _places(steep):
		print("     steep (%.1f, %.1f): %d cells, no way out within %.0f m without a jump" % [r[0].x, r[0].y, r[1], REACH_M])
	print("       %d of %d cells ask for a jump" % [steep.size(), wet])
	var planted := _held(_out(0.1, 0.1)[0])
	_ok("SG3", planted.size() > held.size() + 100, "planted: with steps of 0.1 m %d cells hold him" % planted.size())

	var tries := []                                    # [name, cell]
	for name: String in NAMED:
		var best := -1
		for k in _w.size():                            # the nearest water he can leave
			if _w[k] > _h[k] + FEET_M and dist[k] > 0 and (best < 0 or _at(k).distance_squared_to(NAMED[name]) < _at(best).distance_squared_to(NAMED[name])):
				best = k
		if best >= 0 and _at(best).distance_to(NAMED[name]) < 6.0:
			tries.append([name, best])
	for _t in 8:                                       # and the farthest from the shore, 25 m apart
		var far := -1
		for k in range(0, _w.size(), 3):
			if _w[k] > -999.0 and dist[k] > 0 and (far < 0 or dist[k] > dist[far]) and tries.all(func(e: Array) -> bool: return _at(int(e[1])).distance_to(_at(k)) > 25.0):
				far = k
		if far >= 0:
			tries.append(["far from the shore", far])
	var stuck := 0
	for e: Array in tries:
		var from := _at(int(e[1]))
		var out := await _swim(int(e[1]), next)
		stuck += 0 if out else 1
		var g := _lv.player_actor.global_position
		print("     %s %s (%.1f, %.1f), way %.0f m: ends at (%.1f, %.2f, %.1f)" % ["out  " if out else "STUCK", e[0], from.x, from.y, float(dist[int(e[1])]) * CELL, g.x, g.y, g.z])
	_ok("SG2", tries.size() >= 10 and stuck == 0, "%d swum, %d stuck" % [tries.size(), stuck])

	var land: Vector2 = preload("res://world/grammar/valley_site_plan.gd").MILL_LANDING
	_lv.world.teleport_player(_lv.player_actor, Vector3(land.x + 4.0, _lv.world.water_level - 1.0, land.y + 0.5))
	await _wait(40)
	await _go(land, 0.6, 400, true)
	await _stop()
	_ok("SG4", not _wet() and _lv.player_actor.is_on_floor(), "jumping at the landing's side he ends at %s" % _lv.player_actor.global_position)
	print("SWIMMER GETS OUT: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)
