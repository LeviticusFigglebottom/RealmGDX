extends SceneTree
## Phase 0 calibration for the 350 draw-call budget: what does RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME count in
## Forward+ on this engine build? Renders N separate opaque boxes (own material each) with and without a shadowed sun,
## then the valley hero rig on and off. Run windowed:
##   godot --path game --script res://tools/visual_audit/draw_call_calibration.gd -- out=<file.json>

var _out := "user://draw_call_calibration.json"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	call_deferred("_run")


func _calls() -> int:
	for i in 12:
		await process_frame
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var doc := {"depth_prepass_setting": ProjectSettings.get_setting("rendering/driver/depth_prepass/enable"),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))}
	var scene := Node3D.new()
	root.add_child(scene)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 6, 22)
	scene.add_child(cam)
	cam.look_at(Vector3(0, 0, 0))
	cam.make_current()
	doc["empty_scene"] = await _calls()
	var boxes: Array[MeshInstance3D] = []
	for i in 100:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.from_hsv(float(i) / 100.0, 0.6, 0.8)
		bm.material = m
		mi.mesh = bm
		mi.position = Vector3(float(i % 10) * 2.0 - 9.0, 0.5, float(i / 10) * 2.0 - 9.0)
		scene.add_child(mi)
		boxes.append(mi)
	doc["boxes_100_unique_materials_no_light"] = await _calls()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = false
	scene.add_child(sun)
	doc["boxes_100_sun_no_shadow"] = await _calls()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	doc["boxes_100_sun_shadow_1_split"] = await _calls()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	doc["boxes_100_sun_shadow_4_splits"] = await _calls()
	var shared := StandardMaterial3D.new()
	for mi: MeshInstance3D in boxes:
		mi.mesh = boxes[0].mesh
		mi.material_override = shared
	sun.shadow_enabled = false
	doc["boxes_100_same_mesh_and_material_no_shadow"] = await _calls()
	scene.queue_free()
	await process_frame

	# The live valley: what one hero rig costs, and what shadows cost.
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(lv)
	for i in 360:
		await process_frame
	(load("res://polish/graphics_quality.gd")).call("apply_preset", "High", lv, root)
	(lv.get("player_ctrl") as Object).set("input_enabled", false)
	doc["valley_spawn_high"] = await _calls()
	var actor := lv.get("player_actor") as Node3D
	var rig := actor.get("rig") as Node3D
	var rig_meshes := 0
	var stack: Array[Node] = [actor]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree():
			rig_meshes += 1
	doc["hero_visible_mesh_instances"] = rig_meshes
	actor.visible = false
	doc["valley_spawn_high_hero_hidden"] = await _calls()
	actor.visible = true
	var suns: Array[DirectionalLight3D] = []
	stack = [lv]
	while not stack.is_empty():
		var n2: Node = stack.pop_back()
		for c in n2.get_children():
			stack.append(c)
		if n2 is DirectionalLight3D and (n2 as DirectionalLight3D).shadow_enabled:
			suns.append(n2)
	doc["shadowed_directional_lights"] = suns.size()
	for s: DirectionalLight3D in suns:
		s.shadow_enabled = false
	doc["valley_spawn_high_no_sun_shadow"] = await _calls()
	actor.visible = false
	doc["valley_spawn_high_no_sun_shadow_hero_hidden"] = await _calls()
	doc["valley_estimate_function"] = lv.call("get_total_draw_call_estimate")
	var f := FileAccess.open(_out, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc, "  "))
	f.close()
	print("draw_call_calibration -> ", JSON.stringify(doc))
	quit()
