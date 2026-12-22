extends SceneTree
## What a town costs, headless and exact: the draw calls of views in and round it (draw_call_count.gd) and the buffers it
## holds (vram_count.gd), by what they are.
##   godot --headless --path game --script res://tools/perf/town_census.gd [-- tier=5] [hamlet=0]
## Prints TOWN_CENSUS lines. Shadows are counted for the High preset at noon. People and animals are not in it.

const DC := preload("res://tools/perf/draw_call_count.gd")
const VC := preload("res://tools/perf/vram_count.gd")
const Report := preload("res://tools/perf/draw_call_report.gd")


func _initialize() -> void:
	_main.call_deferred()


static func _kind(n: Node) -> String:
	var s := String(n.name)
	for p: String in ["Variants", "Structures", "Dress", "Panes", "Smoke", "ShadowShell", "FarHouses", "Hedge", "Town"]:
		if s.begins_with(p):
			return s.rstrip("0123456789_@") if p == "Town" else p
	return "other"


func _main() -> void:
	var tier := 5
	var pick := 0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("tier="):
			tier = int(a.substr(5))
		elif a.begins_with("hamlet="):
			pick = int(a.substr(7))
	SettlementPlanner.tool_tiers = [tier, tier, tier]
	var r := Report.Runner.new(self)
	r.quiet = true
	r.vw = ValleyWorld.new()
	root.add_child(r.vw)
	r.vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false, "seed": 1})
	r.dc = DC.new()
	r.vw.region.focus_fn = func() -> Array[Vector3]: return [r.at] as Array[Vector3]
	var rec: Dictionary = r.vw.region.design.settlement_recs[pick]
	var c: Vector2 = rec["pos"]
	var arr: Vector2 = rec["arrival"]
	r.at = Vector3(c.x, 0.0, c.y)
	var end := Time.get_ticks_msec() + 400000
	var up := false
	while not up and Time.get_ticks_msec() < end:
		await process_frame
		up = r.vw.region.collision_live(c.x, c.y)
		for run in r.vw.region.site_runs:
			up = up and ((run.st["pos"] as Vector2).distance_to(c) > 200.0 or run.state == RegionPager.LIVE)
	var ok: bool = await r.stand(r.at, 200.0)
	var by := {}
	var seen := {}
	for nd: Node in r.vw.region.find_children("*", "GeometryInstance3D", true, false):
		var p := nd.get_parent()
		if not String(p.name).begins_with("Site_settlement") and not String(p.name).begins_with("Town_"):
			continue
		var k := _kind(nd)
		var row: Array = by.get_or_add(k, [0, 0, 0])
		var ms: Mesh = (nd as MeshInstance3D).mesh if nd is MeshInstance3D else ((nd as MultiMeshInstance3D).multimesh.mesh if nd is MultiMeshInstance3D else null)
		if ms == null:
			continue
		row[0] += 1
		row[1] += ms.get_surface_count()
		if not seen.has(ms.get_rid()):
			seen[ms.get_rid()] = true
			row[2] += VC.mesh_bytes(ms)
	print("TOWN_CENSUS %s (%s), %d buildings, %d wall pieces, settled %s" % [rec["hamlet_id"], rec.get("tier", ""), (rec["buildings"] as Array).size(), (rec.get("walls", []) as Array).size(), ok and up])
	for k2: String in by:
		print("TOWN_CENSUS   %-14s %4d nodes, %4d surfaces, %s" % [k2, by[k2][0], by[k2][1], VC.mb(by[k2][2])])
	var all := VC.measure(r.vw, r.vw.region)
	print("TOWN_CENSUS buffers of the whole valley %s: %s" % [VC.mb(all["total"]), str((all["by_cat"] as Dictionary).keys().map(func(x: String) -> String: return "%s %s" % [x, VC.mb(all["by_cat"][x])]))])
	var out_d := (arr - c).normalized()
	for v: Array in [["square N", c, Vector2(0, -1)], ["square E", c, Vector2(1, 0)], ["square S", c, Vector2(0, 1)], ["square W", c, Vector2(-1, 0)],
			["arrival", arr, -out_d], ["road 80 m out", arr + out_d * 80.0, -out_d], ["road 160 m out", arr + out_d * 160.0, -out_d]]:
		var row2: Dictionary = r.dc.call(&"count", r.eye_camera(v[1].x, v[1].y, v[2]), {"detail": true})
		var sites := {}
		for d: Array in row2.get("rows", []):
			var pth := String(d[0])
			if pth.contains("/Site_settlement") or pth.contains("/Town_"):
				var leaf := pth.get_slice("/", pth.get_slice_count("/") - 1)
				var g := leaf.rstrip("0123456789_@")
				sites[g] = int(sites.get(g, 0)) + int(d[2])
		print("TOWN_CENSUS view %-16s colour %4d, shadow %4d, both %4d; the town's own: %s" % [v[0], int(row2["total"]), int(row2.get("shadow_total", 0)), int(row2["total"]) + int(row2.get("shadow_total", 0)), str(sites)])
	quit()
