extends SceneTree
## Calculated draw calls inside the valley's outlying settlements (docs/slice/b1/SETTLEMENTS.md), with cloud D's
## counter (tools/perf/draw_call_count.gd) on the region-on valley built headless with its visuals:
##   godot --headless --path game --script res://world/settlement/tools/settlement_draw_calls.gd [-- seed=1] [tiers=2,3,4]
## Per settlement: the pager is settled at its arrival point (every block in load range live, sites grown), then
## five eye views are counted (arrival looking at the centre; centre looking N, E, S, W), colour pass and shadows.
## People and animals are not in this valley (no AiDirector): their cap is added as a line of its own
## (SettlementCrowd: at most 28 rigs, 3 casting shadows; one skinned draw each).

const DC := preload("res://tools/perf/draw_call_count.gd")
const Report := preload("res://tools/perf/draw_call_report.gd")
const CROWD_DRAWS := 28
const CROWD_SHADOWS := 3


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var seed := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed = int(a.get_slice("=", 1))
		if a.begins_with("tiers="):                  # towns: hamlet_1, hamlet_2 ... raised to these tiers (SETTLEMENTS.md 20)
			SettlementPlanner.tool_tiers = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return x.to_int())
	var r := Report.Runner.new(self)
	var t0 := Time.get_ticks_msec()
	r.vw = ValleyWorld.new()
	root.add_child(r.vw)
	r.vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false, "seed": seed})
	r.dc = DC.new()
	if r.vw.region != null:                       # the pager looks where the runner stands (as Runner.build sets it)
		r.vw.region.focus_fn = func() -> Array[Vector3]: return [r.at] as Array[Vector3]
	print("valley built (region on, seed %d) in %d ms" % [seed, Time.get_ticks_msec() - t0])
	var worst := 0
	var recs: Array = r.vw.region.design.settlement_recs if r.vw.region != null and r.vw.region.design != null else []
	if recs.is_empty():
		print("SETTLEMENT DRAW CALLS: no settlements (region off?)")
		quit(1)
		return
	for rec: Dictionary in recs:
		var c: Vector2 = rec["pos"]
		var arr: Vector2 = rec["arrival"]
		var settled: bool = await r.stand(Vector3(c.x, 0.0, c.y), 300.0)
		r.collect()
		var views: Array = []
		var look := (c - arr).normalized()
		views.append(["arrival (%.0f, %.0f) looking at the centre" % [arr.x, arr.y], r.eye_camera(arr.x, arr.y, look)])
		for k: Array in Report.Runner.compass():
			views.append(["centre looking %s" % k[0], r.eye_camera(c.x, c.y, k[1])])
		print("%s (%s, %s, %s) at (%.0f, %.0f): settled %s, %d buildings" % [rec["hamlet_id"], rec["trade"], rec["centre"],
			rec["pattern"], c.x, c.y, settled, (rec["buildings"] as Array).size()])
		for v: Array in views:
			var row: Dictionary = r.dc.call(&"count", v[1])
			var tot := int(row["total"])
			var sh := int(row.get("shadow_total", 0))
			worst = maxi(worst, tot + CROWD_DRAWS)
			print("  %-48s colour %4d (+ people cap %d = %4d)  shadow %4d (+%d)   by cat %s" % [v[0], tot, CROWD_DRAWS, tot + CROWD_DRAWS, sh, CROWD_SHADOWS,
				row["by_cat"]])
	print("SETTLEMENT DRAW CALLS: worst colour pass %d with the people cap (budget 350, as DRAW_CALLS.md counts it): %s" % [worst, "WITHIN" if worst <= 350 else "OVER"])
	quit(0)
