extends SceneTree
## Lane prod-mount: the horse's ride on made-up ground, headless and deterministic (docs/slice/prod-mount/README.md).
##   GAIT     forward trots, sprint canters and breaks into a gallop when held, crouch collects her to a walk, back
##            reins her in; each settles at its data speed
##   STAMINA  the gallop and canter drain at their rates, the walk and the halt recover; winded she falls from the gallop to
##            the canter by herself; that canter she holds for as long as sprint is held; pressed afresh it spurs her,
##            and only then is she blown at 0 and keeps to a trot until stamina is back to blown_until
##   FOLK     sprint held, she comes down from the gallop to a walk by herself before somebody on foot in her way, and never stands
##   WALL     the key held toward a post, she goes past it by herself; before a house at the gallop she pulls up in a horse's way,
##            never from full speed to nothing in a step; along a wall and past one beside her line she is not slowed
##   DRAWN    a house's wall as the game builds it (a VoxelVolume's own faces, which are wound the other way round from a box's) and
##            a pen's fence stop her like a box: ridden at the trot and the gallop, and called from the other side. Planted: a ray that sees
##            front faces only lets her through the house (26 December)
##   HIPS     his hips lie on her seat whatever he was doing as he took hold of her, and however tall he is made afterwards
##   TURN     the turn rate she reaches falls with speed (walk > trot > canter > gallop) and the turn is wider; she
##            carries momentum (a released gallop runs on; the travel direction lags the heading in a bend)
##   SLOPE    she climbs a 20 degree hill, refuses a 50 degree face and a 2 m drop, and never ends up above the foot
##            of the face
##   WATER    shallow water slows her to a wade; deep water is refused
##   ROAD     a road bed adds the road bonus
##   CALL     called from 60 m over rolling ground she comes within call_arrive_m in under 15 s, round a cliff in the way
##   COME     whistled from 6, 15 and 40 m, from ahead, behind and both sides, he standing or walking: no part of her comes nearer
##            than NEAR_M to him, she ends within reach for E, looking roughly his way (come from before him: facing him), without circling; between two walls, on a
##            bank with deep water at both sides and on a steep path she stops before him. Planted: the arrival of before runs into him
##   PERF     a tick costs well under 0.1 ms
##   BEATS    (mount-b) hoofbeats fall on the gait's own beats (walk 4, trot 2, canter 3, gallop 4 a stride), each
##            in the frame it is drawn in: the first beat of a stride on the swap to the `_a` frame
##   SOLID    (mount-b) standing, she blocks a walker's body (actor layer) but not the camera's world probe; she
##            never turns solid round someone inside her and never moves them; moving or ridden she is not solid
## Exit code = failures. Run: godot --headless --path game --script res://mounts/tests/test_horse_ride.gd

const DT := 1.0 / 60.0
const NEAR_M := 0.36                 # m between her side and his

var _passed := 0
var _failed := 0


class Ground extends HorseTerrain:
	var kind := "flat"

	func ground_y(x: float, z: float) -> float:
		match kind:
			"hill20":
				return maxf(0.0, (x - 10.0) * tan(deg_to_rad(20.0)))
			"ridge":
				return -maxf(0.0, absf(x) - 0.7) * tan(deg_to_rad(50.0))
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
		if kind == "bank":
			return 1.6 if absf(p.x) > 0.9 else -INF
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


## mount-b BEATS: ten seconds at each gait, every footfall's place in the stride and the frame drawn then.
func _gate_beats() -> void:
	var g0 := Ground.new()
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.set_physics_process(false)
	hb.setup("bramble", g0, true)
	hb.mode = &"idle"
	hb.place(Vector3.ZERO, PI * 0.5)
	var log: Array = []
	hb.footfall.connect(func(b: int, g: StringName) -> void: log.append([b, g, fposmod(hb.stride_phase(), 1.0), hb.frame()]))
	var want_n := {&"walk": 4, &"trot": 2, &"canter": 3, &"gallop": 4}
	for g: StringName in [&"walk", &"trot", &"canter", &"gallop"]:
		log.clear()
		hb.gait = g
		hb.speed = MountData.gait_speed(g)
		var stride := float(MountData.gait(g).get("stride_m", 1.5))
		var step := hb.speed * DT / stride
		var p0 := hb.stride_phase()
		for _i in 600:
			hb._apply_frame(DT)
		var p1 := hb.stride_phase()
		var pat: Array = HorseBody.BEATS[g]
		var expect := 0
		for cyc in range(floori(p0), floori(p1) + 1):
			for b: float in pat:
				if float(cyc) + b > p0 and float(cyc) + b <= p1:
					expect += 1
		var on_beat := true
		var in_frame := true
		var first_on_a := true
		var bad := ""
		for e: Array in log:
			var lag := fposmod(float(e[2]) - float(pat[int(e[0])]), 1.0)
			if lag >= step + 0.0001:
				on_beat = false
				bad = str(e)
			var fr := String(e[3])
			if not fr.ends_with("_a" if float(e[2]) < 0.5 else "_b"):
				in_frame = false
				bad = str(e)
			if int(e[0]) == 0 and not fr.ends_with("_a"):
				first_on_a = false
		var strides := p1 - p0
		_ok("BEATS", "%s: %d hoofbeats a stride, each on its beat, in the frame drawn then" % [g, want_n[g]],
			log.size() == expect and pat.size() == want_n[g] and absf(float(log.size()) / strides - float(want_n[g])) < 0.5 and on_beat and in_frame and first_on_a,
			"%d beats over %.2f strides (want %d), %s" % [log.size(), strides, expect, bad])
	hb.queue_free()


## mount-b SOLID: a walker's body (RigActor's layers and size) beside a standing horse.
func _gate_solid() -> void:
	var hs := _horse("flat")
	hs.place(Vector3.ZERO, 0.0)              # facing +z
	var walker := CharacterBody3D.new()
	walker.collision_layer = RigActor.ACTOR_LAYER
	walker.collision_mask = 1 | RigActor.ACTOR_LAYER
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	cs.shape = cap
	cs.position = Vector3(0.0, RigActor.HEIGHT * 0.5, 0.0)
	walker.add_child(cs)
	root.add_child(walker)
	walker.global_position = Vector3(1.5, 0.0, 0.0)
	await _settle(hs, 30)
	_ok("SOLID", "standing still with nobody near, she is solid within half a second", hs.solid)
	hs.shy(1.0)
	var faced := hs.heading
	await _settle(hs, 40)
	_ok("SOLID", "startled where she stands, what stops a walker turns with her", hs.solid and absf(hs.heading - faced) > 0.02
		and hs._solid_body.global_transform.is_equal_approx(hs.global_transform), "%.1f degrees" % rad_to_deg(hs.heading - faced))
	hs.place(Vector3.ZERO, 0.0)
	await _settle(hs, 40)
	var col := walker.move_and_collide(Vector3(-3.0, 0.0, 0.0), true)
	_ok("SOLID", "a walker stepping into her side is stopped by her body", col != null and col.get_collider() == hs.get_node_or_null("SolidBody")
		and col.get_travel().length() < 1.3, "travel %.2f m" % (col.get_travel().length() if col != null else -1.0))
	walker.global_position = Vector3(0.0, 0.0, 3.0)
	var col_f := walker.move_and_collide(Vector3(0.0, 0.0, -3.0), true)
	_ok("SOLID", "and walking into her chest and head from in front", col_f != null and col_f.get_collider() == hs.get_node_or_null("SolidBody"), "")
	var ray := PhysicsRayQueryParameters3D.create(Vector3(-3.0, 1.2, 0.0), Vector3(3.0, 1.2, 0.0), 1)
	_ok("SOLID", "the camera's world probe (layer 1) passes through her", hs.get_world_3d().direct_space_state.intersect_ray(ray).is_empty())
	# No trap: put the walker where she stands, set her down again; she must not close round him.
	walker.global_position = Vector3(0.1, 0.0, 0.2)
	hs.place(Vector3.ZERO, 0.0)
	await _settle(hs, 60)
	_ok("SOLID", "with someone inside her she stays open (no trap) and moves nobody (no shove)", not hs.solid
		and walker.global_position.distance_to(Vector3(0.1, 0.0, 0.2)) < 0.001)
	walker.global_position = Vector3(1.5, 0.0, 0.0)
	await _settle(hs, 30)
	_ok("SOLID", "once they step clear she is solid again", hs.solid)
	for _i in 30:
		hs._step(Vector3(1, 0, 0), false, false, DT, true)
		hs._update_solid(DT)
	_ok("SOLID", "on the move she is not solid", not hs.solid and hs.speed > 0.5, "%.2f m/s" % hs.speed)
	hs.mode = &"called"
	hs.speed = 0.0
	hs._update_solid(DT)
	_ok("SOLID", "called (coming to the player) she is not solid", not hs.solid)
	walker.queue_free()
	hs.queue_free()


## One whistle. {near: m between them at the least, reach: m to her body's line when she has come, t: s, turned: degrees between
## his look and hers, round: how far she turned in all (turns), solid ends...}
func _come(kind: String, from: Vector3, faces: float, walks: float, old := false, walls := false) -> Dictionary:
	var hb := _horse(kind)
	var him := Node3D.new()
	root.add_child(him)
	var bodies: Array[Node] = []
	if walls:
		for x: float in [-0.95, 0.95]:
			bodies.append(_wall(Vector3(x, 0.8, 0.0), Vector3(0.2, 1.6, 30.0)))
		await physics_frame
		await physics_frame
	hb.place(from, faces)
	var got := {near = INF, t = 0.0, round = 0.0}
	if old:
		hb.mode = &"idle"
	else:
		hb.call_to(Vector3.ZERO, him)
	var coasts := false
	var usec := 0
	while float(got.t) < 40.0:
		him.global_position.z += walks * DT
		var yaw := hb.heading
		if old:                                              # as she came before 12-22: at his middle, and let go 3 m from it
			var to := him.global_position - hb.global_position
			coasts = coasts or to.length() <= 3.0
			hb._step(Vector3.ZERO if coasts else to.normalized(), false, false, DT, true)
		else:
			var u := Time.get_ticks_usec()
			hb.tick(DT)
			usec = maxi(usec, Time.get_ticks_usec() - u)
		got.t = float(got.t) + DT
		got.round = float(got.round) + absf(wrapf(hb.heading - yaw, -PI, PI)) / TAU
		got.near = minf(float(got.near), HorseComes.off(him.global_position, hb.global_position, hb.heading) - 0.3 - RigActor.RADIUS)
		if OS.has_environment("MOUNT_TRACE") and int(float(got.t) / DT) % 20 == 0:
			print("      t %.1f p %s yaw %.0f v %.2f off %.2f way %d %s" % [got.t, hb.global_position.snappedf(0.01), rad_to_deg(hb.heading), hb.speed, got.near, hb.comes._way.size() - hb.comes._at if hb.comes != null else -1, hb.refusal])
		if (coasts and hb.speed < 0.01) if old else hb.mode == &"idle":
			break
	got.reach = ValleyMounts._reach(him.global_position, hb)
	got.turned = absf(rad_to_deg(wrapf(hb.heading - him.rotation.y, -PI, PI)))
	got.usec = usec
	him.free()
	hb.free()
	for b in bodies:
		b.free()
	return got


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	root.add_child(b)
	b.global_position = at
	return b


func _gate_come() -> void:
	var reach := MountData.rf("mount_reach_m", 2.4)
	var ways := {"ahead": Vector3(0, 0, 1), "behind": Vector3(0, 0, -1), "his left": Vector3(1, 0, 0), "his right": Vector3(-1, 0, 0)}
	var usec := 0
	for walks: float in [0.0, RigActor.WALK]:
		for m: float in [6.0, 15.0, 40.0]:
			for w: String in ways:
				if OS.has_environment("MOUNT_TRACE"):
					print("== %.0f %s %.1f" % [m, w, walks])
				var from: Vector3 = (ways[w] as Vector3) * m
				var r := await _come("flat", from, atan2(-from.x, -from.z) if m > 10.0 else 1.1, walks)
				usec = maxi(usec, int(r.usec))
				_ok("COME", "%.0f m from %s, he %s" % [m, w, "walks on" if walks > 0.0 else "stands"], float(r.near) >= NEAR_M and float(r.reach) <= reach - 0.4 and float(r.t) < 38.0
					and (float(r.turned) > 145.0 if w == "ahead" and walks == 0.0 else float(r.turned) < 35.0) and (float(r.t) < 10.0 or walks > 0.0 or m > 15.0) and float(r.round) < 1.8, "%.2f m between them at the least, ends %.2f m from him (E reaches %.1f), %.0f degrees off his look, %.1f turns, %.1f s" % [r.near, r.reach, reach, r.turned, r.round, r.t])
	for c: Array in [["flat", true, "between two walls"], ["bank", false, "on a bank with deep water at both sides"], ["ridge", false, "on a ridge"]]:
		for z: float in [12.0, -12.0]:
			var r := await _come(c[0], Vector3(0, 0, z), PI if z > 0.0 else 0.0, 0.0, false, c[1])
			_ok("COME", "%s, from %s: she stops before him" % [c[2], "ahead" if z > 0.0 else "behind"], float(r.near) >= NEAR_M and float(r.near) < 1.2 and float(r.reach) <= reach and float(r.t) < 20.0,
				"%.2f m between them, E needs %.2f, %.1f s" % [r.near, r.reach, r.t])
	var was := await _come("flat", Vector3(0, 0, 15.0), PI, 0.0, true)
	_ok("COME", "planted: as she came before, she runs into him", float(was.near) < 0.0, "%.2f m" % was.near)
	print("      the dearest tick of a whistle %d us" % usec)


func _settle(hs: HorseBody, n: int) -> void:
	for _i in n:
		hs.tick(DT)
		await physics_frame


func _drive(hb: HorseBody, secs: float, dir: Vector3, sprint := false, collect := false) -> void:
	for _i in int(round(secs / DT)):
		hb._step(dir, sprint, collect, DT, true)


## A hill in steps of half a metre, as the country's ground is: she gallops up it as straight and as fast as if it were smooth.
func _gate_steps() -> void:
	var X := Vector3(1, 0, 0)
	var got: Array[Vector2] = []                # how far she comes in six seconds, and how far aside
	for how: String in ["smooth", "stepped", "level"]:
		var steps: Array[StaticBody3D] = []
		if how != "smooth":
			var run := 0.5 / tan(deg_to_rad(20.0))
			for i in 60:                          # (its top is where the ground is at the middle of the step)
				var top := 0.5 * float(i) + 0.25
				steps.append(_wall(Vector3(10.0 + run * (float(i) + 0.5), top - 1.0, 0.0), Vector3(run, 2.0, 60.0)))
		var hb := _horse("hill20")
		hb.along_ground = how != "level"
		await physics_frame
		await physics_frame
		var aside := 0.0
		for i in roundi(6.0 / DT):
			hb._step(X, true, false, DT, true)
			aside = maxf(aside, absf(hb.global_position.z))
		got.append(Vector2(hb.global_position.x, aside))
		hb.free()
		for s: StaticBody3D in steps:
			s.free()
	_ok("WALL", "up a hill of half-metre steps she gallops as up a smooth one, straight on", absf(got[1].x - got[0].x) < 1.0 and got[1].y < 0.1, "%.1f m and %.1f m, %.2f m aside" % [got[1].x, got[0].x, got[1].y])
	_ok("WALL", "planted: looking level she takes the steps for walls", got[2].x < got[0].x - 3.0 or got[2].y > 0.5, "%.1f m, %.2f m aside" % [got[2].x, got[2].y])


## A yard open toward her, him behind its far wall: she runs in and has to come out again to get to him.
func _gate_dead_end() -> void:
	var walls: Array[StaticBody3D] = [_wall(Vector3(20.0, 1.0, 0.0), Vector3(0.4, 2.0, 20.0)), _wall(Vector3(12.0, 1.0, 10.0), Vector3(16.0, 2.0, 0.4)),
		_wall(Vector3(12.0, 1.0, -10.0), Vector3(16.0, 2.0, 0.4))]
	var got := {}
	for look: bool in [true, false]:
		HorseComes.seeks = look
		var hb := _horse("flat")
		await physics_frame
		await physics_frame
		var him := Vector3(32.0, 0.0, 0.0)
		hb.call_to(him)
		var t := 0.0
		while hb.mode == &"called" and t < 95.0:
			hb.tick(DT)
			t += DT
		got[look] = [t, Vector2(hb.global_position.x - him.x, hb.global_position.z).length(), hb.global_position]
		hb.free()
	HorseComes.seeks = true
	for w: StaticBody3D in walls:
		w.free()
	_ok("CALL", "called over a yard with one open side, she comes out of it and round", float(got[true][1]) < 4.0 and float(got[true][0]) < 45.0, "%.1f s, %.1f m from him" % got[true].slice(0, 2))
	_ok("CALL", "planted: without her search she ends in the yard", float(got[false][1]) > 8.0, "%.1f s, %.1f m from him, at %s" % got[false])


func _gate_wall() -> void:
	var X := Vector3(1, 0, 0)
	for speeds: Array in [[false, "at the trot"], [true, "at the gallop"]]:
		var post := _wall(Vector3(40.0, 1.0, 0.03), Vector3(0.25, 2.0, 0.25))
		var hb := _horse("flat")
		await physics_frame
		await physics_frame
		var near := INF
		var low := INF
		for i in roundi(12.0 / DT):
			hb._step(X, speeds[0], false, DT, true)
			near = minf(near, Vector2(hb.global_position.x - 40.0, hb.global_position.z).length())
			if hb.global_position.x > 30.0 and hb.global_position.x < 40.0:
				low = minf(low, hb.speed)
		_ok("WALL", "a post in her way %s: she goes past it by herself, and does not stop for it" % speeds[1], hb.global_position.x > 50.0 and near > 0.45 and low > 3.0 and absf(hb.global_position.z) < 8.0,
			"%.1f m on, %.2f m from it at the nearest, slowest %.1f m/s" % [hb.global_position.x, near, low])
		hb.free()
		post.free()
	# A post with a fence beside it, a gap between that she does not fit: round the free side, never through.
	var post2 := _wall(Vector3(12.0, 1.0, 0.0), Vector3(0.25, 2.0, 0.25))
	var rail := _wall(Vector3(12.0, 1.0, 4.9), Vector3(0.25, 2.0, 8.0))
	for first: float in [-1.0, 1.0]:
		var g := _horse("flat")
		g._past_side = first
		await physics_frame
		await physics_frame
		var at_z := INF
		for i in roundi(8.0 / DT):
			g._step(X, false, false, DT, true)
			if at_z == INF and g.global_position.x >= 12.0:
				at_z = g.global_position.z
		_ok("WALL", "a gap too narrow for her beside the post (first look %s): she takes the free side" % ("to it" if first < 0.0 else "from it"), at_z < -0.4 and at_z > -4.0, "%.2f m to the side as she passes" % at_z)
		g.free()
	rail.free()
	# With the lance down she goes where he steers.
	var sf := SaddleFight.new()
	var man := RigActor.new()
	man.saddle = sf
	var c := _horse("flat")
	c.rider = man
	c.place(Vector3(10.6, 0.0, 0.0), PI * 0.5)
	await physics_frame
	await physics_frame
	var free_way := c._past(c.global_position, X)
	sf.lance_down = 1.0
	_ok("WALL", "with the lance down she never turns off his line", c._past(c.global_position, X) == X and free_way != X, "with it up she goes %.0f degrees aside" % rad_to_deg(free_way.angle_to(X)))
	sf.lance_down = 0.0
	sf.rider = man
	man.fsm = ActionFSM.new(null)
	man.fsm.state = ActionFSM.State.ACTIVE
	_ok("WALL", "nor with a sword's blow in hand", sf.hands_busy() and c._past(c.global_position, X) == X, "hands busy %s" % sf.hands_busy())
	man.fsm.state = ActionFSM.State.IDLE
	_ok("WALL", "planted: the blow over, she goes past again", not sf.hands_busy() and c._past(c.global_position, X) != X)
	c.rider = null
	c.free()
	man.free()
	post2.free()
	var house := _wall(Vector3(64.0, 2.0, 0.0), Vector3(8.0, 4.0, 12.0))
	for look: bool in [true, false]:
		var hb := _horse("flat")
		await physics_frame
		await physics_frame
		var worst := 0.0
		var top := 0.0
		for i in roundi(9.0 / DT):
			var was := hb.speed
			# Planted: she looks no farther than her chest, as before.
			hb.sees_walls = look
			hb._step(X, true, false, DT, true)
			top = maxf(top, hb.speed)
			worst = maxf(worst, was - hb.speed)
		if look:
			_ok("WALL", "at a house from the gallop she pulls up, no more than a walk's pace gone in a step", top > 9.0 and hb.speed < 0.05 and worst < 1.8 and hb.global_position.x > 56.0,
				"from %.1f m/s, %.2f m/s in the hardest step, stands %.1f m from it" % [top, worst, 60.0 - hb.global_position.x])
		else:
			_ok("WALL", "planted: as she did it before, the whole gallop is gone in one", worst > 6.0, "%.2f m/s" % worst)
		hb.free()
	house.free()
	# Round a corner at the gallop, and there is a wall across her way: she meets it no later for looking ahead at every third tick only.
	var corner := _wall(Vector3(20.0, 2.0, 6.5), Vector3(32.0, 4.0, 8.0))            # (it hides the wall until she is round it)
	for across: float in [14.0, 17.0, 20.0]:
		var end := _wall(Vector3(48.0, 2.0, across), Vector3(24.0, 4.0, 0.5))
		var stood := {}
		for run: Array in [["each", false, 0], ["a", true, 0], ["b", true, 1], ["c", true, 2]]:
			var hb := _horse("flat")
			hb.spares_looks = run[1]
			hb._look_n = run[2]
			await physics_frame
			await physics_frame
			var hard := 0.0
			var quick := 0.0
			for i in roundi(11.0 / DT):
				var was := hb.speed
				hb._step(X if hb.global_position.x < 36.0 else Vector3(0, 0, 1), true, false, DT, true)
				quick = maxf(quick, was)
				hard = maxf(hard, was - hb.speed)
			stood[run[0]] = [across - 0.25 - hb.global_position.z, hard, quick, hb.speed]
			hb.free()
		var each: Array = stood["each"]
		var worse := ""
		for k: String in ["a", "b", "c"]:
			var s: Array = stood[k]
			if float(s[0]) < float(each[0]) - 0.02 or float(s[1]) > float(each[1]) + 0.05:
				worse += " %s" % k
		_ok("WALL", "a wall %.0f m round the corner, from the gallop: she meets it no later than looking at every tick" % across, worse == "" and float(each[2]) > 9.0 and float(each[3]) < 0.05,
			"every tick: %.2f m from it, %.2f m/s in the hardest step, %.1f at the most; every third: %s%s" % [each[0], each[1], each[2], [stood["a"], stood["b"], stood["c"]].map(func(s: Array) -> String: return "%.2f m, %.2f m/s" % [s[0], s[1]]), worse])
		end.free()
	corner.free()
	var side := _wall(Vector3(60.0, 2.0, 1.6), Vector3(100.0, 4.0, 0.4))
	var hb := _horse("flat")
	await physics_frame
	await physics_frame
	_drive(hb, 5.0, X, true)
	_ok("WALL", "along a wall she gallops as in the open", hb.speed > MountData.gait_speed(&"gallop") - 0.05, "%.2f m/s" % hb.speed)
	hb.free()
	side.free()


## A wall 12 m wide and 4 high, its face at x = 40, as the world's own builders make it.
func _drawn_wall(kind: String) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	var faces := PackedVector3Array()
	if kind == "house":
		var v := VoxelVolume.new()
		v.create(Vector3i(24, 66, 194))
		VoxelPalette.new(&"people").apply_to(v)
		v.fill_box(Vector3i(1, 1, 1), Vector3i(16, 64, 192), 1)
		faces = v.build_collision(Vector2i.ZERO, Vector2i(24, 194), 1.0 / 16.0, Vector3(40.0 * 16.0 - 1.0, -1.0, -6.0 * 16.0))      # (the offset counts in voxels)
	else:
		VoxelOverworld._box_faces(faces, Vector3(40.0, 0.0, -6.0), Vector3(40.5, 4.0, 6.0))
	RigWorld.add_collision(n, faces)
	return n


func _gate_drawn() -> void:
	var X := Vector3(1, 0, 0)
	for kind: String in ["house", "fence"]:
		for how: String in ["trot", "gallop", "called", "planted"]:
			var wall := _drawn_wall(kind)
			var hb := _horse("flat")
			hb.place(Vector3(20.0 if how != "called" else 30.0, 0.0, 0.0), PI * 0.5)
			if how == "planted":
				hb._ray = PhysicsRayQueryParameters3D.new()
				hb._ray.collision_mask = 1
				hb._ray.hit_back_faces = false
			await physics_frame
			await physics_frame
			if how == "called":
				hb.call_to(Vector3(46.0, 0.0, 0.0))
			var inside := 0
			var top := 0.0
			for i in roundi(9.0 / DT):
				if how == "called":
					hb.tick(DT)
				else:
					hb._step(X, how != "trot", false, DT, true)
				top = maxf(top, hb.speed)
				var at := hb.global_position
				# (her chest is 0.9 m before her middle: nearer than 0.9 she has it in the wall)
				inside += int(at.x > 39.15 and at.x < 41.0 and absf(at.z) < 5.8)
			var tells := "%d ticks in it, at (%.1f, %.1f), %.1f m/s at the most" % [inside, hb.global_position.x, hb.global_position.z, top]
			if how == "planted":
				if kind == "house":
					_ok("DRAWN", "planted: a ray that sees front faces only takes her through the house's wall", inside > 0, tells)
			else:
				_ok("DRAWN", "a %s's wall as the game builds it, %s: she never goes through it" % [kind, "called" if how == "called" else "at the " + how], inside == 0 and top > 2.0, tells)
			hb.free()
			wall.free()


func _gate_hips() -> void:
	var hb := _horse("flat")
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(root, Vector3.ZERO, 0.0, mat, mat, RigParts.villager(), &"", 7001)
	a.standalone = false
	hb.rider = a
	var off := func() -> float:
		var par := (a.rig.bones[&"hips"] as Node3D).get_parent() as Node3D
		return absf((par.global_transform * (a.rig.rest[&"hips"] as Vector3)).y - hb.seat_world().y)
	a.rig.position.y = 0.2                      # just up a step
	hb._place_rider()
	a.rig.position.y = 0.0
	hb._place_rider()
	var step: float = off.call()
	a.rig.scale *= 1.12
	hb._place_rider()
	var tall: float = off.call()
	_ok("HIPS", "off a step into the saddle, and made taller: his hips are on her seat", step < 0.002 and tall < 0.002, "%.3f and %.3f m off it" % [step, tall])
	hb.rider = null
	hb.free()
	a.free()


func _run() -> void:
	print("== prod-mount: the horse's ride ==")
	if OS.has_environment("COME_ONLY"):
		await _gate_come()
		quit(_failed)
		return
	_gate_hips()
	await _gate_drawn()
	if OS.has_environment("DRAWN_ONLY"):
		quit(_failed)
		return
	await _gate_wall()
	await _gate_dead_end()
	await _gate_steps()
	if OS.has_environment("WALL_ONLY"):
		quit(_failed)
		return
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
	# The same direction by the forward key, the view turned round: she comes about and trots off that way.
	for i in roundi(6.0 / DT):
		hb._step(-X, false, false, DT, true, true)
	_ok("GAIT", "forward behind her turns her round, never backs her", hb.speed > MountData.gait_speed(&"trot") - 0.05 and hb.forward().dot(-X) > 0.98,
		"%.2f m/s, %.2f of the way round" % [hb.speed, hb.forward().dot(-X)])
	hb.queue_free()

	# ---- STAMINA
	hb = _horse("flat")
	_drive(hb, 3.0, X, true)              # into the gallop
	var s0 := hb.stamina
	_drive(hb, 5.0, X, true)
	var gallop_drain := (s0 - hb.stamina) / 5.0
	_ok("STAMINA", "the gallop drains at its rate", absf(gallop_drain - float(MountData.gait(&"gallop")["drain"])) < 0.2, "%.2f/s (data %.1f)" % [gallop_drain, float(MountData.gait(&"gallop")["drain"])])
	var blown_at := -1.0
	for i in 3000:
		hb._step(X, true, false, DT, true)
	_ok("STAMINA", "galloped out she canters on by herself, at the wind the data keeps for it", hb.winded and not hb.blown and hb.gait == &"canter" and absf(hb.stamina - MountData.rf("winded_at", 30.0)) < 12.0, "%s, stamina %.1f" % [hb.gait, hb.stamina])
	var wind := hb.stamina
	_drive(hb, 600.0, X, true)
	_ok("STAMINA", "sprint held, she holds that canter: ten minutes on she is not blown and no slower", not hb.blown and hb.gait == &"canter" and hb.speed > MountData.gait_speed(&"canter") - 0.05 and hb.stamina >= wind - 0.1,
		"%s %.2f m/s, stamina %.1f" % [hb.gait, hb.speed, hb.stamina])
	hb._step(X, false, false, DT, true)
	for i in 3000:
		if hb.blown:
			break
		blown_at = float(i) * DT
		hb._step(X, true, false, DT, true)
		if i == 120:
			_ok("STAMINA", "pressed afresh at that canter it spurs her into a gallop", hb.gait == &"gallop", "%s %.2f m/s" % [hb.gait, hb.speed])
	_ok("STAMINA", "and spurred out she is blown at 0", hb.blown and hb.stamina <= 0.0 and blown_at > 8.0, "after %.1f s, stamina %.1f" % [blown_at, hb.stamina])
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
	# ---- FOLK: somebody on foot in her way, at the full gallop
	hb.stamina = 100.0
	hb.winded = false
	_drive(hb, 8.0, X, true)
	var full := hb.speed
	var man := hb.global_position.x + 24.0
	var at_him := 99.0
	for _i in 600:
		hb.folk_pace = HorseBody.pace_for(man - hb.global_position.x, 0.0, 1.4)
		if man - hb.global_position.x <= HorseBody.FOLK_NEAR:
			at_him = hb.speed
			break
		hb._step(X, true, false, DT, true)
	_drive(hb, 1.0, X, true)
	var behind := hb.speed
	hb.folk_pace = INF
	_drive(hb, 5.0, X, true)
	_ok("FOLK", "she comes down to a walk before somebody in her way, walks on behind him, and goes on once he is past", full > 10.0 and at_him < 2.3 and behind > 1.2 and hb.speed > 10.0,
		"%.1f, %.1f before him, %.1f behind him, %.1f after" % [full, at_him, behind, hb.speed])
	hb.queue_free()

	# ---- TURN (how she turns; that she slows for a bend is test_horse_gaits' BEND)
	HorseBody.gathers = false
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
		var over := 0.0
		var p0 := hb.global_position
		for _i in 120:                                    # 2 s asking for a steady right turn (0.6 rad off the nose)
			var right := hb.forward().rotated(Vector3.UP, -0.6)
			hb._step(right, sprint, collect, DT, true)
			if g == &"canter":
				hb.sprint_t = 0.0
			peak = maxf(peak, absf(hb.yaw_rate))
			over = maxf(over, absf(hb.yaw_rate) - MountData.turn_rate_at(hb.speed))
		_ok("TURN", "at the %s she turns no faster than her speed allows" % g, over < 0.1, "%.2f rad/s over" % over)
		rates[g] = peak
		var turned := absf(wrapf(hb.heading - y0, -PI, PI))
		radii[g] = hb.global_position.distance_to(p0) / maxf(turned, 0.01)
		hb.queue_free()
	print("    turn rates ", rates, " radii ", radii)
	_ok("TURN", "the turn rate falls with speed", rates[&"walk"] > rates[&"trot"] and rates[&"trot"] > rates[&"canter"] and rates[&"canter"] > rates[&"gallop"], str(rates))
	_ok("TURN", "the gallop turns no faster than its data rate", rates[&"gallop"] <= float(MountData.gait(&"gallop")["turn"]) + 0.15, "%.2f rad/s" % rates[&"gallop"])
	_ok("TURN", "the faster, the wider the turn", radii[&"gallop"] > radii[&"trot"] * 2.0 and radii[&"trot"] > radii[&"walk"], str(radii))
	HorseBody.gathers = true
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

	hb.queue_free()
	await _gate_come()

	# ---- PERF
	hb = _horse("rolling")
	var t0 := Time.get_ticks_usec()
	hb.mode = &"idle"
	for _i in 2000:
		hb._step(X, true, false, DT, true)
	var per := float(Time.get_ticks_usec() - t0) / 2000.0
	_ok("PERF", "a ridden tick costs under 100 us", per < 100.0, "%.1f us" % per)
	hb.queue_free()
	_gate_beats()
	await _gate_solid()
	await process_frame
	await process_frame
	_ok("ORPHANS", "no orphan nodes", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
