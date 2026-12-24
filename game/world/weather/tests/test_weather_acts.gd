extends SceneTree
## Cloud WE: WeatherActs, the one place where a rule asks what the weather does, and the ground the weather sim keeps.
##   A  every effect reads the same live sim; clear weather costs nothing; the knob at 0 switches all of it off
##   B  the ground: rain makes mud and the sun dries it, a winter leaves snow and ice, a pass shuts and opens again
##   C  the forecast (peek_turns) is what then comes
##   D  save and load keep the ground, an old save opens on a dry road; one long stride = many small ones
## Each part ends with a planted fault its check must catch.

var _n := 0
var _bad := 0


func _init() -> void:
	_run()
	print("test_weather_acts: %d/%d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	_n += 1
	if not cond:
		_bad += 1
	print(("  ok   " if cond else "  FAIL ") + what)


func _sim(seed_v: int, biome := "temperate_meadow", tick := 720) -> WeatherClimateSim:
	return WeatherClimateSim.new(seed_v, biome, tick, true)


func _run() -> void:
	_a_one_source()
	_b_ground()
	_c_forecast()
	_c_short_seasons()
	_d_save()
	_e_knob_row()


## A world knob outside the first contract must be staged, or it enters every state hash and breaks each Chronicle golden.
func _is_staged(row: Dictionary) -> bool:
	return bool(row.get("staged", false))


func _e_knob_row() -> void:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var row := {}
	for k: Dictionary in doc["knobs"]:
		if String(k["key"]) == "weather.consequences":
			row = k
	_ok(_is_staged(row), "E1 the knob is staged: a world that leaves it alone keeps its hash")
	row.erase("staged")
	_ok(not _is_staged(row), "E2 planted: the unstaged row is caught")


func _shorter_in_fog(ws: WeatherClimateSim) -> bool:
	ws.set_weather_override("clear")
	var clear := WeatherActs.sight(ws)
	ws.set_weather_override("fog")
	return clear == 1.0 and WeatherActs.sight(ws) < 0.6 and WeatherActs.sight(ws, 0.0) < WeatherActs.sight(ws)


func _a_one_source() -> void:
	var ws := _sim(11)
	_ok(_shorter_in_fog(ws), "A1 fog shortens sight, night shortens it more, clear costs nothing")
	_ok(is_equal_approx(WeatherActs.sight(ws, 0.0, WeatherActs.PERSON, true), WeatherActs.sight(ws)), "A2 a light in hand undoes the dark, not the fog")
	_ok(WeatherActs.sight_why(ws, 720.0) == &"fog" , "A3 the reason is told: fog")
	ws.set_weather_override("clear")
	_ok(WeatherActs.sight_why(ws, 0.0) == &"dark" and WeatherActs.sight_why(ws, 720.0) == &"", "A4 the reason is told: dark, or none")
	ws.set_weather_override("storm")
	_ok(WeatherActs.damp01(ws) > 0.6 and WeatherActs.rain01(ws) > 0.8, "A5 a storm damps an open flame")
	var push := WeatherActs.arrow_push(ws)
	var az := deg_to_rad(float(ws.wind_azimuth_deg))
	_ok(push.length() > 0.2 and push.length() < 6.0 and push.normalized().dot(Vector3(-sin(az), 0.0, cos(az))) > 0.99, "A6 an arrow is pushed downwind, %.2f m/s2" % push.length())
	ws.set_weather_override("clear", null, -1, 20)
	_ok(WeatherActs.ember_reach(ws) == Vector3.ZERO, "A7 no sparks fly in still air")
	ws.set_weather_override("clear", null, -1, 260, 90)
	var em := WeatherActs.ember_reach(ws)
	_ok(em.x < -5.0 and absf(em.z) < 0.5, "A8 a strong east wind carries sparks west, %.1f m" % em.length())
	ws.set_weather_override("storm", null, -1, 260, 90)
	_ok(WeatherActs.ember_reach(ws).length() < em.length() * 0.4, "A9 rain drowns the sparks")
	_ok(WeatherActs.lightning_chance_h(ws) > 0.0, "A10 a storm may strike")
	ws.apply_knobs({"weather.consequences": 0.0})
	ws.ground_soak_bps = 10000
	_ok(WeatherActs.sight(ws, 0.0) == 1.0 and WeatherActs.damp01(ws) == 0.0 and WeatherActs.arrow_push(ws) == Vector3.ZERO \
		and WeatherActs.pace(ws, WeatherActs.HAUL) == 1.0 and WeatherActs.pass_state(ws) == &"open", "A11 the knob at 0: the weather is only seen")
	_ok(not _shorter_in_fog(ws), "A12 planted: with the effect switched off the fog check fails")
	_ok(WeatherActs.sight(null, 0.0) == 1.0 and WeatherActs.pace(null) == 1.0, "A13 no sim: nothing is slowed or hidden")


func _mud_comes_and_goes(ws: WeatherClimateSim) -> bool:
	ws.set_weather_override("storm", "Spring")
	var before := WeatherActs.mud01(ws)
	ws.hold_to_tick(ws.current_tick + 10 * 60)
	var wet := WeatherActs.mud01(ws)
	ws.set_weather_override("clear")
	ws.hold_to_tick(ws.current_tick + 6 * 1440)
	return before == 0.0 and wet > 0.5 and WeatherActs.mud01(ws) == 0.0


func _b_ground() -> void:
	var ws := _sim(11)
	_ok(_mud_comes_and_goes(ws), "B1 ten hours of storm make mud, six clear days dry it")
	ws.set_weather_override("storm", "Spring")
	ws.hold_to_tick(ws.current_tick + 10 * 60)
	var c := WeatherActs.pace(ws, WeatherActs.HAUL)
	_ok(c < 0.75 and WeatherActs.pace(ws, WeatherActs.FOOT) > c and WeatherActs.pace(ws, WeatherActs.HAUL, true) > 0.85, "B2 mud holds a cart (%.2f) more than a man, a paved way hardly" % c)
	_ok(WeatherActs.pace_why(ws, WeatherActs.HAUL) == &"mud", "B3 the reason is told: mud")
	# a year of the sim's own weather in the hills: the passes shut in winter and stand open in summer
	var shut := {}
	var ice := {}
	var y := _sim(7, "taiga", 0)
	for d in 720:
		y.advance_ticks(1440)
		var s := y.season
		shut[s] = int(shut.get(s, 0)) + (1 if WeatherActs.pass_state(y) == &"shut" else 0)
		ice[s] = int(ice.get(s, 0)) + (1 if WeatherActs.ice_bears(y) else 0)
	print("       two years in the taiga, days shut %s, days the ice bears a man %s" % [shut, ice])
	_ok(int(shut["Winter"]) > 60 and int(shut["Summer"]) < 10, "B4 in the north the passes shut in winter and open by summer")
	_ok(int(ice["Winter"]) > 60 and int(ice["Summer"]) == 0, "B5 ice bears a man in winter, never in summer")
	var m := _sim(7, "temperate_meadow", 0)
	var mud := 0
	var shut_m := {}
	for d in 720:
		m.advance_ticks(1440)
		mud += 1 if WeatherActs.mud01(m) > 0.3 else 0
		shut_m[m.season] = int(shut_m.get(m.season, 0)) + (1 if WeatherActs.pass_state(m) == &"shut" else 0)
	print("       two years in the meadow: %d muddy days, days shut %s" % [mud, shut_m])
	_ok(mud > 30 and mud < 260, "B6 a meadow's roads are muddy now and then, not always")
	_ok(int(shut_m["Summer"]) == 0 and int(shut_m["Winter"]) > 0 and int(shut_m["Winter"]) < 180, "B7 over the meadows the passes shut for part of a winter")
	y.ground_ice_bps = 5000
	_ok(WeatherActs.ice_bears(y, &"man") and not WeatherActs.ice_bears(y, &"haul"), "B8 ice that bears a man does not bear a cart")
	var dry: Dictionary = WeatherActs.rules()["pace"]["mud"]
	var kept: float = dry["haul"]
	dry["haul"] = 0.0
	_ok(WeatherActs.pace(ws, WeatherActs.HAUL) > 0.95 or WeatherActs.pace_why(ws, WeatherActs.HAUL) != &"mud", "B9 planted: a cart that mud does not hold is noticed")
	dry["haul"] = kept


func _told_true(ws: WeatherClimateSim, days: int, off := 0) -> int:
	var wrong := 0
	for i in days * 4:
		var said := ws.peek_turns(1)
		ws.advance_ticks(int(said[0]["in_ticks"]))
		var want := String(said[0]["state"])
		if off > 0 and i % off == 0:
			want = "none"
		wrong += 1 if want != ws.weather_state else 0
	return wrong


func _c_forecast() -> void:
	_ok(_told_true(_sim(23, "temperate_meadow", 100), 200) == 0, "C1 the next turn told is the one that comes, 800 times")
	var a := _sim(5)
	var far := a.peek_turns(4)
	var h := a.state_hash()
	_ok(h == a.state_hash() and far.size() == 4, "C2 reading ahead moves nothing")
	a.advance_ticks(int(far[3]["in_ticks"]))
	_ok(a.weather_state == String(far[3]["state"]), "C3 four turns ahead hold too")
	_ok(_told_true(_sim(23), 5, 7) > 0, "C4 planted: a wrong sign is caught")


## Seasons of thirty days (time.days_per_season): the forecast and the ground go by the same calendar as the sky.
func _c_short_seasons() -> void:
	var ws := _sim(5)
	ws.apply_knobs({"time.days_per_season": 30})
	_ok(ws.season_days == 30 and _told_true(ws, 200) == 0, "C5 with seasons of thirty days the forecast is still what comes")


func _d_save() -> void:
	var a := _sim(9, "taiga", 200 * 1440)
	a.advance_ticks(100 * 1440)
	a.set_weather_override("rain")
	a.hold_to_tick(a.current_tick + 600)
	var snap: Dictionary = a.export_state_dict(true)
	var b := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	var r := b.import_state_dict(snap, true)
	_ok(bool(r["ok"]) and b.state_hash() == a.state_hash() and b.ground_soak_bps == a.ground_soak_bps and b.ground_pass_bps == a.ground_pass_bps, "D1 the ground comes back with the save")
	for k: String in ["ground_soak_bps", "ground_snow_bps", "ground_ice_bps", "ground_pass_bps", "knob_consequences_bps", "checksum_sha256"]:
		snap.erase(k)
	r = b.import_state_dict(snap, false)
	_ok(bool(r["ok"]) and b.ground_soak_bps == 0 and b.knob_consequences == 1.0, "D2 a save from before opens on a dry road")
	var one := _sim(31, "temperate_meadow", 0)
	var many := _sim(31, "temperate_meadow", 0)
	one.advance_ticks(20 * 1440)
	for i in 20 * 48:
		many.advance_ticks(30)
	_ok(one.weather_state == many.weather_state and one.ground_soak_bps == many.ground_soak_bps and one.ground_pass_bps == many.ground_pass_bps, "D3 one long stride leaves the ground of many small ones (%d/%d)" % [one.ground_soak_bps, many.ground_soak_bps])
	many.ground_soak_bps += 1
	_ok(one.state_hash() != many.state_hash(), "D4 planted: one point of wet more is another state")
	var cold := _sim(5, "temperate_meadow", 270 * 1440)
	var wrong := 0
	var wet := 0
	for _i in 90 * 4:
		cold.advance_ticks(360)
		var rains := cold.weather_state == "rain" or cold.weather_state == "storm"
		wet += int(rains)
		wrong += int(rains and cold.ambient_temp_dc < 0) + int((cold.weather_state == "snow" or cold.weather_state == "blizzard") and cold.ambient_temp_dc > 5)
	_ok(wrong == 0 and wet > 0, "D5 a winter long no rain falls in the frost and no snow in a thaw (%d wet spells)" % wet)
