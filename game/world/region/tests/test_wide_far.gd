extends SceneTree
## The wide country's far ground by distance (RegionPager.far_level): 8 m cells near, 16 and 32 m farther off. What must hold where
## pages of unlike cells meet, as the shader draws them (each corner raised by its own UV.y): one page's side lets down far enough to
## close what the other leaves open, and a coarse page's corners stand on the same ground as a fine one's. The near country's pages are
## what they were. Planted: sides that are not let down.
##   godot --headless --path game --script res://world/region/tests/test_wide_far.gd -- [seed=1] [preset=old_empire] [pairs=8]

const Cost := preload("res://world/region/tools/wide_cost.gd")
const P := preload("res://world/region/region_pager.gd")

var passed := 0
var failed := 0


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


static func drawn(a: Array, k: int) -> float:
	return (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[k].y + maxf((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[k].y - P.FAR_KIND, 0.0)


## Along the line x = `at`: z -> [the drawn ground's height, how far down the page's sides reach there], from its triangles' edges.
static func side(a: Array, at: float) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var top := {}
	var low := {}
	for t in range(0, ix.size(), 3):
		for e in 3:
			var i := ix[t + e]
			var j := ix[t + (e + 1) % 3]
			if v[i].x != at or v[j].x != at or v[i].z == v[j].z:
				continue
			var lo := minf(v[i].z, v[j].z)
			var hi := maxf(v[i].z, v[j].z)
			for m in range(int(ceilf(lo)), int(hi) + 1):
				var y := lerpf(drawn(a, i), drawn(a, j), (float(m) - v[i].z) / (v[j].z - v[i].z))
				top[m] = maxf(float(top.get(m, -INF)), y)
				low[m] = minf(float(low.get(m, INF)), y)
	return [top, low]


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var got: Dictionary = Cost.lay(String(args.get("preset", "old_empire")), int(args.get("seed", "1")), 1)
	var d: RegionDesign = got["design"]
	var look := RegionBiomeLook.new()
	look.start(d)
	look.wait()
	print("    the lands' look map: %d x %d, %.0f ms on %d threads" % [look.map_n, look.map_n, look.map_ms, OS.get_processor_count()])
	var bytes := look.map_bytes()
	var wrong := 0
	var inside := 0
	for q0 in 6000:
		var i := int(RealmRng.draw_f01(1, 5, 0, 1, q0) * look.map_n)
		var j := int(RealmRng.draw_f01(1, 5, 0, 2, q0) * look.map_n)
		if q0 < 1500:                          # a quarter of them past the bounds, where the lands wander most
			i = i % 90
		var tx := look.texel_at(look.map_origin.x + (i + 0.5) * look.map_cell, look.map_origin.y + (j + 0.5) * look.map_cell)
		var o := (j * look.map_n + i) * 4
		wrong += 0 if bytes[o] == int(tx[0]) and bytes[o + 1] == int(tx[1]) and bytes[o + 2] == int(round(float(tx[2]) * 255.0)) and bytes[o + 3] == int(round(float(tx[3]) * 255.0)) else 1
		inside += 1 if look._one_land(Rect2(look.map_origin + Vector2(i / 8, j / 8) * 8.0 * look.map_cell, Vector2(8, 8) * look.map_cell)) >= 0 else 0
	_ok(wrong == 0 and inside > 1500, "the lands' map is texel_at's to the byte", "%d of 6000 differ; %.0f%% lie well inside one land" % [wrong, inside / 60.0])
	var cols := PackedColorArray()
	for hx in VoxelOverworld.RING_COLS:
		cols.append(Color(hx).srgb_to_linear())
	var pages := d.open_pages().filter(func(q: Vector2i) -> bool: return d.open_pages().has(q + Vector2i(1, 0)) and maxi(absi(q.x), absi(q.y)) > 1)
	var n := int(args.get("pairs", "8"))
	var open_m := -INF
	var bare_m := 0.0
	var apart := 0.0
	var said := {}
	for k in n:
		var p: Vector2i = pages[k * pages.size() / n]
		var x := RegionGrid.page_rect(p).end.x
		for lv: Array in [[0, 1], [1, 2]]:
			var arr: Array = []
			for q in 2:
				var t0 := Time.get_ticks_usec()
				var made := P.far_ground_arrays(d, p + Vector2i(q, 0), cols, look, P.FAR_CELL * float(1 << int(lv[q])), P.FAR_SKIRT_M)
				var s: Array = said.get_or_add(lv[q], [0, 0, 0])
				s[0] += 1
				s[1] += (Time.get_ticks_usec() - t0) / 1000
				s[2] += (made[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				arr.append(side(made, x))
			for m: int in (arr[0][0] as Dictionary):
				if not (arr[1][0] as Dictionary).has(m):
					continue
				var ya := float(arr[0][0][m])
				var yb := float(arr[1][0][m])
				apart = maxf(apart, absf(ya - yb))
				bare_m = maxf(bare_m, absf(ya - yb))
				# the higher page's side must reach the lower one's top
				open_m = maxf(open_m, float(arr[0][1][m]) - yb if ya > yb else float(arr[1][1][m]) - ya)
	_ok(open_m <= 0.0, "no gap between pages of unlike cells, %d pairs" % (n * 2), "the sides reach %.1f m past the worst step of %.1f m" % [-open_m, apart])
	_ok(bare_m > 0.5, "planted: without the sides let down there is a gap", "%.1f m" % bare_m)
	for l: int in said:
		print("    cells of %d m: %d ms and %d vertices a page" % [int(P.FAR_CELL) << l, said[l][1] / said[l][0], said[l][2] / said[l][0]])
	var near := P.far_ground_arrays(d, Vector2i(1, 0), cols, look)
	_ok((near[Mesh.ARRAY_INDEX] as PackedInt32Array).size() >= 64 * 64 * 6 * 3 / 4 and side(near, RegionGrid.page_rect(Vector2i(1, 0)).end.x)[1] == side(near, RegionGrid.page_rect(Vector2i(1, 0)).end.x)[0], "a page asked for as before has no sides let down")
	var from := Vector3(d.plan["hamlets"][5]["pos"].x, 0, d.plan["hamlets"][5]["pos"].y)
	var count := [0, 0, 0]
	for q2: Vector2i in d.open_pages():
		var r := RegionGrid.page_rect(q2)
		var dx := maxf(maxf(r.position.x - from.x, from.x - r.end.x), 0.0)
		var dz := maxf(maxf(r.position.y - from.z, from.z - r.end.y), 0.0)
		count[P.far_level(sqrt(dx * dx + dz * dz))] += 1
	print("    from the far city: %d pages of 8 m, %d of 16, %d of 32" % count)
	_ok(P.far_level(1023.0) == 0 and P.far_level(1025.0) == 1 and P.far_level(2049.0) == 2 and P.FAR_LEVELS_M[0] > 480.0 + 300.0, "a page is at its finest long before a block of it is live")
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
