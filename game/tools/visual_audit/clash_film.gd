extends "res://tools/visual_audit/fight_film.gd"
## Where two weapons meet, every frame of it: a parry, a blow on a blade, a blow on a shield (place=stone, the paved square), a blow on a wall
## of stone (place=barrow). Each is pictured from two frames before to twenty after, and once more with no spark at all.
##   godot --path game --fixed-fps 60 --script res://tools/visual_audit/clash_film.gd -- out=C:/dir [place=barrow] [view=tp|fp] [hour=20]

var _before: Array = []


func _valley() -> void:
	if _args.place != "barrow":
		_args.place = "stone"
	var in_barrow: bool = _args.place == "barrow"
	_args.kits = ""
	_args.scene = "clash"
	await _bare()
	if in_barrow:
		await _wall()
		return
	var c := _paved()
	var at := Vector3(c.x, _lv.world.ground_y_at(c.x, c.y), c.y)
	for row: Array in [["parry", ""], ["blade", ""], ["shield", "heater_shield"]]:
		_lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", row[1])
		_lv.action_select_weapon_slot(1)
		_lv.world.teleport_player(_a, at + Vector3(0.0, 0.3, 1.7))
		await _phys(50)
		await _settled()
		_foe = _robber(String(row[0]), at, {"bold": 95, "hot": 80}, "arming_sword")
		await _phys(90)
		await _met(String(row[0]))
		_a.command(&"block", {"on": false})
		_lv.combat_encounters._fighters.erase(_foe)
		(_foe["actor"] as Node).queue_free()
		_foe = {}
		await _phys(80)


## blood_film's valley without its fights.
func _bare() -> void:
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 42
	var tmp := OS.get_user_data_dir().path_join("blood_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	_lv.enable_autosave = false
	root.add_child(_lv)
	await _phys(40)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	_lv.set_live_weather("clear")
	if _lv.atmosphere_rig != null:
		_lv.atmosphere_rig.call("set_hour", float(_args.hour), true)
	_host = _lv
	_a = _lv.player_actor
	_pc = _lv.player_ctrl
	if _args.place == "barrow":
		_lv.action_toggle_dungeon()
		await _phys(60)
	_pc.set_view(StringName(String(_args.view)))


func _live() -> int:
	return _lv.combat_feedback_vfx.live_cube_count()


## The guard goes up in time for a parry, or long before; the pictures begin two frames before the first spark.
func _met(tag: String) -> void:
	var up := false
	for i in 1500:
		_a.vitals.hp = _a.vitals.max_hp
		_a.vitals.stamina = _a.vitals.max_stamina
		_look(_foe["pos"], -0.12, 0.35)
		var left := float(_foe.get("windup_sec", 0.6)) - float(_foe.get("state_t", 0.0)) if String(_foe["state"]) == "windup" else 9.0
		var want := tag != "parry" or left < 0.05 or String(_foe["state"]) == "active"
		if want != up:
			up = want
			_a.command(&"block", {"on": up})
		if await _pictured(tag):
			return
	print("no clash for ", tag)


func _wall() -> void:
	_lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "")
	_lv.action_select_weapon_slot(1)
	await _settled()
	_lv.combat_encounters.set_process(false)
	var space := _a.get_world_3d().direct_space_state
	var best := {}
	for k in 24:                                   # the nearest wall, square before him
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0)
		var from := _a.global_position + Vector3(0.0, 1.2, 0.0)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 12.0, HitSweeper.WORLD_LAYER))
		if not h.is_empty() and absf((h["normal"] as Vector3).y) < 0.2 and (best.is_empty() or from.distance_to(h["position"]) < float(best["m"])):
			best = {"m": from.distance_to(h["position"]), "at": h["position"], "n": h["normal"]}
	if best.is_empty():
		print("no wall")
		return
	var n: Vector3 = best["n"]
	var wall: Vector3 = best["at"]
	_lv.world.teleport_player(_a, Vector3(wall.x, _a.global_position.y + 0.1, wall.z) + n * 0.95)
	await _phys(30)
	for dir: StringName in [&"right", &"overhead"]:
		for i in 60:
			_look(wall, -0.12, 0.35)
			await physics_frame
		_a.vitals.stamina = _a.vitals.max_stamina
		_a.command(&"attack_press", {"dir": dir})
		var met := false
		for i in 90:
			if i == 2:
				_a.command(&"attack_release", {})
			_look(wall, -0.12, 0.35)
			if await _pictured("stone_" + String(dir)):
				met = true
				break
		if not met:
			print("no spark off the wall for ", dir)
		await _phys(70)


## One frame; true when a clash began in it and has been pictured to its end.
func _pictured(tag: String) -> bool:
	await physics_frame
	await RenderingServer.frame_post_draw
	_before.append(root.get_texture().get_image())
	if _before.size() > 3:
		_before.pop_front()
	if _live() == 0:
		return false
	print("%s: %d splinters, light %s, result %s" % [tag, _live(), _lv.combat_feedback_vfx._lights.any(func(l: OmniLight3D) -> bool: return l.visible), _lv.last_parry_event.get("result", "")])
	for k in _before.size():
		(_before[k] as Image).save_jpg("%s/%s_%s_%02d.jpg" % [_out, tag, _args.view, k], 0.93)
	for i in 20:
		await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s_%s_%02d.jpg" % [_out, tag, _args.view, 3 + i], 0.93)
		_shot += 1
	_before.clear()
	return true
