extends SceneTree
## Laying a country asks no more than it must. LW1 the wild places' search reads its tables once, however many kinds and spots it looks at
## (a wide country opened one table 25,000 times); LW2 a place's own list of the roads near it answers as all the country's roads do;
## LW3 one walk along a road stands where as many questions from its beginning would; LW4 the short question for dry land answers
## as the long one does. Counted, not timed; the times are printed.
##   godot --headless --path game --script res://world/region/tests/test_lay_work.gd

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## Files read, and searches made, while the places of a country are sought once more.
func _sought(d: RegionDesign) -> Array:
	var read := DataRoot.files_read
	var stats := {}
	var t0 := Time.get_ticks_msec()
	var rows := WildCountry.design_rows(d, stats)
	return [DataRoot.files_read - read, rows.size(), Time.get_ticks_msec() - t0]


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var d: RegionDesign = JourneyCountry.lay(6, "old_empire", RegionSwitch.GROUNDED)
	print("LAY_WORK: number %d laid in %d ms, %d places" % [d.country_rev, d.setup_ms, d.settlement_recs.size()])
	_sought(d)
	var got := _sought(d)
	_ok(int(got[1]) > 0 and int(got[0]) == 0, "LW1 %d places sought in %d ms: %d files read" % [got[1], got[2], got[0]])
	PlaceGround.tool_reads_anew = true
	var anew := _sought(d)
	PlaceGround.tool_reads_anew = false
	_ok(int(anew[0]) > 0, "planted: a table read anew at every question is seen (%d files)" % anew[0])
	var asked := 0
	var near := 0
	var wrong := 0
	var steps := 0
	var off := 0
	for rec: Dictionary in d.settlement_recs:
		var cx := SettlementPlanner._Ctx.new()
		cx.design = d
		cx.hm = {"pos": rec["pos"]}
		for i in 600:
			var p: Vector2 = (rec["pos"] as Vector2) + Vector2.from_angle(float(i) * 2.399963) * sqrt(float(i)) * 7.0
			var by := false
			var m := 60.0
			for rd: Dictionary in d.plan["roads"]:
				var far := SettlementPlanner.poly_dist(p, rd["points"])
				by = by or far < float(rd["half_width"]) + 2.2
				m = minf(m, far)
			asked += 1
			near += 1 if by else 0
			wrong += 1 if cx.by_road(p, 2.2) != by or cx.road_m(p, 60.0) != m else 0
	_ok(asked > 0 and near > 0 and wrong == 0, "LW2 %d points asked, %d of them by a road: %d answered otherwise" % [asked, near, wrong])
	for rd: Dictionary in d.plan["roads"]:
		for step: float in [2.0, 3.0, 4.0]:
			var k := 0.0
			for p in SettlementPlanner.poly_steps(rd["points"], step):
				steps += 1
				off += 1 if p != SettlementPlanner.poly_at(rd["points"], k)[0] else 0
				k += step
			off += 1 if k <= SettlementPlanner.poly_len(rd["points"]) else 0
	_ok(steps > 0 and off == 0, "LW3 %d steps along the roads: %d elsewhere" % [steps, off])
	var dry := 0
	var pts := 0
	var other := 0
	for i in 40000:
		var p := Vector2.from_angle(float(i) * 2.399963) * sqrt(float(i) / 40000.0) * d.half * 1.3
		for m: float in [3.0, 14.0]:
			var is_so := d._query_river_info(p.x, p.y).x >= m and d.water_at(p.x, p.y) <= RegionDesign.NO_WATER
			pts += 1
			dry += 1 if is_so else 0
			other += 1 if d.is_dry(p.x, p.y, m) != is_so else 0
	_ok(dry > 0 and dry < pts and other == 0, "LW4 %d points, %d dry: %d answered otherwise" % [pts, dry, other])
	print("LAY_WORK: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
