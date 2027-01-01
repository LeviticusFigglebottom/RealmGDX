extends SceneTree
## The stage of test_ride_smooth and test_ride_smooth_144: a horse, her rider and the lens over made-up ground; one line "ROW {...}" a ride.
## It is a file of its own so that the suite that starts it loads no game: both together took 6.5 GB and a runner killed them.
##   godot --headless --path game --fixed-fps 144 --script res://mounts/tests/ride_smooth_stage.gd -- [out=<dir>] [plant=post|ground|back|all] [short]

const Probe := preload("res://tools/motion/motion_probe.gd")
const GAITS := {"walk": [&"move_forward", &"crouch"], "trot": [&"move_forward"], "canter": [&"move_forward", &"sprint"], "gallop": [&"move_forward", &"sprint"]}
const GROUNDS: Array[String] = ["flat", "slope", "steps", "bridge", "rough"]
const FOR_S := 2.6
const PER_S := 1.0 / 30.0            # what an eye takes for one jerk


## Made-up ground, of the valley's own kinds: bent (smooth) or in its quarter-metre steps.
class Made extends HorseTerrain:
	var kind := "flat"

	func ground_y(x: float, z: float) -> float:
		match kind:
			"slope": return z * 0.27
			"steps": return floorf(z * 0.16 / 0.25) * 0.25
			"bridge": return maxf(0.0, roundf((1.3 - pow((fposmod(z, 26.0) - 13.0) / 9.0, 2.0) * 1.3) / 0.25) * 0.25)
			"rough": return 0.25 * roundf(1.2 * sin(z * 0.6) * sin(z * 0.23 + 1.0) + 0.55 * sin(z * 1.7) + 0.2 * sin(x))
		return 0.0

	func water_y(_p: Vector3) -> float:
		return -INF

	func on_road(_x: float, _z: float) -> bool:
		return false

	func inside(_x: float, _z: float) -> bool:
		return true


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var plant := ""
	var short := false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("plant="):
			plant = a.substr(6)
		elif a == "short":
			short = true
	await _child(out, plant, short)
	quit(0)


func _child(out: String, plant: String, short: bool) -> void:
	TickSmooth.on = true
	RigAnimator.ride_snaps = plant in ["post", "all"]
	HorseBody.all_under = not plant in ["ground", "all"]
	CreatureMotion.kicks = plant in ["back", "all"]
	VoxelRig.by_hand = true
	var stage := Node3D.new()
	root.add_child(stage)
	var g := Made.new()
	var hb := HorseBody.new()
	stage.add_child(hb)
	hb.setup("bramble", g, true)
	hb.mode = &"idle"
	hb.place(Vector3.ZERO, 0.0)
	var mat := StandardMaterial3D.new()
	var a: RigActor = RigWorld.spawn_actor(stage, Vector3(-1.2, 0.0, 0.0), 0.0, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	a.slot = 0
	var pc := PlayerController.new()
	a.add_child(pc)
	pc.attach(a)
	pc.set_view(&"tp")
	pc.cam_yaw = PI
	a.collision_layer = 0
	a.collision_mask = 0
	a.carrier = hb
	hb.rider = a
	hb.mode = &"ridden"
	for _i in 60:
		await process_frame
	for ground: String in (["flat", "steps"] if short else GROUNDS):
		for gait: String in GAITS:
			g.kind = ground
			await _ride(hb, a, pc, ground, gait, out)
	if short:
		return
	pc.set_view(&"fp")
	g.kind = "flat"
	await _ride(hb, a, pc, "eye", "trot", out)


func _keys(down: Array) -> void:
	for k: StringName in [&"move_forward", &"sprint", &"crouch"]:
		if k in down:
			Input.action_press(k)
		else:
			Input.action_release(k)


func _ride(hb: HorseBody, a: RigActor, pc: PlayerController, ground: String, gait: String, out: String) -> void:
	hb.winded = gait == "canter"
	hb.stamina = 45.0 if gait == "canter" else 100.0
	hb.place(Vector3(0.0, 0.0, 3.0), 0.0)
	hb.speed = MountData.gait_speed(StringName(gait))
	hb._place_rider()
	TickSmooth.reset(a)
	TickSmooth.reset(hb)
	hb.sprint_t = 5.0
	_keys(GAITS[gait])
	var t := -1.4
	var rows := PackedStringArray(["t,x,z,ground,horse,pitch,seat,body,hips,foot_r,foot_l,head,lens,phase,speed,gait"])
	var v := {}
	for k: String in ["t", "horse", "seat", "hips", "lens"]:
		v[k] = PackedFloat64Array()
	while t < FOR_S:
		pc.cam_yaw = PI
		await process_frame
		var dt := root.get_process_delta_time()
		t += dt
		a.rig.sync_skin(dt)
		if t < -0.6:
			continue
		var hx: Transform3D = Probe.drawn_at(hb)
		var bx: Transform3D = Probe.drawn_at(a)
		var rx := bx * a.rig.transform
		var hips := Probe.skin_at(a.rig, rx, &"hips")
		var i := hb.rig._bone(((hb.rig._points()["seat"]) as Dictionary)["bone"])
		var f := TickSmooth.fraction(hb.rig, hb.rig._posed)
		var bone: Transform3D = hb.rig.motion.xf[i] if f >= 1.0 or hb.rig._was_xf.size() != hb.rig.motion.xf.size() else (hb.rig._was_xf[i] as Transform3D).interpolate_with(hb.rig.motion.xf[i], f)
		var seat: Vector3 = hx * hb.rig.transform * bone * (hb.rig.motion.xf[i].affine_inverse() * hb.rig.point("seat"))
		var lens := pc.cam.global_position.y
		v.t.append(t)
		v.horse.append(hx.origin.y)
		v.seat.append(seat.y)
		v.hips.append(hips.y)
		v.lens.append(lens)
		rows.append("%.5f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.3f,%s" % [t, hx.origin.x, hx.origin.z, hb.terrain.ground_y(hx.origin.x, hx.origin.z),
			hx.origin.y, hb._pitch, seat.y, bx.origin.y, hips.y, Probe.skin_at(a.rig, rx, &"foot_r").y, Probe.skin_at(a.rig, rx, &"foot_l").y, Probe.skin_at(a.rig, rx, &"head").y, lens,
			fposmod(hb.stride_phase(), 1.0), hb.speed, hb.gait])
	_keys([])
	if out != "":
		var file := FileAccess.open(out.path_join("%s_%s_%d.csv" % [ground, gait, roundi(1.0 / root.get_process_delta_time())]), FileAccess.WRITE)
		file.store_string("\n".join(rows))
		file.close()
	var dt2 := root.get_process_delta_time()
	var hips_r := _about(v.hips, dt2)
	var lens_r := _about(v.lens, dt2)
	var gaps: Array = []
	for i in range(int(0.5 / dt2), v.hips.size() - int(0.5 / dt2)):
		gaps.append(v.hips[i] - v.seat[i])
	var rise := 0.0
	for i in range(1, gaps.size()):
		rise = maxf(rise, absf(float(gaps[i]) - float(gaps[i - 1])) / dt2)
	var ha := _sharp(hips_r, dt2)
	var la := _sharp(lens_r, dt2)
	print("ROW " + JSON.stringify({ground = ground, gait = gait, speed = hb.speed, hips = _span(hips_r), lens = _span(lens_r), hip_a = ha.x, hip_rms = ha.y, lens_a = la.x, lens_rms = la.y,
		gap_lo = gaps.min(), gap_hi = gaps.max(), rise_v = rise, eye = _span(lens_r)}))


## The heights about their own way: less their mean over a second.
static func _about(v: PackedFloat64Array, dt: float) -> PackedFloat64Array:
	var n := int(0.5 / dt)
	var sum := PackedFloat64Array([0.0])
	for x in v:
		sum.append(sum[-1] + x)
	var out := PackedFloat64Array()
	for i in range(n, v.size() - n):
		out.append(v[i] - (sum[i + n + 1] - sum[i - n]) / float(2 * n + 1))
	return out


## cm, the middle nine tenths.
static func _span(v: PackedFloat64Array) -> float:
	var s := v.duplicate()
	s.sort()
	return (s[int(s.size() * 0.95)] - s[int(s.size() * 0.05)]) * 100.0


static func _sharp(v: PackedFloat64Array, dt: float) -> Vector2:
	var w := maxi(1, roundi(PER_S / dt))
	var most := 0.0
	var sum := 0.0
	for i in range(w, v.size() - w):
		var acc := (v[i + w] - 2.0 * v[i] + v[i - w]) / pow(w * dt, 2.0)
		most = maxf(most, absf(acc))
		sum += acc * acc
	return Vector2(most, sqrt(sum / maxf(1.0, v.size() - 2 * w)))
