extends "res://world/settlement/tools/settlement_photos.gd"
## P1 perf (round ten): a stress town before the market towns, cities and capitals land. In the real game
## (launcher, New Journey, region on, High, 1920x1080) it takes the largest settlement the planner makes today and
## stands `copies` more of it round it in a grid (the same sites built by RegionSites.build on a worker, as the pager
## does, and the same people as extra towns of the SettlementCrowd), then rides a camera through the place before and
## after, recording every frame:
##   REALM_REGION=1 godot --path game --script res://tools/perf/town_stress.gd -- out=<dir> \
##       --saves-root=<dir> --prefs-dir=<dir> [copies=8] [hour=21] [speed=6] [tiers=5]
## Prints TOWN_STRESS lines: what one copy adds (nodes, meshes, shadow casters, omni lights, bodies, residents), the
## build cost per copy (worker ms per site, main-thread ms to add it), and per ride the frame times (p50, p99, max,
## frames over 33 and 100 ms with where they fell), draw calls and objects drawn. Writes town_stress.json.
## The copies sit on the ground at their centre (a whole-site lift), so on slopes a yard may float or sink a little:
## this measures what the engine does with five to ten times the buildings, not how they look.

var _copies := 8
var _hour := 21
var _speed := 6.0
var _rows: Array = []
var _ride_at: Array = []
var _towns: Array[RegionTown] = []


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("copies="):
			_copies = clampi(int(a.get_slice("=", 1)), 0, 24)
		elif a.begins_with("hour="):
			_hour = int(a.get_slice("=", 1))
		elif a.begins_with("rides="):            # ride after this many copies too: rides=1,5 with copies=5
			_ride_at = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return x.to_int())
		elif a.begins_with("tiers="):            # a real town, city (4), metropolis (5) or capital (6) as the original
			SettlementPlanner.tool_tiers = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return x.to_int())
		elif a.begins_with("speed="):
			_speed = float(a.get_slice("=", 1))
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
	var world: ValleyWorld = lv.get("world") if lv != null else null
	var rg: RegionPager = world.region if world != null else null
	if rg == null or rg.design == null or rg.design.settlement_recs.is_empty():
		print("TOWN_STRESS no settlements (set REALM_REGION=1)")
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
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)      # the preset turns it on
	root.scaling_3d_scale = 1.0
	lv.call("set_live_weather", "clear")
	# The largest settlement of this plan.
	var rec: Dictionary = {}
	for r: Dictionary in rg.design.settlement_recs:
		if rec.is_empty() or (r["buildings"] as Array).size() > (rec["buildings"] as Array).size():
			rec = r
	var c: Vector2 = rec["pos"]
	var radius := float(rec.get("radius", 60.0))
	var site_ids: Array = rec.get("sites", [])
	var sites: Array = []
	for st: Dictionary in rg.design.sites:
		if site_ids.has(st["id"]):
			sites.append(st)
	print("TOWN_STRESS town %s \"%s\" at %s radius %.0f: %d buildings, %d sites, %d lamps" % [rec["hamlet_id"], rec["name"], str(c),
		radius, (rec["buildings"] as Array).size(), sites.size(), (rec.get("lamps", []) as Array).size()])
	var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = _hour
	snap["minute"] = 0
	var cam := Camera3D.new()
	cam.far = 1200.0
	cam.fov = 62.0
	root.add_child(cam)
	# Stand in the town, wait for its blocks, then count what the original is made of.
	world.teleport_player(rider, Vector3(c.x, world.ground_y_at(c.x, c.y) + 0.3, c.y))
	await _until(func() -> bool: return rg.collision_live(c.x, c.y), 60.0)
	var tg := Time.get_ticks_msec()
	await _until(func() -> bool: return sites_live(rg, c, radius + 60.0), 400.0)
	print("TOWN_STRESS the whole town stood %.1f s after its ground (%d prefabs of the valley grown)" % [(Time.get_ticks_msec() - tg) / 1000.0, rg._key_state.size()])
	await _seconds(3.0)
	lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(c.x, world.ground_y_at(c.x, c.y), c.y),
		"volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
	# Whose buffers they are: every branch the launcher holds, the inn it keeps built behind the Flagon's door too.
	var VC: GDScript = load("res://tools/perf/vram_count.gd")
	var held: Array = [["the valley", world], ["the rest of the valley scene", lv], ["everything in the tree", root]]
	for pn: StringName in [&"_parked_inn", &"_parked_valley"]:
		var pk: Variant = _launcher.get(pn)
		if pk is Node and is_instance_valid(pk):
			held.append(["%s%s" % [pn, "" if (pk as Node).is_inside_tree() else " (out of the tree)"], pk])
	for h: Array in held:
		var r0: Dictionary = VC.call("measure", h[1], rg)
		var cats := {}
		for ck: String in r0["by_cat"]:
			if int(r0["by_cat"][ck]) > 10485760:
				cats[ck] = VC.call("mb", int(r0["by_cat"][ck]))
		print("TOWN_STRESS mesh buffers, %s: %s in %d meshes and %d multimeshes %s" % [h[0], VC.call("mb", int(r0["total"])), int(r0["meshes"]), int(r0["multimeshes"]), str(cats)])
	var orig := {}
	for n: Node in world.find_children("Site_*", "Node3D", true, false):
		if site_ids.has(String(n.name).trim_prefix("Site_")):
			_tally(n, orig)
	print("TOWN_STRESS one town's sites: %s" % str(orig))
	var mbs := func(what: int) -> int: return int(RenderingServer.get_rendering_info(what) / 1048576)
	print("TOWN_STRESS video memory standing in it: %d MB, of it buffers %d, textures %d (render targets and shadow maps are textures)" % [mbs.call(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		mbs.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), mbs.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)])
	var spacing := radius * 2.0 + 24.0
	var offsets: Array[Vector2] = []
	for gz in range(-2, 3):
		for gx in range(-2, 3):
			if gx != 0 or gz != 0:
				offsets.append(Vector2(gx, gz) * spacing)
	offsets.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length() or (a.length() == b.length() and (a.x < b.x or (a.x == b.x and a.y < b.y))))
	offsets.resize(mini(_copies, offsets.size()))
	var reach := spacing * (1.5 if _copies > 8 else 1.0) + radius
	var path := PackedVector2Array([c + Vector2(-reach, -spacing * 0.25), c + Vector2(reach, -spacing * 0.25), c + Vector2(reach, spacing * 0.25),
		c + Vector2(-reach, spacing * 0.25)])
	if OS.get_cmdline_user_args().has("shots=1"):          # before the copies: these want the town alone
		await load("res://tools/perf/descent_perf.gd").call("run", self, lv, world, rider)
		await _town_views(lv, world, rider, cam, c, radius, snap)
		snap["hour"] = _hour
		if OS.get_cmdline_user_args().has("rides=0"):         # the pictures only
			quit()
			return
	await _ride("before", lv, world, rider, cam, path)
	# The copies: sites built on a worker as the pager builds a block's sites, then added on the main thread.
	var holder := Node3D.new()
	holder.name = "TownStress"
	world.add_child(holder)
	var crowd: SettlementCrowd = (lv.get("ai_director") as AiDirector).settlements if lv.get("ai_director") != null else null
	var build_ms: Array = []
	var add_ms: Array = []
	var wake_agents := 0
	for k in offsets.size():
		var off: Vector2 = offsets[k]
		var dy := world.ground_y_at(c.x + off.x, c.y + off.y) - world.ground_y_at(c.x, c.y)
		var out: Array = []
		out.resize(sites.size())
		var tw0 := Time.get_ticks_usec()
		# One worker task for the copy's sites, as the pager builds a block (the meshers inside use the pool too: a
		# group of builds waited on from the main thread can starve them). The main thread keeps drawing meanwhile.
		var mat := world.overworld.material()
		var glow := world.overworld.glow_material()
		var task := WorkerThreadPool.add_task(func() -> void:
			for i in sites.size():
				out[i] = rg.sites_kit.build(sites[i], true, mat, glow), false, "town stress sites")
		while not WorkerThreadPool.is_task_completed(task):
			await process_frame
		WorkerThreadPool.wait_for_task_completion(task)
		var wall := (Time.get_ticks_usec() - tw0) / 1000.0
		var per := 0.0
		for res: Dictionary in out:
			per += float(res["ms"])
		build_ms.append([snappedf(wall, 0.1), snappedf(per, 0.1)])
		var ta := Time.get_ticks_usec()
		var copy := Node3D.new()
		copy.name = "Copy_%d" % k
		copy.position = Vector3(off.x, dy, off.y)
		holder.add_child(copy)
		var tn := RegionTown.new()               # its houses, drawn for the whole copy as the pager's towns are
		tn.name = "Town_copy_%d" % k
		tn.setup(rg.sites_kit, mat, glow)
		holder.add_child(tn)
		for i5 in out.size():
			var tw5: Dictionary = out[i5]["town"]
			if not tw5.is_empty():
				for it: Array in tw5["items"]:
					it[1] = Transform3D((it[1] as Transform3D).basis, (it[1] as Transform3D).origin + copy.position)
				tn.add_site(str(i5), tw5)
		_towns.append(tn)
		for res: Dictionary in out:
			copy.add_child(res["node"] as Node3D)
			copy.add_child(res["body"] as Node3D)
		add_ms.append(snappedf((Time.get_ticks_usec() - ta) / 1000.0, 0.1))
		var t_sh := Time.get_ticks_usec()
		var t_all := Time.get_ticks_msec()
		var n_shapes := 0
		for res: Dictionary in out:             # its collision, 6 ms of shapes a frame (the pager has 1 ms)
			for pl: Array in res["places"]:
				while not rg.sites_kit.grow_shape(String(pl[0])):
					pass
				var next := 0
				while next >= 0:
					next = rg.sites_kit.set_down(res["body"] as StaticBody3D, String(pl[0]), pl[1], next)
					n_shapes += 1
			var faces: PackedVector3Array = res["faces"]
			for f0 in range(0, faces.size(), RegionSites.SHAPE_TRIS * 3):
				RegionSites.add_shape(res["body"] as StaticBody3D, faces, f0)
				n_shapes += 1
				if Time.get_ticks_usec() - t_sh > 6000:
					await process_frame
					t_sh = Time.get_ticks_usec()
		print("TOWN_STRESS copy %d: built in %.0f ms, %d collision shapes in %d ms" % [k + 1, wall, n_shapes, Time.get_ticks_msec() - t_all])
		if crowd != null:
			var tw := SettlementCrowd.Town.new()
			tw.idx = crowd.towns.size()
			tw.rec = _shifted(rec, off, "_x%d" % k)
			tw.cast = SettlementPeople.cast(tw.rec, crowd.seed_val, [])
			crowd.towns.append(tw)
			wake_agents += (tw.cast.get("residents", []) as Array).size()
		await process_frame
		if _ride_at.has(k + 1) and k + 1 < offsets.size():
			await _ride("after_%d" % (k + 1), lv, world, rider, cam, path)
	var one := {}
	if holder.get_child_count() > 0:
		_tally(holder.get_child(0), one)
	print("TOWN_STRESS copies %d; one copy adds %s; residents added %d" % [offsets.size(), str(one), wake_agents])
	# What waking one town costs the main thread (SettlementCrowd._wake: its street graph, every resident's day and
	# rig request, in one frame), timed on the last copy and put back to sleep.
	if crowd != null and crowd.towns.size() > 0:
		var twl: SettlementCrowd.Town = crowd.towns[crowd.towns.size() - 1]
		var was_live := twl.live
		if was_live:
			crowd.call("_sleep", twl)
		if true:
			var tw1 := Time.get_ticks_usec()
			crowd.call("_wake", twl)
			var wake_ms := (Time.get_ticks_usec() - tw1) / 1000.0
			print("TOWN_STRESS wake one town (%d residents): %.1f ms on the main thread" % [twl.agents.size(), wake_ms])
			crowd.call("_sleep", twl)
			if was_live:
				crowd.call("_wake", twl)
			crowd.call("_rebuild_all", [])
			await process_frame
	print("TOWN_STRESS build per copy (worker wall ms, sum of sites ms) %s; main-thread add ms %s" % [str(build_ms), str(add_ms)])
	await _seconds(2.0)
	await _ride("after_%d" % offsets.size(), lv, world, rider, cam, path)
	_write("town_stress.json", {"gpu": RenderingServer.get_video_adapter_name(), "town": rec["hamlet_id"],
		"buildings": (rec["buildings"] as Array).size(), "copies": offsets.size(), "one_town": orig, "one_copy": one,
		"build_ms": build_ms, "add_ms": add_ms, "rides": _rows})
	quit()


## The town from its edge, from above and from 170 m off over the woods, at noon, dusk and night; pictures, GPU time and draws.
func _town_views(lv: Node, world: ValleyWorld, rider: RigActor, cam: Camera3D, c: Vector2, radius: float, snap: Dictionary) -> void:
	var vr := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	for v: Array in [["street_12", Vector2(-radius * 0.5, 6.0), 1.7, 12], ["street_19", Vector2(-radius * 0.5, 6.0), 1.7, 19], ["edge_12", Vector2(-radius * 1.1, 6.0), 1.7, 12],
			["above_12", Vector2(-radius * 1.4, -radius), 40.0, 12], ["hill_12", Vector2(-150.0, -80.0), 30.0, 12], ["hill_19", Vector2(-150.0, -80.0), 30.0, 19], ["hill_22", Vector2(-150.0, -80.0), 30.0, 22]]:
		var e: Vector2 = c + (v[1] as Vector2)
		snap["hour"] = int(v[3])
		lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(e.x, world.ground_y_at(e.x, e.y), e.y),
			"volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
		world.teleport_player(rider, Vector3(e.x - 3.0, world.ground_y_at(e.x - 3.0, e.y) + 0.3, e.y))
		cam.global_position = Vector3(e.x, world.ground_y_at(e.x, e.y) + float(v[2]), e.y)
		var tgt := c if String(v[0]).begins_with("hill") else Vector2(c.x + radius, c.y)
		cam.look_at(Vector3(tgt.x, world.ground_y_at(c.x, c.y) + 3.0, tgt.y))
		cam.make_current()
		await _seconds(4.0)
		await _until(func() -> bool: return sites_live(world.region, c, radius + 60.0), 60.0)
		await _seconds(1.0)
		var g := 0.0
		for _k in 30:
			await process_frame
			g += RenderingServer.viewport_get_measured_render_time_gpu(vr) / 30.0
		print("TOWN_STRESS view %s: GPU %.2f ms, %.1f M triangles, %d draw calls (shadows %d)" % [v[0], g,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(vr, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		await _save("town_%s" % v[0])
		if String(v[0]) == "hill_12":            # the same eye without multisampling: do the specks at far edges go?
			var ms := root.msaa_3d
			root.msaa_3d = Viewport.MSAA_DISABLED
			await _seconds(0.5)
			await _save("town_hill_12_no_msaa")
			root.msaa_3d = ms
			await _seconds(0.5)


## Rides the eye (and the player 3 m behind it, so the pager and the people wake as for a visitor) along `path`.
func _ride(tag: String, lv: Node, world: ValleyWorld, rider: RigActor, cam: Camera3D, path: PackedVector2Array) -> void:
	var at := path[0]
	world.teleport_player(rider, Vector3(at.x, world.ground_y_at(at.x, at.y) + 0.3, at.y))
	await _seconds(3.0)
	var frames := PackedFloat32Array()
	var calls := PackedInt32Array()
	var gpu := PackedFloat32Array()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var objs := PackedInt32Array()
	var long: Array = []
	var crowd: SettlementCrowd = (lv.get("ai_director") as AiDirector).settlements if lv.get("ai_director") != null else null
	var max_drawn := 0
	var max_agents := 0
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		var L := a.distance_to(b)
		var s := 0.0
		var prev := Time.get_ticks_usec()
		while s < L:
			await process_frame
			for tn: RegionTown in _towns:
				tn.refresh([rider.global_position] as Array[Vector3])
			var now := Time.get_ticks_usec()
			var dt := (now - prev) / 1000.0
			prev = now
			s += _speed * minf(dt, 100.0) / 1000.0
			var p := a.lerp(b, clampf(s / L, 0.0, 1.0))
			var d := (b - a).normalized()
			var back := p - d * 3.0
			world.teleport_player(rider, Vector3(back.x, world.ground_y_at(back.x, back.y) + 0.3, back.y))
			cam.global_position = Vector3(p.x, world.ground_y_at(p.x, p.y) + EYE_M, p.y)
			cam.look_at(cam.global_position + Vector3(d.x, -0.05, d.y))
			cam.make_current()
			frames.append(dt)
			calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			objs.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
			if dt > 100.0:
				long.append([snappedf(dt, 0.1), snappedf(p.x, 1.0), snappedf(p.y, 1.0)])
			if crowd != null:
				max_drawn = maxi(max_drawn, int(crowd.counts.get("drawn", 0)))
				max_agents = maxi(max_agents, int(crowd.counts.get("agents", 0)))
	var srt := frames.duplicate()
	srt.sort()
	var n := srt.size()
	var over33 := 0
	for f in frames:
		if f > 33.3:
			over33 += 1
	var cs := calls.duplicate()
	cs.sort()
	gpu.sort()
	var row := {"gpu_p50_ms": snappedf(gpu[n / 2], 0.1), "gpu_p99_ms": snappedf(gpu[mini(n - 1, int(n * 0.99))], 0.1), "ride": tag, "frames": n, "p50_ms": snappedf(srt[n / 2], 0.1), "p99_ms": snappedf(srt[mini(n - 1, int(n * 0.99))], 0.1),
		"max_ms": snappedf(srt[n - 1], 0.1), "over_33": over33, "over_100": long.size(), "long": long.slice(0, 12),
		"calls_p50": cs[cs.size() / 2], "calls_max": cs[cs.size() - 1], "objects_max": Array(objs).max(),
		"crowd_agents_max": max_agents, "crowd_drawn_max": max_drawn,
		"tris_m": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6, 0.1),
		"static_mem_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576,
		"surfs_mb": _surfs_mb(world),
		"video_mem_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576}
	_rows.append(row)
	print("TOWN_STRESS ride %s" % JSON.stringify(row))


## The prefabs' surfaces held in system memory (RegionSites._surfs), MB.
static func _surfs_mb(world: ValleyWorld) -> int:
	var n := 0
	for s: Array in world.region.sites_kit._surfs.values():
		for sf: Array in s:
			if sf[0] is Dictionary:
				var raw: Dictionary = (sf[0] as Dictionary)["raw"]
				for k: String in ["vertex_data", "attribute_data", "index_data"]:
					n += (raw.get(k, PackedByteArray()) as PackedByteArray).size()
			else:
				for v: Variant in (sf[0] as Array):
					match typeof(v):
						TYPE_PACKED_VECTOR3_ARRAY: n += (v as PackedVector3Array).size() * 12
						TYPE_PACKED_VECTOR2_ARRAY: n += (v as PackedVector2Array).size() * 8
						TYPE_PACKED_COLOR_ARRAY: n += (v as PackedColorArray).size() * 16
						TYPE_PACKED_INT32_ARRAY: n += (v as PackedInt32Array).size() * 4
	return n / 1048576


## What a site subtree is made of.
static func _tally(n: Node, t: Dictionary) -> void:
	for k: String in ["nodes", "meshes", "casters", "omnis", "spots", "bodies", "multimesh", "mesh_verts"]:
		if not t.has(k):
			t[k] = 0
	t["nodes"] += 1
	if n is MeshInstance3D:
		t["meshes"] += 1
		var m := (n as MeshInstance3D).mesh
		if m != null:
			var v := 0
			for s in m.get_surface_count():
				v += m.surface_get_array_len(s)
			t["mesh_verts"] += v
			if v >= 50000:
				if not t.has("big"):
					t["big"] = []
				(t["big"] as Array).append("%s:%d" % [n.name, v])
		if (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			t["casters"] += 1
	elif n is MultiMeshInstance3D:
		t["multimesh"] += 1
		if String(n.name).begins_with("Town"):
			t["variant_instances"] = int(t.get("variant_instances", 0)) + (n as MultiMeshInstance3D).multimesh.instance_count
		if (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			t["casters"] += 1
	elif n is OmniLight3D:
		t["omnis"] += 1
	elif n is SpotLight3D:
		t["spots"] += 1
	elif n is CollisionObject3D:
		t["bodies"] += 1
	for ch in n.get_children():
		_tally(ch, t)


## A deep copy of a settlement record moved by `off` (every Vector2, Rect2 and PackedVector2Array in it), its ids
## suffixed so its people are new people.
static func _shifted(v: Variant, off: Vector2, suffix: String, key := "") -> Variant:
	if v is Vector2:
		return (v as Vector2) + off
	if v is Rect2:
		return Rect2((v as Rect2).position + off, (v as Rect2).size)
	if v is PackedVector2Array:
		var p := (v as PackedVector2Array).duplicate()
		for i in p.size():
			p[i] += off
		return p
	if v is Array:
		var a: Array = []
		for e: Variant in (v as Array):
			a.append(_shifted(e, off, suffix))
		return a
	if v is Dictionary:
		var d := {}
		for k: Variant in (v as Dictionary):
			d[k] = _shifted((v as Dictionary)[k], off, suffix, String(k))
		return d
	if v is String and key in ["id", "hamlet_id"]:
		return String(v) + suffix
	return v
