extends SceneTree
## Lane prod-mount: the horse's ride on made-up ground, headless and deterministic (docs/slice/prod-mount/README.md).
##   GAIT     forward trots, sprint canters and breaks into a gallop when held, crouch collects her to a walk, back
##            reins her in; each settles at its data speed
##   STAMINA  the gallop and canter drain at their rates, the walk and the halt recover; at 0 she is blown and keeps to
##            a trot until stamina is back to blown_until
##   TURN     the turn rate she reaches falls with speed (walk > trot > canter > gallop) and the turn is wider; she
##            carries momentum (a released gallop runs on; the travel direction lags the heading in a bend)
##   SLOPE    she climbs a 20 degree hill, refuses a 50 degree face and a 2 m drop, and never ends up above the foot
##            of the face
##   WATER    shallow water slows her to a wade; deep water is refused
##   ROAD     a road bed adds the road bonus
##   CALL     called from 60 m over rolling ground she comes within call_arrive_m in under 15 s, round a cliff in the way
##   PERF     a tick costs well under 0.1 ms
## Exit code = failures. Run: godot --headless --path game --script res://mounts/tests/test_horse_ride.gd

const DT := 1.0 / 60.0

var _passed := 0
var _failed := 0


class Ground extends HorseTerrain:
	var kind := "flat"

	func ground_y(x: float, z: float) -> float:
		match kind:
			"hill20":
				return maxf(0.0, (x - 10.0) * tan(deg_to_rad(20.0)))
			"cliff50":
				return maxf(0.0, (x - 10.0) * tan(deg_to_rad(50.0)))
			"drop":
				return 0.0 if x < 10.0 else -2.0
			"rolling":
				var base := sin(x * 0.11) * 1.2 + cos(z * 0.09) * 0.9
				if x > 20.0 and x < 24.0 and absf(z) < 6.0:
					return base + 6.0          # a cliff block in the way
				return base
		return 0.0

	func water_y(p: Vector3) -> float:
		if kind == "water":
			if p.x > 10.0 and p.x < 30.0:
				return 0.5
			if p.x >= 30.0:
				return 1.6
		return -INF

	func on_road(x: float, _z: float) -> bool:
		return kind == "road" and x > -100.0

	func inside(_x: float, _z: float) -> bool:
		return true


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _horse(kind: String) -> HorseBody:
	var g := Ground.new()
	g.kind = kind
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.set_physics_process(false)
	hb.setup("bramble", g, false)
	hb.mode = &"idle"
	hb.place(Vector3.ZERO, PI * 0.5)        # facing +x
	return hb


func _drive(hb: HorseBody, secs: float, dir: Vector3, sprint := false, collect := false) -> void:
	for _i in int(round(secs / DT)):
		hb._step(dir, sprint, collect, DT, true)


func _run() -> void:
	print("== prod-mount: the horse's ride ==")
	var X := Vector3(1, 0, 0)
	# ---- GAIT
	var hb := _horse("flat")
	_drive(hb, 4.0, X)
	_ok("GAIT", "forward settles at the trot", absf(hb.speed - MountData.gait_speed(&"trot")) < 0.05 and hb.gait == &"trot", "%.2f m/s %s" % [hb.speed, hb.gait])
	_drive(hb, 1.0, X, true)
	var canter := hb.speed
	_ok("GAIT", "sprint asks for the canter first", hb.gait == &"canter" or absf(canter - MountData.gait_speed(&"canter")) < 1.0, "%.2f m/s %s" % [canter, hb.gait])
	_drive(hb, 4.0, X, true)
	_ok("GAIT", "sprint held breaks into the gallop", absf(hb.speed - MountData.gait_speed(&"gallop")) < 0.05 and hb.gait == &"gallop", "%.2f m/s" % hb.speed)
	_drive(hb, 5.0, X, false, true)
	_ok("GAIT", "crouch collects her to a walk", absf(hb.speed - MountData.gait_speed(&"walk")) < 0.05 and hb.gait == &"walk", "%.2f m/s" % hb.speed)
	_drive(hb, 3.0, -X)
	var back := hb.speed
	_ok("GAIT", "back reins her in, then backs her", back < -0.5 and back >= -MountData.rf("rein_back", 0.8) - 0.01, "%.2f m/s" % back)
	hb.queue_free()

	# ---- STAMINA
	hb = _horse("flat")
	_drive(hb, 3.0, X, true)              # into the gallop
	var s0 := hb.stamina
	_drive(hb, 5.0, X, true)
	var gallop_drain := (s0 - hb.stamina) / 5.0
	_ok("STAMINA", "the gallop drains at its rate", absf(gallop_drain - float(MountData.gait(&"gallop")["drain"])) < 0.2, "%.2f/s (data %.1f)" % [gallop_drain, float(MountData.gait(&"gallop")["drain"])])
	var blown_at := -1.0
	for i in 1800:
		hb._step(X, true, false, DT, true)
		if hb.blown:
			blown_at = float(i) * DT
			break
	_ok("STAMINA", "galloped out she is blown at 0", hb.blown and hb.stamina <= 0.0, "after %.1f s more, stamina %.1f" % [blown_at, hb.stamina])
	_drive(hb, 4.0, X, true)
	_ok("STAMINA", "blown, sprint gives only a trot", hb.gait == &"trot" and hb.speed <= MountData.gait_speed(&"trot") + 0.01, "%s %.2f m/s" % [hb.gait, hb.speed])
	_drive(hb, 6.0, X, false, true)
	var s1 := hb.stamina
	_drive(hb, 2.0, X, false, true)
	var walk_rec := (hb.stamina - s1) / 2.0
	_ok("STAMINA", "the walk recovers at its rate", absf(walk_rec + float(MountData.gait(&"walk")["drain"])) < 0.3, "+%.2f/s" % walk_rec)
	_drive(hb, 4.0, Vector3.ZERO)
	hb.stamina = 30.0
	var s2 := hb.stamina
	_drive(hb, 2.0, Vector3.ZERO)
	var halt_rec := (hb.stamina - s2) / 2.0
	_ok("STAMINA", "rest recovers faster than the walk", halt_rec > walk_rec and absf(halt_rec + float(MountData.gait(&"halt")["drain"])) < 0.3, "+%.2f/s" % halt_rec)
	_drive(hb, 10.0, Vector3.ZERO)
	_ok("STAMINA", "rested past blown_until she may gallop again", not hb.blown and hb.stamina >= MountData.rf("blown_until", 35.0), "stamina %.1f" % hb.stamina)
	var c0 := hb.stamina
	_drive(hb, 3.0, X, true)
	hb.sprint_t = 0.0
	var c1 := hb.stamina
	_drive(hb, 0.5, X, true)
	_ok("STAMINA", "the canter drains less than the gallop", c0 >= c1 and float(MountData.gait(&"canter")["drain"]) < float(MountData.gait(&"gallop")["drain"]), "%.1f -> %.1f" % [c0, c1])
	hb.queue_free()

	# ---- TURN
	var rates := {}
	var radii := {}
	for g: StringName in [&"walk", &"trot", &"canter", &"gallop"]:
		hb = _horse("flat")
		var sprint := g == &"canter" or g == &"gallop"
		var collect := g == &"walk"
		_drive(hb, 6.0 if g != &"canter" else 0.0, X, sprint, collect)
		if g == &"canter":
			for _i in 240:
				hb._step(X, true, false, DT, true)
				hb.sprint_t = 0.0
		var y0 := hb.heading
		var peak := 0.0
		var p0 := hb.global_position
		for _i in 120:                                    # 2 s asking for a steady right turn (0.6 rad off the nose)
			var right := hb.forward().rotated(Vector3.UP, -0.6)
			hb._step(right, sprint, collect, DT, true)
			if g == &"canter":
				hb.sprint_t = 0.0
			peak = maxf(peak, absf(hb.yaw_rate))
		rates[g] = peak
		var turned := absf(wrapf(hb.heading - y0, -PI, PI))
		radii[g] = hb.global_position.distance_to(p0) / maxf(turned, 0.01)
		hb.queue_free()
	print("    turn rates ", rates, " radii ", radii)
	_ok("TURN", "the turn rate falls with speed", rates[&"walk"] > rates[&"trot"] and rates[&"trot"] > rates[&"canter"] and rates[&"canter"] > rates[&"gallop"], str(rates))
	_ok("TURN", "the gallop turns no faster than its data rate", rates[&"gallop"] <= float(MountData.gait(&"gallop")["turn"]) + 0.15, "%.2f rad/s" % rates[&"gallop"])
	_ok("TURN", "the faster, the wider the turn", radii[&"gallop"] > radii[&"trot"] * 2.0 and radii[&"trot"] > radii[&"walk"], str(radii))
	hb = _horse("flat")
	_drive(hb, 6.0, X, true)
	var p_rel := hb.global_position
	_drive(hb, 8.0, Vector3.ZERO)
	_ok("TURN", "momentum: a released gallop runs on before she stops", hb.global_position.distance_to(p_rel) > 12.0 and absf(hb.speed) < 0.05, "%.1f m" % hb.global_position.distance_to(p_rel))
	_drive(hb, 6.0, X, true)
	var lag := 0.0
	for _i in 30:
		hb._step(Vector3(0, 0, 1), true, false, DT, true)
		lag = maxf(lag, hb.travel.angle_to(hb.forward()))
	_ok("TURN", "momentum: in a bend the travel lags the heading", lag > 0.03, "%.3f rad" % lag)
	hb.queue_free()

	# ---- SLOPE
	hb = _horse("hill20")
	_drive(hb, 12.0, X)
	_ok("SLOPE", "climbs a 20 degree hill", hb.global_position.y > 2.0 and hb.refusals.is_empty(), "y %.2f" % hb.global_position.y)
	hb.queue_free()
	hb = _horse("cliff50")
	var top := 0.0
	for _i in 600:
		hb._step(X, true, false, DT, true)
		top = maxf(top, hb.global_position.y)
	_ok("SLOPE", "refuses a 50 degree face (cannot climb > max slope)", int(hb.refusals.get(&"slope", 0)) > 0 and top < 0.3 and hb.global_position.x < 10.5,
		"x %.2f, highest %.2f m, refusals %s" % [hb.global_position.x, top, str(hb.refusals)])
	hb.queue_free()
	hb = _horse("drop")
	_drive(hb, 8.0, X)
	_ok("SLOPE", "refuses a 2 m drop", int(hb.refusals.get(&"drop", 0)) > 0 and hb.global_position.x < 10.0 and hb.global_position.y > -0.1, "x %.2f" % hb.global_position.x)
	hb.queue_free()

	# ---- WATER
	hb = _horse("water")
	hb.place(Vector3(12.0, 0.0, 0.0), PI * 0.5)
	_drive(hb, 4.0, X, true)
	_ok("WATER", "wades through shallow water slowly", hb.speed <= MountData.rf("wade_speed", 1.6) + 0.01 and hb.water_depth > 0.3, "%.2f m/s depth %.2f" % [hb.speed, hb.water_depth])
	_drive(hb, 20.0, X, true)
	_ok("WATER", "refuses deep water", int(hb.refusals.get(&"water", 0)) > 0 and hb.global_position.x < 30.0, "x %.2f" % hb.global_position.x)
	hb.queue_free()

	# ---- ROAD
	hb = _horse("road")
	_drive(hb, 5.0, X)
	var want := MountData.gait_speed(&"trot") * MountData.rf("road_bonus", 1.15)
	_ok("ROAD", "a road bed adds the road bonus", absf(hb.speed - want) < 0.05 and hb.on_road, "%.2f m/s (want %.2f)" % [hb.speed, want])
	hb.queue_free()

	# ---- CALL
	hb = _horse("rolling")
	hb.place(Vector3(0.0, 0.0, 0.0), 0.0)
	var target := Vector3(60.0, 0.0, 1.0)
	hb.call_to(target)
	var t := 0.0
	var got := {"arrived": false}
	hb.arrived.connect(func() -> void: got["arrived"] = true)
	var highest_step := 0.0
	var prev_y := hb.global_position.y
	while t < 20.0 and hb.mode == &"called":
		hb.tick(DT)
		t += DT
		highest_step = maxf(highest_step, hb.global_position.y - prev_y)
		if OS.has_environment("MOUNT_TRACE") and int(t / DT) % 30 == 0:
			print("      t %.1f p %s v %.2f %s" % [t, str(hb.global_position), hb.speed, hb.refusal])
		prev_y = hb.global_position.y
	var dist := Vector2(hb.global_position.x - target.x, hb.global_position.z - target.z).length()
	_ok("CALL", "called from 60 m she comes within call_arrive_m in under 15 s over the ground", bool(got["arrived"]) and t < 15.0 and dist <= MountData.rf("call_arrive_m", 3.0) + 0.3,
		"%.1f s, %.2f m off, refusals %s" % [t, dist, str(hb.refusals)])
	_ok("CALL", "she went round the cliff block, never up it", highest_step < 1.0, "largest rise in a tick %.2f m" % highest_step)

	# ---- PERF
	var t0 := Time.get_ticks_usec()
	hb.mode = &"idle"
	for _i in 2000:
		hb._step(X, true, false, DT, true)
	var per := float(Time.get_ticks_usec() - t0) / 2000.0
	_ok("PERF", "a ridden tick costs under 100 us", per < 100.0, "%.1f us" % per)
	hb.queue_free()
	await process_frame
	await process_frame
	_ok("ORPHANS", "no orphan nodes", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
