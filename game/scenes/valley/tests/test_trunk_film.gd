extends "res://scenes/valley/tests/test_shot_as_drawn.gd"
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_trunk_film.gd
## Pictures (a window): walking right past three trunks at full draw, frame by frame as the mark leaps; now, and as it was.
var out := "user://"


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	create_timer(285.0).timeout.connect(func() -> void: quit(2))
	OS.set_environment("REALM_REGION", "1")
	root.size = Vector2i(1920, 1080)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("trunk_film")
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.set_live_weather("clear")
	a = lv.player_actor
	lv.action_equip_weapon_in_slot(1, "wpn.ranged.longbow", "steel")
	lv.action_select_weapon_slot(1)
	lv.player_ctrl.set_view(&"tp")
	await _open()
	await _lane(Vector3.RIGHT)
	var home := a.global_position
	var b := Basis(Vector3.UP, yaw)
	for k in 3:
		var trunk := StaticBody3D.new()
		var sh := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.3
		cyl.height = 9.0
		sh.shape = cyl
		trunk.add_child(sh)
		var seen := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.3
		m.bottom_radius = 0.3
		m.height = 9.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.33, 0.23, 0.16)
		m.material = mat
		seen.mesh = m
		trunk.add_child(seen)
		root.add_child(trunk)
		trunk.global_position = home + b * Vector3(1.9 + 1.1 * k, 0.0, -4.0 - 1.5 * k)
	for nm: String in ["now over the seam", "owes over the seam"]:
		RigActor.aim_leaps = nm == "was"
		RigActor.aim_owes = nm.begins_with("owes")
		await _pass(nm, home)
	RigActor.aim_owes = false
	RigActor.aim_leaps = false
	print("FILM TRUNK DONE")
	quit(1)      # numbers only: red, so that every runner prints them


func _pass(nm: String, home: Vector3) -> void:
	lv.world.teleport_player(a, home + Vector3.UP * 0.05)
	await _go(60)
	Input.action_press(&"move_right")
	a.command(&"attack_press", {"dir": &"auto"})
	var last := Vector3.ZERO
	var way_was := Vector3.ZERO
	var leaps := 0
	var from := -99
	var kept: Array[Image] = []
	var round_once := false
	for i in 260:
		if not round_once and a.anim.bow_draw_weight > 0.98:
			round_once = true
			a._aim_yaw += TAU      # (as after a turn across the south)
		_hold()
		await physics_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			kept.append(root.get_texture().get_image())
			if kept.size() > 3:
				kept.pop_front()
		var d := _drawn(_weapon())
		var way := (lv.call(&"_hero_shot_way") as Vector3).normalized()
		var by := rad_to_deg(way.angle_to(way_was)) if way_was != Vector3.ZERO else 0.0
		way_was = way
		if a.anim.bow_draw_weight > 0.98 and by > 3.0 and leaps < 2 and i - from > 14:
			from = i
			leaps += 1
			for k in kept.size():
				kept[k].get_region(Rect2i(560, 180, 800, 800)).save_png("%s/%s_%d_%02d.png" % [out, nm, leaps, k])
		elif i - from < 10 and not kept.is_empty():
			kept.back().get_region(Rect2i(560, 180, 800, 800)).save_png("%s/%s_%d_%02d.png" % [out, nm, leaps, 2 + i - from])
		if i - from < 10:
			if i - from <= 2:
				print("  [FAIL] numbers only: lens %.4f aim_yaw %.4f owed %.4f, %s leap %d +%d: the mark by %.1f, the arrow by %.1f, off %.1f" % [lv.player_ctrl.cam_yaw, a._aim_yaw, a._aim_owed.x, nm, leaps, i - from, by, rad_to_deg(last.angle_to(d)) if last != Vector3.ZERO and d != Vector3.ZERO else -1.0, rad_to_deg(d.angle_to(way)) if d != Vector3.ZERO else -1.0])
		last = d
	Input.action_release(&"move_right")
	a.command(&"attack_cancel")
	await _go(100)
