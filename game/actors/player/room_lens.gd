extends RefCounted
## The third-person lens under a roof, when nobody fights: two states and no third.
##   ROOM  over his shoulder: he stands in the left or right third, never cut above the belt, the lens as wide as the room asks, the view
##         tipped a little down. The lens hangs on one straight line from his head, back and to the side, and never goes into a wall or
##         past one: where one is near behind him it changes to the shoulder that has room, or rises over him (RAISES) and looks down.
##         A post, a rail or a lamp on that line does not move it: it gives way in the picture (cuts()), and so does a door's open leaf
##         that stands before one side of it. In a hall, where there is room for the whole arm, it is the open's own lens: behind him.
##   OUT   his own eyes, his body gone, his hands up.
##         With his back near a wall it first goes further out to the side, close over his shoulder (WIDE_THIRD), then up. It never turns
##         his view: the picture's middle is where he looks, and where the key "forward" takes him.
## OUT comes only when ROOM has not been possible for OUT_S on end, ROOM again when there has been room for BACK_S and he has gone BACK_M
## from where it failed, or has stood with more than that behind him (MUCH_M) for STAYS_S.
## PlayerController asks step() once a frame and draws what stands here; the test is tests/test_room_lens.gd.

const ARM_M := 4.0                # as far as the lens goes (the arm of the open)
const HALL_FROM_M := 2.5          # with so much room it begins to go behind him ...
const HALL_M := 3.5               # ... and is there, as in the open
const NEAR_M := 1.0
const RAISES: Array[float] = [0.35, 0.7, 1.0, 1.2]      # rad: so much steeper over him, when neither shoulder has room
const UP_MOST := 1.3
const RAISE_RATE := 6.0
const GONE_M := 0.53               # with the lens nearer than this to his body he is not drawn, until it is BACK_AT_M off again; and it counts as no room
const BACK_AT_M := 0.57
const BESIDE_M := 0.45
const IN_MOST_MPS := 18.0         # no quicker than this it comes in
const IN_PASSAGE := 0.8
const PASSAGE_M := 0.95
const BETWEEN := 0.35
const LEAST_M := 0.58             # with less it looks for another place
const HOLD_M := 0.42              # with less in every place ROOM is not held, and after OUT_S his own eyes take over
const AT_HEAD_M := 0.75            # at his head (he is not drawn) no more than this is no room
const TOUCH_M := 0.12             # (nearer than this it does not come to his head; he is not drawn then, PlayerController)
const BACK_FROM_M := 0.75
const OUT_S := 0.35
const BACK_S := 0.5
const MUCH_M := 0.85
const STAYS_S := 0.3
const AHEAD_S := 0.35              # who looks round has other walls behind him in a moment: what is free there so long from now counts too
const AHEAD_MOST := 1.0            # rad
const SIDE_RATE := 7.0
const RAISED_OUT := 0.45
const BACK_M := 0.6
const WALL_CLEAR_M := 0.14
const SLAB_M := 0.6               # looked so deep into a wall
const THIN_M := 0.32              # what is no thicker, with free air on both sides of it, is a thin thing
const THIN_ROUND_M := 0.52         # (no less than _to_wall asks, or the lens hears only at the last moment that it may not stand there, and leaps)
const POST_M := 0.31               # (a post of 0.2 m is 0.28 across its corners: asked nearer than that it was met itself, and was a wall)
const EYE_AHEAD_S := 0.08         # so long before a wall stands between his eyes and the lens it sets out
const END_M := 0.37                # free so far to both sides of it, it is no wall ...
const END_SOON_M := 0.5           # ... and with less than this it will be one in a moment
const IN_STEP_M := 0.28
const OVER_HEAD_M := 0.15
const THIRD := 0.37               # of half the picture's width: he stands this far from its middle
const WIDE_THIRD := 0.66          # ... and so far where there is little room behind him
const BELT_AT := -0.86            # of half the picture's height
const CROWN_AT := 0.90
const TURN_ROOM := 3.0            # m a rad: so early the lens comes in for what it turns toward
const LOOKS: Array[float] = [0.0, 0.12, -0.12, 0.3, -0.3, 0.6, -0.6]
const IN_RATE := 9.0
const LET_OUT_RATE := 2.2
const LET_OUT_WAIT_S := 0.3
const WIDER_FAR := 6.0            # degrees on the hero's angle: with a long arm, and with the shortest
const WIDER_NEAR := 18.0
const ROOF_M := 7.0
const ASK_EVERY := 6

const TUBE_M := 0.5                # so wide about the line from the lens to him things give way
const SIDES: Array[float] = [-0.6, -0.28, 0.28, 0.6]     # beside him, for each metre of the lens's distance
const LEAF_M := 0.16              # what is no thicker is a leaf, a board, a lamp
const LEAF_NEAR_M := 2.2
const LEAF_WIDE_M := 1.05          # ... and ends within so much
const LEAF_HIGH_M := 2.25
const LEAF_ALONE_M := 0.10        # hung on a wall (a door) it has one end only: then no thicker than this
static var on := true             # (false: the lens of before; tests and films)
static var into_walls := false    # (true: a planted fault, test_room_lens)
static var before := 0            # (planted faults, added up: 1 it hears late what it may not pass, 2 room counts while he turns, 4 slow from shoulder to shoulder, 8 it changes the shoulder only when the wall is there, 16 a post met at its corner is a wall to his eyes' line, and no wall is heard coming there, 32 it goes higher over him only when it stands closer yet, 64 room that it cannot come to counts as room)
static var turns := 0.0           # (rad, a planted fault: so far the picture is turned from where he looks)
static var _cut_mats: Array = []
static var _cut_lock := Mutex.new()       # (houses are drawn by workers)

var out := false                  # his own eyes
var arm := ARM_M
var side := 1.0                   # -1 .. 1, on its way from one shoulder to the other
var fov_add := WIDER_FAR
var basis := Basis.IDENTITY
var lens := Vector3.ZERO
var changes := 0
var roofed := false
var room_m := ARM_M              # what the last look round found
var thin := false                 # a thin thing is between the lens and him

var reach := ARM_M                # the arm asked for (the wheel, a host's shorter boom)
var _hall := 0.0
var _raise := 0.0
var at_his_head := false
var begins := Vector3.ZERO         # where its line begins, over his head
var _want_raise := 0.0
var _wide := 0.0
var _want_wide := 0.0
var _much_t := 0.0
var _sides := [0.0, 0.0, 0.0, 0.0]
var _init_ := false
var _want_side := 1.0
var _side_t := 0.0
var _beside := 0.0
var _narrow := 0.0
var _bad_t := 0.0
var _good_t := 0.0
var _clear_t := 0.0
var _out_at := Vector3.ZERO
var _head := Vector3.ZERO         # over the ground he stands on, smoothed
var _belt_y := 0.93
var _crown_y := 1.72
var _roof_n := 0
var _roof_ask := 0
var _cut := 0.0
var _tube_m := TUBE_M
var _q := PhysicsRayQueryParameters3D.new()


## `m` (a house's own material, shaders/voxel.gdshader) gives way where a thin thing stands between the lens and him.
static func cuts(m: ShaderMaterial) -> void:
	_cut_lock.lock()
	var live := _cut_mats.filter(func(w: WeakRef) -> bool: return is_instance_valid(w.get_ref()))
	live.append(weakref(m))
	_cut_mats = live
	_cut_lock.unlock()


func reset() -> void:
	_init_ = false
	out = false
	_bad_t = 0.0
	_good_t = 0.0
	give_way(Vector3.ZERO, 0.0)


## Whether he is under a roof with walls about him (asked every few frames; it takes two answers to go in and four to come out).
func under_roof(space: PhysicsDirectSpaceState3D, feet: Vector3, excl: Array[RID]) -> bool:
	_roof_ask -= 1
	if _roof_ask > 0:
		return roofed
	_roof_ask = ASK_EVERY
	_q.exclude = excl
	var from := feet + Vector3(0.0, 1.4, 0.0)
	var yes := _ray(space, from, from + Vector3(0.0, ROOF_M, 0.0)) < INF
	if yes:
		var n := 0
		for i in 8:
			n += int(_ray(space, from, from + Vector3(sin(i * TAU / 8.0), 0.0, cos(i * TAU / 8.0)) * 9.0) < INF)
		yes = n >= 5
	_roof_n = clampi(_roof_n + (1 if yes else -1), 0, 4)
	if _roof_n >= 2 and yes and not roofed or _roof_n == 4:
		roofed = true
		_roof_n = 4
	elif _roof_n == 0:
		roofed = false
	return roofed


func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> float:
	_q.from = a
	_q.to = b
	_q.collision_mask = 1
	var h := space.intersect_ray(_q)
	return a.distance_to(h["position"]) if not h.is_empty() else INF


## How far along `way` from `from` the lens may stand: WALL_CLEAR_M off the wall's face, however aslant it comes to it. Things that are thin
## it passes; their distances go into `past`.
func _free(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, past: Array) -> float:
	var at := 0.0
	var before := -1.0                  # before the first thin thing
	for _i in 4:
		_q.from = from + way * at
		_q.to = from + way * reach
		_q.collision_mask = 1
		var hit := space.intersect_ray(_q)
		if hit.is_empty():
			return reach
		var h := from.distance_to(hit["position"])
		var clear := WALL_CLEAR_M / maxf(absf((hit["normal"] as Vector3).dot(way)), 0.25)
		var t := _ray(space, from + way * (h + SLAB_M), from + way * h)
		var deep := SLAB_M if t == INF or t > SLAB_M - 0.03 else SLAB_M - t
		if deep <= THIN_M and _is_thin(space, from + way * h, way, deep):
			past.append(Vector2(h, deep))
			if before < 0.0:
				before = maxf(h - clear, 0.0)
			at = h + deep + 0.03
			if at >= reach:
				return before
			continue
		return maxf(h - clear, 0.0) if h - clear >= at or before < 0.0 else before
	return before if before >= 0.0 else maxf(at, 0.0)


## No further than this from `from`, of `far`, before a wall. (What is thin all the same, or has its end just there, _free has seen coming: for
## that the lens does not leap.)
func _to_wall(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, far: float) -> float:
	_q.from = from
	_q.to = from + way * (far + 0.08)
	_q.collision_mask = 1
	var hit := space.intersect_ray(_q)
	if hit.is_empty():
		return far
	var at: Vector3 = hit["position"]
	var h := from.distance_to(at)
	var t := _ray(space, at + way, at)
	var soon := false
	if t < INF and 1.0 - t <= 0.33:
		var side := way.cross(Vector3.UP).normalized()
		for e: Vector3 in [side, side.cross(way).normalized()]:
			var free := func(m: float) -> bool: return _ray(space, at + e * m - way * 0.1, at + e * m + way * 0.45) == INF and _ray(space, at - e * m - way * 0.1, at - e * m + way * 0.45) == INF
			if free.call(0.28 if before & 16 else POST_M) and free.call(0.42 if before & 16 else END_M):
				if before & 16 or free.call(END_SOON_M):
					return far
				soon = true                  # (a wall is coming near beside it: in, but not in one tick)
	if soon:
		return maxf(h - 0.08, far - IN_STEP_M)
	return h - 0.08


func _is_thin(space: PhysicsDirectSpaceState3D, at: Vector3, way: Vector3, deep: float) -> bool:
	var across := way.cross(Vector3.UP).normalized()
	for e: Vector3 in [across, across.cross(way).normalized()]:
		var free := true
		for s: float in ([0.34, -0.34] if before & 1 else [THIN_ROUND_M, -THIN_ROUND_M]):
			free = free and _ray(space, at + e * s - way * 0.12, at + e * s + way * (deep + 0.12)) == INF
		if free:
			return true
	return false


func _way(yaw: float, up: float, s: float, slant: float) -> Vector3:
	var b := Basis(Vector3.UP, yaw)
	return ((b.z + b.x * s * slant) * cos(up) + Vector3.UP * sin(up)).normalized()


## `head`, `hips`: his bones where they are drawn. `angle`: the hero's own vertical angle of view (degrees), `aspect` of the picture.
func step(space: PhysicsDirectSpaceState3D, feet: Vector3, head: Vector3, hips: Vector3, yaw: float, pitch: float, angle: float,
		aspect: float, size: float, excl: Array[RID], dt: float) -> void:
	var snap := not _init_ or dt <= 0.0 or feet.distance_to(_last) > 3.0
	if snap:
		out = false
	var stands := dt > 0.0 and feet.distance_to(_last) < 0.3 * dt
	_last = feet
	_init_ = true
	_turning = 0.0 if snap else lerpf(_turning, angle_difference(_yaw_was, yaw) / dt, 1.0 - exp(-12.0 * dt))
	_yaw_was = yaw
	_q.exclude = excl
	var soft := func(rate: float) -> float: return 1.0 if snap else 1.0 - exp(-rate * dt)
	var over := head - feet
	var tall: float = feet.y + over.y - 0.1 * size
	_head = Vector3(feet.x, clampf(lerpf(_head.y, tall, soft.call(9.0)), tall - 0.5, tall + 0.5), feet.z)
	_belt_y = lerpf(_belt_y, hips.y - feet.y, soft.call(6.0))
	_crown_y = lerpf(_crown_y, over.y + 0.24 * size, soft.call(6.0))
	var half := deg_to_rad(angle + fov_add) * 0.5
	if snap:
		_wide = 0.0
		_want_wide = 0.0
	var third := lerpf(THIRD, WIDE_THIRD, _wide) * tan(half) * aspect
	var up := clampf(-pitch * 0.9, -0.15, 1.0)
	# How much of a hall it is: what is free straight behind him and over his shoulder, whichever the lens has now.
	var from := _head + Vector3(0.0, OVER_HEAD_M * size, 0.0)
	# (and as free to both sides of that: through a doorway behind him it is no hall)
	var wide := minf(_free(space, from, _way(yaw, up, 0.0, 0.0), []), _free(space, from, _way(yaw, up, _want_side, third), []))
	for turned: float in [-0.5, 0.5]:
		if wide > HALL_FROM_M:
			wide = minf(wide, _free(space, from, _way(yaw + turned, up, 0.0, 0.0), []))
	var hall := smoothstep(minf(HALL_FROM_M, reach * 0.65), minf(HALL_M, reach * 0.9), wide)
	_hall = hall if snap else move_toward(_hall, hall, (1.2 if hall > _hall else 3.5) * dt)
	var slant := third * (1.0 - _hall)
	from.y = _head.y + lerpf(OVER_HEAD_M, 0.0, _hall) * size
	var lid := _ray(space, _head, from + Vector3(0.0, 0.12, 0.0))         # (under a stair there is no air over his head)
	if lid < INF:
		from.y = _head.y + maxf(lid - 0.12, 0.0)
	var level := up
	if snap or before & 64 or absf(angle_difference(yaw, _stop_yaw)) > 0.15 or feet.distance_to(_stop_feet) > 0.2:
		_stop = [INF, INF, INF]
		_stop_yaw = yaw
		_stop_feet = feet
	var here := minf(_free(space, from, _way(yaw, level, _want_side, slant), []), _stop[int(_want_side > 0.0)]) if _want_raise > 0.0 else 0.0
	up = minf(level + _raise, maxf(UP_MOST, level))
	slant /= (maxf(cos(_raise), 0.55) if before & 4 else lerpf(1.0, RAISED_OUT, minf(_raise, 1.0)))      # (seen from above he goes to the middle)
	var past := []
	var got := reach
	for look in LOOKS:
		var a := _free(space, from, _way(yaw + look, up, side, slant), past if look == 0.0 else [])
		got = minf(got, a + absf(look) * TURN_ROOM)
	got = minf(got, _stop[2 if _raise > 0.0 else int(side > 0.0)])
	if into_walls:
		got = maxf(got, NEAR_M)
	var tight := got < LEAST_M
	# where he will be looking in a moment: a shoulder that has a wall there is left while there is still time, and no room counts that ends there
	var soon := clampf(_turning * AHEAD_S, -AHEAD_MOST, AHEAD_MOST)
	var then := got if absf(soon) < 0.1 else _free(space, from, _way(yaw + soon, level, _want_side, slant), [])
	var ends_soon := then < LEAST_M and not before & 8
	# a door's jamb or a pillar close beside the lens fills a third of the picture: nearer to him it stands before that
	var right := Basis(Vector3.UP, yaw).x * _want_side
	var full := _way(yaw, up, _want_side, slant)
	var beside := _ray(space, from + full * got * size, from + full * got * size + right * BESIDE_M) < INF or got > NEAR_M and past.is_empty() and _ray(space, from, from + full * got * size) < INF
	if beside and got > NEAR_M:
		for part: float in [0.85, 0.7, 0.55]:
			var a := maxf(got * part, NEAR_M)
			if _ray(space, from + full * a * size, from + full * a * size + right * BESIDE_M) == INF and _ray(space, from, from + full * a * size) == INF:
				got = a
				beside = false
				break
	_beside = move_toward(_beside, 1.0 if beside else 0.0, 3.0 * dt) if not snap else float(beside)
	# the other shoulder, when there is more room behind it
	var there := _free(space, from, _way(yaw, level, -_want_side, slant), []) if (got < 0.95 or ends_soon or _want_raise > 0.0) and signf(side) == _want_side and absf(side) > 0.5 else 0.0
	there = minf(there, _stop[int(_want_side < 0.0)])
	var over_there := there > maxf(here, got) + 0.5 or there >= LEAST_M + 0.1 and (tight or _want_raise > 0.0) and here < LEAST_M
	if ends_soon and not over_there and there >= LEAST_M + 0.1 and signf(side) == _want_side and absf(side) > 0.5:
		over_there = _free(space, from, _way(yaw + soon, level, -_want_side, slant), []) >= LEAST_M + 0.3
	# neither has any: further out over the shoulder it has
	var plain := THIRD * tan(half) * aspect * (1.0 - _hall)
	var far_out := WIDE_THIRD * tan(half) * aspect * (1.0 - _hall)
	if _want_wide > 0.0 or tight and not over_there:
		var close := _free(space, from, _way(yaw, level, _want_side, plain), [])
		_want_wide = float(close < LEAST_M + (0.3 if _want_wide > 0.0 else 0.0) and _free(space, from, _way(yaw, level, _want_side, far_out), []) > close + 0.06)
	_wide = _want_wide if snap else move_toward(_wide, _want_wide, 3.0 * dt)
	if _want_wide > 0.0:
		slant = far_out
	# nor there: over him, no steeper than it must; down again when there is room behind him
	if _want_raise > 0.0 and here >= NEAR_M:
		_want_raise = 0.0
	elif (tight or at_his_head and got < AT_HEAD_M and not before & 32) and not over_there:       # (so near that he is not drawn: higher, before his own eyes take over)
		var best := got
		for r: float in RAISES:
			var a := _free(space, from, _way(yaw, minf(level + r, maxf(UP_MOST, level)), _want_side, slant), [])
			if a > best + 0.05 and best < LEAST_M + 0.22:
				best = a
				_want_raise = r
	_raise = _want_raise if snap else move_toward(_raise, _want_raise, RAISE_RATE * dt)
	if not over_there and beside and absf(side) > 0.25 and signf(side) == _want_side:
		# over the shoulder that has air beside it
		var other := from + _way(yaw, up, -_want_side, slant) * arm * size
		over_there = _ray(space, other, other - right * (BESIDE_M + 0.35)) == INF and _ray(space, from, other) == INF
	_side_t = _side_t + dt if over_there else 0.0
	if _side_t > (0.25 if tight and before & 8 else 0.08 if tight or ends_soon else 0.4) or snap and over_there:
		_want_side = -_want_side
		_side_t = 0.0
	# between two walls (a passage, a stair between its walls) near the middle, or the one beside the lens fills the picture
	var narrow := _ray(space, _head, _head + right * PASSAGE_M) < INF and _ray(space, _head, _head - right * PASSAGE_M) < INF
	_narrow = move_toward(_narrow, float(narrow), 5.0 * dt) if not snap else float(narrow)
	var to_side := _want_side * minf(lerpf(1.0, IN_PASSAGE, _beside), lerpf(1.0, BETWEEN, _narrow))
	side = move_toward(side, to_side, (4.5 if before & 4 else SIDE_RATE) * dt) if not snap else to_side
	# the state
	_bad_t = _bad_t + dt * (1.0 if got > 0.25 else 2.0) if got < HOLD_M or at_his_head and got < AT_HEAD_M else 0.0
	_good_t = _good_t + dt if got >= BACK_FROM_M else 0.0
	_much_t = _much_t + dt if got >= MUCH_M and (then >= MUCH_M or before & 2) else 0.0
	# (who looks round and will have room in a moment waits for it a little longer)
	if not out and (_bad_t >= (OUT_S if then < LEAST_M or before & 2 else 2.0 * OUT_S) or snap and got < HOLD_M):
		out = true
		_out_at = feet
		_good_t = 0.0
		changes += 1
	elif out and (_good_t >= BACK_S and feet.distance_to(_out_at) >= BACK_M or _much_t >= STAYS_S):
		out = false
		arm = got
		changes += 1
	elif out and got < HOLD_M:
		_out_at = feet                  # (room is counted from the last place that had none)
	room_m = got
	got = maxf(got, TOUCH_M)
	var arm_was := arm
	if snap:
		arm = got
	elif got < arm:
		_clear_t = 0.0
		arm = maxf(got, maxf(arm - IN_MOST_MPS * dt, lerpf(arm, got, soft.call(IN_RATE * 2.5))))
	else:
		_clear_t += dt
		if at_his_head:
			arm = lerpf(arm, got, soft.call(LET_OUT_RATE * 3.0))
		elif _clear_t > LET_OUT_WAIT_S:
			arm = lerpf(arm, got, soft.call(LET_OUT_RATE))
	fov_add = lerpf(fov_add, lerpf(WIDER_NEAR, WIDER_FAR, smoothstep(0.6, 1.9, arm)) * (1.0 - _hall), soft.call(5.0))
	up = minf(level + _raise, maxf(UP_MOST, level))
	slant = third * (1.0 - _hall) / (maxf(cos(_raise), 0.55) if before & 4 else lerpf(1.0, RAISED_OUT, minf(_raise, 1.0)))
	var way := _way(yaw, up, side, slant)
	if not into_walls:                    # (it has gone on to the side since it was asked)
		var on_way := []
		_free(space, from, way, on_way)
		var wished := arm
		stopped_by = 0
		arm = clampf(_to_wall(space, from, way, arm * size) / size, TOUCH_M, arm)
		stopped_by = 1 if arm < wished - 0.01 else 0
		for d: Vector2 in on_way:         # not in a post either: before it, or on its way out past it
			if arm * size > d.x - 0.08 and arm * size < d.x + d.y + 0.06:
				var past_it := d.x + d.y + 0.07
				var goes := got * size > past_it + 0.03 and got > arm and _to_wall(space, from, way, past_it) >= past_it      # (the edge of a leaf or a partition is a wall to who stands so)
				arm = (past_it if goes else maxf(d.x - 0.1, TOUCH_M)) / size
				stopped_by = stopped_by if goes else 2
		# on a stair the line begins where his head was a moment ago: nor is there a wall between the lens and where it is
		var goes_on := (head - _head_was).limit_length(0.12) if not snap else Vector3.ZERO      # (nor where it will be when this is drawn)
		for i in 4:
			if i == 3 and (snap or before & 16 or absf(_turning) < 0.2):
				break
			var eye := head + Vector3(0.0, 0.1, 0.0) + (goes_on if i == 1 else Vector3.ZERO)
			var to := from + (way if i < 3 else _way(yaw + _turning * EYE_AHEAD_S, up, side, slant)) * arm * size - eye
			var clear := _to_wall(space, eye, to.normalized(), to.length())
			if clear < to.length():
				stopped_by = 3
				arm = maxf(arm * clampf(clear / to.length(), 0.0, 1.0), TOUCH_M if i < 3 else minf(arm, arm_was - IN_STEP_M))      # (one step in a tick, whoever asks for it)
		# a third of a second standing in one place short of the room it was promised
		_stop_t = _stop_t + dt if stands and stopped_by > 0 and arm < LEAST_M and got > arm + 0.15 and absf(_turning) < 0.2 and absf(side - to_side) < 0.05 and absf(_raise - _want_raise) < 0.02 else 0.0
		if _stop_t > 0.3:
			_stop[2 if _raise > 0.0 else int(side > 0.0)] = arm
			_stop_t = 0.0
	_head_was = head
	lens = from + way * arm * size
	begins = from
	at_his_head = Geometry3D.get_closest_point_to_segment(lens, hips, head + Vector3(0.0, 0.15 * size, 0.0)).distance_to(lens) < (BACK_AT_M if at_his_head else GONE_M) * size
	half = deg_to_rad(angle + fov_add) * 0.5
	var depth := maxf(minf(Vector2(lens.x - feet.x, lens.z - feet.z).dot(Vector2(sin(yaw), cos(yaw))), Vector2(lens.x - hips.x, lens.z - hips.z).dot(Vector2(sin(yaw), cos(yaw)))), 0.2)
	var k := tan(half)
	var belt := atan2(feet.y + _belt_y - lens.y, depth) + atan(-BELT_AT * k)
	var crown := atan2(feet.y + _crown_y - lens.y, depth) - atan(CROWN_AT * k)
	var p := minf(maxf(pitch + lerpf(0.06, 0.10, _hall), crown), belt)
	basis = Basis.from_euler(Vector3(p, yaw + turns, 0.0))
	thin = past.any(func(d: Vector2) -> bool: return d.x < arm * size)
	# What is between the lens and him gives way (a lamp has no body to ask for); and a leaf, a post, a lamp's chain that stands near the
	# lens before one side of the picture: looked for toward four places beside him.
	_cut = move_toward(_cut, 0.0 if out else 1.0, 5.0 * dt) if not snap else float(not out)
	var chest := feet + Vector3(0.0, 1.2 * size, 0.0)
	var foes: Array[Vector4] = []
	for i in 4:
		var to := chest + Basis(Vector3.UP, yaw).x * SIDES[i] * maxf(depth, 1.0)
		var way_to := to - lens
		var far := way_to.length()
		way_to /= maxf(far, 0.01)
		var is_leaf := far > 1.4 and _is_leaf(space, way_to, minf(far - 0.6, LEAF_NEAR_M))
		_sides[i] = move_toward(_sides[i], 1.0 if is_leaf and not out else 0.0, 5.0 * dt)
		foes.append(Vector4(to.x, to.y, to.z, _sides[i]))
	var wide_now := _tube(space, chest)
	_tube_m = wide_now if snap or wide_now < _tube_m else move_toward(_tube_m, wide_now, 1.5 * dt)
	give_way(chest, _cut, foes, _tube_m)


## Whether what stands along `way_to` before the lens is a door's leaf, a board, a lamp: thin, and with an end near. A house's wall is
## neither, however thin it is (it faded, and the garden stood in the room).
func _is_leaf(space: PhysicsDirectSpaceState3D, way_to: Vector3, far: float) -> bool:
	_q.from = lens
	_q.to = lens + way_to * far
	var h := space.intersect_ray(_q)
	if h.is_empty():
		return false
	var at: Vector3 = h["position"]
	var n: Vector3 = h["normal"]
	if absf(n.y) > 0.7:
		return false
	n = (n * Vector3(1, 0, 1)).normalized() * (1.0 if n.dot(way_to) < 0.0 else -1.0)
	var t := _ray(space, at - n * 0.4, at + n * 0.02)
	var deep := 0.4 - t
	if t == INF or deep > LEAF_M:
		return false
	var across := n.cross(Vector3.UP)
	var ends := 0
	for s: float in [1.0, -1.0]:
		ends += int(_ray(space, at + across * s * LEAF_WIDE_M + n * 0.1, at + across * s * LEAF_WIDE_M - n * 0.5) == INF)
	if not (ends == 2 or ends == 1 and deep <= LEAF_ALONE_M and _over_it(space, at, n)):
		return false
	# (with the open behind it, it stays: a hole with the garden in it is worse than a door)
	return _room_past(space, at + way_to * 0.3, way_to)


## Whether who looks on along `way` from `at` sees a room, not the open behind the house.
func _room_past(space: PhysicsDirectSpaceState3D, at: Vector3, way: Vector3) -> bool:
	for m: float in [0.3, 1.0]:
		if _ray(space, at, at + way * m) == INF and _ray(space, at + way * m, at + way * m + Vector3(0.0, ROOF_M, 0.0)) == INF:
			return false
	return _ray(space, at, at + way * 12.0) < INF


## How wide (m) that may be: no wall, floor or ceiling beside the line is in it (the garden stood in the hole, or half a partition).
func _tube(space: PhysicsDirectSpaceState3D, chest: Vector3) -> float:
	var way := lens.direction_to(chest)
	var far := lens.distance_to(chest)
	var side_ := way.cross(Vector3.UP).normalized()
	var up_ := side_.cross(way).normalized()
	var least := TUBE_M
	for k: float in [0.0, 0.3, 0.6, 0.85]:
		var at := lens + way * far * k
		for d: Vector3 in [side_, -side_, up_, -up_, (side_ + up_).normalized(), (side_ - up_).normalized(), (up_ - side_).normalized(), (-up_ - side_).normalized()]:
			var h := _ray(space, at, at + d * (TUBE_M + 0.05))
			if h < least + 0.05 and not (_is_thin(space, at + d * h, d, THIN_M) and _room_past(space, at + d * (h + THIN_M + 0.02), d)):
				least = minf(least, maxf(h - 0.05, 0.0))
	return least


## Air over a thing at a door's height: a leaf has it, a wall beside a doorway goes on to the ceiling.
func _over_it(space: PhysicsDirectSpaceState3D, at: Vector3, n: Vector3) -> bool:
	var top := Vector3(at.x, _last.y + LEAF_HIGH_M, at.z)
	return _ray(space, top + n * 0.1, top - n * 0.5) == INF


## No higher than this may a lens at `at` look for his belt to stay in the picture (rad; `half`: half its angle).
func belt_pitch(at: Vector3, feet: Vector3, yaw: float, half: float) -> float:
	var depth := maxf(Vector2(at.x - feet.x, at.z - feet.z).dot(Vector2(sin(yaw), cos(yaw))), 0.2)
	return atan2(feet.y + _belt_y - at.y, depth) + atan(-BELT_AT * tan(half))


var _last := Vector3.ZERO
## What looks free and is not: a thing thin enough to pass, whose other side has no place for the lens. Where it was stopped so, over each
## shoulder and raised, is all the room there is, until he turns or goes on.
var _stop := [INF, INF, INF]
var _stop_t := 0.0
var _stop_yaw := 0.0
var _stop_feet := Vector3.ZERO
var stopped_by := 0                # (1 a wall on its line, 2 a thin thing it does not get past, 3 a wall before his eyes)
var _head_was := Vector3.ZERO
var _yaw_was := 0.0
var _turning := 0.0                # rad a second


static var _given := 0.0

static func give_way(chest: Vector3, how_far: float, sides: Array[Vector4] = [], wide := TUBE_M) -> void:
	if how_far <= 0.0 and _given <= 0.0:
		return
	_given = how_far
	_cut_lock.lock()
	var all := _cut_mats
	_cut_lock.unlock()
	for w: WeakRef in all:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			m.set_shader_parameter(&"canopy_cut", how_far)
			m.set_shader_parameter(&"canopy_hero", chest)
			m.set_shader_parameter(&"canopy_radius", Vector2(maxf(wide * 0.9, 0.001), maxf(wide, 0.002)))
			if not sides.is_empty():
				m.set_shader_parameter(&"canopy_foes", sides)
			m.set_shader_parameter(&"canopy_trunk_m", -10000.0)
