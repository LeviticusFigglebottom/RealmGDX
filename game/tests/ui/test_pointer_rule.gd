extends "res://tests/ui/test_every_card.gd"
## The one rule of the pointer in the real valley (MouseCaptureOwner): free while any page stands, the camera's again when
## it is gone. Every page the game has is opened by test_mouse_every_page.gd and test_mouse_every_card.gd; this is the rule
## for the pages that are not made yet, and for what comes between.
##   PT1  a window of the kit no scene has heard of frees it; shut, or freed while it stands, it gives it back
##   PT2  so does a page known only by the keys it takes; the anvil, which has nothing to point at, does not
##   PT3  Alt-Tab with a page up: no click is owed, coming back or after; with none up the first click only takes the pointer
##   PT4  a page over a page: the upper one shut, the lower keeps it free
##   PT5  he is struck down at a shop's boards: they shut, and up again the camera is his
##   PT6  the four cards that kept it on 31 December: a stall, somebody he owes money, the bed at the Flagon, the notice board
##   godot --headless --path game --script res://tests/ui/test_pointer_rule.gd   (exit = failures; POINTER_PLANT=1: red)

const UiWindowT := preload("res://ui/kit/ui_window.gd")


func _run() -> void:
	print("=== test_pointer_rule ===")
	h = Host.new(self)
	v = await h.open_valley("pointer_rule")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	await h.settle(20)
	_ready_the_world()
	MouseCaptureOwner.gameplay(v, true, 0)
	_owner().simulate_focus(true)
	_shut_all()
	_owner().set_gameplay_capture(true)
	await h.settle(4)
	if OS.get_environment("POINTER_PLANT") != "":
		MouseCaptureOwner.planted_deaf = true
	h.ok(_held(), "PT0 with no page open the camera has the pointer %s" % str(_owner().reasons()))
	await _new_window()
	await _new_holder()
	await _alt_tab()
	await _over()
	await _seen_in_play()
	await _struck_down()
	quit(await h.finish("POINTER_RULE_SUMMARY"))


func _owner() -> MouseCaptureOwner:
	return MouseCaptureOwner.of_tree(self, 0)


func _held() -> bool:
	return _owner().desired_mode() == Input.MOUSE_MODE_CAPTURED


func _new_window() -> void:
	for gone: String in ["hidden", "freed"]:
		var w := UiWindowT.new()
		v.hud.add_child(w)
		await h.settle(2)
		var free := not _held()
		if gone == "hidden":
			w.visible = false
		else:
			w.queue_free()
		await h.settle(2)
		h.ok(free and _held(), "PT1 a window nobody knows: free while it stands, the camera's when it is %s %s" % [gone, str(_owner().reasons())])
		if is_instance_valid(w):
			w.queue_free()


func _new_holder() -> void:
	var keys := KeysOwner.of(v.player_ctrl)
	keys.hold({&"a page of tomorrow": true})
	var free := not _held()
	keys.hold({})
	h.ok(free and _held(), "PT2 a page known only by the keys it takes: free, and given back")
	keys.hold({&"anvil": true})
	h.ok(_held(), "PT2 at the anvil the pointer stays put")
	v.sync_modal_input_state(true)


func _press(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	_owner()._input(e)


func _alt_tab() -> void:
	var o := _owner()
	v.deeds_presenter.call(&"open_stall", 0)
	await h.settle(4)
	o.simulate_focus(false)
	await h.settle(2)
	o.simulate_focus(true)
	await h.settle(2)
	h.ok(not _held() and not o.is_waiting_for_click(), "PT3 away and back with a stall open: the pointer is free, no click is owed")
	_shut_all()
	await h.settle(4)
	h.ok(_held(), "PT3 the stall shut, the camera has it at once %s" % str(o.reasons()))
	o.simulate_focus(false)
	var away := not _held()
	await h.settle(2)
	o.simulate_focus(true)
	await h.settle(2)
	var owed := o.is_waiting_for_click()
	_press(true)
	h.ok(away and owed and _held() and o.swallowing_buttons(), "PT3 away and back in play: the first click takes the pointer and strikes nobody")
	_press(false)


func _over() -> void:
	v.deeds_presenter.call(&"open_stall", 0)
	await h.settle(3)
	v.pause_menu.open()
	await h.settle(3)
	var both := not _held()
	v.pause_menu.close(true)
	paused = false
	await h.settle(3)
	var under := v.hud_orchestrator.is_interaction_card_open()
	h.ok(both and _held() != under, "PT4 the pause menu over a stall: shut, the stall%s" % (" still has the pointer free" if under else " went with it and the camera has it"))
	_shut_all()
	var w := UiWindowT.new()
	v.hud.add_child(w)
	v.deeds_presenter.call(&"open_stall", 0)
	await h.settle(3)
	v.hud_orchestrator.close_interaction_card()
	await h.settle(3)
	h.ok(not _held(), "PT4 a stall over a window: the stall shut, the window keeps it free")
	w.queue_free()
	await h.settle(3)
	h.ok(_held(), "PT4 both gone, the camera has it %s" % str(_owner().reasons()))


func _seen_in_play() -> void:
	var kin: Object = TownKin.new()
	var owed := {"v": 1, "sid": str(int(v.session.active_settlement_id)), "kind": "debt_owed", "pid": "0", "key": "marta_quillfeather",
		"caller": "Marta Quillfeather", "role": "merchant", "world": "", "op": -15, "state": "asked", "step": 0, "start": 0, "day": 0, "quiet": 0}
	for c: Array in [["the stall", func() -> void: v.deeds_presenter.call(&"open_stall", 0)], ["somebody he owes money", func() -> void: kin.call(&"_hear", v, owed)],
			["the bed at the Flagon", func() -> void: ValleyRest.of(v).ask_inn()], ["the notice board", func() -> void: v.deeds_presenter.open_board()]]:
		_shut_all()
		await h.settle(3)
		(c[1] as Callable).call()
		await h.settle(3)
		var up := v.hud_orchestrator.is_interaction_card_open()
		var free := not _held()
		_shut_all()
		await h.settle(3)
		h.ok(up and free and _held(), "PT6 %s: open %s, the pointer free %s, and the camera's again after it %s" % [c[0], up, free, str(_owner().reasons())])


## Last: his fall costs him the day.
func _struck_down() -> void:
	_shut_all()
	v.valley_gear.open_shop("smith")
	await h.settle(4)
	var free := not _held()
	v.player_actor._down()
	for _i in 1500:
		await h.settle(1)
		if not v.player_actor.is_down() and v.player_ctrl.input_enabled:
			break
	await h.settle(10)
	h.ok(free and not v.player_actor.is_down() and v.player_ctrl.input_enabled and _held() and not v.valley_gear.is_exchange_open(),
		"PT5 struck down at the smith's boards, and up again: no page, his keys, the camera %s %s" % [str(_owner().reasons()), str(KeysOwner.of(v.player_ctrl).names())])


func _shut_all() -> void:
	ValleyTalk.of(v).close()
	if v.pause_menu.visible:
		v.pause_menu.close(true)
	var o := v.hud_orchestrator
	if o.is_photo_mode_open():
		o.exit_photo_mode()
	o.close_screens()
	o.close_interaction_card()
	for s: String in v.overhaul_probe_screens():
		v.overhaul_probe_close(s)
	if v.hud.is_any_overlay_open():
		v.hud.close_all_overlays()
	if v.valley_gear.is_exchange_open():
		v.valley_gear.get(&"_exchange").call(&"close")
	paused = false
	v.sync_modal_input_state(true)
