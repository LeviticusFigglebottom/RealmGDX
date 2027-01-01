extends SceneTree
## Lane prod-motion: a townsperson turning where they stand steps round; the figure does not turn like one on a potter's wheel.
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_turns_round.gd
##   TR1  a foot that bears him does not turn or slide on the ground        (planted: the feet go round with the body)
##   TR2  one foot is always on the ground, and each is lifted to be set down
##   TR3  afterwards both feet stand under him again and nothing moves
##   TR4  from a turn into a walk and back no foot leaps
##   TR6  one who walks a gentle bend, posed as seldom as at 45 m with the legs walked on between: the standing foot stays (planted: it jumps)
##   TR5  ten people of all ages and trades, drawn at 60 and at 30 a second: the same of each; what it costs is printed

const DT := 1.0 / 60.0
var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_bad += int(not c)


func _foot(rig: VoxelRig, sd: String) -> Transform3D:
	return (rig.bones[StringName("foot" + sd)] as Node3D).global_transform


## Turns `by` radians at up to `rate`, then stands two seconds; `then_walk`: goes off after it and stops.
func _turn(role: StringName, sex: StringName, age: StringName, by: float, rate: float, then_walk := false, dt := DT, seed_n := 0) -> Dictionary:
	var look := NpcAssembler.look_for({person_seed = (hash(role) & 0xFFFF) + seed_n, lineage_seed = 5, culture = &"hearthfolk", role = role,
		wealth = &"common", sex = sex, age_band = age}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
	root.add_child(rig)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.leg_k = rig.leg_k
	an.hips_rest = (rig.rest[&"hips"] as Vector3).y
	an.ready = false
	an.walk = WalkStyle.of(look, 7, 0.0)
	var yaw := 0.0
	var goes := Vector3.ZERO
	var v := 0.0
	var was: Array[Transform3D] = []
	var r := {turns = 0.0, slides = 0.0, both_up = 0, lifts = [0.0, 0.0], after = 0.0, leap = 0.0, lag = 0.0, why = []}
	var ground := INF
	for i in 420:
		if i >= 60:
			yaw = PathWalk.turn(yaw, by, dt, rate)
		if then_walk:
			v = move_toward(v, 1.4 if i >= 150 and i < 270 else 0.0, 5.0 * dt)
			goes += Vector3(sin(yaw), 0.0, cos(yaw)) * v * dt
		rig.rotation.y = yaw
		rig.position = goes
		an.speed = v
		an.local_vel = Vector3(0, 0, v)
		an.heading = yaw
		var us := Time.get_ticks_usec()
		rig.set_pose(an.evaluate(dt))
		if i >= 60:
			r[&"us"] = float(r.get(&"us", 0.0)) + float(Time.get_ticks_usec() - us) / 360.0
		await process_frame
		var now: Array[Transform3D] = [_foot(rig, "_r"), _foot(rig, "_l")]
		if i == 59:
			ground = minf(now[0].origin.y, now[1].origin.y)
		if i >= 60:
			var up := 0
			for f in 2:
				var h := now[f].origin.y - ground
				(r.lifts as Array)[f] = maxf((r.lifts as Array)[f], h)
				up += int(h > 0.012)
				var went := Vector2(now[f].origin.x - was[f].origin.x, now[f].origin.z - was[f].origin.z).length()
				var spun := absf(angle_difference(atan2(was[f].basis.z.x, was[f].basis.z.z), atan2(now[f].basis.z.x, now[f].basis.z.z)))
				if then_walk:
					r.leap = maxf(r.leap, went)
				elif h < 0.004 and was[f].origin.y - ground < 0.004:
					r.turns = maxf(r.turns, spun / dt)
					r.slides = maxf(r.slides, went / dt)
					if (spun / dt > 0.6 or went / dt > 0.12) and (r.why as Array).size() < 4:
						(r.why as Array).append("tick %d %s %.1f rad/s %.0f mm/s, steps %.2f foot %d" % [i, "rl"[f], spun / dt, went / dt * 1e3, an._turn_w, an._turn_foot])
				if i > 330:
					r.after = maxf(r.after, spun / dt)
			r.both_up += int(up > 1)
		was = now
	for f in 2:
		r.lag = maxf(r.lag, absf(angle_difference(yaw, atan2(was[f].basis.z.x, was[f].basis.z.z)) + (0.12 if f == 1 else -0.12) * -1.0))
	rig.free()
	return r


## How fast the standing foot goes over the ground beside the body's own pace, on a bend that sways to and fro, one pose in four frames.
func _bend() -> float:
	var look := NpcAssembler.look_for({person_seed = 11, lineage_seed = 5, culture = &"hearthfolk", role = &"commoner", wealth = &"common", sex = &"m", age_band = &"adult"},
		{culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
	root.add_child(rig)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle).fit(rig)
	an.ready = false
	an.walk = WalkStyle.of(look, 7, 0.0)
	var yaw := 0.0
	var goes := Vector3.ZERO
	var was: Array[Transform3D] = []
	var slid := 0.0
	var walked := 0.0
	for i in 600:
		yaw += 1.4 * sin(float(i) / 40.0) * DT
		goes += Vector3(sin(yaw), 0.0, cos(yaw)) * 1.3 * DT
		rig.rotation.y = yaw
		rig.position = goes
		an.speed = 1.3
		an.local_vel = Vector3(0, 0, 1.3)
		an.heading = yaw
		if i < 60:
			rig.set_pose(an.evaluate(DT))
		elif i % 4 == 0:
			rig.set_pose(an.evaluate(DT * 4.0))
		else:
			an.legs_on(rig, DT)
		await process_frame
		var now: Array[Transform3D] = [_foot(rig, "_r"), _foot(rig, "_l")]
		if i >= 90:
			var f := 0 if now[0].origin.y < now[1].origin.y else 1
			if f == (0 if was[0].origin.y < was[1].origin.y else 1):
				slid += Vector2(now[f].origin.x - was[f].origin.x, now[f].origin.z - was[f].origin.z).length()
				walked += 1.3 * DT
		was = now
	rig.free()
	return slid / walked


func _run() -> void:
	await process_frame
	var stays := await _bend()
	RigAnimator.feet_lag_walking = true
	var jumps := await _bend()
	RigAnimator.feet_lag_walking = false
	_ok("TR6", stays < 0.15 and jumps > 0.15, "walking a bend far off, a standing foot goes at %.2f of the body's pace; planted, %.2f" % [stays, jumps])
	for who: Array in [[&"commoner", &"m", &"adult"], [&"commoner", &"f", &"elder"], [&"guard", &"m", &"adult"]]:
		for how: Array in [[PI * 0.5, 4.0], [PI * 0.95, 7.0], [-0.6, 3.0]]:
			var r := await _turn(who[0], who[1], who[2], how[0], how[1])
			var id := "%s %s, %.0f degrees" % [who[0], who[1], rad_to_deg(how[0])]
			_ok("TR1", r.turns < 0.6 and r.slides < 0.12, "%s: a standing foot turns at %.2f rad/s at most and slides %.0f mm/s %s" % [id, r.turns, r.slides * 1e3, r.why])
			_ok("TR2", r.both_up == 0 and minf(r.lifts[0], r.lifts[1]) > 0.02, "%s: %d frames with no foot down; lifted %.0f and %.0f mm" % [id, r.both_up, r.lifts[0] * 1e3, r.lifts[1] * 1e3])
			_ok("TR3", r.lag < 0.45 and r.after < 0.2, "%s: his feet are %.2f rad off his front in the end and turn at %.2f rad/s" % [id, r.lag, r.after])
	var w := await _turn(&"commoner", &"m", &"adult", PI * 0.5, 4.0, true)
	_ok("TR4", w.leap < 0.09, "turned, walked off, stopped: a foot goes %.0f mm in a frame at most" % (w.leap * 1e3))
	var ages: Array[StringName] = [&"adult", &"elder", &"child", &"adult"]
	var trades: Array[StringName] = [&"commoner", &"farmer", &"priest", &"merchant", &"guard"]
	var cost := 0.0
	for k in 10:
		var age := ages[k % 4]
		var trade := trades[k % 5] if age != &"child" else &"commoner"
		var c := await _turn(trade, [&"m", &"f"][k / 5], age, [0.7, 1.4, -2.2, 3.0, -0.5][k % 5], [2.5, 4.0, 5.0][k % 3], false, DT * (1 + k % 2), k * 37)
		cost += float(c.us) / 10.0
		_ok("TR5", c.turns < 0.6 and c.slides < 0.12 and c.both_up == 0 and c.lag < 0.45 and c.after < 0.2 and minf(c.lifts[0], c.lifts[1]) > 0.02,
			"%d %s, %s, at %d a second: turns %.2f rad/s, slides %.0f mm/s, lifts %.0f and %.0f mm, in the end %.2f rad off %s" % [k, trade, age, 60 / (1 + k % 2), c.turns, c.slides * 1e3, c.lifts[0] * 1e3, c.lifts[1] * 1e3, c.lag, c.why])
	RigAnimator.turns_feet = false
	var p := await _turn(&"commoner", &"m", &"adult", PI * 0.5, 4.0)
	RigAnimator.turns_feet = true
	print("NOTE a pose of one who turns: %.0f us of the ten; %.0f us with the feet left out" % [cost, p.us])
	_ok("TR1", p.turns > 2.0, "planted, on a potter's wheel: a standing foot turns at %.2f rad/s" % p.turns)
	print("TURNS ROUND: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))
