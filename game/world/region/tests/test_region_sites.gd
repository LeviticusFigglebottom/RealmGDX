extends SceneTree
## Gates for sites on region pages (docs/slice/b1/PADS.md): the proof farmstead on page (1, 0).
##   1 the same seed and plan give the same sites (digest); the farmstead stands on page (1, 0), on pads the site rule
##     allows, beside a road, with a house, a byre, a yard, a hedge with a gateway and a track;
##   2 the kernel cuts the site's pads as the GDScript does; its pages' border cells equal the strips computed without
##     them; Belorgard's field is unchanged with the region on;
##   3 nothing floats or sinks: the ground at the yard's and the buildings' corners, at the door and the gateway is the
##     yard's level, and the track climbs from the road in steps a walker and a horse take;
##   4 streamed: the farmstead's collision is there when its block is live (a wall to walk round, a roof, a hedge), the
##     way in is clear for a rider, and all of it is gone when the block is let go; no flora stands in the yard.
## godot --headless --path game --script res://world/region/tests/test_region_sites.gd

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const SIDES: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]

var fails := 0
var rg: RegionPager
var bel: VoxelTerrainField
var hold_base_ms := -1                   # the first hold: arrivals on the site until its block is live, nothing slowed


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
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	rg = vw.region
	_ok(rg != null, "region opened")
	if rg == null:
		quit(1)
		return
	bel = vw.landscape.voxel_field
	var d := rg.design
	# ---- 1 the plan of sites
	var farms := d.sites.filter(func(x: Dictionary) -> bool: return String(x["kind"]) == "farmstead")
	_ok(farms.size() == 1 and String(d.sites[0]["kind"]) == "farmstead", "the design holds one farmstead, first of %d site(s) (the rest are settlements, SETTLEMENTS.md)" % d.sites.size())
	if d.sites.is_empty():
		print("REGION SITES: %d FAILED" % (fails + 1))
		quit(1)
		return
	var st: Dictionary = d.sites[0]
	var c: Vector2 = st["pos"]
	var y := float(st["y"])
	print("     farmstead %s at (%.1f, %.1f), level %.2f m, facing %s, road %s, try %d; %d pads; design setup %d ms" % [st["id"], c.x, c.y, y, ["+z", "+x", "-z", "-x"][int(st["rot"])], st["road"], int(st["try"]), (st["pads"] as PackedFloat64Array).size() / 8, d.setup_ms])
	for q: Dictionary in st["parts"]:
		print("       %s %s seed %d at (%.2f, %.2f) turn %d" % [q["id"], q["type"], int(q["seed"]), (q["pos"] as Vector2).x, (q["pos"] as Vector2).y, int(q["rot"])])
	print("       door (%.2f, %.2f), gateway (%.2f, %.2f), track ends on the road at (%.2f, %.2f), yard %s" % [(st["door"] as Vector2).x, (st["door"] as Vector2).y, (st["gate"] as Vector2).x, (st["gate"] as Vector2).y, (st["track"] as PackedVector2Array)[-1].x, (st["track"] as PackedVector2Array)[-1].y, Rect2(c - (st["half"] as Vector2), (st["half"] as Vector2) * 2.0)])
	var t0 := Time.get_ticks_usec()
	var d2 := RegionDesign.new()
	d2.setup(vw.landscape, rg.seed_val, d.plan, rg.use_native)
	var again_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var t1 := Time.get_ticks_usec()
	RegionSites.plan(d2)
	var plan_ms := (Time.get_ticks_usec() - t1) / 1000.0
	_ok(RegionSites.digest(d2) == RegionSites.digest(d), "the same seed and plan give the same sites (digest %s; a second design %.0f ms, its site plan %.1f ms)" % [RegionSites.digest(d), again_ms, plan_ms])
	var d3 := RegionDesign.new()
	d3.setup(vw.landscape, rg.seed_val + 1, RegionDesign.make_plan(rg.seed_val + 1), rg.use_native)
	var other := "none" if d3.sites.is_empty() else "(%.1f, %.1f)" % [(d3.sites[0]["pos"] as Vector2).x, (d3.sites[0]["pos"] as Vector2).y]
	_ok(RegionSites.digest(d3) != RegionSites.digest(d), "another seed places it elsewhere (seed %d: %s)" % [rg.seed_val + 1, other])
	# A seed whose page (1, 0) has no spot that passes: what the search costs when it fails.
	var d4 := RegionDesign.new()
	d4.setup(vw.landscape, 3, RegionDesign.make_plan(3), rg.use_native)
	var why := {}
	var t4 := Time.get_ticks_usec()
	var s4 := RegionSites.farmstead(d4, RegionSites.FARM_PAGE, why)
	print("     seed 3: %s after %.0f ms of search %s" % ["no farmstead" if s4.is_empty() else "a farmstead at %s" % s4["pos"], (Time.get_ticks_usec() - t4) / 1000.0, str(why)])
	d3 = null
	d4 = null
	var pads: PackedFloat64Array = st["pads"]
	var allowed := 0
	for p in range(0, pads.size(), 8):
		if RegionSites.pad_allowed(d, pads, p):
			allowed += 1
	var types: Array = (st["parts"] as Array).map(func(q: Dictionary) -> String: return String(q["type"]))
	_ok(RegionGrid.page_at(c.x, c.y) == RegionSites.FARM_PAGE and allowed == pads.size() / 8 and "cottage" in types and "longhouse" in types and (st["hedge"] as PackedVector2Array).size() > 60 and (st["posts"] as PackedVector2Array).size() == 2 and (st["track"] as PackedVector2Array).size() >= 2,
		"on page %s, all %d pads allowed; parts %s; %d hedge cells, a gateway between 2 posts, a track of %.1f m to the road" % [RegionGrid.page_at(c.x, c.y), pads.size() / 8, str(types), (st["hedge"] as PackedVector2Array).size(), _track_len(st)])
	# ---- 2 pages under the site
	var touched: Array[Vector2i] = []
	for p: Vector2i in rg.open_pages:
		var r := RegionGrid.page_rect(p)
		if not RegionPageField.pads_in(pads, r.position.x, r.position.y, r.end.x, r.end.y).is_empty():
			touched.append(p)
	var built := {}
	for p in touched:
		built[p] = _page(d, p, true)
	var fa: RegionPageField = built[RegionGrid.page_at(c.x, c.y)]
	if fa.native != null and RegionPageField.kernel_pads_ok():
		var bad := 0
		for p in touched:
			var g := _page(d, p, false)
			if g.digest() != (built[p] as RegionPageField).digest():
				bad += 1
		_ok(bad == 0, "the kernel cuts the site's pads as the GDScript does: %d page(s) %s built both ways, %d differ (page %s digest %s)" % [touched.size(), str(touched), bad, RegionGrid.page_at(c.x, c.y), fa.digest()])
	else:
		print("skip native pad parity: no RegionKernel.cells_padded in this library")
	var strip_cells := 0
	var strips := 0
	for p in touched:
		var f: RegionPageField = built[p]
		for side in SIDES:
			if not (p + side) in rg.open_pages and (p + side) != Vector2i.ZERO:
				continue
			var lone := RegionPageField.new()
			lone.setup_page(d, p, rg.seed_val, rg.use_native)
			lone.high_priority = true
			var ls: Array = lone.border_strip(side)
			var own: Array = RegionPager._strip_of(f, side)
			strips += 1
			for k in (ls[0] as PackedInt32Array).size():
				if (ls[0] as PackedInt32Array)[k] != (own[0] as PackedInt32Array)[k]:
					strip_cells += 1
	_ok(strip_cells == 0 and strips >= 8, "border cells of the site's page(s): %d differ in %d strips" % [strip_cells, strips])
	var alone := ValleyLandscapeBuilder.new()
	alone.prepare(rg.seed_val, vw.landscape.biome_id, true)
	_ok(alone.voxel_field != null and bel.digest() == alone.voxel_field.digest(), "Belorgard's field digest with the region and the site on equals Belorgard built alone (%s)" % bel.digest())
	alone = null
	# ---- 3 level ground
	var off := 0
	var worst := 0.0
	var lines: Array[String] = []
	for cp: Array in RegionSites.check_points(st):
		var v: Vector2 = cp[1]
		var h := fa.height_at(v.x, v.y) if RegionGrid.page_at(v.x, v.y) == RegionGrid.page_at(c.x, c.y) else (built[RegionGrid.page_at(v.x, v.y)] as RegionPageField).height_at(v.x, v.y)
		worst = maxf(worst, absf(h - y))
		if absf(h - y) > 0.001:
			off += 1
			lines.append("%s %.2f" % [cp[0], h])
	_ok(off == 0, "nothing floats or sinks: the ground at %d corners, the door and the gateway is the yard's level %.2f m (%d off, worst %.2f m) %s" % [RegionSites.check_points(st).size(), y, off, worst, str(lines)])
	var trk := _track_profile(st, built)
	_ok(float(trk[0]) <= 0.26 and float(trk[1]) <= RegionSites.TRACK_GRADE + 0.05 and int(trk[2]) == 0, "the track: largest step %.2f m, mean grade %.1f %%, %d places too steep to walk (road bed %.2f m to the yard %.2f m over %.1f m)" % [trk[0], float(trk[1]) * 100.0, trk[2], trk[3], y, _track_len(st)])
	_design_vs_field(d, st, built)
	# ---- 4 streamed
	await _streamed(vw, st)
	await _slow(vw, st)
	OS.remove_logger(counter)
	_ok(counter.n == 0, "no error was printed (%d; first: %s)" % [counter.n, counter.first])
	print("REGION SITES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	vw.queue_free()
	await process_frame
	await process_frame
	quit(0 if fails == 0 else 1)


func _page(d: RegionDesign, p: Vector2i, native_pads: bool) -> RegionPageField:
	var f := RegionPageField.new()
	f.setup_page(d, p, rg.seed_val, rg.use_native)
	f.native_pads = native_pads
	f.high_priority = true
	for side in SIDES:
		var q := p + side
		if q == Vector2i.ZERO:
			f.border[side] = RegionPager._strip_of(bel, -side)
		elif q in rg.open_pages:
			var nf := RegionPageField.new()
			nf.setup_page(d, q, rg.seed_val, rg.use_native)
			nf.high_priority = true
			f.border[side] = nf.border_strip(-side)
	RegionPager.close_corners(f.border)
	f.build_page()
	return f


## Off a built page the world answers from the design (ValleyWorld.terrain_y_at, RegionPager.ground_y): over the site
## it must agree with the built field as the field levels the pads (PADS.md section 9). Points off the cell lattice:
## the yard, its apron, the track and 1 m either side of it, and a ring 2 to 10 m past the apron. "before" is the
## design's own height (RegionDesign.design_height, what sample_height answered before), "after" sample_height.
func _design_vs_field(d: RegionDesign, st: Dictionary, built: Dictionary) -> void:
	var c: Vector2 = st["pos"]
	var hf: Vector2 = st["half"]
	var groups := {"yard": [], "apron": [], "track": [], "ring": []}
	var k := 0
	var x := c.x - hf.x - 14.0 + 0.37
	while x < c.x + hf.x + 14.0:
		var z := c.y - hf.y - 14.0 + 0.61
		while z < c.y + hf.y + 14.0:
			var ox := maxf(absf(x - c.x) - hf.x, 0.0)
			var oz := maxf(absf(z - c.y) - hf.y, 0.0)
			var dd := sqrt(ox * ox + oz * oz)
			if dd == 0.0 and absf(x - c.x) < hf.x - 0.5 and absf(z - c.y) < hf.y - 0.5:
				groups["yard"].append(Vector2(x, z))
			elif dd > 0.5 and dd < RegionSites.FARM_APRON:
				groups["apron"].append(Vector2(x, z))
			elif dd > RegionSites.FARM_APRON + 2.0 and dd < RegionSites.FARM_APRON + 10.0:
				groups["ring"].append(Vector2(x, z))
			z += 1.13
		x += 1.07
	var tr: PackedVector2Array = st["track"]
	var front := RegionSites.SitePlan.turn(int(st["rot"]), Vector2(0.0, 1.0))
	var side := Vector2(front.y, -front.x)
	for q in range(1, tr.size()):
		for s in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			groups["track"].append(tr[q] + side * s + front * 0.13)
	var yard_mat := 0
	var yard_n := 0
	var all_before := 0.0
	var all_after := 0.0
	var n_all := 0
	var worst_after := 0.0
	var yard_worst := 0.0
	for g: String in ["yard", "apron", "track", "ring"]:
		var sb := 0.0
		var sa := 0.0
		var wb := 0.0
		var wa := 0.0
		var n := 0
		for v: Vector2 in groups[g]:
			var f: RegionPageField = built.get(RegionGrid.page_at(v.x, v.y))
			if f == null:
				continue
			var fh := f.height_at(v.x, v.y)
			var eb := absf(d.design_height(v.x, v.y) - fh)
			var ea := absf(d.sample_height(v.x, v.y) - fh)
			sb += eb
			sa += ea
			wb = maxf(wb, eb)
			wa = maxf(wa, ea)
			n += 1
			if g == "yard":
				yard_n += 1
				if d.pads_mat(v.x, v.y) == f.mat_at(v.x, v.y):
					yard_mat += 1
		all_before += sb
		all_after += sa
		n_all += n
		worst_after = maxf(worst_after, wa)
		if g == "yard":
			yard_worst = wa
		print("     design against the built field, %s (%d points): before mean %.3f m, worst %.3f m; after mean %.3f m, worst %.3f m" % [g, n, sb / maxf(n, 1), wb, sa / maxf(n, 1), wa])
	_ok(yard_worst < 0.01 and worst_after <= 0.78 and yard_mat == yard_n,
		"off a built page the design levels the site's pads: on the yard %.3f m off at worst, everywhere round it %.3f m (CALLERS.md's 0.78 m), mean %.3f m (was %.3f); the yard's material %d of %d points" % [yard_worst, worst_after, all_after / maxf(n_all, 1), all_before / maxf(n_all, 1), yard_mat, yard_n])


static func _track_len(st: Dictionary) -> float:
	var t: PackedVector2Array = st["track"]
	return t[0].distance_to(t[t.size() - 1])


## Along the track every 0.25 m: [largest step between neighbours (m), mean grade, places where the ground within
## 0.5 m rises more than 1 m (VoxelTerrainField's walkable rule), road bed height].
func _track_profile(st: Dictionary, built: Dictionary) -> Array:
	var t: PackedVector2Array = st["track"]
	var a := t[t.size() - 1]
	var b: Vector2 = st["pos"]
	var n := int(a.distance_to(t[0]) / 0.25)
	var prev := NAN
	var step := 0.0
	var steep := 0
	var first := NAN
	for k in n + 1:
		var v := a.lerp(t[0], float(k) / float(n))
		var f: RegionPageField = built.get(RegionGrid.page_at(v.x, v.y))
		if f == null:
			continue
		var h := f.height_at(v.x, v.y)
		if is_nan(first):
			first = h
		if not is_nan(prev):
			step = maxf(step, absf(h - prev))
		prev = h
		var hr := f.height_range(v.x, v.y, 0.5, 0.5)
		if hr.y - hr.x > 1.0:
			steep += 1
	return [step, absf(prev - first) / maxf(a.distance_to(t[0]), 0.1), steep, first, b]


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


static func _name(hit: Dictionary) -> String:
	return String((hit["collider"] as Node).name) if not hit.is_empty() else ""


func _streamed(vw: ValleyWorld, st: Dictionary) -> void:
	var c: Vector2 = st["pos"]
	var y := float(st["y"])
	var at := [Vector3(c.x, y + 2.0, c.y)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	var owner := rg.block_at(c.x, c.y)
	var before := _count_nodes(rg)
	var body_name := "SiteCollision_%s" % String(st["id"])
	# Arrivals on the site before its block is in (a load, a teleport): one in front of the house door, one in the yard
	# by the gateway, one at a yard corner bound for a place under the ground. Each must be held over the yard's level,
	# then set down standing on the yard, in nothing solid.
	var door0: Vector2 = st["door"]
	var hp0: Vector2 = (st["parts"] as Array)[0]["pos"]
	var front0 := RegionSites.SitePlan.turn(int(st["rot"]), Vector2(0.0, 1.0))
	var places: Array[Vector3] = [Vector3(door0.x, y, door0.y) + Vector3((door0 - hp0).normalized().x, 0.0, (door0 - hp0).normalized().y) * 1.0,
		Vector3(c.x + front0.x * 6.0, y, c.y + front0.y * 6.0),
		Vector3(c.x - (st["half"] as Vector2).x + 2.0, y - 3.0, c.y - (st["half"] as Vector2).y + 2.0)]
	var arrivals: Array[CharacterBody3D] = []
	var held_at: Array[String] = []
	var all_held := owner.state != RegionPager.LIVE
	for k in places.size():
		var cb := CharacterBody3D.new()
		cb.name = "SiteArrival%d" % k
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.8
		cs.shape = cap
		cs.position.y = 0.9
		cb.add_child(cs)
		vw.add_child(cb)
		arrivals.append(cb)
		var r: Dictionary = vw.arrive(cb, places[k])
		all_held = all_held and bool(r["held"]) and vw.is_held(cb)
		held_at.append("%.2f" % (r["at"] as Vector3).y)
	_ok(all_held and absf(float(held_at[0]) - (y + ValleyWorld.ARRIVAL_LIFT)) < 0.01 and absf(float(held_at[2]) - (y + ValleyWorld.ARRIVAL_LIFT)) < 0.01,
		"arrivals on the site before its block is in are held over the yard's level %.2f m (held at %s)" % [y, str(held_at)])
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 600000 and owner.state != RegionPager.LIVE:
		await process_frame
	var t_wait := Time.get_ticks_msec()
	hold_base_ms = t_wait - t
	# The site follows its block once its prefabs have grown: the longhouse takes 5 s here on a quiet box and 11-14 s
	# on a busy one, so the wait runs to the site's commit (at most two minutes), then 10 s for the set-down.
	var srun: RegionPager.SiteRun = owner.runs[0] if not owner.runs.is_empty() else null
	while srun != null and srun.state != RegionPager.LIVE and Time.get_ticks_msec() - t_wait < 120000:
		await process_frame
	var t_site_live := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_site_live < 10000 and arrivals.any(func(cb: CharacterBody3D) -> bool: return vw.is_held(cb)):
		await physics_frame
	await physics_frame
	var space0 := vw.get_world_3d().direct_space_state
	var bad: Array[String] = []
	for k in arrivals.size():
		var cb := arrivals[k]
		var p := cb.global_position
		var qp := PhysicsShapeQueryParameters3D.new()
		qp.shape = (cb.get_child(0) as CollisionShape3D).shape
		qp.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.9 + 0.02, 0.0))
		qp.collision_mask = 1
		qp.exclude = [cb.get_rid()]
		var inside: Array[String] = []
		for hit: Dictionary in space0.intersect_shape(qp, 8):
			inside.append(String((hit["collider"] as Node).name))
		var under := _ray(space0, p + Vector3(0.0, 0.5, 0.0), p + Vector3(0.0, -2.0, 0.0))
		var on_yard := not under.is_empty() and _name(under).begins_with("Ground_") and absf((under["position"] as Vector3).y - y) < 0.01
		if vw.is_held(cb) or absf(p.y - (y + ValleyWorld.ARRIVAL_LIFT)) > 0.02 or not inside.is_empty() or not on_yard:
			bad.append("%s at %s: held %s, in %s, under it %s" % [cb.name, p, vw.is_held(cb), str(inside), _name(under)])
	_ok(bad.is_empty(), "the arrivals are set down %d ms after the block is live (%d ms after its site), standing on the yard (%.2f m) in nothing solid: %s" % [Time.get_ticks_msec() - t_wait, Time.get_ticks_msec() - t_site_live, y + ValleyWorld.ARRIVAL_LIFT, str(bad) if not bad.is_empty() else "all %d" % arrivals.size()])
	for cb in arrivals:
		cb.queue_free()
	# Every block the site's pads reach, live as well (the ground under its hedge and track).
	var reach: Array = rg._all_blocks.filter(func(b: RegionPager.Block) -> bool: return b.rect.grow(2.0).intersects(Rect2(c - (st["half"] as Vector2) - Vector2(45, 45), (st["half"] as Vector2) * 2.0 + Vector2(90, 90))))
	while Time.get_ticks_msec() - t < 600000 and reach.any(func(b: RegionPager.Block) -> bool: return b.state != RegionPager.LIVE):
		await process_frame
	while Time.get_ticks_msec() - t < 600000 and (owner.runs[0] as RegionPager.SiteRun).state != RegionPager.LIVE:
		await process_frame
	_ok(owner.state == RegionPager.LIVE, "the farmstead's block %s %s is live after %d ms (%d blocks round it)" % [owner.page.id, owner.at, Time.get_ticks_msec() - t, reach.size()])
	await physics_frame
	await physics_frame
	var space := vw.get_world_3d().direct_space_state
	var body := rg.get_node_or_null(NodePath(body_name))
	var house: Dictionary = (st["parts"] as Array)[0]
	var hp: Vector2 = house["pos"]
	var roof := _ray(space, Vector3(hp.x + 0.13, y + 30.0, hp.y + 0.07), Vector3(hp.x + 0.13, y - 5.0, hp.y + 0.07))
	var door: Vector2 = st["door"]
	var out_dir := (door - hp).normalized()
	var step_out := door + out_dir * 1.0
	var ground := _ray(space, Vector3(step_out.x, y + 5.0, step_out.y), Vector3(step_out.x, y - 5.0, step_out.y))
	var wall := _ray(space, Vector3(step_out.x, y + 1.2, step_out.y), Vector3(hp.x, y + 1.2, hp.y))
	_ok(body != null and _name(roof) == body_name and (roof["position"] as Vector3).y > y + 3.0 and _name(ground).begins_with("Ground_") and absf((ground["position"] as Vector3).y - y) < 0.05 and _name(wall) == body_name,
		"collision while live: the house's roof at %.2f m, the ground at its door at %.2f m (%s), its front wall stops a walker (%s)" % [(roof.get("position", Vector3.ZERO) as Vector3).y, (ground.get("position", Vector3.ZERO) as Vector3).y, _name(ground), _name(wall)])
	# The hedge: a ray along the ground across it, from outside to inside, at knee height.
	var front := RegionSites.SitePlan.turn(int(st["rot"]), Vector2(0.0, 1.0))
	var side := RegionSites.SitePlan.turn(int(st["rot"]), Vector2(1.0, 0.0))
	var hx := c + side * 8.0
	var across := _ray(space, Vector3(hx.x + front.x * 12.0, y + 0.5, hx.y + front.y * 12.0), Vector3(hx.x + front.x * 6.0, y + 0.5, hx.y + front.y * 6.0))
	_ok(_name(across) == body_name, "the hedge stops a walker at knee height (%s)" % _name(across))
	# A rider's way in: from the road along the track, through the gateway, to the house door. A box the size of a
	# horse (1 m wide, 1.4 m tall from 0.35 m over the ground, 2.4 m long) meets nothing solid but the ground.
	var way: Array[Vector2] = []
	var tr: PackedVector2Array = st["track"]
	for k in range(tr.size() - 1, -1, -1):
		way.append(tr[k])
	way.append(c + front * 3.0)
	way.append(door + out_dir * 2.0)
	var blocked: Array[String] = []
	var horse := BoxShape3D.new()
	horse.size = Vector3(1.0, 1.4, 2.4)
	var foot_steps := 0
	var max_step := 0.0
	var prev_h := NAN
	for k in way.size() - 1:
		var a := way[k]
		var b := way[k + 1]
		var dir := (b - a)
		var n := maxi(int(dir.length() / 0.5), 1)
		for q in n:
			var p := a.lerp(b, float(q) / float(n))
			var g := _ray(space, Vector3(p.x, y + 20.0, p.y), Vector3(p.x, y - 20.0, p.y))
			if g.is_empty() or not _name(g).begins_with("Ground_"):
				blocked.append("no ground at (%.1f, %.1f): %s" % [p.x, p.y, _name(g)])
				continue
			var gy := (g["position"] as Vector3).y
			if not is_nan(prev_h):
				max_step = maxf(max_step, absf(gy - prev_h))
			prev_h = gy
			foot_steps += 1
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = horse
			qp.collision_mask = 1
			var fwd := Vector3(dir.x, 0.0, dir.y).normalized()
			qp.transform = Transform3D(Basis(fwd.cross(Vector3.UP), Vector3.UP, -fwd), Vector3(p.x, gy + 0.35 + 0.7 + 0.01, p.y))
			for hit: Dictionary in space.intersect_shape(qp, 8):
				var nm := String((hit["collider"] as Node).name)
				if not nm.begins_with("Ground_"):
					blocked.append("%s at (%.1f, %.1f)" % [nm, p.x, p.y])
	_ok(blocked.is_empty() and max_step <= 0.26, "reachable on foot and on horseback: %d places from the road through the gateway to the door, largest step %.2f m, %d blocked %s" % [foot_steps, max_step, blocked.size(), str(blocked.slice(0, 4))])
	# No flora in the yard: no tree or undergrowth box stands inside it.
	var yard := Rect2(c - (st["half"] as Vector2), (st["half"] as Vector2) * 2.0)
	var flora_in := 0
	for b2: RegionPager.Block in reach:
		for body2 in b2.bodies:
			if not String(body2.name).begins_with("Flora_"):
				continue
			for o in body2.get_shape_owners():
				var p3 := body2.shape_owner_get_transform(o).origin
				if yard.has_point(Vector2(p3.x, p3.z)):
					flora_in += 1
	_ok(flora_in == 0, "no tree, thicket or rock stands in the yard (%d flora boxes inside it)" % flora_in)
	# Let go: the block goes, and its site with it.
	at[0] = Vector3(1.0e6, 5, 0)
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 600000 and (int(rg.stats["blocks_live"]) > 0 or owner.state != RegionPager.IDLE):
		await process_frame
	await physics_frame
	await physics_frame
	var roof2 := _ray(space, Vector3(hp.x + 0.13, y + 30.0, hp.y + 0.07), Vector3(hp.x + 0.13, y - 5.0, hp.y + 0.07))
	_ok(owner.state == RegionPager.IDLE and rg.get_node_or_null(NodePath(body_name)) == null and _name(roof2) != body_name, "let go: the block is idle, the site's body is gone; a ray at the roof meets %s (the fence of a block that is not live)" % _name(roof2))
	# ... and comes back whole (the site follows its block as soon as its task is done).
	at[0] = Vector3(c.x, y + 2.0, c.y)
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 600000 and (owner.runs[0] as RegionPager.SiteRun).state != RegionPager.LIVE:
		await process_frame
	await physics_frame
	await physics_frame
	var n_bodies := 0
	for ch in rg.get_children():
		if String(ch.name) == "SiteCollision_%s" % String(st["id"]):      # other sites near (settlements, entrances) count apart
			n_bodies += 1
	var roof3 := _ray(space, Vector3(hp.x + 0.13, y + 30.0, hp.y + 0.07), Vector3(hp.x + 0.13, y - 5.0, hp.y + 0.07))
	_ok(n_bodies == 1 and _name(roof3) == body_name, "loaded again: %d site body, the roof is back (%s)" % [n_bodies, _name(roof3)])
	var sm: Array = rg.stats.get("site_ms", [])
	var su: Array = rg.stats.get("site_step_us", [])
	print("     costs: site built on the worker in %s ms (prefabs grown or read: %s; raw surfaces decoded: %s); main-thread steps for it: %d, %s us (node, body: %s); its collision in %d steps of %d triangles, %d us at most, %d us in all; worst step of the whole run %d us (%s)" % [str(sm), str(rg.sites_kit.grow_ms), str(rg.sites_kit.decode_ms), su.size(), str(su), str(rg.stats.get("site_step_parts_us", [])),
		(rg.stats.get("site_shape_us", []) as Array).size(), RegionSites.SHAPE_TRIS, (rg.stats.get("site_shape_us", [0]) as Array).max(), (rg.stats.get("site_shape_us", []) as Array).reduce(func(a: int, b: int) -> int: return a + b, 0), int(rg.stats["commit_us_max"]), rg.stats["step_max"]])
	at[0] = Vector3(1.0e6, 5, 0)
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 600000 and (int(rg.stats["blocks_live"]) > 0 or rg._all_blocks.any(func(b: RegionPager.Block) -> bool: return b.state != RegionPager.IDLE)):
		await process_frame
	await process_frame
	await process_frame
	_ok(_count_nodes(rg) == before, "let go twice: the pager holds %d nodes, %d before the farmstead first came" % [_count_nodes(rg), before])


static func _count_nodes(n: Node) -> int:
	var k := 1
	for ch in n.get_children():
		k += _count_nodes(ch)
	return k


## Prefabs slowed (every growth 6 s longer, so the farmstead's five wait some 18 s with two growing at a time), two
## focus points (two players): an arrival in the farmstead's block but off the site is set down as soon as the block's
## ground is in, never waiting on a building; one on the site is held until the site is live, then set down in
## nothing solid; the site comes later on its own, without an error.
func _slow(vw: ValleyWorld, st: Dictionary) -> void:
	const DELAY := 6000
	var c: Vector2 = st["pos"]
	var y := float(st["y"])
	var owner := rg.block_at(c.x, c.y)
	var run: RegionPager.SiteRun = owner.runs[0]
	rg.sites_kit = RegionSites.new()
	rg.sites_kit.grow_delay_ms = DELAY
	rg._key_state = {}
	rg._key_t0 = {}
	# Off the site: the point of the block nearest its centre on a 16 m grid, 8 m clear of the site, dry and level.
	var off := Vector2.INF
	var bc := owner.rect.get_center()
	for j in range(1, 8):
		for i in range(1, 8):
			var q := owner.rect.position + Vector2(i, j) * 16.0
			if run.rect.grow(8.0).has_point(q) or rg.design._query_river_info(q.x, q.y).x < 15.0 or rg.design._query_road_info(q.x, q.y).x < 4.0:
				continue
			if off == Vector2.INF or q.distance_to(bc) < off.distance_to(bc):
				off = q
	var door: Vector2 = st["door"]
	var hp: Vector2 = (st["parts"] as Array)[0]["pos"]
	var on := door + (door - hp).normalized() * 1.0
	var other := Vector3(-700.0, 30.0, 300.0)              # a second player far off on another page
	rg.focus_fn = func() -> Array[Vector3]: return [Vector3(off.x, y, off.y), other]
	var bodies: Array[CharacterBody3D] = []
	for k in 2:
		var cb := CharacterBody3D.new()
		cb.name = "SlowArrival%d" % k
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.35
		cap.height = 1.8
		cs.shape = cap
		cs.position.y = 0.9
		cb.add_child(cs)
		vw.add_child(cb)
		bodies.append(cb)
	var t0 := Time.get_ticks_msec()
	var r0: Dictionary = vw.arrive(bodies[0], Vector3(off.x, rg.design.design_height(off.x, off.y) + 1.0, off.y))
	var r1: Dictionary = vw.arrive(bodies[1], Vector3(on.x, y, on.y))
	var t_off := -1
	var t_block := -1
	var t_site := -1
	var t_on := -1
	var on_before_site := false
	while Time.get_ticks_msec() - t0 < 300000 and (t_on < 0 or t_site < 0):
		await physics_frame
		var t := Time.get_ticks_msec() - t0
		if t_off < 0 and not vw.is_held(bodies[0]):
			t_off = t
		if t_block < 0 and owner.state == RegionPager.LIVE:
			t_block = t
		if t_site < 0 and run.state == RegionPager.LIVE:
			t_site = t
		if t_on < 0 and not vw.is_held(bodies[1]):
			t_on = t
			on_before_site = run.state != RegionPager.LIVE
	await physics_frame
	await physics_frame
	var space := vw.get_world_3d().direct_space_state
	var p := bodies[1].global_position
	var qp := PhysicsShapeQueryParameters3D.new()
	qp.shape = (bodies[1].get_child(0) as CollisionShape3D).shape
	qp.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.9 + 0.02, 0.0))
	qp.collision_mask = 1
	qp.exclude = [bodies[1].get_rid()]
	var inside: Array[String] = []
	for hit: Dictionary in space.intersect_shape(qp, 8):
		inside.append(String((hit["collider"] as Node).name))
	print("     slowed prefabs (+%d ms each): held off the site %d ms, its block live at %d ms, the site live at %d ms, held on the site %d ms; the first hold (nothing slowed) was %d ms; prefabs %s" % [DELAY, t_off, t_block, t_site, t_on, hold_base_ms, str(rg.sites_kit.grow_ms)])
	_ok(bool(r0["held"]) and t_off >= 0 and t_block >= 0 and t_off <= t_block + 100 and t_block < t_site and t_off <= hold_base_ms * 3 / 2 + 2000,
		"with every prefab growth %d ms slower, the arrival off the site is set down when its block is live (%d ms, the block %d ms; the usual hold %d ms), long before the site (%d ms): no wait on any building" % [DELAY, t_off, t_block, hold_base_ms, t_site])
	_ok(bool(r1["held"]) and t_site >= DELAY and t_on >= t_site and not on_before_site and inside.is_empty(),
		"the arrival on the site is held until the site is live (%d ms), then set down in nothing solid (%s)" % [t_site, str(inside)])
	# The farmstead's own fence (cloud F's settlements in other live blocks may still be on their way, theirs up).
	var fences := 0
	for ch in rg.get_children():
		if String(ch.name).begins_with("SiteFence") and ch == run.fence:
			fences += 1
	fences += 1 if run.fence != null else 0
	_ok(fences == 0 and rg.get_node_or_null(NodePath("SiteCollision_%s" % String(st["id"]))) != null, "the site came on its own after its block (%d fence(s) left, its body in)" % fences)
	for cb in bodies:
		cb.queue_free()
	rg.focus_fn = func() -> Array[Vector3]: return [Vector3(1.0e6, 5, 0)]
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 120000 and (int(rg.stats["blocks_live"]) > 0 or rg._all_blocks.any(func(b: RegionPager.Block) -> bool: return b.state != RegionPager.IDLE)):
		await process_frame
