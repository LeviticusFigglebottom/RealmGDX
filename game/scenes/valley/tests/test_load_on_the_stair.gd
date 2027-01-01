extends SceneTree
## Somebody goes down at a mouth, and while the card of the stair still stands he loads the journey he saved in the country.
##   SD1  he is where he saved, and stays there: nobody sets him at the foot of the stair afterwards
##   SD2  the load key pressed on the stair (by a pad's button too) does nothing, before the card stands and while it does: he goes down
##   SP1  planted: the stair goes on waiting through the load, and he is down there
## godot --headless --path game --script res://scenes/valley/tests/test_load_on_the_stair.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 200000

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []
var lv: LivingValley = null
var vw: ValleyWorld = null


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 900 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		if lv != null and lv.player_actor != null and lv.player_actor.vitals != null:
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp      # (this proves what the key does, not that he lives)
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("stair_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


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
	var was := vw
	SettlementEntrances.of(lv).enter(e)
	var on_it := 0
	var with_card := 0
	while SiteDescent.is_waiting(lv) and on_it < 20000:
		var d := lv.get_node(NodePath(SiteDescent.NODE_NAME)) as SiteDescent
		if on_it == 1 or (d._veil != null and with_card == 3):
			for down: bool in [true, false]:
				var ev := InputEventAction.new()
				ev.action = &"quick_load"
				ev.pressed = down
				root.push_input(ev)
		with_card += int(d._veil != null)
		on_it += 1
		await process_frame
	await _frames(60)
	_ok(on_it > 2 and with_card > 3 and lv.world == was and lv._in_dungeon and lv.player_actor.global_position.distance_to(home) > 100.0, "SD2 the load key on the stair does nothing, without the card and with it: he goes down",
		"%d frames, %d with the card, below %s" % [on_it, with_card, lv._in_dungeon])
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
