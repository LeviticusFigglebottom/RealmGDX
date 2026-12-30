class_name HorseComes
extends RefCounted
## A called horse comes to whoever called her (lane prod-motion, 12-22): from afar at a gallop round what she refuses, and slower the
## nearer she is; within PLAN_M she takes a way of bends she can walk and straights (the shortest of the ways a body that only goes
## forward has) to the place beside him and stops there: E mounts without a step. From behind and from the sides her head is where he looks; from
## before him (FRONT) she comes up to his side as she is, facing him, in his sight all the way. The place goes with him; while he walks she keeps level with him. Where no such way is free (a wall, a fence, water, steep ground) she stops before
## him, an arm's length off. No part of her comes nearer than CLEAR_M to him: a way that would is not taken, and whoever steps before
## her stops her. HorseBody asks `step` every tick for a speed and a turn.

const BESIDE_M := 1.18               # from his middle to the line of her back
const CLEAR_M := 1.0                 # ... never less (0.3 of her, 0.28 of him, and 0.4 between them)
const NOSE_M := 1.45                 # her length before and behind her middle
const RUMP_M := 1.05
const FRONT_M := 1.15                # her nose from his middle, when she stops before him
const PLAN_M := 14.0
const FRONT := deg_to_rad(60.0)      # so far to either side of his look she is before him
const BEND_M := 1.3                  # m, the radius of her bends beside him
const BEND_V := 1.7                  # ... at this speed; from a faster one the bends are wider
const MOST_S := 45.0
const SLOW_A := 2.3                  # m/s per second: how she comes down through her gaits
const STEP_M := 0.25
const LEVEL_S := 8.0                 # so long she goes along with one who walks on

var who: Node3D = null
var done := false
var beside := false                  # she came to the place beside him (else before him)
var speed := 0.0                     # what `step` asks for
var rate := NAN                      # rad/s; NAN: along `dir`
var dir := Vector3.ZERO
var brake := 2.4

var _hb: HorseBody
var _spot := Vector3.INF             # where he was, when nobody is given
var _yaw := 0.0
var _was := Vector3.INF
var _going := Vector3.ZERO           # his way, smoothed
var _way: Array[Vector3] = []        # x, z, heading every STEP_M
var _bend: PackedFloat32Array = []
var _cap: PackedFloat32Array = []    # the speed there
var _at := 0
var _place := Vector3.INF            # x, z, yaw the way leads to
var _next := 0                       # which of the ways is looked at next (one a tick)
var _looked := false                 # all of them, and none is free
var _round := BEND_M
var _t := 0.0
var _side := 0.0
var _face := 0.0                     # what her look is off his when she stands: 0, or PI when she came from before him
var _level := 0.0
var _stuck := 0.0
# No headway (a corner of houses, a fence between them: her feelers see 1.7 m): she looks for a way round, a few steps of it a tick.
const SEEK_AFTER_S := 1.5
const SEEK_STEP_M := 1.5
const SEEK_A_TICK := 3
const SEEK_MOST := 2500
const SEEK_NEAR_M := 2.6
static var seeks := true             # test_whistle_town plants false: she only feels her way, as before
var _best := INF                     # the nearest she has been to him, where she was then, and how long she has stood about there
var _best_t := 0.0
var _from := Vector3.INF
var _seek := {}                      # {from, goal, open, cost, prev, n, near: the cell nearest him so far}
var _road := PackedVector3Array()
var _road_at := 0
var _road_goal := Vector3.INF
var _road_end := false               # she has gone it to its end: nearer than this there is no way
var _seeks_left := 4


func _init(hb: HorseBody, target: Vector3, caller: Node3D) -> void:
	_hb = hb
	who = caller
	_spot = target
	var to := target - hb.global_position
	_yaw = atan2(to.x, to.z)


func him() -> Vector3:
	return who.global_position if who != null and is_instance_valid(who) else _spot


static func off(p: Vector3, at: Vector3, yaw: float) -> float:
	var f := Vector2(sin(yaw), cos(yaw))
	var d := Vector2(p.x - at.x, p.z - at.z)
	return d.distance_to(f * clampf(d.dot(f), -RUMP_M, NOSE_M))


func step(dt: float) -> void:
	var p := _hb.global_position
	var h := him()
	if who != null and is_instance_valid(who):
		_yaw = who.global_rotation.y
	if _was.is_finite() and _was.distance_to(h) < 1.0:
		_going = _going.lerp(Vector3(h.x - _was.x, 0.0, h.z - _was.z) / dt, 1.0 - exp(-6.0 * dt))
	else:
		_going = Vector3.ZERO
		_way.clear()
	_was = h
	var far := Vector2(h.x - p.x, h.z - p.z).length()
	rate = NAN
	dir = Vector3.ZERO
	speed = 0.0
	brake = 2.6
	_t += dt
	var walks := _going.length() > 0.4
	if not _way.is_empty() and (walks or _aim().distance_to(_place) > 0.35):
		_way.clear()
	if _hb.refusal != &"":
		_stuck += dt
		if _stuck > 0.5:
			_way.clear()
	else:
		_stuck = 0.0
	if not walks and far < PLAN_M and _way.is_empty():
		_look(p, h)
	if _along_side(p, dt, walks):
		pass
	elif walks and far < PLAN_M:
		_go_with(p, dt)
	elif not _way.is_empty():
		_follow(p)
	elif not _round_about(p, h, far, dt):
		_straight(p, h, far, dt, walks)
	done = done or _t > (MOST_S if _seeks_left == 4 else MOST_S * 2.0)
	# Whoever stands or steps before her: she stops, whatever she had in mind.
	var f := _hb.forward()
	var v := maxf(_hb.speed, 0.0)
	var now := off(h, p, _hb.heading)
	for k in 4:
		var t := 0.15 * float(k + 1)
		var then := off(h + _going * t, p + _hb.travel * v * t, _hb.heading + _hb.yaw_rate * t)
		if then < CLEAR_M - 0.04 and then < now - 0.01 and then < off(h + _going * t, p, _hb.heading) - 0.01 and (h - p).dot(f) > -RUMP_M:
			speed = 0.0
			brake = 9.0
			if now < CLEAR_M + 0.05:
				rate = 0.0
			break


## The place beside him as [x, z, yaw], on her side of him (his right first: one mounts from the left).
func _aim(side := 0.0, face := _face) -> Vector3:
	var s := side if side != 0.0 else (_side if _side != 0.0 else 1.0)
	var h := him()
	return Vector3(h.x - cos(_yaw) * BESIDE_M * s, h.z + sin(_yaw) * BESIDE_M * s, wrapf(_yaw + face, -PI, PI))


## She is there, or level with him while he walks.
func _along_side(p: Vector3, dt: float, walks: bool) -> bool:
	if _side == 0.0:
		return false
	if walks:
		_face = 0.0
	var a := _aim()
	var f := Vector2(sin(a.z), cos(a.z))
	var d := Vector2(a.x - p.x, a.y - p.z)
	var on := d.dot(f)
	var beside_m := d.dot(Vector2(f.y, -f.x))
	var turned := wrapf(a.z - _hb.heading, -PI, PI)
	if absf(on) > (1.6 if walks else 0.25) or absf(beside_m) > 0.4 or absf(turned) > 0.45:
		_level = 0.0 if absf(on) > 3.0 else _level
		return false
	if not walks:
		beside = true
		speed = 0.0
		rate = 0.0
		brake = 5.0
		done = _hb.speed < 0.3
		return true
	_level += dt
	speed = clampf(_going.length() + on * 1.2, 0.0, 4.5)
	rate = clampf(turned * 2.0 + beside_m * 0.9, -1.2, 1.2)
	brake = 4.0
	if _level > LEVEL_S:
		beside = true
		done = true
	return true


## He walks: she falls in beside him. From behind and from the side she makes for the line beside him and draws level; she who comes
## against him keeps a lane two bends wide off his way and turns about as he comes abreast.
func _go_with(p: Vector3, dt: float) -> void:
	var f := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var right := Vector3(-f.z, 0.0, f.x)
	var h := him()
	var rel := p - h
	var aside := rel.dot(right)
	var on := rel.dot(f)                              # she is so far before him
	if absf(aside) > 0.5:
		_side = signf(aside)
	elif _side == 0.0:                                # right before or behind him: to the side she looks to
		_side = 1.0 if _hb.forward().dot(right) > -0.1 else -1.0
	var turned := wrapf(_yaw - _hb.heading, -PI, PI)
	var goes := _going.length()
	var back := Vector3.ZERO
	if absf(turned) > 1.9 and on > 0.5:
		var lane := BESIDE_M + BEND_M * 2.0
		if on > goes * 1.9 + 0.5 or absf(aside) < lane - 0.6:
			back = right * _side * maxf(lane - absf(aside), 0.0) - f * clampf(on - 5.0, 0.0, 4.0) + right * _side * 0.05
			speed = 3.4
		else:
			back = f * 2.0 - right * _side * 2.0
			speed = 2.0
	else:
		var in_way := on > 0.0 and on < 12.0 and aside * _side < CLEAR_M      # before him on his own line: off it, at once
		var ahead := 1.0 if in_way else maxf(2.2, _hb.speed * 0.9)
		back = h + right * _side * BESIDE_M + f * (on + ahead) - p
		speed = clampf(goes - on * 0.9, 0.0, 4.6)
		if in_way:
			speed = maxf(speed, 3.0)
		elif absf(aside) < CLEAR_M and on < 0.0 and on > -(NOSE_M + 1.6):       # still behind his back: not up to him before she is beside
			speed = minf(speed, goes * 0.7)
		elif absf(turned) > 1.0:
			speed = minf(speed, 2.6)
	dir = _hb._around(Vector3(back.x, 0.0, back.z).normalized(), dt)


func _straight(p: Vector3, h: Vector3, far: float, dt: float, walks: bool) -> void:
	var to := Vector3(h.x - p.x, 0.0, h.z - p.z) / maxf(far, 0.01)
	var room := far - NOSE_M - FRONT_M
	if room <= 0.05:
		speed = 0.0
		brake = 5.0
		done = _hb.speed < 0.3 and _looked and not walks
		return
	dir = _hb._around(to, dt)
	speed = minf(sqrt(1.0 + 2.0 * SLOW_A * room) - 0.6, MountData.gait_speed(&"canter" if far < 25.0 else StringName(String(MountData.ride("call_speed_gait", "gallop")))))
	if room < 3.0:
		speed = minf(speed, MountData.gait_speed(&"walk"))


## The way round, once she makes no headway; false: there is none in hand, and she goes on as she did.
func _round_about(p: Vector3, h: Vector3, far: float, dt: float) -> bool:
	if not seeks:
		return false
	if _road_goal.is_finite() and Vector2(h.x - _road_goal.x, h.z - _road_goal.z).length() > 3.0:      # he is elsewhere by now
		_road.clear()
		_seek = {}
		_road_goal = Vector3.INF
		_road_end = false
		_best = INF
	# No headway: no nearer to him, and no farther from where she was either (she who goes round a cliff needs no help).
	if far < _best - 0.5 or not _from.is_finite() or Vector2(p.x - _from.x, p.z - _from.z).length() > 3.0:
		_best = minf(_best, far)
		_from = p
		_best_t = 0.0
	else:
		_best_t += dt
	if not _road.is_empty():
		if _road_end or _stuck > 1.0:
			if _road_end:
				speed = 0.0
				brake = 5.0
				done = _hb.speed < 0.3
				return true
			_road.clear()                       # something stands in it that was not there: again, from here
			_best_t = SEEK_AFTER_S
			return false
		while _road_at < _road.size() and Vector2(_road[_road_at].x - p.x, _road[_road_at].z - p.z).length() < 1.1:
			_road_at += 1
		if _road_at >= _road.size():
			_road_end = true
			return true
		var to := _road[_road_at] - p
		dir = Vector3(to.x, 0.0, to.z).normalized()
		var on := _road[mini(_road_at + 3, _road.size() - 1)] - p
		var bend := maxf(absf(dir.signed_angle_to(Vector3(on.x, 0.0, on.z).normalized(), Vector3.UP)) if Vector2(on.x, on.z).length() > 0.5 else 0.0, absf(_hb.forward().signed_angle_to(dir, Vector3.UP)))
		speed = lerpf(MountData.gait_speed(&"trot"), 1.3, smoothstep(0.15, 0.8, bend))
		if _road.size() - _road_at < 4:
			speed = minf(speed, MountData.gait_speed(&"walk"))
		brake = 6.0
		return true
	if _seek.is_empty():
		if _best_t < SEEK_AFTER_S or _seeks_left <= 0:
			return false
		speed = 0.0                               # she stands and looks about her while she seeks: the way begins where she is
		brake = 6.0
		dir = _hb.forward()
		if absf(_hb.speed) > 0.1:
			return true
		_seeks_left -= 1
		_road_goal = h
		_seek = {"from": p, "goal": h, "open": [[0.0, Vector2i.ZERO]], "cost": {Vector2i.ZERO: 0.0}, "prev": {}, "n": 0, "near": Vector2i.ZERO, "near_m": far}
	speed = 0.0
	dir = _hb.forward()
	_search()
	return true


func _cell(c: Vector2i) -> Vector3:
	var f: Vector3 = _seek["from"]
	var x := f.x + float(c.x) * SEEK_STEP_M
	var z := f.z + float(c.y) * SEEK_STEP_M
	return Vector3(x, _hb.terrain.ground_y(x, z), z)


## A few cells more of the shortest way (A*) on a grid laid from where she stood, each step asked of her own feelers. When it is
## found, or when there is none, the way to the cell nearest him becomes her road.
func _search() -> void:
	var open: Array = _seek["open"]
	var cost: Dictionary = _seek["cost"]
	var prev: Dictionary = _seek["prev"]
	var goal: Vector3 = _seek["goal"]
	var g2 := Vector2(goal.x, goal.z)
	var kept := [_hb._wet_at, _hb.balked, _hb._last_grade, _hb._last_front]
	var found := false
	for _i in SEEK_A_TICK:
		if open.is_empty() or int(_seek["n"]) >= SEEK_MOST:
			found = true
			break
		var c: Vector2i = (open.pop_back() as Array)[1]
		_seek["n"] = int(_seek["n"]) + 1
		var at := _cell(c)
		var m := Vector2(at.x, at.z).distance_to(g2)
		if m < float(_seek["near_m"]):
			_seek["near_m"] = m
			_seek["near"] = c
		if m < SEEK_NEAR_M:
			found = true
			break
		for k in 8:
			var d := Vector2i(roundi(cos(TAU * float(k) / 8.0)), roundi(sin(TAU * float(k) / 8.0)))
			var n := c + d
			var long := Vector2(d).length()
			var was: float = cost.get(n, INF)
			var g: float = float(cost[c]) + long
			if g >= was - 0.001:
				continue
			var yaw := atan2(float(d.x), float(d.y))
			var way := Vector3(sin(yaw), 0.0, cos(yaw))
			var to := _cell(n)
			if _hb._blocked_along(way, 1.0, at) != &"" or c != Vector2i.ZERO and _hb.refuses_at(at, yaw, true) or _hb.refuses_at(to, yaw, true):
				continue
			cost[n] = g
			prev[n] = c
			var f := g + Vector2(to.x, to.z).distance_to(g2) / SEEK_STEP_M
			var lo := 0
			var hi := open.size()
			while lo < hi:                          # the cheapest is the last
				var half := (lo + hi) >> 1
				if float((open[half] as Array)[0]) > f:
					lo = half + 1
				else:
					hi = half
			open.insert(lo, [f, n])
	_hb._wet_at = kept[0]
	_hb.balked = kept[1]
	_hb._last_grade = kept[2]
	_hb._last_front = kept[3]
	if not found:
		return
	var c: Vector2i = _seek["near"]
	var back: Array[Vector3] = []
	while c != Vector2i.ZERO:
		back.append(_cell(c))
		c = prev[c]
	back.reverse()
	_road = PackedVector3Array(back)
	_road_at = 0
	_road_end = false
	_seek = {}
	_stuck = 0.0
	if _road.is_empty():                              # nearer than she stands there is no way
		_road = PackedVector3Array([_hb.global_position])
		_road_end = true


## Along the way: the bend she is in, a little ahead of time, and back onto it from beside it.
func _follow(p: Vector3) -> void:
	var here := Vector2(p.x, p.z)
	while _at < _way.size() - 1 and here.distance_to(Vector2(_way[_at + 1].x, _way[_at + 1].y)) <= here.distance_to(Vector2(_way[_at].x, _way[_at].y)) + 0.001:
		_at += 1
	var w := _way[_at]
	var f := Vector2(sin(w.z), cos(w.z))
	var d := here - Vector2(w.x, w.y)
	var aside := d.dot(Vector2(f.y, -f.x))
	var turned := wrapf(w.z - _hb.heading, -PI, PI)
	if absf(aside) > 0.6 or absf(turned) > 0.9:                      # lost it: look again from here
		_way.clear()
		speed = minf(_hb.speed, 1.0)
		return
	var v := maxf(_hb.speed, 0.4)
	var lead := mini(_at + int(v * 0.32 / STEP_M + 0.5), _way.size() - 1)
	rate = _bend[lead] * v + turned * 2.6 - aside * 1.5
	speed = _cap[_at]
	if _at >= _way.size() - 1 or (Vector2(_way[-1].x, _way[-1].y) - here).dot(f) < 0.05 and _way.size() - _at < 4:
		speed = 0.0
		brake = 5.0
		if _hb.speed < 0.1:
			beside = true
			done = true


## The shortest free way to a place beside him from where she is, on either side of him: one way is looked at a tick.
func _look(p: Vector3, h: Vector3) -> void:
	var v := maxf(_hb.speed, BEND_V)
	_round = maxf(BEND_M, v / (MountData.turn_rate_at(v) * 0.8))
	var tries: Array[Dictionary] = []
	var before := absf(wrapf(atan2(p.x - h.x, p.z - h.z) - _yaw, -PI, PI)) < FRONT
	for face: float in ([PI, 0.0] if before else [0.0]):
		for s: float in [1.0, -1.0]:
			var a := _aim(s, face)
			for w: Array in _bends(Vector3(p.x, p.z, _hb.heading), a):
				if float(w[0]) < 30.0:
					tries.append({long = float(w[0]) + (0.0 if s > 0.0 else 0.8) + (30.0 if before and face == 0.0 else 0.0), way = w, side = s, face = face, to = a})
	if tries.is_empty():
		_looked = true
		return
	tries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.long) < float(b.long))
	if _next >= tries.size():
		_next = 0
		_looked = true
	var t := tries[_next]
	_next += 1
	if not _lay(t.way, p, h):
		_way.clear()
		return
	_next = 0
	_looked = false
	_side = t.side
	_face = t.face
	_place = t.to
	_at = 0


## The six ways of two bends and what is between them (Dubins), as [length, [bend, m], [bend, m], [bend, m]]; bend +1 to her left.
func _bends(from: Vector3, to: Vector3) -> Array:
	var r := _round
	var dx := (to.y - from.y) / r                     # (z is the plane's x, x its y: a heading grows to the left)
	var dy := (to.x - from.x) / r
	var d := Vector2(dx, dy).length()
	var th := atan2(dy, dx)
	var a := fposmod(from.z - th, TAU)
	var b := fposmod(to.z - th, TAU)
	var sa := sin(a)
	var sb := sin(b)
	var ca := cos(a)
	var cb := cos(b)
	var cab := cos(a - b)
	var out := []
	var q := 2.0 + d * d - 2.0 * cab + 2.0 * d * (sa - sb)
	if q >= 0.0:
		var t := atan2(cb - ca, d + sa - sb)
		out.append([1.0, fposmod(t - a, TAU), 0.0, sqrt(q), 1.0, fposmod(b - t, TAU)])
	q = 2.0 + d * d - 2.0 * cab + 2.0 * d * (sb - sa)
	if q >= 0.0:
		var t := atan2(ca - cb, d - sa + sb)
		out.append([-1.0, fposmod(a - t, TAU), 0.0, sqrt(q), -1.0, fposmod(t - b, TAU)])
	q = -2.0 + d * d + 2.0 * cab + 2.0 * d * (sa + sb)
	if q >= 0.0:
		var m := sqrt(q)
		var t := atan2(-ca - cb, d + sa + sb) - atan2(-2.0, m)
		out.append([1.0, fposmod(t - a, TAU), 0.0, m, -1.0, fposmod(t - b, TAU)])
	q = -2.0 + d * d + 2.0 * cab - 2.0 * d * (sa + sb)
	if q >= 0.0:
		var m := sqrt(q)
		var t := atan2(ca + cb, d - sa - sb) - atan2(2.0, m)
		out.append([-1.0, fposmod(a - t, TAU), 0.0, m, 1.0, fposmod(b - t, TAU)])
	q = (6.0 - d * d + 2.0 * cab + 2.0 * d * (sa - sb)) / 8.0
	if absf(q) <= 1.0:
		var m := fposmod(TAU - acos(q), TAU)
		var t := fposmod(a - atan2(ca - cb, d - sa + sb) + m * 0.5, TAU)
		out.append([-1.0, t, 1.0, m, -1.0, fposmod(a - b - t + m, TAU)])
	q = (6.0 - d * d + 2.0 * cab + 2.0 * d * (sb - sa)) / 8.0
	if absf(q) <= 1.0:
		var m := fposmod(TAU - acos(q), TAU)
		var t := fposmod(-a - atan2(ca - cb, d + sa - sb) + m * 0.5, TAU)
		out.append([1.0, t, -1.0, m, 1.0, fposmod(b - a - t + m, TAU)])
	var ways := []
	for w: Array in out:
		var parts := []
		var long := 0.0
		for i in 3:
			var m: float = float(w[i * 2 + 1]) * r
			if w[i * 2] != 0.0 and float(w[i * 2 + 1]) > TAU - 0.02:
				m = 0.0                                    # (a whole turn that is none)
			parts.append([w[i * 2], m])
			long += m
		ways.append([long, parts])
	return ways


## Lays the way out in steps; false when she would come too near him or the ground, water, a wall or a fence refuses it.
func _lay(way: Array, p: Vector3, h: Vector3) -> bool:
	_way.clear()
	_bend = PackedFloat32Array()
	var at := Vector3(p.x, p.z, _hb.heading)
	var near := off(h, p, _hb.heading)
	var long: float = way[0]
	var n := maxi(2, ceili(long / STEP_M))
	var ds := long / float(n)
	var ends: Array[float] = [way[1][0][1], float(way[1][0][1]) + float(way[1][1][1]), 1e9]
	for i in n + 1:
		var s := ds * float(i)
		var part := 0
		while part < 2 and s >= ends[part]:
			part += 1
		var k: float = float(way[1][part][0]) / _round
		_way.append(at)
		_bend.append(k if i < n else 0.0)
		var here := Vector3(at.x, p.y, at.y)
		var o := off(h, here, at.z)
		if o < CLEAR_M and not (o >= near - 0.005):       # (standing too near him already, she may go away from him)
			return false
		near = minf(o, CLEAR_M)
		if i % 2 == 0 and _hb.refuses_at(here, at.z, i == n):
			return false
		var left := ds                                      # (a bend may be shorter than a step)
		var to := s
		while left > 1e-5:
			while part < 2 and to >= ends[part] - 1e-6:
				part += 1
			var go := minf(left, ends[part] - to)
			var turn := float(way[1][part][0]) / _round * go
			at = Vector3(at.x + sin(at.z + turn * 0.5) * go, at.y + cos(at.z + turn * 0.5) * go, wrapf(at.z + turn, -PI, PI))
			to += go
			left -= go
	# How fast she may be where: a walk in the bends and on the last metres, more on a long straight, and time to slow for each.
	_cap.resize(n + 1)
	var bend_v := BEND_V if _round < BEND_M + 0.05 else maxf(BEND_V, _hb.speed)
	for i in range(n, -1, -1):
		var most := bend_v if _bend[i] != 0.0 else MountData.gait_speed(&"canter")
		_cap[i] = minf(most, 0.0 if i == n else sqrt(_cap[i + 1] * _cap[i + 1] + 2.0 * SLOW_A * ds))
	for i in n:
		_cap[i] = maxf(_cap[i], 0.5)
	return true
