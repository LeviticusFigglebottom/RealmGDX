extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const RP := preload("res://world/region/region_plan.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for a: String in OS.get_cmdline_user_args():
		var s := JC.begin(int(a.get_slice(":", 1)), a.get_slice(":", 0), 5)
		var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
		var given: Dictionary = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(s.world_seed, s.active_settlement_id))
		for h: Dictionary in plan["hamlets"]:
			if h.has("part") and h["part"] != "village":
				var p: Vector2 = h["pos"]
				var br := INF
				for b: Dictionary in plan["bridges"]:
					br = minf(br, (b["pos"] as Vector2).distance_to(p))
				print("SURVEY %s %s %s pop %d %s edge %.0f radius %.0f bridge %.0f %s ruled %s" % [a, h["name"], h["part"], h["population"], h.get("founded_on", "-"), float(RP.river_at(plan, p.x, p.y)["edge_m"]), h["radius_m"], br, h.get("bridge", "-"), h.get("ruled_by", "-")])
		var val: Dictionary = load("res://world/region/region_plan_validator.gd").validate(plan)
		for e: Variant in val.get("errors", []):
			print("SURVEY   V ", e)
		print("SURVEY %s done %d facts" % [a, (given["facts"] as Dictionary).size()])
	quit(0)
