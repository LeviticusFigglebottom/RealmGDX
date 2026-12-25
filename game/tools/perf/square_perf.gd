extends "res://world/settlement/tools/settlement_photos.gd"
## What a town square costs, system by system (a window, a quiet PC). settlement_photos.gd walks the real game to a settlement's
## entrance (a_entrance) and its square (b_square); at each this measures the view, and at the square again with one thing at
## a time taken away, then the crowd's own steps one by one:
##   REALM_REGION=1 godot --path game --script res://tools/perf/square_perf.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> hours=12 only=hamlet_1 [tiers=3]
## Prints SQUARE lines: median and slowest hundredth of the frames, script time of the process and the physics step, GPU, draw
## calls, the AiDirector's parts and the people drawn. Everything on is measured first and last: a PC that got busier shows.
const FRAMES := 150


func _run() -> void:
	if _views.is_empty():
		_views.assign(["a_entrance", "b_square"])
	await super()


func _save(name: String) -> void:
	await super(name)
	var lv := _valley()
	var dir: AiDirector = lv.get("ai_director")
	var crowd: SettlementCrowd = dir.settlements
	print("SQUARE %s" % name)
	await _phase("warming, not counted", dir, crowd)
	var base := await _phase("everything on", dir, crowd)
	if not name.ends_with("b_square"):
		return
	var region: Node = (lv.get("world") as ValleyWorld).region
	var hud: Node = lv.get("hud")
	var phases: Array = [
		["people not stepped", func() -> void: dir.settlements = null, func() -> void: dir.settlements = crowd],
		["people not drawn", func() -> void: crowd.visible = false, func() -> void: crowd.visible = true],
		["people neither stepped nor drawn", func() -> void: dir.settlements = null; crowd.visible = false, func() -> void: dir.settlements = crowd; crowd.visible = true],
		["bodies' own _process off (skin)", func() -> void: _bodies(crowd, func(r: Node) -> void: r.set_process(false)), func() -> void: _bodies(crowd, func(r: Node) -> void: r.set_process(true))],
		["people cast no shadow", func() -> void: _bodies(crowd, func(r: Node) -> void: _shadow(r, 0)), func() -> void: _bodies(crowd, func(r: Node) -> void: _shadow(r, 1 if r.get("_casts") else 0))],
		["no AiDirector", func() -> void: lv.set("ai_director", null), func() -> void: lv.set("ai_director", dir)],
		["no pager", func() -> void: region.set_process(false), func() -> void: region.set_process(true)],
		["no HUD", func() -> void: hud.set("visible", false), func() -> void: hud.set("visible", true)],
		["no LivingValley at all", func() -> void: lv.set_process(false); lv.set_physics_process(false), func() -> void: lv.set_process(true); lv.set_physics_process(true)],
	]
	for p: Array in phases:
		(p[1] as Callable).call()
		await _seconds(0.3)
		var m := await _phase(p[0], dir, crowd)
		(p[2] as Callable).call()
		await _seconds(0.3)
		print("SQUARE     against everything on: frame %+.2f ms, process %+.2f, physics %+.2f, GPU %+.2f, draws %+d" % [m[0] - base[0], m[1] - base[1], m[2] - base[2], m[3] - base[3], m[4] - base[4]])
	await _phase("everything on, again", dir, crowd)
	_steps(crowd)


func _bodies(crowd: SettlementCrowd, f: Callable) -> void:
	for a: Variant in crowd._drawn:
		if a.rig != null:
			f.call(a.rig)


func _shadow(r: Node, on: int) -> void:
	for sk: GeometryInstance3D in r.get("skins"):
		sk.cast_shadow = on as GeometryInstance3D.ShadowCastingSetting


func _phase(what: String, dir: AiDirector, crowd: SettlementCrowd) -> Array:
	var vr := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	var rows: Array = [[], [], [], [], []]
	var parts := {}
	var prev := Time.get_ticks_usec()
	for i in FRAMES:
		await process_frame
		var now := Time.get_ticks_usec()
		rows[0].append((now - prev) / 1000.0)
		prev = now
		rows[1].append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		rows[2].append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		rows[3].append(RenderingServer.viewport_get_measured_render_time_gpu(vr))
		rows[4].append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		for k: String in dir.last_parts:
			(parts.get_or_add(k, []) as Array).append(int(dir.last_parts[k]))
	var med: Array = rows.map(func(r: Array) -> Variant:
		r.sort()
		return r[r.size() / 2])
	var pt := PackedStringArray()
	for k: String in parts:
		(parts[k] as Array).sort()
		pt.append("%s %.2f" % [k, int(parts[k][parts[k].size() / 2]) / 1000.0])
	print("SQUARE   %-34s frame %6.2f ms (99th %6.2f), process %6.2f, physics %6.2f, GPU %6.2f, draws %d | AiDirector ms: %s | people %s" % [what, med[0],
		rows[0][int(FRAMES * 0.99)], med[1], med[2], med[3], med[4], ", ".join(pt), str(crowd.counts)])
	return med


## The crowd's own steps, each called for everybody drawn, 40 times: microseconds a person and what a frame of all of them is.
func _steps(crowd: SettlementCrowd) -> void:
	var people: Array = crowd._drawn.filter(func(a: Variant) -> bool: return a.rig != null and a.drawn)
	var surfaces := 0
	for a: Variant in people:
		for sk: MeshInstance3D in a.rig.skins:
			surfaces += sk.mesh.get_surface_count() if sk.mesh != null else 0
	print("SQUARE   %d people drawn, %d surfaces in their bodies" % [people.size(), surfaces])
	var minute := crowd.clock.minute_f()
	var us := {}
	var poses := {}
	for r in 40:
		for what: String in ["follow", "look round", "ground", "evaluate", "posture", "resident pose", "set_pose", "_process whole", "_figure_step", "_face_step", "_hands_step", "skin, moved", "skin, still"]:
			var t := Time.get_ticks_usec()
			for a: Variant in people:
				match what:
					"follow": crowd._follow(a, 0.0, minute)
					"look round": crowd._look_round(a)
					"ground": crowd._ground(a)
					"evaluate": poses[a] = a.anim.evaluate(0.016)
					"posture": poses[a] = NpcAssembler.apply_posture(poses[a], a.look, false, 7.0)
					"resident pose": ResidentPoses.apply(poses[a], &"", a.t, a.rig.leg_drop_m)
					"set_pose": a.rig.set_pose(poses[a])
					"_process whole": a.rig._process(0.016)
					"_figure_step": a.rig._figure_step()
					"_face_step": a.rig._face_step()
					"_hands_step": a.rig._hands_step()
					"skin, moved":
						a.rig._skin_dirty = true
						a.rig.sync_skin()
					"skin, still": a.rig.sync_skin()
			us[what] = int(us.get(what, 0)) + Time.get_ticks_usec() - t
	for what: String in us:
		var each := float(us[what]) / 40.0 / maxi(people.size(), 1)
		print("SQUARE   step %-14s %7.1f us a person, %6.2f ms for all %d" % [what, each, each * people.size() / 1000.0, people.size()])
