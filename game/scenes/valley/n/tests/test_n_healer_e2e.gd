extends SceneTree
## Lane N repair (QA audit 1 round 2, item 4 of the new findings; docs/cloud/n/reach/fix_healer.md): Matron Edyth said
## "You look hale enough to me" to a fighter at hp 25 of 100 and offered no button. Played as QA plays: New Journey
## through the wizard with the world rule "Needs: full" (the option row's set_knob), then the move key held with the
## camera turned toward her door, E through Input.parse_input_event, the card's button pressed as a click sends it.
##   HE01 HURT_CARD  hurt (hp 25 of 100: the barrow's blows, a code call), at her door the HUD names the healer and E
##                   opens her card (the words and the act from one pick: the first run here read "Talk to Pip Marsh"
##                   while E opened her card); it speaks to the hurt and offers to dress the wounds, priced by the wound
##   HE02 DRESS      the click: paid once, half an hour passes, the body is whole (vitals and the purse's record)
##   HE03 WHOLE      whole again, E: "hale enough", no dressing offered, nothing to pay (no press-again service)
##   HE04 ERRORS     0 script errors
## Planted fault (HE_PLANT): a body 1 hp short is offered the dressing at the floor price, and a whole one is not; the
## price check of HE01 would catch a price that ignored the wound (a flat price equal for 25 and 99 hp).
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_healer_e2e.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const LJ := preload("res://tests/life/life_journey.gd")


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var v: LivingValley = null
var trap := ErrorTrap.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func tick() -> int:
	var c := int(v.session._current_chronicle_tick())
	var rig: Variant = v.get(&"atmosphere_rig")
	if rig == null:
		return c
	var d := posmod(int(float(rig.call(&"get_hour")) * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


const DRESS_FLOOR_CP := 3    # ValleyNeeds.DRESS_MIN_CP, pinned here so the unfixed tree still parses


func dprice(n: Node) -> int:
	return int(n.call(&"dressing_price", v.local_slot)) if n.has_method(&"dressing_price") else -1


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


func go(to: Vector3, stop := 1.0) -> String:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var best := INF
	var best_t := start
	while Time.get_ticks_msec() - start < 60000:
		var p := v.player_actor.global_position
		var left := Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or v._is_any_modal_open():
			break
		if left < best - 0.3:
			best = left
			best_t = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - best_t > 4000:
			break
		look_at(to)
		await physics_frame
	Input.action_release(&"move_forward")
	await _frames(2)
	var p2 := v.player_actor.global_position
	if Vector2(to.x - p2.x, to.z - p2.z).length() <= stop + 0.5:
		look_at(to)
		return "keys"
	await LJ.walk_to(self, v, to, stop)
	return "keys+step"


func close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)


func _run() -> void:
	print("test_n_healer_e2e: QA audit 1 round 2 (the healer refuses the hurt) by keys")
	var tmp := OS.get_user_data_dir().path_join("n_healer_e2e")
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp.path_join("saves")
	launcher.prefs_dir = tmp.path_join("prefs")
	launcher.slot = 0
	root.add_child(launcher)
	await _frames(3)
	# The New Journey wizard with "Needs: full" picked as its option row picks it (as test_n_needs_e2e).
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	menu.schema_config.set_knob("player.needs", "full")
	var booted := menu.start_watch_world(5)
	var cfg: Dictionary = {}
	if bool(booted.get("ok", false)):
		var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
		var sid := int((roster[0] as Dictionary)["id"])
		var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
		var bgs: Array = gen.get("backgrounds", []) as Array
		menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary)["id"]))
		cfg = menu.launch_new_world()
	await _frames(6)
	v = launcher.active_world as LivingValley
	if v == null or v.session == null or not bool(cfg.get("ok", false)):
		_ok("BOOT", "New Journey (Needs: full) reaches the valley", false, str(cfg.get("error", booted.get("error", ""))))
		quit(1)
		return
	await _frames(90)
	await close_all()
	var n := ValleyNeeds.of(v)
	var hd := n.point("healer_door")

	# HE01: hurt, to her door, E.
	var vit := v.player_actor.vitals
	vit.hp = 25.0                    # code: the barrow's blows (QA's fighter stood at her door at hp 25 of 100)
	var via := await go(hd + Vector3(1.2, 0.0, 0.0), 0.6)
	look_at(hd)
	await _frames(3)
	var prompt := v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""
	await key(KEY_E)
	await _frames(6)
	var ids := LJ.card_ids(v)
	var p25 := int(ceil(75.0 / 5.0))        # a copper for every 5 hp missing (ValleyNeeds.DRESS_HP_PER_CP)
	_ok("HE01", "hurt at hp 25, E on '%s' offers the dressing at a price by the wound" % prompt,
		prompt.contains("healer") and n.card_open_kind() == "healer" and ids.has("dress") and dprice(n) == p25,
		"via %s, card %s, price %d" % [via, str(ids), dprice(n)])

	# HE02: the click.
	var p0 := purse()
	var t0 := tick()
	var price := dprice(n)
	var clicked := LJ.press_card(v, "dress")
	await _frames(6)
	var surf_hp := int(v.session.surfaces.player_state(v.local_slot).get("hp", 0))
	_ok("HE02", "the dressing: paid once, half an hour, the body whole",
		clicked and p0 - purse() == price and price > 0 and absi(tick() - t0 - 30) <= 1 and is_equal_approx(vit.hp, vit.max_hp)
		and surf_hp == int(v.session.surfaces.player_state(v.local_slot).get("max_hp", 100)),
		"purse %+d (price %d), clock +%d, hp %.0f/%.0f, record %d" % [purse() - p0, price, tick() - t0, vit.hp, vit.max_hp, surf_hp])
	await close_all()

	# HE03: whole: nothing to dress, nothing to pay.
	p0 = purse()
	look_at(hd)
	await key(KEY_E)
	await _frames(6)
	ids = LJ.card_ids(v)
	_ok("HE03", "whole again: no dressing on her card, nothing paid", n.card_open_kind() == "healer" and not ids.has("dress") and purse() == p0,
		"card %s" % str(ids))
	await close_all()

	# HE_PLANT: the price follows the wound (a flat price would pass HE01's offer but not this).
	vit.hp = vit.max_hp - 1.0
	var p_scratch := dprice(n)
	vit.hp = vit.max_hp
	_ok("HE_PLANT", "planted fault: a scratch costs the floor, a whole body nothing, unlike hp 25", p_scratch == DRESS_FLOOR_CP and dprice(n) == 0 and p_scratch < p25,
		"scratch %d, whole %d, hp 25 %d" % [p_scratch, dprice(n), p25])

	_ok("HE04", "0 script errors", trap.count == 0, str(trap.lines))
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)
	print("test_n_healer_e2e: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
