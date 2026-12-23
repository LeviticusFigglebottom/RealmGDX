extends SceneTree
## A blow at what lies low is seen to go down to it (the lead: "the arm must SHOW the stoop, or the owner sees a blow hit above
## the beast"): the knees bend and the back bows, and the blade is led down. RigCombatMotion.stoop_body, told by
## RigActor.strike_height when the swing begins.
##   ST1  at a rat the steel comes far lower than at a man, with every weapon and from every side
##   ST2  it does not go into the ground, and the feet stay on it
##   ST5  where the haft is too long for any bow the blow ends in the ground, and is drawn out of it
##   ST3  the steel really passes the rat: within TOUCH_M of its body as it is, without MeleeContact's help
##   ST4  at a man nothing is changed (but his breath, 3 cm); and he stands up again after it
##   ST6  it is heard as it sticks and as it lets go: each once, only by a blow that sticks, the second when the steel begins to
##        rise and not before; the sound bridge plays a sound of its own for each (planted: let go as it sticks is found)
##   STP  planted: a body that is not told how low it lies strikes over the rat
##   godot --headless --path game --script res://rig/tests/test_strike_stoops.gd

const ARCHS := ["rondel_dagger", "arming_sword", "flanged_mace", "great_dane_axe", "ash_spear"]
const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]
const DT := 1.0 / 60.0
const RAT := {height = 0.26, radius = 0.3}
const TOUCH_M := 0.12
const FEET_M := 0.05

var _pass := 0
var _fail := 0


func _ok(id: String, cond: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if cond else "FAIL", id, what])
	_pass += int(cond)
	_fail += int(not cond)


func _initialize() -> void:
	_run.call_deferred()


## One swing at a body `tall` m high: {tip: the lowest the steel comes in the strike, gap: to a rat at arm's length, feet, path, after}
func _swing(a: RigActor, dir: StringName, heavy: bool, tall: float, stand: float) -> Dictionary:
	var out := {tip = INF, gap = INF, feet = INF, high = -INF, path = PackedVector3Array(), after = 0.0, low = INF, jump = 0.0, last = INF, stuck = 0, turns = 0, top = -INF, floor = INF, way = 0, off = 0.0}
	a.strike_height = func() -> float: return tall
	a.vitals.reset()
	for i in 40:
		a.tick(DT)
	var beats: Array = []                       # [kind, tick, how high the steel stands then]
	var on_beat := func(kind: StringName, _info: Dictionary) -> void:
		if kind in [&"earth_struck", &"earth_left"]:
			beats.append([kind, _tick, a._steel_y()])
	a.anim_event.connect(on_beat)
	out.beats = beats
	out.y_at = {}
	a.fsm.begin_attack(dir, heavy, false)
	for i in 240:
		_tick = i
		a.tick(DT)
		(out.y_at as Dictionary)[i] = a._steel_y()
		if a.fsm.state == ActionFSM.State.IDLE:
			break
		for f: StringName in [&"foot_l", &"foot_r"]:
			var y := (a.rig.bones[f] as Node3D).global_position.y
			out.feet = minf(float(out.feet), y)
		var now := a._steel_y()
		if a.fsm.state != ActionFSM.State.WINDUP:
			out.low = minf(float(out.low), now)
			if not a._earth_pose.is_empty():
				out.stuck = int(out.stuck) + 1
				out.jump = maxf(float(out.jump), absf(now - float(out.last)))
				if int(out.stuck) == 1:                    # (and the animator goes on from the pose he is seen in)
					var kept: Vector3 = RigAnimator._to_radians(a.anim._last).get(&"upper_arm_r", Vector3.INF)
					out.off = kept.distance_to(a._earth_pose.get(&"upper_arm_r", Vector3.ZERO))
				# (a turn: up and then down, or down and then up, by more than 5 cm: a weapon that shakes)
				out.top = maxf(float(out.top), now)
				out.floor = minf(float(out.floor), now)
				var down := int(out.way) != -1 and float(out.top) - now > 0.05
				if down or int(out.way) != 1 and now - float(out.floor) > 0.05:
					out.turns = int(out.turns) + int(int(out.way) != 0)      # (the first way it goes is no turn)
					out.way = -1 if down else 1
					out.top = now
					out.floor = now
		out.last = now
		if a.fsm.state != ActionFSM.State.ACTIVE:
			continue
		var seg := a.weapon_segment()
		(out.path as PackedVector3Array).append(seg[1])
		out.tip = minf(float(out.tip), minf((seg[0] as Vector3).y, (seg[1] as Vector3).y))
		for z: float in [0.6, 0.8, 1.0, 1.2]:             # wherever it stands at arm's length
			var at := a.global_position + Vector3(0.0, 0.0, z)
			var lo := at + Vector3(0.0, 0.08, 0.0)
			var hi := at + Vector3(0.0, float(RAT.height), 0.0)
			var p := Geometry3D.get_closest_points_between_segments(seg[0], seg[1], lo, hi)
			out.gap = minf(float(out.gap), p[0].distance_to(p[1]) - float(RAT.radius) * 0.8)
	a.anim_event.disconnect(on_beat)
	out.after = absf(_stands(a) - stand)
	return out


var _tick := 0


## "" or what is wrong with when a blow says it sticks and lets go.
static func _told_wrong(stuck: bool, beats: Array, y_at: Dictionary) -> String:
	if not stuck:
		return "" if beats.is_empty() else "says it sticks and does not"
	if beats.size() != 2 or beats[0][0] != &"earth_struck" or beats[1][0] != &"earth_left":
		return "says %s" % [beats.map(func(b: Array) -> StringName: return b[0])]
	var held := int(beats[1][1]) - int(beats[0][1])
	var before := float(y_at.get(int(beats[1][1]) - 1, 0.0)) - float(y_at.get(int(beats[0][1]), 0.0))
	var after := float(y_at.get(int(beats[1][1]) + 8, 0.0)) - float(y_at.get(int(beats[1][1]), 0.0))
	return "" if held >= 4 and absf(before) < 0.03 and after > 0.03 else "held %d ticks, %.2f m before, %.2f after" % [held, before, after]


## What the sound bridge has played since its log was cleared: [[cue, from where], ...].
static func _heard(bridge: WorldAudioBridge) -> Array:
	return bridge.event_log().filter(func(r: Dictionary) -> bool: return r["category"] == &"deed").map(func(r: Dictionary) -> Array: return [String(r["cue"]), String(r["source"])])


func _run() -> void:
	print("== test_strike_stoops ==")
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(20.0, 1.0, 20.0)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -0.5
	root.add_child(ground)
	await physics_frame
	var n := 0
	var high: Array[String] = []
	var deep: Array[String] = []
	var feet: Array[String] = []
	var wide: Array[String] = []
	var other: Array[String] = []
	var bent: Array[String] = []
	var jerk: Array[String] = []
	var sticks: Array[String] = []
	var told: Array[String] = []
	var one := {}
	var played: Array = []
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	var bridge := WorldAudioBridge.new()
	root.add_child(bridge)
	bridge.setup(bank, null, 0, 5)
	var over := 0
	for arch: String in ARCHS:
		var mat := StandardMaterial3D.new()
		var a := RigWorld.spawn_actor(root, Vector3.ZERO, 0.0, mat, mat, {}, &"blade", 700 + n)
		var lo := WeaponLoadoutController.new(0)
		lo.equip_slot(1, arch, "iron", "")
		lo.select_slot(1)
		SceneGear.arm(a, null, lo)
		a.set_physics_process(false)
		CombatProfiles.bind(a.fsm, arch, &"tp")
		await physics_frame
		var stand := _stands(a)
		for heavy: bool in [false, true]:
			for dir: StringName in DIRS:
				n += 1
				var who := "%s %s %s" % [arch, "heavy" if heavy else "light", dir]
				var man := _swing(a, dir, heavy, 1.75, stand)
				bridge.attach_actor(a)
				bridge.clear_event_log()
				var rat := _swing(a, dir, heavy, float(RAT.height), stand)
				a.strike_height = Callable()
				var none := _swing_plain(a, dir, heavy)
				print("    %s: lowest %.2f m at a man, %.2f at a rat; the rat's body %.2f and %.2f m off; feet %.2f and %.2f" % [who, man.tip, rat.tip, man.gap, rat.gap, man.feet, rat.feet])
				if float(rat.tip) > minf(float(man.tip) - 0.2, 0.55) and float(man.tip) > 0.3:
					high.append("%s %.2f" % [who, rat.tip])
				if float(rat.low) < -0.05:
					deep.append("%s %.2f" % [who, rat.low])
				for sw: Dictionary in [man, rat]:
					var bad := _told_wrong(int(sw.stuck) > 0, sw.beats, sw.y_at)
					if bad != "":
						told.append("%s %s" % [who, bad])
				if int(rat.stuck) > 0:
					played = _heard(bridge)
					one = rat
					sticks.append(who)
				if int(man.stuck) > 0:
					jerk.append("%s sticks at a man" % who)
				if float(rat.jump) > 0.2:
					jerk.append("%s %.2f m" % [who, rat.jump])
				if float(rat.off) > 0.01:
					jerk.append("%s: the next blow begins %.2f rad off" % [who, rat.off])
				if int(rat.turns) > 2:
					jerk.append("%s shakes, %d turns" % [who, rat.turns])
				if absf(float(rat.feet) - float(man.feet)) > FEET_M:
					feet.append("%s %.2f" % [who, float(rat.feet) - float(man.feet)])
				if float(rat.gap) > TOUCH_M:
					wide.append("%s %.2f" % [who, rat.gap])
				over += int(float(man.gap) > TOUCH_M)
				if _apart(man.path, none.path) > 0.03:
					other.append(who)
				if float(rat.after) > 0.01:
					bent.append("%s %.2f" % [who, rat.after])
		bridge.detach_all()
		root.remove_child(a)
		a.free()
	_ok("ST1", high.is_empty(), "%d blows go down to a rat %s" % [n, ", ".join(high)])
	_ok("ST2", deep.is_empty() and feet.is_empty(), "none into the ground %s, the feet stay %s" % [", ".join(deep), ", ".join(feet)])
	_ok("ST5", jerk.is_empty() and not sticks.is_empty(), "%s stick in the ground, and are drawn out, never in a jump of 20 cm in a tick, nor shaking %s" % [", ".join(sticks), ", ".join(jerk)])
	_ok("ST6", told.is_empty() and not one.is_empty(), "each blow that sticks says so once and once that it comes out, as the steel begins to rise %s" % ", ".join(told))
	if not one.is_empty():
		_ok("ST6", _told_wrong(true, [one.beats[0], [&"earth_left", one.beats[0][1], 0.0]], one.y_at) != "", "planted: let go as it sticks is found")
	bridge.queue_free()
	bank.queue_free()
	_ok("ST6", played == [["earth_bites", "disk"], ["earth_lets_go", "disk"]], "the game plays %s" % [played])
	_ok("ST3", wide.is_empty(), "each passes within %.0f cm of the rat itself %s" % [TOUCH_M * 100.0, ", ".join(wide)])
	_ok("ST4", other.is_empty() and bent.is_empty(), "a blow at a man is what it was %s, and he stands up again %s" % [", ".join(other), ", ".join(bent)])
	_ok("STP", over > n / 2, "planted: not told, %d of %d pass over the rat" % [over, n])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


## How high his hips come over one whole breath.
func _stands(a: RigActor) -> float:
	for i in 40:
		a.tick(DT)
	var out := -INF
	for i in 240:
		a.tick(DT)
		out = maxf(out, (a.rig.bones[&"hips"] as Node3D).global_position.y)
	return out


func _apart(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var out := 0.0 if a.size() == b.size() else INF
	for i in mini(a.size(), b.size()):
		out = maxf(out, a[i].distance_to(b[i]))
	return out


## The same with nobody to tell him.
func _swing_plain(a: RigActor, dir: StringName, heavy: bool) -> Dictionary:
	var keep := a.strike_height
	var out := {path = PackedVector3Array()}
	a.strike_height = Callable()
	a.vitals.reset()
	for i in 40:
		a.tick(DT)
	a.fsm.begin_attack(dir, heavy, false)
	for i in 240:
		a.tick(DT)
		if a.fsm.state == ActionFSM.State.IDLE:
			break
		if a.fsm.state == ActionFSM.State.ACTIVE:
			(out.path as PackedVector3Array).append(a.weapon_segment()[1])
	for i in 40:
		a.tick(DT)
	a.strike_height = keep
	return out
