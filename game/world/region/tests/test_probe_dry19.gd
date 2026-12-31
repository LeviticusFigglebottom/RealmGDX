extends SceneTree
## Nobody lives, rides or digs in the great water: twenty worlds with their own towns and cities (Chronicle), each with a great water
## asked for, cold, mild and hot by turns and of all three sizes. Every place, site, road and house keeps off it, the plan is sound,
## and no landing breaks off in a step (it ends before one, RegionDesign._end_landings) nor at a place where one cannot walk on. Planted: a town out on the water, a road through it.
## godot --headless --path game --script res://world/region/tests/test_great_water_dry.gd -- [seeds=1-20]

const D := preload("res://world/region/region_design.gd")
const Wide := preload("res://world/region/tests/test_wide_country.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const Validator := preload("res://world/region/region_plan_validator.gd")

var fails := 0


func _ok(good: bool, what: String) -> void:
	fails += 0 if good else 1
	print(("PASS " if good else "FAIL ") + what)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## What of `plan` lies in the great water of `d`: [what, where, metres from the shore].
static func in_it(d: RegionDesign, plan: Dictionary, recs: Array) -> Array:
	var out: Array = []
	for hm: Dictionary in plan["hamlets"]:
		var at: Vector2 = hm["pos"]
		if not bool(hm["hub"]) and d.great_edge(at.x, at.y) < float(hm["radius_m"]):
			out.append(["%s %s" % [hm["id"], hm.get("part", "")], at.round(), roundi(d.great_edge(at.x, at.y))])
	for st: Dictionary in plan["sites"]:
		var at2: Vector2 = st["pos"]
		if d.great_edge(at2.x, at2.y) < 20.0:
			out.append([st["id"], at2.round(), roundi(d.great_edge(at2.x, at2.y))])
	for rd: Dictionary in plan["roads"]:
		var worst := 8.0
		var where := Vector2.ZERO
		for p: Vector2 in rd["points"]:
			var e := d.great_edge(p.x, p.y)
			if e < worst:
				worst = e
				where = p
		if worst < 8.0:
			out.append(["road %s" % rd["id"], where.round(), roundi(worst)])
	for rec: Dictionary in recs:
		for b: Dictionary in rec["buildings"]:
			var at3: Vector2 = b["pos"]
			if d.great_edge(at3.x, at3.y) < 4.0:
				out.append(["house %s of %s" % [b.get("kind", ""), rec.get("id", "")], at3.round(), roundi(d.great_edge(at3.x, at3.y))])
	return out


static func _has(laid: PackedFloat32Array, ls: PackedFloat32Array, m: int) -> bool:
	for k in range(4, laid.size(), 5):
		if laid[k - 4] == ls[m - 4] and laid[k - 3] == ls[m - 3]:
			return laid[k] == ls[m]
	return false


## Whether one walks on from here, straight in some direction, over no step and not into the water: twelve metres, on an islet (its landings end in
## its middle, three to seventeen metres from its shores) half the way back to the water.
static func leads_on(d: RegionDesign, at: Vector2) -> bool:
	var room := d.great_edge(at.x, at.y)
	if room < 2.0:
		return false
	var far := clampi(int(room * 0.5), 2, 12)
	for q in 16:
		var way := Vector2.RIGHT.rotated(TAU * float(q) / 16.0)
		var was := d.design_height(at.x, at.y)
		var good := d.great_edge(at.x + way.x * float(far), at.y + way.y * float(far)) > 1.5
		for m in range(1, far + 1):
			var h := d.design_height(at.x + way.x * float(m), at.y + way.y * float(m))
			good = good and absf(h - was) <= 1.0
			was = h
		if good:
			return true
	return false


func _run() -> void:
	var span := PackedStringArray(["19", "19"])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			span = a.trim_prefix("seeds=").split("-")
	var climates: Array[String] = ["frozen", "temperate", "hot"]
	var sizes: Array[String] = ["small", "medium", "large"]
	var worlds := 0
	var greater := 0
	for s in range(span[0].to_int(), span[span.size() - 1].to_int() + 1):
		var over := {"world.climate": climates[s % 3], "world.size": sizes[int(float(s) / 3.0) % 3], "world.great_water": "always"}
		var label := "seed %d %s %s" % [s, over["world.climate"], over["world.size"]]
		var t0 := Time.get_ticks_msec()
		var rows := Wide.world_rows("old_empire", s)
		var plan := D.make_plan(s, rows, 0, over, "?", RegionSwitch.QUARTERED)
		if rows.is_empty() or plan.has("error") or not plan.has("great_water"):
			_ok(false, "%s: a country with a great water is laid (%d settlements, %s)" % [label, rows.size(), plan.get("error", "no water")])
			continue
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var d := RegionDesign.new()
		d.country_rev = RegionSwitch.QUARTERED
		d.setup(bel, s, plan, true)
		worlds += 1
		var houses := 0
		for rec: Dictionary in d.settlement_recs:
			houses += (rec["buildings"] as Array).size()
		var parts: Array = (plan["hamlets"] as Array).filter(func(hm: Dictionary) -> bool: return String(hm.get("part", "")) in ["town", "city"])
		greater += parts.size()
		var wet := in_it(d, plan, d.settlement_recs)
		if not wet.is_empty():
			print("FAIL-LIST ", label, ": ", wet.slice(0, 10))
		_ok(wet.is_empty() and houses > 0, "%s: %d places (%d a town or city), %d sites, %d roads, %d houses, %d of them in the water" % [label, (plan["hamlets"] as Array).size() - 1, parts.size(),
			(plan["sites"] as Array).size(), (plan["roads"] as Array).size(), houses, wet.size()])
		var v := Validator.validate(plan, Inputs.build(s, rows, 0, over, "?", RegionSwitch.QUARTERED))
		var errs: Array = v["errors"]
		if not errs.is_empty():                    # what the country says of itself without any great water is not the water's doing
			var dry := D.make_plan(s, rows, 0, {"world.climate": over["world.climate"], "world.size": over["world.size"], "world.great_water": "never"}, "?", RegionSwitch.QUARTERED)
			var same: Dictionary = Validator.validate(dry, Inputs.build(s, rows, 0, {"world.climate": over["world.climate"], "world.size": over["world.size"], "world.great_water": "never"}, "?", RegionSwitch.QUARTERED))
			print("FAIL-LIST %s: the same country without a great water: %s" % [label, (same["errors"] as Array).slice(0, 3)])
			errs = errs.filter(func(x: Variant) -> bool: return not (same["errors"] as Array).has(x))
		_ok(errs.is_empty(), "%s: the great water makes no fault in the plan %s" % [label, errs.slice(0, 3)])
		var ls: PackedFloat32Array = d.great_water["landings"]
		var steps: Array = []
		for k in range(0, ls.size(), 5):
			var lp := Vector2(ls[k], ls[k + 1])
			if maxf(absf(lp.x), absf(lp.y)) > d.half - 30.0:
				continue
			var way := Vector2(ls[k + 2], ls[k + 3])
			var was := INF
			for q in range(-6, int(ls[k + 4]) + 1):
				var h := d.design_height(lp.x + way.x * float(q), lp.y + way.y * float(q))
				if was != INF and h - was > 1.0:
					steps.append([lp.round(), q, snappedf(h - was, 0.1)])
					var sp := lp + way * float(q)
					print("FAIL-LIST %s: a step at %s: %.0f m from the river, %.0f from a road, %.0f from the shore, pad %.2f, form %s; from the shore and heights along it %s %s" % [label, sp.round(), d._query_river_info(sp.x, sp.y).x,
						d._query_road_info(sp.x, sp.y).x, d.great_edge(sp.x, sp.y), d.pad_weight(sp.x, sp.y), d.shore_at(sp.x, sp.y),
						range(q - 4, q + 5).map(func(m: int) -> float: return snappedf(d.great_edge(lp.x + way.x * float(m), lp.y + way.y * float(m)), 0.1)), range(q - 4, q + 5).map(func(m: int) -> float: return snappedf(d.design_height(lp.x + way.x * float(m), lp.y + way.y * float(m)), 0.1))])
					break
				was = h
		var laid: PackedFloat32Array = (plan["great_water"] as Dictionary)["landings"]
		var dead: Array = []
		for k in range(0, ls.size(), 5):
			var lp := Vector2(ls[k], ls[k + 1])
			if maxf(absf(lp.x), absf(lp.y)) <= d.half - 30.0 and not leads_on(d, lp + Vector2(ls[k + 2], ls[k + 3]) * ls[k + 4]):
				dead.append([lp.round(), ls[k + 4]])
				var ep := lp + Vector2(ls[k + 2], ls[k + 3]) * ls[k + 4]
				print("FAIL-LIST %s: no way on from %s: %.1f m from the shore, ground %.1f, water %.1f; rays of 12 m, 45 degrees apart, shore and ground each second metre: %s" % [label, ep.round(), d.great_edge(ep.x, ep.y),
					d.design_height(ep.x, ep.y), float(d.great_water["level"]), range(8).map(func(q: int) -> Array: return range(2, 13, 2).map(func(m: int) -> String:
						var rp := ep + Vector2.RIGHT.rotated(TAU * float(q) / 8.0) * float(m)
						return "%.0f/%.1f" % [d.great_edge(rp.x, rp.y), d.design_height(rp.x, rp.y)]))])
		print("     landings laid %d, kept %d, ended sooner %d" % [laid.size() / 5, ls.size() / 5, range(4, ls.size(), 5).filter(func(m: int) -> bool: return not _has(laid, ls, m)).size()])
		_ok(dead.is_empty(), "%s: from every landing's end one walks on %s" % [label, dead.slice(0, 6)])
		_ok(steps.is_empty(), "%s: %d landings, none breaks off in a step %s" % [label, ls.size() / 5, steps.slice(0, 6)])
		print("     %.0f s" % (float(Time.get_ticks_msec() - t0) / 1000.0))
		if s == span[0].to_int():
			var mouth: Vector2 = d.great_water["mouth"]
			var bad: Dictionary = plan.duplicate(true)
			(bad["hamlets"] as Array).append({"id": "planted", "hub": false, "pos": mouth + Vector2(0.0, 200.0), "radius_m": 40.0})
			(bad["roads"] as Array).append({"id": "planted", "points": PackedVector2Array([mouth - Vector2(0.0, 200.0), mouth + Vector2(0.0, 200.0)])})
			_ok(in_it(d, bad, []).size() == in_it(d, plan, []).size() + 2, "planted: a town and a road in the water are both told")
	_ok(worlds == span[span.size() - 1].to_int() - span[0].to_int() + 1 and greater > 0, "%d worlds laid, %d towns and cities in them" % [worlds, greater])
	print("GREAT WATER DRY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
