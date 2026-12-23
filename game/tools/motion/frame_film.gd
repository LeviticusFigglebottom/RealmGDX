extends "res://tools/motion/foot_film.gd"
## The third-person lens (HeroFraming) as a player has it: two still frames, on the flat and going down a slope, then walks
## without a cut on which the rule goes off and on: a lock taken and let go, a bow drawn and let down, in at a door and out.
##   Godot --path game --fixed-fps 60 --script res://tools/motion/frame_film.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir>
## Writes flat.jpg, down.jpg, <walk>_<n>.jpg, and for every walk the most the lens's nod changes in a tick (degrees) against
## the line from it to him, and the lowest his soles are in the picture.


func _find_crag() -> void:
	pass


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.enable_autosave = false
	root.add_child(_lv)
	for i in 60:
		await physics_frame
	var o := ValleyOrientation.of(_lv)
	if o != null:
		if ValleyOrientation.is_asking(_lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	_a = _lv.player_actor
	_pc = _lv.player_ctrl
	for i in 1200:
		if not _lv.world.is_held(_a):
			break
		await process_frame
	for i in 240:
		await process_frame
	_find_street()
	await _stand(_start, _way)
	await _shot("flat")
	_say("flat", 0)
	var hill := _find_slope()
	if hill.is_empty():
		print("FRAME: no slope found")
	else:
		await _stand(hill[0], hill[1])
		await _shot("down")
		_say("down, %.0f degrees" % hill[2], 0)
	await _stand(_start, _way)
	var foe: Dictionary = _lv.combat_encounters.spawn_battle_fighter({"id": "frame_man", "display_name": "", "kind": "bandit", "faction": "wild_highwaymen", "role": &"bandit", "gear_kit": &"outlaw",
		"archetype": "falchion", "material_tier": "iron", "shield_kind": "", "armor_dr": 0.1, "impact_material": "flesh", "hp": 900.0, "poise": 900.0, "attack_damage": 0.1, "attack_poise": 0.1,
		"windup_sec": 30.0, "active_sec": 0.15, "recover_sec": 0.6, "guard_break": false, "move_speed": 0.0, "hostile": false, "pos": _start + _way * 11.0,
		"patrol_points": [_start + _way * 11.0], "person_seed": 77, "loot_index": 0, "with_trail": false, "side": "b", "friendly": false, "brain_id": "bandit_skirmisher"})
	print("FRAME: a man to lock on: ", not foe.is_empty())
	await _walk("lock", 5.0, [[&"move_forward", 0, 75], [&"lock_on", 60, 63], [&"lock_on", 200, 203], [&"move_back", 210, 290]])
	_lv.call("action_equip_weapon_in_slot", 1, "recurve_bow", "yew", "")
	await _stand(_start, -_way)
	await _walk("aim", 5.0, [[&"move_forward", 0, 999], [&"attack", 90, 190]])
	var door := _find_door()
	if door.is_empty():
		print("FRAME: no door found")
	else:
		await _stand(door[0], door[1])
		await _walk("door", 7.0, [[&"move_forward", 0, 170], [&"move_back", 230, 420]])
	quit()


func _stand(at: Vector3, way: Vector3) -> void:
	await _go_to(at)
	var snap: Dictionary = (_lv.session.sync_weather_to_world(String(_lv.world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = 13
	snap["minute"] = 0
	_lv.atmosphere_rig.apply_snapshot(snap, {"target_center": _a.global_position, "volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 0.0})
	_a.face_yaw = atan2(way.x, way.z)
	_pc.cam_yaw = atan2(-way.x, -way.z)
	_pc.cam_pitch = PlayerController.TP_INITIAL_PITCH
	_pc.set_view(&"tp")
	for i in 120:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, name], 0.92)


## Where his soles are in the picture, 0 the upper edge, 1 the lower.
func _soles() -> float:
	return _pc.cam.unproject_position(_a.global_position).y / float(root.size.y)


func _say(what: String, _n: int) -> void:
	print("FRAME: %s: soles at %.3f of the height, top of the head %.3f, rule %.2f" % [what, _soles(), _pc.cam.unproject_position(_a.global_position + Vector3.UP * 1.75).y / float(root.size.y), float(_pc.get("_tp_feet_w"))])


func _walk(name: String, secs: float, held: Array) -> void:
	var nod := NAN
	var nod_v := 0.0
	var most := 0.0
	var jerk := 0.0
	var at_tick := 0
	var low := 0.0
	var least := 1.0
	var n := 0
	for i in int(secs * 60.0):
		for h: Array in held:
			_press(h[0], held.any(func(o: Array) -> bool: return o[0] == h[0] and i >= int(o[1]) and i < int(o[2])))
		await process_frame
		var now := rad_to_deg(_pc.cam.rotation.x)
		if not is_nan(nod):
			if absf(now - nod) > most:
				most = absf(now - nod)
				at_tick = i
			jerk = maxf(jerk, absf(now - nod - nod_v))
			nod_v = now - nod
		nod = now
		low = maxf(low, _soles())
		least = minf(least, float(_pc.get("_tp_feet_w")))
		if i % 10 == 0:
			await _shot("%s_%02d" % [name, n])
			print("  %s %02d profile %s rule %.2f nod %.2f soles %.3f boom %.2f" % [name, n, _pc.tp_profile, float(_pc.get("_tp_feet_w")), now, _soles(), _pc.cam_hit_distance])
			n += 1
	for h: Array in held:
		_press(h[0], false)
	print("FRAME: %s: the nod changes %.2f degrees in a tick at most (tick %d), its speed %.2f; the rule fell to %.2f; soles at %.3f at most" % [name, most, at_tick, jerk, least, low])
	for i in 60:
		await process_frame


## A straight way of 8 m down a slope of 8 to 20 degrees, clear before and behind: [place, way, degrees].
func _find_slope() -> Array:
	var space: PhysicsDirectSpaceState3D = _a.get_world_3d().direct_space_state
	for r in range(2, 26):
		for k in 24:
			var c := _start + Vector3(sin(TAU * k / 24.0), 0.0, cos(TAU * k / 24.0)) * r * 5.0
			for j in 8:
				var way := Vector3(sin(TAU * j / 8.0), 0.0, cos(TAU * j / 8.0))
				var top: float = _lv.world.ground_y_at(c.x - way.x * 4.0, c.z - way.z * 4.0)
				var mid: float = _lv.world.ground_y_at(c.x, c.z)
				var foot: float = _lv.world.ground_y_at(c.x + way.x * 4.0, c.z + way.z * 4.0)
				if top - mid < 0.56 or mid - foot < 0.56 or top - mid > 1.45 or mid - foot > 1.45 or is_finite(_lv.world.query_water_y(Vector3(c.x + way.x * 4.0, foot, c.z + way.z * 4.0))):
					continue
				var a := Vector3(c.x - way.x * 4.0, top + 1.2, c.z - way.z * 4.0)
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(a, Vector3(c.x + way.x * 4.0, foot + 1.2, c.z + way.z * 4.0), 1, [_a.get_rid()])).is_empty():
					return [Vector3(c.x, mid + 0.05, c.z), way, rad_to_deg(atan((top - foot) / 8.0))]
	return []


## Four metres before the door of a home that has nothing in the way: [place, way in].
func _find_door() -> Array:
	var ai: Variant = _lv.get("ai_director")
	var space: PhysicsDirectSpaceState3D = _a.get_world_3d().direct_space_state
	var best := INF
	var out: Array = []
	for ag: Variant in ai.residents.agents:
		var home: Dictionary = ai.residents.places.home(String(ag.person.get("home", "")))
		if not home.has("door") or not home.has("out"):
			continue
		var d: Vector2 = home["door"]
		var w := -(home["out"] as Vector2).normalized()
		var y: float = _lv.world.ground_y_at(d.x - w.x * 4.0, d.y - w.y * 4.0)
		var from := Vector3(d.x - w.x * 4.0, y + 1.1, d.y - w.y * 4.0)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(w.x, 0.0, w.y) * 6.0, 1, [_a.get_rid()])).is_empty() and from.distance_to(_start) < best:
			best = from.distance_to(_start)
			out = [Vector3(from.x, y + 0.05, from.z), Vector3(w.x, 0.0, w.y)]
	return out
