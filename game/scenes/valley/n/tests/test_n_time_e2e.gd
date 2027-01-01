extends SceneTree
## Lane N time and sleep (QA audit 1 item 8; docs/cloud/n/reach/fix_time.md), played as QA's first-timer and explorer
## played it (game/tests/qa/qa_play_lib.gd on claude/cloud-qa-play1): New Journey through the wizard (LifeJourney),
## then keys through Input.parse_input_event (N, E), the move key held with the camera turned toward the Flagon, and
## the card's buttons pressed as a click sends them. The clock read is the one the player sees: the Chronicle's tick
## set to the sky's minute (QA's `tick()`).
##   TM01 WAIT_KEY    N in the walked valley opens a card to pass the time (QA: no wait in the valley)
##   TM02 WAIT_HOUR   "Wait an hour" moves the clock the player sees one hour, and the Chronicle with it
##   TM03 ASK_DAY     E on "Rest at the Tavern" by day asks on a card and sleeps nobody: no room by day, the clock and
##                    the purse do not move (QA: E slept 8 h at 07:00 and by day, no question)
##   TM04 DUSK        the Flagon card's "until dusk" brings the clock to dusk, by the sun of that day (DayLight), the card left standing for
##                    20 of the sky's minutes before the button (the length was counted when it opened: 20 minutes late)
##   TM05 ASK_NIGHT   by night E asks first: the card offers the room, nothing happens before the click
##   TM06 SLEEP       the click sleeps until first light: 07:00 the next day, the room's rate paid once
##   TM07 ONE_NIGHT   at 07:00 after the night the Flagon lets no room (one sleep a night)
##   TM08 MIDNIGHT    a sleep at the last minutes before midnight wakes at 07:00 the next morning, not a day later
##                    (QA: 23:54 woke 07:00 two days later, +1866 min)
##   TM09 DEFEAT      downed and woken: the hours the toast names pass on the clock the player sees (QA: "Hours
##                    have passed" and the sky moved 4 minutes). The blow is a code call (the down itself).
##   TM12 MEND        a night's room mends the body the defeat hurt (QA round 2: hp 31 of 100 after three nights)
##   TM11 LOAD        F5, half a day waited, F9: the sky reads the saved hour again (QA round 2: F9 kept the sky)
##   TM10 ERRORS      0 script errors
## Planted fault (TM_PLANT): the midnight sleep's old arithmetic (the sky's minute added to the Chronicle's day start) is
## run on TM08's state and must land elsewhere than TM08 wants, or TM08 would not catch it. On the unfixed tree TM01-TM09
## fail by the player's own steps (no wait card, E sleeps at once, the day lost, the defeat's hours off the sky).
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_time_e2e.gd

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


# ------------------------------------------------------------------ eyes (QA's)

func chron() -> int:
	return int(v.session._current_chronicle_tick())


## The minute the player sees: the Chronicle's minute refined by the sky clock's hour (qa_play_lib.gd `tick()`).
func tick() -> int:
	var c := chron()
	var rig: Variant = v.get(&"atmosphere_rig")
	if rig == null:
		return c
	var d := posmod(int(float(rig.call(&"get_hour")) * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


func hm(t: int) -> String:
	var m := posmod(t, 1440)
	return "d%d %02d:%02d" % [int(t / 1440), int(m / 60), m % 60]


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func rests() -> int:
	return int(v.session.surfaces.player_state(v.local_slot).get("rest_count", 0))


func card_ids() -> PackedStringArray:
	return LJ.card_ids(v)


func hud_prompt() -> String:
	return v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""


# ------------------------------------------------------------------ hands (QA's)

func key(kc: Key, hold_frames := 1) -> void:
	await LJ.read_first(self, v)
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(hold_frames if pressed else 2)


func press_card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(4)
	return ok


func close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)
	if v.pause_menu != null and v.pause_menu.visible:
		await key(KEY_ESCAPE)


func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


## Holds the move key with the camera turned toward `to` (the controller walks); where the body sticks, LifeJourney's
## stepping carries it the rest (printed as "step").
func go(to: Vector3, stop := 0.8) -> String:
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
		return "keys"
	await LJ.walk_to(self, v, to, stop)
	return "keys+step"


## What the HUD says where the night is asked for.
func _bed_words() -> String:
	return preload("res://ui/kit/screen_words.gd").w("valley.hall.prompt_bed") if FlagonDoor.of(v).own_hall() else "Rest"


## To the Flagon's forecourt as QA's sleep_flagon goes, but where the HUD offers the rest (two steps out from its door,
## inside the prompt's 3 m), looking away from the door.
## In a journey of the town's own hall: in by the door, and to the bar's end, where the bed is asked for.
func to_flagon() -> String:
	if FlagonDoor.of(v).own_hall():
		return "bar" if await LJ.stand_for_rest(self, v) else "no bar"
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var via := await go(door + od * 2.2, 0.5)
	look_at(door + od * 10.0)
	await _frames(3)
	return via


# ------------------------------------------------------------------ the run

func _run() -> void:
	print("test_n_time_e2e: QA audit 1 item 8 by keys")
	var j: Dictionary = await LJ.begin(self, "n_time")
	v = j.get("v")
	if not bool(j.get("ok", false)) or v == null:
		_ok("BOOT", "New Journey reaches the valley", false, String(j.get("error", "")))
		quit(1)
		return
	await _frames(90)
	await close_all()
	print("  start %s, purse %d, prompt '%s'" % [hm(tick()), purse(), hud_prompt()])

	# TM01/TM02: the wait key where the journey starts.
	var t0 := tick()
	await key(KEY_N)
	var ids := card_ids()
	_ok("TM01", "N opens a card to pass the time", ids.has("wait_hour"), str(ids))
	var c0 := chron()
	if ids.has("wait_hour"):
		await press_card("wait_hour")
	var moved := tick() - t0
	_ok("TM02", "'Wait an hour' moves the clock the player sees one hour, the Chronicle with it",
		absi(moved - 60) <= 2 and chron() - c0 >= 0 and chron() - c0 <= 120 and absi(tick() - chron()) < 60,
		"sky +%d, chronicle +%d (%s)" % [moved, chron() - c0, hm(tick())])
	await close_all()

	# Bring the day to morning light if the journey began at night (waiting, the way a player would).
	var guard := 0
	while (posmod(tick(), 1440) >= 18 * 60 or posmod(tick(), 1440) < 7 * 60) and guard < 14:
		guard += 1
		await key(KEY_N)
		await press_card("wait_hour")
		await close_all()

	# TM03: E at the Flagon by day.
	var via := await to_flagon()
	var hp := hud_prompt()
	var p0 := purse()
	var r0 := rests()
	t0 = tick()
	await key(KEY_E)
	await _frames(8)
	ids = card_ids()
	var t_card := Time.get_ticks_msec()
	_ok("TM03", "E on '%s' by day asks on a card and sleeps nobody" % hp,
		hp.contains(_bed_words()) and not ids.is_empty() and not ids.has("sleep") and ids.has("wait_dusk") and tick() - t0 <= 2 and purse() == p0 and rests() == r0,
		"via %s, %s, card %s, clock +%d, purse %+d, rests %+d" % [via, hm(tick()), str(ids), tick() - t0, purse() - p0, rests() - r0])

	# TM04: sit until dusk, the card left standing for 20 of the sky's minutes first.
	var stood := tick()
	while ids.has("wait_dusk") and tick() - stood < 20 and Time.get_ticks_msec() - t_card < 90000:
		await process_frame
	stood = tick() - stood
	if ids.has("wait_dusk"):
		await press_card("wait_dusk")
	await close_all()
	var m := posmod(tick(), 1440)
	var dusk := ValleyRest.dusk_minute()
	_ok("TM04", "'until dusk' brings the clock to that day's dusk (%s), however long the card stood" % ValleyRest.clock_text(dusk), stood >= 20 and not is_nan(DayLight.today) and m >= dusk and m <= dusk + 2,
		"%s, the card stood %d minutes" % [hm(tick()), stood])

	# TM05/TM06: by night E asks, and the click sleeps to first light.
	await to_flagon()
	p0 = purse()
	r0 = rests()
	t0 = tick()
	var day0 := int(t0 / 1440)
	await key(KEY_E)
	await _frames(8)
	ids = card_ids()
	_ok("TM05", "by night E offers the room and does nothing before the click", ids.has("sleep") and tick() - t0 <= 2 and purse() == p0 and rests() == r0,
		"card %s, clock +%d, purse %+d" % [str(ids), tick() - t0, purse() - p0])
	var rate := int(v.session.surfaces.room_rate(&"sunken_flagon"))
	if ids.has("sleep"):
		await press_card("sleep")
	await _frames(10)
	await close_all()
	var t1 := tick()
	_ok("TM06", "the room sleeps until 07:00 the next day, its rate paid once",
		posmod(t1, 1440) == 7 * 60 and int(t1 / 1440) == day0 + 1 and p0 - purse() == rate and rests() == r0 + 1,
		"%s -> %s (+%d), purse %+d (rate %d), rests %+d" % [hm(t0), hm(t1), t1 - t0, purse() - p0, rate, rests() - r0])

	# TM07: no second room after the night.
	await to_flagon()
	r0 = rests()
	t0 = tick()
	await key(KEY_E)
	await _frames(8)
	ids = card_ids()
	_ok("TM07", "at %s after the night no room is let (one sleep a night)" % hm(t0), not ids.is_empty() and not ids.has("sleep") and rests() == r0 and tick() - t0 <= 2,
		"card %s, clock +%d" % [str(ids), tick() - t0])
	await close_all()

	# TM08: the last minutes before midnight. Waits to 23:00, then the clock runs on its own (real seconds) past 23:40.
	for wid: String in ["wait_midday", "wait_dusk"]:
		await key(KEY_N)
		await press_card(wid)
		await close_all()
	for _h in 5:
		if posmod(tick(), 1440) > 22 * 60 + 5:           # (dusk was later than 18:00: fewer hours are left)
			break
		await key(KEY_N)
		await press_card("wait_hour")
		await close_all()
	var end := Time.get_ticks_msec() + 120000
	while posmod(tick(), 1440) < 23 * 60 + 40 and posmod(tick(), 1440) >= 12 * 60 and Time.get_ticks_msec() < end:
		await process_frame
	# QA's explorer was downed at 23:40 and the Chronicle alone moved 4 hours (the old defeat): the same state here.
	v.living_clock.advance_minutes(240)   # code: the Chronicle moved alone (the old ValleyDefeat.apply)
	await _frames(3)
	await to_flagon()
	t0 = tick()
	if not hud_prompt().contains(_bed_words()):      # somebody stands in the way: a player waits for the words
		await LJ.stand_for_rest(self, v)
		t0 = tick()
	var c_before := chron()
	var plant_target := -1
	var rig: AtmosphereRig = v.get(&"atmosphere_rig") as AtmosphereRig
	if rig != null:
		var sky := clampi(int(floor(rig.get_hour() * 60.0 + 0.0001)), 0, 1439)
		var to_wake := posmod(7 * 60 - sky, 1440)
		plant_target = c_before - posmod(c_before, 1440) + sky + to_wake   # the old sleep_until_morning arithmetic
	p0 = purse()
	var asked := hud_prompt()
	var who_had := str(v.interact_target().get("id", "nothing"))
	await key(KEY_E)
	await _frames(8)
	var at_door := "before the key '%s' (%s), after it '%s', card %s" % [asked, who_had, hud_prompt(), str(card_ids())]
	if card_ids().has("sleep"):
		await press_card("sleep")
	await _frames(10)
	await close_all()
	t1 = tick()
	var want := t0 - posmod(t0, 1440) + 1440 + 7 * 60
	_ok("TM08", "a sleep at %s (Chronicle %s) wakes at 07:00 the next morning" % [hm(t0), hm(c_before)], t1 == want and t1 - t0 <= 8 * 60,
		"woke %s (+%d), want %s; %s" % [hm(t1), t1 - t0, hm(want), at_door])
	_ok("TM_PLANT", "planted fault: the old arithmetic on this state wakes elsewhere, so TM08 catches it", plant_target != want,
		"old target %s, Chronicle then %s, want %s" % [hm(plant_target), hm(c_before), hm(want)])

	# TM09: downed and woken.
	await close_all()
	t0 = tick()
	v.player_actor._down()             # code: the blow (QA was downed in the barrow by its occupants)
	await _frames(3)
	var hours := int(v.defeat_plan.get("hours", 0))
	var end2 := Time.get_ticks_msec() + 15000
	while v.player_actor.is_down() and Time.get_ticks_msec() < end2:
		await process_frame
	await _frames(6)
	var woke: Dictionary = v.last_defeat
	_ok("TM09", "the defeat's %d hours pass on the clock the player sees" % hours,
		hours > 0 and absi((tick() - t0) - hours * 60) <= 3 and not v.player_actor.is_down(),
		"%s -> %s (+%d), outcome %s: %s" % [hm(t0), hm(tick()), tick() - t0, String(woke.get("outcome", "")), String(woke.get("text", ""))])

	# TM12: the defeat left the body hurt; a night's room mends it (QA round 2: hp 31 of 100 after three paid nights).
	var hurt := v.player_actor.vitals.hp
	await close_all()
	await key(KEY_N)
	if card_ids().has("wait_dusk"):
		await press_card("wait_dusk")
	await close_all()
	await to_flagon()
	await key(KEY_E)
	await _frames(8)
	if card_ids().has("sleep"):
		await press_card("sleep")
	await _frames(10)
	await close_all()
	_ok("TM12", "a night at the Flagon mends the body", hurt < v.player_actor.vitals.max_hp and is_equal_approx(v.player_actor.vitals.hp, v.player_actor.vitals.max_hp),
		"hp %.0f -> %.0f of %.0f, %s" % [hurt, v.player_actor.vitals.hp, v.player_actor.vitals.max_hp, hm(tick())])

	# TM11: F5, half a day waited, F9: the sky is the saved hour again (QA round 2: F9 kept the sky of the moment).
	var saved_at := tick()
	await key(KEY_F5)
	await _frames(20)
	await key(KEY_N)
	if card_ids().has("wait_midday"):
		await press_card("wait_midday")
	await close_all()
	var waited := tick() - saved_at
	await key(KEY_F9)
	await _frames(40)
	await close_all()
	_ok("TM11", "F9 after %d min waited: the sky reads the saved hour and agrees with the Chronicle" % waited,
		waited >= 60 and absi(tick() - saved_at) <= 59 and absi(posmod(tick(), 1440) - posmod(chron(), 1440)) <= 59,
		"saved %s, after F9 sky %s, Chronicle %s" % [hm(saved_at), hm(tick()), hm(chron())])

	_ok("TM10", "0 script errors", trap.count == 0, str(trap.lines))
	await LJ.finish(self, j)
	print("test_n_time_e2e: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
