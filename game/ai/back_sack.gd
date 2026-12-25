extends Node3D
## A sack carried over the shoulder (lane prod-motion; it was held out before the face): the fist before the right shoulder
## has it by the neck, the sack hangs behind the back whatever the body does. Held as any prop is, in the hand's socket;
## the sack itself is put from there onto the back of the torso, in the rig's own bones, so it costs nothing in the world.

const V := 1.0 / 16.0
const SIZE := 0.82
const MODEL_H := 9.5               # voxels of the model from its foot to its neck

var sack: Node3D = null            # the model, its origin in the middle of its belly
var neck: MeshInstance3D = null    # the gathered cloth from the sack's neck over the shoulder ...
var neck2: MeshInstance3D = null   # ... and down to the fist
var _shoulder := Vector3.ZERO
var _torso: Node3D = null
var _chain: Array[Node3D] = []     # from the torso down to this node's parent
var _place := Vector3.ZERO
var _sway := 0.0
var _sway_v := 0.0
var _last := Vector3.ZERO


func _enter_tree() -> void:
	_torso = null


func _find() -> bool:
	var n := get_parent() as Node3D
	_chain.clear()
	while n != null:
		var rig := n.get_parent()
		if n.name == &"torso" or (rig != null and rig.get_parent() is VoxelRig and (rig.get_parent() as VoxelRig).bones.get(&"torso") == n):
			break
		_chain.push_front(n)
		if n is VoxelRig:
			return false
		n = n.get_parent() as Node3D
	if n == null:
		return false
	_torso = n
	var r: Node = n
	while r != null and not (r is VoxelRig):
		r = r.get_parent()
	var m := (r as VoxelRig).meshes.get(&"torso") as MeshInstance3D if r != null else null
	var box := m.mesh.get_aabb() if m != null and m.mesh != null else AABB(Vector3(-4, -1, -2.5) * V, Vector3(8, 7, 5) * V)
	_place = Vector3(box.position.x + box.size.x * 0.34, box.end.y - 4.6 * V, box.position.z - 2.3 * V * SIZE)
	_shoulder = Vector3(-3.3 * V, box.end.y + 0.55 * V, box.position.z + box.size.z * 0.5)
	return true


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if (_torso == null or not is_instance_valid(_torso)) and not _find():
		return
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:53")
	var hand := Transform3D.IDENTITY              # this node in the torso's frame
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:54")
	for n: Node3D in _chain:
		hand = hand * n.transform
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:56")
	hand = hand * transform
	# a little swing, against the body's own
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:58")
	var tilt := _torso.transform.basis.get_euler()
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:59")
	var acc := (tilt - _last) / maxf(dt, 0.004)
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:60")
	_last = tilt
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:61")
	_sway_v += (-_sway * 60.0 - _sway_v * 7.0 - clampf(acc.y, -3.0, 3.0) * 1.6) * minf(dt, 0.03)
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:62")
	_sway = clampf(_sway + _sway_v * minf(dt, 0.03), -0.25, 0.25)
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:63")
	var fist := hand.origin
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:64")
	var up := (fist + Vector3(0.0, 1.2 * V, 0.0) - _place).normalized()
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:65")
	up = (up + Vector3(0.0, 0.9, 0.0)).normalized().rotated(Vector3.BACK, _sway)
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:66")
	var z := Vector3.FORWARD
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:67")
	var x := up.cross(-z).normalized()
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:68")
	var b := Basis(x, up, x.cross(up))
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:69")
	var inv := hand.affine_inverse()
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:70")
	sack.transform = inv * Transform3D(b.scaled(Vector3.ONE * SIZE), _place)
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:71")
	var top := _place + up * MODEL_H * 0.5 * V * SIZE
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:72")
	neck.transform = inv * _cloth(top, _shoulder)
	zzt = LoadTrace.zz(zzt, "back_sack.gd _process:73")
	neck2.transform = inv * _cloth(_shoulder, fist)


static func _cloth(a: Vector3, b: Vector3) -> Transform3D:
	var d := b - a
	var len := maxf(d.length(), 0.01)
	var y := d / len
	var x := y.cross(Vector3.BACK).normalized() if absf(y.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	return Transform3D(Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3(1.0, len + 0.03, 1.0)), a + d * 0.5)
