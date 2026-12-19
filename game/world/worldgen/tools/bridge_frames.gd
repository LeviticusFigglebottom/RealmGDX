extends "res://tools/visual_audit/route_perf.gd"
## Worldgen lane, the bridge (docs/prod/worldgen/RECORDS.md section 5): frames in the real game of a world.generator=v2
## journey, from the road into its settlements. New Journey with the preset and seed, watch `years`, Begin, then for
## each outlying settlement (the region cut from the Chronicle at that tick), pictures from an eye 1.7 m up walking in
## along its road: 70 m out, 35 m out, the arrival point, and the square looking at its first civic building.
##
##   REALM_REGION=1 godot --path game --script res://world/worldgen/tools/bridge_frames.gd -- out=<dir> \
##       --saves-root=<dir> --prefs-dir=<dir> [seed=1] [preset=old_empire] [years=40] [hour=11] [only=hamlet_1] [focus=N]
## Writes <tag>_<hamlet>_<n>_<view>.png and bridge_frames.json (each settlement's plan kind, tier and buildings).

const EYE_M := 1.7

var _seed := 1
var _preset := "old_empire"
var _years := 40
var _hour := 11
var _only := ""
var _focus := -1
var _start := ""


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		var v := a.get_slice("=", 1)
		match k:
			"seed": _seed = v.to_int()
			"preset": _preset = v
			"years": _years = v.to_int()
			"hour": _hour = v.to_int()
			"only": _only = v
			"focus": _focus = v.to_int()
			"start": _start = v
	DirAccess.make_dir_recursive_absolute(_out)
	# A hard quit: a card or hold that never closes must not keep a render slot for the whole gdrun timeout.
	create_timer(float(OS.get_environment("BRIDGE_FRAMES_QUIT_S")) if OS.get_environment("BRIDGE_FRAMES_QUIT_S") != "" else 900.0).timeout.connect(func() -> void:
		print("bridge_frames: hard quit (watchdog)")
		quit(3))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	menu.call("select_preset", _preset)
	var sc: Object = menu.get("schema_config")
	var kr: Dictionary = sc.call("set_knob", "world.generator", "v2")
	if not bool(kr.get("ok", false)):
		print("bridge_frames: world.generator refused: %s" % str(kr))
		quit(1)
		return
	menu.call("set_world_seed", _seed)
	var wr: Dictionary = menu.call("start_watch_world", _years)
	print("bridge_frames: watch world %s" % str(wr))
	if _focus >= 0:
		# Jump in at the settlement of this index (Chronicle order), as bridge_plans.gd's focus.
		var wm: Object = menu.get("watch_mode")
		var sts: Array = (wm.get("ch") as Object).call("get_settlements")
		var sid := int((sts[clampi(_focus, 0, sts.size() - 1)] as Dictionary)["id"])
		var gb: Variant = (menu.get("spawn_picker") as Object).call("generate_backgrounds", wm.get("ch"), sid, int(menu.get("player_slot")))
		print("bridge_frames: focus %d -> settlement %d (%s)" % [_focus, sid, str((gb as Dictionary).get("ok", false)) if gb is Dictionary else "?"])
	if _start != "":
		menu.call("choose_start_place", _start)      # New Journey's place list (JourneyPlaces): start.place
		print("bridge_frames: start.place %s (offered: %s)" % [str(menu.call("start_place")), str((menu.call("open_start_places", (menu.get("spawn_picker") as Object).call("inspect_settlements", (menu.get("watch_mode") as Object).get("ch"))) as Array).map(func(p: Dictionary) -> String: return "%s %s (%s)" % [p["place"], p["name"], p["line"]]))])
	var t0 := Time.get_ticks_msec()
	var lr: Dictionary = menu.call("launch_new_world")
	print("bridge_frames: launch ok=%s settlement=%s" % [str(lr.get("ok", false)), str(lr.get("settlement_name", ""))])
	while _valley() == null and Time.get_ticks_msec() - t0 < 180000:
		await process_frame
	await _seconds(8.0)
	var lv := _valley()
	if lv == null:
		print("bridge_frames: no valley")
		quit(1)
		return
	var world: ValleyWorld = lv.get("world")
	var rg: RegionPager = world.region
	if rg == null or rg.design == null or rg.design.settlement_recs.is_empty():
		print("bridge_frames: no settlements (set REALM_REGION=1)")
		quit(1)
		return
	var rider := lv.get("player_actor") as RigActor
	print("bridge_frames: loaded, player at %s" % str(rider.global_position))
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
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	var cam := Camera3D.new()
	cam.far = 1200.0
	cam.fov = 62.0
	root.add_child(cam)
	var tag := "%s_s%d_y%d" % [_preset, _seed, _years]
	if _start != "":
		await _start_frames(lv, world, rg, rider, tag)
		quit()
		return
	var rows: Array = []
	for rec: Dictionary in rg.design.settlement_recs:
		var hid := String(rec["hamlet_id"])
		if _only != "" and hid != _only:
			continue
		var c: Vector2 = rec["pos"]
		var arr: Vector2 = rec["arrival"]
		var out_d := (arr - c).normalized()
		var civic := {}
		for b: Dictionary in rec["buildings"]:
			if String(b["role"]) != "home" and civic.is_empty():
				civic = b
		var look_c: Vector2 = (civic["pos"] as Vector2) if not civic.is_empty() else c
		var views: Array = [["a_road70", arr + out_d * 70.0, c], ["b_road35", arr + out_d * 35.0, c], ["c_arrival", arr, c],
			["d_square", c + out_d * 8.0, look_c]]
		var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
		snap["hour"] = _hour
		snap["minute"] = 0
		var n := 0
		for v: Array in views:
			var at: Vector2 = v[1]
			var tgt: Vector2 = v[2]
			var d := (tgt - at).normalized()
			var stand := at - d * 3.0
			world.teleport_player(rider, Vector3(stand.x, world.ground_y_at(stand.x, stand.y) + 0.3, stand.y))
			rider.set("face_yaw", atan2(d.x, d.y))
			pc.set("cam_yaw", atan2(-d.x, -d.y))
			await _until(func() -> bool: return rg.collision_live(at.x, at.y) and rg.collision_live(tgt.x, tgt.y), 90.0)
			await _seconds(3.0)
			lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(at.x, world.ground_y_at(at.x, at.y), at.y),
				"volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
			cam.global_position = Vector3(at.x, world.ground_y_at(at.x, at.y) + EYE_M, at.y)
			cam.look_at(Vector3(tgt.x, world.ground_y_at(tgt.x, tgt.y) + 3.0, tgt.y))
			cam.make_current()
			await _seconds(2.0)
			var name := "%s_%s_%d_%s" % [tag, hid, n, v[0]]
			print("bridge_frames: %s live %d" % [name, int(rg.stats["blocks_live"])])
			await _save(name)
			n += 1
		var types := {}
		for b2: Dictionary in rec["buildings"]:
			types[String(b2["type"])] = int(types.get(String(b2["type"]), 0)) + 1
		var pl: Dictionary = rec.get("plan", {})
		print("bridge_frames: %s %s kind %s tier %s culture %s biome %s buildings %d %s" % [hid, String(rec["name"]), String(pl.get("kind_id", "")),
			String(pl.get("tier_name", "")), String(rec["culture"]), String(rec["biome"]), (rec["buildings"] as Array).size(), str(types)])
		rows.append({"hamlet": hid, "name": rec["name"], "plan": pl, "culture": rec["culture"], "biome": rec["biome"], "types": types})
	_write("bridge_frames_%s.json" % tag, {"gpu": RenderingServer.get_video_adapter_name(), "rows": rows})
	quit()


func _until(done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await process_frame


## start=<hamlet>: the journey began in that settlement. Frames with the game's own camera and HUD: where New Journey put
## the traveller (looking down the road into the place), at the inn's door with its prompt, the inn's card, and the
## morning after the night's bed.
func _start_frames(lv: Node, world: ValleyWorld, rg: RegionPager, rider: RigActor, tag: String) -> void:
	var rec := SettlementPlanner.start_record(rg.design, _start)
	# The arrival holds the traveller on the loading card until the pages under the start are live.
	await _until(func() -> bool: return world.call("_hold_of", rider) == null, 300.0)
	await _seconds(2.0)
	var p0 := rider.global_position
	print("bridge_frames: start %s -> %s at (%.1f, %.1f, %.1f), arrival %s, %s" % [_start, String(rec.get("name", "?")), p0.x, p0.y, p0.z, str(rec.get("arrival", "?")), "IN PLACE" if not rec.is_empty() and Vector2(p0.x, p0.z).distance_to(rec["arrival"]) < 6.0 else "NOT AT THE ARRIVAL"])
	if rec.is_empty():
		return
	var pc := lv.get("player_ctrl") as PlayerController
	var c: Vector2 = rec["pos"]
	var d := (c - Vector2(p0.x, p0.z)).normalized()
	rider.set("face_yaw", atan2(d.x, d.y))
	pc.set("cam_yaw", atan2(-d.x, -d.y))
	await _until(func() -> bool: return rg.collision_live(c.x, c.y), 90.0)
	await _seconds(4.0)
	await _save("%s_start_%s_0_spawn" % [tag, _start])
	var beds := SettlementServices.points_of(rg.design, SettlementServices.kit_of(lv)).filter(func(pt: Dictionary) -> bool: return String(pt["kind"]) == "bed" and String(pt["settlement"]) == String(rec["id"]))
	if beds.is_empty():
		print("bridge_frames: start %s has NO inn bed" % _start)
		return
	var bp: Vector3 = beds[0]["pos"]
	var door: Vector2 = Vector2(bp.x, bp.z)
	var ib: Dictionary = {}
	for b: Dictionary in rec["buildings"]:
		if String(b["role"]) == "inn":
			ib = b
	var face := ((ib["pos"] as Vector2) - door).normalized() if not ib.is_empty() else d
	var stand := door - face * 1.2
	world.teleport_player(rider, Vector3(stand.x, world.ground_y_at(stand.x, stand.y) + 0.3, stand.y))
	await _until(func() -> bool: return world.call("_hold_of", rider) == null, 300.0)
	rider.set("face_yaw", atan2(face.x, face.y))
	pc.set("cam_yaw", atan2(-face.x, -face.y))
	await _seconds(4.0)
	var t: Dictionary = lv.call("interact_target")
	print("bridge_frames: at the inn door: target %s, prompt \"%s\"" % [String(t.get("kind", "")), String(lv.call("interact_prompt"))])
	await _save("%s_start_%s_1_inn_door" % [tag, _start])
	var used := bool(lv.call("use_interact_target", t))
	await _seconds(1.5)
	print("bridge_frames: the key opened the inn card: %s" % str(used))
	await _save("%s_start_%s_2_inn_card" % [tag, _start])
	var sv := SettlementServices.of(lv)
	sv.call("_on_choice", "sleep")
	await _seconds(3.0)
	print("bridge_frames: took the bed (the morning frame shows the clock)")
	await _save("%s_start_%s_3_morning" % [tag, _start])
