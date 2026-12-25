extends SceneTree
## A body in the water lies and strokes (SwimPose, RigAnimator._swim_layer, RigActor._stroke).
##   SP1  under way his trunk lies: no tick at more than UNDER_WAY m/s with it steeper than LEAST_LIE, breast stroke, crawl and plate
##   SP2  still, he is upright and his face is out of the water
##   SP3  the hand is ahead of his head and at the water's face the very tick the stroke is told (RigActor.stroked)
##   SP4  under water his trunk points where he goes, down and level
##   SP5  no limb jumps: from standing on the shore through wading and swimming, no hand, foot or head goes further in a tick than MOST_M
##   SP6  his hands are empty in the water, and he has his weapon again on land
##   SP7  the stroke is felt: the speed rises and falls with it, about the same mean as before; the crawl costs wind
##   SP8  nobody pays for it who is dry
##   SP10 one the encounter carries (follower, foe) swims with the same stroke, no faster than a body can, and walks out again
##   SP11 no shoulder leaves its socket by more than SOCKET (test_shoulder_attach has the same gate over the weapons)
##   SP9  planted: without the pose SP1's own measure finds an upright man
##   godot --headless --path game --script res://surfaces/tests/test_swim_pose.gd

const DT := 1.0 / 60.0
const WATER := 6.0
const UNDER_WAY := 1.4
const LEAST_LIE := 42.0
const MOST_M := 0.14

const SOCKET := 0.1          # m, 1.6 voxels

var _fails := 0
var _root3: Node3D
var _swim: SwimController
var _ids := 7700
var _told: Array[Vector3] = []
var _slip := 0.0
var _was_at := Vector3.ZERO
var _was_yaw := 0.0
var _slip_at := ""


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_fails += 0 if c else 1


func _box(lo: Vector3, hi: Vector3, tilt := 0.0) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = hi - lo
	s.shape = x
	b.add_child(s)
	_root3.add_child(b)
	b.global_position = (lo + hi) * 0.5
	b.rotation.z = tilt


func _man(at: Vector3, kg := 0.0) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, at, PI * 0.5, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.set_swim_controller(_swim)
	_swim.step_actor(SwimController.actor_key(a.slot, a.actor_id), a, Vector3.ZERO, 0.0, false, 0.0)
	(_swim._npc_states[SwimController.actor_key(a.slot, a.actor_id)] as Dictionary)["armour_mass_kg"] = kg
	a.face_yaw = PI * 0.5
	return a


const LOWER := 0.05


## How low and how high his head's joint rides in five seconds, treading water in this state (two seconds to come to it).
func _afloat(a: RigActor, state: StringName) -> Vector2:
	var out := Vector2(99.0, -99.0)
	var st := _swim._npc_states[SwimController.actor_key(a.slot, a.actor_id)] as Dictionary
	for i in 420:
		a.vitals.stamina = 2.0 if state != &"" else a.vitals.max_stamina
		st["breath"] = 0.5 if state == &"drown" else 100.0
		await _tick(a)
		if i > 120:
			var y := (a.rig.bones[&"head"] as Node3D).global_position.y - WATER
			out = Vector2(minf(out.x, y), maxf(out.y, y))
	return out


## How far his trunk lies from upright, degrees.
func _lie(a: RigActor) -> float:
	return rad_to_deg((a.rig.bones[&"torso"] as Node3D).global_transform.basis.y.normalized().angle_to(Vector3.UP))


func _tick(a: RigActor) -> void:
	a.tick(DT)
	for b: StringName in [&"upper_arm_l", &"upper_arm_r"]:
		var off := ((a.rig.bones[b] as Node3D).position - (a.rig.rest[b] as Vector3)).length()
		if off > _slip:
			_slip = off
			_slip_at = "%s, %s, way %s, %s" % [b, "swimming" if a.is_swimming else "ashore", a.move_dir.snappedf(0.1), "the crawl" if a.sprint else "no haste"]
	await physics_frame


func _way(a: RigActor, secs: float, sprint := false) -> Dictionary:
	a.move_dir = Vector3(1, 0, 0)
	a.sprint = sprint
	var steep := 999.0
	var fast := 0
	var lo := 99.0
	var hi := 0.0
	var sum := 0.0
	var n := 0
	for i in int(secs * 60.0):
		(_swim._npc_states[SwimController.actor_key(a.slot, a.actor_id)] as Dictionary)["breath"] = 100.0      # (his stroke is asked about: in plate he goes under, and choking he has none)
		await _tick(a)
		var v := Vector2(a.velocity.x, a.velocity.z).length()
		if i > 75:                                     # (he has had a second to lie down in)
			lo = minf(lo, v)
			hi = maxf(hi, v)
			sum += v
			n += 1
			if v > UNDER_WAY:
				fast += 1
				steep = minf(steep, _lie(a))
	return {steep = steep, fast = fast, lo = lo, hi = hi, mean = sum / maxf(n, 1)}


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_swim = SwimController.new(func(p: Vector3) -> float: return WATER if p.x > -12.0 else -INF)
	_box(Vector3(-60, -1, -60), Vector3(200, 0, 60))
	await physics_frame
	for row: Array in [["breast stroke", 0.0, false], ["crawl", 0.0, true], ["plate", 45.0, false]]:
		var a := _man(Vector3(0, WATER - 1.07, 0), row[1])
		if row[1] > 0.0:
			a.swim_vertical = 0.6                       # (he works to stay up)
		var wind := a.vitals.stamina
		var w := await _way(a, 4.0, row[2])
		_ok("SP1", w.fast > 40 and w.steep > LEAST_LIE, "%s: %d ticks under way, the steepest %.0f degrees from upright, %.2f m/s" % [row[0], w.fast, w.steep, w.mean])
		if row[0] == "breast stroke":
			_ok("SP7", w.hi / maxf(w.lo, 0.01) > 1.15 and w.mean > 1.75 and w.mean < 2.3, "%.2f to %.2f m/s with the stroke, %.2f at the mean" % [w.lo, w.hi, w.mean])
			_ok("SP7", a.vitals.stamina >= wind - 0.01, "the breast stroke costs no wind")
		if row[2]:
			_ok("SP7", a.vitals.stamina < wind - 10.0, "four seconds of the crawl cost %.0f wind" % (wind - a.vitals.stamina))
		a.queue_free()

	var still := _man(Vector3(0, WATER - 1.07, 10))
	var worst := 0.0
	var face := 99.0
	for i in 240:
		await _tick(still)
		if i > 60:
			worst = maxf(worst, _lie(still))
			face = minf(face, (still.rig.bones[&"head"] as Node3D).global_position.y - WATER)
	_ok("SP2", worst < 25.0 and face > 0.02, "still, %.0f degrees from upright at most, the head's joint %.2f m over the water at least" % [worst, face])
	# Out of wind he is seen to be: lower in the water than when he is fresh, yet his head comes up each time (what comes
	# after it is SP14). Planted: a fresh one measured the same way passes for neither.
	var fresh := await _afloat(still, &"")
	var tired := await _afloat(still, &"spent")
	_ok("SP12", tired.x < fresh.x - LOWER and tired.y > 0.0, "the head's joint over the water, lowest and highest: fresh %.2f %.2f, tired %.2f %.2f" % [fresh.x, fresh.y, tired.x, tired.y])
	var again := await _afloat(still, &"")
	_ok("SP12", again.x > fresh.x - LOWER, "planted, rested again he is not taken for tired (%.2f)" % again.x)

	for kg: float in [0.0, 45.0]:
		var gone_under := _man(Vector3(0, WATER - 1.07, 22 + kg * 0.1), kg)
		for i in 30:
			await _tick(gone_under)
		gone_under.vitals.hp = 0.0
		gone_under._fall({"attacker": null, "family": &"water", "kind": &"environment", "dtype": "crush", "zone": &"torso"}, Vector3.ZERO, 0)
		var y0 := gone_under.global_position.y
		for i in 120:
			await _tick(gone_under)
		var fell := y0 - gone_under.global_position.y
		_ok("SP13", gone_under.is_down() and fell > (0.35 if kg == 0.0 else 1.2) and fell < 3.0 and _lie(gone_under) > 50.0 and gone_under.anim.swim_w > 0.9 and gone_under.anim.topple == 0.0,
			"the water has him, %.0f kg: two seconds later he is %.2f m deeper, face down %.0f degrees" % [kg, fell, _lie(gone_under)])
		gone_under.queue_free()

	for fast: bool in [false, true]:
		_told.clear()
		still.stroked.connect(func(at: Vector3, _k: float) -> void: _told.append(at))
		still.move_dir = Vector3(1, 0, 0)
		still.sprint = fast
		still.vitals.stamina = 100.0
		var seen := 0
		var behind := 99.0
		var off := 0.0
		for i in 260:
			_told.clear()
			await _tick(still)
			if i < 90 or _told.is_empty():
				continue
			seen += 1
			var head := (still.rig.bones[&"head"] as Node3D).global_position
			var best := Vector3.INF
			for h: StringName in [&"hand_l", &"hand_r"]:
				var p := (still.rig.bones[h] as Node3D).global_position
				if best == Vector3.INF or p.x > best.x:
					best = p
			behind = minf(behind, best.x - head.x)
			off = maxf(off, absf(best.y - WATER))
		_ok("SP3", seen >= 2 and behind > 0.02 and off < 0.3, "%s: %d strokes told, the hand %.2f m ahead of the head at least, %.2f m from the water's face at most" % ["crawl" if fast else "breast stroke", seen, behind, off])
		for c: Dictionary in still.stroked.get_connections():
			still.stroked.disconnect(c.callable)
	still.sprint = false

	for v: float in [-1.0, 0.0]:
		still.swim_vertical = v
		var off_way := 0.0
		for i in 100:
			if v == 0.0:                               # held at his depth, going level
				still.global_position.y = minf(still.global_position.y, WATER - 3.0)
				still.velocity.y = 0.0
			await _tick(still)
			if i > 70 and still.global_position.y > 0.4:
				var up := (still.rig.bones[&"torso"] as Node3D).global_transform.basis.y
				off_way = maxf(off_way, rad_to_deg(up.angle_to(Vector3(still.velocity.x, still.velocity.y if v < 0.0 else 0.0, 0.0))))
		_ok("SP4", off_way < 40.0, "%s: his trunk %.0f degrees from his way at most" % ["diving" if v < 0.0 else "level under water", off_way])
	still.queue_free()

	# From the shore down a slope into the depth and back out of it.
	_box(Vector3(-60, 2.0, 20), Vector3(-10, 6.6, 40))
	_box(Vector3(-16, 3.2, 20), Vector3(8, 4.2, 40), -0.32)
	var a := _man(Vector3(-13.0, 6.65, 30))
	_ok("SP8", a.anim.swim_w == 0.0, "dry, the water's part of him is asleep")
	var was := {}
	var most := 0.0
	var where := ""
	var wet := false
	var bare := false
	for i in 900:
		a.move_dir = Vector3(1.0 if i < 380 else -1.0, 0, 0)
		a.face_yaw = PI * 0.5 if i < 380 else -PI * 0.5
		await _tick(a)
		wet = wet or a.is_swimming
		if a.is_swimming and a.anim.swim_w > 0.95 and i > 200 and not a.rig.stowed:
			bare = true
		for b: StringName in [&"hand_l", &"hand_r", &"foot_l", &"foot_r", &"head"]:
			# (as he is seen: a step up is one jump of his body, which RigActor.step_smooth takes back out of what is drawn)
			var p := (a.rig.bones[b] as Node3D).global_position - a.velocity * DT
			if was.has(b) and i > 5 and p.distance_to(was[b]) > most:
				most = p.distance_to(was[b])
				where = "%s at tick %d, swimming %s, wet %s, on floor %s, x %.1f, his own way %.2f m, turned %.0f degrees" % [b, i, a.is_swimming, a.in_water, a.is_on_floor(), a.global_position.x, a.global_position.distance_to(_was_at), rad_to_deg(absf(angle_difference(_was_yaw, a.rotation.y)))]
			was[b] = (a.rig.bones[b] as Node3D).global_position
		if OS.has_environment("SP_TRACE") and i > 740 and i < 790:
			var fl := a.global_transform.affine_inverse() * (a.rig.bones[&"foot_l"] as Node3D).global_position
			var fr := a.global_transform.affine_inverse() * (a.rig.bones[&"foot_r"] as Node3D).global_position
			print("TR %d l %s r %s y %.2f v %s floor %s step %.3f climb %s land %.2f leg_w %.2f up %.2f swim_w %.2f" % [i, fl.snappedf(0.001), fr.snappedf(0.001), a.global_position.y, a.velocity.snappedf(0.01), a.is_on_floor(), a.step_smooth, a.climbing(), a.anim.land_t, a.anim.leg_w, a.anim._swim_up, a.anim.swim_w])
		_was_at = a.global_position
		_was_yaw = a.rotation.y
	_ok("SP5", wet and most < MOST_M, "shore, wading, swimming and back: the furthest in a tick %.3f m (%s)" % [most, where])
	_ok("SP6", wet and not bare and not a.rig.stowed and not a.is_swimming, "no weapon in his hand in the water, and it is there again on land (x %.1f, y %.1f)" % [a.global_position.x, a.global_position.y])
	a.queue_free()

	var e := EncounterActor.new()
	root.add_child(e)
	e.setup_fighter(RigParts.villager(), ResourceLoader.load("res://rig/styles/default.tres") as RigStyle, "arming_sword", "steel", "", 7990)
	e.water_at = func(p: Vector3) -> float: return WATER if p.x > 3.0 and p.x < 14.0 else -INF
	var at := Vector3(0.0, WATER + 0.1, 0.0)
	e.place(at, PI * 0.5)
	var best := 0.0
	var steepest := 999.0
	var swam := 0
	for i in 720:
		var to := e.global_position + Vector3(4.0 * DT, 0.0, 0.0)
		to.y = WATER - 4.0 if to.x > 3.5 and to.x < 13.5 else WATER + 0.1
		to = e.afloat(to, DT)
		if e.is_swimming:
			swam += 1
			best = maxf(best, to.x - e.global_position.x)
			if swam > 90 and e.global_position.x < 13.0:
				steepest = minf(steepest, _lie(e))
		e.place(to, PI * 0.5)
		e.encounter_tick(DT)
		if e.global_position.x > 20.0:
			break
	_ok("SP10", swam > 200 and best / DT < 5.0 and steepest > LEAST_LIE and not e.is_swimming and absf(e.global_position.y - WATER - 0.1) < 0.05 and e.anim.swim_w < 0.05,
		"carried over water he swims %d ticks, %.1f m/s at most, %.0f degrees from upright at least, and ends on land at %.2f" % [swam, best / DT, steepest, e.global_position.y - WATER])
	e.queue_free()

	# A player whose wind is gone goes under and comes up, deeper and slower each time, and then sinks. One who has wind does not,
	# and one who lacked only air is over it again once he is up.
	for row: Array in [["out of wind", 0.0, true], ["out of wind, in mail", 14.0, true], ["planted, with wind left", 0.0, false]]:
		var b := _man(Vector3(0, WATER - 1.07, -20))
		b.slot = 1
		_swim.ensure_slot(1)
		(_swim._states[1] as Dictionary)["fight"] = 0.0
		_swim.set_armour_mass(1, row[1])
		var ups: Array[float] = []                # each time under and up: when it began, how high his head came and how deep it went
		var highs: Array[float] = []
		var lows: Array[float] = []
		var gone_at := INF
		var deepest := 0.0
		for i in 1200:
			b.vitals.stamina = 0.0 if row[2] else 60.0
			b.vitals.winded = 0.0
			await _tick(b)
			var y := (b.rig.bones[&"head"] as Node3D).global_position.y - WATER
			if gone_at == INF and _swim.fight_of(1) > 0.0:
				var n := int(float((_swim._states[1] as Dictionary)["lunge"]))
				if n >= ups.size() + 1:
					ups.append(float(i) * DT)
					highs.append(-9.0)
					lows.append(9.0)
				if n > 0:
					highs[-1] = maxf(highs[-1], y)
					lows[-1] = minf(lows[-1], y)
			if gone_at == INF and _swim.fight_of(1) >= 1.0:
				gone_at = float(i) * DT
			if gone_at < INF:
				deepest = minf(deepest, y)
		if row[2]:
			_ok("SP14", gone_at > 5.0 and gone_at < 14.0 and ups.size() >= 3 and ups[-1] - ups[-2] > (ups[1] - ups[0]) * 1.1 and highs[0] > -0.12 and highs[-2] > -0.3 and lows[-2] < lows[0] - 0.08 and lows[-2] < tired.x - LOWER and deepest < -1.0,
				"%s: gone after %.1f s; each time from %s s, his head's joint up to %s and down to %s; then down to %.2f" % [row[0], gone_at, ups.map(func(v: float) -> String: return "%.1f" % v), highs.map(func(v: float) -> String: return "%.2f" % v), lows.map(func(v: float) -> String: return "%.2f" % v), deepest])
		else:
			_ok("SP14", gone_at == INF and _swim.fight_of(1) == 0.0, "%s: he swims on (%.2f)" % [row[0], _swim.fight_of(1)])
			var st := _swim._states[1] as Dictionary
			b.global_position.y = WATER - 2.6
			st["breath"] = 0.2
			var most_f := 0.0
			for i in 480:
				b.vitals.stamina = 60.0
				await _tick(b)
				most_f = maxf(most_f, _swim.fight_of(1))
			_ok("SP15", most_f > 0.02 and most_f < 0.7 and _swim.fight_of(1) == 0.0, "out of air under water he fights his way up and is over it (%.2f at most)" % most_f)
		b.queue_free()
	var strokes: Array[float] = []
	for kg: float in [0.0, 5.0, 12.0, 35.0]:
		strokes.append(SwimController.load_of(kg))
	_ok("SP16", strokes[0] == 0.0 and strokes[1] > 0.15 and strokes[2] > strokes[1] + 0.1 and strokes[3] > 0.85, "a sword and shield, leather, plate: %s of a load" % str(strokes))

	_ok("SP11", _slip <= SOCKET, "the furthest a shoulder left its socket %.3f m (%s)" % [_slip, _slip_at])

	var plain := _man(Vector3(0, WATER - 1.07, -10))
	plain.swims_lying = false
	var w := await _way(plain, 3.0)
	_ok("SP9", w.fast > 40 and w.steep < LEAST_LIE, "planted, without the pose: %.0f degrees from upright" % w.steep)

	print("SWIM POSE: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)
