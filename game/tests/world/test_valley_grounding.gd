extends SceneTree
## Regression: the valley's legacy placement code grounds on ValleyWorld.ground_y_at everywhere, not on the
## 768 x 768 ground table that covers only [-24 m, +24 m] (docs/cloud/triage/GROUNDING.md).
##   godot --headless --path game --script res://tests/world/test_valley_grounding.gd

const LauncherScript := preload("res://scenes/launcher.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The pre-fix answer: the legacy table, clamped to its edge column and floored at GROUND_Y.
static func _legacy_y(world: ValleyWorld, x: float, z: float) -> float:
	var vp := world.vox(Vector3(x, 0.0, z))
	var gx := clampi(floori(vp.x), 0, ValleyWorld.NX - 1)
	var gz := clampi(floori(vp.z), 0, ValleyWorld.NZ - 1)
	var gy: int = ValleyWorld.GROUND_Y
	if not world.ground.is_empty():
		var sy := int(world.ground[gz * ValleyWorld.NX + gx])
		if sy > 0 and sy < ValleyWorld.NY - 4:
			gy = sy
	return float(gy + 1) * ValleyWorld.S


func _run() -> void:
	print("=== VALLEY GROUNDING (legacy placement on ground_y_at) ===")
	AudioServer.set_bus_mute(0, true)
	var tmp := OS.get_user_data_dir().path_join("valley_grounding_test_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves"))
	var launcher: RealmLauncher = LauncherScript.new()
	launcher.prefs_dir = tmp.path_join("prefs")
	launcher.saves_root = tmp.path_join("saves")
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	root.add_child(launcher)
	await _frames(4)
	launcher.start_world_from_config({"scene": RealmLauncher.SCENE_VALLEY, "seed": 4242, "jump_in_year": 50,
		"enable_autosave": false, "show_legacy_kiosk_props": true, "slot": 0})
	await _frames(6)
	var valley: LivingValley = launcher.active_world as LivingValley
	var w: ValleyWorld = valley.world if valley != null else null
	_ok(w != null and w.landscape != null, "GR-01 valley boots with its landscape")
	if w == null or w.landscape == null:
		_finish()
		return

	# 2. Every legacy record stands on ground_y_at, and none moved from where the table put it.
	var groups := {
		"waystone": valley.pillar_hub.list_waystones(),
		"station": valley.activity_stations.list_stations(),
		"encounter": valley.road_encounters.list_encounters(),
		"site": valley.wilderness_sites.list_sites(),
	}
	var n := 0
	var worst := 0.0
	var moved: Array[String] = []
	for g: String in groups:
		for r: Dictionary in groups[g]:
			n += 1
			var p: Vector3 = r.get("kiosk_pos", r["world_pos"]) as Vector3
			worst = maxf(worst, absf(p.y - w.ground_y_at(p.x, p.z)))
			var before := _legacy_y(w, p.x, p.z)
			if absf(before - p.y) > 0.01:      # a centimetre: the ground's own grain moved the quarry's by 2 mm (25 December 2026); the old table is metres off (GR-06)
				moved.append("%s %s %.3f->%.3f" % [g, String(r["id"]), before, p.y])
			if not bool(r.get("grounded", false)):
				moved.append("%s %s not grounded" % [g, String(r["id"])])
	_ok(n == 18 and worst <= 0.001, "GR-02 all 18 waystones, stations, encounters and sites stand on ground_y_at", "n=%d worst=%.4f m" % [n, worst])
	_ok(moved.is_empty(), "GR-03 no shipped record moved (all inside the table, on the flat green)", str(moved))

	# 3. The road patrol over its whole cycle, guards included.
	var enc := valley.road_encounters
	enc.auto_tick_enabled = false
	var pw := 0.0
	for ms in range(0, 60000, 1500):
		enc.set_patrol_elapsed_ms(ms)
		var pp: Vector3 = enc.list_encounters()[1]["world_pos"] if String(enc.list_encounters()[1]["id"]) == "road_patrol" else Vector3.ZERO
		for e: Dictionary in enc.list_encounters():
			if String(e["id"]) == "road_patrol":
				pp = e["world_pos"]
		pw = maxf(pw, absf(pp.y - w.ground_y_at(pp.x, pp.z)))
	_ok(pw <= 0.001, "GR-04 the road patrol stays on ground_y_at over its cycle", "worst=%.4f m" % pw)

	# 4. sample_terrain_y is right everywhere in the valley, far outside the old table too.
	var probes: Array[Vector2] = []
	var x := -240.0
	while x <= 240.0:
		var z := -240.0
		while z <= 240.0:
			probes.append(Vector2(x, z))
			z += 16.0
		x += 16.0
	var lm := w.get_landmarks()
	for k: String in ["sunken_barrow", "watchtower_crag", "old_quarry", "standing_stones", "stone_bridge", "waterfall_cascade", "farmland_barn"]:
		if lm.has(k):
			var lp: Vector3 = lm[k]
			probes.append(Vector2(lp.x, lp.z))
	var err_road := 0.0
	var err_wild := 0.0
	var old_worst := 0.0
	for q: Vector2 in probes:
		var t := w.ground_y_at(q.x, q.y)
		err_road = maxf(err_road, absf(ValleyRoadEncounters.sample_terrain_y(w, q.x, q.y) - t))
		err_wild = maxf(err_wild, absf(ValleyWildernessSites.sample_terrain_y(w, q.x, q.y) - t))
		old_worst = maxf(old_worst, absf(_legacy_y(w, q.x, q.y) - t))
	_ok(err_road <= 0.0001 and err_wild <= 0.0001, "GR-05 sample_terrain_y equals ground_y_at at %d points to +-240 m and the landmarks" % probes.size(),
		"road=%.5f wild=%.5f (the old table was off by up to %.2f m here)" % [err_road, err_wild, old_worst])
	_ok(old_worst > 5.0, "GR-06 the probe set does reach where the old table was wrong", "old worst %.2f m" % old_worst)

	# 5. Grounding a voxel outside the table (the barrow and the quarry).
	var gv_worst := 0.0
	var gv_vox_ok := true
	for k: String in ["sunken_barrow", "old_quarry", "watchtower_crag"]:
		if not lm.has(k):
			continue
		var lp2: Vector3 = lm[k]
		var vp := w.vox(lp2)
		var vox := Vector3i(floori(vp.x), 0, floori(vp.z))
		var g := ValleyGround.grounded_voxel(w, vox)
		var wp: Vector3 = g["world_pos"]
		gv_worst = maxf(gv_worst, absf(wp.y - w.ground_y_at(wp.x, wp.z)))
		var gvox: Vector3i = g["voxel"]
		if gvox.x != vox.x or gvox.z != vox.z or gvox.y != roundi(wp.y / ValleyWorld.S) or int(g["ground_y_vox"]) != gvox.y - 1:
			gv_vox_ok = false
	_ok(gv_worst <= 0.0001 and gv_vox_ok, "GR-07 grounded_voxel far outside the table: exact height, voxel y as before", "worst=%.5f" % gv_worst)
	_finish()


func _finish() -> void:
	print("\n=== VALLEY GROUNDING: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
