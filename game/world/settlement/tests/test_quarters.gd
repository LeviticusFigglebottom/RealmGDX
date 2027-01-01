extends SceneTree
## Hamlets as quarters (Quarter; RegionSwitch.QUARTERED): every one of a few journeys' near countries is a quarter with a purpose, a common thing, a way
## in and the houses its kind asks for; no two houses stand in one another, nothing of it lies in the water but a landing; a farm's fields
## begin by its road; twice planned it is the same. And each row of the audit is shown a planted fault and has to see it.
##   godot --headless --path game --script res://world/settlement/tests/test_quarters.gd [-- seeds=1,3,4 preset=old_empire]  (`demo`: the demonstration countries instead)

const D := preload("res://world/region/region_design.gd")

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")

var fails := 0
var journeys := true
var preset := "old_empire"


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _design(sv: int, bel: ValleyLandscapeBuilder) -> RegionDesign:
	var plan := D.make_plan(sv, [], 0, {})
	for h: Dictionary in plan["hamlets"]:
		if String(h["id"]) != "hub":
			h["tier"] = 0
	var d := D.new()
	d.setup(bel, sv, plan, true)
	return d


func _says(rec: Dictionary, d: RegionDesign, word: String) -> bool:
	return Quarter.faults(rec, d).any(func(f: String) -> bool: return f.contains(word))


func _run() -> void:
	var seeds := "1,3,4"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=")
		if a.begins_with("preset="):
			preset = a.trim_prefix("preset=")
		journeys = journeys and a != "demo"
	Quarter.tool_on = true
	SettlementPlanner.tool_tiers = range(24).map(func(_i: int) -> int: return 0)      # the far places too, as many as a country has
	OS.set_environment("REALM_REGION", "1")
	var shown := false
	var farms := 0
	var fields := 0
	for sv: String in seeds.split(",", false):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(sv))
		var d: RegionDesign = _design(int(sv), bel) if not journeys else JourneyCountry.lay(int(sv), preset)
		_ok(not d.settlement_recs.is_empty(), "seed %s has %d places" % [sv, d.settlement_recs.size()])
		for rec: Dictionary in d.settlement_recs:
			var tag := "seed %s %s" % [sv, rec["hamlet_id"]]
			var qs: Array = rec.get("quarters", [])
			_ok(qs.size() == 1, "%s is one quarter: %s" % [tag, qs.map(func(q: Dictionary) -> String: return "%s, %s" % [q["kind"], q["lies"]])])
			var said: Array = SettlementAudit.faults(d, rec).filter(func(f: String) -> bool: return f.contains("quarter") or f.contains("square") or f.contains("door"))
			_ok(said.is_empty(), "%s: no fault %s" % [tag, said])
			if qs.is_empty():
				continue
			if String(qs[0]["kind"]) == "farmyard":
				farms += 1
				fields += (rec["space"]["acres"] as Array).size()
			for ac: Dictionary in rec["space"]["acres"]:
				var foot := (ac["pos"] as Vector2) - (ac["dir"] as Vector2) * (ac["half"] as Vector2).y
				var road := INF
				for rd: Dictionary in d.plan["roads"]:
					road = minf(road, SettlementPlanner.poly_dist(foot, rd["points"]) - float(rd["half_width"]))
				_ok(road < 6.0, "%s: a field begins %.1f m from the road" % [tag, road])
			if not shown and (rec["buildings"] as Array).size() > 2:
				shown = true
				_plants(rec, d)
		if sv == seeds.split(",", false)[0]:
			var again: RegionDesign = _design(int(sv), bel) if not journeys else JourneyCountry.lay(int(sv), preset)
			_ok(var_to_str(again.settlement_recs) == var_to_str(d.settlement_recs), "seed %s planned twice is the same" % sv)
	_ok(farms == 0 or fields >= farms, "%d farms have %d fields" % [farms, fields])
	var qt: Dictionary = SettlementPlanner.quartered_rules()["quarters"]
	for kind: String in qt["kinds"]:
		if (qt["kinds"][kind]["sizes"] as Array).has("hamlet"):  # theme-lint: ok (a size id)
			_ok((qt["names"] as Dictionary).has(kind) and (qt["reasons"] as Dictionary).has(kind), "a hamlet that is a %s has a name of its own beside its village and a ground" % kind)
	print("QUARTERS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)


## Each row sees its own fault, and the place as it was has none of them.
func _plants(rec: Dictionary, d: RegionDesign) -> void:
	var rows := {"stand in one another": func(r: Dictionary) -> void: r["buildings"][1]["pos"] = (r["buildings"][0]["pos"] as Vector2) + Vector2(1.0, 0.5),
		"no way in": func(r: Dictionary) -> void: r["quarters"][0]["ways"] = PackedVector2Array(),
		"without a field": func(r: Dictionary) -> void:
			r["quarters"][0]["kind"] = "farmyard"
			r["space"]["acres"] = [],
		"nothing common": func(r: Dictionary) -> void: r["quarters"][0]["common"] = {},
		"belongs to none": func(r: Dictionary) -> void: (r["buildings"][0] as Dictionary).erase("quarter"),
		"houses round it": func(r: Dictionary) -> void: r["quarters"][0]["plots"] = (r["quarters"][0]["plots"] as Array).slice(0, 1)}
	for word: String in rows:
		var r: Dictionary = rec.duplicate(true)
		(rows[word] as Callable).call(r)
		_ok(_says(r, d, word) and not _says(rec, d, word), "planted: '%s' is seen" % word)
	var was := d.site_pads.duplicate()                    # its whole ground three metres up, as a yard on a shelf is
	for p in range(0, d.site_pads.size(), RegionPageField.PAD_N):
		if Vector2(d.site_pads[p], d.site_pads[p + 1]).distance_to(rec["pos"]) < float(rec["radius"]):
			d.site_pads[p + 3] += 3.0
	var shelf := _says(rec, d, "off its land")
	d.site_pads = was
	_ok(shelf and not _says(rec, d, "off its land"), "planted: a yard on a shelf is seen")
	for own: Dictionary in d.settlement_recs:
		var jt: Dictionary = (own["space"] as Dictionary).get("jetty", {})
		if not jt.is_empty():
			var short: Dictionary = own.duplicate(true)
			short["space"]["jetty"]["pos"] = (jt["pos"] as Vector2) - (jt["dir"] as Vector2) * 5.0
			_ok(_says(short, d, "does not reach its water") and not _says(own, d, "does not reach its water"), "planted: a jetty five metres short is seen")
	for far: Dictionary in d.settlement_recs:
		var acs: Array = far["space"].get("acres", [])
		if not acs.is_empty():
			var lone: Dictionary = far.duplicate(true)
			for st: Array in lone["space"]["acres"][0]["strips"]:
				st[0] = (st[0] as Vector2) + (acs[0]["dir"] as Vector2) * 12.0
			_ok(_says(lone, d, "no way comes to the field") and not _says(far, d, "no way comes to"), "planted: a field no way comes to is seen")
			break
	var cut: Dictionary = rec.duplicate(true)              # its yard moved away from every way there is
	cut["quarters"][0]["poly"] = Transform2D(0.0, Vector2(4000.0, 4000.0)) * (cut["quarters"][0]["poly"] as PackedVector2Array)
	_ok(_says(cut, d, "no way comes to its yard") and not _says(rec, d, "no way comes to"), "planted: a yard no way comes to is seen")
	for still: Dictionary in d.settlement_recs:
		if not Quarter.turns(VillageShape.lie(d, still["pos"])):
			var mill: Dictionary = still.duplicate(true)
			mill["quarters"][0]["kind"] = "mill_yard"
			_ok(_says(mill, d, "nothing turns the mill") and not _says(still, d, "nothing turns the mill"), "planted: a mill far from water and wind is seen")
			break
	var wet := Vector2.INF
	for i in 4000:                                 # any water of this country
		var p := Vector2(float(i % 64) * 30.0 - 960.0, float(i / 64) * 30.0 - 960.0)
		if VillageShape.water_m(d, p) < -2.0:
			wet = p
			break
	_ok(wet.is_finite(), "this country has water")
	if wet.is_finite() and String(rec["quarters"][0]["lies"]) != "bank":
		var r2: Dictionary = rec.duplicate(true)
		r2["buildings"][0]["pos"] = wet
		_ok(_says(r2, d, "in the water") and not _says(rec, d, "in the water"), "planted: a house in the river is seen")
		var r3: Dictionary = rec.duplicate(true)
		r3["space"]["acres"] = [{"pos": wet, "dir": Vector2(0, 1), "half": Vector2(6, 15), "strips": [[wet - Vector2(0, 15), 30.0]]}]
		_ok(_says(r3, d, "a field lies in the water"), "planted: a field in the river is seen")
