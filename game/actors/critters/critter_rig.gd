class_name CritterRig
extends Node3D
## A rigged critter assembled from CritterModels' parts: one Node3D per part at its pivot, parented as the model
## says. Behaviours pose it through part(name).
##
## Drawing (WS9b, as VoxelRig does for people): the parts' meshes are folded into ONE rigidly skinned mesh (each
## vertex owned by its part's bone; the part's own vertices, colours, UVs and material unchanged), driven by a
## RenderingServer skeleton whose bone transforms are the part nodes' transforms relative to the rig, copied once
## a frame after the behaviour poses it. A rat was 14 draw calls per pass and per shadow face; now it is one. The
## per-part MeshInstance3D stays under its node, hidden (never drawn), for tools and tests. The skin mesh is built
## once per model and shared by every critter made from it.

var voxel := 1.0 / 32.0
var skin: MeshInstance3D
var _nodes: Dictionary = {}
var _rest: Dictionary = {}
var _bones: Array[Node3D] = []
var _skeleton := RID()

static var _skin_cache := {}   # hash of the model -> ArrayMesh (the folded parts)


func setup(model: Dictionary, mat: Material) -> CritterRig:
	voxel = model.voxel
	var pivots: Dictionary = {}
	for p: Dictionary in model.parts:
		pivots[p.name] = p.pivot
	var part_meshes: Array = []
	for p: Dictionary in model.parts:
		var node := Node3D.new()
		node.name = String(p.name)
		var parent_pivot: Vector3 = pivots[p.parent] if p.parent != &"" else Vector3.ZERO
		node.position = (Vector3(p.pivot) - parent_pivot) * voxel
		var size: Vector3i = p.size
		var mesh := (p.vol as VoxelVolume).build_mesh(Vector2i.ZERO, Vector2i(size.x, size.z), voxel, Vector3(p.lo) - Vector3(p.pivot))
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.visible = false               # a source for the skin and a box for tools; never drawn
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, mat)
		node.add_child(mi)
		(_nodes[p.parent] as Node3D if p.parent != &"" else self as Node3D).add_child(node)
		_nodes[p.name] = node
		_rest[p.name] = node.position
		_bones.append(node)
		part_meshes.append(mesh)
	var key := hash(model)
	var folded: ArrayMesh = _skin_cache.get(key)
	if folded == null:
		folded = fold(part_meshes)
		_skin_cache[key] = folded
	_skeleton = RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(_skeleton, _bones.size())
	skin = MeshInstance3D.new()
	skin.name = "Skin"
	skin.mesh = folded
	skin.skeleton = NodePath("")
	skin.extra_cull_margin = 0.25        # a posed leg or tail reaches past the rest box
	for i in folded.get_surface_count():
		skin.set_surface_override_material(i, mat)
	add_child(skin, false, Node.INTERNAL_MODE_BACK)
	# MeshInstance3D detaches any skeleton when it enters the tree, so attach after that, every time.
	skin.tree_entered.connect(_attach)
	process_priority = 1000              # after the behaviour posed it this frame
	sync_skin()
	return self


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _skeleton.is_valid():
		RenderingServer.free_rid(_skeleton)
		_skeleton = RID()


func _attach() -> void:
	if _skeleton.is_valid() and is_instance_valid(skin):
		RenderingServer.instance_attach_skeleton(skin.get_instance(), _skeleton)
		sync_skin()


func _process(_dt: float) -> void:
	if is_visible_in_tree():
		sync_skin()


## Copies the part nodes' transforms (relative to the rig) into the skin skeleton.
func sync_skin() -> void:
	if not _skeleton.is_valid():
		return
	for i in _bones.size():
		RenderingServer.skeleton_bone_set_transform(_skeleton, i, bone_transform(i))


## Part i's transform relative to the rig (its skin bone).
func bone_transform(i: int) -> Transform3D:
	var x := Transform3D.IDENTITY
	var n: Node3D = _bones[i]
	while n != null and n != self:
		x = n.transform * x
		n = n.get_parent() as Node3D
	return x


## The parts' meshes as one skinned surface per source surface kind (bone i = part i, weight 1): vertices stay in
## their part's space, every other attribute is copied as built.
static func fold(meshes: Array) -> ArrayMesh:
	var by_name := {}   # surface name -> Array of [arrays, bone]
	var order: Array[String] = []
	for bi in meshes.size():
		var m: ArrayMesh = meshes[bi]
		for s in m.get_surface_count():
			var src := m.surface_get_arrays(s)
			if (src[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
				continue
			var nm := m.surface_get_name(s)
			if not by_name.has(nm):
				by_name[nm] = []
				order.append(nm)
			(by_name[nm] as Array).append([src, bi])
	var out := ArrayMesh.new()
	for nm in order:
		var parts: Array = by_name[nm]
		var first: Array = parts[0][0]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var index := PackedInt32Array()
		for k in Mesh.ARRAY_MAX:
			if k == Mesh.ARRAY_INDEX or k == Mesh.ARRAY_BONES or k == Mesh.ARRAY_WEIGHTS or first[k] == null:
				continue
			var acc = first[k].duplicate()
			for pi in range(1, parts.size()):
				acc.append_array((parts[pi][0] as Array)[k])
			a[k] = acc
		var base := 0
		for pr: Array in parts:
			var src: Array = pr[0]
			var n := (src[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var idx = src[Mesh.ARRAY_INDEX]
			if idx != null:
				var shifted: PackedInt32Array = (idx as PackedInt32Array).duplicate()
				for i in shifted.size():
					shifted[i] += base
				index.append_array(shifted)
			var b4 := PackedInt32Array()
			b4.resize(n * 4)
			b4.fill(0)
			var w4 := PackedFloat32Array()
			w4.resize(n * 4)
			w4.fill(0.0)
			for i in n:
				b4[i * 4] = int(pr[1])
				w4[i * 4] = 1.0
			bones.append_array(b4)
			weights.append_array(w4)
			base += n
		if not index.is_empty():
			a[Mesh.ARRAY_INDEX] = index
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_name(out.get_surface_count() - 1, nm)
	return out


func part(part_name: StringName) -> Node3D:
	return _nodes.get(part_name)


func rest(part_name: StringName) -> Vector3:
	return _rest.get(part_name, Vector3.ZERO)
