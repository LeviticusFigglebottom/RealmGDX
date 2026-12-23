extends SceneTree
## The set spear and the tempers as a player sees them, in the valley: a boar runs onto his point (from beside, over
## his shoulder and from his eyes), then a bold, a timid and a sly man, each alone before him, all with the same arms.
## godot --path game --script res://tools/visual_audit/temper_film.gd -- out=C:/dir      (needs a window)

const DT := 1.0 / 60.0
const MEN := {"bold": {"bold": 90, "hot": 60, "ambitious": 30}, "timid": {"bold": -90, "hot": -50, "loyal": 30}, "sly": {"honest": -90, "hot": -60}}
var lv: LivingValley
var a: RigActor
var side: Camera3D
var _md: MonsterData
var ground := Vector3.ZERO
var out := OS.get_user_data_dir()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.9)


func _look(p: Vector3) -> void:
	var pc := lv.player_ctrl
	var to := p - (a.global_position + Vector3.UP * 1.6)
	pc.cam_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.9, 0.6)
	pc.cam_yaw = atan2(-to.x, -to.z)
	a.face_yaw = wrapf(pc.cam_yaw - PI, -PI, PI)


## "side": a camera of its own, square to the line between them. Else the player's view of that name.
func _view(v: String, foe: Vector3) -> void:
	side.current = v == "side"
	if v == "side":
		var mid := (a.global_position + foe) * 0.5 + Vector3.UP
		var line := (foe - a.global_position) * Vector3(1, 0, 1)
		side.global_position = mid + line.normalized().cross(Vector3.UP) * maxf(4.5, line.length() * 0.9)
		side.look_at(mid)
	else:
		lv.player_ctrl.cam.current = true


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("temper_film")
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
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	lv.player_ctrl.input_enabled = false
	lv.set_live_weather("clear")
	if lv.ai_director != null:
		lv.ai_director.set_hour(12.0)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.call("set_hour", 12.0, true)
	_md = MonsterData.new()
	_md.load_all()
	side = Camera3D.new()
	side.fov = 45.0
	lv.add_child(side)
	a = lv.player_actor
	var ce := lv.combat_encounters
	ground = ce.get_target_status("dummy_timber")["pos"] + Vector3(0.0, 0.2, 14.0)
	for f: Dictionary in ce._fighters:
		f["present"] = false
		f["pos"] = (f["pos"] as Vector3) + Vector3(0.0, -200.0, 0.0)
	lv.world.teleport_player(a, ground)
	lv.action_equip_weapon_in_slot(1, "ash_spear", "steel")
	for i in 60:
		await physics_frame
	for v: String in ["side", "tp", "fp"]:
		await _boar(v)
	lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	for who: String in MEN:
		await _man(who)
	print("TEMPER FILM done")
	quit()


func _boar(v: String) -> void:
	if v != "side":
		lv.player_ctrl.set_view(StringName(v))
	lv.world.teleport_player(a, ground)
	var at := ground + Vector3(0.0, 0.0, 13.0)
	at.y = lv.world.ground_y_at(at.x, at.z)
	var b := WildBestiary.new()
	lv.add_child(b)
	b.setup_wild(lv.world, "film_" + v, [{"species": "dire_boar", "pos": at, "yaw": PI, "leads": false}], at, 7, true, _md)
	if b.occupants.is_empty():
		print("TEMPER FILM boar %s: no boar stands" % v)
		b.queue_free()
		return
	var rec: Dictionary = b.occupants[0]
	rec.awake = true
	a.vitals.reset()
	a.command(&"block", {"on": true})
	var ran := false
	var pawed := false
	var after := -1
	for i in 1500:
		var foe := b.cell_to_world(rec.cell)
		_look(foe + Vector3.UP * 0.6)
		_view(v, foe)
		b.tick_combat(DT, [{"slot": 0, "actor": a}])
		await physics_frame
		var charging: bool = rec.has("charge")
		if charging and not pawed:
			pawed = true
			await _shot("boar_%s_a_paws" % v)
		if charging and not ran and float(rec.hold_t) <= float(rec.charge.run_s) * 0.5:
			ran = true
			await _shot("boar_%s_b_runs" % v)
		if ran and not charging and after < 0:
			after = 0
		if after >= 0:
			after += 1
			if after in [2, 12, 40]:
				await _shot("boar_%s_c_met_%02d" % [v, after])
			if after > 41:
				break
	print("TEMPER FILM boar %s: ran %s, it stands at %.1f m, he lost %.0f" % [v, ran, b.cell_to_world(rec.cell).distance_to(a.global_position), a.vitals.max_hp - a.vitals.hp])
	a.command(&"block", {"on": false})
	b.queue_free()
	for i in 30:
		await physics_frame


func _man(who: String) -> void:
	lv.world.teleport_player(a, ground)
	var at := ground + Vector3(0.0, 0.0, 3.5)
	at.y = lv.world.ground_y_at(at.x, at.z)
	var ce := lv.combat_encounters
	var f := ce.spawn_battle_fighter({"id": "film_" + who, "display_name": who, "kind": "soldier", "faction": "test", "role": &"guard", "gear_kit": &"outlaw",
		"archetype": "falchion", "material_tier": "iron", "shield_kind": "buckler", "armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh",
		"hp": 85.0, "poise": 40.0, "attack_damage": 12.0, "attack_poise": 14.0, "move_speed": 3.2, "hostile": true, "pos": at, "patrol_points": [at],
		"person_seed": 55, "with_trail": false, "side": "b", "brain_id": "bandit_skirmisher", "traits": MEN[who]})
	f["aggro"] = true
	f["state"] = "chase"
	for v: String in ["side", "tp", "fp"]:
		if v != "side":
			lv.player_ctrl.set_view(StringName(v))
		var seen := {}
		for i in 240:
			a.vitals.reset()
			_look((f["pos"] as Vector3) + Vector3.UP)
			_view(v, f["pos"])
			await physics_frame
			var st := String(f["state"])
			if (i in [60, 230] or (st == "windup" and not seen.has(st))):
				seen[st] = true
				await _shot("man_%s_%s_%03d_%s" % [who, v, i, st])
	print("TEMPER FILM %s: %.1f m off, %s" % [who, (f["pos"] as Vector3).distance_to(a.global_position), f["state"]])
	f["present"] = false
	f["pos"] = (f["pos"] as Vector3) + Vector3(0.0, -200.0, 0.0)
	for i in 20:
		await physics_frame
