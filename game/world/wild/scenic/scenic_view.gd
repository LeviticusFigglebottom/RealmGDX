class_name ScenicView
extends Node3D
## Stands the scenic places' forms (ScenicPieces) in the country as the player comes near: one built at a time, its mesh on a
## worker, its solids with it, let go again when he is far. ValleyPlaces owns it and calls `step`. Without a display only the
## solids are made (what a body cannot walk through is part of the world; what it looks like is not).

const NEAR_M := 230.0
const FAR_M := 320.0
const GRID := 41                 # heights are read on the main thread over GRID x GRID points...
const GRID_M := 1.25             # ... this far apart, and the worker reads them from there

const NIGHT_PART := "NightPart"   # a form's mesh seen only after dark

var world: Object = null
var stood: Dictionary = {}       # place id -> Node3D
var _task := -1
var _job: Dictionary = {}
var _pool_mat: ShaderMaterial = null

static var _trees_lock := Mutex.new()
static var _trees: Dictionary = {}     # variant -> arrays of its near level; filled by the one task that runs


static func make(p_world: Node3D) -> ScenicView:
	var s := ScenicView.new()
	s.name = "ScenicForms"
	s.world = p_world
	p_world.add_child(s)
	return s


## `rows`: the country's scenic places (WildCountry rows).
func step(rows: Array, at: Vector3, dark := false) -> void:
	for n: Variant in stood.values():
		var np := (n as Node3D).get_node_or_null(NIGHT_PART) as Node3D
		if np != null:
			np.visible = dark
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_stand(_job)
		_job = {}
	for r: Dictionary in rows:
		var id := String(r["id"])
		var d := Vector2((r["pos"] as Vector3).x - at.x, (r["pos"] as Vector3).z - at.z).length()
		if stood.has(id):
			if d > FAR_M:
				(stood[id] as Node3D).queue_free()
				stood.erase(id)
		elif d < NEAR_M and _task < 0 and ScenicPieces.has(String(r["poi"]).trim_prefix(WildPlaces.SCENIC)):
			_begin(r)


## The way a form faces: its open side (+z) to the nearest road's side, the way he comes. Quarter turns keep nothing: any angle.
static func yaw_of(r: Dictionary) -> float:
	return float(r.get("yaw", 0.0))


func _begin(r: Dictionary) -> void:
	var p: Vector3 = r["pos"]
	var yaw := yaw_of(r)
	var y0 := float(world.call(&"ground_y_at", p.x, p.z))
	var hs := PackedFloat32Array()
	hs.resize(GRID * GRID)
	var b := Basis(Vector3.UP, yaw)
	for j in GRID:
		for i in GRID:
			var q := b * Vector3((float(i) - (GRID - 1) * 0.5) * GRID_M, 0, (float(j) - (GRID - 1) * 0.5) * GRID_M)
			hs[j * GRID + i] = float(world.call(&"ground_y_at", p.x + q.x, p.z + q.z)) - y0
	ScenicPieces.groups()
	_job = {"id": String(r["id"]), "form": String(r["poi"]).trim_prefix(WildPlaces.SCENIC), "at": Vector3(p.x, y0, p.z), "yaw": yaw, "hs": hs,
		"look": DisplayServer.get_name() != "headless" and bool(world.get(&"build_visuals_enabled"))}
	_task = WorkerThreadPool.add_task(_build.bind(_job), false, "scenic form")


static func height_in(hs: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf(x / GRID_M + float(GRID - 1) * 0.5, 0.0, float(GRID) - 1.001)
	var fz := clampf(z / GRID_M + float(GRID - 1) * 0.5, 0.0, float(GRID) - 1.001)
	var i := int(fx)
	var j := int(fz)
	var a := lerpf(hs[j * GRID + i], hs[j * GRID + i + 1], fx - float(i))
	var b := lerpf(hs[(j + 1) * GRID + i], hs[(j + 1) * GRID + i + 1], fx - float(i))
	return lerpf(a, b, fz - float(j))


static func _build(job: Dictionary) -> void:
	var hs: PackedFloat32Array = job["hs"]
	job["made"] = ScenicPieces.make(String(job["form"]), absi(hash(String(job["id"]))) & 0xFFFF, func(x: float, z: float) -> float: return height_in(hs, x, z))
	if not bool(job["look"]):
		return
	for t: Array in (job["made"] as Dictionary).get("trees", []):
		var v := String(t[0])
		_trees_lock.lock()
		if not _trees.has(v):
			var fs: RefCounted = (load("res://world/foliage/biome_flora_set.gd") as GDScript).new()
			var lv: Array = fs.call(&"fine_levels", v)
			_trees[v] = (lv[0] as Dictionary)["arrays"] if not lv.is_empty() else []
		_trees_lock.unlock()


func _stand(job: Dictionary) -> void:
	var made: Dictionary = job.get("made", {})
	if made.is_empty():
		return
	var n := Node3D.new()
	n.name = "Scenic_" + String(job["form"])
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, float(job["yaw"])), job["at"])
	stood[String(job["id"])] = n
	if not (made["solids"] as Array).is_empty():
		var body := StaticBody3D.new()
		for s: Array in made["solids"]:
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = s[1]
			cs.shape = bx
			cs.transform = Transform3D(Basis(Vector3.UP, float(s[2])), s[0])
			body.add_child(cs)
		n.add_child(body)
	if not bool(job["look"]):
		return
	var ow: Object = world.get(&"overworld")
	var mat: Material = ow.call(&"tree_material")
	dress(n, made, mat, ow.call(&"glow_material"), _pool())
	for t: Array in made["trees"]:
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
		mi.set_instance_shader_parameter(&"tree_like", 1.0)
		n.add_child(mi)


func _pool() -> ShaderMaterial:
	if _pool_mat == null:
		_pool_mat = ShaderMaterial.new()
		_pool_mat.shader = load("res://shaders/nature_pool.gdshader")
	return _pool_mat


## The meshes of a made form under `n` (the studio uses the same).
static func dress(n: Node3D, made: Dictionary, mat: Material, glow: Material, pool: Material) -> void:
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
	if wv.is_empty():
		return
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
	wm.surface_set_material(0, pool)
	var wi := MeshInstance3D.new()
	wi.mesh = wm
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(wi)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
