extends "res://scenes/valley/tests/test_foes_come.gd"
## What the first blow that lands on the hero costs, and the ones after it, in the live valley's dungeons: listener by listener,
## or with `whole` the blow as one and the 40 frames after it (in a window: shader pipelines show only there); `cold` leaves
## out what is made ready while the journey loads (LivingValley._warm_combat).
## godot [--headless] --path game --script res://tools/perf/first_blow_perf.gd [-- whole] [cold]
func _initialize() -> void:
	if OS.get_cmdline_user_args().has("cold"):
		OS.set_environment("REALM_COLD_COMBAT", "1")
	super._initialize()


func _t(what: String, c: Callable) -> void:
	var t := Time.get_ticks_usec()
	c.call()
	var us := Time.get_ticks_usec() - t
	if us > 700:
		print("  HIT %6d us %s" % [us, what])

func _frames_after(n: int) -> Array:
	var out: Array = []
	var t := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		out.append(snappedf((now - t) / 1000.0, 0.1))
		t = now
	return out

func _level(slot: int) -> void:
	var b := await _enter(slot)
	if b == null or slot != 1: return
	b.hold_still = true
	var r: Dictionary = b.occupants.filter(func(x: Dictionary) -> bool: return bool(x.alive))[0]
	var whole := OS.get_cmdline_user_args().has("whole")
	print("  HIT resting frames ", await _frames_after(20))
	for round in 3:
		print("  HIT round %d" % round)
		var at := a.global_position
		var info := {attacker = null, attacker_id = 0, target = a, target_id = a.actor_id, zone = &"torso", bone = &"", point = at + Vector3.UP, local_point = Vector3.UP, zone_gap = 0.0, from = at + Vector3(1, 0, 0), dir = Vector3.LEFT, push = Vector3.LEFT, swing = &"thrust", heavy = false, family = &"fist", kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 2.0, dtype = "cut", knock = 0.0, guard_break = false, poise = 1.0, riposte = false, clip_t = 0.0, counter = false, foe_id = String(r.id), attack_id = "x_strike", attacker_name = String(r.display_name)}
		var done := {"attacker_id": String(r.id), "attacker_name": String(r.display_name), "species": String(r.species), "hit_pos": at + Vector3.UP, "spark_pos": at + Vector3(0.5, 1, 0), "result": "hit", "hp_lost": 2.0, "damage": 2.0, "counter": false, "guard_break": false}
		if whole:
			_t("whole blow", func() -> void:
				a.receive_hit(info)
				b.enemy_attack_resolved.emit(done))
		else:
			_t("EncounterTuning", func() -> void:
				EncounterTuning.species(String(r.species))
				EncounterTuning.encounter("barrow")
				EncounterTuning.counter_mult(a, 1.0))
			for kv: Array in [[a.noise, [&"hit_torso", at]], [a.hit_taken, [info]], [b.enemy_attack_resolved, [done]]]:
				for cn: Dictionary in (kv[0] as Signal).get_connections():
					var c: Callable = cn.callable
					_t("%s -> %s.%s" % [(kv[0] as Signal).get_name(), c.get_object(), c.get_method()], func() -> void: c.callv(kv[1]))
			_t("the rest of receive_hit", func() -> void: a.receive_hit(info))
			_t("note_player_defence", func() -> void: (r.ai as MonsterAI).note_player_defence(0, "hit"))
		_heal()
		print("  HIT frames after ", await _frames_after(40))
