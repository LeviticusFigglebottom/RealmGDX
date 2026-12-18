extends SceneTree
## Lane creatures: the risen skeleton's concept sheet. The three variants (bare, ragged, mailed) from the front and
## from the side, beside a villager for scale, on stone under a warm key and a cool fill.
##   godot --path game --script res://tools/creatures/skeleton_concept.gd -- out=<png> [clip=stand] [phase=0.2] [baked=0]

const VARIANTS := [["bare", [], "bare"], ["ragged", ["skeleton_rags", "skeleton_sword"], "peat"], ["mailed", ["skeleton_mail", "skeleton_axe"], "tomb"]]
const GAP := 1.45

var _a := {"out": "user://skeleton_concept.png", "clip": "stand", "phase": "0.2", "baked": "0", "cell": "1920x700"}
var _vp: SubViewport = null


func _initialize() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=")
		if kv.size() == 2:
			_a[kv[0]] = kv[1]
	_run.call_deferred()


func _run() -> void:
	CreatureLibrary.use_baked = _a["baked"] == "1"
	var cell := Vector2i(int(String(_a["cell"]).split("x")[0]), int(String(_a["cell"]).split("x")[1]))
	_vp = SubViewport.new()
	_vp.size = cell
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var world := Node3D.new()
	_vp.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 38, 0)
	key.light_energy = 1.05
	key.light_color = Color("#ffe9d0")
	key.shadow_enabled = true
	world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -120, 0)
	fill.light_energy = 0.35
	fill.light_color = Color("#9fb8d8")
	world.add_child(fill)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2c2f35")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7a8496")
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	world.add_child(we)
	for wall: bool in [false, true]:
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(40, 0.2, 40) if not wall else Vector3(40, 8, 0.2)
		slab.mesh = bm
		slab.position = Vector3(0, -0.1, 0) if not wall else Vector3(0, 4, -3.0)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("#4a4b4e") if not wall else Color("#3a3c40")
		sm.roughness = 1.0
		slab.material_override = sm
		world.add_child(slab)
	var figs: Array[Node3D] = []
	# The villager: a figure of the game's own people, for scale.
	var man := NpcAssembler.spawn(NpcAssembler.look_for({"id": 4242, "sex": "m", "age": 34, "role": "farmer"}), world)
	figs.append(man)
	print("villager height %.3f m" % float((man.get_meta(&"rig_desc") as Dictionary).get("height", 0.0)))
	for v: Array in VARIANTS:
		var rig := CreatureRig.new()
		world.add_child(rig)
		var t0 := Time.get_ticks_msec()
		rig.setup("skeleton_risen", v[1], String(v[2]))
		print("%s: %d tris, %d bones, atlas %s, bounds %s, built in %d ms" % [v[0], rig.model.triangles(), rig.motion.xf.size(), rig.model.size, rig.model.bounds, Time.get_ticks_msec() - t0])
		var cn := String(_a["clip"])
		rig.play(cn, 0.0, float(_a["phase"]), true)
		for _k in 20:
			rig.set_phase(float(_a["phase"]))
			rig.advance(0.02, true)
			rig._cur_phase = float(_a["phase"])
		rig.advance(0.0, true)
		figs.append(rig)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.35
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	world.add_child(cam)
	cam.make_current()
	cam.global_position = Vector3(0, 0.98, 12)
	cam.look_at(Vector3(0, 0.98, 0))
	var rows: Array[Image] = []
	for turn: float in [0.0, -PI * 0.5, PI]:             # front, side, back
		for i in figs.size():
			figs[i].position = Vector3((float(i) - (figs.size() - 1) * 0.5) * GAP, 0, 0)
			figs[i].rotation.y = turn
		rows.append(await _grab())
	# The heads, close: front, three quarters, side.
	for i in figs.size():
		figs[i].rotation.y = [0.0, 0.0, -0.75, -PI * 0.5][i]
		figs[i].position = Vector3((float(i) - 1.5) * 0.62, 0, 0) if i > 0 else Vector3(-50, 0, 0)
	cam.size = 0.72
	cam.global_position = Vector3(-0.31, 1.52, 12)
	rows.append(await _grab())
	var sheet := Image.create_empty(cell.x, cell.y * rows.size(), false, Image.FORMAT_RGB8)
	for y in rows.size():
		rows[y].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(rows[y], Rect2i(Vector2i.ZERO, cell), Vector2i(0, y * cell.y))
	sheet.save_png(String(_a["out"]))
	print("saved %s" % _a["out"])
	_vp.queue_free()
	await process_frame
	quit(0)


func _grab() -> Image:
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	return _vp.get_texture().get_image()
