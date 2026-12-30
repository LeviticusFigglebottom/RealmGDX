extends SceneTree
## Props lane gates (docs/slice/props/README.md), on the real Living Valley scene, headless:
##   DATA    every grounded prop is in data/ai/voxel_props.json and merges into ONE mesh surface (one draw call)
##           whose lowest point is the prop's ground origin;
##   GROUND  every prop stands on the ground: its bottom within 0.1 m of the terrain under its origin and its use
##           point, and no terrain under its footprint lower than its bottom (nothing floats);
##   CLEAR   every footprint sample keeps its role's distance from the road's edge (road props stay on the verge),
##           clear of the site plan's buildings and vignettes, the residents' places and the water;
##   OPEN    standing beside each prop and pressing interact (action_context_interact) opens that mechanic;
##   CARAV   a plundered cart is left as a grounded wreck by the verge (the moving cart is parked, the card
##           opens at the wreck, the wreck is saved with the caravans); an escorted cart flies the pennant;
##   DRAW    built with visuals, each placed prop is one MeshInstance3D with one surface, casting no shadow (one
##           draw call each), and the raided cart one more;
##   KIOSK   no floating legacy kiosk is shown.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_grounded_props.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const PROPS := ["sparring_ring", "guild_strongbox", "war_council_table", "hunters_trailhead", "herbalist_glade",
	"hunters_blind", "road_patrol", "wandering_minstrel", "flagon_kitchen", "wise_bench",   # cloud W craft: + kitchen, bench
	"weavers_loom", "potters_yard"]   # W crafts two

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_grounded_props_" + tag)
	_rm(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _run() -> void:
	print("== Props: grounded props for the re-hosted mechanics ==")
	_gate_data()
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = _temp_dir("saves")
	sc.prefs_dir = _temp_dir("prefs")
	sc.enable_autosave = false
	root.add_child(sc)
	await _frames(3)
	var gp := ValleyGroundedProps.of(sc)
	_gate_ground(sc, gp)
	await _gate_open(sc, gp)
	await _gate_caravans(sc, gp)
	_gate_draw(sc)
	_ok("KIOSK", "no floating legacy kiosk props are shown", not sc.show_legacy_kiosk_props
		and not sc.activity_stations.visible and not sc.wilderness_sites.visible and not sc.road_encounters.visible)
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(4)
	AiVoxelModels.clear_cache()
	_ok("ORPHANS", "no orphan nodes after the valley is freed",
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	for d: String in _tmp:
		_rm(d)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


# ------------------------------------------------------------------ DATA

func _gate_data() -> void:
	var placed: Dictionary = AiVoxelModels.doc().get("placed", {})
	for id: String in PROPS + ["cart_raided"]:
		var parts := ValleyGroundedProps.parts_of(id)
		var me := AiVoxelModels.merged(parts)
		var ok := placed.has(id) and me != null and me.get_surface_count() == 1
		var low := INF
		if me != null:
			low = me.get_aabb().position.y
		_ok("DATA", "%s: %d model(s) merged into one surface, lowest point on its ground" % [id, parts.size()],
			ok and absf(low) <= 0.01, "surfaces=%d low=%.3f" % [me.get_surface_count() if me != null else 0, low])
	var pen := AiVoxelModels.mesh("cart_pennant")
	_ok("DATA", "the escort pennant is one surface", pen != null and pen.get_surface_count() == 1)


# ------------------------------------------------------------------ GROUND / CLEAR

func _gate_ground(sc: LivingValley, gp: ValleyGroundedProps) -> void:
	var f := sc.world.landscape.voxel_field
	_ok("GROUND", "all %d props are placed" % PROPS.size(), gp.placed.size() == PROPS.size(), "placed=%s" % str(gp.placed.keys()))
	for id: String in PROPS:
		var rec: Dictionary = gp.placed.get(id, {})
		if rec.is_empty():
			_ok("GROUND", "%s placed" % id, false)
			continue
		var pos: Vector3 = rec["pos"]
		var use: Vector3 = rec["use"]
		var under := sc.world.ground_y_at(pos.x, pos.z)
		var under_use := sc.world.ground_y_at(use.x, use.z)
		var floats := 0
		var worst := 0.0
		for s: Vector3 in (rec["samples"] as Array):
			var gap := pos.y - sc.world.ground_y_at(s.x, s.z)
			worst = maxf(worst, gap)
			if gap > 0.01:
				floats += 1
		_ok("GROUND", "%s at (%.2f, %.2f, %.2f) yaw %.0f deg: bottom on the terrain, nothing floats" % [id, pos.x, pos.y, pos.z, rad_to_deg(float(rec["yaw"]))],
			absf(pos.y - under) <= 0.1 and absf(pos.y - under_use) <= 0.1 and floats == 0,
			"origin gap %.3f, use gap %.3f, %d floating samples (worst %.3f), moved %.1f m, level %s" % [pos.y - under, pos.y - under_use, floats, worst, float(rec["moved_m"]), str(rec["flat"])])
		var spec: Dictionary = {}
		for sp: Dictionary in ValleyGroundedProps.SPECS:
			if String(sp["id"]) == id:
				spec = sp
		var blocked: Array[String] = []
		var road_min := INF
		for s2: Vector3 in (rec["samples"] as Array):
			road_min = minf(road_min, f.road_edge_at(s2.x, s2.z))
			var why := gp._blocked(Vector2(s2.x, s2.z), spec)
			if why != "" and why != "site":
				blocked.append(why)
		var use_edge := f.road_edge_at(use.x, use.z)
		var verge_ok := not spec.has("road_max") or use_edge <= float(spec["road_max"])
		_ok("CLEAR", "%s keeps its distance from the road (%.1f m from the edge, wanted >= %.1f%s) and its ground is clear" % [id, road_min, float(spec.get("road_min", 2.0)),
			(", use point %.1f m <= %.1f" % [use_edge, float(spec["road_max"])]) if spec.has("road_max") else ""],
			road_min >= float(spec.get("road_min", 2.0)) and verge_ok and blocked.is_empty(), "blocked=%s" % str(blocked))
	# Props keep apart from each other.
	var near := ""
	for a: String in gp.placed:
		for b: String in gp.placed:
			if a < b and ((gp.placed[a] as Dictionary)["use"] as Vector3).distance_to((gp.placed[b] as Dictionary)["use"] as Vector3) < 6.0:
				near += "%s~%s " % [a, b]
	_ok("CLEAR", "no two props' use points within 6 m", near == "", near)


# ------------------------------------------------------------------ OPEN

func _close_all(sc: LivingValley) -> void:
	sc.action_close_activity_station(false)
	sc.action_close_wilderness_site(false)
	sc.action_close_road_encounter(false)
	ValleyCraftStations.of(sc).close()   # cloud W craft
	await _frames(1)


func _gate_open(sc: LivingValley, gp: ValleyGroundedProps) -> void:
	var opened := 0
	for id: String in PROPS:
		var rec: Dictionary = gp.placed.get(id, {})
		if rec.is_empty():
			continue
		await _close_all(sc)
		var use: Vector3 = rec["use"]
		# Stand 1.5 m out from the use point, on the side away from the prop's middle, on the ground there.
		var fp: Rect2 = rec["footprint"]
		var mid := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
		var out := Vector3(use.x - mid.x, 0.0, use.z - mid.z)
		out = out.normalized() if out.length() > 0.05 else Vector3(sin(float(rec["yaw"])), 0.0, cos(float(rec["yaw"])))
		var stand := use + out * 1.5
		stand.y = sc.world.ground_y_at(stand.x, stand.z)
		sc.world.teleport_player(sc.player_actor, stand)
		sc.player_actor.global_position = stand
		sc.player_actor.face_yaw = atan2(-out.x, -out.z)   # looking at it: the interact key uses what the player looks at (InteractPick)
		sc.player_ctrl.cam_yaw = sc.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await _frames(1)
		var reach := Vector2(stand.x - use.x, stand.z - use.z).length()
		var hunt := WildHunt.of(sc)
		hunt.last_line = ""
		sc.action_context_interact()
		await _frames(1)
		var mech := String(rec["mech"])
		var is_open := false
		var what := ""
		match String(rec["kind"]):
			"station":
				is_open = sc.activity_stations.is_modal_open()
				what = String(sc.last_station_receipt.get("station_id", "")) if sc.last_station_receipt is Dictionary else ""
			"site":
				is_open = sc.is_wilderness_site_open()
			"encounter":
				is_open = sc.is_road_encounter_open()
			"craft":   # cloud W craft: the crafting card
				is_open = ValleyCraftStations.of(sc).is_open() and ValleyCraftStations.of(sc).open_station == mech
		if WildHunt.LED.has(mech):        # cloud Y, the hunt: these two say where the game stands, and open no card
			is_open = not is_open and hunt.last_line != ""
			what = hunt.last_line
		var rh := ValleyEconomyBinding.of(sc).nearest_rehost(stand)
		var right := String(rh.get("id", "")) == mech
		if is_open and right:
			opened += 1
		_ok("OPEN", "%s opens from %s (stood %.1f m from it, pressed interact)" % [mech, String(rec["prop"]), reach], is_open and right,
			"open=%s nearest=%s %s" % [str(is_open), String(rh.get("id", "")), what])
	await _close_all(sc)
	_ok("OPEN", "every mechanic opens from its own prop", opened == PROPS.size(), "%d/%d" % [opened, PROPS.size()])


# ------------------------------------------------------------------ DRAW

func _gate_draw(sc: LivingValley) -> void:
	# The same placement, built with visuals as the windowed game does (a second node, freed after).
	var gp2 := ValleyGroundedProps.new()
	gp2.host = sc
	sc.add_child(gp2)
	gp2.build(sc.world, true)
	var meshes := 0
	var surfaces := 0
	var shadows := 0
	for c in gp2.get_children():
		if c is MeshInstance3D:
			meshes += 1
			surfaces += (c as MeshInstance3D).mesh.get_surface_count()
			if (c as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadows += 1
	var n := PROPS.size()
	_ok("DRAW", "%d props = as many meshes and surfaces, no shadow casters (one draw call each)" % n, meshes == n and surfaces == n and shadows == 0,
		"meshes=%d surfaces=%d shadows=%d" % [meshes, surfaces, shadows])
	gp2._add_wreck(999, {"x_mm": 0, "y_mm": 0, "z_mm": 0, "yaw_mrad": 0})
	var wn: Variant = (gp2.wrecks[999] as Dictionary)["node"]
	_ok("DRAW", "a raided cart is one more mesh of one surface", wn is MeshInstance3D and (wn as MeshInstance3D).mesh.get_surface_count() == 1)
	sc.remove_child(gp2)
	gp2.free()


# ------------------------------------------------------------------ CARAV

func _gate_caravans(sc: LivingValley, gp: ValleyGroundedProps) -> void:
	var econ := ValleyEconomyBinding.of(sc)
	var slot := sc.local_slot
	var live := econ.caravans.parties()
	_ok("CARAV", "live carts are bound as caravan Parties", live.size() >= 2, "parties=%d" % live.size())
	if live.size() < 2:
		return
	var tid := int(live[0]["traffic_id"])
	var out := econ.caravans.raid(slot, tid, {"power": 1.0e6})
	_ok("CARAV", "a raid with overwhelming strength plunders the cart", String(out.get("outcome", "")) == "raid_plundered", str(out.get("outcome", "")))
	gp.sync_caravans()
	var w: Dictionary = gp.wrecks.get(tid, {})
	_ok("CARAV", "the plundered cart is left as a wreck", not w.is_empty())
	if not w.is_empty():
		var pos: Vector3 = w["pos"]
		var f := sc.world.landscape.voxel_field
		var lo := INF
		var fp := ValleyGroundedProps.footprint_of("cart_raided")
		for s: Vector2 in ValleyGroundedProps._samples(fp, Vector2(pos.x, pos.z), float(w["yaw"])):
			lo = minf(lo, f.height_at(s.x, s.y))
		_ok("CARAV", "the wreck rests on the ground (lowest terrain under it, within 0.1 m under its axle)",
			absf(pos.y - lo) <= 0.001 and absf(pos.y - sc.world.ground_y_at(pos.x, pos.z)) <= 0.1,
			"y=%.3f low=%.3f under=%.3f" % [pos.y, lo, sc.world.ground_y_at(pos.x, pos.z)])
		var edge := f.road_edge_at(pos.x, pos.z)
		_ok("CARAV", "the wreck stands by the verge, off the carriageway", edge >= 0.5, "edge=%.2f m" % edge)
		var traffic := gp._traffic()
		_ok("CARAV", "the moving cart is parked (never drawn again)", traffic != null and traffic.parked.has(tid))
		var near := econ.caravans.nearest(pos + Vector3(1.0, 0.0, 1.0))
		_ok("CARAV", "the caravan card opens at the wreck, and knows it was raided",
			int(near.get("traffic_id", 0)) == tid and String(near.get("status", "")) == "raided", str(near.get("status", "")))
		var st := econ.caravans.export_state_dict()
		var cv2 := ValleyCaravanParties.new(sc.session, Callable(econ, &"_traffic_roster"))
		cv2.import_state_dict(JSON.parse_string(JSON.stringify(st)) as Dictionary)
		var n2: Dictionary = cv2.noted(tid).get("wreck", {})
		_ok("CARAV", "the wreck's place rides in the caravans' saved state", int(n2.get("x_mm", 0)) == roundi(pos.x * 1000.0) and int(n2.get("z_mm", 0)) == roundi(pos.z * 1000.0))
		# A load from before the raid: the wreck goes and the cart rolls again; loading the raid back restores it.
		var before := st.duplicate(true)
		(before["parties"] as Dictionary).erase(str(tid))
		econ.caravans.import_state_dict(before)
		gp.sync_caravans()
		_ok("CARAV", "loading a save from before the raid clears the wreck and unparks the cart",
			not gp.wrecks.has(tid) and traffic != null and not traffic.parked.has(tid))
		econ.caravans.import_state_dict(JSON.parse_string(JSON.stringify(st)) as Dictionary)   # as a save file has it
		gp.sync_caravans()
		var rec_w: Variant = gp.wrecks.get(tid, null)
		gp.sync_caravans()
		_ok("CARAV", "loading the raid back puts the wreck where it was, and it stays put",
			gp.wrecks.has(tid) and ((gp.wrecks[tid] as Dictionary)["pos"] as Vector3).is_equal_approx(pos) and is_same(rec_w, gp.wrecks[tid])
			and traffic.parked.has(tid))
	var tid2 := int(live[1]["traffic_id"])
	var esc := econ.caravans.begin_escort(slot, tid2)
	gp.sync_caravans()
	_ok("CARAV", "an escorted cart flies the carters' pennant", bool(esc.get("ok", false)) and gp.pennant_tid == tid2, "pennant_tid=%d" % gp.pennant_tid)
	for r: Dictionary in gp._traffic().roster():
		if int(r["id"]) == tid2:
			var xf := gp.pennant_xf(r)
			_ok("CARAV", "the pennant stands on the cart, above the ground", xf.origin.is_finite() and xf.origin.y > sc.world.ground_y_at(xf.origin.x, xf.origin.z) + 0.5,
				"y=%.2f" % xf.origin.y)
	econ.caravans.tick({slot: Vector3(9999, 0, 9999)})   # walk off: the escort is abandoned
	gp.sync_caravans()
	_ok("CARAV", "the pennant comes down when nobody walks with the cart", gp.pennant_tid == 0)
	await _frames(1)
