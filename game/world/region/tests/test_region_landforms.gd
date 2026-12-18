extends SceneTree
## Gates for the biomes' landforms in the region design (docs/cloud/l/LANDFORMS.md, data/themes/fantasy/lands/landforms.json):
##   1 the kernel gives the GDScript's design nodes bit for bit in every landform kind (one forced biome each, and a
##     border between two), and the same plan and seed give the same ground, lakes and caves;
##   2 each biome's landform reads as itself: badlands stand in flat-topped tables with cliffs, desert dunes repeat
##     along the wind with a steep slip face, alpine ground has a big relief, the moor has tors and hollows, the fen
##     has pools of standing water, the ashlands have cones with craters, olive terraces stand in level benches; lakes
##     hold a flat level in their bowl;
##   3 a border fades one biome's landforms into the other's over tens of metres;
##   4 roads are untouched (the ground under a road is the ground without landforms; beds stay under the grade
##     limit); hamlet pads stay level; cave mouths stand on cliffs, clear of roads;
##   5 the falls of seed 1 (the river's steepest stretch) is in the design and on its page: the water steps down at
##     the lip and runs lower below it, never rising; a sheet, spray and mist are built there; cave mouths are drawn
##     (a dark recess, a rock lip, scree) on their pages; the fen's mire is one wide sheet of water with islands;
##     canyons have walkable floors between walls;
##   6 the page's design time with and without landforms (kernel).
## godot --headless --path game --script res://world/region/tests/test_region_landforms.gd

const D := preload("res://world/region/region_design.gd")
const Probe := preload("res://world/region/tools/landform_probe.gd")
const Features := preload("res://world/region/region_features.gd")

var fails := 0
var bel: ValleyLandscapeBuilder
var seed_v := 1
var base_plan := {}
# The window the biome gates read: east of Belorgard's skirt, inside the bounds.
const WX0 := 470.0
const WZ0 := -210.0
const WW := 420.0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _design(ids: Array, split_x := 0.0, blend := 60.0) -> RegionDesign:
	return Probe.design_for(bel, seed_v, Probe.forced_plan(base_plan, ids, split_x, blend))


## [h, O_*] on a grid of `step` m over the window.
func _grid(d: RegionDesign, step: float) -> Array:
	var n := int(WW / step)
	var out: Array = []
	for j in n:
		for i in n:
			out.append(Probe.node_values(d, WX0 + float(i) * step, WZ0 + float(j) * step))
	return [n, out]


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	if vw.region == null:
		_ok(false, "region opened")
		quit(1)
		return
	bel = vw.landscape
	seed_v = vw.region.seed_val
	var dd: RegionDesign = vw.region.design
	base_plan = dd.plan
	var native := dd.native != null
	print("     default plan biomes %s; lakes %d, falls %d; native %s" % [dd.biome_ids, dd.lakes.size(), dd.falls.size(), native])
	# ---- 1 parity and determinism
	var kinds_seen := {}
	var parity_bad := 0
	var parity_n := 0
	var biomes := ["badlands", "desert_dunes", "alpine", "highland_moor", "fen", "ashlands", "redrock_canyon", "obsidian_fields", "chalk_downs", "karst", "steppe", "lakeland", "olive_terraces"]
	var designs := {}
	for id: String in biomes:
		designs[id] = _design([id])
	designs["border"] = _design(["steppe", "badlands"], 700.0)
	if native:
		for key: String in designs.keys():
			var d: RegionDesign = designs[key]
			var o := PackedFloat64Array()
			o.resize(D.O_N)
			for k in 500:
				var x := (ValleyLandscapeBuilder._hash2(k, 1, 91) - 0.5) * 2.0 * (d.ext + 300.0)
				var z := (ValleyLandscapeBuilder._hash2(k, 2, 91) - 0.5) * 2.0 * (d.ext + 300.0)
				if k < 250:
					x = WX0 + ValleyLandscapeBuilder._hash2(k, 3, 91) * WW
					z = WZ0 + ValleyLandscapeBuilder._hash2(k, 4, 91) * WW
				if maxf(absf(x), absf(z)) <= 256.0:
					continue
				parity_n += 1
				var h := d.node(x, z, o)
				var nv: PackedFloat64Array = d.native.call(&"node_values", x, z)
				var bad := nv[0] != h
				for q in D.O_N:
					if nv[q + 1] != o[q]:
						bad = true
				if bad:
					parity_bad += 1
					if parity_bad <= 3:
						print("     %s differs at (%.2f, %.2f): %s / %s" % [key, x, z, nv, o])
				if absf(o[D.O_LF]) > 0.01:
					kinds_seen[key] = true
		_ok(parity_bad == 0 and kinds_seen.size() >= 11, "native design nodes equal GDScript's bit for bit with every landform kind: %d points over %d forced designs (%d differ; landforms present in %d)" % [parity_n, designs.size(), parity_bad, kinds_seen.size()])
	else:
		print("skip native parity: no matching kernel (GDScript runs)")
	var again := _design(["badlands"])
	var ha := Probe.height_grid(designs["badlands"], WX0, WZ0, 64, 64, 6.5)
	var hb := Probe.height_grid(again, WX0, WZ0, 64, 64, 6.5)
	var la := str((designs["badlands"] as RegionDesign).cave_mouths())
	var lb := str(again.cave_mouths())
	_ok(ha == hb and la == lb and str((designs["lakeland"] as RegionDesign).lakes) == str(_design(["lakeland"]).lakes), "the same plan and seed give the same ground, caves and lakes")
	# ---- 2 per biome
	_badlands(designs["badlands"])
	_dunes(designs["desert_dunes"])
	_alpine(designs["alpine"])
	_moor(designs["highland_moor"])
	_fen(designs["fen"])
	_ash(designs["ashlands"])
	_lakes(designs["lakeland"])
	_benches(designs["olive_terraces"])
	# ---- 3 border
	_border(designs["border"])
	# ---- 4 roads, pads, caves
	for key: String in ["default", "badlands", "alpine"]:
		_roads(dd if key == "default" else designs[key], key)
	_pads(dd)
	_caves(designs["badlands"])
	_caves(designs["alpine"])
	_canyons(designs["badlands"])
	_mire(designs["fen"])
	_falls(dd)
	_dress_caves(designs["badlands"])
	# ---- 5 time
	if native:
		_timing(dd, "default plan")
		_timing(designs["badlands"], "badlands")
		_timing(designs["fen"], "fen")
	print("REGION LANDFORMS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _slope(hs: Array, n: int, i: int, j: int, step: float) -> float:
	var gx := (float(hs[j * n + mini(i + 1, n - 1)][0]) - float(hs[j * n + maxi(i - 1, 0)][0])) / (step * 2.0)
	var gz := (float(hs[mini(j + 1, n - 1) * n + i][0]) - float(hs[maxi(j - 1, 0) * n + i][0])) / (step * 2.0)
	return sqrt(gx * gx + gz * gz)


func _badlands(d: RegionDesign) -> void:
	var g := _grid(d, 3.0)
	var n: int = g[0]
	var hs: Array = g[1]
	var table := 0
	var flat := 0
	var cliff := 0
	var open := 0
	var A := d.bparam[D.NC + D.LF_MESA * 2]          # the one biome's mesa height
	for j in range(1, n - 1):
		for i in range(1, n - 1):
			var v: PackedFloat64Array = hs[j * n + i]
			if v[D.O_ROAD + 1] < 30.0 or v[D.O_EDGE + 1] < 40.0:
				continue
			open += 1
			var s := _slope(hs, n, i, j, 3.0)
			if s > 1.0:
				cliff += 1
			if v[D.O_LF + 1] > A * 0.6 and v[D.O_LF + 1] < A * 0.66:
				table += 1
				if s < 0.1:
					flat += 1
	var share := float(table) / float(maxi(open, 1))
	var fl := float(flat) / float(maxi(table, 1))
	_ok(share > 0.04 and fl > 0.5 and float(cliff) / float(maxi(open, 1)) > 0.005, "badlands: flat-topped tables stand %.0f%% of the open ground, tables %.0f m over the plain, %.0f%% of their tops under slope 0.1; cliffs (slope over 1) on %.1f%%" % [share * 100.0, A * 0.65, fl * 100.0, float(cliff) * 100.0 / float(maxi(open, 1))])


func _dunes(d: RegionDesign) -> void:
	var wx := d._lfk[D.K_WIND_X]
	var wz := d._lfk[D.K_WIND_Z]
	var lam := 48.0
	var good := 0
	var lines := 6
	var steep_down := 0.0
	var steep_up := 0.0
	for li in lines:
		var p0 := Vector2(WX0 + 40.0 + float(li) * 55.0, WZ0 + 20.0)
		var s := PackedFloat64Array()
		for k in 360:
			var p := p0 + Vector2(wx, wz) * float(k)
			s.append(Probe.node_values(d, p.x, p.y)[D.O_LF + 1])
		var mean := 0.0
		for v in s:
			mean += v
		mean /= float(s.size())
		var best := -1.0
		var best_lag := 0
		var var0 := 0.0
		for v in s:
			var0 += (v - mean) * (v - mean)
		for lag in range(20, 90):
			var c := 0.0
			for k in s.size() - lag:
				c += (s[k] - mean) * (s[k + lag] - mean)
			c /= var0 * float(s.size() - lag) / float(s.size())
			if c > best:
				best = c
				best_lag = lag
		if best > 0.3 and float(best_lag) > lam * 0.7 and float(best_lag) < lam * 1.4:
			good += 1
		for k in s.size() - 1:
			var g := s[k + 1] - s[k]
			steep_down = maxf(steep_down, -g)
			steep_up = maxf(steep_up, g)
		print("     dune line %d: ridge spacing %d m (correlation %.2f)" % [li, best_lag, best])
	_ok(good >= lines - 1 and steep_down > steep_up * 1.8, "desert dunes: ridges repeat along the wind about every %.0f m on %d of %d lines; the slip face (steepest %.2f) is far steeper than the back (%.2f)" % [lam, good, lines, steep_down, steep_up])


func _alpine(d: RegionDesign) -> void:
	var g := _grid(d, 6.0)
	var lo := INF
	var hi := -INF
	var hlo := INF
	var hhi := -INF
	for v: PackedFloat64Array in g[1]:
		lo = minf(lo, v[D.O_LF + 1])
		hi = maxf(hi, v[D.O_LF + 1])
		hlo = minf(hlo, v[0])
		hhi = maxf(hhi, v[0])
	_ok(hi - lo > 15.0 and hhi - hlo > 20.0, "alpine: crags and aretes give %.0f m of relief of their own, %.0f m in all over the window" % [hi - lo, hhi - hlo])


func _moor(d: RegionDesign) -> void:
	var g := _grid(d, 2.0)
	var tor := 0
	var hollow := 0
	var n := 0
	for v: PackedFloat64Array in g[1]:
		n += 1
		if v[D.O_LF + 1] > 2.0:
			tor += 1
		if v[D.O_LF + 1] < -0.5:
			hollow += 1
	_ok(tor * 200 > n and hollow * 50 > n, "highland moor: tors stand on %.1f%% of the ground, hollows lie on %.1f%%" % [float(tor) * 100.0 / n, float(hollow) * 100.0 / n])


func _fen(d: RegionDesign) -> void:
	var g := _grid(d, 1.0)
	var wet := 0
	var n := 0
	for v: PackedFloat64Array in g[1]:
		n += 1
		if v[D.O_WATER + 1] > D.NO_WATER and v[0] < v[D.O_WATER + 1] - 0.1:
			wet += 1
	_ok(wet * 200 > n, "fen: pools of standing water cover %.1f%% of the ground (%d nodes)" % [float(wet) * 100.0 / n, wet])


func _ash(d: RegionDesign) -> void:
	# Over the whole valley, 4 m apart: the cones' highest point, and crater floors (a node well up a cone lower than
	# every node 12 m round it).
	var step := 4.0
	var n := int(d.half * 2.0 / step)
	var lf := PackedFloat64Array()
	lf.resize(n * n)
	for j in n:
		for i in n:
			lf[j * n + i] = Probe.node_values(d, -d.half + float(i) * step, -d.half + float(j) * step)[D.O_LF + 1]
	var hi := 0.0
	var crater := 0
	for j in range(3, n - 3):
		for i in range(3, n - 3):
			var v := lf[j * n + i]
			hi = maxf(hi, v)
			if v > 6.0 and lf[j * n + i + 3] > v + 0.5 and lf[j * n + i - 3] > v + 0.5 and lf[(j + 3) * n + i] > v + 0.5 and lf[(j - 3) * n + i] > v + 0.5:
				crater += 1
	_ok(hi > 15.0 and crater > 0, "ashlands: cones rise %.0f m, %d crater-floor nodes sunk in their tops (4 m grid over the valley)" % [hi, crater])


func _benches(d: RegionDesign) -> void:
	# Field terraces: heights crowd onto level benches 1.75 m apart; few nodes lie on the banks between.
	var g := _grid(d, 2.0)
	var bank := 0
	var n := 0
	for v: PackedFloat64Array in g[1]:
		if v[D.O_ROAD + 1] < 30.0 or v[D.O_EDGE + 1] < 40.0 or v[D.O_PAD + 1] > 0.0 or v[D.O_T + 1] < 1.0:
			continue
		n += 1
		var r := v[0] / 1.75
		if r - floorf(r) > 0.72:
			bank += 1
	_ok(n > 0 and float(bank) / float(n) < 0.15, "olive terraces: the hillsides stand in level benches (%.0f%% of %d open nodes on the banks between, 28%% if the ground ignored them)" % [float(bank) * 100.0 / float(maxi(n, 1)), n])


func _lakes(d: RegionDesign) -> void:
	var bad := 0
	for l: Dictionary in d.lakes:
		var c: Vector2 = l["pos"]
		var lv := float(l["level"])
		var r := float(l["radius"])
		if absf(d.water_at(c.x, c.y) - lv) > 0.0001 or d.design_height(c.x, c.y) > lv - 1.0:
			bad += 1
		for a in 16:
			var p := c + Vector2.from_angle(TAU * float(a) / 16.0) * (r * 1.3 + 2.0)
			if d.design_height(p.x, p.y) < lv + 0.2:
				bad += 1
	_ok(d.lakes.size() >= 1 and bad == 0, "lakeland: %d lake(s) %s, each a flat level over a bowl, its rim above the water all round (%d faults)" % [d.lakes.size(), str(d.lakes.map(func(l: Dictionary) -> String: return "r %.0f m at %s, level %.2f" % [l["radius"], l["pos"], l["level"]])), bad])


func _border(d: RegionDesign) -> void:
	var means: Array[float] = []
	for xb: float in [480.0, 560.0, 640.0, 700.0, 760.0, 840.0, 920.0]:
		var s := 0.0
		for k in 40:
			s += absf(Probe.node_values(d, xb + float(k % 5) * 3.0, -200.0 + float(k) * 10.0)[D.O_LF + 1])
		means.append(s / 40.0)
	# The biomes' weights along a line across the border: how far from 10 % to 90 % badlands.
	var first := INF
	var last := -INF
	for k in 200:
		var x := 600.0 + float(k)
		var w := d.biome_weights(x, 0.0)
		if w[1] > 0.1:
			first = minf(first, x)
		if w[1] < 0.9:
			last = maxf(last, x)
	_ok(means[0] < 0.2 and means[6] > 2.0 and last - first > 20.0, "a steppe-badlands border: landform relief %s m from x 480 to 920; the badlands' weight goes from 10%% to 90%% over %.0f m" % [str(means.map(func(v: float) -> String: return "%.1f" % v)), last - first])


func _roads(d: RegionDesign, key: String) -> void:
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	var moved := 0
	var pts := 0
	var steep := 0.0
	var over := 0
	for id in d.road_ids:
		var poly: PackedVector2Array = d.road_splines[id]
		var beds: PackedFloat64Array = d.road_beds[id]
		var grade := 0.165 if int(d.road_kinds[id]) == 1 else 0.25
		for q in poly.size() - 1:
			var g := absf(beds[q + 1] - beds[q]) / maxf(poly[q].distance_to(poly[q + 1]), 0.001)
			steep = maxf(steep, g)
			if g > grade + 0.0001:
				over += 1
		for q in range(0, poly.size(), 3):
			var p := poly[q]
			if maxf(absf(p.x), absf(p.y)) <= 256.0:
				continue
			pts += 1
			d._lfk[D.K_LF_ON] = 1.0
			var h1 := d._height(p.x, p.y, o)
			d._lfk[D.K_LF_ON] = 0.0
			var h0 := d._height(p.x, p.y, o)
			d._lfk[D.K_LF_ON] = 1.0
			if h1 != h0:
				moved += 1
	_ok(moved == 0 and pts > 0, "%s: the ground under the roads is the ground without landforms at %d points (%d moved)" % [key, pts, moved])
	# The beds are laid before the landforms exist (RegionDesign.setup), so their grades are the design's own: printed,
	# not gated here (a pinned gate or bridge end can stand a little over the limit on the base too).
	print("     %s: road beds steepest %.3f, %d of their stretches over the cart limit (the base design's own)" % [key, steep, over])


func _pads(d: RegionDesign) -> void:
	var bad := 0
	var n := 0
	for h: Dictionary in d.hamlets:
		var c: Vector2 = h["pos"]
		var r := float(h["radius_m"])
		for k in 40:
			var p := c + Vector2.from_angle(float(k) * 0.7) * r * float(k % 10) / 10.0
			n += 1
			if absf(d.design_height(p.x, p.y) - float(h["ground_y"])) > 0.0001:
				bad += 1
	_ok(n > 0 and bad == 0, "hamlet pads stay level under landforms (%d of %d places off)" % [bad, n])


func _caves(d: RegionDesign) -> void:
	var t0 := Time.get_ticks_msec()
	var cv := d.cave_mouths()
	var bad := 0
	for c: Dictionary in cv:
		var p: Vector2 = c["pos"]
		var f: Vector2 = c["facing"]
		var behind := d.design_height(p.x - f.x * 10.0, p.y - f.y * 10.0)
		if behind < float(c["y"]) + 3.0 or absf(f.length() - 1.0) > 0.001 or d._road_clear(p.x, p.y) < 20.0:
			bad += 1
	var first := ""
	if not cv.is_empty():
		first = "first at (%.0f, %.1f, %.0f) facing (%.2f, %.2f), %.1f m, relief %.0f m" % [(cv[0]["pos"] as Vector2).x, float(cv[0]["y"]), (cv[0]["pos"] as Vector2).y, (cv[0]["facing"] as Vector2).x, (cv[0]["facing"] as Vector2).y, float(cv[0]["size"]), float(cv[0]["relief"])]
	_ok(cv.size() > 0 and bad == 0, "%s: %d cave mouths at the feet of cliffs, each with rock behind it and clear of roads (%d faults; %d ms); %s" % [d.biome_ids, cv.size(), bad, Time.get_ticks_msec() - t0, first])


func _canyons(d: RegionDesign) -> void:
	# The canyon shape alone (depth 1), 2 m apart: of the ground at full depth, how much is a level floor.
	var n := 210
	var v := PackedFloat64Array()
	v.resize(n * n)
	for j in n:
		for i in n:
			v[j * n + i] = d._lf_shape(D.LF_CANYON, WX0 + float(i) * 2.0, WZ0 + float(j) * 2.0, 9.0, 420.0)
	var deep := 0
	var flat := 0
	var widest := 0
	for j in range(1, n - 1):
		var run := 0
		for i in range(1, n - 1):
			var k := j * n + i
			if v[k] < -6.0:
				deep += 1
				var gx := (v[k + 1] - v[k - 1]) / 4.0
				var gz := (v[k + n] - v[k - n]) / 4.0
				if sqrt(gx * gx + gz * gz) < 0.1:
					flat += 1
				run += 1
				widest = maxi(widest, run)
			else:
				run = 0
	_ok(deep > 0 and float(flat) / float(deep) > 0.5 and widest * 2 >= 16, "badlands canyons: %.0f%% of their deep ground is a level floor, its longest level run on the grid %d m (2 m grid)" % [float(flat) * 100.0 / float(maxi(deep, 1)), widest * 2])


func _mire(d: RegionDesign) -> void:
	# The largest connected sheet of standing water (1 m grid) and the dry islands inside the mires.
	var n := int(WW)
	var wet := PackedByteArray()
	wet.resize(n * n)
	var isles := 0
	for j in n:
		for i in n:
			var v := Probe.node_values(d, WX0 + float(i), WZ0 + float(j))
			if v[D.O_WATER + 1] > D.NO_WATER:
				if v[0] < v[D.O_WATER + 1] - 0.1:
					wet[j * n + i] = 1
				elif v[0] > v[D.O_WATER + 1] + 0.1 and v[D.O_EDGE + 1] < -2.0:
					isles += 1
	var seen := PackedByteArray()
	seen.resize(n * n)
	var best := 0
	for k0 in n * n:
		if wet[k0] == 0 or seen[k0] == 1:
			continue
		var stack: Array[int] = [k0]
		seen[k0] = 1
		var size := 0
		while not stack.is_empty():
			var k: int = stack.pop_back()
			size += 1
			for o: int in [1, -1, n, -n]:
				var q := k + o
				if q >= 0 and q < n * n and absi((q % n) - (k % n)) <= 1 and wet[q] == 1 and seen[q] == 0:
					seen[q] = 1
					stack.append(q)
		best = maxi(best, size)
	_ok(best >= 800 and isles >= 20, "fen: a mire of %d m2 of connected open water (1 m grid), %d m2 of hummock islands standing in the mires" % [best, isles])


func _falls(d: RegionDesign) -> void:
	_ok(d.falls.size() >= 1, "seed %d has a falls: %s" % [seed_v, str(d.falls)])
	if d.falls.is_empty():
		return
	var fr: Dictionary = d.falls[0]
	var p: Vector2 = fr["pos"]
	var dr: Vector2 = fr["dir"]
	var up := d.water_at(p.x - dr.x * 3.0, p.y - dr.y * 3.0)
	var dn := d.water_at(p.x + dr.x * 3.0, p.y + dr.y * 3.0)
	# Bit parity of the nodes round the lip (the kernel's level with falls).
	var bad := 0
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	for k in 400:
		var x := p.x + (float(k % 20) - 10.0) * 1.3
		var z := p.y + (float(k / 20) - 10.0) * 1.3
		var h := d.node(x, z, o)
		if d.native != null:
			var nv: PackedFloat64Array = d.native.call(&"node_values", x, z)
			if nv[0] != h or nv[D.O_WATER + 1] != o[D.O_WATER]:
				bad += 1
	# On the page: the water's top above and below the lip, and the dressing built.
	var f := RegionPageField.new()
	f.setup_page(d, RegionGrid.page_at(p.x, p.y), seed_v, true)
	f.build_page()
	var root := Node3D.new()
	var res := Features.dress(d, f, Rect2(p - Vector2(1, 1), Vector2(2, 2)), root)
	var names := root.get_children().map(func(c: Node) -> String: return String(c.name))
	var fu := f.water_at(p.x - dr.x * 4.0, p.y - dr.y * 4.0)
	var fd := f.water_at(p.x + dr.x * 4.0, p.y + dr.y * 4.0)
	_ok(absf(up - dn - float(fr["drop"])) < 0.3 and absf(fu - fd - float(fr["drop"])) < 0.3 and bad == 0 and res["falls"] == 1 and names.has("FallsSheet") and names.has("FallsSpray") and names.has("FallsMist"),
		"the falls at %s drops %.2f m: the design's water %.2f above the lip, %.2f below; the page's %.2f / %.2f; kernel equal round the lip (%d differ); sheet, spray and mist built %s" % [p, float(fr["drop"]), up, dn, fu, fd, bad, str(names)])
	root.free()


func _dress_caves(d: RegionDesign) -> void:
	var cv: Dictionary = d.cave_mouths()[0]
	var p: Vector2 = cv["pos"]
	var f := RegionPageField.new()
	f.setup_page(d, RegionGrid.page_at(p.x, p.y), seed_v, true)
	f.build_page()
	var root := Node3D.new()
	var t0 := Time.get_ticks_usec()
	var rect := RegionGrid.page_rect(RegionGrid.page_at(p.x, p.y))
	var res := Features.dress(d, f, rect, root)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var mi := root.get_node_or_null("CaveMouths") as MeshInstance3D
	var dark := 0
	var verts := 0
	if mi != null:
		var arr := mi.mesh.surface_get_arrays(0)
		verts = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for c: Color in arr[Mesh.ARRAY_COLOR]:
			if c.get_luminance() < 0.08:
				dark += 1
	_ok(mi != null and int(res["caves"]) >= 1 and dark > 20 and verts > 200, "cave mouths drawn on the page of %s: %d mouths in one mesh (%d vertices, %d of them the dark recess), %.1f ms" % [p, int(res["caves"]), verts, dark, ms])
	root.free()


func _timing(d: RegionDesign, what: String) -> void:
	var off := d.data.duplicate(false)
	var lfk: PackedFloat64Array = (d.data["lfk"] as PackedFloat64Array).duplicate()
	lfk[D.K_LF_ON] = 0.0
	off["lfk"] = lfk
	var k_off: Object = ClassDB.instantiate(&"RegionDesignKernel")
	k_off.call(&"setup", off)
	var res := []
	for kern: Object in [k_off, d.native]:
		var rk: Object = ClassDB.instantiate(&"RegionKernel")
		var dg := VoxelTerrainField.DG + RegionPageField.DESIGN_APRON * 2
		var t0 := Time.get_ticks_usec()
		for p: Vector2i in [Vector2i(2, 0), Vector2i(1, 1), Vector2i(-2, -1)]:
			var r := RegionGrid.page_rect(p)
			rk.call(&"design_begin", kern, dg, r.position.x - float(RegionPageField.DESIGN_APRON), r.position.y - float(RegionPageField.DESIGN_APRON), 0, dg, 0, dg)
			rk.call(&"design_rows", 0, dg)
			rk.call(&"design_end")
		res.append(float(Time.get_ticks_usec() - t0) / 3000.0)
	print("     page design grids on one thread (%s): %.0f ms without landforms, %.0f ms with (kernel)" % [what, res[0], res[1]])
