extends SceneTree
# every settlement of journeys PRESET:SEED as json: what plan_draw.py draws in quarter colours
const JC := preload("res://world/settlement/tools/journey_country.gd")
const RP := preload("res://world/region/region_plan.gd")
func _initialize() -> void:
	_run.call_deferred()
func j(v: Variant) -> Variant:
	if v is Vector2:
		return [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]
	if v is Rect2:
		return [v.position.x, v.position.y, v.size.x, v.size.y]
	if v is PackedVector2Array:
		return Array(v).map(j)
	if v is Array:
		return v.map(j)
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			o[str(k)] = j(v[k])
		return o
	if v is int or v is float or v is bool or v is String:
		return v
	return str(v)
func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for a: String in OS.get_cmdline_user_args():
		var t0 := Time.get_ticks_msec()
		var d: RegionDesign = null
		if a.begins_with("s:"):
			SettlementPlanner.tool_tiers = [0, 0, 0]
			Quarter.tool_on = true
			var bel := ValleyLandscapeBuilder.new()
			bel.prepare(int(a.get_slice(":", 1)))
			d = RegionDesign.new()
			d.setup(bel, int(a.get_slice(":", 1)), RegionDesign.make_plan(int(a.get_slice(":", 1)), [], 0, {}), true)
			for f2: String in SettlementDress.audit(d):
				print("  D %s" % f2)
		else:
			d = JC.lay(int(a.get_slice(":", 1)), a.get_slice(":", 0), int(a.get_slice(":", 2)))
		for rec: Dictionary in d.settlement_recs:
			if OS.get_environment("PD_BIG") != "" and String(rec["tier"]) in ["hamlet", "village", "farmstead"]:
				continue
			for ff: String in SettlementAudit.faults(d, rec):
				print("  A ", ff)
			print("  misses ", rec["misses"])
			var o := {"journey": a}
			for k: String in ["id", "name", "tier", "culture", "trade", "population", "pos", "radius", "ruled_by", "founded_on", "seat", "streets", "quarters", "compounds", "walls", "square", "space", "centre_pieces", "fields", "own_ground", "districts", "town_quarters", "town_edge", "town_gardens", "yard", "misses", "ordered"]:
				if rec.has(k):
					o[k] = j(rec[k])
			var bs: Array = []
			for b: Dictionary in rec["buildings"]:
				var h := SettlementPlanner.own_half(b)
				var ring: Array = []
				for c: Vector2 in [Vector2(h.x, h.y), Vector2(-h.x, h.y), Vector2(-h.x, -h.y), Vector2(h.x, -h.y)]:
					ring.append(j((b["pos"] as Vector2) + SettlementPlanner.in_world(b, c)))
				bs.append({"type": b["type"], "role": b["role"], "quarter": b.get("in_quarter", b.get("quarter", "")), "quarter_kind": b.get("quarter_kind", ""), "district": b.get("district", ""), "compound": str(b.get("compound", "")), "let": b.get("let", false), "trade": b.get("house_trade", ""), "ring": ring, "door": j(b["door"])})
			o["buildings"] = bs
			var c0: Vector2 = rec["pos"]
			var ways: Array = []
			for rd: Dictionary in d.plan["roads"]:
				var near: PackedVector2Array = []
				for q: Vector2 in rd["points"]:
					if q.distance_to(c0) < 330.0:
						near.append(q)
				if near.size() > 1:
					ways.append([float(rd["half_width"]), j(near)])
			o["ways"] = ways
			o["bridges"] = j((d.plan["bridges"] as Array).filter(func(z: Dictionary) -> bool: return (z["pos"] as Vector2).distance_to(c0) < 330.0).map(func(z: Dictionary) -> Vector2: return z["pos"]))
			var R := 230.0
			var hs: Array = []
			var y := -R
			while y <= R:
				var row: Array = []
				var x := -R
				while x <= R:
					var p := c0 + Vector2(x, y)
					var ht := d.sample_height(p.x, p.y)
					row.append([snappedf(ht, 0.1), int(d.water_at(p.x, p.y) > ht)])
					x += 5.0
				hs.append(row)
				y += 5.0
			o["land"] = {"r": R, "step": 5.0, "rows": hs}
			var f := FileAccess.open(OS.get_environment("PD_OUT").path_join("%s_%s.json" % [a.replace(":", "_"), rec["id"]]), FileAccess.WRITE)
			f.store_string(JSON.stringify(o))
			f.close()
			print("DUMP %s %s %s %s of %s, %d houses, %d quarters, ruled by %s, river %.0f m, water %.0f m, walls %d, wealth %d" % [a, rec["id"], rec["name"], rec["tier"], rec["culture"], bs.size(), (rec.get("quarters", rec.get("town_quarters", [])) as Array).size(), rec.get("ruled_by", "-"), float(RP.river_at(d.plan, c0.x, c0.y)["edge_m"]), VillageShape.water_m(d, c0), (rec.get("walls", []) as Array).size(), int(rec["wealth"])])
		print("TIME %d ms" % (Time.get_ticks_msec() - t0))
	quit(0)
