extends SceneTree
## Headless verification: the valley's day clock (AtmosphereRig.hour_of_day).
##
## Run TWICE headless and assert 0 failures and a bit-identical digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/world/test_day_clock.gd
##
## The clock is only ever moved by the delta the test hands to `_process` / `advance_clock`, never by frames of the
## real main loop: every step below is synchronous, so the result does not depend on how fast the machine runs.

const AtmosphereRigT := preload("res://world/weather/atmosphere_rig.gd")

const STEP_S := 1.0 / 60.0

var _passed: int = 0
var _failed: int = 0
var _digest_records: Array[Dictionary] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, msg: String, token: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])
	_digest_records.append({"tag": tag, "ok": cond, "token": token})


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _new_rig() -> AtmosphereRig:
	var rig: AtmosphereRig = AtmosphereRigT.new()
	rig.set_process(false)   # the test is the only thing that moves the clock
	root.add_child(rig)
	return rig


func _free_rig(rig: AtmosphereRig) -> void:
	rig.teardown()
	root.remove_child(rig)
	rig.free()


## A journey as the valley hands it over: the Chronicle tick on a day boundary, so hour 0 and minute 0.
func _midnight_tick_snapshot(day: int = 400, state: String = "clear") -> Dictionary:
	var wsim := WeatherClimateSim.new(4242, "temperate_meadow", day * WeatherClimateSim.TICKS_PER_DAY, true)
	wsim.set_weather_override(state)
	return wsim.get_snapshot()


func _simulate(rig: AtmosphereRig, seconds: float) -> int:
	var relights := 0
	var steps := int(round(seconds / STEP_S))
	for _i in steps:
		var before := rig._lit_hour
		rig._process(STEP_S)
		if rig._lit_hour != before:
			relights += 1
	return relights


func _run() -> void:
	print("\n==========================================================================")
	print("DAY CLOCK -- AtmosphereRig.hour_of_day runs, holds, and lights the sky")
	print("==========================================================================")
	var base_orphans := _orphans()

	_test_new_journey_starts_in_the_morning_and_runs()
	_test_authored_hour_holds()
	_test_sun_above_at_noon_below_at_midnight()
	_test_no_pops_through_a_full_day()
	_test_tick_time_and_time_skips()
	_test_labels()

	var orphan_delta := _orphans() - base_orphans
	_ok("ORPHANS", orphan_delta == 0, "0 orphan nodes leaked (delta=%d)" % orphan_delta, "orph=%d" % orphan_delta)

	var digest := RealmRng.hash_variant(_digest_records)
	print("==========================================================================")
	print("DAY_CLOCK_DIGEST=%s" % digest)
	print("DAY_CLOCK_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(1 if _failed > 0 else 0)


# ------------------------------------------------------------------------------
# 1. A new journey starts at 08:30 and the hour advances with simulated time
# ------------------------------------------------------------------------------

func _test_new_journey_starts_in_the_morning_and_runs() -> void:
	print("\n-- 1. New journey: 08:30 start, the hour advances --")
	var rig := _new_rig()
	var snap := _midnight_tick_snapshot()
	_ok("SNAP", int(snap["hour"]) == 0 and int(snap["minute"]) == 0 and int(snap["tick"]) % 1440 == 0,
		"the journey's snapshot reports hour 0 from a day-boundary tick (the frozen-midnight input)",
		"h=%d m=%d" % [int(snap["hour"]), int(snap["minute"])])

	var tel := rig.apply_snapshot(snap, {"apply_shader_globals": false})
	_ok("START", is_equal_approx(rig.get_hour(), 8.5) and int(tel["hour"]) == 8 and not rig.is_clock_held()
			and rig.get_time_of_day_label() in ["Early Dawn", "Crisp Morning"] and float(tel["sun_altitude_deg"]) > 20.0,
		"hour-0 snapshot starts the clock at 08:30, in daylight (hour=%.3f label=%s sun_alt=%.1f)" % [
			rig.get_hour(), rig.get_time_of_day_label(), float(tel["sun_altitude_deg"])],
		"h=%.3f" % rig.get_hour())

	# Default day length is 30 real minutes: 75 s of play is one game hour.
	var elev_before := float(rig.get_rig_telemetry()["sun_elevation_deg"])
	var relights := _simulate(rig, 75.0)
	var elev_after := float(rig.get_rig_telemetry()["sun_elevation_deg"])
	_ok("RUN", absf(rig.get_hour() - 9.5) < 0.001 and elev_after > elev_before,
		"75 simulated seconds at day_length_min=30 move the clock 08:30 -> 09:30 and the sun climbs (%.1f -> %.1f deg)" % [
			elev_before, elev_after],
		"h=%.3f|e0=%.1f|e1=%.1f" % [rig.get_hour(), elev_before, elev_after])
	# One relight per AtmosphereRig.RELIGHT_INTERVAL_S (1 s since perf round six; it was 0.25 s): float accumulation
	# adds a frame now and then, so between 94% and 100% of 75 / interval.
	var want := 75.0 / AtmosphereRig.RELIGHT_INTERVAL_S
	_ok("RATE", relights >= int(want * 0.94) and relights <= int(want),
		"lighting is re-applied once every %.2f s, not every frame (%d relights in 4500 frames / 75 s)" % [AtmosphereRig.RELIGHT_INTERVAL_S, relights],
		"n=%d" % relights)

	# A later event re-applies the same midnight-tick snapshot (weather change, deed, +3 days): the hour is kept.
	rig.apply_snapshot(_midnight_tick_snapshot(403, "overcast"), {"apply_shader_globals": false})
	_ok("EVENT", absf(rig.get_hour() - 9.5) < 0.001,
		"a later hour-0 snapshot three days on does not reset the clock (hour=%.3f)" % rig.get_hour(),
		"h=%.3f" % rig.get_hour())

	rig.set_day_length_min(60.0)
	_simulate(rig, 75.0)
	_ok("KNOB", absf(rig.get_hour() - 10.0) < 0.001,
		"set_day_length_min(60) halves the rate: 75 s more is half an hour (hour=%.3f)" % rig.get_hour(),
		"h=%.3f" % rig.get_hour())

	rig.clock_running = false
	_simulate(rig, 30.0)
	_ok("STOP", absf(rig.get_hour() - 10.0) < 0.001, "clock_running=false stops the rig advancing on its own", "h=%.3f" % rig.get_hour())
	_free_rig(rig)


# ------------------------------------------------------------------------------
# 2. An authored hour is exact and holds still
# ------------------------------------------------------------------------------

func _test_authored_hour_holds() -> void:
	print("\n-- 2. Authored hour: exact, and it does not move --")
	var rig := _new_rig()
	rig.apply_snapshot(_midnight_tick_snapshot(), {"apply_shader_globals": false})
	_simulate(rig, 20.0)

	# What capture_contact_sheet.gd does: the game's own snapshot with the hour replaced.
	var snap := _midnight_tick_snapshot().duplicate(true)
	snap["hour"] = 17
	snap["minute"] = 0
	var tel := rig.apply_snapshot(snap, {"apply_shader_globals": false})
	var elev_0 := float(tel["sun_elevation_deg"])
	var relights := _simulate(rig, 120.0)
	var tel_after := rig.get_rig_telemetry()
	_ok("HOLD_SNAP", rig.get_hour() == 17.0 and rig.is_clock_held() and int(tel["hour"]) == 17 and relights == 0
			and float(tel_after["sun_elevation_deg"]) == elev_0,
		"a snapshot with the hour replaced gives exactly 17:00 and 120 s later it is still 17:00 (relights=%d)" % relights,
		"h=%.3f|n=%d" % [rig.get_hour(), relights])

	# The valley re-applying its own hour-0 snapshot during the capture must not undo the hold.
	rig.apply_snapshot(_midnight_tick_snapshot(), {"apply_shader_globals": false})
	_ok("HOLD_EVENT", rig.get_hour() == 17.0 and rig.is_clock_held(),
		"the valley's own hour-0 snapshot does not break a held hour", "h=%.3f" % rig.get_hour())

	rig.set_hour(0.0)
	_simulate(rig, 60.0)
	_ok("HOLD_API", rig.get_hour() == 0.0 and rig.is_clock_held() and int(rig.get_rig_telemetry()["hour"]) == 0
			and rig.get_time_of_day_label() == "Starlit Night",
		"set_hour(0.0) holds exactly midnight (the one hour a replaced snapshot cannot express)", "h=%.3f" % rig.get_hour())

	rig.resume_clock()
	_simulate(rig, 75.0)
	_ok("RESUME", absf(rig.get_hour() - 1.0) < 0.001 and not rig.is_clock_held(),
		"resume_clock() lets it run on from the held hour (hour=%.3f)" % rig.get_hour(), "h=%.3f" % rig.get_hour())

	rig.set_hour(6.0, false)
	_simulate(rig, 75.0)
	_ok("SET_RUN", absf(rig.get_hour() - 7.0) < 0.001, "set_hour(6.0, false) sets the hour without holding it", "h=%.3f" % rig.get_hour())
	_free_rig(rig)


# ------------------------------------------------------------------------------
# 3. Sun above the horizon at 12:00, below it at 00:00
# ------------------------------------------------------------------------------

func _test_sun_above_at_noon_below_at_midnight() -> void:
	print("\n-- 3. Sun altitude at noon and at midnight --")
	var rig := _new_rig()
	rig.apply_snapshot(_midnight_tick_snapshot(), {"apply_shader_globals": false})

	rig.set_hour(12.0)
	var noon := rig.get_rig_telemetry()
	var noon_alt := rig.get_sun_altitude_deg()
	var noon_energy := rig.sun_light.light_energy
	var noon_amb := rig.world_env.environment.ambient_light_energy
	var noon_dir_y := (rig.sun_light.global_transform.basis.z).y   # the light shines along -Z: +Z points at the sun

	rig.set_hour(0.0)
	var night := rig.get_rig_telemetry()
	var night_alt := rig.get_sun_altitude_deg()
	var night_energy := rig.sun_light.light_energy
	var night_amb := rig.world_env.environment.ambient_light_energy

	_ok("NOON", noon_alt > 40.0 and float(noon["sun_altitude_deg"]) > 40.0 and float(noon["night_factor"]) == 0.0
			and noon_dir_y > 0.6 and noon_energy >= 1.8,
		"12:00: sun %.1f deg above the horizon, key light from high up, energy %.2f" % [noon_alt, noon_energy],
		"alt=%.1f|e=%.2f" % [noon_alt, noon_energy])
	_ok("MIDNIGHT", night_alt < -10.0 and float(night["sun_altitude_deg"]) < -10.0 and float(night["night_factor"]) == 1.0
			and night_energy <= AtmosphereRig.NIGHT_MOON_ENERGY + 0.01 and night_energy < noon_energy * 0.3 and night_amb < noon_amb,   # lead's round nine: a moonlit floor (0.5, was 0.32)
		"00:00: sun %.1f deg below the horizon; the key light is the moon at energy %.2f, ambient %.2f < %.2f" % [
			night_alt, night_energy, night_amb, noon_amb],
		"alt=%.1f|e=%.2f" % [night_alt, night_energy])

	var signs_ok := true
	DayLight.today = NAN                       # (a snapshot of a real weather leaves its day of the year behind: the seasons are test_we_daylight's)
	for h10 in 240:
		var h := float(h10) / 10.0
		var alt := AtmosphereRigT.sun_altitude_deg_for(h, "Spring")
		var day := h > 5.55 and h < 18.95
		var dark := h < 5.45 or h > 19.05
		if (day and alt <= 0.0) or (dark and alt >= 0.0):
			signs_ok = false
	_ok("ARC", signs_ok, "the sun is up from 05:30 to 19:00 and down for the rest of the day, in every tenth of an hour", "ok=%s" % str(signs_ok))
	_free_rig(rig)


# ------------------------------------------------------------------------------
# 4. A full day in small steps: no term jumps
# ------------------------------------------------------------------------------

func _test_no_pops_through_a_full_day() -> void:
	print("\n-- 4. No pops: a full day in one-game-minute steps, in every weather --")
	var rig := _new_rig()
	var worst := {"energy": 0.0, "amb": 0.0, "sky": 0.0, "fog": 0.0, "elev": 0.0, "yaw": 0.0}
	var worst_at := ""
	for st: String in ["clear", "overcast", "fog", "rain", "storm"]:
		rig.apply_snapshot(_midnight_tick_snapshot(400, st), {"apply_shader_globals": false})
		rig.set_hour(0.0)
		var env := rig.world_env.environment
		var sky := env.sky.sky_material as ProceduralSkyMaterial
		var p_energy := rig.sun_light.light_energy
		var p_amb := env.ambient_light_energy
		var p_top := sky.sky_top_color
		var p_hor := sky.sky_horizon_color
		var p_fog := env.fog_light_color
		var p_rot := rig.sun_light.rotation_degrees
		for m in range(1, 1441):
			rig.set_hour(float(m) / 60.0)
			var d := {
				"energy": absf(rig.sun_light.light_energy - p_energy),
				"amb": absf(env.ambient_light_energy - p_amb),
				"sky": maxf(_cdist(sky.sky_top_color, p_top), _cdist(sky.sky_horizon_color, p_hor)),
				"fog": _cdist(env.fog_light_color, p_fog),
				"elev": absf(rig.sun_light.rotation_degrees.x - p_rot.x),
				"yaw": absf(rig.sun_light.rotation_degrees.y - p_rot.y),
			}
			for k: String in d.keys():
				if float(d[k]) > float(worst[k]):
					worst[k] = float(d[k])
					if k == "sky":
						worst_at = "%s %02d:%02d" % [st, (m / 60) % 24, m % 60]
			p_energy = rig.sun_light.light_energy
			p_amb = env.ambient_light_energy
			p_top = sky.sky_top_color
			p_hor = sky.sky_horizon_color
			p_fog = env.fog_light_color
			p_rot = rig.sun_light.rotation_degrees
	_ok("SMOOTH", float(worst["energy"]) < 0.06 and float(worst["amb"]) < 0.02 and float(worst["sky"]) < 0.03
			and float(worst["fog"]) < 0.03 and float(worst["elev"]) < 0.5 and float(worst["yaw"]) < 0.5,
		"largest change in one game minute: sun energy %.3f, ambient %.3f, sky colour %.3f (%s), fog colour %.3f, elevation %.2f deg, yaw %.2f deg" % [
			float(worst["energy"]), float(worst["amb"]), float(worst["sky"]), worst_at, float(worst["fog"]),
			float(worst["elev"]), float(worst["yaw"])],
		"e=%.3f|a=%.3f|s=%.3f|f=%.3f|el=%.2f|y=%.2f" % [float(worst["energy"]), float(worst["amb"]), float(worst["sky"]),
			float(worst["fog"]), float(worst["elev"]), float(worst["yaw"])])
	_free_rig(rig)


static func _cdist(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


# ------------------------------------------------------------------------------
# 5. A tick that carries a time of day, and time skips
# ------------------------------------------------------------------------------

func _test_tick_time_and_time_skips() -> void:
	print("\n-- 5. Snapshots whose tick carries a time of day --")
	var rig := _new_rig()
	var wsim := WeatherClimateSim.new(4242, "temperate_meadow", 400 * 1440 + 14 * 60 + 30, true)
	wsim.set_weather_override("clear")
	var tel := rig.apply_snapshot(wsim.get_snapshot(), {"apply_shader_globals": false})
	_ok("TICK_START", is_equal_approx(rig.get_hour(), 14.5) and int(tel["hour"]) == 14 and not rig.is_clock_held(),
		"a first snapshot at tick-of-day 14:30 starts the clock at 14:30, running", "h=%.3f" % rig.get_hour())

	wsim.set_weather_override("overcast", "Spring", 13)
	tel = rig.apply_snapshot(wsim.get_snapshot(), {"apply_shader_globals": false})
	_ok("TICK_EXACT", rig.get_hour() == 13.0 and int(tel["hour"]) == 13,
		"set_weather_override(..., hour 13) then gives exactly 13:00 (what the showcase tools and older tests rely on)",
		"h=%.3f" % rig.get_hour())

	_simulate(rig, 75.0)
	wsim.advance_to_tick(wsim.current_tick + 90)   # a dev-console time skip of 90 game minutes
	rig.apply_snapshot(wsim.get_snapshot(), {"apply_shader_globals": false})
	_ok("TICK_SKIP", absf(rig.get_hour() - 15.5) < 0.001,
		"a 90-minute tick skip after an hour of play moves the clock by 90 minutes: 13:00 + 1:00 + 1:30 = 15:30 (hour=%.3f)" % rig.get_hour(),
		"h=%.3f" % rig.get_hour())

	var bare := AtmosphereRigT.new()
	bare.set_process(false)
	root.add_child(bare)
	bare.apply_snapshot({"weather_state": "clear"}, {"apply_shader_globals": false})
	var bare_start := bare.get_hour()
	bare.apply_snapshot({"weather_state": "clear", "hour": 21}, {"apply_shader_globals": false})
	_ok("BARE", is_equal_approx(bare_start, 8.5) and bare.get_hour() == 21.0 and bare.is_clock_held(),
		"a hand-written snapshot with no time starts at 08:30; one with an hour and no tick is authored and holds",
		"s=%.3f|h=%.3f" % [bare_start, bare.get_hour()])
	_free_rig(bare)
	_free_rig(rig)


# ------------------------------------------------------------------------------
# 6. Time-of-day label for the banner
# ------------------------------------------------------------------------------

func _test_labels() -> void:
	print("\n-- 6. get_time_of_day_label --")
	var want := {
		0.0: "Starlit Night", 4.99: "Starlit Night", 5.0: "Early Dawn", 8.5: "Crisp Morning", 12.0: "High Sun",
		16.0: "Golden Afternoon", 18.0: "Amber Dusk", 19.0: "Amber Dusk", 19.5: "Blue Dusk", 20.0: "Blue Dusk", 21.0: "Starlit Night", 23.99: "Starlit Night",
	}
	var all_ok := true
	for h: float in want.keys():
		if AtmosphereRigT.time_of_day_label_for_hour(h) != String(want[h]):
			all_ok = false
			print("    %.2f -> %s (want %s)" % [h, AtmosphereRigT.time_of_day_label_for_hour(h), String(want[h])])
	_ok("LABEL", all_ok, "the label follows the hour with the banner's existing wording (12 hours checked)", "ok=%s" % str(all_ok))
	# The banner itself, under the place's name: starlight and a high sun are for a clear sky.
	var place := _Place.new()
	place.atmosphere_rig = _new_rig()
	var hud := ValleyHUD.new()
	place.add_child(hud)
	var said := {}
	for st: String in ["clear"] + ValleyHUD.SKIES:
		for h: float in [0.0, 12.5]:
			place.atmosphere_rig.apply_snapshot(_midnight_tick_snapshot(400, st), {"apply_shader_globals": false})
			place.atmosphere_rig.set_hour(h)
			said["%s %s" % [st, h]] = hud._banner_time_of_day(null)
	var lies: Array = said.keys().filter(func(k: String) -> bool: return not k.begins_with("clear") and (said[k] in ["Starlit Night", "High Sun"] or String(said[k]).contains("valley.hud")))
	_ok("SKY", lies.is_empty() and said["clear 0.0"] == "Starlit Night" and said["clear 12.5"] == "High Sun" and said["rain 0.0"] == "Night, rain" and said["storm 12.5"] == "Midday, storm",
		"in rain and under cloud the banner names the hour and the weather, and no stars", str(said))
	_free_rig(place.atmosphere_rig)
	place.free()


class _Place extends Node:
	var atmosphere_rig: AtmosphereRig
