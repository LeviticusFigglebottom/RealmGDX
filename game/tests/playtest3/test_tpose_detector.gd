extends SceneTree
## Playtest 3, A8: people struck in the inn, or beside one who is, stood with their arms thrown out.
## The cause: a guest sits where the bench is. Let go there his body jams on the bench and the table, the engine finds no floor under
## him, and he was given the pose of a fall for as long as it lasted. Now he gets up as anybody does (BenchSeat), and only who
## really falls looks it (RigActor._in_the_air, test_in_the_air).
## Everybody in the Sunken Flagon at once, from his own seat or post:
##   SITS   nothing happens                  STRUCK   a blow each, from the hero
##   BURNT  a jolt that nobody dealt         FIRE     he is called to a fire
##   FELLED struck down where he is, by a light blow; THROWN by a heavy one
## In each, for every one of them, over all ticks:
##   T      never more than two ticks with both upper arms out to the sides, falling and lying dead too
##   AIR    never the pose of a fall in one who has not come down
##   LEAP   he goes nowhere faster than a man in a hurry (a tick on the bench, the next beside it, was the cure of 26 December)
##          (JAMMED: the same blow while every step takes the machine too long, so that each is helped out of a jam he is not in)
##   LIES   (FELLED forward and back, THROWN) at the end he lies: head, hands, knees and feet on the ground, none in it, none in the air
##          and not with both hands away from his sides; not all alike
##   FREE   (STRUCK, FIRE) on his feet he stands clear of bench, table and wall
## STAIR    LEAP, up the inn's stair; planted: the figure is set forward with the body
## PLANT    let go in the bench, by the engine's word (25 December): STRUCK is red
## Then the hero blocks and strikes: neither T nor AIR.
##   godot --headless --fixed-fps 60 --path game --script res://tests/playtest3/test_tpose_detector.gd

const INN_SCENE := "res://scenes/inn/inn_evening.tscn"
const OUT := 0.80               # how far to the side an upper arm points: 53 degrees off his own plumb line
const LYING_OUT := 0.30         # ... of one who lies, shoulder to hand
const LEAP_M := 0.12            # m a tick (7 m/s: flung by a blow he does 4)
const NpcScript := preload("res://scenes/inn/inn_npc.gd")

var passed := 0
var failed := 0
var bubble: Object
var hero: RigActor
var trace := PackedStringArray()    # trace=Npc_Mags,...: how they go down


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, what: String, cond: bool, detail := "") -> void:
	passed += int(cond)
	failed += int(not cond)
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", tag, what, (" -- " + detail) if detail != "" else ""])


## Both upper arms out to their own sides, seen from the trunk.
static func arms_out(a: RigActor) -> bool:
	var t := (a.rig.bones[&"torso"] as Node3D).global_basis.x.normalized()
	for sd: String in ["_l", "_r"]:
		var up := (a.rig.bones[StringName("upper_arm" + sd)] as Node3D).global_position
		var el := (a.rig.bones[StringName("lower_arm" + sd)] as Node3D).global_position
		if (el - up).normalized().dot(t) * (1.0 if sd == "_l" else -1.0) < OUT:
			return false
	return true


## One who lies with both hands away from his own sides: the same cross, on the ground.
static func lying_cross(a: RigActor) -> bool:
	var across := (a.rig.bones[&"torso"] as Node3D).global_basis.x.normalized()
	for sd: String in ["_l", "_r"]:
		var up := (a.rig.bones[StringName("upper_arm" + sd)] as Node3D).global_position
		var hand := (a.rig.bones[StringName("hand" + sd)] as Node3D).global_position
		if (hand - up).normalized().dot(across) * (1.0 if sd == "_l" else -1.0) < LYING_OUT:
			return false
	return true


func _people() -> Array[RigActor]:
	var out: Array[RigActor] = []
	for id: int in bubble.npcs:
		var n: RigActor = bubble.npcs[id]
		if bool(n.call(&"is_present")):
			out.append(n)
	return out


func _back() -> void:
	for n: Variant in _people():
		n.alert = 0.0
		n.fight_t = 0.0
		n.foe = null
		n.bench = null
		n.fire_intent = {}
		n.yielded = false
		if n.is_down():
			n.get_up(1.0)
		n.vitals.hp = n.vitals.max_hp
		n.call(&"place_at_seat", n.seat_pos, n.seat_yaw, n.seat_action, n.standing_post)
	for i in 240:
		await physics_frame
		if i >= 40 and _people().all(func(n: RigActor) -> bool: return n.fsm.state == ActionFSM.State.IDLE):      # (none sits there in the middle of a blow)
			break


func _blow(n: RigActor, by: RigActor, damage: float, heavy := false) -> void:
	n.receive_hit({"attacker": by, "attacker_id": by.actor_id if by != null else 0, "target": n, "target_id": n.actor_id, "zone": &"torso",
		"bone": &"torso", "point": n.global_position + Vector3.UP, "from": hero.global_position, "dir": Vector3.FORWARD,
		"push": n.global_position - hero.global_position, "swing": &"right", "heavy": heavy, "family": &"blade", "kind": &"swing", "style": &"simple",
		"stance": &"press", "from_back": false, "damage": damage, "dtype": "cut", "knock": 2.0, "guard_break": false, "poise": 15.0, "riposte": false,
		"clip_t": 0.5})


func _stuck_in(n: RigActor) -> bool:
	var c := CapsuleShape3D.new()
	c.radius = RigActor.RADIUS - 0.03
	c.height = RigActor.HEIGHT - 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY, n.global_position + Vector3(0.0, 0.2 + c.height * 0.5, 0.0))
	return not n.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _hips(n: RigActor) -> Vector3:
	return (n.rig.bones[&"hips"] as Node3D).global_position


## -> {t, air, leap, stuck: [who and how much]}
func _watch(folk: Array[RigActor], secs: float) -> Dictionary:
	var run := {}
	var bad := {t = {}, air = {}, leap = {}, stuck = {}}
	for n in folk:
		run[n] = {t = 0, air = 0, at = _hips(n), was = n.global_position, high = n.global_position.y, wedge = int(n.get("wedge_resets")) if n != hero else 0}
	for i in roundi(secs * 60.0):
		await physics_frame
		for n in folk:
			var r: Dictionary = run[n]
			var p := n.global_position
			var who := "%s (%s, state %d)" % [n.name, n.get(&"mode"), n.fsm.state]
			r.t = int(r.t) + 1 if arms_out(n) else 0
			if n.is_on_floor():
				r.high = p.y
			var falls := float(r.high) - p.y > 0.1
			r.air = int(r.air) + 1 if n.anim.air_w > 0.25 and not falls and not n.is_down() else 0
			for k: String in ["t", "air"]:
				if int(r[k]) > 2:
					bad[k][who] = maxi(int(bad[k].get(who, 0)), int(r[k]))
			var h := _hips(n)                  # (what one sees: a step he climbs is eased for the figure, not for the body)
			var went := h.distance_to(r.at as Vector3)
			if String(n.name) in trace and n.is_down() and (i % 6 == 0 or i > 38 and i < 48) or String(n.name) in trace and n.is_down() and went > 0.09:
				print("      %s %d: went %.2f hips %s body %s topple %.2f v %.2f dir %s root %s fig %s sit %s at %s drop %s body %s yaw %.2f" % [n.name, i, went, (h - p).snappedf(0.01), p.snappedf(0.01), n.anim.topple, n.anim.topple_v, n.anim.topple_dir.snappedf(0.01), (n.rig.bones[&"torso"] as Node3D).global_basis.y.snappedf(0.1), n.rig.position.snappedf(0.01), n.sitting,
					(n.rig.bones[&"hips"] as Node3D).position.snappedf(0.01), (n.anim._last.get(&"hips_offset", Vector3.ZERO) as Vector3).snappedf(0.01), n.rig._body.transform.origin.snappedf(0.01), n.global_rotation.y])
			if went > LEAP_M:
				bad.leap["%s, tick %d" % [who, i]] = "%.2f, the body itself %.2f, at %s, bench %s, wedged %s" % [went, p.distance_to(r.was as Vector3), p.snappedf(0.01), n.bench != null, n != hero and int(n.get("wedge_resets")) > int(r.wedge)]
			r.at = h
			r.was = p
	for n in folk:
		if not n.is_down() and n != hero and n.sitting == &"" and not bool(n.get(&"standing_post")) and _stuck_in(n):
			bad.stuck["%s (%s)" % [n.name, n.get(&"mode")]] = n.global_position.snappedf(0.01)
	return bad


const LIES_IN := Vector2(-0.12, 0.42)       # m over his ground: a joint of one who lies
const LYING := [&"head", &"torso", &"hand_l", &"hand_r", &"lower_leg_l", &"lower_leg_r", &"foot_l", &"foot_r"]


## How high over his own ground the highest ankle is of those who lie on their backs (the joint is a heel's height, 0.06 m, up).
func _ankles(folk: Array) -> float:
	var most := 0.0
	for n: RigActor in folk:
		if (n.rig.bones[&"hips"] as Node3D).global_basis.z.y > 0.7:
			for f: StringName in [&"foot_l", &"foot_r"]:
				most = maxf(most, (n.rig.bones[f] as Node3D).global_position.y - n.global_position.y)
	return most


## Who does not lie as the dead lie: {who: the joints that are in the ground or in the air}.
func _not_lying(folk: Array[RigActor]) -> Dictionary:
	var out := {}
	var most := Vector2(INF, -INF)
	for n in folk:
		for b: StringName in LYING:
			var up := (n.rig.bones[b] as Node3D).global_position.y - n.global_position.y
			most = Vector2(minf(most.x, up), maxf(most.y, up))
			if up < LIES_IN.x or up > LIES_IN.y:
				out[n.name] = "%s %s %.2f" % [out.get(n.name, ""), b, up]
		if lying_cross(n):
			out[n.name] = "%s like a cross" % out.get(n.name, "")
	print("      (their joints are %.2f to %.2f m over the ground)" % [most.x, most.y])
	return out


func _rows(tag: String, n: int, bad: Dictionary, free := false) -> void:
	_ok(tag, "T: %d people, no arms out to both sides" % n, (bad.t as Dictionary).is_empty(), str(bad.t))
	_ok(tag, "AIR: nobody who stands has the pose of a fall", (bad.air as Dictionary).is_empty(), str(bad.air))
	_ok(tag, "LEAP: nobody is somewhere else in the next tick", (bad.leap as Dictionary).is_empty(), str(bad.leap))
	if free:
		_ok(tag, "FREE: on their feet they stand clear of the furniture", (bad.stuck as Dictionary).is_empty(), str(bad.stuck))


func _run() -> void:
	print("== playtest 3, A8: arms thrown out ==")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("trace="):
			trace = arg.trim_prefix("trace=").split(",")
	var inn := (load(INN_SCENE) as PackedScene).instantiate()
	inn.set("local_slot", 0)
	inn.set("local_name", "TPoseTester")
	inn.set("staged_build", false)
	root.add_child(inn)
	for _i in 600:
		await physics_frame
		if inn.get("pc") != null and inn.get("bubble") != null and inn.get("world_hud") != null:
			break
	for _i in 30:
		await physics_frame
	bubble = inn.get("bubble")
	hero = (inn.get("pc") as PlayerController).actor
	var folk := _people()
	var sit := 0
	var hemmed := []
	for n: Variant in folk:
		if n.sitting != &"":
			sit += 1
			if BenchSeat.seated(n, n.seat_pos, n.seat_yaw)._spots(n, Vector3.ZERO).is_empty():
				hemmed.append(n.name)
	_ok("BOOT", "the inn is open, somebody is in it", folk.size() >= 4 and sit >= 2, "%d people, %d sit, hemmed in: %s" % [folk.size(), sit, hemmed])
	_rows("SITS", folk.size(), await _watch(folk, 1.0))
	for n in folk:
		_blow(n, hero, 8.0)
	_rows("STRUCK", folk.size(), await _watch(folk, 3.0), true)
	await _back()
	NpcScript.all_wedged = true
	for n in folk:
		_blow(n, hero, 8.0)
	_rows("JAMMED", folk.size(), await _watch(folk, 2.0))
	await _back()
	NpcScript.wedge_looks = false
	for n in folk:
		_blow(n, hero, 8.0)
	var slow := await _watch(folk, 1.0)
	NpcScript.wedge_looks = true
	NpcScript.all_wedged = false
	_ok("PLANT", "only the clock asked whether they are wedged: they leap", not (slow.leap as Dictionary).is_empty(), str(slow.leap).left(300))
	await _back()
	if "only=jammed" in OS.get_cmdline_user_args():
		print("%d passed, %d failed" % [passed, failed])
		quit(1 if failed > 0 else 0)
		return
	await _back()
	for n in folk:
		_blow(n, null, 6.0)
	_rows("BURNT", folk.size(), await _watch(folk, 1.5))
	await _back()
	for n: Variant in folk:
		if n.mode in [&"seat", &"stand"]:
			n._stand_off_bench()
			n.mode = &"walk"
			n.walk_to = hero.global_position
	_rows("FIRE", folk.size(), await _watch(folk, 2.5), true)
	await _back()
	# Up the inn's stair: who fled up it was set forward by 0.19 m in a tick at every riser, and whether anybody fled that way was chance.
	for planted: bool in [false, true]:
		RigActor.steps_eased_along = not planted
		var climber: Variant = folk.filter(func(n: RigActor) -> bool: return n.name == &"Npc_Mags")[0]
		climber.global_position = Vector3(-5.7, 3.05, 6.7)
		climber.velocity = Vector3.ZERO
		climber.sitting = &""
		climber.mode = &"walk"
		climber.walk_to = Vector3(-5.6, 4.6, 9.2)
		climber.walk_then = &"stand"                  # (up there he stays)
		for _i in 10:
			await physics_frame
		var steps := int(climber.ground_steps)
		var from_y: float = climber.global_position.y
		var up := await _watch([climber] as Array[RigActor], 1.5)
		var rose: float = climber.global_position.y - from_y
		if planted:
			_ok("PLANT", "set forward by a whole step in one tick: he leaps", not (up.leap as Dictionary).is_empty(), str(up.leap).left(200))
		else:
			_ok("STAIR", "LEAP: he goes up the stair without a leap", (up.leap as Dictionary).is_empty() and rose > 0.3 and int(climber.ground_steps) > steps, "%.2f m up in %d steps %s" % [rose, int(climber.ground_steps) - steps, up.leap])
		await _back()
	RigActor.steps_eased_along = true
	NpcScript.gets_up = false
	RigActor.air_by = &"floor"
	for n in folk:
		_blow(n, hero, 8.0)
	var was := await _watch(folk, 3.0)
	_ok("PLANT", "let go in the bench, by the engine's word: they stand as if they fell", not (was.air as Dictionary).is_empty(), "%s, arms out %s" % [was.air, was.t])
	RigActor.air_by = &""
	await _back()
	for n in folk:
		_blow(n, hero, 8.0)
	was = await _watch(folk, 3.0)
	print("      (let go in the bench, by the way he goes: fall %s, stuck %s)" % [was.air, was.stuck])
	NpcScript.gets_up = true
	await _back()
	for n in folk:
		_blow(n, hero, 500.0)
	_rows("FELLED", folk.size(), await _watch(folk, 2.6))
	var lie := _not_lying(folk)
	_ok("FELLED", "LIES: forward off their knees", lie.is_empty(), str(lie))
	await _back()
	for n in folk:
		n.anim.last_hit_strength = 0.9
		_blow(n, hero, 500.0)
	_rows("SAT BACK", folk.size(), await _watch(folk, 2.6))
	lie = _not_lying(folk)
	_ok("SAT BACK", "LIES: back off their knees", lie.is_empty(), str(lie))
	await _back()
	RigAnimator.death_unfolds = false
	for n in folk:
		n.anim.last_hit_strength = 0.9 if n.get_index() % 2 == 0 else 0.6
		_blow(n, hero, 500.0)
	await _watch(folk, 2.6)
	RigAnimator.death_unfolds = true
	lie = _not_lying(folk)
	_ok("PLANT", "kneeling to the end: they lie on their heads, or rolled up in the air", not lie.is_empty(), str(lie).left(300))
	await _back()
	for n in folk:
		n.anim.last_hit_strength = 0.6
	for n in folk:
		_blow(n, hero, 500.0, true)
	was = await _watch(folk, 2.6)              # (how fast a heavy blow carries him off is not asked: LEAP is for those who are not thrown)
	_ok("THROWN", "T: %d people killed by a heavy blow, no arms out to both sides, falling or lying" % folk.size(), (was.t as Dictionary).is_empty(), str(was.t))
	lie = _not_lying(folk)
	_ok("THROWN", "LIES: thrown on their backs", lie.is_empty(), str(lie))
	var ways := {}
	for n in folk:
		ways["%d %s" % [n.anim.lies_as % RigAnimator.LIES_ON_BACK.size(), n.anim.lies_left]] = true
	_ok("THROWN", "WAYS: they do not all lie alike", ways.size() >= 3, "%d ways" % ways.size())
	_ok("THROWN", "FEET: on his back his heels are on the ground", _ankles(folk) < 0.125, "the highest ankle %.2f m over it" % _ankles(folk))
	await _back()
	RigAnimator.legs_reach = false
	for n in folk:
		_blow(n, hero, 500.0, true)
	await _watch(folk, 2.6)
	RigAnimator.legs_reach = true
	_ok("PLANT", "FEET: legs straight out from the hips: the heels hang in the air", _ankles(folk) > 0.17, "the highest ankle %.2f m over it" % _ankles(folk))
	await _back()
	RigAnimator.lies_alike = true
	for n in folk:
		_blow(n, hero, 500.0, true)
	await _watch(folk, 2.0)
	RigAnimator.lies_alike = false
	lie = _not_lying(folk)
	_ok("PLANT", "both arms along the ground: the lying cross is told", str(lie).contains("cross"), str(lie).left(200))
	await _back()
	RigAnimator.death_eases = false
	for n in folk:
		_blow(n, hero, 500.0)
	was = await _watch(folk, 0.3)
	await _back()
	for n in folk:
		_blow(n, hero, 500.0, true)
	var cross := await _watch(folk, 0.6)
	RigAnimator.death_eases = true
	_ok("PLANT", "thrown as before: their arms fly out to both sides", not (cross.t as Dictionary).is_empty(), str(cross.t))
	_ok("PLANT", "felled, the pose changed in one tick: their hips leap", not (was.leap as Dictionary).is_empty(), str(was.leap).left(160))
	var bad := {}
	hero.command(&"block", {"on": true, "dir": &"right"})
	bad = await _watch([hero] as Array[RigActor], 0.4)
	_ok("HERO", "he blocks", (bad.t as Dictionary).is_empty() and (bad.air as Dictionary).is_empty(), str(bad))
	hero.command(&"block", {"on": false, "dir": &""})
	hero.command(&"attack_press", {"dir": &"right"})
	hero.command(&"attack_release")
	bad = await _watch([hero] as Array[RigActor], 0.8)
	_ok("HERO", "he strikes", (bad.t as Dictionary).is_empty() and (bad.air as Dictionary).is_empty(), str(bad))
	if inn.has_method(&"prepare_for_teardown"):
		inn.call(&"prepare_for_teardown")
	inn.queue_free()
	for _r in 8:
		await process_frame
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passed, passed + failed, failed])
	quit(failed)
