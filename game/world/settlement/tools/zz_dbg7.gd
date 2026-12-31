extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const T := preload("res://world/settlement/tests/test_towns_whole.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var sets := [["town:hearthfolk", "city:imperial", "village:fjordfolk"], ["town:clanfolk", "town:fenfolk", "town:wellfolk"], [], ["town:forgefolk", "town:canopy_kin", "village:imperial"]]
	for a: Array in [[1, 0], [2, 1], [2, 3]]:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(a[0])
		SettlementPlanner.tool_facts = (sets[a[1]] as Array).map(func(p: String) -> Dictionary: return Lab.facts_of(p))
		var d := RegionDesign.new()
		d.country_rev = 5
		d.setup(bel, a[0], RegionDesign.make_plan(a[0], [], 0, {}), true)
		for rec: Dictionary in d.settlement_recs:
			if String(rec["hamlet_id"]) != "hamlet_2":
				continue
			print("P ", a, " ", rec["culture"], " ", SettlementAudit.faults(d, rec))
			for c: Dictionary in rec["centre_pieces"]:
				print("  C ", c["type"], " ", c["by"], " ", c["pos"], " ", c["dir"])
			for w: Dictionary in rec["walls"]:
				if (w["pos"] as Vector2).distance_to(Vector2(-324, 64)) < 30.0:
					print("  W ", w["type"], " ", w["side"], " ", w["gate"], " ", w["pos"], " ", w["dir"], " ", w["sx"])
			if int(a[0]) == 1:
				for st: Dictionary in rec["streets"]:
					if SettlementPlanner.poly_dist(Vector2(-324, 64), st["points"]) < 25.0:
						print("  S ", st)
				for rd: Dictionary in d.plan["roads"]:
					if SettlementPlanner.poly_dist(Vector2(-324, 64), rd["points"]) < 25.0:
						print("  R ", rd["id"], " ", Array(rd["points"]).filter(func(p: Vector2) -> bool: return p.distance_to(Vector2(-324, 64)) < 60.0))
	SettlementPlanner.tool_facts = []
	Quarter.tool_on = true
	SettlementPlanner.tool_tiers = range(24).map(func(_i: int) -> int: return 0)
	for j: Array in [[2, "dark_age", "hamlet_5"], [3, "dark_age", "hamlet_4"], [3, "dark_age", "hamlet_5"]]:
		var d: RegionDesign = JC.lay(j[0], j[1], 5)
		for rec: Dictionary in d.settlement_recs:
			if String(rec["hamlet_id"]) != j[2]:
				continue
			print("J ", j, " ", rec["name"], " ", rec["culture"], " ", rec["tier"], " on ", rec.get("founded_on", ""), " ", SettlementAudit.faults(d, rec), T.cut_yards(rec, SettlementPlanner.shaped_rules()), T.straight(rec))
			print("  SP ", rec["space"])
			for c: Dictionary in rec["centre_pieces"]:
				if String(c["type"]) == "market_stall":
					print("  C ", c["type"], " ", c["by"], " ", c["pos"], " ", c["dir"])
			for q: Dictionary in rec["town_quarters"]:
				if String(q["kind"]).contains("landing") or String(q["by"]) != "":
					print("  Q ", q["id"], " ", q["kind"], " ", q["by"], " ", q["poly"])
			for g: Dictionary in T._gates(rec):
				print("  G ", g["pos"], " ", g["dir"])
	quit(0)
