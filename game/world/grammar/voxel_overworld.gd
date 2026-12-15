class_name VoxelOverworld
extends Node3D
## The voxel overworld of the Living Valley (world.terrain_mode = voxel): macro-voxel terrain tiles, the far ring,
## voxel flora, ground cover, field boundaries, roadside vignettes and the town, all as few large meshes.
## Built once by ValleyWorld; nothing streams, so there is no streaming hitch. Per frame it only switches level of
## detail and shadow casting by distance to the local players' cameras (no player singleton: `focus_fn`).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const CELL_M := 64.0

var field: F
var landscape: ValleyLandscapeBuilder
var world_seed := 1
var stats := {}
var focus_fn := Callable()          # () -> Array[Vector3]: camera positions of the local players

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _terrain_root: Node3D
var _lod_timer := 0.0
var _shadow_tiles: Array[MeshInstance3D] = []


func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/voxel.gdshader")
		_mat.set_shader_parameter(&"conditions", 0.0)
		_mat.set_shader_parameter(&"sky_occlusion", 1.0)
	return _mat


func glow_material() -> ShaderMaterial:
	if _glow == null:
		_glow = ShaderMaterial.new()
		_glow.shader = load("res://shaders/voxel_glow.gdshader")
	return _glow


## Builds every visual layer. `opts`: seed, town (bool), detail (bool).
func build(p_landscape: ValleyLandscapeBuilder, p_field: F, opts: Dictionary = {}) -> Dictionary:
	landscape = p_landscape
	field = p_field
	world_seed = int(opts.get("seed", 1))
	var t0 := Time.get_ticks_msec()
	_build_terrain()
	stats["terrain_ms"] = Time.get_ticks_msec() - t0
	_build_far_ring()
	return stats


func _build_terrain() -> void:
	M.ensure_tables()
	_terrain_root = Node3D.new()
	_terrain_root.name = "VoxelTerrain"
	add_child(_terrain_root)
	var n := F.TILES * F.TILES
	var out: Array = []
	out.resize(n)
	var fld := field
	var grp := WorkerThreadPool.add_group_task(func(t: int) -> void:
		out[t] = M.build_tile(fld, t),
		n, -1, true, "voxel terrain mesh")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var verts := 0
	for t in n:
		var arrays: Array = out[t]
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if v.is_empty():
			continue
		verts += v.size()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material())
		var mi := MeshInstance3D.new()
		mi.name = "Tile_%d_%d" % [t % F.TILES, t / F.TILES]
		mi.mesh = mesh
		# Terraces are too low to need a cast shadow; only tiles with real relief (crag, quarry, falls) cast.
		var aabb := mesh.get_aabb()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if aabb.size.y > 6.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_terrain_root.add_child(mi)
	stats["terrain_verts"] = verts
	stats["terrain_tiles"] = n


# ------------------------------------------------------------------ far ring (256 m .. 1024 m): 8 m cells, 4 m steps

const RING_CELL := 8.0
const RING_N := 256
const RING_STEP := 4.0
const RING_COLS: Array[String] = ["#4f6e2a", "#476526", "#3e5a24", "#35502a", "#5c5e50", "#77746c", "#9a968e", "#d8d8d4"]


func _build_far_ring() -> void:
	var rows: Array = []
	rows.resize(RING_N)
	var L := landscape
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var r := PackedInt32Array()
		r.resize(RING_N)
		var z := (float(j) + 0.5) * RING_CELL - 1024.0
		for i in RING_N:
			var x := (float(i) + 0.5) * RING_CELL - 1024.0
			if absf(x) < 256.0 and absf(z) < 256.0:
				r[i] = -9999
			else:
				r[i] = int(round(L.sample_vista_height(x, z) / RING_STEP))
		rows[j] = r,
		RING_N, -1, true, "voxel far ring")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var cols := PackedColorArray()
	var haze := Color("#b9cbd8").srgb_to_linear()
	for hx in RING_COLS:
		cols.append(Color(hx).srgb_to_linear())
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var quad := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, c: Color) -> void:
		var b := v.size()
		v.append_array(PackedVector3Array([p0, p1, p2, p3]))
		nr.append_array(PackedVector3Array([n, n, n, n]))
		cl.append_array(PackedColorArray([c, c, c, c]))
		uv.append_array(PackedVector2Array([Vector2(0, 2), Vector2(0, 2), Vector2(0, 2), Vector2(0, 2)]))
		ix.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
	var colour := func(h: int, i: int, j: int, side: bool) -> Color:
		var y := float(h) * RING_STEP
		var band := clampi(int((y + float((i * 7 + j * 13) % 5) * 3.0) / 26.0), 0, RING_COLS.size() - 1)
		var c: Color = cols[band]
		var d := maxf(absf((float(i) + 0.5) * RING_CELL - 1024.0), absf((float(j) + 0.5) * RING_CELL - 1024.0))
		c = c.lerp(haze, clampf((d - 256.0) / 1100.0, 0.0, 0.62))
		return c * (0.78 if side else 1.0)
	for j in RING_N:
		var row: PackedInt32Array = rows[j]
		var z0 := float(j) * RING_CELL - 1024.0
		var z1 := z0 + RING_CELL
		var i := 0
		while i < RING_N:
			var h := row[i]
			if h == -9999:
				i += 1
				continue
			var c: Color = colour.call(h, i, j, false)
			var i1 := i + 1
			while i1 < RING_N and row[i1] == h and (colour.call(h, i1, j, false) as Color) == c:
				i1 += 1
			var y := float(h) * RING_STEP
			var x0 := float(i) * RING_CELL - 1024.0
			var x1 := float(i1) * RING_CELL - 1024.0
			quad.call(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, c)
			i = i1
		for i2 in RING_N:
			var h2 := row[i2]
			if h2 == -9999:
				continue
			var y2 := float(h2) * RING_STEP
			var xa := float(i2) * RING_CELL - 1024.0
			var xb := xa + RING_CELL
			var sc: Color = colour.call(h2, i2, j, true)
			var nbs: Array[int] = [
				(row[i2 - 1] if i2 > 0 else h2), (row[i2 + 1] if i2 < RING_N - 1 else h2),
				((rows[j - 1] as PackedInt32Array)[i2] if j > 0 else h2), ((rows[j + 1] as PackedInt32Array)[i2] if j < RING_N - 1 else h2)]
			for d in 4:
				var nh := nbs[d]
				if nh == -9999:
					nh = h2 - 6            # skirt down behind the basin edge
				if nh >= h2:
					continue
				var yb := float(nh) * RING_STEP
				match d:
					0: quad.call(Vector3(xa, y2, z0), Vector3(xa, y2, z1), Vector3(xa, yb, z1), Vector3(xa, yb, z0), Vector3.LEFT, sc)
					1: quad.call(Vector3(xb, y2, z1), Vector3(xb, y2, z0), Vector3(xb, yb, z0), Vector3(xb, yb, z1), Vector3.RIGHT, sc)
					2: quad.call(Vector3(xb, y2, z0), Vector3(xa, y2, z0), Vector3(xa, yb, z0), Vector3(xb, yb, z0), Vector3.FORWARD, sc)
					3: quad.call(Vector3(xa, y2, z1), Vector3(xb, y2, z1), Vector3(xb, yb, z1), Vector3(xa, yb, z1), Vector3.BACK, sc)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nr
	arrays[Mesh.ARRAY_COLOR] = cl
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	var mi := MeshInstance3D.new()
	mi.name = "FarRing"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	stats["ring_verts"] = v.size()
