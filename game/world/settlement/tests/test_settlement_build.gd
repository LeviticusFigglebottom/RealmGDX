extends SceneTree
## One settlement streamed and built as the game builds it (region on, visuals on; the headless renderer makes no
## pictures but every mesh, material and body is made), docs/slice/b1/SETTLEMENTS.md:
##   1 every site of the settlement is built when its blocks are live: its meshes, a material on every surface;
##   2 it stands: a roof over every building, the ground at every front door at the building's own level, the street
##     before the door walkable (no solid between the door and the street);
##   3 cost: what the settlement adds in draw calls (mesh surfaces and lights), the slowest site build on a worker, the
##     worst main-thread step; no error printed.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_build.gd [-- which=0]

var fails := 0
var checks := 0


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
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _ray(w: World3D, from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	return w.direct_space_state.intersect_ray(q)


func _run() -> void:
	var which := 0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("which="):
			which = a.substr(6).to_int()
	var counter := ErrCount.new()
	OS.add_logger(counter)
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null and rg.design.settlement_recs.size() > which, "region open with %d settlements" % (rg.design.settlement_recs.size() if rg != null else 0))
	if rg == null or rg.design.settlement_recs.size() <= which:
		quit(1)
		return
	var rec: Dictionary = rg.design.settlement_recs[which]
	var c: Vector2 = rec["pos"]
	print("     %s at (%.0f, %.0f): %s %s round %s, landmark %s, %d buildings" % [rec["hamlet_id"], c.x, c.y, rec["trade"], rec["pattern"], rec["centre"], rec["landmark"], (rec["buildings"] as Array).size()])
	var at := Vector3(c.x, float(rec["ground_y"]) + 2.0, c.y)
	rg.focus_fn = func() -> Array[Vector3]: return [at]
	var sites: Array = []
	for st: Dictionary in rg.design.sites:
		if String(st.get("settlement", "")) == String(rec["id"]):
			sites.append(st)
	var t := Time.get_ticks_msec()
	var built := 0
	while Time.get_ticks_msec() - t < 900000:
		built = 0
		for st2: Dictionary in sites:
			var sn := rg.find_child("Site_%s" % String(st2["id"]), true, false) as Node3D
			if rg.find_child("SiteCollision_%s" % String(st2["id"]), true, false) != null and sn != null and sn.visible:
				built += 1
		if built == sites.size():
			break
		await process_frame
	for k in 10:
		await physics_frame
	_ok(built == sites.size(), "all %d sites built and their bodies in the tree after %d ms" % [sites.size(), Time.get_ticks_msec() - t])
	# ---- 1 craft
	var meshes := 0
	var surfaces := 0
	var bare := 0
	var lights := 0
	var parts := 0
	for st3: Dictionary in sites:
		parts += (st3["parts"] as Array).size()
		var node := rg.find_child("Site_%s" % String(st3["id"]), true, false)
		if node == null:
			continue
		for ch in node.get_children():
			if ch is MeshInstance3D:
				meshes += 1
				for si in (ch as MeshInstance3D).mesh.get_surface_count():
					surfaces += 1
					if (ch as MeshInstance3D).get_active_material(si) == null:
						bare += 1
			elif ch is OmniLight3D:
				lights += 1
	# A dressed site draws its buildings as one mesh and its props with the dressing as another (SettlementDress).
	_ok(meshes >= 2 and surfaces >= meshes and bare == 0, "the craft is drawn: %d meshes for %d parts, %d surfaces, %d without a material, %d lights" % [meshes, parts, surfaces, bare, lights])
	# ---- 2 it stands
	var w := vw.get_world_3d()
	var roofless := 0
	var door_off := 0.0
	var blocked := 0
	var said := 0
	for b: Dictionary in rec["buildings"]:
		var bp: Vector2 = b["pos"]
		var y := float(b["y"])
		var hit := _ray(w, Vector3(bp.x, y + 30.0, bp.y), Vector3(bp.x, y - 5.0, bp.y))
		if String(b["type"]) == "churchyard":
			# It lies under the open sky, a wall round graves: what must stand is its gate and its yew.
			var high := 0
			for gx in range(-6, 7):
				for gz in range(-6, 7):
					var up := _ray(w, Vector3(bp.x + float(gx), y + 30.0, bp.y + float(gz)), Vector3(bp.x + float(gx), y - 5.0, bp.y + float(gz)))
					high += 1 if not up.is_empty() and (up["position"] as Vector3).y > y + 2.0 else 0
			_ok(high >= 4, "the churchyard's gate and tree stand (%d of 169 places are over a man's head)" % high)
		elif hit.is_empty() or (hit["position"] as Vector3).y < y + 1.5:
			roofless += 1
			if said < 4:
				print("       no roof over %s (%s) at (%.1f, %.1f): %s" % [b["id"], b["type"], bp.x, bp.y, "nothing" if hit.is_empty() else "hit at %.2f" % (hit["position"] as Vector3).y])
				said += 1
		var door: Vector2 = b["door"]
		var out := (door - bp).normalized()
		var step := door + out * 0.75
		var g := _ray(w, Vector3(step.x, y + 3.0, step.y), Vector3(step.x, y - 3.0, step.y))
		var gy := (g["position"] as Vector3).y if not g.is_empty() else -INF
		door_off = maxf(door_off, absf(gy - y))
		# Walk from the step to the street at knee height: nothing solid in the way.
		var st4: Dictionary = rec["streets"][int(b["street"])]
		var best := step
		var bd := INF
		for p: Vector2 in st4["points"]:
			if p.distance_to(step) < bd:
				bd = p.distance_to(step)
				best = p
		var mid := _ray(w, Vector3(step.x, y + 0.6, step.y), Vector3(best.x, y + 0.6, best.y))
		if not mid.is_empty() and step.distance_to(best) > 1.0:
			blocked += 1
			print("       the way from %s's door is blocked at %s, %.1f m out of %.1f" % [b["id"], str(mid["position"]),
				step.distance_to(Vector2((mid["position"] as Vector3).x, (mid["position"] as Vector3).z)), step.distance_to(best)])
	_ok(roofless == 0, "a roof over every building (%d without)" % roofless)
	_ok(door_off <= 0.3, "the ground before every front door is the building's level (worst %.2f m off)" % door_off)
	_ok(blocked <= (rec["buildings"] as Array).size() / 4, "the way from a door to its street is open at knee height for most (%d blocked)" % blocked)
	# ---- 3 cost
	var jobs: Array = rg.stats["block_job_ms"]
	var sorted := jobs.duplicate()
	sorted.sort()
	print("     draw calls the settlement adds when all of it is in view: about %d (mesh surfaces) + %d lights" % [surfaces, lights])
	print("     block job with visuals: median %.0f ms, slowest %.0f ms; worst main-thread step %d us (%s)" % [sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0, sorted[-1] if not sorted.is_empty() else 0.0, rg.stats["commit_us_max"], rg.stats["step_max"]])
	_ok(surfaces <= 120, "the settlement's own draw calls stay within 120 (%d)" % surfaces)
	vw.queue_free()
	await process_frame
	await process_frame
	OS.remove_logger(counter)
	_ok(counter.n == 0, "no error was printed (%d; first: %s)" % [counter.n, counter.first])
	print("SETTLEMENT BUILD: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
