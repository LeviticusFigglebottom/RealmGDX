extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const T := preload("res://world/settlement/tests/test_towns_whole.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
func _initialize() -> void:
	_run.call_deferred()
func look(d: RegionDesign, rec: Dictionary, at: Vector2, why: String) -> void:
	print("LOOK ", why, " ", rec["name"], " ", rec["hamlet_id"], " ", at, " misses ", rec.get("misses", {}))
	for w: Dictionary in rec["walls"]:
		if (w["pos"] as Vector2).distance_to(at) < 24.0:
			print("  W ", w["type"], " ", w["side"], " ", w["pos"], " d", w["dir"], " sx", w["sx"], " y", w["y"])
	for b: Dictionary in rec["buildings"]:
		if (b["pos"] as Vector2).distance_to(at) < 20.0:
			print("  B ", b["id"], " ", b["type"], " ", b["role"], " ", b["pos"], " door ", b["door"], " f", b["front"], " half ", SettlementPlanner.own_half(b))
	for st: Dictionary in rec["streets"]:
		if SettlementPlanner.poly_dist(at, st["points"]) < 16.0:
			print("  S main ", st.get("main", false), " real ", st["real"], " lv ", st.get("level", 1), " hw ", st["half_width"], " ", Array(st["points"]).filter(func(p: Vector2) -> bool: return p.distance_to(at) < 60.0))
	for rd: Dictionary in d.plan["roads"]:
		if SettlementPlanner.poly_dist(at, rd["points"]) < 30.0:
			print("  R ", rd["id"], " hw ", rd["half_width"], " ", Array(rd["points"]).filter(func(p: Vector2) -> bool: return p.distance_to(at) < 60.0))
	for q in range(0, d.site_pads.size(), RegionPageField.PAD_N):
		if Vector2(d.site_pads[q], d.site_pads[q + 1]).distance_to(at) < 3.5:
			print("  PAD ", Array(d.site_pads.slice(q, q + RegionPageField.PAD_N)))
	for z in range(-5, 6):
		var row := ""
		for x in range(-5, 6):
			var p := at + Vector2(x, z) * 2.0
			row += "%s%.2f/%.1f " % ["~" if SettlementCity._open_water(d, p, 2.5) else "", d.sample_height(p.x, p.y), d.design_height(p.x, p.y)]
		print("  G ", row)
func _run() -> void:
	for j: Array in [[4, "free_cities", "", Vector2(-489, -2943)], [1, "frontier_colonies", "", Vector2(216.9, -1528.4)]]:
		var d: RegionDesign = JC.lay(j[0], j[1], RegionSwitch.TOWNED)
		for rec: Dictionary in d.settlement_recs:
			if String(j[2]) != "" and String(rec["name"]) != j[2] or (rec["pos"] as Vector2).distance_to(j[3]) > 300.0:
				continue
			look(d, rec, j[3], str(j))
			print("  F ", rec.get("founded_on", ""), " sq ", rec["space"].get("out"), rec["space"].get("along"), " gates ", T._gates(rec).map(func(w: Dictionary) -> Vector2: return w["pos"]))
			for q: Dictionary in rec.get("town_quarters", []):
				print("  Q ", q["kind"], " by ", q["by"], " ", q["poly"].size())
	quit(0)
