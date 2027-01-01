extends SceneTree
## Phase 2 Overhaul Headless Verification Suite:
##   1. Native Windows x86_64 `template_release` GDExtension DLLs (`realm_voxel` + `chronicle`)
##      and `.gdextension` `windows.release.x86_64` wiring + PE32+ x86-64 header validation.
##   2. `res://shaders/viewmodel_depth.gdshader` clean load, Reverse-Z clip-depth math, PBR uniforms.
##   3. Zero-SubViewport `ViewModel` (`res://rig/view_model.gd`):
##      - 0 SubViewport nodes, 0 CanvasLayer nodes, 0 TextureRect nodes
##      - Main-camera attachment without stealing `current`
##      - `viewmodel_depth.gdshader` auto-applied to voxel & multi-material PBR weapons
##      - Mouse-look inertia lag & damped recoil spring hooks
##      - Clean 0-orphan teardown
##   4. `GraphicsQuality` (`res://polish/graphics_quality.gd`):
##      - All 4 presets (`Low`, `Medium`, `High`, `Ultra`) on 12 OmniLight3D + 2 SpotLight3D +
##        DirectionalLight3D + WorldEnvironment + Viewport
##      - `distance_fade_enabled == true` on all local lights, shadowed omni cap enforced (0/2/4/6)
##      - 2x bit-identical deterministic summary digest + static mesh batcher + 0 orphan nodes.
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://polish/tests/test_overhaul_p2_perf_and_viewmodel.gd

const GraphicsQualityT := preload("res://polish/graphics_quality.gd")
const VIEWMODEL_SHADER_PATH := "res://shaders/viewmodel_depth.gdshader"

var _passed := 0
var _failed := 0
var _det: Dictionary = {}


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _run() -> void:
	await process_frame
	var orphan_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_test_release_dlls_and_gdextensions()
	_test_viewmodel_shader()
	_test_zero_subviewport_viewmodel()
	_test_graphics_quality_presets_and_batcher()
	_test_static_hygiene()

	var orphan_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphan_end == orphan_start, "suite.zero_orphan_nodes", "before=%d after=%d" % [orphan_start, orphan_end])
	_det["suite_orphan_delta"] = orphan_end - orphan_start

	var master_digest := RealmRng.hash_variant(_det)
	print("OVERHAUL_P2_DIGEST: %s" % master_digest)
	print("OVERHAUL_P2_TESTS: passed=%d failed=%d digest=%s" % [_passed, _failed, master_digest])
	quit(0 if _failed == 0 else _failed)


# ==============================================================================
# 1. Native `template_release` DLLs & `.gdextension` Verification
# ==============================================================================

func _inspect_pe_dll(abs_path: String) -> Dictionary:
	if not FileAccess.file_exists(abs_path):
		return {"exists": false, "size": 0, "mz": false, "pe64": false}
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return {"exists": false, "size": 0, "mz": false, "pe64": false}
	var sz := int(f.get_length())
	var hdr := f.get_buffer(mini(sz, 1024))
	f.close()
	var mz := hdr.size() >= 64 and hdr[0] == 0x4D and hdr[1] == 0x5A # "MZ"
	var pe64 := false
	if mz:
		var pe_off := int(hdr[60]) | (int(hdr[61]) << 8) | (int(hdr[62]) << 16) | (int(hdr[63]) << 24)
		if pe_off >= 0 and pe_off + 26 <= hdr.size():
			var is_pe := hdr[pe_off] == 0x50 and hdr[pe_off + 1] == 0x45 and hdr[pe_off + 2] == 0 and hdr[pe_off + 3] == 0
			var machine := int(hdr[pe_off + 4]) | (int(hdr[pe_off + 5]) << 8)
			var opt_magic := int(hdr[pe_off + 24]) | (int(hdr[pe_off + 25]) << 8)
			# AMD64 machine = 0x8664, PE32+ optional magic = 0x020B
			pe64 = is_pe and machine == 0x8664 and opt_magic == 0x020B
	return {"exists": true, "size": sz, "mz": mz, "pe64": pe64}


func _parse_release_dll_res_path(ext_res_path: String) -> String:
	if not FileAccess.file_exists(ext_res_path):
		return ""
	var text := FileAccess.get_file_as_string(ext_res_path)
	for raw_ln: String in text.split("\n"):
		var ln := raw_ln.strip_edges()
		if ln.begins_with("windows.release.x86_64"):
			var eq := ln.find("=")
			if eq >= 0:
				return ln.substr(eq + 1).strip_edges().trim_prefix("\"").trim_suffix("\"")
	return ""


func _test_release_dlls_and_gdextensions() -> void:
	var game_dir := ProjectSettings.globalize_path("res://")
	var repo_root := game_dir.trim_suffix("/").trim_suffix("\\").get_base_dir()

	var expected_dlls := {
		"game_realm_voxel": game_dir.path_join("bin/realm_voxel.windows.template_release.x86_64.dll"),
		"game_chronicle": game_dir.path_join("bin/chronicle.windows.template_release.x86_64.dll"),
		"mirror_realm_voxel": repo_root.path_join("game_bin/realm_voxel.windows.template_release.x86_64.dll"),
	}
	for k: String in expected_dlls.keys():
		var info := _inspect_pe_dll(String(expected_dlls[k]))
		_check(bool(info["exists"]), "dll.%s_exists" % k, String(expected_dlls[k]))
		_check(int(info["size"]) > 100_000, "dll.%s_gt_100kb" % k, "bytes=%d" % int(info["size"]))
		_check(bool(info["mz"]), "dll.%s_valid_mz_header" % k)
		_check(bool(info["pe64"]), "dll.%s_valid_pe32plus_x86_64" % k)

	# Verify both .gdextension descriptors resolve windows.release.x86_64 to existing template_release DLLs
	var rv_rel := _parse_release_dll_res_path("res://realm_voxel.gdextension")
	var ch_rel := _parse_release_dll_res_path("res://chronicle.gdextension")
	_check(rv_rel == "res://bin/realm_voxel.windows.template_release.x86_64.dll", "gdext.realm_voxel_release_path", rv_rel)
	_check(ch_rel == "res://bin/chronicle.windows.template_release.x86_64.dll", "gdext.chronicle_release_path", ch_rel)
	_check(FileAccess.file_exists(rv_rel), "gdext.realm_voxel_release_file_exists")
	_check(FileAccess.file_exists(ch_rel), "gdext.chronicle_release_file_exists")

	# Verify game/bin and game_bin realm_voxel release DLLs are byte-identical
	var a_bytes := FileAccess.get_file_as_bytes(String(expected_dlls["game_realm_voxel"]))
	var b_bytes := FileAccess.get_file_as_bytes(String(expected_dlls["mirror_realm_voxel"]))
	_check(a_bytes.size() > 100_000 and a_bytes == b_bytes, "dll.realm_voxel_bin_mirror_identical")

	_det["gdext_release_paths"] = {"realm_voxel": rv_rel, "chronicle": ch_rel}


# ==============================================================================
# 2. ViewModel Depth Shader Verification
# ==============================================================================

func _test_viewmodel_shader() -> void:
	_check(ResourceLoader.exists(VIEWMODEL_SHADER_PATH), "shader.exists")
	var sh := ResourceLoader.load(VIEWMODEL_SHADER_PATH) as Shader
	_check(sh != null, "shader.loads_as_shader")
	if sh == null:
		return
	var code := sh.code
	_check(code.length() > 200, "shader.non_empty_code", "len=%d" % code.length())
	_check("shader_type spatial;" in code, "shader.is_spatial")
	_check("depth_draw_opaque" in code and "cull_back" in code, "shader.render_modes")
	_check("PROJECTION_MATRIX" in code and "POSITION = clip_pos;" in code, "shader.clip_depth_override")
	_check("depth_scale" in code and "viewmodel_fov" in code, "shader.depth_and_fov_uniforms")
	_check("METALLIC" in code and "ROUGHNESS" in code and "ALBEDO" in code, "shader.pbr_outputs")
	# the same light as on the body, number for number: with its own the hand stood burnt white at noon
	var body := (load("res://rig/rig_voxel.gdshader") as Shader).code
	_check(code.count("rig_light.gdshaderinc") == 1 and body.count("rig_light.gdshaderinc") == 1 and not "void light()" in code and not "void light()" in body, "shader.takes_light_as_the_body")
	for k: String in ["leather_spec", "metal_rough", "metal_spec", "metal_mirror", "metal_polish", "bounce"]:
		var line := "uniform float %s = " % k
		_check(line in code and code.get_slice(line, 1).get_slice(";", 0) == body.get_slice(line, 1).get_slice(";", 0), "shader.same_" + k)

	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter(&"depth_scale", 0.12)
	sm.set_shader_parameter(&"metallic", 0.75)
	sm.set_shader_parameter(&"roughness", 0.25)
	_check(sm.shader == sh and is_equal_approx(float(sm.get_shader_parameter(&"depth_scale")), 0.12), "shader.material_param_roundtrip")
	_det["shader_has_pbr"] = true


# ==============================================================================
# 3. Zero-SubViewport ViewModel Verification
# ==============================================================================

func _count_descendants_of_type(node: Node, type_name: String) -> int:
	var n := 0
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur.is_class(type_name):
			n += 1
		for ch in cur.get_children():
			stack.append(ch)
	return n


func _collect_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is MeshInstance3D:
			out.append(cur as MeshInstance3D)
		for ch in cur.get_children():
			stack.append(ch)
	return out


func _test_zero_subviewport_viewmodel() -> void:
	var orphan0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var stage := Node3D.new()
	stage.name = "VMTestStage"
	root.add_child(stage)

	var main_cam := Camera3D.new()
	main_cam.name = "MainTestCam"
	main_cam.fov = 70.0
	main_cam.position = Vector3(0.0, 1.6, 0.0)
	stage.add_child(main_cam)
	main_cam.make_current()

	var rig_desc := RigParts.villager()
	var vm := ViewModel.new(null, rig_desc, null, null)
	stage.add_child(vm)
	vm.attach_to_camera(main_cam, true)
	vm.set_family(&"blade")
	vm.update(main_cam, 1.0 / 60.0)

	# Core zero-SubViewport / zero-CanvasLayer / zero-TextureRect assertions
	var subviewports := _count_descendants_of_type(vm, "SubViewport")
	var canvas_layers := _count_descendants_of_type(vm, "CanvasLayer")
	var texture_rects := _count_descendants_of_type(vm, "TextureRect")
	_check(subviewports == 0, "vm.zero_subviewports", "found=%d" % subviewports)
	_check(canvas_layers == 0, "vm.zero_canvas_layers", "found=%d" % canvas_layers)
	_check(texture_rects == 0, "vm.zero_texture_rects", "found=%d" % texture_rects)
	_check(vm.get_parent() == main_cam, "vm.attached_directly_to_camera")
	_check(main_cam.current and not vm.camera.current, "vm.does_not_steal_current_camera")

	# Verify EVERY mesh in ViewModel uses viewmodel_depth.gdshader, main layer 1, no shadow casting
	var vm_shader := ViewModel.get_viewmodel_shader()
	var meshes := _collect_mesh_instances(vm)
	_check(meshes.size() >= 2, "vm.has_arm_and_weapon_meshes", "count=%d" % meshes.size())
	var all_shader_ok := true
	var all_layer_ok := true
	var all_no_shadow := true
	for mi: MeshInstance3D in meshes:
		if mi.layers != ViewModel.VM_RENDER_LAYER:
			all_layer_ok = false
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			all_no_shadow = false
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(s)
			if not (mat is ShaderMaterial and (mat as ShaderMaterial).shader == vm_shader):
				all_shader_ok = false
	_check(all_shader_ok, "vm.all_voxel_surfaces_use_viewmodel_depth_shader")
	# ... and knows of every face what it is made of, whatever plain material the actor brings
	var plain := ViewModel.new(null, {}, StandardMaterial3D.new(), StandardMaterial3D.new())
	plain._ensure_vm_materials()
	_check(bool(plain._vm_mat.get_shader_parameter(&"use_voxel_surface_pbr")), "vm.faces_keep_their_materials")
	plain.free()
	_check(all_layer_ok, "vm.all_meshes_on_main_render_layer")
	_check(all_no_shadow, "vm.all_meshes_cast_no_shadows")

	# Verify Phase 6 custom multi-material PBR weapon attachment + automatic shader conversion
	var custom_wpn := Node3D.new()
	custom_wpn.name = "CustomPbrLongsword"
	var blade_mi := MeshInstance3D.new()
	blade_mi.name = "SteelBlade"
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.04, 0.08, 0.72)
	blade_mi.mesh = blade_mesh
	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.82, 0.85, 0.90)
	steel_mat.metallic = 0.92
	steel_mat.roughness = 0.22
	steel_mat.vertex_color_use_as_albedo = false
	blade_mi.set_surface_override_material(0, steel_mat)
	custom_wpn.add_child(blade_mi)

	var hilt_mi := MeshInstance3D.new()
	hilt_mi.name = "BrassGuard"
	var hilt_mesh := BoxMesh.new()
	hilt_mesh.size = Vector3(0.18, 0.04, 0.04)
	hilt_mi.mesh = hilt_mesh
	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.86, 0.68, 0.28)
	brass_mat.metallic = 0.85
	brass_mat.roughness = 0.30
	brass_mat.vertex_color_use_as_albedo = false
	hilt_mi.set_surface_override_material(0, brass_mat)
	custom_wpn.add_child(hilt_mi)

	vm.equip(custom_wpn, &"blade")
	var conv_blade := blade_mi.get_surface_override_material(0) as ShaderMaterial
	var conv_hilt := hilt_mi.get_surface_override_material(0) as ShaderMaterial
	_check(conv_blade != null and conv_blade.shader == vm_shader, "vm.custom_pbr_blade_converted_to_depth_shader")
	_check(conv_hilt != null and conv_hilt.shader == vm_shader, "vm.custom_pbr_hilt_converted_to_depth_shader")
	if conv_blade != null:
		_check(is_equal_approx(float(conv_blade.get_shader_parameter(&"metallic")), 0.92), "vm.custom_pbr_metallic_preserved")
		_check(is_equal_approx(float(conv_blade.get_shader_parameter(&"roughness")), 0.22), "vm.custom_pbr_roughness_preserved")
		_check(not bool(conv_blade.get_shader_parameter(&"use_vertex_color")), "vm.custom_pbr_vertex_color_flag_preserved")

	# Verify mouse-look inertia lag + damped recoil spring hooks
	vm.reset_springs()
	vm.add_look_impulse(Vector2(25.0, -10.0))
	vm.trigger_swing_impulse(&"overhead", true)
	vm.update(main_cam, 1.0 / 60.0)
	_check(vm.sway_offset.length() > 0.001, "vm.look_inertia_responds")
	_check(vm.recoil_offset.length() > 0.001, "vm.recoil_spring_responds")
	for _f in 90:
		vm.update(main_cam, 1.0 / 60.0)
	_check(vm.sway_offset.length() < 0.002 and vm.recoil_offset.length() < 0.002, "vm.springs_settle_to_rest")

	# Verify visibility toggle & coverage()
	vm.set_visible_mode(false)
	_check(not vm.enabled and not vm.anchor.visible, "vm.set_visible_mode_off")
	vm.set_visible_mode(true)
	_check(vm.enabled and vm.anchor.visible, "vm.set_visible_mode_on")
	var cov := vm.coverage(Vector2i(80, 45))
	_check(float(cov["fraction"]) > 0.0 and float(cov["fraction"]) < 0.25, "vm.coverage_reasonable", "frac=%.4f" % float(cov["fraction"]))

	# Verify freeing clears everything cleanly with 0 orphans (including any queued old weapon!)
	vm.set_family(&"") # queues previous weapon -> flush by detaching/freeing directly before stage free
	if vm.weapon != null:
		vm.weapon.free()
		vm.weapon = null
	# Free any queued children under Socket before synchronous free
	var sock := vm.arm_r.get_node("Socket")
	for ch in sock.get_children():
		sock.remove_child(ch)
		ch.free()
	root.remove_child(stage)
	stage.free()

	var orphan1 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphan1 == orphan0, "vm.zero_orphan_nodes", "before=%d after=%d" % [orphan0, orphan1])
	_det["vm_subviewports"] = subviewports
	_det["vm_canvas_layers"] = canvas_layers
	_det["vm_texture_rects"] = texture_rects


# ==============================================================================
# 4. GraphicsQuality Presets, Light Optimizer & Static Mesh Batcher
# ==============================================================================

func _build_synthetic_quality_scene() -> Dictionary:
	var scene := Node3D.new()
	scene.name = "QualityTestScene"

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 400.0
	scene.add_child(sun)

	var we := WorldEnvironment.new()
	we.name = "WorldEnv"
	var env := Environment.new()
	env.ssao_enabled = false
	env.sdfgi_enabled = false
	env.glow_enabled = false
	env.volumetric_fog_enabled = false
	we.environment = env
	scene.add_child(we)

	var omnis: Array[OmniLight3D] = []
	for i in 12:
		var ol := OmniLight3D.new()
		ol.name = "TorchOmni_%02d" % i
		ol.position = Vector3(float(i) * 2.5, 2.0, float(i % 3) * 3.0)
		ol.light_energy = 0.8 + float(i) * 0.25
		ol.omni_range = 6.0 + float(i % 4) * 2.0
		ol.shadow_enabled = true
		ol.distance_fade_enabled = false
		scene.add_child(ol)
		omnis.append(ol)

	var spots: Array[SpotLight3D] = []
	for j in 2:
		var sl := SpotLight3D.new()
		sl.name = "SconceSpot_%02d" % j
		sl.light_energy = 0.6 + float(j) * 0.2
		sl.spot_range = 7.0
		sl.shadow_enabled = true
		sl.distance_fade_enabled = false
		scene.add_child(sl)
		spots.append(sl)

	return {"scene": scene, "sun": sun, "we": we, "omnis": omnis, "spots": spots}


func _run_preset_sweep() -> Dictionary:
	var fixture := _build_synthetic_quality_scene()
	var scene: Node3D = fixture["scene"]
	var sun: DirectionalLight3D = fixture["sun"]
	var we: WorldEnvironment = fixture["we"]
	var omnis: Array[OmniLight3D] = fixture["omnis"]
	var spots: Array[SpotLight3D] = fixture["spots"]

	var vp := SubViewport.new()
	vp.name = "QualityCheckVP"
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.add_child(scene)
	root.add_child(vp)

	var per_preset: Dictionary = {}
	var expected_caps := {
		GraphicsQualityT.LOW: 0,
		GraphicsQualityT.MEDIUM: 2,
		GraphicsQualityT.HIGH: 4,
		GraphicsQualityT.ULTRA: 6,
	}
	var expected_dist := {
		GraphicsQualityT.LOW: 60.0,
		GraphicsQualityT.MEDIUM: 100.0,
		GraphicsQualityT.HIGH: 150.0,
		GraphicsQualityT.ULTRA: 220.0,
	}

	# A second environment that opted into volumetric fog keeps it on High and Ultra and loses it on Low and Medium.
	var we_vol := WorldEnvironment.new()
	we_vol.environment = Environment.new()
	we_vol.environment.volumetric_fog_enabled = true
	var vol_holder := Node.new()
	vol_holder.add_child(we_vol)
	scene.add_child(vol_holder)
	for pid: int in [GraphicsQualityT.LOW, GraphicsQualityT.MEDIUM, GraphicsQualityT.HIGH, GraphicsQualityT.ULTRA]:
		var res := GraphicsQualityT.apply_to_scene(scene, pid, vp)
		var pname := GraphicsQualityT.preset_name(pid)
		var cfg := GraphicsQualityT.get_preset(pid)

		_check(String(res["preset_name"]) == pname, "gq.%s_name_matches" % pname)
		_check(bool(res["viewport_applied"]), "gq.%s_viewport_applied" % pname)
		_check(int(vp.msaa_3d) == int(cfg["msaa_3d"]), "gq.%s_msaa_3d" % pname)
		_check(int(vp.positional_shadow_atlas_size) == int(cfg["shadow_atlas_size"]), "gq.%s_shadow_atlas" % pname)
		_check(is_equal_approx(sun.directional_shadow_max_distance, float(expected_dist[pid])), "gq.%s_sun_dist" % pname)
		_check(we.environment.ssao_enabled == bool(cfg["ssao_enabled"]), "gq.%s_ssao" % pname)
		_check(we.environment.sdfgi_enabled == bool(cfg["sdfgi_enabled"]), "gq.%s_sdfgi" % pname)
		_check(we.environment.glow_enabled == bool(cfg["glow_enabled"]), "gq.%s_glow" % pname)
		# The scene authored no volumetric fog, so no preset turns it on (it would be Godot's default white volume).
		_check(not we.environment.volumetric_fog_enabled, "gq.%s_vol_fog_not_invented" % pname)
		_check(we_vol.environment.volumetric_fog_enabled == bool(cfg["volumetric_fog_enabled"]), "gq.%s_vol_fog_authored" % pname)

		var all_fade_on := true
		var shadowed_count := 0
		for ol: OmniLight3D in omnis:
			if not ol.distance_fade_enabled or not is_equal_approx(ol.distance_fade_begin, float(cfg["omni_fade_begin"])) or not is_equal_approx(ol.distance_fade_length, float(cfg["omni_fade_length"])):
				all_fade_on = false
			if ol.shadow_enabled:
				shadowed_count += 1
		for sl: SpotLight3D in spots:
			if not sl.distance_fade_enabled:
				all_fade_on = false
			if sl.shadow_enabled:
				shadowed_count += 1

		var cap: int = expected_caps[pid]
		_check(all_fade_on, "gq.%s_all_14_local_lights_distance_fade_enabled" % pname)
		_check(shadowed_count == cap, "gq.%s_shadowed_cap_enforced" % pname, "got=%d want=%d" % [shadowed_count, cap])
		_check(int((res["lights"] as Dictionary)["shadowed_after"]) == cap, "gq.%s_summary_shadowed_after" % pname)
		per_preset[pname] = String(res["digest"])

	# Verify descending then ascending restores shadowed lights deterministically (ULTRA -> LOW -> HIGH)
	GraphicsQualityT.apply_to_scene(scene, GraphicsQualityT.LOW, vp)
	var after_low := 0
	for ol: OmniLight3D in omnis:
		if ol.shadow_enabled:
			after_low += 1
	var res_high_again := GraphicsQualityT.apply_to_scene(scene, GraphicsQualityT.HIGH, vp)
	_check(after_low == 0 and int((res_high_again["lights"] as Dictionary)["shadowed_after"]) == 4, "gq.roundtrip_low_to_high_restores_4_shadows")

	root.remove_child(vp)
	vp.free()
	return per_preset


func _test_graphics_quality_presets_and_batcher() -> void:
	var orphan0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_check(GraphicsQualityT.PRESET_NAMES == ["Low", "Medium", "High", "Ultra"], "gq.preset_names_order")
	_check(GraphicsQualityT.preset_from_name("ultra") == GraphicsQualityT.ULTRA, "gq.preset_from_name")
	_check(GraphicsQualityT.clamp_preset_id(99) == GraphicsQualityT.ULTRA and GraphicsQualityT.clamp_preset_id(-5) == GraphicsQualityT.LOW, "gq.clamp_preset_id")

	var sweep1 := _run_preset_sweep()
	var sweep2 := _run_preset_sweep()
	var h1 := RealmRng.hash_variant(sweep1)
	var h2 := RealmRng.hash_variant(sweep2)
	_check(h1 == h2 and h1.length() == 64, "gq.2x_bit_identical_digest", "h1=%s h2=%s" % [h1, h2])
	_det["gq_sweep_digest"] = h1

	# Test GraphicsQuality.merge_static_meshes() batching utility
	var batch_root := Node3D.new()
	batch_root.name = "PropBatchTest"
	var mat_wood := StandardMaterial3D.new()
	mat_wood.albedo_color = Color(0.45, 0.30, 0.18)
	var mat_iron := StandardMaterial3D.new()
	mat_iron.albedo_color = Color(0.32, 0.34, 0.38)
	var box := BoxMesh.new()
	box.size = Vector3(0.4, 0.4, 0.4)

	for i in 6:
		var mi := MeshInstance3D.new()
		mi.name = "Prop_%d" % i
		mi.mesh = box
		mi.position = Vector3(float(i) * 1.2, 0.2, 0.0)
		mi.set_surface_override_material(0, mat_wood if i < 4 else mat_iron)
		if i == 5:
			# Give one prop a StaticBody3D child to ensure collision is preserved
			var sb := StaticBody3D.new()
			sb.name = "KeepCollider"
			mi.add_child(sb)
		batch_root.add_child(mi)

	# Add a no_batch sentinel that must NOT be merged
	var sentinel := MeshInstance3D.new()
	sentinel.name = "DynamicProp"
	sentinel.mesh = box
	sentinel.set_meta(GraphicsQualityT.META_NO_BATCH, true)
	batch_root.add_child(sentinel)

	var mat_cache := {}
	var bres := GraphicsQualityT.merge_static_meshes(batch_root, mat_cache)
	_check(int(bres["merged_meshes"]) == 6, "gq.batch_merged_6_meshes", str(bres))
	_check(int(bres["output_surfaces"]) == 2, "gq.batch_2_material_surfaces", str(bres))
	_check(int(bres["draw_calls_saved"]) == 4, "gq.batch_saved_4_draw_calls", str(bres))
	_check(bres["batched_node"] != null and (bres["batched_node"] as MeshInstance3D).mesh.get_surface_count() == 2, "gq.batch_node_valid")
	_check(sentinel.mesh != null and sentinel.visible, "gq.batch_skipped_no_batch_sentinel")
	var kept_prop := batch_root.get_node_or_null("Prop_5")
	_check(kept_prop != null and kept_prop.get_node_or_null("KeepCollider") != null, "gq.batch_preserved_collider_child")

	batch_root.free()

	var orphan1 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphan1 == orphan0, "gq.zero_orphan_nodes", "before=%d after=%d" % [orphan0, orphan1])


# ==============================================================================
# 5. Static Hygiene Audit
# ==============================================================================

func _test_static_hygiene() -> void:
	var files: Array[String] = [
		"res://rig/view_model.gd",
		"res://polish/graphics_quality.gd",
	]
	var forbidden := [
		[r'\b(randf|randi|randf_range|randi_range|randomize)\s*\(', "raw engine RNG"],
		[r'\bRandomNumberGenerator\b', "raw RandomNumberGenerator"],
		[r'\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b', "raw key/mouse token"],
		[r'static var (the_)?player\b', "player singleton"],
		[r'get_first_node_in_group\(&?"player"\)', "player group singleton"],
	]
	var compiled: Array = []
	for p: Array in forbidden:
		var rx := RegEx.new()
		rx.compile(String(p[0]))
		compiled.append([rx, String(p[1])])

	var hits := 0
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for idx in lines.size():
			var ln := lines[idx]
			if ln.strip_edges().begins_with("#"):
				continue
			for item: Array in compiled:
				if (item[0] as RegEx).search(ln) != null:
					hits += 1
					printerr("HYGIENE HIT %s:%d (%s): %s" % [fp, idx + 1, String(item[1]), ln.strip_edges()])
	_check(hits == 0, "hygiene.zero_violations", "hits=%d" % hits)
	_det["hygiene_hits"] = hits
