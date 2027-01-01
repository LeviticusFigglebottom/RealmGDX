extends SceneTree
## The street net the townsfolk of the country's settlements walk by (SettlementCrowd._build_graph), and what they meet on it.
##   NET0 the check bites: links appended through `(x as PackedInt32Array)` land in a copy, and that net fails NET1 and NET2
##   NET1 every street node of every settlement reaches the centre, and every link goes both ways
##   NET2 the walks between all the doors of a settlement keep to the streets
##   NET3 over a day fewer steps lead through houses than without a net, and nobody stands in the street for want of a way
##   NET5 a lane that goes round is closed where it began: over that point the way is as short as elsewhere. Planted "open_ring" (as it was): found
##   NET4 nobody's way is so long that they would have to leave again before they are there
## Prints what a day looks like with the net and without, and what the search costs (NOTE lines).
## godot --headless --path game --script res://world/settlement/tests/test_street_net.gd [-- seeds=1,4]

const D := preload("res://world/region/region_design.gd")
const Cost := preload("res://world/region/tools/wide_cost.gd")
const CLEAR_M := 0.35              # so deep inside a house's walls is through it, not along it

var fails := 0


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(x: float, z: float) -> float:
		return (region as FakeRegion).design.sample_height(x, z)


class Viewer extends Node3D:
	var crouched := false
	var sprint := false
	var velocity := Vector3.ZERO
	var slot := 0
	var face_yaw := 0.0


func _ok(c: bool, what: String) -> void:
	print(("PASS: " if c else "FAIL: ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


static func _off_street(rec: Dictionary, p: Vector2) -> float:
	var best: float = p.distance_to(rec["pos"]) - SettlementCrowd.CENTRE_JOIN_M
	for st: Dictionary in rec["streets"]:
		best = minf(best, SettlementPlanner.poly_dist(p, st["points"]) - float(st["half_width"]) - SettlementCrowd.JOIN_M)
	return best


static func _in_house(rec: Dictionary, p: Vector2) -> bool:
	for b: Dictionary in rec["buildings"]:
		var v: Vector2 = p - (b["pos"] as Vector2)
		var h := SettlementPlanner.own_half(b)
		if v.length_squared() > h.length_squared():
			continue
		var dir := SettlementPlanner.in_world(b, Vector2(0, 1))
		if absf(v.dot(dir)) < h.y - CLEAR_M and absf(v.cross(dir)) < h.x - CLEAR_M:
			return true
	return false


## The net as the old form made it: the same nodes, no links.
static func _cut(tw: SettlementCrowd.Town) -> void:
	var made: Array = tw.adj
	tw.adj = []
	tw.wts = []
	for i in made.size():
		tw.adj.append(PackedInt32Array())
		tw.wts.append(PackedFloat32Array())
	_forget(tw)


static func _forget(tw: SettlementCrowd.Town) -> void:
	tw.trees.clear()
	for a: SettlementCrowd.Agent in tw.agents:
		a.routes.clear()


## The walks from every door to every other: how far one strays from the streets at most, and the longest (metres).
static func _all_walks(sc: SettlementCrowd, tw: SettlementCrowd.Town) -> Dictionary:
	var out := {"stray": 0.0, "length": 0.0, "straight": 0.0, "walks": 0}
	var at: Array[Dictionary] = []
	for b: Dictionary in tw.rec["buildings"]:
		at.append(sc._anchor(tw, "net:" + String(b["id"]), b["door"]))
	for pa: Dictionary in at:
		var tree := sc._search(tw, pa)
		for pb: Dictionary in at:
			if pa == pb:
				continue
			var pts := sc._path_between(tw, pa, pb, tree)
			var length := 0.0
			for i in range(1, pts.size()):
				length += pts[i - 1].distance_to(pts[i])
				for k in 9:
					out.stray = maxf(out.stray, _off_street(tw.rec, pts[i - 1].lerp(pts[i], k / 8.0)))
			out.walks += 1
			if length > out.length:
				out.length = length
				out.straight = (pa["q"] as Vector2).distance_to(pb["q"])
	return out


## Ways of the day that take longer than there is until the next one begins; `slow` stretches every way (the planted fault).
static func _too_long(sc: SettlementCrowd, tw: SettlementCrowd.Town, slow := 1.0) -> int:
	var n := 0
	for a: SettlementCrowd.Agent in tw.agents:
		for h in 24:
			var prev := a.by_hour[posmod(h - 1, 24)]
			if a.by_hour[h] == prev:
				continue
			var stay := 1
			while a.by_hour[(h + stay) % 24] == a.by_hour[h]:
				stay += 1
			var cum: PackedFloat32Array = sc._route(a, prev, a.by_hour[h], false)["cum"]
			var need := cum[-1] * slow / float(SettlementCrowd.WALK_SPEED.get(a.age, 1.44)) * sc.clock.time_scale / 60.0
			n += int(need > stay * 60.0 + a.stag[(h + stay) % 24] - a.stag[h])
	return n


## A day, a look every two minutes from five to ten at night.
static func _day(sc: SettlementCrowd, rec: Dictionary) -> Dictionary:
	var out := {"walk": 0, "house": 0, "off": 0, "late": 0, "asked": 0, "crowd": 0, "longest": 0.0, "minutes": 0}
	var c: Vector2 = rec["pos"]
	for m in range(5 * 60, 22 * 60, 2):
		var near := 0
		for r: Dictionary in sc.roster_at(float(m)):
			var p: Vector2 = r["pos"]
			near += int(r["phase"] != "indoors" and p.distance_to(c) < 8.0)
			if m % 60 == 58:
				out.asked += 1
				out.late += int(r["phase"] == "walk")
			if r["phase"] != "walk":
				continue
			out.walk += 1
			out.minutes += 2
			var own := p.distance_to(r["spot"]) < 3.0
			for sp: Dictionary in sc.agent(r["key"]).spots:
				own = own or p.distance_to(sp["pt"]) < 3.0
			if not own:
				out.house += int(_in_house(rec, p))
				out.off += int(_off_street(rec, p) > 0.0)
		out.crowd = maxi(out.crowd, near)
	for a: SettlementCrowd.Agent in (sc.towns.filter(func(t: SettlementCrowd.Town) -> bool: return t.rec == rec)[0] as SettlementCrowd.Town).agents:
		for rt: Dictionary in a.routes.values():
			out.longest = maxf(out.longest, (rt["cum"] as PackedFloat32Array)[-1])
	return out


## The crowd's own frame while they set out in the morning: ms, mean and worst, routes searched in one frame at most.
func _frames(d: AiDirector, viewers: Array) -> Dictionary:
	var sc := d.settlements
	var us: Array[int] = []
	var most := 0
	for i in 1800:
		d.clock.set_minute(6.0 * 60.0 + 50.0 + i / 180.0, 0)
		var t0 := Time.get_ticks_usec()
		sc.tick(1.0 / 60.0, viewers)
		us.append(Time.get_ticks_usec() - t0)
		most = maxi(most, int(sc.last_frame["routes"]))
	us.sort()
	var sum := 0
	for u in us:
		sum += u
	return {"mean": sum / 1000.0 / us.size(), "p99": us[int(us.size() * 0.99)] / 1000.0, "worst": us[-1] / 1000.0, "routes": most}


static func _closed(tw: SettlementCrowd.Town) -> Array:
	return (tw.rec.get("streets", []) as Array).filter(func(st: Dictionary) -> bool:
		var p: PackedVector2Array = st["points"]
		return p.size() > 6 and p[0].distance_to(p[p.size() - 1]) < 0.5)


## The rings of a place on which the way from just after their first point to just before their last is not the short one over it.
static func _gaps(sc: SettlementCrowd, tw: SettlementCrowd.Town) -> PackedStringArray:
	var out := PackedStringArray()
	for st: Dictionary in _closed(tw):
		var p: PackedVector2Array = st["points"]
		var a := {"pt": p[1], "q": p[1], "ia": tw.nodes.find(p[1]), "ib": tw.nodes.find(p[1])}
		var j := tw.nodes.find(p[p.size() - 2])
		if int(a["ia"]) < 0 or j < 0:
			out.append("%s: a ring without its knots" % tw.rec["id"])
			continue
		var way: float = (sc._search(tw, a)["dist"] as PackedFloat32Array)[j]
		var short := p[1].distance_to(p[0]) + p[0].distance_to(p[p.size() - 2])
		if way > short + 1.0:
			out.append("%s: %.0f m round for %.0f" % [tw.rec["id"], way, short])
	return out


func _run() -> void:
	# (what an append through a cast does is copy_write_lint's to say: the copy is thrown away)
	var seeds: Array = [1, 4]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return int(x))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var cut_seen := false
	for s: int in seeds:
		var design := RegionDesign.new()
		design.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		var w := FakeWorld.new()
		var rg := FakeRegion.new()
		rg.design = design
		w.region = rg
		root.add_child(w)
		var v := Viewer.new()
		w.add_child(v)
		w.players = [v]
		var d := AiDirector.new()
		root.add_child(d)
		d.setup(null, w, {"world_seed": 1, "visuals": false, "threaded_rigs": false, "fixed_minute": 300.0,
			"ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false})
		var sc := d.settlements
		var lost: Array = []
		var one_way := 0
		var strays: Array = []
		var before := {"walk": 0, "house": 0, "off": 0, "late": 0, "asked": 0, "crowd": 0, "longest": 0.0}
		var after := before.duplicate()
		var search_us: Array[int] = []
		var nodes_most := 0
		var cut_reach := 0
		var cut_stray := 0.0
		var too_long := 0
		var rings := [0, PackedStringArray(), 0]      # rings met, those with a gap, and how many the planted gap shows
		var slow_found := 0
		var big: SettlementCrowd.Town = null
		for tw: SettlementCrowd.Town in sc.towns:
			sc._wake(tw)
			nodes_most = maxi(nodes_most, tw.nodes.size())
			if big == null or tw.agents.size() > big.agents.size():
				big = tw
			var seen := sc._reach(tw, 0)
			if seen.has(false):
				lost.append("%s: %d of %d nodes" % [tw.rec["id"], seen.count(false), seen.size()])
			for i in tw.adj.size():
				for j: int in tw.adj[i]:
					one_way += int(not (tw.adj[j] as PackedInt32Array).has(i))
			var far := _all_walks(sc, tw)
			strays.append(far)
			for t: SettlementCrowd.Town in sc.towns:
				t.live = t == tw
			too_long += _too_long(sc, tw)
			slow_found += _too_long(sc, tw, 5.0)
			var day := _day(sc, tw.rec)
			for k: String in after:
				after[k] = maxf(after[k], day[k]) if k in ["crowd", "longest"] else after[k] + day[k]
			for a: SettlementCrowd.Agent in tw.agents:
				var t0 := Time.get_ticks_usec()
				sc._search(tw, sc._anchor(tw, String(a.spots[0]["anchor"]), a.spots[0]["apt"]))
				search_us.append(Time.get_ticks_usec() - t0)
			for gap: String in _gaps(sc, tw):
				rings[1].append(gap)
			rings[0] += _closed(tw).size()
			SettlementCrowd.planted = "open_ring"
			_forget(tw)
			sc._sleep(tw)
			sc._wake(tw)
			rings[2] += _gaps(sc, tw).size()
			SettlementCrowd.planted = ""
			_forget(tw)
			sc._sleep(tw)
			sc._wake(tw)
			_cut(tw)
			cut_reach = maxi(cut_reach, sc._reach(tw, 0).count(true))
			cut_stray = maxf(cut_stray, float(_all_walks(sc, tw)["stray"]))
			day = _day(sc, tw.rec)
			for k: String in before:
				before[k] = maxf(before[k], day[k]) if k in ["crowd", "longest"] else before[k] + day[k]
			_forget(tw)
			sc._sleep(tw)
		print("NOTE seed %d without a net a walk strays %.1f m from the streets at most, %d node reached" % [s, cut_stray, cut_reach])
		cut_seen = cut_seen or (cut_reach == 1 and cut_stray > 3.0)
		var worst_stray: float = strays.map(func(x: Dictionary) -> float: return x["stray"]).max()
		_ok(lost.is_empty() and one_way == 0, "NET1 seed %d: every street node of %d settlements reaches the centre %s, %d links one way" % [s, sc.towns.size(), lost.slice(0, 3), one_way])
		_ok(worst_stray < 0.5, "NET2 seed %d: the %d walks from door to door keep to the streets, %.1f m off them at most; the longest %.0f m by the streets for %.0f m as the crow flies" % [s, strays.map(func(x: Dictionary) -> int: return x["walks"]).reduce(func(m: int, x: int) -> int: return m + x), maxf(0.0, worst_stray),
			strays.map(func(x: Dictionary) -> float: return x["length"]).max(), strays.map(func(x: Dictionary) -> float: return x["straight"]).max()])
		for x: Array in [["without", before], ["with", after]]:
			var t: Dictionary = x[1]
			print("NOTE seed %d %s a net: %d steps, through a house %.2f%%, off the streets %.2f%%, not there two minutes before the hour is out %.2f%%, most within 8 m of the centre %d, longest way %.0f m" % [
				s, x[0], t.walk, 100.0 * t.house / maxf(1, t.walk), 100.0 * t.off / maxf(1, t.walk), 100.0 * t.late / maxf(1, t.asked), t.crowd, t.longest])
		_ok(after.house * float(maxi(1, before.walk)) <= before.house * float(after.walk), "NET3 seed %d: fewer steps through houses than without a net (%d of %d, %d of %d)" % [s, after.house, after.walk, before.house, before.walk])
		_ok(too_long == 0 and slow_found > 0, "NET4 seed %d: %d ways too long to be there before the next begins (five times as long: %d are found)" % [s, too_long, slow_found])
		_ok((rings[1] as PackedStringArray).is_empty() and (int(rings[0]) == 0 or int(rings[2]) > 0), "NET5 seed %d: %d lanes go round, and all are closed (with the gap as it was %d are found) %s" % [s, rings[0], rings[2], ", ".join(rings[1])])
		search_us.sort()
		print("NOTE seed %d: a search over up to %d nodes takes %.2f ms at the median, %.2f at most; no more than %d a frame" % [s, nodes_most, search_us[search_us.size() / 2] / 1000.0, search_us[-1] / 1000.0, SettlementCrowd.ROUTES_PER_FRAME])
		var c: Vector2 = big.rec["pos"]
		for cut: bool in [true, false]:
			sc._wake(big)
			sc._rebuild_all([Vector3(c.x, 0, c.y)])
			if cut:
				_cut(big)
			var f := _frames(d, [Vector3(c.x, 0, c.y)])
			print("NOTE seed %d %s a net, %d people setting out, viewer in the centre: the crowd's frame %.2f ms mean, %.2f p99, %.2f worst, %d searches in one at most" % [
				s, "without" if cut else "with", big.agents.size(), f.mean, f.p99, f.worst, f.routes])
			sc._sleep(big)
		d.teardown()
		d.free()
		w.free()
		await process_frame
	_rings_of_quarters()
	_ok(cut_seen, "NET0 a net without links is found: it reaches nothing and walks across country")
	print("test_street_net: %d failed" % fails)
	quit(1 if fails else 0)


## NET5 on a country laid in quarters, whose villages have lanes that go round (the plans above have none).
func _rings_of_quarters() -> void:
	Quarter.tool_on = true
	SettlementPlanner.tool_tiers = [0, 0, 0, 0]
	var n := 0
	var found := 0
	var bad := PackedStringArray()
	for s: int in [1, 2]:
		var w := FakeWorld.new()
		var rg := FakeRegion.new()
		rg.design = (Cost.lay("old_empire", s, RegionSwitch.GROUNDED) as Dictionary)["design"]
		w.region = rg
		root.add_child(w)
		var sc := SettlementCrowd.new()
		root.add_child(sc)
		sc.setup(w, ValleyClock.new(), rg.design, {"visuals": false, "world_seed": s})
		for tw: SettlementCrowd.Town in sc.towns:
			if _closed(tw).is_empty():
				continue
			for plant: String in ["", "open_ring"]:
				SettlementCrowd.planted = plant
				_forget(tw)
				sc._wake(tw)
				var g := _gaps(sc, tw)
				if plant == "":
					n += _closed(tw).size()
					bad.append_array(g)
				else:
					found += g.size()
				_forget(tw)
				sc._sleep(tw)
			SettlementCrowd.planted = ""
		sc.free()
		w.free()
	Quarter.tool_on = false
	SettlementPlanner.tool_tiers = []
	_ok(n > 0 and bad.is_empty() and found > 0, "NET5 in quarters: %d lanes go round, and all are closed (with the gap as it was %d are found) %s" % [n, found, ", ".join(bad)])
