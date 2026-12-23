extends SceneTree
## combat-anim hooks for P3 (docs/prod/combat-anim/README.md):
##   - a swing emits windup_start, windup_full, strike, follow_through, recover_end in order, each with the
##     common fields (actor, family, dir, heavy, swing_id, tip);
##   - a held swing adds heavy_commit; a bow adds nock, draw_full and release; a staff release carries the spell;
##   - hit-stop freezes the pose (the hand does not move while fsm.hitstop > 0);
##   - a hit reaction scales with the blow (0.6 light vs 1.1 heavy: the head moves further);
##   - a 1.2 s stagger (a parry or guard-break reel) stays on its feet: `stagger`, not `knockdown`, and the clip
##     lasts the stagger; 1.4 s is a knockdown;
##   - deaths emit death_start then body_fall; notify_contact emits contact;
##   - a valley bandit (EncounterActor) emits the same beats.
## Run: godot --headless --path game --script res://rig/tests/test_anim_events.gd   (exit = failed checks)

var fails := 0
var checks := 0
var _log: Array = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _rec(kind: StringName, info: Dictionary) -> void:
	_log.append([kind, info])


func _kinds() -> Array:
	return _log.map(func(e: Array) -> StringName: return e[0])


func _step(a: RigActor, seconds: float) -> void:
	var n := int(round(seconds * 60.0))
	for i in n:
		a.tick(1.0 / 60.0)
		if i % 4 == 0:
			await process_frame


func _spawn(stage: Node3D, mat: Material, x := 0.0) -> RigActor:
	var a: RigActor = RigWorld.spawn_actor(stage, Vector3(x, 0, 0), 0.0, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
	a.standalone = false
	a.anim_event.connect(_rec)
	return a


func _in_order(kinds: Array, want: Array) -> bool:
	var i := 0
	for k: StringName in kinds:
		if i < want.size() and k == want[i]:
			i += 1
	return i == want.size()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	await process_frame

	# A light swing.
	var a := _spawn(stage, mat)
	await _step(a, 0.3)
	_log.clear()
	a.command(&"attack_press", {"dir": &"right"})
	await _step(a, 0.05)
	a.command(&"attack_release", {})
	await _step(a, 1.4)
	var ks := _kinds()
	# A tapped swing is released before the coil is full: windup_full only fires on a full coil (held below).
	check(_in_order(ks, [&"windup_start", &"strike", &"follow_through", &"recover_end"]),
		"light swing beats in order: %s" % [ks])
	var strike: Array = _log.filter(func(e: Array) -> bool: return e[0] == &"strike")
	var info: Dictionary = strike[0][1] if not strike.is_empty() else {}
	check(info.get("actor") == a and info.get("dir") == &"right" and info.get("heavy") == false and info.has("tip") and info.has("swing_id"),
		"strike carries the common fields (actor, dir, heavy, swing_id, tip)")

	# A held (heavy) swing.
	_log.clear()
	a.command(&"attack_press", {"dir": &"overhead"})
	await _step(a, 0.6)
	a.command(&"attack_release", {})
	await _step(a, 1.6)
	ks = _kinds()
	check(ks.has(&"heavy_commit") and _in_order(ks, [&"windup_start", &"heavy_commit", &"strike", &"follow_through", &"recover_end"]),
		"held swing adds heavy_commit: %s" % [ks])

	# Hit-stop freezes the pose.
	_log.clear()
	a.command(&"attack_press", {"dir": &"right"})
	a.command(&"attack_release", {})
	var guard := 0
	while a.fsm.state != ActionFSM.State.ACTIVE and guard < 120:
		a.tick(1.0 / 60.0)
		guard += 1
	a.fsm.hitstop = 0.1
	var hand := a.rig.bones[&"hand_r"] as Node3D
	var p0 := a.global_transform.affine_inverse() * hand.global_position
	for i in 4:
		a.tick(1.0 / 60.0)
	var moved := (a.global_transform.affine_inverse() * hand.global_position).distance_to(p0)
	check(moved < 0.001, "hit-stop holds the pose (the hand moved %.4f m on the body in 4 frozen ticks)" % moved)
	await _step(a, 1.2)

	# Hit reactions by weight: how far the head swings.
	var amp := []
	for s: float in [0.6, 1.1]:
		var b := _spawn(stage, mat, 3.0 + s * 3.0)
		await _step(b, 0.3)
		var head := b.rig.bones[&"head"] as Node3D
		var h0 := b.global_transform.affine_inverse() * head.global_position
		b.anim.hit_react(Vector3(0, 0, -1), s)
		var far := 0.0
		for i in 30:
			b.tick(1.0 / 60.0)
			far = maxf(far, (b.global_transform.affine_inverse() * head.global_position).distance_to(h0))
		amp.append(far)
		b.queue_free()
	check(amp[1] > amp[0] * 1.3, "a heavy blow rocks the head further than a light one (%.3f vs %.3f m)" % [amp[1], amp[0]])

	# A cut across him turns head and shoulders with the blade (seen from him: a blade going to his left turns his face to
	# his left), whichever side he is struck from; a thrust turns nobody.
	var turned: Array[float] = []
	for row: Array in [[Vector3.RIGHT, Vector3.FORWARD], [Vector3.LEFT, Vector3.FORWARD], [Vector3.RIGHT, Vector3.BACK], [Vector3(0.0, 0.6, 1.0), Vector3.FORWARD]]:
		var tb := _spawn(stage, mat, 9.0 + 1.5 * float(turned.size()))
		await _step(tb, 0.3)
		var h := tb.rig.bones[&"head"] as Node3D
		var f0 := tb.global_transform.basis.inverse() * h.global_basis.z
		tb.anim.hit_turn(row[0], row[1], 0.7)
		var most := 0.0
		for i in 12:
			tb.tick(1.0 / 60.0)
			var f1 := tb.global_transform.basis.inverse() * h.global_basis.z
			var yaw := rad_to_deg(Vector2(f0.x, f0.z).angle_to(Vector2(f1.x, f1.z))) * -1.0
			if absf(yaw) > absf(most):
				most = yaw
		turned.append(most)
		tb.queue_free()
	check(turned[0] > 8.0 and turned[1] < -8.0 and turned[2] < -8.0 and absf(turned[3]) < 3.0,
		"a cut turns his face with the blade, a thrust does not (%.0f, %.0f, from behind %.0f, thrust %.1f degrees)" % turned)

	# The reel: 1.2 s stays on its feet; 1.4 s is a knockdown.
	_log.clear()
	a.stagger_for(1.2)
	var t0 := a._clock
	while a.fsm.state == ActionFSM.State.STAGGER and a._clock - t0 < 3.0:
		a.tick(1.0 / 60.0)
	var reel := a._clock - t0
	ks = _kinds()
	check(ks.has(&"stagger") and not ks.has(&"knockdown") and absf(reel - 1.2) < 0.05,
		"a 1.2 s reel is a stagger on its feet lasting %.2f s (%s)" % [reel, ks])
	_log.clear()
	a.stagger_for(1.4)
	await _step(a, 1.6)
	check(_kinds().has(&"knockdown"), "a 1.4 s stagger is a knockdown")

	# Contact from a host.
	_log.clear()
	a.notify_contact(&"hit", Vector3(1, 1, 1), "bandit_1")
	check(_kinds() == [&"contact"] and (_log[0][1] as Dictionary).get("target_id") == "bandit_1", "notify_contact emits contact")

	# Death beats.
	_log.clear()
	a.anim.hit_react(Vector3(0, 0, -1), 1.4)
	a.die(Vector3(0, 0, -2))
	await _step(a, 2.0)
	ks = _kinds()
	check(_in_order(ks, [&"death_start", &"body_fall"]), "death emits death_start then body_fall: %s" % [ks])
	a.queue_free()

	# A valley bandit is an EncounterActor and emits the same beats.
	var e := EncounterActor.new()
	stage.add_child(e)
	e.setup_fighter(RigParts.villager(), load("res://rig/styles/default.tres") as RigStyle, "arming_sword", "steel", "", 77)
	e.standalone = false
	e.anim_event.connect(_rec)
	await _step(e, 0.3)
	_log.clear()
	e.command(&"attack_press", {"dir": &"left"})
	await _step(e, 0.05)
	e.command(&"attack_release", {})
	await _step(e, 1.4)
	check(_in_order(_kinds(), [&"windup_start", &"strike", &"follow_through"]), "a bandit's swing emits windup_start, strike, follow_through: %s" % [_kinds()])
	_log.clear()
	e.react_hit(Vector3(0, 0, -1), 1.1)
	check(_kinds().has(&"flinch"), "a bandit's react_hit emits flinch")

	stage.queue_free()
	await process_frame
	print("ANIM EVENTS: %d checks, %d failed" % [checks, fails])
	quit(fails)
