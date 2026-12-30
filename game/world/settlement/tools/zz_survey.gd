extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const RP := preload("res://world/region/region_plan.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("x:"):                  # x:SEED:REV:SIZE:CLIMATE, a country without a Chronicle
			var w := a.split(":")
			var px: Dictionary = RegionDesign.make_plan(int(w[1]), [], 0, {"world.size": w[3], "world.climate": w[4]}, "?", int(w[2]))
			print("SURVEY %s stats %s" % [a, px.get("stats", px.get("error"))])
			for rx: Dictionary in px["roads"]:
				for qx: Vector2 in rx["points"]:
					if float(RP.river_at(px, qx.x, qx.y)["edge_m"]) < 0.0 and (px["bridges"] as Array).all(func(bx: Dictionary) -> bool: return (bx["pos"] as Vector2).distance_to(qx) > 30.0):
						print("SURVEY %s WET %s %s" % [a, rx["id"], qx])
			continue
		var s := JC.begin(int(a.get_slice(":", 1)), a.get_slice(":", 0), int(a.get_slice(":", 2)) if a.count(":") > 1 else 5)
		var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
		var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
		for h: Dictionary in plan["hamlets"]:
			if h.has("part") and h["part"] != "village":
				var p: Vector2 = h["pos"]
				var br := INF
				for b: Dictionary in plan["bridges"]:
					br = minf(br, (b["pos"] as Vector2).distance_to(p))
				print("SURVEY %s %s %s pop %d why %s edge %.0f radius %.0f bridge %.0f %s ruled %s share %s" % [a, h["name"], h["part"], h["population"], h.get("founded_on", "-"), float(RP.river_at(plan, p.x, p.y)["edge_m"]), h["radius_m"], br, h.get("bridge", "-"), h.get("ruled_by", "-"), h.get("realm_share", "-")])
		for h2: Dictionary in plan["hamlets"]:
			if h2.has("ruled_by") and (not h2.has("part") or h2["part"] == "village"):
				print("SURVEY %s RULED %s %s tier %s at %s by %s" % [a, h2["id"], h2["name"], h2.get("tier"), h2["pos"], h2["ruled_by"]])
		print("SURVEY %s stats %s" % [a, plan.get("stats", {})])
		var rows: Array = []
		for fr: Variant in (given["facts"] as Dictionary):
			rows.append(str(fr))
		for rd: Dictionary in plan["roads"]:
			for q: Vector2 in rd["points"]:
				if float(RP.river_at(plan, q.x, q.y)["edge_m"]) < 0.0 and (plan["bridges"] as Array).all(func(b2: Dictionary) -> bool: return (b2["pos"] as Vector2).distance_to(q) > 30.0):
					print("SURVEY %s WET %s %s of %s" % [a, rd["id"], q, [rd["points"][0], rd["points"][-1], (rd["points"] as PackedVector2Array).size(), rd.get("rank")]])
		var val: Dictionary = load("res://world/region/region_plan_validator.gd").validate(plan)
		for e: Variant in val.get("errors", []):
			print("SURVEY   V ", e)
		print("SURVEY %s done %d facts" % [a, (given["facts"] as Dictionary).size()])
	quit(0)
