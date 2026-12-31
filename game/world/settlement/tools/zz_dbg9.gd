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
		print("TOWN ", rec["pos"], " ", rec["tier"], " ", rec.get("founded_on", "-"), " square ", rec["square"], " ", T.straight(rec))
		for w: Dictionary in rec["walls"]:
			if String(w["side"]) == "gate":
				print("  GATE ", w["pos"], " ", w["dir"])
		for st: Dictionary in rec["streets"]:
			if bool(st.get("real", false)):
				var c := st.duplicate()
				c.erase("points")
				print("  STREET ", c, " ", (st["points"] as PackedVector2Array).slice(0, 30))
		for road: Dictionary in d.plan["roads"]:
			if SettlementPlanner.poly_dist(rec["pos"], road["points"]) < 30.0:
				print("  ROAD ", road["id"], " ", road["from"], " ", road["to"], " ", road["bridges"], " ", road["points"])
	quit(0)
