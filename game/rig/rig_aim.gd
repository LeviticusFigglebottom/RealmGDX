class_name RigAim
extends RefCounted
## A shot is drawn along its own way. After the pose is set (VoxelRig._gear_ik) the trunk is turned and bent, and the arms take
## what is left, until the arrow on the string, the crossbow's tiller, or the hands that push a spell or throw point where the
## shot goes. The body turns with the aim; where the feet cannot follow at once the waist twists, as far as a waist does.
##
## `aim` (the pose's &"aim", from RigAnimator): x = the way, radians to the left of the rig's front; y = up; z = how much of it, 0..1.

const WAIST := deg_to_rad(96.0)        # how far the trunk may stand round from the hips
const ARMS := deg_to_rad(72.0)         # ... and the arms from the trunk
const BEND := 0.6                      # what the waist takes of a shot up or down; the shoulders have the rest
const BEND_MAX := deg_to_rad(34.0)
const NECK := deg_to_rad(82.0)

static var off := false                # a planted fault: the body as it was before (test_shot_as_drawn)


static func turn(rig: VoxelRig, aim: Vector3, weapon: Node3D) -> void:
	var w := clampf(aim.z, 0.0, 1.0)
	if w <= 0.001 or off or not rig.is_inside_tree():
		return
	var g := rig.global_basis.orthonormalized()
	var torso: Node3D = rig.bones[&"torso"]
	var head: Node3D = rig.bones[&"head"]
	var head_was := head.global_basis
	var drawn := _angles(g, line(rig, weapon, aim))
	var dyaw := angle_difference(drawn.x, aim.x) * w
	var dup := (aim.y - drawn.y) * w
	var to := Vector2(drawn.x + dyaw, drawn.y + dup)
	# the waist first
	var hips_yaw := _front(rig, &"hips", g).x
	var trunk := angle_difference(hips_yaw, _front(rig, &"torso", g).x)
	var ty := clampf(trunk + dyaw, -maxf(WAIST, absf(trunk)), maxf(WAIST, absf(trunk))) - trunk
	var tup := clampf(dup * BEND, -BEND_MAX, BEND_MAX)
	_turn(torso, g, ty, tup, to.x)
	# the arms make up the rest, exactly: the bow and what lies on it are carried by them
	var now := _angles(g, line(rig, weapon, aim, Vector2(ty, tup)))
	var ay := clampf(angle_difference(now.x, to.x), -ARMS, ARMS)
	for side: StringName in [&"upper_arm_l", &"upper_arm_r"]:
		_turn(rig.bones[side], g, ay, to.y - now.y, to.x)
	# the eyes go to the mark, whatever the trunk does under them
	head.global_basis = head_was
	var f := _front(rig, &"head", g)
	var t2 := _front(rig, &"torso", g).x
	var eyes := t2 + clampf(angle_difference(t2, f.x + angle_difference(f.x, aim.x) * w), -NECK, NECK)
	_turn(head, g, angle_difference(f.x, eyes), (aim.y * 0.9 - f.y) * w, eyes)


## Where the shot points as the body stands now, in the world: the arrow on the string, the tiller; with neither, the rig's own
## front, which is where the hands of a cast or a throw were drawn to go (`turned`: how far the trunk has been turned since).
static func line(rig: VoxelRig, weapon: Node3D, aim: Vector3, turned := Vector2.ZERO) -> Vector3:
	if weapon != null and is_instance_valid(weapon) and weapon.is_inside_tree():
		if weapon.has_method(&"set_draw_amount"):
			var nock := weapon.get(&"nock") as Node3D
			if nock != null:
				return weapon.global_transform * Vector3(VoxelGear.BowRig.ARROW_SIDE, nock.position.y, 0.0) - nock.global_position
		if GearHolds.model(weapon) == "crossbow":
			return weapon.global_basis.y
	var g := rig.global_basis.orthonormalized()
	return g * way(turned.x, turned.y)


## The unit vector `yaw` to the left of the front (+Z) and `up`.
static func way(yaw: float, up: float) -> Vector3:
	return Vector3(sin(yaw) * cos(up), sin(up), cos(yaw) * cos(up))


static func _angles(g: Basis, v: Vector3) -> Vector2:
	var l := (g.inverse() * v).normalized()
	return Vector2(atan2(l.x, l.z), asin(clampf(l.y, -1.0, 1.0)))


## Which way a bone faces: what was its +Z when it was bound.
static func _front(rig: VoxelRig, bone: StringName, g: Basis) -> Vector2:
	var b := (rig.bones[bone] as Node3D).global_basis.orthonormalized()
	return _angles(g, b * rig.bind_front(bone))


## Turns a bone by `yaw` about the rig's upright and then lifts it by `up` toward `facing`.
static func _turn(bone: Node3D, g: Basis, yaw: float, up: float, facing: float) -> void:
	if absf(yaw) < 1e-5 and absf(up) < 1e-5:
		return
	var r := Basis(Basis(Vector3.UP, facing) * Vector3.RIGHT, -up) * Basis(Vector3.UP, yaw)
	bone.global_basis = g * r * g.inverse() * bone.global_basis
