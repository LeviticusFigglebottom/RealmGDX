extends "res://tools/visual_audit/route_perf.gd"
## Lane creatures: the settlements' animals and the inn's pen kit in the real game (launcher, New Journey, High), and
## whether any wild animal stands in a settlement:
##   REALM_REGION=1 godot --path game --script res://tools/creatures/settlement_kit_photos.gd -- out=<dir> \
##       --saves-root=<dir> --prefs-dir=<dir> [hours=12] [only=hamlet_1,hamlet_2]
## Per settlement and hour, from an eye 1.7 m up (the player stands behind the lens, so the pager, the people and the
## animals wake as for a visitor):
##   <hamlet>_<hh>_kit3   3 m before the inn's hitching rail, looking at its trough, hay and mounting block;
##   <hamlet>_<hh>_kit10  10 m out, the rail with the inn behind it;
##   <hamlet>_<hh>_square from the centre's near edge, looking across it;
##   <hamlet>_<hh>_yard   a home's back yard from 10 m to its side (the pigs and hens).
## Prints per settlement and hour the wild animals within its ring and its edge (WildlifeHerds.towns), and per picture the
## wild animals in the lens's 40 m.

const EYE_M := 1.7

var _hours: Array[int] = [12]
var _only: Array[String] = []


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("hours="):
			_hours.clear()
			for h: String in a.get_slice("=", 1).split(",", false):
				_hours.append(int(h))
		elif a.begins_with("only="):
			for o: String in a.get_slice("=", 1).split(",", false):
				_only.append(o)
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1600, 900))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	var t0 := Time.get_ticks_msec()
	menu.call("launch_new_world")
	while _valley() == null and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	await _seconds(8.0)
	var lv := _valley()
	if lv == null:
		print("kit_photos: no valley")
		quit(1)
		return
	var world: ValleyWorld = lv.get("world")
	var rg: RegionPager = world.region
	if rg == null or rg.design == null or rg.design.settlement_recs.is_empty():
		print("kit_photos: no settlements (set REALM_REGION=1)")
		quit(1)
		return
	var rider := lv.get("player_actor") as RigActor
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
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var ai: AiDirector = lv.get("ai_director")
	var wild: WildlifeHerds = ai.wildlife if ai != null else null
	var cam := Camera3D.new()
	cam.far = 1200.0
	cam.fov = 60.0
	root.add_child(cam)
	for rec: Dictionary in rg.design.settlement_recs:
		var hid := String(rec["hamlet_id"])
		if not _only.is_empty() and not _only.has(hid):
			continue
		var c: Vector2 = rec["pos"]
		var arr: Vector2 = rec["arrival"]
		print("kit_photos: %s record: culture %s, wealth %s, biome %s, trade %s, inn %s, facts %s" % [hid, str(rec.get("culture", "")),
			str(rec.get("wealth", "")), str(rec.get("biome", "")), str(rec.get("trade", "")), str((rec.get("inn", {}) as Dictionary).get("id", "")) if rec.get("inn") is Dictionary else str(rec.get("inn", "")),
			str(rec.get("facts", {}))])
		var views: Array = []
		var rail := _prop_of(rg.design, rec, "hitching_rail")
		if not rail.is_empty():
			var rp: Vector2 = rail["pos"]
			var fwd := Vector2(0, 1).rotated(-float(int(rail["rot"])) * PI * 0.5)
			views.append(["kit3", rp + fwd * 3.0 + Vector2(-fwd.y, fwd.x) * 0.8, rp + fwd * 0.6])
			views.append(["kit10", rp + fwd * 10.0 + Vector2(-fwd.y, fwd.x) * 3.0, rp])
			print("kit_photos: %s rail at %s rot %d kit %s seed %s" % [hid, str(rp), int(rail["rot"]), str(rail.get("kit", "-")), str(rail["seed"])])
		var to_c := (c - arr).normalized()
		views.append(["square", c - to_c * 8.0, c + to_c * 14.0])
		for pl: Dictionary in SettlementPlanner.plots_of(rec):
			if String(pl["role"]) != "home":
				continue
			var fr2: Vector2 = pl["front"]
			var hs: PackedVector2Array = pl["house"]
			var hc := (hs[0] + hs[2]) * 0.5
			var deep := absf((hs[2] - hs[0]).dot(fr2)) * 0.5
			var yc := hc - fr2 * (deep + 3.0)
			views.append(["yard", yc + Vector2(-fr2.y, fr2.x) * 10.0 + fr2 * 1.5, yc])
			break
		for hour: int in _hours:
			var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
			snap["hour"] = hour
			snap["minute"] = 0
			if ai != null:
				ai.set_hour(float(hour))
			for v: Array in views:
				var at: Vector2 = v[1]
				var tgt: Vector2 = v[2]
				var d := (tgt - at).normalized()
				var stand := at - d * 3.0
				world.teleport_player(rider, Vector3(stand.x, world.ground_y_at(stand.x, stand.y) + 0.3, stand.y))
				rider.set("face_yaw", atan2(d.x, d.y))
				pc.set("cam_yaw", atan2(-d.x, -d.y))
				await _until(func() -> bool: return rg.collision_live(at.x, at.y) and rg.collision_live(tgt.x, tgt.y), 60.0)
				await _seconds(3.0 if String(v[0]) != "square" else 6.0)
				lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(at.x, world.ground_y_at(at.x, at.y), at.y),
					"volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
				var eye := Vector3(at.x, world.ground_y_at(at.x, at.y) + EYE_M, at.y)
				cam.global_position = eye
				var look_y := 0.5 if String(v[0]) == "kit3" else 1.2
				cam.look_at(Vector3(tgt.x, world.ground_y_at(tgt.x, tgt.y) + look_y, tgt.y))
				cam.make_current()
				await _seconds(1.5)
				var name := "%s_%02d_%s" % [hid, hour, v[0]]
				print("kit_photos: %s at (%.1f, %.1f) looking at (%.1f, %.1f), wild within 40 m: %s" % [name, at.x, at.y, tgt.x, tgt.y, _wild_near(wild, at, 40.0)])
				await _save(name)
			if wild != null:
				print("kit_photos: %s hour %d %s" % [hid, hour, _town_count(wild, c)])
	quit()


## The first dress prop of `type` in the settlement's sites ({} when it has none): only the inn has a hitching rail.
func _prop_of(design: RegionDesign, rec: Dictionary, type: String) -> Dictionary:
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) != String(rec["id"]) or not st.has("dress"):
			continue
		for p: Dictionary in (st["dress"] as Dictionary).get("props", []):
			if String(p["type"]) == type:
				return p
	return {}


func _wild_near(w: WildlifeHerds, at: Vector2, r: float) -> String:
	if w == null:
		return "-"
	var by := {}
	for a: WildlifeHerds.Animal in w.animals:
		if a.pos.distance_to(at) < r:
			by[a.species] = int(by.get(a.species, 0)) + 1
	return str(by)


func _town_count(w: WildlifeHerds, c: Vector2) -> String:
	for t: Dictionary in w.towns:
		if (t["c"] as Vector2).distance_to(c) > 1.0:
			continue
		var inner := {}
		var edge := {}
		for a: WildlifeHerds.Animal in w.animals:
			var d := a.pos.distance_to(c)
			if d < float(t["r"]):
				inner[a.species] = int(inner.get(a.species, 0)) + 1
			elif d < float(t["e"]):
				edge[a.species] = int(edge.get(a.species, 0)) + 1
		return "ring r %.0f m: %s; edge to %.0f m: %s; leavers so far %d" % [float(t["r"]), str(inner), float(t["e"]), str(edge), w.town_leavers]
	return "no ring here (towns %d)" % w.towns.size()


func _until(done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await process_frame
