extends SceneTree
## The arm goes its way through a cut without a jump (the owner's eye, 30 Dec: in nearly every heavy swing an elbow changed sides in one tick).
##   AW1  the table of ways (rig/arm_ways_table.gd) is that of the keys as they are now
##   AW2  third person: no upper arm or forearm turns by more than TURN degrees in a tick, nor what he holds, no hand by more than TURN_HAND, in any light, heavy or held blow and any
##        throw, with every weapon and shield; a foe's told blow the same
##   AW3  first person: nor do the hand and the forearm he sees
##   AW4  the monsters with hands, who are posed by clips of their own: raise, strike, are hurt, from the stand and back to it
##   AW5  the way is the arm's alone, on every live tick, with no exception: the weapon's line lies where the keys put it, as with no
##        way, and so do its base and tip; those of a cut only then not when its edge leads better than theirs (an axe's stand 32 cm out at
##        the blade: they swing round as it is rolled in the hand)
##   AW6  a blow struck while the hand still comes back from the belt goes the same way when live; planted: the draw left to run on
##   and no wrist bends past WRIST in any of it
## Planted fault: old=1 looks for the arm's place anew each tick, as it was: AW2 is red.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_arm_ways.gd [-- only=<weapon> old=1 say=1]

const Finder := preload("res://tools/rig/arm_ways_finder.gd")
const DT := 1.0 / 60.0
const TURN := 55.0                  # degrees in a tick: what the clean cuts did before the cure
const TURN_HAND := 65.0             # the hand that holds the haft goes round it as well
const ASIDE_CM := 2.0
const HELD := 16                    # ticks: let go just past ActionFSM.HOLD_T, the shortest time there is for the change
const TURN_EYES := 62.0             # (before his eyes a heavy blade itself turns by 55)
const WRIST := 80.0
const PARTS: Array[String] = ["upper_arm_r", "lower_arm_r", "hand_r", "upper_arm_l", "lower_arm_l", "hand_l"]
var _n := 0
var _bad := 0
var _only := ""
var _all := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_n += 1
	_bad += 0 if ok else 1
	if not ok or _all:
		print("  %s %s" % ["ok    " if ok else "FAILED", what])


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5)
		elif a == "old=1":
			ArmWays.on = false
			ViewModel.fist_leaps = true
			RigActor.roll_goes_over = false
			RigActor.plan_leaves_no_trace = false
		elif a == "say=1":
			_all = true
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	for e: Array in Finder.kits():
		if _only == "" or _only == String(e[0]):
			_kit(actor, e)
	actor.queue_free()
	await _eyes(stage)
	if _only == "":
		_monsters(stage)
		_paths(stage)
		_drawn(stage)
		var was := ArmWays.on
		ArmWays.on = false
		var finder := Finder.new()
		finder.only_keys = true
		finder.find_all(stage)
		ArmWays.on = was
		_check(finder.of.size() > 90 and finder.of.size() == ArmWays.Table.WAYS.size(), "AW1 %d cuts, %d ways" % [finder.of.size(), ArmWays.Table.WAYS.size()])
		for k: String in finder.of:
			var worst := 999
			if ArmWays.Table.OF.has(k):
				worst = 0
				for i in (finder.of[k] as Array).size():
					worst = maxi(worst, absi(int(finder.of[k][i]) - int(ArmWays.Table.OF[k][i])))
			_check(worst <= 8, "AW1 %s: its keys are not those its way was found from (off by %d hundredths): run tools/rig/arm_ways_bake.gd" % [k, worst])
	print("ARM WAYS: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad > 0 else 0)


func _kit(actor: RigActor, e: Array) -> void:
	Finder.equip(actor, e)
	var name := " ".join(PackedStringArray([e[0], e[1], e[2], e[3]])).strip_edges()
	for how: String in ["light", "heavy", "held", "told"]:
		for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
			if e[2] != &"" and dir != &"overhead":
				continue
			for i in 60:
				actor.fsm.tick(DT)
				actor._pose(actor.anim.evaluate(DT))
			actor.vitals.stamina = actor.vitals.max_stamina
			actor.anim.telegraph = how == "told"
			actor.anim.telegraph_heavy = how == "told"
			actor.fsm.begin_attack(dir, how in ["heavy", "told"], how == "held")      # (held: as a player does it, heavy only once it is let go)
			actor.anim.throwing = e[2]
			var m := {}
			_note(actor, m)
			for i in 240:
				if how == "held" and i == HELD:
					actor.fsm.release_attack()
				actor.fsm.tick(DT)
				actor._pose(actor.anim.evaluate(DT))
				_note(actor, m)
				if actor.fsm.state == ActionFSM.State.IDLE:
					break
			actor.anim.throwing = &""
			actor.anim.telegraph = false
			actor.anim.telegraph_heavy = false
			_judge("AW2 %s %s %s" % [name, how, dir], m, TURN, TURN_HAND)


func _note(actor: RigActor, m: Dictionary) -> void:
	var at := "%s %.2f" % [ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t]
	for b: String in PARTS:
		_turn(b, (actor.rig.bones[StringName(b)] as Node3D).global_basis, at, m)
	if actor.weapon != null:
		_turn("weapon", actor.weapon.global_basis, at, m)
	for side: String in ["r", "l"]:
		_bend(side, (actor.rig.bones[StringName("lower_arm_" + side)] as Node3D).global_basis.y, (actor.rig.bones[StringName("hand_" + side)] as Node3D).global_basis.y, at, m)


func _turn(part: String, lies: Basis, at: String, m: Dictionary) -> void:
	var q := lies.orthonormalized().get_rotation_quaternion()
	var what := "hand" if part.begins_with("hand") else "arm"
	if m.has(part):
		var by := rad_to_deg((m[part] as Quaternion).angle_to(q))
		if by > float(m.get(what, -1.0)):
			m[what] = by
			m[what + "_at"] = "%s at %s" % [part, at]
	m[part] = q


func _bend(side: String, fore: Vector3, hand: Vector3, at: String, m: Dictionary) -> void:
	var b := rad_to_deg(fore.angle_to(hand))
	if b > float(m.get("bend", -1.0)):
		m["bend"] = b
		m["bend_at"] = "%s at %s" % [side, at]


func _judge(what: String, m: Dictionary, arm: float, hand: float) -> void:
	for e: Array in [["arm", arm], ["hand", hand]]:
		_check(float(m.get(e[0], INF)) <= float(e[1]), "%s: %.0f degrees in a tick, %s (at most %.0f)" % [what, m.get(e[0], INF), m.get(e[0] + "_at", "never seen"), e[1]])
	_check(float(m.get("bend", INF)) <= WRIST, "%s: a wrist bent by %.0f, %s (at most %.0f)" % [what, m.get("bend", INF), m.get("bend_at", "never seen"), WRIST])


# ---------- through his own eyes ----------

func _eyes(stage: Node3D) -> void:
	FigureModel.enabled = true
	var cam := Camera3D.new()
	cam.fov = 62.0
	stage.add_child(cam)
	cam.make_current()
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3(0, 0, 40), 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	for e: Array in Finder.kits():
		if (_only != "" and _only != String(e[0])) or e[0] == "fists" or e[2] != &"" or e[3] != &"":
			continue
		Finder.equip(actor, e)
		var vm := ViewModel.new(actor, actor.rig.desc, null, null)
		stage.add_child(vm)
		vm.attach_to_camera(cam, true)
		var item := GearHolds.make(e[0])
		vm.set_weapon(item, item.get_meta(&"family", &"blade"))
		if e[1] != "":
			vm.set_shield(WeaponKit.make_shield(e[1]))
		for i in 600:
			if vm.arm_r.has_node("Hand") and vm.arm_l.has_node("Hand"):
				break
			await process_frame
			OS.delay_msec(10)
		for heavy: bool in [false, true]:
			for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
				for i in 60:
					_eye_tick(actor, vm, {})
				actor.vitals.stamina = actor.vitals.max_stamina
				actor.fsm.begin_attack(dir, heavy, false)
				var m := {}
				for i in 240:
					_eye_tick(actor, vm, m)
					if actor.fsm.state == ActionFSM.State.IDLE:
						break
				_judge("AW3 %s %s %s" % [String(e[0]) + (" " + String(e[1]) if e[1] != "" else ""), "heavy" if heavy else "light", dir], m, TURN_EYES, TURN_EYES)
		vm.queue_free()
		await process_frame
	cam.queue_free()
	actor.queue_free()


func _eye_tick(actor: RigActor, vm: ViewModel, m: Dictionary) -> void:
	actor.fsm.tick(DT)
	actor._pose(actor.anim.evaluate(DT))
	vm.update_pose(DT)
	var at := "%s %.2f" % [ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t]
	for side: String in ["r", "l"]:
		var arm: Node3D = vm.arm_r if side == "r" else vm.arm_l
		var hand := arm.get_node_or_null("Hand") as Node3D
		var fore := arm.get_node_or_null("Fore") as Node3D
		if not arm.visible or hand == null or fore == null:
			m.erase("hand_" + side)
			m.erase("fore_" + side)
			continue
		_turn("hand_" + side, hand.global_basis, at, m)
		_turn("fore_" + side, fore.global_basis, at, m)
		_bend(side, fore.global_basis.y, hand.global_basis.y, at, m)


# ---------- monsters ----------

func _monsters(stage: Node3D) -> void:
	var seen := 0
	for f: String in DirAccess.get_files_at(DataRoot.path("creatures")):
		var id := f.get_basename()
		if f.get_extension() != "json" or not CreatureLibrary.has(id):
			continue
		var rig := CreatureRig.new()
		stage.add_child(rig)
		rig.setup(id, [], "", 1, false)
		var arms: Array[String] = []
		for n: String in rig.motion.names:
			if n.begins_with("hand") or n.contains("_arm"):
				arms.append(n)
		if rig.motion.index.has("hand_r"):
			seen += 1
			var m := {}
			for pair: Array in [["rear", "strike"], ["rear2", "strike2"], ["hurt", "stand"]]:
				if not rig.motion.clips.has(pair[0]) or not rig.motion.clips.has(pair[1]):
					continue
				for n: String in ["stand", pair[0], pair[1], "stand"]:
					rig.play(n, 0.12, -1.0, true)
					for i in 45:
						rig.advance(DT)
						for b: String in arms:
							_turn(b, rig.bone_world(b).basis.orthonormalized(), "%s %d" % [n, i], m)
			_check(float(m.get("arm", 0.0)) <= TURN and float(m.get("hand", INF)) <= TURN_HAND, "AW4 %s: arm %.0f (%s), hand %.0f degrees in a tick (%s)" % [id, m.get("arm", 0.0), m.get("arm_at", "-"), m.get("hand", INF), m.get("hand_at", "-")])
		rig.free()
	_check(seen >= 50, "AW4 %d monsters with hands looked at" % seen)


# ---------- drawn and struck at once ----------

## The hand on its way back from the belt does not bend the cut: live, base and tip go where they go when it was long drawn.
func _drawn(stage: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	var bent := 0.0
	for ends: bool in [true, false]:
		RigAnimator.blow_ends_reach = ends
		for e: String in ["rondel_dagger", "arming_sword", "flanged_mace"]:
			Finder.equip(actor, [e, "", &"", &""])
			CombatProfiles.bind(actor.fsm, e, &"tp")          # (at its own pace: a dagger is back before the hand is)
			for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
				var seen := [[], []]
				for k in 2:
					actor.anim.t = 0.0
					actor.anim.phase = 0.0
					for i in 60:
						actor.fsm.tick(DT)
						actor._pose(actor.anim.evaluate(DT))
					actor.vitals.stamina = actor.vitals.max_stamina
					actor.anim.reach_back = false
					actor.anim.reach_draws = true
					actor.anim.reach_t = actor.anim.reach_s() * 0.5 if k == 1 else -1.0
					actor.fsm.begin_attack(dir, false, false)
					for i in 240:
						actor.fsm.tick(DT)
						actor._pose(actor.anim.evaluate(DT))
						if actor.fsm.state == ActionFSM.State.ACTIVE:
							(seen[k] as Array).append(actor.weapon_segment())
						if actor.fsm.state == ActionFSM.State.IDLE:
							break
				var off := 0.0
				var n := mini((seen[0] as Array).size(), (seen[1] as Array).size())
				for i in n:
					for p in 2:
						off = maxf(off, (seen[0][i][p] as Vector3).distance_to(seen[1][i][p]) * 100.0)
				if ends:
					_check(n > 2 and off <= ASIDE_CM, "AW6 %s %s: struck as it is drawn it goes %.1f cm beside its way, %d live ticks (at most %.1f)" % [e, dir, off, n, ASIDE_CM])
				bent = maxf(bent, off if not ends else 0.0)
	RigAnimator.blow_ends_reach = true
	_check(bent > ASIDE_CM, "AW6 planted: with the draw left to run on, no cut went aside (%.1f cm)" % bent)
	print("AW6 planted: the draw left to run on, %.1f cm aside" % bent)
	actor.free()


# ---------- the weapon's own path ----------

func _paths(stage: Node3D) -> void:
	if not ArmWays.on:
		return
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	for e: String in ["rondel_dagger", "arming_sword", "falchion", "bastard_longsword", "ash_spear", "great_dane_axe"]:
		Finder.equip(actor, [e, "", &"", &""])
		for heavy: bool in [false, true]:
			for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
				var seen := [[], [], []]
				var short := [0.0, 0.0, 0.0]
				for k in 3:                                        # (the third as the first: what the two differ by is no finding)
					ArmWays.on = k == 1
					actor.anim.t = 0.0
					actor.anim.phase = 0.0
					for i in 60:
						actor.fsm.tick(DT)
						actor._pose(actor.anim.evaluate(DT))
					actor.vitals.stamina = actor.vitals.max_stamina
					actor.fsm.begin_attack(dir, heavy, false)
					for i in 240:
						actor.fsm.tick(DT)
						RigPoseKit.probe = (func(side: int, _s: Dictionary, _d: Vector3, _x: Vector3, _h: Vector3, _b: Basis, _a: float, _l: float, sh: Vector3, wrist: Vector3) -> void:
							if side < 0 and actor.fsm.state == ActionFSM.State.ACTIVE:
								var far := (wrist - sh).length()
								short[k] = maxf(short[k], maxf(far - RigPoseKit.UPPER - RigPoseKit.LOWER, RigPoseKit.NEAREST - far)))
						actor._pose(actor.anim.evaluate(DT))
						RigPoseKit.probe = Callable()
						if actor.fsm.state == ActionFSM.State.ACTIVE:
							(seen[k] as Array).append(actor.weapon_segment() + [actor.weapon.global_transform])
						if actor.fsm.state == ActionFSM.State.IDLE:
							break
				var off := [0.0, 0.0]
				var same := 0.0
				var line := 0.0
				var far := (actor.weapon.get_node("Tip") as Node3D).position.y
				var led := [_leads(seen[0], far, actor.weapon), _leads(seen[1], far, actor.weapon)]
				var n := mini((seen[0] as Array).size(), (seen[1] as Array).size())
				for i in n:
					same = maxf(same, (seen[0][i][1] as Vector3).distance_to(seen[2][i][1]) * 100.0)
					for p in 2:
						off[p] = maxf(off[p], (seen[0][i][p] as Vector3).distance_to(seen[1][i][p]) * 100.0)
						line = maxf(line, ((seen[0][i][2] as Transform3D) * Vector3(0, far * p, 0)).distance_to((seen[1][i][2] as Transform3D) * Vector3(0, far * p, 0)) * 100.0)
				_check(n > 2 and (seen[0] as Array).size() == (seen[1] as Array).size() and line <= ASIDE_CM and (maxf(off[0], off[1]) <= ASIDE_CM or dir != &"thrust" and led[1] <= led[0]), "AW5 %s %s %s: its line %.1f cm, base %.1f cm, tip %.1f cm from where the keys put them, the edge %.1f degrees off its travel, %.1f without, %d live ticks (at most %.1f cm); twice without a way differs by %.1f cm; the hand %.2f voxels off its place, %.2f without" % [e, "heavy" if heavy else "light", dir, line, off[0], off[1], led[1], led[0], n, ASIDE_CM, same, short[1], short[0]])
	ArmWays.on = true
	actor.free()


## By how many degrees the leading edge is off the way it goes, on the average of the live ticks (0: it has none).
func _leads(seen: Array, far: float, weapon: Node3D) -> float:
	if GearHolds.edge(weapon) == &"none" or seen.size() < 3:
		return 0.0
	var sum := 0.0
	for i in seen.size() - 1:
		var at: Transform3D = seen[i][2]
		var v := ((seen[i + 1][2] as Transform3D) * Vector3(0, far, 0) - at * Vector3(0, far, 0)).slide(at.basis.y.normalized())
		var off := rad_to_deg(at.basis.z.angle_to(v))
		sum += off if GearHolds.edge(weapon) == &"one" else minf(off, 180.0 - off)
	return sum / (seen.size() - 1)
