extends "res://scenes/valley/tests/test_db_barrow_e2e.gd"
## The whole fight with Hollowbone's king by keys, a frame every 0.3 s of it, and a line for each blow that cost him something.
var _n := 0
var _k := 0
var _t := 0.0
var _hooked := false


func _run() -> void:
	root.size = Vector2i(1280, 720)
	process_frame.connect(_look)
	await super._run()


func _look() -> void:
	if lv == null or not is_instance_valid(lv) or lv.world == null or lv.world.barrow == null:
		return
	var bl := lv.world.barrow.boss_live()
	if bl == null or not bl.engaged:
		return
	if not _hooked:
		_hooked = true
		_best().enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
			if float(ev.get("hp_lost", 0.0)) > 0.0:
				print("HURT %.1f s by %s: %.0f (%s), health %.0f, frame %d" % [_t, String(ev.attacker_id), float(ev.hp_lost), String(ev.result), lv.player_actor.hp, _n]))
	_t += 1.0 / 60.0
	_k += 1
	if "--lock" in OS.get_cmdline_user_args() and _k % 30 == 5 and lv.player_ctrl.lock != null and lv.player_ctrl.lock.target_id == "":
		lv.player_ctrl.press_lock_on()
	if _k % 18 == 0 and _n < 700:
		if DisplayServer.get_name() != "headless":
			var im := root.get_texture().get_image()
			im.resize(960, 540)
			im.save_jpg(OS.get_environment("KING_OUT").path_join("king_%03d.jpg" % _n), 0.82)
		var out := lv.world.barrow.boss_live().add_ids.filter(func(id: String) -> bool:
			var a := _best().find(id)
			return bool(a.alive) and not bool(a.get("db_held", false))).size()
		var k := bl.boss_rec()
		print("AT %03d %.1f s king %.0f hero %.0f people fighting %d of %d phase %d hold %.1f" % [_n, _t, (k.ai as MonsterAI).hp if not k.is_empty() else 0.0, lv.player_actor.hp, out, bl.add_ids.size(), bl.fight.phase, float(k.get("hold_t", 0.0))])
		var pc := lv.player_ctrl
		var lit := 0.0
		for l: Node in bl.get_parent().find_children("*", "OmniLight3D", true, false):
			if ((l as OmniLight3D).global_position - lv.player_actor.global_position).length() < 7.0:
				lit += (l as OmniLight3D).light_energy
		var cam := root.get_camera_3d()
		var kp := _best().cell_to_world(k.cell) if not k.is_empty() else Vector3.ZERO
		print("LENS %03d view %s profile %s pitch %.2f back %.2f up %.2f locked '%s' hero at y %.2f king head at y %.2f dark %s light near %.1f" % [_n, pc.view, pc.tp_profile, pc.cam_pitch, cam.global_position.distance_to(lv.player_actor.global_position),
			cam.global_position.y - lv.player_actor.global_position.y, pc.lock.target_id if pc.lock != null else "", cam.unproject_position(lv.player_actor.global_position).y / root.size.y, cam.unproject_position(kp + Vector3.UP * 1.9).y / root.size.y, bl.fight.dark, lit])
		_n += 1

