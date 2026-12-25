extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N, the cold with the needs as New Journey offers them (wet_cold; docs/cloud/n/reach/cold.md, ledger A11).
##   CO01 COOL     a cool dry day (12 degrees) never chills a man, however long he stands about
##   CO02 WET      a wet winter night: the cold comes on over an hour or two, not in seconds; it is said once
##   CO03 BREATH   chilled, the hero's stamina comes back at least a fifth more slowly (measured on his own body)
##   CO04 MOVING   on the run he stays warmer than standing
##   CO05 FIRE     by the hearth he is warm soon, is told so, and his breath is his own again
##   CO06 OFF      needs off: nothing of this
## Planted (N_COLD_PLANT=idle: "Chilled" shown and nothing done, as it was): CO03 must go red.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_cold_e2e.gd

var nd: ValleyNeeds = null


func _cold() -> float:
	return float(v.session.needs.state_of(v.local_slot).get("cold", 0.0))


func _air(dc: int, rain: bool) -> void:
	var ws := v.session.weather_sim
	ws.weather_state = "rain" if rain else "overcast"
	ws.precipitation_bps = 8000 if rain else 0
	ws.ambient_temp_dc = dc


## `s` seconds of the valley's play in this weather, eight times as fast; the air is held as the test set it.
func _pass(s: float, dc: int, rain: bool) -> void:
	Engine.time_scale = 8.0
	Engine.max_physics_steps_per_frame = 1       # the bodies need not keep up: only the wet and the cold are asked
	var t := 0.0
	while t < s:
		_air(dc, rain)
		await process_frame
		t += 8.0 / 60.0
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8
	await _frames(20)
	_air(dc, rain)


## What a second of rest gives back, on the hero's own body.
func _regen() -> float:
	return v.player_actor.vitals.regen_per_s


func _run() -> void:
	print("test_n_cold_e2e: the cold that is felt")
	ValleyNeeds.planted_cold_idle = OS.get_environment("N_COLD_PLANT") == "idle"
	OS.set_environment("N_WEEK_SEASON", "winter")
	var j := await _boot("cold")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	v.session.set_player_needs_mode(&"wet_cold")        # the week's boot asks for full; this is New Journey's own
	nd = ValleyNeeds.of(v)
	var p := v.player_actor.global_position
	var fire := ValleyGround.on_ground(v.world, ValleyWorld.SWIM_HEARTH_VOX)
	if p.distance_to(fire) < 8.0:
		await be_at(fire + Vector3(12.0, 0.0, 0.0), fire)
	v.session.needs.warm_and_dry(v.local_slot)
	await _frames(30)
	var base := _regen()

	await _pass(240.0, 120, false)
	_ok("CO01", "a cool dry day chills nobody", _cold() < ValleyNeeds.CHILLED - 5.0 and is_equal_approx(_regen(), base), "cold %.1f, breath %.1f of %.1f" % [_cold(), _regen(), base])

	nd.last_toast = ""
	await _pass(12.0, 0, true)
	var soon := _cold()
	var hours: Array = []
	for _h in 5:
		await _pass(75.0, 0, true)                      # an hour of the valley's day
		hours.append("%.0f:%.2f" % [_cold(), _regen() / base])
	var deep := _cold()
	_ok("CO02", "a wet winter night comes on over hours and is said", soon < ValleyNeeds.CHILLED and deep >= ValleyNeeds.CHILLED and nd.last_toast != "", "after 12 s %.0f; by the hour (cold:breath) %s; \"%s\"" % [soon, str(hours), nd.last_toast])
	_ok("CO03", "chilled, his breath comes back at least a fifth more slowly, and never less than half", _regen() <= base * 0.8 and _regen() >= base * 0.5 - 0.01, "%.1f of %.1f" % [_regen(), base])

	var still: Dictionary = ValleyNeeds.body_env(v, v.local_slot, {})
	v.player_actor.sprint = true
	v.player_actor.velocity = Vector3(4.0, 0.0, 0.0)
	var run: Dictionary = ValleyNeeds.body_env(v, v.local_slot, {})
	var furs: Dictionary = ValleyNeeds.body_env(v, v.local_slot, {"insulation": 0.4})
	v.player_actor.sprint = false
	v.player_actor.velocity = Vector3.ZERO
	_ok("CO04", "warm clothes and a hot meal count on top of moving, they are not lost", float(furs["insulation"]) > float(run["insulation"]) + 0.2, "%.2f bare, %.2f in furs" % [run["insulation"], furs["insulation"]])
	_ok("CO04", "moving keeps more of the cold off than standing", float(run["insulation"]) > float(still["insulation"]))

	await be_at(fire + Vector3(2.0, 0.0, 0.0), fire)
	await _pass(75.0, 0, false)
	_ok("CO05", "an hour by the fire: warm, told so, his breath his own", _cold() < 15.0 and is_equal_approx(_regen(), base) and nd.last_toast == UiPanelModel.shared_strings().tr_key(ValleyNeeds.L["cold_over"]), "cold %.0f, %.1f, \"%s\"" % [_cold(), _regen(), nd.last_toast])

	v.session.set_player_needs_mode(&"off")
	await be_at(fire + Vector3(12.0, 0.0, 0.0), fire)
	await _pass(150.0, -80, true)
	_ok("CO06", "needs off: no cold", _cold() == 0.0 and is_equal_approx(_regen(), base))
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_cold_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
