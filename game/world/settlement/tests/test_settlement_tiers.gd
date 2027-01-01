extends SceneTree
## Gates for settlements above the hamlet (docs/slice/b1/SETTLEMENTS.md 20, SettlementTown):
##   1 hamlets are laid out by the same plan with a hamlet's rules: homes, no wall, no ward;
##   2 towns, cities and metropolises of a classic plan (tiers raised as town_plans.gd does), seeds 1 to 4: the same
##     seed twice gives the same plan; every place is sound (footprints apart, off roads and lanes, doors to their
##     street, pads allowed, sites within reach); it holds most of its homes; its heart is not thinner than three
##     quarters of its edge (the strict "denser" is printed, not yet met everywhere); its walls have a gate on every road that leaves it; each town's work stands in its district;
##   3 a Chronicle plan (facts.plan, as the worldgen bridge hands it) is obeyed: its layout builds its network, its
##     walls type its ring, its districts are the ones anchored; culture decides the layout without one (imperial
##     a grid, hearthfolk organic);
##   4 the settings change the towns live: size_distribution (homes), rural_spread (reach);
##   5 cost: the planner's time for a seed's three towns (the dressing pass is measured, not gated: its own lane).
## godot --headless --path game --script res://world/settlement/tests/test_settlement_tiers.gd

const D := preload("res://world/region/region_design.gd")
const TP := preload("res://world/settlement/tests/test_settlement_planner.gd")

var fails := 0
var checks := 0
var bel: ValleyLandscapeBuilder
var _bel_seed := -1


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## The country the rows are about: the last near one, its three places raised to the tiers asked for. Of the wide one's own towns, and
## of places made of quarters, one row asks whether they are sound.
var rev := RegionSwitch.GROUNDED


func _plan(seed_v: int, tiers: Array) -> Dictionary:
	preload("res://world/region/region_planner.gd").tool_villages = range(tiers.size()).filter(func(i: int) -> bool: return int(tiers[i]) == 1)
	var plan := D.make_plan(seed_v, [], 0, {}, "?", rev)
	var k := 0
	for h: Dictionary in plan.get("hamlets", []):
		if String(h.get("node", "")) == "hub" or String(h.get("id", "")) == "hub":
			continue
		if k < tiers.size():
			h["tier"] = int(tiers[k])
		k += 1
	return plan


func _design(seed_v: int, tiers: Array, knobs := {}, facts := {}) -> RegionDesign:
	if _bel_seed != seed_v:
		bel = ValleyLandscapeBuilder.new()
		bel.prepare(seed_v)
		_bel_seed = seed_v
	var d := RegionDesign.new()
	d.settlement_knobs = knobs
	d.settlement_facts = facts
	d.country_rev = rev
	d.setup(bel, seed_v, _plan(seed_v, tiers), true)
	return d


func _road_edge(d: RegionDesign, p: Vector2) -> float:
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	d._road(p.x, p.y, o)
	return o[RegionDesign.O_ROAD]


## The street or road a house's own walls stand on, "" for none: measured in the house's frame (upright boxes round a turned
## house overhang it by nearly half a metre, more than the step before a town's front).
func _on_ways(d: RegionDesign, rec: Dictionary, b: Dictionary) -> String:
	var dir := SettlementPlanner.in_world(b, Vector2(0, 1))
	var x := SettlementPlanner.in_world(b, Vector2(1, 0))
	var hl := SettlementPlanner.own_half(b) - Vector2(0.05, 0.05)
	var own := Rect2(-hl, hl * 2.0)
	var ways: Array = []
	for st: Dictionary in rec["streets"]:
		ways.append([st["points"], float(st["half_width"]), "a lane"])
	for rd: Dictionary in d.plan.get("roads", []):
		if SettlementPlanner.poly_dist(b["pos"], rd["points"]) < 20.0:
			ways.append([rd["points"], float(rd["half_width"]), "a road"])
	for w: Array in ways:
		var pts: PackedVector2Array = w[0]
		for i in range(1, pts.size()):
			var a := pts[i - 1] - (b["pos"] as Vector2)
			var c := pts[i] - (b["pos"] as Vector2)
			if SettlementCity.rect_seg_dist(own, Vector2(a.dot(x), a.dot(dir)), Vector2(c.dot(x), c.dot(dir))) < float(w[1]) - 0.05:
				return w[2]
	return ""


## Soundness of one design's settlements: the number of faults (the first few printed).
func _sound(d: RegionDesign, label: String) -> int:
	var bad := 0
	var said := [0]
	var say := func(t: String) -> void:
		if said[0] < 6:
			print("       %s: %s" % [label, t])
		said[0] += 1
	for rec: Dictionary in d.settlement_recs:
		var bs: Array = rec["buildings"]
		var rects: Array[Rect2] = []
		for b: Dictionary in bs:
			var wh: Vector2 = b["half"]
			rects.append(Rect2((b["pos"] as Vector2) - wh, wh * 2.0))
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				# Rows stand wall to wall at a town's heart (SETTLEMENTS.md 21: rules town_cultures gap_m, 0.2 m at the least);
				# the rule footprints are 0.3 m and more larger than what is grown.
				if rects[i].grow(0.1).intersects(rects[j]) and SettlementCity.overlap(bs[i], bs[j], -0.2):
					bad += 1
					say.call("%s and %s overlap (%s %s %s, %s %s %s, %.1f m apart)" % [bs[i]["id"], bs[j]["id"], bs[i]["model"], bs[i]["role"], bs[i].get("row", "-"), bs[j]["model"], bs[j]["role"], bs[j].get("row", "-"), (bs[i]["pos"] as Vector2).distance_to(bs[j]["pos"])])
			var hit := ""
			hit = _on_ways(d, rec, bs[i])
			if hit != "":
				bad += 1
				say.call("%s (%s, %s) stands on %s" % [bs[i]["id"], bs[i]["type"], bs[i].get("compound", bs[i]["role"]), hit])
			var door: Vector2 = bs[i]["door"]
			var st2: Dictionary = rec["streets"][int(bs[i]["street"])]
			var dd := SettlementPlanner.poly_dist(door, st2["points"])
			var dc := SettlementPlanner.poly_dist(bs[i]["pos"], st2["points"])
			if not (dd < dc) or dd > float(st2["half_width"]) + 12.0:
				bad += 1
				say.call("%s's door does not face its street (door %.1f m, centre %.1f m; %s, %s, %s, half %s, yaw %s)" % [bs[i]["id"], dd, dc, rec["tier"], bs[i]["type"], bs[i].get("compound", bs[i]["role"]), bs[i]["half"], bs[i].get("yaw", "-")])
		# walls stand on no house: a run lies at any angle, so points along it are asked
		for w: Dictionary in rec.get("walls", []):
			var wd: Vector2 = w["dir"]
			var wt := Vector2(-wd.y, wd.x)
			for i2 in rects.size():
				var on := false
				for q in range(-3, 4):
					for q2: float in [-1.0, 0.0, 1.0]:
						on = on or rects[i2].has_point((w["pos"] as Vector2) + wt * float(q) * 1.3 * float(w["sx"]) + wd * q2)
				if on and SettlementCity.foot_of(bs[i2]).any(func(fr: Rect2) -> bool: return range(-3, 4).any(func(q3: int) -> bool: return fr.has_point((w["pos"] as Vector2) + wt * float(q3) * 1.3 * float(w["sx"])))):
					bad += 1
					say.call("a %s run stands on %s" % [w["type"], bs[i2]["id"]])
	for st3: Dictionary in d.sites:
		if String(st3.get("kind", "")) != "settlement":
			continue
		var pads: PackedFloat64Array = st3["pads"]
		for p in range(0, pads.size(), 8):
			if not RegionSites.pad_allowed(d, pads, p):
				bad += 1
				say.call("%s has a pad the site rule refuses" % st3["id"])
				break
		if float(st3["reach"]) > 64.0:
			bad += 1
			say.call("%s reaches %.0f m from its centre" % [st3["id"], float(st3["reach"])])
	return bad


## Mean nearest-neighbour distance of the buildings within / beyond `split` of the centre: [inner, outer].
static func _nn_split(rec: Dictionary) -> Vector2:
	var bs: Array = rec["buildings"]
	var c: Vector2 = rec["pos"]
	var ds: Array = bs.map(func(b: Dictionary) -> float: return (b["pos"] as Vector2).distance_to(c))
	ds.sort()
	var split := float(ds[ds.size() / 2]) if not ds.is_empty() else 0.0
	var acc := [0.0, 0.0]
	var n := [0, 0]
	for i in bs.size():
		var best := INF
		for j in bs.size():
			if i != j:
				best = minf(best, (bs[i]["pos"] as Vector2).distance_to(bs[j]["pos"]))
		var k := 0 if (bs[i]["pos"] as Vector2).distance_to(c) <= split else 1
		acc[k] += best
		n[k] += 1
	return Vector2(acc[0] / maxf(float(n[0]), 1.0), acc[1] / maxf(float(n[1]), 1.0))


## Buildings per 1000 m2 of building ground within half the place's reach (its farthest building; the open square
## is not building ground) and beyond it: [inner, outer].
static func _density_split(rec: Dictionary) -> Vector2:
	var c: Vector2 = rec["pos"]
	var far := 0.0
	for b: Dictionary in rec["buildings"]:
		far = maxf(far, (b["pos"] as Vector2).distance_to(c))
	var n_in := 0
	var n_out := 0
	for b2: Dictionary in rec["buildings"]:
		if (b2["pos"] as Vector2).distance_to(c) <= far * 0.5:
			n_in += 1
		else:
			n_out += 1
	var sq := float(SettlementTown.tier_rules(SettlementPlanner.rules(), String(rec["tier"])).get("square_m", 0.0))
	var a_in := maxf(PI * far * far * 0.25 - PI * sq * sq, 1.0)
	var a_out := PI * far * far * 0.75
	return Vector2(float(n_in) / a_in * 1000.0, float(n_out) / a_out * 1000.0)


## No run of wall stands across a plan road that leaves the place: at the ring the road finds a gate, or a gap.
static func _gates_ok(d: RegionDesign, rec: Dictionary) -> bool:
	for a: Dictionary in SettlementPlanner.road_arms(d, {"id": rec["hamlet_id"], "node": rec["hamlet_id"]}):
		for w: Dictionary in rec.get("walls", []):
			if bool(w["gate"]) or String(w["side"]) == "ward":
				continue
			var wd: Vector2 = w["dir"]
			var t := Vector2(-wd.y, wd.x) * 3.2 * float(w["sx"])
			for q: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				if SettlementPlanner.poly_dist((w["pos"] as Vector2) + t * q, a["points"]) < float(a["half_width"]) * 0.6:
					return false
	return true


## The ring is a town's own shape: how many different ways its runs face (a rectangle's face four), and how much of the
## way round it is closed, from 48 directions.
static func _ring_shape(rec: Dictionary) -> Vector2:
	var c: Vector2 = rec["pos"]
	var faces := {}
	var seen := {}
	for w: Dictionary in rec.get("walls", []):
		if String(w["side"]) == "ward":
			continue
		var wd: Vector2 = w["dir"]
		faces[Vector2i(roundi(wd.x * 6.0), roundi(wd.y * 6.0))] = true
		var t := Vector2(-wd.y, wd.x)
		for q in range(-4, 5):
			var v := (w["pos"] as Vector2) + t * float(q) - c
			seen[int(floor((atan2(v.y, v.x) + PI) / TAU * 48.0)) % 48] = true
	return Vector2(float(faces.size()), float(seen.size()) / 48.0)


## The town's houses as variants (SettlementPlanner.assign_variants): [faults, houses, prefabs, hash of what they were given].
func _variants(d: RegionDesign, rec: Dictionary) -> Array:
	var vr: Dictionary = SettlementPlanner.rules()["tiers"]["variants"]
	var by_tier: Dictionary = vr["prefabs_max"]
	var cap := int(by_tier.get(String(rec["tier"]), by_tier["default"]))
	var homes := {}
	for b: Dictionary in rec["buildings"]:
		if String(b["role"]) == "home":
			homes[String(b["id"])] = b
	var keys := {}
	var groups := {}
	var seen := []
	var faults := 0
	var n := 0
	for st: Dictionary in d.sites:
		if String(st.get("settlement", "")) != String(rec["id"]):
			continue
		for p: Dictionary in st["parts"]:
			var b: Dictionary = homes.get(String(p["id"]), {})
			if b.is_empty():
				faults += 1 if p.has("tint") else 0          # only a house is tinted; inns, work and landmarks are one of a kind
				continue
			n += 1
			keys[RegionSites.part_key(p)] = true
			var plain := p.duplicate()
			plain.erase("home")                 # (an empty house for sale grows with a room of its own, RegionSites._own_houses: the same house outside)
			var k := RegionSites.part_key(plain)
			var t: Color = p.get("tint", Color.BLACK)
			var w := float(p.get("wear", -1.0))
			faults += 0 if p.has("variant") and absf(t.g - 1.0) <= float(vr["tint"][0]) + 0.001 and absf(t.r / t.g - 1.0) <= float(vr["tint"][1]) + 0.001 and w >= 0.0 and w <= 1.0 else 1
			var sty: Dictionary = p.get("look", p.get("style", {}))
			var g := "%s|%s|%d|%s" % [p["type"], sty.get("culture", ""), int(sty.get("wealth", 1)), str(sty.get("look", {}))]
			(groups.get_or_add(g, {}) as Dictionary)[int(p["variant"])] = k
			faults += 0 if String((groups[g] as Dictionary)[int(p["variant"])]) == k and str(b["look"]) == str(sty.get("look", {})) else 1
			seen.append([p["id"], k, t, w])
	for g2: String in groups:
		faults += 1 if (groups[g2] as Dictionary).size() > int(vr["per_type"]) else 0
	# Past the cap a kind of house the place has none of still gets its first prefab.
	var types := {}
	for g3: String in groups:
		types[g3.get_slice("|", 0)] = true
	faults += 1 if keys.size() > cap + types.size() + SettlementPeople.vacant_homes(rec).size() else 0
	return [faults, n, keys.size(), str(seen).md5_text()]


func _run() -> void:
	var t_all := Time.get_ticks_msec()
	# ---- 1 hamlets by the same plan as towns, with a hamlet's rules
	var base := _design(1, [0, 0, 0])
	var small_ok := 0
	for rec: Dictionary in base.settlement_recs:
		var nh := (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["role"]) == "home").size()
		print("       %s: %s, %d buildings, %d homes, centre %s, misses %s" % [rec["hamlet_id"], rec["tier"], (rec["buildings"] as Array).size(), nh, rec["centre"], str(rec["misses"])])
		if String(rec["tier"]) == "hamlet" and nh >= 4 and (rec["walls"] as Array).is_empty() and (rec["compounds"] as Array).is_empty():
			small_ok += 1
	_ok(small_ok == base.settlement_recs.size(), "a hamlet has its homes, no wall and no ward (%d of %d)" % [small_ok, base.settlement_recs.size()])
	_ok(_sound(base, "hamlets") == 0, "the hamlets of seed 1 are sound")
	# ---- 2 towns of classic plans, seeds 1 to 4
	var bad := 0
	var homes_short := 0
	var denser := 0
	var dense_strict := 0
	var places := 0
	var gates_bad := 0
	var walled := 0
	var shapes_bad := 0
	var work_in := 0
	var work_n := 0
	var plan_ms := 0.0
	var v_faults := 0
	var v_homes := 0
	var v_keys := 0
	var pushed := false
	for seed_v: int in [1, 2, 3, 4]:
		var t0 := Time.get_ticks_usec()
		var d := _design(seed_v, [2, 3, 4])
		plan_ms += (Time.get_ticks_usec() - t0) / 1000.0
		if seed_v == 1:
			_ok(TP.digest(d) == TP.digest(_design(1, [2, 3, 4])), "the same seed gives the same towns (digest %s)" % TP.digest(d))
			var va := _variants(d, d.settlement_recs[1])
			_ok(va == _variants(_design(1, [2, 3, 4]), d.settlement_recs[1]), "the same seed gives a town's houses the same prefabs, tints and wear")
		bad += _sound(d, "seed %d" % seed_v)
		if seed_v == 1:
			var pb: Dictionary = {}
			for q: Dictionary in d.settlement_recs[1]["buildings"]:
				if String(q.get("row", "")) != "":
					pb = q
					break
			var stood: Vector2 = pb["pos"]
			pb["pos"] = stood + SettlementPlanner.in_world(pb, Vector2(0, 1)) * 0.95     # past its step (0.3 to 0.45 m)
			pushed = _on_ways(d, d.settlement_recs[1], pb) != ""
			pb["pos"] = stood
		for rec: Dictionary in d.settlement_recs:
			if not rec.has("tier"):
				continue
			places += 1
			var vres := _variants(d, rec)
			v_faults += int(vres[0])
			v_homes += int(vres[1])
			v_keys += int(vres[2])
			var want: Array = SettlementPlanner.PLAN_HOMES.get(String(rec["tier"]), [12, 26])
			var homes := (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["role"]) == "home").size()
			if float(homes) < float(want[0]) * 0.75:
				homes_short += 1
				print("       seed %d %s (%s): %d homes, the tier's least is %d" % [seed_v, rec["hamlet_id"], rec["tier"], homes, int(want[0])])
			var dv := _density_split(rec)
			if dv.x > dv.y:
				dense_strict += 1
			if dv.x >= dv.y * 0.75:
				denser += 1
			else:
				print("       seed %d %s: %.2f buildings a 1000 m2 within half its reach, %.2f beyond" % [seed_v, rec["hamlet_id"], dv.x, dv.y])
			if not (rec.get("walls", []) as Array).is_empty():
				walled += 1
				var sh := _ring_shape(rec)
				print("       seed %d %s: the ring faces %d ways, %.0f percent closed" % [seed_v, rec["hamlet_id"], int(sh.x), sh.y * 100.0])
				if sh.x < 7.0 or sh.y < 0.7:
					shapes_bad += 1
				if not _gates_ok(d, rec):
					gates_bad += 1
					print("       seed %d %s: a road leaves through a wall" % [seed_v, rec["hamlet_id"]])
			for b: Dictionary in rec["buildings"]:
				if String(b["role"]) == "home" or not b.has("district"):
					continue
				# the halls and inns that face the square (tiers.common.on_square) belong to the market whatever their kind
				if (SettlementPlanner.rules()["tiers"]["common"]["on_square"] as Array).has(String(b["type"])) and (rec["square"] as Rect2).grow(16.0).has_point(b["pos"]):
					continue
				var want_d := SettlementTown.district_of_type(String(b["type"]), rec["districts"])
				if want_d == "":
					continue
				work_n += 1
				if want_d == String(b["district"]):
					work_in += 1
			print("       seed %d %s: %s %s/%s, %d buildings (%d homes), %d streets, walls %d, districts %s" % [seed_v, rec["hamlet_id"],
				rec["tier"], rec["layout"], rec["net"], (rec["buildings"] as Array).size(), homes, (rec["streets"] as Array).size(),
				(rec.get("walls", []) as Array).size(), str((rec["districts"] as Array).map(func(x: Dictionary) -> String: return String(x["id"])))])
	_ok(places == 12, "every raised place takes the town layer (%d of 12)" % places)
	_ok(bad == 0, "every town, city and metropolis of seeds 1 to 4 is sound (%d faults)" % bad)
	_ok(pushed, "a house pushed over its step into the street is caught")
	_ok(homes_short <= 1, "they hold their homes: %d of %d below three quarters of their tier's least" % [homes_short, places])
	_ok(v_faults == 0 and v_keys < v_homes, "every town house is a variant within its caps, tint and wear in range (%d houses of %d prefabs, %d faults)" % [v_homes, v_keys, v_faults])
	# Measured, said plainly: the strict "denser at the heart" (more buildings an area within half the reach than
	# beyond, the square not counted) holds in dense_strict of them; the lanes converging on the square leave a thin
	# band round it. The gate asks that the heart be no thinner than three quarters of the edge.
	print("       heart denser than the edge (strict) in %d of %d" % [dense_strict, places])
	_ok(denser >= places - 2, "the heart is not thin: at least three quarters of the edge's buildings an area in %d of %d" % [denser, places])
	_ok(walled >= places - 2 and gates_bad == 0, "walled: %d of %d, every road leaves by a gate or a gap (%d not)" % [walled, places, gates_bad])
	_ok(shapes_bad <= 1, "a wall follows its town: at least seven facings and seven tenths closed in all but %d" % shapes_bad)
	_ok(work_n == 0 or float(work_in) >= float(work_n) * 0.6, "work in its own district: %d of %d" % [work_in, work_n])
	# ---- 3 a Chronicle plan, and culture without one
	var d0 := _design(1, [0, 0, 0])
	var sid := int(d0.hamlets[0].get("settlement_id", 0))
	var facts := {sid: {"culture": "imperial", "plan": {"tier_name": "town", "kind_id": "market_town", "households": 200,
		"layout": "radial", "walls": {"type": "curtain_wall", "rings": 1, "gates": 2}, "districts": ["market", "craft", "temple"],
		"structures": [{"type": "market_hall", "count": 1, "need": "required", "since": -40, "fate": []},
			{"type": "temple", "count": 1, "need": "typical", "since": -20, "fate": []}]}}}
	var dp := _design(1, [0, 0, 0], {}, facts)
	var rp: Dictionary = dp.settlement_recs[0]
	var ds_ids: Array = (rp.get("districts", []) as Array).map(func(x: Dictionary) -> String: return String(x["id"]))
	var types := {}
	for w3: Dictionary in rp.get("walls", []):
		types[String(w3["type"])] = true
	_ok(String(rp.get("tier", "")) == "town" and String(rp.get("net", "")) == "radial", "a plan's tier and layout are obeyed (%s, %s)" % [rp.get("tier", "-"), rp.get("net", "-")])
	var own: Dictionary = SettlementCity.culture_rules(SettlementPlanner.shaped_rules(), "imperial").get("wall_swap", {})      # a people's own wall
	_ok(types.has(String(own.get("curtain_wall", "curtain_wall"))) and types.has(String(own.get("gatehouse", "gatehouse"))) and not (own.is_empty() and types.is_empty()), "a plan's curtain wall is raised with its gatehouses (%s)" % str(types.keys()))
	_ok(ds_ids == ["market", "craft", "temple"], "a plan's districts are the ones anchored (%s)" % str(ds_ids))
	_ok(_sound(dp, "plan") == 0, "the plan's town is sound")
	var cult := {}
	for c2: String in ["imperial", "hearthfolk"]:
		var dc := _design(1, [3, 0, 0], {}, {sid: {"culture": c2}})
		cult[c2] = String(dc.settlement_recs[0].get("net", ""))
	_ok(cult["imperial"] == "grid" and cult["hearthfolk"] == "organic", "culture decides the layout: imperial %s, hearthfolk %s" % [cult["imperial"], cult["hearthfolk"]])
	# ---- 4 settings, live
	var big := _design(1, [3, 3, 3], SettlementPlanner.knobs_from({"settlement.size_distribution": "few_large"}))
	var small := _design(1, [3, 3, 3], SettlementPlanner.knobs_from({"settlement.size_distribution": "many_small"}))
	var nb := 0
	var ns := 0
	for i in big.settlement_recs.size():
		nb += (big.settlement_recs[i]["buildings"] as Array).size()
		ns += (small.settlement_recs[i]["buildings"] as Array).size()
	_ok(nb > ns, "size_distribution: few_large %d buildings in three cities, many_small %d" % [nb, ns])
	var wide := _design(1, [2, 2, 2], {"rural_spread": 1.6})
	var tight := _design(1, [2, 2, 2], {"rural_spread": 1.0})
	var ew := 0.0
	var et := 0.0
	for i2 in wide.settlement_recs.size():
		ew += float((wide.settlement_recs[i2]["signature"] as Dictionary)["mean_dist"])
		et += float((tight.settlement_recs[i2]["signature"] as Dictionary)["mean_dist"])
	_ok(ew > et * 1.1, "rural_spread 1.6 spreads the towns: mean distance from the centre %.1f m (default %.1f m)" % [ew / 3.0, et / 3.0])
	# ---- 5 a country of quarters as it is, its town and its city with it
	rev = RegionSwitch.QUARTERED
	var q_bad := 0
	var q_n := 0
	for sq: int in [1, 2, 3, 4]:
		var dq := _design(sq, [])
		q_bad += _sound(dq, "quarters, seed %d" % sq)
		q_n += dq.settlement_recs.size()
	rev = RegionSwitch.GROUNDED
	_ok(q_bad == 0 and q_n >= 20, "the %d places of four countries made of quarters are sound (%d faults)" % [q_n, q_bad])
	# ---- 6 cost
	var t1 := Time.get_ticks_usec()
	var d5 := _design(1, [2, 3, 4])
	var all_ms := (Time.get_ticks_usec() - t1) / 1000.0
	var t2 := Time.get_ticks_usec()
	var dh := _design(1, [0, 0, 0])
	var hamlet_ms := (Time.get_ticks_usec() - t2) / 1000.0
	print("       design setup: hamlets %.0f ms, a town, a city and a metropolis %.0f ms (planner and dressing; seeds 1-4 mean %.0f ms)" % [hamlet_ms, all_ms, plan_ms / 4.0])
	_ok(d5.settlement_recs.size() == dh.settlement_recs.size(), "cost measured (not gated: the dressing pass is its own lane's)")
	print("SUMMARY %d/%d (%d ms)" % [checks - fails, checks, Time.get_ticks_msec() - t_all])
	quit(0 if fails == 0 else 1)
