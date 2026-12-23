extends SceneTree
## A film from the hero's eyes: a foe that heard him from behind a wall comes round it (DungeonPaths). The barrow, the live
## valley; he stands where the way round is long but its end is in his view, and turns his head to the corner it comes by.
## One picture every 1/15 s of play, so the film runs at true speed however slow the pictures are to write.
## godot --path game --script res://tools/visual_audit/foes_come_film.gd -- out=C:/dir [foes=2] [secs=9]      (needs a window)

var _args := {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		_args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_run.call_deferred()


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var out := String(_args.get("out", OS.get_user_data_dir()))
	DirAccess.make_dir_recursive_absolute(out)
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	var tmp := OS.get_user_data_dir().path_join("foes_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(30)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.action_toggle_dungeon()
	await _phys(40)
	var a := lv.player_actor
	var b := lv.world.bestiary_at(a.global_position)
	var pc := lv.player_ctrl
	pc.toggle_view()
	var foes: Array = b.occupants.filter(func(r: Dictionary) -> bool: return bool(r.alive) and not bool(r.get("lurk", false)))
	for r: Dictionary in foes:
		r.alive = false
	var picks: Array = []
	for r: Dictionary in foes:
		var home := Vector3(r.home)
		var best := 0.0
		var pick: Array = []
		for k in 240:
			var ang := TAU * k * 0.618
			var c := home + Vector3(cos(ang), 0.0, sin(ang)) * (34.0 + (k % 10) * 8.0)
			c.y = float(b.paths.stand(c))
			if c.y < 0.0 or not b.paths.room_at(c) or not b.wall_between(home, c):
				continue
			var way := b.paths.way(home, c)
			var m := DungeonPaths.length_of(way) / 16.0
			if way.size() < 8 or way[-1].distance_to(c) > 14.0 or m > 13.0:
				continue
			# the corner: the first place on its way that he sees
			var corner := way[-1]
			for p: Vector3 in way:
				if not b.wall_between(p, c):
					corner = p
					break
			var seen := corner.distance_to(c) / 16.0
			if seen < 2.5 or seen > 7.0:
				continue
			if m + seen > best:
				best = m + seen
				pick = [r, c, corner, m]
		if not pick.is_empty():
			picks.append(pick)
	picks.sort_custom(func(x: Array, y: Array) -> bool: return float(x[3]) > float(y[3]))
	var secs := float(_args.get("secs", "9"))
	for n in mini(int(_args.get("foes", "2")), picks.size()):
		var r: Dictionary = picks[n][0]
		var corner_w := b.cell_to_world(picks[n][2] as Vector3) + Vector3(0.0, 1.0, 0.0)
		lv.world.teleport_player(a, b.cell_to_world(picks[n][1] as Vector3) + Vector3(0.0, 0.05, 0.0))
		r.cell = Vector3(r.home)
		r.alive = false
		await _phys(20)
		for i in 60:                            # (his eyes settle on the corner before anything moves)
			_look(pc, a, corner_w)
			await physics_frame
		r.alive = true
		r.awake = false
		var t0 := b.sim_time
		var shot := 0
		print("film %d: %s (%s), a way of %.1f m, %.1f m behind the wall" % [n, r.id, r.species, picks[n][3], Vector3(r.home).distance_to(picks[n][1]) / 16.0])
		var struck := -1.0
		while b.sim_time - t0 < secs and shot < int(secs * 15.0) + 4:
			a.vitals.hp = a.vitals.max_hp
			a.hp = a.vitals.max_hp
			var foe_w := b.cell_to_world(Vector3(r.cell)) + Vector3(0.0, 1.0, 0.0)
			_look(pc, a, foe_w if not b.wall_between(Vector3(r.cell), picks[n][1]) else corner_w)
			if struck < 0.0 and int(r.swing_n) > 0:
				struck = b.sim_time - t0
			await physics_frame
			if b.sim_time - t0 >= shot / 15.0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/film%d_%03d.jpg" % [out, n, shot], 0.9)
				shot += 1
		print("film %d: %d pictures, its first blow began after %.1f s" % [n, shot, struck])
		r.alive = false
	print("film done")
	OS.kill(OS.get_process_id())


func _look(pc: PlayerController, a: RigActor, at: Vector3) -> void:
	var d := at - pc.cam.global_position
	var yaw := wrapf(atan2(d.x, d.z) + PI, -PI, PI)
	pc.cam_yaw = lerp_angle(pc.cam_yaw, yaw, 0.18)
	pc.cam_pitch = lerpf(pc.cam_pitch, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5), 0.18)
	a.face_yaw = wrapf(pc.cam_yaw - PI, -PI, PI)
