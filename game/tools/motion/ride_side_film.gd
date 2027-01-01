extends "res://tools/motion/ride_film.gd"
## The rider from beside him at a quarter of the speed, as it was and as it is, over the same ground: the lens keeps to the way he goes
## and not to him, so that what goes up and down is he.
##   godot --path game --fixed-fps 240 --script res://tools/motion/ride_side_film.gd -- out=<dir> only=root [ways=trot,canter,gallop,up,road,eye]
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
	for old: bool in [true, false]:
		RigAnimator.ride_snaps = old
		HorseBody.all_under = not old
		CreatureMotion.kicks = old
		for w: Array in [["trot", level, "trot"], ["canter", level, "canter"], ["gallop", level, "gallop"], ["up", up, "trot"], ["road", road, "trot"], ["eye", level, "trot"], ["back", level, "trot"]]:
			if _asked(w[0]):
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
	_keys([&"move_forward"] if gait == "trot" else [&"move_forward", &"sprint"])
	hb.sprint_t = 5.0
	for _i in 240:
		pc.cam_yaw = yaw + PI
		await process_frame
	var side := _clear(hb.global_position + hb.forward() * 3.0 + Vector3(0, 1.3, 0), yaw + PI * 0.5, 4.6, 0.1)
	var at := TickSmooth.at(hb).origin
	var y := at.y
	for i in int(TAKE_S * 240.0):
		pc.cam_yaw = yaw + PI
		await process_frame
		at = TickSmooth.at(hb).origin
		if what in ["eye", "back"]:
			pc.cam.make_current()
		else:
			# (his way: the ground a metre and a half to both sides of him, meant and eased)
			var g := 0.0
			for k in 7:
				var q := at + hb.forward() * (float(k) - 3.0) * 0.8
				g += lv.world.ground_y_at(q.x, q.z) / 7.0
			y = lerpf(y, g, 0.02) if absf(g - y) < 1.5 and i > 0 else g
			_look(Vector3(at.x, y + 1.55, at.z), side, 4.6, 0.1, 40.0)
		if i % 2 == 0:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
			img.save_jpg(_out.path_join("%s_%03d.jpg" % [tag, i / 2]), 0.8)
	print("  %s: %.1f m/s %s at %s" % [tag, hb.speed, hb.gait, str(hb.global_position.snappedf(0.1))])
