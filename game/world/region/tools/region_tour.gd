extends "res://tools/region/region_ride.gd"
## A photographer's tour of the country round Belorgard in the real game (launcher, New Journey, High, 1920x1080, the
## game's own light, air and weather), for judging the biome looks, the points of interest and the borders by eye.
##   REALM_REGION=1 godot --path game --script res://world/region/tools/region_tour.gd -- out=<dir> --saves-root=<dir>
##     --prefs-dir=<dir> [seed=1] [set=<knob>=<json>]... [biomes=1] [pois=1] [borders=<n>] [shots=<json file>]
##     [only=a,b] [hours=12,18.6] [weather=clear] [tag=x] [max=<n>] [helm=1] [water=<n>] [preset=High]
##     [live=<dir>] [live_s=230] [world=<preset id of New Journey>]
## biomes=1: per biome of the plan, the place where it is purest: <biome>_eye (2.2 m up, down the most open view) and
##   <biome>_high (26 m up). pois=1: per point of interest, from out along its way in, 2.4 m up. borders=n: n places
##   where two looked biomes meet; water=n: n places along the country's river, its falls, its lakes and pools a biome, from 14 m up along the border. shots: [{name, at: [x, z], look: [x, z], h, hour,
##   weather}]. set: overrides for New Journey (a knob the menu does not offer is set all the same).
## live: afterwards, for live_s seconds, <dir>/cmd.json is read whenever its "id" changes: {id, shaders: [res paths read again],
##   scripts: [res paths], water: true (Belorgard's water is made again), shots: [...],
##   find: [parts of names]}; pictures go to <dir>, then <dir>/done_<id>.
## Prints one line a picture (place, biome, draw calls) and writes tour.json.

var _seed := 0
var _preset := "High"                 # preset=Low|Medium|High|Ultra
var _world := ""                      # world=old_empire ...: the card of New Journey that is chosen
var _sets: Array = []
var _want := {}
var _only: PackedStringArray = []
var _hours: Array[float] = [12.0]
var _weather := "clear"
var _tag := ""
var _max := 999
var _file := ""
var _live := ""
var _live_s := 230.0
var _circle_s := 20.0                # circle=<s>: how long to wait for the whole country in reach; 0 = the picture right after the jump
var _weather_now := ""
var _cam: Camera3D = null


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		var v := a.substr(k.length() + 1)
		match k:
			"seed": _seed = int(v)
			"preset": _preset = v
			"world": _world = v
			"set": _sets.append([v.get_slice("=", 0), JSON.parse_string(v.substr(v.get_slice("=", 0).length() + 1))])
			"biomes", "pois", "borders", "helm", "water": _want[k] = int(v)
			"only": _only = v.split(",", false)
			"weather": _weather = v
			"tag": _tag = v
			"live": _live = v
			"live_s": _live_s = float(v)
			"circle": _circle_s = float(v)
			"max": _max = int(v)
			"shots": _file = v
			"hours":
				_hours.clear()
				for h: String in v.split(",", false):
					_hours.append(float(h))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	load("res://polish/graphics_quality.gd").call("apply_preset", _preset, null, root)      # before anything is drawn: changing it later makes every pipeline anew (50 s)
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	if _world != "":
		print("region_tour: world %s %s" % [_world, str(menu.call("select_preset", _world)).left(160)])
	if _seed > 0:
		menu.call("set_world_seed", _seed)
	for kv: Array in _sets:
		print("region_tour: set ", kv, " ", (menu.get("schema_config") as Object).call("set_knob", kv[0], kv[1], true))
	var t0 := Time.get_ticks_msec()
	print("region_tour: launch ", str(menu.call("launch_new_world")).left(300))
	while _valley() == null and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await _seconds(6.0)
	var lv := _valley()
	if lv == null:
		print("region_tour: no valley")
		quit(1)
		return
	var world: ValleyWorld = lv.get("world")
	_rg = world.region
	_rider = lv.get("player_actor") as RigActor
	var pc := lv.get("player_ctrl") as PlayerController
	pc.set("input_enabled", false)
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
		await _seconds(0.5)
	load("res://polish/graphics_quality.gd").call("apply_preset", _preset, lv, root)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)       # the preset turns it on again, and Low holds 60: a measured frame is the machine's own
	Engine.max_fps = 0
	for cl: Node in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false        # pictures of the land: no HUD, no tidings
	var cam := Camera3D.new()
	cam.fov = 70.0
	GraphicsQuality.see_far(cam)
	root.add_child(cam)
	_cam = cam
	var shots: Array = []
	if _rg != null:
		var d := _rg.design
		print("region_tour: biomes %s, half %.0f, sites %d, load notes %s" % [str(d.biome_ids), d.half, d.sites.size(), JSON.stringify(d.setup_split)])
		if _want.get("biomes", 0) > 0:
			shots.append_array(biome_shots(d))
		if _want.get("pois", 0) > 0:
			shots.append_array(_poi_shots(d))
		if _want.get("water", 0) > 0:
			shots.append_array(_water_shots(d, int(_want["water"])))
		if _want.get("borders", 0) > 0:
			shots.append_array(_border_shots(d, int(_want["borders"])))
	if _file != "":
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(_file))
		if raw is Array:
			for s: Dictionary in raw:
				shots.append(s)
	var rows: Array = []
	var done := 0
	for hour: float in _hours:
		for s: Dictionary in shots:
			var nm := String(s["name"])
			if not _only.is_empty() and not Array(_only).any(func(o: String) -> bool: return nm.contains(o)):
				continue
			if done >= _max:
				break
			done += 1
			var row := await _shot(lv, world, pc, s, hour)
			if not row.is_empty():
				rows.append(row)
	if _live != "":
		await _live_loop(lv, world, pc)
	if _want.get("helm", 0) > 0:
		# combat.helmet_vision: the hero in a closed helm, his own eyes the camera; on, then off.
		_rider.visible = true
		(_rider.rig.desc.look.accessories as Dictionary)[&"hat"] = &"bascinet"
		pc.call("set_view", &"fp")
		(pc.get("cam") as Camera3D).make_current()
		for on: bool in [true, false]:
			(_rider.get("config") as Dictionary)["combat.helmet_vision"] = on
			await _seconds(1.5)
			await _save("helmet_vision_%s" % ("on" if on else "off"))
	if _rg != null:
		for l in _rg.log_lines:
			print("region: ", l)
	_write("tour.json", {"gpu": RenderingServer.get_video_adapter_name(), "rows": rows})
	quit()


func _pager_state(points: Array) -> String:
	var out := "fps %d; " % Engine.get_frames_per_second()
	for p: Vector2 in points:
		var b := _rg.block_at(p.x, p.y)
		out += "block %s; " % ("none" if b == null else "%s %s state %d page ready %s steps %d%s" % [b.page.id, b.at, b.state, b.page.ready,
			b.steps.size(), (" next " + str((b.steps[0] as Callable).get_method())) if not b.steps.is_empty() else ""])
		for run in _rg.site_runs:
			if run.state != 3 and run.rect.has_point(p):
				out += "site over it: state %d block %d fence %s keys %s; " % [run.state, run.block.state, run.fence != null,
					run.keys.map(func(k: String) -> int: return int(_rg._key_state.get(k, 0)))]
	out += "commit %d%s; misc %d%s; uploading %s batch %d; growing %s; working %s; pages %s" % [_rg._commit.size(),
		"" if _rg._commit.is_empty() else " front %s %s next %s" % [_rg._commit[0].page.id, _rg._commit[0].at, "-" if _rg._commit[0].steps.is_empty() else str((_rg._commit[0].steps[0] as Callable).get_method())],
		_rg._misc_steps.size(), "" if _rg._misc_steps.is_empty() else " front " + str((_rg._misc_steps[0] as Callable).get_method()),
		_rg._up_task >= 0, _rg._up_batch.size(), _rg._grow.map(func(g: Array) -> String: return String(g[1])),
		_rg._near_blocks.filter(func(q: RegionPager.Block) -> bool: return q.state == RegionPager.WORKING).map(func(q: RegionPager.Block) -> String: return "%s %s %d ms" % [q.page.id, q.at, Time.get_ticks_msec() - q.t0]),
		_rg.pages.values().filter(func(q: RegionPager.Page) -> bool: return q.task >= 0).map(func(q: RegionPager.Page) -> Vector2i: return q.id)]
	return out


## A shot {scene: "camp", nth, from: [x, z], m} looks from the road at a scene beside it (WaysideLife) as the journey has it at that hour: the
## nth from there of its kind, those with people first. {} when there is none.
func _by_the_road(lv: Node, s: Dictionary, hh: float) -> Dictionary:
	lv.set_meta(&"wayside_facts", {"hour": hh})
	var wl := ValleyLife.of(lv).provider("wayside") as WaysideLife
	var from := Vector2(s["from"][0], s["from"][1]) if s.has("from") else Vector2.ZERO
	var list := wl.scenes_now(lv).filter(func(c: Dictionary) -> bool: return String(s["scene"]) in [String(c["kind"]), String(c["trace_kind"])])
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(int(a["people"]) > 0)
		var pb := int(int(b["people"]) > 0)
		return pa > pb if pa != pb else (a["pos"] as Vector2).distance_to(from) < (b["pos"] as Vector2).distance_to(from))
	if list.size() <= int(s.get("nth", 0)):
		print("region_tour: MISS %s: %d such scenes at %.0f h" % [s["name"], list.size(), hh])
		return {}
	var c: Dictionary = list[int(s.get("nth", 0))]
	var out := wl.out_of(c)
	var p: Vector2 = c["pos"]
	var eye := p - out.rotated(0.5) * float(s.get("m", 5.5))
	print("region_tour: SCENE %s %s at (%.1f, %.1f), people %d" % [s["name"], c["kind"], p.x, p.y, c["people"]])
	return s.merged({"at": [eye.x, eye.y], "look": [p.x, p.y], "exact": true, "h": s.get("h", 1.7), "lh": s.get("lh", 0.6), "settle": s.get("settle", 6.0)}, true)


## One picture: the hero is set down there so the ground comes, the camera stands clear of trunks and rock, the hour and
## the weather are put on, and it waits for the light to settle. {} when the ground never came.
func _shot(lv: Node, world: ValleyWorld, pc: PlayerController, s: Dictionary, hour: float, dir_out := "") -> Dictionary:
	if s.has("scene"):
		s = _by_the_road(lv, s, float(s.get("hour", hour)))
		if s.is_empty():
			return {}
	var at := Vector2(s["at"][0], s["at"][1]) if s["at"] is Array else s["at"] as Vector2
	var look := Vector2(s["look"][0], s["look"][1]) if s["look"] is Array else s["look"] as Vector2
	var hh := float(s.get("hour", hour))
	var wt := String(s.get("weather", _weather))
	var dir := (look - at).normalized()
	var stand := at - dir * 3.0
	if Vector2(_rider.global_position.x, _rider.global_position.z).distance_to(stand) > 4.0:
		world.teleport_player(_rider, Vector3(stand.x, world.ground_y_at(stand.x, stand.y) + 0.3, stand.y))
	_rider.set("face_yaw", atan2(dir.x, dir.y))
	pc.set("cam_yaw", atan2(-dir.x, -dir.y))
	if _rg != null and maxf(absf(at.x), absf(at.y)) > RegionDesign.HALF_B:
		var ahead := at + dir * minf(at.distance_to(look), 24.0)
		var there := func() -> bool: return _rg.collision_live(at.x, at.y) and _rg.collision_live(ahead.x, ahead.y)
		for k in 13:                       # what the pager does while nobody can be set down, every three seconds
			await _until(there, 3.0)
			if bool(there.call()):
				break
			print("region_tour: waits %d s at %s: %s" % [k * 3 + 3, at, _pager_state([at, ahead])])
		if not bool(there.call()):
			print("region_tour: NO GROUND at %s for %s" % [at, s["name"]])
			return {}
		# The whole circle round the hero, not only the spot: a rider comes to a country that stands (pictures taken before
		# that showed far ground sixty metres off).
		var missing := func() -> int:
			var n := 0
			for b in _rg._near_blocks:
				if b.state != RegionPager.LIVE and RegionGrid.rect_distance(b.rect, at.x, at.y) < _rg.load_m:
					n += 1
			return n
		var t0 := Time.get_ticks_msec()
		await _until(func() -> bool: return int(missing.call()) == 0, _circle_s)
		print("region_tour: waits %.1f s for the circle at %s, %d blocks still missing" % [(Time.get_ticks_msec() - t0) / 1000.0, at, int(missing.call())])
	await _seconds(float(s.get("settle", 1.6)))
	if wt != _weather_now:
		lv.call("set_live_weather", wt)
		_weather_now = wt
	at = _clear(world, at, look, float(s.get("h", 2.2))) if not bool(s.get("exact", false)) else at
	var y0 := world.ground_y_at(at.x, at.y)
	var wy := _rg.design.water_at(at.x, at.y) if _rg != null and maxf(absf(at.x), absf(at.y)) > RegionDesign.HALF_B else -1000.0
	var eye := Vector3(at.x, maxf(y0, wy) + float(s.get("h", 2.2)), at.y)
	if s.has("y"):
		eye.y = float(s["y"])
	var ly := world.ground_y_at(look.x, look.y) + float(s.get("lh", 1.6))
	if s.has("ly"):
		ly = float(s["ly"])
	_cam.fov = float(s.get("fov", 70.0))
	_cam.global_position = eye
	_cam.look_at(Vector3(look.x, ly, look.y))
	_cam.make_current()
	var biome := String(world.biome_id)
	var snap: Dictionary = {}
	if _rg != null and _rg.look != null:
		biome = _rg.look.biome_at(eye)
	snap = (lv.get("session").call("sync_weather_to_world", biome, -1, true) as Dictionary).duplicate(true)
	snap["hour"] = int(hh)
	snap["minute"] = int(fmod(hh, 1.0) * 60.0)
	if _rg != null and _rg.look != null:
		snap = _rg.look.tint_snapshot(snap, eye)
	lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(at.x, y0 - 1.2, at.y), "volume_radius": 18.0,
		"volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
	_rider.visible = float(s.get("h", 2.2)) > 6.0
	var card := lv.find_child("ArrivalCard", true, false)          # the card over a held arrival is no picture of the land
	if card != null and card.has_method(&"is_showing"):
		await _until(func() -> bool: return not bool(card.call(&"is_showing")), 100.0)
		if bool(card.call(&"is_showing")):
			print("region_tour: MISS %s: the arrival card still covers the land" % s["name"])
	await _seconds(float(s.get("wait", 2.5 if wt == "clear" else 4.0)))
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var full := "%s%s_%02d%s" % [s["name"], _tag, int(hh), "" if wt == "clear" else "_" + wt]
	print("region_tour: SHOT %s %s at (%.1f, %.1f, %.1f) look (%.1f, %.1f) calls %d %s" % [full, biome, eye.x, eye.y, eye.z, look.x, look.y, calls, String(s.get("note", ""))])
	for k in int(s.get("strip", 0)):               # the same view a few times, `dt` seconds apart: water is judged moving
		await RenderingServer.frame_post_draw
		var fr := root.get_texture().get_image()
		var cut: Array = s.get("cut", [480, 270, 960, 540])
		fr = fr.get_region(Rect2i(int(cut[0]), int(cut[1]), int(cut[2]), int(cut[3])))
		fr.save_jpg((dir_out if dir_out != "" else _out).path_join("%s_m%d.jpg" % [s["name"], k]), 0.9)
		await _seconds(float(s.get("dt", 0.25)))
	if dir_out != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(dir_out.path_join(String(s["name"]) + ".jpg"), 0.92)
	else:
		await _save(full)
	return {"name": full, "biome": biome, "at": [at.x, at.y], "look": [look.x, look.y], "h": s.get("h", 2.2), "hour": hh, "weather": wt, "calls": calls}


## The nearest spot to `at` with a clear view toward `look`: nothing solid (a trunk, a rock, a wall) within 9 m ahead over the
## width of the picture, nor within 1.2 m round the lens.
func _clear(world: ValleyWorld, at: Vector2, look: Vector2, h: float) -> Vector2:
	var space := root.world_3d.direct_space_state
	var best := at
	var best_open := -1.0
	for ring in 5:
		for k in (1 if ring == 0 else 8):
			var p := at + Vector2.from_angle(TAU * float(k) / 8.0) * float(ring) * 2.5
			var eye := Vector3(p.x, world.ground_y_at(p.x, p.y) + h, p.y)
			var ahead := (look - p).normalized()
			var open := 9.0
			for a: float in [-0.55, -0.28, 0.0, 0.28, 0.55]:
				var u := ahead.rotated(a)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + Vector3(u.x, 0.0, u.y) * 9.0, 1))
				if not hit.is_empty():
					open = minf(open, eye.distance_to(hit["position"]))
			for m in 6:
				var u2 := Vector2.from_angle(TAU * float(m) / 6.0)
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + Vector3(u2.x, 0.0, u2.y) * 1.2, 1)).is_empty():
					open = minf(open, 0.5)
			if h < 6.0:                                  # nor out of a reed bed, where high water plants stand before the lens
				for w: float in [-4.0, 0.0, 4.0]:
					var q := p + ahead * maxf(w, 0.0) + Vector2(-ahead.y, ahead.x) * (w if w < 0.0 else 0.0)
					if world.ground_mat_at(q.x, q.y) in [VoxelTerrainField.Mat.WET, VoxelTerrainField.Mat.MUD, VoxelTerrainField.Mat.SILT]:
						open = minf(open, 4.0)
			if open > best_open + 0.5:
				best_open = open
				best = p
			if best_open >= 9.0:
				return best
	return best


func _live_loop(lv: Node, world: ValleyWorld, pc: PlayerController) -> void:
	DirAccess.make_dir_recursive_absolute(_live)
	var end := Time.get_ticks_msec() + int(_live_s * 1000.0)
	var last := ""
	print("region_tour: LIVE")
	FileAccess.open(_live.path_join("ready"), FileAccess.WRITE).store_string("ready")
	while Time.get_ticks_msec() < end:
		await _seconds(0.3)
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(_live.path_join("cmd.json"))) if FileAccess.file_exists(_live.path_join("cmd.json")) else null
		if not (raw is Dictionary) or String((raw as Dictionary).get("id", "")) == last:
			continue
		var cmd: Dictionary = raw
		last = String(cmd["id"])
		if last == "quit":
			break
		for sp: String in cmd.get("scripts", []):
			var gs := load(sp) as GDScript
			gs.source_code = FileAccess.get_file_as_string(ProjectSettings.globalize_path(sp))
			print("region_tour: script %s %s" % [sp, error_string(gs.reload(true))])
		for sh: String in cmd.get("shaders", []):
			var rs := load(sh)
			rs.set("code", FileAccess.get_file_as_string(ProjectSettings.globalize_path(sh)))
		for k: String in cmd.get("params", {}):
			var v: Variant = cmd["params"][k]
			for mat: Variant in [_rg._water_mat if _rg != null else null, (world.overworld.get_node("VoxelWater") as MeshInstance3D).mesh.surface_get_material(0)]:
				if mat is ShaderMaterial:
					(mat as ShaderMaterial).set_shader_parameter(k, Vector3(v[0], v[1], v[2]) if v is Array else v)
		if bool(cmd.get("water", false)):
			var old := world.overworld.get_node_or_null("VoxelWater")
			for nm: String in ["FallsSheet", "FallsSpray", "FallsMist", "FallsRocks"]:
				var fo := world.overworld.get_node_or_null(nm)
				if fo != null:
					fo.free()
			if old != null:
				old.free()
			world.overworld.call("_build_water")
		var list: Array = cmd.get("shots", [])
		if not (cmd.get("find", []) as Array).is_empty() and _rg != null:      # by the names biomes=1, pois=1 and water=n give
			for f: Dictionary in biome_shots(_rg.design) + _poi_shots(_rg.design) + _water_shots(_rg.design, 5):
				if (cmd["find"] as Array).any(func(o: String) -> bool: return String(f["name"]).contains(o)):
					list.append(f)
					for hk: int in (cmd.get("find_hide", []) as Array).size():
						var f2 := f.duplicate()
						f2["name"] = "%s_without_%d" % [f["name"], hk]
						f2["hide"] = cmd["find_hide"][hk]
						list.append(f2)
		for s: Dictionary in list:
			var hid: Array = []                 # "hide": names (their beginning) of what is left out of this picture, to see what a shape belongs to
			if s.has("hide"):
				await _shot(lv, world, pc, s, float(s.get("hour", 12.0)), _live)
				for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
					if (n as GeometryInstance3D).visible and (s["hide"] as Array).any(func(h: String) -> bool: return String(n.name).begins_with(h) or String(n.get_parent().name).begins_with(h)):
						(n as GeometryInstance3D).visible = false
						hid.append(n)
				print("region_tour: hidden %d of %s" % [hid.size(), str(s["hide"])])
			await _shot(lv, world, pc, s, float(s.get("hour", 12.0)), _live)
			for n2: Variant in hid:
				if is_instance_valid(n2):
					(n2 as GeometryInstance3D).visible = true
		FileAccess.open(_live.path_join("done_" + last), FileAccess.WRITE).store_string("done")


## Where each biome of the plan is purest (its mean weight over a 55 m ring is highest), clear of water, roads, pads and
## sites; the view from there goes the way the ground falls away most, so a wood or a bank does not fill it.
static func biome_shots(d: RegionDesign) -> Array:
	var out: Array = []
	var best := {}
	var lim := d.half - 60.0
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	var z := -lim
	while z <= lim:
		var x := -lim
		while x <= lim:
			if maxf(absf(x), absf(z)) > 330.0:
				var w := d.biome_weights(x, z)
				for k in 6:
					var p := Vector2(x, z) + Vector2.from_angle(TAU * float(k) / 6.0) * 55.0
					var w2 := d.biome_weights(p.x, p.y)
					for b in w.size():
						w[b] += w2[b]
				var top := 0
				for b in w.size():
					if w[b] > w[top]:
						top = b
				var sc := w[top] / 7.0
				if sc > float((best.get(top, [0.0]) as Array)[0]) + 0.001 and d.water_at(x, z) < -900.0:
					d.node(x, z, o)
					if o[RegionDesign.O_ROAD] > 14.0 and o[RegionDesign.O_EDGE] > 30.0 and o[RegionDesign.O_RISE] < 30.0 and d.pads_height(x, z, -999.0) == -999.0:
						best[top] = [sc, Vector2(x, z)]
			x += 40.0
		z += 40.0
	for b: int in best:
		var c: Vector2 = best[b][1]
		var hc := d.design_height(c.x, c.y)
		var pick := Vector2.RIGHT
		var low := INF
		for k in 16:
			var u := Vector2.from_angle(TAU * float(k) / 16.0)
			var worst := -INF
			for r: float in [8.0, 16.0, 30.0, 55.0, 90.0]:
				worst = maxf(worst, (d.design_height(c.x + u.x * r, c.y + u.y * r) - hc) / r)
			if worst < low:
				low = worst
				pick = u
		var id := String(d.biome_ids[b])
		out.append({"name": id + "_eye", "at": c, "look": c + pick * 40.0, "h": 2.2, "note": "weight %.2f" % best[b][0]})
		out.append({"name": id + "_high", "at": c, "look": c + pick * 70.0, "h": 26.0})
	return out


func _poi_shots(d: RegionDesign) -> Array:
	var out: Array = []
	for st: Dictionary in d.sites:
		var parts: Array = st.get("parts", [])
		if parts.is_empty() or String((parts[0] as Dictionary).get("kind", "")) != "poi":
			continue
		var spec: Dictionary = parts[0]["spec"]
		var c: Vector2 = st["pos"]
		var yaw := float(st.get("yaw", float(st.get("rot", 0)) * PI * 0.5))
		var dir := Vector2(sin(yaw), cos(yaw)).rotated(0.45)
		out.append({"name": "poi_%s_%s_%s" % [spec["kind"], spec["layout"], spec["state"]], "at": c + dir * 19.0, "look": c, "h": 2.6, "lh": 2.2,
			"note": "%s %s y %.2f" % [spec["culture"], spec["biome"], float(st["y"])]})
	return out


## The river from its bank, looking down the current; each falls; each lake; the nearest pool of each biome that has them.
func _water_shots(d: RegionDesign, n: int) -> Array:
	var out: Array = []
	var fl := _rg.water_flow
	var pts: PackedVector2Array = []
	for i in d._rx.size():
		var p := Vector2(d._rx[i], d._rz[i])
		if maxf(absf(p.x), absf(p.y)) > 300.0 and maxf(absf(p.x), absf(p.y)) < d.half - 40.0:
			pts.append(p)
	for k in n:
		if pts.is_empty():
			break
		var c := pts[pts.size() * k / n]
		var dir := fl.at(c.x, c.y).normalized()
		if dir == Vector2.ZERO:
			continue
		var side := Vector2(-dir.y, dir.x) * (1.0 if k % 2 == 0 else -1.0)
		var q := c
		while d.design_height(q.x, q.y) < d.water_at(q.x, q.y) + 0.2 and q.distance_to(c) < 40.0:
			q += side * 0.5
		out.append({"name": "river_%d" % k, "at": q + side * 0.6, "look": c + dir * 16.0 - side * 1.0, "h": 2.4, "lh": 0.0})
	for f: Dictionary in d.falls:
		var pf: Vector2 = f["pos"]
		out.append({"name": "country_falls", "at": pf + (f["dir"] as Vector2) * 15.0, "look": pf, "h": 2.6, "lh": 1.0})
	for l: Dictionary in d.lakes:
		var u := Vector2(1.0, 0.3).normalized()
		out.append({"name": "lake", "at": (l["pos"] as Vector2) + u * (float(l["radius"]) * 1.25), "look": l["pos"], "h": 2.4, "lh": 0.0})
	var seen := {}
	var z := -d.half + 80.0
	while z < d.half - 80.0:
		var x := -d.half + 80.0
		while x < d.half - 80.0:
			if maxf(absf(x), absf(z)) > 300.0 and d.water_at(x, z) > -900.0 and fl.nearest(x, z, 12.0).is_empty():
				var b := d.biome_at(x, z)
				if not seen.has(b) and not d.lakes.any(func(lk: Dictionary) -> bool: return (lk["pos"] as Vector2).distance_to(Vector2(x, z)) < float(lk["radius"]) * 1.5):
					seen[b] = true
					out.append({"name": "pool_" + b, "at": Vector2(x - 9.0, z - 4.0), "look": Vector2(x, z), "h": 2.6, "lh": -0.5})
			x += 7.0
		z += 7.0
	return out


func _border_shots(d: RegionDesign, want: int) -> Array:
	var out: Array = []
	var seen := {}
	var lk := _rg.look
	for r_i in range(10, 40):
		for a_i in 48:
			var u := Vector2.from_angle(TAU * float(a_i) / 48.0)
			var p := u * float(r_i) * 40.0
			if maxf(absf(p.x), absf(p.y)) < 400.0 or maxf(absf(p.x), absf(p.y)) > d.half - 60.0:
				continue
			var side := Vector2(-u.y, u.x)
			var a := lk.biome_at(Vector3(p.x - side.x * 45.0, 0.0, p.y - side.y * 45.0))
			var b := lk.biome_at(Vector3(p.x + side.x * 45.0, 0.0, p.y + side.y * 45.0))
			var key := a + "_" + b if a < b else b + "_" + a
			if a == b or seen.has(key) or d.water_at(p.x, p.y) > -900.0:
				continue
			seen[key] = true
			out.append({"name": "border_" + key, "at": p - u * 30.0, "look": p + u * 20.0, "h": 14.0, "lh": 0.0})
			if out.size() >= want:
				return out
	return out
