extends SceneTree
## Cloud WE: sleet and thaw have their names, their words and their sound (docs/cloud/we/underfoot.md). Rules, then New Journey by keys.
##   UF1  rain in air hardly over freezing is sleet, on the clock and in the snapshot; mild rain, snow and a clear frost are not
##   UF2  lying snow thaws when the air is over freezing and none falls; no pace changes by it
##   UF3  every word is there and names no other ground
##   UF4  New Journey, W held: in deep frozen snow he is told of snow and treads snow; when it thaws the step is wet, he is told once, and after a
##        night's frost and the next thaw nothing is said again; on her back in her own words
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
	var words := [ValleyRoadTravel.word("ground_thaw_foot"), ValleyRoadTravel.word("ground_thaw_mount"), ValleyOpenSky.word("sleet"), String(ValleyOpenSky._row("sky").get("sleet", ""))]
	_gate("UF3", words.all(func(x: String) -> bool: return x.length() > 12 and not x.contains("_") and not x.contains("{")), "the words are there", words)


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
