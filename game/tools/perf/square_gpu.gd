extends "res://world/settlement/tools/settlement_photos.gd"
## Where the graphics card's time goes at a settlement's entrance and square (a window; the real game, High, 1920x1080):
## every group of drawn things (by shader, then by kind of node) is taken away alone, by its server instance, so the game
## does not notice; then a few shaders' steps one by one. Everything on is measured between, so drift of a busy PC shows.
##   REALM_REGION=1 godot --path game --script res://tools/perf/square_gpu.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> hours=12 only=hamlet_1
## Prints GPU lines: median ms of the card with it away against with it (mean of the passage before and after), triangles of
## the view and of the shadow maps, draws. Then SLOW lines: 900 frames at the square, each one 1.5 times the middle, with the
## card's, the render thread's, the scripts' and the pager's share of it.
const FRAMES := 60


func _run() -> void:
	_views.assign(["a_entrance", "b_square"])
	await super()


func _save(name: String) -> void:
	if DisplayServer.get_name() != "headless":              # a trial without a window draws nothing
		await super(name)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	print("GPU at %s" % name)
	await _seconds(2.0)
	var groups := _groups()
	var keys := groups.keys()
	keys.sort()
	var before := await _med()
	for k: String in keys:
		var list: Array = groups[k]
		for gi0: Variant in list:
			if is_instance_valid(gi0):
				RenderingServer.instance_set_visible((gi0 as GeometryInstance3D).get_instance(), false)
		await _seconds(0.15)
		var m := await _med()
		for gi: Variant in list:
			if is_instance_valid(gi):
				RenderingServer.instance_set_visible((gi as GeometryInstance3D).get_instance(), (gi as GeometryInstance3D).is_visible_in_tree())
		await _seconds(0.15)
		var after := await _med()
		_line("without %s (%d)" % [k, list.size()], before, m, after)
		before = after
	var mats := {}
	for gi: Node in root.find_children("*", "GeometryInstance3D", true, false):
		for m2: ShaderMaterial in _mats(gi as GeometryInstance3D):
			mats[m2] = m2.shader.resource_path if m2.shader != null else ""
	before = await _switch(before, "the region's look of the ground off", mats, "voxel_terrain", &"region_look", false)
	before = await _switch(before, "the ground's near pattern off", mats, "voxel_terrain", &"detail_far", 0.02, &"detail_near", 0.01)
	var vp := root.get_viewport()
	var ms := vp.msaa_3d
	vp.msaa_3d = Viewport.MSAA_DISABLED
	await _seconds(0.3)
	var m3 := await _med()
	vp.msaa_3d = ms
	await _seconds(0.3)
	var a3 := await _med()
	_line("without MSAA (%d)" % ms, before, m3, a3)
	vp.scaling_3d_scale = 0.5
	await _seconds(0.3)
	m3 = await _med()
	vp.scaling_3d_scale = 1.0
	await _seconds(0.3)
	before = await _med()
	_line("a quarter of the pixels", a3, m3, before)
	for l: Node in root.find_children("*", "DirectionalLight3D", true, false):
		var dl := l as DirectionalLight3D
		if dl.shadow_enabled:
			dl.shadow_enabled = false
			await _seconds(0.3)
			m3 = await _med()
			dl.shadow_enabled = true
			await _seconds(0.3)
			a3 = await _med()
			_line("no shadow of %s" % dl.name, before, m3, a3)
			before = a3
	await _tiles()
	await _slow(900)


## The far woods whole and in squares, in turn, the world standing still: the card, the render thread, draws, triangles, and
## whether the picture is the same.
func _tiles() -> void:
	var ff: FloraField = (_valley().get("world") as ValleyWorld).overworld.field_nodes
	if ff == null:
		return
	var vr := root.get_viewport_rid()
	var first: Image = null
	for m: float in [0.0, 512.0, 256.0, 1024.0, 0.0, 512.0, 256.0, 1024.0, 0.0]:
		paused = false
		for id: Variant in ff._far_nodes:
			(ff._far_nodes[id] as Node).queue_free()
		ff._far_nodes = {}
		ff.far_tile_m = m
		for sp: String in ff._far:
			for key: Vector2i in ff._far[sp]:
				ff._far_dirty[[ff._far_shape[sp][0], ff._tile_of(key)]] = true
		await process_frame
		while not ff.far_settled():
			await process_frame
		await _seconds(0.5)
		paused = true
		Engine.time_scale = 0.0
		for i in 5:
			await process_frame
		var img := await _picture()
		var g := await _med()
		var cpu: Array = []
		for i in FRAMES:
			await process_frame
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu())
		cpu.sort()
		Engine.time_scale = 1.0
		paused = false
		if first == null:
			first = img
		var a := first.get_data()
		var b := img.get_data()
		var n := 0
		for i in range(0, a.size(), 3 if img.get_format() == Image.FORMAT_RGB8 else 4):
			if absi(a[i] - b[i]) + absi(a[i + 1] - b[i + 1]) > 6:
				n += 1
		print("GPU   far woods in squares of %4.0f m (%3d sets): card %6.2f ms, render thread %5.2f ms, triangles %.0f k, draws %d; pixels unlike the first: %d" % [m, ff._far_nodes.size(), g[0], cpu[FRAMES / 2], g[1] / 1000.0, g[3], n])


func _switch(before: Array, what: String, mats: Dictionary, shader: String, p: StringName, v: Variant, p2 := &"", v2: Variant = null) -> Array:
	var old := {}
	for m: ShaderMaterial in mats:
		if String(mats[m]).get_file().get_basename() == shader:
			old[m] = [m.get_shader_parameter(p), m.get_shader_parameter(p2) if p2 != &"" else null]
			m.set_shader_parameter(p, v)
			if p2 != &"":
				m.set_shader_parameter(p2, v2)
	await _seconds(0.15)
	var x := await _med()
	for m: ShaderMaterial in old:
		m.set_shader_parameter(p, old[m][0])
		if p2 != &"":
			m.set_shader_parameter(p2, old[m][1])
	await _seconds(0.15)
	var after := await _med()
	_line("%s (%d materials)" % [what, old.size()], before, x, after)
	return after


func _line(what: String, a: Array, m: Array, b: Array) -> void:
	print("GPU   %-58s card %6.2f, %+5.2f ms (drift %+.2f); triangles %+8.0f k of %.0f k, shadow %+8.0f k of %.0f k; draws %+d" % [what, m[0], m[0] - (a[0] + b[0]) * 0.5,
		b[0] - a[0], (m[1] - b[1]) / 1000.0, b[1] / 1000.0, (m[2] - b[2]) / 1000.0, b[2] / 1000.0, m[3] - b[3]])


func _mats(gi: GeometryInstance3D) -> Array:
	var out: Array = []
	if gi.material_override is ShaderMaterial:
		return [gi.material_override]
	var mesh: Mesh = null
	if gi is MeshInstance3D:
		mesh = (gi as MeshInstance3D).mesh
	elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
		mesh = (gi as MultiMeshInstance3D).multimesh.mesh
	if mesh == null:
		return out
	for s in mesh.get_surface_count():
		var m: Material = (gi as MeshInstance3D).get_active_material(s) if gi is MeshInstance3D else mesh.surface_get_material(s)
		if m is ShaderMaterial:
			out.append(m)
	return out


func _groups() -> Dictionary:
	var out := {}
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var ms := _mats(gi)
		var sh := ((ms[0] as ShaderMaterial).shader.resource_path.get_file().get_basename() if not ms.is_empty() and (ms[0] as ShaderMaterial).shader != null else "no shader of ours")
		var what := String(gi.name).rstrip("0123456789_-@").get_slice("_", 0)
		if what == "" or String(gi.name).begins_with("@"):
			what = String(gi.get_parent().name).rstrip("0123456789_-@").get_slice("_", 0) + "/" + gi.get_class()
		if sh == "nature_tree" and gi is MultiMeshInstance3D:
			var hide: Variant = gi.get_instance_shader_parameter(&"lod_hide")
			what = "shade" if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else ("near" if hide == null or (hide as Vector2).x <= 0.0 else ("far" if (hide as Vector2).y <= 0.0 else "middle"))
		(out.get_or_add(sh + ": " + what, []) as Array).append(gi)
	var small: Array = []
	for k: String in out.keys():
		if (out[k] as Array).size() < 2 and not k.begins_with("nature") and not k.begins_with("voxel_terrain"):
			small.append_array(out[k])
			out.erase(k)
	if not small.is_empty():
		out["zz the single ones"] = small
	for k: String in out.keys():
		if not ["nature_plant", "nature_tree", "voxel: Variants", "voxel: Dress", "voxel: SiteMesh", "voxel_terrain: Ground", "rig_voxel: Skin"].any(func(w: String) -> bool: return k.begins_with(w)):
			out.erase(k)                         # the rest cost nothing that can be measured (22 December)
	return out


func _med() -> Array:
	var g: Array = []
	var vr := root.get_viewport_rid()
	for i in 4:
		await process_frame
	for i in FRAMES:
		await process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vr))
	g.sort()
	return [g[g.size() / 2],
		RenderingServer.viewport_get_render_info(vr, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_render_info(vr, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))]


func _slow(n: int) -> void:
	var lv := _valley()
	var rg: RegionPager = (lv.get("world") as ValleyWorld).region
	var vr := root.get_viewport_rid()
	var rows: Array = []
	var prev := Time.get_ticks_usec()
	for i in n:
		var ph := Engine.get_physics_frames()
		await process_frame
		var now := Time.get_ticks_usec()
		rows.append([(now - prev) / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(vr), RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu(),
			rg.frame_us / 1000.0 if rg != null else 0.0, str(rg.get("_frame_top")) if rg != null else "", Engine.get_physics_frames() - ph, str((lv.get("ai_director") as AiDirector).last_parts), i])
		prev = Time.get_ticks_usec()
	var t: Array = rows.map(func(r: Array) -> float: return r[0])
	t.sort()
	print("SLOW %d frames: middle %.2f, 99th %.2f, longest %.2f ms" % [n, t[n / 2], t[int(n * 0.99)], t[n - 1]])
	for r: Array in rows:
		if float(r[0]) > float(t[n / 2]) * 1.5:
			print("SLOW   frame %d: %.1f ms; card %.1f, render thread %.1f, pager %.1f %s, physics steps %d, people and beasts (us) %s" % [r[7], r[0], r[1], r[2], r[3], r[4], r[5], r[6]])


func _picture() -> Image:
	if DisplayServer.get_name() == "headless":
		return Image.create_empty(16, 9, false, Image.FORMAT_RGB8)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
