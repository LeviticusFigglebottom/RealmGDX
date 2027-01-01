extends SceneTree
## The wide country (RegionSwitch.WIDE 1, PLAN_FORMAT.md section 13): in every world a real town and a real, far city of the
## Chronicle, at their true bearing, in the order of their distance, reached by road from home; and the near country of a journey
## begun before, to the bit. Planted faults: a city cut off, a town out of its bearing, a country chosen by nearness alone.
##   godot --headless --path game --script res://world/region/tests/test_wide_country.gd -- seeds=1-3 presets=old_empire

const D := preload("res://world/region/region_design.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const Planner := preload("res://world/region/region_planner.gd")
const Timed := preload("res://world/region/tools/timed_planner.gd")
const Shelf := preload("res://world/region/region_plan_shelf.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const Validator := preload("res://world/region/region_plan_validator.gd")

const RULER_M := 320.0                 # the longest a highroad may run straight (off a line by no more than 6 m): 200 to 250 m is usual, and
                                       # some 300 where the river and the basin, or a town's gate, leave no room to bow it

var passed := 0
var failed := 0


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


static func world_rows(preset: String, seed_v: int) -> Array:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if not ch.call(&"create", DataRoot.preset_path(preset), seed_v, DataRoot.schema_path()):
		return []
	ch.call(&"run_years", 2)
	var out: Array = ch.call(&"get_settlements")
	if not ch is RefCounted:
		ch.free()                              # a history of its own for every world: ten of them are gigabytes
	return out


## The faults of a wide plan, in words; empty when it is right.
static func faults(plan: Dictionary, inputs: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var far: Dictionary = inputs["rules"]["far"]
	var by_id := {}
	for s: Dictionary in inputs["settlements"]:
		by_id[int(s["id"])] = s
	var home: Dictionary = by_id[int(plan["inputs"]["focus_settlement_id"])]
	var ends := {}
	for h: Dictionary in plan["hamlets"]:
		if ["town", "city"].has(String(h.get("part", ""))):
			ends[String(h["part"])] = h
	var greater := 0                          # how many real towns and cities this world has beside home
	var city_there := false
	var town_there := false
	for s2: Dictionary in inputs["settlements"]:
		if int(s2["id"]) != int(home["id"]) and not (ends.has("city") and int(ends["city"]["settlement_id"]) == int(s2["id"]) and int(s2["tier"]) <= int(far["town_tier"])):
			city_there = city_there or int(s2["tier"]) > int(far["town_tier"])
			town_there = town_there or int(s2["tier"]) == int(far["town_tier"])
	for part: String in ["town", "city"]:
		if not ends.has(part):
			out.append("no %s" % part)
			continue
		var h2: Dictionary = ends[part]
		var t := int(h2["tier"])
		if (part == "city" and city_there and t <= int(far["town_tier"])) or (part == "town" and town_there and t != int(far["town_tier"])):
			out.append("the %s '%s' is of tier %d, and this world has a real one" % [part, h2["name"], t])
		var rec: Dictionary = by_id.get(int(h2["settlement_id"]), {})
		if rec.is_empty():
			out.append("the %s is no settlement of the Chronicle" % part)
			continue
		var true_dir := Vector2(int(rec["x"]) - int(home["x"]), int(rec["z"]) - int(home["z"])).normalized()
		var off := rad_to_deg(absf(true_dir.angle_to((h2["pos"] as Vector2).normalized())))
		if off > 20.0:
			out.append("the %s lies %.0f degrees off its bearing" % [part, off])
	if ends.size() == 2:
		var a: Dictionary = ends["town"]
		var b: Dictionary = ends["city"]
		var da := (a["pos"] as Vector2).length()
		var db := (b["pos"] as Vector2).length()
		var bands: Array = far["bands_m"]
		if minf(da, db) < float(bands[0][0]) or minf(da, db) > float(bands[0][1]) or maxf(da, db) < float(bands[1][0]) or maxf(da, db) > float(bands[1][1]):
			out.append("town at %.0f m, city at %.0f m: out of their bands" % [da, db])
		var ra := _true_m(by_id, home, a)
		var rb := _true_m(by_id, home, b)
		if ra != rb and (ra < rb) != (da < db):
			out.append("town and city stand in the wrong order")
	# by road from home
	var way := road_m(plan)
	for h3: Dictionary in plan["hamlets"]:
		if not way.has(String(h3["node"])):
			out.append("%s '%s' is cut off" % [String(h3.get("part", "place")), h3["name"]])
	var alone := single_way(plan)
	if alone > 0.35:
		out.append("%.0f%% of the way to the city has no other way round it" % (alone * 100.0))
	return out


## The share of the way from home to the city (the shortest) that cannot be ridden round: with that road shut, he does not get there.
static func single_way(plan: Dictionary) -> float:
	var city := ""
	for h: Dictionary in plan["hamlets"]:
		if String(h.get("part", "")) == "city":
			city = String(h["node"])
	var all := road_m(plan)
	if not all.has(city):
		return 0.0                             # cut off: said elsewhere
	var alone := 0.0
	for r: Dictionary in plan["roads"]:
		if bool(r["basin"]):
			continue
		# on the shortest way: its two ends are its own length apart, and the city is that much nearer behind it
		var a := float(all.get(String(r["from"]), INF))
		var b := float(all.get(String(r["to"]), INF))
		if absf(absf(a - b) - float(r["length_m"])) > 0.5 or maxf(a, b) > float(all[city]) + 0.5:
			continue
		var shut := {"roads": (plan["roads"] as Array).filter(func(q: Dictionary) -> bool: return String(q["id"]) != String(r["id"]))}
		if not road_m(shut).has(city):
			alone += float(r["length_m"])
	return alone / float(all[city])


## How the lands lie beside each other: [the share of all border between lands that do not agree (RegionPlanner.lands_agree), the
## count of whole pieces of land, the median piece in km2].
static func lands(plan: Dictionary, inputs: Dictionary) -> Array:
	var b: Dictionary = plan["biomes"]
	var n := int(b["n"])
	var k: int = (b["ids"] as Array).size()
	var data: PackedByteArray = b["data"]
	var heat: Array = []
	for id: String in b["ids"]:
		for d: Dictionary in inputs["biomes"]:
			if String(d["id"]) == id:
				heat.append(d)
		if heat.size() <= (b["ids"] as Array).find(id):
			heat.append({})                        # laid over a land (an oasis, a blight): of its climate
	var top := PackedInt32Array()
	top.resize(n * n)
	for o in n * n:
		var best := 0
		for q in range(1, k):
			if data[o * k + q] > data[o * k + best]:
				best = q
		top[o] = best
	var border := 0
	var wrong := 0
	for j in n - 1:
		for i in n - 1:
			for e: int in [j * n + i + 1, (j + 1) * n + i]:
				var a := top[j * n + i]
				var c := top[e]
				if a != c:
					border += 1
					if not Planner.lands_agree(heat[a], heat[c], inputs["rules"]["biomes"]):
						wrong += 1
	var seen := PackedByteArray()
	seen.resize(n * n)
	var sizes: Array = []
	for o2 in n * n:
		if seen[o2] == 1:
			continue
		var open: Array[int] = [o2]
		seen[o2] = 1
		var head := 0
		while head < open.size():
			var cur := open[head]
			head += 1
			for e2: int in [cur - 1 if cur % n > 0 else -1, cur + 1 if cur % n < n - 1 else -1, cur - n, cur + n]:
				if e2 >= 0 and e2 < n * n and seen[e2] == 0 and top[e2] == top[cur]:
					seen[e2] = 1
					open.append(e2)
		sizes.append(float(open.size()) * pow(float(b["cell_m"]) / 1000.0, 2.0))
	sizes.sort()
	return [float(wrong) / maxf(float(border), 1.0), sizes.size(), sizes[sizes.size() / 2]]


## The longest stretch of highroad drawn with a ruler: [metres, where], over which it strays no more than `off_m`
## from the line between the ends.
static func ruler_m(plan: Dictionary, off_m := 6.0) -> Array:
	var worst := 0.0
	var where := ""
	for r: Dictionary in plan["roads"]:
		if bool(r["basin"]) or String(r["kind"]) != "highroad":
			continue
		var pts: PackedVector2Array = r["points"]
		var a := 0
		for b in range(1, pts.size()):
			while a < b - 1:
				var far := 0.0
				for q in range(a + 1, b):
					far = maxf(far, Geometry2D.get_closest_point_to_segment(pts[q], pts[a], pts[b]).distance_to(pts[q]))
				if far <= off_m:
					break
				a += 1
			if pts[a].distance_to(pts[b]) > worst:
				worst = pts[a].distance_to(pts[b])
				where = "%s %s to %s, %s..%s" % [r["id"], str(pts[a].round()), str(pts[b].round()), r["from"], r["to"]]
	return [worst, where]


static func _true_m(by_id: Dictionary, home: Dictionary, h: Dictionary) -> float:
	var r: Dictionary = by_id[int(h["settlement_id"])]
	return Vector2(int(r["x"]) - int(home["x"]), int(r["z"]) - int(home["z"])).length()


## Metres by road from the hub to every node it reaches.
static func road_m(plan: Dictionary) -> Dictionary:
	var adj := {}
	for r: Dictionary in plan["roads"]:
		var a := String(r["from"])
		var b := String(r["to"])
		if a == "" or b == "":
			continue
		(adj.get_or_add(a, []) as Array).append([b, float(r["length_m"])])
		(adj.get_or_add(b, []) as Array).append([a, float(r["length_m"])])
	var best := {"hub": 0.0}
	var open := ["hub"]
	while not open.is_empty():
		var cur: String = open.pop_front()
		for e: Array in adj.get(cur, []):
			var d := float(best[cur]) + float(e[1])
			if d < float(best.get(e[0], INF)):
				best[e[0]] = d
				open.append(e[0])
	return best


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var span := String(args.get("seeds", "1-3")).split("-")
	var presets := String(args.get("presets", "old_empire,dark_age,frontier_colonies")).split(",")
	var climates := String(args.get("climates", "temperate")).split(",")
	for pn in presets:
		for s in range(span[0].to_int(), span[span.size() - 1].to_int() + 1):
			var rows := world_rows(pn, s)
			if rows.is_empty():
				_ok(false, "%s seed %d: the Chronicle makes its world" % [pn, s])
				continue
			for cl in climates:
				_one(pn, s, rows, {} if cl == "temperate" else {"world.climate": cl}, cl)
	if args.has("planted") or not args.has("seeds"):
		_planted()
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _one(pn: String, s: int, rows: Array, over: Dictionary, cl: String) -> void:
	var inputs := Inputs.build(s, rows, 0, over, "?", 1)
	var t0 := Time.get_ticks_msec()
	var planner := Timed.new()
	var plan := planner.run(inputs)
	var ms := Time.get_ticks_msec() - t0
	var where := "%s seed %d %s" % [pn, s, cl]
	if plan.has("error"):
		_ok(false, where, String(plan["error"]))
		return
	var way := road_m(plan)
	print("    memory %.0f MB" % (OS.get_static_memory_usage() / 1048576.0))
	var said := ""
	for h: Dictionary in plan["hamlets"]:
		said += " %s:%s t%d %.0fm/road %.0f" % [String(h.get("part", "home")), h["name"], int(h["tier"]), (h["pos"] as Vector2).length(), float(way.get(String(h["node"]), -1.0))]
	var bad := faults(plan, inputs)
	_ok(bad.is_empty(), "%s: a town and a city, true and reached by road" % where, "; ".join(bad))
	var errs: Array = Validator.validate(plan, inputs, {})["errors"]
	if errs.any(func(e: String) -> bool: return e.contains("an automatic count wants")):
		# A frozen world has ground for three to five lands, and the rule asks for six: the near country breaks it as well (WORLDGEN's
		# to judge). Told, and no fault of the wide one only while the near one of the same world has it too.
		var ni := Inputs.build(s, rows, 0, over)
		var near_errs: Array = Validator.validate(Planner.plan(ni), ni, {})["errors"]
		if near_errs.any(func(e: String) -> bool: return e.contains("an automatic count wants")):
			print("    known, in the near country too: %s" % str(near_errs))
			errs = errs.filter(func(e: String) -> bool: return not e.contains("an automatic count wants"))
	_ok(errs.is_empty(), "%s: the plan is valid" % where, "; ".join(PackedStringArray(errs.slice(0, 6))))
	var ln := lands(plan, inputs)
	_ok(float(ln[0]) < 0.04, "%s: lands that lie side by side agree in heat and rain" % where, "%.1f%% of the borders do not" % (float(ln[0]) * 100.0))
	print("    lands: %d of them in %d pieces, the middle one %.2f km2; %.1f%% of their borders between lands of another climate; %s" % [(plan["biomes"]["ids"] as Array).size(), ln[1], ln[2], float(ln[0]) * 100.0, str(plan["biomes"]["ids"])])
	var ruler := ruler_m(plan)
	_ok(float(ruler[0]) <= RULER_M, "%s: no highroad is drawn with a ruler" % where, "the longest straight stretch %.0f m, %s" % ruler)
	print("    %.1f km, single way %.2f, %d ms %s, %s |%s | %s" % [float(plan["bounds"]["size_m"]) / 1000.0, single_way(plan), ms, str(planner.split), String(plan["digest"]).left(8), said, str(plan["stats"])])


func _planted() -> void:
	var rows := world_rows("old_empire", 1)
	var inputs := Inputs.build(1, rows, 0, {}, "?", 1)
	var plan := Planner.plan(inputs)
	_ok(String(Planner.plan(inputs)["digest"]) == String(plan["digest"]), "made twice, the same country to the bit")
	var near := Planner.plan(Inputs.build(1, rows, 0, {}, "?", 0))
	var path := Shelf.path_of(inputs)
	DirAccess.remove_absolute(path)
	var made := Shelf.plan(inputs)
	var hits0: int = Shelf.hits
	var t0 := Time.get_ticks_msec()
	var kept := Shelf.plan(inputs)
	_ok(Shelf.hits == hits0 + 1 and RegionPlan.compute_digest(kept) == String(plan["digest"]) and var_to_bytes(kept) == var_to_bytes(made), "read from the shelf, the same country to the byte",
		"%d ms, %d KB" % [Time.get_ticks_msec() - t0, FileAccess.get_file_as_bytes(path).size() / 1024])
	var other := inputs.duplicate(true)
	(other["settlements"][3] as Dictionary)["population"] = int(other["settlements"][3]["population"]) + 1
	_ok(Shelf.path_of(other) != path, "one soul more in one village is another country's key")
	var bytes := FileAccess.get_file_as_bytes(path)
	bytes[bytes.size() / 2] = bytes[bytes.size() / 2] ^ 1
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	_ok(Shelf.read(path).is_empty() and String(Shelf.plan(inputs)["digest"]) == String(plan["digest"]), "planted: one bit turned on disk, and it is made anew")
	_ok(String(near["digest"]) == String(D.make_plan(1, rows, 0, {}, "?", 0)["digest"]) and float(near["bounds"]["size_m"]) == 2000.0, "a journey begun before keeps the near country")
	_ok(not faults(near, inputs).is_empty(), "planted: a country chosen by nearness alone is caught", "; ".join(faults(near, inputs)))
	var city := ""
	for h: Dictionary in plan["hamlets"]:
		if String(h.get("part", "")) == "city":
			city = String(h["node"])
	var cut := plan.duplicate(true)
	cut["roads"] = (plan["roads"] as Array).filter(func(r: Dictionary) -> bool: return String(r["from"]) != city and String(r["to"]) != city)
	_ok("; ".join(faults(cut, inputs)).contains("cut off"), "planted: a city cut off is caught", "; ".join(faults(cut, inputs)))
	var bare := plan.duplicate(true)
	bare["roads"] = (plan["roads"] as Array).filter(func(r: Dictionary) -> bool: return bool(r["basin"]) or String(r["kind"]) != "lane")
	_ok("; ".join(faults(bare, inputs)).contains("no other way"), "planted: a city with one way only is caught")
	var ruled := inputs.duplicate(true)
	ruled["rules"]["far"]["bend_m"] = 0.0
	ruled["rules"]["far"]["ruler_m"] = 1.0e9
	var ruler := ruler_m(Planner.plan(ruled))
	_ok(float(ruler[0]) > RULER_M, "planted: roads as the search lays them, straight along its grid, are caught", "%.0f m" % ruler[0])
	var turned := plan.duplicate(true)
	for h2: Dictionary in turned["hamlets"]:
		if String(h2.get("part", "")) == "town":
			h2["pos"] = (h2["pos"] as Vector2).rotated(1.0)
	_ok("; ".join(faults(turned, inputs)).contains("bearing"), "planted: a town out of its bearing is caught")
