extends SceneTree
## Headless gates of the World track's round three on the voxel field and the site plan (no scene, no renderer):
##   godot --headless --path game --script res://tests/world/test_valley_ground.gd
## (a) Roads: walking every road's centre line, no 0.25 m stair is drawn between two road-bed cells; they are one
##     sloped grade (VoxelTerrainMesher.road_grade_flags). Prints `road_ledges=<n>` (gate 0) and the steps it
##     smoothed, `road_steps_graded=<n>`.
## (b) Belorgard: the town's pieces (buildings, stalls, carts, lines, piles, gardens ...) inside 62 m of the
##     crossroads, and the bare census: 8 m cells of the town (within 54 m) whose centre is more than 6 m from every
##     piece's lot and every planted tree, leaving out the square, road beds, water and worked ground. Prints `town_pieces=<n> town_bare_cells=<n>`.
## (c) The falls: three tiers from the lip to the pool in every chute (the bed never rises downstream), the rock
##     ribs stand above the water sheet, the spray-wet rock is there.
## (d) Determinism: a fresh field build (no cache) equals the cached one cell for cell (heights, materials, road
##     grade flags), and its digest is printed as `field_digest=<hex>`.

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const TOWN_R := 62.0
const TOWN_MIN_PIECES := 110        # round two had 66 pieces within 62 m; round three has 114 (docs/visual-audit/world/README.md)
const TOWN_MAX_BARE := 8            # 8 m cells; round two measured 53 bare of 93, round three 4 of 86

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		printerr("  [FAIL] %s" % msg)


func _run() -> void:
	print("VALLEY GROUND -- roads, Belorgard, the falls, field determinism")
	var t0 := Time.get_ticks_msec()
	var lb := ValleyLandscapeBuilder.new()
	lb.prepare(1, &"temperate_meadow", false)
	print("prepare: %d ms" % (Time.get_ticks_msec() - t0))
	_roads(lb)
	_town(lb)
	_falls(lb)
	_determinism(lb)
	print("VALLEY_GROUND_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ (a) roads

func _roads(lb: ValleyLandscapeBuilder) -> void:
	print("-- (a) road grade")
	var f = lb.voxel_field
	var flags: Dictionary = {}          # tile -> PackedByteArray
	var smooth := func(ci: int, cj: int) -> bool:
		var t: int = (cj >> 8) * F.TILES + (ci >> 8)
		if not flags.has(t):
			flags[t] = M.road_grade_flags(f, t)
		return (flags[t] as PackedByteArray)[(cj & 255) * F.TILE + (ci & 255)] != 0
	var ledges := 0
	var graded := 0
	var other_steps := 0
	var worst: Array = []
	for rid: String in lb.road_splines:
		var poly: PackedVector2Array = lb.road_splines[rid]
		var prev := Vector2i(-1, -1)
		var seen: Dictionary = {}
		for k in range(poly.size() - 1):
			var a := poly[k]
			var b := poly[k + 1]
			var n := maxi(1, int(ceil(a.distance_to(b) / 0.0625)))
			for s in n + 1:
				var p := a.lerp(b, float(s) / float(n))
				var c := Vector2i(int(floor((p.x + F.HALF) * F.INV_CELL)), int(floor((p.y + F.HALF) * F.INV_CELL)))
				if c == prev:
					continue
				if prev.x >= 0:
					var path: Array = [prev, c] if (c.x == prev.x or c.y == prev.y) else [prev, Vector2i(c.x, prev.y), c]
					for q in range(path.size() - 1):
						var c0: Vector2i = path[q]
						var c1: Vector2i = path[q + 1]
						var key := "%d,%d|%d,%d" % [c0.x, c0.y, c1.x, c1.y]
						if seen.has(key):
							continue
						seen[key] = true
						var h0: int = f.cell_h(c0.x, c0.y)
						var h1: int = f.cell_h(c1.x, c1.y)
						if h0 == h1:
							continue
						if f.cell_r(c0.x, c0.y) != F.LIES_WAY or f.cell_r(c1.x, c1.y) != F.LIES_WAY:
							other_steps += 1          # a bridge, a pad or the square: not road bed, levelled by design
							continue
						if smooth.call(c0.x, c0.y) and smooth.call(c1.x, c1.y):
							graded += 1
						else:
							ledges += 1
							if worst.size() < 8:
								worst.append("%s at (%.1f, %.1f) %d->%d" % [rid, p.x, p.y, h0, h1])
				prev = c
	print("road_ledges=%d road_steps_graded=%d off_bed_steps=%d" % [ledges, graded, other_steps])
	for w: String in worst:
		print("    LEDGE %s" % w)
	_ok(graded > 0, "the road grade smooths %d steps on the road beds" % graded)
	_ok(ledges == 0, "no 0.25 m stair drawn across a road bed (road_ledges=%d)" % ledges)


# ------------------------------------------------------------------ (b) Belorgard

func _town(lb: ValleyLandscapeBuilder) -> void:
	print("-- (b) Belorgard's density")
	var pieces := 0
	var by_type: Dictionary = {}
	var cover: Array = []               # [centre, half extents (m, turned) or ZERO, radius]
	for st: Dictionary in lb.site_plan.sites:
		var p: Vector2 = st["pos"]
		if p.length() > TOWN_R:
			continue
		pieces += 1
		by_type[String(st["type"])] = int(by_type.get(String(st["type"]), 0)) + 1
		var h: Vector2 = st.get("half", Vector2.ZERO)
		if (int(st["rot"]) & 1) == 1:
			h = Vector2(h.y, h.x)
		cover.append([p, h, maxf(float(st.get("radius", 0.0)), 2.5)])
	for tr: Dictionary in lb.site_plan.town_trees:
		cover.append([tr["pos"] as Vector2, Vector2.ZERO, 3.0])
	var bare := 0
	var cells := 0
	var bare_list: Array = []
	for j in range(-8, 8):
		for i in range(-8, 8):
			var c := Vector2((float(i) + 0.5) * 8.0, (float(j) + 0.5) * 8.0)
			if c.length() > 54.0:
				continue
			var mat: int = lb.voxel_field.mat_at(c.x, c.y)
			# Not counted: the square, road beds, water, paving, and worked ground (plots, yards, stubble).
			if F.square_weight(c.x, c.y) > 0.0 or lb.voxel_field.road_edge_at(c.x, c.y) < 1.5 or lb.voxel_field.river_edge_at(c.x, c.y) < 1.0 \
					or mat in [F.Mat.COBBLE, F.Mat.COBBLE_Z, F.Mat.FLAG, F.Mat.KERB, F.Mat.SOIL, F.Mat.STUBBLE, F.Mat.YARD]:
				continue
			cells += 1
			var near := false
			for cv: Array in cover:
				var cp: Vector2 = cv[0]
				var ch: Vector2 = cv[1]
				var reach := 6.0          # a piece dresses the ground 6 m round its lot or its own reach
				if ch != Vector2.ZERO:
					var dx := maxf(absf(c.x - cp.x) - ch.x, 0.0)
					var dz := maxf(absf(c.y - cp.y) - ch.y, 0.0)
					near = Vector2(dx, dz).length() < reach
				else:
					near = c.distance_to(cp) < float(cv[2]) + reach
				if near:
					break
			if not near:
				bare += 1
				bare_list.append("(%.0f, %.0f)" % [c.x, c.y])
	print("town_pieces=%d town_bare_cells=%d of %d  types=%s" % [pieces, bare, cells, JSON.stringify(by_type)])
	if not bare_list.is_empty():
		print("    bare: %s" % ", ".join(bare_list))
	_ok(pieces >= TOWN_MIN_PIECES, "Belorgard holds %d pieces within %d m (at least %d)" % [pieces, int(TOWN_R), TOWN_MIN_PIECES])
	_ok(bare <= TOWN_MAX_BARE, "%d bare 8 m cells in the town ring (at most %d)" % [bare, TOWN_MAX_BARE])
	for want: String in ["washing_line", "hay_wagon", "smith_stock", "water_trough", "chicken_coop", "tavern_hall"]:
		_ok(by_type.has(want), "the town has a %s" % want)


# ------------------------------------------------------------------ (c) the falls

func _falls(lb: ValleyLandscapeBuilder) -> void:
	print("-- (c) the falls")
	var cx := ValleyLandscapeBuilder.WATERFALL_CENTER.x
	var rising := 0
	var tiers_bad := 0
	for dx in range(-7, 8):
		var x := cx + float(dx) + 0.5
		var last := 1000.0
		var levels: Dictionary = {}
		var z := ValleyLandscapeBuilder.FALLS_LIP_Z - 3.0
		while z < ValleyLandscapeBuilder.FALLS_POOL_Z + 3.0:
			var b := ValleyLandscapeBuilder.falls_bed(z, x)
			if b > last + 1e-6:
				rising += 1
			last = b
			levels[snappedf(b, 0.01)] = true
			z += 0.25
		if levels.size() != 4:
			tiers_bad += 1
	_ok(rising == 0, "the falls' bed never rises downstream (%d rises)" % rising)
	_ok(tiers_bad == 0, "every chute has the upper river, two ledges and the pool (%d columns off)" % tiers_bad)
	var ribs := 0
	var low_ribs := 0
	for zi in range(int(ValleyLandscapeBuilder.FALLS_LIP_Z) - 1, int(ValleyLandscapeBuilder.FALLS_POOL_Z) + 1):
		for dx2 in range(-6, 7):
			var x2 := cx + float(dx2) + 0.5
			var z2 := float(zi) + 0.5
			var top := ValleyLandscapeBuilder.falls_rib_top(x2, z2)
			if top < -999.0:
				continue
			ribs += 1
			if top < ValleyLandscapeBuilder.falls_bed(z2, x2) + 0.3 + 0.5:
				low_ribs += 1
	_ok(ribs > 0 and low_ribs == 0, "two rock ribs split the falls (%d cells), each over half a metre proud of the sheet (%d low)" % [ribs, low_ribs])
	var wet := 0
	for j in range(-184, -156):
		for i in range(-26, 26):
			if lb.voxel_field.mat_at(cx + float(i), float(j)) == F.Mat.WET:
				wet += 1
	_ok(wet > 40, "spray-wet rock round the falls (%d 1 m samples)" % wet)


# ------------------------------------------------------------------ (d) determinism

func _digest(f) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for t in (f.tiles_h as Array).size():
		ctx.update((f.tiles_h[t] as PackedInt32Array).to_byte_array())
		ctx.update(f.tiles_m[t] as PackedByteArray)
		ctx.update(f.tiles_r[t] as PackedByteArray)
	return ctx.finish().hex_encode()


func _determinism(lb: ValleyLandscapeBuilder) -> void:
	print("-- (d) field determinism")
	var first := _digest(lb.voxel_field)
	var had := OS.get_environment("REALM_NO_FIELD_CACHE")
	OS.set_environment("REALM_NO_FIELD_CACHE", "1")
	var fresh := ValleyLandscapeBuilder.new()
	fresh.prepare(1, &"temperate_meadow", false)
	OS.set_environment("REALM_NO_FIELD_CACHE", had)
	var second := _digest(fresh.voxel_field)
	print("field_digest=%s" % second.substr(0, 16))
	_ok(first == second, "a fresh build equals the first (cached or not) cell for cell (%s / %s)" % [first.substr(0, 16), second.substr(0, 16)])
	var other := ValleyLandscapeBuilder.new()
	OS.set_environment("REALM_NO_FIELD_CACHE", "1")
	other.prepare(2, &"temperate_meadow", false)
	OS.set_environment("REALM_NO_FIELD_CACHE", had)
	_ok(_digest(other.voxel_field) != second, "seed 2 gives a different field")
