extends "res://tools/motion/ride_probe.gd"
## The rider from beside him at a quarter of the speed, as it was and as it is, over the same ground: the lens keeps to the way he goes
## and not to him, so that what goes up and down is he.
##   godot --path game --fixed-fps 240 --script res://tools/motion/ride_side_film.gd -- out=<dir> only=root [ways=trot,canter,gallop,up,road,eye,lens]
## lens: as the player sees him, five seconds each of trot and canter over the roughest ground there is, thirty pictures a second.
## <was|now>_<way>.csv: at every drawn frame the seconds, the height of his hips, of the ground and of the lens.
## cloak: his cloak at walk, trot and canter, 2.4 s each, thirty pictures a second; `was` is the cloak dead in the saddle.
## 1.2 s of each, every second frame: play them at 30 a second. <dir>/<was|now>_<way>_<nnn>.jpg

const TAKE_S := 1.2


func _asked(s: String) -> bool:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("ways="):
			return s in a.substr(5).split(",")
	return true


func _root() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	await _mount(hb)
	await _frames(800)
	# The steepest piece of made road (its steps), else a slope.
	var level := _run_of(0.0)
	var up := _run_of(0.22)
	var road := [ValleyLandscapeBuilder.BRIDGE_CENTER - Vector2(ValleyLandscapeBuilder.BRIDGE_HALF_LEN + 5.0, 0.0), PI * 0.5]
	if "cloak" in OS.get_cmdline_user_args():
		for dead: bool in [true, false]:
			VoxelRig.cloak_astride_dead = dead
			for gait: String in ["walk", "trot", "canter"]:
				await _take("%s_cloak_%s" % ["was" if dead else "now", gait], hb, level, gait, "cloak")
		return
	for old: bool in [true, false]:
		RigAnimator.ride_snaps = old
		HorseBody.all_under = not old
		CreatureMotion.kicks = old
		PlayerController.ride_lens_was = old
		for w: Array in [["trot", level, "trot"], ["canter", level, "canter"], ["gallop", level, "gallop"], ["up", up, "trot"], ["road", road, "trot"], ["eye", level, "trot"], ["back", level, "trot"], ["lens", _rough_run(), "trot"], ["lens2", _rough_run(), "canter"]]:
			if _asked(String(w[0]).trim_suffix("2")):
				await _take("%s_%s" % ["was" if old else "now", w[0]], hb, w[1], w[2], w[0])
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(10)


func _take(tag: String, hb: HorseBody, way: Array, gait: String, what: String) -> void:
	if way.is_empty():
		return
	var pc: PlayerController = lv.player_ctrl
	var a: Vector2 = way[0]
	var yaw := float(way[1])
	pc.set_view(&"fp" if what == "eye" else &"tp")
	hb.winded = gait == "canter"
	hb.stamina = 45.0 if gait == "canter" else 100.0
	hb.place(_ground(a.x, a.y), yaw)
	hb.speed = MountData.gait_speed(StringName(gait))
	var ahead: Array = [&"move_forward"]
	_keys([] if gait == "walk" else ahead if gait == "trot" else [&"move_forward", &"sprint"])
	hb.sprint_t = 5.0
	for _i in 240:
		if gait == "walk":                       # (the keys have no walk, a slack stick has: tapped, she keeps to it)
			_keys(ahead if hb.speed < MountData.gait_speed(&"walk") else [])
		pc.cam_yaw = yaw + PI
		await process_frame
	var side := _clear(hb.global_position + hb.forward() * 3.0 + Vector3(0, 1.3, 0), yaw + PI * 0.5, 4.6, 0.1)
	var at := TickSmooth.at(hb).origin
	var y := at.y
	var rows := PackedStringArray(["t,hips,ground,lens"])
	var lens := what.begins_with("lens")
	var every := 8 if lens or what == "cloak" else 2
	for i in int((4.9 if lens else 2.4 if what == "cloak" else TAKE_S) * 240.0):
		if gait == "walk":
			_keys(ahead if hb.speed < MountData.gait_speed(&"walk") else [])
		pc.cam_yaw = yaw + PI
		await process_frame
		at = TickSmooth.at(hb).origin
		var act: RigActor = lv.player_actor
		rows.append("%.4f,%.4f,%.4f,%.4f" % [i / 240.0, Probe.skin_at(act.rig, Probe.drawn_at(act) * act.rig.transform, &"hips").y, lv.world.ground_y_at(at.x, at.z), pc.cam.global_position.y])
		if what in ["eye", "back"] or lens:
			pc.cam.make_current()
		else:
			# (his way: the ground a metre and a half to both sides of him, meant and eased)
			var g := 0.0
			for k in 7:
				var q := at + hb.forward() * (float(k) - 3.0) * 0.8
				g += lv.world.ground_y_at(q.x, q.z) / 7.0
			y = lerpf(y, g, 0.02) if absf(g - y) < 1.5 and i > 0 else g
			_look(Vector3(at.x, y + 1.55, at.z), side, 4.6, 0.1, 40.0)
		if i % every == 0:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
			img.save_jpg(_out.path_join("%s_%03d.jpg" % [tag, i / every]), 0.8)
	var file := FileAccess.open(_out.path_join(tag + ".csv"), FileAccess.WRITE)
	file.store_string("\n".join(rows))
	file.close()
	print("  %s: %.1f m/s %s at %s" % [tag, hb.speed, hb.gait, str(hb.global_position.snappedf(0.1))])
