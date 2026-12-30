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
## Over the bench from behind it, 0 (stands behind it) .. 1 (sits): a short step up to it, the right leg goes over, he stands
## astride, the left follows, and he lets himself down. Getting up is the same backwards. His feet have places and the legs
## follow: a foot that stands stands on the floor, and his hips are no higher than the leg he stands on reaches.
## Rows [when, before the seat (m), over the floor (m)] of his ankles. NAN: where he stood before; above ANKLE as his own is.
const RIGHT: Array[Vector3] = [Vector3(0, NAN, 0), Vector3(0.08, NAN, 0), Vector3(0.16, NAN, 0.06), Vector3(0.27, -0.34, 0.45), Vector3(0.36, -0.02, 0.465),
	Vector3(0.39, 0.08, 0.45), Vector3(0.47, 0.24, 0), Vector3(0.84, 0.24, 0), Vector3(1, 0.25, 0)]
const LEFT: Array[Vector3] = [Vector3(0, NAN, 0), Vector3(0.03, NAN, 0), Vector3(0.09, INF, 0.05), Vector3(0.15, -0.42, 0), Vector3(0.28, -0.42, 0),
	Vector3(0.36, -0.42, 0.05), Vector3(0.46, -0.42, 0.06), Vector3(0.57, -0.34, 0.46), Vector3(0.67, -0.02, 0.47), Vector3(0.7, 0.08, 0.45),
	Vector3(0.8, 0.25, 0.02), Vector3(0.88, 0.25, 0), Vector3(1, 0.25, 0)]
const OVER_GO: Array[Vector2] = [Vector2(0, NAN), Vector2(0.07, NAN), Vector2(0.15, INF), Vector2(0.25, -0.37), Vector2(0.36, -0.2), Vector2(0.47, -0.03),
	Vector2(0.55, 0.08), Vector2(0.68, 0.12), Vector2(0.8, 0.06), Vector2(1, 0)]
const LEG_LONG := 0.985           # of its length: as straight as a leg he stands on gets
const TOE := 0.13                 # m from the ankle to the ball of his foot
const UP_STRUCK_S := 0.4
const UP_STRUCK_OVER_S := 0.75    # (his legs have a bench to clear)
const TAKEN := 0.8                # m in a tick that were not his: something else has set him down elsewhere
const SEAT_VOX := 7.0             # the seat's height (SCALE.md), as the people's
const FLOOR_M := 0.35             # the floor he stands up on is within this of the seat's
## Where he can stand by a seat: m to his left and before him, the best first.
const SPOTS: Array[Vector2] = [Vector2(0, 0.62), Vector2(0.5, 0.62), Vector2(-0.5, 0.62), Vector2(0.72, 0), Vector2(-0.72, 0),
	Vector2(0, -0.66), Vector2(0.55, -0.66), Vector2(-0.55, -0.66), Vector2(1.15, 0), Vector2(-1.15, 0), Vector2(0, 1.1), Vector2(0, -1.1),
	Vector2(1.15, -0.9), Vector2(-1.15, -0.9)]

static var bends := true          # (a test sets it to false: his legs know nothing of the floor)
static var floats := false        # a planted fault (test_take_seat): his legs do not reach the floor

var at := Vector3.ZERO            # his place on the seat: SEAT_VOX under its top. The floor, by a bench as high as the people's
var floor_y := 0.0                # the floor his feet are on there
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
var _own := Vector2.ZERO          # how far before his middle his right and his left ankle were as he stood there
var _hit: Dictionary = {}
const HIPS_SAT := Vector3(0.0, 8.5, -2.0)
const HANDS_UP_S := 0.55
const HANDS_S := 0.9              # s from his side to where they rest
var _edge := Vector2(INF, INF)   # the table before him (SeatedArms)
var _edge_known := false
var _sat_s := 0.0
var _rests := 0.0
var _dt := 0.0
var _let_go := false              # the key he came with is up: from now on a step is a step


func _init(a: RigActor, at_: Vector3, yaw_: float, floor_ := NAN) -> void:
	at = at_
	floor_y = floor_ if is_finite(floor_) else at_.y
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
	var behind := _behind(came_from)
	if best <= 0.0 and not behind:
		return
	best = INF
	for p: Vector3 in free:
		# (over the bench he goes straight and from close by, so from behind the middle is worth a step aside)
		var far := p.distance_to(came_from)
		if behind:
			far += 2.0 * absf((p - at).dot(Vector3(cos(yaw), 0.0, -sin(yaw)))) + 3.0 * maxf(0.0, p.distance_to(at) - 0.7)
		if far < best:
			best = far
			spot = p


## Somebody on his feet where a thing or another body leaves him no room: he steps to where there is some, as he is, and nothing holds
## or shoves him on the way. Null: he has room, or there is none near.
static func aside(a: RigActor) -> BenchSeat:
	var b := BenchSeat.new(a, a.global_position, a.rotation.y)
	var free := b._spots(a, Vector3.ZERO)
	if free.is_empty():
		return null
	b.phase = UP
	b.k = 0.0
	b._put = a.global_position
	b._from = a.global_position
	b._from_yaw = a.rotation.y
	b.spot = free[0]
	b._long = maxf(UP_STRUCK_S, _no_faster(a.global_position, b.spot))
	return b


## So long the way takes that he nowhere goes faster than a man thrown aside (step: smoothstep over 0.85 of the time).
const HURRY_MPS := 5.0
static func _no_faster(from: Vector3, to: Vector3) -> float:
	return from.distance_to(to) * 1.5 / (0.85 * HURRY_MPS)


## Whether a body has no room where `a` stands (`near`: or is so near to something, m).
static func jammed(a: RigActor, near := -0.03) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS + near
	cap.height = RigActor.HEIGHT - 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY, a.global_position + Vector3(0.0, 0.2 + cap.height * 0.5, 0.0))
	return a.is_inside_tree() and not a.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Somebody who sits there already (he was set down on it, not led to it).
static func seated(a: RigActor, at_: Vector3, yaw_: float) -> BenchSeat:
	var b := BenchSeat.new(a, at_, yaw_)
	b.phase = SITS
	b.k = 1.0
	b._put = a.global_position
	return b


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
	_dt = dt
	if phase == GOES:
		if asks or struck or a.is_down():
			return false
		return _walk(a, dt)
	if phase != UP and (asks or struck or a.is_down() or a.yielded or a.sitting == &"" ):
		rise(a, struck or a.is_down(), a.move_dir if asks else Vector3.ZERO)
	var u := clampf(_t / _long, 0.0, 1.0)
	match phase:
		DOWN:
			_x = u
			k = lerpf(_from_k, 1.0, smoothstep(0.74 if _over else 0.2, 1.0, u))
			_hold(a, _way_over(_from) if _over else _from.lerp(at, smoothstep(0.0, 0.8, u)),
				_turned(yaw, smoothstep(0.0, 0.15 if _over else 0.75, u)), dt)
			if u >= 1.0:
				phase = SITS
				a.noise.emit(&"bench_takes", a.global_position + Vector3.UP * 0.45)
		SITS:
			k = 1.0
			_hold(a, at, yaw, dt)
		UP:
			_x = _from_x * (1.0 - u)
			k = smoothstep(0.74, 1.0, _x) if _over else _from_k * (1.0 - smoothstep(0.0, 0.8, u))
			var w := smoothstep(0.15, 1.0, u)
			if _over:
				_hold(a, _way_over(spot), _from_yaw, dt)      # (he turns when he stands)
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
	if phase == SITS:                          # (whoever is still on his way down has not weighed on it yet)
		a.noise.emit(&"bench_lets_go", a.global_position + Vector3.UP * 0.45)
	phase = UP
	_t = 0.0
	_from_yaw = a.rotation.y
	_from_k = k
	_over = _behind(spot)
	_long = ((UP_STRUCK_OVER_S if _over else UP_STRUCK_S) if struck else UP_S + (_over_s(spot) if _over else 0.0)) * maxf(0.35, _from_x if _over else k)
	if not _over:
		_long = maxf(_long, _no_faster(_from, spot))
	a.sitting = &""


## The way over takes longer from further off.
func _over_s(stood: Vector3) -> float:
	return OVER_S + minf(0.45, 1.6 * maxf(0.0, Vector2(stood.x - at.x, stood.z - at.z).length() - 0.75))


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
	_long = DOWN_S + (_over_s(_from) if _over else 0.0)
	a.face_yaw = yaw
	a.sitting = &"sit"
	if a.rig != null:
		var ahead := a.global_basis.z
		_own = Vector2((((a.rig.bones[&"foot_r"] as Node3D).global_position) - a.global_position).dot(ahead), ((a.rig.bones[&"foot_l"] as Node3D).global_position - a.global_position).dot(ahead))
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


## His place on the way over, from where he `stood` behind the bench.
func _way_over(stood: Vector3) -> Vector3:
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var from := (stood - at).dot(fwd)
	var side := (stood - at) - fwd * from
	var z := 0.0
	for i in range(1, OVER_GO.size()):
		if _x <= OVER_GO[i].x:
			var a := _place(OVER_GO[i - 1].y, from, from, -0.5)
			z = lerpf(a, _place(OVER_GO[i].y, from, from, -0.5), smoothstep(OVER_GO[i - 1].x, OVER_GO[i].x, _x))
			break
	return at + fwd * z + Vector3(side.x, 0.0, side.z) * (1.0 - smoothstep(0.03, 0.47, _x)) + Vector3(0.0, side.y * (1.0 - smoothstep(0.16, 0.47, _x)), 0.0)


## NAN: where he stood; INF: half way from there to `next`.
static func _place(v: float, stood: float, from: float, next: float) -> float:
	return stood if is_nan(v) else ((from + next) * 0.5 if is_inf(v) else v)


## An ankle at `_x`: (m before the seat, m over its own height as he stood at `at`, m over what is under it).
func _ankle(rows: Array[Vector3], stood: float, floor_up: float) -> Vector3:
	for i in range(1, rows.size()):
		if _x <= rows[i].x:
			var w := smoothstep(rows[i - 1].x, rows[i].x, _x)
			var a := Vector3(_place(rows[i - 1].y, stood, stood, -0.42), rows[i - 1].z + _under(rows[i - 1], floor_up), rows[i - 1].z)
			var b := Vector3(_place(rows[i].y, stood, stood, -0.42), rows[i].z + _under(rows[i], floor_up), rows[i].z)
			return a.lerp(b, w)
	var last := rows[rows.size() - 1]
	return Vector3(last.y, last.z + _under(last, floor_up), last.z)


## What a row's height is counted from, over `at`: the floor behind the bench, the bench's top (its place under the seat), the floor before it.
func _under(row: Vector3, floor_up: float) -> float:
	if row.y < -0.38 or not is_finite(row.y):
		return floor_up
	return 0.0 if row.z > 0.3 else floor_y - at.y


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
	if not _edge_known and phase != GOES and rig.is_inside_tree():
		_edge_known = true
		_edge = SeatedArms.edge_before(rig.get_world_3d().direct_space_state, at, yaw, [])
	_sat_s += _dt
	if phase != SITS:                      # (it hangs by its own weight while he bends, and does not stand off like a board)
		pose[&"cloak_heavy"] = Vector3(sin(PI * clampf(_t / _long, 0.0, 1.0)), 0.0, 0.0)
	pose[&"hips_offset"] = ho.lerp(Vector3(0.0, ((SEAT_VOX + 0.6) * RigActor.S / maxf(rig.scale.y, 0.01) - hip) / maxf(rig.leg_k, 0.01), -2.0 * RigActor.S / maxf(rig.leg_k, 0.01)), k)
	var lean := deg_to_rad(24.0) * sin(PI * k)
	pose[&"torso"] = (pose.get(&"torso", Vector3.ZERO) as Vector3) + Vector3(lean, 0.0, 0.0)
	_to_floor(pose, rig)
	if _over and phase != SITS:
		_legs_over(pose, rig)
	pose[&"head"] = (pose.get(&"head", Vector3.ZERO) as Vector3) - Vector3(lean * 0.6, 0.0, 0.0)
	if phase == UP or k > 0.15:            # (who is only helped off a bench had his hands elsewhere)
		_rests = move_toward(_rests, 0.0 if phase == UP else 1.0, _dt / (HANDS_UP_S if phase == UP else HANDS_S))
	SeatedArms.lay(pose, _edge, _rests, _sat_s,
		["r", "l"].filter(func(s: String) -> bool: return _loose(rig, s)), ["r", "l"].filter(func(s: String) -> bool: return _girt(rig, s)), _risen(rig) if phase == UP else Vector3.INF)


## Nothing in that hand: what is put away hangs at him, though it is still what he holds.
static func _loose(rig: VoxelRig, side: String) -> bool:
	var it := rig.held(StringName("weapon_" + side))
	return it == null or it.has_meta(&"in_hand") or it.get_parent() != null and it.get_parent().name in [&"shield_back", &"buckler_belt"]


## How far his hips are from where they were as he sat, in body voxels and his own axes.
func _risen(rig: VoxelRig) -> Vector3:
	var hips := (rig.bones[&"hips"] as Node3D).global_position - at
	return Basis(Vector3.UP, yaw).inverse() * hips / (RigActor.S * maxf(rig.scale.y, 0.01)) - HIPS_SAT


static func _girt(rig: VoxelRig, side: String) -> bool:
	return (["stow_hip", "arms_hip"] if side == "l" else ["arms_hip_r"]).any(func(s: String) -> bool:
		var at := rig.sockets.get(StringName(s)) as Node3D
		return at != null and at.get_child_count() > 0)


## However high the seat: as he sits his legs are bent so far that his soles lie flat on the floor (the pose by itself holds them 4 cm over it).
func _to_floor(pose: Dictionary, rig: VoxelRig) -> void:
	if not bends:
		return
	var u := maxf(rig.scale.y, 0.01)
	var hips: Vector3 = rig.rest[&"hips"]
	var ho: Vector3 = pose.get(&"hips_offset", Vector3.ZERO)
	if not pose.has(&"hips_abs"):
		ho = VoxelRig.real_hips(ho, rig.leg_k, hips.y)
	var thigh := -(rig.rest[&"lower_leg_r"] as Vector3).y * u
	var shin := -(rig.rest[&"foot_r"] as Vector3).y * u
	var drop := ho.y * u + (_put.y if _put.is_finite() else at.y) - floor_y + thigh + shin      # from the hip joint to an ankle that stands on the floor
	for sfx: String in ["_r", "_l"]:
		var up: Vector3 = pose.get(StringName("upper_leg" + sfx), Vector3.ZERO)
		var lo: Vector3 = pose.get(StringName("lower_leg" + sfx), Vector3.ZERO)
		var ft: Vector3 = pose.get(StringName("foot" + sfx), Vector3.ZERO)
		var ahead := -up.x
		var to := Vector2(thigh * sin(ahead) + shin * sin(ahead - lo.x), lerpf(thigh * cos(ahead) + shin * cos(ahead - lo.x), drop, k))
		var bent := _bent(to, thigh, shin)
		pose[StringName("upper_leg" + sfx)] = Vector3(-bent.x, up.y, up.z)
		pose[StringName("lower_leg" + sfx)] = Vector3(bent.y, lo.y, lo.z)
		pose[StringName("foot" + sfx)] = Vector3(lerpf(ft.x + up.x + lo.x, 0.0, k) + bent.x - bent.y, ft.y, ft.z)


## One leg over the bench after the other: hips and legs from where his feet are (RIGHT, LEFT). In metres, in the plane he looks along.
func _legs_over(pose: Dictionary, rig: VoxelRig) -> void:
	var u := maxf(rig.scale.y, 0.01)
	var hips: Vector3 = rig.rest[&"hips"]
	var joint: Vector3 = rig.rest[&"upper_leg_r"]
	var thigh := -(rig.rest[&"lower_leg_r"] as Vector3).y * u
	var shin := -(rig.rest[&"foot_r"] as Vector3).y * u
	var high := (hips.y + joint.y) * u
	var sole := high - thigh - shin                           # the ankle over the floor as he stands
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var stood := spot - at
	var from := stood.dot(fwd)
	var up := (_put.y if _put.is_finite() else at.y) - at.y    # his own place over the seat's floor
	var r := _ankle(RIGHT, from + _own.x, stood.y)
	var l := _ankle(LEFT, from + _own.y, stood.y)
	var ho: Vector3 = pose.get(&"hips_offset", Vector3.ZERO)
	if not pose.has(&"hips_abs"):
		ho = VoxelRig.real_hips(ho, rig.leg_k, hips.y)
	var z := (_put - at).dot(fwd) if _put.is_finite() else from
	z += (ho.z + hips.z + joint.z) * u
	var takes := smoothstep(0.0, 0.05, _x) * (1.0 - smoothstep(0.88, 1.0, _x))      # his own stand before, the seat's pose after
	# No higher than the leg he stands on reaches; as the one hands over to the other, between the two.
	var by_r := sole + r.y + _reach(thigh + shin, r.x - z)
	var by_l := sole + l.y + _reach(thigh + shin, l.x - z)
	var on := smoothstep(0.45, 0.5, _x)
	var own := high + ho.y * u + up
	on = maxf(on, 1.0 - smoothstep(0.1, 0.16, _x))
	var toes := 0.05 * smoothstep(0.18, 0.36, _x) * (1.0 - smoothstep(0.4, 0.5, _x))      # the heel comes up, the leg is straight
	var y := minf(own + toes, lerpf(by_l, by_r, on))
	if floats:
		y = own + 0.12
		r.y += 0.2
		l.y += 0.2
	y = lerpf(own, y, takes)
	pose[&"hips_offset"] = Vector3(ho.x, (y - up - high) / u, ho.z)
	pose[&"hips_abs"] = Vector3.ONE
	if pose.has(&"plant"):                # (or his soles are held on the floor, wherever his legs go)
		pose[&"plant"] = (pose[&"plant"] as Vector3) * Vector3(1.0 - takes, 1.0, 1.0)
	_leg(pose, [&"upper_leg_r", &"lower_leg_r", &"foot_r"], Vector2(r.x - z, y - sole - r.y), thigh, shin, r.z, takes)
	_leg(pose, [&"upper_leg_l", &"lower_leg_l", &"foot_l"], Vector2(l.x - z, y - sole - l.y), thigh, shin, l.z, takes)


static func _reach(leg: float, off: float) -> float:
	return sqrt(maxf(0.0, pow(leg * LEG_LONG, 2.0) - off * off))


## (how far the thigh is before the plumb line, how far the knee is bent) for an ankle at `to` from the hip joint (m forward, m down).
static func _bent(to: Vector2, thigh: float, shin: float) -> Vector2:
	var far := clampf(to.length(), absf(thigh - shin) + 0.02, (thigh + shin) * 0.999)
	return Vector2(atan2(to.x, to.y) + acos(clampf((thigh * thigh + far * far - shin * shin) / (2.0 * thigh * far), -1.0, 1.0)),
		PI - acos(clampf((thigh * thigh + shin * shin - far * far) / (2.0 * thigh * shin), -1.0, 1.0)))


## `to`: the ankle from the hip joint (m forward, m down). The foot lies flat on the floor and hangs from the ankle over it.
static func _leg(pose: Dictionary, bones: Array[StringName], to: Vector2, thigh: float, shin: float, over: float, w: float) -> void:
	var bent := _bent(to, thigh, shin)
	var ahead := bent.x
	var knee := bent.y
	var toe := asin(clampf(over / TOE, 0.0, 0.5))
	var want: Array[float] = [-ahead, knee, ahead - knee + toe]
	for i in 3:
		var p: Vector3 = pose.get(bones[i], Vector3.ZERO)
		pose[bones[i]] = Vector3(lerpf(p.x, want[i], w), p.y * (1.0 - w), p.z * (1.0 - w))
