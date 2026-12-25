extends SceneTree
## Headless verification suite for Phase 3: Organic Surface Craft, Triplanar PBR Shaders
## & GPU-Instanced Foliage Library.
##
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/foliage/tests/test_overhaul_p3_pbr_foliage.gd

const PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const FoliageScatter := preload("res://world/foliage/organic_foliage_scatter.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== PHASE 3: ORGANIC PBR SHADERS, MATERIAL FACTORY & GPU-INSTANCED FOLIAGE SUITE ===")

	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_test_shaders_load_and_parse()
	_test_organic_prop_materials()
	_test_procedural_meshes()
	await _test_scatter_and_determinism()

	PropMats.clear_cache()
	await process_frame
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(
		orphans_after == orphans_before,
		"Zero leaked orphan nodes after scatter free & OrganicPropMaterials.clear_cache()",
		"before=%d after=%d" % [orphans_before, orphans_after]
	)

	var elapsed := Time.get_ticks_msec() - t0
	print("=== PHASE 3 SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"
	])
	quit(0 if _failed == 0 else 1)


func _test_shaders_load_and_parse() -> void:
	print("\n[1] Shader Load & Uniform Parse Verification")
	var specs: Array = [
		["res://shaders/pbr_surface_triplanar.gdshader", ["material_kind", "albedo_color", "water_level", "moss_strength"]],
		["res://shaders/terrain_splat_organic.gdshader", ["height_blend_contrast", "water_level", "cloud_shadow_strength"]],
		["res://shaders/foliage_blade.gdshader", ["wind_strength", "backlight_strength", "fade_start", "fade_end"]],
		["res://shaders/river_water_organic.gdshader", ["flow_speed", "ripple_strength", "shore_foam_width", "glint_strength"]],
	]
	for spec: Array in specs:
		var path: String = spec[0]
		var required_uniforms: Array = spec[1]
		var sh := ResourceLoader.load(path) as Shader
		var loaded_ok := sh != null and sh.code.length() > 200
		var uniforms: Array = sh.get_shader_uniform_list() if sh != null else []
		var names: Array[String] = []
		for u: Variant in uniforms:
			if u is Dictionary:
				names.append(String((u as Dictionary).get("name", "")))
		var missing: Array[String] = []
		for req: String in required_uniforms:
			if not (req in names):
				missing.append(req)
		_check(
			loaded_ok and uniforms.size() >= required_uniforms.size() and missing.is_empty(),
			"Shader loads & parses cleanly: %s" % path.get_file(),
			"bytes=%d uniforms=%d missing=%s" % [
				sh.code.length() if sh != null else 0,
				uniforms.size(),
				str(missing),
			]
		)


func _test_organic_prop_materials() -> void:
	print("\n[2] OrganicPropMaterials Preset Factory & Caching")
	PropMats.clear_cache()
	_check(PropMats.get_cache_size() == 0, "Cache starts empty after clear_cache()")

	var required_presets: PackedStringArray = [
		"cobble_stone", "dressed_ashlar", "weathered_ruin_stone",
		"oak_timber", "dark_beam", "plaster_cream", "plaster_ochre",
		"roof_thatch", "roof_slate", "forged_iron", "tempered_steel",
		"polished_brass", "aged_bronze", "leather_brown",
		"banner_crimson", "banner_royal_blue", "banner_forest_green",
		"wheat_gold", "river_water",
	]
	var all_valid := true
	var all_reused := true
	var first_ids: Dictionary = {}
	for preset in required_presets:
		var m1: Material = PropMats.get_material(preset)
		var m2: Material = PropMats.get_material(preset)
		if m1 == null or not (m1 is ShaderMaterial) or (m1 as ShaderMaterial).shader == null:
			all_valid = false
		if m1 != m2:
			all_reused = false
		first_ids[preset] = m1.get_instance_id() if m1 != null else 0

	_check(all_valid, "All %d named presets return valid ShaderMaterial with Shader" % required_presets.size())
	_check(all_reused, "Repeated get_material() calls reuse identical cached Material instances")

	# Verify metallic presets carry real PBR metallic values >= 0.80.
	var steel := PropMats.get_material("tempered_steel") as ShaderMaterial
	var brass := PropMats.get_material("polished_brass") as ShaderMaterial
	var iron := PropMats.get_material("forged_iron") as ShaderMaterial
	var steel_m := float(steel.get_shader_parameter(&"metallic_base"))
	var brass_m := float(brass.get_shader_parameter(&"metallic_base"))
	var iron_m := float(iron.get_shader_parameter(&"metallic_base"))
	_check(
		steel_m >= 0.85 and brass_m >= 0.85 and iron_m >= 0.80,
		"Forged metal presets configure true PBR metallic reflectance",
		"steel=%.2f brass=%.2f iron=%.2f" % [steel_m, brass_m, iron_m]
	)

	var vmat: ShaderMaterial = PropMats.create_vertex_tinted_material(PropMats.KIND_STONE, 0.82, 0.0)
	_check(
		vmat != null and vmat.shader != null and int(vmat.get_shader_parameter(&"material_kind")) == 0
		and is_equal_approx(float(vmat.get_shader_parameter(&"vertex_color_blend")), 1.0),
		"create_vertex_tinted_material() builds valid vertex-tinted triplanar PBR ShaderMaterial"
	)

	var tmat: ShaderMaterial = PropMats.create_terrain_material(1.5)
	_check(
		tmat != null and tmat.shader != null and is_equal_approx(float(tmat.get_shader_parameter(&"water_level")), 1.5),
		"create_terrain_material() builds configured terrain splat ShaderMaterial"
	)

	PropMats.clear_cache()
	_check(PropMats.get_cache_size() == 0, "clear_cache() empties material cache cleanly")


func _test_procedural_meshes() -> void:
	print("\n[3] Procedural Organic Mesh Builders")
	var single_meshes: Dictionary = {
		"grass_tuft": FoliageScatter.build_grass_tuft_mesh(),
		"wildflower": FoliageScatter.build_wildflower_cluster_mesh(),
		"fern": FoliageScatter.build_fern_cluster_mesh(),
		"reed": FoliageScatter.build_river_reed_mesh(),
		"boulder": FoliageScatter.build_mossy_boulder_mesh(42),
	}
	for name: String in single_meshes.keys():
		var m: ArrayMesh = single_meshes[name]
		var info := _inspect_mesh(m)
		_check(
			bool(info["valid"]),
			"Procedural mesh '%s' valid indexed ArrayMesh with normals & UVs" % name,
			"verts=%d tris=%d" % [int(info["verts"]), int(info["tris"])]
		)

	# Verify boulder outward normals (average dot(vertex, normal) > 0.5).
	var boulder_m: ArrayMesh = single_meshes["boulder"]
	var b_arr := boulder_m.surface_get_arrays(0)
	var b_verts: PackedVector3Array = b_arr[Mesh.ARRAY_VERTEX]
	var b_norms: PackedVector3Array = b_arr[Mesh.ARRAY_NORMAL]
	var dot_sum := 0.0
	for i in b_verts.size():
		dot_sum += b_verts[i].normalized().dot(b_norms[i])
	var avg_out := dot_sum / maxf(float(b_verts.size()), 1.0)
	_check(avg_out > 0.65, "Mossy boulder smooth normals face cleanly outward", "avg_out_dot=%.3f" % avg_out)

	# Verify grass roots anchor at UV.y == 1.0 (zero root sway detachment).
	var grass_arr := (single_meshes["grass_tuft"] as ArrayMesh).surface_get_arrays(0)
	var g_verts: PackedVector3Array = grass_arr[Mesh.ARRAY_VERTEX]
	var g_uvs: PackedVector2Array = grass_arr[Mesh.ARRAY_TEX_UV]
	var roots_anchored := true
	var root_verts := 0
	for i in g_verts.size():
		if g_verts[i].y <= 0.001:
			root_verts += 1
			if absf(g_uvs[i].y - 1.0) > 0.001:
				roots_anchored = false
	_check(roots_anchored and root_verts >= 14, "Grass tuft root vertices anchored strictly at UV.y=1.0", "root_verts=%d" % root_verts)

	# Verify all 4 tree species produce valid trunk + canopy ArrayMeshes.
	for sp in FoliageScatter.TREE_SPECIES:
		var pair: Dictionary = FoliageScatter.build_tree_meshes(sp)
		var t_info := _inspect_mesh(pair.get("trunk") as ArrayMesh)
		var c_info := _inspect_mesh(pair.get("canopy") as ArrayMesh)
		_check(
			bool(t_info["valid"]) and bool(c_info["valid"]),
			"Tree species '%s' produces sculpted trunk & canopy ArrayMeshes" % sp,
			"trunk=%dv/%dt canopy=%dv/%dt" % [
				int(t_info["verts"]), int(t_info["tris"]),
				int(c_info["verts"]), int(c_info["tris"]),
			]
		)


func _test_scatter_and_determinism() -> void:
	print("\n[4] 256m x 256m Valley Scatter, Draw-Call Budget & Determinism")

	var height_fn := func(x: float, z: float) -> float:
		# Winding valley with a shallow river channel near x = 22 * sin(z * 0.025) and gentle hills.
		var river_cx := 22.0 * sin(z * 0.025)
		var dist_river := absf(x - river_cx)
		var valley := clampf((dist_river - 7.0) * 0.08, 0.0, 1.0) * (6.5 + 3.8 * sin(x * 0.021) * cos(z * 0.019))
		var bed := -0.8 * (1.0 - smoothstep(4.0, 11.0, dist_river))
		return valley + bed

	var normal_fn := func(x: float, z: float) -> Vector3:
		const E := 0.5
		var hl: float = height_fn.call(x - E, z)
		var hr: float = height_fn.call(x + E, z)
		var hd: float = height_fn.call(x, z - E)
		var hu: float = height_fn.call(x, z + E)
		return Vector3(hl - hr, 2.0 * E, hd - hu).normalized()

	var biome_fn := func(x: float, z: float) -> Dictionary:
		var river_cx := 22.0 * sin(z * 0.025)
		var dist_river := absf(x - river_cx)
		var on_road := absf(z - 12.0) < 3.0
		var in_building := absf(x + 36.0) < 6.0 and absf(z - 28.0) < 6.0

		var reed_w := 1.0 if (dist_river >= 5.0 and dist_river <= 13.0) else 0.0
		var is_water := dist_river < 5.5
		var forest_w := clampf(smoothstep(18.0, 58.0, dist_river) * 0.85, 0.0, 1.0)
		var grass_w := 0.0 if is_water else clampf(0.95 - forest_w * 0.15, 0.35, 1.0)
		var flower_w := 0.0 if (is_water or forest_w > 0.65) else 0.55
		var rock_w := 0.48 if (dist_river > 75.0 or (dist_river > 9.0 and dist_river < 17.0)) else 0.18

		var species := "oak"
		if dist_river < 24.0:
			species = "willow"
		elif z > 35.0 and x > 0.0:
			species = "pine"
		elif z < -30.0:
			species = "spruce"

		return {
			"grass_weight": grass_w,
			"forest_weight": forest_w,
			"flower_weight": flower_w,
			"reed_weight": reed_w,
			"rock_weight": rock_w,
			"tree_species": species,
			"road_clear": not on_road,
			"building_clear": not in_building,
		}

	var cfg := {
		"seed": 20261214,
		"bounds": Rect2(-128.0, -128.0, 256.0, 256.0),
		"height_fn": height_fn,
		"normal_fn": normal_fn,
		"biome_fn": biome_fn,
		"density_scale": 1.0,
		"water_level": 0.0,
		"create_colliders": true,
	}

	var scatter_a: Node3D = FoliageScatter.new()
	root.add_child(scatter_a)
	var sum_a: Dictionary = scatter_a.populate_region(cfg)

	var mmi_count := 0
	var grass_shadows_off := false
	for ch in scatter_a.get_children():
		if ch is MultiMeshInstance3D:
			mmi_count += 1
			if ch.name == "GrassTufts":
				grass_shadows_off = (ch as MultiMeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var grass_n := int(sum_a["grass_count"])
	var flower_n := int(sum_a["flower_count"])
	var fern_n := int(sum_a["fern_count"])
	var reed_n := int(sum_a["reed_count"])
	var undergrowth_n := flower_n + fern_n + reed_n
	var boulder_n := int(sum_a["boulder_count"])
	var total_trees := int(sum_a["total_trees"])
	var tree_counts: Dictionary = sum_a["tree_counts"]
	var draw_calls := int(sum_a["total_draw_calls"])
	var colliders := int(sum_a["collider_count"])
	var digest_a := String(sum_a["digest_hex"])

	print("  Scatter stats (256m x 256m): draw_calls=%d grass=%d flowers=%d ferns=%d reeds=%d boulders=%d trees=%d %s colliders=%d" % [
		draw_calls, grass_n, flower_n, fern_n, reed_n, boulder_n, total_trees, str(tree_counts), colliders
	])

	_check(grass_n >= 4000, "Spawns >= 4,000 grass tufts over 256m x 256m", "grass=%d" % grass_n)
	_check(
		undergrowth_n >= 200 and flower_n > 0 and fern_n > 0 and reed_n > 0,
		"Spawns >= 200 flowers/ferns/reeds across all three undergrowth layers",
		"total=%d (flowers=%d ferns=%d reeds=%d)" % [undergrowth_n, flower_n, fern_n, reed_n]
	)
	_check(boulder_n >= 80, "Spawns >= 80 mossy boulders", "boulders=%d" % boulder_n)
	_check(
		total_trees >= 150 and int(tree_counts.get("oak", 0)) > 0 and int(tree_counts.get("willow", 0)) > 0
		and int(tree_counts.get("pine", 0)) > 0 and int(tree_counts.get("spruce", 0)) > 0,
		"Spawns >= 150 mixed-species trees across oak, willow, pine & spruce",
		"total=%d breakdown=%s" % [total_trees, str(tree_counts)]
	)
	_check(
		draw_calls <= 16 and draw_calls == mmi_count,
		"Batches entire landscape into <= 16 MultiMeshInstance3D draw calls",
		"draw_calls=%d mmi_children=%d" % [draw_calls, mmi_count]
	)
	_check(grass_shadows_off, "GrassTufts disables shadow casting for GPU performance")
	_check(colliders >= total_trees, "Batched StaticBody3D creates lightweight trunk & boulder colliders", "colliders=%d" % colliders)

	# Verify road/building clearance: no grass tuft sits inside road (|z-12|<2.5) or building footprint.
	var road_violations := 0
	var grass_node := scatter_a.get_node_or_null("GrassTufts") as MultiMeshInstance3D
	if grass_node != null and grass_node.multimesh != null:
		var mm := grass_node.multimesh
		for i in mm.instance_count:
			var p := mm.get_instance_transform(i).origin
			if absf(p.z - 12.0) < 2.9 or (absf(p.x + 36.0) < 5.9 and absf(p.z - 28.0) < 5.9):
				road_violations += 1
	_check(road_violations == 0, "Road and building clearance strictly respected", "violations=%d" % road_violations)

	# Second independent run with identical seed -> 100% bit-identical digest_hex.
	var scatter_b: Node3D = FoliageScatter.new()
	root.add_child(scatter_b)
	var sum_b: Dictionary = scatter_b.populate_region(cfg)
	var digest_b := String(sum_b["digest_hex"])
	_check(
		digest_a.length() == 64 and digest_a == digest_b,
		"Twin runs with identical seed produce 100% bit-identical digest_hex",
		"digest=%s" % digest_a.substr(0, 16)
	)
	print("  P3_SCATTER_DIGEST=%s" % digest_a)

	# Different seed produces different digest.
	var cfg_alt := cfg.duplicate()
	cfg_alt["seed"] = 99999991
	var sum_c: Dictionary = scatter_b.populate_region(cfg_alt)
	_check(String(sum_c["digest_hex"]) != digest_a, "Different seed produces distinct scatter digest")

	# Verify 512m x 512m full living landscape budget (10,000+ flora elements in < 15 draw calls).
	var cfg_512 := cfg.duplicate()
	cfg_512["bounds"] = Rect2(-256.0, -256.0, 512.0, 512.0)
	cfg_512["create_colliders"] = false
	var sum_512: Dictionary = scatter_b.populate_region(cfg_512)
	var total_flora_512 := (
		int(sum_512["grass_count"])
		+ int(sum_512["flower_count"])
		+ int(sum_512["fern_count"])
		+ int(sum_512["reed_count"])
		+ int(sum_512["boulder_count"])
		+ int(sum_512["total_trees"])
	)
	var dc_512 := int(sum_512["total_draw_calls"])
	_check(
		total_flora_512 >= 10000 and dc_512 < 15,
		"512m x 512m landscape renders 10,000+ organic flora elements in < 15 draw calls",
		"elements=%d draw_calls=%d (grass=%d trees=%d)" % [
			total_flora_512, dc_512, int(sum_512["grass_count"]), int(sum_512["total_trees"])
		]
	)

	# Free both scatter nodes cleanly.
	scatter_a.queue_free()
	scatter_b.queue_free()
	await process_frame


static func _inspect_mesh(mesh: ArrayMesh) -> Dictionary:
	if mesh == null or mesh.get_surface_count() == 0:
		return {"valid": false, "verts": 0, "tris": 0}
	var arr := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] if arr[Mesh.ARRAY_VERTEX] != null else PackedVector3Array()
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var idxs: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	@warning_ignore("integer_division")
	var tris := idxs.size() / 3
	var ok := verts.size() > 0 and norms.size() == verts.size() and uvs.size() == verts.size() and tris > 0
	return {"valid": ok, "verts": verts.size(), "tris": tris}
