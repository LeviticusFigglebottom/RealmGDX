extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const T := preload("res://world/settlement/tests/test_towns_whole.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var d: RegionDesign = JC.lay(2, "dark_age", RegionSwitch.TOWNED)
	for rec: Dictionary in d.settlement_recs:
		if not ["town", "city"].has(String(rec["tier"])):
			continue
		print("N ", rec["name"], " ", rec["hamlet_id"], " ", rec["tier"], " ", rec["culture"], " pos ", rec["pos"], " r ", rec["radius"], " on ", rec.get("founded_on", ""), " ", T.straight(rec))
		print("  SP ", rec["space"])
		for c: Dictionary in rec["centre_pieces"]:
			if String(c["by"]) != "quarter":
				print("  C ", c["type"], " ", c["by"], " ", c["pos"], " ", c["dir"])
		for rd: Dictionary in d.plan["roads"]:
			if SettlementPlanner.poly_dist(rec["pos"], rd["points"]) < 40.0:
				print("  R ", rd["id"], " ", rd["from"], " ", rd["to"], " hw ", rd["half_width"], " ", rd["length_m"], " ", Array(rd["points"]).filter(func(p: Vector2) -> bool: return p.distance_to(rec["pos"]) < 190.0))
		for b: Dictionary in rec["buildings"]:
			if (b["pos"] as Vector2).distance_to(rec["pos"]) < 34.0:
				print("  B ", b["type"], " ", b["role"], " ", b["pos"], " f ", b["front"], " h ", SettlementPlanner.own_half(b))
		for q: Dictionary in rec["town_quarters"]:
			if q.has("jetty"):
				print("  Q ", q)
	quit(0)
