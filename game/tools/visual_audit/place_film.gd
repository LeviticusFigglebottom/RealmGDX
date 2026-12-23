extends SceneTree
## The place in a fight as a player sees it (PlaceDanger): the skirmisher shoved over a real drop, shoved into deep water, sent
## into burning oil, and his own boot at a hero who stands before the drop. In third person, the drop also in first.
## godot --path game --script res://tools/visual_audit/place_film.gd -- out=C:/dir      (needs a window)

const PlaceFind := preload("res://tools/visual_audit/place_find.gd")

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


## `n` frames, his eyes on `at` (or the foe), a picture every `each`.
func _roll(nm: String, n: int, each: int, at := Vector3.INF, whole := true) -> void:
	for i in n:
		if whole:
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
		var body := (_foe()["actor"] as Node3D).global_position
		_look(at if at.is_finite() else body + Vector3.UP)
		await physics_frame
		if i % each == 0:
			await _shot("%s_%03d" % [nm, i])


## The foe on `foe`, the hero on `me`, each facing the other.
func _set(foe: Vector3, me: Vector3) -> void:
	var f := _foe()
	var actor := f["actor"] as EncounterActor
	lv.combat_encounters._bandit_home = foe
	for k: String in ["over", "over_from", "lies_y"]:
		f.erase(k)
	var yaw := atan2(me.x - foe.x, me.z - foe.z)
	actor.stand_up(foe, yaw)
	actor.visible = true
	f.merge({"present": true, "alive": true, "hp": f["max_hp"], "state": "chase", "stagger_t": 0.0, "aggro": true, "blocking": false, "cooldown_t": 9.0,
		"pos": foe, "home_pos": foe, "yaw": yaw, "corpse_t": -1.0}, true)
	lv.world.teleport_player(lv.player_actor, me + Vector3.UP * 0.05)
	lv.player_actor.vitals.stamina = lv.player_actor.vitals.max_stamina
	for i in 20:
		f["pos"] = foe
		_look(foe + Vector3.UP)
		await physics_frame


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("place_film")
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
	var home: Vector3 = _foe()["home_pos"]
	var edge: Dictionary = await PlaceFind.near(lv, home, "edge")
	var wet: Dictionary = await PlaceFind.near(lv, home, "water")
	print("PLACE FILM edge %s water %s" % [edge, wet])
	for shot: Array in [["edge_tp", &"tp", edge], ["edge_fp", &"fp", edge], ["water_tp", &"tp", wet]]:
		var e: Dictionary = shot[2]
		if e.is_empty():
			continue
		lv.player_ctrl.set_view(shot[1])
		var way: Vector3 = e.way
		await _set(e.feet, PlaceFind.ground(lv, (e.feet as Vector3) - way * 1.3))
		await _shot(String(shot[0]) + "_before")
		lv.player_actor.command(&"shove")
		await _roll(shot[0], 150, 10)
		print("PLACE FILM %s: %s" % [shot[0], lv.place_fight().last])
	lv.player_ctrl.set_view(&"tp")
	if not edge.is_empty():
		var way: Vector3 = edge.way
		await _set(PlaceFind.ground(lv, (edge.feet as Vector3) - way * 2.2), edge.feet)
		_foe()["cooldown_t"] = 0.0
		lv.combat_encounters.place.free_at = 0.0
		await _roll("boot_tp", 240, 12, Vector3.INF, false)
		print("PLACE FILM boot: %s" % lv.place_fight().last)
	var at := PlaceFind.ground(lv, home)
	await _set(at, PlaceFind.ground(lv, at + Vector3(0.0, 0.0, 1.3)))
	works.register_projectile_hit({"variant": "oil_flask", "position": at + Vector3(0.0, 0.1, -1.4), "normal": Vector3.UP, "dir": Vector3.DOWN})
	lv.player_actor.command(&"shove")
	await _roll("fire_tp", 100, 10)
	print("PLACE FILM fire: %s" % lv.place_fight().last)
	print("PLACE FILM done")
	quit()
