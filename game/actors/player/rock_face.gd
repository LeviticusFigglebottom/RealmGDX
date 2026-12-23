class_name RockFace
extends ClimbLine
## A rough wall under a climber's hands (lane prod-motion; V75): a ClimbLine that is made where he takes hold and goes with
## him. Its +Z is the wall's own outward direction beside him, its foot stays level with where he began. Each hand and sole has a hold of its
## own on the wall as it is drawn into the collision; one at a time lets go, reaches on the way he goes, and takes the next.
## What may be climbed is the host's to say (RigActor.rough_wall); a house's plank wall is not, a crag is.

static var in_valley := false     # the switch: off until test_rock_climb is green and the crag is seen on film

const SWING_S := 0.2              # s a limb is off the wall
const STEP_M := 0.13              # so far behind its place a limb is moved
const LEAD_S := 0.34              # and set down so far ahead, in seconds of his way
const PLACES: Array[Vector2] = [Vector2(0.23, 1.44), Vector2(-0.23, 1.44), Vector2(0.16, 0.16), Vector2(-0.16, 0.16)]      # right hand, left, right sole, left
const SIDE := 0.36                # m/s sideways
const TURN := 2.2                 # rad/s his front follows the wall

var rough := Callable()           # (point, normal, collider) -> bool
var holds: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var goes_side := 0.0
var lean := 0.0                   # degrees it leans away from him
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _to := Vector3.ZERO           # where the limb that is off is going
const TO_MPS := 1.5
var _swing := -1                 # the limb that is off, or -1
var _u := 0.0
var _last := 3


static func on_wall(parent: Node, a: RigActor, hit: Vector3, normal: Vector3) -> RockFace:
	var f := RockFace.new()
	f.kind = &"rock"
	f.stuff = &""                          # (hands on stone: nothing rings)
	f.high = 200.0
	f.rung = 0.3
	f.rough = a.rough_wall
	var z := Vector3(normal.x, 0.0, normal.z).normalized()
	f.transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(hit.x, a.global_position.y, hit.z))
	parent.add_child(f)
	f.remove_from_group(GROUP)       # (nobody else climbs his hand holds)
	for i in 4:
		f.holds[i] = f._place(0.0, i, Vector2.ZERO)
	return f


## The wall at `across`, `up` in its frame: {position, normal, collider} or {}.
func wall(across: float, up: float) -> Dictionary:
	var g := global_transform
	var q := PhysicsRayQueryParameters3D.create(g * Vector3(across, up, 0.75), g * Vector3(across, up, -0.75), 1)
	return get_world_3d().direct_space_state.intersect_ray(q)


func _place(s: float, i: int, ahead: Vector2) -> Vector3:
	var w := PLACES[i] + ahead
	var hit := wall(w.x, s + w.y)
	return hit.position if not hit.is_empty() else global_transform * Vector3(w.x, s + w.y, 0.0)


## One tick with him at `s` going `v` (sideways, up): follows the wall, moves a limb. False when what is under him is no longer rough wall.
func follow(s: float, v: Vector2, dt: float) -> bool:
	goes_side = lerpf(goes_side, v.x, 1.0 - exp(-10.0 * dt))
	if absf(goes_side) > 0.02:
		var dx := goes_side * dt
		var next := wall(dx + signf(dx) * 0.3, s + 1.0)
		if next.is_empty() or not _good(next):
			goes_side = 0.0                      # its edge, or a smooth part: no further that way
		else:
			global_position += global_basis.x * dx
	# As near as the part of it that stands out most, turned the way it looks.
	var out := -INF
	var n := Vector3.ZERO
	var deep := Vector2.ZERO             # the wall at his feet and before his face
	for up: float in [0.35, 0.9, 1.4]:
		var hit := wall(0.0, s + up)
		if hit.is_empty():
			continue
		var z := (global_transform.affine_inverse() * (hit.position as Vector3)).z
		out = maxf(out, z)
		if up < 0.5:
			deep.x = z
		deep.y = z
		if _good(hit):
			n += hit.normal
	lean = lerpf(lean, clampf(rad_to_deg(atan2(deep.x - deep.y, 1.05)), 0.0, 28.0), 1.0 - exp(-6.0 * dt))
	n.y = 0.0
	if out == -INF or n.length() < 0.1:
		return false
	global_position += global_basis.z * out * (1.0 - exp(-10.0 * dt))
	var turn := clampf(global_basis.z.signed_angle_to(n.normalized(), Vector3.UP), -TURN * dt, TURN * dt)
	if absf(turn) > 0.0005:
		global_basis = global_basis.rotated(Vector3.UP, turn)
	_limbs(s, Vector2(goes_side, v.y), dt)
	return true


func _good(hit: Dictionary) -> bool:
	return (hit.normal as Vector3).y < 0.6 and (not rough.is_valid() or bool(rough.call(hit.position, hit.normal, hit.collider)))


func _limbs(s: float, v: Vector2, dt: float) -> void:
	if _swing >= 0:
		_u = minf(_u + dt / SWING_S, 1.0)
		# Where there is no wall to take (over its top edge) the hand keeps to the last place there was one; and what it goes
		# for moves no faster than a hand can follow, over a rib as well.
		var w := PLACES[_swing] + v * LEAD_S
		var hit := wall(w.x, s + w.y)
		if not hit.is_empty():
			_to = (hit.position as Vector3) if _u <= dt / SWING_S + 0.001 else _to.move_toward(hit.position, TO_MPS * dt)
		var to := _to
		var k := smoothstep(0.0, 1.0, _u)
		holds[_swing] = _from[_swing].lerp(to, k)
		if _u >= 1.0:
			_last = _swing
			_swing = -1
		return
	var inv := global_transform.affine_inverse()
	var most := STEP_M if v.length() > 0.05 else 0.05
	for i in 4:
		var l := inv * holds[i]
		var off := Vector2(l.x, l.y - s).distance_to(PLACES[i])
		if i != _last and off > most:
			most = off
			_swing = i
	if _swing >= 0:
		_from[_swing] = holds[_swing]
		_to = holds[_swing]
		_u = 0.0


## How far a limb is off the wall on its way, 0..1.
func off(i: int) -> float:
	return sin(PI * _u) if i == _swing else 0.0
