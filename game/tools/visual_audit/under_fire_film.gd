extends SceneTree
## Foes of the crag's camp under the hero's own arrows, as he sees them: the one with a shield comes straight on behind it, the
## one without comes slantwise, the archer changes his place. One picture every 0.4 s, and a drawing of the ground walked.
## godot --path game --script res://tools/visual_audit/under_fire_film.gd -- out=C:/dir      (needs a window)

const WHO := {"shield": ["bandit_skirmisher", 25.0], "bare": ["bandit_cleaver", 25.0], "archer": ["bandit_marksman", 17.0]}

var lv: LivingValley
var a: RigActor
var out := OS.get_user_data_dir()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(280.0).timeout.connect(func() -> void:
		print("UNDER FIRE FILM watchdog")
		quit(2))
	_run.call_deferred()


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.9)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("under_fire_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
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
	a = lv.player_actor
	lv.player_ctrl.input_enabled = false
	lv.action_equip_weapon_in_slot(1, "wpn.ranged.longbow", "steel")
	lv.action_select_weapon_slot(1)
	lv.player_ctrl.set_view(&"fp")
	for nm: String in WHO:
		await _one(nm, String(WHO[nm][0]), float(WHO[nm][1]))
	print("UNDER FIRE FILM done")
	quit()


func _one(nm: String, id: String, far: float) -> void:
	var enc := lv.combat_encounters
	var f: Dictionary = (enc.get(&"_targets_by_id") as Dictionary)[id]
	for o: Dictionary in enc.get(&"_fighters") as Array:
		if String(o["kind"]) == "bandit" and not is_same(o, f):
			o["alive"] = false
			(o["actor"] as Node3D).visible = false
	f["alive"] = true
	(f["actor"] as Node3D).visible = true
	f["rallied"] = true
	var pos: Vector3 = f["pos"]
	var best := Vector3.INF
	var least := INF
	for i in 24:                                        # where he sees him best over the levellest ground
		var p := pos + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * far
		p.y = lv.world.ground_y_at(p.x, p.z)
		var bad := absf(p.y - pos.y)
		for k in range(1, 12):
			var q := p.lerp(pos, k / 12.0)
			bad += maxf(0.0, lv.world.ground_y_at(q.x, q.z) - q.y) * 2.0
		var hit := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, pos + Vector3.UP * 1.3, 1, [a.get_rid()]))
		if hit.is_empty() and bad < least:
			least = bad
			best = p
	if not best.is_finite():
		print("UNDER FIRE FILM %s: nowhere to stand" % nm)
		return
	lv.world.teleport_player(a, best + Vector3.UP * 0.05)
	for i in 90:
		_look(f)
		await physics_frame
	var way: PackedVector2Array = []
	var t := 0
	var pics := 0
	while t < 480 and pics < 16:
		if t % 80 == 5:
			a.command(&"attack_press", {"dir": &"auto"})
		elif t % 80 == 55:
			a.command(&"attack_release", {})
		a.vitals.reset()
		f["hp"] = f["max_hp"]
		f["poise"] = f["max_poise"]
		f["aggro"] = true
		_look(f)
		await physics_frame
		var p2: Vector3 = f["pos"]
		way.append(Vector2(p2.x, p2.z))
		if t >= 60 and t % 24 == 0:
			await _shot("%s_%02d" % [nm, pics])
			pics += 1
		if t > 60 and p2.distance_to(a.global_position) < 3.0:
			break
		t += 1
	_draw(nm, way)
	print("UNDER FIRE FILM %s: %s, %d pictures, %.1f m from him at the end, raised %s" % [nm, String(f["state"]), pics, (f["pos"] as Vector3).distance_to(a.global_position), str(f.get("blocking"))])


## The ground from above, 20 px to the metre: the hero (white) below, the way walked (red, a dot every half second).
func _draw(nm: String, way: PackedVector2Array) -> void:
	var im := Image.create(400, 640, false, Image.FORMAT_RGB8)
	im.fill(Color(0.12, 0.14, 0.12))
	var me := Vector2(a.global_position.x, a.global_position.z)
	var up := (way[0] - me).normalized()
	var side := Vector2(-up.y, up.x)
	for i in way.size():
		var d := way[i] - me
		var at := Vector2i(200 + int(d.dot(side) * 20.0), 620 - int(d.dot(up) * 20.0))
		var r := 5 if i % 30 == 0 else 1
		im.fill_rect(Rect2i(at - Vector2i(r, r), Vector2i(r, r) * 2), Color(0.9, 0.3, 0.2))
	im.fill_rect(Rect2i(194, 614, 12, 12), Color.WHITE)
	im.save_jpg("%s/%s_way.jpg" % [out, nm], 0.95)


func _look(f: Dictionary) -> void:
	var to := (f["pos"] as Vector3) + Vector3.UP * 1.2 - (a.global_position + Vector3.UP * 1.6)
	lv.player_ctrl.cam_yaw = wrapf(atan2(to.x, to.z) + PI, -PI, PI)
	lv.player_ctrl.cam_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()) + 0.02, -0.9, 0.5)
	a.face_yaw = atan2(to.x, to.z)
