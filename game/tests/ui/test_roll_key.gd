extends SceneTree
## The roll on the run key (PlayerController.ROLL_TAP_S), in the real valley and by the real input path.
##   RL1  Shift tapped rolls, Shift held runs and does not roll; with the run as a switch only Alt rolls
##   PLANT (ROLL_PLANT=1: the run is a switch from the start) the first row must go red
##   godot --headless --path game --script res://tests/ui/test_roll_key.gd

const Host := preload("res://tests/ui/text_fit_host.gd")

var h: Host
var v: LivingValley


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	h = Host.new(self)
	v = await h.open_valley("roll_key")
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_interaction_card()
	v.hud_orchestrator.close_screens()
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	MouseCaptureOwner.gameplay(v, true, 0)
	v.sync_modal_input_state(true)
	await h.settle(20)
	if OS.get_environment("ROLL_PLANT") == "1":
		v.player_ctrl.input_binder.set_hold_toggle_mode(0, "sprint", true)
	await _rolls()
	quit(await h.finish("ROLL_KEY_SUMMARY"))


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	await h.settle(3)
	_key(code, false)
	await h.settle(3)


func _rolled(frames: int) -> bool:
	for _i in frames:
		if v.player_actor.fsm.state == ActionFSM.State.DODGE:
			return true
		await h.settle(1)
	return false


func _rolls() -> void:
	await h.settle(60)
	_key(KEY_SHIFT, true)
	await h.settle(4)
	_key(KEY_SHIFT, false)
	h.ok(await _rolled(12), "RL1 Shift tapped: he rolls")
	await h.settle(90)
	_key(KEY_W, true)
	_key(KEY_SHIFT, true)
	await h.settle(40)
	var ran := v.player_actor.sprint_ramp > 0.5
	_key(KEY_SHIFT, false)
	var rolled := await _rolled(12)
	_key(KEY_W, false)
	h.ok(ran and not rolled, "RL1 Shift held: he runs, and lets go without a roll (%s, %s)" % [ran, rolled])
	await h.settle(60)
	v.player_ctrl.input_binder.set_hold_toggle_mode(0, "sprint", true)
	_key(KEY_SHIFT, true)
	await h.settle(4)
	_key(KEY_SHIFT, false)
	rolled = await _rolled(12)
	await _tap(KEY_SHIFT)
	await h.settle(30)
	_key(KEY_ALT, true)
	await h.settle(2)
	_key(KEY_ALT, false)
	h.ok(not rolled and await _rolled(12), "RL1 where the run is a switch, Alt rolls and Shift does not")
	v.player_ctrl.input_binder.set_hold_toggle_mode(0, "sprint", false)
