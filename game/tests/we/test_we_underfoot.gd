extends SceneTree
## Cloud WE: sleet and thaw have their names, their words and their sound (docs/cloud/we/underfoot.md). Rules, then New Journey by keys.
##   UF1  rain in air hardly over freezing is sleet, on the clock and in the snapshot; mild rain, snow and a clear frost are not
##   UF2  lying snow thaws when the air is over freezing and none falls; no pace changes by it
##   UF3  every word is there and names no other ground
##   UF4  New Journey, W held: in deep frozen snow he is told of snow and treads snow; when it thaws the step is wet, he is told once, and after a
##        night's frost and the next thaw nothing is said again; on her back in her own words
##   UF6  mud is an event: of 100 hours of three years 12 to 18 in the meadow, 20 to 25 on the moor, 30 to 38 in the fen, never begun without a rain;
##        damp earth costs nothing, has no word and a softer step; nobody walks in mud on what is laid, wheels still do; the field's wet is untouched
##   UF7  sleet is foretold: what is told comes, by the people's words and by the sky's page; planted, a warmth that is not asked calls it rain
##   UF8  the step that is truly heard (PeopleVoice) goes by the weather's ground: mud after the rain, snow that lies, slush, damp and quieter
##   UF5  planted: a sky that knows no air calls it rain; a walk on dry ground says nothing of a thaw
## godot --headless --path game --script res://tests/we/test_we_underfoot.gd [-- rules]

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: past 900 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(600)])


func _run() -> void:
	_rules()
	if not OS.get_cmdline_user_args().has("rules"):
		var j := await LJ.begin(self, "we_underfoot", "old_empire", 15)
		v = j.get("v")
		if not bool(j.get("ok", false)):
			_gate("UF4", false, "New Journey boots", j.get("error", ""))
		else:
			(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
			await _walks()
		await LJ.finish(self, j)
	print("RESULT test_we_underfoot: %d of %d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _sky(state: String, temp_dc: int) -> WeatherClimateSim:
	var ws := WeatherClimateSim.new(3, "temperate_meadow", 720, true)
	ws.set_weather_override(state, null, -1, -1, -1, temp_dc)
	return ws


func _rules() -> void:
	var got := {}
	for row: Array in [["rain", 12], ["storm", 20], ["rain", 90], ["snow", -20], ["clear", 12]]:
		var ws := _sky(row[0], row[1])
		got["%s %d" % row] = [WeatherActs.sleet(ws), String(ws.to_calendar_extra()["weather"]).get_slice(" ", 0), ws.label_of(ws.weather_state)]
	_gate("UF1", got["rain 12"] == [true, "Sleet", "Sleet"] and bool(got["storm 20"][0]) and not String(got["storm 20"][2]).contains("Sleet") and not bool(got["rain 90"][0])
		and not bool(got["snow -20"][0]) and not bool(got["clear 12"][0]) and String(got["rain 90"][2]) != "Sleet", "which sky is sleet, and what the clock calls it", got)
	_gate("UF5", String(WeatherClimateSim._STATE_DISPLAY_LABELS["rain"]) != "Sleet", "(planted) a label that knows no air calls it rain", WeatherClimateSim._STATE_DISPLAY_LABELS["rain"])
	var ground := {}
	for row: Array in [["clear", 40, 6000], ["clear", -30, 6000], ["snow", -15, 6000], ["clear", 40, 100]]:
		var ws := _sky(row[0], row[1])
		ws.ground_snow_bps = int(row[2])
		ground[str(row)] = [WeatherActs.thaws(ws), snappedf(WeatherActs.pace(ws), 0.001)]
	var g: Array = ground.values()
	_gate("UF2", bool(g[0][0]) and not bool(g[1][0]) and not bool(g[2][0]) and not bool(g[3][0]) and is_equal_approx(float(g[0][1]), float(g[1][1])), "when it thaws; the pace is the snow's still", ground)
	_mud_is_an_event()
	_sleet_foretold()
	_steps_heard()
	var words := [ValleyRoadTravel.word("ground_thaw_foot"), ValleyRoadTravel.word("ground_thaw_mount"), ValleyOpenSky.word("sleet"), String(ValleyOpenSky._row("sky").get("sleet", ""))]
	_gate("UF3", words.all(func(x: String) -> bool: return x.length() > 12 and not x.contains("_") and not x.contains("{")), "the words are there", words)


func _mud_is_an_event() -> void:
	var share := {}
	var dry_begun := 0
	var old := {}
	for row: Array in [["temperate_meadow", 12.0, 18.0], ["highland_moor", 20.0, 25.0], ["fen", 30.0, 38.0]]:
		var n := 0
		var n_old := 0
		var hours := 0
		for sd: int in [1, 5, 15]:
			var ws := WeatherClimateSim.new(sd, row[0], 480, true)
			ws.advance_ticks(1)
			var since := 999
			var was := false
			for _h in WeatherClimateSim.DAYS_PER_YEAR * 24:
				ws.advance_ticks(60)
				hours += 1
				since = 0 if ws.weather_state in ["rain", "storm"] else since + 1
				var is_mud := WeatherActs.lies(ws) == WeatherActs.LIES_MUD
				dry_begun += 1 if is_mud and not was and since > 1 and ws.ground_ice_bps == 0 else 0
				was = is_mud
				var free := not WeatherActs.sleet(ws) and WeatherActs.snow01(ws) < 0.05
				n += 1 if is_mud and free else 0
				n_old += 1 if free and WeatherActs.mud01(ws) >= 0.15 else 0
		share[row[0]] = snappedf(100.0 * n / hours, 0.1)
		old[row[0]] = snappedf(100.0 * n_old / hours, 0.1)
		if float(share[row[0]]) < float(row[1]) or float(share[row[0]]) > float(row[2]):
			share["out"] = row[0]
	_gate("UF6", not share.has("out") and dry_begun == 0, "mud lies some hours of a hundred and only after a rain", "%s, by the old rule %s, begun dry %d" % [share, old, dry_begun])
	_gate("UF5", float(old["temperate_meadow"]) > 18.0, "(planted) the old threshold is caught by the same rule", old)
	var ws := _sky("clear", 120)
	ws.ground_soak_bps = 6500
	var damp := [WeatherActs.lies(ws), WeatherActs.pace(ws, WeatherActs.FOOT), WeatherActs.pace(ws, WeatherActs.MOUNT), WeatherActs.pace_why(ws, WeatherActs.MOUNT), WeatherActs.pace(ws, WeatherActs.HAUL) < 0.85]
	ws.ground_soak_bps = 9000
	var mud := [WeatherActs.lies(ws), WeatherActs.pace(ws, WeatherActs.FOOT) < 0.95, WeatherActs.pace_why(ws, WeatherActs.FOOT), WeatherActs.pace(ws, WeatherActs.FOOT, true), WeatherActs.pace(ws, WeatherActs.MOUNT, true), WeatherActs.pace(ws, WeatherActs.HAUL, true) < 1.0]
	_gate("UF6", damp == [WeatherActs.LIES_DAMP, 1.0, 1.0, &"", true] and mud == [WeatherActs.LIES_MUD, true, &"mud", 1.0, 1.0, true], "damp earth is free, mud is not, laid stone is never mud, a cart feels both", [damp, mud])


func _sleet_foretold() -> void:
	var told := 0
	var wrong := []
	var as_rain := 0
	for sd in 6:
		var ws := WeatherClimateSim.new(40 + sd, "highland_moor", 480, true)
		ws.advance_ticks(1 + 1440 * 20)
		for _k in 260:
			ws.advance_ticks(300)
			var h := WeatherActs.sleet_in_h(ws, 6)
			if h <= 0.0:
				continue
			told += 1
			var c := WeWeatherLife.coming_said(ws, 6)
			as_rain += 1 if WeatherActs.coming(ws, 6).get("state", "") == "rain" else 0
			var from := ws.current_tick
			ws.advance_ticks(roundi(h * 60.0))
			# An hour's own chance is a degree or so: it may be colder or milder by that, and no more.
			if String(c["state"]) != "sleet" or not ws.weather_state in ["rain", "storm"] or ws.ambient_temp_dc > 30 + 13:
				wrong.append([ws.weather_state, ws.ambient_temp_dc, h, from])
	_gate("UF7", told > 20 and wrong.is_empty(), "sleet that is told comes", "%d times told, wrong %s" % [told, wrong])
	_gate("UF5", as_rain > 0, "(planted) one who does not ask how warm it will be calls it rain", as_rain)
	var d := WeWeatherLife.doc()
	var lines := ((d["signs"] as Dictionary)["sleet"]["any"] as Array) + ((d["answers"] as Dictionary)["sleet"] as Array) + ((d["holds"] as Dictionary)["sleet"] as Array)
	var far := String(ValleyOpenSky._row("coming").get("sleet", ""))
	var ws2 := _sky("rain", 12)
	ws2.ground_soak_bps = 0
	var page := CalendarSeasonHud.ground_words(ws2)
	ws2.set_weather_override("clear", null, -1, -1, -1, 120)
	ws2.ground_soak_bps = 9000
	_gate("UF7", lines.size() >= 6 and far.contains("Sleet on the way") and page.contains("Sleet") and CalendarSeasonHud.ground_words(ws2).contains("Mud") and not CalendarSeasonHud.ground_words(ws2).contains("{"),
		"it is in people's mouths, in the open and on the sky's page, and the page tells the mud there is", [far, page, CalendarSeasonHud.ground_words(ws2)])


func _steps_heard() -> void:
	var pv: Node = preload("res://audio/world/people_voice.gd").new()
	pv.cfg = DataRoot.load_json("audio/people.json")
	pv.facts = SoundFacts.new()
	pv.ground_fn = func(_at: Vector3) -> Array: return [VoxelPalette.Surface.SOIL, VoxelTerrainField.Mat.DIRT, 0.0]
	var got := {}
	for k: StringName in [&"", &"damp", &"mud", &"snow", &"slush", &"?"]:
		pv.facts.lies = k
		got[k] = [pv.ground_at(Vector3.ZERO), pv._damp_db(pv.ground_at(Vector3.ZERO)) < 0.0]
	pv.ground_fn = func(_at: Vector3) -> Array: return [VoxelPalette.Surface.STONE, VoxelTerrainField.Mat.COBBLE, 0.0]
	pv.facts.lies = &"mud"
	_gate("UF8", got == {&"": ["dirt", false], &"damp": ["dirt", true], &"mud": ["mud", false], &"snow": ["snow", false], &"slush": ["mud", false], &"?": ["dirt", false]}
		and pv.ground_at(Vector3.ZERO) == "stone", "the step goes by what lies on the ground", got)
	pv.free()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


## Snow of so much, air of so much, and what the ground does for `s` seconds of walking with W.
func _walk(sky: String, temp_dc: int, snow: int) -> Dictionary:
	var ws := v.session.weather_sim
	ws.set_weather_override(sky, null, -1, -1, -1, temp_dc)
	ws.ground_snow_bps = snow
	ws.ground_soak_bps = 0
	ws.ground_ice_bps = 0
	var we := ValleyWeRoads.of(v)
	we.last_word = ""
	var from := v.player_actor.global_position
	Input.action_press(&"move_forward")
	await _frames(150)
	Input.action_release(&"move_forward")
	var under := _open_ground()
	return {"word": we.last_word, "step": v._resolve_valley_surface(v.player_actor, under) if under != Vector3.INF else -1, "m": v.player_actor.global_position.distance_to(from),
		"thaws": WeatherActs.thaws(v.session),
		"paved": we._paved(v.player_actor.global_position), "roof": we._roofed(v.player_actor), "why": WeatherActs.pace_why(v.session, WeatherActs.MOUNT), "carrier": v.player_actor.carrier}


## Bare earth or turf near him.
func _open_ground() -> Vector3:
	var at := v.player_actor.global_position
	for r in range(2, 40, 2):
		for k in 12:
			var p := LJ.ground(v, at + Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0)) * r)
			if ValleyGround.surface_at(v.world, p) in [int(VoxelPalette.Surface.SOIL), int(VoxelPalette.Surface.GRASS)]:
				return p
	return Vector3.INF


func _walks() -> void:
	await _frames(30)
	var meadow := _far_meadow()
	LJ.stand(v, meadow, meadow + Vector3(0, 0, 30))
	await _frames(20)
	var dry := await _walk("clear", 120, 0)
	_gate("UF5", dry["word"] == "" and not bool(dry["thaws"]) and float(dry["m"]) > 3.0, "(planted) on dry ground nothing is said", dry)
	var snow := await _walk("clear", -60, 7000)
	_gate("UF4", snow["word"] == ValleyRoadTravel.word("ground_snow_foot") and int(snow["step"]) == int(VoxelPalette.Surface.GRASS), "deep frozen snow: told as snow, trodden as snow", snow)
	var thaw := await _walk("clear", 50, 7000)
	_gate("UF4", thaw["word"] == ValleyRoadTravel.word("ground_thaw_foot") and int(thaw["step"]) == int(VoxelPalette.Surface.MUD), "it thaws: told once, and the step is wet", thaw)
	var night := await _walk("clear", -40, 6500)
	var again := await _walk("clear", 40, 6000)
	_gate("UF4", night["word"] == "" and again["word"] == "" and int(night["step"]) == int(VoxelPalette.Surface.GRASS), "a night's frost and the next thaw: nothing new is said", [night, again])
	# On her back: another rider's day, so he may be told anew.
	var we := ValleyWeRoads.of(v)
	var vm := ValleyMounts.of(v)
	vm.grant_horse(0)
	LJ.stand(v, meadow, meadow + Vector3(0, 0, 30))        # the way he has walked may have ended on stone
	await _frames(20)
	var up := {}
	var hb := vm.body(0)
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		hb.mode = &"idle"                    # led out of the stable
		hb.place(LJ.ground(v, v.player_actor.global_position + side), 0.0)
		await _frames(20)
		up = vm.mount(0)
		if bool(up["ok"]):
			break
	await _frames(40)
	we.thaw_day.clear()                      # (it was said as he got up)
	we.said_day.clear()
	var ridden := await _walk("clear", 50, 7000)
	_gate("UF4", vm.is_mounted(0) and ridden["word"] == ValleyRoadTravel.word("ground_thaw_mount"), "on her back he is told in her words", [up, ridden])
	vm.dismount(0, true)


## Open ground away from the houses with room to walk.
func _far_meadow() -> Vector3:
	var c := v.player_actor.global_position
	for r in range(40, 160, 10):
		for k in 16:
			var p := LJ.ground(v, c + Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0)) * r)
			var ok := true
			for m in range(0, 16, 2):
				var q := LJ.ground(v, p + Vector3(0, 0, m))
				ok = ok and absf(q.y - p.y) < 1.5 and ValleyGround.surface_at(v.world, q) in [int(VoxelPalette.Surface.SOIL), int(VoxelPalette.Surface.GRASS)]
			if ok:
				return p
	return c
