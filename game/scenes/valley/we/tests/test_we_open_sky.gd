extends SceneTree
## Cloud WE, the open country's sky, its rules (WeOpenSky, NeedsSim's heat, the dawn mist; docs/cloud/we/sky.md). No scene.
## Every line has its planted fault beside it: the same question asked of a world where the rule is broken must fail.
##   OS1 heat: noon in a dry land bears hard, dawn, shade, water and light clothes ease it; a temperate day is nothing
##   OS2 the heat in him gathers and leaves, costs only wind, is kept by a save, and a save from before it opens
##   OS3 nothing with the needs off or the weather's consequences at 0; under thunder the heat is no second hard thing
##   OS4 lightning seeks the highest: the hilltop, not its slope, not the plain; crouching and a wood save, a lone tree kills the cover
##   OS5 the bolts' minutes are the seed's and leave room for the warning; no bolt out of a storm; none leaves him dead
##   OS6 dawn mist: over the wet still lands, gone by ten, one answer to rule, picture, calendar and forecast
##   OS7 the foggy lands of the data are the foggy lands of the sim
##   OS8 the land ahead: what is seen over it is what he meets when he goes in
##   OS9 a gale is felt in the face, not in the back
##   OS11 the cold ends where the air and the wet put it: a mild day chills nobody through, frost does, and under thunder it is
##        no second hard thing (fault: the same minutes without that end go on to a body cold to the bone)
##   OS10 every sign that can be asked for has its words
## Run: godot --headless --path game --script res://scenes/valley/we/tests/test_we_open_sky.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("WE OPEN SKY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## `ok`: the check; `planted`: the same check asked of the broken world (it must be false).
func _pair(id: String, what: String, ok: bool, planted: bool, detail := "") -> void:
	checks += 1
	var good := ok and not planted
	fails += 0 if good else 1
	print("%s %s %s%s%s" % ["PASS" if good else "FAIL", id, what, "  [" + detail + "]" if detail != "" else "", "" if not planted else "  (the planted fault went unseen)"])


func _sim(land: String, state: String, hour := 13, season := "summer", seed := 7) -> WeatherClimateSim:
	var ws := WeatherClimateSim.new(seed, land, 1440 * 40 + hour * 60, true)
	ws.apply_knobs({"time.start_season": season})
	ws.set_weather_override(state)
	return ws


static func _hill(x: float, z: float) -> float:
	return 40.0 + 14.0 * exp(-(x * x + z * z) / 1800.0)


static func _plain(_x: float, _z: float) -> float:
	return 40.0


func _run() -> void:
	_heat()
	_lightning()
	_mist()
	_ahead()
	_gale()
	_cold()
	_words()


# ------------------------------------------------------------------ heat

func _heat() -> void:
	var dry := _sim("desert_dunes", "clear")
	var at := {"hour": 13.0, "work": &"walk"}
	var noon := WeOpenSky.heat_load(dry, at)
	var hard := WeOpenSky.heat_load(dry, {"hour": 13.0, "work": &"hard"})
	var dawn := WeOpenSky.heat_load(_sim("desert_dunes", "clear", 6), {"hour": 6.5, "work": &"walk"})
	var meadow := WeOpenSky.heat_load(_sim("temperate_meadow", "clear", 13, "spring"), at)
	_pair("OS1", "noon in the dunes is hot, a meadow's spring noon is not", noon > 0.5 and hard > noon and meadow == 0.0,
		WeOpenSky.heat_load(dry, {"hour": 2.0, "work": &"walk"}) > 0.5, "noon %.2f, hard %.2f, dawn %.2f, meadow %.2f at %.1f C" % [noon, hard, dawn, meadow, float(dry.ambient_temp_dc) / 10.0])
	var eased := []
	for row: Dictionary in [{"shade": true}, {"water": true}, {"hour": 6.5}, {"work": &"idle"}]:
		eased.append(WeOpenSky.heat_load(dry, at.merged(row, true)) / noon)
	var furs := WeOpenSky.heat_load(dry, at.merged({"insulation": 0.6}, true)) / noon
	_pair("OS1", "shade, water, early hours, rest ease it, furs do not", eased.all(func(v: float) -> bool: return v < 0.8) and furs > 1.1,
		[1.0].all(func(v: float) -> bool: return v < 0.8), "%s, furs %.2f" % [str(eased), furs])
	# a canyon's wall to the south, at noon
	var wall := func(_x: float, z: float) -> float: return 60.0 if z > 5.0 else 40.0
	_pair("OS1", "a wall between him and the sun is shade", WeOpenSky.ground_shades(wall, Vector3(0, 40, 0), 12.5) and not WeOpenSky.ground_shades(_plain, Vector3(0, 40, 0), 12.5),
		WeOpenSky.ground_shades(func(_x: float, z: float) -> float: return 60.0 if z < -5.0 else 40.0, Vector3(0, 40, 0), 12.5))
	# the body
	var n := NeedsSim.new()
	var env := {"ambient_temp_c": 36.0, "heat_load": hard}
	var mid := 0.0
	for i in 200:
		n.tick_slot(0, 1.0, env)
		if i == 40:
			mid = float(n.state_of(0)["heat"])
	var top := float(n.state_of(0)["heat"])
	var st := n.state_of(0)
	var kept := WeOpenSky.wind_kept(top)
	_pair("OS2", "it gathers over a minute or two and costs wind, not health", mid > 10.0 and mid < top and top > 70.0 and kept < 0.85 and kept >= 0.7 and not bool(st["hypothermia_downed"]) and float(st["cold"]) == 0.0,
		WeOpenSky.wind_kept(0.0) < 0.85, "%.0f after 40 s, %.0f in the end, wind x%.2f" % [mid, top, kept])
	var snap: Dictionary = JSON.parse_string(JSON.stringify(n.to_dict(0)))
	snap["schema_version"] = 1
	snap["shiver_count"] = 0
	var n2 := NeedsSim.new()
	var r := n2.from_dict(0, snap)
	var old := snap.duplicate()
	old.erase("heat")
	var n3 := NeedsSim.new()
	var r3 := n3.from_dict(0, old)
	var bad := snap.duplicate()
	bad["heat"] = 900.0
	_pair("OS2", "a save keeps it, and one from before it opens", bool(r["ok"]) and is_equal_approx(float(n2.state_of(0)["heat"]), top) and bool(r3["ok"]) and float(n3.state_of(0)["heat"]) == 0.0,
		bool(NeedsSim.new().from_dict(0, bad)["ok"]), str(r.get("error", "")) + str(r3.get("error", "")))
	for _i in 20:
		n.tick_slot(0, 1.0, {"ambient_temp_c": 20.0, "in_water": true})
	_pair("OS2", "water takes it off him soon", float(n.state_of(0)["heat"]) == 0.0, top == 0.0)
	# off
	var off := NeedsSim.new(NeedsSim.MODE_OFF)
	for _i in 60:
		off.tick_slot(0, 1.0, env)
	var none := _sim("desert_dunes", "clear")
	none.knob_consequences = 0.0
	_pair("OS3", "needs off or consequences 0: nothing", float(off.state_of(0)["heat"]) == 0.0 and WeOpenSky.heat_load(none, at) == 0.0 and WeOpenSky.horse_drain(none, 13.0, false, false) == 1.0,
		WeOpenSky.heat_load(dry, at) == 0.0)
	var thunder := _sim("savanna", "storm")
	thunder.ambient_temp_dc = 360
	_pair("OS3", "under thunder the heat is no second hard thing", WeatherActs.lead(thunder) == &"thunder" and float(WeatherActs.loads(thunder)[&"heat"]) * WeatherActs.bears(thunder, &"heat") < 0.5,
		float(WeatherActs.loads(thunder)[&"heat"]) < 0.5)
	_pair("OS3", "a horse tires sooner, less in the shade", WeOpenSky.horse_drain(dry, 13.0, false, false) > WeOpenSky.horse_drain(dry, 13.0, true, false) + 0.1,
		WeOpenSky.horse_drain(dry, 13.0, true, false) > WeOpenSky.horse_drain(dry, 13.0, true, false) + 0.1, "x%.2f, shade x%.2f" % [WeOpenSky.horse_drain(dry, 13.0, false, false), WeOpenSky.horse_drain(dry, 13.0, true, false)])


# ------------------------------------------------------------------ lightning

func _lightning() -> void:
	var none := PackedFloat32Array()
	var top := WeOpenSky.standing(_hill, Vector3.ZERO)
	var slope := WeOpenSky.standing(_hill, Vector3(45, 0, 0))
	var flat := WeOpenSky.standing(_plain, Vector3.ZERO)
	_pair("OS4", "the hilltop, not its slope, not the plain", WeOpenSky.danger(top, none, false, false) == &"height" and WeOpenSky.danger(slope, none, false, false) == &"",
		WeOpenSky.danger(flat, none, false, false) == &"height", "top %s, slope %s" % [str(top), str(slope)])
	_pair("OS4", "crouching low saves him, not in the saddle", WeOpenSky.danger(top, none, true, false) == &"" and WeOpenSky.danger(top, none, true, true) == &"height",
		WeOpenSky.danger(top, none, false, false) == &"")
	var lone := PackedFloat32Array([2.0])
	_pair("OS4", "a lone tree is no shelter, crouched or not; a tree some way off takes the bolt; a wood is safe",
		WeOpenSky.danger(flat, lone, true, false) == &"tree" and WeOpenSky.danger(top, PackedFloat32Array([11.0]), false, false) == &"" and WeOpenSky.danger(flat, PackedFloat32Array([2, 5, 8, 12]), false, false) == &"",
		WeOpenSky.danger(flat, none, true, false) == &"tree")
	# the schedule
	var span := int(WeOpenSky.rules("storm")["slot_min"])
	var lead := int(WeOpenSky.rules("storm")["warn_min"])
	var n := 0
	var room := true
	var same := true
	var other := 0
	for i in 400:
		var a := WeOpenSky.strike_at(5, i * span + 3, 0.6)
		same = same and a == WeOpenSky.strike_at(5, i * span + span - 1, 0.6)
		other += 1 if a != WeOpenSky.strike_at(6, i * span + 3, 0.6) else 0
		if a >= 0:
			n += 1
			room = room and a >= i * span + lead and a < (i + 1) * span
	_pair("OS5", "by the seed, whoever asks and when; the warning always fits before", same and room and n > 200 and n < 280 and other > 200,
		WeOpenSky.strike_at(5, 3, 0.0) >= 0, "%d bolts in %d stretches" % [n, 400])
	var storm := _sim("highland_moor", "storm")
	_pair("OS5", "only a storm has them", WeOpenSky.strike_chance(storm) > 0.3, WeOpenSky.strike_chance(_sim("highland_moor", "rain")) > 0.0)
	var left := []
	for hp: float in [100.0, 60.0, 20.0, 5.0]:
		left.append(hp - WeOpenSky.strike_harm(hp, 100.0))
	_pair("OS5", "a hard blow that leaves him standing", float(left[0]) <= 65.0 and left.all(func(v: float) -> bool: return v >= 5.0), WeOpenSky.strike_harm(100.0, 100.0) < 10.0, str(left))


# ------------------------------------------------------------------ mist

@warning_ignore("integer_division")
func _mist() -> void:
	var seen := 0
	var foretold := 0
	var lies := 0
	var late := 0
	var one := true
	var windy := 0
	var ws := WeatherClimateSim.new(11, "fen", 1440 * 5, true)
	for day in range(5, 65):
		ws.advance_to_tick(day * 1440 + 20 * 60)
		var told := WeOpenSky.mist_ahead(ws)
		var c := WeatherActs.coming(ws, 12)
		ws.advance_to_tick((day + 1) * 1440 + 7 * 60)
		var lying := WeOpenSky.mist01(ws) >= 0.5
		foretold += 1 if told else 0
		if told and not lying and ws.ambient_temp_dc >= -20:
			lies += 1
		# (a change of the sky before the mist is told first: it comes first)
		if told and ws.ambient_temp_dc >= -20 and String(c.get("state", "")) != "fog" and float(c.get("in_hours", 99.0)) > 9.5:
			lies += 1
		if lying:
			seen += 1
			var snap := ws.get_snapshot()
			one = one and WeatherActs.state(ws) == "fog" and String(snap["weather_state"]) == "fog" and int(snap["visibility_m"]) < 100 \
				and String(ws.to_calendar_extra()["weather_state"]) == "fog" and WeatherActs.sight(ws) < 0.6 and String(WeatherActs.coming(ws, 12).get("state", "")) != "fog"
			ws.advance_to_tick((day + 1) * 1440 + 10 * 60)
			late += 1 if WeOpenSky.mist01(ws) > 0.0 else 0
	for day in range(5, 65):
		windy += 1 if WeOpenSky.mist_morning(ws, "steppe", day) else 0
	_pair("OS6", "mist lies on the fen some mornings, is gone by ten, and an evening tells of it truly", seen >= 5 and foretold >= 5 and lies == 0 and late == 0, windy > 0,
		"%d of 60 mornings, %d foretold, %d untrue, %d late" % [seen, foretold, lies, late])
	var clear := _sim("fen", "clear", 7)
	_pair("OS6", "rule, picture, calendar and forecast say one thing", one and seen > 0, WeatherActs.state(clear) == "fog")
	var share := {}
	for land: String in ["fen", "highland_moor", "lakeland", "steppe", "desert_dunes", "chalk_downs"]:
		var w := WeatherClimateSim.new(3, land, 720, true)
		var states := w.land_states(land, 0, 4 * 360)
		var fog := 0
		for s in states:
			fog += 1 if s == "fog" else 0
		share[land] = snappedf(100.0 * float(fog) / float(states.size()), 0.1)
	_pair("OS7", "fen, moor and lakes have the fog, the dry lands none", minf(share["fen"], minf(share["highland_moor"], share["lakeland"])) > float(share["chalk_downs"]) and float(share["fen"]) > 10.0 and float(share["desert_dunes"]) == 0.0,
		float(share["steppe"]) > float(share["fen"]), "percent of the year's turns: " + str(share))


# ------------------------------------------------------------------ the land ahead

func _ahead() -> void:
	var land_at := func(x: float, _z: float) -> String: return "fen" if x > 300.0 else "steppe"
	var a := WeOpenSky.land_ahead(land_at, Vector3.ZERO, Vector3(1, 0, 0), "steppe")
	_pair("OS8", "the land he goes toward is found, the one behind him is not", String(a.get("land", "")) == "fen" and absf(float(a["m"]) - 320.0) < 41.0 and (a["at"] as Vector3).x > 400.0,
		not WeOpenSky.land_ahead(land_at, Vector3.ZERO, Vector3(-1, 0, 0), "steppe").is_empty(), str(a))
	var true_n := 0
	var asked := 0
	var guess := 0
	for d in 60:
		var ws := WeatherClimateSim.new(21, "steppe", 1440 * (10 + d) + 540, true)
		ws.land_id = "steppe"
		var over := WeOpenSky.seen_over(ws, "fen")
		if over == "":
			continue
		asked += 1
		var here := ws.weather_state
		ws.set_biome("fen", false)
		ws.advance_ticks(WeatherClimateSim.LAND_TURN_TICKS + 1)
		true_n += 1 if ws.weather_state == over else 0
		guess += 1 if here == over else 0
	_pair("OS8", "what stands over it is what he meets in it", asked > 5 and true_n == asked, guess == asked, "%d of %d" % [true_n, asked])


# ------------------------------------------------------------------ the gale

func _gale() -> void:
	var ws := _sim("chalk_downs", "overcast", 13, "spring")      # mild: the wind alone is hard
	ws.wind_vec_x_milli = 17000
	ws.wind_vec_z_milli = 0
	var face := WeOpenSky.gale_pace(ws, Vector3(-3, 0, 0))
	var back := WeOpenSky.gale_pace(ws, Vector3(3, 0, 0))
	var side := WeOpenSky.gale_pace(ws, Vector3(0, 0, 3))
	ws.wind_vec_x_milli = 5000
	_pair("OS9", "in the face, not in the back, and none in a breeze", face < 0.8 and face > 0.6 and back == 1.0 and side > 0.99 and WeOpenSky.gale_pace(ws, Vector3(-3, 0, 0)) == 1.0, back < 0.8, "%.2f" % face)


# ------------------------------------------------------------------ the cold

## The cold in him after two minutes out under `ws`, in thin clothes; `bounded`: with the end the valley gives it.
func _cold_after(ws: WeatherClimateSim, bounded: bool) -> float:
	var n := NeedsSim.new()
	for _i in 240:
		var env := {"rain": WeatherActs.rain01(ws), "ambient_temp_c": WeatherActs.air_c(ws), "insulation": 0.15}
		if bounded:
			env["cold_most"] = WeatherActs.cold_most(ws, float(n.state_of(0)["wetness"]), 0.15)
		n.tick_slot(0, 0.5, env)
	return float(n.state_of(0)["cold"])


func _cold() -> void:
	var mild := _sim("temperate_meadow", "clear", 13, "autumn")
	mild.ambient_temp_dc = 100
	var frost := _sim("temperate_meadow", "clear", 13, "winter")
	frost.ambient_temp_dc = -120
	var thunder := _sim("temperate_meadow", "storm", 13, "autumn")
	thunder.ambient_temp_dc = 30
	_pair("OS11", "a dry day of ten degrees does not chill him", _cold_after(mild, true) < 35.0, _cold_after(mild, false) < 35.0, "%.0f, without an end %.0f" % [_cold_after(mild, true), _cold_after(mild, false)])
	_pair("OS11", "a hard frost does", _cold_after(frost, true) >= 50.0, _cold_after(mild, true) >= 50.0, "%.0f" % _cold_after(frost, true))
	_pair("OS11", "soaked under thunder he is cold, but not hard cold", _cold_after(thunder, true) < 50.0 and _cold_after(thunder, true) >= 35.0, _cold_after(thunder, false) < 50.0,
		"%.0f, without an end %.0f" % [_cold_after(thunder, true), _cold_after(thunder, false)])


# ------------------------------------------------------------------ words

func _words() -> void:
	var missing := []
	var c: Dictionary = WeWeatherLife.doc().get("country", {})
	for st: String in WeatherClimateSim.WEATHER_STATES:
		if String((c["sky"] as Dictionary).get(st, "")) == "":
			missing.append("sky " + st)
	for st: String in WeOpenSky.rules("signs")["seen"]:
		if String((c["ahead"] as Dictionary).get(st, "")).find("{0}") < 0:
			missing.append("ahead " + st)
		if String((c["coming"] as Dictionary).get(st, "")).find("{0}") < 0:
			missing.append("coming " + st)
	for k: String in ["mist_evening", "heat_morning", "heat_felt", "heat_heavy", "heat_heavy_ride", "hud_hot", "hud_heavy", "hum", "hum_ride", "hum_tree", "hum_tree_ride", "hum_gone", "missed", "struck", "gale", "gale_ride", "enter", "says_ahead"]:
		if ValleyOpenSky.word(k) == "":
			missing.append(k)
	_pair("OS10", "every sign has its words", missing.is_empty(), ValleyOpenSky.word("no_such") != "", str(missing))
