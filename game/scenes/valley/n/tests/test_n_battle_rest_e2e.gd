extends SceneTree
## Lane N (QA on dd651c6cb; docs/cloud/n/reach/market_habit.md): while a battle is open in the valley nobody passes the time and no
## bed is let. New Journey through the wizard (LifeJourney), then N and E by keys and the card's buttons as clicks send
## them. The battle itself is opened by code (ValleyBattle.open_local, the siege's own way in) 60 m from the Flagon, so
## the player's own fight (which was always refused) is not what refuses here.
##   BR01 PEACE    before it, N opens "Pass the time" and E at the Flagon asks (the test can see both)
##   BR02 WAIT     in the battle N opens nothing; the words of a fight are said; the clock stands
##   BR03 INN      in the battle E at the Flagon opens nothing; the same words; clock and purse stand
##   BR04 OPEN     a card that stood open when the battle began sells neither its hour nor its night
##   BR05 BEDS     the room by any other way (the Flagon's own rest, the hatch, a bed in town) is refused, nothing paid
##   BR06 AFTER    the battle over, N opens the card again
##   BR07 PLANTED  with the rule as it was (blind to a battle) N opens the card in mid-battle: BR02 would be red
##   BR08 ERRORS   0 script errors
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_battle_rest_e2e.gd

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


func key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)


func minute() -> int:
	return ValleyOrientation.visible_minute(v)


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func battle() -> ValleyBattle:
	return ValleyBattle.of(v)


## Before the Flagon's door where the HUD offers the rest.
func at_flagon() -> void:
	var e: Dictionary = FlagonDoor.of(v).entry()
	LJ.stand(v, (e["door"] as Vector3) + (e["out_dir"] as Vector3) * 2.2, e["door"])
	await _frames(3)
	await LJ.stand_for_rest(self, v)


func open_battle() -> bool:
	var p := v.player_actor.global_position
	var od: Vector3 = FlagonDoor.of(v).entry()["out_dir"]
	var c := p + od * 60.0
	c.y = float(v.world.landscape.ground_y_at(c.x, c.z))
	var r := battle().open_local(v.local_slot, {"names": ["the town", "the enemy"], "n": [4, 4], "why": "test", "center": c, "dir": od})
	return bool(r.get("ok", false)) and battle().is_active()


func own_fight() -> bool:
	return v.combat_encounters.is_player_in_combat(v.local_slot)


func _run() -> void:
	print("test_n_battle_rest_e2e: no rest while the lines fight")
	var j: Dictionary = await LJ.begin(self, "n_battle_rest")
	v = j.get("v")
	if not bool(j.get("ok", false)) or v == null:
		_ok("BOOT", "New Journey reaches the valley", false, String(j.get("error", "")))
		quit(1)
		return
	await _frames(90)
	await close_all()
	var rq := ValleyRest.of(v)
	var words := ValleyRest.word("no_wait_battle")
	await at_flagon()
	await key(KEY_E)
	await LJ.wait_to_night(self, v)      # the common room until dusk
	await close_all()

	await key(KEY_N)
	var n_ids := LJ.card_ids(v)
	await close_all()
	await at_flagon()
	await key(KEY_E)
	var e_ids := LJ.card_ids(v)
	_ok("BR01", "in peace N opens the wait card and E at the Flagon offers a room", n_ids.has("wait_hour") and e_ids.has("sleep"), "N %s, E %s, %s" % [n_ids, e_ids, ValleyRest.clock_text(minute())])

	# The Flagon's card is still open as the battle begins.
	var opened := open_battle()
	var m0 := minute()
	var c0 := purse()
	var d0 := int(v.session.surfaces.player_state(v.local_slot).get("rest_count", 0))
	rq.last_line = ""
	var had := rq.card_open()
	LJ.press_card(v, "wait_hour")
	await _frames(3)
	var said_hour := rq.last_line
	rq.ask_inn()
	var again := rq.card_open()
	rq._mode = "inn"
	var r := rq.choose("sleep")
	await _frames(3)
	_ok("BR04", "the card that stood open sells neither its hour nor its night", opened and had and said_hour == words and not again and not bool(r.get("ok", true)) and minute() - m0 <= 3 and purse() == c0,
		"opened %s, hour: '%s', night: %s, clock +%d, purse %d -> %d" % [opened, said_hour, str(r), minute() - m0, c0, purse()])
	await close_all()

	m0 = minute()
	rq.last_line = ""
	await key(KEY_N)
	_ok("BR02", "in the battle N opens nothing and says so in a fight's words", battle().is_active() and not own_fight() and not rq.card_open() and rq.last_line == words and minute() - m0 <= 3,
		"'%s', cards %s, own fight %s" % [rq.last_line, LJ.card_ids(v), own_fight()])
	await close_all()

	await at_flagon()
	m0 = minute()
	rq.last_line = ""
	var prompt := LJ.prompt(v)
	await key(KEY_E)
	_ok("BR03", "in the battle E at the Flagon opens nothing, the same words, nothing paid", battle().is_active() and not rq.card_open() and rq.last_line == words and minute() - m0 <= 3 and purse() == c0,
		"prompt '%s', said '%s'" % [prompt, rq.last_line])
	await close_all()

	var a := v.action_rest_tavern()
	var hatch := ValleyNeeds.of(v).choose(v.local_slot, "room")
	var bed := TownLife.new().no_bed(v)
	_ok("BR05", "no other bed is let either, nothing slept or paid", not bool(a.get("ok", true)) and not bool(hatch.get("ok", true)) and bed == words and purse() == c0
		and int(v.session.surfaces.player_state(v.local_slot).get("rest_count", 0)) == d0, "flagon %s, hatch %s, town '%s'" % [str(a), str(hatch), bed])

	ValleyRest.planted_no_battle_rule = true
	await key(KEY_N)
	_ok("BR07", "PLANTED: blind to the battle, N opens the card in the midst of it", battle().is_active() and rq.card_open(), str(LJ.card_ids(v)))
	ValleyRest.planted_no_battle_rule = false
	await close_all()

	battle().close_battle(0)
	await _frames(5)
	await key(KEY_N)
	_ok("BR06", "the battle over, N opens the card again", not battle().is_active() and LJ.card_ids(v).has("wait_hour"), str(LJ.card_ids(v)))
	await close_all()

	_ok("BR08", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_battle_rest_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
