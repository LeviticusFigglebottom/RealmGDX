extends "res://world/settlement/tools/settlement_photos.gd"
## P1 perf (round seven): the draw calls of an outlying settlement, by source, for the settle lane (budget 350). It
## walks settlement_photos' views (entrance, square, inn; seed 1, High, 1920x1080) and at each one prints:
##   - the frame's real draw calls;
##   - the census estimate by group (tools/visual_audit/scene_census.gd: main, sun cascades, omni faces, spot), top 20;
##   - the measured calls by layer (tools/visual_audit/draw_breakdown.gd: each group hidden in turn), top 20.
##   REALM_REGION=1 godot --path game --script res://tools/perf/settlement_census.gd -- out=<dir> \
##       --saves-root=<dir> --prefs-dir=<dir> [only=hamlet_1] [hours=12,21]
## Lines start SETTLE_CENSUS; the whole of it also goes to <out>/settlement_census.json.

const _SceneCensusT := preload("res://tools/visual_audit/scene_census.gd")

var _census_rows: Array = []


func _save(name: String) -> void:
	await super(name)
	var lv := _valley()
	var cam := root.get_viewport().get_camera_3d()
	if lv == null or cam == null:
		return
	await process_frame
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var e: Dictionary = _SceneCensusT.estimate(lv, cam)
	var place := ""
	var best := INF
	var rg: Variant = (lv.get("world") as Object).get("region")
	if rg != null:
		for rec: Dictionary in (rg as Object).get("design").get("settlement_recs"):
			var d := (rec["pos"] as Vector2).distance_to(Vector2(cam.global_position.x, cam.global_position.z))
			if d < best:
				best = d
				place = String(rec.get("name", ""))
	print("SETTLE_CENSUS %s (%s) real %d, estimate %d (main %d, sun %d, omni %d, spot %d)" % [name, place, calls, e["total"], e["main"],
		e["sun"], e["omni"], e["spot"]])
	var bg: Dictionary = e["by_group"]
	var keys := bg.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(bg[a]) > int(bg[b]))
	for k: String in keys.slice(0, 20):
		print("SETTLE_CENSUS %s   est %4d  %s  [main, sun, omni, spot] %s" % [name, int(bg[k]), k, str((e["by_pass"] as Dictionary).get(k, []))])
	# The region pager holds most of it: its main-pass estimate by kind of child (numbers folded, so the 1,700 blocks
	# and buildings group by what they are).
	var rgn: Node = lv.find_child("RegionPager", true, false)
	if rgn != null:
		var er: Dictionary = _SceneCensusT.estimate(rgn, cam)
		var folded := {}
		var digits := RegEx.create_from_string("[0-9]+")
		for k: String in er["by_group"]:
			var fk := digits.sub(k, "#", true)
			folded[fk] = int(folded.get(fk, 0)) + int(er["by_group"][k])
		var fks := folded.keys()
		fks.sort_custom(func(a: String, b: String) -> bool: return int(folded[a]) > int(folded[b]))
		for k: String in fks.slice(0, 15):
			print("SETTLE_CENSUS %s   region %4d  %s" % [name, int(folded[k]), k])
	# Round eight: the valley's own meshes (VoxelOverworld) in this view: each one's nearest distance from the camera,
	# its size, and whether its box is inside the frustum (what the main pass draws).
	var ow: Node = lv.find_child("VoxelOverworld", true, false)
	if ow != null:
		var planes := cam.get_frustum()
		var cp := cam.global_position
		for gi: Node in ow.find_children("*", "GeometryInstance3D", true, false):
			var g := gi as GeometryInstance3D
			if not g.is_visible_in_tree():
				continue
			var box := g.global_transform * g.get_aabb()
			var inside := true
			for p: Plane in planes:
				var far_c := Vector3(box.end.x if p.normal.x < 0.0 else box.position.x, box.end.y if p.normal.y < 0.0 else box.position.y,
					box.end.z if p.normal.z < 0.0 else box.position.z)
				if p.is_point_over(far_c):
					inside = false
					break
			if not inside:
				continue
			var near := cp.clamp(box.position, box.end)
			print("SETTLE_OW %s  %-40s near %6.0f m  centre %6.0f m  size %s  vis_end %.0f" % [name, String(g.get_parent().name) + "/" + String(g.name),
				cp.distance_to(near), cp.distance_to(box.get_center()), str(box.size.round()), g.visibility_range_end])
	var bd: Dictionary = await _BreakdownT.measure(self, lv, lv.get("world"), 2)
	var layers: Dictionary = bd["layers"]
	var lk := layers.keys()
	lk.sort_custom(func(a: String, b: String) -> bool: return int(layers[a][0]) > int(layers[b][0]))
	for k: String in lk.slice(0, 20):
		print("SETTLE_CENSUS %s   measured %4d calls  %4d nodes  %s" % [name, int(layers[k][0]), int(layers[k][1]), k])
	_census_rows.append({"name": name, "place": place, "real": calls, "estimate": e["total"], "by_group": bg, "measured": layers})
	_write("settlement_census.json", {"rows": _census_rows})
