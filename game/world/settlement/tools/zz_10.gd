extends "res://world/settlement/tests/test_settlement_planner.gd"
## milestones refused; streets whose ground the dressing changes
const Sky := preload("res://scenes/valley/we/tests/test_we_settlement_sky.gd")
const Dress := preload("res://world/settlement/dress/settlement_dress.gd")
func _run() -> void:
	bel = ValleyLandscapeBuilder.new()
	bel.prepare(1)
	rev = RegionSwitch.QUARTERED
	var d1 := _design(1)
	Dress._doc = {}
	Dress._doc_key = DataRoot.path(Dress.DATA_REL)
	var plain := _design(1)
	Dress._doc_key = ""
	for rec: Dictionary in plain.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			var door: Vector2 = b["door"]
			for k in 6:
				_cmp(plain, d1, door + (b["front"] as Vector2) * float(k), "door %s" % b["id"])
		for si in (rec["streets"] as Array).size():
			var stt: Dictionary = rec["streets"][si]
			var a := 0.0
			while a < SettlementPlanner.poly_len(stt["points"]):
				_cmp(plain, d1, SettlementPlanner.poly_at(stt["points"], a)[0], "%s street %d real %s" % [rec["id"], si, stt.get("real", false)])
				a += 1.0
	var rs := RegionRoadside.new()
	rs.setup(d1, 1, {})
	var hub_d: Dictionary = rs.dist_from.get("hub", {})
	for id: String in rs._road_ids():
		var rd: Dictionary = rs.road_rec[id]
		if String(rd["kind"]) != "highroad":
			continue
		var da := float(hub_d.get(String(rd["from"]), INF))
		var db := float(hub_d.get(String(rd["to"]), INF))
		var rv := db < da
		var l := float(rd["length_m"])
		var m := ceilf(minf(da, db) / 200.0) * 200.0
		while m <= minf(da, db) + l:
			var along := m - minf(da, db)
			var s := l - along if rv else along
			if m >= 200.0 and not rs.items.any(func(it: Dictionary) -> bool: return it["kind"] == "milestone" and it["road"] == id and absf(float(it["hub_m"]) - m) < 1.0):
				var why := {}
				for k in range(-3, 4):
					var pt: Array = rs.road_at(id, clampf(s + k * 4.0, 0.0, l))
					for sd: float in [1.0, -1.0]:
						var tg: Vector2 = pt[1]
						why[rs.spot_refusal((pt[0] as Vector2) + Vector2(-tg.y, tg.x) * sd * (float(rd["half_width"]) + 1.4), 0.5)] = true
				print("ZZ milestone missing on %s (%s to %s, %.0f m) at %.0f m from the hub, %s: %s" % [id, rd["from"], rd["to"], l, m, str(rs.road_at(id, s)[0]), str(why.keys())])
			m += 200.0
	for sv in [1, 4]:
		var ds := _design(sv)
		var w := Sky.FakeWorld.new()
		var reg := Sky.FakeRegion.new()
		reg.design = ds
		w.region = reg
		root.add_child(w)
		var eye := Sky.Viewer.new()
		w.add_child(eye)
		w.players = [eye]
		var c: Vector2 = ds.settlement_recs[0]["pos"]
		eye.position = Vector3(c.x + 3.0, ds.sample_height(c.x + 3.0, c.y), c.y + 3.0)
		var vale := Sky.FakeValley.new()
		var ses := Sky.FakeSession.new()
		ses.weather_sim = WeatherClimateSim.new()
		ses.weather_sim.weather_state = "clear"
		vale.session = ses
		root.add_child(vale)
		var dr := AiDirector.new()
		root.add_child(dr)
		dr.setup(vale, w, {"world_seed": 1, "visuals": false, "threaded_rigs": false, "fixed_minute": 660.0, "ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false, "ai_settlement_animals": false})
		for _i in 40:
			dr.tick(0.05)
		var sc: SettlementCrowd = dr.settlements
		print("ZZ sky seed %d: %s of %d houses" % [sv, ds.settlement_recs[0]["id"], (ds.settlement_recs[0]["buildings"] as Array).size()])
		for h: float in [9.5, 11.0, 14.0]:
			for r: Dictionary in sc.roster_at(h * 60.0):
				print("ZZ   %.1f %s: %s %s" % [h, r["name"], r["phase"], r["kind"]])
	quit()


func _cmp(plain: RegionDesign, d1: RegionDesign, p: Vector2, what: String) -> void:
	if absf(plain.sample_height(p.x, p.y) - d1.sample_height(p.x, p.y)) > 0.001 or plain.pads_mat(p.x, p.y) != d1.pads_mat(p.x, p.y):
		var near: Array[String] = []
		for q in range(0, d1.site_pads.size(), 8):
			if q >= plain.site_pads.size() and Vector2(d1.site_pads[q], d1.site_pads[q + 1]).distance_to(p) < 6.0:
				near.append(str(d1.site_pads.slice(q, q + 8)))
		print("ZZ moved %s at %s: %.2f -> %.2f, ground %d -> %d, new pads near %s" % [what, p.snappedf(0.1), plain.sample_height(p.x, p.y), d1.sample_height(p.x, p.y), plain.pads_mat(p.x, p.y), d1.pads_mat(p.x, p.y), str(near.slice(0, 4))])
