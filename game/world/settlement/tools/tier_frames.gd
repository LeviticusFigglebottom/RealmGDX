extends "res://tools/visual_audit/route_perf.gd"
## Towns of any tier and culture in the real game: a New Journey whose region's hamlets are given the plans of real
## Chronicle places (site_plans.json) and the culture asked, as town_lab.gd does, then photographs. GPU:
##
##   REALM_REGION=1 godot --path game --script res://world/settlement/tools/tier_frames.gd -- out=<dir> --saves-root=<dir> \
##       --prefs-dir=<dir> places=town:hearthfolk,city:imperial,capital:fjordfolk [only=1,2] [hour=12,19] [eye=1.7] [shapes=green,quay] [views=road,gate,square,street,above]
##
## Views (tier_<n>_<culture>_<tier>_<view>.png): road 95 m out along the arrival road, gate before the first gate, square
## across the market, street down a side street, quarter another, compound the castle or the close, wall along the outside, above from 75 m up,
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
		for v: Array in views_of(rg.design, rec):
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
				cam.global_position = Vector3(at.x, world.ground_y_at(at.x, at.y) + up, at.y)
				cam.look_at(Vector3(tgt.x, world.ground_y_at(tgt.x, tgt.y) + float(v[4]), tgt.y))
				cam.make_current()
				rider.visible = up > 5.0
				await _seconds(3.0)                       # the crowd finds who is near
				await _save("%s_%s%s" % [tag, v[0], "" if hours.size() == 1 else "_h" + hr])
				if not crowd.is_empty():
					print("tier_frames: %d townsfolk drawn" % int(crowd[0].call("drawn_mesh_count")))
				print("tier_frames: %s_%s eye (%.1f, %.1f) fps %d draws %d" % [tag, v[0], at.x, at.y, int(Engine.get_frames_per_second()), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
	OS.kill(OS.get_process_id())


## [name, eye, target, eye height, target height] of a settlement's views.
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
	out.append(["square", sq.position + Vector2(1.0, 1.0), sq.get_center() + sq.size * 0.12, EYE_M, 2.4])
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
