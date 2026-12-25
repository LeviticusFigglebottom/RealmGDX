extends SceneTree
## Gates for the roadside of the paged region (docs/cloud/l/ROADSIDE.md):
##   1 determinism: the same seed and plan give the same items and travellers (digest); another seed others;
##   2 a fingerpost at every junction of region roads, its arms naming real places with the distance along the roads
##     (checked against a Dijkstra of this test's own over the plan's roads);
##   3 milestones on every highroad at every unit counted from the hub (within a refused spot's retry), each styled by
##     the culture of the kingdom whose road it is;
##   4 nothing stands on a carriageway, in the water, on steep ground, in Belorgard's square or a hamlet;
##   5 travellers: where they are is a pure function of (seed, time), and every member is on its road;
##   6 a block builds its roadside as one merged mesh, upright labels and one body; streamed in the pager, the props
##     are there when their block is live.
## godot --headless --path game --script res://world/region/tests/test_roadside.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null and rg.roadside != null, "region opened with its roadside")
	if rg == null or rg.roadside == null:
		quit(1)
		return
	var rs := rg.roadside
	_report(rs, "seed %d" % rg.seed_val)
	# ---- 1 determinism
	var again := RegionRoadside.new()
	again.setup(rg.design, rg.seed_val, rs.facts)
	_ok(again.digest() == rs.digest(), "the same seed and plan give the same roadside (digest %s, plan %.0f ms)" % [rs.digest(), rs.plan_ms])
	var d2 := RegionDesign.new()
	var s2 := rg.seed_val + 41
	d2.setup(vw.landscape, s2, RegionDesign.make_plan(s2), rg.use_native)
	var other := RegionRoadside.new()
	other.setup(d2, s2, {})
	_report(other, "seed %d" % s2)
	_ok(other.digest() != rs.digest(), "another seed gives another roadside (%s)" % other.digest())
	for r: RegionRoadside in [rs, other]:
		_gates(r)
	# ---- a Chronicle's facts: a grave for a death at a hamlet, with the event's text as its epitaph
	var hm := ""
	var sid := 0
	for k: String in rs.places:
		if k != "hub":
			hm = k
			sid = 9001
			break
	if hm != "":
		var d3 := RegionDesign.new()
		d3.setup(vw.landscape, rg.seed_val, rg.design.plan.duplicate(true), rg.use_native)
		for h: Dictionary in d3.plan["hamlets"]:
			if String(h["node"]) == hm:
				h["settlement_id"] = sid
		var fx := {"realms": {7: {"name": "Testmark", "color": Color.RED}}, "settlements": {sid: {"realm": 7}},
			"deaths": [{"id": 1, "tick": 50, "place": sid, "text": "A carter fell on the road", "date": "Year 3", "kind": 2}]}
		var withc := RegionRoadside.new()
		withc.setup(d3, rg.seed_val, fx)
		var cg := withc.items.filter(func(x: Dictionary) -> bool: return String(x.get("source", "")) == "chronicle")
		_ok(cg.size() == 1 and String(cg[0]["epitaph"]).begins_with("A carter fell"), "a Chronicle death makes a wayside grave with its epitaph (%d)" % cg.size())
		_ok(String(withc.places[hm]["realm"]) == "Testmark", "a place's realm comes from the Chronicle (%s)" % withc.places[hm]["realm"])
	# ---- 6 a block's build, and the pager's
	var it0: Dictionary = rs.items[0]
	var p0: Vector2 = it0["pos"]
	var br := Rect2(p0 - Vector2(64, 64), Vector2(128, 128))
	var res := rs.build_block(br, func(x: float, z: float) -> float: return rg.design.sample_height(x, z), true, StandardMaterial3D.new(), StandardMaterial3D.new())
	var meshes := 0
	var labels := 0
	var upright := true
	for c in (res["node"] as Node3D).get_children():
		if c is MeshInstance3D:
			meshes += 1
		if c is Label3D:
			labels += 1
			var lb := c as Label3D
			upright = upright and lb.billboard == BaseMaterial3D.BILLBOARD_DISABLED and lb.transform.basis.y.is_equal_approx(Vector3.UP)
	var shapes := (res["body"] as StaticBody3D).get_child_count()
	_ok(meshes == 1 and shapes == 1, "a block's %d roadside item(s) are one merged mesh (%d) and one body (%d), built in %.1f ms" % [int(res["count"]), meshes, shapes, float(res["ms"])])
	_ok(upright, "its %d labels are upright and never billboards" % labels)
	(res["node"] as Node).free()
	(res["body"] as Node).free()
	# The pager: focus on a signpost, wait for its block to go live, and find the roadside node under that block.
	var sp: Dictionary = {}
	for it: Dictionary in rs.items:
		if String(it["kind"]) == "signpost":
			sp = it
			break
	if not sp.is_empty():
		var at: Vector2 = sp["pos"]
		rg.focus_fn = func() -> Array[Vector3]: return [Vector3(at.x, 0.0, at.y)] as Array[Vector3]
		var t0 := Time.get_ticks_msec()
		while not rg.collision_live(at.x, at.y) and Time.get_ticks_msec() - t0 < 240000:
			await process_frame
		var blk := rg.block_at(at.x, at.y)
		var found := blk != null and blk.root != null and blk.root.find_child("Roadside_*", false, false) != null
		_ok(found, "streamed: the fingerpost at %s is under its live block (%.0f s)" % [at, (Time.get_ticks_msec() - t0) / 1000.0])
		var hit := false
		var space := (rg.get_world_3d() as World3D).direct_space_state
		await physics_frame
		var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 400.0, at.y), Vector3(at.x, -100.0, at.y))
		var rr := space.intersect_ray(q)
		hit = not rr.is_empty() and float((rr["position"] as Vector3).y) > rg.ground_y(at.x, at.y) + 1.0
		_ok(hit, "the fingerpost's post is solid (a ray from above stops %.2f m over the ground)" % (float((rr.get("position", Vector3.ZERO) as Vector3).y) - rg.ground_y(at.x, at.y)))
	# ---- the drawn pool: travellers near a viewer get figures and beasts, at most the pool's caps
	var clk := ValleyClock.new()
	clk.set_free_running(600.0)
	var view := RoadsideTravellerView.new()
	root.add_child(view)
	var fac := CrowdRigFactory.new(false, &"hearthfolk")
	view.setup(vw, clk, rs, {"visuals": true, "world_seed": rg.seed_val, "rigs": fac})
	var t := RoadsideTravellerView.clock_seconds(clk)
	var vp := Vector3.INF
	var best_n := 0
	for i in rs.travellers.roster.size():
		var ms: Array = rs.travellers.members(i, t)
		if ms.size() > best_n:
			best_n = ms.size()
			var p: Vector2 = ms[0]["pos"]
			vp = Vector3(p.x, 0.0, p.y)
	_ok(vp != Vector3.INF, "someone is on the road at minute 600 (a group of %d)" % best_n)
	var most_people := 0
	var most_calls := 0
	for f in 40:
		fac.begin_frame()
		view.tick(1.0 / 30.0, [vp])
		await process_frame
		most_people = maxi(most_people, view._people.size())
		most_calls = maxi(most_calls, view.drawn_mesh_count())
	var pool: Dictionary = rs.rules["travellers"]["pool"]
	_ok(not view.drawn.is_empty() and most_people <= int(pool["people_max"]) and most_calls > 0,
		"near a viewer the pool draws %d group(s), at most %d figure(s) of %d and %d draw call(s)" % [view.drawn.size(), most_people, int(pool["people_max"]), most_calls])
	view.tick(1.0 / 30.0, [Vector3(5000, 0, 5000)])
	_ok(view._people.is_empty() and view.drawn.is_empty(), "far from every viewer nobody is drawn")
	view.teardown()
	view.free()
	fac.close()
	_same_people(vw, clk, rs, rg.seed_val)
	vw.queue_free()
	print("ROADSIDE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _report(rs: RegionRoadside, label: String) -> void:
	print("     %s: %d milestones, %d fingerposts, %d graves, %d cairns, %d carts; %d travellers on %d routes; plan %.0f ms" % [label,
		rs.count("milestone"), rs.count("signpost"), rs.count("grave"), rs.count("cairn"), rs.count("cart"),
		rs.travellers.roster.size(), rs.travellers.routes.size(), rs.plan_ms])
	for it: Dictionary in rs.items:
		if String(it["kind"]) == "signpost":
			var arms: Array = (it["arms"] as Array).map(func(a: Dictionary) -> String: return String(a["text"]))
			print("       fingerpost %s at (%.1f, %.1f) %s: %s" % [it["node"], (it["pos"] as Vector2).x, (it["pos"] as Vector2).y, it["culture"], " | ".join(arms)])
		elif String(it["kind"]) == "milestone":
			print("       milestone at (%.1f, %.1f) on %s, %s, %s: %s" % [(it["pos"] as Vector2).x, (it["pos"] as Vector2).y, it["road"], it["culture"], it["prefab"], String(it["text"]).replace("\n", " / ")])


## This test's own shortest road distances from `from` (plan roads whose both ends are nodes).
func _dist(plan: Dictionary, from: String) -> Dictionary:
	var adj := {}
	for rd: Dictionary in plan["roads"]:
		var a := String(rd["from"])
		var b := String(rd["to"])
		if a == "" or b == "":
			continue
		adj.get_or_add(a, []).append([b, float(rd["length_m"]), String(rd["id"])])
		adj.get_or_add(b, []).append([a, float(rd["length_m"]), String(rd["id"])])
	var dist := {from: 0.0}
	var open := [from]
	while not open.is_empty():
		var best := 0
		for i in open.size():
			if float(dist[open[i]]) < float(dist[open[best]]):
				best = i
		var n: String = open.pop_at(best)
		for e: Array in adj.get(n, []):
			var nd := float(dist[n]) + float(e[1])
			if not dist.has(e[0]) or nd < float(dist[e[0]]) - 0.001:
				dist[e[0]] = nd
				open.append(e[0])
	return dist


func _gates(rs: RegionRoadside) -> void:
	var d := rs.design
	var plan := d.plan
	# ---- 2 fingerposts at every junction, naming real places at the right distance
	var deg := {}
	for rd: Dictionary in plan["roads"]:
		if bool(rd["basin"]):
			continue
		for k in ["from", "to"]:
			deg[String(rd[k])] = int(deg.get(String(rd[k]), 0)) + 1
	var junctions: Array = []
	var hamlet_nodes := {}
	for h: Dictionary in plan["hamlets"]:
		hamlet_nodes[String(h["node"])] = true
	for n: String in deg:
		if int(deg[n]) >= 3 and not hamlet_nodes.has(n):
			junctions.append(n)
	var posts := {}
	for it: Dictionary in rs.items:
		if String(it["kind"]) == "signpost":
			posts[String(it["node"])] = it
	var missing := junctions.filter(func(n: String) -> bool: return not posts.has(n))
	_ok(missing.is_empty() and posts.size() == junctions.size(), "a fingerpost at each of the %d junctions (missing %s)" % [junctions.size(), str(missing)])
	var place_names := {}
	for pid: String in rs.places:
		place_names[String(rs.places[pid]["name"])] = pid
	var bad: Array = []
	var named := 0
	for n: String in posts:
		var it: Dictionary = posts[n]
		var dist := _dist(plan, n)
		var roads_here := 0
		var arm_roads := {}
		for a: Dictionary in it["arms"]:
			arm_roads[String(a["road"])] = true
			if String(a["ref"]).begins_with("poi_"):
				# A place of interest on or beside the arm's road (docs/cloud/l/POIS.md, roadside.json poi_names).
				var site := {}
				for st: Dictionary in rs.design.sites:
					if String(st["id"]) == String(a["ref"]):
						site = st
				var on_road := not site.is_empty() and (String(site.get("road", "")) == String(a["road"]) or SettlementPlanner.poly_dist(site["pos"], rs.road_poly[String(a["road"])]) <= 30.5)
				if not on_road or float(a["dist_m"]) <= 0.0 or float(a["dist_m"]) > SettlementPlanner.poly_len(rs.road_poly[String(a["road"])]) + 0.5:
					bad.append("%s arm to %s off its road" % [n, a["ref"]])
				continue
			if bool(a["far"]) or not rs.places.has(String(a["ref"])):
				if not String(a["ref"]).begins_with("edge_") and not String(a["ref"]).begins_with("site_"):
					bad.append("%s arm to %s" % [n, a["ref"]])
				continue
			named += 1
			if not place_names.has(String(a["place"])):
				bad.append("%s names %s" % [n, a["place"]])
			var want := float(dist.get(String(a["ref"]), INF))
			if absf(float(a["dist_m"]) - want) > 0.5:
				bad.append("%s->%s %.1f m, roads say %.1f m" % [n, a["ref"], a["dist_m"], want])
			if not String(a["text"]).contains(rs.say_distance(want, String(it["culture"])).strip_edges()):
				bad.append("%s text %s" % [n, a["text"]])
			if (it["pos"] as Vector2).distance_to(rs.node_pos[n]) > 14.0:
				bad.append("%s post %.1f m from the fork" % [n, (it["pos"] as Vector2).distance_to(rs.node_pos[n])])
		for rd2: Dictionary in plan["roads"]:
			if not bool(rd2["basin"]) and (String(rd2["from"]) == n or String(rd2["to"]) == n):
				roads_here += 1
		if arm_roads.size() != roads_here:
			bad.append("%s has arms on %d of %d roads" % [n, arm_roads.size(), roads_here])
	_ok(bad.is_empty(), "every arm points down its road and names a real place at its road distance (%d named arms) %s" % [named, str(bad.slice(0, 6))])
	# ---- 3 milestones
	var unit := float(rs.rules["units"]["unit_m"])
	var slack := float(rs.rules["verge"]["retry_step_m"]) * float(rs.rules["verge"]["retries"]) * 0.5 + 0.5
	var hub := _dist(plan, "hub")
	var mbad: Array = []
	var want_n := 0
	var have_n := 0
	for rd: Dictionary in plan["roads"]:
		if bool(rd["basin"]) or String(rd["kind"]) != "highroad":
			continue
		var da := float(hub.get(String(rd["from"]), INF))
		var db := float(hub.get(String(rd["to"]), INF))
		var lo := minf(da, db)
		var k := int(ceil(lo / unit - 0.0001))
		while float(k) * unit <= lo + float(rd["length_m"]) + 0.001:
			if k >= 1:
				want_n += 1
			k += 1
		for it: Dictionary in rs.items:
			if String(it["kind"]) != "milestone" or String(it["road"]) != String(rd["id"]):
				continue
			have_n += 1
			var s := float(it["s"])
			var hd := da + s if da <= db else db + (float(rd["length_m"]) - s)
			if absf(hd - float(it["hub_m"])) > slack:
				mbad.append("%s at %.0f m from the hub, says %.0f" % [it["id"], hd, it["hub_m"]])
			if absf(fposmod(float(it["hub_m"]) + unit * 0.5, unit) - unit * 0.5) > 0.01:
				mbad.append("%s not on a unit (%.1f)" % [it["id"], it["hub_m"]])
			var kg: Array = rs.kingdom_at(String(it["road"]), s)
			var cs := rs.culture_style(String(rs.places[kg[0]]["culture"]))
			if not String(it["prefab"]).begins_with("milestone|%s|%s|" % [cs["shape"], cs["stone"]]) or String(it["culture"]) != String(rs.places[kg[0]]["culture"]):
				mbad.append("%s style %s for %s" % [it["id"], it["prefab"], rs.places[kg[0]]["culture"]])
	_ok(want_n > 0 and have_n >= want_n - 1 and have_n <= want_n and mbad.is_empty(), "milestones every %.0f m along the highroads from the hub, styled by their kingdom (%d of %d stand) %s" % [unit, have_n, want_n, str(mbad.slice(0, 5))])
	# ---- 4 nothing on the carriageway, in water, on steep ground
	var vbad: Array = []
	var vg: Dictionary = rs.rules["verge"]
	for it: Dictionary in rs.items:
		var p: Vector2 = it["pos"]
		var rad := float(it["radius"])
		var road := d._query_road_info(p.x, p.y).x
		var river := d._query_river_info(p.x, p.y).x
		var m := maxf(absf(p.x), absf(p.y))
		if road < rad:
			vbad.append("%s on a road (%.2f)" % [it["id"], road])
		for k in 8:
			var a := float(k) * TAU / 8.0
			var q := p + Vector2(cos(a), sin(a)) * rad
			if d._query_road_info(q.x, q.y).x < 0.0:
				vbad.append("%s reaches a carriageway" % it["id"])
				break
		if river < float(vg["clear_of_water_m"]) or d.water_at(p.x, p.y) > -999.0 and river < 0.0:
			vbad.append("%s in or by the water (%.1f)" % [it["id"], river])
		if rs.slope_at(p) > float(vg["max_slope"]) + 0.001:
			vbad.append("%s on steep ground (%.2f)" % [it["id"], rs.slope_at(p)])
		if m < 256.0 + rad:
			vbad.append("%s in Belorgard" % it["id"])
		for h: Dictionary in plan["hamlets"]:
			if (h["pos"] as Vector2).distance_to(p) < float(h["radius_m"]) + rad:
				vbad.append("%s in %s" % [it["id"], h["id"]])
	_ok(vbad.is_empty(), "none of %d items is on a carriageway, in the water, on steep ground, in Belorgard or a hamlet %s" % [rs.items.size(), str(vbad.slice(0, 6))])
	# ---- 5 travellers
	var tv = rs.travellers
	var twin := RegionRoadside.new()
	twin.setup(d, rs.seed_val, rs.facts)
	var same := true
	var off: Array = []
	var seen := 0
	for k in 60:
		var t := float(k) * 37.5 + 11.0
		for i in tv.roster.size():
			var a: Array = tv.members(i, t)
			var b: Array = twin.travellers.members(i, t)
			if str(a) != str(b):
				same = false
			var r: Dictionary = tv.routes[int(tv.roster[i]["route"])]
			for mb: Dictionary in a:
				seen += 1
				var p: Vector2 = mb["pos"]
				var e := d._query_road_info(p.x, p.y).x
				if e > 0.0:
					off.append("%s %.2f m off at t %.0f" % [tv.roster[i]["id"], e, t])
	_ok(same and tv.roster.size() > 0, "travellers' places are a pure function of the seed and the time (%d groups)" % tv.roster.size())
	_ok(off.is_empty() and seen > 0, "every one of %d sampled members is on a carriageway %s" % [seen, str(off.slice(0, 4))])
	var kinds := {}
	for ag: Dictionary in tv.roster:
		kinds[String(ag["kind"])] = int(kinds.get(String(ag["kind"]), 0)) + 1
	_ok(kinds.size() == (rs.rules["travellers"]["kinds"] as Array).size(), "every kind of traveller walks: %s" % str(kinds))


## A group is asked for only when it can have come near (RoadsideTravellerView._go_on): the ones drawn, their order and their distance are those of
## asking for every group in every frame. Riders who gallop, stand, are set down elsewhere, a second screen, and a clock that leaps.
## Planted (-- planted=slow): the rule believes the groups stand still; the two part.
func _same_people(vw: Node, clk: ValleyClock, rs: RegionRoadside, seed_val: int) -> void:
	var planted := "planted=slow" in OS.get_cmdline_user_args()
	var a := RoadsideTravellerView.new()
	var b := RoadsideTravellerView.new()
	for v: RoadsideTravellerView in [a, b]:
		root.add_child(v)
		v.setup(vw, clk, rs, {"visuals": false, "world_seed": seed_val})
	b.every_look = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var at := Vector3.ZERO
	var to := Vector3.ZERO
	var other := Vector3(300.0, 0.0, -200.0)
	var parted := 0
	var met := 0
	var n: int = rs.travellers.roster.size()
	var first := ""
	for f in 6000:
		if f % 200 == 0:
			var i := rng.randi_range(0, n - 1)
			var ms: Array = rs.travellers.members(i, a.last_t)
			var p: Vector2 = ms[0]["pos"] if not ms.is_empty() else rs.travellers.waits_at(i, a.last_t)
			to = Vector3(p.x, 0.0, p.y)
			if f % 1400 == 0:
				at = to + Vector3(400.0, 0.0, 0.0)            # set down elsewhere
		if f % 900 > 150:                                    # else he stands
			at = at.move_toward(to, 12.0 / 30.0 * 4.0)
		clk.advance(1.0 / 30.0 if f % 700 != 0 else 40.0)     # and now and then hours go by at once
		var who: Array = [at, other] if (f / 2000) % 2 == 1 else [at]
		if planted:
			a._fastest = 0.0
		a.tick(1.0 / 30.0, who)
		b.tick(1.0 / 30.0, who)
		met += 1 if not b.drawn.is_empty() else 0
		if a.drawn != b.drawn:
			parted += 1
			if first == "":
				first = "frame %d: %s, by every look %s" % [f, str(a.drawn), str(b.drawn)]
	_ok(parted == 0 and met > 600, "the same groups at the same distance as by asking for all %d in every frame (6000 frames, somebody near in %d)%s" % [n, met, "" if first == "" else "; %d part, %s" % [parted, first]])
	_ok(a.looks * 2 < b.looks, "and %d questions instead of %d" % [a.looks, b.looks])
	a.free()
	b.free()
