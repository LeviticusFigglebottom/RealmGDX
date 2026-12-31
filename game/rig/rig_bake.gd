class_name RigBake
extends RefCounted
## Single-draw bake for voxel characters and held gear (VOXEL_GEAR_SPEC G-1).
##
## VoxelVolume.build_mesh() returns up to three surfaces (solid / sway / glow) per volume, and a character is
## 15 limb volumes: 15+ draw calls per pass, times every shadow cascade (BASELINE.md section 5: the hero cost
## 165 calls). merge() folds any number of such meshes into ONE surface that uses ONE shared material
## (rig_voxel.gdshader): glow voxels are flagged in UV.x instead of living in their own surface, and each
## part may carry a bone index, written as a rigid skin weight (one bone per vertex).
##
## Vertices stay in the space the part was meshed in (bone-local for rigs, item-local for gear), so a rig's
## skin binds are identity and a bone's skin transform is simply its transform relative to the rig.

const SHADER_PATH := "res://rig/rig_voxel.gdshader"
## Loaded with the script: eight workers that load() it first, with the main thread waiting for them, wait for ever.
const SHADER := preload(SHADER_PATH)

static var _material: ShaderMaterial
static var _weights := PackedFloat32Array()
static var _lock := Mutex.new()           # figures are baked on workers, several at once


## The one material every baked rig and gear mesh uses.
static func material() -> ShaderMaterial:
	_lock.lock()
	var m := _material
	_lock.unlock()
	if is_instance_valid(m):
		return m
	# Made outside the lock (a worker's word to the renderer may wait for the main thread); the first one made is everybody's.
	m = ShaderMaterial.new()
	m.shader = SHADER
	m.resource_name = "RigVoxel"
	_lock.lock()
	if is_instance_valid(_material):
		m = _material
	else:
		_material = m
	_lock.unlock()
	return m


## parts: [{mesh: ArrayMesh, bone: int (optional, -1 = unskinned)}]. Returns one single-surface ArrayMesh
## (null when there is nothing to draw). `skinned` adds ARRAY_BONES / ARRAY_WEIGHTS.
## On the main thread only: it reads the meshes back from the renderer. A worker has the arrays before they are a mesh: merge_arrays().
static func merge(parts: Array, skinned := false) -> ArrayMesh:
	var recs: Array = []
	for part: Dictionary in parts:
		var mesh: Mesh = part.get("mesh", null)
		if not is_instance_valid(mesh):
			continue
		for s in mesh.get_surface_count():
			recs.append([mesh.surface_get_arrays(s), String(mesh.call(&"surface_get_name", s)) == "glow", int(part.get("bone", -1))])
	return merge_arrays(recs, skinned)


## The same from arrays that are no mesh yet: [[arrays, it glows, bone (optional)], ...] (VoxelVolume.mesh_surfaces). Asks the renderer for
## nothing, so workers may: one that read a mesh back stood for ever while the main thread waited for the pool (30 December 2026).
static func merge_arrays(recs: Array, skinned := false) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var bones := PackedInt32Array()
	for rec: Array in recs:
		var arr: Array = rec[0]
		var is_glow := bool(rec[1])
		var bone := int(rec[2]) if rec.size() > 2 else -1
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		if v.is_empty():
			continue
		var base := verts.size()
		var n := v.size()
		verts.append_array(v)
		normals.append_array(arr[Mesh.ARRAY_NORMAL])
		colors.append_array(arr[Mesh.ARRAY_COLOR])
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		# UV.x = glow flag (characters and gear never sway), UV.y = surface kind (kept).
		for i in n:
			uv[i] = Vector2(1.0 if is_glow else 0.0, uv[i].y)
		uvs.append_array(uv)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if base > 0:
			for i in idx.size():
				idx[i] += base
		indices.append_array(idx)
		if skinned:
			var b4 := PackedInt32Array()
			b4.resize(n * 4)
			b4.fill(maxi(bone, 0))
			bones.append_array(b4)
	if verts.is_empty():
		return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_INDEX] = indices
	if skinned:
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = _unit_weights(verts.size())
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_name(0, "voxel")
	out.surface_set_material(0, material())
	return out


## 1, 0, 0, 0 per vertex (rigid skinning: the first listed bone owns the vertex).
static func _unit_weights(n: int) -> PackedFloat32Array:
	_lock.lock()
	if _weights.size() < n * 4:
		var from := _weights.size() / 4
		_weights.resize(n * 4)
		for i in range(from, n):
			_weights[i * 4] = 1.0
			_weights[i * 4 + 1] = 0.0
			_weights[i * 4 + 2] = 0.0
			_weights[i * 4 + 3] = 0.0
	var out := _weights.slice(0, n * 4)
	_lock.unlock()
	return out


## Triangles in a mesh (all surfaces).
static func triangle_count(mesh: Mesh) -> int:
	var t := 0
	if mesh == null:
		return 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
			t += (idx as PackedInt32Array).size() / 3
		else:
			t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t
