extends SceneTree
## Gates for running water (WaterFlow, WaterSurface) and Belorgard's millrace (ValleySitePlan.RACE):
##   1 the current: down the river everywhere on it, fastest in the middle, none away from it, a wake below a pier
##   2 the millrace: wet from the river to the pond without a gap, under the wheel, its water running that way; its outer wall dry
##   3 the mesh: every number finite, the bank's distance and the depth 0 at the waterline and growing out from it, the shore's
##     skin never under the ground nor more than RIM_UP over the water; the same mesh twice
## godot --headless --path game --script res://world/water/tests/test_water.gd

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1, &"temperate_meadow", true)
	var ow := VoxelOverworld.new()
	ow.landscape = bel
	ow.field = bel.voxel_field
	var fl := WaterFlow.belorgard(bel)
	ow._water_flow = fl
	# 1
	var against := 0
	var slower := 0
	var n := 0
	var sp := bel.river_spline
	for i in range(4, sp.size() - 5, 3):
		var d := (sp[i + 1] - sp[i]).normalized()
		var mid := fl.at(sp[i].x, sp[i].y)
		var off := sp[i] + Vector2(-d.y, d.x) * bel.river_widths[i] * 0.85
		n += 1
		against += 1 if mid.dot(d) <= 0.2 else 0
		slower += 1 if fl.at(off.x, off.y).length() < mid.length() else 0
	_ok(against == 0 and slower >= n * 9 / 10, "the river runs downstream at %d of %d places and slacks toward its banks at %d" % [n - against, n, slower])
	_ok(fl.at(30.0, 30.0) == Vector2.ZERO and fl.at(-6.0, -6.0) == Vector2.ZERO, "no current on dry land")
	var pier := ValleyLandscapeBuilder.BRIDGE_CENTER + Vector2(4.85, -1.0)
	var cur := fl.at(pier.x, pier.y + 3.0)
	_ok(fl.wake_at(pier.x, pier.y + 3.0, cur) > 0.2 and fl.wake_at(pier.x, pier.y - 6.0, cur) == 0.0, "broken water below the bridge's pier, none above it")
	# 2
	var race := SitePlan.RACE
	var dry: Array = []
	var wrong := 0
	for i in race.size() - 1:
		for k in 8:
			var p := race[i].lerp(race[i + 1], float(k) / 8.0)
			if ow.water_top_at(p.x, p.y) < -999.0:
				dry.append(p.snappedf(0.1))
			if i > 0 and fl.at(p.x, p.y).dot(race[i + 1] - race[i]) <= 0.0:
				wrong += 1
	_ok(dry.is_empty() and wrong == 0, "the millrace is wet from the river to the pond and runs that way (%d dry %s, %d against)" % [dry.size(), str(dry.slice(0, 6)), wrong])
	var isl_wet := 0
	for isl: Array in SitePlan.MILL_WALL:
		isl_wet += 1 if ow.water_top_at((isl[0] as Vector2).x, (isl[0] as Vector2).y) > -999.0 else 0
	_ok(isl_wet == 0, "its outer wall stands dry (%d of %d wet)" % [isl_wet, SitePlan.MILL_WALL.size()])
	# 3
	var out: Array = []
	out.resize(64)
	var t0 := Time.get_ticks_msec()
	var verts := 0
	var bad := 0
	var rims := 0
	var high := 0
	var deep_edge := 0
	var sunk := 0
	for t in 64:
		ow._water_task(t, out)
		if (out[t] as Array).is_empty():
			continue
		var v: PackedVector3Array = out[t][Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = out[t][Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = out[t][Mesh.ARRAY_TEX_UV]
		var uv2: PackedVector2Array = out[t][Mesh.ARRAY_TEX_UV2]
		verts += v.size()
		for i in v.size():
			if not v[i].is_finite() or not uv[i].is_finite() or not uv2[i].is_finite():
				bad += 1
			if c[i].a < 0.5:
				rims += 1
				if uv[i].x > (WaterSurface.STEEP_UP if VoxelOverworld._mill_bank(v[i].x, v[i].z) or VoxelOverworld._mill_bank(v[i].x - 0.6, v[i].z - 0.6) or VoxelOverworld._mill_bank(v[i].x + 0.6, v[i].z + 0.6) else WaterSurface.RIM_UP) + 0.1 and uv[i].y > 0.02:
					high += 1
				if i % 4 == 0:                        # a corner of the skin against the ground round it
					var gy := -1.0e9
					for q in 4:
						gy = maxf(gy, bel.voxel_field.height_at(v[i].x + (0.12 if q & 1 else -0.12), v[i].z + (0.12 if q & 2 else -0.12)))
					if uv[i].y > 0.4 and v[i].y < gy - 0.01:
						sunk += 1
						if sunk < 4:
							print("     under the ground at ", v[i], " ground ", gy, " over the water ", uv[i].x)
			elif absf(out[t][Mesh.ARRAY_NORMAL][i].y) > 0.5 and uv[i].x < 0.2 and c[i].r > 0.95:
				deep_edge += 1
	print("     %d vertices (%d of the shore) in %d ms on one thread" % [verts, rims, Time.get_ticks_msec() - t0])
	_ok(verts > 1000 and bad == 0 and rims > 0 and high == 0 and sunk == 0, "the mesh is whole: %d bad numbers; the shore's skin: %d of %d corners too high over the water, %d under the ground" % [bad, high, rims, sunk])
	_ok(deep_edge * 200 < verts, "water is shallow at its edge (%d of %d corners deep against the bank: walls)" % [deep_edge, verts])
	var again: Array = []
	again.resize(64)
	var pick := -1
	for t in 64:
		if not (out[t] as Array).is_empty():
			pick = t
	ow._water_task(pick, again)
	_ok(again[pick][Mesh.ARRAY_VERTEX] == out[pick][Mesh.ARRAY_VERTEX] and again[pick][Mesh.ARRAY_TEX_UV2] == out[pick][Mesh.ARRAY_TEX_UV2], "the same mesh twice")
	ow.free()
	print("WATER: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
