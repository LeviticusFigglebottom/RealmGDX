extends "res://scenes/valley/tests/test_site_moments_played.gd"
## Somebody goes down at a mouth, and while the card of the stair still stands he loads the journey he saved in the country.
##   SD1  he is where he saved, and stays there: nobody sets him at the foot of the stair afterwards
##   SP1  planted: the stair goes on waiting through the load, and he is down there
## godot --headless --path game --script res://scenes/valley/tests/test_load_on_the_stair.gd


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	vw = lv.world
	vw.arrival_timeout_s = 280.0
	while vw.is_held(lv.player_actor):
		await physics_frame
	await _frames(20)
	lv.action_quick_save(true)
	var home := lv.player_actor.global_position
	var e: Dictionary = (vw.region.design.entrances as Array)[0]
	for planted: bool in [false, true]:
		SiteDescent.planted_kept = planted
		if lv._in_dungeon:
			lv.action_toggle_dungeon()
			await _frames(10)
		if vw.site_dungeons != null:
			vw.site_dungeons._drain(int(e["slot"]))
			vw.site_dungeons.unmount(int(e["slot"]))
		SettlementEntrances.of(lv).enter(e)
		var waited := SiteDescent.is_waiting(lv)
		lv.action_quick_load(true)
		vw = lv.world
		vw.arrival_timeout_s = 280.0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < WAIT_MS and (vw.is_held(lv.player_actor) or SiteDescent.is_waiting(lv)):
			await physics_frame
		await _frames(120)
		var off := lv.player_actor.global_position.distance_to(home)
		if planted:
			_ok(waited and lv._in_dungeon, "SP1 planted: the stair goes on through the load, and he is down there", "waited %s, %.1f m from where he saved" % [waited, off])
		else:
			_ok(waited and not lv._in_dungeon and off < 3.0, "SD1 loaded on the stair, he stands where he saved, and stays", "waited %s, below %s, %.1f m off" % [waited, lv._in_dungeon, off])
	SiteDescent.planted_kept = false
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
