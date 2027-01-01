extends SceneTree
## Lane prod-motion (owner, 12-21: "as they would take a step forward, it would pause and glitch them forward a few
## steps ... blip forward and backwards"): every walking system, measured on the frames that are drawn.
##   godot --headless --path game --script res://tests/motion/test_walk_smooth.gd [-- only=crowds,actor,horse,hamlet,roads fps=30,60,144]
## The test starts itself again once per frame rate (`--fixed-fps`, so the engine's own physics ticks and interpolation
## run as they do in play) and gates what those runs print. MotionProbe says what a fault is. Sections:
##   PLANTED  (with crowds at 60 fps) Belorgard's people whose feet lag at every pose, as they did in batch 11, are caught;
##            a made-up walker that stutters, one that steps back and one that skates are each caught, a smooth one is not
##   crowds   the outlying settlements' people (SettlementCrowd), Belorgard's (ValleyResidents) and the road's
##            (RoadTraffic) under the real AiDirector, their clock following a sky that runs at the game's own day
##            length; a viewer on foot among them, then one galloping through
##   actor    a RigActor on the physics tick: starts, walks, turns, stops
##   horse    a horse walked to a gallop with a rider up
##   hamlet   the hamlet scene's residents, every tier
##   roads    every kind of party of the living roads (RoadLifeView), with its beasts and riders, down a winding road over
##            a hill: past the player, halted, on again
##   load     crowds again with frames of 4 to 90 ms mixed (no fixed rate: the director is stepped by hand)

const Probe := preload("res://tools/motion/motion_probe.gd")
const D := preload("res://world/region/region_design.gd")
const BANDS := {"0-6 m": Vector2(0, 6), "6-18 m": Vector2(6, 18), "18-33 m": Vector2(18, 33), "33-60 m": Vector2(33, 60), "60-125 m": Vector2(60, 125)}
const FPS: Array[int] = [30, 60, 144]
const SELF := "res://tests/motion/test_walk_smooth.gd"

var _passed := 0
var _failed := 0
var _probe: Node = null


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(x: float, z: float) -> float:
		var reg := region as FakeRegion
		return reg.design.sample_height(x, z) if reg != null and reg.design != null else 0.0


class Viewer extends Node3D:
	var crouched := false
	var sprint := false
	var velocity := Vector3.ZERO
	var slot := 0
	var face_yaw := 0.0


## The sky's clock at the game's default pace (AtmosphereRig: a day in 30 real minutes).
class SkyClock extends RefCounted:
	var hour := 7.0
	var day_length_min := 30.0

	func get_hour() -> float:
		return hour

	func get_day() -> int:
		return 0


class FakeValley extends Node:
	var session: Object = null
	var atmosphere_rig: Object = null


class Flat extends HorseTerrain:
	func ground_y(_x: float, _z: float) -> float:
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


func _gate(id: String, cond: bool, detail: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s -- %s" % ["PASS" if cond else "FAIL", id, detail])


func _run() -> void:
	var only := PackedStringArray()
	var fps := PackedStringArray()
	var child := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1).split(",")
		elif a.begins_with("fps="):
			fps = a.get_slice("=", 1).split(",")
		elif a.begins_with("child="):
			child = a.get_slice("=", 1)
		elif a == "lag=1":
			RigAnimator.feet_lag_walking = true
	if child != "":
		await _child(child, fps[0] if not fps.is_empty() else "60")
		quit(0)
		return
	print("== test_walk_smooth ==")
	_planted()
	if only.is_empty():
		only = PackedStringArray(["crowds", "actor", "horse", "hamlet", "roads", "load"])
	for sec: String in only:
		var rates := fps
		if rates.is_empty():
			rates = PackedStringArray(["60"]) if sec == "load" else PackedStringArray(["30", "60", "144"])
		for r: String in rates:
			_spawn(sec, r)
			if sec == "crowds" and r == "60":
				_spawn(sec, r, true)
	print("== test_walk_smooth: %d passed, %d failed ==" % [_passed, _failed])
	quit(mini(_failed, 100))


## `lagging`: planted, a walker's feet are laid back round him at each pose and not between two (RigAnimator.feet_lag_walking): the row of
## Belorgard's people at 33 to 60 m, which found it, has to be red.
func _spawn(sec: String, rate: String, lagging := false) -> void:
	var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://")])
	if sec != "load":
		args.append_array(["--fixed-fps", rate])
	args.append_array(["--script", SELF, "--", "child=" + sec, "fps=" + rate])
	if lagging:
		args.append("lag=1")
	var out: Array = []
	var t0 := Time.get_ticks_msec()
	OS.execute(OS.get_executable_path(), args, out, true)
	var text := "" if out.is_empty() else String(out[0])
	var n := 0
	print(" -- %s at %s fps (%.0f s)%s" % [sec, rate, (Time.get_ticks_msec() - t0) / 1000.0, " PLANTED: feet that lag at every pose" if lagging else ""])
	if lagging:
		var worst := 0.0
		for l: String in text.split("\n"):
			if l.begins_with("ROW ") and l.contains("Belorgard on foot 33-60"):
				worst = float((JSON.parse_string(l.substr(4)) as Dictionary)["slide"])
		_gate("PLANTED lagging feet caught", worst > 0.25, "Belorgard on foot 33-60 m, a standing foot at %.2f of the body's speed" % worst)
		return
	for l: String in text.split("\n"):
		if l.begins_with("ROW "):
			n += 1
			_judge(sec, rate, JSON.parse_string(l.substr(4)) as Dictionary)
		elif l.contains("SCRIPT ERROR") or l.begins_with("NOTE") or l.contains("Parse Error"):
			print("    " + l.strip_edges())
	if text.contains("SCRIPT ERROR"):
		_gate("%s@%s errors" % [sec, rate], false, "a script error in the run")
	if n == 0:
		_gate("%s@%s rows" % [sec, rate], false, "no measurement came back: %s" % text.right(600))


## What passes: no forward blip and no pop at all; a path that doubles back on itself may cost a step of a centimetre or
## two (2 frames in 100 s); a foot may be quick in 1 frame of 100 (setting off, sidestepping). The planted stutter has
## 3 % blips, the hamlet before this lane 1,220 pops and 2.7 % quick feet at 144 fps.
func _judge(sec: String, rate: String, r: Dictionary) -> void:
	print("    " + Probe.line(r))
	for f: Variant in (r.get("faults", []) as Array):
		print("        " + str(f))
	if int(r["walk_frames"]) == 0:
		if bool(r.get("must_walk", false)):
			_gate("%s@%s %s" % [sec, rate, r["name"]], false, "nobody walked")
		return
	var id := "%s@%s %s" % [sec, rate, r["name"]]
	_gate(id + " blips", int(r["lurch"]) == 0 and int(r["pop"]) == 0 and int(r["back"]) <= ceili(float(r["walk_s"]) * 0.02) and float(r["worst_back_m"]) <= 0.03,
		"forward blips %d, backward steps %d, pops %d, worst jump %.3f m" % [int(r["lurch"]), int(r["back"]), int(r["pop"]), float(r["worst_jump_m"])])
	_gate(id + " pauses", float(r["longest_stall_s"]) <= 0.1, "longest pause in mid walk %.2f s, %d frames" % [float(r["longest_stall_s"]), int(r["stall"])])
	_gate(id + " stride", absf(float(r["match"]) - 1.0) <= 0.08, "covers %.2f m for each metre the legs walk" % float(r["match"]))
	if bool(r.get("feet", true)):
		_gate(id + " feet", float(r["slide"]) <= 0.25 and float(r["foot_pop"]) <= maxf(3.0, float(r["walk_frames"]) * 0.01),
			"the standing foot moves at %.2f of the body's speed, %d frames a foot jumps" % [float(r["slide"]), int(r["foot_pop"])])


# ------------------------------------------------------------------ planted faults

func _fake(kind: String) -> Dictionary:
	var tr := Probe.Track.new()
	tr.name = kind
	var x := 0.0
	var shown := 0.0
	for i in 360:
		x += 1.44 / 60.0
		match kind:
			"half-second clock":
				shown = shown if i % 30 != 0 else x
			"step back":
				shown = x - (0.03 if i % 50 < 2 else 0.0)
			_:
				shown = x
		var ph := x / 0.7
		var plant := floorf(ph) * 0.7 + 0.35
		var other := lerpf(plant - 0.7, plant + 0.7, ph - floorf(ph))
		var foot := shown if kind == "skating" else plant
		var down := Vector3(foot, 0.08, 0)
		var up := Vector3(other, 0.2, 0)
		var right := int(floorf(ph)) % 2 == 0
		Probe.push(tr, 1.0 / 60.0, i / 60.0, Vector3(shown, 0, 0), Vector3(shown, 0.8, 0), down if right else up, up if right else down, 0.0, 1.44, 5.0)
	return Probe.analyse(tr)


func _planted() -> void:
	var good := _fake("smooth")
	_gate("PLANTED smooth", int(good["lurch"]) + int(good["back"]) + int(good["stall"]) + int(good["pop"]) == 0 and float(good["slide"]) < 0.1 and int(good["foot_pop"]) == 0 and absf(float(good["match"]) - 1.0) < 0.02,
		Probe.line(good))
	var clock := _fake("half-second clock")
	_gate("PLANTED clock stutter caught", int(clock["lurch"]) >= 8 and float(clock["longest_stall_s"]) > 0.4, Probe.line(clock))
	var back := _fake("step back")
	_gate("PLANTED backward blip caught", int(back["back"]) >= 5, Probe.line(back))
	var skate := _fake("skating")
	_gate("PLANTED skating caught", float(skate["slide"]) > 0.9, Probe.line(skate))


# ------------------------------------------------------------------ the measuring runs

func _child(sec: String, rate: String) -> void:
	TickSmooth.on = true             # (off headless: nothing is drawn; here it is measured)
	_probe = Probe.new()
	_probe.set("on", false)
	root.add_child(_probe)
	match sec:
		"crowds":
			await _crowds(false)
		"load":
			await _crowds(true)
		"actor":
			await _actor()
		"horse":
			await _horse()
		"hamlet":
			await _hamlet()
		"roads":
			await _roads()
	print("NOTE %s at %s fps done, engine physics %d/s, the tree's own interpolation %s" % [sec, rate, Engine.physics_ticks_per_second, "ON" if physics_interpolation else "off"])


func _row(r: Dictionary, more := {}) -> void:
	r.merge(more, true)
	for k: Variant in r.keys():
		if r[k] is float and not is_finite(r[k]):
			r[k] = 0.0
	print("ROW " + JSON.stringify(r))


func _rows(label: String, tracks: Array, more := {}) -> void:
	for b: String in BANDS:
		var rows: Array = []
		var faults: Array = []
		for tr: Variant in tracks:
			var q := Probe.analyse(tr, 0, BANDS[b])
			if int(q["frames"]) > 0:
				rows.append(q)
				for f: Variant in q["faults"]:
					if faults.size() < 4:
						faults.append(String(q["name"]) + ": " + str(f))
		if rows.is_empty():
			continue
		var t := Probe.total("%s %s" % [label, b], rows)
		t["faults"] = faults
		_row(t, more)


## The people of the settlements, of Belorgard and of the roads. `ragged`: frames of every length, stepped by hand.
func _crowds(ragged: bool) -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var design := RegionDesign.new()
	design.setup(bel, 1, D.make_plan(1, [], 0, {}), true)
	var w := FakeWorld.new()
	var reg := FakeRegion.new()
	reg.design = design
	w.region = reg
	root.add_child(w)
	var v := Viewer.new()
	w.add_child(v)
	w.players = [v]
	var fv := FakeValley.new()
	var sky := SkyClock.new()
	fv.atmosphere_rig = sky
	root.add_child(fv)
	var d := AiDirector.new()
	root.add_child(d)
	d.setup(fv, w, {"world_seed": 1, "visuals": true, "threaded_rigs": false, "ai_wildlife": false, "ai_yard": false, "ai_settlement_animals": false})
	var rec: Dictionary = design.settlement_recs[0]
	for r0: Dictionary in design.settlement_recs:
		if (r0["buildings"] as Array).size() > (rec["buildings"] as Array).size():
			rec = r0
	var c: Vector2 = rec["pos"]
	var turn := [0]
	var frame := func(sample: bool) -> float:
		var dt := root.get_process_delta_time()
		if ragged:
			turn[0] += 1
			dt = [0.016, 0.004, 0.09, 0.011, 0.034, 0.02, 0.05, 0.016, 0.011, 0.09, 0.02][(turn[0] * 7) % 11]
		if dt <= 0.0:
			dt = 1.0 / 60.0
		sky.hour = fposmod(sky.hour + dt * 24.0 / (sky.day_length_min * 60.0), 24.0)
		d.tick(dt)
		if sample:
			_probe.call(&"sample", dt)
		return dt
	var at := func(p: Vector2) -> void:
		v.position = Vector3(p.x, w.ground_y_at(p.x, p.y), p.y)
	# ---- a settlement: the hour with the most people on the street
	at.call(c)
	for _i in 5:
		await process_frame
		frame.call(false)
	var sc := d.settlements
	var best := 7.0
	var most := -1
	for q in range(5 * 6, 21 * 6):
		var n := 0
		for r: Dictionary in sc.roster_at(float(q) * 10.0):
			if String(r["phase"]) == "walk":
				n += 1
		if n > most:
			most = n
			best = float(q) / 6.0
	print("NOTE settlement %s, %d residents, most on the street at %.2f h (%d walking)" % [String(rec["id"]), int(sc.counts["agents"]), best, most])
	sky.hour = best - 0.05
	await _warm(frame, 150)
	var by := {}
	_watch_new(sc.drawn_agents(), by, v, "settle ")
	var t := 0.0
	while t < 9.0:
		await process_frame
		t += float(frame.call(true))
		_watch_new(sc.drawn_agents(), by, v, "settle ")
	_rows("settlement on foot", by.values(), {"must_walk": false})
	# ---- the same street from a gallop, 9.6 m/s through the middle
	(_probe.get("tracks") as Array).clear()
	by.clear()
	sky.hour = best - 0.05
	at.call(c + Vector2(-60, 4))
	await _warm(frame, 150)
	var x := -60.0
	while x < 60.0:
		await process_frame
		_watch_new(sc.drawn_agents(), by, v, "settle ")
		x += 9.6 * float(frame.call(true))
		at.call(c + Vector2(x, 4))
	_rows("settlement at a gallop", by.values())
	# ---- Belorgard's own people, at the hour they go to work
	(_probe.get("tracks") as Array).clear()
	by.clear()
	at.call(Vector2(0, 7))
	sky.hour = 6.9
	await _warm(frame, 200)
	t = 0.0
	while t < 22.0:
		await process_frame
		_watch_new(d.residents.agents, by, v, "")
		t += float(frame.call(true))
	_rows("Belorgard on foot", by.values(), {"must_walk": false})
	# ---- the road: ride beside the nearest group
	(_probe.get("tracks") as Array).clear()
	by.clear()
	var g0: RoadTraffic.Group = null
	for g: RoadTraffic.Group in d.traffic.groups:
		if g.moving and not g.is_cart and g.stop_i < 0 and (g0 == null or g.people > g0.people):
			g0 = g
	if g0 != null:
		var off := Vector2(7, 5)
		for _i in 200:
			await process_frame
			at.call(Vector2(g0.pos.x, g0.pos.z) + off)
			frame.call(false)
		t = 0.0
		var p0 := Vector2(g0.pos.x, g0.pos.z)
		while t < 9.0:
			await process_frame
			at.call(p0 + off + Vector2(t, 0))
			for g: RoadTraffic.Group in d.traffic.groups:
				for i in g.rigs.size():
					var rig: CrowdRig = g.rigs[i]
					if g.drawn and not by.has(rig):
						var an: RigAnimator = g.anims[i]
						by[rig] = _probe.call(&"watch", "%s %d" % [g.id, i], rig, func() -> float: return an.speed, {"dist": func() -> float: return _flat_d(rig, v)})
			t += float(frame.call(true))
		_rows("road people", by.values())
	d.teardown()


func _warm(frame: Callable, n: int) -> void:
	for _i in n:
		await process_frame
		frame.call(false)


func _watch_new(agents: Array, by: Dictionary, v: Node3D, pre: String) -> void:
	for a: Variant in agents:
		if a.rig == null or by.has(a.rig):
			continue
		var ag: Variant = a
		var rig: CrowdRig = a.rig
		by[rig] = _probe.call(&"watch", pre + String(a.key), rig, func() -> float: return ag.speed_now, {"alive": func() -> bool: return ag.drawn, "dist": func() -> float: return _flat_d(rig, v)})


static func _flat_d(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


func _floor() -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(400, 2, 400)
	cs.shape = bs
	cs.position.y = -1.0
	sb.add_child(cs)
	root.add_child(sb)


func _body(seed_n: int, age := "adult") -> RigActor:
	var lk := NpcAssembler.look_for({person_seed = seed_n, lineage_seed = 3, culture = &"hearthfolk", role = &"commoner", wealth = &"common",
		sex = &"m", age_band = StringName(age)}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var a := RigActor.new()
	root.add_child(a)
	a.setup(NpcAssembler.build_rig_desc(lk), ResourceLoader.load("res://rig/styles/default.tres") as RigStyle, RigBake.material(), null, &"", seed_n)
	return a


## A physical walker: off, along, round a corner, stop, off again, run.
func _actor() -> void:
	_floor()
	var a := _body(11)
	a.global_position = Vector3(0, 0.02, 0)
	for _i in 60:
		await process_frame
	var tr: Variant = _probe.call(&"watch", "a walker on the physics tick", a.rig, func() -> float: return a.anim.speed, {"dist": func() -> float: return 3.0})
	_probe.set("on", true)
	for leg: Array in [[2.5, Vector3(0, 0, 0.5), 0.0], [2.0, Vector3(0.5, 0, 0), PI * 0.5], [0.8, Vector3.ZERO, PI * 0.5], [2.0, Vector3(0, 0, -0.5), PI]]:
		var t := 0.0
		a.command(&"move", {dir = leg[1], sprint = false})
		a.command(&"look", {yaw = leg[2], rate = 10.0})
		while t < float(leg[0]):
			await process_frame
			t += root.get_process_delta_time()
	_probe.set("on", false)
	_row(Probe.total("RigActor walk", [Probe.analyse(tr)]), {"must_walk": true, "faults": Probe.analyse(tr)["faults"]})


func _horse() -> void:
	_floor()
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.setup("bramble", Flat.new(), true)
	hb.mode = &"idle"
	hb.place(Vector3.ZERO, 0.0)
	var a := _body(11)
	a.global_position = Vector3(-1.0, 0.02, 0)
	for _i in 30:
		await process_frame
	a.carrier = hb
	a.anim.ride = true
	hb.rider = a
	hb.mode = &"ridden"
	for _i in 40:
		await process_frame          # up in the saddle
	var th: Variant = _probe.call(&"watch", "the horse", null, func() -> float: return absf(hb.speed), {"body": hb, "dist": func() -> float: return 4.0})
	var tr: Variant = _probe.call(&"watch", "her rider", a.rig, func() -> float: return absf(hb.speed), {"dist": func() -> float: return 4.0})
	_probe.set("on", true)
	for leg: Array in [[3.0, Vector3(0, 0, 1), false, true], [3.0, Vector3(0, 0, 1), false, false], [5.0, Vector3(0.3, 0, 1).normalized(), true, false], [3.0, Vector3.ZERO, false, false]]:
		var t := 0.0
		while t < float(leg[0]):
			a.move_dir = leg[1]
			a.sprint = leg[2]
			a.want_crouch = leg[3]
			hb.stamina = 100.0
			await process_frame
			t += root.get_process_delta_time()
	_probe.set("on", false)
	for q: Array in [["horse", th], ["rider", tr]]:
		_row(Probe.total(q[0], [Probe.analyse(q[1])]), {"must_walk": true, "feet": false, "faults": Probe.analyse(q[1])["faults"]})


func _hamlet() -> void:
	var h: Node = load("res://scenes/hamlet/hamlet_demo.tscn").instantiate()
	h.set(&"live_clock", true)
	root.add_child(h)
	var t_wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_wait < 120000:
		var nv: Variant = h.get("npc_actors")
		if nv is Array and not (nv as Array).is_empty() and h.get("player_actor") != null:
			break
		await process_frame
	var npcs: Array = h.get("npc_actors")
	var player: RigActor = h.get("player_actor")
	if npcs.is_empty() or player == null:
		return
	# the time of day with the most of them on the way, and the player set down in the middle of those
	var best_t := 0.3
	var most := -1
	for q in 96:
		var n := 0
		for a: HamletNpcActor in npcs:
			var p0: Vector3 = HamletSchedule.sample_at(a.schedule_plan, q / 96.0).pos
			var p1: Vector3 = HamletSchedule.sample_at(a.schedule_plan, fposmod(q / 96.0 + 1.0 / HamletSchedule.DAY_SECONDS, 1.0)).pos
			if p0.distance_to(p1) > 6.0:
				n += 1
		if n > most:
			most = n
			best_t = q / 96.0
	for a: HamletNpcActor in npcs:
		a.set_day_time(best_t)
		a.reset_physics_interpolation()
	print("NOTE hamlet: %d residents, %d walking at day %.2f; day rate %.5f" % [npcs.size(), most, best_t, (npcs[0] as HamletNpcActor).day_rate])
	var t_in := 0.0
	while t_in < 1.5:                 # everybody stepped at least once since they were set down
		await process_frame
		t_in += root.get_process_delta_time()
	var tracks: Array = []
	for a: HamletNpcActor in npcs:
		# (whoever is behind the player's back is stepped once a second, unseen: not measured)
		tracks.append(_probe.call(&"watch", String(a.name), a.rig, func() -> float: return a.anim.speed, {"dist": func() -> float: return _flat_d(a, player),
			"alive": func() -> bool: return a.pose_every < 0.9}))
	_probe.set("on", true)
	var t := 0.0
	while t < 10.0:
		await process_frame
		t += root.get_process_delta_time()
	_probe.set("on", false)
	_rows("hamlet", tracks)


static func _way(s: float) -> Vector2:
	return Vector2(sin(s * 0.09) * 6.0, s)


static func _hill(x: float, z: float) -> float:
	return 1.8 * sin(z * 0.16) + 0.3 * sin(x * 0.4)


## Every kind of the living roads, one after another: the party's head walks a winding road over a hill at its kind's own
## pace, the model corrected four times a second as in play, halts for the player for two seconds and goes on.
func _roads() -> void:
	var factory := CrowdRigFactory.new(false, &"hearthfolk")
	var kinds: Dictionary = RoadLifeMix.doc()["kinds"]
	for kind: String in kinds:
		var spec: Dictionary = kinds[kind]
		var view := RoadLifeView.new()
		root.add_child(view)
		view.setup(factory, {"world_seed": 3, "ground": _hill})
		var beasts: Variant = spec.get("animals", {})
		var party := {"sid": kind, "id": hash(kind) & 0xFFFF, "kind": kind, "role": String(spec.get("role", "commoner")), "people": int((spec.get("people", [1, 1]) as Array)[1]),
			"names": [], "speed_mps": float(spec.get("speed_mps", 1.1)), "rides": bool(spec.get("rides", false)), "prop": String(spec.get("prop", "") if spec.get("prop") != null else ""),
			"walk_pose": String(spec.get("walk_pose", "") if spec.get("walk_pose") != null else ""), "walk_pose_all": bool(spec.get("walk_pose_all", false)), "state": "moving"}
		if beasts is Dictionary and not (beasts as Dictionary).is_empty():
			var b := beasts as Dictionary
			party["species"] = String(b.get("species", ""))
			party["outfit"] = String(b.get("outfit", ""))
			party["animals"] = int((b.get("count", [1, 2]) as Array)[1])
			party["dog"] = bool(b.get("dog", false))
		# The bodies first: people are described on a worker in real time, the probe's clock does not wait for it.
		party["pos"] = Vector3(0.0, _hill(0.0, 0.0), 0.0)
		party["yaw"] = 0.0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 15000:
			factory.begin_frame()
			view.update(0.0, [party], Vector3(4.0, 0.0, 8.0), Vector3(0, 0, 1))
			var got: RoadLifeView.Body = view._bodies.get(kind)
			if got != null and got.rigs.size() >= int(party["people"]):
				break
			OS.delay_msec(4)
			await process_frame
		var v := float(party["speed_mps"])
		var s := 0.0
		var model := 0.0
		var t := 0.0
		var seen := {}
		var beast_tracks: Array = []
		while t < 9.0:
			await process_frame
			var dt := root.get_process_delta_time()
			var halted := t > 4.0 and t < 6.0
			if not halted:
				s += v * dt
			t += dt
			if floorf(t * 4.0) != floorf((t - dt) * 4.0):
				model = s                          # the model's own place, worked out four times a second ...
			elif not halted:
				model += v * dt                    # ... and carried on between
			var p2 := _way(model)
			var d := (_way(model + 0.1) - p2).normalized()
			party["pos"] = Vector3(p2.x, _hill(p2.x, p2.y), p2.y)
			party["yaw"] = atan2(d.x, d.y)
			party["state"] = "halt" if halted else "moving"
			view.update(dt, [party], Vector3(4.0, 0.0, 8.0), Vector3(0, 0, 1))
			var body: RoadLifeView.Body = view._bodies.get(kind)
			if body == null or body.rigs.is_empty() or t < 0.8:
				continue
			for i in body.rigs.size():
				if not seen.has(i) and body.walkers.size() > i:
					seen[i] = true
					var rides: bool = party["rides"]
					_probe.call(&"watch", "%s %d" % [kind, i], body.rigs[i], func() -> float: return body.anims[i].speed if not rides else body.walkers.speed(i), {"dist": func() -> float: return 5.0})
			for i in body.beasts.size():
				while beast_tracks.size() <= i:
					var bt := Probe.Track.new()
					bt.name = "%s's beast %d" % [kind, beast_tracks.size()]
					beast_tracks.append(bt)
				var at := body.beasts.at[i]
				var q := Vector3(at.x, _hill(at.x, at.y), at.y)
				Probe.push(beast_tracks[i], dt, t, q, q, q, q, body.beasts.face[i], body.beasts.speed(i), 5.0)
			_probe.call(&"sample", dt)
		var rows: Array = []
		var faults: Array = []
		for tr: Variant in _probe.get("tracks"):
			var r := Probe.analyse(tr)
			rows.append(r)
			faults.append_array((r["faults"] as Array).slice(0, 2))
		var sum := Probe.total("%s, %d people" % [kind, rows.size()], rows)
		sum["faults"] = faults.slice(0, 4)
		_row(sum, {"must_walk": true, "feet": not bool(party["rides"])})
		if not beast_tracks.is_empty():
			var br: Array = []
			for bt: Variant in beast_tracks:
				br.append(Probe.analyse(bt))
			_row(Probe.total("%s's beasts" % kind, br), {"feet": false})
		(_probe.get("tracks") as Array).clear()
		view.teardown()
		view.queue_free()
	factory.close()
