class_name RigAim
extends RefCounted
## A shot is drawn along its own way. After the pose is set (VoxelRig._gear_ik) the trunk is turned and bent, and the arms take
## what is left, until the arrow on the string, the crossbow's tiller, or the hands that push a spell or throw point where the
## shot goes. The body turns with the aim; where the feet cannot follow at once the waist twists, as far as a waist does.
##
## `aim` (the pose's &"aim", from RigAnimator): x = the way, radians to the left of the rig's front; y = up; z = how much of it, 0..1.

const WAIST := deg_to_rad(96.0)        # how far the trunk may stand round from the hips
const ARMS := deg_to_rad(72.0)         # ... and the arms from the trunk
const BEND := 0.42                      # what the waist takes of what the hips have left of a shot up or down; the shoulders have the rest
const BEND_MAX := deg_to_rad(34.0)
const THROWN_BACK := deg_to_rad(5.0)    # ... and of a throw that climbs: the arm sends it up, the weight goes forward
const NECK := deg_to_rad(82.0)
const SHAFT_NEAR := Vector2(0.9, 1.2)    # rad

static var old_tiller := false         # a planted fault: a crossbow aimed by its grip, 90 degrees round (test_shot_as_drawn)
static var leans := false              # a planted fault: a throw bent for as a bow's shot is (test_shot_as_drawn)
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
	if not leans and weapon != null and is_instance_valid(weapon) and Throwing.model(weapon) != "":
		tup = minf(tup, THROWN_BACK)
	_turn(torso, g, ty, tup, to.x)
	# the arms make up the rest, exactly: the bow and what lies on it are carried by them
	var now := _angles(g, line(rig, weapon, aim, Vector2(ty, tup)))
	var ay := clampf(angle_difference(now.x, to.x), -ARMS, ARMS)
	for side: StringName in [&"upper_arm_l", &"upper_arm_r"]:
		_turn(rig.bones[side], g, ay, to.y - now.y, to.x)
	_upright(rig, weapon, g * way(to.x, to.y), w)
	# the eyes go to the mark, whatever the trunk does under them
	head.global_basis = head_was
	var f := _front(rig, &"head", g)
	var t2 := _front(rig, &"torso", g).x
	var eyes := t2 + clampf(angle_difference(t2, f.x + angle_difference(f.x, aim.x) * w), -NECK, NECK)
	_turn(head, g, angle_difference(f.x, eyes), (aim.y * 0.9 - f.y) * w, eyes)


## The limbs of a bow stand upright across the shot but for a slight cant, however far he bends: both arms roll about its line.
const CANT := deg_to_rad(6.0)
static func _upright(rig: VoxelRig, weapon: Node3D, along: Vector3, w: float) -> void:
	if weapon == null or not is_instance_valid(weapon) or not weapon.has_method(&"set_draw_amount"):
		return
	var across := along.cross(Vector3.UP)
	if across.length_squared() < 0.02:
		return
	across = across.normalized()
	var limb := weapon.global_basis.y.normalized()
	var roll := atan2(limb.dot(across), limb.dot(across.cross(along)))
	var by := (CANT - roll) * w
	if absf(roll) > PI * 0.5 or absf(by) < 1e-3:
		return
	for side: StringName in [&"upper_arm_l", &"upper_arm_r"]:
		var b := rig.bones[side] as Node3D
		b.global_basis = Basis(along, by) * b.global_basis


## Where the shot points as the body stands now, in the world: the arrow on the string, the tiller; with neither, the rig's own
## front, which is where the hands of a cast or a throw were drawn to go (`turned`: how far the trunk has been turned since).
static func line(rig: VoxelRig, weapon: Node3D, aim: Vector3, turned := Vector2.ZERO) -> Vector3:
	if weapon != null and is_instance_valid(weapon) and weapon.is_inside_tree():
		if weapon.has_method(&"set_draw_amount"):
			var nock := weapon.get(&"nock") as Node3D
			if nock != null:
				return weapon.global_transform * Vector3(VoxelGear.BowRig.ARROW_SIDE, nock.position.y, 0.0) - nock.global_position
		if GearHolds.model(weapon) == "crossbow":
			return weapon.global_basis.y if old_tiller else tiller(weapon)
	var g := rig.global_basis.orthonormalized()
	var front := g * way(turned.x, turned.y)
	if weapon != null and is_instance_valid(weapon) and weapon.is_inside_tree() and Throwing.row(Throwing.model(weapon)).get("pose", &"") == &"javelin":
		# A javelin laid back over the shoulder looks at the mark all the time it is aimed; on its way up there it is let be.
		var shaft := weapon.global_basis.y.normalized()
		return front.slerp(shaft, 1.0 - smoothstep(SHAFT_NEAR.x, SHAFT_NEAR.y, front.angle_to(shaft)))
	return front


## Which way a crossbow shoots: along its groove. (Its grip is what its own axes follow; the bolt lies square to that.)
static func tiller(weapon: Node3D) -> Vector3:
	var from := weapon.get_node_or_null(^"Base") as Node3D
	var tip := weapon.get_node_or_null(^"Tip") as Node3D
	return (tip.global_position - from.global_position).normalized() if from != null and tip != null else weapon.global_basis.y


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
	bone.global_basis = g * _by(yaw, up, facing) * g.inverse() * bone.global_basis


static func _by(yaw: float, up: float, facing: float) -> Basis:
	return Basis(Basis(Vector3.UP, facing) * Vector3.RIGHT, -up) * Basis(Vector3.UP, yaw)
