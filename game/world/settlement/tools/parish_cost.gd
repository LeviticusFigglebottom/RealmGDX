extends SceneTree
## What the outlying hamlets of a village cost: the plan with and without them, places displaced or lost, their names and roads (REALM_REGION=1; headless).
const J := preload("res://world/settlement/tools/journey_country.gd")
const P := preload("res://world/region/region_planner.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	Quarter.tool_on = true
	for sv in range(1, 7):
		var s := J.begin(sv, "old_empire")
		var got := []
		for alone: bool in [true, false]:
			P.tool_alone = alone
			var t0 := Time.get_ticks_msec()
			var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
			var t1 := Time.get_ticks_msec()
			got.append([plan, t1 - t0])
		var a: Dictionary = got[0][0]
		var b: Dictionary = got[1][0]
		var at := {}
		for q: Dictionary in b["sites"]:
			at[String(q.get("poi", q["id"]))] = q["pos"]
		var lost := []
		var moved := 0
		for q: Dictionary in a["sites"]:
			var k := String(q.get("poi", q["id"]))
			if not at.has(k):
				lost.append(k)
			elif (at[k] as Vector2).distance_to(q["pos"]) > 1.0:
				moved += 1
		print("PARISH %d: plan %d ms alone, %d ms with; sites %d -> %d, %d moved, lost %s; stats %s" % [sv, got[0][1], got[1][1], a["sites"].size(), b["sites"].size(), moved, lost, b.get("stats", {})])
		for h: Dictionary in b["hamlets"]:
			var v := {}
			for o: Dictionary in b["hamlets"]:
				if String(o["id"]) == String(h.get("of", "")):
					v = o
			var roads := (b["roads"] as Array).filter(func(r: Dictionary) -> bool: return String(r["from"]) == String(h["node"]) or String(r["to"]) == String(h["node"]))
			print("  %s t%d souls %d %s%s r%.0f, roads %s" % [h["id"], h["tier"], h["population"], h["biome"], "" if v.is_empty() else ", of %s, %s, %.0f m off" % [h["of"], h["seat"], (h["pos"] as Vector2).distance_to(v["pos"])], h["radius_m"], roads.map(func(r: Dictionary) -> String: return "%s %s-%s %.0fm" % [r.get("kind", ""), r["from"], r["to"], r["length_m"]])])
		if sv <= 3:
			for alone: bool in [true, false]:
				P.tool_alone = alone
				var t2 := Time.get_ticks_msec()
				var d := J.lay(sv, "old_empire")
				var n := 0
				for rec: Dictionary in d.settlement_recs:
					n += rec["buildings"].size()
					if not alone:
						print("  REC %s '%s' of '%s' %s %s souls, %d houses, %s" % [rec["id"], rec["name"], rec.get("of", ""), rec["tier"], rec["trade"], rec["buildings"].size(), (rec.get("quarters", []) as Array).map(func(q: Dictionary) -> String: return String(q["kind"]))])
				print("PARISH %d laid %s: %d ms, %d records, %d houses, %d sites" % [sv, "alone" if alone else "with", Time.get_ticks_msec() - t2, d.settlement_recs.size(), n, d.sites.size()])
	print("PARISH done")
	quit()
