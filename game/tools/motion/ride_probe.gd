extends "res://tools/motion/ride_film.gd"
## What the eye sees of a rider, frame by frame: the heights of his hips, feet and head, of the saddle under him, of her
## withers' ground and of the lens, on every DRAWN frame (between two ticks, as TickSmooth and the skins blend them).
##   godot --headless --path game --fixed-fps 144 --script res://tools/motion/ride_probe.gd -- out=<dir> only=root at=level,up,down,bridge,rough
## One CSV a ride: <dir>/<ground>_<gait>.csv, metres. tools/motion/ride_read.py makes the table of it.

const Probe := preload("res://tools/motion/motion_probe.gd")
const GAITS := {"walk": [&"move_forward", &"crouch"], "trot": [&"move_forward"], "canter": [&"move_forward", &"sprint"], "gallop": [&"move_forward", &"sprint"]}
const LONG_S := 3.0

var _rows := PackedStringArray()


func _initialize() -> void:
	TickSmooth.on = true
	super()


func _run() -> void:
	# (creature_frames' own list of parts does not know this one)
	_only = PackedStringArray(["root"])
	await super()


func _has_at(s: String) -> bool:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("at="):
			return s in a.substr(3).split(",")
	return true


func _root() -> void:              # (the part "root" of the list: it is where this tool hangs)
	await _rides()


## Out where he rides most: the open country beside the basin, as rough as she still goes over.
func _rough_run() -> Array:
	var best := []
	var most := 0.0
	var hb := ValleyMounts.of(lv).body(lv.local_slot)
	for xi in range(-18, 19, 2):
		for zi in range(-18, 19, 2):
			var a := Vector2(xi * 12.0, zi * 12.0)
			for h in 8:
				var d := Vector2.from_angle(TAU * h / 8.0)
				if maxf(absf((a + d * RUN_M).x), absf((a + d * RUN_M).y)) > 225.0:
					continue
				var bend := 0.0
				var ok := true
				for k in range(1, 40):
					var q := a + d * RUN_M * k / 40.0
					var y0 := lv.world.ground_y_at(q.x - d.x, q.y - d.y)
					var y1 := lv.world.ground_y_at(q.x, q.y)
					var y2 := lv.world.ground_y_at(q.x + d.x, q.y + d.y)
					bend += absf(y0 + y2 - 2.0 * y1)
					if k % 2 == 0 and hb._blocked_along(Vector3(d.x, 0.0, d.y), 1.0, Vector3(q.x, y1, q.y)) != &"" or is_finite(lv.world.query_water_y(Vector3(q.x, y1, q.y))):
						ok = false
						break
				if ok and bend > most:
					most = bend
					best = [a, atan2(d.x, d.y), most / 39.0]
	return best


func _rides() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	await _mount(hb)
	await _frames(200)
	var bc := ValleyLandscapeBuilder.BRIDGE_CENTER
	for g: String in ["level", "up", "down", "bridge", "rough"]:
		if not _has_at(g):
			continue
		var way := []
		match g:
			"level": way = _run_of(0.0)
			"up": way = _run_of(0.27)
			"down": way = _run_of(-0.27)
			"bridge": way = [bc - Vector2(ValleyLandscapeBuilder.BRIDGE_HALF_LEN + 12.0, 0.0), PI * 0.5, 0.0]
			"rough": way = _rough_run()
		print("RIDE %s: %s" % [g, str(way)])
		if way.is_empty():
			continue
		for gait: String in GAITS:
			await _measure(hb, g, gait, way)
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(10)


func _measure(hb: HorseBody, ground: String, gait: String, way: Array) -> void:
	var a: Vector2 = way[0]
	hb.stamina = 45.0 if gait == "canter" else 100.0
	hb.winded = gait == "canter"
	hb.place(_ground(a.x, a.y), float(way[1]))
	hb.speed = MountData.gait_speed(StringName(gait)) * 0.9
	_keys(GAITS[gait])
	hb.sprint_t = 5.0
	var pc: PlayerController = lv.player_ctrl
	var act := lv.player_actor
	act.rig.sync_skin(0.0)
	_rows.clear()
	_rows.append("t,x,z,ground,horse,pitch,seat,body,hips,foot_r,foot_l,head,lens,phase,speed,gait")
	var t := 0.0
	while t < 1.0 + LONG_S:
		pc.cam_yaw = float(way[1]) + PI
		await process_frame
		var dt := root.get_process_delta_time()
		t += dt
		_sample(hb, act, pc, t - 1.0)
	var f := FileAccess.open(_out.path_join("%s_%s.csv" % [ground, gait]), FileAccess.WRITE)
	f.store_string("\n".join(_rows))
	f.close()
	print("  %s %s: %d frames, %.1f m/s %s, refused %s, at %s" % [ground, gait, _rows.size() - 1, hb.speed, hb.gait, str(hb.refusals), str(hb.global_position.snapped(Vector3.ONE * 0.1))])
	hb.refusals.clear()


## (process_frame comes before the frame's _process: what is read here is what the frame before drew, its place still at hand.)
func _sample(hb: HorseBody, act: RigActor, pc: PlayerController, t: float) -> void:
	var hx: Transform3D = Probe.drawn_at(hb)
	var bx: Transform3D = Probe.drawn_at(act)
	var by_hand := VoxelRig.by_hand
	VoxelRig.by_hand = true
	act.rig.sync_skin(root.get_process_delta_time())
	VoxelRig.by_hand = by_hand
	var rx := bx * act.rig.transform
	var hips := Probe.skin_at(act.rig, rx, &"hips")
	var fr := Probe.skin_at(act.rig, rx, &"foot_r")
	var fl := Probe.skin_at(act.rig, rx, &"foot_l")
	var head := Probe.skin_at(act.rig, rx, &"head")
	# her saddle as her skin draws it
	var i := hb.rig._bone(((hb.rig._points()["seat"]) as Dictionary)["bone"])
	var f := TickSmooth.fraction(hb.rig, hb.rig._posed)
	var bone: Transform3D = hb.rig.motion.xf[i] if f >= 1.0 or hb.rig._was_xf.size() != hb.rig.motion.xf.size() else (hb.rig._was_xf[i] as Transform3D).interpolate_with(hb.rig.motion.xf[i], f)
	var seat: Vector3 = hx * hb.rig.transform * bone * (hb.rig.motion.xf[i].affine_inverse() * hb.rig.point("seat"))
	_rows.append("%.5f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.3f,%s" % [t, hx.origin.x, hx.origin.z, lv.world.ground_y_at(hx.origin.x, hx.origin.z),
		hx.origin.y, hb._pitch, seat.y, bx.origin.y, hips.y, fr.y, fl.y, head.y, pc.cam.global_position.y, fposmod(hb.stride_phase(), 1.0), hb.speed, hb.gait])
