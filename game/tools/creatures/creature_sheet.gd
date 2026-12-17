extends SceneTree
## Lane creatures: a look at a creature on its own, in valley-like daylight, as one picture (a tool, not evidence: the
## frames that count come from the real valley, tools/creatures/creature_frames.gd).
##   godot --path game --script res://tools/creatures/creature_sheet.gd -- out=<png> species=horse [outfit=riding_tack]
##       [coat=bramble] [clips=walk,trot] [n=6] [turn=6] [dist=4.6] [cell=480x360] [baked=0] [crowd=1]
## First row: a turnaround at rest. Then one row per clip: n moments across its cycle, side on.

var _a := {"out": "user://creature.png", "species": "horse", "outfit": "", "coat": "", "clips": "", "n": "6", "turn": "6", "dist": "4.6", "cell": "480x360", "baked": "0", "crowd": "0", "yaw": "90", "look": "1.1"}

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
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_energy = 1.15
	sun.light_color = Color("#fff0d8")
	sun.shadow_enabled = true
	world.add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9db3c4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a8b8cc")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	world.add_child(we)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#5c7a3c")
	gm.roughness = 1.0
	ground.material_override = gm
	world.add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 38.0
	world.add_child(cam)
	cam.make_current()
	var t0 := Time.get_ticks_msec()
	var outs: Array = String(_a["outfit"]).split(",", false)
	var sp := String(_a["species"])
	var rig := CreatureRig.new()
	world.add_child(rig)
	rig.setup(sp, outs, String(_a["coat"]))
	print("built %s in %d ms: %d tris, %d bones, atlas %d, coats %s, bounds %s" % [sp, Time.get_ticks_msec() - t0, rig.model.triangles(), rig.motion.xf.size(), rig.model.size, rig.model.coats, rig.model.bounds])
	var rows: Array = []
	var dist := float(_a["dist"])
	var look := float(_a["look"])
	var row: Array[Image] = []
	var n := int(_a["turn"])
	for i in n:
		var ang := TAU * float(i) / n + 0.5
		cam.global_position = Vector3(sin(ang) * dist, look + dist * 0.12, cos(ang) * dist)
		cam.look_at(Vector3(0, look * 0.92, 0))
		row.append(await _grab())
	if n > 0:
		rows.append(row)
	var m := int(_a["n"])
	var yaw := deg_to_rad(float(_a["yaw"]))
	cam.global_position = Vector3(sin(yaw) * dist, look + dist * 0.08, cos(yaw) * dist)
	cam.look_at(Vector3(0, look * 0.92, 0))
	var crowd: CreatureCrowd = null
	if _a["crowd"] == "1":
		rig.visible = false
		crowd = CreatureCrowd.make("Crowd", sp, outs, 4, true)
		world.add_child(crowd)
	for cn: String in String(_a["clips"]).split(",", false):
		var r2: Array[Image] = []
		var c: CreatureMotion.Clip = rig.motion.clips[cn]
		for i in m:
			var ph := float(i) / float(m if c.loop else m - 1)
			if crowd != null:
				var p := CreatureCrowd.Play.new()
				p.clip = c.index
				p.phase = ph
				crowd.begin()
				crowd.add(Transform3D.IDENTITY, p, maxi(0, rig.model.coat_index(String(_a["coat"]))))
				crowd.finish()
			else:
				rig.speed = c.stride / 1.0 if c.stride > 0.0 else 0.0
				rig.play(cn, 0.0, ph, true)
				for _k in 20:
					rig.set_phase(ph)
					rig.advance(0.02, true)
					if c.stride <= 0.0:
						rig._cur_phase = ph
				rig.advance(0.0, true)
			r2.append(await _grab())
		rows.append(r2)
	var w := 0
	for r: Array in rows:
		w = maxi(w, r.size())
	var sheet := Image.create_empty(w * cell.x, rows.size() * cell.y, false, Image.FORMAT_RGB8)
	for y in rows.size():
		for x in (rows[y] as Array).size():
			var im := rows[y][x] as Image
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(x * cell.x, y * cell.y))
	sheet.save_png(String(_a["out"]))
	print("saved %s" % _a["out"])
	_vp.queue_free()
	await process_frame
	quit(0)


func _grab() -> Image:
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return _vp.get_texture().get_image()
