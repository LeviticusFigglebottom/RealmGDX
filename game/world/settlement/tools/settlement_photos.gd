extends "res://tools/visual_audit/route_perf.gd"
## Photographs of every outlying settlement in the real game (launcher, New Journey, High, 1920x1080), for the PC lead
## (docs/slice/b1/SETTLEMENTS.md section 17):
##   REALM_REGION=1 godot --path game --script res://world/settlement/tools/settlement_photos.gd -- out=<dir> \
##       --saves-root=<dir> --prefs-dir=<dir> [hours=12,21] [only=hamlet_1]
## folk=fjordfolk,wellfolk: hamlet_1, hamlet_2 ... are of these peoples. ranks=1: on every square stand, 10 m from the eye, a
## ruler, a priest, a soldier, a merchant and a beggar of the place's people, among whoever is there (people lane).
## Per settlement and hour, three pictures from an eye 1.7 m up (a free camera; the player stands 3 m behind it, so the
## pager, the people and the animals wake as for a visitor):
##   <hamlet>_<hh>_a_entrance  from the arrival point on its road, looking at the centre;
##   <hamlet>_<hh>_b_square    from the centre's near edge, looking at the landmark (the thing worth the ride);
##   <hamlet>_<hh>_c_inn       9 m out from the inn's door, looking at it.
## The Road In's start choice is answered (skip) and its card stepped aside before the first picture, as region_ride.gd
## does; each picture waits until the ground under the eye is live and the arrival hold is over. Prints one line per
## picture with its place, the blocks live and the draw calls of that frame, and writes photos.json.

const EYE_M := 1.7

var _hours: Array[int] = [12, 21]
var _only := ""
## extra=1: three more views a settlement (d_approach 55 m out on the arrival line, e_middle at the centre looking
## across it, f_above from 55 m up). belorgard=1: the hub's own three views instead (works with the region off).
var _extra := false
var _belorgard := false
## doors=1: one more view a building, 10 m out from its plan door, looking at it (does the path reach the door?).
var _doors := false
## spot=x,z: instead, the extra views round that point of the world (a fault to look at), from 35 m east of it.
var _spot := Vector2.INF
## views=b_square,c_inn: only those views. breakdown=1: after each picture, its draw calls by layer (draw_breakdown.gd).
var _views: Array[String] = []
var _breakdown := false
var _ranks := false
const RANKS: Array = [[&"beggar", &"poor"], [&"soldier", &"common"], [&"ruler", &"noble"], [&"priest", &"common"], [&"merchant", &"wealthy"]]


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("hours="):
			_hours.clear()
			for h: String in a.get_slice("=", 1).split(",", false):
				_hours.append(int(h))
		elif a.begins_with("only="):
			_only = a.get_slice("=", 1)
		elif a == "extra=1":
			_extra = true
		elif a == "belorgard=1":
			_belorgard = true
		elif a == "doors=1":
			_doors = true
		elif a.begins_with("views="):
			for vn: String in a.get_slice("=", 1).split(",", false):
				_views.append(vn)
		elif a.begins_with("tiers="):            # towns: hamlet_1, hamlet_2 ... raised to these tiers (SETTLEMENTS.md 20)
			SettlementPlanner.tool_tiers = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return x.to_int())
		elif a.begins_with("folk="):
			SettlementPlanner.tool_facts = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> Dictionary: return {"culture": x})
		elif a == "ranks=1":
			_ranks = true
		elif a == "breakdown=1":
			_breakdown = true
		elif a.begins_with("spot="):
			_spot = Vector2(float(a.get_slice("=", 1).get_slice(",", 0)), float(a.get_slice("=", 1).get_slice(",", 1)))
			_extra = true
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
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
		print("settlement_photos: no valley")
		quit(1)
		return
	var world: ValleyWorld = lv.get("world")
	var rg: RegionPager = world.region
	if not _belorgard and not _spot.is_finite() and (rg == null or rg.design == null or rg.design.settlement_recs.is_empty()):
		print("settlement_photos: no settlements (set REALM_REGION=1)")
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
	var cam := Camera3D.new()
	cam.far = 1200.0
	cam.fov = 62.0
	root.add_child(cam)
	var rows: Array = []
	var recs: Array = []
	if rg != null:
		print("settlement_photos: places of this session %s; plan settlements %s" % [str(world.hamlet_places.map(func(p: Dictionary) -> Array:
			return [p["idx"], p["settlement_id"], p["pos"], p["radius_m"]])), str(rg.design.settlement_recs.map(func(r: Dictionary) -> Array:
			return [r["hamlet_id"], r["name"], r["settlement_id"], r["pos"], r["radius"]]))])
	if _belorgard:
		recs.append({"hamlet_id": "belorgard", "pos": Vector2(-4.0, -8.0), "arrival": Vector2(-62.0, 2.0), "buildings": [],
			"trade": "hub", "centre": "market", "pattern": "cross"})
	elif _spot.is_finite():
		recs.append({"hamlet_id": "spot", "pos": _spot, "arrival": _spot + Vector2(35.0, 0.0), "buildings": [], "trade": "", "centre": "", "pattern": ""})
	else:
		recs = rg.design.settlement_recs
	for rec: Dictionary in recs:
		var hid := String(rec["hamlet_id"])
		if _only != "" and hid != _only:
			continue
		var c: Vector2 = rec["pos"]
		var arr: Vector2 = rec["arrival"]
		var inn := {}
		var mark := {}
		for b: Dictionary in rec["buildings"]:
			if String(b["role"]) == "inn" and inn.is_empty():
				inn = b
			elif String(b["role"]) == "landmark" and mark.is_empty():
				mark = b
		var to_c := (c - arr).normalized()
		var views: Array = [["a_entrance", arr, c]]
		var look_m: Vector2 = (mark["pos"] as Vector2) if not mark.is_empty() else c + to_c * 20.0
		var sq_from := c - (look_m - c).normalized() * 6.0
		views.append(["b_square", sq_from, look_m])
		if not inn.is_empty():
			var dv: Vector2 = inn["door"]
			var out_d := (dv - (inn["pos"] as Vector2)).normalized()
			views.append(["c_inn", dv + out_d * 9.0, dv])
		# A home's back yard (SettlementPlanner.plots_of): from 10 m to the side of it, looking into it.
		for pl: Dictionary in SettlementPlanner.plots_of(rec):
			if String(pl["role"]) != "home":
				continue
			var fr2: Vector2 = pl["front"]
			var hs: PackedVector2Array = pl["house"]
			var hc := (hs[0] + hs[2]) * 0.5
			var deep := absf((hs[2] - hs[0]).dot(fr2)) * 0.5
			var yc := hc - fr2 * (deep + 3.0)
			views.append(["y_yard", yc + Vector2(-fr2.y, fr2.x) * 10.0 + fr2 * 1.5, yc])
			break
		# The name board at the road (SettlementDress._entrance): from 4.5 m out along the way in, looking at it.
		var board: Vector2 = (rec.get("dress", {}) as Dictionary).get("entrance", Vector2.INF)
		if board.is_finite():
			views.append(["n_board", board - to_c * 4.5, board])
		# A wattle fence, if the place has one (yards or front fences): from 4 m off its middle, at eye height.
		var wat_cells := PackedVector2Array()
		for key: String in ["fronts", "yards"]:
			for yd: Dictionary in (rec.get("dress", {}) as Dictionary).get(key, []):
				if String(yd["kind"]) == "wattle" and wat_cells.is_empty():
					wat_cells = (yd["runs"] as Array)[0] if key == "fronts" else yd["cells"]
		if wat_cells.size() >= 3:
			var wm := wat_cells[wat_cells.size() / 2]
			var wd := (wat_cells[mini(wat_cells.size() / 2 + 1, wat_cells.size() - 1)] - wat_cells[wat_cells.size() / 2 - 1]).normalized()
			var wn := Vector2(-wd.y, wd.x)
			if (wm + wn * 4.0).distance_to(c) > (wm - wn * 4.0).distance_to(c):
				wn = -wn
			views.append(["w_wattle", wm + wn * 4.0 + wd * 1.5, wm])
		if _extra or _belorgard:
			var side := Vector2(-to_c.y, to_c.x)
			views.append(["d_approach", arr - to_c * 55.0, c])
			views.append(["e_middle", c, c + side * 20.0])
			views.append(["f_above", c - to_c * 60.0, c])
		if _doors:
			for b2: Dictionary in rec["buildings"]:
				var dv2: Vector2 = b2["door"]
				var out2 := (dv2 - (b2["pos"] as Vector2)).normalized()
				views.append(["g_%s_%s" % [String(b2["id"]).get_slice("_", 3), String(b2["type"])], dv2 + out2 * 10.0 + Vector2(-out2.y, out2.x) * 3.0, dv2])
		for hour: int in _hours:
			var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
			snap["hour"] = hour
			snap["minute"] = 0
			for v: Array in views:
				if not _views.is_empty() and not _views.has(String(v[0])):
					continue
				var at: Vector2 = v[1]
				var tgt: Vector2 = v[2]
				var d := (tgt - at).normalized()
				var stand := (at - d * 3.0) if String(v[0]) != "f_above" else tgt
				world.teleport_player(rider, Vector3(stand.x, world.ground_y_at(stand.x, stand.y) + 0.3, stand.y))
				rider.set("face_yaw", atan2(d.x, d.y))
				pc.set("cam_yaw", atan2(-d.x, -d.y))
				if rg != null:
					await _until(func() -> bool: return rg.collision_live(at.x, at.y) and rg.collision_live(tgt.x, tgt.y), 60.0)
					await _until(func() -> bool: return sites_live(rg, tgt, 160.0), 240.0)   # a town's houses grow on a worker first
				await _seconds(2.0)
				lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(at.x, world.ground_y_at(at.x, at.y), at.y),
					"volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
				var eye := Vector3(at.x, world.ground_y_at(at.x, at.y) + EYE_M, at.y)
				if String(v[0]) == "f_above":
					eye.y = world.ground_y_at(tgt.x, tgt.y) + 55.0
				cam.global_position = eye
				cam.look_at(Vector3(tgt.x, world.ground_y_at(tgt.x, tgt.y) + 2.0, tgt.y))
				cam.make_current()
				var five: Node3D = null
				if _ranks and String(v[0]) == "b_square":
					d = _clear_way(world, at, d)
					var eye_at := at + (tgt - at).normalized() * 10.0 - d * 10.0
					if eye_at.distance_to(at) > 0.5:             # a post or a well stands before them from there: from another side
						at = eye_at
						tgt = at + d * 20.0
						world.teleport_player(rider, Vector3(at.x - d.x * 3.0, world.ground_y_at(at.x - d.x * 3.0, at.y - d.y * 3.0) + 0.3, at.y - d.y * 3.0))
						cam.global_position = Vector3(at.x, world.ground_y_at(at.x, at.y) + EYE_M, at.y)
						cam.look_at(Vector3(tgt.x, world.ground_y_at(tgt.x, tgt.y) + 2.0, tgt.y))
					five = await _stand_ranks(world, String(rec.get("culture", "")), at, d)
				await _seconds(1.5)
				var name := "%s_%02d_%s" % [hid, hour, v[0]]
				var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				var vr := root.get_viewport_rid()
				var vi := func(pass_type: int, what: int) -> int: return RenderingServer.viewport_get_render_info(vr, pass_type, what)
				print("settlement_photos: %s at (%.1f, %.1f) looking at (%.1f, %.1f), live %d, calls %d (visible %d, shadow %d), triangles %.1f M (shadow %.1f M), video %d MB" % [name, at.x, at.y, tgt.x,
					tgt.y, int(rg.stats["blocks_live"]) if rg != null else 0, calls,
					vi.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
					vi.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
					vi.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1.0e6,
					vi.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1.0e6,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
				rows.append({"name": name, "at": [at.x, at.y], "look": [tgt.x, tgt.y], "hour": hour, "calls": calls,
					"trade": rec["trade"], "centre": rec["centre"], "pattern": rec["pattern"]})
				await _save(name)
				if five != null:
					five.queue_free()
				if _breakdown:
					var bd: Dictionary = await _BreakdownT.measure(self, lv, world, 3)
					print("settlement_photos: BREAKDOWN %s %s" % [name, bd["text"]])
	_write("photos.json", {"gpu": RenderingServer.get_video_adapter_name(), "rows": rows})
	quit()


## The way from which the five, standing round the point 10 m before `at`, are least hidden: `d`, or turned by so much.
func _clear_way(world: ValleyWorld, at: Vector2, d: Vector2) -> Vector2:
	var mid := at + d * 10.0
	var heart := at + d * 6.0                  # b_square looks from 6 m before the centre
	var space := root.get_world_3d().direct_space_state
	var best := d
	var most := -1
	for turn: float in [0.0, 20.0, -20.0, 40.0, -40.0, 65.0, -65.0, 90.0, -90.0, 120.0, -120.0, 150.0, 180.0]:
		var w := d.rotated(deg_to_rad(turn))
		var e := mid - w * 10.0
		var eye := Vector3(e.x, world.ground_y_at(e.x, e.y) + EYE_M, e.y)
		var clear := 0
		for i in RANKS.size():
			for up: float in [0.5, 1.0, 1.6]:
				var pt := mid + Vector2(-w.y, w.x) * (i - 2) * 1.5
				var ray := PhysicsRayQueryParameters3D.create(eye, Vector3(pt.x, world.ground_y_at(pt.x, pt.y) + up, pt.y))
				# what stands in the middle of the square (a well, a kettle on its tripod) hides somebody even where no body stops a ray
				clear += int(space.intersect_ray(ray).is_empty() and Geometry2D.get_closest_point_to_segment(heart, e, pt).distance_to(heart) > 1.0)
		if clear > most:
			most = clear
			best = w
	print("settlement_photos: the clearest side is %.0f degrees round, %d of %d lines free" % [rad_to_deg(d.angle_to(best)), most, RANKS.size() * 3])
	return best


## The five, in a loose line 10 m before the eye at `at`, turned half to it, posed as whoever stands about.
func _stand_ranks(world: ValleyWorld, culture: String, at: Vector2, d: Vector2) -> Node3D:
	var all := Node3D.new()
	root.add_child(all)
	var side := Vector2(-d.y, d.x)
	for i in RANKS.size():
		var p := {"person_seed": 911 + i * 29, "lineage_seed": 911 + i * 29, "culture": StringName(culture), "role": &"guard" if RANKS[i][0] == &"soldier" else RANKS[i][0],
			"wealth": RANKS[i][1], "sex": &"m" if i % 2 == 0 else &"f", "age_band": &"adult"}
		var look := NpcAssembler.look_for(p, {"culture": p["culture"], "wealth": p["wealth"], "variety": 1.0, "gore": "low"})
		var rd := NpcAssembler.build_rig_desc(look)
		rd["figure_model"] = FigureModel.make(rd, true)
		var rig := CrowdRig.from_desc(rd, null, null)
		all.add_child(rig)
		var pt := at + d * (10.0 + 0.5 * (i % 2)) + side * (i - 2) * 1.5
		rig.global_position = Vector3(pt.x, world.ground_y_at(pt.x, pt.y), pt.y)
		rig.rotation.y = atan2(-d.x, -d.y) + [0.5, -0.3, 0.1, 0.4, -0.5][i]
		var anim := RigAnimator.new(load("res://rig/styles/default.tres") as RigStyle)
		anim.on_floor = true
		var pose := {}
		for k in 30:
			pose = anim.evaluate(1.0 / 60.0)
		pose = NpcAssembler.apply_posture(pose, look, false, 7.0)
		if RANKS[i][0] == &"soldier":
			rig.hold(&"weapon_r", AiProps.make_prop(&"spear"))
			ResidentPoses.apply(pose, &"guard_talk", 0.0)
		else:
			var tt := 0.0                        # a moment at which this one is in one of the calling's habits
			for k in 200:
				var p2 := IdleManners.apply(pose.duplicate(true), look, tt)
				if (p2.get(&"upper_arm_r", Vector3.ZERO) as Vector3).distance_to(pose.get(&"upper_arm_r", Vector3.ZERO)) > 0.3:
					pose = p2
					break
				tt += 0.5
		for k in 60:
			rig.set_pose(pose)
			await process_frame
	return all


## True when every site whose block is live within `m` metres of `at` stands.
static func sites_live(rg: RegionPager, at: Vector2, m: float) -> bool:
	for run in rg.site_runs:
		if (run.st["pos"] as Vector2).distance_to(at) <= m and run.state != RegionPager.LIVE:
			return false
	return true


func _until(done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await process_frame
