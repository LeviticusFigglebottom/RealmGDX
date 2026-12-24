extends SceneTree
## Ser Aldric's sweep in the friendly bout, on a hero who holds his guard: once as it breaks the guard, once as the third
## in a row, which comes through it and shoves him aside (vitals.json guard.press_home). Third and first person, eight
## pictures each: three of the wind-up, the blow, and what follows it. The two breaks before the third are set, not fought.
## godot --path game --script res://tools/visual_audit/sweep_film.gd -- out=C:/dir      (needs a window)

const AFTER: Array[float] = [0.0, 0.12, 0.28, 0.5, 0.9]
var lv: LivingValley
var a: RigActor
var pc: PlayerController
var ce: ValleyCombatEncounters
var out := OS.get_user_data_dir()
var landed := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("sweep_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for i in 30:
		await physics_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.set_live_weather("clear")
	if lv.ai_director != null:
		lv.ai_director.set_hour(12.0)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.call("set_hour", 12.0, true)
	ce = lv.combat_encounters
	ce.set_duelist_present(true)
	a = lv.player_actor
	pc = lv.player_ctrl
	lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	lv.action_select_weapon_slot(1)
	ce.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		if String(ev.get("attacker_id", "")) == "duelist_ser_aldric":
			landed = String(ev.get("result", "")))
	for view: StringName in [&"tp", &"fp"]:
		pc.set_view(view)
		await _bout("%s_sweep" % view, false)
		await _bout("%s_pressed" % view, true)
	print("SWEEP FILM done")
	quit()


func _al() -> Dictionary:
	return ce._targets_by_id["duelist_ser_aldric"]


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.9)


func _tick() -> void:
	var d := (_al()["pos"] as Vector3) - a.global_position
	pc.cam_yaw = lerp_angle(pc.cam_yaw, wrapf(atan2(d.x, d.z) + PI, -PI, PI), 0.12)
	a.face_yaw = wrapf(pc.cam_yaw - PI, -PI, PI)
	a.vitals.hp = a.vitals.max_hp
	a.vitals.stamina = a.vitals.max_stamina
	await physics_frame


func _bout(nm: String, third: bool) -> void:
	while String(_al()["state"]) != "idle" or a.is_down():
		await physics_frame
	lv.world.teleport_player(a, (_al()["pos"] as Vector3) + Vector3(0.0, 0.2, 1.8))
	for i in 90:
		await _tick()
	ce.start_sparring_duel()
	var t := 0.0
	while t < 60.0 and not (String(_al()["state"]) == "windup" and String(_al()["attack_id"]) == "sweep"):
		a.command(&"block", {"on": true})
		await _tick()
		t += 1.0 / 60.0
	var wind := float(_al()["windup_sec"])
	landed = ""
	var gone := 0.0
	var k := 0
	while String(_al()["state"]) == "windup" and gone < 4.0:
		a.command(&"block", {"on": true})
		if third:
			a._guard_broken_row = 2
			a._guard_broken_at = a._clock
		await _tick()
		gone += 1.0 / 60.0
		if k < 3 and gone >= wind * [0.15, 0.55, 0.9][k]:
			await _shot("%s_%d_raised" % [nm, k])
			k += 1
	while landed == "" and gone < 6.0:
		await _tick()
		gone += 1.0 / 60.0
	var from := a.global_position
	var since := 0.0
	for i in AFTER.size():
		while since < AFTER[i]:
			await _tick()
			since += 1.0 / 60.0
		await _shot("%s_%d_after_%03dms" % [nm, 3 + i, roundi(AFTER[i] * 1000.0)])
	print("SWEEP %s: tell %.2f s, result %s, moved %.2f m, camera pitch %.2f" % [nm, wind, landed, a.global_position.distance_to(from), pc.cam_pitch])
	a.command(&"block", {"on": false})
	_al()["spar_t"] = ValleyCombatEncounters.SPAR_MAX_S
	for i in 40:
		await physics_frame
