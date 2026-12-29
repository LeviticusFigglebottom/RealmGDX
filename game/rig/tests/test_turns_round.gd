extends SceneTree
## Lane prod-motion: a townsperson turning where they stand steps round; the figure does not turn like one on a potter's wheel.
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_turns_round.gd
##   TR1  a foot that bears him does not turn or slide on the ground        (planted: the feet go round with the body)
##   TR2  one foot is always on the ground, and each is lifted to be set down
##   TR3  afterwards both feet stand under him again and nothing moves
##   TR4  from a turn into a walk and back no foot leaps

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
func _turn(role: StringName, sex: StringName, age: StringName, by: float, rate: float, then_walk := false) -> Dictionary:
	var look := NpcAssembler.look_for({person_seed = hash(role) & 0xFFFF, lineage_seed = 5, culture = &"hearthfolk", role = role,
		wealth = &"common", sex = sex, age_band = age}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
	root.add_child(rig)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.leg_k = rig.leg_k
	an.hips_rest = (rig.rest[&"hips"] as Vector3).y
	an.ready = false
	print("     hips %.3f, a foot %.3f from the middle" % [an.hips_rest, absf(rig.call(&"_rest_in_body", &"foot_r").origin.x)])
	an.walk = WalkStyle.of(look, 7, 0.0)
	var yaw := 0.0
	var goes := Vector3.ZERO
	var v := 0.0
	var was: Array[Transform3D] = []
	var r := {turns = 0.0, slides = 0.0, both_up = 0, lifts = [0.0, 0.0], after = 0.0, leap = 0.0, lag = 0.0, why = []}
	var ground := INF
	for i in 420:
		if i >= 60:
			yaw = PathWalk.turn(yaw, by, DT, rate)
		if then_walk:
			v = move_toward(v, 1.4 if i >= 150 and i < 270 else 0.0, 5.0 * DT)
			goes += Vector3(sin(yaw), 0.0, cos(yaw)) * v * DT
		rig.rotation.y = yaw
		rig.position = goes
		an.speed = v
		an.local_vel = Vector3(0, 0, v)
		an.heading = yaw
		rig.set_pose(an.evaluate(DT))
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
					r.turns = maxf(r.turns, spun / DT)
					r.slides = maxf(r.slides, went / DT)
					if (spun / DT > 0.6 or went / DT > 0.12) and (r.why as Array).size() < 4:
						(r.why as Array).append("tick %d %s %.1f rad/s %.0f mm/s, steps %.2f foot %d" % [i, "rl"[f], spun / DT, went / DT * 1e3, an._turn_w, an._turn_foot])
				if i > 330:
					r.after = maxf(r.after, spun / DT)
			r.both_up += int(up > 1)
		was = now
	for f in 2:
		r.lag = maxf(r.lag, absf(angle_difference(yaw, atan2(was[f].basis.z.x, was[f].basis.z.z)) + (0.12 if f == 1 else -0.12) * -1.0))
	rig.free()
	return r


func _run() -> void:
	await process_frame
	for who: Array in [[&"commoner", &"m", &"adult"], [&"commoner", &"f", &"elder"], [&"guard", &"m", &"adult"]]:
		for how: Array in [[PI * 0.5, 4.0], [PI * 0.95, 7.0], [-0.6, 3.0]]:
			var r := await _turn(who[0], who[1], who[2], how[0], how[1])
			var id := "%s %s, %.0f degrees" % [who[0], who[1], rad_to_deg(how[0])]
			_ok("TR1", r.turns < 0.6 and r.slides < 0.12, "%s: a standing foot turns at %.2f rad/s at most and slides %.0f mm/s %s" % [id, r.turns, r.slides * 1e3, r.why])
			_ok("TR2", r.both_up == 0 and minf(r.lifts[0], r.lifts[1]) > 0.02, "%s: %d frames with no foot down; lifted %.0f and %.0f mm" % [id, r.both_up, r.lifts[0] * 1e3, r.lifts[1] * 1e3])
			_ok("TR3", r.lag < 0.45 and r.after < 0.2, "%s: his feet are %.2f rad off his front in the end and turn at %.2f rad/s" % [id, r.lag, r.after])
	var w := await _turn(&"commoner", &"m", &"adult", PI * 0.5, 4.0, true)
	_ok("TR4", w.leap < 0.09, "turned, walked off, stopped: a foot goes %.0f mm in a frame at most" % (w.leap * 1e3))
	RigAnimator.turns_feet = false
	var p := await _turn(&"commoner", &"m", &"adult", PI * 0.5, 4.0)
	RigAnimator.turns_feet = true
	_ok("TR1", p.turns > 2.0, "planted, on a potter's wheel: a standing foot turns at %.2f rad/s" % p.turns)
	print("TURNS ROUND: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(int(_bad > 0))
