extends SceneTree
## Opens and closes every modal in the real Living Valley and checks what the cursor's owner wants after each
## step (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 3.4): free while anything is open, captured again when the last one
## closes, never stuck. Headless: the owner's wish is checked, not the OS cursor (it cannot be written here).
## Run: godot --headless --path game --script res://actors/player/tests/test_mouse_capture_modals.gd   (exit = failed checks)

var fails := 0
var checks := 0
var _lv: Node
var _mo: MouseCaptureOwner


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _captured() -> bool:
	return _mo.desired_mode() == Input.MOUSE_MODE_CAPTURED


func _step(label: String, open: Callable, close: Callable) -> void:
	open.call()
	await _frames(4)
	_lv.call("sync_modal_input_state", true)
	var free_when_open := not _captured()
	var why := str(_mo.reasons())
	close.call()
	await _frames(4)
	_lv.call("sync_modal_input_state", true)
	check(free_when_open and _captured(), "%s: free while open %s, captured again when closed (left: %s)" % [label, why, _mo.reasons()])


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _frames(240)
	_mo = MouseCaptureOwner.of_tree(self, 0)
	_lv.call("sync_modal_input_state", true)
	check(_mo.gameplay_wants_capture and _captured() and _mo.reasons().is_empty(), "the valley starts captured, with no reason to free the cursor (%s)" % [_mo.reasons()])
	var pc: PlayerController = _lv.get("player_ctrl")
	check(pc != null and pc.view == &"tp" and is_equal_approx(pc.tp_distance, 4.0) and is_zero_approx(pc.tp_shoulder), "the valley starts in third person on the controller's own numbers (boom %.1f, shoulder %.1f)" % [pc.tp_distance, pc.tp_shoulder])
	check(_lv.get("aim_hud") != null and _lv.get("combat_feedback_vfx") != null and pc.lock != null and not pc.lock.providers.is_empty(), "aim HUD adapter, combat feedback VFX and the encounter lock-on provider are mounted")

	var pm: Variant = _lv.get("pause_menu")
	await _step("pause menu", func() -> void: pm.call("open"), func() -> void: pm.call("close", false))
	for scr: String in ["journal", "inventory", "map", "character"]:
		await _step("screen " + scr, func() -> void: _lv.call("action_open_realm_hub", StringName(scr)), func() -> void: _lv.get("hud_orchestrator").call("close_screens"))
	await _step("codex", func() -> void: _lv.call("action_open_codex"), func() -> void: _lv.call("action_close_codex"))
	await _step("notice board", func() -> void: _lv.call("action_open_notice_board"), func() -> void: _lv.call("action_close_notice_board"))
	await _step("atlas", func() -> void: _lv.call("action_open_atlas"), func() -> void: _lv.call("action_close_atlas"))
	await _step("photo mode", func() -> void: _lv.call("action_toggle_photo_mode", true), func() -> void: _lv.call("action_toggle_photo_mode", false))
	await _step("activity station", func() -> void: _lv.call("action_open_activity_station", "travellers_hearth"), func() -> void: _lv.call("action_close_activity_station"))
	await _step("road encounter", func() -> void: _lv.call("action_open_road_encounter", "salt_caravan"), func() -> void: _lv.call("action_close_road_encounter"))
	await _step("wilderness site", func() -> void: _lv.call("action_open_wilderness_site", "herbalist_glade"), func() -> void: _lv.call("action_close_wilderness_site"))
	await _step("chronicle book", func() -> void: _lv.call("action_toggle_book"), func() -> void: _lv.call("action_toggle_book"))

	# Two at once: closing the first must not recapture under the second.
	pm.call("open")
	await _frames(3)
	_lv.call("action_open_atlas")
	await _frames(3)
	_lv.call("sync_modal_input_state", true)
	var both := _mo.reasons().size()
	_lv.call("action_close_atlas")
	await _frames(3)
	_lv.call("sync_modal_input_state", true)
	var still_free := not _captured()
	pm.call("close", false)
	await _frames(3)
	_lv.call("sync_modal_input_state", true)
	check(both >= 1 and still_free and _captured(), "pause over atlas: still free after the atlas closes, captured after the pause menu closes")

	# Focus loss in the middle of play, then a click.
	_mo.simulate_focus(false)
	var free_unfocused := not _captured()
	_mo.simulate_focus(true)
	var waits := _mo.is_waiting_for_click()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.button_mask = MOUSE_BUTTON_MASK_LEFT
	_mo._input(click)
	check(free_unfocused and waits and _captured() and _mo.swallowing_buttons(), "alt-tab away and back: free, waits for a click, the click recaptures and is not an attack")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	_mo._input(up)

	_lv.queue_free()
	await _frames(4)
	check(not _captured() and _mo.reasons().is_empty(), "leaving the valley frees the cursor for the menu (reasons left: %s)" % [_mo.reasons()])
	print("MOUSE CAPTURE MODALS: %d checks, %d failed" % [checks, fails])
	quit(fails)
