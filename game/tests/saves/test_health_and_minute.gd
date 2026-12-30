extends SceneTree
## QA AUDIT_PLAYTEST_2 ("A load heals", "A load turns the clock back"): a load gives back what the save held. New Journey by
## the wizard's buttons, F5 and F9 as the scene runs them, then Continue in a new scene.
##   HM1  F5 at 23 health, 40 stamina, 18:41; fight on, sleep on; F9: 23 health, 40 stamina, 18:41 (stamina comes back as it runs)
##   HM2  the Chronicle takes its next hour nineteen minutes later, as it would have
##   HM3  saved lying beaten: the fall is settled first, he is up with the health its end gives (ValleyDefeat.WAKE); F9 while he lies beaten gives the save's health, and it stays
##   HM4  a save without the fields loads as before: whole, at the Chronicle's minute
##   HM5  Continue from the title: the same health and the same minute
##   godot --headless --path game --script res://tests/saves/test_health_and_minute.gd

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")

var _checks := 0
var _failed := 0


func _initialize() -> void:
	_run()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("  %s %s %s  %s" % ["PASS" if cond else "FAIL", gid, title, str(detail)])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _sky(v: LivingValley) -> float:
	return v.atmosphere_rig.get_hour() * 60.0


func _tick(v: LivingValley) -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func _run() -> void:
	await _frames(2)
	var tmp := OS.get_user_data_dir().path_join("health_and_minute")
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher := DoorTest.make_launcher(self, tmp, "hm")
	await _frames(3)
	var j: Dictionary = DoorTest.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		_gate("HM0", false, "New Journey boots the valley", j.get("error", ""))
		quit(1)
		return
	await _frames(10)
	var day0 := _tick(v) - posmod(_tick(v), 1440)
	# run the sky to 18:41
	v.atmosphere_rig.advance_clock((1121.0 - _sky(v)) * v.atmosphere_rig.day_length_min * 60.0 / 1440.0)
	v.player_actor.vitals.hp = 23.0
	v.player_actor.vitals.stamina = 40.0
	v.player_actor.vitals.spend(0.0)
	var sky0 := _sky(v)
	var saved := bool(v.action_quick_save(true).get("ok", false))
	v.player_actor.vitals.hp = 71.0
	v.player_actor.vitals.stamina = 90.0
	v.living_clock.advance_minutes(300)
	v.atmosphere_rig.advance_clock(300.0)
	await _frames(4)
	var loaded := bool(v.action_quick_load(true).get("ok", false))
	var hp1 := v.player_actor.vitals.hp
	var st1 := v.player_actor.vitals.stamina
	var sky1 := _sky(v)
	_gate("HM1", saved and loaded and absf(sky0 - 1121.0) < 1.0 and is_equal_approx(hp1, 23.0) and absf(st1 - 40.0) < 0.1 and absf(sky1 - sky0) < 0.5,
		"F9 gives back the health, the stamina and the minute of the save", [hp1, st1, sky0, sky1])
	var t1 := _tick(v)
	var per_min := v.atmosphere_rig.day_length_min * 60.0 / 1440.0
	v.atmosphere_rig.advance_clock(17.0 * per_min)
	v.living_clock.pump()
	v.living_clock.flush_jobs()
	v.living_clock.pump()
	var t2 := _tick(v)
	v.atmosphere_rig.advance_clock(3.0 * per_min)
	for i in 3:
		v.living_clock.pump()
	_gate("HM2", t1 == day0 + 1080 and t2 == t1 and _tick(v) == t1 + 60, "the Chronicle's next hour comes at 19:00", [t1 - day0, t2 - day0, _tick(v) - day0, _sky(v)])

	# beaten
	v.player_actor.vitals.hp = 0.0
	v._downed_t = 0.5
	v.action_quick_load(true)
	await _frames(240)
	var hp_kept := v.player_actor.vitals.hp
	v.player_actor.vitals.hp = 0.0
	v._downed_t = 0.5
	v.action_quick_save(true)          # a save settles the fall first (LivingValley.settle_fall): robbed, rescued, in debt ...
	var ending := String(v.last_defeat.get("outcome", ""))
	var as_told := v.player_actor.vitals.max_hp * float((LivingValley._ValleyDefeat.WAKE.get(StringName(ending), {}) as Dictionary).get("hp", -1.0))
	v.action_quick_load(true)
	var hp_up := v.player_actor.vitals.hp
	_gate("HM3", is_equal_approx(hp_kept, 23.0) and is_equal_approx(hp_up, as_told) and not v.player_actor.is_down(),
		"beaten before the load: the save's health; saved beaten: up as after a fall", [hp_kept, hp_up])

	# beaten in the very tick of the save, on dry land: nothing has counted the fall yet
	v.player_actor.vitals.hp = 0.0
	v.player_actor._fall({"attacker": null, "family": &"blade", "kind": &"environment", "dtype": "cut", "zone": &"torso"}, Vector3.ZERO, 0)
	var fell := v.player_actor.is_down()
	var falls := ((v.session.journey as Dictionary).get("defeats", []) as Array).size()
	v.action_quick_save(true)
	var up_again := not v.player_actor.is_down()
	v.action_quick_load(true)
	var falls_in := ((v.session.journey as Dictionary).get("defeats", []) as Array).size()
	_gate("HM6", fell and up_again and falls_in == falls + 1 and not v.player_actor.is_down() and v.player_actor.vitals.hp > 0.0,
		"saved in the tick he falls: the fall is paid and in the save", [fell, up_again, falls, falls_in, v.player_actor.vitals.hp])

	# a save from before the fields
	v.player_actor.vitals.hp = 23.0
	var ps: ValleyEconomySave.PlayerAdapter = v.session.player_save
	var bind := ValleyEconomyBinding.of(v)
	ps.capture_slot = func(s: int) -> Dictionary:
		var d := bind.capture_player_slot(s)
		d.erase("vitals")
		return d
	ps.capture_shared = func() -> Dictionary:
		var d := bind.capture_shared()
		d.erase("clock")
		return d
	v.action_quick_save(true)
	v.action_quick_load(true)
	_gate("HM4", is_equal_approx(v.player_actor.vitals.hp, v.player_actor.vitals.max_hp), "an old save wakes him whole, as before", [v.player_actor.vitals.hp, _sky(v), posmod(_tick(v), 1440)])

	# Continue
	ps = v.session.player_save
	ps.capture_slot = bind.capture_player_slot
	ps.capture_shared = bind.capture_shared
	v.player_actor.vitals.hp = 31.0
	v.atmosphere_rig.advance_clock(7.0 * per_min)
	var sky5 := _sky(v)
	v.action_quick_save(true)
	var path := v.quick_save_path()
	launcher.return_to_menu()
	await _frames(6)
	var r: Dictionary = launcher.load_world_from_save(path)
	await _frames(1)
	var v2 := launcher.active_world as LivingValley
	var hp5 := -1.0
	var sky6 := -1.0
	if v2 != null:
		hp5 = v2.player_actor.vitals.hp
		sky6 = _sky(v2)
	_gate("HM5", is_equal_approx(hp5, 31.0) and absf(sky6 - sky5) < 1.0, "Continue from the title gives the same", [r.get("ok"), hp5, sky5, sky6])
	launcher.queue_free()
	await _frames(4)
	print("HEALTH AND MINUTE: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)
