extends "res://tools/visual_audit/ui_review.gd"
## The compass and the map as a player meets them: a journey begun the guided way through the real launcher, then the
## HUD at a few places of the guided day and the map page, near and whole. Windowed on the GPU.
##   godot --path game --script res://tools/visual_audit/compass_map_frames.gd -- out=<dir> only=start begin=guided
##         [res=1920x1080,1280x720] [text=1.5] [shots=hud,steps,map]
## Everything else is ui_review.gd's.

const STANDS := [["road", Vector2(0, 40), Vector2(0, -20)], ["square", Vector2(-4, -14), Vector2(-23, -24)], ["away", Vector2(-10, -8), Vector2(30, 60)]]

var _shots := PackedStringArray(["hud", "steps", "map"])


func _world() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			_shots = a.trim_prefix("shots=").split(",", false)
	var m := _launcher.menu_node
	m.select_experience("" if _begin == "none" else _begin)
	m.prepare_spawn_picker()
	var cfg := m.launch_new_world()
	_note("begin=%s launch ok=%s" % [_begin, str(cfg.get("ok", false))])
	while _launcher.active_world == null or _launcher.get(&"_veiled_busy"):
		await process_frame
	var v := _launcher.active_world as LivingValley
	await _seconds(9.0)
	if ValleyOrientation.is_asking(v):
		var rp := v.find_child("RoadChoicePanel", true, false) as RoadChoicePanel
		rp.chosen.emit("told" if rp.is_told() else "begin")
	await _seconds(2.0)
	_note("he stands at %s; step %s" % [str(v.player_actor.global_position), ValleyOrientation.of(v).current_step_id()])
	if "hud" in _shots:
		await _shoot("c0_first_minute", 4)
		for s: Array in STANDS:
			await _go(v, s[1], s[2])
			await _shoot("c1_%s" % s[0], 4)
	if "steps" in _shots:
		await _steps(v)
	if "map" in _shots:
		await _map(v)


## Each step of the guided day from one place on the square, facing its goal, then with it at the side and behind.
func _steps(v: LivingValley) -> void:
	var l := ValleyOrientation.of(v).line()
	for sid: String in OrientationLine.step_ids():
		l._slots[0]["step"] = OrientationLine.step_index(sid) - 1
		l._start_step(0, OrientationLine.step_index(sid))
		var p := l.place_pos(String(OrientationLine.step_def(sid).get("place", "")))
		await _go(v, Vector2(-4, -14), Vector2(p.x, p.z), 1.5)
		await _shoot("c2_%s" % sid, 4)
	l._slots[0]["step"] = 0                       # the sign over the inn's door, from the green
	l._start_step(0, 0)
	await _go(v, Vector2(-20, -6), Vector2(-23, -20), 1.5)
	await _shoot("c3_sign_at_the_door", 4)
	l._slots[0]["step"] = OrientationLine.step_index("yard")
	l._start_step(0, OrientationLine.step_index("yard"))
	var al: Vector3 = v.combat_encounters.get_target_status(ValleyOrientation.DUELIST_ID)["pos"]
	await _go(v, Vector2(al.x + 5.0, al.z - 5.0), Vector2(al.x + 1.6, al.z + 1.6), 2.5)      # from inside the yard, a little to his side
	await _shoot("c3_sign_over_aldric", 4)


func _map(v: LivingValley) -> void:
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	var t := Time.get_ticks_usec()
	host.open_screen(&"map")
	_note("open_screen took %.1f ms" % (float(Time.get_ticks_usec() - t) / 1000.0))
	await _seconds(1.5)
	await _shoot("m1_map_as_it_opens")
	host.map_screen.set_zoom_mode(MapScreen.ZOOM_LOCAL)
	await _seconds(0.5)
	await _shoot("m2_map_near")
	host.close()
