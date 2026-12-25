class_name HeroWay
extends RefCounted
## A person who walks at a post, a trunk or somebody standing there passes them; they do not walk on the spot against them.
## While the player asks for a way (lane prod-motion), this bends the step a little toward the free side, before the body
## touches, and gives it back once it is by. Never the view, never in a fight, and a wall met squarely stays a wall.
##
## One per player's body. It costs a few shape casts four times a second while he walks at something, one while the way is clear.

const LOOK_M := 1.15               # so far ahead a walker makes up their mind (and at a run, LOOK_S of their way)
const LOOK_S := 0.42
const MOST := 0.72                 # radians, the furthest a step is bent (41 degrees)
const TRY: Array[float] = [0.2, 0.36, 0.54, 0.72]
const TURN_RPS := 5.0
const EVERY_S := 0.06
const DROP_M := 0.7                # nobody is led over an edge deeper than this

static var on := true              # tests: false = as it was

var bend := 0.0                    # radians now, + to his left
var _want := 0.0
var _side := 0.0
var _wait := 0.0
var _shape := CapsuleShape3D.new()
var _cast := PhysicsShapeQueryParameters3D.new()


func _init() -> void:
	_shape.radius = RigActor.RADIUS + 0.03
	_shape.height = 1.2
	_cast.shape = _shape


## The way `a` goes this tick for the wished `dir` (level, unit) at `speed` m/s.
func step(a: RigActor, dir: Vector3, speed: float, dt: float) -> Vector3:
	if not on or dt <= 0.0:
		return dir
	if dir.length_squared() < 0.01 or not a.is_on_floor():
		_want = 0.0
		_side = 0.0
	else:
		_wait -= dt
		if _wait <= 0.0:
			_wait = EVERY_S
			_want = _look(a, dir, maxf(LOOK_M, speed * LOOK_S))
	bend = move_toward(bend, _want, TURN_RPS * dt)
	return dir if absf(bend) < 0.005 else dir.rotated(Vector3.UP, bend)


func _look(a: RigActor, dir: Vector3, far: float) -> float:
	var space := a.get_world_3d().direct_space_state
	_cast.collision_mask = a.collision_mask
	_cast.exclude = [a.get_rid()]
	# (over a step's height: what he walks up is not in his way)
	_cast.transform = Transform3D(Basis.IDENTITY, a.global_position + Vector3.UP * (float(RigActor.MAX_STEP) * RigActor.S + 0.06 + _shape.height * 0.5))
	if _free(space, dir * far):
		_side = 0.0
		return 0.0
	for k in TRY:
		var l := _open(space, a, dir.rotated(Vector3.UP, k) * far)
		var r := _open(space, a, dir.rotated(Vector3.UP, -k) * far)
		if not l and not r:
			continue
		# the side he took he keeps; else the nearer one; dead ahead, the right, as people pass each other
		if _side == 0.0 or (_side > 0.0 and not l) or (_side < 0.0 and not r):
			_side = 1.0 if l and not r else -1.0
		return k * _side
	_side = 0.0
	return 0.0


func _free(space: PhysicsDirectSpaceState3D, way: Vector3) -> bool:
	_cast.motion = way
	return space.cast_motion(_cast)[0] >= 1.0


func _open(space: PhysicsDirectSpaceState3D, a: RigActor, way: Vector3) -> bool:
	if not _free(space, way):
		return false
	var at := a.global_position + way
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at - Vector3.UP * DROP_M, 1)).is_empty()
