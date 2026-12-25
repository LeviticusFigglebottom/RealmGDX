extends SceneTree
## Does any road of the open country cross water other than on a bridge (docs/cloud/we/road_ahead.md)? Every metre and a half of every
## region road, over several worlds: is the way's own bed under the water there (river, lake, pool or mire)?
## godot --headless --path game --script res://world/region/tools/road_water_probe.gd [-- seeds=1,2,5]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := PackedStringArray(["1", "2", "3", "5", "7", "11", "15", "23"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=").split(",")
	for s in seeds:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(s), &"temperate_meadow", true)
		var d := RegionDesign.new()
		d.setup(bel, int(s), RegionDesign.make_plan(int(s)), true)
		print("world %s: %s" % [s, str(probe(d))])
	quit(0)


## {roads, points, over (points of a road over water), on_bridge (of those, on a deck), wet (the rest that lie under it), where}.
static func probe(d: RegionDesign, planted := Vector2.INF) -> Dictionary:
	var out := {"roads": d.road_ids.size(), "points": 0, "on_bridge": 0, "wet": 0, "deepest": 0.0, "where": []}
	for id in d.road_ids:
		var poly: PackedVector2Array = d.road_splines[id]
		for i in range(1, poly.size()):
			var parts := maxi(1, ceili(poly[i - 1].distance_to(poly[i]) / 1.5))
			for u in parts:
				_ask(d, poly[i - 1].lerp(poly[i], float(u) / float(parts)), id, out)
	if planted.is_finite():
		_ask(d, planted, "planted", out)
	return out


static func _ask(d: RegionDesign, p: Vector2, id: String, out: Dictionary) -> void:
	if maxf(absf(p.x), absf(p.y)) <= RegionDesign.HALF_B or maxf(absf(p.x), absf(p.y)) > d.half:
		return
	out["points"] = int(out["points"]) + 1
	var w := d.water_at(p.x, p.y)
	if w <= RegionDesign.NO_WATER + 1.0:
		return
	if is_finite(d.deck_y_at(p.x, p.y)):
		out["on_bridge"] = int(out["on_bridge"]) + 1
		return
	var way := d.way_at(p.x, p.y)
	if float(way[1]) < w - 0.05:
		out["wet"] = int(out["wet"]) + 1
		out["deepest"] = maxf(float(out["deepest"]), w - float(way[1]))
		(out["where"] as Array).append("%s at %s, %.2f m" % [id, str(p.round()), w - float(way[1])])
