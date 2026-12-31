extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var d: RegionDesign = JC.lay(4, "free_cities", RegionSwitch.TOWNED)
	for rec: Dictionary in d.settlement_recs:
		if String(rec["name"]) == "Pellaven":
			var at := Vector2(-416.9, -2930)
			print("PELLAVEN ", rec["pos"], " misses ", rec["misses"])
			for rd: Dictionary in d.plan["roads"]:
				if SettlementPlanner.poly_dist(at, rd["points"]) < 45.0:
					print("  R ", rd["id"], " ", Array(rd["points"]).filter(func(p: Vector2) -> bool: return p.distance_to(at) < 80.0))
			for w: Dictionary in rec["walls"]:
				if (w["pos"] as Vector2).distance_to(at) < 45.0:
					print("  W ", w["type"], " ", w["side"], " ", w["pos"], " ", w["dir"])
			for b: Dictionary in rec["buildings"]:
				if (b["pos"] as Vector2).distance_to(at) < 55.0:
					print("  B ", b["type"], " ", b["role"], " ", b.get("district", ""), " ", b["pos"], " f ", b["front"], " h ", SettlementPlanner.own_half(b))
			for q: Dictionary in rec["town_quarters"]:
				print("  Q ", q["kind"], " ", q["poly"])
	d = JC.lay(3, "frontier_colonies", RegionSwitch.TOWNED)
	for rec: Dictionary in d.settlement_recs:
		if String(rec["hamlet_id"]) == "hamlet_4":
			print("SQUARE ", rec["name"], " ", rec["pos"], " ", rec["space"])
			for c: Dictionary in rec["centre_pieces"]:
				if String(c["by"]) != "quarter":
					print("  C ", c["type"], " ", c["by"], " ", c["pos"], " ", c["dir"])
			for rd: Dictionary in d.plan["roads"]:
				if SettlementPlanner.poly_dist(rec["pos"], rd["points"]) < 40.0:
					print("  R ", rd["id"], " hw ", rd["half_width"], " ", Array(rd["points"]).filter(func(p: Vector2) -> bool: return p.distance_to(rec["pos"]) < 60.0))
			for b: Dictionary in rec["buildings"]:
				if (b["pos"] as Vector2).distance_to(rec["pos"]) < 34.0:
					print("  B ", b["type"], " ", b["pos"], " f ", b["front"], " h ", SettlementPlanner.own_half(b))
	d = JC.lay(1, "frontier_colonies", RegionSwitch.TOWNED)
	for rec: Dictionary in d.settlement_recs:
		if String(rec["name"]) == "Fenothas":
			for q: Dictionary in rec["town_quarters"]:
				if String(q["kind"]) == "landing":
					print("LANDING ", rec["pos"], " misses ", rec["misses"], " ", q)
					var mid := SettlementCity.poly_mid(q["poly"])
					for j in range(-12, 13):
						var row := ""
						for i in range(-12, 13):
							var p := mid + Vector2(i, j) * 5.0
							row += "%s%.1f " % ["~" if d.water_at(p.x, p.y) > d.sample_height(p.x, p.y) else "", d.sample_height(p.x, p.y)]
						print("  G ", row)
	quit(0)
