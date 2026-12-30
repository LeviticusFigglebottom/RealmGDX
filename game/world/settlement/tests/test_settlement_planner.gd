extends SceneTree
## Gates for the outlying settlements' planner (docs/slice/b1/SETTLEMENTS.md):
##   1 the same seed and plan give the same settlements and sites (digest); every outlying hamlet has one;
##   2 a site plan a builder can stand on: footprints apart, off every road and street, dry, every pad allowed, every
##     site within reach of its centre (PADS.md 2), every front door facing a street it can walk to;
##   3 no two settlements of a valley share a form, none has the hub's, and every pair is unlike by measurement,
##     over a sweep of seeds;
##   4 the settlement settings are obeyed: settlement.density (how many), rural_spread (how spread), max_wealth,
##     identity_strength 0 (no chaos: still valid), a Chronicle culture (the buildings' style follows it);
##   5 cost: the planner's main-thread time per settlement.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_planner.gd

const D := preload("res://world/region/region_design.gd")
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const MIN_FORM_DISTANCE := 1.5
const SPOTS_MAX := 450               # a settlement: 310 and 568 on 30 December
const POINTS_MAX := 800
const PEOPLES: Array[String] = ["hearthfolk", "imperial", "fenfolk", "clanfolk", "fjordfolk", "wellfolk", "forgefolk", "hedgefolk", "canopy_kin", "steppe_riders"]

var fails := 0
var checks := 0
var bel: ValleyLandscapeBuilder


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## The country the rows are about: the last near one, whose hamlets and villages are made by the shapes and the trades asked for here.
## Places made of quarters (RegionSwitch.QUARTERED) have their own suites (test_quarters, test_quarter_edge_places); here they get
## one row: houses, roads, doors, pads.
var rev := RegionSwitch.GROUNDED


func _design(seed_v: int, overrides := {}, knobs := {}, facts := {}) -> RegionDesign:
	var d := RegionDesign.new()
	d.settlement_knobs = knobs
	d.settlement_facts = facts
	d.country_rev = rev
	d.setup(bel, seed_v, D.make_plan(seed_v, [], 0, overrides, "?", rev), true)
	return d


static func digest(d: RegionDesign) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	for rec: Dictionary in d.settlement_recs:
		var r2 := rec.duplicate()
		r2.erase("fit")
		c.update(JSON.stringify(_plain(r2), "", true, true).to_utf8_buffer())
	c.update(d.site_pads.to_byte_array())
	return c.finish().hex_encode().substr(0, 16)


static func _plain(v: Variant) -> Variant:
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			o[str(k)] = _plain(v[k])
		return o
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _plain(x))
	if v is Vector2:
		return [snappedf((v as Vector2).x, 1.0 / 64.0), snappedf((v as Vector2).y, 1.0 / 64.0)]
	if v is PackedVector2Array:
		return _plain(Array(v))
	if v is Rect2:
		return _plain([(v as Rect2).position, (v as Rect2).size])
	if v is float:
		return snappedf(v, 1.0 / 64.0)
	return v


## The hamlets of `cul` on the ground of `seeds` with homes outside them, into `out`; `n`: hamlets and homes looked at.
func _strays(cul: String, seeds: Array, out: Array[String], n: Array) -> void:
	SettlementPlanner.tool_facts = [{"culture": cul}, {"culture": cul}, {"culture": cul}, {"culture": cul}]
	for sv: int in seeds:
		for rec: Dictionary in _design(sv).settlement_recs:
			if not String(rec.get("tier", "")) in ["hamlet", "farmstead"] or String(rec["culture"]) != cul:
				continue
			var homes := (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "home")
			var away := homes.filter(func(b: Dictionary) -> bool: return String(b.get("district", "")) == "outside").size()
			n[0] += 1
			n[1] += homes.size()
			if away > 0:
				out.append("%s seed %d %s: %d of %d" % [cul, sv, rec["id"], away, homes.size()])
	SettlementPlanner.tool_facts = []


## Villages of the shape met least so far, wherever these countries' ground offers it: how many of each, and which have homes outside.
func _shapes(seeds: Array, kept: Dictionary, out: Array[String]) -> void:
	var rules: Dictionary = SettlementPlanner.shaped_rules()["village_shapes"]["shapes"]
	for sv: int in seeds:
		var over := {"world.climate": ["temperate", "cold", "warm", "hot"][sv % 4]}
		var d := _design(sv, over)
		var plan := RegionDesign.make_plan(sv, [], 0, over, "?", rev)
		var given := kept.duplicate()
		var ids: Array = []
		for h: Dictionary in plan["hamlets"]:
			if bool(h.get("hub", false)) or String(h["id"]) == "hub":
				continue
			var li := VillageShape.lie(d, h["pos"])
			var best := ""
			for k: String in rules:
				if not VillageShape.can(rules[k], li):
					continue
				var less := int(given.get(k, 0)) - int(given.get(best, 0))      # of two met as often, the one that asks more of its ground
				if best == "" or less < 0 or less == 0 and (rules[k] as Dictionary).get("when", {}).size() > (rules[best] as Dictionary).get("when", {}).size():
					best = k
			given[best] = int(given.get(best, 0)) + 1
			h["tier"] = 1
			h["shape"] = best
			ids.append(String(h["id"]))
		var d2 := RegionDesign.new()
		d2.country_rev = rev
		d2.setup(bel, sv, plan, true)
		for rec: Dictionary in d2.settlement_recs:
			if String(rec.get("tier", "")) != "village" or not ids.has(String(rec["hamlet_id"])):
				continue
			var sh := String(rec.get("shape", ""))
			kept[sh] = int(kept.get(sh, 0)) + 1
			var homes := (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "home")
			var away := homes.filter(func(b: Dictionary) -> bool: return String(b.get("district", "")) == "outside").size()
			if away > 0:
				out.append("%s %s seed %d %s: %d of %d" % [sh, rec["culture"], sv, rec["hamlet_id"], away, homes.size()])
			# the road from outside runs into its street without a break
			for rd: Dictionary in plan["roads"]:
				var way: PackedVector2Array = rd["points"]
				if SettlementPlanner.poly_dist(rec["pos"], way) > 6.0:
					continue
				var off := 0
				var m := 0.0
				while m < SettlementPlanner.poly_len(way):
					var p: Vector2 = SettlementPlanner.poly_at(way, m)[0]
					m += 2.0
					if p.distance_to(rec["pos"]) < 140.0 and not (rec["square"] as Rect2).grow(3.0).has_point(p) and d2._query_river_info(p.x, p.y).x > 6.0:
						off += 0 if bool(d2.way_at(p.x, p.y)[0]) else 1
				if off > 0:
					out.append("%s seed %d %s: %d m of the road %s are not laid" % [sh, sv, rec["hamlet_id"], off * 2, rd["id"]])


## Mean distance of a settlement's buildings from its centre.
static func _extent(rec: Dictionary) -> float:
	var t := 0.0
	for b: Dictionary in rec["buildings"]:
		t += (b["pos"] as Vector2).distance_to(rec["pos"])
	return t / maxf(float((rec["buildings"] as Array).size()), 1.0)


func _road_edge(d: RegionDesign, p: Vector2) -> float:
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	d._road(p.x, p.y, o)
	return o[RegionDesign.O_ROAD]


## The road or lane that the outline of `b` touches, each quarter of a metre of it asked; "" where it stands clear.
func _outline_hit(d: RegionDesign, rec: Dictionary, b: Dictionary) -> String:
	var hl := SettlementPlanner.own_half(b)
	var c := PackedVector2Array()
	for q: Vector2 in [Vector2(-hl.x, -hl.y), Vector2(hl.x, -hl.y), hl, Vector2(-hl.x, hl.y)]:
		c.append((b["pos"] as Vector2) + SettlementPlanner.in_world(b, q))
	for i in 4:
		var n := ceili(c[i].distance_to(c[(i + 1) % 4]) * 4.0)
		for k in n:
			var p := c[i].lerp(c[(i + 1) % 4], float(k) / float(n))
			if _road_edge(d, p) < 0.0:
				return "a road at (%.1f, %.1f)" % [p.x, p.y]
			for st: Dictionary in rec["streets"]:
				if not bool(st["real"]) and SettlementPlanner.poly_dist(p, st["points"]) < float(st["half_width"]):
					return "a lane"
	return ""


static func _dear(spots: float, points: float) -> bool:
	return spots > SPOTS_MAX or points > POINTS_MAX


## Section 2 for one design: returns the number of faults found (printed).
func _check_plan(d: RegionDesign, label: String) -> int:
	var bad := 0
	var said := 0
	var say := func(t: String) -> void:
		if said < 6:
			print("       %s: %s" % [label, t])
		said += 1
	for rec: Dictionary in d.settlement_recs:
		var bs: Array = rec["buildings"]
		if bs.size() < 4:
			bad += 1
			say.call("%s has only %d buildings" % [rec["id"], bs.size()])
		var rects: Array[Rect2] = []
		for b: Dictionary in bs:
			var wh: Vector2 = b["half"]
			rects.append(Rect2((b["pos"] as Vector2) - wh, wh * 2.0))
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				if rects[i].grow(0.5).intersects(rects[j]) and SettlementCity.overlap(bs[i], bs[j], 0.25):
					bad += 1
					say.call("%s and %s overlap" % [bs[i]["id"], bs[j]["id"]])
			# On its own ground, however it is turned (SettlementCity.foot_of): no road, no lane under it.
			# One of a quarter stands at any angle: its own outline, walked round, and it touches neither.
			var hit := _outline_hit(d, rec, bs[i]) if bs[i].has("dir") and not (rec.get("quarters", []) as Array).is_empty() else ""
			for rc: Rect2 in SettlementCity.foot_of(bs[i], -0.2) if not bs[i].has("dir") or (rec.get("quarters", []) as Array).is_empty() else []:
				for p: Vector2 in [rc.position, rc.end, Vector2(rc.position.x, rc.end.y), Vector2(rc.end.x, rc.position.y), rc.get_center()]:
					if _road_edge(d, p) < 0.3:
						hit = "a road at (%.1f, %.1f)" % [p.x, p.y]
					for st: Dictionary in rec["streets"]:
						if not bool(st["real"]) and SettlementPlanner.poly_dist(p, st["points"]) < float(st["half_width"]) - 0.05:
							hit = "a lane"
			if hit != "":
				bad += 1
				say.call("%s stands on %s" % [bs[i]["id"], hit])
			# The door faces a street: the nearest street point is nearer the door than the building's centre.
			var door: Vector2 = bs[i]["door"]
			var st2: Dictionary = rec["streets"][int(bs[i]["street"])]
			var dd := SettlementPlanner.poly_dist(door, st2["points"])
			var dc := SettlementPlanner.poly_dist(bs[i]["pos"], st2["points"])
			if not (dd < dc) or dd > float(st2["half_width"]) + 12.0:
				bad += 1
				say.call("%s's door does not face its street (door %.1f m, centre %.1f m)" % [bs[i]["id"], dd, dc])
			if d._query_river_info(door.x, door.y).x < 4.0:
				bad += 1
				say.call("%s's door is at the river" % bs[i]["id"])
	for st3: Dictionary in d.sites:
		if String(st3.get("kind", "")) != "settlement":
			continue
		var pads: PackedFloat64Array = st3["pads"]
		for p in range(0, pads.size(), 8):
			if not RegionSites.pad_allowed(d, pads, p):
				bad += 1
				say.call("%s has a pad the site rule refuses" % st3["id"])
		if float(st3["reach"]) > 64.0:
			bad += 1
			say.call("%s reaches %.0f m from its centre" % [st3["id"], float(st3["reach"])])
	return bad


func _run() -> void:
	bel = ValleyLandscapeBuilder.new()
	bel.prepare(1)
	# ---- 1 determinism
	var t0 := Time.get_ticks_usec()
	var d1 := _design(1)
	var setup_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var d1b := _design(1)
	_ok(digest(d1) == digest(d1b) and d1.settlement_recs.size() > 0, "the same seed gives the same settlements (digest %s)" % digest(d1))
	_ok(d1.settlement_recs.size() == d1.hamlets.size(), "every outlying hamlet is a settlement (%d of %d)" % [d1.settlement_recs.size(), d1.hamlets.size()])
	var d2 := _design(2)
	_ok(digest(d2) != digest(d1), "another seed, other settlements")
	var farm := 0
	for st: Dictionary in d1.sites:
		if String(st.get("kind", "")) == "farmstead":
			farm += 1
	_ok(farm == 1, "the proof farmstead still stands beside them")
	# The plan's dungeon sites have entrances, on allowed pads, their mouths toward the trail.
	var ent_ok := 0
	for e: Dictionary in d1.entrances:
		var good := true
		for st6: Dictionary in d1.sites:
			if String(st6["id"]) == String(e["id"]):
				var pp: PackedFloat64Array = st6["pads"]
				for q in range(0, pp.size(), 8):
					good = good and RegionSites.pad_allowed(d1, pp, q)
		var trail_near := INF
		for rd: Dictionary in d1.plan["roads"]:
			trail_near = minf(trail_near, SettlementPlanner.poly_dist(e["mouth"], rd["points"]))
		# The trail ends at the site itself, so the mouth is compared with the point behind the arch, not the centre.
		var back: Vector2 = (e["pos"] as Vector2) * 2.0 - (e["mouth"] as Vector2)
		var trail_far := INF
		for rd2: Dictionary in d1.plan["roads"]:
			trail_far = minf(trail_far, SettlementPlanner.poly_dist(back, rd2["points"]))
		if good and trail_near <= trail_far:
			ent_ok += 1
	_ok(d1.entrances.size() > 0 and ent_ok == d1.entrances.size(), "%d of %d dungeon sites have an entrance, %d facing their trail on allowed pads" % [d1.entrances.size(), (d1.plan["sites"] as Array).size(), ent_ok])
	# ---- 2 and 3 over the sweep
	var faults := 0
	var min_d := INF
	var shared := 0
	var hub_form := 0
	var forms := {}
	var hub: Dictionary = SettlementPlanner.rules()["hub_form"]
	var total_b := 0
	var n_set := 0
	var plan_ms := 0.0
	var most_spots := 0.0
	var most_points := 0.0
	var water_n := 0
	var water_far := 0
	var water_worst := 0.0
	var water_lines: Array[String] = []
	var no_landmark: Array[String] = []
	for sv in SEEDS:
		var d := d1 if sv == 1 else d2 if sv == 2 else _design(sv)
		faults += _check_plan(d, "seed %d" % sv)
		var recs := d.settlement_recs
		var seen := {}
		for i in recs.size():
			var sg: Dictionary = recs[i]["signature"]
			var fk := "%s|%s" % [sg["pattern"], sg["centre"]]
			forms[fk] = int(forms.get(fk, 0)) + 1
			if seen.has(fk):
				shared += 1
			seen[fk] = true
			if String(sg["pattern"]) == String(hub["pattern"]) and String(sg["centre"]) == String(hub["centre"]):
				hub_form += 1
			total_b += int(sg["buildings"])
			n_set += 1
			var has_lm := false
			for b: Dictionary in recs[i]["buildings"]:
				has_lm = has_lm or String(b["role"]) == "landmark"
			if not has_lm:
				no_landmark.append("seed %d %s" % [sv, String(recs[i]["id"])])
			for b: Dictionary in recs[i]["buildings"]:      # water work by the water (trades[].work_by_water)
				var tr_w: Array = []
				for t: Dictionary in SettlementPlanner.rules()["trades"]:
					if String(t["id"]) == String(recs[i].get("trade", "")):
						tr_w = t.get("work_by_water", [])
				if tr_w.has(String(b["type"])):
					var bp: Vector2 = b["pos"]
					var dw := float(SettlementPlanner.RegionPlan.river_at(d.plan, bp.x, bp.y)["edge_m"])
					var dc := float(SettlementPlanner.RegionPlan.river_at(d.plan, (recs[i]["pos"] as Vector2).x, (recs[i]["pos"] as Vector2).y)["edge_m"])
					water_n += 1
					water_worst = maxf(water_worst, dw)
					water_lines.append("seed %d %s %s %.0f m from the river (centre %.0f m)" % [sv, String(recs[i]["id"]), String(b["type"]), dw, dc])
					if dw > dc:
						water_far += 1
			for j in range(i + 1, recs.size()):
				min_d = minf(min_d, SettlementPlanner.form_distance(sg, recs[j]["signature"]))
		var t1 := Time.get_ticks_usec()
		d.sites = []
		d.site_pads = PackedFloat64Array()
		SettlementPlanner._Ctx.spots = 0
		SettlementPlanner._Ctx.points = 0
		SettlementPlanner.plan_all(d)
		most_spots = maxf(most_spots, SettlementPlanner._Ctx.spots / maxf(float(recs.size()), 1.0))
		most_points = maxf(most_points, SettlementPlanner._Ctx.points / maxf(float(recs.size()), 1.0))
		plan_ms = maxf(plan_ms, (Time.get_ticks_usec() - t1) / 1000.0 / maxf(float(recs.size()), 1.0))
	_ok(faults == 0, "%d settlements over seeds %s: %d faults in footprints, roads, doors, pads and reach" % [n_set, str(SEEDS), faults])
	_ok(shared == 0 and hub_form == 0, "no two settlements of a valley share a form (%d shared), none has the hub's (%d); forms seen %s" % [shared, hub_form, str(forms)])
	_ok(min_d >= MIN_FORM_DISTANCE, "every pair of a valley is unlike by measurement: least form distance %.2f (gate %.1f)" % [min_d, MIN_FORM_DISTANCE])
	_ok(no_landmark.is_empty(), "every settlement has its landmark, the thing worth the ride (without: %s)" % str(no_landmark))
	for wl in water_lines:
		print("  ", wl)
	_ok(water_far == 0, "%d water works (fishery): %d stand farther from the river than their settlement's centre; worst %.0f m" % [water_n, water_far, water_worst])
	_ok(total_b >= n_set * 5, "on average %.1f buildings a settlement" % (float(total_b) / maxf(float(n_set), 1.0)))
	# A hamlet is one place, whoever lives there: on the same ground no house of any people stands down the road outside it.
	# Planted: without the verge a people that builds close to the street finds no room on a lane that runs aslant.
	var strays: Array[String] = []
	var seen_n := [0, 0]
	for cul: String in PEOPLES:
		_strays(cul, [1, 2, 3, 4] + ([5, 6, 7, 8] if cul in ["imperial", "fenfolk"] else []), strays, seen_n)      # the two with the largest houses
	_ok(strays.is_empty() and seen_n[0] >= PEOPLES.size() * 10, "no house of %d hamlets of %d peoples (%d homes) stands outside its hamlet %s" % [seen_n[0], PEOPLES.size(), seen_n[1], str(strays)])
	var planted: Array[String] = []
	SettlementCity.tool_no_verge = true
	_strays("imperial", [1, 2, 3, 4], planted, [0, 0])
	SettlementCity.tool_no_verge = false
	_ok(planted.size() >= 2, "planted: hamlets that string out along the road are found (%d)" % planted.size())
	# A village keeps its shape: whichever of them it has, its homes stand in it and not in a row down the road.
	var kept := {}
	var spilled: Array[String] = []
	const Planner := preload("res://world/region/region_planner.gd")
	Planner.tool_villages = range(8)             # on ground chosen for villages, by the water and on slopes too
	_shapes([1, 2, 3, 4, 5, 6], kept, spilled)
	Planner.tool_villages = []
	_ok(spilled.is_empty() and kept.size() == (SettlementPlanner.shaped_rules()["village_shapes"]["shapes"] as Dictionary).size(),
		"every shape a village may have is met (villages of each: %s), and none spills down the road %s" % [str(kept), str(spilled)])
	# ---- 4 settings
	var dense := _design(1, {"settlement.density": 3.0})
	_ok(dense.settlement_recs.size() == 4 and d1.settlement_recs.size() == 3, "settlement.density 3: %d settlements (default %d)" % [dense.settlement_recs.size(), d1.settlement_recs.size()])
	# Over seeds 1 to 4 (one seed's three settlements were too few: a short street that runs out of frontage, or a
	# longer one that takes more houses, moved the mean of one seed by more than the knob's effect).
	var nn0 := 0.0
	var nn1 := 0.0
	var nn_n := 0
	var ex0 := 0.0
	var ex1 := 0.0
	for sv_n in [1, 2, 3, 4]:
		var base_n := d1 if sv_n == 1 else d2 if sv_n == 2 else _design(sv_n)
		var wide := _design(sv_n, {}, {"rural_spread": 2.0})
		for k in mini(base_n.settlement_recs.size(), wide.settlement_recs.size()):
			nn0 += float(base_n.settlement_recs[k]["signature"]["mean_nn"])
			nn1 += float(wide.settlement_recs[k]["signature"]["mean_nn"])
			nn_n += 1
			ex0 += _extent(base_n.settlement_recs[k])
			ex1 += _extent(wide.settlement_recs[k])
	# Two measures: how far the houses stand from the centre (the settlement's reach), and from their nearest neighbour
	# (on a two-sided street that is the house across it, which the spacing hardly moves, so its bar is lower).
	_ok(ex1 > ex0 * 1.2 and nn1 > nn0 * 1.05, "rural_spread 2 spreads the plots over %d settlements of seeds 1 to 4: mean distance from the centre %.1f m (default %.1f m), mean nearest neighbour %.1f m (default %.1f m)" % [nn_n, ex1 / maxf(nn_n, 1), ex0 / maxf(nn_n, 1), nn1 / maxf(nn_n, 1), nn0 / maxf(nn_n, 1)])
	var poor := _design(1, {}, {"max_wealth": 0})
	var all_poor := true
	for rec: Dictionary in poor.settlement_recs:
		all_poor = all_poor and int(rec["wealth"]) == 0
	_ok(all_poor, "max_wealth 0: every settlement is poor")
	var calm := _design(1, {}, {"identity_strength": 0.0})
	_ok(_check_plan(calm, "calm") == 0 and digest(calm) == digest(_design(1, {}, {"identity_strength": 0.0})), "identity_strength 0: valid and repeatable")
	var sid := int(d1.hamlets[0].get("settlement_id", 0))
	var facts := {sid: {"culture": "fjordfolk"}}
	var told := _design(1, {}, {}, facts)
	var styled := 0
	var structures := 0
	for st4: Dictionary in told.sites:
		if String(st4.get("settlement", "")) != String(told.settlement_recs[0]["id"]):
			continue
		for p: Dictionary in st4["parts"]:
			if String(p["kind"]) == "structure":
				structures += 1
				if String((p.get("style", {}) as Dictionary).get("culture", "")) == "fjordfolk":
					styled += 1
	_ok(String(told.settlement_recs[0]["culture"]) == "fjordfolk" and styled == structures and structures > 0, "a Chronicle culture is obeyed: %d of %d buildings styled fjordfolk" % [styled, structures])
	var big := _design(1, {}, SettlementPlanner.knobs_from({"settlement.size_distribution": "few_large"}))
	var small := _design(1, {}, SettlementPlanner.knobs_from({"settlement.size_distribution": "many_small"}))
	var nb := 0
	var ns := 0
	for k2 in big.settlement_recs.size():
		nb += (big.settlement_recs[k2]["buildings"] as Array).size()
		ns += (small.settlement_recs[k2]["buildings"] as Array).size()
	_ok(nb > ns, "settlement.size_distribution: few_large %d buildings, many_small %d" % [nb, ns])
	_ok(int(SettlementPlanner.knobs_from({"settlement.max_tier": "hamlet"})["max_wealth"]) == 0 and int(SettlementPlanner.knobs_from({})["max_wealth"]) == 3, "settlement.max_tier maps to the wealth cap")
	# The biome: every building is styled by its own hamlet's biome, and a colder valley changes it.
	var cold := _design(1, {"world.climate": "frozen"})
	var bio_ok := true
	var changed := 0
	for dd: RegionDesign in [d1, cold]:
		for st5: Dictionary in dd.sites:
			for p2: Dictionary in st5["parts"]:
				if p2.has("style"):
					var rec2: Dictionary = {}
					for rr: Dictionary in dd.settlement_recs:
						if String(rr["id"]) == String(st5["settlement"]):
							rec2 = rr
					bio_ok = bio_ok and String(p2["style"]["biome"]) == String(rec2.get("biome", "?")) and String(rec2.get("biome", "")) == dd.biome_at((rec2["pos"] as Vector2).x, (rec2["pos"] as Vector2).y)
	for k3 in mini(d1.settlement_recs.size(), cold.settlement_recs.size()):
		if String(d1.settlement_recs[k3]["biome"]) != String(cold.settlement_recs[k3]["biome"]):
			changed += 1
	_ok(bio_ok and changed > 0, "buildings follow their hamlet's biome; world.climate frozen changes %d hamlet biome(s) (%s)" % [changed, str(cold.settlement_recs.map(func(x: Dictionary) -> String: return String(x["biome"])))])
	# ---- 5 places made of quarters
	rev = RegionSwitch.QUARTERED
	var q_bad := 0
	var q_n := 0
	for sv_q in SEEDS:
		var dq := _design(sv_q)
		q_bad += _check_plan(dq, "quarters, seed %d" % sv_q)
		q_n += dq.settlement_recs.size()
		if sv_q == SEEDS[0]:
			var moved: Dictionary = (dq.settlement_recs[0]["buildings"][0] as Dictionary).duplicate()
			var on: PackedVector2Array = dq.settlement_recs[0]["streets"][int(moved["street"])]["points"]
			moved["pos"] = SettlementPlanner.poly_at(on, 6.0)[0] + SettlementPlanner.in_world(moved, Vector2(SettlementPlanner.own_half(moved).x, 0.0))      # its side wall on the way's middle
			_ok(_outline_hit(dq, dq.settlement_recs[0], moved) != "", "planted: a house with its side wall in the way is seen")
	rev = RegionSwitch.GROUNDED
	_ok(q_bad == 0 and q_n > n_set, "%d places made of quarters over the same seeds: %d faults in footprints, roads, doors, pads and reach" % [q_n, q_bad])
	# ---- 6 cost
	print("     design setup with settlements %.0f ms; planner at most %.1f ms a settlement" % [setup_ms, plan_ms])
	print("     at most %.0f places tried and %.0f points looked at a settlement" % [most_spots, most_points])
	_ok(most_spots > 0 and not _dear(most_spots, most_points), "it does no more work than it did (at most %d places tried, %d points looked at a settlement)" % [SPOTS_MAX, POINTS_MAX])
	_ok(_dear(most_spots * 2.0, most_points) and _dear(most_spots, most_points * 2.0), "planted: twice the work is seen")
	# A clock on a shared box goes red by chance: there it is told, and it is a gate where the machine is our own.
	if OS.get_name() == "Windows":
		_ok(plan_ms < 400.0, "the planner costs %.1f ms a settlement at load (gate 400 ms)" % plan_ms)
	print("SETTLEMENT PLANNER: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
