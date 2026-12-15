extends SceneTree
## Scratch: orthographic top-down map of Belorgard with a 10 m grid, to author AI anchors against.
var _lv: Node
func _initialize() -> void:
	call_deferred("_run")
func _frames(n: int) -> void:
	for i in n:
		await process_frame
func _run() -> void:
	var out := ""
	var cx := 0.0; var cz := 0.0; var size := 110.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("cx="): cx = float(a.substr(3))
		if a.begins_with("cz="): cz = float(a.substr(3))
		if a.begins_with("size="): size = float(a.substr(5))
	DisplayServer.window_set_size(Vector2i(1600, 1600))
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	var end := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < end:
		await process_frame
	_lv.get("player_ctrl").set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	var session: Variant = _lv.get("session")
	var w: Variant = _lv.get("world")
	var snap: Dictionary = (session.call("sync_weather_to_world", String(w.get("biome_id")), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = 12
	snap["minute"] = 0
	_lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(cx, 0, cz), "apply_shader_globals": true})
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size
	cam.far = 400.0
	root.add_child(cam)
	cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(cx, 120.0, cz))
	cam.make_current()
	# grid
	var im := ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	mi.material_override = m
	root.add_child(mi)
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var h := size * 0.5
	var g0x := floorf((cx - h) / 10.0) * 10.0
	var g0z := floorf((cz - h) / 10.0) * 10.0
	var x := g0x
	while x <= cx + h:
		var col := Color(1, 0, 0) if absf(x) < 0.01 else (Color(1, 1, 0) if int(absf(x)) % 50 == 0 else Color(1, 1, 1, 0.6))
		im.surface_set_color(col); im.surface_add_vertex(Vector3(x, 60, cz - h))
		im.surface_set_color(col); im.surface_add_vertex(Vector3(x, 60, cz + h))
		x += 10.0
	var z := g0z
	while z <= cz + h:
		var col := Color(1, 0, 0) if absf(z) < 0.01 else (Color(1, 1, 0) if int(absf(z)) % 50 == 0 else Color(1, 1, 1, 0.6))
		im.surface_set_color(col); im.surface_add_vertex(Vector3(cx - h, 60, z))
		im.surface_set_color(col); im.surface_add_vertex(Vector3(cx + h, 60, z))
		z += 10.0
	im.surface_end()
	var hud: Variant = _lv.get("hud")
	for c in _lv.get_children():
		if c is CanvasLayer: (c as CanvasLayer).visible = false
	await _frames(30)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("saved ", out, " ", img.get_size())
	quit()
