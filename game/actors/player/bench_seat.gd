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
const OVER_S := 0.45               # longer, over the bench
const UP_STRUCK_S := 0.4
const TAKEN := 0.8                # m in a tick that were not his: something else has set him down elsewhere
const SEAT_VOX := 7.0             # the seat's height (SCALE.md), as the people's
const OVER_M := 0.22              # how far he lifts himself over the bench when he comes from behind it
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
var _over := 0.0
var _way := 0.0                   # how far over it he is, 0 .. 1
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
			k = lerpf(_from_k, 1.0, smoothstep(0.2 + 0.25 * _over / OVER_M, 1.0, u))
			_way = smoothstep(0.0, 0.85, u)
			_hold(a, _from.lerp(at, _way) + Vector3(0.0, _over * sin(PI * _way), 0.0),
				_turned(yaw, smoothstep(0.0, 0.75, u)), dt)
			if u >= 1.0:
				phase = SITS
		SITS:
			k = 1.0
			_hold(a, at, yaw, dt)
		UP:
			k = _from_k * (1.0 - smoothstep(0.0, 0.8, u))
			var w := smoothstep(0.15, 1.0, u)
			_way = w
			_hold(a, _from.lerp(spot, w) + Vector3(0.0, _over * sin(PI * w), 0.0), _turned(a.face_yaw, w), dt)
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
	var free := _spots(a, toward)
	spot = free[0] if not free.is_empty() else came_from
	phase = UP
	_t = 0.0
	_from = a.global_position
	_from_yaw = a.rotation.y
	_from_k = k
	_over = _lift(spot)
	_long = (UP_STRUCK_S if struck else UP_S + OVER_S * _over / OVER_M) * maxf(0.35, k)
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
	_over = _lift(_from)
	_long = DOWN_S + OVER_S * _over / OVER_M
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
func _lift(p: Vector3) -> float:
	return OVER_M * smoothstep(0.1, 0.5, -(p - at).dot(Vector3(sin(yaw), 0.0, cos(yaw))))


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
	if k <= 0.0 and _over <= 0.0:
		return
	var hip := (rig.rest[&"hips"] as Vector3).y + (rig.rest[&"upper_leg_l"] as Vector3).y      # (the thigh hangs on the hips)
	var ho: Vector3 = pose.get(&"hips_offset", Vector3.ZERO)
	pose[&"hips_offset"] = ho.lerp(Vector3(0.0, ((SEAT_VOX + 0.6) * RigActor.S / maxf(rig.scale.y, 0.01) - hip) / maxf(rig.leg_k, 0.01), -2.0 * RigActor.S / maxf(rig.leg_k, 0.01)), k)
	var lean := deg_to_rad(24.0) * sin(PI * k)
	pose[&"torso"] = (pose.get(&"torso", Vector3.ZERO) as Vector3) + Vector3(lean, 0.0, 0.0)
	if _over > 0.0 and phase != SITS:      # one leg over the bench after the other
		_leg_over(pose, &"_r", sin(PI * clampf(_way / 0.62, 0.0, 1.0)) * _over / OVER_M)
		_leg_over(pose, &"_l", sin(PI * clampf((_way - 0.34) / 0.62, 0.0, 1.0)) * _over / OVER_M)
	pose[&"head"] = (pose.get(&"head", Vector3.ZERO) as Vector3) - Vector3(lean * 0.6, 0.0, 0.0)


func _leg_over(pose: Dictionary, side: StringName, w: float) -> void:
	for row: Array in [["upper_leg", -98.0], ["lower_leg", 104.0]]:
		var b := StringName(String(row[0]) + String(side))
		var v: Vector3 = pose.get(b, Vector3.ZERO)
		pose[b] = Vector3(lerpf(v.x, deg_to_rad(float(row[1])), w), v.y, v.z)
