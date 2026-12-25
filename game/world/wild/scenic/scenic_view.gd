class_name ScenicView
extends RefCounted
## How the parts of a form of ScenicPieces are put up: its mesh in the woods' own material, what glows, what is seen only after dark,
## its water, and the trees that belong to it. ScenicStand stands it in the country, the studio on its floor.

const NIGHT_PART := "NightPart"   # a form's mesh seen only after dark

static var _trees_lock := Mutex.new()
static var _trees: Dictionary = {}     # variant -> arrays of its near level


## On the worker that shaped it: the near level of the trees it asks for.
static func grow_trees(made: Dictionary) -> void:
	for t: Array in made.get("trees", []):
		var v := String(t[0])
		_trees_lock.lock()
		if not _trees.has(v):
			var fs: RefCounted = (load("res://world/foliage/biome_flora_set.gd") as GDScript).new()
			var lv: Array = fs.call(&"fine_levels", v)
			_trees[v] = (lv[0] as Dictionary)["arrays"] if not lv.is_empty() else []
		_trees_lock.unlock()


static func stand_trees(n: Node3D, made: Dictionary, mat: Material) -> void:
	for t: Array in made.get("trees", []):
		var arr: Array = _trees.get(String(t[0]), [])
		if arr.is_empty():
			continue
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.position = t[1]
		mi.scale = Vector3.ONE * 1.36 * float(t[2])           # VoxelFloraBank.TREE_SCALE, as NaturePlaces stands its own
		n.add_child(mi)
		mi.set_instance_shader_parameter(&"tree_like", 1.0)


## The meshes of a made form under `n` (the studio uses the same).
static func dress(n: Node3D, made: Dictionary, mat: Material, glow: Material, pool_mat: Material) -> void:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made["arrays"])
	am.surface_set_material(0, mat)
	if made.has("glow"):
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made["glow"])
		am.surface_set_material(1, glow)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.set_instance_shader_parameter(&"tree_like", 2.0)
	n.add_child(mi)
	if made.has("night"):
		var nm2 := ArrayMesh.new()
		nm2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made["night"])
		nm2.surface_set_material(0, glow)
		var ni := MeshInstance3D.new()
		ni.name = NIGHT_PART
		ni.mesh = nm2
		ni.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ni.visible = false
		n.add_child(ni)
	var wv: PackedVector3Array = made["water"]
	if not wv.is_empty():
		pool(n, wv, pool_mat)


## Still water (triangles `wv`) under `n`.
static func pool(n: Node3D, wv: PackedVector3Array, pool_mat: Material) -> void:
	var uv := PackedVector2Array()
	var nm := PackedVector3Array()
	for t in range(0, wv.size(), 3):
		if (wv[t + 1] - wv[t]).cross(wv[t + 2] - wv[t]).y > 0.0:
			var h := wv[t + 1]
			wv[t + 1] = wv[t + 2]
			wv[t + 2] = h
		uv.append_array(PackedVector2Array([Vector2(1, 0), Vector2(0.15, 0), Vector2(0.15, 0)]))
		nm.append_array(PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP]))
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = wv
	a[Mesh.ARRAY_NORMAL] = nm
	a[Mesh.ARRAY_TEX_UV] = uv
	var wm := ArrayMesh.new()
	wm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	wm.surface_set_material(0, pool_mat)
	var wi := MeshInstance3D.new()
	wi.mesh = wm
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(wi)
