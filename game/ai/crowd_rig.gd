class_name CrowdRig
extends Node3D
## A town or road person drawn as ONE skinned mesh (one draw call, plus one per shadow cascade when it casts).
##
## BASELINE.md section 5 measured that every mesh a caster owns costs a call per shadow cascade: a 15-part VoxelRig is
## up to 75 calls, and the character budget is 60 for everybody. The Gear track is rebuilding VoxelRig as a single-draw
## rig (request G-1). Until that lands this adapter gives AI crowds the same thing from today's rig API, without
## touching rig files: it builds the ordinary VoxelRig from its RigParts description, merges the 15 rigid bone meshes
## into one mesh with one bone index per vertex, and poses a Skeleton3D from the same pose dictionary VoxelRig.set_pose
## takes. When G-1 ships, ValleyResidents can build that rig instead and this file goes.

const S := 1.0 / 16.0

var skeleton: Skeleton3D = null
var body_mesh: MeshInstance3D = null
var height := 1.6875
var rest: Dictionary = {}            # bone -> rest local position (metres)
var sockets: Dictionary = {}         # name -> Node3D
var leg_drop_m := 0.5                # how far the hips sink when kneeling on both knees
var _bone_idx: Dictionary = {}
var _body: Node3D = null
var _casts := true


## Builds from a RigParts description (NpcAssembler.build_rig_desc). Returns null for a description this adapter cannot
## merge (a kit figure with a bind pose); the caller then keeps a plain VoxelRig.
static func from_desc(desc: Dictionary, mat: Material, glow: Material) -> CrowdRig:
	if not (desc.get("bind", {}) as Dictionary).is_empty():
		return null
	var src := VoxelRig.new()
	src.build(desc, mat, glow)
	var out := CrowdRig.new()
	out._adopt(src, desc, mat, glow)
	src.free()
	return out


## One surface being merged. The arrays are members so appends land in them (a packed array read out of a
## Dictionary is a copy).
class _Surf extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var i := PackedInt32Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()

	func append(arr: Array, verts: PackedVector3Array, off: Vector3, bone: int) -> void:
		var base := v.size()
		var count := verts.size()
		for k in count:
			v.append(verts[k] + off)
		var norms: Variant = arr[Mesh.ARRAY_NORMAL]
		if norms is PackedVector3Array and (norms as PackedVector3Array).size() == count:
			n.append_array(norms as PackedVector3Array)
		else:
			for k in count:
				n.append(Vector3.UP)
		var cols: Variant = arr[Mesh.ARRAY_COLOR]
		if cols is PackedColorArray and (cols as PackedColorArray).size() == count:
			c.append_array(cols as PackedColorArray)
		else:
			for k in count:
				c.append(Color.WHITE)
		var uvs: Variant = arr[Mesh.ARRAY_TEX_UV]
		if uvs is PackedVector2Array and (uvs as PackedVector2Array).size() == count:
			uv.append_array(uvs as PackedVector2Array)
		else:
			uv.resize(uv.size() + count)
		var uvs2: Variant = arr[Mesh.ARRAY_TEX_UV2]
		if uvs2 is PackedVector2Array and (uvs2 as PackedVector2Array).size() == count:
			uv2.append_array(uvs2 as PackedVector2Array)
		else:
			uv2.resize(uv2.size() + count)
		for k in count:
			b.append(bone)
			b.append(0)
			b.append(0)
			b.append(0)
			w.append(1.0)
			w.append(0.0)
			w.append(0.0)
			w.append(0.0)
		var idxs: Variant = arr[Mesh.ARRAY_INDEX]
		if idxs is PackedInt32Array and not (idxs as PackedInt32Array).is_empty():
			for k: int in (idxs as PackedInt32Array):
				i.append(k + base)
		else:
			for k in count:
				i.append(base + k)


func _adopt(src: VoxelRig, desc: Dictionary, mat: Material, glow: Material) -> void:
	height = src.height
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton"
	_body.add_child(skeleton)

	# Bones: rest = the rig's own rest offsets, no rotation (villagers are drawn neutral).
	var global_off: Dictionary = {}
	for b: StringName in RigParts.BONES:
		var idx := skeleton.add_bone(String(b))
		_bone_idx[b] = idx
		var parent: StringName = RigParts.PARENT[b]
		var rp: Vector3 = src.rest[b]
		rest[b] = rp
		if parent != &"":
			skeleton.set_bone_parent(idx, int(_bone_idx[parent]))
			global_off[b] = (global_off[parent] as Vector3) + rp
		else:
			global_off[b] = rp
		skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, rp))
		skeleton.set_bone_pose_position(idx, rp)

	# One merged surface per material kind (solid, and glow where a part has it).
	var merged: Dictionary = {}          # surface name -> _Surf
	for b: StringName in RigParts.BONES:
		if not src.meshes.has(b):
			continue
		var mi: MeshInstance3D = src.meshes[b]
		var off: Vector3 = global_off[b]
		var bone := int(_bone_idx[b])
		for s in mi.mesh.get_surface_count():
			var sname := String(mi.mesh.surface_get_name(s))
			var arr := mi.mesh.surface_get_arrays(s)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if verts.is_empty():
				continue
			if not merged.has(sname):
				merged[sname] = _Surf.new()
			(merged[sname] as _Surf).append(arr, verts, off, bone)

	var am := ArrayMesh.new()
	var surf_mats: Array[Material] = []
	for sname: String in merged.keys():
		var m: _Surf = merged[sname]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = m.v
		arrays[Mesh.ARRAY_NORMAL] = m.n
		arrays[Mesh.ARRAY_COLOR] = m.c
		arrays[Mesh.ARRAY_TEX_UV] = m.uv
		arrays[Mesh.ARRAY_TEX_UV2] = m.uv2
		arrays[Mesh.ARRAY_BONES] = m.b
		arrays[Mesh.ARRAY_WEIGHTS] = m.w
		arrays[Mesh.ARRAY_INDEX] = m.i
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		am.surface_set_name(am.get_surface_count() - 1, sname)
		surf_mats.append(glow if sname == "glow" else mat)
	body_mesh = MeshInstance3D.new()
	body_mesh.name = "Mesh"
	body_mesh.mesh = am
	for i in surf_mats.size():
		body_mesh.set_surface_override_material(i, surf_mats[i])
	skeleton.add_child(body_mesh)
	body_mesh.skin = skeleton.create_skin_from_rest_transforms()
	body_mesh.skeleton = body_mesh.get_path_to(skeleton)
	body_mesh.extra_cull_margin = 0.9
	body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Sockets (hands) ride their bone.
	var joints: Dictionary = desc.joints
	for sname: StringName in (desc.sockets as Dictionary):
		var sd: Array = desc.sockets[sname]
		var att := BoneAttachment3D.new()
		att.name = "Att_" + String(sname)
		skeleton.add_child(att)
		att.bone_name = String(sd[0])
		var sn := Node3D.new()
		sn.name = String(sname)
		sn.position = ((sd[1] as Vector3) - (joints[sd[0]] as Vector3)) * S
		att.add_child(sn)
		sockets[sname] = sn

	# Kneeling: the hips come down by the shin and foot, less the knee resting on the ground.
	var shin := absf((src.rest[&"foot_r"] as Vector3).y)
	var foot_h := (global_off[&"foot_r"] as Vector3).y
	leg_drop_m = maxf(0.2, shin + foot_h - 2.0 * S)


## Same pose format as VoxelRig.set_pose: {bone: Vector3 euler radians}, &"hips_offset" metres, &"root_rot",
## &"root_pivot".
func set_pose(pose: Dictionary) -> void:
	for b: StringName in RigParts.BONES:
		var r: Vector3 = pose.get(b, Vector3.ZERO)
		skeleton.set_bone_pose_rotation(int(_bone_idx[b]), Basis.from_euler(r).get_rotation_quaternion())
	skeleton.set_bone_pose_position(int(_bone_idx[&"hips"]),
		(rest[&"hips"] as Vector3) + (pose.get(&"hips_offset", Vector3.ZERO) as Vector3))
	var rr: Vector3 = pose.get(&"root_rot", Vector3.ZERO)
	if rr != Vector3.ZERO or _body.transform != Transform3D.IDENTITY:
		var pivot: Vector3 = pose.get(&"root_pivot", Vector3.ZERO)
		var bas := Basis.from_euler(rr)
		_body.transform = Transform3D(bas, pivot - bas * pivot)


func hold(socket: StringName, item: Node3D) -> void:
	if not sockets.has(socket):
		if item != null:
			item.free()
		return
	var s: Node3D = sockets[socket]
	for c in s.get_children():
		s.remove_child(c)
		c.free()
	if item != null:
		s.add_child(item)


func held(socket: StringName) -> Node3D:
	if not sockets.has(socket):
		return null
	var s: Node3D = sockets[socket]
	return s.get_child(0) as Node3D if s.get_child_count() > 0 else null


func set_casts_shadow(on: bool) -> void:
	if on == _casts or body_mesh == null:
		return
	_casts = on
	body_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func head_global() -> Vector3:
	return global_transform * Vector3(0.0, height * 0.92, 0.0)


func mesh_count() -> int:
	return 1 if body_mesh != null else 0
