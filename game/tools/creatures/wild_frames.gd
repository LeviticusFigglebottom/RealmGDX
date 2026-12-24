extends "res://tools/visual_audit/route_perf.gd"
## Lane creatures: the monsters of the open country where the game itself put them (launcher, New Journey, High,
## 1920x1080, the region on), each lair as a player comes on it.
##   REALM_REGION=1 godot --path game --script res://tools/creatures/wild_frames.gd -- out=<dir> --saves-root=<dir>
##     --prefs-dir=<dir> [max=12] [only=species,...] [notice=1] [stage=species,...]
## Per species with a lair in the region, the lair nearest the middle: <species>_far (as they live, unaware) and, with
## notice=1, <species>_near (the player 7 m off, a moment after). Writes wilds.json: what stood where, the clips asked
## for, and the draw calls of the view with the lair shown and hidden.

var _max := 12
var _only: PackedStringArray = []
var _notice := false
var _knobs := {}                       # set=<knob>=<value>: a world made otherwise (set=world.climate=hot)
var _seed := 0                         # seed=<n>: a world other than the one the launcher offers
var _stage: PackedStringArray = []


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		var v := a.substr(k.length() + 1)
		match k:
			"max": _max = int(v)
			"only": _only = v.split(",", false)
			"seed": _seed = int(v)
			"set": _knobs[v.get_slice("=", 0)] = v.substr(v.find("=") + 1)
			"notice": _notice = v == "1"
			"stage": _stage = v.split(",", false)
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	if _seed > 0:
		menu.call("set_world_seed", _seed)
	for kn: String in _knobs:
		var raw := String(_knobs[kn])
		var val: Variant = str_to_var(raw) if raw.is_valid_float() or raw.begins_with("{") else raw
		print("wild_frames: %s = %s: %s" % [kn, val, (menu.get("schema_config") as M6SchemaConfig).set_knob(kn, val)])
	menu.call("launch_new_world")
	await _wait_for(func() -> bool: return _valley() != null, 120.0)
	await _seconds(8.0)
	var lv := _valley()
	if lv == null:
		print("wild_frames: no valley")
		quit(1)
		return
	var world: ValleyWorld = lv.get("world")
	var wm: WildMonsters = world.wild_monsters
	if world.region == null or wm == null or not wm.enabled():
		print("wild_frames: the wilds are off (region %s, wild %s)" % [world.region != null, wm != null])
		quit(1)
		return
	var rider := lv.get("player_actor") as RigActor
	(lv.get("player_ctrl") as Node).set("input_enabled", false)
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
		await _seconds(0.5)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	for cl: Node in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 55.0
	GraphicsQuality.see_far(cam)
	root.add_child(cam)
	if await _film(lv, world, wm, rider, cam):
		quit()
		return
	# Every lair of the region, nearest the middle first, one a species.
	var cell := float((wm._doc as Dictionary)["cell_m"])
	var n := int(ceil(world.region.design.half / cell))
	var plans: Array = []
	var tally := {}
	for cz in range(-n, n):
		for cx in range(-n, n):
			var pl := wm.plan(cx, cz)
			if not pl.is_empty():
				plans.append(pl)
				tally[pl.species] = int(tally.get(pl.species, 0)) + 1
	plans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.at as Vector2).length() < (b.at as Vector2).length())
	print("wild_frames: %d lairs, %d species %s" % [plans.size(), tally.size(), JSON.stringify(tally)])
	# `stage`: a species this region has no lair of, in the first place of the open country level enough for its size.
	for sp: String in _stage:
		var room := LairDress.ring_m(DungeonBestiary.creature_of(sp))
		var put := false
		for cz in range(-n * 3, n * 3):
			for cx in range(-n * 3, n * 3):
				var at := Vector2(cx, cz) * cell / 3.0 + Vector2(17.0, 23.0)
				var id := WildMonsters.cell_id(floori(at.x / cell), floori(at.y / cell))
				if put or plans.any(func(q: Dictionary) -> bool: return int(q.id) == id and q.has("staged")) or not wm._fits(world.region.design, at, "open", room):
					continue
				put = true
				plans = plans.filter(func(q: Dictionary) -> bool: return int(q.id) != id)
				var made := {"species": sp, "lair": "roost", "at": at, "n": 1, "size": "huge", "night_only": false, "id": id, "staged": true}
				wm.plans[id] = made
				plans.push_front(made)
		print("wild_frames: staged %s %s" % [sp, put])
	var rows: Array = []
	var seen := {}
	for pl: Dictionary in plans:
		if seen.has(pl.species) or rows.size() >= _max or (not _only.is_empty() and not _only.has(String(pl.species))):
			continue
		seen[pl.species] = true
		var row := await _lair(lv, world, wm, rider, cam, pl)
		rows.append(row)
		print("wild_frames: ", JSON.stringify(row))
	_write("wilds.json", {"gpu": RenderingServer.get_video_adapter_name(), "lairs": plans.size(), "tally": tally, "rows": rows})
	quit()


## A film of its own in the place of the lairs (hunt_film.gd); true when there was one.
func _film(_lv: Node, _world: ValleyWorld, _wm: WildMonsters, _rider: RigActor, _cam: Camera3D) -> bool:
	return false


func _wait_for(what: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if bool(what.call()):
			return true
		await process_frame
	return false


func _put(lv: Node, world: ValleyWorld, rider: RigActor, at: Vector2, look: Vector2) -> void:
	world.teleport_player(rider, Vector3(at.x, world.ground_y_at(at.x, at.y) + 0.3, at.y))
	var d := (look - at).normalized()
	rider.set("face_yaw", atan2(d.x, d.y))
	(lv.get("player_ctrl") as Node).set("cam_yaw", atan2(-d.x, -d.y))


func _lair(lv: Node, world: ValleyWorld, wm: WildMonsters, rider: RigActor, cam: Camera3D, pl: Dictionary) -> Dictionary:
	var c := pl.at as Vector2
	var row := {"species": pl.species, "lair": pl.lair, "n": pl.n, "at": [c.x, c.y], "size": pl.size, "night_only": pl.night_only}
	# A night lair is shown by night: the hour the lairs go by is set, and the sky with it.
	var hour := 21 if bool(pl.night_only) else 11
	var stand := c + Vector2(24.0, 0.0)
	_put(lv, world, rider, stand, c)
	row["arrived"] = await _here(lv, world, rider)
	var up := await _wait_for(func() -> bool:
		if bool(pl.night_only):
			wm.hour = 21.0
		return wm.lairs.has(int(pl.id)), 45.0)
	row["raised"] = up
	if not up:
		return row
	await _seconds(2.5)
	var b := wm.lairs[int(pl.id)] as WildBestiary
	var tall := 1.0
	var mid := Vector3.ZERO
	var alive := 0
	for rec: Dictionary in b.occupants:
		if bool(rec.alive):
			tall = maxf(tall, b._height_of(rec))
			mid += b._visual_pos(rec)
			alive += 1
	if alive == 0:
		row["raised"] = false
		return row
	mid /= float(alive)
	var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", world.region.design.biome_at(c.x, c.y), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = hour
	snap["minute"] = 0
	lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(mid.x, mid.y - 1.2, mid.z), "volume_radius": 18.0,
		"volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
	# They stand up to 7 m apart: the picture is of the one nearest their middle.
	var one: Dictionary = {}
	for rec: Dictionary in b.occupants:
		if bool(rec.alive) and (one.is_empty() or b._visual_pos(rec).distance_to(mid) < b._visual_pos(one).distance_to(mid)):
			one = rec
	mid = b._visual_pos(one)
	tall = maxf(0.8, b._height_of(one))
	# The clearest of many ways to see it: nothing between the eye and its middle.
	var best := Vector3.INF
	var space := cam.get_world_3d().direct_space_state
	for i in 48:
		var a := TAU * float(i % 16) / 16.0
		var dist: float = maxf(3.2, tall * 2.2) * [1.0, 0.75, 1.35][i / 16]
		var e := Vector3(mid.x + cos(a) * dist, 0.0, mid.z + sin(a) * dist)
		e.y = maxf(world.ground_y_at(e.x, e.z) + 1.7, mid.y + 0.6)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(e, mid + Vector3.UP * tall * 0.6))
		var low := space.intersect_ray(PhysicsRayQueryParameters3D.create(e, mid + Vector3.UP * tall * 0.2))
		if hit.is_empty() and low.is_empty():
			best = e
			break
	row["clear_view"] = best != Vector3.INF
	if best == Vector3.INF:
		best = mid + Vector3(tall * 1.8, tall * 0.9, 0.0)
	cam.global_position = best
	cam.look_at(mid + Vector3.UP * tall * 0.45)
	cam.make_current()
	_clear_cards()
	await _seconds(1.2)
	row["alive"] = alive
	row["tall_m"] = snappedf(tall, 0.01)
	row["calls_with"] = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await _save(String(pl.species) + "_far")
	# Seen, by the pixels: how much of the picture changes when they are taken away, over what changes by itself.
	paused = true
	var p0 := await _pixels()
	var p1 := await _pixels()
	b.visible = false
	var p2 := await _pixels()
	b.visible = true
	paused = false
	row["seen_pct"] = snappedf(maxf(0.0, _differs(p1, p2) - _differs(p0, p1)) * 100.0, 0.01)
	b.visible = false
	await _seconds(0.4)
	row["calls_without"] = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	b.visible = true
	# Feet on the ground they stand on, not in it or over it.
	var off := 0.0
	for rec: Dictionary in b.occupants:
		var p := b._visual_pos(rec)
		off = maxf(off, absf(p.y - world.ground_y_at(p.x, p.z)))
	row["ground_off_m"] = snappedf(off, 0.01)
	if _notice:
		var to := Vector2(best.x - mid.x, best.z - mid.z).normalized().rotated(0.5)
		_put(lv, world, rider, Vector2(mid.x, mid.z) + to * 7.0, Vector2(mid.x, mid.z))
		await _here(lv, world, rider)
		_clear_cards()
		await _seconds(1.0)
		mid = b._visual_pos(one)
		cam.global_position = rider.global_position + Vector3(to.x, 0.0, to.y) * 2.6 + Vector3(-to.y, 0.0, to.x) * 1.1 + Vector3.UP * 2.3
		cam.look_at(mid + Vector3.UP * tall * 0.4)
		cam.make_current()
		await _frames(3)
		row["in_combat"] = b.is_player_in_combat(0)
		await _save(String(pl.species) + "_near")
	return row


## Till the player stands on his ground and the card that covers the wait is gone.
func _here(lv: Node, world: ValleyWorld, rider: RigActor) -> bool:
	await _frames(4)
	return await _wait_for(func() -> bool: return not world.is_held(rider) and not ValleyArrival.is_arriving(lv), 40.0)


func _clear_cards() -> void:
	for cl: Node in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false


func _pixels() -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(480, 270, Image.INTERPOLATE_BILINEAR)
	return im


## The share of the picture that is not the same in both.
static func _differs(a: Image, b: Image) -> float:
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			var c := a.get_pixel(x, y)
			var d := b.get_pixel(x, y)
			if absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b) > 0.06:
				n += 1
	return float(n) / float(a.get_width() * a.get_height())
