extends "res://world/settlement/tests/test_settlement_planner.gd"
func _run() -> void:
	bel = ValleyLandscapeBuilder.new()
	bel.prepare(1)
	rev = RegionSwitch.QUARTERED
	for sv in [1, 2, 3, 5]:
		var d := _design(sv)
		for l9: String in preload("res://world/settlement/dress/settlement_dress.gd").audit(d):
			print("ZZ dress seed %d " % sv, l9)
		for rec: Dictionary in d.settlement_recs:
			var pcs := (rec["centre_pieces"] as Array).map(func(p: Dictionary) -> String: return String(p["type"]))
			print("ZZ rec seed %d %s trade %s centre %s pieces %s fields %s quarters %s inn %s" % [sv, rec["id"], rec["trade"], rec["centre"], pcs, rec.get("fields", []), (rec.get("quarters", []) as Array).map(func(q: Dictionary) -> String: return "%s/%s/%s" % [q.get("kind", ""), q.get("lies", ""), (q.get("common", {}) as Dictionary).get("type", "")]), (rec["buildings"] as Array).filter(func(x: Dictionary) -> bool: return String(x["role"]) == "inn").map(func(x: Dictionary) -> String: return "%s>%s" % [x["type"], x["model"]])])
			var au := SettlementAudit.faults(d, rec)
			for l: String in au:
				print("ZZ   audit " + l)
			print("ZZ   flocks ", SettlementAnimals.plan(rec, sv).map(func(f: Dictionary) -> String: return "%s x%d" % [f["rule"], f["n"]]))
			for b: Dictionary in rec["buildings"]:
				var hl := SettlementPlanner.own_half(b)
				var lane := 99.0
				var road := 99.0
				var at := Vector2.ZERO
				for i in 41:
					var t := i / 40.0 * 2.0 - 1.0
					for q: Vector2 in [Vector2(t * hl.x, hl.y), Vector2(t * hl.x, -hl.y), Vector2(hl.x, t * hl.y), Vector2(-hl.x, t * hl.y)]:
						var p: Vector2 = (b["pos"] as Vector2) + SettlementPlanner.in_world(b, q)
						var e := _road_edge(d, p)
						if e < road:
							road = e
							at = q
						for st: Dictionary in rec["streets"]:
							if not bool(st["real"]):
								lane = minf(lane, SettlementPlanner.poly_dist(p, st["points"]) - float(st["half_width"]))
				if lane < 0.5 or road < 0.5:
					print("ZZ seed %d %s %s row '%s' dir %s: outline %.2f m off the lane, %.2f m off the road's edge at %s of %s" % [sv, b["id"], b["type"], b.get("row", ""), b.get("dir", "-"), lane, road, at, hl])
	quit()
