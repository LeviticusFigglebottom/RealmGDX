extends SceneTree
## When the market really opens (EYES, 31 December: "at half past seven", and nobody came until about eight). The walked valley runs its
## own morning, from seven to half past nine, on ten seeds; the hero stands in the square. Seed by seed: when each stall is first minded.
##   SO1  on every seed a keeper stands at a stall not before half past seven and not later than half past eight
##   SO2  while the shut stall says "from about eight" nobody has been kept waiting past it, on every seed: the first is there between
##        twenty to eight and twenty past
##   SO3  the shut stall never says its keeper is "about the square" before any keeper has come
##   godot --headless --path game --script res://tests/prod_quest/test_stalls_open.gd [-- seeds=1,2,3]

const Presenter := preload("res://scenes/valley/valley_deeds_presenter.gd")
const People := preload("res://people/valley_people.gd")
const FROM := 7 * 60
const TO := 9 * 60 + 30

var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, more: Variant = "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + id + " " + what + " -- " + str(more).left(900))
	_bad += int(not c)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


static func _clock(m: int) -> String:
	return "%02d:%02d" % [m / 60, m % 60]


## {stall -> the minute it is first minded}, and "set_out" -> the minute the first of them is on the way.
func _morning(seed_v: int) -> Dictionary:
	var v := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"seed": seed_v})
	var tmp := OS.get_user_data_dir().path_join("stalls_open")
	DirAccess.make_dir_recursive_absolute(tmp)
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	await _frames(6)
	var d: AiDirector = v.ai_director
	var out := {"seen": 0}
	v.world.teleport_player(v.player_actor, Vector3(0.0, v.world.ground_y_at(0.0, 7.0) + 0.4, 7.0))
	d.set_hour(FROM / 60.0)
	var fronts: Array = []
	for i in d.places.anchor_count("market", "stall_front"):
		var f: Vector2 = d.places.anchor("market", "stall_front", i)
		fronts.append(Vector3(f.x, v.world.ground_y_at(f.x, f.y), f.y))
	Engine.time_scale = 4.0
	var store: Object = v.session.deeds.ensure()
	var m := FROM
	var n := 0
	while m >= FROM and m < TO and n < 200000:
		await process_frame
		n += 1
		m = d.clock.minute_of_day()
		var obs := People.observers_from_residents(store, d.residents)
		for i in fronts.size():
			if not out.has(i) and People.stall_keeper_near(store, obs, fronts[i], Presenter.KEEPER_REACH_M) != 0:
				out[i] = m
	out["seen"] = m
	Engine.time_scale = 1.0
	v.prepare_for_teardown()
	root.remove_child(v)
	v.free()
	await _frames(3)
	return out


func _run() -> void:
	var seeds: Array = [1, 2, 3, 5, 7, 11, 42, 777, 4242, 90210]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.trim_prefix("seeds=").split(",")).map(func(x: String) -> int: return int(x))
	for sd: int in seeds:
		var r: Dictionary = await _morning(sd)
		var times: Array = r.keys().filter(func(k: Variant) -> bool: return k is int).map(func(k: int) -> int: return int(r[k]))
		times.sort()
		var told := "seed %d: %s" % [sd, ", ".join(PackedStringArray(times.map(func(x: int) -> String: return _clock(x))))]
		print("INFO ", told, " (watched until ", _clock(int(r["seen"])), ")")
		var first := int(times[0]) if not times.is_empty() else 1440
		_ok("SO1", first >= 450 and first <= 510, "a stall is kept by half past eight", told)
		_ok("SO2", first >= 460 and first <= 500, "'from about eight' is true", told)
		var early := false
		for x in range(FROM, mini(first, TO)):
			early = early or not Presenter.stall_line_at(x).contains("from about eight")
		_ok("SO3", not early, "until the first has come, the shut stall says when it opens", told)
	print("TEST stalls_open %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(int(_bad > 0))
