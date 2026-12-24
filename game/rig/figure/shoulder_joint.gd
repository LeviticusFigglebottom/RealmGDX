class_name ShoulderJoint
extends RefCounted
## What closes a shoulder: two bones between the trunk and the upper arm, in the upper arm's own space. The first stands where
## the arm is at rest and never leaves the trunk; the second goes half the way with the arm. The skin of the arm's root is hung
## on all three (FigureModel._rooted), so it is drawn out from the trunk like a sleeve, whatever the arm does.

const ARMS: Array[int] = [3, 6]        # RigParts.BONES: upper_arm_r, upper_arm_l
const TRUNK := 1
const FROM := -0.02                    # m down the arm from its joint: all the trunk's above this ...
const TO := 0.15                       # ... and all the arm's from here

const FULLER := 0.45

static var _first := PackedInt32Array([FigureOps.bone_index(&"root_r"), FigureOps.bone_index(&"root_l")])


static func first(side: int) -> int:
	return _first[side]


## Half the way from `rest` to `now` (the arm in the trunk's space): half of the lift, by the way round the outside when the arm
## goes straight up, and half of the roll, the less the nearer that is to a full half turn, where it has no side.
static func half(rest: Transform3D, now: Transform3D, side: int) -> Transform3D:
	var turn := (now.basis * rest.basis.inverse()).orthonormalized()
	var was := -rest.basis.y.normalized()
	var dir := turn * was
	var out := Vector3(-1.0 if side == 0 else 1.0, 0.0, 0.0)
	var mid := (was + dir + out * 0.35 * smoothstep(0.2, -1.0, was.dot(dir))).normalized()
	var lift := Quaternion(was, mid)
	# the roll: what is left of the turn when the arm is brought back down the way it was lifted
	var back := Quaternion(mid, dir) * lift
	var rest_of := (back.inverse() * turn.get_rotation_quaternion()).normalized()
	var roll := wrapf(2.0 * atan2(Vector3(rest_of.x, rest_of.y, rest_of.z).dot(was), rest_of.w), -PI, PI)
	roll *= 0.5 * (1.0 - smoothstep(deg_to_rad(130.0), PI, absf(roll)))
	# Between bones far apart a skin draws in like a wrung sleeve: the middle one is as much thicker, about the arm's own middle.
	var fat := 1.0 + FULLER * (1.0 - was.dot(dir))
	var heart := Vector3(0.95 * VoxelRig.S * (1.0 if side == 0 else -1.0), 0.0, 0.0)
	var thick := Transform3D(Basis.from_scale(Vector3(fat, 1.0, fat)), Vector3(heart.x * (1.0 - fat), 0.0, 0.0))
	return Transform3D(Basis(lift) * Basis(was, roll) * rest.basis, rest.origin.lerp(now.origin, 0.5)) * thick
