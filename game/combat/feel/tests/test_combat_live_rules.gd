extends SceneTree
## P3 combat-feel, live rules (headless, the real Living Valley, seed 11):
##   LR-01  a swing from +Z hits each training-yard post (the yard prefab's straw man no longer hides it: the posts
##          stand on the straw men, and a target's own radius is not a wall)
##   LR-02  HitSweeper.world_blocks still stops a swing through a real wall; a surface inside own_radius does not
##   LR-03  one parry authority: the hero's body asks CombatSys (RigActor.parry_judge); a fresh guard parries
##   LR-04  a guard re-raised inside CombatSys's no-mash lockout blocks, it does not parry (the old stance window would have)
##   LR-05  the hero's blow on a post emits the rig's `contact` anim_event with the result and the target id
##   godot --headless --path game --script res://combat/feel/tests/test_combat_live_rules.gd

var _passed := 0
var _failed := 0
var _lv: LivingValley = null
var _contacts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, title: String, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  [PASS] [%s] %s -- %s" % [id, title, str(detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s -- %s" % [id, title, str(detail)])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _stand(p: Vector3, face_to: Vector3) -> void:
	var y := float(_lv.world.landscape.ground_y_at(p.x, p.z)) + 0.1
	_lv.world.teleport_player(_lv.player_actor, Vector3(p.x, y, p.z))
	_lv.player_actor.velocity = Vector3.ZERO
	_lv.player_actor.face_yaw = atan2(face_to.x - p.x, face_to.z - p.z)


func _blow_from_front() -> Dictionary:
	var a := _lv.player_actor
	var front := a.global_position + Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw)) * 1.2
	return {attacker = null, attacker_id = 0, target = a, target_id = a.actor_id, zone = &"torso", bone = &"",
		point = a.global_position + Vector3(0, 1.1, 0), from = front, dir = (a.global_position - front).normalized(),
		push = (a.global_position - front) * Vector3(1, 0, 1), swing = &"right", heavy = false, family = &"fist",
		kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 6.0, dtype = "cut",
		knock = 0.5, guard_break = false, poise = 4.0, riposte = false, clip_t = 0.0, attack_id = "test_blow"}


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("test_live_rules_%d" % Time.get_ticks_msec())
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.valley_seed = 11
	_lv.autosave_root = tmp.path_join("saves")
	_lv.prefs_dir = tmp.path_join("prefs")
	_lv.enable_autosave = false
	root.add_child(_lv)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000 and (_lv.player_actor == null or _lv.combat_encounters == null or not _lv._ready_done):
		await process_frame
	await _physics(30)
	_lv.player_ctrl.input_enabled = false
	if _lv.player_ctrl.view == &"fp":
		_lv.toggle_camera_view()
	_lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	_lv.action_select_weapon_slot(1)
	_lv.player_actor.anim_event.connect(func(kind: StringName, info: Dictionary) -> void:
		if kind == &"contact":
			_contacts.append(info))
	await _physics(4)

	# ---- LR-01 / LR-05: the posts from +Z (the yard's inside), 1.3 m out
	var hits := {}
	for id: String in ["dummy_timber", "dummy_mail", "dummy_plate"]:
		var post: Vector3 = _lv.combat_encounters.get_target_status(id)["pos"]
		_stand(post + Vector3(0.0, 0.0, 1.3), post)
		await _physics(3)
		_contacts.clear()
		var res := _lv.action_perform_melee_swing(false)
		hits[id] = [bool(res.get("hit", false)), String(res.get("target_id", "")), _lv.player_actor.global_position]
		if id == "dummy_timber":
			var c: Dictionary = _contacts[0] if not _contacts.is_empty() else {}
			_gate("LR-05", not c.is_empty() and String(c.get("target_id", "")) == id and StringName(c.get("result", &"")) in [&"hit", &"blocked", &"killed"],
				"the hero's blow emits the rig's contact beat with its result and target", c)
		await _physics(40)
	var all_hit := true
	for id: String in hits:
		all_hit = all_hit and bool(hits[id][0]) and String(hits[id][1]) == id
	_gate("LR-01", all_hit, "a swing from +Z at 1.3 m hits every training-yard post (seed 11)", hits)

	# ---- LR-02: a real wall still blocks
	var space := _lv.player_actor.get_world_3d().direct_space_state
	var base := _lv.player_actor.global_position + Vector3(0.0, 40.0, 0.0)     # clear sky above the yard
	var wall := StaticBody3D.new()
	wall.collision_layer = HitSweeper.WORLD_LAYER
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.0, 2.0, 0.1)
	cs.shape = bx
	wall.add_child(cs)
	_lv.add_child(wall)
	wall.global_position = base + Vector3(0.0, 0.0, -1.0)            # 1 m short of a target 2 m away
	await _physics(2)
	var far_blocks := HitSweeper.world_blocks(space, base, base + Vector3(0, 0, -2.0), [], 0.5)
	wall.global_position = base + Vector3(0.0, 0.0, -1.8)            # 0.2 m from the target's middle: its own body
	await _physics(2)
	var own_passes := not HitSweeper.world_blocks(space, base, base + Vector3(0, 0, -2.0), [], 0.5)
	var plain_blocks := HitSweeper.world_blocks(space, base, base + Vector3(0, 0, -2.0))
	wall.queue_free()
	_gate("LR-02", far_blocks and own_passes and plain_blocks, "a wall 1 m short blocks; a surface inside own_radius does not; no radius = old rule",
		[far_blocks, own_passes, plain_blocks])

	# ---- LR-03 / LR-04: the parry window is CombatSys's
	var a := _lv.player_actor
	_stand(a.global_position + Vector3(3.0, 0.0, 3.0), a.global_position + Vector3(3.0, 0.0, 0.0))
	await _physics(60)
	a.vitals.reset()
	a.command(&"block", {"on": true})
	await _physics(2)
	var open1 := _lv.combat_sys.parry_open(_lv.local_slot)
	var r1 := a.receive_hit(_blow_from_front())
	_gate("LR-03", a.parry_judge.is_valid() and open1 and r1 == &"parried",
		"the hero's body asks CombatSys for the parry window; a fresh guard parries", [a.parry_judge.is_valid(), open1, r1])
	await _physics(30)
	a.command(&"block", {"on": false})
	await _physics(4)
	a.command(&"block", {"on": true})                                 # re-raised 4 frames later: inside the 18-tick lockout
	await _physics(1)
	var open2 := _lv.combat_sys.parry_open(_lv.local_slot)
	var old_rule := a._block_t <= CombatRules.parry_window(a.family, a.stance)
	var r2 := a.receive_hit(_blow_from_front())
	_gate("LR-04", not open2 and old_rule and r2 == &"blocked",
		"a mashed guard blocks: CombatSys's lockout decides, not the stance window (which would have parried)", [open2, old_rule, r2])
	a.command(&"block", {"on": false})

	print("test_combat_live_rules: %d passed, %d failed" % [_passed, _failed])
	_lv.queue_free()
	await process_frame
	await process_frame
	quit(0 if _failed == 0 else 1)
