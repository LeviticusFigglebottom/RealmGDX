class_name OrganicFoliageScatter
extends Node3D
## Procedural smooth organic flora mesh library and deterministic GPU-instanced
## MultiMeshInstance3D scatter system for RealmGDX landscapes.
##
## Builds sculpted, smooth-normal ArrayMeshes (zero cubes / voxel confetti) for grass tufts,
## wildflower clusters, woodland ferns, river reeds, mossy boulders, and 4 European medieval
## tree species (oak, willow, pine, spruce), then batches thousands of instances across a
## region into <= 13 MultiMeshInstance3D draw calls with optional batched trunk/boulder colliders.

const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

const TREE_SPECIES: PackedStringArray = ["oak", "willow", "pine", "spruce"]

const VIS_RANGE_GRASS := 78.0
const VIS_RANGE_FLOWERS := 72.0
const VIS_RANGE_FERNS := 85.0
const VIS_RANGE_REEDS := 95.0
const VIS_RANGE_BOULDERS := 180.0
const VIS_RANGE_TREES := 260.0


## Lightweight indexed mesh builder producing deterministic ArrayMeshes with
## vertices, smooth normals, UVs, vertex colors, and triangle indices.
class _MeshBuf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func add_vertex(pos: Vector3, normal: Vector3, uv: Vector2, col: Color) -> int:
		var idx := verts.size()
		verts.append(pos)
		normals.append(normal.normalized() if normal.length_squared() > 1e-8 else Vector3.UP)
		uvs.append(uv)
		colors.append(col)
		return idx

	func add_tri(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func add_quad(a: int, b: int, c: int, d: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)
		indices.append(a)
		indices.append(c)
		indices.append(d)

	func recompute_smooth_normals() -> void:
		var n := verts.size()
		var acc := PackedVector3Array()
		acc.resize(n)
		for i in n:
			acc[i] = Vector3.ZERO
		@warning_ignore("integer_division")
		var tri_count := indices.size() / 3
		for t in tri_count:
			var ia := indices[t * 3]
			var ib := indices[t * 3 + 1]
			var ic := indices[t * 3 + 2]
			var e1 := verts[ib] - verts[ia]
			var e2 := verts[ic] - verts[ia]
			var fn := e2.cross(e1)
			acc[ia] += fn
			acc[ib] += fn
			acc[ic] += fn
		for i in n:
			var v := acc[i]
			normals[i] = v.normalized() if v.length_squared() > 1e-10 else Vector3.UP

	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		if verts.is_empty() or indices.is_empty():
			return mesh
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


# ===================================================================== Procedural Organic Meshes

## Builds a 7-blade curved, tapered arching grass tuft ArrayMesh.
## UV.y = 1.0 at ground root, 0.0 at sunlit tip so roots stay strictly anchored in wind.
static func build_grass_tuft_mesh() -> ArrayMesh:
	var buf := _MeshBuf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41001

	var blade_count := 7
	for i in blade_count:
		var angle := (float(i) / float(blade_count)) * TAU + rng.randf_range(-0.32, 0.32)
		var radial := rng.randf_range(0.03, 0.16)
		var base_pos := Vector3(cos(angle) * radial, 0.0, sin(angle) * radial)
		var out_dir := Vector3(cos(angle), 0.0, sin(angle)).normalized()
		var side_dir := Vector3(-out_dir.z, 0.0, out_dir.x)

		var height := rng.randf_range(0.36, 0.60)
		var lean := rng.randf_range(0.14, 0.30)
		var base_half_w := rng.randf_range(0.024, 0.033)

		var root_col := Color(0.76, 0.82, 0.70, 1.0)
		var tip_col := Color(1.0, 0.99, 0.86, 1.0)
		_append_curved_blade(
			buf, base_pos, out_dir, side_dir, height, lean, base_half_w,
			4, 0.0, 0.65, root_col, tip_col, 1.0
		)

	return buf.commit()


## Builds a meadow wildflower cluster with curved base leaves, slender arching stems,
## and 5-petal cupped blossoms (UV.x in 0.80..1.0 enables per-instance flower palette tinting).
static func build_wildflower_cluster_mesh() -> ArrayMesh:
	var buf := _MeshBuf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41002

	# Base foliage leaves (UV.x <= 0.55 -> stays lush green).
	for i in 5:
		var angle := (float(i) / 5.0) * TAU + rng.randf_range(-0.25, 0.25)
		var out_dir := Vector3(cos(angle), 0.0, sin(angle)).normalized()
		var side_dir := Vector3(-out_dir.z, 0.0, out_dir.x)
		var base_pos := out_dir * rng.randf_range(0.02, 0.10)
		_append_curved_blade(
			buf, base_pos, out_dir, side_dir,
			rng.randf_range(0.24, 0.38), rng.randf_range(0.16, 0.26), 0.024,
			3, 0.0, 0.50, Color(0.64, 0.78, 0.54, 1.0), Color(0.84, 0.94, 0.68, 1.0), 1.0
		)

	# 5 arching flower stalks crowned with 5-petal cupped blossom rosettes.
	for i in 5:
		var angle := (float(i) / 5.0) * TAU + 0.35 + rng.randf_range(-0.22, 0.22)
		var out_dir := Vector3(cos(angle), 0.0, sin(angle)).normalized()
		var side_dir := Vector3(-out_dir.z, 0.0, out_dir.x)
		var base_pos := out_dir * rng.randf_range(0.03, 0.12)
		var stem_h := rng.randf_range(0.38, 0.62)
		var stem_lean := rng.randf_range(0.10, 0.22)

		_append_curved_blade(
			buf, base_pos, out_dir, side_dir,
			stem_h, stem_lean, 0.011,
			3, 0.05, 0.45, Color(0.56, 0.72, 0.46, 1.0), Color(0.74, 0.88, 0.56, 1.0), 1.0
		)

		var crown := base_pos + out_dir * stem_lean + Vector3(0.0, stem_h * 0.96, 0.0)
		var tilt_axis := side_dir
		var blossom_up := (Vector3.UP + out_dir * 0.35).normalized()
		var b_tan := blossom_up.cross(tilt_axis).normalized()
		var b_bit := blossom_up.cross(b_tan).normalized()
		var petal_len := rng.randf_range(0.065, 0.095)
		var petal_w := petal_len * 0.48

		# Sculpted 5-petal cupped blossom (UV.x in 0.82..1.0 triggers blossom palette).
		for p in 5:
			var pa := (float(p) / 5.0) * TAU + float(i) * 0.5
			var pdir := (b_tan * cos(pa) + b_bit * sin(pa)).normalized()
			var pside := blossom_up.cross(pdir).normalized()
			var p0 := crown
			var p1 := crown + pdir * (petal_len * 0.52) - pside * petal_w + blossom_up * (petal_len * 0.18)
			var p2 := crown + pdir * (petal_len * 0.52) + pside * petal_w + blossom_up * (petal_len * 0.18)
			var p3 := crown + pdir * petal_len + blossom_up * (petal_len * 0.26)
			var nrm := (blossom_up + pdir * 0.25).normalized()
			var c_base := Color(0.95, 0.86, 0.52, 1.0)
			var c_tip := Color(1.0, 1.0, 1.0, 1.0)
			var i0 := buf.add_vertex(p0, blossom_up, Vector2(0.84, 0.08), c_base)
			var i1 := buf.add_vertex(p1, nrm, Vector2(0.92, 0.04), c_tip)
			var i2 := buf.add_vertex(p2, nrm, Vector2(0.92, 0.04), c_tip)
			var i3 := buf.add_vertex(p3, nrm, Vector2(0.98, 0.0), c_tip)
			buf.add_tri(i0, i1, i2)
			buf.add_tri(i1, i3, i2)

	return buf.commit()


## Builds a 6-frond gracefully arching broad woodland fern cluster with V-ribbed fronds.
static func build_fern_cluster_mesh() -> ArrayMesh:
	var buf := _MeshBuf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41003

	var frond_count := 6
	for i in frond_count:
		var angle := (float(i) / float(frond_count)) * TAU + rng.randf_range(-0.24, 0.24)
		var out_dir := Vector3(cos(angle), 0.0, sin(angle)).normalized()
		var side_dir := Vector3(-out_dir.z, 0.0, out_dir.x)
		var length := rng.randf_range(0.68, 0.96)
		var rise := rng.randf_range(0.42, 0.58)
		var max_half_w := rng.randf_range(0.14, 0.19)
		var segs := 6

		var ring_indices: Array[Vector3i] = []
		for s in range(segs + 1):
			var t := float(s) / float(segs)
			# Graceful fountain arch: climbs quickly, crests around t=0.55, droops softly toward tip.
			var reach := length * t
			var y := sin(t * PI * 0.78) * rise + (1.0 - t) * 0.04 * t
			var center := out_dir * reach + Vector3(0.0, maxf(y, 0.0), 0.0)
			# Broad scalloped fern silhouette (narrow petiole -> broad mid-frond -> pointed tip).
			var envelope := sin(pow(t, 0.72) * PI)
			var scallop := 0.88 + 0.12 * sin(t * TAU * 3.0)
			var hw := max_half_w * envelope * scallop
			var v_fold := hw * 0.26

			var uv_y := 1.0 - t
			var col_spine := Color(0.66, 0.78, 0.56, 1.0).lerp(Color(0.96, 1.0, 0.82, 1.0), t)
			var col_edge := col_spine * Color(0.92, 0.96, 0.90, 1.0)
			var n_mid := (Vector3.UP * 0.85 + out_dir * (0.25 - t * 0.45)).normalized()
			var n_l := (n_mid - side_dir * 0.35).normalized()
			var n_r := (n_mid + side_dir * 0.35).normalized()

			if s == segs:
				var itip := buf.add_vertex(center, n_mid, Vector2(0.5, 0.0), Color(0.98, 1.0, 0.84, 1.0))
				ring_indices.append(Vector3i(itip, itip, itip))
			else:
				var il := buf.add_vertex(center - side_dir * hw + Vector3(0.0, v_fold, 0.0), n_l, Vector2(0.0, uv_y), col_edge)
				var im := buf.add_vertex(center, n_mid, Vector2(0.5, uv_y), col_spine)
				var ir := buf.add_vertex(center + side_dir * hw + Vector3(0.0, v_fold, 0.0), n_r, Vector2(1.0, uv_y), col_edge)
				ring_indices.append(Vector3i(il, im, ir))

		for s in range(segs):
			var r0 := ring_indices[s]
			var r1 := ring_indices[s + 1]
			if s == segs - 1:
				buf.add_tri(r0.x, r1.y, r0.y)
				buf.add_tri(r0.y, r1.y, r0.z)
			else:
				buf.add_quad(r0.x, r1.x, r1.y, r0.y)
				buf.add_quad(r0.y, r1.y, r1.z, r0.z)

	return buf.commit()


## Builds tall slender riverside rushes and sculpted dark-brown cattail spikes.
static func build_river_reed_mesh() -> ArrayMesh:
	var buf := _MeshBuf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41004

	# 8 tall gracefully swaying rush blades.
	for i in 8:
		var angle := (float(i) / 8.0) * TAU + rng.randf_range(-0.28, 0.28)
		var out_dir := Vector3(cos(angle), 0.0, sin(angle)).normalized()
		var side_dir := Vector3(-out_dir.z, 0.0, out_dir.x)
		var base_pos := out_dir * rng.randf_range(0.04, 0.18)
		var height := rng.randf_range(1.05, 1.68)
		var lean := rng.randf_range(0.16, 0.38)
		_append_curved_blade(
			buf, base_pos, out_dir, side_dir,
			height, lean, rng.randf_range(0.022, 0.032),
			5, 0.0, 0.65,
			Color(0.72, 0.78, 0.62, 1.0),
			Color(1.0, 0.96, 0.78, 1.0),
			1.0
		)

	# 2 central cattail stalks with cylindrical chestnut-brown velvet seed heads.
	for c in 2:
		var ca := float(c) * PI + 0.65
		var cdir := Vector3(cos(ca), 0.0, sin(ca)).normalized()
		var base_p := cdir * 0.06
		var stalk_h := 1.48 if c == 0 else 1.24
		var lean_v := cdir * 0.14
		var pts: Array[Vector3] = [
			base_p,
			base_p + lean_v * 0.25 + Vector3(0.0, stalk_h * 0.40, 0.0),
			base_p + lean_v * 0.65 + Vector3(0.0, stalk_h * 0.72, 0.0),
			base_p + lean_v * 0.92 + Vector3(0.0, stalk_h * 0.90, 0.0),
			base_p + lean_v + Vector3(0.0, stalk_h, 0.0),
		]
		var stalk_r: Array[float] = [0.015, 0.013, 0.011, 0.009, 0.004]
		_append_tapered_tube(buf, pts, stalk_r, 5, 0.0, 1.0, 0.05, Color(0.68, 0.78, 0.56, 1.0))

		# Velvet cattail head along upper stalk.
		var h_pts: Array[Vector3] = [
			base_p + lean_v * 0.62 + Vector3(0.0, stalk_h * 0.69, 0.0),
			base_p + lean_v * 0.67 + Vector3(0.0, stalk_h * 0.72, 0.0),
			base_p + lean_v * 0.85 + Vector3(0.0, stalk_h * 0.86, 0.0),
			base_p + lean_v * 0.90 + Vector3(0.0, stalk_h * 0.89, 0.0),
		]
		var h_r: Array[float] = [0.014, 0.036, 0.035, 0.012]
		_append_tapered_tube(buf, h_pts, h_r, 6, 0.0, 0.30, 0.10, Color(0.38, 0.22, 0.13, 1.0))

	return buf.commit()


## Builds a deterministic organic faceted-and-smoothed mossy boulder ArrayMesh
## with a flat stable embedded base so boulders never float on hillside slopes.
static func build_mossy_boulder_mesh(seed_val: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val * 2654435761 + 97

	# Build a 2x-subdivided unit icosphere (162 vertices, 320 triangles).
	var ico := _build_subdivided_icosphere(2)
	var raw_verts: PackedVector3Array = ico["verts"]
	var raw_indices: PackedInt32Array = ico["indices"]

	# Deterministic fracture cleavage planes + organic directional rock squash.
	var planes: Array[Vector4] = []
	for p in 6:
		var d := Vector3(
			rng.randf_range(-1.0, 1.0),
			rng.randf_range(-0.6, 1.0),
			rng.randf_range(-1.0, 1.0)
		).normalized()
		planes.append(Vector4(d.x, d.y, d.z, rng.randf_range(0.72, 0.94)))

	var sx := rng.randf_range(0.95, 1.28)
	var sy := rng.randf_range(0.64, 0.88)
	var sz := rng.randf_range(0.90, 1.22)
	var ph1 := rng.randf_range(0.0, TAU)
	var ph2 := rng.randf_range(0.0, TAU)
	var ph3 := rng.randf_range(0.0, TAU)

	var buf := _MeshBuf.new()
	for i in raw_verts.size():
		var dir := raw_verts[i].normalized()
		var disp := 1.0
		disp += 0.13 * sin(dir.x * 3.1 + ph1) * cos(dir.z * 2.7 + ph2)
		disp += 0.08 * sin(dir.y * 4.3 + dir.x * 2.1 + ph3)
		disp += 0.05 * cos((dir.x - dir.z) * 5.2 + ph1 * 0.7)

		# Apply subtle natural granite cleavage facets.
		for pl: Vector4 in planes:
			var proj := dir.x * pl.x + dir.y * pl.y + dir.z * pl.z
			if proj > pl.w:
				var cut := (proj - pl.w) * 0.65
				disp -= cut

		var pos := Vector3(dir.x * sx, dir.y * sy, dir.z * sz) * maxf(disp, 0.45)

		# Flatten bottom cleanly into a stable base embedded slightly into sloped terrain.
		if pos.y < -0.26:
			pos.y = -0.26 + (pos.y + 0.26) * 0.15
		pos.y += 0.14  # Bottom rests near y = -0.16 so rock seats firmly in ground.

		# Spherical UV projection.
		var u := 0.5 + atan2(dir.z, dir.x) / TAU
		var v := 0.5 - asin(clampf(dir.y, -1.0, 1.0)) / PI
		# Ground contact AO packed in COLOR.a; subtle cool/warm granite tint in RGB.
		var base_ao := clampf(smoothstep(-0.18, 0.35, pos.y), 0.42, 1.0)
		var tone := 0.90 + 0.14 * clampf(disp - 0.8, 0.0, 1.0)
		var col := Color(tone, tone * 0.99, tone * 0.96, base_ao)
		buf.add_vertex(pos, dir, Vector2(u, v), col)

	for idx in raw_indices:
		buf.indices.append(idx)
	buf.recompute_smooth_normals()
	return buf.commit()


## Builds sculptural {"trunk": ArrayMesh, "canopy": ArrayMesh} pairs for 4 European
## valley tree species: "oak", "willow", "pine", and "spruce".
static func build_tree_meshes(species: String) -> Dictionary:
	match species:
		"oak":
			return _build_oak_tree()
		"willow":
			return _build_willow_tree()
		"pine":
			return _build_pine_tree()
		"spruce":
			return _build_spruce_tree()
		_:
			push_warning("OrganicFoliageScatter: unknown tree species '%s', defaulting to 'oak'" % species)
			return _build_oak_tree()


static func _build_oak_tree() -> Dictionary:
	var trunk_buf := _MeshBuf.new()
	var canopy_buf := _MeshBuf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 51001

	var bark_col := Color(0.92, 0.88, 0.82, 1.0)

	# Stout curved main trunk with deep root anchor (-0.45 m) and root flare buttresses.
	var trunk_pts: Array[Vector3] = [
		Vector3(0.0, -0.45, 0.0),
		Vector3(0.04, 0.45, -0.03),
		Vector3(0.10, 1.80, 0.05),
		Vector3(0.05, 3.25, 0.10),
		Vector3(-0.04, 4.45, 0.06),
		Vector3(-0.08, 5.85, -0.02),
	]
	var trunk_r: Array[float] = [0.76, 0.58, 0.46, 0.40, 0.30, 0.16]
	_append_tapered_tube(trunk_buf, trunk_pts, trunk_r, 8, 0.24, 0.0, 2.2, bark_col)

	# 5 sculpted root buttresses anchoring trunk solidly into slopes.
	for r in 5:
		var ra := (float(r) / 5.0) * TAU + rng.randf_range(-0.22, 0.22)
		var rdir := Vector3(cos(ra), 0.0, sin(ra))
		var r_pts: Array[Vector3] = [
			Vector3(0.0, 0.95, 0.0) + rdir * 0.28,
			rdir * 0.78 + Vector3(0.0, 0.22, 0.0),
			rdir * 1.28 + Vector3(0.0, -0.35, 0.0),
		]
		_append_tapered_tube(trunk_buf, r_pts, [0.24, 0.16, 0.07], 5, 0.0, 0.0, 0.6, bark_col * 0.85)

	# 5 gnarled spreading primary boughs clearing >= 2.6 m above ground + secondary forks.
	var crown_centers: Array[Dictionary] = [
		{"pos": Vector3(0.0, 7.75, 0.0), "rx": 3.0, "ry": 2.15, "rz": 2.9, "count": 26},
	]
	for b in 5:
		var ba := (float(b) / 5.0) * TAU + rng.randf_range(-0.25, 0.25)
		var bdir := Vector3(cos(ba), 0.0, sin(ba))
		var start_y := rng.randf_range(3.25, 4.35)
		var reach := rng.randf_range(2.9, 4.0)
		var end_y := start_y + rng.randf_range(2.1, 3.2)
		var p0 := Vector3(0.02, start_y, 0.04)
		var p1 := p0 + bdir * (reach * 0.48) + Vector3(0.0, (end_y - start_y) * 0.58, 0.0)
		var p2 := p0 + bdir * reach + Vector3(0.0, end_y - start_y, 0.0)
		_append_tapered_tube(trunk_buf, [p0, p1, p2], [0.24, 0.16, 0.08], 6, 0.0, 0.0, 1.2, bark_col)

		crown_centers.append({
			"pos": p2 + Vector3(0.0, 0.75, 0.0),
			"rx": rng.randf_range(2.05, 2.65),
			"ry": rng.randf_range(1.45, 1.85),
			"rz": rng.randf_range(2.05, 2.65),
			"count": 20,
		})

		# Secondary spreading twig fork.
		var sa := ba + rng.randf_range(0.55, 0.95) * (1.0 if b % 2 == 0 else -1.0)
		var sdir := Vector3(cos(sa), 0.0, sin(sa))
		var sp2 := p1 + sdir * rng.randf_range(1.5, 2.2) + Vector3(0.0, rng.randf_range(1.1, 1.7), 0.0)
		_append_tapered_tube(trunk_buf, [p1, sp2], [0.13, 0.06], 5, 0.0, 0.0, 0.8, bark_col)
		crown_centers.append({
			"pos": sp2 + Vector3(0.0, 0.55, 0.0),
			"rx": 1.75,
			"ry": 1.25,
			"rz": 1.75,
			"count": 14,
		})

	# Layered overlapping curved leaf-bough frond canopy clusters.
	for c: Dictionary in crown_centers:
		_append_canopy_frond_cluster(
			canopy_buf,
			c["pos"] as Vector3,
			float(c["rx"]),
			float(c["ry"]),
			float(c["rz"]),
			rng,
			int(c["count"]),
			Color(0.76, 0.84, 0.68, 0.85),
			Color(1.0, 0.99, 0.86, 1.0),
			0.18
		)

	trunk_buf.recompute_smooth_normals()
	return {"trunk": trunk_buf.commit(), "canopy": canopy_buf.commit()}


static func _build_willow_tree() -> Dictionary:
	var trunk_buf := _MeshBuf.new()
	var canopy_buf := _MeshBuf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 51002

	var bark_col := Color(0.84, 0.82, 0.74, 1.0)

	# Gracefully leaning riverside willow trunk.
	var trunk_pts: Array[Vector3] = [
		Vector3(0.0, -0.45, 0.0),
		Vector3(0.14, 0.65, 0.06),
		Vector3(0.42, 1.95, 0.16),
		Vector3(0.68, 3.25, 0.22),
		Vector3(0.80, 4.50, 0.24),
	]
	_append_tapered_tube(trunk_buf, trunk_pts, [0.62, 0.46, 0.37, 0.30, 0.16], 8, 0.20, 0.0, 2.0, bark_col)

	for r in 4:
		var ra := (float(r) / 4.0) * TAU + 0.3
		var rdir := Vector3(cos(ra), 0.0, sin(ra))
		_append_tapered_tube(
			trunk_buf,
			[Vector3(0.05, 0.85, 0.02) + rdir * 0.22, rdir * 1.1 + Vector3(0.0, -0.35, 0.0)],
			[0.19, 0.06], 5, 0.0, 0.0, 0.5, bark_col * 0.85
		)

	# Upper airy crown dome.
	_append_canopy_frond_cluster(
		canopy_buf, Vector3(0.78, 6.25, 0.24), 2.75, 1.75, 2.65, rng, 24,
		Color(0.78, 0.88, 0.78, 0.85), Color(0.98, 1.0, 0.90, 1.0), 0.32
	)

	# 5 sweeping curved willow boughs + gracefully drooping willow frond curtains.
	for b in 5:
		var ba := (float(b) / 5.0) * TAU + rng.randf_range(-0.20, 0.20)
		var bdir := Vector3(cos(ba), 0.0, sin(ba))
		var p0 := Vector3(0.66, 3.45 + rng.randf_range(-0.25, 0.45), 0.22)
		var p1 := p0 + bdir * 1.85 + Vector3(0.0, 1.65, 0.0)
		var p2 := p0 + bdir * 3.55 + Vector3(0.0, 1.95, 0.0)
		_append_tapered_tube(trunk_buf, [p0, p1, p2], [0.20, 0.13, 0.06], 6, 0.0, 0.0, 1.2, bark_col)

		_append_canopy_frond_cluster(
			canopy_buf, p2 + Vector3(0.0, 0.55, 0.0), 1.95, 1.25, 1.95, rng, 14,
			Color(0.76, 0.86, 0.76, 0.88), Color(0.96, 1.0, 0.88, 1.0), 0.36
		)

		# 5 drooping willow frond curtains cascading down from each arched bough.
		for w in 5:
			var wt := 0.42 + float(w) * 0.14
			var anchor := p0.lerp(p2, wt) + Vector3(
				rng.randf_range(-0.55, 0.55),
				rng.randf_range(0.35, 1.10),
				rng.randf_range(-0.55, 0.55)
			)
			var drop_len := rng.randf_range(2.1, 3.25)
			var out_n := Vector3(anchor.x - 0.65, 0.0, anchor.z - 0.22)
			out_n = out_n.normalized() if out_n.length_squared() > 1e-4 else bdir
			_append_willow_curtain(canopy_buf, anchor, out_n, drop_len, rng.randf_range(0.28, 0.42))

	trunk_buf.recompute_smooth_normals()
	return {"trunk": trunk_buf.commit(), "canopy": canopy_buf.commit()}


static func _build_pine_tree() -> Dictionary:
	var trunk_buf := _MeshBuf.new()
	var canopy_buf := _MeshBuf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 51003

	# Reddish-amber Scots/upland pine bark tint.
	var bark_col := Color(0.98, 0.78, 0.66, 1.0)
	var trunk_h := 12.6
	var trunk_pts: Array[Vector3] = [
		Vector3(0.0, -0.45, 0.0),
		Vector3(0.03, 1.8, -0.02),
		Vector3(0.08, 4.6, 0.04),
		Vector3(0.02, 7.8, 0.06),
		Vector3(-0.04, 10.4, 0.02),
		Vector3(0.0, trunk_h, 0.0),
	]
	_append_tapered_tube(trunk_buf, trunk_pts, [0.46, 0.36, 0.29, 0.21, 0.13, 0.05], 7, 0.16, 0.0, 3.4, bark_col)

	# 6 tiered radiating conifer bough whorls tapering naturally to a tufted spire.
	var tier_count := 6
	for t in tier_count:
		var frac := float(t) / float(tier_count - 1)
		var tier_y := lerpf(3.8, 11.4, frac)
		var tier_r := lerpf(3.45, 0.95, pow(frac, 0.88))
		var boughs := 7 if t < 3 else 5
		var twist := float(t) * 0.62

		for b in boughs:
			var ba := twist + (float(b) / float(boughs)) * TAU + rng.randf_range(-0.18, 0.18)
			var bdir := Vector3(cos(ba), 0.0, sin(ba))
			var b_len := tier_r * rng.randf_range(0.86, 1.12)
			var b_start := Vector3(0.0, tier_y, 0.0)
			var b_end := b_start + bdir * (b_len * 0.78) + Vector3(0.0, lerpf(0.28, 0.45, frac), 0.0)
			_append_tapered_tube(trunk_buf, [b_start, b_end], [lerpf(0.11, 0.05, frac), 0.03], 4, 0.0, 0.0, 0.7, bark_col)

			# Radiating needle-bough spray fan (gracefully arched, slightly upturned tip!).
			_append_conifer_bough_fan(
				canopy_buf, b_start + bdir * 0.20, bdir, b_len,
				lerpf(1.05, 0.48, frac),
				lerpf(-0.14, 0.35, frac),
				0.26,
				Color(0.70, 0.80, 0.74, 0.85),
				Color(0.95, 1.0, 0.90, 1.0)
			)

	# Organic tufted pine spire crown at summit.
	_append_canopy_frond_cluster(
		canopy_buf, Vector3(0.0, trunk_h + 0.15, 0.0), 1.05, 1.25, 1.05, rng, 12,
		Color(0.76, 0.86, 0.78, 0.9), Color(0.98, 1.0, 0.92, 1.0), 0.10
	)

	trunk_buf.recompute_smooth_normals()
	return {"trunk": trunk_buf.commit(), "canopy": canopy_buf.commit()}


static func _build_spruce_tree() -> Dictionary:
	var trunk_buf := _MeshBuf.new()
	var canopy_buf := _MeshBuf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 51004

	var bark_col := Color(0.72, 0.66, 0.60, 1.0)
	var trunk_h := 12.2
	var trunk_pts: Array[Vector3] = [
		Vector3(0.0, -0.45, 0.0),
		Vector3(0.0, 2.2, 0.0),
		Vector3(0.02, 5.5, -0.02),
		Vector3(0.0, 9.0, 0.01),
		Vector3(0.0, trunk_h, 0.0),
	]
	_append_tapered_tube(trunk_buf, trunk_pts, [0.44, 0.33, 0.24, 0.14, 0.04], 7, 0.18, 0.0, 3.2, bark_col)

	# 4 grounded alpine root buttresses.
	for r in 4:
		var ra := (float(r) / 4.0) * TAU + 0.4
		var rdir := Vector3(cos(ra), 0.0, sin(ra))
		_append_tapered_tube(
			trunk_buf,
			[Vector3(0.0, 0.72, 0.0) + rdir * 0.18, rdir * 0.92 + Vector3(0.0, -0.35, 0.0)],
			[0.16, 0.05], 5, 0.0, 0.0, 0.5, bark_col * 0.85
		)

	# 7 dense layered sweeping alpine conifer tiers starting at 2.4 m (walkable clearance!).
	var tier_count := 7
	for t in tier_count:
		var frac := float(t) / float(tier_count - 1)
		var tier_y := lerpf(2.45, 11.2, frac)
		var tier_r := lerpf(3.35, 0.72, pow(frac, 0.95))
		var boughs := 8 if t < 4 else 6
		var twist := float(t) * 0.51

		for b in boughs:
			var ba := twist + (float(b) / float(boughs)) * TAU + rng.randf_range(-0.15, 0.15)
			var bdir := Vector3(cos(ba), 0.0, sin(ba))
			var b_len := tier_r * rng.randf_range(0.88, 1.12)
			var b_start := Vector3(0.0, tier_y, 0.0)
			if t < 4:
				var b_end := b_start + bdir * (b_len * 0.68) + Vector3(0.0, lerpf(-0.34, -0.14, frac), 0.0)
				_append_tapered_tube(trunk_buf, [b_start, b_end], [lerpf(0.09, 0.05, frac), 0.025], 4, 0.0, 0.0, 0.6, bark_col)
			# Classic spruce boughs sweep gracefully downward then flick up slightly at tips!
			_append_conifer_bough_fan(
				canopy_buf, b_start + bdir * 0.16, bdir, b_len,
				lerpf(1.18, 0.42, frac),
				lerpf(-0.52, -0.10, frac),
				0.18,
				Color(0.64, 0.76, 0.70, 0.82),
				Color(0.92, 0.98, 0.88, 1.0)
			)

	# Sharp alpine spruce leader spire.
	for i in 4:
		var a := float(i) * PI * 0.5 + 0.3
		var d := Vector3(cos(a), 0.0, sin(a))
		_append_conifer_bough_fan(
			canopy_buf, Vector3(0.0, trunk_h - 0.55, 0.0), d, 0.58, 0.34, 0.65, 0.12,
			Color(0.72, 0.84, 0.76, 0.9), Color(0.96, 1.0, 0.92, 1.0)
		)

	trunk_buf.recompute_smooth_normals()
	return {"trunk": trunk_buf.commit(), "canopy": canopy_buf.commit()}


# ===================================================================== Mesh Geometry Helpers

static func _append_curved_blade(
	buf: _MeshBuf,
	base_pos: Vector3,
	out_dir: Vector3,
	side_dir: Vector3,
	height: float,
	lean: float,
	base_half_w: float,
	segs: int,
	uv_x_min: float,
	uv_x_max: float,
	root_col: Color,
	tip_col: Color,
	sway_a: float
) -> void:
	var prev_l := -1
	var prev_r := -1
	for s in range(segs + 1):
		var t := float(s) / float(segs)
		# Parabolic arch outward and subtle droop at the tip.
		var reach := lean * (t * t)
		var y := height * (t - 0.14 * t * t * t)
		var center := base_pos + out_dir * reach + Vector3(0.0, y, 0.0)
		var hw := base_half_w * (1.0 - t * 0.92)
		var uv_y := 1.0 - t
		var col := root_col.lerp(tip_col, t)
		col.a = sway_a
		var nrm := (Vector3.UP * 0.68 + out_dir * (0.32 - 0.15 * t)).normalized()

		if s == segs:
			var itip := buf.add_vertex(center, nrm, Vector2((uv_x_min + uv_x_max) * 0.5, 0.0), col)
			buf.add_tri(prev_l, itip, prev_r)
		else:
			var il := buf.add_vertex(center - side_dir * hw, nrm, Vector2(uv_x_min, uv_y), col)
			var ir := buf.add_vertex(center + side_dir * hw, nrm, Vector2(uv_x_max, uv_y), col)
			if s > 0:
				buf.add_quad(prev_l, il, ir, prev_r)
			prev_l = il
			prev_r = ir


static func _append_tapered_tube(
	buf: _MeshBuf,
	points: Array,
	radii: Array,
	sides: int,
	root_flare: float,
	uv_v0: float,
	uv_v1: float,
	col: Color
) -> void:
	if points.size() < 2:
		return
	var ring_starts: Array[int] = []
	var prev_up := Vector3.RIGHT
	for i in points.size():
		var p: Vector3 = points[i]
		var r: float = float(radii[mini(i, radii.size() - 1)])
		var tang: Vector3
		if i == 0:
			tang = ((points[1] as Vector3) - (points[0] as Vector3)).normalized()
		elif i == points.size() - 1:
			tang = ((points[i] as Vector3) - (points[i - 1] as Vector3)).normalized()
		else:
			tang = ((points[i + 1] as Vector3) - (points[i - 1] as Vector3)).normalized()
		if tang.length_squared() < 1e-6:
			tang = Vector3.UP

		# Parallel-transport orthonormal ring frame (zero twisting along curved limbs).
		var n1 := prev_up - tang * prev_up.dot(tang)
		if n1.length_squared() < 1e-5:
			var alt := Vector3.FORWARD if absf(tang.z) < 0.85 else Vector3.RIGHT
			n1 = alt - tang * alt.dot(tang)
		n1 = n1.normalized()
		var n2 := tang.cross(n1).normalized()
		prev_up = n1

		var frac := float(i) / float(points.size() - 1)
		var v_coord := lerpf(uv_v0, uv_v1, frac)
		var start_idx := buf.verts.size()
		ring_starts.append(start_idx)

		for s in range(sides + 1):
			var a := (float(s) / float(sides)) * TAU
			var radial := n1 * cos(a) + n2 * sin(a)
			# Optional organic 5-lobed root flare near trunk base.
			var flare := 1.0 + root_flare * (1.0 - minf(frac * 3.0, 1.0)) * (0.5 + 0.5 * cos(a * 5.0))
			var vpos := p + radial * (r * flare)
			var u_coord := float(s) / float(sides)
			var ao := clampf(0.65 + 0.35 * frac, 0.55, 1.0)
			buf.add_vertex(vpos, radial, Vector2(u_coord, v_coord), Color(col.r, col.g, col.b, ao))

	for i in range(points.size() - 1):
		var a0 := ring_starts[i]
		var b0 := ring_starts[i + 1]
		for s in sides:
			# Clockwise outward winding in Godot right-handed coordinates.
			buf.add_quad(a0 + s, b0 + s, b0 + s + 1, a0 + s + 1)


## Builds an organic layered cluster of arched, cupped multi-quad leaf fronds
## with spherical-outward smooth normals and shaded interior AO.
static func _append_canopy_frond_cluster(
	buf: _MeshBuf,
	center: Vector3,
	rx: float,
	ry: float,
	rz: float,
	rng: RandomNumberGenerator,
	frond_count: int,
	inner_col: Color,
	outer_col: Color,
	droop: float
) -> void:
	for i in frond_count:
		# Golden-angle Fibonacci hemisphere/ellipsoid distribution for lush even fullness.
		var fi := (float(i) + 0.5) / float(frond_count)
		var phi := acos(clampf(1.0 - 1.75 * fi, -0.82, 0.96))
		var theta := float(i) * 2.39996323 + rng.randf_range(-0.28, 0.28)
		var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta)).normalized()

		var shell := rng.randf_range(0.55, 1.02)
		var base_p := center + Vector3(dir.x * rx * shell * 0.45, dir.y * ry * shell * 0.45, dir.z * rz * shell * 0.45)
		var tip_p := center + Vector3(dir.x * rx * shell, dir.y * ry * shell - droop * (1.0 - maxf(dir.y, 0.0)), dir.z * rz * shell)
		var mid_p := base_p.lerp(tip_p, 0.52) + Vector3(0.0, ry * 0.14, 0.0)

		var axis := (tip_p - base_p).normalized()
		var side := axis.cross(Vector3.UP)
		if side.length_squared() < 1e-4:
			side = axis.cross(Vector3.RIGHT)
		side = side.normalized()
		var up_n := side.cross(axis).normalized()
		if up_n.y < 0.0:
			up_n = -up_n

		var frond_w := minf(rx, rz) * rng.randf_range(0.36, 0.52)
		var cup := frond_w * 0.22
		var sun_lift := clampf(0.45 + 0.55 * dir.y, 0.25, 1.0)
		var c_in := inner_col * lerpf(0.74, 1.0, sun_lift)
		var c_out := outer_col * lerpf(0.84, 1.06, sun_lift)
		c_in.a = 0.65
		c_out.a = 1.0

		var n_base := (dir * 0.65 + Vector3.UP * 0.35).normalized()
		var n_mid := (dir * 0.55 + up_n * 0.45).normalized()
		var n_tip := (dir * 0.72 + Vector3.UP * 0.28).normalized()

		# 2-segment arched diamond/leaf-fan frond (6 vertices, 4 triangles).
		var i0 := buf.add_vertex(base_p, n_base, Vector2(0.5, 0.92), c_in)
		var i1l := buf.add_vertex(mid_p - side * frond_w - up_n * cup, n_mid, Vector2(0.0, 0.45), c_in.lerp(c_out, 0.55))
		var i1m := buf.add_vertex(mid_p + up_n * (cup * 0.5), n_mid, Vector2(0.5, 0.42), c_in.lerp(c_out, 0.68))
		var i1r := buf.add_vertex(mid_p + side * frond_w - up_n * cup, n_mid, Vector2(1.0, 0.45), c_in.lerp(c_out, 0.55))
		var i2 := buf.add_vertex(tip_p, n_tip, Vector2(0.5, 0.02), c_out)

		buf.add_tri(i0, i1l, i1m)
		buf.add_tri(i0, i1m, i1r)
		buf.add_tri(i1l, i2, i1m)
		buf.add_tri(i1m, i2, i1r)


## Builds a gracefully hanging willow curtain frond anchored at top (UV.y=1.0 -> 0.0 at hanging tip).
static func _append_willow_curtain(
	buf: _MeshBuf,
	anchor: Vector3,
	out_dir: Vector3,
	drop_len: float,
	width: float
) -> void:
	var side := Vector3(-out_dir.z, 0.0, out_dir.x).normalized()
	var segs := 5
	var prev_l := -1
	var prev_r := -1
	for s in range(segs + 1):
		var t := float(s) / float(segs)
		# Gentle outward bow near top then soft vertical cascade.
		var reach := sin(t * PI * 0.65) * 0.24
		var pos := anchor + out_dir * reach - Vector3(0.0, drop_len * t, 0.0)
		var hw := width * (0.45 + 0.55 * sin(t * PI * 0.85)) * (1.0 - t * 0.55)
		var uv_y := 1.0 - t
		var col := Color(0.76, 0.86, 0.74, 0.95).lerp(Color(0.96, 1.0, 0.84, 1.0), t)
		var nrm := (out_dir * 0.78 + Vector3.UP * 0.35).normalized()

		if s == segs:
			var itip := buf.add_vertex(pos, nrm, Vector2(0.5, 0.0), col)
			buf.add_tri(prev_l, itip, prev_r)
		else:
			var il := buf.add_vertex(pos - side * hw, nrm, Vector2(0.0, uv_y), col)
			var ir := buf.add_vertex(pos + side * hw, nrm, Vector2(1.0, uv_y), col)
			if s > 0:
				buf.add_quad(prev_l, il, ir, prev_r)
			prev_l = il
			prev_r = ir


## Builds a sweeping layered conifer needle-bough fan for Pine and Spruce tiers.
static func _append_conifer_bough_fan(
	buf: _MeshBuf,
	root_pos: Vector3,
	out_dir: Vector3,
	length: float,
	max_half_w: float,
	y_drop: float,
	tip_upturn: float,
	inner_col: Color,
	outer_col: Color
) -> void:
	var side := Vector3(-out_dir.z, 0.0, out_dir.x).normalized()
	var segs := 4
	var rings: Array[Vector3i] = []
	for s in range(segs + 1):
		var t := float(s) / float(segs)
		var y_off := y_drop * sin(t * PI * 0.72) + tip_upturn * (t * t)
		var c := root_pos + out_dir * (length * t) + Vector3(0.0, y_off, 0.0)
		var hw := max_half_w * sin(pow(t, 0.65) * PI)
		var ridge := hw * 0.24
		var uv_y := 1.0 - t
		var col := inner_col.lerp(outer_col, t)
		var n_mid := (Vector3.UP * 0.78 + out_dir * 0.32).normalized()
		var n_l := (n_mid - side * 0.32).normalized()
		var n_r := (n_mid + side * 0.32).normalized()

		if s == segs:
			var itip := buf.add_vertex(c, n_mid, Vector2(0.5, 0.0), outer_col)
			rings.append(Vector3i(itip, itip, itip))
		else:
			var il := buf.add_vertex(c - side * hw - Vector3(0.0, ridge, 0.0), n_l, Vector2(0.0, uv_y), col * 0.94)
			var im := buf.add_vertex(c + Vector3(0.0, ridge * 0.65, 0.0), n_mid, Vector2(0.5, uv_y), col)
			var ir := buf.add_vertex(c + side * hw - Vector3(0.0, ridge, 0.0), n_r, Vector2(1.0, uv_y), col * 0.94)
			rings.append(Vector3i(il, im, ir))

	for s in segs:
		var r0 := rings[s]
		var r1 := rings[s + 1]
		if s == segs - 1:
			buf.add_tri(r0.x, r1.y, r0.y)
			buf.add_tri(r0.y, r1.y, r0.z)
		else:
			buf.add_quad(r0.x, r1.x, r1.y, r0.y)
			buf.add_quad(r0.y, r1.y, r1.z, r0.z)


static func _build_subdivided_icosphere(subdivisions: int) -> Dictionary:
	var phi := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = [
		Vector3(-1, phi, 0).normalized(), Vector3(1, phi, 0).normalized(),
		Vector3(-1, -phi, 0).normalized(), Vector3(1, -phi, 0).normalized(),
		Vector3(0, -1, phi).normalized(), Vector3(0, 1, phi).normalized(),
		Vector3(0, -1, -phi).normalized(), Vector3(0, 1, -phi).normalized(),
		Vector3(phi, 0, -1).normalized(), Vector3(phi, 0, 1).normalized(),
		Vector3(-phi, 0, -1).normalized(), Vector3(-phi, 0, 1).normalized(),
	]
	var tris: Array[Vector3i] = [
		Vector3i(0, 11, 5), Vector3i(0, 5, 1), Vector3i(0, 1, 7), Vector3i(0, 7, 10), Vector3i(0, 10, 11),
		Vector3i(1, 5, 9), Vector3i(5, 11, 4), Vector3i(11, 10, 2), Vector3i(10, 7, 6), Vector3i(7, 1, 8),
		Vector3i(3, 9, 4), Vector3i(3, 4, 2), Vector3i(3, 2, 6), Vector3i(3, 6, 8), Vector3i(3, 8, 9),
		Vector3i(4, 9, 5), Vector3i(2, 4, 11), Vector3i(6, 2, 10), Vector3i(8, 6, 7), Vector3i(9, 8, 1),
	]

	for _step in subdivisions:
		var mid_cache: Dictionary = {}
		var next_tris: Array[Vector3i] = []
		for t in tris:
			var m01 := _ico_midpoint(verts, mid_cache, t.x, t.y)
			var m12 := _ico_midpoint(verts, mid_cache, t.y, t.z)
			var m20 := _ico_midpoint(verts, mid_cache, t.z, t.x)
			next_tris.append(Vector3i(t.x, m01, m20))
			next_tris.append(Vector3i(t.y, m12, m01))
			next_tris.append(Vector3i(t.z, m20, m12))
			next_tris.append(Vector3i(m01, m12, m20))
		tris = next_tris

	var pverts := PackedVector3Array()
	pverts.resize(verts.size())
	for i in verts.size():
		pverts[i] = verts[i]
	var pindices := PackedInt32Array()
	pindices.resize(tris.size() * 3)
	for i in tris.size():
		# Reverse CCW icosahedron winding to Godot clockwise outward winding.
		pindices[i * 3] = tris[i].x
		pindices[i * 3 + 1] = tris[i].z
		pindices[i * 3 + 2] = tris[i].y
	return {"verts": pverts, "indices": pindices}


static func _ico_midpoint(verts: Array[Vector3], cache: Dictionary, a: int, b: int) -> int:
	var lo := mini(a, b)
	var hi := maxi(a, b)
	var key := (lo << 16) | hi
	if cache.has(key):
		return int(cache[key])
	var mid := (verts[lo] + verts[hi]).normalized()
	var idx := verts.size()
	verts.append(mid)
	cache[key] = idx
	return idx


# ===================================================================== Region Scatter API

## Removes and frees all previously generated MultiMeshInstance3D and collider children.
func clear_scatter() -> void:
	for i in range(get_child_count() - 1, -1, -1):
		var child := get_child(i)
		remove_child(child)
		child.free()


## Deterministically populates this Node3D with batched MultiMeshInstance3D flora layers
## and optional lightweight trunk/boulder colliders over config["bounds"].
##
## config keys:
##   seed: int (default 1337)
##   bounds: Rect2 (min_x, min_z, width_x, depth_z; default Rect2(-128, -128, 256, 256))
##   height_fn: Callable(x: float, z: float) -> float
##   normal_fn: Callable(x: float, z: float) -> Vector3 (optional; estimated from height_fn if omitted)
##   biome_fn: Callable(x: float, z: float) -> Dictionary with keys:
##       grass_weight (0..1), forest_weight (0..1), flower_weight (0..1),
##       reed_weight (0..1), rock_weight (0..1), tree_species ("oak"|"willow"|"pine"|"spruce"),
##       road_clear (bool or 0..1 float, default true: true/1.0 = clear of roads, false/0.0 = on road),
##       building_clear (bool or 0..1 float, default true: true/1.0 = clear of buildings, false/0.0 = blocked)
##   density_scale: float (default 1.0)
##   water_level: float (optional, default -10000.0)
##   create_colliders: bool (default true)
##
## Returns:
##   {total_draw_calls, grass_count, flower_count, fern_count, reed_count,
##    boulder_count, tree_counts, total_trees, collider_count, digest_hex}
func populate_region(config: Dictionary) -> Dictionary:
	clear_scatter()

	var seed_val := int(config.get("seed", 1337))
	var bounds: Rect2 = config.get("bounds", Rect2(-128.0, -128.0, 256.0, 256.0))
	var height_fn: Callable = config.get("height_fn", Callable())
	var normal_fn: Callable = config.get("normal_fn", Callable())
	var biome_fn: Callable = config.get("biome_fn", Callable())
	var density_scale := maxf(float(config.get("density_scale", 1.0)), 0.05)
	var water_level := float(config.get("water_level", -10000.0))
	var create_colliders := bool(config.get("create_colliders", true))

	var inv_sqrt_density := 1.0 / sqrt(density_scale)

	var grass_xforms: Array[Transform3D] = []
	var grass_custom: Array[Color] = []
	var flower_xforms: Array[Transform3D] = []
	var flower_custom: Array[Color] = []
	var fern_xforms: Array[Transform3D] = []
	var fern_custom: Array[Color] = []
	var reed_xforms: Array[Transform3D] = []
	var reed_custom: Array[Color] = []
	var boulder_xforms: Array[Transform3D] = []
	var boulder_custom: Array[Color] = []

	var tree_xforms: Dictionary = {}
	var tree_custom: Dictionary = {}
	for sp in TREE_SPECIES:
		tree_xforms[sp] = []
		tree_custom[sp] = []

	var collider_specs: Array[Dictionary] = []

	# 1) Trees (spatial-hashed spacing so trunks never overlap).
	var rng_trees := RandomNumberGenerator.new()
	rng_trees.seed = seed_val * 1000003 + 11
	var tree_step := clampf(9.6 * inv_sqrt_density, 5.5, 22.0)
	var tree_cells: Dictionary = {}
	var min_tree_dist_sq := 5.0 * 5.0
	var cols_t := maxi(1, int(floor(bounds.size.x / tree_step)))
	var rows_t := maxi(1, int(floor(bounds.size.y / tree_step)))
	for rz in rows_t:
		for cx in cols_t:
			var px := bounds.position.x + (float(cx) + rng_trees.randf_range(0.14, 0.86)) * tree_step
			var pz := bounds.position.y + (float(rz) + rng_trees.randf_range(0.14, 0.86)) * tree_step
			var b := _sample_biome(biome_fn, px, pz)
			if _clearance_factor(b.get("road_clear", true)) < 0.5 or _clearance_factor(b.get("building_clear", true)) < 0.5:
				continue
			var forest_w := clampf(float(b.get("forest_weight", 0.0)), 0.0, 1.0)
			var grass_w := clampf(float(b.get("grass_weight", 0.0)), 0.0, 1.0)
			var spawn_prob := forest_w * 0.92 + grass_w * 0.055
			if rng_trees.randf() > spawn_prob:
				continue
			var py := _sample_height(height_fn, px, pz)
			if py < water_level + 0.15:
				continue
			var nrm := _sample_normal(height_fn, normal_fn, px, pz)
			if nrm.y < 0.72:
				continue
			if not _check_tree_spacing(tree_cells, px, pz, min_tree_dist_sq):
				continue

			var sp := String(b.get("tree_species", "oak"))
			if not (sp in TREE_SPECIES):
				sp = "oak"

			var yaw := rng_trees.randf_range(0.0, TAU)
			var lean_x := rng_trees.randf_range(-0.07, 0.07)
			var lean_z := rng_trees.randf_range(-0.07, 0.07)
			var sc := rng_trees.randf_range(0.84, 1.24)
			var sc_y := sc * rng_trees.randf_range(0.92, 1.12)
			var basis := Basis.from_euler(Vector3(lean_x, yaw, lean_z)).scaled(Vector3(sc, sc_y, sc))
			var xform := Transform3D(basis, Vector3(px, py - 0.14, pz))
			(tree_xforms[sp] as Array).append(xform)
			(tree_custom[sp] as Array).append(Color(
				rng_trees.randf(),
				rng_trees.randf(),
				1.0,
				rng_trees.randf_range(0.0, 0.55)
			))
			_register_tree_cell(tree_cells, px, pz)

			if create_colliders:
				var trunk_rad := (0.52 if sp == "oak" else (0.44 if sp == "willow" else 0.36)) * sc
				collider_specs.append({
					"kind": "cylinder",
					"pos": Vector3(px, py + 1.55 * sc_y, pz),
					"radius": trunk_rad,
					"height": 3.2 * sc_y,
				})

	# 2) Mossy Boulders (rock outcrops, steep toes, forest clearings, riverbanks).
	var rng_rocks := RandomNumberGenerator.new()
	rng_rocks.seed = seed_val * 1000003 + 23
	var rock_step := clampf(11.2 * inv_sqrt_density, 6.0, 26.0)
	var cols_r := maxi(1, int(floor(bounds.size.x / rock_step)))
	var rows_r := maxi(1, int(floor(bounds.size.y / rock_step)))
	for rz in rows_r:
		for cx in cols_r:
			var px := bounds.position.x + (float(cx) + rng_rocks.randf_range(0.12, 0.88)) * rock_step
			var pz := bounds.position.y + (float(rz) + rng_rocks.randf_range(0.12, 0.88)) * rock_step
			var b := _sample_biome(biome_fn, px, pz)
			if _clearance_factor(b.get("road_clear", true)) < 0.5 or _clearance_factor(b.get("building_clear", true)) < 0.5:
				continue
			var py := _sample_height(height_fn, px, pz)
			var nrm := _sample_normal(height_fn, normal_fn, px, pz)
			var rock_w := clampf(float(b.get("rock_weight", 0.0)), 0.0, 1.0)
			var slope_bonus := clampf((0.92 - nrm.y) * 2.4, 0.0, 0.55)
			var spawn_prob := clampf(rock_w * 0.85 + slope_bonus + 0.04, 0.0, 0.92)
			if rng_rocks.randf() > spawn_prob:
				continue
			var yaw := rng_rocks.randf_range(0.0, TAU)
			var sx := rng_rocks.randf_range(0.65, 1.65)
			var sy := rng_rocks.randf_range(0.55, 1.25)
			var sz := rng_rocks.randf_range(0.65, 1.60)
			var up_dir := Vector3.UP.lerp(nrm, 0.45).normalized()
			var basis := _aligned_basis(up_dir, yaw).scaled(Vector3(sx, sy, sz))
			boulder_xforms.append(Transform3D(basis, Vector3(px, py - 0.08 * sy, pz)))
			boulder_custom.append(Color(rng_rocks.randf(), rng_rocks.randf(), 1.0, 1.0))

			var eff_rad := maxf(sx, sz) * 0.72
			if create_colliders and eff_rad >= 0.72:
				collider_specs.append({
					"kind": "sphere",
					"pos": Vector3(px, py + sy * 0.25, pz),
					"radius": eff_rad,
				})

	# 3) Meadow Grass Tufts (uniform coverage across any region size, smoothly budgeted).
	var rng_grass := RandomNumberGenerator.new()
	rng_grass.seed = seed_val * 1000003 + 37
	var target_max_grass := 22000.0 * density_scale
	var region_area := maxf(bounds.size.x * bounds.size.y, 1.0)
	var min_step_for_budget := sqrt(region_area / maxf(target_max_grass, 1.0))
	var grass_step := maxf(clampf(2.65 * inv_sqrt_density, 1.4, 6.0), min_step_for_budget)
	var cols_g := maxi(1, int(floor(bounds.size.x / grass_step)))
	var rows_g := maxi(1, int(floor(bounds.size.y / grass_step)))
	for rz in rows_g:
		for cx in cols_g:
			var px := bounds.position.x + (float(cx) + rng_grass.randf_range(0.08, 0.92)) * grass_step
			var pz := bounds.position.y + (float(rz) + rng_grass.randf_range(0.08, 0.92)) * grass_step
			var b := _sample_biome(biome_fn, px, pz)
			if _clearance_factor(b.get("road_clear", true)) < 0.5 or _clearance_factor(b.get("building_clear", true)) < 0.5:
				continue
			var grass_w := clampf(float(b.get("grass_weight", 1.0)), 0.0, 1.0)
			if grass_w <= 0.04 or rng_grass.randf() > grass_w * 0.92:
				continue
			var py := _sample_height(height_fn, px, pz)
			if py < water_level + 0.10:
				continue
			var nrm := _sample_normal(height_fn, normal_fn, px, pz)
			if nrm.y < 0.74:
				continue

			var yaw := rng_grass.randf_range(0.0, TAU)
			var sc_xz := rng_grass.randf_range(0.85, 1.38)
			var up_dir := Vector3.UP.lerp(nrm, 0.55).normalized()
			var basis := _aligned_basis(up_dir, yaw).scaled(Vector3(sc_xz, 1.0, sc_xz))
			grass_xforms.append(Transform3D(basis, Vector3(px, py - 0.03, pz)))
			# INSTANCE_CUSTOM: (warmth, wind_phase, height_scale, dry_tip)
			var patch_warmth := clampf(0.5 + 0.35 * sin(px * 0.07 + pz * 0.05) + rng_grass.randf_range(-0.18, 0.18), 0.0, 1.0)
			grass_custom.append(Color(
				patch_warmth,
				rng_grass.randf(),
				rng_grass.randf_range(0.74, 1.32),
				rng_grass.randf_range(0.05, 0.45)
			))

	# 4) Cohesive Wildflower Patches (painterly meadow drifts).
	var rng_flw := RandomNumberGenerator.new()
	rng_flw.seed = seed_val * 1000003 + 53
	var flw_step := clampf(5.8 * inv_sqrt_density, 3.0, 14.0)
	var cols_fl := maxi(1, int(floor(bounds.size.x / flw_step)))
	var rows_fl := maxi(1, int(floor(bounds.size.y / flw_step)))
	for rz in rows_fl:
		for cx in cols_fl:
			var px := bounds.position.x + (float(cx) + rng_flw.randf_range(0.10, 0.90)) * flw_step
			var pz := bounds.position.y + (float(rz) + rng_flw.randf_range(0.10, 0.90)) * flw_step
			var b := _sample_biome(biome_fn, px, pz)
			if _clearance_factor(b.get("road_clear", true)) < 0.5 or _clearance_factor(b.get("building_clear", true)) < 0.5:
				continue
			var flw_w := clampf(float(b.get("flower_weight", 0.0)), 0.0, 1.0)
			var drift := 0.5 + 0.5 * sin(px * 0.11 + cos(pz * 0.09) * 1.8)
			if flw_w <= 0.05 or rng_flw.randf() > flw_w * (0.45 + 0.55 * drift):
				continue
			var py := _sample_height(height_fn, px, pz)
			if py < water_level + 0.12:
				continue
			var nrm := _sample_normal(height_fn, normal_fn, px, pz)
			if nrm.y < 0.78:
				continue

			var yaw := rng_flw.randf_range(0.0, TAU)
			var sc := rng_flw.randf_range(0.88, 1.34)
			var up_dir := Vector3.UP.lerp(nrm, 0.5).normalized()
			var basis := _aligned_basis(up_dir, yaw).scaled(Vector3(sc, 1.0, sc))
			flower_xforms.append(Transform3D(basis, Vector3(px, py - 0.02, pz)))
			# Cohesive floral patch hue (neighboring blooms share similar blossom family!).
			var hue_t := fposmod(0.25 * sin(px * 0.08) + 0.25 * cos(pz * 0.07) + 0.5 + rng_flw.randf_range(-0.08, 0.08), 1.0)
			flower_custom.append(Color(hue_t, rng_flw.randf(), rng_flw.randf_range(0.82, 1.25), 0.15))

	# 5) Woodland Ferns (shaded forest floors & damp slopes).
	var rng_fern := RandomNumberGenerator.new()
	rng_fern.seed = seed_val * 1000003 + 71
	var fern_step := clampf(5.5 * inv_sqrt_density, 2.8, 14.0)
	var cols_fe := maxi(1, int(floor(bounds.size.x / fern_step)))
	var rows_fe := maxi(1, int(floor(bounds.size.y / fern_step)))
	for rz in rows_fe:
		for cx in cols_fe:
			var px := bounds.position.x + (float(cx) + rng_fern.randf_range(0.10, 0.90)) * fern_step
			var pz := bounds.position.y + (float(rz) + rng_fern.randf_range(0.10, 0.90)) * fern_step
			var b := _sample_biome(biome_fn, px, pz)
			if _clearance_factor(b.get("road_clear", true)) < 0.5 or _clearance_factor(b.get("building_clear", true)) < 0.5:
				continue
			var forest_w := clampf(float(b.get("forest_weight", 0.0)), 0.0, 1.0)
			if forest_w < 0.18 or rng_fern.randf() > forest_w * 0.72:
				continue
			var py := _sample_height(height_fn, px, pz)
			if py < water_level + 0.10:
				continue
			var nrm := _sample_normal(height_fn, normal_fn, px, pz)
			if nrm.y < 0.68:
				continue

			var yaw := rng_fern.randf_range(0.0, TAU)
			var sc := rng_fern.randf_range(0.80, 1.32)
			var up_dir := Vector3.UP.lerp(nrm, 0.55).normalized()
			var basis := _aligned_basis(up_dir, yaw).scaled(Vector3(sc, 1.0, sc))
			fern_xforms.append(Transform3D(basis, Vector3(px, py - 0.03, pz)))
			fern_custom.append(Color(rng_fern.randf(), rng_fern.randf(), rng_fern.randf_range(0.80, 1.24), 0.10))

	# 6) River Reeds & Cattails along banks and shallows.
	var rng_reed := RandomNumberGenerator.new()
	rng_reed.seed = seed_val * 1000003 + 89
	var reed_step := clampf(3.3 * inv_sqrt_density, 1.8, 8.0)
	var cols_re := maxi(1, int(floor(bounds.size.x / reed_step)))
	var rows_re := maxi(1, int(floor(bounds.size.y / reed_step)))
	for rz in rows_re:
		for cx in cols_re:
			var px := bounds.position.x + (float(cx) + rng_reed.randf_range(0.10, 0.90)) * reed_step
			var pz := bounds.position.y + (float(rz) + rng_reed.randf_range(0.10, 0.90)) * reed_step
			var b := _sample_biome(biome_fn, px, pz)
			if _clearance_factor(b.get("road_clear", true)) < 0.5 or _clearance_factor(b.get("building_clear", true)) < 0.5:
				continue
			var reed_w := clampf(float(b.get("reed_weight", 0.0)), 0.0, 1.0)
			if reed_w < 0.12 or rng_reed.randf() > reed_w * 0.88:
				continue
			var py := _sample_height(height_fn, px, pz)
			if water_level > -9000.0 and (py < water_level - 0.30 or py > water_level + 1.15):
				continue

			var yaw := rng_reed.randf_range(0.0, TAU)
			var sc := rng_reed.randf_range(0.82, 1.28)
			var basis := Basis(Vector3.UP, yaw).scaled(Vector3(sc, 1.0, sc))
			reed_xforms.append(Transform3D(basis, Vector3(px, py - 0.05, pz)))
			reed_custom.append(Color(rng_reed.randf(), rng_reed.randf(), rng_reed.randf_range(0.82, 1.26), 0.25))

	# ---- Materialize GPU-instanced MultiMeshInstance3D batches (max 13 draw calls!) ----
	var total_draw_calls := 0

	if not grass_xforms.is_empty():
		_add_multimesh_batch(
			"GrassTufts", build_grass_tuft_mesh(),
			_PropMats.get_foliage_material("meadow_grass"),
			grass_xforms, grass_custom,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, VIS_RANGE_GRASS
		)
		total_draw_calls += 1

	if not flower_xforms.is_empty():
		_add_multimesh_batch(
			"Wildflowers", build_wildflower_cluster_mesh(),
			_PropMats.get_foliage_material("wildflowers"),
			flower_xforms, flower_custom,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, VIS_RANGE_FLOWERS
		)
		total_draw_calls += 1

	if not fern_xforms.is_empty():
		_add_multimesh_batch(
			"WoodlandFerns", build_fern_cluster_mesh(),
			_PropMats.get_foliage_material("woodland_fern"),
			fern_xforms, fern_custom,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, VIS_RANGE_FERNS
		)
		total_draw_calls += 1

	if not reed_xforms.is_empty():
		_add_multimesh_batch(
			"RiverReeds", build_river_reed_mesh(),
			_PropMats.get_foliage_material("river_reeds"),
			reed_xforms, reed_custom,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, VIS_RANGE_REEDS
		)
		total_draw_calls += 1

	if not boulder_xforms.is_empty():
		var boulder_mat := _PropMats.get_material("weathered_ruin_stone")
		_add_multimesh_batch(
			"MossyBoulders", build_mossy_boulder_mesh(seed_val),
			boulder_mat,
			boulder_xforms, boulder_custom,
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON, VIS_RANGE_BOULDERS
		)
		total_draw_calls += 1

	var tree_counts: Dictionary = {}
	var total_trees := 0
	for sp in TREE_SPECIES:
		var xforms: Array = tree_xforms[sp]
		var customs: Array = tree_custom[sp]
		tree_counts[sp] = xforms.size()
		total_trees += xforms.size()
		if xforms.is_empty():
			continue

		var meshes := build_tree_meshes(sp)
		var trunk_mat := _PropMats.get_material("dark_beam" if sp == "spruce" else "oak_timber")
		var canopy_mat := _PropMats.get_foliage_material("canopy_" + sp)

		_add_multimesh_batch(
			"TreeTrunks_" + sp.capitalize(), meshes["trunk"] as ArrayMesh,
			trunk_mat, xforms, customs,
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON, VIS_RANGE_TREES
		)
		_add_multimesh_batch(
			"TreeCanopies_" + sp.capitalize(), meshes["canopy"] as ArrayMesh,
			canopy_mat, xforms, customs,
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON, VIS_RANGE_TREES
		)
		total_draw_calls += 2

	# Lightweight single batched StaticBody3D for trunk & large boulder colliders.
	var collider_count := 0
	if create_colliders and not collider_specs.is_empty():
		var body := StaticBody3D.new()
		body.name = "FoliageColliders"
		add_child(body)
		for spec: Dictionary in collider_specs:
			var cs := CollisionShape3D.new()
			if String(spec["kind"]) == "cylinder":
				var cyl := CylinderShape3D.new()
				cyl.radius = float(spec["radius"])
				cyl.height = float(spec["height"])
				cs.shape = cyl
			else:
				var sph := SphereShape3D.new()
				sph.radius = float(spec["radius"])
				cs.shape = sph
			cs.position = spec["pos"] as Vector3
			body.add_child(cs)
			collider_count += 1

	var digest_hex := _compute_digest(
		seed_val, total_draw_calls, collider_count,
		grass_xforms, grass_custom,
		flower_xforms, flower_custom,
		fern_xforms, fern_custom,
		reed_xforms, reed_custom,
		boulder_xforms, boulder_custom,
		tree_xforms, tree_custom
	)

	return {
		"total_draw_calls": total_draw_calls,
		"grass_count": grass_xforms.size(),
		"flower_count": flower_xforms.size(),
		"fern_count": fern_xforms.size(),
		"reed_count": reed_xforms.size(),
		"boulder_count": boulder_xforms.size(),
		"tree_counts": tree_counts,
		"total_trees": total_trees,
		"collider_count": collider_count,
		"digest_hex": digest_hex,
	}


func _add_multimesh_batch(
	batch_name: String,
	mesh: ArrayMesh,
	mat: Material,
	xforms: Array,
	customs: Array,
	shadow_mode: GeometryInstance3D.ShadowCastingSetting,
	vis_range_end: float
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()

	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i] as Transform3D)
		mm.set_instance_custom_data(i, customs[i] as Color)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = batch_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = shadow_mode
	mmi.visibility_range_end = vis_range_end
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(mmi)
	return mmi


# ===================================================================== Sampling & Determinism Helpers

static func _clearance_factor(val: Variant) -> float:
	if val is bool:
		return 1.0 if val else 0.0
	if val is int or val is float:
		return clampf(float(val), 0.0, 1.0)
	return 1.0


static func _sample_height(height_fn: Callable, x: float, z: float) -> float:
	if height_fn.is_valid():
		return float(height_fn.call(x, z))
	return 0.0


static func _sample_normal(height_fn: Callable, normal_fn: Callable, x: float, z: float) -> Vector3:
	if normal_fn.is_valid():
		var n: Vector3 = normal_fn.call(x, z)
		return n.normalized() if n.length_squared() > 1e-8 else Vector3.UP
	if height_fn.is_valid():
		const EPS := 0.5
		var hl := float(height_fn.call(x - EPS, z))
		var hr := float(height_fn.call(x + EPS, z))
		var hd := float(height_fn.call(x, z - EPS))
		var hu := float(height_fn.call(x, z + EPS))
		return Vector3(hl - hr, 2.0 * EPS, hd - hu).normalized()
	return Vector3.UP


static func _sample_biome(biome_fn: Callable, x: float, z: float) -> Dictionary:
	if biome_fn.is_valid():
		var res: Variant = biome_fn.call(x, z)
		if res is Dictionary:
			return res
	return {}


static func _aligned_basis(up_dir: Vector3, yaw: float) -> Basis:
	var u := up_dir.normalized()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := u.cross(fwd)
	if right.length_squared() < 1e-6:
		right = u.cross(Vector3.RIGHT)
	right = right.normalized()
	var orth_fwd := right.cross(u).normalized()
	return Basis(right, u, orth_fwd)


static func _check_tree_spacing(cells: Dictionary, x: float, z: float, min_dist_sq: float) -> bool:
	var gx := int(floor(x / 6.0))
	var gz := int(floor(z / 6.0))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := Vector2i(gx + dx, gz + dz)
			if not cells.has(key):
				continue
			var pts: Array = cells[key]
			for p: Vector2 in pts:
				var ddx := p.x - x
				var ddz := p.y - z
				if ddx * ddx + ddz * ddz < min_dist_sq:
					return false
	return true


static func _register_tree_cell(cells: Dictionary, x: float, z: float) -> void:
	var key := Vector2i(int(floor(x / 6.0)), int(floor(z / 6.0)))
	if not cells.has(key):
		cells[key] = []
	(cells[key] as Array).append(Vector2(x, z))


static func _compute_digest(
	seed_val: int,
	total_draw_calls: int,
	collider_count: int,
	grass_xforms: Array,
	grass_custom: Array,
	flower_xforms: Array,
	flower_custom: Array,
	fern_xforms: Array,
	fern_custom: Array,
	reed_xforms: Array,
	reed_custom: Array,
	boulder_xforms: Array,
	boulder_custom: Array,
	tree_xforms: Dictionary,
	tree_custom: Dictionary
) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(("seed=%d|dc=%d|col=%d|" % [seed_val, total_draw_calls, collider_count]).to_utf8_buffer())
	_hash_batch(hc, "grass", grass_xforms, grass_custom)
	_hash_batch(hc, "flowers", flower_xforms, flower_custom)
	_hash_batch(hc, "ferns", fern_xforms, fern_custom)
	_hash_batch(hc, "reeds", reed_xforms, reed_custom)
	_hash_batch(hc, "boulders", boulder_xforms, boulder_custom)
	for sp in TREE_SPECIES:
		_hash_batch(hc, "tree_" + sp, tree_xforms[sp] as Array, tree_custom[sp] as Array)
	return hc.finish().hex_encode()


static func _hash_batch(
	hc: HashingContext,
	label: String,
	xforms: Array,
	customs: Array
) -> void:
	var buf := PackedInt32Array()
	var n := xforms.size()
	buf.resize(n * 10)
	var k := 0
	for i in n:
		var xf: Transform3D = xforms[i]
		var o := xf.origin
		var c: Color = customs[i]
		buf[k] = int(round(o.x * 1000.0))
		buf[k + 1] = int(round(o.y * 1000.0))
		buf[k + 2] = int(round(o.z * 1000.0))
		buf[k + 3] = int(round(xf.basis.x.x * 1000.0))
		buf[k + 4] = int(round(xf.basis.y.y * 1000.0))
		buf[k + 5] = int(round(xf.basis.z.z * 1000.0))
		buf[k + 6] = int(round(c.r * 1000.0))
		buf[k + 7] = int(round(c.g * 1000.0))
		buf[k + 8] = int(round(c.b * 1000.0))
		buf[k + 9] = int(round(c.a * 1000.0))
		k += 10
	hc.update(("%s:%d|" % [label, n]).to_utf8_buffer())
	if not buf.is_empty():
		hc.update(buf.to_byte_array())
