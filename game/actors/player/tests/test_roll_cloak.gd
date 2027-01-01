extends SceneTree
## In a roll his cloak goes with him (the lead, 31 December: from 0.13 to 0.20 s it stood over him like a board, and going back it hid
## him); and refused a roll for want of breath, he sags.
##   RC1  rolling ahead, back and aside its hem is never higher than OVER above the highest of him, nor under the floor
##   RC2  it is not nailed to him: it comes round a little after he does, and hangs again within HANGS_S of the roll's end
##   RC3  no breath: his hips go down by SAGS_M within a tenth of a second, and he stands again within half a second
##   PLANT  as it was (VoxelRig.cloak_roll_dead): RC1 is red going back
##   godot --headless --path game --script res://actors/player/tests/test_roll_cloak.gd

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const OVER := 0.12                   # m
const UNDER := 0.06
const HANGS_S := 0.6
const SAGS_M := 0.08
## (his joints are measured, and he is this thick about them, m)
const HALF := {&"head": 0.12, &"torso": 0.14, &"hips": 0.14, &"lower_leg_r": 0.07, &"lower_leg_l": 0.07, &"foot_r": 0.05, &"foot_l": 0.05}
const WAYS := {"ahead": Vector3(0, 0, 1), "back": Vector3(0, 0, -1), "left": Vector3(1, 0, 0)}

var _p := 0
var _f := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", gate, what])
	_p += int(ok)
	_f += int(not ok)


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	root.add_child(ground)
	var a: RigActor = Sheet.dressed(root, Sheet.PEOPLE["owner"].merged({worn = ["cloak"], shield = ""}, true))
	a.position = Vector3(0, 0.02, 0)
	a.set_physics_process(false)
	a.bears_kg = 3.0
	a.fsm.set_tuning(CombatProfiles.resolve("arming_sword", "tp"), "arming_sword", CombatProfiles.doc().get("shared", {}) as Dictionary)
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.position = Vector3(3.0, 1.6, 0.0)
	eye.make_current()
	# (no window: his figure is asked for and his skeleton stood in for, as test_cloak_statures does)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	if "sweep" in OS.get_cmdline_user_args():
		for turn: float in [1.4, 1.9, 2.4]:
			for up: float in [0.0, 0.12, 0.22, 0.32]:
				VoxelRig.cloak_rolls_in = turn
				VoxelRig.cloak_rolls_up = up
				var l := "  SWEEP in %.1f up %.2f:" % [turn, up]
				for way: String in WAYS:
					var r := await _roll(a, WAYS[way])
					l += "  %s over %.2f at %.2f under %.2f late %.2f hangs %.2f" % [way, r.over, r.at, r.under, r.late, r.hangs]
				print(l)
		quit()
		return
	var got := {}
	for dead: bool in [false, true]:
		VoxelRig.cloak_roll_dead = dead
		for way: String in WAYS:
			var r := await _roll(a, WAYS[way])
			got["%s%s" % [way, " as it was" if dead else ""]] = r
			print("       %s%s: %s" % [way, " as it was" if dead else "", r])
	VoxelRig.cloak_roll_dead = false
	for way: String in WAYS:
		var r: Dictionary = got[way]
		_ok("RC1", r.seen > 25 and r.over < OVER and r.under > -UNDER, "%s: the hem at most %.2f m over the highest of him (at %.2f s), %.2f m over the floor at the lowest, %d ticks" % [way, r.over, r.at, r.under, r.seen])
		_ok("RC2", r.late > 0.01 and r.hangs <= HANGS_S, "%s: it goes round him %.2f s after he goes over, and hangs %.2f s after the roll" % [way, r.late, r.hangs])
	_ok("PLANT", got["back as it was"].over >= OVER, "as it was, going back: %.2f m over him" % got["back as it was"].over)
	await _sags(a)
	print("ROLL_CLOAK_SUMMARY: passed=%d failed=%d" % [_p, _f])
	a.queue_free()
	ground.queue_free()
	eye.queue_free()
	await process_frame
	quit(1 if _f > 0 else 0)


func _step(a: RigActor) -> void:
	a.tick(DT)
	await physics_frame
	a.rig._use_full(true)
	a.rig.sync_skin(DT)


func _hem(a: RigActor) -> float:
	var s: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
	return (a.rig.global_transform * (a.rig._links_were[1] * (s.tip as Vector3))).y


func _roll(a: RigActor, way: Vector3) -> Dictionary:
	a.global_position = Vector3(0, 0.02, 0)
	a.vitals.stamina = 100.0
	for i in 90:
		await _step(a)
	var rest := _hem(a)
	var r := {over = -INF, at = 0.0, under = INF, seen = 0, late = 0.0, hangs = INF}
	if not a.dodge(way):
		return r
	var time := a.fsm.dodge_time()
	var body_at := INF
	var hem_at := INF
	for i in int((time + 1.0) / DT):
		await _step(a)
		var t := (i + 1) * DT
		var hem := _hem(a)
		var top := -INF
		for b: StringName in HALF:
			top = maxf(top, (a.rig.global_transform * a.rig.drawn_bone(FigureOps.bone_index(b)).origin).y + float(HALF[b]))
		if t <= time:
			r.seen += 1
			if hem - top > r.over:
				r.over = hem - top
				r.at = t
			r.under = minf(r.under, hem - 0.02)
			if a.rig.cloak_rolls > 0.5 and body_at == INF:
				body_at = t
			if a.rig._rolled > 0.5 and hem_at == INF:
				hem_at = t
		elif r.hangs == INF and absf(hem - rest) < 0.06:
			r.hangs = t - time
	r.late = hem_at - body_at if hem_at != INF else 0.0
	return r


func _sags(a: RigActor) -> void:
	a.global_position = Vector3(0, 0.02, 0)
	for i in 90:
		await _step(a)
	a.vitals.stamina = 1.0
	var hips := func() -> float: return (a.rig.global_transform * a.rig.drawn_bone(0).origin).y
	var rest: float = hips.call()
	a.ask_dodge(Vector3(0, 0, 1))
	var low := 0.0
	var by := 0.0
	var up := 0.0
	for i in 36:
		await _step(a)
		var d: float = rest - hips.call()
		if d > low + 0.001:
			low = d
			by = (i + 1) * DT
		if i == 29:
			up = d
	_ok("RC3", low >= SAGS_M and by <= 0.16 and absf(up) < 0.02 and a.fsm.state != ActionFSM.State.DODGE, "no breath: his hips go down %.2f m by %.2f s, half a second on %.3f m, no roll" % [low, by, up])
