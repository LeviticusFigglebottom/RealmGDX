extends SceneTree
## A door is a door in a fight too (lead: "it must never look locked because a wolf is near"): a real shut door of a real
## dungeon, a wolf two metres behind the hero.
##   DF1  before the door, in peace, the key's words are the door's
##   DF2  with the wolf at his back they are the same, and the key works the lock
##   DF3  a chest, a trap and a hidden key are not offered then; a lever that works a gate is
## godot --headless --path game --script res://scenes/valley/tests/test_door_in_a_fight.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _n := 0
var _fails := 0


func _ok(id: String, good: bool, what: String) -> void:
	_n += 1
	_fails += int(not good)
	print("  [%s] [%s] %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	create_timer(840.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	var lv := (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("door_in_a_fight_tmp")
	lv.valley_seed = 1
	lv.autosave_root = tmp.path_join("saves")
	lv.prefs_dir = tmp.path_join("prefs")
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(10)
	var a := lv.player_actor
	lv.world.arrival_timeout_s = 280.0
	lv.world.ensure_dungeon(0)
	var wolf := {"id": "test_wolf", "valid": true, "aggro": true, "hostile": true, "height": 1.0, "radius": 0.4}
	var on := [false]
	lv.player_ctrl.lock.providers.clear()                 # the place's own dwellers are not asked
	lv.player_ctrl.lock.providers.append(func(_slot: int) -> Array: return [wolf] if on[0] else [])
	var tried := 0
	for e: Dictionary in lv.world.region.design.entrances:
		var s := int(e["slot"])
		if tried > 0 or lv.world.site_dungeon_slot(s, 0) == null:
			continue
		var many := ((lv.world.site_dungeons.state(s).get("plan", {}) as Dictionary).get("levels", []) as Array).size()
		for level in maxi(1, many):
			if tried > 0 or lv.world.site_dungeon_slot(s, level) == null:
				continue
			var sd := lv.world.site_dungeons
			var spots: Dictionary = (sd.state(s).built as Dictionary).get("mission_points", {})
			for id: String in spots:
				if tried > 0 or not id.begins_with("lock:") or String((spots[id] as Dictionary).get("lock_kind", "")) != "key":
					continue
				on[0] = false
				var at := sd._stand_world(s, (spots[id] as Dictionary).pos as Vector3i)
				lv.world.teleport_player(a, at)
				lv._in_dungeon = true
				await _frames(4)
				var t0 := Time.get_ticks_msec()
				while lv.world.is_held(a) and Time.get_ticks_msec() - t0 < 60000:
					await physics_frame
				if lv.site_dungeon_slot_here() != s or String(sd.nearest_use(s, a.global_position).get("id", "")) != id:
					continue
				tried += 1
				a.vitals.hp = a.vitals.max_hp
				var peace := lv.interact_prompt()
				_ok("DF1", peace != "" and ValleyKeyGate.fight_on(lv) == &"", "site %d, level %d, %s: \"%s\"" % [s, level, id, peace])
				# two metres behind him, on whichever side has the room
				var seen := false
				for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
					wolf["feet"] = a.global_position + side * 2.0
					wolf["point"] = (wolf["feet"] as Vector3) + Vector3.UP * 0.8
					on[0] = true
					await _frames(2)
					if ValleyKeyGate.fight_on(lv) == &"foes":
						seen = true
						break
				_ok("DF2", seen and lv.interact_prompt() == peace, "a wolf two metres behind him: \"%s\" still" % lv.interact_prompt())
				_ok("DF2", lv.site_dungeon_interact(), "and the key works the door")
				_ok("DF3", not ValleyKeyGate.fight_keeps_point("reward:0", {}) and not ValleyKeyGate.fight_keeps_point("trap:0", {"kind": "trap"}) and not ValleyKeyGate.fight_keeps_point("key:lock1", {"kind": "key"}) and ValleyKeyGate.fight_keeps_point("key:lock1", {"kind": "lever"}),
					"a chest, a trap and a hidden key wait until it is over; a gate's lever does not")
	_ok("DF1", tried == 1, "there was a shut door to stand at")
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_n - _fails, _n, _fails])
	quit(1 if _fails > 0 else 0)
