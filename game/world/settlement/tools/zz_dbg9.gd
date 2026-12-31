extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const T := preload("res://world/settlement/tests/test_towns_whole.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var d: RegionDesign = JC.lay(1, "dark_age", RegionSwitch.TOWNED)
	for rec: Dictionary in d.settlement_recs:
		if String(rec["hamlet_id"]) != "hamlet_5":
			continue
		print("GATES ", rec["name"], " ", rec["pos"], " ", SettlementAudit.faults(d, rec))
		for w: Dictionary in T._gates(rec):
			print("  G ", w["pos"], " d ", w["dir"])
			for rd: Dictionary in rec["streets"] + d.plan["roads"]:
				if SettlementPlanner.poly_dist(w["pos"], rd["points"]) < 14.0:
					var wd := SettlementCity.way_dir(rd["points"], w["pos"])
					print("    ", rd.get("id", "street"), " real ", rd.get("real", "-"), " dist ", SettlementPlanner.poly_dist(w["pos"], rd["points"]), " deg ", rad_to_deg(acos(clampf(absf(wd.dot(w["dir"])), 0.0, 1.0))), " ", Array(rd["points"]).filter(func(p: Vector2) -> bool: return p.distance_to(w["pos"]) < 26.0))
	d = JC.lay(1, "old_empire", RegionSwitch.TOWNED)
	for rec: Dictionary in d.settlement_recs:
		if String(rec["name"]) == "Fenothas":
			print("POOLS ", T.pools(d, rec), " own ", (rec.get("own_ground", PackedVector2Array()) as PackedVector2Array).size())
	for k: String in ["-366,1362", "-366,1366", "-484,1345", "-486,1290", "-470,1296"]:
		var p := Vector2(float(k.get_slice(",", 0)), float(k.get_slice(",", 1)))
		print("WET ", p, " water ", d.water_at(p.x, p.y), " h ", d.sample_height(p.x, p.y), " design ", d.design_height(p.x, p.y), " river ", d._query_river_info(p.x, p.y))
		for name: String in ["495", "511"]:
			var c := d._lfk[RegionDesign.K_POOL_CELL if name == "495" else RegionDesign.K_MIRE_CELL]
			var i := int(floorf(p.x / c))
			var j := int(floorf(p.y / c))
			var n := int(name)
			var m := Vector2((float(i) + 0.3 + 0.4 * d._hash2(i, j, d.seed_val + n + 2)) * c, (float(j) + 0.3 + 0.4 * d._hash2(i, j, d.seed_val + n + 4)) * c)
			print("   cell ", name, " size ", c, " gate ", d._hash2(i, j, d.seed_val + n), " max ", d._lfk[RegionDesign.K_POOL_MAX], " ", d._lfk[RegionDesign.K_MIRE_MAX], " middle ", m, " off ", m.distance_to(p), " centre ", d._pool_centre(m.x, m.y))
	for l in range(0, d._lakes.size(), RegionDesign.LAKE_N):
		if Vector2(d._lakes[l], d._lakes[l + 1]).distance_to(Vector2(-420, 1440)) < 400.0:
			print("   LAKE ", d._lakes.slice(l, l + RegionDesign.LAKE_N))
	quit(0)
