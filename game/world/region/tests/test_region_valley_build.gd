extends SceneTree
## One full valley with the region on and visuals on, as the game builds it (the headless renderer makes no pictures,
## but every mesh, material and MultiMesh is built): the far ring from the region's edge, then the country streamed
## round the crossroads and round the plan's first bridge. Counts what was made, times it, and fails on any error.
## godot --headless --path game --script res://world/region/tests/test_region_valley_build.gd

var fails := 0


class ErrCount extends Logger:
	var n := 0
	var first := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		n += 1
		if first == "":
			first = "%s:%d %s %s %s" % [file, line, function, code, rationale]


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var counter := ErrCount.new()
	OS.add_logger(counter)
	var t0 := Time.get_ticks_msec()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var build_ms := Time.get_ticks_msec() - t0
	var rg: RegionPager = vw.region
	_ok(rg != null and vw.overworld != null, "valley built with the region and visuals on in %d ms (region prepare %d ms, of it the design %d ms)" % [build_ms, int(rg.stats["prepare_ms"]) if rg != null else -1, rg.design.setup_ms if rg != null else -1])
	if rg == null:
		quit(1)
		return
	var ring := vw.overworld.get_node_or_null(^"MountainHorizonVista2km") as MeshInstance3D
	var ring_box := ring.get_aabb() if ring != null else AABB()
	var ext := rg.design.extent()
	_ok(ring != null and ring_box.size.x > ext.size.x + 1000.0 and int(vw.overworld.stats.get("ring_verts", 0)) > 1000, "the far ring stands round the region's edge: %d vertices, %.0f m across (the open pages are %.0f m across), up to %.0f m high" % [int(vw.overworld.stats.get("ring_verts", 0)), ring_box.size.x, ext.size.x, ring_box.end.y])
	var at := [Vector3(0, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	var spots: Array = [["the crossroads", Vector3(0, 5, 0)]]
	if not rg.design.bridges.is_empty():
		var bp: Vector2 = rg.design.bridges[0]["pos"]
		spots.append(["the plan's first bridge", Vector3(bp.x, 5.0, bp.y)])
	if not rg.design.sites.is_empty():
		var sp: Vector2 = rg.design.sites[0]["pos"]
		spots.append(["the farmstead", Vector3(sp.x, 5.0, sp.y)])
	for spot: Array in spots:
		var p: Vector3 = spot[1]
		at[0] = p
		var t := Time.get_ticks_msec()
		var want := rg._all_blocks.filter(func(b: RegionPager.Block) -> bool: return RegionGrid.rect_distance(b.rect, p.x, p.z) < rg.load_m).size()
		while Time.get_ticks_msec() - t < 420000:
			var live := rg._all_blocks.filter(func(b: RegionPager.Block) -> bool: return b.state == RegionPager.LIVE and RegionGrid.rect_distance(b.rect, p.x, p.z) < rg.load_m).size()
			if live >= want:
				break
			await process_frame
		var c := {"mesh": 0, "multimesh": 0, "water": 0, "bridge": 0, "verts": 0, "instances": 0, "proxy": 0}
		_tally(rg, c)
		if vw.overworld.field_nodes != null:
			# Fine flora: the trees and shrubs of every live block are the FloraField's (its far trees are filled a page a frame).
			var tf := Time.get_ticks_msec()
			while not (vw.overworld.field_nodes._far_dirty.is_empty() and vw.overworld.field_nodes._far_out.is_empty() and vw.overworld.field_nodes._far_task < 0) and Time.get_ticks_msec() - tf < 20000:
				await process_frame
			_tally(vw.overworld.field_nodes, c)
		_ok(int(c["mesh"]) > want and int(c["multimesh"]) > 0, "round %s: %d blocks live in %d ms; %d meshes (%d vertices), %d MultiMeshes (%d instances), %d water meshes, %d bridges, %d stand-ins" % [spot[0], want, Time.get_ticks_msec() - t, int(c["mesh"]), int(c["verts"]), int(c["multimesh"]), int(c["instances"]), int(c["water"]), int(c["bridge"]), int(c["proxy"])])
		if spot[0] == "the farmstead":
			var st: Dictionary = rg.design.sites[0]
			var run: RegionPager.SiteRun = rg.site_runs[0]
			var t2 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t2 < 120000 and run.state != RegionPager.LIVE:
				await process_frame
			var node := rg.find_child("Site_%s" % String(st["id"]), true, false)
			var meshes := 0
			var bare := 0
			var lights := 0
			if node != null:
				for ch in node.get_children():
					if ch is MeshInstance3D:
						meshes += 1
						for si in (ch as MeshInstance3D).mesh.get_surface_count():
							if (ch as MeshInstance3D).get_active_material(si) == null:
								bare += 1
					elif ch is OmniLight3D:
						lights += 1
			var merged := node != null and node.get_node_or_null(^"SiteMesh") != null
			_ok(node != null and bare == 0 and ((merged and meshes <= 2) or meshes >= (st["parts"] as Array).size() + 1), "the farmstead's craft is drawn %d ms after its block: %d meshes (%s), %d surfaces without a material, %d lights" % [Time.get_ticks_msec() - t2, meshes, "its parts and hedge merged per material" if merged else "its %d parts and the hedge" % (st["parts"] as Array).size(), bare, lights])
		elif spot[0] != "the crossroads":
			_ok(int(c["water"]) > 0 and int(c["bridge"]) > 0, "the river and the bridge are there: its deck is ground at %.2f m (water %.2f m)" % [vw.ground_y_at(p.x, p.z), vw.query_water_y(Vector3(p.x + 0.0, 0.0, p.z))])
	var jobs: Array = rg.stats["block_job_ms"]
	var sorted := jobs.duplicate()
	sorted.sort()
	print("     block job on a worker with visuals: median %.0f ms, slowest %.0f ms (%d jobs); worst main-thread step %d us (%s); static memory %.0f MB" % [sorted[sorted.size() / 2], sorted[sorted.size() - 1], sorted.size(), rg.stats["commit_us_max"], rg.stats["step_max"], OS.get_static_memory_usage() / 1048576.0])
	for l in rg.log_lines:
		if l.contains("field ready"):
			print("     " + l)
	vw.queue_free()
	await process_frame
	await process_frame
	OS.remove_logger(counter)
	_ok(counter.n == 0, "no error was printed (%d; first: %s)" % [counter.n, counter.first])
	print("REGION VALLEY BUILD: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


static func _tally(n: Node, c: Dictionary) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		if mi.name == "Proxy":
			c["proxy"] += 1
		elif mi.visible:
			c["mesh"] += 1
			if mi.name == "Water":
				c["water"] += 1
			if mi.mesh is ArrayMesh:
				for s in (mi.mesh as ArrayMesh).get_surface_count():
					c["verts"] += (mi.mesh as ArrayMesh).surface_get_array_len(s)
	elif n is MultiMeshInstance3D:
		c["multimesh"] += 1
		c["instances"] += (n as MultiMeshInstance3D).multimesh.instance_count
	if str(n.name).begins_with("Bridge_"):
		c["bridge"] += 1
	for k in n.get_children():
		_tally(k, c)
