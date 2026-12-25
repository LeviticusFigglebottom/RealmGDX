class_name BenchSeat
extends RefCounted
## The hero on a bench as the people sit there: one of these from the moment he goes to it until he stands on his feet
## again. RigActor.take_seat makes it and _move steps it. A capsule cannot stand where a bench is, so from the moment he
## lets himself down nothing pushes him and nothing holds him but this; he can still be struck.
##   goes   he walks to where he sits down from
##   down   he turns and lets himself down
##   sits
##   up     onto his feet, where there is room: before the seat, beside it, behind it, else where he came from
## stand_place() is where he would stand now: what a save writes.

enum {GOES, DOWN, SITS, UP}

const FAR := 2.4                  # m: from further he is set down by the bench first (he came in at a door)
const WALK_MPS := 1.4
const WALK_S := 2.0               # no longer than this on the way, whatever stands in it
const NEAR := 0.12
const DOWN_S := 1.05
const UP_S := 0.85
const OVER_S := 1.05              # longer, over the bench
## Over the bench from behind it, 0 (stands behind it) .. 1 (sits): the seat comes nearly to the top of his legs, so the one
## goes over it, he stands astride, and the other follows. Getting up is the same backwards. Rows [when, value]; of a leg
## [when, thigh, knee] in degrees, and it is his own pose before the first row and the seat's after the last.
## No thigh goes higher than level: that is as far as a skirt lies over it (FigureCloth).
const OVER_GO: Array[Vector2] = [Vector2(0, 0), Vector2(0.12, 0.1), Vector2(0.22, 0.35), Vector2(0.42, 0.88), Vector2(0.52, 0.96), Vector2(0.66, 0.97), Vector2(1, 1)]
const OVER_LIFT: Array[Vector2] = [Vector2(0, 0), Vector2(0.12, 0.03), Vector2(0.22, 0.07), Vector2(0.4, 0.075), Vector2(0.46, 0.075), Vector2(0.5, 0.05),
	Vector2(0.58, 0.13), Vector2(0.66, 0.1), Vector2(0.73, 0.09), Vector2(0.82, 0.02), Vector2(1, 0)]
const FIRST_LEG: Array[Vector3] = [Vector3(0.12, -60, 145), Vector3(0.22, -95, 150), Vector3(0.4, -95, 150), Vector3(0.48, -97, 84),
	Vector3(0.56, -34, 14), Vector3(0.7, -34, 14)]
const OTHER_LEG: Array[Vector3] = [Vector3(0.22, 7, 3), Vector3(0.42, 26, 6), Vector3(0.5, 24, 130), Vector3(0.58, -55, 150), Vector3(0.66, -95, 150),
	Vector3(0.73, -95, 108), Vector3(0.82, -86, 82)]
const UP_STRUCK_S := 0.4
const TAKEN := 0.8                # m in a tick that were not his: something else has set him down elsewhere
const SEAT_VOX := 7.0             # the seat's height (SCALE.md), as the people's
const FLOOR_M := 0.35             # the floor he stands up on is within this of the seat's
## Where he can stand by a seat: m to his left and before him, the best first.
const SPOTS: Array[Vector2] = [Vector2(0, 0.62), Vector2(0.5, 0.62), Vector2(-0.5, 0.62), Vector2(0.72, 0), Vector2(-0.72, 0),
	Vector2(0, -0.66), Vector2(0.55, -0.66), Vector2(-0.55, -0.66), Vector2(1.15, 0), Vector2(-1.15, 0), Vector2(0, 1.1), Vector2(0, -1.1),
	Vector2(1.15, -0.9), Vector2(-1.15, -0.9)]

var at := Vector3.ZERO            # the floor under the seat
var yaw := 0.0                    # the way he looks there
var phase := GOES
var k := 0.0                      # how far he sits, 0 .. 1 (the pose follows it)
var came_from := Vector3.ZERO
var spot := Vector3.ZERO          # where he stood last, or would stand

var _t := 0.0
var _long := 1.0
var _from := Vector3.ZERO
var _from_yaw := 0.0
var _from_k := 0.0
var _over := false                # the bench is between him and the seat
var _from_x := 1.0
var _x := 0.0                     # where in OVER_* he is
var _put := Vector3.INF
var _hit: Dictionary = {}
var _let_go := false              # the key he came with is up: from now on a step is a step


func _init(a: RigActor, at_: Vector3, yaw_: float) -> void:
	at = at_
	yaw = yaw_
	came_from = a.global_position
	_hit = a.last_hit
	var free := _spots(a, Vector3.ZERO)
	spot = came_from
	if came_from.distance_to(at) > FAR:
		if not free.is_empty():
			spot = free[0]
			came_from = spot
		a.global_position = spot
		a.velocity = Vector3.ZERO
		TickSmooth.reset(a)
		return
	var best := Vector2(came_from.x - at.x, came_from.z - at.z).length() - 0.9      # near enough already: from where he stands
	if best <= 0.0:
		return
	best = INF
	for p: Vector3 in free:
		if p.distance_to(came_from) < best:
			best = p.distance_to(came_from)
			spot = p


func stand_place(a: RigActor) -> Vector3:
	return spot if phase != GOES else a.global_position


## One tick. False: he is on his feet and this is over.
func step(a: RigActor, dt: float) -> bool:
	if a.carrier != null or a.is_swimming or _put.is_finite() and a.global_position.distance_to(_put) > TAKEN:
		a.sitting = &""
		a.held_still = false
		return false
	var asks := a.move_dir.length_squared() > 0.01
	_let_go = _let_go or not asks
	asks = asks and _let_go
	var struck := not is_same(_hit, a.last_hit)
	_hit = a.last_hit
	_t += dt
	if phase == GOES:
		if asks or struck or a.is_down():
			return false
		return _walk(a, dt)
	if phase != UP and (asks or struck or a.is_down() or a.sitting == &"" ):
		rise(a, struck or a.is_down(), a.move_dir if asks else Vector3.ZERO)
	var u := clampf(_t / _long, 0.0, 1.0)
	match phase:
		DOWN:
			_x = u
			k = lerpf(_from_k, 1.0, smoothstep(0.72 if _over else 0.2, 1.0, u))
			_hold(a, _from.lerp(at, _along(OVER_GO, u)) + Vector3(0.0, _along(OVER_LIFT, u), 0.0) if _over else _from.lerp(at, smoothstep(0.0, 0.8, u)),
				_turned(yaw, smoothstep(0.0, 0.15 if _over else 0.75, u)), dt)
			if u >= 1.0:
				phase = SITS
		SITS:
			k = 1.0
			_hold(a, at, yaw, dt)
		UP:
			_x = _from_x * (1.0 - u)
			k = smoothstep(0.72, 1.0, _x) if _over else _from_k * (1.0 - smoothstep(0.0, 0.8, u))
			var w := smoothstep(0.15, 1.0, u)
			if _over:
				_hold(a, spot.lerp(_from, _along(OVER_GO, _x)) + Vector3(0.0, _along(OVER_LIFT, _x), 0.0), _from_yaw, dt)      # (he turns when he stands)
			else:
				_hold(a, _from.lerp(spot, w), _turned(a.face_yaw, w), dt)
			if u >= 1.0:
				k = 0.0
				a.held_still = false
				return false
	return true


## He gets up. `struck`: at once.
func rise(a: RigActor, struck := false, toward := Vector3.ZERO) -> void:
	if phase == UP:
		return
	if phase == GOES:
		_t = WALK_S * 2.0
		return
	_from_x = 1.0
	if phase == DOWN and _over:                # he has a leg over it: back the way he came
		_from_x = _x
		spot = _from
		_from = at
	else:
		var free := _spots(a, toward)
		spot = free[0] if not free.is_empty() else came_from
		_from = a.global_position
	phase = UP
	_t = 0.0
	_from_yaw = a.rotation.y
	_from_k = k
	_over = _behind(spot)
	_long = (UP_STRUCK_S if struck else UP_S + (OVER_S if _over else 0.0)) * maxf(0.35, _from_x if _over else k)
	a.sitting = &""


func _walk(a: RigActor, dt: float) -> bool:
	var way := Vector3(spot.x - a.global_position.x, 0.0, spot.z - a.global_position.z)
	if way.length() > NEAR and _t < WALK_S:
		var v := way.normalized() * minf(WALK_MPS, way.length() / dt)
		a.velocity = Vector3(v.x, a.velocity.y - 9.8 * dt if not a.is_on_floor() else 0.0, v.z)
		a.move_and_slide()
		a.rotation.y = rotate_toward(a.rotation.y, atan2(way.x, way.z), 7.0 * dt)
		return true
	phase = DOWN
	_t = 0.0
	_from = a.global_position
	_from_yaw = a.rotation.y
	_from_k = 0.0
	spot = _from
	_over = _behind(_from)
	_long = DOWN_S + (OVER_S if _over else 0.0)
	a.face_yaw = yaw
	a.sitting = &"sit"
	return true


func _hold(a: RigActor, p: Vector3, turn: float, _dt: float) -> void:
	a.global_position = p
	a.rotation.y = turn
	a.velocity = Vector3.ZERO
	a.knock = Vector3.ZERO
	a.held_still = true
	_put = p


func _turned(to: float, w: float) -> float:
	return wrapf(lerp_angle(_from_yaw, to, w), -PI, PI)


## Beside and before a bench he has nothing to get over.
func _behind(p: Vector3) -> bool:
	return (p - at).dot(Vector3(sin(yaw), 0.0, cos(yaw))) < -0.4


static func _along(rows: Array[Vector2], x: float) -> float:
	for i in range(1, rows.size()):
		if x <= rows[i].x:
			return lerpf(rows[i - 1].y, rows[i].y, smoothstep(rows[i - 1].x, rows[i].x, x))
	return rows[rows.size() - 1].y


## Where he can stand by the seat now, the best first: those on the way he wants to go before the others.
func _spots(a: RigActor, toward: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not a.is_inside_tree():
		return out
	var space := a.get_world_3d().direct_space_state
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var left := Vector3(fwd.z, 0.0, -fwd.x)
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT - 0.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1 | RigActor.ACTOR_LAYER
	q.exclude = [a.get_rid()]
	var rank: Array[float] = []
	for i in SPOTS.size():
		var p := at + left * SPOTS[i].x + fwd * SPOTS[i].y
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 0.9, 0.0), p - Vector3(0.0, FLOOR_M, 0.0), 1)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7 or absf((hit["position"] as Vector3).y - at.y) > FLOOR_M:
			continue
		p.y = (hit["position"] as Vector3).y + 0.01
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.08 + cap.height * 0.5, 0.0))
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var wall := PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 1.1, 0.0), p + Vector3(0.0, 1.1, 0.0), 1)      # not through a wall
		if not space.intersect_ray(wall).is_empty():
			continue
		var r := float(i) - 8.0 * toward.dot((p - at).normalized())
		var n := 0
		while n < rank.size() and rank[n] <= r:
			n += 1
		rank.insert(n, r)
		out.insert(n, p)
	return out


## The pose on the way down and up: the trunk goes forward over the feet, as anybody's does; and the thighs lie on the seat.
func lay(pose: Dictionary, rig: VoxelRig) -> void:
	if k <= 0.0 and not _over:
		return
	var hip := (rig.rest[&"hips"] as Vector3).y + (rig.rest[&"upper_leg_l"] as Vector3).y      # (the thigh hangs on the hips)
	var ho: Vector3 = pose.get(&"hips_offset", Vector3.ZERO)
	pose[&"hips_offset"] = ho.lerp(Vector3(0.0, ((SEAT_VOX + 0.6) * RigActor.S / maxf(rig.scale.y, 0.01) - hip) / maxf(rig.leg_k, 0.01), -2.0 * RigActor.S / maxf(rig.leg_k, 0.01)), k)
	var lean := deg_to_rad(24.0) * sin(PI * k)
	pose[&"torso"] = (pose.get(&"torso", Vector3.ZERO) as Vector3) + Vector3(lean, 0.0, 0.0)
	if _over and phase != SITS:      # one leg over the bench after the other
		if pose.has(&"plant"):                # (or his soles are held on the floor, whatever his legs are told)
			pose[&"plant"] = (pose[&"plant"] as Vector3) * Vector3(1.0 - smoothstep(0.0, 0.06, _x), 1.0, 1.0)
		_leg_over(pose, &"upper_leg_r", &"lower_leg_r", FIRST_LEG)
		_leg_over(pose, &"upper_leg_l", &"lower_leg_l", OTHER_LEG)
	pose[&"head"] = (pose.get(&"head", Vector3.ZERO) as Vector3) - Vector3(lean * 0.6, 0.0, 0.0)


func _leg_over(pose: Dictionary, thigh: StringName, shin: StringName, rows: Array[Vector3]) -> void:
	var t: Vector3 = pose.get(thigh, Vector3.ZERO)
	var s: Vector3 = pose.get(shin, Vector3.ZERO)
	var was := Vector2(t.x, s.x)
	var from := was
	var before := 0.0
	for r: Vector3 in rows + [Vector3(1.0, NAN, 0.0)] as Array[Vector3]:
		var to := was if is_nan(r.y) else Vector2(deg_to_rad(r.y), deg_to_rad(r.z))
		if _x <= r.x:
			var now := from.lerp(to, smoothstep(before, r.x, _x))
			pose[thigh] = Vector3(now.x, t.y, t.z)
			pose[shin] = Vector3(now.y, s.y, s.z)
			return
		from = to
		before = r.x
