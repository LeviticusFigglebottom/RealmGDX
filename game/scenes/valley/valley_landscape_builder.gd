class_name ValleyLandscapeBuilder
extends RefCounted
## Sweeping 512 m x 512 m Sculpted Organic Medieval Valley & 2 km Ringed Mountain Horizon Builder.
##
## Replaces the legacy 48 m flat voxel square with a cohesive, logical medieval shire featuring:
##   1. Continuous deterministic heightfield (512 m x 512 m playable basin, ~27 m relief) with
##      logical North-to-South hydrology, Catmull-Rom roads, terraced farmlands, pine uplands,
##      deepwood clearing, and southern granite watchtower crag.
##   2. Seam-free 4x4 chunked terrain (16 draw calls) using `terrain_splat_organic.gdshader`
##      plus a continuous 2,048 m x 2,048 m ringed mountain vista skirt (1 draw call) and exact
##      `HeightMapShape3D` physics collision.
##   3. Curved river & waterfall cascade ribbon using `river_water_organic.gdshader` (1 draw call).
##   4. Grounded, multi-material PBR medieval architecture across all 6 districts, aggressively
##      batched by `OrganicPropMaterials` preset (<= 16 draw calls for all static structures),
##      with foundations anchored -2.5 m below grade (0 floating buildings).
##   5. Dynamic deed-responsive Tithe Granary, animated undershot watermill paddlewheel,
##      batched golden wheat MultiMesh, and `OrganicFoliageScatter` integration.
##
## Strictly MULTIPLAYER_READY & hygiene-compliant:
##   - ZERO raw RNG / RandomNumberGenerator calls (pure deterministic math & hashes only).
##   - ZERO player singletons, ZERO raw input keys, ZERO var_to_bytes/store_var.

const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const _FoliageScatter := preload("res://world/foliage/organic_foliage_scatter.gd")
const _SitePlanT := preload("res://world/grammar/valley_site_plan.gd")
const _VoxelFieldT := preload("res://world/grammar/voxel_terrain_field.gd")

const PLAYABLE_HALF_EXTENT := 256.0
const PLAYABLE_SIZE := 512.0
const WORLD_BOUNDS := Rect2(-256.0, -256.0, 512.0, 512.0)
const VISTA_HALF_EXTENT := 1024.0
const WATER_LEVEL := -1.6

const CHUNK_GRID := 4
const CELLS_PER_CHUNK := 64
const GRID_CELLS := CHUNK_GRID * CELLS_PER_CHUNK  # 256 cells -> 257 vertices
const GRID_VERTS := GRID_CELLS + 1                 # 257
const CELL_SIZE := PLAYABLE_SIZE / float(GRID_CELLS)  # 2.0 m

const BRIDGE_CENTER := Vector2(-66.0, 6.0)
const BRIDGE_HALF_LEN := 14.5
const BRIDGE_HALF_W := 3.1
const BRIDGE_END_Y := 1.75
const BRIDGE_CROWN_Y := 2.35

const MILLPOND_CENTER := Vector2(-80.0, 28.0)
const WATERFALL_CENTER := Vector2(-82.0, -170.0)

var seed_val: int = 1
var biome_id: StringName = &"temperate_meadow"

## Precomputed shared 257 x 257 terrain fields (zero chunk-edge normal seams, fast sampling).
var height_grid := PackedFloat32Array()
var normal_grid := PackedVector3Array()
var river_dist_grid := PackedFloat32Array()
var road_dist_grid := PackedFloat32Array()
var road_kind_grid := PackedByteArray()  # 0=none, 1=cobble highroad, 2=dirt lane/switchback

var min_height: float = 0.0
var max_height: float = 0.0

## world.terrain_mode: "voxel" builds `voxel_field` (0.25 m terraces) and every ground query answers from it,
## so props, NPCs and collision all stand on the voxel ground. "organic" is the old smooth heightfield.
var terrain_mode := "organic"
var voxel_field: _VoxelFieldT
## world.town_mode: "voxel" builds Belorgard and the landmarks as voxel craft (VoxelOverworld); "pbr" keeps the
## batched box architecture. Voxel town needs voxel terrain.
var town_mode := "voxel"
var site_plan: _SitePlanT = null

## Pre-sampled Catmull-Rom polylines for river and roads.
var river_spline := PackedVector2Array()
var river_widths := PackedFloat32Array()
var road_splines: Dictionary = {}  # road_id -> PackedVector2Array

## Spatial bucket grids (16x16 over [-256, 256]^2, 32 m per cell) for O(1) segment lookup.
var _river_buckets: Dictionary = {}
var _road_buckets: Dictionary = {}
var _road_segments: Array[Dictionary] = []

## Grounded landmark positions, building clearance footprints, and Phase 6B combat anchors.
var landmarks: Dictionary = {}
var combat_anchors: Dictionary = {}
var building_records: Array[Dictionary] = []
var clearance_rects: Array[Dictionary] = []
var clearance_circles: Array[Dictionary] = []
var doors: Array[Dictionary] = []
var fire_sources: Array[Vector3] = []
var campfires: Array[Vector3] = []
var shrines: Array[Vector3] = []
var npc_spawns: Array[Vector3] = []
var light_specs: Array[Dictionary] = []


## Lightweight indexed mesh accumulator keyed by OrganicPropMaterials preset name.
class _MaterialBatcher:
	var buckets: Dictionary = {}  # key -> _Buf
	var key_order: Array[String] = []
	var mat_overrides: Dictionary = {}  # optional custom Material per key

	class _Buf:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()

	func _buf(key: String) -> _Buf:
		if not buckets.has(key):
			buckets[key] = _Buf.new()
			key_order.append(key)
		return buckets[key] as _Buf

	func add_quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col_lo: Color = Color.WHITE, col_hi: Color = Color.WHITE, uv_scale: float = 0.5) -> void:
		var buf := _buf(key)
		var e1 := b - a
		var e2 := d - a
		var n := e2.cross(e1)
		n = n.normalized() if n.length_squared() > 1e-10 else Vector3.UP
		var u_len := e1.length() * uv_scale
		var v_len := e2.length() * uv_scale
		var i0 := buf.verts.size()
		buf.verts.append(a)
		buf.verts.append(b)
		buf.verts.append(c)
		buf.verts.append(d)
		for _k in 4:
			buf.normals.append(n)
		buf.uvs.append(Vector2(0.0, 0.0))
		buf.uvs.append(Vector2(u_len, 0.0))
		buf.uvs.append(Vector2(u_len, v_len))
		buf.uvs.append(Vector2(0.0, v_len))
		buf.colors.append(col_lo)
		buf.colors.append(col_lo)
		buf.colors.append(col_hi)
		buf.colors.append(col_hi)
		buf.indices.append(i0)
		buf.indices.append(i0 + 1)
		buf.indices.append(i0 + 2)
		buf.indices.append(i0)
		buf.indices.append(i0 + 2)
		buf.indices.append(i0 + 3)

	func add_tri(key: String, a: Vector3, b: Vector3, c: Vector3, col: Color = Color.WHITE, uv_scale: float = 0.5) -> void:
		var buf := _buf(key)
		var e1 := b - a
		var e2 := c - a
		var n := e2.cross(e1)
		n = n.normalized() if n.length_squared() > 1e-10 else Vector3.UP
		var i0 := buf.verts.size()
		buf.verts.append(a)
		buf.verts.append(b)
		buf.verts.append(c)
		buf.normals.append(n)
		buf.normals.append(n)
		buf.normals.append(n)
		buf.uvs.append(Vector2(0.0, 0.0))
		buf.uvs.append(Vector2(e1.length() * uv_scale, 0.0))
		buf.uvs.append(Vector2(e2.length() * 0.5 * uv_scale, e2.length() * uv_scale))
		buf.colors.append(col)
		buf.colors.append(col)
		buf.colors.append(col)
		buf.indices.append(i0)
		buf.indices.append(i0 + 1)
		buf.indices.append(i0 + 2)

	## Adds an oriented box centered at `center` with half-extents `half` and Y-rotation `yaw`.
	func add_box(key: String, center: Vector3, size: Vector3, yaw: float = 0.0, tint: Color = Color.WHITE, ground_ao: float = 0.68) -> void:
		var basis := Basis(Vector3.UP, yaw)
		add_box_xf(key, Transform3D(basis, center), size, tint, ground_ao)

	func add_box_xf(key: String, xf: Transform3D, size: Vector3, tint: Color = Color.WHITE, ground_ao: float = 0.68) -> void:
		var hx := size.x * 0.5
		var hy := size.y * 0.5
		var hz := size.z * 0.5
		var p000 := xf * Vector3(-hx, -hy, -hz)
		var p100 := xf * Vector3(hx, -hy, -hz)
		var p101 := xf * Vector3(hx, -hy, hz)
		var p001 := xf * Vector3(-hx, -hy, hz)
		var p010 := xf * Vector3(-hx, hy, -hz)
		var p110 := xf * Vector3(hx, hy, -hz)
		var p111 := xf * Vector3(hx, hy, hz)
		var p011 := xf * Vector3(-hx, hy, hz)
		var c_lo := Color(tint.r, tint.g, tint.b, ground_ao)
		var c_hi := Color(tint.r, tint.g, tint.b, 1.0)
		# +Z front, -Z back, +X right, -X left, +Y top, -Y bottom (clockwise outward winding: (d-a)x(b-a) = outward normal!)
		add_quad(key, p001, p011, p111, p101, c_lo, c_hi)
		add_quad(key, p100, p110, p010, p000, c_lo, c_hi)
		add_quad(key, p101, p111, p110, p100, c_lo, c_hi)
		add_quad(key, p000, p010, p011, p001, c_lo, c_hi)
		add_quad(key, p010, p110, p111, p011, c_hi, c_hi)
		add_quad(key, p001, p101, p100, p000, c_lo, c_lo)

	## Adds a beam aligned between two points `p0` and `p1` in local space of `xf`.
	func add_strut_xf(key: String, xf: Transform3D, p0: Vector3, p1: Vector3, thickness: float = 0.18, depth: float = 0.18, tint: Color = Color.WHITE, ground_ao: float = 0.78) -> void:
		var delta := p1 - p0
		var seg_len := delta.length()
		if seg_len < 0.05:
			return
		var mid := (p0 + p1) * 0.5
		var y_ax := delta / seg_len
		var ref := Vector3.FORWARD if absf(y_ax.dot(Vector3.FORWARD)) < 0.90 else Vector3.RIGHT
		var x_ax := y_ax.cross(ref).normalized()
		var z_ax := x_ax.cross(y_ax).normalized()
		var local_xf := Transform3D(Basis(x_ax, y_ax, z_ax), mid)
		add_box_xf(key, xf * local_xf, Vector3(thickness, seg_len, depth), tint, ground_ao)

	## Adds a pitched gable roof prism (ridge along local Z) with deep eaves, exposed dark-oak
	## bargeboards, projecting rafter tails, ridge beam, and half-timbered gable infill trusses.
	func add_gable_roof(
		roof_key: String,
		gable_key: String,
		base_center: Vector3,
		width_x: float,
		length_z: float,
		ridge_h: float,
		overhang: float,
		yaw: float = 0.0,
		roof_tint: Color = Color.WHITE,
		gable_tint: Color = Color.WHITE,
		add_timber_trim: bool = true
	) -> void:
		var xf := Transform3D(Basis(Vector3.UP, yaw), base_center)
		var hw := width_x * 0.5 + overhang
		var hl := length_z * 0.5 + overhang
		var gh := width_x * 0.5
		var gl := length_z * 0.5
		var thick := 0.24
		var c_eave := Color(roof_tint.r, roof_tint.g, roof_tint.b, 0.78)
		var c_ridge := Color(roof_tint.r, roof_tint.g, roof_tint.b, 1.0)

		# Roof slopes (top faces + soffit undersides + thick gable edges)
		var fl := xf * Vector3(-hw, 0.0, hl)
		var fr := xf * Vector3(hw, 0.0, hl)
		var bl := xf * Vector3(-hw, 0.0, -hl)
		var br := xf * Vector3(hw, 0.0, -hl)
		var rf := xf * Vector3(0.0, ridge_h, hl)
		var rb := xf * Vector3(0.0, ridge_h, -hl)
		# Left slope (-X,+Y outward) & right slope (+X,+Y outward)
		add_quad(roof_key, bl, rb, rf, fl, c_eave, c_ridge)
		add_quad(roof_key, fr, rf, rb, br, c_eave, c_ridge)
		# Underside eaves soffits
		var ufl := xf * Vector3(-hw, -thick, hl)
		var ufr := xf * Vector3(hw, -thick, hl)
		var ubl := xf * Vector3(-hw, -thick, -hl)
		var ubr := xf * Vector3(hw, -thick, -hl)
		var urf := xf * Vector3(0.0, ridge_h - thick, hl)
		var urb := xf * Vector3(0.0, ridge_h - thick, -hl)
		add_quad(roof_key, ufl, urf, urb, ubl, c_eave, c_eave)
		add_quad(roof_key, ubr, urb, urf, ufr, c_eave, c_eave)
		# Fascia bargeboard rims front/back & eave drip edges
		add_quad(roof_key, ufl, fl, rf, urf, c_eave, c_ridge)
		add_quad(roof_key, urf, rf, fr, ufr, c_eave, c_ridge)
		add_quad(roof_key, ubr, br, rb, urb, c_eave, c_ridge)
		add_quad(roof_key, urb, rb, bl, ubl, c_eave, c_ridge)
		add_quad(roof_key, ubl, bl, fl, ufl, c_eave, c_eave)
		add_quad(roof_key, ufr, fr, br, ubr, c_eave, c_eave)

		# Solid triangular gable infill walls at front (+Z) & back (-Z)
		var g_col := Color(gable_tint.r, gable_tint.g, gable_tint.b, 0.90)
		var gfl := xf * Vector3(-gh, 0.0, gl)
		var gfr := xf * Vector3(gh, 0.0, gl)
		var grf := xf * Vector3(0.0, ridge_h - 0.14, gl)
		var gbl := xf * Vector3(-gh, 0.0, -gl)
		var gbr := xf * Vector3(gh, 0.0, -gl)
		var grb := xf * Vector3(0.0, ridge_h - 0.14, -gl)
		add_tri(gable_key, gfl, grf, gfr, g_col)
		add_tri(gable_key, gbr, grb, gbl, g_col)

		if add_timber_trim:
			# Exposed dark-oak bargeboards along front & back gable slopes
			for sz: float in [-1.0, 1.0]:
				var gz := sz * (hl + 0.04)
				add_strut_xf("dark_beam", xf, Vector3(-hw, -0.06, gz), Vector3(0.0, ridge_h + 0.04, gz), 0.18, 0.16, Color.WHITE, 0.88)
				add_strut_xf("dark_beam", xf, Vector3(hw, -0.06, gz), Vector3(0.0, ridge_h + 0.04, gz), 0.18, 0.16, Color.WHITE, 0.88)
			# Proud dark-oak ridge beam crowning the roofline
			add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, ridge_h + 0.08, 0.0)), Vector3(0.24, 0.24, length_z + overhang * 2.0 + 0.36), Color.WHITE, 0.95)
			# Projecting eave rafter tails under both side eaves (spaced every ~1.4 m)
			if length_z >= 3.2 and overhang >= 0.40:
				var tail_count := clampi(int(round(length_z / 1.45)), 3, 10)
				for ti in tail_count:
					var frac := float(ti) / float(maxi(1, tail_count - 1)) - 0.5
					var tz := frac * (length_z - 0.5)
					for sx: float in [-1.0, 1.0]:
						add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (gh + overhang * 0.52), -0.18, tz)), Vector3(overhang + 0.18, 0.14, 0.13), Color.WHITE, 0.72)
			# Authentic half-timbered gable truss framing (king post, collar beam & diagonal knee-struts)
			if width_x >= 4.2 and ridge_h >= 1.6:
				var collar_y := ridge_h * 0.46
				var collar_half_x := gh * (1.0 - collar_y / maxf(ridge_h, 0.5)) * 0.92
				for sz: float in [-1.0, 1.0]:
					var tz_g := sz * (gl + 0.05)
					# Vertical king post
					add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, (ridge_h - 0.20) * 0.5, tz_g)), Vector3(0.20, ridge_h - 0.24, 0.14), Color.WHITE, 0.86)
					# Horizontal collar beam
					add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, collar_y, tz_g)), Vector3(collar_half_x * 2.0, 0.18, 0.14), Color.WHITE, 0.86)
					# Twin diagonal gable knee-struts
					add_strut_xf("dark_beam", xf, Vector3(-gh * 0.58, 0.06, tz_g), Vector3(0.0, collar_y, tz_g), 0.15, 0.13, Color.WHITE, 0.84)
					add_strut_xf("dark_beam", xf, Vector3(gh * 0.58, 0.06, tz_g), Vector3(0.0, collar_y, tz_g), 0.15, 0.13, Color.WHITE, 0.84)

	## Adds a tapered vertical cylinder/prism (for wells, haystacks, standing stones, chimneys, pilings).
	func add_cylinder(
		key: String,
		base_center: Vector3,
		rad_bottom: float,
		rad_top: float,
		height: float,
		sides: int = 8,
		yaw: float = 0.0,
		tilt_x: float = 0.0,
		tilt_z: float = 0.0,
		tint: Color = Color.WHITE
	) -> void:
		var xf := Transform3D(Basis.from_euler(Vector3(tilt_x, yaw, tilt_z)), base_center)
		var c_lo := Color(tint.r, tint.g, tint.b, 0.65)
		var c_hi := Color(tint.r, tint.g, tint.b, 1.0)
		var top_c := xf * Vector3(0.0, height, 0.0)
		var bot_c := xf * Vector3(0.0, 0.0, 0.0)
		for i in sides:
			var a0 := (float(i) / float(sides)) * TAU
			var a1 := (float(i + 1) / float(sides)) * TAU
			var p0 := xf * Vector3(cos(a0) * rad_bottom, 0.0, sin(a0) * rad_bottom)
			var p1 := xf * Vector3(cos(a1) * rad_bottom, 0.0, sin(a1) * rad_bottom)
			var q0 := xf * Vector3(cos(a0) * rad_top, height, sin(a0) * rad_top)
			var q1 := xf * Vector3(cos(a1) * rad_top, height, sin(a1) * rad_top)
			add_quad(key, p1, q1, q0, p0, c_lo, c_hi)
			if rad_top > 0.02:
				add_tri(key, top_c, q0, q1, c_hi)
			if rad_bottom > 0.02:
				add_tri(key, bot_c, p1, p0, c_lo)

	## Commits all material buckets into `parent` as 1 MeshInstance3D per material preset!
	func commit_to(parent: Node3D, prefix: String = "Arch", shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> int:
		var created := 0
		for key: String in key_order:
			var buf := buckets[key] as _Buf
			if buf.verts.is_empty() or buf.indices.is_empty():
				continue
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = buf.verts
			arrays[Mesh.ARRAY_NORMAL] = buf.normals
			arrays[Mesh.ARRAY_TEX_UV] = buf.uvs
			arrays[Mesh.ARRAY_COLOR] = buf.colors
			arrays[Mesh.ARRAY_INDEX] = buf.indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var mat: Material = mat_overrides.get(key, null) as Material
			if mat == null:
				mat = _PropMats.get_material(key)
			mesh.surface_set_material(0, mat)
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [prefix, key]
			mi.mesh = mesh
			mi.cast_shadow = shadow_mode
			parent.add_child(mi)
			created += 1
		return created


# ===================================================================== Preparation & Determinism

## Prepares deterministic splines, spatial buckets, height/normal grids, landmarks, and combat anchors.
func prepare(p_seed: int = 1, p_biome: StringName = &"temperate_meadow") -> void:
	seed_val = p_seed
	biome_id = p_biome
	landmarks.clear()
	combat_anchors.clear()
	building_records.clear()
	clearance_rects.clear()
	clearance_circles.clear()
	doors.clear()
	fire_sources.clear()
	campfires.clear()
	shrines.clear()
	npc_spawns.clear()
	light_specs.clear()

	_build_splines_and_buckets()
	_precompute_terrain_grid()
	voxel_field = null
	if terrain_mode == "voxel":
		voxel_field = _VoxelFieldT.new()
		voxel_field.build(self, seed_val)
		min_height = minf(min_height, voxel_field.min_h)
		max_height = maxf(max_height, voxel_field.max_h)
	_populate_landmarks_and_anchors()
	site_plan = null
	if voxel_field != null:
		site_plan = _SitePlanT.new()
		site_plan.compute(self, seed_val, town_mode == "voxel")
		voxel_field.add_pads(site_plan.pads())
		# The pads moved some ground: snap the landmarks and anchors again (nothing else has filled these yet).
		landmarks.clear()
		combat_anchors.clear()
		campfires.clear()
		shrines.clear()
		npc_spawns.clear()
		fire_sources.clear()
		light_specs.clear()
		doors.clear()
		clearance_rects.clear()
		clearance_circles.clear()
		building_records.clear()
		_populate_landmarks_and_anchors()


static func _hash2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


static func _vnoise(x: float, z: float, s: int) -> float:
	var ix := int(floor(x))
	var iz := int(floor(z))
	var fx := x - float(ix)
	var fz := z - float(iz)
	var ux := fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0)
	var uz := fz * fz * fz * (fz * (fz * 6.0 - 15.0) + 10.0)
	var a := _hash2(ix, iz, s)
	var b := _hash2(ix + 1, iz, s)
	var c := _hash2(ix, iz + 1, s)
	var d := _hash2(ix + 1, iz + 1, s)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


func _fbm(x: float, z: float, octaves: int = 4, s_off: int = 0) -> float:
	var val := 0.0
	var amp := 0.5
	var freq := 1.0
	var norm := 0.0
	var s := seed_val * 31 + s_off
	for i in octaves:
		val += _vnoise(x * freq, z * freq, s + i * 1013) * amp
		norm += amp
		amp *= 0.5
		freq *= 2.07
	return val / maxf(norm, 0.0001)


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if is_equal_approx(edge0, edge1):
		return 1.0 if x >= edge1 else 0.0
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _sample_catmull_rom(ctrl: Array[Vector2], segs_per_span: int = 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	if ctrl.size() < 2:
		return out
	var n := ctrl.size()
	for i in range(n - 1):
		var p0 := ctrl[maxi(0, i - 1)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(n - 1, i + 2)]
		var steps := segs_per_span if i < n - 2 else segs_per_span + 1
		for s in steps:
			var t := float(s) / float(segs_per_span)
			var t2 := t * t
			var t3 := t2 * t
			var pt := 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(pt)
	return out


static func _point_segment_dist_sq(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return p.distance_squared_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	var proj := a + ab * t
	return p.distance_squared_to(proj)


func _build_splines_and_buckets() -> void:
	# 1. Winding valley river flowing from Northern Pine Uplands waterfall through bridge & millpond to SW exit.
	var river_ctrl: Array[Vector2] = [
		Vector2(-82.0, -258.0),
		Vector2(-82.0, -214.0),
		Vector2(-82.0, -176.0),
		Vector2(-82.0, -156.0),
		Vector2(-76.0, -110.0),
		Vector2(-70.0, -54.0),
		Vector2(-66.0, 6.0),
		Vector2(-80.0, 28.0),
		Vector2(-98.0, 66.0),
		Vector2(-118.0, 120.0),
		Vector2(-134.0, 186.0),
		Vector2(-144.0, 258.0),
	]
	river_spline = _sample_catmull_rom(river_ctrl, 8)
	river_widths.resize(river_spline.size())
	for i in river_spline.size():
		var rp := river_spline[i]
		var hw := 9.2
		if rp.y < -174.0:
			hw = 5.4
		elif rp.y < -148.0:
			# Plunge pool widens naturally below Northern Waterfall Cascade.
			var p_t := 1.0 - clampf(absf(rp.y - (-159.0)) / 18.0, 0.0, 1.0)
			hw = lerpf(8.5, 13.5, p_t)
		else:
			# Serene wide millpond basin around (-80, +28) for swimming & fishing jetty.
			var mp_d := rp.distance_to(MILLPOND_CENTER)
			var mp_t := 1.0 - _smoothstep(8.0, 28.0, mp_d)
			hw = lerpf(9.4, 15.6, mp_t)
			# Narrow gently right under the 3-arch bridge for crisp masonry spans.
			var br_d := rp.distance_to(BRIDGE_CENTER)
			var br_t := 1.0 - _smoothstep(4.0, 16.0, br_d)
			hw = lerpf(hw, 9.0, br_t)
		river_widths[i] = hw

	_river_buckets.clear()
	for i in range(river_spline.size() - 1):
		var a := river_spline[i]
		var b := river_spline[i + 1]
		var pad := maxf(river_widths[i], river_widths[i + 1]) + 18.0
		_insert_bucket_segment(_river_buckets, i, a, b, pad)

	# 2. Six organic curved Catmull-Rom roads linking all districts logically across the 512 m shire.
	var road_defs: Array[Dictionary] = [
		{
			"id": "west_bridge_mill",
			"kind": 1,
			"hw": 3.3,
			"pts": [
				Vector2(0.0, 0.0), Vector2(-24.0, 2.0), Vector2(-46.0, 5.0),
				Vector2(-66.0, 6.0), Vector2(-88.0, 9.0), Vector2(-104.0, 24.0),
				Vector2(-148.0, 38.0), Vector2(-204.0, 48.0), Vector2(-254.0, 56.0),
			],
		},
		{
			"id": "east_caravan_highroad",
			"kind": 1,
			"hw": 3.5,
			"pts": [
				Vector2(0.0, 0.0), Vector2(28.0, -2.0), Vector2(64.0, -6.0),
				Vector2(96.0, -6.0), Vector2(142.0, -11.0), Vector2(198.0, -16.0),
				Vector2(254.0, -18.0),
			],
		},
		{
			"id": "north_quarry_road",
			"kind": 1,
			"hw": 3.0,
			"pts": [
				Vector2(0.0, 0.0), Vector2(0.0, -26.0), Vector2(5.0, -66.0),
				Vector2(-2.0, -108.0), Vector2(12.0, -148.0), Vector2(18.0, -206.0),
			],
		},
		{
			"id": "south_watchtower_switchback",
			"kind": 2,
			"hw": 2.6,
			"pts": [
				Vector2(0.0, 0.0), Vector2(6.0, 24.0), Vector2(4.0, 60.0),
				Vector2(-6.0, 96.0), Vector2(-14.0, 126.0), Vector2(-46.0, 138.0),
				Vector2(-66.0, 156.0), Vector2(-56.0, 174.0), Vector2(-42.0, 172.0),
			],
		},
		{
			"id": "east_farmland_lane",
			"kind": 2,
			"hw": 2.3,
			"pts": [
				Vector2(88.0, -6.0), Vector2(104.0, 12.0), Vector2(124.0, 34.0),
				Vector2(142.0, 64.0), Vector2(146.0, 92.0),
			],
		},
		{
			"id": "deepwood_glade_trail",
			"kind": 2,
			"hw": 2.2,
			"pts": [
				Vector2(4.0, 62.0), Vector2(44.0, 88.0), Vector2(92.0, 120.0),
				Vector2(128.0, 146.0),
			],
		},
	]

	road_splines.clear()
	_road_segments.clear()
	_road_buckets.clear()
	for rdef: Dictionary in road_defs:
		var ctrl: Array[Vector2] = []
		for p_v: Variant in (rdef["pts"] as Array):
			ctrl.append(p_v as Vector2)
		var poly := _sample_catmull_rom(ctrl, 8)
		road_splines[String(rdef["id"])] = poly
		var kind := int(rdef["kind"])
		var hw := float(rdef["hw"])
		for i in range(poly.size() - 1):
			var seg_idx := _road_segments.size()
			var a := poly[i]
			var b := poly[i + 1]
			_road_segments.append({"a": a, "b": b, "hw": hw, "kind": kind})
			_insert_bucket_segment(_road_buckets, seg_idx, a, b, hw + 6.0)


static func _bucket_coord(v: float) -> int:
	return clampi(int(floor((v + 256.0) / 32.0)), 0, 15)


func _insert_bucket_segment(buckets: Dictionary, seg_idx: int, a: Vector2, b: Vector2, pad: float) -> void:
	var x0 := _bucket_coord(minf(a.x, b.x) - pad)
	var x1 := _bucket_coord(maxf(a.x, b.x) + pad)
	var z0 := _bucket_coord(minf(a.y, b.y) - pad)
	var z1 := _bucket_coord(maxf(a.y, b.y) + pad)
	for bz in range(z0, z1 + 1):
		for bx in range(x0, x1 + 1):
			var key := bz * 16 + bx
			if not buckets.has(key):
				buckets[key] = PackedInt32Array()
			var arr: PackedInt32Array = buckets[key]
			arr.append(seg_idx)
			buckets[key] = arr


## Queries nearest river centerline signed edge distance (negative inside water channel, positive outside).
func _query_river_info(x: float, z: float) -> Vector2:
	# Returns Vector2(edge_dist, river_half_width)
	var key := _bucket_coord(z) * 16 + _bucket_coord(x)
	if not _river_buckets.has(key):
		return Vector2(999.0, 9.0)
	var p := Vector2(x, z)
	var segs: PackedInt32Array = _river_buckets[key]
	var best_edge := 999.0
	var best_hw := 9.0
	for si in segs:
		var a := river_spline[si]
		var b := river_spline[si + 1]
		var ab := b - a
		var l2 := ab.length_squared()
		var t := clampf((p - a).dot(ab) / maxf(l2, 1e-6), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		var hw := lerpf(river_widths[si], river_widths[si + 1], t)
		var edge := d - hw
		if edge < best_edge:
			best_edge = edge
			best_hw = hw
	return Vector2(best_edge, best_hw)


## Queries nearest road edge distance (negative on road, positive outside) and road kind (1=cobble, 2=dirt).
func _query_road_info(x: float, z: float) -> Vector2:
	var key := _bucket_coord(z) * 16 + _bucket_coord(x)
	if not _road_buckets.has(key):
		return Vector2(999.0, 0.0)
	var p := Vector2(x, z)
	var segs: PackedInt32Array = _road_buckets[key]
	var best_edge := 999.0
	var best_kind := 0.0
	for si in segs:
		var seg: Dictionary = _road_segments[si]
		var d := sqrt(_point_segment_dist_sq(p, seg["a"] as Vector2, seg["b"] as Vector2))
		var edge := d - float(seg["hw"])
		if edge < best_edge:
			best_edge = edge
			best_kind = float(seg["kind"])
	return Vector2(best_edge, best_kind)


# ===================================================================== Analytical Sculpted Heightfield

## Continuous deterministic terrain heightfield across the 512 m x 512 m valley basin.
func sample_height(x: float, z: float) -> float:
	var n_macro := _fbm(x * 0.0065 + 4.1, z * 0.0065 - 2.3, 4, 11) - 0.5
	var n_med := _fbm(x * 0.019 - 7.4, z * 0.019 + 5.2, 3, 29) - 0.5
	var n_fine := _fbm(x * 0.048 + 1.8, z * 0.048 - 9.1, 2, 53) - 0.5

	# 1. Gentle sunlit shire valley baseline sloping softly toward the western river axis.
	var h := 2.45 + n_macro * 4.4 + n_med * 1.45 + n_fine * 0.35

	# 2. Northern Pine Uplands & Quarry Ridge (z < -85 -> climbs smoothly to +13 m .. +22 m).
	var north_t := _smoothstep(-80.0, -215.0, z)
	var north_ridge := (13.8 + n_macro * 5.2 + n_med * 2.1) * north_t
	h += north_ridge

	# Steep stepped granite face right at Northern Waterfall Cliff (z = -176 -> -164 near x = -82).
	var wf_x_t := 1.0 - _smoothstep(18.0, 62.0, absf(x - WATERFALL_CENTER.x))
	var wf_step := _smoothstep(-162.0, -178.0, z)
	h += wf_x_t * wf_step * 4.6

	# Flattened Old Quarry working bench around (+12, -148) backed by a quarried cliff wall north.
	var q_d := Vector2(x - 12.0, z - (-148.0)).length()
	var q_flat := 1.0 - _smoothstep(10.0, 24.0, q_d)
	h = lerpf(h, 12.2, q_flat * 0.88)
	var q_wall := (1.0 - _smoothstep(16.0, 36.0, absf(x - 12.0))) * _smoothstep(-158.0, -172.0, z) * (1.0 - _smoothstep(-188.0, -210.0, z))
	h += q_wall * 6.2

	# 3. East Terraced Farmlands (x > 52, z in [-60, +95] -> gentle 3-step agricultural terraces +3.5..+9.2 m).
	var east_x := _smoothstep(52.0, 198.0, x)
	var east_z := 1.0 - _smoothstep(62.0, 128.0, absf(z - 18.0))
	var raw_terrace := east_x * 6.4
	# Subtle smoothed agricultural contour shelves for golden wheat terraces!
	var step_f := raw_terrace / 1.9
	var step_i := floorf(step_f)
	var step_frac := step_f - step_i
	var stepped := (step_i + _smoothstep(0.32, 0.72, step_frac)) * 1.9
	h += lerpf(raw_terrace, stepped, east_z * 0.68) * (0.45 + 0.55 * east_z)

	# 4. Forested Deepwood Glade & Elder Standing Stones (x > 65, z > 88 -> +7.5..+14.5 m hills).
	var dw_t := _smoothstep(58.0, 138.0, x) * _smoothstep(78.0, 152.0, z)
	h += dw_t * (5.6 + n_macro * 4.2 + n_med * 1.6)
	# Soft mossy glade clearing around Elder Standing Stones (+136, +152) at y ~ +10.4 m.
	var ss_d := Vector2(x - 136.0, z - 152.0).length()
	var ss_t := 1.0 - _smoothstep(13.0, 28.0, ss_d)
	h = lerpf(h, 10.4 + n_fine * 0.25, ss_t * 0.90)

	# 5. Watchtower Crag & Sunken Barrow Cliff (x in [-130, +35], z in [+112, +232] -> dramatic +18..+23.5 m granite massif!).
	var crag_dx := (x - (-44.0)) / 78.0
	var crag_dz := (z - 178.0) / 56.0
	var crag_r := sqrt(crag_dx * crag_dx + crag_dz * crag_dz)
	var crag_mass := 1.0 - _smoothstep(0.28, 1.18, crag_r)
	var crag_peak := pow(crag_mass, 1.15) * (18.8 + n_med * 3.4)
	h += crag_peak

	# Flat summit plateau right at the Ruined Stone Watchtower (-42, +172) at y ~ +20.6 m.
	var wt_d := Vector2(x - (-42.0), z - 172.0).length()
	var wt_t := 1.0 - _smoothstep(10.0, 20.0, wt_d)
	h = lerpf(h, 20.6 + n_fine * 0.18, wt_t * 0.92)

	# Carved recessed cliff shelf for the Sunken Barrow Stone Archway (-14, +136) at y ~ +11.6 m.
	var brw_d := Vector2(x - (-14.0), z - 136.0).length()
	var brw_t := 1.0 - _smoothstep(7.5, 16.5, brw_d)
	h = lerpf(h, 11.6, brw_t * 0.92)

	# 6. Belorgard Crossroads & Village Green Knoll (r < 54 m around (0, 0), gentle sunlit crown +2.7..+3.7 m).
	# Keep inner [-24, +24]^2 smoothly between +2.65 m and +3.65 m so all village plazas, waystones & stations
	# sit cleanly above the floodplain with natural subtle relief (NEVER a sterile flat slab!).
	var vil_r := Vector2(x, z).length()
	var vil_t := 1.0 - _smoothstep(24.0, 56.0, vil_r)
	var knoll := 3.35 - (vil_r * vil_r) * 0.00055 + n_med * 0.36 + n_fine * 0.12
	h = lerpf(h, knoll, vil_t)

	# 7. West rolling hills past the river (x < -120 -> climbs gently into western pine slopes +7..+16 m).
	var west_t := _smoothstep(-115.0, -238.0, x)
	h += west_t * (10.5 + n_macro * 5.0 + n_med * 1.8)

	# 8. River & Millpond Hydrology Carving (carves continuous riverbed & gentle gravel banks).
	var rinfo := _query_river_info(x, z)
	var r_edge := rinfo.x
	var r_hw := rinfo.y
	if r_edge < 18.0:
		if z < -176.0:
			# Upper mountain stream above Northern Waterfall Cliff.
			var up_t := 1.0 - _smoothstep(-2.0, 8.0, r_edge)
			h = lerpf(h, 10.2 + n_fine * 0.2, up_t * 0.85)
		elif z < -162.0:
			# Steep rocky waterfall cascade drop from +10.2 m down into plunge pool (-3.6 m)!
			var drop_frac := _smoothstep(-176.0, -163.0, z)
			var target_y := lerpf(10.2, -3.6, drop_frac)
			var chan_t := 1.0 - _smoothstep(-1.5, 9.0, r_edge)
			h = lerpf(h, target_y, chan_t)
		else:
			# Main valley river channel & deep millpond basin!
			var mp_d := Vector2(x - MILLPOND_CENTER.x, z - MILLPOND_CENTER.y).length()
			var mp_boost := 1.0 - _smoothstep(8.0, 26.0, mp_d)
			var bed_y := lerpf(-3.75, -4.30, mp_boost)
			# Smooth curved river cross-section from channel bed up to meadow banks.
			var bank_t := _smoothstep(-r_hw * 0.45, 13.5, r_edge)
			var channel_h := lerpf(bed_y, h, bank_t)
			# Keep bridge approach embankments cleanly aligned to BRIDGE_END_Y (~1.75 m) at x=-80.5 & x=-51.5!
			var br_z_t := 1.0 - _smoothstep(3.5, 9.5, absf(z - BRIDGE_CENTER.y))
			var br_abut_l := 1.0 - _smoothstep(2.5, 8.5, absf(x - (BRIDGE_CENTER.x - BRIDGE_HALF_LEN)))
			var br_abut_r := 1.0 - _smoothstep(2.5, 8.5, absf(x - (BRIDGE_CENTER.x + BRIDGE_HALF_LEN)))
			var abut_t := br_z_t * maxf(br_abut_l, br_abut_r)
			h = lerpf(channel_h, BRIDGE_END_Y, abut_t * 0.90)

	# 9. Gentle perimeter foothill rise near playable edges (except East Caravan Pass & SW River Exit).
	var edge_d := maxf(absf(x), absf(z))
	var rim_t := _smoothstep(224.0, 256.0, edge_d)
	if rim_t > 0.001:
		var pass_e := _smoothstep(180.0, 230.0, x) * (1.0 - _smoothstep(18.0, 52.0, absf(z - (-18.0))))
		var pass_sw := _smoothstep(180.0, 230.0, z) * (1.0 - _smoothstep(18.0, 48.0, absf(x - (-144.0))))
		var pass_cut := maxf(pass_e, pass_sw)
		h += rim_t * (1.0 - pass_cut) * (6.5 + n_macro * 4.5)

	return h


## Returns analytical height extended seamlessly out to the 2 km ([-1024, +1024]^2) ringed mountain horizon!
func sample_vista_height(x: float, z: float) -> float:
	var edge_d := maxf(absf(x), absf(z))
	if edge_d <= PLAYABLE_HALF_EXTENT + 0.01:
		return sample_height(clampf(x, -PLAYABLE_HALF_EXTENT, PLAYABLE_HALF_EXTENT), clampf(z, -PLAYABLE_HALF_EXTENT, PLAYABLE_HALF_EXTENT))

	# Exact border height at perimeter projection so ring 0 has ZERO seam!
	var cx := clampf(x, -PLAYABLE_HALF_EXTENT, PLAYABLE_HALF_EXTENT)
	var cz := clampf(z, -PLAYABLE_HALF_EXTENT, PLAYABLE_HALF_EXTENT)
	var border_h := sample_height(cx, cz)

	var out_d := edge_d - PLAYABLE_HALF_EXTENT  # 0 .. 768 m
	var foothill_t := _smoothstep(0.0, 260.0, out_d)
	var alpine_t := _smoothstep(180.0, 720.0, out_d)

	# Ridged alpine mountain peaks ringing all 4 cardinal horizons!
	var r1 := 1.0 - absf(_fbm(x * 0.0022 + 3.7, z * 0.0022 - 1.9, 4, 97) * 2.0 - 1.0)
	var r2 := 1.0 - absf(_fbm(x * 0.0052 - 5.1, z * 0.0052 + 8.3, 3, 131) * 2.0 - 1.0)
	var ridged := pow(clampf(r1, 0.0, 1.0), 1.45) * 145.0 + pow(clampf(r2, 0.0, 1.0), 1.6) * 48.0
	var foothills := (22.0 + _fbm(x * 0.0045, z * 0.0045, 3, 73) * 38.0) * foothill_t

	# Natural low mountain passes along the East Caravan Highroad and Southwest River Gorge.
	var dir_e := _smoothstep(220.0, 340.0, x) * (1.0 - _smoothstep(38.0, 145.0, absf(z - (-24.0))))
	var dir_sw := _smoothstep(220.0, 340.0, z) * (1.0 - _smoothstep(36.0, 130.0, absf(x - (-158.0))))
	var pass_att := 1.0 - clampf(maxf(dir_e * 0.72, dir_sw * 0.85), 0.0, 0.88)

	return border_h + (foothills + alpine_t * (55.0 + ridged)) * pass_att


## Fast terrain grid lookup (matches HeightMapShape3D and visual mesh vertices cleanly).
func sample_grid_height(x: float, z: float) -> float:
	if voxel_field != null:
		return voxel_field.height_at(x, z)
	if height_grid.is_empty():
		return sample_height(x, z)
	var fx := clampf((x + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS) - 0.0001)
	var fz := clampf((z + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS) - 0.0001)
	var ix := int(floor(fx))
	var iz := int(floor(fz))
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var row0 := iz * GRID_VERTS
	var row1 := (iz + 1) * GRID_VERTS
	var h00 := height_grid[row0 + ix]
	var h10 := height_grid[row0 + ix + 1]
	var h01 := height_grid[row1 + ix]
	var h11 := height_grid[row1 + ix + 1]
	# Match standard quad diagonal split for tight agreement with HeightMapShape3D raycasts!
	if tx + tz <= 1.0:
		return h00 + tx * (h10 - h00) + tz * (h01 - h00)
	return h11 + (1.0 - tx) * (h01 - h11) + (1.0 - tz) * (h10 - h11)


## Returns bridge deck elevation when (x, z) lies on the walkable 3-Arch Stone Bridge, else -INF.
func sample_bridge_deck_y(x: float, z: float) -> float:
	var dx := absf(x - BRIDGE_CENTER.x)
	var dz := absf(z - BRIDGE_CENTER.y)
	if dx > BRIDGE_HALF_LEN or dz > BRIDGE_HALF_W:
		return -INF
	var u := clampf(dx / BRIDGE_HALF_LEN, 0.0, 1.0)
	# Smooth arched deck camber matching the solid bridge deck colliders.
	var arch := cos(u * PI * 0.5)
	return lerpf(BRIDGE_END_Y, BRIDGE_CROWN_Y, arch * arch)


## Authoritative walkable ground elevation at (x, z), accounting for the 3-Arch Stone Bridge deck.
func ground_y_at(x: float, z: float) -> float:
	var br_y := sample_bridge_deck_y(x, z)
	var terr_y := sample_grid_height(x, z)
	if is_finite(br_y):
		return maxf(br_y, terr_y)
	return terr_y


## Finite-difference smooth terrain normal (interpolated from shared border-safe normal grid when prepared).
func sample_normal(x: float, z: float) -> Vector3:
	if not normal_grid.is_empty():
		var fx := clampf((x + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS) - 0.0001)
		var fz := clampf((z + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS) - 0.0001)
		var ix := int(floor(fx))
		var iz := int(floor(fz))
		var tx := fx - float(ix)
		var tz := fz - float(iz)
		var r0 := iz * GRID_VERTS
		var r1 := (iz + 1) * GRID_VERTS
		var n0 := normal_grid[r0 + ix].lerp(normal_grid[r0 + ix + 1], tx)
		var n1 := normal_grid[r1 + ix].lerp(normal_grid[r1 + ix + 1], tx)
		var n := n0.lerp(n1, tz)
		return n.normalized() if n.length_squared() > 1e-6 else Vector3.UP
	const EPS := 1.0
	var hl := sample_height(x - EPS, z)
	var hr := sample_height(x + EPS, z)
	var hd := sample_height(x, z - EPS)
	var hu := sample_height(x, z + EPS)
	return Vector3(hl - hr, 2.0 * EPS, hd - hu).normalized()


func _precompute_terrain_grid() -> void:
	var total := GRID_VERTS * GRID_VERTS
	height_grid.resize(total)
	normal_grid.resize(total)
	river_dist_grid.resize(total)
	road_dist_grid.resize(total)
	road_kind_grid.resize(total)

	min_height = 1e9
	max_height = -1e9

	for iz in GRID_VERTS:
		var wz := -PLAYABLE_HALF_EXTENT + float(iz) * CELL_SIZE
		var row := iz * GRID_VERTS
		for ix in GRID_VERTS:
			var wx := -PLAYABLE_HALF_EXTENT + float(ix) * CELL_SIZE
			var h := sample_height(wx, wz)
			var idx := row + ix
			height_grid[idx] = h
			if h < min_height:
				min_height = h
			if h > max_height:
				max_height = h
			var rinfo := _query_river_info(wx, wz)
			river_dist_grid[idx] = rinfo.x
			var rdinfo := _query_road_info(wx, wz)
			road_dist_grid[idx] = rdinfo.x
			road_kind_grid[idx] = int(rdinfo.y)

	# Compute smooth central-difference normals ONCE on the shared grid -> ZERO chunk seams!
	for iz in GRID_VERTS:
		var iz_m := maxi(0, iz - 1)
		var iz_p := mini(GRID_VERTS - 1, iz + 1)
		var dz_span := float(iz_p - iz_m) * CELL_SIZE
		var row := iz * GRID_VERTS
		for ix in GRID_VERTS:
			var ix_m := maxi(0, ix - 1)
			var ix_p := mini(GRID_VERTS - 1, ix + 1)
			var dx_span := float(ix_p - ix_m) * CELL_SIZE
			var hl := height_grid[row + ix_m]
			var hr := height_grid[row + ix_p]
			var hd := height_grid[iz_m * GRID_VERTS + ix]
			var hu := height_grid[iz_p * GRID_VERTS + ix]
			normal_grid[row + ix] = Vector3((hl - hr) / dx_span, 1.0, (hd - hu) / dz_span).normalized()


## Computes 6-layer `terrain_splat_organic.gdshader` vertex COLOR weights:
##   r=cobble highroad, g=worn dirt/soil, b=river gravel/sand, a=clover/forest moss/wheat, rem=meadow grass.
func sample_splat_color(x: float, z: float, h: float, r_edge: float, road_edge: float, road_kind: int) -> Color:
	var w_cobble := 0.0
	var w_dirt := 0.0
	var w_gravel := 0.0
	var w_clover := 0.0

	# 1. Riverbed gravel, wet pebbles & sandy banks (+ quarry floor gravel).
	if r_edge < 4.5 or (h < WATER_LEVEL + 1.15 and r_edge < 12.0):
		w_gravel = maxf(w_gravel, 1.0 - _smoothstep(-0.8, 4.2, r_edge))
	var q_d := Vector2(x - 12.0, z - (-148.0)).length()
	if q_d < 20.0:
		w_gravel = maxf(w_gravel, (1.0 - _smoothstep(10.0, 20.0, q_d)) * 0.85)

	# 2. Cobbled highroads, Belorgard Village Crossroads plaza & worn dirt lanes/switchbacks.
	var in_water := r_edge < -0.5 and z > -170.0
	if not in_water:
		if road_edge < 2.2:
			var rt := 1.0 - _smoothstep(-0.6, 1.8, road_edge)
			if road_kind == 1:
				w_cobble = maxf(w_cobble, rt * 0.96)
				# Subtle worn dirt shoulder verge along cobbled highroads!
				w_dirt = maxf(w_dirt, (1.0 - _smoothstep(0.0, 2.8, absf(road_edge - 0.8))) * 0.35)
			elif road_kind == 2:
				w_dirt = maxf(w_dirt, rt * 0.90)

		# Belorgard Crossroads circular cobbled plaza around (0, 0) & village green walking paths.
		var vr := Vector2(x, z).length()
		if vr < 13.5:
			w_cobble = maxf(w_cobble, (1.0 - _smoothstep(6.0, 13.0, vr)) * 0.82)
		# Training Yard packed-dirt sparring ring at (+34, +16).
		var ty_d := Vector2(x - 34.0, z - 16.0).length()
		if ty_d < 8.5:
			w_dirt = maxf(w_dirt, (1.0 - _smoothstep(5.5, 8.5, ty_d)) * 0.88)

	# 3. Forest moss (Deepwood + Northern Pine Uplands + West Woods) and golden wheat terraces (East Farmlands).
	var moss_dw := _smoothstep(58.0, 108.0, x) * _smoothstep(74.0, 122.0, z)
	var moss_n := _smoothstep(-85.0, -140.0, z)
	var moss_w := _smoothstep(-115.0, -165.0, x)
	var farm_strip := 0.0
	if x > 74.0 and x < 176.0 and z > 10.0 and z < 84.0:
		farm_strip = 0.72
		w_dirt = maxf(w_dirt, 0.22 * (1.0 - _smoothstep(0.0, 3.0, absf(fposmod(x, 34.0) - 17.0))))
	w_clover = clampf(maxf(maxf(moss_dw * 0.82, moss_n * 0.68), maxf(moss_w * 0.60, farm_strip)), 0.0, 0.92)

	# Normalize so explicit sum never exceeds 1.0 (leaving sunlit meadow grass as remainder!).
	var prio := w_cobble + w_gravel
	if prio > 0.01:
		var att := clampf(1.0 - prio, 0.0, 1.0)
		w_dirt *= att
		w_clover *= att
	var total := w_cobble + w_dirt + w_gravel + w_clover
	if total > 1.0:
		var inv := 1.0 / total
		w_cobble *= inv
		w_dirt *= inv
		w_gravel *= inv
		w_clover *= inv
	return Color(w_cobble, w_dirt, w_gravel, w_clover)


## Biome query callback for `OrganicFoliageScatter.populate_region(...)`.
func sample_biome(x: float, z: float) -> Dictionary:
	var fx := clampf((x + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS))
	var fz := clampf((z + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS))
	var ix := clampi(int(round(fx)), 0, GRID_VERTS - 1)
	var iz := clampi(int(round(fz)), 0, GRID_VERTS - 1)
	var gidx := iz * GRID_VERTS + ix
	var r_edge := river_dist_grid[gidx] if not river_dist_grid.is_empty() else 99.0
	var rd_edge := road_dist_grid[gidx] if not road_dist_grid.is_empty() else 99.0
	var h := height_grid[gidx] if not height_grid.is_empty() else sample_height(x, z)

	var road_clear := rd_edge > 1.8 and r_edge > 0.4
	var bldg_clear := _is_building_clear(x, z)

	# Keep inner Belorgard Village Green core (-22..+22) uncluttered so square, waystones & stations breathe!
	var vil_r := Vector2(x, z).length()
	if vil_r < 22.0:
		road_clear = false
	# Keep Training Yard, Wheat Field strips, Quarry floor & Standing Stone inner circle clear of trees.
	var in_training := Vector2(x - 34.0, z - 16.0).length() < 10.5
	var in_wheat := x > 74.0 and x < 176.0 and z > 22.0 and z < 84.0
	var in_quarry := Vector2(x - 12.0, z - (-148.0)).length() < 19.0
	var in_stone_ring := Vector2(x - 136.0, z - 152.0).length() < 18.0
	if in_training or in_wheat or in_quarry:
		bldg_clear = false

	var grass_w := 0.88
	var flower_w := 0.52
	var forest_w := 0.14
	var reed_w := 0.0
	var rock_w := 0.10
	var tree_sp := "oak"

	# Riverbank & Millpond lush willow groves and shoreline reeds.
	if r_edge >= -0.4 and r_edge < 4.5 and z > -165.0:
		reed_w = 0.92
		flower_w = 0.42
		forest_w = 0.0
	elif r_edge >= 4.5 and r_edge < 18.0 and z > -160.0:
		forest_w = 0.56
		tree_sp = "willow"
		flower_w = 0.65

	# Northern Pine Uplands.
	if z < -92.0:
		var nt := _smoothstep(-92.0, -145.0, z)
		forest_w = maxf(forest_w, lerpf(0.32, 0.86, nt))
		rock_w = maxf(rock_w, lerpf(0.24, 0.72, nt))
		grass_w = lerpf(0.75, 0.42, nt)
		flower_w = lerpf(0.35, 0.14, nt)
		tree_sp = "spruce" if (h > 15.5 or _hash2(ix, iz, seed_val + 7) > 0.62) else "pine"

	# Deepwood Glade (SE oak & spruce ancient forest surrounding the Elder Standing Stones!).
	if x > 62.0 and z > 88.0:
		var dt := _smoothstep(62.0, 108.0, x) * _smoothstep(88.0, 128.0, z)
		if in_stone_ring:
			forest_w = 0.0
			grass_w = 0.85
			flower_w = 0.78
		else:
			forest_w = maxf(forest_w, lerpf(0.35, 0.90, dt))
			grass_w = lerpf(0.72, 0.46, dt)
			flower_w = lerpf(0.45, 0.25, dt)
			rock_w = maxf(rock_w, 0.28 * dt)
			tree_sp = "spruce" if _hash2(ix, iz, seed_val + 19) > 0.56 else "oak"

	# Watchtower Crag southern granite slopes.
	if z > 112.0 and x < 34.0 and x > -128.0:
		var wt_t := _smoothstep(112.0, 152.0, z)
		rock_w = maxf(rock_w, lerpf(0.35, 0.82, wt_t))
		forest_w = maxf(forest_w, 0.44 * wt_t)
		grass_w = lerpf(0.78, 0.45, wt_t)
		tree_sp = "pine"
		# Keep summit watchtower courtyard clear of trees so sightlines stay commanding!
		if Vector2(x - (-42.0), z - 172.0).length() < 18.0:
			forest_w = 0.0
			rock_w = 0.12

	# West woods beyond the river.
	if x < -124.0:
		var wwt := _smoothstep(-124.0, -172.0, x)
		forest_w = maxf(forest_w, lerpf(0.36, 0.82, wwt))
		tree_sp = "oak" if z > -40.0 else "pine"

	# East Apple/Oak Orchard rows (x in [72, 128], z in [-46, -12]).
	if x > 72.0 and x < 128.0 and z > -46.0 and z < -12.0:
		forest_w = 0.52
		tree_sp = "oak"
		flower_w = 0.82
		grass_w = 0.94

	# Keep outer village belt (r in [22, 54]) open and pastoral with meadow wildflowers and sparse shade oaks.
	if vil_r >= 22.0 and vil_r < 54.0:
		forest_w = minf(forest_w, 0.14)
		flower_w = 0.78
		grass_w = 0.92
		rock_w = 0.06

	return {
		"grass_weight": grass_w,
		"flower_weight": flower_w,
		"forest_weight": forest_w,
		"reed_weight": reed_w,
		"rock_weight": rock_w,
		"tree_species": tree_sp,
		"road_clear": road_clear,
		"building_clear": bldg_clear,
	}


func _register_clearance_rect(cx: float, cz: float, hx: float, hz: float) -> void:
	clearance_rects.append({"cx": cx, "cz": cz, "hx": hx, "hz": hz})


func _register_clearance_circle(cx: float, cz: float, r: float) -> void:
	clearance_circles.append({"cx": cx, "cz": cz, "r2": r * r})


func _is_building_clear(x: float, z: float) -> bool:
	for rc: Dictionary in clearance_rects:
		if absf(x - float(rc["cx"])) < float(rc["hx"]) and absf(z - float(rc["cz"])) < float(rc["hz"]):
			return false
	for cc: Dictionary in clearance_circles:
		var dx := x - float(cc["cx"])
		var dz := z - float(cc["cz"])
		if dx * dx + dz * dz < float(cc["r2"]):
			return false
	return true


# ===================================================================== Landmarks, Districts & Phase 6B Combat Anchors

func _populate_landmarks_and_anchors() -> void:
	var g := func(x: float, z: float) -> Vector3:
		return Vector3(x, ground_y_at(x, z), z)

	landmarks = {
		"village_center": g.call(0.0, 0.0),
		"belorgard_crossroads": g.call(0.0, 0.0),
		"market_cross": g.call(-6.0, -22.0),
		"tavern": g.call(-28.0, -24.0),
		"tavern_door": g.call(-14.5, -14.5),
		"smithy": g.call(22.0, 16.0),
		"training_yard": g.call(34.0, 16.0),
		"granary": g.call(28.0, -26.0),
		"village_well": g.call(-8.5, 6.5),
		"stone_bridge": Vector3(BRIDGE_CENTER.x, BRIDGE_CROWN_Y, BRIDGE_CENTER.y),
		"watermill": g.call(-102.0, 26.0),
		"millpond_water": Vector3(MILLPOND_CENTER.x, WATER_LEVEL, MILLPOND_CENTER.y),
		"fishing_jetty": g.call(-66.0, 29.0),
		"waterfall_cascade": g.call(WATERFALL_CENTER.x, WATERFALL_CENTER.y),
		"old_quarry": g.call(12.0, -148.0),
		"farmland_barn": g.call(112.0, 18.0),
		"wayside_shrine": g.call(88.0, -6.0),
		"wheat_terraces": g.call(136.0, 48.0),
		"standing_stones": g.call(136.0, 152.0),
		"watchtower_crag": g.call(-42.0, 172.0),
		"sunken_barrow": g.call(-14.0, 136.0),
	}

	# Exact ground-snapped combat & wildlife anchors for Phase 6B!
	combat_anchors = {
		"village_training_yard": {
			"district": "Belorgard Village",
			"center": g.call(34.0, 16.0),
			"duelist_pos": g.call(35.5, 16.0),
			"radius": 8.0,
			"faction": "hearthguard_spar",
		},
		"watchtower_bandit_camp": {
			"district": "Watchtower Crag",
			"center": g.call(-42.0, 172.0),
			"patrol_points": [
				g.call(-42.0, 164.0),
				g.call(-34.0, 172.0),
				g.call(-48.0, 178.0),
			],
			"radius": 18.0,
			"faction": "crag_bandits",
		},
		"deepwood_wolf_pack": {
			"district": "Deepwood Glade",
			# 4 m back along the trail from (108, 136): 26 m from the fallen-tree detour and from the standing
			# stones, so the road_vignettes spacing rule (25 m near a settlement) holds on the Deepwood trail.
			"center": g.call(105.0, 133.3),
			"patrol_points": [
				g.call(98.0, 130.0),
				g.call(114.0, 142.0),
				g.call(106.0, 152.0),
			],
			"radius": 24.0,
			"faction": "deepwood_wolves",
		},
		"woodland_stags": {
			"district": "Deepwood Glade",
			"center": g.call(158.0, 108.0),
			"patrol_points": [
				g.call(150.0, 98.0),
				g.call(168.0, 114.0),
				g.call(148.0, 122.0),
			],
			"radius": 28.0,
			"faction": "woodland_deer",
		},
	}

	npc_spawns = [
		g.call(-4.0, -4.0),
		g.call(5.0, -6.0),
		g.call(-12.0, -11.0),
		g.call(14.0, -12.0),
		g.call(12.0, 10.0),
	]

	shrines = [
		landmarks["wayside_shrine"] as Vector3,
		landmarks["standing_stones"] as Vector3,
	]


## Resolves the human-readable valley district name for any world position.
func get_district_at(pos: Vector3) -> String:
	var x := pos.x
	var z := pos.z
	if Vector2(x, z).length() <= 54.0:
		return "Belorgard Village"
	if Vector2(x - (-42.0), z - 172.0).length() <= 62.0 or Vector2(x - (-14.0), z - 136.0).length() <= 36.0:
		return "Watchtower Crag & Sunken Barrow"
	if x >= 62.0 and z >= 90.0:
		return "Deepwood Glade & Standing Stones"
	if z <= -95.0:
		return "Northern Pine Uplands & Quarry"
	if x <= -52.0 and x >= -154.0 and z > -150.0 and z < 150.0:
		return "West River Bend & Watermill"
	if x >= 52.0 and z > -60.0 and z < 95.0:
		return "East Terraced Farmlands"
	return "Belorgard Valley"


# ===================================================================== Chunked Smooth Terrain & Collision

## Builds 4x4 = 16 seamless PBR terrain chunks (16 draw calls total!) bound to `terrain_splat_organic.gdshader`.
func build_terrain_chunks(parent: Node3D) -> Dictionary:
	var terrain_mat := _PropMats.create_terrain_material(WATER_LEVEL)
	var chunk_count := 0
	var tri_count := 0

	for cz in CHUNK_GRID:
		for cx in CHUNK_GRID:
			var x0 := cx * CELLS_PER_CHUNK
			var z0 := cz * CELLS_PER_CHUNK
			var side := CELLS_PER_CHUNK + 1  # 65
			var vcount := side * side

			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var uvs := PackedVector2Array()
			var colors := PackedColorArray()
			verts.resize(vcount)
			normals.resize(vcount)
			uvs.resize(vcount)
			colors.resize(vcount)

			for lz in side:
				var gz := z0 + lz
				var wz := -PLAYABLE_HALF_EXTENT + float(gz) * CELL_SIZE
				var grow := gz * GRID_VERTS
				var lrow := lz * side
				for lx in side:
					var gx := x0 + lx
					var wx := -PLAYABLE_HALF_EXTENT + float(gx) * CELL_SIZE
					var gidx := grow + gx
					var lidx := lrow + lx
					var h := height_grid[gidx]
					verts[lidx] = Vector3(wx, h, wz)
					normals[lidx] = normal_grid[gidx]
					uvs[lidx] = Vector2(float(gx) / float(GRID_CELLS), float(gz) / float(GRID_CELLS))
					colors[lidx] = sample_splat_color(
						wx, wz, h,
						river_dist_grid[gidx],
						road_dist_grid[gidx],
						int(road_kind_grid[gidx])
					)

			var indices := PackedInt32Array()
			indices.resize(CELLS_PER_CHUNK * CELLS_PER_CHUNK * 6)
			var k := 0
			for lz in CELLS_PER_CHUNK:
				var r0 := lz * side
				var r1 := (lz + 1) * side
				for lx in CELLS_PER_CHUNK:
					var a := r0 + lx
					var b := r0 + lx + 1
					var c := r1 + lx
					var d := r1 + lx + 1
					# Clockwise upward-facing winding matching sample_grid_height diagonal!
					indices[k] = a
					indices[k + 1] = b
					indices[k + 2] = c
					indices[k + 3] = b
					indices[k + 4] = d
					indices[k + 5] = c
					k += 6

			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TEX_UV] = uvs
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(0, terrain_mat)

			var mi := MeshInstance3D.new()
			mi.name = "TerrainChunk_%d_%d" % [cx, cz]
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(mi)
			chunk_count += 1
			tri_count += CELLS_PER_CHUNK * CELLS_PER_CHUNK * 2

	return {"chunks": chunk_count, "triangles": tri_count, "material": terrain_mat}


## Builds rock-solid continuous HeightMapShape3D physics collision covering the entire 512 m x 512 m basin.
func build_terrain_collision(parent: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "ValleyTerrainCollision"
	body.collision_layer = 1
	body.collision_mask = 0

	var shape := HeightMapShape3D.new()
	var col_cell := CELL_SIZE
	var src := height_grid
	var side := GRID_VERTS
	if voxel_field != null:
		# Voxel ground: a 0.5 m node grid, so a 0.25 m terrace is a short ramp and a cliff is a wall.
		col_cell = 0.5
		side = 1025
		src = voxel_field.collision_heights()
	shape.map_width = side
	shape.map_depth = side
	# Use uniform scale (col_cell, col_cell, col_cell) with heights / col_cell so GodotPhysics & Jolt
	# never complain about non-uniform scale on CollisionShape3D while preserving exact world heights!
	var scaled_h := PackedFloat32Array()
	scaled_h.resize(src.size())
	var inv_s := 1.0 / col_cell
	for i in src.size():
		scaled_h[i] = src[i] * inv_s
	shape.map_data = scaled_h

	var cs := CollisionShape3D.new()
	cs.name = "ValleyHeightMapShape"
	cs.shape = shape
	cs.scale = Vector3(col_cell, col_cell, col_cell)
	body.add_child(cs)

	# Perimeter boundary walls around [-256, +256]^2 so players stay smoothly inside the playable valley.
	var half := PLAYABLE_HALF_EXTENT
	var wall_h := 90.0
	var wall_y := 22.0
	var wt := 2.0
	for spec: Array in [
		[Vector3(-half - wt * 0.5, wall_y, 0.0), Vector3(wt, wall_h, PLAYABLE_SIZE + 2.0 * wt)],
		[Vector3(half + wt * 0.5, wall_y, 0.0), Vector3(wt, wall_h, PLAYABLE_SIZE + 2.0 * wt)],
		[Vector3(0.0, wall_y, -half - wt * 0.5), Vector3(PLAYABLE_SIZE + 2.0 * wt, wall_h, wt)],
		[Vector3(0.0, wall_y, half + wt * 0.5), Vector3(PLAYABLE_SIZE + 2.0 * wt, wall_h, wt)],
	]:
		var wcs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = spec[1] as Vector3
		wcs.shape = box
		wcs.position = spec[0] as Vector3
		body.add_child(wcs)

	parent.add_child(body)
	return body


# ===================================================================== 2 km Ringed Mountain Horizon Vista Skirt

## Builds a sweeping 2,048 m x 2,048 m ringed mountain vista skirt in 1 batched draw call!
## Ring 0 seats seamlessly on the exact +-256 m playable border with zero gaps.
func build_mountain_vista_skirt(parent: Node3D, shared_terrain_mat: Material = null) -> MeshInstance3D:
	var rings: Array[float] = [256.0, 292.0, 352.0, 444.0, 576.0, 740.0, 900.0, VISTA_HALF_EXTENT]
	var segs_per_side := 48
	var ring_pts := segs_per_side * 4

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	for ri in rings.size():
		var half := rings[ri]
		var out_frac := float(ri) / float(rings.size() - 1)
		for si in ring_pts:
			var side := si / segs_per_side
			var step := si % segs_per_side
			var t := float(step) / float(segs_per_side)
			var wx := 0.0
			var wz := 0.0
			match side:
				0: # North edge (-Z, West -> East)
					wx = lerpf(-half, half, t)
					wz = -half
				1: # East edge (+X, North -> South)
					wx = half
					wz = lerpf(-half, half, t)
				2: # South edge (+Z, East -> West)
					wx = lerpf(half, -half, t)
					wz = half
				_: # West edge (-X, South -> North)
					wx = -half
					wz = lerpf(half, -half, t)

			var h := sample_vista_height(wx, wz)
			var n: Vector3
			if ri == 0:
				n = sample_normal(wx, wz)
			else:
				const VEPS := 6.0
				var hl := sample_vista_height(wx - VEPS, wz)
				var hr := sample_vista_height(wx + VEPS, wz)
				var hd := sample_vista_height(wx, wz - VEPS)
				var hu := sample_vista_height(wx, wz + VEPS)
				n = Vector3(hl - hr, 2.0 * VEPS, hd - hu).normalized()

			# Forest moss foothills transitioning into misty rocky alpine peaks.
			var moss_w := clampf(0.35 + out_frac * 0.55, 0.0, 0.90)
			verts.append(Vector3(wx, h, wz))
			normals.append(n)
			uvs.append(Vector2((wx + VISTA_HALF_EXTENT) / (2.0 * VISTA_HALF_EXTENT), (wz + VISTA_HALF_EXTENT) / (2.0 * VISTA_HALF_EXTENT)))
			colors.append(Color(0.0, 0.0, 0.0, moss_w))

	for ri in range(rings.size() - 1):
		var base0 := ri * ring_pts
		var base1 := (ri + 1) * ring_pts
		for si in ring_pts:
			var si_next := (si + 1) % ring_pts
			var a := base0 + si
			var b := base0 + si_next
			var c := base1 + si
			var d := base1 + si_next
			# Upward-facing winding around clockwise perimeter loop.
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := shared_terrain_mat if shared_terrain_mat != null else _PropMats.create_terrain_material(WATER_LEVEL)
	mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.name = "MountainHorizonVista2km"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ===================================================================== Curved River & Waterfall Cascade Ribbon

## Builds the continuous curved river ribbon + Northern Waterfall Cascade in 1 draw call
## bound to `river_water_organic.gdshader` with COLOR.r bank-foam and COLOR.g rapids/waterfall churn!
func build_river_water_mesh(parent: Node3D) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	const CROSS_SEGS := 6
	var dist_accum := 0.0
	var n_pts := river_spline.size()

	for i in n_pts:
		var p := river_spline[i]
		if i > 0:
			dist_accum += p.distance_to(river_spline[i - 1])
		var p_prev := river_spline[maxi(0, i - 1)]
		var p_next := river_spline[mini(n_pts - 1, i + 1)]
		var tang := (p_next - p_prev).normalized()
		var side := Vector2(-tang.y, tang.x)
		var hw := river_widths[i] + 1.8  # Extend cleanly into carved banks (zero water edge gaps!)

		# Compute surface elevation & whitewater churn along river + Northern Waterfall Cascade!
		var wy := WATER_LEVEL
		var churn := 0.0
		var n_dir := Vector3.UP
		if p.y < -176.0:
			wy = 10.95
			churn = 0.25
		elif p.y < -162.0:
			var drop_t := _smoothstep(-176.0, -162.5, p.y)
			wy = lerpf(10.95, WATER_LEVEL, drop_t)
			churn = 1.0
			n_dir = Vector3(0.0, 0.55, 0.835).normalized()
		elif p.y < -148.0:
			# Foaming plunge pool below waterfall!
			churn = (1.0 - _smoothstep(-162.0, -148.0, p.y)) * 0.88
		elif p.distance_to(BRIDGE_CENTER) < 18.0:
			churn = 0.20

		for j in range(CROSS_SEGS + 1):
			var u := float(j) / float(CROSS_SEGS)  # 0..1 bank-to-bank
			var lat := (u * 2.0 - 1.0) * hw
			var wp := p + side * lat
			var bank_prox := clampf(pow(absf(u * 2.0 - 1.0), 1.65), 0.0, 1.0)
			verts.append(Vector3(wp.x, wy, wp.y))
			normals.append(n_dir)
			uvs.append(Vector2(u, dist_accum * 0.08))
			colors.append(Color(bank_prox, churn, 0.0, 1.0))

	var stride := CROSS_SEGS + 1
	for i in range(n_pts - 1):
		var r0 := i * stride
		var r1 := (i + 1) * stride
		for j in CROSS_SEGS:
			var a := r0 + j
			var b := r0 + j + 1
			var c := r1 + j
			var d := r1 + j + 1
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var base_mat := _PropMats.get_material("river_water") as ShaderMaterial
	var river_mat := base_mat.duplicate() as ShaderMaterial
	river_mat.set_shader_parameter(&"use_vertex_churn_channel", 1.0)
	mesh.surface_set_material(0, river_mat)

	var mi := MeshInstance3D.new()
	mi.name = "ValleyRiverWaterRibbon"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ===================================================================== Handcrafted Batched Medieval Architecture

func _min_corner_y(cx: float, cz: float, hx: float, hz: float) -> float:
	var m := ground_y_at(cx, cz)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			m = minf(m, sample_grid_height(cx + sx * hx, cz + sz * hz))
	return m


func _max_corner_y(cx: float, cz: float, hx: float, hz: float) -> float:
	var m := ground_y_at(cx, cz)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			m = maxf(m, sample_grid_height(cx + sx * hx, cz + sz * hz))
	return m


func _add_col_box(col_body: StaticBody3D, pos: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	if col_body == null:
		return
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	col_body.add_child(cs)


## Adds a recessed mullioned medieval casement window with proud oak casing, projecting sill,
## cross-mullion bars, and optional hinged wooden shutters — ZERO flat glowing yellow stickers!
func _add_mullioned_window(
	b: _MaterialBatcher,
	glow_b: _MaterialBatcher,
	xf: Transform3D,
	local_pos: Vector3,
	wall_yaw: float,
	win_w: float = 0.96,
	win_h: float = 1.08,
	add_shutters: bool = true
) -> void:
	var wxf := xf * Transform3D(Basis(Vector3.UP, wall_yaw), local_pos)
	var hw := win_w * 0.5
	var hh := win_h * 0.5

	# 1. Recessed soft-amber leaded glass pane seated snugly behind the proud timber surround.
	glow_b.add_box_xf("window_glow", wxf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.025)), Vector3(win_w - 0.14, win_h - 0.14, 0.05), Color(0.92, 0.74, 0.44), 1.0)

	# 2. Proud dark-oak outer window surround (top lintel, projecting sill, left & right jambs).
	b.add_box_xf("dark_beam", wxf * Transform3D(Basis.IDENTITY, Vector3(0.0, hh + 0.06, 0.085)), Vector3(win_w + 0.28, 0.15, 0.19), Color.WHITE, 0.88)
	b.add_box_xf("dressed_ashlar", wxf * Transform3D(Basis.IDENTITY, Vector3(0.0, -hh - 0.06, 0.105)), Vector3(win_w + 0.24, 0.13, 0.23), Color(0.95, 0.92, 0.86), 0.78)
	for sx: float in [-1.0, 1.0]:
		b.add_box_xf("dark_beam", wxf * Transform3D(Basis.IDENTITY, Vector3(sx * hw, 0.0, 0.075)), Vector3(0.13, win_h + 0.04, 0.16), Color.WHITE, 0.84)

	# 3. Cross-mullion bars (vertical center mullion + horizontal transom) proud of the glass.
	b.add_box_xf("dark_beam", wxf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.068)), Vector3(0.07, win_h - 0.08, 0.09), Color.WHITE, 0.90)
	b.add_box_xf("dark_beam", wxf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, 0.068)), Vector3(win_w - 0.08, 0.07, 0.09), Color.WHITE, 0.90)

	# 4. Open hinged timber side shutters with forged-iron strap hinges.
	if add_shutters:
		var sh_w := win_w * 0.44
		var sh_h := win_h - 0.04
		for sx: float in [-1.0, 1.0]:
			var sh_xf := wxf * Transform3D(Basis(Vector3.UP, -sx * 0.16), Vector3(sx * (hw + sh_w * 0.5 + 0.07), 0.0, 0.085))
			b.add_box_xf("oak_timber", sh_xf, Vector3(sh_w, sh_h, 0.08), Color(0.84, 0.76, 0.66), 0.76)
			for hy: float in [-sh_h * 0.28, sh_h * 0.28]:
				b.add_box_xf("forged_iron", sh_xf * Transform3D(Basis.IDENTITY, Vector3(-sx * sh_w * 0.15, hy, 0.045)), Vector3(sh_w * 0.62, 0.055, 0.025), Color.WHITE, 0.92)


func _add_timber_house(
	b: _MaterialBatcher,
	col_body: StaticBody3D,
	glow_b: _MaterialBatcher,
	rec_name: String,
	district: String,
	cx: float,
	cz: float,
	w: float,
	d: float,
	wall_h: float,
	roof_h: float,
	yaw: float,
	plaster_preset: String,
	roof_preset: String,
	two_storey: bool = false,
	has_chimney: bool = true,
	has_porch: bool = false
) -> Dictionary:
	var min_y := _min_corner_y(cx, cz, w * 0.55, d * 0.55)
	var max_y := _max_corner_y(cx, cz, w * 0.55, d * 0.55)
	var base_y := max_y + 0.18
	var found_bottom := min_y - 2.6
	var found_h := base_y - found_bottom
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, base_y, cz))
	var is_plaster_house := plaster_preset.begins_with("plaster_")

	# 1. Deep anchored stone plinth foundation (-2.6 m below lowest corner -> ZERO floating!).
	b.add_box_xf("cobble_stone", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -found_h * 0.5, 0.0)), Vector3(w + 0.52, found_h, d + 0.52), Color(0.94, 0.93, 0.90), 0.50)

	# 2. Ground storey: 1.0 m dressed-ashlar stone lower plinth band transitioning into warm plaster/timber walls!
	var g_h := wall_h * (0.54 if two_storey else 1.0)
	var plinth_h := minf(1.02, g_h * 0.34)
	b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, plinth_h * 0.5, 0.0)), Vector3(w + 0.18, plinth_h, d + 0.18), Color(0.97, 0.95, 0.90), 0.66)
	var upper_g_h := maxf(0.5, g_h - plinth_h)
	b.add_box_xf(plaster_preset, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, plinth_h + upper_g_h * 0.5, 0.0)), Vector3(w, upper_g_h, d), Color.WHITE, 0.78)

	# Authentic Half-Timber Medieval Framing: proud corner posts, intermediate studs, sill/mid/eave girts & diagonal braces!
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 - 0.02), g_h * 0.5, sz * (d * 0.5 - 0.02))), Vector3(0.32, g_h + 0.08, 0.32), Color.WHITE, 0.64)
	# Sill plate atop dressed-stone plinth, mid-wall girt & top eave plate on ALL 4 sides
	var girt_ys: Array[float] = [plinth_h + 0.06, g_h - 0.10]
	if g_h >= 3.0:
		girt_ys.append(plinth_h + upper_g_h * 0.52)
	for gy: float in girt_ys:
		for sz: float in [-1.0, 1.0]:
			b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, gy, sz * (d * 0.5 + 0.03))), Vector3(w + 0.24, 0.22, 0.18), Color.WHITE, 0.78)
		for sx: float in [-1.0, 1.0]:
			b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 + 0.03), gy, 0.0)), Vector3(0.18, 0.22, d + 0.24), Color.WHITE, 0.78)
	# Intermediate vertical studs & diagonal corner knee-braces along front/back & side walls
	var x_bays := clampi(int(round(w / 2.6)), 3, 6)
	for bi in range(1, x_bays):
		var bx := -w * 0.5 + (float(bi) / float(x_bays)) * w
		for sz: float in [-1.0, 1.0]:
			# Keep center front door opening clear of studs
			if sz > 0.0 and absf(bx) < 1.15:
				continue
			b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(bx, plinth_h + upper_g_h * 0.5, sz * (d * 0.5 + 0.03))), Vector3(0.20, upper_g_h + 0.04, 0.15), Color.WHITE, 0.76)
	var z_bays := clampi(int(round(d / 2.6)), 2, 4)
	for zi in range(1, z_bays):
		var bz := -d * 0.5 + (float(zi) / float(z_bays)) * d
		for sx: float in [-1.0, 1.0]:
			b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 + 0.03), plinth_h + upper_g_h * 0.5, bz)), Vector3(0.15, upper_g_h + 0.04, 0.20), Color.WHITE, 0.76)
	# Diagonal timber knee-braces at corner bays on front, back & side walls
	var brace_span := minf(1.25, upper_g_h * 0.55)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.add_strut_xf("dark_beam", xf, Vector3(sx * (w * 0.5 - 0.04), g_h - brace_span, sz * (d * 0.5 + 0.04)), Vector3(sx * (w * 0.5 - brace_span), g_h - 0.12, sz * (d * 0.5 + 0.04)), 0.15, 0.13)
			b.add_strut_xf("dark_beam", xf, Vector3(sx * (w * 0.5 + 0.04), g_h - brace_span, sz * (d * 0.5 - 0.04)), Vector3(sx * (w * 0.5 + 0.04), g_h - 0.12, sz * (d * 0.5 - brace_span)), 0.15, 0.13)

	# Grounded recessed oak entrance door (+Z face), stone doorstep, iron hinges & roofed entry hood
	b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.35, d * 0.5 + 0.45)), Vector3(2.05, 0.92, 1.05), Color(0.95, 0.92, 0.87), 0.60)
	b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.18, d * 0.5 + 0.04)), Vector3(1.32, 2.26, 0.14), Color(0.84, 0.76, 0.66), 0.72)
	for dx_j: float in [-0.74, 0.74]:
		b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(dx_j, 1.20, d * 0.5 + 0.09)), Vector3(0.18, 2.36, 0.20), Color.WHITE, 0.76)
	b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.42, d * 0.5 + 0.11)), Vector3(1.88, 0.24, 0.26), Color.WHITE, 0.86)
	# Forged-iron door strap hinges & ring handle
	for hy: float in [0.68, 1.68]:
		b.add_box_xf("forged_iron", xf * Transform3D(Basis.IDENTITY, Vector3(-0.34, hy, d * 0.5 + 0.12)), Vector3(0.58, 0.07, 0.03), Color.WHITE, 0.92)
	b.add_box_xf("forged_iron", xf * Transform3D(Basis.IDENTITY, Vector3(0.42, 1.14, d * 0.5 + 0.13)), Vector3(0.12, 0.16, 0.06), Color.WHITE, 0.95)
	if not has_porch and is_plaster_house:
		# Charming pitched timber doorway hood/awning over cottage entrance!
		b.add_box_xf(roof_preset, xf * Transform3D(Basis.from_euler(Vector3(0.32, 0.0, 0.0)), Vector3(0.0, 2.74, d * 0.5 + 0.64)), Vector3(2.25, 0.18, 1.38), Color.WHITE, 0.86)
		for sx: float in [-0.88, 0.88]:
			b.add_strut_xf("oak_timber", xf, Vector3(sx, 1.98, d * 0.5 + 0.08), Vector3(sx, 2.60, d * 0.5 + 1.05), 0.14, 0.14)

	# Recessed Mullioned & Shuttered Windows on front, back, AND side walls!
	var win_y := plinth_h + maxf(0.75, upper_g_h * 0.46)
	for wx_s: float in [-1.0, 1.0]:
		var wx_off := wx_s * (w * 0.29)
		_add_mullioned_window(b, glow_b, xf, Vector3(wx_off, win_y, d * 0.5), 0.0, 0.96, 1.06, is_plaster_house)
		_add_mullioned_window(b, glow_b, xf, Vector3(wx_off, win_y, -d * 0.5), PI, 0.96, 1.06, is_plaster_house)
	if d >= 5.2 and is_plaster_house:
		_add_mullioned_window(b, glow_b, xf, Vector3(w * 0.5, win_y, 0.0), PI * 0.5, 0.94, 1.04, true)
		_add_mullioned_window(b, glow_b, xf, Vector3(-w * 0.5, win_y, 0.0), -PI * 0.5, 0.94, 1.04, true)

	# 3. Optional jettied 2nd storey overhang (classic medieval tavern/inn silhouette!).
	var roof_base_y := g_h
	var roof_w := w
	var roof_d := d
	if two_storey:
		var u_h := wall_h - g_h
		var jw := w + 0.72
		var jd := d + 0.72
		# Jetty corbel brackets supporting the overhanging upper floor
		for ji in range(-2, 3):
			var jx := float(ji) * (w * 0.21)
			for sz: float in [-1.0, 1.0]:
				b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(jx, g_h - 0.12, sz * (d * 0.5 + 0.18))), Vector3(0.18, 0.22, 0.52), Color.WHITE, 0.72)
		b.add_box_xf(plaster_preset, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, g_h + u_h * 0.5, 0.0)), Vector3(jw, u_h, jd), Color(1.02, 1.0, 0.98), 0.80)
		# Upper half-timber corner posts, studs, girts & diagonal corner braces
		for sx: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (jw * 0.49), g_h + u_h * 0.5, sz * (jd * 0.5 + 0.02))), Vector3(0.22, u_h + 0.06, 0.18), Color.WHITE, 0.82)
		for sz_i: float in [-1.0, 0.0, 1.0]:
			for sx: float in [-1.0, 1.0]:
				b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (jw * 0.5 + 0.02), g_h + u_h * 0.5, sz_i * (jd * 0.49))), Vector3(0.18, u_h + 0.06, 0.22), Color.WHITE, 0.82)
		for uy: float in [g_h + 0.10, g_h + u_h - 0.10]:
			for sz: float in [-1.0, 1.0]:
				b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, uy, sz * (jd * 0.5 + 0.03))), Vector3(jw + 0.18, 0.22, 0.20), Color.WHITE, 0.86)
			for sx: float in [-1.0, 1.0]:
				b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (jw * 0.5 + 0.03), uy, 0.0)), Vector3(0.20, 0.22, jd + 0.18), Color.WHITE, 0.86)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.add_strut_xf("dark_beam", xf, Vector3(sx * (jw * 0.48), g_h + u_h - 1.15, sz * (jd * 0.5 + 0.04)), Vector3(sx * (jw * 0.48 - 1.15), g_h + u_h - 0.12, sz * (jd * 0.5 + 0.04)), 0.15, 0.13)
		# Upper storey recessed mullioned shuttered windows on front, back & sides
		var u_win_y := g_h + u_h * 0.52
		for wx_s: float in [-1.0, 0.0, 1.0]:
			_add_mullioned_window(b, glow_b, xf, Vector3(wx_s * jw * 0.28, u_win_y, jd * 0.5), 0.0, 0.92, 1.02, true)
			_add_mullioned_window(b, glow_b, xf, Vector3(wx_s * jw * 0.28, u_win_y, -jd * 0.5), PI, 0.92, 1.02, true)
		_add_mullioned_window(b, glow_b, xf, Vector3(jw * 0.5, u_win_y, 0.0), PI * 0.5, 0.92, 1.02, true)
		_add_mullioned_window(b, glow_b, xf, Vector3(-jw * 0.5, u_win_y, 0.0), -PI * 0.5, 0.92, 1.02, true)
		roof_base_y = wall_h
		roof_w = jw
		roof_d = jd

	# 4. Deep overhanging gable roof (+0.72 m eaves!) with exposed bargeboards, rafter tails & gable trusses.
	b.add_gable_roof(roof_preset, plaster_preset, Vector3(cx, base_y + roof_base_y, cz), roof_w, roof_d, roof_h, 0.72, yaw)

	# 5. Stepped stone hearth chimney stack with weathered shoulder collar & iron rain hood.
	if has_chimney:
		var ch_h := roof_base_y + roof_h + 1.65
		var ch_x := w * 0.34
		var ch_z := -d * 0.30
		var low_h := minf(3.2, ch_h * 0.48)
		b.add_box_xf("cobble_stone", xf * Transform3D(Basis.IDENTITY, Vector3(ch_x, low_h * 0.5 - 0.8, ch_z)), Vector3(1.48, low_h + 1.6, 1.42), Color(0.92, 0.90, 0.86), 0.66)
		b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(ch_x, low_h + 0.08, ch_z)), Vector3(1.56, 0.22, 1.50), Color.WHITE, 0.82)
		b.add_box_xf("cobble_stone", xf * Transform3D(Basis.IDENTITY, Vector3(ch_x, low_h + (ch_h - low_h) * 0.5, ch_z)), Vector3(1.10, ch_h - low_h, 1.10), Color(0.90, 0.88, 0.86), 0.76)
		b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(ch_x, ch_h + 0.08, ch_z)), Vector3(1.36, 0.24, 1.36), Color.WHITE, 0.92)
		b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(ch_x, ch_h + 0.30, ch_z)), Vector3(1.20, 0.20, 1.20), Color(0.95, 0.93, 0.90), 0.95)
		b.add_box_xf("forged_iron", xf * Transform3D(Basis.IDENTITY, Vector3(ch_x, ch_h + 0.58, ch_z)), Vector3(0.96, 0.08, 0.96), Color.WHITE, 0.95)

	# 6. Grounded medieval life details beside plaster dwellings: firewood stack & water barrel!
	if is_plaster_house:
		# Stacked split firewood neatly tucked under the -X side eave on a stone curb
		var fw_x := -w * 0.5 - 0.42
		var fw_z := d * 0.18
		b.add_box_xf("cobble_stone", xf * Transform3D(Basis.IDENTITY, Vector3(fw_x, -0.35, fw_z)), Vector3(0.84, 0.90, 2.05), Color(0.92, 0.90, 0.86), 0.58)
		for row_i in 3:
			for log_i in 4:
				var ly_w := 0.22 + float(row_i) * 0.20
				var lz_w := fw_z - 0.64 + float(log_i) * 0.42 + (0.08 if row_i % 2 == 1 else 0.0)
				b.add_box_xf("oak_timber" if (row_i + log_i) % 2 == 0 else "dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(fw_x, ly_w, lz_w)), Vector3(0.68, 0.17, 0.22), Color(0.86, 0.78, 0.68), 0.74)
		# Oak rainwater cask with forged-iron hoops beside the front doorway
		var cask_p := Vector3(1.42, -0.15, d * 0.5 + 0.55)
		b.add_cylinder("oak_timber", xf * cask_p, 0.34, 0.31, 0.96, 8, 0.0, 0.0, 0.0, Color(0.88, 0.80, 0.70))
		b.add_cylinder("forged_iron", xf * (cask_p + Vector3(0.0, 0.20, 0.0)), 0.355, 0.355, 0.06, 8)
		b.add_cylinder("forged_iron", xf * (cask_p + Vector3(0.0, 0.72, 0.0)), 0.34, 0.34, 0.06, 8)

	# 7. Optional covered timber porch with stone steps, hanging iron bracket & brass sign.
	if has_porch:
		var pd := 2.4
		var pz := d * 0.5 + pd * 0.5
		b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.55, pz)), Vector3(w * 0.58, 1.10, pd + 0.3), Color.WHITE, 0.60)
		for sx: float in [-1.0, 1.0]:
			b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.25), 1.45, d * 0.5 + pd - 0.2)), Vector3(0.24, 2.9, 0.24), Color.WHITE, 0.72)
			b.add_strut_xf("dark_beam", xf, Vector3(sx * (w * 0.25), 2.15, d * 0.5 + pd - 0.2), Vector3(sx * (w * 0.25 - 0.65), 2.75, d * 0.5 + pd - 0.2), 0.14, 0.14)
		b.add_box_xf(roof_preset, xf * Transform3D(Basis.from_euler(Vector3(0.24, 0.0, 0.0)), Vector3(0.0, 2.88, pz + 0.1)), Vector3(w * 0.64, 0.22, pd + 0.8), Color.WHITE, 0.88)
		# Hanging tavern sign arm & brass sign plaque
		b.add_box_xf("forged_iron", xf * Transform3D(Basis.IDENTITY, Vector3(w * 0.25 + 0.55, 2.55, d * 0.5 + pd - 0.2)), Vector3(1.1, 0.08, 0.08), Color.WHITE, 1.0)
		b.add_box_xf("polished_brass", xf * Transform3D(Basis.IDENTITY, Vector3(w * 0.25 + 0.72, 2.12, d * 0.5 + pd - 0.2)), Vector3(0.74, 0.58, 0.08), Color.WHITE, 1.0)
		light_specs.append({
			"pos": xf * Vector3(0.0, 2.55, d * 0.5 + pd - 0.3),
			"color": Color(1.0, 0.78, 0.42),
			"energy": 2.4,
			"range": 9.5,
			"shadow": true,
		})

	# Register solid collision & clearance footprint.
	_add_col_box(col_body, Vector3(cx, base_y + wall_h * 0.5, cz), Vector3(w + 0.2, wall_h + 1.0, d + 0.2), yaw)
	var span := maxf(w, d) * 0.5 + 3.2
	_register_clearance_rect(cx, cz, span, span)

	var door_w := xf * Vector3(0.0, 0.0, d * 0.5 + (2.6 if has_porch else 0.8))
	doors.append({"name": rec_name, "district": district, "pos": door_w})

	var rec := {
		"name": rec_name,
		"district": district,
		"pos": Vector3(cx, base_y, cz),
		"footprint_min_y": found_bottom,
		"terrain_min_y": min_y,
		"terrain_max_y": max_y,
		"size": Vector3(w, wall_h + roof_h, d),
		"grounded": found_bottom <= min_y - 1.0,
	}
	building_records.append(rec)
	return rec


## Builds ALL handcrafted static medieval structures across all 6 valley districts in <= 16 draw calls,
## plus returns the animated `mill_wheel` Node3D, `DynamicGranaryRoot`, and `WheatFields` MultiMesh!
func build_all_architecture(
	arch_root: Node3D,
	col_root: Node3D,
	build_visuals: bool = true,
	granary_state: Dictionary = {}
) -> Dictionary:
	var b := _MaterialBatcher.new()
	var glow_b := _MaterialBatcher.new()
	# Soft warm leaded-glass window material (PBR-lit amber glass with gentle interior hearthlight,
	# NOT a flat unshaded neon-yellow sticker!)
	var window_mat := StandardMaterial3D.new()
	window_mat.vertex_color_use_as_albedo = true
	window_mat.albedo_color = Color(0.28, 0.22, 0.15)
	window_mat.roughness = 0.20
	window_mat.metallic = 0.08
	window_mat.emission_enabled = true
	window_mat.emission = Color(0.92, 0.64, 0.28)
	window_mat.emission_energy_multiplier = 0.62
	var ember_mat := StandardMaterial3D.new()
	ember_mat.vertex_color_use_as_albedo = true
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.64, 0.22)
	ember_mat.emission_energy_multiplier = 2.2
	glow_b.mat_overrides["window_glow"] = window_mat
	glow_b.mat_overrides["ember_glow"] = ember_mat

	var col_body: StaticBody3D = null
	if col_root != null:
		col_body = StaticBody3D.new()
		col_body.name = "ArchitectureCollision"
		col_body.collision_layer = 1
		col_body.collision_mask = 0
		col_root.add_child(col_body)

	# world.town_mode == "voxel": VoxelOverworld builds these as voxel craft (ValleySitePlan). The calls still run
	# for their records (doors, building_records, clearances, fire sources); their boxes, collision and lights
	# go nowhere. `vb` / `vglow` / `vcol` are the real batchers in "pbr" mode.
	var voxel_town := town_mode == "voxel" and voxel_field != null
	var vb := b
	var vglow := glow_b
	var vcol := col_body
	if voxel_town:
		vb = _MaterialBatcher.new()
		vglow = _MaterialBatcher.new()
		vcol = null
	var lights_before := light_specs.size()

	# ------------------------------------------------------------------
	# DISTRICT 1: Belorgard Village Core (spaced naturally across ~90 m!)
	# ------------------------------------------------------------------
	# 1A. The Sunken Flagon Tavern & Inn (-28, -24) facing SE toward Crossroads
	_add_timber_house(vb, vcol, vglow, "sunken_flagon_tavern", "Belorgard Village", -28.0, -24.0, 12.6, 8.8, 6.2, 3.8, 0.68, "plaster_cream", "roof_slate", true, true, true)

	# 1B. Village Smithy & Forge (+22, +16) — open heavy-timber forge awning + glowing hearth + anvil!
	_build_smithy(vb, vcol, vglow, 22.0, 16.0, -2.35)

	# 1C. Village Training Yard (+34, +16) — Phase 6B sparring ring & pells!
	_build_training_yard(vb, vcol, 34.0, 16.0)

	# 1D. Market Cross Monument (-2.5, -13.5) + 3 spaced Canopy Market Stalls + Stone Village Well (-8.5, +6.5)
	_build_market_cross_and_stalls(vb, vcol, vglow)
	_build_village_well(vb, vcol, -8.5, 6.5)

	# 1E. 4 Timber-and-Plaster Cottages spaced comfortably around the village perimeter!
	_add_timber_house(vb, vcol, vglow, "cottage_nw", "Belorgard Village", -36.0, 8.0, 8.6, 6.4, 3.4, 2.7, 1.32, "plaster_ochre", "roof_thatch", false, true, false)
	_add_timber_house(vb, vcol, vglow, "cottage_n", "Belorgard Village", -6.0, -36.0, 9.2, 6.6, 3.5, 2.9, 0.12, "plaster_cream", "roof_slate", false, true, false)
	_add_timber_house(vb, vcol, vglow, "cottage_ne", "Belorgard Village", 38.0, -10.0, 8.4, 6.2, 3.4, 2.7, -1.78, "plaster_ochre", "roof_thatch", false, true, false)
	_add_timber_house(vb, vcol, vglow, "cottage_s", "Belorgard Village", -20.0, 32.0, 8.8, 6.4, 3.4, 2.8, 2.72, "plaster_cream", "roof_thatch", false, true, false)

	if voxel_town:
		light_specs.resize(lights_before)

	# 1F. Barrow Trailhead Stone Waygate (+14.0, +22.0) marking south trail to Sunken Barrow
	_build_trailhead_waygate(b, glow_b, 14.0, 22.0)

	# ------------------------------------------------------------------
	# DISTRICT 2: West River Bend, 3-Arch Stone Bridge & Undershot Watermill
	# ------------------------------------------------------------------
	_build_stone_arch_bridge(b, col_body, glow_b)
	var mill_wheel := _build_watermill_and_jetty(b, col_body, glow_b, arch_root, build_visuals)

	# ------------------------------------------------------------------
	# DISTRICT 3: Northern Pine Uplands — Old Quarry Terrace (+12, -148)
	# ------------------------------------------------------------------
	_build_quarry_terrace(b, col_body, glow_b, 12.0, -148.0)

	# ------------------------------------------------------------------
	# DISTRICT 4: East Terraced Farmlands — Barn, Stone Walls, Haystacks & Wayside Shrine
	# ------------------------------------------------------------------
	lights_before = light_specs.size()
	_build_farmlands_district(vb, vcol, vglow)

	# ------------------------------------------------------------------
	# DISTRICT 5: Deepwood Glade — 7 Elder Standing Stones & Altar (+136, +152)
	# ------------------------------------------------------------------
	_build_standing_stones(vb, vcol, vglow, 136.0, 152.0)

	# ------------------------------------------------------------------
	# DISTRICT 6: Watchtower Crag — Ruined Watchtower (-42, +172) & Sunken Barrow Arch (-14, +136)
	# ------------------------------------------------------------------
	_build_watchtower_outpost(vb, vcol, vglow, -42.0, 172.0)
	if voxel_town:
		light_specs.resize(lights_before)
	_build_sunken_barrow_archway(b, col_body, glow_b, -14.0, 136.0)

	# Register Dynamic Tithe Granary footprint clearance (+28, -26)
	_register_clearance_rect(28.0, -26.0, 9.0, 9.0)

	var arch_draw_calls := 0
	var granary_root: Node3D = null
	var wheat_mmi: MultiMeshInstance3D = null
	if build_visuals and arch_root != null:
		arch_draw_calls += b.commit_to(arch_root, "ValleyArch", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		arch_draw_calls += glow_b.commit_to(arch_root, "ValleyEmissive", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if not voxel_town:
			granary_root = Node3D.new()
			granary_root.name = "DynamicTitheGranary"
			arch_root.add_child(granary_root)
			arch_draw_calls += rebuild_dynamic_granary(granary_root, col_body, granary_state)
			wheat_mmi = build_wheat_fields_multimesh(arch_root)
			if wheat_mmi != null:
				arch_draw_calls += 1
	if voxel_town or not (build_visuals and arch_root != null):
		# Still register Granary collision & building record in headless mode!
		var gy := _min_corner_y(28.0, -26.0, 5.5, 4.2)
		var gtop := _max_corner_y(28.0, -26.0, 5.5, 4.2) + 0.25
		_add_col_box(vcol, Vector3(28.0, gtop + 2.2, -26.0), Vector3(10.6, 5.0, 7.8), -0.65)
		building_records.append({
			"name": "tithe_granary",
			"district": "Belorgard Village",
			"pos": Vector3(28.0, gtop, -26.0),
			"footprint_min_y": gy - 2.6,
			"terrain_min_y": gy,
			"terrain_max_y": gtop,
			"size": Vector3(10.6, 7.6, 7.8),
			"grounded": true,
		})

	return {
		"draw_calls": arch_draw_calls,
		"mill_wheel": mill_wheel,
		"granary_root": granary_root,
		"wheat_mmi": wheat_mmi,
		"buildings": building_records.size(),
	}


func _build_smithy(b: _MaterialBatcher, col_body: StaticBody3D, glow_b: _MaterialBatcher, cx: float, cz: float, yaw: float) -> void:
	var min_y := _min_corner_y(cx, cz, 5.2, 4.0)
	var base_y := _max_corner_y(cx, cz, 5.2, 4.0) + 0.16
	var found_bot := min_y - 2.6
	var fh := base_y - found_bot
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, base_y, cz))

	# Stone forge apron anchored -2.6 m deep.
	b.add_box_xf("cobble_stone", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -fh * 0.5, 0.0)), Vector3(10.2, fh, 7.4), Color.WHITE, 0.54)
	# Back stone furnace wall & tall stepped dressed-ashlar chimney!
	b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(-2.6, 1.9, -2.4)), Vector3(4.2, 3.8, 1.9), Color.WHITE, 0.65)
	b.add_box_xf("cobble_stone", xf * Transform3D(Basis.IDENTITY, Vector3(-2.6, 4.6, -2.5)), Vector3(2.2, 3.4, 1.7), Color.WHITE, 0.78)
	b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(-2.6, 6.42, -2.5)), Vector3(2.55, 0.26, 2.02), Color.WHITE, 0.90)
	# Glowing forge hearth bed + ember light
	glow_b.add_box_xf("ember_glow", xf * Transform3D(Basis.IDENTITY, Vector3(-2.6, 1.15, -1.45)), Vector3(1.5, 0.45, 0.85), Color(1.0, 0.44, 0.12), 1.0)
	var hearth_w := xf * Vector3(-2.6, 1.55, -1.1)
	fire_sources.append(hearth_w)
	light_specs.append({"pos": hearth_w, "color": Color(1.0, 0.52, 0.18), "energy": 2.8, "range": 9.0, "shadow": true})

	# Heavy oak timber shed posts with diagonal knee-braces & pitched slate forge canopy
	for sx: float in [-4.5, 0.0, 4.5]:
		for sz: float in [-3.1, 3.1]:
			b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(sx, 1.9, sz)), Vector3(0.32, 3.8, 0.32), Color.WHITE, 0.68)
			if absf(sx) > 1.0:
				b.add_strut_xf("dark_beam", xf, Vector3(sx, 2.75, sz), Vector3(sx - signf(sx) * 0.95, 3.55, sz), 0.16, 0.16)
	b.add_gable_roof("roof_slate", "oak_timber", Vector3(cx, base_y + 3.6, cz), 7.6, 10.2, 2.5, 0.68, yaw + PI * 0.5)

	# Forged-iron anvil on cylindrical oak stump + stone quenching trough + weapon rack
	b.add_cylinder("oak_timber", xf * Vector3(1.2, 0.0, 0.6), 0.42, 0.38, 0.72, 8)
	b.add_box_xf("forged_iron", xf * Transform3D(Basis.IDENTITY, Vector3(1.2, 0.96, 0.6)), Vector3(0.95, 0.46, 0.42), Color.WHITE, 0.85)
	b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(3.1, 0.45, -1.2)), Vector3(1.7, 0.90, 0.85), Color.WHITE, 0.70)
	b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(3.6, 1.1, 1.8)), Vector3(1.8, 1.8, 0.28), Color.WHITE, 0.78)

	_add_col_box(col_body, xf * Vector3(-2.6, 2.2, -2.4), Vector3(4.3, 4.4, 2.0), yaw)
	_register_clearance_rect(cx, cz, 7.6, 7.0)
	building_records.append({
		"name": "village_smithy",
		"district": "Belorgard Village",
		"pos": Vector3(cx, base_y, cz),
		"footprint_min_y": found_bot,
		"terrain_min_y": min_y,
		"terrain_max_y": base_y,
		"size": Vector3(10.2, 6.2, 7.4),
		"grounded": found_bot <= min_y - 1.0,
	})


func _build_training_yard(b: _MaterialBatcher, col_body: StaticBody3D, cx: float, cz: float) -> void:
	var half := 6.8
	# Perimeter split-rail fence leaving wide west entrance facing Smithy.
	var posts: Array[Vector2] = [
		Vector2(cx - half, cz - half), Vector2(cx, cz - half), Vector2(cx + half, cz - half),
		Vector2(cx + half, cz), Vector2(cx + half, cz + half), Vector2(cx, cz + half),
		Vector2(cx - half, cz + half),
	]
	for i in posts.size():
		var p := posts[i]
		var py := ground_y_at(p.x, p.y)
		b.add_box("oak_timber", Vector3(p.x, py + 0.55, p.y), Vector3(0.24, 1.9, 0.24), 0.0, Color.WHITE, 0.62)
		if i < posts.size() - 1:
			var q := posts[i + 1]
			var mid := (p + q) * 0.5
			var my := ground_y_at(mid.x, mid.y)
			var seg_len := p.distance_to(q)
			var ang := atan2(q.x - p.x, q.y - p.y)
			b.add_box("oak_timber", Vector3(mid.x, my + 0.95, mid.y), Vector3(0.12, 0.14, seg_len), ang)
			b.add_box("oak_timber", Vector3(mid.x, my + 0.50, mid.y), Vector3(0.12, 0.14, seg_len), ang)

	# Twin tilting pell posts + crimson guild banner pennant
	for px_off: Array in [[cx + 3.2, cz - 2.4], [cx + 3.2, cz + 2.4]]:
		var py := ground_y_at(float(px_off[0]), float(px_off[1]))
		b.add_cylinder("oak_timber", Vector3(float(px_off[0]), py - 0.5, float(px_off[1])), 0.22, 0.20, 2.35, 8)
		b.add_box("oak_timber", Vector3(float(px_off[0]), py + 1.32, float(px_off[1])), Vector3(1.15, 0.18, 0.18))
		b.add_cylinder("forged_iron", Vector3(float(px_off[0]), py + 1.82, float(px_off[1])), 0.24, 0.16, 0.34, 8)
	var by := ground_y_at(cx + half, cz - half)
	b.add_cylinder("dark_beam", Vector3(cx + half, by - 0.4, cz - half), 0.10, 0.07, 4.6, 6)
	b.add_box("banner_crimson", Vector3(cx + half - 0.55, by + 3.4, cz - half), Vector3(1.0, 1.4, 0.08))
	_add_col_box(col_body, Vector3(cx + half, by + 0.6, cz), Vector3(0.4, 1.4, half * 2.0), 0.0)
	_register_clearance_circle(cx, cz, 10.0)


func _build_market_cross_and_stalls(b: _MaterialBatcher, col_body: StaticBody3D, glow_b: _MaterialBatcher) -> void:
	# Stepped Dressed-Ashlar Market Cross Monument at (-6.0, -22.0) overlooking the open Market Green
	var mx := -6.0
	var mz := -22.0
	var my := ground_y_at(mx, mz)
	b.add_cylinder("dressed_ashlar", Vector3(mx, my - 1.2, mz), 2.45, 2.35, 1.50, 8)
	b.add_cylinder("dressed_ashlar", Vector3(mx, my + 0.30, mz), 1.80, 1.72, 0.36, 8)
	b.add_cylinder("dressed_ashlar", Vector3(mx, my + 0.66, mz), 1.15, 1.05, 0.42, 8)
	b.add_cylinder("dressed_ashlar", Vector3(mx, my + 1.08, mz), 0.34, 0.24, 3.80, 8)
	b.add_box("dressed_ashlar", Vector3(mx, my + 4.45, mz), Vector3(1.45, 0.34, 0.34))
	b.add_box("polished_brass", Vector3(mx, my + 5.10, mz), Vector3(0.42, 0.52, 0.42))
	glow_b.add_box("window_glow", Vector3(mx, my + 5.10, mz), Vector3(0.30, 0.34, 0.30), 0.0, Color(1.0, 0.86, 0.50), 1.0)
	light_specs.append({"pos": Vector3(mx, my + 5.15, mz), "color": Color(1.0, 0.84, 0.52), "energy": 2.2, "range": 11.0, "shadow": false})
	_add_col_box(col_body, Vector3(mx, my + 1.5, mz), Vector3(2.8, 3.2, 2.8))
	_register_clearance_circle(mx, mz, 3.6)

	# 3 spaced Timber Canopy Market Stalls (well clear of inner walkways, waystones & stations!)
	var stalls: Array[Dictionary] = [
		{"x": -15.5, "z": -6.0, "yaw": 0.65, "cloth": "banner_crimson"},
		{"x": 18.5, "z": -9.0, "yaw": -0.65, "cloth": "banner_royal_blue"},
		{"x": 18.5, "z": 2.5, "yaw": -1.45, "cloth": "banner_forest_green"},
	]
	for st: Dictionary in stalls:
		var sx := float(st["x"])
		var sz := float(st["z"])
		var syaw := float(st["yaw"])
		var smin := _min_corner_y(sx, sz, 2.0, 1.3)
		var sy := _max_corner_y(sx, sz, 2.0, 1.3) + 0.08
		var xf := Transform3D(Basis(Vector3.UP, syaw), Vector3(sx, sy, sz))
		# Stone floor slab anchored -2.0 m deep + oak counter + corner posts + pitched cloth canopy
		b.add_box_xf("cobble_stone", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -1.0, 0.0)), Vector3(3.8, 2.0, 2.4), Color.WHITE, 0.60)
		b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.45)), Vector3(3.4, 1.04, 0.88), Color.WHITE, 0.72)
		for px_s: float in [-1.6, 1.6]:
			b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(px_s, 1.25, 0.85)), Vector3(0.16, 2.5, 0.16))
			b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(px_s, 1.45, -0.85)), Vector3(0.16, 2.9, 0.16))
		b.add_box_xf(String(st["cloth"]), xf * Transform3D(Basis.from_euler(Vector3(0.22, 0.0, 0.0)), Vector3(0.0, 2.74, 0.0)), Vector3(3.75, 0.14, 2.35))
		b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(-1.05, 1.22, 0.42)), Vector3(0.58, 0.40, 0.48))
		b.add_cylinder("oak_timber", xf * Vector3(1.1, 0.0, -0.2), 0.32, 0.30, 0.82, 8)
		_add_col_box(col_body, Vector3(sx, sy + 1.0, sz), Vector3(3.6, 2.2, 2.2), syaw)
		_register_clearance_rect(sx, sz, 3.2, 2.6)
		building_records.append({
			"name": "market_stall_" + String(st["cloth"]),
			"district": "Belorgard Village",
			"pos": Vector3(sx, sy, sz),
			"footprint_min_y": sy - 2.0,
			"terrain_min_y": smin,
			"terrain_max_y": sy,
			"size": Vector3(3.8, 2.9, 2.4),
			"grounded": true,
		})


func _build_village_well(b: _MaterialBatcher, col_body: StaticBody3D, cx: float, cz: float) -> void:
	var wy := ground_y_at(cx, cz)
	b.add_cylinder("cobble_stone", Vector3(cx, wy - 1.4, cz), 1.35, 1.28, 2.30, 8)
	b.add_cylinder("dressed_ashlar", Vector3(cx, wy + 0.90, cz), 1.42, 1.38, 0.18, 8)
	b.add_box("oak_timber", Vector3(cx - 1.10, wy + 1.75, cz), Vector3(0.18, 1.85, 0.18))
	b.add_box("oak_timber", Vector3(cx + 1.10, wy + 1.75, cz), Vector3(0.18, 1.85, 0.18))
	b.add_gable_roof("roof_slate", "oak_timber", Vector3(cx, wy + 2.55, cz), 2.5, 2.3, 1.05, 0.25, PI * 0.5)
	_add_col_box(col_body, Vector3(cx, wy + 0.7, cz), Vector3(2.4, 1.6, 2.4))
	_register_clearance_circle(cx, cz, 2.8)


func _build_trailhead_waygate(b: _MaterialBatcher, glow_b: _MaterialBatcher, cx: float, cz: float) -> void:
	var wy := ground_y_at(cx, cz)
	for sx: float in [-1.6, 1.6]:
		b.add_box("weathered_ruin_stone", Vector3(cx + sx, wy + 0.4, cz), Vector3(0.95, 3.6, 0.95), 0.0, Color.WHITE, 0.60)
		b.add_box("forged_iron", Vector3(cx + sx, wy + 2.35, cz), Vector3(0.62, 0.26, 0.62))
		glow_b.add_box("ember_glow", Vector3(cx + sx, wy + 2.52, cz), Vector3(0.42, 0.22, 0.42), 0.0, Color(1.0, 0.54, 0.16), 1.0)
	b.add_box("dressed_ashlar", Vector3(cx, wy + 2.9, cz), Vector3(4.4, 0.58, 1.05))
	_register_clearance_circle(cx, cz, 3.0)


## Builds the walkable 3-Arch Dressed-Stone Bridge at (-66, +6) cleanly spanning the river!
func _build_stone_arch_bridge(b: _MaterialBatcher, col_body: StaticBody3D, glow_b: _MaterialBatcher) -> void:
	var bx := BRIDGE_CENTER.x
	var bz := BRIDGE_CENTER.y
	var segs := 14
	var total_len := BRIDGE_HALF_LEN * 2.0
	var seg_len := total_len / float(segs)
	var deck_w := BRIDGE_HALF_W * 2.0

	# 1. Cambered cobbled bridge road deck + solid dressed-stone parapets + walkable collision!
	for i in segs:
		var u0 := -1.0 + (float(i) / float(segs)) * 2.0
		var u1 := -1.0 + (float(i + 1) / float(segs)) * 2.0
		var um := (u0 + u1) * 0.5
		var x0 := bx + u0 * BRIDGE_HALF_LEN
		var x1 := bx + u1 * BRIDGE_HALF_LEN
		var xm := bx + um * BRIDGE_HALF_LEN
		var y0 := sample_bridge_deck_y(x0, bz)
		var y1 := sample_bridge_deck_y(x1, bz)
		var ym := (y0 + y1) * 0.5
		var pitch := atan2(y1 - y0, x1 - x0)
		var slope_len := sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0)) + 0.08
		var seg_xf := Transform3D(Basis(Vector3.BACK, pitch), Vector3(xm, ym, bz))

		# Deck roadbed (top surface sits right at ym!)
		b.add_box_xf("cobble_stone", seg_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.35, 0.0)), Vector3(slope_len, 0.70, deck_w), Color.WHITE, 0.76)
		# Low dressed-stone parapets with ashlar coping caps on north & south edges
		for sz: float in [-1.0, 1.0]:
			var pz := sz * (BRIDGE_HALF_W - 0.26)
			b.add_box_xf("dressed_ashlar", seg_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, pz)), Vector3(slope_len, 0.96, 0.48), Color.WHITE, 0.78)
			b.add_box_xf("dressed_ashlar", seg_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.00, pz)), Vector3(slope_len + 0.04, 0.14, 0.58), Color(1.04, 1.03, 1.0), 0.95)

		# Walkable bridge deck BoxShape3D + side parapet colliders
		if col_body != null:
			var dcs := CollisionShape3D.new()
			var dsh := BoxShape3D.new()
			dsh.size = Vector3(slope_len, 0.70, deck_w)
			dcs.shape = dsh
			dcs.transform = seg_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.35, 0.0))
			col_body.add_child(dcs)
			for sz: float in [-1.0, 1.0]:
				var pcs := CollisionShape3D.new()
				var psh := BoxShape3D.new()
				psh.size = Vector3(slope_len, 1.05, 0.52)
				pcs.shape = psh
				pcs.transform = seg_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, sz * (BRIDGE_HALF_W - 0.26)))
				col_body.add_child(pcs)

	# 2. Four deep cutwater masonry piers plunging all the way down to y = -6.2 m (deep into riverbed!)
	var pier_xs: Array[float] = [bx - 12.8, bx - 4.4, bx + 4.4, bx + 12.8]
	for px in pier_xs:
		var top_y := sample_bridge_deck_y(px, bz) - 0.2
		var bot_y := -6.2
		var ph := top_y - bot_y
		b.add_box("cobble_stone", Vector3(px, (top_y + bot_y) * 0.5, bz), Vector3(1.85, ph, deck_w + 0.65), 0.0, Color(0.90, 0.90, 0.88), 0.52)
		# Pointed upstream/downstream cutwater nosebuttresses
		b.add_box("dressed_ashlar", Vector3(px, (top_y + bot_y) * 0.5, bz), Vector3(1.45, ph - 0.4, deck_w + 1.55), PI * 0.25, Color.WHITE, 0.60)

	# 3. Three graceful segmented masonry arch vaults spanning between the 4 piers!
	for ai in 3:
		var x_l := pier_xs[ai] + 0.7
		var x_r := pier_xs[ai + 1] - 0.7
		var arch_cx := (x_l + x_r) * 0.5
		var span_r := (x_r - x_l) * 0.5
		var spring_y := -0.45
		var arch_segs := 8
		for s in arch_segs:
			var a0 := (float(s) / float(arch_segs)) * PI
			var a1 := (float(s + 1) / float(arch_segs)) * PI
			var am := (a0 + a1) * 0.5
			var ax := arch_cx - cos(am) * span_r
			var ay := spring_y + sin(am) * (span_r * 0.58)
			var tangent_ang := atan2(cos(am) * 0.58, sin(am))
			var v_len := (PI * span_r / float(arch_segs)) * 0.92
			var vxf := Transform3D(Basis(Vector3.BACK, tangent_ang), Vector3(ax, ay, bz))
			b.add_box_xf("dressed_ashlar", vxf, Vector3(v_len, 0.55, deck_w + 0.16), Color(0.95, 0.93, 0.90), 0.76)

	# 4. Bridge approach lantern posts on east & west abutments.
	for sx: float in [-1.0, 1.0]:
		var lx := bx + sx * (BRIDGE_HALF_LEN - 0.6)
		var ly := sample_bridge_deck_y(lx, bz)
		for sz: float in [-1.0, 1.0]:
			var lz := bz + sz * (BRIDGE_HALF_W - 0.26)
			b.add_box("dressed_ashlar", Vector3(lx, ly + 1.35, lz), Vector3(0.68, 0.90, 0.68))
			b.add_box("forged_iron", Vector3(lx, ly + 2.02, lz), Vector3(0.36, 0.44, 0.36))
			glow_b.add_box("window_glow", Vector3(lx, ly + 2.02, lz), Vector3(0.24, 0.28, 0.24), 0.0, Color(1.0, 0.82, 0.44), 1.0)
		light_specs.append({"pos": Vector3(lx, ly + 2.25, bz), "color": Color(1.0, 0.80, 0.44), "energy": 2.1, "range": 10.0, "shadow": false})

	_register_clearance_rect(bx, bz, BRIDGE_HALF_LEN + 3.0, BRIDGE_HALF_W + 3.0)
	building_records.append({
		"name": "three_arch_stone_bridge",
		"district": "West River Bend & Watermill",
		"pos": Vector3(bx, BRIDGE_CROWN_Y, bz),
		"footprint_min_y": -6.2,
		"terrain_min_y": -3.8,
		"terrain_max_y": BRIDGE_END_Y,
		"size": Vector3(total_len, 8.5, deck_w),
		"grounded": true,
	})


## Builds the Undershot Watermill on the west bank (-98, +26), rotating paddlewheel `mill_wheel`,
## plus east-bank Wooden Fishing Jetty (-66, +29), moored rowboat, and riverside campfire!
func _build_watermill_and_jetty(
	b: _MaterialBatcher,
	col_body: StaticBody3D,
	glow_b: _MaterialBatcher,
	arch_root: Node3D,
	build_visuals: bool
) -> Node3D:
	var mx := -102.0
	var mz := 26.0
	var min_y := _min_corner_y(mx, mz, 5.2, 4.5)
	var base_y := maxf(_max_corner_y(mx, mz, 5.2, 4.5) + 0.25, WATER_LEVEL + 1.65)
	var found_bot := minf(min_y - 3.0, -4.5)
	var fh := base_y - found_bot

	# 1. Mill-house grounded deep into riverbank (-3.0 m below grade) with half-timber upper storey & shuttered windows.
	var mill_xf := Transform3D(Basis.IDENTITY, Vector3(mx, base_y, mz))
	b.add_box("cobble_stone", Vector3(mx, (base_y + found_bot) * 0.5, mz), Vector3(9.6, fh, 8.2), 0.0, Color.WHITE, 0.55)
	b.add_box("dressed_ashlar", Vector3(mx, base_y + 1.4, mz), Vector3(9.4, 2.8, 8.0), 0.0, Color.WHITE, 0.72)
	b.add_box("plaster_cream", Vector3(mx, base_y + 4.15, mz), Vector3(9.8, 2.7, 8.4), 0.0, Color.WHITE, 0.80)
	for sx: float in [-4.8, -2.4, 0.0, 2.4, 4.8]:
		for sz: float in [-4.22, 4.22]:
			b.add_box("dark_beam", Vector3(mx + sx, base_y + 4.15, mz + sz), Vector3(0.24, 2.75, 0.18))
	for my_g: float in [base_y + 2.88, base_y + 5.38]:
		for sz: float in [-4.24, 4.24]:
			b.add_box("dark_beam", Vector3(mx, my_g, mz + sz), Vector3(10.0, 0.22, 0.20))
		for sx: float in [-4.94, 4.94]:
			b.add_box("dark_beam", Vector3(mx + sx, my_g, mz), Vector3(0.20, 0.22, 8.6))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.add_strut_xf("dark_beam", mill_xf, Vector3(sx * 4.78, 4.15, sz * 4.24), Vector3(sx * 3.72, 5.36, sz * 4.24), 0.15, 0.14)
	b.add_gable_roof("roof_slate", "plaster_cream", Vector3(mx, base_y + 5.5, mz), 9.8, 8.4, 3.3, 0.72, 0.0)
	_add_mullioned_window(b, glow_b, mill_xf, Vector3(4.9, 4.15, 0.0), PI * 0.5, 0.96, 1.06, true)
	_add_mullioned_window(b, glow_b, mill_xf, Vector3(0.0, 4.15, 4.2), 0.0, 0.96, 1.06, true)
	_add_mullioned_window(b, glow_b, mill_xf, Vector3(0.0, 4.15, -4.2), PI, 0.96, 1.06, true)
	# Oak mill doorway on north-east shore approach
	b.add_box_xf("oak_timber", mill_xf * Transform3D(Basis.IDENTITY, Vector3(-1.8, 1.2, 4.06)), Vector3(1.36, 2.30, 0.16), Color(0.84, 0.76, 0.66), 0.74)
	b.add_box_xf("dark_beam", mill_xf * Transform3D(Basis.IDENTITY, Vector3(-1.8, 2.42, 4.10)), Vector3(1.74, 0.22, 0.24), Color.WHITE, 0.85)
	# Timber flume chute projecting east toward the paddlewheel
	b.add_box("oak_timber", Vector3(mx + 5.6, WATER_LEVEL + 1.85, mz), Vector3(2.8, 0.55, 1.35))

	_add_col_box(col_body, Vector3(mx, base_y + 3.0, mz), Vector3(9.8, 6.2, 8.4))
	_register_clearance_rect(mx, mz, 9.0, 7.5)
	building_records.append({
		"name": "undershot_watermill",
		"district": "West River Bend & Watermill",
		"pos": Vector3(mx, base_y, mz),
		"footprint_min_y": found_bot,
		"terrain_min_y": min_y,
		"terrain_max_y": base_y,
		"size": Vector3(9.8, 8.8, 8.4),
		"grounded": found_bot <= min_y - 1.0,
	})

	# 2. Animated Rotating Wooden Waterwheel (`mill_wheel` Node3D, dipped cleanly into river current!)
	var mill_wheel: Node3D = null
	if build_visuals and arch_root != null:
		mill_wheel = Node3D.new()
		mill_wheel.name = "mill_wheel"
		mill_wheel.position = Vector3(mx + 5.35, WATER_LEVEL + 1.55, mz)
		var wb := _MaterialBatcher.new()
		# Horizontal oak axle shaft & iron hub collar
		wb.add_cylinder("oak_timber", Vector3(-0.9, 0.0, 0.0), 0.26, 0.26, 1.8, 8, 0.0, 0.0, -PI * 0.5)
		wb.add_cylinder("forged_iron", Vector3(-0.35, 0.0, 0.0), 0.38, 0.38, 0.72, 8, 0.0, 0.0, -PI * 0.5)
		# 12 radial spokes, dual rim segments & broad wooden paddle blades dipping into current!
		var wheel_r := 2.35
		var paddles := 12
		for p in paddles:
			var ang := (float(p) / float(paddles)) * TAU
			var sp_xf := Transform3D(Basis(Vector3.RIGHT, ang), Vector3.ZERO)
			# Twin rim spokes
			for lx: float in [-0.36, 0.36]:
				wb.add_box_xf("oak_timber", sp_xf * Transform3D(Basis.IDENTITY, Vector3(lx, wheel_r * 0.5, 0.0)), Vector3(0.14, wheel_r, 0.14))
				wb.add_box_xf("oak_timber", sp_xf * Transform3D(Basis.IDENTITY, Vector3(lx, wheel_r - 0.14, 0.0)), Vector3(0.16, 0.24, 1.28))
			# Broad paddle blade & iron rim strap
			wb.add_box_xf("oak_timber", sp_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, wheel_r + 0.08, 0.0)), Vector3(1.12, 0.42, 0.10))
			wb.add_box_xf("forged_iron", sp_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, wheel_r - 0.12, 0.0)), Vector3(0.92, 0.08, 0.16))
		wb.commit_to(mill_wheel, "MillWheel", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		arch_root.add_child(mill_wheel)

	# 3. East-Bank Wooden Fishing Jetty (-66, +29) + Moored Rowboat + Campfire Hearth!
	var jx := -66.0
	var jz := 29.0
	var deck_y := WATER_LEVEL + 0.78
	b.add_box("oak_timber", Vector3(jx - 3.6, deck_y, jz), Vector3(8.4, 0.22, 2.8), 0.0, Color.WHITE, 0.85)
	for px_p: float in [jx - 7.2, jx - 4.4, jx - 1.6, jx + 0.4]:
		for pz_p: float in [jz - 1.15, jz + 1.15]:
			b.add_cylinder("dark_beam", Vector3(px_p, -4.6, pz_p), 0.16, 0.14, deck_y + 4.6 + 0.65, 6)
	_add_col_box(col_body, Vector3(jx - 3.6, deck_y - 0.1, jz), Vector3(8.4, 0.30, 2.8))

	# Moored wooden rowboat floating gently beside the jetty
	var rbx := jx - 6.2
	var rbz := jz + 2.8
	b.add_box("oak_timber", Vector3(rbx, WATER_LEVEL + 0.08, rbz), Vector3(3.1, 0.34, 1.35), 0.28, Color(0.92, 0.84, 0.74))
	b.add_box("dark_beam", Vector3(rbx, WATER_LEVEL + 0.32, rbz), Vector3(2.8, 0.12, 1.25), 0.28)

	# Lakeside campfire ring just east of the jetty (-60.5, +29.5)
	var cfx := -60.5
	var cfz := 29.5
	var cfy := ground_y_at(cfx, cfz)
	b.add_cylinder("cobble_stone", Vector3(cfx, cfy - 0.2, cfz), 0.92, 0.86, 0.42, 8)
	glow_b.add_cylinder("ember_glow", Vector3(cfx, cfy + 0.04, cfz), 0.52, 0.30, 0.28, 6, 0.0, 0.0, 0.0, Color(1.0, 0.50, 0.12))
	var cf_pos := Vector3(cfx, cfy + 0.35, cfz)
	campfires.append(cf_pos)
	fire_sources.append(cf_pos)
	light_specs.append({"pos": cf_pos + Vector3(0.0, 0.45, 0.0), "color": Color(1.0, 0.62, 0.24), "energy": 2.4, "range": 8.5, "shadow": false})

	return mill_wheel


func _build_quarry_terrace(b: _MaterialBatcher, col_body: StaticBody3D, glow_b: _MaterialBatcher, cx: float, cz: float) -> void:
	var qy := ground_y_at(cx, cz)
	# Timber jib crane derrick
	b.add_cylinder("dark_beam", Vector3(cx - 2.0, qy - 1.5, cz - 2.0), 0.30, 0.24, 9.2, 8)
	b.add_box_xf("oak_timber", Transform3D(Basis.from_euler(Vector3(0.0, 0.45, -0.48)), Vector3(cx + 0.6, qy + 6.4, cz - 0.8)), Vector3(6.8, 0.28, 0.28))
	b.add_box("forged_iron", Vector3(cx + 3.0, qy + 5.0, cz + 0.4), Vector3(0.14, 3.2, 0.14))
	# Stacked quarried ashlar blocks
	for bi in 4:
		var bx := cx + 3.2 + float(bi % 2) * 1.65
		var bz := cz + 1.8 + float(bi / 2) * 1.45
		var by := ground_y_at(bx, bz)
		b.add_box("dressed_ashlar", Vector3(bx, by + 0.35, bz), Vector3(1.45, 1.35, 1.25), float(bi) * 0.12)
	# Prospector lean-to shelter
	_add_timber_house(b, col_body, glow_b, "quarry_shed", "Northern Pine Uplands & Quarry", cx - 9.5, cz + 4.5, 5.8, 4.4, 2.8, 1.9, 0.52, "oak_timber", "roof_slate", false, false, false)
	_register_clearance_circle(cx, cz, 12.0)


func _build_farmlands_district(b: _MaterialBatcher, col_body: StaticBody3D, glow_b: _MaterialBatcher) -> void:
	# 1. Farmstead Barn (+112, +18)
	_add_timber_house(b, col_body, glow_b, "farmstead_barn", "East Terraced Farmlands", 112.0, 18.0, 13.6, 8.8, 4.8, 3.6, -1.35, "oak_timber", "roof_thatch", false, false, false)

	# 2. Four sculptural golden Haystacks near the barn & terraces!
	for hs: Array in [[96.0, 28.0, 2.1], [101.5, 31.0, 1.85], [128.0, 12.0, 2.2], [154.0, 42.0, 2.0]]:
		var hx := float(hs[0])
		var hz := float(hs[1])
		var hr := float(hs[2])
		var hy := ground_y_at(hx, hz)
		b.add_cylinder("wheat_gold", Vector3(hx, hy - 0.5, hz), hr, hr * 0.92, 1.9, 10)
		b.add_cylinder("wheat_gold", Vector3(hx, hy + 1.4, hz), hr * 0.95, 0.18, 1.6, 10)
		_register_clearance_circle(hx, hz, hr + 1.2)

	# 3. Terraced Dry-Stone Field Walls stepping along farmland contours!
	var wall_runs: Array[Array] = [
		[Vector2(76.0, 22.0), Vector2(76.0, 78.0)],
		[Vector2(114.0, 32.0), Vector2(114.0, 82.0)],
		[Vector2(150.0, 24.0), Vector2(150.0, 80.0)],
		[Vector2(76.0, 82.0), Vector2(168.0, 82.0)],
	]
	for run: Array in wall_runs:
		var a := run[0] as Vector2
		var c := run[1] as Vector2
		var seg_n := maxi(3, int(round(a.distance_to(c) / 6.0)))
		for s in seg_n:
			var p0 := a.lerp(c, float(s) / float(seg_n))
			var p1 := a.lerp(c, float(s + 1) / float(seg_n))
			var mid := (p0 + p1) * 0.5
			var my := ground_y_at(mid.x, mid.y)
			var ang := atan2(p1.x - p0.x, p1.y - p0.y)
			b.add_box("cobble_stone", Vector3(mid.x, my + 0.18, mid.y), Vector3(0.68, 1.45, p0.distance_to(p1) + 0.18), ang, Color(0.95, 0.94, 0.91), 0.62)

	# 4. Roadside Waypost Signpost & Timber Wayside Shrine (+88, -6) along East Caravan Highroad!
	var sx := 88.0
	var sz := -6.0
	var sy := ground_y_at(sx, sz)
	b.add_box("dressed_ashlar", Vector3(sx, sy - 0.6, sz), Vector3(2.2, 1.9, 2.2))
	b.add_box("oak_timber", Vector3(sx, sy + 1.65, sz), Vector3(0.32, 2.6, 0.32))
	b.add_gable_roof("roof_thatch", "oak_timber", Vector3(sx, sy + 2.8, sz), 1.9, 1.9, 0.95, 0.25, 0.0)
	glow_b.add_box("window_glow", Vector3(sx, sy + 2.15, sz), Vector3(0.34, 0.42, 0.34), 0.0, Color(1.0, 0.84, 0.48), 1.0)
	light_specs.append({"pos": Vector3(sx, sy + 2.25, sz), "color": Color(1.0, 0.80, 0.44), "energy": 1.8, "range": 8.0, "shadow": false})
	# Directional fingerpost beside the shrine
	var pxy := ground_y_at(sx - 4.2, sz + 3.2)
	b.add_cylinder("dark_beam", Vector3(sx - 4.2, pxy - 0.6, sz + 3.2), 0.14, 0.11, 3.6, 6)
	b.add_box("oak_timber", Vector3(sx - 3.6, pxy + 2.55, sz + 3.2), Vector3(1.4, 0.28, 0.08), -0.15)
	b.add_box("oak_timber", Vector3(sx - 4.8, pxy + 2.15, sz + 3.2), Vector3(1.3, 0.28, 0.08), 0.20)
	_register_clearance_circle(sx, sz, 4.5)


func _build_standing_stones(b: _MaterialBatcher, col_body: StaticBody3D, glow_b: _MaterialBatcher, cx: float, cz: float) -> void:
	var ring_r := 12.2
	var stone_count := 7
	for i in stone_count:
		var ang := (float(i) / float(stone_count)) * TAU + 0.28
		var sx := cx + cos(ang) * ring_r
		var sz := cz + sin(ang) * ring_r
		var sy := ground_y_at(sx, sz)
		var h := 4.4 + _hash2(i, 17, seed_val) * 1.9
		var tx := (_hash2(i, 31, seed_val) - 0.5) * 0.22
		var tz := (_hash2(i, 47, seed_val) - 0.5) * 0.22
		b.add_cylinder("weathered_ruin_stone", Vector3(sx, sy - 1.6, sz), 0.92, 0.54, h + 1.6, 6, ang, tx, tz)
		glow_b.add_box("window_glow", Vector3(sx - cos(ang) * 0.52, sy + h * 0.45, sz - sin(ang) * 0.52), Vector3(0.24, 0.72, 0.14), -ang, Color(0.58, 0.88, 0.96), 1.0)
		_add_col_box(col_body, Vector3(sx, sy + h * 0.45, sz), Vector3(1.6, h, 1.6), ang)

	# Stepped mossy Altar Stone at the center of the circle
	var cy := ground_y_at(cx, cz)
	b.add_cylinder("weathered_ruin_stone", Vector3(cx, cy - 1.2, cz), 2.5, 2.3, 1.65, 8)
	b.add_box("dressed_ashlar", Vector3(cx, cy + 0.92, cz), Vector3(2.4, 0.95, 1.35), 0.35)
	light_specs.append({"pos": Vector3(cx, cy + 2.2, cz), "color": Color(0.64, 0.90, 1.0), "energy": 1.9, "range": 10.5, "shadow": false})
	_register_clearance_circle(cx, cz, ring_r + 3.5)
	building_records.append({
		"name": "elder_standing_stones",
		"district": "Deepwood Glade & Standing Stones",
		"pos": Vector3(cx, cy, cz),
		"footprint_min_y": cy - 1.6,
		"terrain_min_y": cy,
		"terrain_max_y": cy,
		"size": Vector3(ring_r * 2.0, 6.0, ring_r * 2.0),
		"grounded": true,
	})


func _build_watchtower_outpost(b: _MaterialBatcher, col_body: StaticBody3D, glow_b: _MaterialBatcher, cx: float, cz: float) -> void:
	var min_y := _min_corner_y(cx, cz, 4.5, 4.5)
	var base_y := _max_corner_y(cx, cz, 4.5, 4.5) + 0.15
	var found_bot := min_y - 3.2
	var fh := base_y - found_bot
	var tw := 7.2

	# 1. Deep rocky foundation + crumbling 2-storey square ruined keep!
	b.add_box("weathered_ruin_stone", Vector3(cx, (base_y + found_bot) * 0.5, cz), Vector3(tw + 0.8, fh, tw + 0.8), 0.0, Color.WHITE, 0.52)
	# Four thick perimeter stone walls with crumbled jagged heights & north doorway
	b.add_box("weathered_ruin_stone", Vector3(cx, base_y + 4.2, cz + tw * 0.5 - 0.55), Vector3(tw, 8.4, 1.1))
	b.add_box("weathered_ruin_stone", Vector3(cx - tw * 0.5 + 0.55, base_y + 3.8, cz), Vector3(1.1, 7.6, tw))
	b.add_box("weathered_ruin_stone", Vector3(cx + tw * 0.5 - 0.55, base_y + 3.4, cz), Vector3(1.1, 6.8, tw))
	# North wall split for doorway
	b.add_box("weathered_ruin_stone", Vector3(cx - 2.35, base_y + 3.6, cz - tw * 0.5 + 0.55), Vector3(2.5, 7.2, 1.1))
	b.add_box("weathered_ruin_stone", Vector3(cx + 2.35, base_y + 3.2, cz - tw * 0.5 + 0.55), Vector3(2.5, 6.4, 1.1))
	b.add_box("dressed_ashlar", Vector3(cx, base_y + 3.2, cz - tw * 0.5 + 0.55), Vector3(2.4, 0.65, 1.15))

	# Broken toothed battlements & wooden upper watch deck
	for bi in 4:
		var bx := cx - 3.0 + float(bi) * 2.0
		b.add_box("dressed_ashlar", Vector3(bx, base_y + 8.85, cz + tw * 0.5 - 0.55), Vector3(1.05, 1.15, 0.95))
	b.add_box("oak_timber", Vector3(cx, base_y + 5.1, cz), Vector3(tw - 1.4, 0.34, tw - 1.4))
	# Crimson bandit watch pennant flying above the ruin
	b.add_cylinder("dark_beam", Vector3(cx - 2.8, base_y + 7.2, cz + 2.8), 0.12, 0.08, 4.4, 6)
	b.add_box("banner_crimson", Vector3(cx - 1.9, base_y + 10.6, cz + 2.8), Vector3(1.75, 1.15, 0.08))

	# Sharpened palisade stakes arcing around north-west bandit camp approach
	for pi in 11:
		var ang := -2.35 + float(pi) * 0.24
		var px := cx + cos(ang) * 11.2
		var pz := cz + sin(ang) * 11.2
		var py := ground_y_at(px, pz)
		b.add_cylinder("oak_timber", Vector3(px, py - 0.8, pz), 0.20, 0.05, 3.1, 6, ang, 0.18, 0.0)

	# Bandit campfire ring & supply crates in courtyard north of tower
	var cfx := cx + 2.4
	var cfz := cz - 7.8
	var cfy := ground_y_at(cfx, cfz)
	b.add_cylinder("cobble_stone", Vector3(cfx, cfy - 0.2, cfz), 1.05, 0.95, 0.45, 8)
	glow_b.add_cylinder("ember_glow", Vector3(cfx, cfy + 0.06, cfz), 0.58, 0.30, 0.30, 6, 0.0, 0.0, 0.0, Color(1.0, 0.46, 0.12))
	b.add_box("oak_timber", Vector3(cfx + 2.4, cfy + 0.42, cfz + 0.8), Vector3(0.95, 0.85, 0.95), 0.25)
	b.add_box("oak_timber", Vector3(cfx + 3.2, cfy + 0.35, cfz - 0.2), Vector3(0.75, 0.70, 0.75), -0.4)
	var bfire := Vector3(cfx, cfy + 0.45, cfz)
	campfires.append(bfire)
	fire_sources.append(bfire)
	light_specs.append({"pos": bfire + Vector3(0.0, 0.65, 0.0), "color": Color(1.0, 0.54, 0.18), "energy": 3.0, "range": 12.0, "shadow": false})

	_add_col_box(col_body, Vector3(cx, base_y + 4.0, cz + tw * 0.5 - 0.55), Vector3(tw, 8.2, 1.15))
	_add_col_box(col_body, Vector3(cx - tw * 0.5 + 0.55, base_y + 3.8, cz), Vector3(1.15, 7.6, tw))
	_add_col_box(col_body, Vector3(cx + tw * 0.5 - 0.55, base_y + 3.4, cz), Vector3(1.15, 6.8, tw))
	_register_clearance_circle(cx, cz, 13.5)
	building_records.append({
		"name": "ruined_watchtower",
		"district": "Watchtower Crag & Sunken Barrow",
		"pos": Vector3(cx, base_y, cz),
		"footprint_min_y": found_bot,
		"terrain_min_y": min_y,
		"terrain_max_y": base_y,
		"size": Vector3(tw, 9.5, tw),
		"grounded": found_bot <= min_y - 1.0,
	})


func _build_sunken_barrow_archway(b: _MaterialBatcher, col_body: StaticBody3D, glow_b: _MaterialBatcher, cx: float, cz: float) -> void:
	var min_y := _min_corner_y(cx, cz, 4.2, 3.2)
	var base_y := ground_y_at(cx, cz)
	var found_bot := min_y - 2.8

	# Massive mossy stone burial portal recessed into the cliff face of Watchtower Crag!
	for sx: float in [-2.6, 2.6]:
		b.add_box("weathered_ruin_stone", Vector3(cx + sx, (base_y + 5.2 + found_bot) * 0.5, cz + 1.2), Vector3(1.9, base_y + 5.2 - found_bot, 3.8), 0.0, Color.WHITE, 0.55)
	b.add_box("dressed_ashlar", Vector3(cx, base_y + 5.4, cz + 1.2), Vector3(7.6, 1.45, 4.0), 0.0, Color(0.88, 0.89, 0.86), 0.72)
	b.add_box("weathered_ruin_stone", Vector3(cx, base_y + 6.45, cz + 1.6), Vector3(6.2, 1.10, 3.2))
	# Recessed shadowed stone threshold & dark dungeon backplate
	b.add_box("dark_beam", Vector3(cx, base_y + 2.35, cz + 2.6), Vector3(3.4, 4.7, 0.45), 0.0, Color(0.18, 0.16, 0.16), 0.25)
	b.add_box("cobble_stone", Vector3(cx, base_y - 0.6, cz - 0.8), Vector3(6.8, 1.5, 4.2))

	# Twin carved stone-and-iron brazier pillars flanking the barrow mouth!
	for sx: float in [-3.4, 3.4]:
		var by := ground_y_at(cx + sx, cz - 2.4)
		b.add_cylinder("weathered_ruin_stone", Vector3(cx + sx, by - 1.2, cz - 2.4), 0.65, 0.52, 2.95, 8)
		b.add_cylinder("forged_iron", Vector3(cx + sx, by + 1.75, cz - 2.4), 0.56, 0.68, 0.45, 8)
		glow_b.add_cylinder("ember_glow", Vector3(cx + sx, by + 2.08, cz - 2.4), 0.46, 0.22, 0.36, 6, 0.0, 0.0, 0.0, Color(1.0, 0.52, 0.14))
		var bp := Vector3(cx + sx, by + 2.35, cz - 2.4)
		fire_sources.append(bp)
		light_specs.append({"pos": bp, "color": Color(1.0, 0.58, 0.22), "energy": 2.4, "range": 9.5, "shadow": false})

	_add_col_box(col_body, Vector3(cx - 2.6, base_y + 2.6, cz + 1.2), Vector3(1.9, 5.4, 3.8))
	_add_col_box(col_body, Vector3(cx + 2.6, base_y + 2.6, cz + 1.2), Vector3(1.9, 5.4, 3.8))
	_register_clearance_rect(cx, cz, 5.8, 5.2)
	doors.append({"name": "sunken_barrow_archway", "district": "Watchtower Crag & Sunken Barrow", "pos": Vector3(cx, base_y, cz - 1.5)})
	building_records.append({
		"name": "sunken_barrow_archway",
		"district": "Watchtower Crag & Sunken Barrow",
		"pos": Vector3(cx, base_y, cz),
		"footprint_min_y": found_bot,
		"terrain_min_y": min_y,
		"terrain_max_y": base_y,
		"size": Vector3(7.6, 7.0, 4.2),
		"grounded": found_bot <= min_y - 1.0,
	})


# ===================================================================== Dynamic Deed-Responsive Tithe Granary

## Rebuilds ONLY the Tithe Granary mesh cleanly on live deeds (intact / arson ruin / grain relief!).
func rebuild_dynamic_granary(granary_root: Node3D, col_body: StaticBody3D, state: Dictionary = {}) -> int:
	for i in range(granary_root.get_child_count() - 1, -1, -1):
		var ch := granary_root.get_child(i)
		granary_root.remove_child(ch)
		ch.free()

	var burned := bool(state.get("granary_burned", false))
	var resupplied := bool(state.get("granary_resupplied", false))

	var cx := 28.0
	var cz := -26.0
	var yaw := -0.65
	var w := 10.6
	var d := 7.6
	var min_y := _min_corner_y(cx, cz, w * 0.55, d * 0.55)
	var base_y := _max_corner_y(cx, cz, w * 0.55, d * 0.55) + 0.25
	var found_bot := min_y - 2.6
	var fh := base_y - found_bot
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, base_y, cz))

	var b := _MaterialBatcher.new()
	# Anchored stone staddle foundation
	b.add_box_xf("cobble_stone", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -fh * 0.5, 0.0)), Vector3(w + 0.5, fh, d + 0.5), Color(0.75, 0.72, 0.70) if burned else Color.WHITE, 0.52)

	if burned:
		# Blackened collapsed arson shell with jagged charred rafters & ash rubble mound!
		var char_tint := Color(0.24, 0.21, 0.19)
		b.add_box_xf("weathered_ruin_stone", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.75, -d * 0.45)), Vector3(w, 1.5, 0.55), char_tint)
		b.add_box_xf("weathered_ruin_stone", xf * Transform3D(Basis.IDENTITY, Vector3(-w * 0.46, 0.95, 0.0)), Vector3(0.55, 1.9, d), char_tint)
		b.add_box_xf("dark_beam", xf * Transform3D(Basis.from_euler(Vector3(0.18, 0.0, 0.42)), Vector3(-1.0, 1.45, 0.4)), Vector3(6.5, 0.34, 0.34), char_tint)
		b.add_box_xf("dark_beam", xf * Transform3D(Basis.from_euler(Vector3(-0.24, 0.15, -0.36)), Vector3(1.6, 1.25, -0.6)), Vector3(5.8, 0.32, 0.32), char_tint)
		b.add_cylinder("weathered_ruin_stone", Vector3(cx, base_y - 0.1, cz), 3.6, 0.8, 1.25, 8, 0.0, 0.0, 0.0, Color(0.32, 0.30, 0.28))
		var glow_mat := StandardMaterial3D.new()
		glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow_mat.albedo_color = Color(1.0, 0.42, 0.12)
		glow_mat.emission_enabled = true
		glow_mat.emission = Color(1.0, 0.38, 0.08)
		glow_mat.emission_energy_multiplier = 2.6
		b.mat_overrides["ember_bed"] = glow_mat
		b.add_cylinder("ember_bed", Vector3(cx, base_y + 0.55, cz), 1.85, 0.45, 0.42, 8)
	else:
		# Intact raised Tithe Granary with dressed-stone lower plinth, half-timber framing, overhanging thatch gable & hoist beam
		b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.0)), Vector3(w + 0.18, 1.04, d + 0.18), Color(0.96, 0.94, 0.89), 0.68)
		b.add_box_xf("plaster_ochre", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.52, 0.0)), Vector3(w, 2.96, d))
		for sx: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for sz: float in [-1.0, 1.0]:
				if sz > 0.0 and absf(sx) < 0.1:
					continue
				b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.49), 2.52, sz * (d * 0.5 + 0.03))), Vector3(0.24, 3.04, 0.18))
		for gy_g: float in [1.08, 3.90]:
			for sz: float in [-1.0, 1.0]:
				b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, gy_g, sz * (d * 0.5 + 0.04))), Vector3(w + 0.22, 0.22, 0.20))
			for sx: float in [-1.0, 1.0]:
				b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 + 0.04), gy_g, 0.0)), Vector3(0.20, 0.22, d + 0.22))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				b.add_strut_xf("dark_beam", xf, Vector3(sx * (w * 0.48), 2.75, sz * (d * 0.5 + 0.04)), Vector3(sx * (w * 0.48 - 1.1), 3.88, sz * (d * 0.5 + 0.04)), 0.16, 0.14)
		b.add_gable_roof("roof_thatch", "plaster_ochre", Vector3(cx, base_y + 4.0, cz), w, d, 3.2, 0.74, yaw)
		b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 5.4, d * 0.5 + 0.95)), Vector3(0.24, 0.24, 2.2))
		# Heavy oak double barn doors + stone doorstep + loft hatch shutters
		b.add_box_xf("dressed_ashlar", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.35, d * 0.5 + 0.45)), Vector3(2.45, 0.92, 1.05))
		b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, d * 0.5 + 0.06)), Vector3(1.85, 2.5, 0.16))
		b.add_box_xf("dark_beam", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.58, d * 0.5 + 0.10)), Vector3(2.25, 0.24, 0.24))
		b.add_box_xf("oak_timber", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 4.75, d * 0.5 + 0.08)), Vector3(1.15, 1.15, 0.14))
		b.add_box_xf("forged_iron", xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, d * 0.5 + 0.15)), Vector3(1.75, 0.08, 0.04))
		if resupplied:
			# Golden grain sacks & crimson harvest relief banners outside granary yard!
			for s_i in 5:
				b.add_cylinder("wheat_gold", xf * Vector3(-2.6 + float(s_i) * 1.15, 0.0, d * 0.5 + 1.45), 0.48, 0.38, 0.95, 7)
			for b_s: float in [-3.4, 3.4]:
				b.add_cylinder("dark_beam", xf * Vector3(b_s, 0.0, d * 0.5 + 2.2), 0.10, 0.08, 3.8, 6)
				b.add_box_xf("banner_crimson", xf * Transform3D(Basis.IDENTITY, Vector3(b_s + 0.45, 3.0, d * 0.5 + 2.2)), Vector3(0.85, 1.2, 0.08))

	if col_body != null:
		_add_col_box(col_body, Vector3(cx, base_y + 2.2, cz), Vector3(w + 0.2, 4.8, d + 0.2), yaw)

	building_records.append({
		"name": "tithe_granary",
		"district": "Belorgard Village",
		"pos": Vector3(cx, base_y, cz),
		"footprint_min_y": found_bot,
		"terrain_min_y": min_y,
		"terrain_max_y": base_y,
		"size": Vector3(w, 7.2, d),
		"grounded": found_bot <= min_y - 1.0,
	})
	return b.commit_to(granary_root, "Granary", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


# ===================================================================== Swaying Golden Wheat Fields (1 Draw Call!)

## Spawns ~1,600 golden swaying wheat-stalk tufts across the 3 East Terraced Farmland strips in 1 draw call!
func build_wheat_fields_multimesh(parent: Node3D) -> MultiMeshInstance3D:
	var strips: Array[Rect2] = [
		Rect2(80.0, 26.0, 28.0, 48.0),
		Rect2(118.0, 34.0, 28.0, 44.0),
		Rect2(154.0, 28.0, 22.0, 46.0),
	]
	var xforms: Array[Transform3D] = []
	var customs: Array[Color] = []

	var step := 1.75
	for r_i in strips.size():
		var rect := strips[r_i]
		var cols := int(floor(rect.size.x / step))
		var rows := int(floor(rect.size.y / step))
		for rz in rows:
			for cx in cols:
				var jx := _hash2(cx + r_i * 199, rz, seed_val + 401)
				var jz := _hash2(cx, rz + r_i * 211, seed_val + 409)
				var wx := rect.position.x + (float(cx) + 0.15 + jx * 0.70) * step
				var wz := rect.position.y + (float(rz) + 0.15 + jz * 0.70) * step
				if not _is_building_clear(wx, wz):
					continue
				var wy := sample_grid_height(wx, wz)
				var yaw := _hash2(cx * 3, rz * 5, seed_val + 421) * TAU
				var sc_xz := 1.15 + jx * 0.45
				var sc_y := 1.55 + jz * 0.45
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3(sc_xz, sc_y, sc_xz))
				xforms.append(Transform3D(basis, Vector3(wx, wy - 0.04, wz)))
				customs.append(Color(0.85 + jx * 0.15, jz, 1.15 + jx * 0.35, 0.75))

	if xforms.is_empty():
		return null

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _FoliageScatter.build_grass_tuft_mesh()
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_custom_data(i, customs[i])

	var mat := (_PropMats.get_foliage_material("meadow_grass")).duplicate() as ShaderMaterial
	mat.set_shader_parameter(&"root_color", Color(0.46, 0.39, 0.14))
	mat.set_shader_parameter(&"tip_color", Color(0.86, 0.72, 0.26))
	mat.set_shader_parameter(&"warm_tint", Color(0.94, 0.78, 0.30))
	mat.set_shader_parameter(&"cool_tint", Color(0.72, 0.62, 0.24))
	mat.set_shader_parameter(&"sway_amplitude", 0.22)
	mat.set_shader_parameter(&"fade_start", 85.0)
	mat.set_shader_parameter(&"fade_end", 125.0)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FarmlandWheatFields"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 130.0
	parent.add_child(mmi)
	return mmi


## Computes a deterministic SHA-256 digest of the sculpted valley landscape, landmarks & architecture.
func compute_digest(foliage_digest: String = "") -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(("seed=%d|biome=%s|min=%.3f|max=%.3f|bldgs=%d|" % [
		seed_val, String(biome_id), min_height, max_height, building_records.size(),
	]).to_utf8_buffer())
	# Sample 64 grid checkpoints across the entire 512 m x 512 m basin
	var hbuf := PackedInt32Array()
	hbuf.resize(64)
	var idx := 0
	for iz in range(16, GRID_VERTS, 32):
		for ix in range(16, GRID_VERTS, 32):
			if idx < 64:
				hbuf[idx] = int(round(height_grid[iz * GRID_VERTS + ix] * 1000.0))
				idx += 1
	hc.update(hbuf.to_byte_array())
	var lkeys := landmarks.keys()
	lkeys.sort()
	for lk: Variant in lkeys:
		var lv: Vector3 = landmarks[lk] as Vector3
		hc.update(("%s:%.2f,%.2f,%.2f|" % [String(lk), lv.x, lv.y, lv.z]).to_utf8_buffer())
	if foliage_digest != "":
		hc.update(("flora=" + foliage_digest).to_utf8_buffer())
	return hc.finish().hex_encode()
