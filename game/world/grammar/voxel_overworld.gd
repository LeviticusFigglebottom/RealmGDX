class_name VoxelOverworld
extends Node3D
## The voxel overworld of the Living Valley (world.terrain_mode = voxel): macro-voxel terrain tiles, the far ring,
## voxel flora, ground cover, field boundaries, roadside vignettes and the town, all as few large meshes.
## Built once by ValleyWorld; nothing streams, so there is no streaming hitch. Per frame it only switches level of
## detail and shadow casting by distance to the local players' cameras (no player singleton: `focus_fn`).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const CELL_M := 64.0
const ALBEDO_GAIN := 0.5

var field: F
var landscape: ValleyLandscapeBuilder
var world_seed := 1
var stats := {}
var focus_fn := Callable()          # () -> Array[Vector3]: camera positions of the local players

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _terrain_root: Node3D
var _lod_timer := 0.0
var bank: Bank
var craft: Craft
var vignette_root: Node3D
var ground_layer: Array = []        # [variant name, Transform3D] of every undergrowth and cover instance (gate dumps)
var _craft_cells: Array = []        # [{mi, centre}] craft meshes per 64 m tile; shadows by distance
var _tree_mmis: Array = []          # [{mmi, centre: Vector3}] tree instances per 128 m region; shadows by distance
var keep_clear: Array = []          # [Vector3(x, z, radius)] circles flora and cover stay out of (vignettes, buildings)


func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/voxel.gdshader")
		_mat.set_shader_parameter(&"conditions", 0.0)
		_mat.set_shader_parameter(&"albedo_gain", ALBEDO_GAIN)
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
	t0 = Time.get_ticks_msec()
	_build_water()
	stats["water_ms"] = Time.get_ticks_msec() - t0
	t0 = Time.get_ticks_msec()
	_build_dressing()
	stats["dressing_ms"] = Time.get_ticks_msec() - t0
	t0 = Time.get_ticks_msec()
	_build_flora()
	stats["flora_ms"] = Time.get_ticks_msec() - t0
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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if aabb.size.y > 10.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_terrain_root.add_child(mi)
	stats["terrain_verts"] = verts
	stats["terrain_tiles"] = n


# ------------------------------------------------------------------ far ring (256 m .. 1024 m): 8 m cells, 4 m steps

const RING_CELL := 8.0
const RING_N := 256
const RING_STEP := 4.0
const RING_COLS: Array[String] = ["#4c6a28", "#456226", "#3c5624", "#344c28", "#3a4a30", "#56584c", "#6e6a62", "#86827a", "#a8a49c", "#d0d0cc"]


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
		var band := clampi(int((y + _h2(i >> 1, j >> 1, 5) * 9.0) / 30.0), 0, RING_COLS.size() - 1)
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
	mi.name = "MountainHorizonVista2km"     # the 2 km horizon tier; the Phase 4 valley test finds it by this name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	stats["ring_verts"] = v.size()


# ------------------------------------------------------------------ flora and ground cover

const REGION_M := 128.0
const TREE_SHADOW_M := 56.0
const CRAFT_SHADOW_M := 90.0
const TREE_NEAR_M := 200.0
const COVER_RANGE_M := 66.0
const UNDER_RANGE_M := 150.0


static func _h2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


func _clear_of_keepouts(x: float, z: float, pad: float) -> bool:
	for k: Vector3 in keep_clear:
		var dx := x - k.x
		var dz := z - k.y
		var r := k.z + pad
		if dx * dx + dz * dz < r * r:
			return false
	return true


func _xf(x: float, z: float, rot: int, sink := 0.0) -> Transform3D:
	var sx := snappedf(x, 1.0 / 16.0)
	var sz := snappedf(z, 1.0 / 16.0)
	return Transform3D(Basis(Vector3.UP, float(rot) * PI * 0.5), Vector3(sx, field.height_at(sx, sz) - sink, sz))


func _build_flora() -> void:
	bank = Bank.new()
	bank.build(material())
	var root := Node3D.new()
	root.name = "VoxelFlora"
	add_child(root)
	var s := world_seed
	# ---- trees and undergrowth, bucketed per 128 m region and variant
	var buckets := {}
	var tree_n := 0
	var under_n := 0
	const G := 3.0
	var n := int(512.0 / G)
	for gj in n:
		for gi in n:
			var x := -256.0 + (float(gi) + 0.15 + 0.7 * _h2(gi, gj, s + 1)) * G
			var z := -256.0 + (float(gj) + 0.15 + 0.7 * _h2(gi, gj, s + 2)) * G
			if absf(x) > 253.0 or absf(z) > 253.0:
				continue
			var b: Dictionary = landscape.sample_biome(x, z)
			if not bool(b["building_clear"]):
				continue
			var road := field.road_edge_at(x, z)
			var river := field.river_edge_at(x, z)
			var y := field.height_at(x, z)
			if road < 2.2 or river < 1.2 or y < field.water_level + 0.3:
				continue
			var slope := field.slope_at(x, z)
			if slope > 0.8:
				continue
			var fw := float(b["forest_weight"])
			var clump := ValleyLandscapeBuilder._vnoise(x * 0.028 + 9.0, z * 0.028 - 4.0, s + 211)
			var copse := ValleyLandscapeBuilder._vnoise(x * 0.06 - 2.0, z * 0.06 + 6.0, s + 223)
			var p_tree := clampf(fw * 1.25 - 0.16, 0.0, 0.85) * (0.35 + clump * 1.1)
			if fw < 0.3:
				# Open country: trees gather in copses and along the road's far verge, not one by one.
				p_tree = 0.42 if copse > 0.74 else (0.10 if (road > 5.0 and road < 9.0 and copse > 0.5) else 0.004)
			var roll := _h2(gi, gj, s + 3)
			var mat := field.mat_at(x, z)
			if mat == F.Mat.SOIL or mat == F.Mat.STUBBLE or mat == F.Mat.YARD or mat == F.Mat.COBBLE:
				continue
			var vname := ""
			var is_tree := false
			if roll < p_tree:
				if not _clear_of_keepouts(x, z, 2.5):
					continue
				is_tree = true
				var pick := _h2(gi, gj, s + 4)
				match String(b["tree_species"]):
					"pine": vname = "pine_a" if pick < 0.4 else ("pine_b" if pick < 0.8 else "birch_a")
					"spruce": vname = "pine_b" if pick < 0.6 else "pine_a"
					"willow": vname = "birch_a" if pick < 0.5 else "oak_b"
					_: vname = "oak_a" if pick < 0.45 else ("oak_b" if pick < 0.86 else "birch_a")
			else:
				var p_under := fw * 0.30 + (0.10 if copse > 0.7 else 0.012) + float(b["rock_weight"]) * 0.05
				if roll < p_tree + p_under and _clear_of_keepouts(x, z, 1.5):
					var pk := _h2(gi, gj, s + 6)
					var rw := float(b["rock_weight"])
					vname = "rocks" if pk < 0.15 + rw * 0.5 else ("deadfall" if (pk > 0.86 and fw > 0.3) else "thicket")
			if vname == "":
				continue
			var hr := field.height_range(x, z, 0.7, 0.7)
			# Trees may straddle a step (the trunk foot is buried); undergrowth stands on one plateau, or a terrace
			# would cut it into loose bits.
			if is_tree:
				if hr.y - hr.x > 0.55:
					continue
			elif not field.is_flat(x, z, 1.5, 1.5):
				continue
			var xf := _xf(x, z, int(_h2(gi, gj, s + 7) * 4.0))
			xf.origin.y = hr.x - (0.0 if hr.x == hr.y else 0.06)
			var key := "%d|%d|%s" % [int((x + 256.0) / REGION_M), int((z + 256.0) / REGION_M), vname]
			if not buckets.has(key):
				buckets[key] = []
			(buckets[key] as Array).append(xf)
			if is_tree:
				tree_n += 1
			else:
				under_n += 1
	for key: String in buckets:
		var parts := key.split("|")
		if not (parts[2] in Bank.TREES):
			for tx0: Transform3D in buckets[key]:
				ground_layer.append([parts[2], tx0])
		var vname2 := parts[2]
		var is_tree2 := vname2 in Bank.TREES
		var centre := Vector3((float(int(parts[0])) + 0.5) * REGION_M - 256.0, 0.0, (float(int(parts[1])) + 0.5) * REGION_M - 256.0)
		var list2: Array = buckets[key]
		if is_tree2:
			# Instances are stored relative to the region centre, so the visibility ranges measure from there.
			for i in list2.size():
				var tx: Transform3D = list2[i]
				tx.origin -= centre
				list2[i] = tx
		var mmi := _mmi(root, "%s_%s_%s" % [vname2, parts[0], parts[1]], bank.meshes[vname2] as Mesh, list2)
		if is_tree2:
			_tree_mmis.append({"mmi": mmi, "centre": centre})
			mmi.position = centre
			mmi.visibility_range_end = TREE_NEAR_M
			var far := _mmi(root, "%s_far_%s_%s" % [vname2, parts[0], parts[1]], bank.meshes[vname2 + Bank.FAR_SUFFIX] as Mesh, list2)
			far.position = centre
			far.visibility_range_begin = TREE_NEAR_M
		else:
			mmi.visibility_range_end = UNDER_RANGE_M + REGION_M * 0.71
			mmi.visibility_range_end_margin = 12.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	stats["trees"] = tree_n
	stats["undergrowth"] = under_n
	# ---- ground cover: 2 m patches per 64 m cell and family, worker threads do the plateau checks
	var cells := F.TILES * F.TILES
	var out: Array = []
	out.resize(cells)
	var grp := WorkerThreadPool.add_group_task(_cover_task.bind(out), cells, -1, true, "voxel cover")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var cover_n := 0
	for t in cells:
		var fam: Dictionary = out[t]
		for vname3: String in fam:
			var list: Array = fam[vname3]
			if list.is_empty():
				continue
			cover_n += list.size()
			for tx1: Transform3D in list:
				ground_layer.append([vname3, tx1])
			var mmi2 := _mmi(root, "%s_c%d" % [vname3, t], bank.meshes[vname3] as Mesh, list)
			mmi2.visibility_range_end = COVER_RANGE_M
			mmi2.visibility_range_end_margin = 10.0
			mmi2.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	stats["cover_patches"] = cover_n
	set_process(true)


func _cover_task(t: int, out: Array) -> void:
	var s := world_seed
	var ti := t % F.TILES
	var tj := t / F.TILES
	var fam := {"grass": [], "flowers": [], "ferns": [], "reeds": [], "wheat": [], "crop": []}
	for pj in 32:
		for pi in 32:
			var gi := ti * 32 + pi
			var gj := tj * 32 + pj
			var x := -256.0 + float(gi) * 2.0 + 1.0
			var z := -256.0 + float(gj) * 2.0 + 1.0
			var mat := field.mat_at(x, z)
			var p := 0.0
			var vname := "grass"
			var roll := _h2(gi, gj, s + 31)
			var pick := _h2(gi, gj, s + 32)
			match mat:
				F.Mat.MEADOW:
					p = 0.78
					vname = "flowers" if pick < 0.22 else "grass"
				F.Mat.LUSH:
					p = 0.9
					vname = "flowers" if pick < 0.38 else "grass"
				F.Mat.DRY:
					p = 0.55
					vname = "grass"
				F.Mat.VERGE:
					p = 0.7
					vname = "flowers" if pick < 0.3 else "grass"
				F.Mat.FOREST, F.Mat.MOSS:
					p = 0.5
					vname = "ferns" if pick < 0.7 else "grass"
				F.Mat.STUBBLE:
					p = 0.93
					vname = "wheat"
				F.Mat.SOIL:
					p = 0.6
					vname = "crop"
				F.Mat.SAND, F.Mat.GRAVEL:
					p = 0.55 if field.river_edge_at(x, z) < 2.5 else 0.0
					vname = "reeds"
			if roll >= p:
				continue
			if not field.is_flat(x, z, 1.0, 1.0):
				continue
			if field.road_edge_at(x, z) < 1.1 and mat != F.Mat.VERGE:
				continue
			if not _clear_of_keepouts(x, z, 0.5):
				continue
			var rot := int(_h2(gi, gj, s + 33) * 4.0)
			(fam[vname] as Array).append(Transform3D(Basis(Vector3.UP, float(rot) * PI * 0.5), Vector3(x, field.height_at(x, z), z)))
	out[t] = fam


func _mmi(parent: Node3D, node_name: String, mesh: Mesh, xforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i] as Transform3D)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


func _process(dt: float) -> void:
	_lod_timer -= dt
	if _lod_timer > 0.0:
		return
	_lod_timer = 0.25
	var focus: Array[Vector3] = []
	if focus_fn.is_valid():
		focus = focus_fn.call()
	if focus.is_empty():
		return
	for rec: Dictionary in _tree_mmis:
		var c: Vector3 = rec["centre"]
		var near := false
		for f in focus:
			var dx := maxf(absf(f.x - c.x) - REGION_M * 0.5, 0.0)
			var dz := maxf(absf(f.z - c.z) - REGION_M * 0.5, 0.0)
			if dx * dx + dz * dz < TREE_SHADOW_M * TREE_SHADOW_M:
				near = true
				break
		var mmi: MultiMeshInstance3D = rec["mmi"]
		var want := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mmi.cast_shadow != want:
			mmi.cast_shadow = want
	for rec2: Dictionary in _craft_cells:
		var c2: Vector3 = rec2["centre"]
		var near2 := false
		for f2 in focus:
			var dx2 := maxf(absf(f2.x - c2.x) - CELL_M * 0.5, 0.0)
			var dz2 := maxf(absf(f2.z - c2.z) - CELL_M * 0.5, 0.0)
			if dx2 * dx2 + dz2 * dz2 < CRAFT_SHADOW_M * CRAFT_SHADOW_M:
				near2 = true
				break
		var mi3: MeshInstance3D = rec2["mi"]
		var want2 := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi3.cast_shadow != want2:
			mi3.cast_shadow = want2


# ------------------------------------------------------------------ buildings, vignettes, boundaries

const LIGHT_FADE_M := 46.0
const BOUNDARY_RANGE_M := 170.0


func _cell_key(x: float, z: float) -> int:
	return clampi(int((z + 256.0) / CELL_M), 0, 7) * 8 + clampi(int((x + 256.0) / CELL_M), 0, 7)


func _build_dressing() -> void:
	var plan: RefCounted = landscape.site_plan
	if plan == null:
		return
	craft = Craft.new()
	var _t_dress := Time.get_ticks_msec()
	var root := Node3D.new()
	root.name = "VoxelDressing"
	add_child(root)
	vignette_root = Node3D.new()
	vignette_root.name = "RoadsideVignettes"
	root.add_child(vignette_root)
	var light_n := 0
	var sites: Array = []
	var skipped := 0
	for s0: Dictionary in plan.get("sites"):
		# Town dressing never stands on a carriageway (a planned spot can land on one when a road is re-routed).
		var p0: Vector2 = s0["pos"]
		if String(s0["kind"]) == "prop" and not bool(s0["vignette"]) and field.road_edge_at(p0.x, p0.y) < 0.6:
			skipped += 1
			continue
		sites.append(s0)
	stats["sites_skipped_on_road"] = skipped
	# 1. Unique prefabs are grown on worker threads (each owns its volume); the cache is only written here.
	var uniq := {}
	for st0: Dictionary in sites:
		uniq["%s|%s|%d" % [st0["kind"], st0["type"], int(st0["seed"])]] = st0
	var ukeys: Array = uniq.keys()
	var built: Array = []
	built.resize(ukeys.size())
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var st1: Dictionary = uniq[ukeys[i]]
		if String(st1["kind"]) == "structure":
			built[i] = craft.build_structure(String(st1["type"]), int(st1["seed"]))
		else:
			built[i] = craft.build_prop(String(st1["type"]), int(st1["seed"])),
		ukeys.size(), -1, true, "voxel craft")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var prefab_of := {}
	var tt := Time.get_ticks_msec()
	stats["t_grow"] = tt - _t_dress
	for i in ukeys.size():
		prefab_of[ukeys[i]] = built[i]
		# Reading a mesh back goes through the rendering server: do it here, not on the merge threads.
		var pm: Dictionary = built[i]
		if pm.is_empty():
			continue
		var surfs: Array = []
		var msh: ArrayMesh = pm["mesh"]
		for si in msh.get_surface_count():
			surfs.append([msh.surface_get_arrays(si), msh.surface_get_name(si) == "glow"])
		pm["surfaces"] = surfs
	stats["t_read"] = Time.get_ticks_msec() - tt
	tt = Time.get_ticks_msec()
	# 2. Sites are grouped per 64 m cell; each cell's meshes are merged on a worker thread.
	var by_cell := {}
	var xf_of: Array = []
	for i in sites.size():
		var st: Dictionary = sites[i]
		var pos: Vector2 = st["pos"]
		var xf := Transform3D(Basis(Vector3.UP, float(int(st["rot"])) * PI * 0.5), Vector3(pos.x, field.height_at(pos.x, pos.y), pos.y))
		xf_of.append(xf)
		var key := _cell_key(pos.x, pos.y)
		if not by_cell.has(key):
			by_cell[key] = []
		(by_cell[key] as Array).append(i)
	var cell_keys: Array = by_cell.keys()
	var cell_batches: Array = []
	var cell_cols: Array = []
	cell_batches.resize(cell_keys.size())
	cell_cols.resize(cell_keys.size())
	var grp2 := WorkerThreadPool.add_group_task(func(ci: int) -> void:
		var bt := Kit.Batch.new()
		var faces := PackedVector3Array()
		for si: int in by_cell[cell_keys[ci]]:
			var st2: Dictionary = sites[si]
			var pf2: Dictionary = prefab_of["%s|%s|%d" % [st2["kind"], st2["type"], int(st2["seed"])]]
			if pf2.is_empty():
				continue
			for sf: Array in pf2["surfaces"]:
				bt.add_arrays(sf[0] as Array, xf_of[si] as Transform3D, bool(sf[1]))
			var cf: PackedVector3Array = pf2["col"]
			if not cf.is_empty():
				faces.append_array((xf_of[si] as Transform3D) * cf)
		cell_batches[ci] = bt
		cell_cols[ci] = faces,
		cell_keys.size(), -1, true, "voxel craft merge")
	WorkerThreadPool.wait_for_group_task_completion(grp2)
	stats["t_merge"] = Time.get_ticks_msec() - tt
	tt = Time.get_ticks_msec()
	var batches := {}
	var cols := {}
	for ci in cell_keys.size():
		batches[cell_keys[ci]] = cell_batches[ci]
		cols[cell_keys[ci]] = cell_cols[ci]
	for i in sites.size():
		var st: Dictionary = sites[i]
		var pos: Vector2 = st["pos"]
		var pf: Dictionary = prefab_of["%s|%s|%d" % [st["kind"], st["type"], int(st["seed"])]]
		if pf.is_empty():
			continue
		var xf: Transform3D = xf_of[i]
		keep_clear.append(Vector3(pos.x, pos.y, maxf(float(st["radius"]), 0.6)))
		for l: Dictionary in pf["lights"]:
			var ol := OmniLight3D.new()
			ol.light_color = l["color"]
			ol.light_energy = float(l["energy"])
			ol.omni_range = float(l["range"])
			ol.shadow_enabled = false
			ol.distance_fade_enabled = true
			ol.distance_fade_begin = LIGHT_FADE_M
			ol.distance_fade_length = 10.0
			ol.position = xf * (l["pos"] as Vector3)
			root.add_child(ol)
			light_n += 1
		var node := Node3D.new()
		node.name = String(st["id"])
		node.position = xf.origin
		node.rotation.y = float(int(st["rot"])) * PI * 0.5
		node.set_meta(&"site_type", String(st["type"]))
		vignette_root.add_child(node)
		if bool(st["vignette"]):
			node.add_to_group(&"roadside_vignette")
			node.set_meta(&"vignette_type", String(st["type"]))
		for h: Dictionary in pf["hooks"]:
			var mk := Marker3D.new()
			mk.name = String(h["kind"]).replace(":", "_")
			mk.position = h["pos"]
			mk.set_meta(&"hook_kind", String(h["kind"]))
			node.add_child(mk, true)
	stats["sites"] = sites.size()
	stats["craft_lights"] = light_n
	# ---- field boundaries: pieces on the 0.5 m lattice, one batch per cell with a visibility range
	var b_batches := {}
	var seen := {}
	var piece_n := 0
	for run: Dictionary in plan.get("runs"):
		var type := String(run["type"])
		var pts: PackedVector2Array = run["pts"]
		var prev := Vector2i(1 << 20, 0)
		var chain: Array[Vector2i] = []
		for p: Vector2 in pts:
			var c := Vector2i(int(floor(p.x * 2.0)), int(floor(p.y * 2.0)))
			if prev.x == (1 << 20):
				chain.append(c)
				prev = c
				continue
			while prev != c:
				if prev.x != c.x:
					prev.x += signi(c.x - prev.x)
				else:
					prev.y += signi(c.y - prev.y)
				chain.append(prev)
		for k in chain.size():
			var c2 := chain[k]
			if seen.has(c2):
				continue
			seen[c2] = true
			var wx := (float(c2.x) + 0.5) * 0.5
			var wz := (float(c2.y) + 0.5) * 0.5
			if field.road_edge_at(wx, wz) < 1.2 or field.river_edge_at(wx, wz) < 1.5:
				continue
			var hr := field.height_range(wx, wz, 0.25, 0.25)
			if hr.x < field.water_level + 0.2:
				continue
			var hsh := int(_h2(c2.x, c2.y, world_seed + 77) * 1000.0)
			var arr: Array
			var rot := 0
			match type:
				"wall":
					arr = craft.boundary_piece("wall_cap" if hsh % 5 == 0 else "wall", hsh % 6)
				"hedge":
					if hsh % 23 == 0:
						continue
					arr = craft.boundary_piece("hedge", hsh % 4)
				_:
					var along_x := true
					if k + 1 < chain.size():
						along_x = chain[k + 1].x != c2.x
					elif k > 0:
						along_x = chain[k - 1].x != c2.x
					var turn := k > 0 and k + 1 < chain.size() and (chain[k - 1].x != c2.x) != (chain[k + 1].x != c2.x)
					if k % 4 == 0 or turn:
						arr = craft.boundary_piece("fence_post", 0)
					else:
						arr = craft.boundary_piece("fence_rail_x", hsh % 2)
						rot = 0 if along_x else 1
			var key2 := _cell_key(wx, wz)
			if not b_batches.has(key2):
				b_batches[key2] = Kit.Batch.new()
			(b_batches[key2] as Kit.Batch).add_arrays(arr, Transform3D(Basis(Vector3.UP, float(rot) * PI * 0.5), Vector3(wx, hr.x, wz)))
			piece_n += 1
	stats["boundary_pieces"] = piece_n
	stats["t_bound"] = Time.get_ticks_msec() - tt
	tt = Time.get_ticks_msec()
	for key: int in batches:
		var bt: Kit.Batch = batches[key]
		if bt.is_empty():
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Craft_%02d" % key
		mi.mesh = bt.commit(material(), glow_material())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(mi)
		_craft_cells.append({"mi": mi, "centre": Vector3((float(key % 8) + 0.5) * CELL_M - 256.0, 0.0, (float(key / 8) + 0.5) * CELL_M - 256.0)})
		var faces: PackedVector3Array = cols[key]
		if not faces.is_empty():
			var body := StaticBody3D.new()
			body.name = "CraftCollision_%02d" % key
			body.collision_layer = 1
			body.collision_mask = 0
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(faces)
			var cs := CollisionShape3D.new()
			cs.shape = sh
			body.add_child(cs)
			root.add_child(body)
	for key3: int in b_batches:
		var bb: Kit.Batch = b_batches[key3]
		if bb.is_empty():
			continue
		var mi2 := MeshInstance3D.new()
		mi2.name = "Boundary_%02d" % key3
		mi2.mesh = bb.commit(material(), glow_material())
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi2.visibility_range_end = BOUNDARY_RANGE_M
		mi2.visibility_range_end_margin = 10.0
		root.add_child(mi2)
	stats["t_commit"] = Time.get_ticks_msec() - tt


# ------------------------------------------------------------------ water

const FALLS_TOP_Z := -176.0
const FALLS_FOOT_Z := -162.5
const UPPER_WATER_Y := 10.95


## River, millpond and the northern falls as one stepped mesh on the 0.5 m lattice (1 draw call, no shadows).
## Still water is flat at the water level; the falls are a quarter-metre sheet over the terraced cliff, so the water
## really steps down it, and voxel_water.gdshader drops white streaks down every riser.
func _build_water() -> void:
	var tiles := F.TILES * F.TILES
	var out: Array = []
	out.resize(tiles)
	var grp := WorkerThreadPool.add_group_task(_water_task.bind(out), tiles, -1, true, "voxel water")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var batch := Kit.Batch.new()
	for t in tiles:
		var a: Array = out[t]
		if not a.is_empty():
			batch.add_arrays(a, Transform3D.IDENTITY)
	if batch.is_empty():
		return
	var wm := ShaderMaterial.new()
	wm.shader = load("res://world/grammar/voxel_water.gdshader")
	var mi := MeshInstance3D.new()
	mi.name = "VoxelWater"
	mi.mesh = batch.commit(wm, wm)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	stats["water_verts"] = batch.v.size()


## Water top (m) of a lattice cell, or -1000 when dry. Lattice cell (li, lj) covers terrain cells 2li..2li+1.
func _water_top(li: int, lj: int) -> float:
	var lo := 1 << 30
	var hi := -(1 << 30)
	for dj in 2:
		for di in 2:
			var h := field.cell_h(li * 2 + di, lj * 2 + dj)
			lo = mini(lo, h)
			hi = maxi(hi, h)
	var x := (float(li) + 0.5) * 0.5 - 256.0
	var z := (float(lj) + 0.5) * 0.5 - 256.0
	var ground_lo := float(lo) * 0.25
	if z < FALLS_FOOT_Z and absf(x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 40.0:
		var re := field.river_edge_at(x, z)
		if z < FALLS_TOP_Z:
			return UPPER_WATER_Y if (re < 3.0 and ground_lo < UPPER_WATER_Y - 0.1) else -1000.0
		if re < 0.6:
			return maxf(float(hi) * 0.25 + 0.25, field.water_level)
	return field.water_level if ground_lo < field.water_level - 0.1 else -1000.0


func _water_task(t: int, out: Array) -> void:
	var ti := t % F.TILES
	var tj := t / F.TILES
	const L := 128
	# Dry tiles (nothing near the water level, not on the falls) are skipped without looking at every cell.
	var th: PackedInt32Array = field.tiles_h[t]
	var mn := 1 << 30
	for k in range(0, th.size(), 5):
		mn = mini(mn, th[k])
	var tx0 := float(ti) * 64.0 - 256.0
	var tz0 := float(tj) * 64.0 - 256.0
	var near_falls := tz0 < FALLS_FOOT_Z + 1.0 and tx0 < ValleyLandscapeBuilder.WATERFALL_CENTER.x + 41.0 and tx0 + 64.0 > ValleyLandscapeBuilder.WATERFALL_CENTER.x - 41.0
	if float(mn) * 0.25 > field.water_level + 0.75 and not near_falls:
		out[t] = []
		return
	var tops := PackedFloat32Array()
	tops.resize((L + 2) * (L + 2))
	var any := false
	for j in L + 2:
		for i in L + 2:
			var li := ti * L + i - 1
			var lj := tj * L + j - 1
			var w := -1000.0
			if li >= 0 and lj >= 0 and li < 1024 and lj < 1024:
				w = _water_top(li, lj)
			tops[j * (L + 2) + i] = w
			if w > -999.0:
				any = true
	if not any:
		out[t] = []
		return
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var quad := func(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nr: Vector3, col: Color) -> void:
		var b := v.size()
		v.append(p0); v.append(p1); v.append(p2); v.append(p3)
		for _k in 4:
			n.append(nr)
			c.append(col)
			uv.append(Vector2.ZERO)
		ix.append(b); ix.append(b + 1); ix.append(b + 2); ix.append(b); ix.append(b + 2); ix.append(b + 3)
	var wl := field.water_level
	for j in L:
		var z0 := float(tj * L + j) * 0.5 - 256.0
		var i := 0
		while i < L:
			var w: float = tops[(j + 1) * (L + 2) + i + 1]
			if w < -999.0:
				i += 1
				continue
			var x0 := float(ti * L + i) * 0.5 - 256.0
			var zc := z0 + 0.25
			var falls := w > wl + 0.01 and w < UPPER_WATER_Y - 0.01 or (zc < FALLS_FOOT_Z and zc >= FALLS_TOP_Z and w > wl + 0.01)
			var churn := 0.0
			if falls:
				churn = 1.0
			elif zc < -148.0 and zc >= FALLS_FOOT_Z - 2.0 and absf(x0 - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 40.0:
				churn = (1.0 - smoothstep(-162.0, -148.0, zc)) * 0.88
			elif zc < FALLS_TOP_Z:
				churn = 0.25
			var bed := float(field.cell_h((ti * L + i) * 2, (tj * L + j) * 2)) * 0.25
			var depth := clampf((w - bed) / 1.6, 0.0, 1.0)
			var col := Color(snappedf(depth, 0.25), snappedf(churn, 0.125), 0.0, 1.0)
			# Run of equal cells along x (flat water only; cascade cells stay single so each can drop).
			var run := 1
			if not falls:
				while i + run < L:
					var w2: float = tops[(j + 1) * (L + 2) + i + run + 1]
					if absf(w2 - w) > 0.001:
						break
					var bed2 := float(field.cell_h((ti * L + i + run) * 2, (tj * L + j) * 2)) * 0.25
					if absf(snappedf(clampf((w2 - bed2) / 1.6, 0.0, 1.0), 0.25) - col.r) > 0.01:
						break
					run += 1
			var x1 := x0 + 0.5 * float(run)
			quad.call(Vector3(x0, w, z0), Vector3(x1, w, z0), Vector3(x1, w, z0 + 0.5), Vector3(x0, w, z0 + 0.5), Vector3.UP, col)
			if falls or w > wl + 0.01:
				# Risers down to lower neighbours (to their water top, or to the water level when they are dry).
				var fc := Color(col.r, 1.0, 0.0, 1.0)
				for d: Array in [[0, 1, Vector3(0, 0, 1)], [0, -1, Vector3(0, 0, -1)], [1, 0, Vector3(1, 0, 0)], [-1, 0, Vector3(-1, 0, 0)]]:
					var nw: float = tops[(j + 1 + int(d[1])) * (L + 2) + i + 1 + int(d[0])]
					if nw < -999.0 or nw >= w - 0.001:
						continue
					var nr: Vector3 = d[2]
					if int(d[1]) == 1:
						quad.call(Vector3(x1, w, z0 + 0.5), Vector3(x0, w, z0 + 0.5), Vector3(x0, nw, z0 + 0.5), Vector3(x1, nw, z0 + 0.5), nr, fc)
					elif int(d[1]) == -1:
						quad.call(Vector3(x0, w, z0), Vector3(x1, w, z0), Vector3(x1, nw, z0), Vector3(x0, nw, z0), nr, fc)
					elif int(d[0]) == 1:
						quad.call(Vector3(x1, w, z0), Vector3(x1, w, z0 + 0.5), Vector3(x1, nw, z0 + 0.5), Vector3(x1, nw, z0), nr, fc)
					else:
						quad.call(Vector3(x0, w, z0 + 0.5), Vector3(x0, w, z0), Vector3(x0, nw, z0), Vector3(x0, nw, z0 + 0.5), nr, fc)
			i += run
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	out[t] = arr
