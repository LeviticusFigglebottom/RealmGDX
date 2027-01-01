extends SceneTree
## The roll on the run key (PlayerController.ROLL_TAP_S), in the real valley and by the real input path.
##   RL1  a short tap of Shift rolls, standing and walking; held he runs and does not roll; with the run as a switch only Alt rolls
##   RL2  the same at 60 and at 15 drawn frames a second: a tap of a tenth of a second rolls, half a second does not
##   RL3  a quick tap (0.06 s) in whose middle one frame takes a quarter of a second still rolls; held for 0.4 s in all, that hitch in it, he runs
## The taps are timed by the clock, as a hand's are, and the game draws as fast as it can or as slowly as the row says.
##   PLANT (ROLL_PLANT=1: the run is a switch from the start) the taps must go red
##   godot --headless --path game --script res://tests/ui/test_roll_key.gd

const Host := preload("res://tests/ui/text_fit_host.gd")

const HITCH_MOST_MS := 330     # half of the tap (30), the hitch (250) and three frames at 60 a second (50)

var h: Host
var v: LivingValley
var took_ms := 0                # how long the last press really was: a busy machine adds frames of its own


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


func _rolled(secs: float) -> bool:
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < until:
		if v.player_actor.fsm.state == ActionFSM.State.DODGE:
			return true
		await physics_frame
	return false


## Shift down for `secs` of the clock (and one drawn frame at least), with one frame of `hitch` seconds in the middle.
## Returns the drawn frames it was down.
func _press(secs: float, hitch := 0.0) -> int:
	var t0 := Time.get_ticks_msec()
	var f0 := Engine.get_process_frames()
	_key(KEY_SHIFT, true)
	await process_frame
	if hitch > 0.0:                 # half of the press, then the game hangs; a finger does not wait for it, it lets go when its time is up
		while Time.get_ticks_msec() - t0 < int(secs * 500.0):
			await process_frame
		OS.delay_msec(int(hitch * 1000.0))
		await process_frame
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await process_frame
	_key(KEY_SHIFT, false)
	took_ms = Time.get_ticks_msec() - t0
	return Engine.get_process_frames() - f0


## Until he stands with his breath back.
func _rest() -> void:
	for _i in 600:
		await physics_frame
		var vit: Vitals = v.player_actor.vitals
		if _i > 60 and v.player_actor.fsm.state != ActionFSM.State.DODGE and vit.stamina >= vit.max_stamina * 0.9:
			break


func _rolls() -> void:
	await _rest()
	for fps: int in [0, 60, 15]:
		Engine.max_fps = fps
		var at := "as fast as it draws" if fps == 0 else "at %d frames a second" % fps
		for walk: bool in [false, true]:
			_key(KEY_W, walk)
			await create_timer(0.3).timeout
			var n := await _press(0.1)
			h.ok(await _rolled(0.6), "RL2 %s, %s: Shift tapped, he rolls (%d frames)" % [at, "walking" if walk else "standing", n])
			_key(KEY_W, false)
			await _rest()
		_key(KEY_W, true)
		var n2 := await _press(0.6)
		var ran := v.player_actor.sprint_ramp > 0.3
		var rolled := await _rolled(0.4)
		_key(KEY_W, false)
		h.ok(ran and not rolled, "RL2 %s: Shift held, he runs and lets go without a roll (%s, %s, %d frames)" % [at, ran, rolled, n2])
		await _rest()
	Engine.max_fps = 60
	for walk: bool in [false, true]:
		_key(KEY_W, walk)
		await create_timer(0.3).timeout
		var seen := await _tap_over_hitch("walking" if walk else "standing", walk)
		h.ok(bool(seen["fit"]) and bool(seen["rolled"]), "RL3 %s: a tap over a hitch of 250 ms rolls %s" % ["walking" if walk else "standing", str(seen)])
		_key(KEY_W, false)
		await _rest()
	PlayerController.planted_reads_late = true
	var late := await _tap_over_hitch("planted", false)
	PlayerController.planted_reads_late = false
	h.ok(bool(late["fit"]) and not bool(late["rolled"]), "RL3 planted, the press measured to the frame that reads its end: the same tap is a run %s" % str(late))
	await _rest()
	_key(KEY_W, true)
	var n4 := await _press(0.4, 0.25)
	h.ok(not await _rolled(0.6), "RL3 held for 0.4 s with that hitch in it: a run, no roll (%d frames)" % n4)
	_key(KEY_W, false)
	await _rest()
	Engine.max_fps = 0
	v.player_ctrl.input_binder.set_hold_toggle_mode(0, "sprint", true)
	await _press(0.1)
	var by_shift := await _rolled(0.4)
	await _press(0.1)
	await _rest()
	_key(KEY_ALT, true)
	await h.settle(2)
	_key(KEY_ALT, false)
	h.ok(not by_shift and await _rolled(0.6), "RL1 where the run is a switch, Alt rolls and Shift does not")
	v.player_ctrl.input_binder.set_hold_toggle_mode(0, "sprint", false)


## A tap of 0.06 s with a hitch of 250 ms inside it. A press proves something about that hitch only when the machine added no more
## of its own: judged by its measured length and its frames alone (more than two, or the two-frame rule would answer), never by
## what came of it. Every press is printed, the thrown-out ones too.
func _tap_over_hitch(at: String, walk: bool) -> Dictionary:
	var out := {}
	for i in 8:
		_key(KEY_W, walk)
		await create_timer(0.3).timeout
		var n := await _press(0.06, 0.25)
		var ms := took_ms
		out = {"press": i + 1, "ms": ms, "frames": n, "fit": ms >= 250 and ms <= HITCH_MOST_MS and n >= 3}
		out["rolled"] = await _rolled(0.6)
		print("  INFO RL3 %s: %s" % [at, str(out)])
		if bool(out["fit"]):
			break
		_key(KEY_W, false)
		await _rest()
	return out
