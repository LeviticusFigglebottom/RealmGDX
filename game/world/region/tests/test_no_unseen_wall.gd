extends SceneTree
## Nobody stops before air (QA's audit 8: a rider stood half a minute on the open road before a quarter that was not built yet, for a
## solid box lay over the whole of it, 74 x 55 m and unseen). In every settlement of several countries:
##   U1 with a builder who never comes, a horse goes along every road into the place, along its streets and through its gates, and
##      meets nothing (planted: the one box over a quarter, as it was);
##   U2 at the fastest horse's gallop, also with every job four times as long, she never waits for more than the ground; how long that was;
##   U3 a house still to come does bar the way, where its silhouette is, once a body is near; and never round one who stands there;
##   U4 a house does not come round a body: it waits till he is out (planted: nobody tells the pager of him), and what is built and
##      not yet seen is not felt.
## godot --headless --path game --script res://world/region/tests/test_no_unseen_wall.gd [-- seeds=1,2,3]

const GALLOP := 18.1                  # the fastest horse on a road
const OUT_M := 380.0                  # the ride begins so far before the place
const STEP_M := 3.0

var fails := 0
var gallop_only := false               # only=gallop: U2 by itself, to measure
var pages := 0                          # pages=: page fields at once (RegionPager.pages_at_once), to compare
var lead := -1.0                       # lead=: another order of loading (RegionPager.lead_s), to compare


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _wait(done: Callable, ms: int) -> bool:
	var t0 := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - t0 < ms:
		await process_frame
	return done.call()


## What of the pager's own bars a horse at `p` going `along`: "" nothing, "site" a house that is not there, "ground" ground that is not.
static func _bar(rg: RegionPager, p: Vector2, along: Vector2) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.6, 1.5, 1.1)
	q.shape = bx
	q.collision_mask = 1
	q.transform = Transform3D(Basis(Vector3(along.x, 0, along.y), Vector3.UP, Vector3(-along.y, 0, along.x)), Vector3(p.x, rg.ground_y(p.x, p.y) + 1.35, p.y))
	var out := ""
	for hit: Dictionary in rg.get_world_3d().direct_space_state.intersect_shape(q, 16):
		var n := String((hit["collider"] as Node).name)
		for run0 in rg.site_runs:                          # (by the body, not its name: the second of a name is given another)
			if run0.fence == hit["collider"]:
				return "site"
		if n.begins_with("SiteCollision_"):
			for run in rg.site_runs:
				if n == "SiteCollision_%s" % String(run.st["id"]) and run.state != RegionPager.LIVE:
					return "site"
		for b in rg._near_blocks:
			if b.fence == hit["collider"]:
				out = "ground"
	return out


## The ways of a place: [name, points]: the last OUT_M of each road to it, and its streets.
static func _ways(d: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	var c: Vector2 = rec["pos"]
	for rd: Dictionary in d.plan.get("roads", []):
		var pts: PackedVector2Array = rd["points"]
		var L := SettlementPlanner.poly_len(pts)
		var best := INF
		var at := 0.0
		for i in int(L / 5.0) + 1:
			var m := (SettlementPlanner.poly_at(pts, float(i) * 5.0)[0] as Vector2).distance_to(c)
			if m < best:
				best = m
				at = float(i) * 5.0
		if best < 120.0:
			var part := PackedVector2Array()
			var k := maxf(0.0, at - OUT_M)
			while k <= minf(L, at + 60.0):
				part.append(SettlementPlanner.poly_at(pts, k)[0])
				k += STEP_M
			if part.size() > 2:
				out.append([String(rd["id"]), part])
	for i2 in (rec["streets"] as Array).size():
		var st: Dictionary = rec["streets"][i2]
		if int(st.get("level", 1)) == 0 and (st["points"] as PackedVector2Array).size() > 1:
			out.append(["street %d" % i2, st["points"]])
	return out


static func _outside(p: Vector2) -> bool:
	return maxf(absf(p.x), absf(p.y)) > RegionDesign.HALF_B + 2.0


func _run() -> void:
	var seeds := [1, 2, 3]
	var ridden := 99
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.get_slice("=", 1).split(",")).map(func(s: String) -> int: return int(s))
		elif a == "only=gallop":
			gallop_only = true
		elif a.begins_with("lead="):
			lead = float(a.get_slice("=", 1))
		elif a.begins_with("pages="):
			pages = int(a.get_slice("=", 1))
		elif a.begins_with("ridden="):
			ridden = int(a.get_slice("=", 1))
	for sd: int in seeds:
		await _country(sd, sd == seeds[0], ridden)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _country(sd: int, first: bool, ridden: int) -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"seed": sd, "region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null and rg.bodies_fn.is_valid(), "seed %d: a country opened, and the pager knows where the players are" % sd)
	if rg == null:
		vw.queue_free()
		return
	var d := rg.design
	var at := [Vector3(1.0e6, 5, 0)]
	var one := func() -> Array[Vector3]: return [at[0]]
	rg.focus_fn = one
	rg.bodies_fn = one
	if pages > 0:
		rg.pages_at_once = pages
	if lead >= 0.0:
		rg.lead_s = lead
	rg.site_jobs = 0
	var met := 0
	var planted := 0
	var felt := 0
	var places := 0
	var where := ""
	for rec: Dictionary in ([] if gallop_only else d.settlement_recs):
		places += 1
		for w: Array in _ways(d, rec):
			var pts: PackedVector2Array = w[1]
			var L := SettlementPlanner.poly_len(pts)
			var k := 0.0
			while k <= L:
				var pa: Array = SettlementPlanner.poly_at(pts, k)
				var p: Vector2 = pa[0]
				k += STEP_M
				if not _outside(p):
					continue
				var jumped: bool = (at[0] as Vector3).distance_to(Vector3(p.x, 5, p.y)) > 20.0
				at[0] = Vector3(p.x, rg.ground_y(p.x, p.y), p.y)
				if not rg.ground_live(p.x, p.y):
					await _wait(func() -> bool: return rg.ground_live(p.x, p.y), 120000)
					jumped = true
				for _f in 9 if jumped else 5:                # the houses' bars are set every fourth frame
					await process_frame
				await physics_frame
				felt += 1
				if _bar(rg, p, pa[1]) == "site":
					met += 1
					if where == "":
						where = "%s, %s at (%.0f, %.0f)" % [rec["hamlet_id"], w[0], p.x, p.y]
				if first and planted == 0 and felt % 4 == 0 and rg.site_runs.any(func(r: RegionPager.SiteRun) -> bool: return r.rect.has_point(p)):
					rg.one_fence = true
					await physics_frame
					await process_frame
					await physics_frame
					planted = 1 if _bar(rg, p, pa[1]) == "site" else 0
					rg.one_fence = false
					for run in rg.site_runs:
						if run.fence != null:
							run.fence.free()
							run.fence = null
							run.boxed.clear()
	_ok(gallop_only or felt > 100 and met == 0, "U1 seed %d: no builder at all, %d places, %d spots of their roads and streets: a wall that is not there %d times %s" % [sd, places, felt, met, where])
	if first and not gallop_only:
		_ok(planted == 1, "U1 planted, one box over the whole quarter: the street is barred")
		await _houses(rg, at)
	rg.site_jobs = RegionPager.SITE_JOBS
	await _gallop(rg, at, sd, ridden, 1.0)
	await _gallop(rg, at, sd, ridden, 4.0)
	at[0] = Vector3(1.0e6, 5, 0)
	vw.queue_free()
	await process_frame


static func _why(rg: RegionPager, p: Vector2) -> String:
	var b := rg.block_at(p.x, p.y)
	if b == null:
		return "no block"
	var at_work: Array = rg.pages.keys().filter(func(k: Vector2i) -> bool: return rg.pages[k].task >= 0)
	return "its page %s %s, begun %.1f s ago; pages at work %s; its block in state %d; blocks at work %d, houses growing %d; the last pages: %s" % [b.page.id, "ready" if b.page.ready else "not ready", (Time.get_ticks_msec() - b.page.t0) / 1000.0, at_work, b.state,
		rg._near_blocks.filter(func(x: RegionPager.Block) -> bool: return x.state == RegionPager.WORKING).size(), rg._grow.size(), " / ".join(rg.log_lines.filter(func(l: String) -> bool: return l.contains("field ready")).slice(-4).map(func(l: String) -> String: return l.left(60)))]


func _gallop(rg: RegionPager, at: Array, sd: int, ridden: int, slow: float) -> void:
	var longest := 0
	var longest_at := ""
	var met := 0
	var where := ""
	var waits := 0
	var rode := 0.0
	var whole := PackedFloat32Array()                      # how far before her each site turned whole
	rg.slow_x = slow
	for rec: Dictionary in rg.design.settlement_recs.slice(0, ridden):
		var way: Array = _ways(rg.design, rec)[0]
		var pts: PackedVector2Array = way[1]
		var L := SettlementPlanner.poly_len(pts)
		at[0] = Vector3(1.0e6, 5, 0)                        # she comes from far off: nothing stands yet
		await _wait(func() -> bool: return int(rg.stats["blocks_live"]) == 0, 60000)
		var k := 0.0
		while k < L and not _outside(SettlementPlanner.poly_at(pts, k)[0]):
			k += STEP_M
		var s: Vector2 = SettlementPlanner.poly_at(pts, k)[0]
		at[0] = Vector3(s.x, 5, s.y)
		await _wait(func() -> bool: return rg.ground_live(s.x, s.y), 120000)
		var last := Time.get_ticks_usec()
		var since := -1
		var told := false
		var owed: Array[RegionPager.SiteRun] = rg.site_runs.filter(func(r: RegionPager.SiteRun) -> bool: return r.state != RegionPager.LIVE)
		while k < L:
			await physics_frame
			var now := Time.get_ticks_usec()
			var on := minf(GALLOP * (now - last) / 1.0e6, 1.0)
			last = now
			var pa: Array = SettlementPlanner.poly_at(pts, minf(k + on + 1.2, L))
			var bar := _bar(rg, pa[0], pa[1]) if _outside(pa[0]) else ""
			if bar == "site":
				met += 1
				if where == "":
					where = "%s at (%.0f, %.0f)" % [rec["hamlet_id"], (pa[0] as Vector2).x, (pa[0] as Vector2).y]
			if bar == "ground":
				if since < 0:
					since = now
					waits += 1
				if now - since > 3000000 and not told:
					told = true
					print("     3 s without ground at (%.0f, %.0f): %s" % [(pa[0] as Vector2).x, (pa[0] as Vector2).y, _why(rg, pa[0])])
				if now - since > longest:
					longest = now - since
					longest_at = "%s, %s at (%.0f, %.0f)" % [rec["hamlet_id"], way[0], (pa[0] as Vector2).x, (pa[0] as Vector2).y]
				if now - since > 60000000:
					break
				continue
			since = -1
			told = false
			k += on
			rode += on
			var p: Vector2 = SettlementPlanner.poly_at(pts, k)[0]
			at[0] = Vector3(p.x, rg.ground_y(p.x, p.y), p.y)
			for i in range(owed.size() - 1, -1, -1):
				if owed[i].state == RegionPager.LIVE:
					whole.append(RegionGrid.rect_distance(owed[i].rect, p.x, p.y))
					owed.remove_at(i)
	rg.slow_x = 1.0
	whole.sort()
	print("     seed %d, lead %.0f s, %d pages at once, jobs %.0f times as long: %.0f m at %.1f m/s; ground came late %d times, the longest wait %.1f s %s; %d sites turned whole, %d of them nearer than %.0f m, the nearest %s" % [sd, rg.lead_s, rg.pages_at_once, slow, rode, GALLOP, waits, longest / 1.0e6,
		longest_at, whole.size(), Array(whole).filter(func(m: float) -> bool: return m < RegionPager.HOUSES_WHOLE_M).size(), RegionPager.HOUSES_WHOLE_M, "%.0f m" % whole[0] if not whole.is_empty() else "none"])
	_ok(rode > 300.0 and met == 0, "U2 seed %d, x%.0f: she met a wall that is not there %d times %s" % [sd, slow, met, where])
	_ok(longest < 60000000, "U2 seed %d, x%.0f: the ground came every time" % [sd, slow])


## U3 and U4 at the first house of the country that stands by itself.
func _houses(rg: RegionPager, at: Array) -> void:
	var run: RegionPager.SiteRun = null
	var k := -1
	for r in rg.site_runs:
		rg._know_own(r)
		for i in r.own.size():
			if k < 0 and not rg._way_through(r, i) and minf(r.own[i].size.x, r.own[i].size.y) > 4.0:
				run = r
				k = i
	_ok(k >= 0, "U3 a house to stand before")
	if k < 0:
		return
	var foot := run.own[k]
	var c := foot.get_center()
	var out := Vector2(foot.end.x + 6.0, c.y)
	var stand := func(p: Vector2) -> void: at[0] = Vector3(p.x, rg.ground_y(p.x, p.y), p.y)
	var barred := func() -> bool:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(c.x, rg.ground_y(c.x, c.y) + 60.0, c.y), Vector3(c.x, rg.ground_y(c.x, c.y) + 40.0, c.y), 1)
		ray.hit_from_inside = true
		var hit := rg.get_world_3d().direct_space_state.intersect_ray(ray)
		return not hit.is_empty() and hit["collider"] == run.fence
	stand.call(c)                                             # within it, before it is barred
	await _wait(func() -> bool: return run.block.ground_live, 120000)
	for _f in 12:
		await physics_frame
	_ok(not barred.call(), "U3 no bar comes round one who stands there")
	stand.call(out)
	for _f2 in 12:
		await physics_frame
	_ok(barred.call(), "U3 once he is out the house bars the way")
	stand.call(out + Vector2(200.0, 0.0))
	for _f3 in 12:
		await physics_frame
	_ok(not barred.call() and run.fence == null, "U3 with nobody near there is no bar at all")
	# U4
	stand.call(c)
	for _f4 in 8:
		await physics_frame
	rg.site_jobs = RegionPager.SITE_JOBS
	await _wait(func() -> bool: return rg._late_steps.any(func(l: Array) -> bool: return l[1] == run), 240000)
	for _f5 in 60:
		await physics_frame
	var body := rg.get_node_or_null(NodePath("SiteCollision_%s" % String(run.st["id"]))) as StaticBody3D
	_ok(run.state != RegionPager.LIVE and (body == null or body.collision_layer == 0), "U4 the house is ready and waits while he stands there, and is not felt")
	stand.call(out)
	var came := await _wait(func() -> bool: return run.state == RegionPager.LIVE, 10000)
	body = rg.get_node_or_null(NodePath("SiteCollision_%s" % String(run.st["id"]))) as StaticBody3D
	_ok(came and run.fence == null and body != null and body.collision_layer == 1, "U4 he goes out, it stands, solid, and its bar is gone")
	at[0] = Vector3(1.0e6, 5, 0)
	await _wait(func() -> bool: return run.state != RegionPager.LIVE, 60000)
	var told := rg.bodies_fn
	rg.bodies_fn = Callable()
	stand.call(c)
	_ok(await _wait(func() -> bool: return run.state == RegionPager.LIVE, 240000), "U4 planted, nobody tells of him: the house comes round him")
	rg.bodies_fn = told
