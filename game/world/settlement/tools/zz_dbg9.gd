extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const T := preload("res://world/settlement/tests/test_towns_whole.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	for j: Array in [[2, "old_empire", Vector2(-87.4, -3353.3)], [4, "old_empire", Vector2(-536.7, -2788.8)], [4, "shattered_provinces", Vector2(-343.6, -2656.0)]]:
		var d: RegionDesign = JC.lay(j[0], j[1], RegionSwitch.TOWNED)
		var at: Vector2 = j[2]
		print("LOOK ", j, " river ", d._query_river_info(at.x, at.y))
		for k in range(0, d._pads.size(), 4):
			if Vector2(d._pads[k], d._pads[k + 1]).distance_to(at) < 60.0:
				print("  DESIGN PAD ", d._pads.slice(k, k + 4))
		for k in range(0, d.site_pads.size(), RegionPageField.PAD_N):
			if Vector2(d.site_pads[k], d.site_pads[k + 1]).distance_to(at) < 4.0:
				print("  PAD ", d.site_pads.slice(k, k + RegionPageField.PAD_N))
		for rec: Dictionary in d.settlement_recs:
			if (rec["pos"] as Vector2).distance_to(at) < 260.0:
				print("  TOWN ", rec["name"], " ", rec["tier"], " ", rec["pos"], " founded ", rec.get("founded_on", "-"))
				for st: Dictionary in rec["streets"]:
					if SettlementPlanner.poly_dist(at, st["points"]) < 8.0:
						print("  STREET ", SettlementPlanner.poly_dist(at, st["points"]), " real ", st["real"])
				for w: Dictionary in rec["walls"]:
					if (w["pos"] as Vector2).distance_to(at) < 14.0:
						print("  WALL ", w["type"], " ", w["pos"])
				for b: Dictionary in rec["buildings"]:
					if (b["pos"] as Vector2).distance_to(at) < 16.0:
						print("  HOUSE ", b["type"], " ", b["pos"])
		for z in range(-7, 8):
			var row := ""
			for x in range(-7, 8):
				var p := at + Vector2(x, z) * 3.0
				var wl := d.water_at(p.x, p.y)
				row += "%.2f%s " % [d.sample_height(p.x, p.y), "~%.2f" % wl if wl > -900.0 else ""]
			print("  G ", row)
	quit(0)
