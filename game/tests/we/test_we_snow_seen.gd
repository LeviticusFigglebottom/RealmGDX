extends SceneTree
## Cloud WE with look: the snow he sees is the snow that lies. New Journey with the country on, a snowfall that comes, lies and thaws, at home
## and in a land of the country (WeLandSnow -> RegionBiomeLook.set_weather -> snow_at, the number the ground's shader draws by too).
##   SN1  before it falls the home meadow is bare, by the feet's number and by the drawn one
##   SN2  it comes by degrees: each four hours more lies, and more of the meadow is white; the way is trodden later than the turf
##   SN3  what is told to the look is what the feet, the horse and the road go by, at home and in the land, within 25 seconds of the clock's step
##   SN4  F5 and F9: the same snow lies and is drawn
##   SN5  it thaws, and the drawn snow goes with it
##   SN6  planted: a look that hears nothing leaves the meadow green under deep snow, and is caught by SN2's question
## REALM_REGION is set here. godot --headless --path game --script res://tests/we/test_we_snow_seen.gd

const LJ := preload("res://tests/life/life_journey.gd")
const SEED := 15
const Mat := VoxelTerrainField.Mat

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


func _wait(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await process_frame


func _settle(seconds: float) -> void:
	var until := Time.get_ticks_msec() + 60000
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() < until:
		await process_frame
	await _wait(seconds)


## The share of level ground of `mat` round him that is drawn white, 0..1.
func _white(mat: int) -> float:
	var look := v.world.region.look
	var at := v.player_actor.global_position
	var sum := 0.0
	for i in 20:
		for j in 20:
			sum += look.snow_at(at.x - 40.0 + 4.1 * i, at.y, at.z - 40.0 + 4.1 * j, mat * 4 + 1)
	return sum / 400.0


## [what the feet go by, what the look was told of the land he is in, meadow white, way white]
func _read() -> Array:
	var look := v.world.region.look
	var ws := v.session.weather_sim
	var row := look.slot_ids.find(ws.surface_land())
	if row < 0:
		row = look.slot_ids.size()                       # Belorgard's own row
	return [snappedf(WeatherActs.snow01(v.session), 0.001), snappedf(look.pal.get_pixel(RegionBiomeLook.C_WEATHER, row).r, 0.001), snappedf(_white(Mat.MEADOW), 0.001), snappedf(_white(Mat.DIRT), 0.001)]


func _hours(h: int) -> void:
	for _i in h:
		ValleyOrientation.pass_minutes(v, 60)
		await process_frame
	v.apply_live_weather_to_scene()
	var until := Time.get_ticks_msec() + 25000                 # it comes at a twentieth a second; less than four hours are no leap
	while Time.get_ticks_msec() < until:
		await _wait(0.6)
		var now := _read()
		if absf(float(now[0]) - float(now[1])) < 0.005:
			break


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "we_snow_seen", "old_empire", SEED)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null or v.world.region.look == null:
		_gate("SN0", false, "New Journey boots with the country on", j.get("error", ""))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _settle(3.0)
		await _home()
		await _land()
	await LJ.finish(self, j)
	print("RESULT test_we_snow_seen: %d of %d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _home() -> void:
	var s := v.session
	s.set_weather_mode("clear")
	await _hours(5)
	var bare := _read()
	_gate("SN1", float(bare[0]) < 0.04 and float(bare[1]) < 0.04 and float(bare[2]) == 0.0, "no snow lies and none is drawn", bare)
	s.set_weather_mode("snow")
	var was := bare
	var steps := [bare]
	var grows := true
	var same := true
	var way_later := true
	for _i in 4:
		await _hours(4)
		var now := _read()
		steps.append(now)
		grows = grows and float(now[0]) > float(was[0]) and (float(now[2]) > float(was[2]) or float(now[2]) > 0.95)
		same = same and absf(float(now[0]) - float(now[1])) < 0.02
		way_later = way_later and float(now[3]) <= float(now[2])
		was = now
	_gate("SN2", grows and way_later and float(was[2]) > 0.8, "four hours more, more lies and more is white, the way last", steps)
	_gate("SN3", same, "the look has the feet's own number", steps)
	await LJ.press(self, v, &"quick_save")
	await _wait(0.5)
	var kept := _read()
	s.set_weather_mode("clear")
	await _hours(30)
	var thaw := _read()
	_gate("SN5", float(thaw[0]) < float(kept[0]) - 0.1 and float(thaw[2]) < float(kept[2]) and absf(float(thaw[0]) - float(thaw[1])) < 0.02, "a day of sun: less lies and less is white", [kept, thaw])
	await LJ.press(self, v, &"quick_load")
	await _settle(4.0)
	var back := _read()
	_gate("SN4", absf(float(back[0]) - float(kept[0])) < 0.13 and absf(float(back[1]) - float(back[0])) < 0.02 and absf(float(back[2]) - float(kept[2])) < 0.2, "F9: it lies and is drawn as it was", [kept, back])
	# planted: nothing is told
	var look := v.world.region.look
	var row := look.slot_ids.size()
	var hid := look.weather.duplicate()
	var deaf := {}
	for k: int in range(row + 1):
		deaf[k] = Color(0, 0, 0, 0)
	look.set_weather(deaf, look.slot_ids.find(v.session.home_biome()))
	_gate("SN6", _white(Mat.MEADOW) < 0.5 and WeatherActs.snow01(v.session) > 0.5, "(planted) untold, the meadow is green under it", [_white(Mat.MEADOW), WeatherActs.snow01(v.session)])
	look.set_weather(hid, look.slot_ids.find(v.session.home_biome()))
	_gate("SN6", absf(_white(Mat.MEADOW) - float(back[2])) < 0.05, "told again it is white again", _white(Mat.MEADOW))


## The same in a land of the country that has no snow of its own in the look.
func _land() -> void:
	var look := v.world.region.look
	var c := v.player_actor.global_position
	var to := Vector3.INF
	var land := ""
	for r in range(420, 1500, 60):
		for k in 32:
			var p := Vector3(c.x + sin(TAU * k / 32.0) * r, 0.0, c.z + cos(TAU * k / 32.0) * r)
			var b := look.biome_at(p)
			if b != "" and b != v.session.home_biome() and float(look.weights_at(p)[b]) > 0.9 and v.world.region.water_y(p.x, p.z) < -900.0:
				to = p
				land = b
				break
		if land != "":
			break
	if land == "":
		_gate("SN3", false, "a land of the country to stand in")
		return
	v.session.set_weather_mode("auto")                      # weather set by hand goes with him over a border as a front does: the land's own first
	v.apply_live_weather_to_scene()                        # the look before and the look after: on a slow box fourteen seconds between them make it a ride, and no arrival (RegionWeatherCarry.set_down)
	LJ.stand(v, to, to + Vector3.FORWARD)
	v.apply_live_weather_to_scene()
	await _settle(9.0)
	v.session.set_weather_mode("snow")
	await _hours(16)
	var now := _read()
	now.append(v.session.weather_sim.surface_land())
	_gate("SN3", String(now[4]) == land and float(now[0]) > 0.3 and absf(float(now[0]) - float(now[1])) < 0.02 and float(now[2]) > 0.3, "in the %s too: what lies is what is drawn" % land, now)
