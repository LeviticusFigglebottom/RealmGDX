extends SceneTree
## The fountain in the square under the valley's own weather, from New Journey, saved and loaded in the frost.
##   W1 its rain pocks the basin, a clear sky does not
##   W2 weeks of its frost: the jets hang, the basin bears him, and he hears nothing
##   W3 saved and loaded standing on it, he stands on it, and it was ice from the first frame he saw
##   W4 the thaw gives the water back: he stands in it to the knee, and he can climb out over the rim by himself
##   W5 (fault) a fountain that does not ask the weather is water in the hardest frost
## godot --headless --path game --script res://world/water/tests/test_built_waters_weather.gd
const LJ := preload("res://tests/life/life_journey.gd")
var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	var j := await LJ.begin(self, "built_waters")
	v = j.get("v")
	if bool(j.get("ok", false)):
		await _frames(30)
		await _story()
	else:
		_gate("W0", false, "New Journey boots", String(j.get("error", "")))
	await LJ.finish(self, j)
	print("BUILT WATERS WEATHER: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _days(state: String, n: int) -> void:
	v.session.set_weather_mode(state)
	for _i in n * 2:
		ValleyOrientation.pass_minutes(v, 720)
		await _frames(2)
	await _frames(45)


func _waters() -> Node3D:
	return v.world.overworld.built_waters


func _story() -> void:
	var bw := _waters()
	_gate("W0", bw != null and (bw.pools as Array).size() >= 2, "the square has its fountain")
	if fails > 0:
		return
	var pool: Dictionary = bw.pools[0]
	var c: Vector3 = pool["pos"]
	var a := v.player_actor
	var sim: WeatherClimateSim = v.session.weather_sim
	sim.apply_knobs({"time.start_season": "summer"})
	await _days("clear", 1)
	var dry: float = bw.rain
	v.session.set_weather_mode("rain")
	await _frames(60)
	_gate("W1", dry < 0.01 and bw.rain > 0.2 and bw.frost == 0.0, "the sky's own rain pocks it", "clear %.2f, rain %.2f" % [dry, bw.rain])
	sim.apply_knobs({"time.start_season": "winter"})
	await _days("snow", 12)
	_gate("W2", bw.frost >= 1.0, "weeks of frost and it is ice", "ground ice %d bps, frost %.2f" % [sim.ground_ice_bps, bw.frost])
	var on := Vector3(c.x + 1.2, c.y + 0.1, c.z)      # a stride from the rim: at its foot his boot rests on the coping
	v.world.teleport_player(a, on)
	a.velocity = Vector3.ZERO
	await _frames(60)
	_gate("W2", a.is_on_floor() and absf(a.global_position.y - c.y) < 0.1 and not a.in_water, "it bears him, dry", "%.2f over the ice, at %s of %s, wet %s" % [a.global_position.y - c.y, a.global_position, c, a.in_water])
	var asks: Callable = bw.session_fn
	bw.session_fn = Callable()
	bw.set_weather(0.0, 0.0, 0.0)
	await _frames(60)
	_gate("W5", bw.frost == 0.0 and a.global_position.y < c.y - 0.2, "(fault) one that asks nobody is water in this frost", "%.2f" % (a.global_position.y - c.y))
	bw.session_fn = asks
	await _frames(60)
	v.world.teleport_player(a, on)
	a.velocity = Vector3.ZERO
	await _frames(60)
	await LJ.press(self, v, &"quick_save")
	await _frames(60)
	_gate("W3", FileAccess.file_exists(v.quick_save_path()), "the journey is saved")
	await _days("clear", 1)
	var ch_was := v.session.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_load")
	var first := -1.0
	for _i in 2400:
		await process_frame
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch_was and v._ready_done and not v.world.is_held(v.player_actor):
			first = _waters().frost
			break
	await _frames(90)
	a = v.player_actor
	bw = _waters()
	_gate("W3", first >= 1.0 and bw.frost >= 1.0, "loaded, it is ice from the first frame", "frost %.2f then %.2f" % [first, bw.frost])
	_gate("W3", a.is_on_floor() and absf(a.global_position.y - c.y) < 0.1 and Vector2(a.global_position.x - on.x, a.global_position.z - on.z).length() < 0.6, "and he stands on it where he was", "%s, ice at %.2f" % [str(a.global_position), c.y])
	(v.session.weather_sim as WeatherClimateSim).apply_knobs({"time.start_season": "summer"})
	await _days("clear", 20)
	v.world.teleport_player(a, Vector3(c.x + 1.2, c.y + 0.1, c.z))
	await _frames(60)
	_gate("W4", bw.frost == 0.0 and a.in_water and a.global_position.y < c.y - 0.2, "the thaw gives the water back", "frost %.2f, he stands %.2f under it" % [bw.frost, c.y - a.global_position.y])
	# out over the rim: W held away from the pillar, and jump, as a player does it
	var g := v.world.ground_y_at(c.x + 6.0, c.z + 4.5)
	var to := Vector3(c.x + 6.0, 0.0, c.z + 4.5)
	Input.action_press(&"move_forward")
	var i := 0
	while i < 360 and Vector2(a.global_position.x - c.x, a.global_position.z - c.z).length() < 3.4:
		v.player_ctrl.cam_yaw = atan2(a.global_position.x - to.x, a.global_position.z - to.z)
		if i % 60 == 20:
			Input.action_press(&"jump")
		elif i % 60 == 30:
			Input.action_release(&"jump")
		await physics_frame
		i += 1
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	await _frames(40)
	_gate("W4", not a.in_water and Vector2(a.global_position.x - c.x, a.global_position.z - c.z).length() >= 3.3, "he climbs out over the rim", "%d ticks, at %s, ground %.2f" % [i, str(a.global_position), g])
