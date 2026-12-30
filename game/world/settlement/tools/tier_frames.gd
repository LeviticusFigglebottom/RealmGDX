extends "res://tools/visual_audit/route_perf.gd"
## Towns of any tier and culture in the real game: a New Journey whose region's hamlets are given the plans of real
## Chronicle places (site_plans.json) and the culture asked, as town_lab.gd does, then photographs. GPU:
##
##   REALM_REGION=1 godot --path game --script res://world/settlement/tools/tier_frames.gd -- out=<dir> --saves-root=<dir> \
##       --prefs-dir=<dir> places=town:hearthfolk,city:imperial,capital:fjordfolk [only=1,2] [hour=12,19] [eye=1.7] [shapes=green,quay] [views=road,gate,square,street,above]
##
## Views (tier_<n>_<culture>_<tier>_<view>.png): road 95 m out along the arrival road, gate before the first gate, square
## across the market, wayin a quarter from just outside its edge, across the same from its open side, enter where the road comes onto it, inn from the inn's door, street down a side street, quarter another, compound the castle or the close, wall along the outside, above from 75 m up,
## slope and slope2 the steepest great street up and down, mouth the nearest dungeon's mouth from its road.

const Lab := preload("res://world/settlement/tools/town_lab.gd")
const EYE_M := 1.7
const RIDER_M := 2.9             # from the saddle


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var hours: PackedStringArray = String(args.get("hour", "10")).split(",", false)      # hour=12,19: every view at noon and at dusk
	var only: PackedStringArray = String(args.get("only", "")).split(",", false)
	var vw: PackedStringArray = String(args.get("views", "road,ride1,ride2,ride3,ride4,ride5,gate,square,street,quarter,compound,wall,bridge,bank,slope,slope2,mouth,above")).split(",", false)
	var facts: Array = []
	var places: PackedStringArray = String(args.get("places", "town:hearthfolk,city:imperial,capital:fjordfolk")).split(",", false)
	for p: String in places:
		facts.append(Lab.facts_of(p))
	if args.has("tiers"):                      # tiers=0,1,2 [seed=1]: that journey's own places at these sizes, as square_plans.gd draws them
		facts = []
		places = String(args["tiers"]).split(",", false)
		SettlementPlanner.tool_tiers = Array(places).map(func(x: String) -> int: return x.to_int())
	Quarter.tool_on = args.has("quarters")     # quarters=1: laid as quarters, as square_plans.gd has them
	SettlementPlanner.tool_facts = facts
	SettlementPlanner.tool_shapes = Array(String(args.get("shapes", "")).split(",", false))      # shapes=green,quay: asked of hamlet_1, hamlet_2 ...
	preload("res://world/region/region_planner.gd").tool_villages = range(SettlementPlanner.tool_shapes.size())
	DirAccess.make_dir_recursive_absolute(_out)
	create_timer(float(args.get("quit_s", "420"))).timeout.connect(func() -> void:
		print("tier_frames: hard quit (watchdog)")
		OS.kill(OS.get_process_id()))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(2.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(0.5)
	if args.has("seed"):
		menu.call("set_world_seed", String(args["seed"]).to_int())
	var t0 := Time.get_ticks_msec()
	menu.call("launch_new_world")
	while _valley() == null and Time.get_ticks_msec() - t0 < 180000:
		await process_frame
	await _seconds(4.0)
	var lv := _valley()
	if lv == null:
		print("tier_frames: no valley")
		OS.kill(OS.get_process_id())
		return
	var world: ValleyWorld = lv.get("world")
	var rg: RegionPager = world.region
	print("tier_frames: loaded in %d ms, design seed %d" % [Time.get_ticks_msec() - t0, rg.design.seed_val])
	if args.has("dump"):
		# The game's own plan of these towns, for town_lab.gd warm=1 parts=<file>: its sites and biomes are not the lab's.
		var by := {}
		for st0: Dictionary in rg.design.sites:
			if String(st0.get("kind", "")) == "settlement":
				for p0: Dictionary in st0["parts"]:
					if String(p0["kind"]) == "structure":
						by[RegionSites.part_key(p0)] = p0
		var df := FileAccess.open(String(args["dump"]), FileAccess.WRITE)
		df.store_var(by.values())
		df.close()
		# and the plan as the game has it, for tools/worldgen/town_plan_draw.py
		var pj := FileAccess.open(String(args["dump"]) + ".json", FileAccess.WRITE)
		pj.store_string(JSON.stringify({"seed": rg.design.seed_val, "places": rg.design.settlement_recs.map(func(r0: Dictionary) -> Variant: return Lab._plain(r0)),
			"roads": (rg.design.plan["roads"] as Array).map(func(r1: Dictionary) -> Variant: return Lab._plain({"points": r1["points"], "half_width": r1["half_width"]}))}))
		pj.close()
		print("tier_frames: %d parts written" % by.size())
		OS.kill(OS.get_process_id())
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
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.far = 1600.0
	cam.fov = 62.0
	root.add_child(cam)
	var i := -1
	for rec: Dictionary in rg.design.settlement_recs:
		i += 1
		if i >= places.size() or (not only.is_empty() and not only.has(str(i))):
			continue
		var tag := "tier_%d_%s_%s" % [i, rec["culture"], String(rec.get("tier", "hamlet"))]
		if String(rec.get("shape", "")) != "":
			tag = "tier_%s_s%s_%d_%s" % [rec["shape"], args.get("seed", "0"), i, rec["culture"]]
		var ty := {}
		for b: Dictionary in rec["buildings"]:
			ty[String(b["type"])] = int(ty.get(String(b["type"]), 0)) + 1
		print("tier_frames: %s %d buildings %s misses %s" % [tag, (rec["buildings"] as Array).size(), str(ty), str(rec["misses"])])
		var c: Vector2 = rec["pos"]
		# stand in the middle until the town is whole
		world.teleport_player(rider, Vector3(c.x + 3.0, world.ground_y_at(c.x + 3.0, c.y) + 0.3, c.y))
		cam.global_position = Vector3(c.x, world.ground_y_at(c.x, c.y) + 30.0, c.y + 40.0)
		cam.make_current()
		var tw := Time.get_ticks_msec()
		var corners: Array = [c, c + Vector2(70, 0), c - Vector2(70, 0), c + Vector2(0, 70), c - Vector2(0, 70)]
		await _until(func() -> bool: return corners.all(func(q: Vector2) -> bool: return rg.collision_live(q.x, q.y)), 150.0)
		var sid := String(rec["id"])
		var say := func() -> void:
			var state := {}
			for run1: Object in rg.site_runs:
				state[int(run1.get("state"))] = int(state.get(int(run1.get("state")), 0)) + 1
			var per1: Dictionary = rg.stats.get("steps", {})
			var top1: Array = per1.keys()
			top1.sort_custom(func(x: String, y: String) -> bool: return int(per1[x][2]) > int(per1[y][2]))
			var jobs: Array = rg.stats.get("block_job_ms", [])
			print("tier_frames: at %d s: %d blocks live, block jobs %d (worst %d ms), sites by state %s, prefabs %d of %d, %d steps waiting, fps %d, %s" % [
				(Time.get_ticks_msec() - tw) / 1000, int(rg.stats["blocks_live"]), jobs.size(), int(jobs.max()) if not jobs.is_empty() else 0, str(state),
				rg.sites_kit.grow_ms.size(), (rg.get("_key_part") as Dictionary).size(), (rg.get("_misc_steps") as Array).size(), int(Engine.get_frames_per_second()),
				str(top1.slice(0, 5).map(func(x: String) -> String: return "%s %d x %.1f s" % [x, int(per1[x][0]), int(per1[x][2]) / 1000000.0]))])
		var ticker := Timer.new()
		ticker.wait_time = 15.0
		ticker.timeout.connect(say)
		root.add_child(ticker)
		ticker.start()
		await _until(func() -> bool: return rg.site_runs.all(func(run: Object) -> bool:
			var rs: Dictionary = run.get("st")
			return String(rs.get("settlement", "")) != sid or (rs["pos"] as Vector2).distance_to(c) > 130.0 or int(run.get("state")) == RegionPager.LIVE), float(args.get("wait_s", "240")))
		ticker.queue_free()
		await _seconds(3.0)
		print("tier_frames: %s stood up in %d ms, %d blocks live, video %d MB, %d draws" % [tag, Time.get_ticks_msec() - tw, int(rg.stats["blocks_live"]),
			int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
		# What the wait went on: the growths (cached ones read in milliseconds) and the pager's steps, dearest first.
		var grown := 0
		var grow_s := 0.0
		for gk: String in rg.sites_kit.grow_ms:
			grow_s += float(rg.sites_kit.grow_ms[gk]) / 1000.0
			grown += 1 if float(rg.sites_kit.grow_ms[gk]) > 1500.0 else 0
		var per: Dictionary = rg.stats.get("steps", {})
		var top: Array = per.keys()
		top.sort_custom(func(x: String, y: String) -> bool: return int(per[x][2]) > int(per[y][2]))
		print("tier_frames: %d prefabs, %d over 1.5 s, %.1f s in all; steps %s" % [rg.sites_kit.grow_ms.size(), grown, grow_s,
			str(top.slice(0, 9).map(func(x: String) -> String: return "%s %d x %.1f s" % [x, int(per[x][0]), int(per[x][2]) / 1000000.0]))])
		var crowd: Array = lv.find_children("*", "SettlementCrowd", true, false)
		var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
		snap["minute"] = 0
		var views := views_of(rg.design, rec)
		if vw.has("way"):                         # the nearest trodden way to a place of the wild (PlaceSigns), from its road
			var line := PackedVector2Array()
			for sg: PlaceSigns in root.find_children("*", "PlaceSigns", true, false):
				for id: String in sg.rows:
					var w: PackedVector2Array = sg.rows[id]["way"]
					if w.size() > 24 and (line.is_empty() or w[0].distance_to(c) < line[0].distance_to(c)):
						line = w
			if not line.is_empty():
				views.append(["way", line[0] - (line[8] - line[0]).normalized() * 3.0, line[20], 1.7, 0.2])
		print("tier_frames: %s has the views %s; its square %s" % [tag, str(views.map(func(v0: Array) -> String: return "%s %s to %s" % [v0[0], v0[1], v0[2]])), (rec.get("space", {}) as Dictionary).get("form", "of the old kind")])
		var jetty: Dictionary = (rec.get("space", {}) as Dictionary).get("jetty", {})
		if not jetty.is_empty():
			await _walk_jetty(world, rider, jetty)
		for v: Array in views:
			if not vw.has(String(v[0])):
				continue
			var at: Vector2 = v[1]
			var tgt: Vector2 = v[2]
			var up := float(v[3])
			if up < 5.0 and args.has("eye"):
				up = String(args["eye"]).to_float()
			var d := (tgt - at).normalized()
			var stand := at - d * 3.0 if up < 5.0 else c
			world.teleport_player(rider, Vector3(stand.x, world.ground_y_at(stand.x, stand.y) + 0.3, stand.y))
			rider.set("face_yaw", atan2(d.x, d.y))
			await _until(func() -> bool: return rg.collision_live(at.x, at.y) or up > 5.0, 60.0)
			await _seconds(2.0)
			for hr: String in hours:
				snap["hour"] = hr.to_int()
				lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(at.x, world.ground_y_at(at.x, at.y), at.y),
					"volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
				cam.global_position = Vector3(at.x, float(v[5]) if v.size() > 5 else world.ground_y_at(at.x, at.y) + up, at.y)
				cam.look_at(Vector3(tgt.x, world.ground_y_at(tgt.x, tgt.y) + float(v[4]), tgt.y))
				cam.make_current()
				rider.visible = up > 5.0
				await _seconds(3.0)                       # the crowd finds who is near
				if args.has("probe") and v[0] == String(args.get("probe_at", "across")):
					var pa := String(args["probe"]).split_floats(",")
					for q in range(0, pa.size() - 1, 2):
						_probe(Vector3(pa[q], world.ground_y_at(pa[q], pa[q + 1]), pa[q + 1]))
				if DisplayServer.get_name() == "headless":      # a trial of the way there: nothing is drawn
					print("tier_frames: would save %s_%s" % [tag, v[0]])
					continue
				var file := "%s_%s%s" % [tag, v[0], "" if hours.size() == 1 else "_h" + hr]
				for go in 6:
					await _until(func() -> bool: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) > 100, 20.0)
					await _save(file)
					if not _blank(root.get_texture().get_image()):
						break
					print("tier_frames: %s came out blank, once more" % file)
					await _seconds(4.0)
				if not crowd.is_empty():
					print("tier_frames: %d townsfolk drawn" % int(crowd[0].call("drawn_mesh_count")))
				print("tier_frames: %s_%s eye (%.1f, %.1f) fps %d draws %d" % [tag, v[0], at.x, at.y, int(Engine.get_frames_per_second()), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
	OS.kill(OS.get_process_id())


## One colour all over: nothing was drawn yet.
static func _blank(im: Image) -> bool:
	var first := im.get_pixel(0, 0)
	for i in range(1, 400):
		if im.get_pixel((i * 97) % im.get_width(), (i * 61) % im.get_height()) != first:
			return false
	return true


## What draws at a spot (probe=x,z,x,z..., in a window: headless a mesh has no extent): each triangle over it, near the ground, with its owner,
## its colour, its UV (the ground's material and kind) and what paints it.
func _probe(at: Vector3) -> void:
	var todo: Array[Node] = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children(true))
		var g := n as GeometryInstance3D
		if g == null or not g.is_visible_in_tree() or not (g.global_transform * g.get_aabb()).grow(0.3).has_point(at):
			continue
		if not g is MeshInstance3D:
			print("PROBE %s %s %s" % [at.snappedf(0.01), g.get_path(), g.global_transform * g.get_aabb()])
			continue
		var me := (g as MeshInstance3D).mesh
		var to := g.global_transform.affine_inverse() * at
		for sf in me.get_surface_count():
			var a := me.surface_get_arrays(sf)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
			for k in range(0, ix.size() - 2, 3):
				var v0 := vs[ix[k]]
				var v1 := vs[ix[k + 1]]
				var v2 := vs[ix[k + 2]]
				if absf(v0.y - to.y) < 0.6 and Geometry2D.point_is_inside_triangle(Vector2(to.x, to.z), Vector2(v0.x, v0.z), Vector2(v1.x, v1.z), Vector2(v2.x, v2.z)):
					var m := g.material_override if g.material_override != null else (g as MeshInstance3D).get_active_material(sf)
					print("PROBE %s %s y %.2f colour %s uv %s normal %s by %s" % [at.snappedf(0.01), g.get_path(), v0.y, a[Mesh.ARRAY_COLOR][ix[k]] if a[Mesh.ARRAY_COLOR] != null else "-",
						a[Mesh.ARRAY_TEX_UV][ix[k]] if a[Mesh.ARRAY_TEX_UV] != null else "-", (v1 - v0).cross(v2 - v0).normalized().snappedf(0.01), (m as ShaderMaterial).shader.resource_path if m is ShaderMaterial else str(m)])


## A body of his size walks from the yard to the jetty's head by its own feet: does it get there, and does it stand on the boards?
func _walk_jetty(world: ValleyWorld, rider: RigActor, jt: Dictionary) -> void:
	var d: Vector2 = jt["dir"]
	var from := (jt["pos"] as Vector2) - d * (float(jt["half_len"]) + 3.0)
	var head := (jt["pos"] as Vector2) + d * (float(jt["half_len"]) - 0.5)
	world.teleport_player(rider, Vector3(from.x, world.ground_y_at(from.x, from.y) + 0.3, from.y))
	await _until(func() -> bool: return world.region.collision_live(from.x, from.y) and world.region.collision_live(head.x, head.y), 60.0)
	await _seconds(1.0)
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	b.add_child(cs)
	b.floor_snap_length = 0.35
	world.add_child(b)
	b.global_position = Vector3(from.x, world.ground_y_at(from.x, from.y) + 0.4, from.y)
	var low := 99.0
	for k in 60 * 8:
		var to := head - Vector2(b.global_position.x, b.global_position.z)
		if to.length() < 0.25:
			break
		var go := to.normalized() * 2.0
		b.velocity = Vector3(go.x, b.velocity.y - 9.8 / 60.0, go.y)
		b.move_and_slide()
		if to.length() < float(jt["half_len"]):
			low = minf(low, b.global_position.y - float(jt["deck_y"]))
		await physics_frame
	var left := head.distance_to(Vector2(b.global_position.x, b.global_position.z))
	print("tier_frames: JETTY %s: he comes within %.2f m of its head and stands %.2f m over the boards (lowest %.2f), %.2f m over the water" % [
		"walked" if left < 0.6 and absf(low) < 0.25 else "NOT WALKED", left, b.global_position.y - float(jt["deck_y"]), low, b.global_position.y - float(jt["water_y"])])
	b.queue_free()


## [name, eye, target, eye height, target height, the eye's own level where it is not over ground] of a settlement's views.
static func views_of(design: RegionDesign, rec: Dictionary) -> Array:
	var c: Vector2 = rec["pos"]
	var arms := SettlementPlanner.road_arms(design, {"id": rec["hamlet_id"], "node": rec["hamlet_id"]})
	var far := 0.0
	for b: Dictionary in rec["buildings"]:
		far = maxf(far, (b["pos"] as Vector2).distance_to(c))
	var out: Array = []
	var gate := {}
	for w: Dictionary in rec.get("walls", []):
		if bool(w["gate"]) and String(w["side"]) == "gate" and (gate.is_empty() or (w["pos"] as Vector2).distance_to(rec["arrival"]) < (gate["pos"] as Vector2).distance_to(rec["arrival"])):
			gate = w
	if not arms.is_empty():
		var pts: PackedVector2Array = arms[0]["points"]
		for arm: Dictionary in arms:               # the longest: the one a traveller comes by
			if SettlementPlanner.poly_len(arm["points"]) > SettlementPlanner.poly_len(pts) + 60.0:
				pts = arm["points"]
		var L := minf(SettlementPlanner.poly_len(pts), far + 75.0)
		out.append(["road", SettlementPlanner.poly_at(pts, L)[0], c, RIDER_M, 5.0])
		# The ride in: from the saddle, along the road, through the gate and up the street to the square.
		var gk := far
		if not (rec.get("walls", []) as Array).is_empty():
			for wq: Dictionary in rec["walls"]:
				if bool(wq["gate"]) and String(wq["side"]) == "gate" and SettlementPlanner.poly_dist(wq["pos"], pts) < 2.0:
					gk = (preload("res://world/settlement/settlement_city.gd") as GDScript).get("Build").call("_along", pts, wq["pos"])
		for q0: Array in [["ride1", gk + 45.0], ["ride2", gk + 20.0], ["ride3", gk + 3.0], ["ride4", gk * 0.6], ["ride5", gk * 0.3]]:
			var k0 := maxf(float(q0[1]), 6.0)
			out.append([q0[0], SettlementPlanner.poly_at(pts, k0)[0], SettlementPlanner.poly_at(pts, maxf(k0 - 25.0, 0.0))[0], RIDER_M, 3.0])
		if gate.is_empty():
			out.append(["gate", SettlementPlanner.poly_at(pts, minf(far + 8.0, L))[0], c, EYE_M, 3.0])
	if not gate.is_empty():
		var gd: Vector2 = gate["dir"]
		out.append(["gate", (gate["pos"] as Vector2) + gd * 17.0 + Vector2(-gd.y, gd.x) * 3.0, gate["pos"], EYE_M, 3.5])
		var tw := Vector2(-gd.y, gd.x)
		out.append(["wall", (gate["pos"] as Vector2) + gd * 16.0 + tw * 34.0, (gate["pos"] as Vector2) - tw * 6.0, EYE_M, 3.0])
	var sq: Rect2 = rec.get("square", Rect2(c - Vector2(10, 10), Vector2(20, 20)))
	var stand := sq.position + Vector2(1.0, 1.0)       # its corner, drawn in to where one can stand: on the common ground, not in a house
	var ground: PackedVector2Array = (rec.get("space", {}) as Dictionary).get("poly", PackedVector2Array())
	for i in 40:
		var inside := ground.size() < 3 or Geometry2D.is_point_in_polygon(stand, ground)
		if inside and not (rec["buildings"] as Array).any(func(b: Dictionary) -> bool: return stand.distance_to(b["pos"]) < SettlementPlanner.own_half(b).length() + 1.0):
			break
		stand = stand.move_toward(sq.get_center(), 0.5)
	out.append(["square", stand, sq.get_center() + sq.size * 0.12, EYE_M, 2.4])
	var spc: PackedVector2Array = (rec.get("space", {}) as Dictionary).get("poly", PackedVector2Array())
	if not arms.is_empty() and spc.size() > 2:
		var way: PackedVector2Array = arms[0]["points"]
		var ke := minf(SettlementPlanner.poly_len(way), 80.0)
		while ke > 0.0 and not Geometry2D.is_point_in_polygon(SettlementPlanner.poly_at(way, ke)[0], spc):
			ke -= 0.5
		var mid := Vector2.ZERO
		for q3: Vector2 in spc:
			mid += q3 / float(spc.size())
		out.append(["enter", SettlementPlanner.poly_at(way, ke + 2.0)[0], mid, EYE_M, 1.6])
		for ib: Dictionary in rec["buildings"]:
			if String(ib["role"]) == "inn":
				var od := ((ib["door"] as Vector2) - (ib["pos"] as Vector2)).normalized()
				out.append(["inn", (ib["door"] as Vector2) + od * 1.2, mid, EYE_M, 1.6])
				break
	for qr: Dictionary in rec.get("quarters", []):          # a quarter from outside its way in, and from the fields
		var ed: PackedVector2Array = qr["edge"]
		var in_at := SettlementCity.poly_mid(qr["poly"])
		if not arms.is_empty():
			var wy: PackedVector2Array = arms[0]["points"]
			var kw := minf(SettlementPlanner.poly_len(wy), 110.0)
			while kw > 0.0 and not Geometry2D.is_point_in_polygon(SettlementPlanner.poly_at(wy, kw)[0], ed):
				kw -= 0.5
			out.append(["wayin", SettlementPlanner.poly_at(wy, kw + 7.0)[0], in_at, EYE_M, 2.0])
		if (qr["open"] as Vector2) != Vector2.ZERO:
			var op: Vector2 = qr["open"]
			var from2 := in_at + op * 34.0
			if String(qr["lies"]) == "bank" or String(qr["lies"]) == "stream":      # along the bank, not out of the water
				var al := Vector2(-op.y, op.x)
				var far2 := 0.0
				for pq: Vector2 in qr["poly"]:
					far2 = maxf(far2, (pq - in_at).dot(al))
				from2 = in_at + al * (far2 + 9.0)
			var rim: Array = (rec["space"] as Dictionary).get("edge_at", [])
			if not rim.is_empty() and Geometry2D.get_closest_point_to_segment(rim[0], from2, in_at).distance_to(rim[0]) < 9.0:      # not from behind the fold
				var sd := Vector2(-op.y, op.x)
				from2 += sd * (16.0 if (from2 - (rim[0] as Vector2)).dot(sd) >= 0.0 else -16.0)
			out.append(["across", from2, in_at, EYE_M, 2.0])
		var ac: Array = (rec["space"] as Dictionary).get("acres", [])
		if not ac.is_empty():                             # from the road beyond them: the fields on one hand, the farm on the other
			var am := Vector2.ZERO
			for a1: Dictionary in ac:
				am += (a1["pos"] as Vector2) / float(ac.size())
			var best := Vector2.INF
			for st1: Dictionary in rec["streets"]:
				var sp1: PackedVector2Array = st1["points"]
				var k1 := 0.0
				while bool(st1["real"]) and k1 < SettlementPlanner.poly_len(sp1):
					var pr: Vector2 = SettlementPlanner.poly_at(sp1, k1)[0]
					k1 += 2.0
					if pr.distance_to(am) < 48.0 and (not best.is_finite() or pr.distance_to(in_at) > best.distance_to(in_at)):
						best = pr
			if best.is_finite():
				out.append(["fields", best, am.lerp(in_at, 0.55), EYE_M, 1.6])
		var jt: Dictionary = (rec["space"] as Dictionary).get("jetty", {})
		if not jt.is_empty():                             # as he sees it who comes over the water in a boat
			var jd: Vector2 = jt["dir"]
			out.append(["water", (jt["pos"] as Vector2) + jd * (float(jt["half_len"]) + 7.0) - Vector2(-jd.y, jd.x) * 4.0, jt["pos"], EYE_M, 1.6, float(jt["water_y"]) + 1.5])
		break
	# the side street with the most houses, and one in another district
	var count := {}
	for b2: Dictionary in rec["buildings"]:
		if String(b2["role"]) == "home":
			count[int(b2["street"])] = int(count.get(int(b2["street"]), 0)) + 1
	var ks: Array = count.keys()
	ks.sort_custom(func(x: int, y: int) -> bool: return count[x] > count[y] if count[x] != count[y] else x < y)
	var names := ["street", "quarter"]
	for q in mini(2, ks.size()):
		var st: Dictionary = rec["streets"][int(ks[q * mini(3, ks.size() - 1)])]
		var sp: PackedVector2Array = st["points"]
		var SL := SettlementPlanner.poly_len(sp)
		out.append([names[q], SettlementPlanner.poly_at(sp, SL * 0.12)[0], SettlementPlanner.poly_at(sp, minf(SL * 0.12 + 28.0, SL))[0], EYE_M, 2.2])
	for cp: Dictionary in rec.get("compounds", []):
		if String(cp["id"]) != "well_yard":
			var rc: Rect2 = cp["rect"]
			var f := (preload("res://world/grammar/valley_site_plan.gd") as GDScript).call("turn", int(cp["rot"]), Vector2(0, 1)) as Vector2
			var hd := absf(f.x) * rc.size.x * 0.5 + absf(f.y) * rc.size.y * 0.5
			out.append(["compound", rc.get_center() + f * (hd + 9.0) + Vector2(-f.y, f.x) * 4.0, rc.get_center(), EYE_M + 0.6, 4.0])
			break
	# the nearest bridge, from the road onto it and from the bank beside it
	var bb: Dictionary = {}
	for bg: Dictionary in design.bridges:
		if (bg["pos"] as Vector2).distance_to(c) < 260.0 and (bb.is_empty() or (bg["pos"] as Vector2).distance_to(c) < (bb["pos"] as Vector2).distance_to(c)):
			bb = bg
	if not bb.is_empty():
		var bp: Vector2 = bb["pos"]
		var bd: Vector2 = bb["dir"]
		var bl := float(bb["half_len"])
		out.append(["bridge", bp - bd * (bl + 5.0), bp + bd * bl, RIDER_M, 1.0])
		out.append(["bank", bp - bd * (bl + 4.0) + Vector2(-bd.y, bd.x) * 13.0, bp, 3.0, 1.0])
	# the steepest of its great streets, from the saddle at its foot and at its head
	var steep := 0.0
	var on := []
	for stp: Dictionary in rec["streets"]:
		if int(stp.get("level", 1)) != 0:
			continue
		var gp: PackedVector2Array = stp["points"]
		var k1 := 0.0
		while k1 + 24.0 < minf(SettlementPlanner.poly_len(gp), far):
			var qa: Vector2 = SettlementPlanner.poly_at(gp, k1)[0]
			var qb: Vector2 = SettlementPlanner.poly_at(gp, k1 + 24.0)[0]
			var rise := design.sample_height(qb.x, qb.y) - design.sample_height(qa.x, qa.y)
			if absf(rise) > steep:
				steep = absf(rise)
				on = [qa, qb] if rise > 0.0 else [qb, qa]
			k1 += 4.0
	if not on.is_empty():
		print("tier_frames: steepest great street climbs %.1f m in 24 m, from %s to %s" % [steep, on[0], on[1]])
		out.append(["slope", on[0], on[1], RIDER_M, steep + 1.5])
		out.append(["slope2", on[1], on[0], RIDER_M, 1.0])
	# the nearest dungeon's mouth, from the road beside it
	var em := {}
	for e: Dictionary in design.entrances:
		if em.is_empty() or (e["pos"] as Vector2).distance_to(c) < (em["pos"] as Vector2).distance_to(c):
			em = e
	if not em.is_empty():
		var eo: Vector2 = em["out"]
		var es := Vector2(-eo.y, eo.x)
		out.append(["mouth", (em["mouth"] as Vector2) + eo * 11.0 + es * 9.0, em["pos"], RIDER_M, 2.0])
	var from := ((rec["arrival"] as Vector2) - c).normalized()
	out.append(["above", c + from * (far * 1.15 + 25.0), c - from * far * 0.1, far * 0.75 + 18.0, 0.0])
	return out


func _until(done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await process_frame
