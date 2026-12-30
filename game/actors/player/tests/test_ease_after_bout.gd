extends SceneTree
## A bout, the foe gone: he comes off his guard again, in the town among townspeople and out in the country (CombatReadiness). Since
## townspeople can be locked on to, each of them within twelve metres counted as a foe who knows of him, and he stood stiff for ever.
##   EA0  with nothing amiss he is at his ease                  EA1  a foe up near him puts him on guard; the key locks on to that foe
##   EA2  the bout over, within 30 s his arms are down (ready, the guard): no lock; the lock taken off by the key; by the foe's
##        death; by the foe's running away
##   EA3  planted: somebody beside him who does not say that he is no foe, and he never comes off it
##   godot --headless --path game --script res://actors/player/tests/test_ease_after_bout.gd

var fails := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _ticks(n: int) -> void:
	for _i in n:
		await physics_frame


## Seconds until he is off his guard, or -1.
func _eased(most: float) -> float:
	var pc := v.player_ctrl
	for i in roundi(most * 60.0):
		if not pc.actor.anim.ready and pc.actor.anim.ready_w < 0.05 and pc.actor.anim.block_w < 0.05:
			return i / 60.0
		await physics_frame
	return -1.0


## [townspeople, foes who know of him] within FOE_M of him.
func _about() -> Array:
	var pc := v.player_ctrl
	var folk := 0
	for r: Dictionary in pc.lock.candidates(self):
		folk += int(bool(r.get("bystander", false)) and (r["point"] as Vector3).distance_to(pc.actor.global_position) < CombatReadiness.FOE_M)
	return [folk, CombatReadiness.foes_near(pc.actor, pc.lock, self, CombatReadiness.FOE_M).size()]


func _run() -> void:
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.enable_autosave = false
	v.autosave_root = "user://ea_saves"
	v.prefs_dir = "user://ea_prefs"
	v.apply_session_config({"seed": 11})
	root.add_child(v)
	await _ticks(120)
	v.get("atmosphere_rig").call("set_hour", 11.0, true)
	await _ticks(120)
	var pc := v.player_ctrl
	var a := pc.actor
	var town := Vector3.INF
	for ag: ValleyResidents.Agent in v.ai_director.residents.agents:          # where most of them are
		if ag.phase == ValleyResidents.PH_AT and ag.age != "child" and ag.pos.length() < 80.0 and (town == Vector3.INF or ag.pos.length() < town.length()):
			town = ag.pos
	for place: Array in [["in the town", town + Vector3(2.0, 0.2, 2.0)], ["in the country", _open()]]:
		v.world.teleport_player(a, place[1])
		await _ticks(90)
		a.vitals.hp = a.vitals.max_hp
		var eased := await _eased(12.0)
		var near := _about()
		_ok("EA0", eased >= 0.0 and near[1] == 0 and (near[0] > 0) == (place[0] == "in the town"), "%s, %d townspeople within %.0f m, %d taken for foes: at his ease after %.1f s" % [place[0], near[0], CombatReadiness.FOE_M, near[1], eased])
		for how: String in ["no lock", "the key", "death", "flight"]:
			await _bout(place[0], how)
	v.world.teleport_player(a, town + Vector3(2.0, 0.2, 2.0))
	await _ticks(60)
	var beside := func(_s: int) -> Array: return [{"id": "planted", "point": a.global_position + Vector3(3, 1, 0), "valid": true}]
	pc.lock.add_provider(beside)
	await _ticks(60)
	var stiff := await _eased(12.0)
	pc.lock.providers.erase(beside)
	_ok("EA3", stiff < 0.0, "planted, on guard for good (%.1f s)" % stiff)
	print("EASE AFTER BOUT: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))


## Level ground a good way off the town and out of the water.
func _open() -> Vector3:
	for k in 200:
		var p := Vector3(-1, 0, 0.3).rotated(Vector3.UP, k * 0.7) * (170.0 + k)
		var y := v.world.ground_y_at(p.x, p.z)
		var level := true
		for q: Vector3 in [Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
			level = level and absf(v.world.ground_y_at(p.x + q.x, p.z + q.z) - y) < 0.4
		if level and v.world.query_water_y(Vector3(p.x, y, p.z)) < y:
			return Vector3(p.x, y + 0.2, p.z)
	return Vector3(170, v.world.ground_y_at(170, 0) + 0.2, 0)


func _key(act: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = act
		e.pressed = down
		Input.parse_input_event(e)
		await _ticks(4)


func _bout(where: String, how: String) -> void:
	var pc := v.player_ctrl
	var a := pc.actor
	var way := Vector3(sin(pc.cam_yaw + PI), 0.0, cos(pc.cam_yaw + PI))
	var at := a.global_position + way * 1.7
	at.y = v.world.ground_y_at(at.x, at.z)
	var f: Dictionary = v.combat_encounters.spawn_battle_fighter({"id": "ea_foe", "brain_id": "bandit_skirmisher", "display_name": "Bandit", "kind": "soldier", "faction": "bandits",
		"role": &"guard", "archetype": "arming_sword", "pos": at, "gear_kit": &"outlaw", "move_speed": 0.0, "hp": 12.0, "side": "b", "hostile": true})
	f["aggro"] = true
	await _ticks(40)
	var on := a.anim.ready
	if how != "no lock":
		await _key(&"lock_on")
	var held := pc.lock.target_id
	_ok("EA1", on and held.contains("ea_foe") == (how != "no lock"), "%s, %s: a foe before him, on guard %s, locked on to '%s'" % [where, how, on, held])
	var end := "gone"
	if how == "flight":
		for i in 60 * 8:
			f["pos"] = (f["pos"] as Vector3) + way * 6.0 / 60.0
			await physics_frame
		end = "%.0f m away" % (f["pos"] as Vector3).distance_to(a.global_position)
	else:
		if how == "the key":
			await _key(&"lock_on")
			_ok("EA1", not pc.is_locked() and float(f.get("hp", 0.0)) > 0.0, "%s, the key lets go of him while he lives (lock '%s')" % [where, pc.lock.target_id])
		for i in 10:
			a.command(&"attack_press", {"dir": &"auto"})
			await _ticks(4)
			a.command(&"attack_release", {})
			await _ticks(50)
			if float(f.get("hp", 0.0)) <= 0.0:
				end = "beaten"
				break
	if end.begins_with("gone"):
		v.combat_encounters.remove_battle_fighter("ea_foe")
	var eased := await _eased(30.0)
	var near := _about()
	_ok("EA2", eased >= 0.0 and not pc.is_locked(), "%s, %s, the foe %s: arms down after %.1f s, %d townspeople about, lock '%s'" % [where, how, end, eased, near[0], pc.lock.target_id])
	v.combat_encounters.remove_battle_fighter("ea_foe")
	pc.lock.clear()
	await _ticks(30)
