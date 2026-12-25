class_name VoxelRig
extends Node3D
## A voxel character as rigid limb parts on a plain Node3D bone tree (no Skeleton3D, no imported
## animation). Built from a RigParts description; posed every frame by RigAnimator through set_pose().
##
## Node layout:  VoxelRig (origin = between the feet, faces +z)
##                 └ hips ─ torso ─ head / upper_arm_r ─ lower_arm_r ─ hand_r ─ [socket weapon_r] ...
##                        └ upper_leg_r ─ lower_leg_r ─ foot_r ...
## A pose is {bone: Vector3 euler radians (YXZ, Godot's default)} plus optional
##   &"hips_offset": Vector3 metres (bob, crouch, sit), &"root_rot": Vector3 radians (whole-body lean/topple
##   about the feet), &"root_pivot": Vector3 metres (the point root_rot turns about; default the feet).
##
## Bind (kit figures): a figure drawn already posed (a seated patron, the hung skeleton) carries
## `desc.bind` = {bone: Basis}, the authored world orientation of each bone relative to the neutral
## standing figure (limbs hanging along -y). set_pose() then applies
##   local = bind[parent] * euler(pose[bone]) * bind[bone]^-1
## so pose 0 is the neutral standing figure for every builder (the style's poses work on all of them),
## and `desc.authored_pose` (radians) reproduces the figure exactly as the builder drew it. Villagers are
## drawn neutral: no bind, identical to the spike.

const S := 1.0 / 16.0

var bones := {}          # bone -> Node3D
var rest := {}           # bone -> rest local position (metres)
var meshes := {}         # bone -> MeshInstance3D
var sockets := {}        # name -> Node3D
var height := 1.625
var eye_local := Vector3.ZERO     # the eye point in head-bone space (metres)
var desc: Dictionary
var bind := {}           # bone -> Basis (authored orientation); empty = neutral figure
var _bind_inv := {}
var _body: Node3D        # the whole body (root_rot turns this about the feet)


func build(d: Dictionary, mat: Material, glow: Material) -> void:
	desc = d
	height = d.height
	bind = d.get("bind", {})
	for b: StringName in bind:
		_bind_inv[b] = (bind[b] as Basis).inverse()
	var root: Vector3 = d.root
	var joints: Dictionary = d.joints
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	for b: StringName in RigParts.BONES:
		var n := Node3D.new()
		n.name = String(b)
		var parent: StringName = RigParts.PARENT[b]
		var pj: Vector3 = root if parent == &"" else joints[parent]
		n.position = ((joints[b] as Vector3) - pj) * S
		rest[b] = n.position
		(_body if parent == &"" else bones[parent] as Node3D).add_child(n)
		bones[b] = n
		if (d.parts as Dictionary).has(b):
			var p: Dictionary = d.parts[b]
			var v: VoxelVolume = p.volume
			var sz := v.get_size()
			var mi := MeshInstance3D.new()
			mi.name = "Mesh"
			mi.mesh = v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, p.offset)
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, glow if mi.mesh.surface_get_name(i) == "glow" else mat)
			n.add_child(mi)
			meshes[b] = mi
	for s: StringName in d.sockets:
		var sd: Array = d.sockets[s]
		var sn := Node3D.new()
		sn.name = String(s)
		sn.position = ((sd[1] as Vector3) - (joints[sd[0]] as Vector3)) * S
		(bones[sd[0]] as Node3D).add_child(sn)
		sockets[s] = sn
	eye_local = ((d.eye as Vector3) - (joints[&"head"] as Vector3)) * S


## Applies a pose; bones missing from it go back to rest.
func set_pose(pose: Dictionary) -> void:
	for b: StringName in RigParts.BONES:
		var n: Node3D = bones[b]
		var r: Vector3 = pose.get(b, Vector3.ZERO)
		if bind.is_empty():
			n.basis = Basis.from_euler(r)
		else:
			var par: StringName = RigParts.PARENT[b]
			var pb: Basis = bind.get(par, Basis.IDENTITY)
			n.basis = pb * Basis.from_euler(r) * (_bind_inv.get(b, Basis.IDENTITY) as Basis)
		n.position = rest[b]
	(bones[&"hips"] as Node3D).position = (rest[&"hips"] as Vector3) + (pose.get(&"hips_offset", Vector3.ZERO) as Vector3)
	var rr: Vector3 = pose.get(&"root_rot", Vector3.ZERO)
	var pivot: Vector3 = pose.get(&"root_pivot", Vector3.ZERO)
	var bas := Basis.from_euler(rr)
	_body.transform = Transform3D(bas, pivot - bas * pivot)


## Puts a part's mesh on given render layers (e.g. hide the player's own head from the 1st-person camera).
func set_part_layers(parts: Array, layers: int) -> void:
	for b: StringName in parts:
		if meshes.has(b):
			(meshes[b] as MeshInstance3D).layers = layers


## Attaches a held item (a Node3D, e.g. a weapon) to a socket, replacing what was there.
func hold(socket: StringName, item: Node3D) -> void:
	var s: Node3D = sockets[socket]
	for c in s.get_children():
		c.queue_free()
		s.remove_child(c)
	if item:
		s.add_child(item)


func held(socket: StringName) -> Node3D:
	var s: Node3D = sockets[socket]
	return s.get_child(0) if s.get_child_count() > 0 else null


## The eye point in world space.
func eye_global() -> Vector3:
	return (bones[&"head"] as Node3D).global_transform * eye_local


## Two-bone IK: turns upper and lower arm on one side so the fist (the hand's grip point, `fist` below the
## wrist) reaches `target` (world), elbow bending toward `pole` (world); the hand straightens along the
## forearm. Barony-proportioned arms are short (shoulder to fist 6 voxels), so the shoulder may slide up to
## `protract` metres toward the target first, the way a shoulder rolls forward on a two-handed grip.
func reach(side: StringName, target: Vector3, pole: Vector3, fist := 2.0 * S, protract := 3.0 * S) -> void:
	var up: Node3D = bones[StringName("upper_arm" + side)]
	var lo: Node3D = bones[StringName("lower_arm" + side)]
	var hand: Node3D = bones[StringName("hand" + side)]
	var l1: float = (rest[StringName("lower_arm" + side)] as Vector3).length()
	var l2: float = (rest[StringName("hand" + side)] as Vector3).length() + fist
	var parent := (up.get_parent() as Node3D).global_transform
	up.position = rest[StringName("upper_arm" + side)]
	var sh := parent * up.position
	var excess := sh.distance_to(target) - (l1 + l2) * 0.98
	if excess > 0.0:
		var shift := (target - sh).normalized() * minf(excess, protract)
		up.position += parent.basis.inverse() * shift
		sh += shift
	var to := target - sh
	var d := clampf(to.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var dir := to.normalized()
	var side_axis := dir.cross(pole - sh).normalized()
	if side_axis.length_squared() < 0.5:
		side_axis = parent.basis.x.normalized()
	var upper_dir := dir.rotated(side_axis, a)
	var elbow := sh + upper_dir * l1
	var lower_dir := (sh + dir * d - elbow).normalized()
	# A bone hangs along its local -Y; build a world basis whose -Y is the wanted direction.
	up.global_basis = _hang_basis(upper_dir, side_axis) * (_bind_inv.get(StringName("upper_arm" + side), Basis.IDENTITY) as Basis)
	lo.global_basis = _hang_basis(lower_dir, side_axis) * (_bind_inv.get(StringName("lower_arm" + side), Basis.IDENTITY) as Basis)
	hand.position = rest[StringName("hand" + side)]
	var lb: Basis = bind.get(StringName("lower_arm" + side), Basis.IDENTITY)
	hand.basis = lb * (_bind_inv.get(StringName("hand" + side), Basis.IDENTITY) as Basis)



static func _hang_basis(down: Vector3, side: Vector3) -> Basis:
	var y := -down.normalized()
	var x := side.normalized()
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	return Basis(x, y, z)
