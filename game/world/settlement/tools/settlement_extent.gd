extends SceneTree
## How compact the region's settlements are, per seed (headless, no window):
##   godot --headless --path game --script res://world/settlement/tools/settlement_extent.gd -- [seeds=1,2,3]
## Per settlement: buildings, the farthest building's far corner from the centre (the built radius), the mean gap from
## each house to its nearest neighbour, and the planner's misses. One SUMMARY line: worst and mean built radius.

const D := preload("res://world/region/region_design.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds.clear()
			for s: String in a.get_slice("=", 1).split(",", false):
				seeds.append(int(s))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var radii: Array[float] = []
	var counts: Array[int] = []
	for sd: int in seeds:
		var d := D.new()
		d.setup(bel, sd, D.make_plan(sd, [], 0, {}), true)
		for rec: Dictionary in d.settlement_recs:
			var c: Vector2 = rec["pos"]
			var far := 0.0
			var gaps := 0.0
			var bs: Array = rec["buildings"]
			for b: Dictionary in bs:
				var wh: Vector2 = b["half"]
				var bp: Vector2 = b["pos"]
				far = maxf(far, (bp - c).abs().length() + wh.length())
				var nn := INF
				for o: Dictionary in bs:
					if o != b:
						var r1 := Rect2(bp - wh, wh * 2.0)
						var r2 := Rect2((o["pos"] as Vector2) - (o["half"] as Vector2), (o["half"] as Vector2) * 2.0)
						var dx := maxf(0.0, maxf(r1.position.x - r2.end.x, r2.position.x - r1.end.x))
						var dz := maxf(0.0, maxf(r1.position.y - r2.end.y, r2.position.y - r1.end.y))
						nn = minf(nn, Vector2(dx, dz).length())
				gaps += nn if nn < INF else 0.0
			radii.append(far)
			counts.append(bs.size())
			print("EXTENT seed %d %s %s (%s, %s, %s): %d buildings, built radius %.1f m, mean gap to nearest %.1f m, plan radius %.1f; misses %s" % [
				sd, String(rec["hamlet_id"]), String(rec["name"]), String(rec["trade"]), String(rec["pattern"]), String(rec["centre"]),
				bs.size(), far, gaps / maxf(float(bs.size()), 1.0), float(rec["radius"]), str(rec.get("misses", {}))])
	var worst := 0.0
	var sum := 0.0
	for r: float in radii:
		worst = maxf(worst, r)
		sum += r
	var cmin := 99
	var cmax := 0
	for n: int in counts:
		cmin = mini(cmin, n)
		cmax = maxi(cmax, n)
	print("EXTENT SUMMARY %d settlements: built radius mean %.1f m, worst %.1f m; buildings %d to %d" % [radii.size(), sum / maxf(float(radii.size()), 1.0), worst, cmin, cmax])
	quit()
