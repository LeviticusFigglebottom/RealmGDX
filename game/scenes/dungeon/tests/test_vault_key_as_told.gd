extends SceneTree
## In the Sunken Vault the interact key does what the player's HUD says, and nothing where it says nothing. A player's
## session, the hero set down in rings about every altar, brazier, trap, warden, alcove station and door, a real press of
## the interact key at each spot:
##   VK1  what the key did (altar, light, trap, warden, a station, a door, nothing) is what the words named
##   VK2  each of the seven kinds was met at least once, and so was silence
##   VK3  PLANTED FAULT: a door swung where the words name something else (or nothing) is caught by the same comparison
##   godot --headless --path game --script res://scenes/dungeon/tests/test_vault_key_as_told.gd   (exit = failures)

var _p := 0
var _f := 0
var d: Node = null
var hero: RigActor = null


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The deed the HUD's words name.
func _told() -> String:
	var w: String = d.vault_player_hud.prompt_text()
	if w == "":
		return ""
	for row: Array in [["reliquary altar", "altar"], ["alchemist's bench", "alcove:alchemy_bench"], ["sanctified font", "alcove:sanctified_font"],
			["crypt lectern", "alcove:crypt_lectern"], ["vault warden", "warden"], ["door", "door"], ["brazier", "light"], ["plate", "trap"]]:
		if w.to_lower().contains(String(row[0])):
			return String(row[1])
	return "? " + w


var _swung := 0
var _lit_calls := 0


func _press() -> void:
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	root.push_input(ev)


## Presses the key (or runs `instead`) and says what it did.
func _did(instead := Callable()) -> String:
	var hw: Node = d.hazards_warden
	_swung = 0
	var told_light: Dictionary = hw.find_nearest_interactable(d._walker.global_position)
	var was_lit := bool((hw._braziers[told_light["id"]] as Dictionary)["lit"]) if String(told_light["kind"]) == "brazier" else false
	_lit_calls = 0
	if instead.is_valid():
		instead.call()
	else:
		_press()
	await _frames(2)
	var out := ""
	if d.is_reliquary_open():
		out = "altar"
		d.action_close_reliquary()
	elif d.is_hazards_panel_open():
		out = String(hw.active_panel_mode)
		d.action_close_hazards_panel()
	elif d.is_alchemy_alcove_open():
		out = "alcove:" + String(d.alcove_sanctuary.active_station_id)
		d.action_close_alchemy_alcove()
	elif _swung > 0:
		out = "door"
	elif _lit_calls > 0:
		out = "light"
	await _frames(2)
	return out


func _stand(at: Vector3, look: Vector3) -> void:
	hero.global_position = at
	hero.velocity = Vector3.ZERO
	var to := look - (at + Vector3(0.0, 1.55, 0.0))
	d.vault_hero_pc.cam_yaw = atan2(-to.x, -to.z)
	d.vault_hero_pc.cam_pitch = 0.0
	var still := 0                         # until the lens has come round and the door he last swung hangs still
	var was := Transform3D()
	var hung := Vector3.ZERO
	for _i in 240:
		await physics_frame
		await process_frame
		var hang := Vector3.ZERO
		for door: DungeonDoor in d._doors:
			hang += door.handle_position()
		still = still + 1 if d._cam.global_transform.is_equal_approx(was) and hang.is_equal_approx(hung) else 0
		was = d._cam.global_transform
		hung = hang
		if still >= 5:
			break
	d._vault_prompt_accum = 1.0            # the HUD's next look, now
	await _frames(2)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	InputBinder.new(true).apply_slot_to_input_map(0)
	d = load("res://scenes/dungeon/dungeon.tscn").instantiate()
	d.set("player_session_override", 1)
	root.add_child(d)
	for _i in 90:
		await physics_frame
	hero = d.get("vault_hero")
	_ok("VK0", hero != null and d.vault_player_hud != null, "the hero stands in the vault with the player's HUD")
	if hero == null:
		quit(1)
		return
	hero.set_physics_process(false)          # he stays where he is put; the vault still follows him
	for door: DungeonDoor in d._doors:
		door.swung.connect(func(_open: bool, _locked: bool) -> void: _swung += 1)
	d.hazards_warden.connect(&"brazier_ignited", func(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void: _lit_calls += 1)
	var places: Array = [d.get_reliquary_altar_position(), d.hazards_warden.get_warden_position()]
	for b: String in DungeonHazardsWarden.BRAZIER_ORDER:
		places.append(d.hazards_warden.get_brazier_position(b))
	for t: String in DungeonHazardsWarden.TRAP_ORDER:
		places.append(d.hazards_warden.get_trap_position(t))
	for st: String in d.alcove_sanctuary.STATION_ORDER:
		places.append(d.alcove_sanctuary.get_station_position(st))
	for door: DungeonDoor in d._doors:
		places.append(door.handle_position() - Vector3(0.0, 1.0, 0.0))
	var bad: Array[String] = []
	var met := {}
	var spots := 0
	var lit_again := 0
	for c: Vector3 in places:
		for r: float in [1.0, 2.2, 3.3, 3.8, 5.0]:
			for k in 5:
				var a := TAU * k / 5.0 + r
				var at := c + Vector3(sin(a) * r, 0.05, cos(a) * r)
				await _stand(at, c + Vector3(0.0, 1.0, 0.0))
				if hero.global_position.distance_to(at) > 0.3:
					continue                      # inside a wall: the vault has just put him back on the floor
				var told := _told()
				var did := await _did()
				spots += 1
				if told == "light" and did == "" and d.vault_player_hud.prompt_text().begins_with("Look at"):
					did = "light"                # it burns already: he looks at it
					lit_again += 1
				met[told] = int(met.get(told, 0)) + 1
				if told != did:
					bad.append("%.1f m from %s: told '%s', did '%s'" % [r, str(c.round()), told, did])
	_ok("VK1", spots > 200 and bad.is_empty(), "at %d spots the key did what the words named" % spots, "%d bad: %s" % [bad.size(), "; ".join(bad.slice(0, 6))])
	var kinds: Array[String] = ["altar", "light", "trap", "warden", "door", "alcove:alchemy_bench", ""]
	_ok("VK2", kinds.all(func(k: String) -> bool: return met.has(k)), "every kind was met, and silence", str(met))
	var caught := 0
	for c: Vector3 in [places[0], places[1]]:
		await _stand(c + Vector3(1.0, 0.05, 0.0), c)
		var told := _told()
		if told != await _did(func() -> void: (d._doors[0] as DungeonDoor).toggle()):
			caught += 1
	_ok("VK3", caught == 2, "PLANTED FAULT: a door swung at the altar's or the warden's words is caught", str(caught))
	d.queue_free()
	await _frames(4)
	print("VAULT KEY AS TOLD: %d passed, %d failed" % [_p, _f])
	quit(_f)
