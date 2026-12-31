extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const T := preload("res://world/settlement/tests/test_towns_whole.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var d: RegionDesign = JC.lay(2, "dark_age", RegionSwitch.TOWNED)
	for rec: Dictionary in d.settlement_recs:
		if String(rec["name"]) != "Elorthas":
			continue
		print("N ", rec["name"], " ", rec["pos"], " ", T.straight(rec))
		for rd: Dictionary in d.plan["roads"]:
			if SettlementPlanner.poly_dist(rec["pos"], rd["points"]) < 5.0:
				var row := ""
				for p: Vector2 in rd["points"]:
					row += "%s:%.0f " % [p.snappedf(0.1), float(RegionPlan.river_at(d.plan, p.x, p.y)["edge_m"])]
				print("  R ", rd["id"], " ", rd["from"], " ", rd["to"], " ", row)
	quit(0)
