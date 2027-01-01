extends "res://scenes/valley/tests/test_key_as_told.gd"
## What is near him in the country, asked the short way (tables kept beside the plan, circles round whole towns), is what the long way
## answers, every day and after a night, for thousands of spots:
##   PS1  how far each place and nest is heard and seen: ValleyPlaces' tables against reach_of and sight_m_of
##   PS2  ValleyPlaces.interact_candidates and place_beside against the walk over every row
##   PS3  WildEncounters.town_at, town_edges_m, place_edges_m
##   PS4  TownLife.interact_candidates
##   PS5  EarthLedger.clear_at and clearance_from never call dug ground clear, with holes dug and filled
##   PS6  ValleyPlaces.battle_years against lore_facts, and no body's new day reads all of the lore
##   PSp  PLANTED: a table a day old, a town's circle a door too small, a dug plot forgotten: each is found
##   godot --headless --path game --script res://tests/world/test_place_shortcuts.gd

const DAYS := 4

var _rng := RandomNumberGenerator.new()


static func _ids(cands: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for c: Dictionary in cands:
		out.append("%s|%s|%.3f|%s" % [c["id"], (c["pos"] as Vector3).snapped(Vector3.ONE * 0.001), float(c["reach"]), c.get("everyday", false)])
	return out


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _spots(rows: Array, reach: Callable) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for r: Dictionary in rows:
		var m := float(reach.call(r))
		for k: float in [0.0, 0.6, 0.97, 1.03, 1.6]:
			var a := _rng.randf() * TAU
			out.append((r["pos"] as Vector3) + Vector3(sin(a), 0.0, cos(a)) * m * k)
	for i in 500:
		out.append(Vector3(_rng.randf_range(-1400, 1400), 0.0, _rng.randf_range(-1400, 1400)))
	return out


## {what: [how many asked, those that differ]}
func _tables(wild: ValleyPlaces) -> Array:
	var bad: Array = []
	wild._ensure_plan_index()
	for i in wild.plan_list.size():
		var id := String(wild.plan_list[i]["id"])
		if wild._plan_reach[i] != PackedFloat32Array([wild.reach_of(id)])[0] or wild._plan_sight[i] != PackedFloat32Array([wild.sight_m_of(id)])[0]:
			bad.append([id, wild._plan_reach[i], wild.reach_of(id), wild._plan_sight[i], wild.sight_m_of(id)])
	for i in wild.nest_list.size():
		var id := String(wild.nest_list[i]["id"])
		if wild._nest_reach[i] != PackedFloat32Array([wild.reach_of(id)])[0] or wild._nest_sight[i] != PackedFloat32Array([wild.sight_m_of(id)])[0]:
			bad.append([id, wild._nest_reach[i], wild.reach_of(id), wild._nest_sight[i], wild.sight_m_of(id)])
	return [wild.plan_list.size() + wild.nest_list.size(), bad]


## The places' offers as they were written before the tables.
func _long_places(wild: ValleyPlaces, pos: Vector3) -> Array:
	var out: Array = []
	var run_m := float((wild.wp.valley.get("reach_m", {}) as Dictionary).get("running", 0.0)) if wild._speed > ValleyPlaces.RUN_MPS else 0.0
	var at_thing := {}
	if is_instance_valid(wild.bodies):
		for h: Dictionary in wild.bodies.acts_near(pos):
			if not wild.plan_row(String(h["id"])).is_empty() and wild._choice_open(lv, String(h["id"]), String(h["choice"])):
				var hp: Vector3 = h["pos"]
				out.append({"id": ValleyPlaces.CAND + String(h["id"]) + ValleyPlaces.ACT + String(h["choice"]), "pos": hp, "reach": PoiBodyStand.ACT_M})
				if _flat(hp, pos) <= ValleyPlaces.AT_THING_M:
					at_thing[String(h["id"])] = true
	for p: Dictionary in wild.plan_list:
		if at_thing.has(String(p["id"])):
			continue
		var at: Vector3 = p["pos"]
		var reach := wild.reach_of(String(p["id"]))
		if run_m > 0.0:
			reach = minf(reach, run_m)
		if _flat(at, pos) <= reach:
			out.append({"id": ValleyPlaces.CAND + String(p["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "everyday": String(p["poi"]) == "site:farmstead"})
	for n: Dictionary in wild.nest_list:
		var at: Vector3 = n["pos"]
		var reach := wild.reach_of(String(n["id"]))
		if _flat(at, pos) <= reach:
			out.append({"id": ValleyPlaces.CAND + String(n["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": reach})
	for r: Dictionary in wild.nature_near(lv, pos):
		var at: Vector3 = r["pos"]
		var reach := wild.reach_of(String(r["id"]))
		if _flat(at, pos) <= reach:
			out.append({"id": ValleyPlaces.CAND + String(r["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "everyday": true})
	for v: Dictionary in wild.wp.valley.get("vantages", []):
		var at := Vector3(float(v["xz"][0]), pos.y, float(v["xz"][1]))
		var reach := float(v.get("reach_m", ValleyPlaces.REACH_DEFAULT_M))
		if _flat(at, pos) <= reach:
			out.append({"id": ValleyPlaces.CAND + ValleyPlaces.VANTAGE_PREFIX + String(v["id"]), "pos": at, "reach": reach})
	return out


func _long_beside(wild: ValleyPlaces, pos: Vector3) -> String:
	var best := INF
	var out := ""
	for p: Dictionary in wild.plan_list:
		var d := _flat(p["pos"], pos)
		if d < best and d <= wild.reach_of(String(p["id"])) + ValleyPlaces.RIDER_M:
			best = d
			out = String((wild.wp.places.get(String(p["poi"]), {}) as Dictionary).get("title", ""))
	return out


func _places(wild: ValleyPlaces) -> Array:
	var bad: Array = []
	var n := 0
	var offers := 0
	for pos: Vector3 in _spots(wild.plan_list + wild.nest_list, func(r: Dictionary) -> float: return wild.reach_of(String(r["id"]))):
		n += 1
		var a := _ids(wild.interact_candidates(lv, pos, Vector3.FORWARD))
		var b := _ids(_long_places(wild, pos))
		offers += b.size()
		if a != b or wild.place_beside(lv, pos) != _long_beside(wild, pos):
			bad.append([pos, a, b, wild.place_beside(lv, pos), _long_beside(wild, pos)])
	return [n, bad, offers]


func _long_town_at(pos: Vector3) -> Dictionary:
	var xz := Vector2(pos.x, pos.z)
	var clear := float(WildEncounters._pacing().get("town_clear_m", 85.0))
	var ts := WildEncounters.towns(lv)
	var pad := float((WildEncounterDirector.doc().get("country", {}) as Dictionary).get("town_pad_m", 20.0))
	var near := RegionPlaces.nearest(ts, xz.x, xz.y)
	var inside := false
	for t: Dictionary in ts:
		var c: Vector2 = t["pos"]
		var r := float(t["radius_m"]) + pad
		if c.length() < 1.0:
			r = maxf(r, clear)
		inside = inside or xz.distance_to(c) < r
	return {"in_town": inside, "town_idx": int(near["idx"]), "town_sid": int(near["settlement_id"]), "town_m": maxf(0.0, (near["pos"] as Vector2).distance_to(xz) - float(near["radius_m"]))}


func _edges(wild: ValleyPlaces, enc: WildEncounters) -> Array:
	var bad: Array = []
	var n := 0
	var pts: Array[Vector3] = []
	for t: Dictionary in WildEncounters.towns(lv):
		for r: float in [0.0, 0.5, 0.999, 1.001, 1.5, 3.0]:
			for extra: float in [0.0, 20.0]:
				var a := _rng.randf() * TAU
				pts.append(Vector3(t["pos"].x, 0, t["pos"].y) + Vector3(sin(a), 0, cos(a)) * (float(t["radius_m"]) + extra) * r)
	for i in 1500:
		pts.append(Vector3(_rng.randf_range(-1400, 1400), 0.0, _rng.randf_range(-1400, 1400)))
	for i in wild.plan_list.size() + 1:
		enc.place_edges_m(lv, wild, Vector3.ZERO)
	for pos: Vector3 in pts:
		n += 1
		var a := WildEncounters.town_at(lv, pos)
		var b := _long_town_at(pos)
		var same: bool = a["in_town"] == b["in_town"] and a["town_idx"] == b["town_idx"] and a["town_sid"] == b["town_sid"] and absf(float(a["town_m"]) - float(b["town_m"])) < 0.001
		var e := WildEncounters.town_edges_m(lv, pos)
		var le := [maxf(0.0, Vector2(pos.x, pos.z).length() - float(WildEncounters._pacing().get("town_clear_m", 85.0)))]
		for t: Dictionary in WildEncounters.towns(lv):
			if (t["pos"] as Vector2).length() >= 1.0:
				le.append(maxf(0.0, Vector2(pos.x, pos.z).distance_to(t["pos"]) - float(t["radius_m"])))
		var pe := enc.place_edges_m(lv, wild, pos)
		var lpe: Array = []
		for r: Dictionary in wild.plan_list:
			var far: Array = enc._by_road[String(r["id"])]
			if not far.is_empty():
				lpe.append(maxf(0.0, _flat(r["pos"], pos) - float(far[0])))
		same = same and e.size() == le.size() and pe.size() == lpe.size()
		if same:
			for i in e.size():
				same = same and absf(e[i] - float(le[i])) < 0.001
			for i in pe.size():
				same = same and absf(pe[i] - float(lpe[i])) < 0.001
		if not same:
			bad.append([pos, a, b, e.size(), le.size(), pe.size(), lpe.size()])
	return [n, bad]


func _long_town(tl: TownLife, pos: Vector3) -> Array:
	var out: Array = []
	var reach := float(TownCatalog.top().get("reach_m", 3.2))
	for b: Dictionary in tl.businesses(lv):
		if _flat(b["pos"], pos) <= reach and not TownLife.asked_at_its_bar(lv, b):      # the Flagon's own bar answers for it
			out.append({"id": TownLife.ID_PREFIX + String(b["bid"]), "pos": Vector3(b["pos"].x, pos.y, b["pos"].z), "reach": reach})
	for hn: String in tl.handlers.keys():
		if (tl.handlers[hn] as Object).has_method(&"part_candidates"):
			for m: Dictionary in (tl.handlers[hn] as Object).call(&"part_candidates", tl, lv, pos) as Array:
				out.append({"id": "%s%s:%s" % [TownLife.ID_PREFIX, hn, m["id"]], "pos": Vector3(m["pos"].x, pos.y, m["pos"].z), "reach": float(m["reach"])})
	return out


func _town_doors(tl: TownLife) -> Array:
	var bad: Array = []
	var n := 0
	var offers := 0
	for pos: Vector3 in _spots(tl.businesses(lv), func(_r: Dictionary) -> float: return 3.2):
		n += 1
		var a := _ids(tl.interact_candidates(lv, pos, Vector3.FORWARD))
		var b := _ids(_long_town(tl, pos))
		offers += b.size()
		if a != b:
			bad.append([pos, a, b])
	return [n, bad, offers]


## Every place's years since its battle, and how much lore the bodies' states read for them on this day.
func _battles(wild: ValleyPlaces) -> Array:
	var bad: Array = []
	var of_one := 0
	var rows := wild.plan_list.duplicate()
	var now := int(lv.session.chronicle.call(&"get_year"))
	for back in 3:                              # a country may have no battle of its own: three laid here, this year's too
		rows.append({"id": "laid:%d" % back, "poi": "battlefield", "pos": Vector3(300.0, 0.0, 300.0 + back), "site": {"kind": "battlefield", "year": now - back * 4, "source": {}}})
	for p: Dictionary in rows:
		var years := int(wild.lore_facts(lv, p).get("battle_years_ago", -1))
		of_one += int(years >= 0)
		if wild.battle_years(lv, p) != years:
			bad.append([p["id"], wild.battle_years(lv, p), years])
	wild._years.clear()
	var read := wild.lore_asked
	var own := wild.plan_list
	wild.plan_list = rows                       # the laid ones too: batch 11's country has no battlefield of its own, and the half would ask nothing
	for p: Dictionary in rows:
		wild.body_state(String(p["id"]), lv)
	wild.plan_list = own
	wild._sync_plan_index()                     # its tables again, for the planted row spoils them by hand
	if wild.lore_asked != read:
		bad.append(["the bodies' states read the lore", wild.lore_asked - read])
	return [rows.size(), bad, of_one, wild._years.size()]


func _earth() -> Array:
	var bad: Array = []
	var n := 0
	var e: EarthLedger = lv.world.earth.ledger
	var dug: Array[Vector3i] = []
	for k in 6:
		var at := Vector3(_rng.randf_range(-200, 200), 0.0, _rng.randf_range(-200, 200))
		var c := EarthLedger.cell_of(at)
		for i in 5:
			var q := Vector3i(c.x + i * 3, 0, c.z + i)
			q.y = e.top(q.x, q.z) - 1
			if e.set_cell(q, 0):
				dug.append(q)
		if k % 3 == 2 and not dug.is_empty():       # and one hole is filled again
			var back: Vector3i = dug.pop_front()
			e.revert_cell(back) if e.has_method(&"revert_cell") else e.set_cell(back, 1)
		for t in 400:
			n += 1
			var near: bool = t % 2 == 0 and not e.tops.is_empty()
			var col: Vector2i = e.tops.keys()[_rng.randi() % e.tops.size()] if near else Vector2i.ZERO
			var p := Vector2(col) * EarthLedger.CELL + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-9, 9)) if near else Vector2(_rng.randf_range(-250, 250), _rng.randf_range(-250, 250))
			var real := INF
			for tc: Vector2i in e.tops:
				var lo := Vector2(tc) * EarthLedger.CELL
				real = minf(real, maxf(maxf(maxf(lo.x - p.x, p.x - lo.x - EarthLedger.CELL), maxf(lo.y - p.y, p.y - lo.y - EarthLedger.CELL)), 0.0))
			if e.clear_at(p.x, p.y) and real <= 0.0 or e.clearance_from(p.x, p.y, 18.0) > real + 0.001:
				bad.append([p, e.clear_at(p.x, p.y), e.clearance_from(p.x, p.y, 18.0), real])
	return [n, bad, dug.size()]


func _run() -> void:
	_rng.seed = 5
	OS.set_environment("REALM_REGION", "1")
	await _boot("test_place_shortcuts")
	var wild := ValleyLife.of(lv).provider("places") as ValleyPlaces
	var enc := ValleyLife.of(lv).provider("wild") as WildEncounters
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	if lv.world.region == null or wild == null or enc == null or tl == null:
		_ok("PS0", false, "the country stands with its places, encounters and towns", str([lv.world.region, wild, enc, tl]))
		await _end()
		return
	enc._ensure_roads(lv)
	var six := [0, [], 0, 0]
	var sums := {"PS1": [0, [], 0], "PS2": [0, [], 0], "PS3": [0, [], 0], "PS4": [0, [], 0]}
	for day in DAYS:
		wild.ensure_plan(lv)
		ValleyPlaces.planted_two_truths = true      # the camp's own card too, as it is when the first line is over
		wild._speed = 0.0 if day % 2 == 0 else ValleyPlaces.RUN_MPS + 1.0
		var got := {"PS1": _tables(wild), "PS2": _places(wild), "PS3": _edges(wild, enc), "PS4": _town_doors(tl)}
		for k: String in got:
			sums[k][0] += int(got[k][0])
			for b: Array in got[k][1]:
				(sums[k][1] as Array).append(["day %d" % day] + b)
			sums[k][2] += int(got[k][2]) if (got[k] as Array).size() > 2 else 0
		var bt := _battles(wild)
		six = [six[0] + bt[0], (six[1] as Array) + (bt[1] as Array), six[2] + bt[2], six[3] + bt[3]]
		if day < DAYS - 1:
			ValleyOrientation.pass_minutes(lv, 1440)
			await _settle(20)
			await _clear()
	var what := {"PS1": "how far a place is heard and seen", "PS2": "what the places offer", "PS3": "how far off the towns and places are", "PS4": "what the towns' doors offer"}
	for k: String in sums:
		var s: Array = sums[k]
		_ok(k, int(s[0]) > 200 and (s[1] as Array).is_empty() and (k in ["PS1", "PS3"] or int(s[2]) > 50), what[k] + ", the short way and the long, over %d days" % DAYS,
			"%d asked, %d offers, %d differ: %s" % [s[0], s[2], (s[1] as Array).size(), str((s[1] as Array).slice(0, 3)).left(700)])
	_ok("PS6", int(six[2]) > 0 and int(six[3]) > 0 and (six[1] as Array).is_empty(), "the years since a battle, asked alone and out of all the lore",
		"%d asked, %d with a battle, %d bodies' states, %d differ: %s" % [six[0], six[2], six[3], (six[1] as Array).size(), str((six[1] as Array).slice(0, 3))])
	var ea := _earth() if lv.world.earth != null else [0, ["no earth"], 0]
	_ok("PS5", int(ea[2]) > 10 and (ea[1] as Array).is_empty(), "dug ground is never called clear", "%d asked, %d holes, %d wrong: %s" % [ea[0], ea[2], (ea[1] as Array).size(), str((ea[1] as Array).slice(0, 3))])

	wild._speed = 0.0                       # (running, nobody hears farther than a step)
	wild._plan_reach[0] += 1.0
	var p1 := (_tables(wild)[1] as Array).size()
	var p2 := (_places(wild)[1] as Array).size()
	wild._sync_plan_index()
	for i in tl._town_r.size():
		tl._town_r[i] = maxf(tl._town_r[i] - 6.0, 0.0)
	var p4 := (_town_doors(tl)[1] as Array).size()
	tl._rebuild_town_bounds()
	var p5 := 0
	if lv.world.earth != null:
		lv.world.earth.ledger._has_tops = false
		for tc: Vector2i in lv.world.earth.ledger.tops:
			p5 += int(lv.world.earth.ledger.clear_at((tc.x + 0.5) * EarthLedger.CELL, (tc.y + 0.5) * EarthLedger.CELL))
		lv.world.earth.ledger._has_tops = true
	_ok("PSp", p1 > 0 and p2 > 0 and p4 > 0 and p5 > 0, "PLANTED: each shortcut gone wrong is found", "tables %d, offers %d, doors %d, earth %d" % [p1, p2, p4, p5])
	await _end()
