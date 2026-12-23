extends SceneTree
## Net and flask as a player sees them, thrown at the valley's skirmisher by the attack's own commands: the net in the air, on
## him, his struggle, lying on the ground; the flask's pool by day, at night and in rain. In third person and in first.
## godot --path game --script res://tools/visual_audit/throw_film.gd -- out=C:/dir      (needs a window)

const FOE := "bandit_skirmisher"
var lv: LivingValley
var works: ThrownWorks
var out := OS.get_user_data_dir()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.9)


func _foe() -> Dictionary:
	return lv.combat_encounters._targets_by_id[FOE]


func _look(p: Vector3) -> void:
	var pc := lv.player_ctrl
	var to := p - pc.cam.global_position
	pc.cam_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.9, 0.6)
	pc.cam_yaw = atan2(-to.x, -to.z)
	lv.player_actor.face_yaw = wrapf(pc.cam_yaw - PI, -PI, PI)


func _hour(h: float) -> void:
	if lv.ai_director != null:
		lv.ai_director.set_hour(h)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.call("set_hour", h, true)


## `n` frames of play, his eyes on the foe (or on `at`), both kept whole.
func _hold(n: int, at := Vector3.INF) -> void:
	for _i in n:
		var a := lv.player_actor
		a.vitals.hp = a.vitals.max_hp
		_foe()["hp"] = _foe()["max_hp"]
		_look(at if at.is_finite() else (_foe()["pos"] as Vector3) + Vector3.UP)
		await physics_frame


func _give(base: String, n: int) -> void:
	var g := lv.valley_gear.gear
	var first := -1
	for i in n:
		var it := GearMaker.make(g.ledger.data, base, GearMaker.context(lv.session, 0, "middling", 700 + i))
		g.take_new(it, false)
		if first < 0:
			first = it.item_id
	g.equip(first)


## Stands him `dist` from the foe on the flattest open side.
func _before(dist: float) -> void:
	var f := _foe()
	f["net_t"] = 0.0
	f["net_free_at"] = -1.0
	f["state"] = "chase"
	f["stagger_t"] = 0.0
	f["aggro"] = true
	var at: Vector3 = f["pos"]
	var best := at + Vector3(0.0, 0.2, dist)
	var bd := INF
	for i in 16:
		var p := at + Vector3(sin(i * TAU / 16.0), 0.0, cos(i * TAU / 16.0)) * dist
		p.y = lv.world.ground_y_at(p.x, p.z)
		if works._clear(at + Vector3.UP * 1.2, p + Vector3.UP * 1.2) and absf(p.y - at.y) < bd:
			bd = absf(p.y - at.y)
			best = p + Vector3.UP * 0.1
	lv.world.teleport_player(lv.player_actor, best)
	await _hold(6)


## A tap of the attack key; pictures of the hand, the flight and what comes of it.
func _throw(nm: String) -> bool:
	var a := lv.player_actor
	lv.last_projectile_fired = {}
	a.command(&"attack_press", {"dir": &"auto"})
	await _hold(3)
	a.command(&"attack_release")
	for i in 120:
		await _hold(1)
		if i == 8:
			await _shot(nm + "_a_arm")
		if not lv.last_projectile_fired.is_empty():
			break
	await _hold(10)
	await _shot(nm + "_b_flight")
	var proj: Variant = lv.last_projectile_fired.get("projectile")
	for i in 180:
		if not is_instance_valid(proj) or (proj as Node).is_queued_for_deletion():
			return true
		await _hold(1)
	return false


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("throw_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not lv._ready_done and Time.get_ticks_msec() - t0 < 200000:
		await process_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	for i in 20:
		await physics_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	lv.player_ctrl.input_enabled = false
	var sky := lv.session.weather_sim
	sky.weather_state = "clear"
	_hour(12.0)
	works = lv.thrown_works()
	for f: Dictionary in lv.combat_encounters._fighters:
		if String(f["id"]) != FOE:
			f["present"] = false
			f["pos"] = (f["pos"] as Vector3) + Vector3(0.0, -200.0, 0.0)
	for view: StringName in [&"tp", &"fp"]:
		lv.player_ctrl.set_view(view)
		var nm := "net_%s" % view
		_give("wpn.thrown.net", 1)
		await _before(6.0)
		var down := await _throw(nm)
		await _hold(8)
		await _shot(nm + "_c_on_him")
		print("THROW FILM %s: down %s, held %.1f s" % [nm, down, lv.combat_encounters.net_left(FOE)])
		await _hold(50)
		await _shot(nm + "_d_struggle")
		await _hold(50)
		await _shot(nm + "_e_struggle")
		await _hold(100)
		var heaps := lv.valley_gear.gear.heaps().filter(func(h: Dictionary) -> bool: return not (h["items"] as Array).is_empty())
		if not heaps.is_empty():
			var lies := ValleyGear._heap_at(heaps[-1])
			lv.world.teleport_player(lv.player_actor, lies + Vector3(0.0, 0.2, 1.8))
			await _hold(20, lies)
			await _shot(nm + "_f_lies")
	for want: Array in [["day", &"tp", "clear", 0], ["day", &"fp", "clear", 0], ["rain", &"tp", "rain", 6000], ["night", &"tp", "clear", 0], ["night", &"fp", "clear", 0]]:
		if String(want[0]) == "night":
			_hour(23.0)
		lv.set_live_weather(String(want[2]))
		sky.weather_state = String(want[2])
		sky.precipitation_bps = int(want[3])
		lv.player_ctrl.set_view(want[1])
		var nm := "flask_%s_%s" % [want[0], want[1]]
		_give("wpn.thrown.flask", 1)
		await _before(6.0)
		await _throw(nm)
		await _hold(6)
		await _shot(nm + "_c_breaks")
		await _hold(50)
		await _shot(nm + "_d_burns")
		print("THROW FILM %s: %d pools" % [nm, works.fires.size()])
		await _hold(70)
		await _shot(nm + "_e_later")
		await _hold(300)
	print("THROW FILM done")
	quit()
