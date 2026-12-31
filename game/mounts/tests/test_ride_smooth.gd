extends SceneTree
## A rider goes along smoothly, on every frame that is DRAWN (the owner, 31 December: "the character constantly snaps up and down
## as it rides"). At 60 and at 144 frames a second, at each gait, over the flat, a slope, a road's steps, a humped bridge and rough
## ground: the heights of his hips and of the lens behind him, between two ticks as TickSmooth and the skins blend them.
##   RIDE   his hips: their sharpest start and stop, and how much of it there is all along
##   LENS   the lens behind him: the same
##   POST   at the trot he rises and sits in one wave: no faster than a man rises
##   SEAT   his hips are never in the saddle nor thrown out of it
##   EYE    in first person his eye goes up and down less than his hips
##   PLANT  as it was (plant=post his rise, plant=ground the ground's steps, plant=back her back, plant=all): must be red;
##          the suite does it itself at the end, over the flat and the steps
##   godot --headless --path game --script res://mounts/tests/test_ride_smooth.gd [-- fps=60,144 out=<dir> plant=all]
## Each rate is a run of its own (`--fixed-fps`, as test_walk_smooth). `out`: a CSV a ride, for tools/motion/ride_read.py.

const Probe := preload("res://tools/motion/motion_probe.gd")
const SELF := "res://mounts/tests/test_ride_smooth.gd"
const GAITS := {"walk": [&"move_forward", &"crouch"], "trot": [&"move_forward"], "canter": [&"move_forward", &"sprint"], "gallop": [&"move_forward", &"sprint"]}
const GROUNDS: Array[String] = ["flat", "slope", "steps", "bridge", "rough"]
const FOR_S := 2.6
const PER_S := 1.0 / 30.0            # what an eye takes for one jerk
## [sharpest, all along] m/s2 of his hips and of the lens. Thrown up at 9.8 one leaves the saddle.
const HIPS := Vector2(30.0, 11.0)
const LENS := Vector2(9.0, 3.0)      # (his eye rides on it)

var _passed := 0
var _failed := 0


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


func _ok(gate: String, cond: bool, what: String) -> void:
	_passed += 1 if cond else 0
	_failed += 0 if cond else 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", gate, what])


func _run() -> void:
	var fps := "60,144"
	var child := false
	var short := false
	var out := ""
	var plant := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("fps="):
			fps = a.substr(4)
		elif a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("plant="):
			plant = a.substr(6)
		elif a == "child":
			child = true
		elif a == "short":
			short = true
	if child:
		await _child(out, plant, short)
		quit(0)
		return
	print("== test_ride_smooth ==")
	for r: String in fps.split(","):
		var said: Array = []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", r, "--script", SELF, "--", "child", "out=" + out, "plant=" + plant], said, true)
		var rows := 0
		for l: String in String(said[0]).split("\n"):
			if l.begins_with("ROW "):
				rows += 1
				_judge(r, JSON.parse_string(l.substr(4)) as Dictionary)
			elif l.contains("SCRIPT ERROR") or l.contains("Parse Error") or l.begins_with("   at: ") and l.contains("res://"):
				_ok("RUN", false, l.strip_edges())
		_ok("RUN", rows == GROUNDS.size() * GAITS.size() + 1, "%s frames a second: %d rides came back" % [r, rows])
	if plant == "":
		for how: String in ["post", "back", "ground"]:
			var said: Array = []
			OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "144", "--script", SELF, "--", "child", "short", "plant=" + how], said, true)
			var red := {}
			for l: String in String(said[0]).split("\n"):
				if l.begins_with("ROW "):
					var row: Dictionary = JSON.parse_string(l.substr(4))
					if row.hip_a >= HIPS.x or row.hip_rms >= HIPS.y:
						red["%s %s" % [row.ground, row.gait]] = "%.0f" % row.hip_a
			# (at the gallop he neither rises nor does her back jolt: there it was the ground's steps)
			for must: String in {"post": ["flat trot"], "back": ["flat trot"], "ground": ["steps walk", "steps gallop"]}[how]:
				_ok("PLANT", red.has(must), "as it was (%s), %s: his hips are over the limit at %s" % [how, must, red])
	print("== test_ride_smooth: %d passed, %d failed ==" % [_passed, _failed])
	quit(mini(_failed, 100))


func _judge(rate: String, r: Dictionary) -> void:
	var who := "%s a second, %s, %s" % [rate, r.ground, r.gait]
	if r.ground == "eye":
		_ok("EYE", r.eye < r.hips * 0.6, "%s: his eye goes %.1f cm up and down, his hips %.1f" % [who, r.eye, r.hips])
		return
	_ok("RIDE", r.hip_a < HIPS.x and r.hip_rms < HIPS.y, "%s (%.1f m/s): his hips %.1f m/s2 at the sharpest, %.1f all along, %.1f cm up and down" % [who, r.speed, r.hip_a, r.hip_rms, r.hips])
	_ok("LENS", r.lens_a < LENS.x and r.lens_rms < LENS.y, "%s: the lens %.1f m/s2, %.1f, %.1f cm" % [who, r.lens_a, r.lens_rms, r.lens])
	_ok("SEAT", r.gap_lo > 0.04 and r.gap_hi < 0.36, "%s: his hips %.3f to %.3f m over the saddle" % [who, r.gap_lo, r.gap_hi])
	if r.gait == "trot":
		_ok("POST", r.rise_v < 0.95, "%s: he rises at %.2f m/s at most" % [who, r.rise_v])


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
