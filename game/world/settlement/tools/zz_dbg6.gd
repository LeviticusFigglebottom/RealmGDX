extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	Quarter.tool_on = true
	SettlementPlanner.tool_tiers = range(24).map(func(_i: int) -> int: return 0)
	var d: RegionDesign = JC.lay(4, "old_empire", 5)
	for rec: Dictionary in d.settlement_recs:
		if String(rec["hamlet_id"]) != "hamlet_5":
			continue
		print("A ", rec["name"], " ", rec["tier"], " ", SettlementAudit.faults(d, rec), " miss ", rec.get("misses", {}))
		var at := Vector2(-487, -2663)
		for w: Dictionary in rec["walls"]:
			if (w["pos"] as Vector2).distance_to(at) < 30.0:
				print("W ", w)
		for b: Dictionary in rec["buildings"]:
			if (b["pos"] as Vector2).distance_to(at) < 30.0:
				print("B ", b["type"], " ", b["role"], " ", b["pos"], " ", SettlementCity.foot_of(b))
		for z in range(-16, 17, 2):
			var row := ""
			for x in range(-20, 21, 2):
				var p := at + Vector2(x, z)
				row += "%s%.1f " % ["~" if d.water_at(p.x, p.y) > d.sample_height(p.x, p.y) else " ", d.sample_height(p.x, p.y)]
				row += "r" if d._query_river_info(p.x, p.y).x < 2.5 else ("o" if SettlementCity._open_water(d, p, 2.5) else ".")
			print("G ", at.y + z, " ", row)
	quit(0)
