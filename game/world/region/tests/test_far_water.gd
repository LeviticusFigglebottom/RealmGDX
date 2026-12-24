extends SceneTree
## The far ground carries every water at its true line: rivers, lakes, pools and mires. A river stopped at a straight line and
## was meadow from there on, where the near pages ended. Three worlds; on every page that holds water, each two metres, what
## the design's own ground and water level say (the pages are dug from the same) against what the far mesh tells the ground shader
## (UV2.x: metres of water, over 0 = drawn as water) and where it lifts its surface to while no block stands there (UV.y).
## Planted: the same mesh with its water struck out must fail.
## godot --headless --path game --script res://world/region/tests/test_far_water.gd [-- seeds=1,2,5]

const STEP := 2.0
const NEAR_M := 4.0                    # half a far cell: a shore may lie this far beside its true line

var fails := 0
var passes := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


## Past the open pages' edge the far ring carries on what the pages end with (RegionDesign.ways_past_edge): seen from the unseen
## wall no river, highroad or wood ends in a straight line. A river leaves the design's own water without a step; the ring's cells
## hold river and road from side to side; and the ring's woods, a cell outside the edge, are the design's a cell inside it.
func _past_edge(d: RegionDesign, s: String) -> void:
	var edge := d.extent().end.x
	var ways := d.ways_past_edge()
	var rivers := 0
	var roads := 0
	var step := 0.0
	var held := 0
	var lost := 0
	for way: Array in ways:
		var road: bool = way[2]
		rivers += 0 if road else 1
		roads += 1 if road else 0
		var line: PackedVector3Array = way[0]
		for k in line.size():
			var far := maxf(absf(line[k].x), absf(line[k].y)) - edge
			if far < 0.0:
				if not road:
					var off := absf(line[k].z - d.water_at(line[k].x, line[k].y))
					if off > 0.3:
						print("     world %s: at (%.1f, %.1f) the course has %.2f, the design %.2f, its river's edge %.1f m off" % [s, line[k].x, line[k].y, line[k].z, d.water_at(line[k].x, line[k].y), d._query_river_info(line[k].x, line[k].y).x])
					step = maxf(step, off)
			elif far < RegionDesign.RIM_FROM_M:
				var cell := VoxelOverworld._ring_stream(d, ways, line[k].x - 8.0, line[k].y - 8.0, 16.0)
				var mid := cell[2 * (VoxelOverworld.RING_FINE + 1) + 2]
				held += 1
				lost += 0 if (mid.z > 0.5 or mid.y > 0.0 if road else mid.y > 0.0 and absf(mid.x - line[k].z) < 0.3) else 1
		if OS.get_cmdline_user_args().has("edge"):
			print("     world %s: a %s leaves at (%.0f, %.0f)" % [s, "road" if road else "river", line[0].x, line[0].y])
	# Every river and road the pages end with, asked of the design along the edge itself, goes on in one of these.
	var found := 0
	var stops := 0
	for side in 4:
		for q in range(int(-edge), int(edge), 4):
			var at := [Vector2(q, -edge + 2.0), Vector2(edge - 2.0, q), Vector2(q, edge - 2.0), Vector2(-edge + 2.0, q)][side] as Vector2
			var wet := d.water_at(at.x, at.y) > d.design_height(at.x, at.y) + 0.05 and d._query_river_info(at.x, at.y).x < 0.0
			var on_road := d._query_road_info(at.x, at.y).x < 0.0
			if wet:
				found += 1
				stops += 1 if VoxelOverworld._ring_way(ways, at.x, at.y, false).x > 4.0 else 0
			if on_road:
				found += 1
				stops += 1 if VoxelOverworld._ring_way(ways, at.x, at.y, true).x > 6.0 else 0
	_ok(rivers == 2 and step < 0.3, "world %s: the river leaves the pages at both ends at its own level (worst step %.2f m); %d highroads leave them" % [s, step, roads])
	_ok(held > 20 and lost == 0, "world %s: the far ring holds rivers and roads on past the edge: lost at %d of %d points" % [s, lost, held])
	_ok(found > 0 and stops == 0, "world %s: what crosses the pages' edge: %d samples of river and road, %d with nothing beyond" % [s, found, stops])


## The far ring is one skin: wherever its cells meet, plain ones and the finer ones a river or a road crosses, they stand at one
## height (a crossed cell that took a corner lower than its neighbour left a white sliver of sky in the gorge's wall).
## [points where cells meet, of them torn by over 5 cm, the worst, where].
static func _torn(arrays: Array, inner: float) -> Array:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var at := {}
	for q in v:
		if maxf(absf(q.x), absf(q.z)) < inner + 0.1:      # the edge of the open pages has a skirt, whose foot lies lower
			continue
		var k := Vector2i(int(round(q.x * 4.0)), int(round(q.z * 4.0)))
		var e: Vector2 = at.get(k, Vector2(q.y, q.y))
		at[k] = Vector2(minf(e.x, q.y), maxf(e.y, q.y))
	var torn := 0
	var worst := 0.0
	var where := Vector2i.ZERO
	for k2: Vector2i in at:
		var gap: float = (at[k2] as Vector2).y - (at[k2] as Vector2).x
		torn += 1 if gap > 0.05 else 0
		if gap > worst:
			worst = gap
			where = k2
	return [at.size(), torn, worst, Vector2(where) * 0.25]


func _ring_whole(d: RegionDesign, look: RegionBiomeLook, s: String) -> void:
	var ow := VoxelOverworld.new()
	ow.ring_design = d
	ow.ring_look = look
	ow.ring_holes.append(d.extent())
	ow._start_far_rows()
	var f: Dictionary = ow._far
	WorkerThreadPool.wait_for_group_task_completion(int(f["grp"]))
	ow._far = {}
	var crossed := 0
	for w: Dictionary in f["wet"]:
		crossed += w.size()
	var arrays := VoxelOverworld._far_quads(f["rows"], f["tops"], f["gone"], f["n"], f["cell"], f["half0"], true, f["wet"])
	var inner := d.extent().end.x
	var got := _torn(arrays, inner)
	_ok(crossed > 0 and int(got[1]) == 0, "world %s: the far ring is one skin over %d points, %d of its cells crossed by river or road: torn at %d (worst %.2f m at %s)" % [s, got[0], crossed, got[1], got[2], got[3]])
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	# One cell's own copy of a corner that a neighbour holds too: lifted, the skin opens there.
	var met := {}
	var lift := -1
	for i in v.size():
		if maxf(absf(v[i].x), absf(v[i].z)) < inner + 0.1:
			continue
		var k := Vector2i(int(round(v[i].x * 4.0)), int(round(v[i].z * 4.0)))
		if met.has(k):
			lift = i
			break
		met[k] = true
	if lift >= 0:
		v[lift].y += 2.0
	arrays[Mesh.ARRAY_VERTEX] = v
	_ok(lift >= 0 and int(_torn(arrays, inner)[1]) == int(got[1]) + 1, "planted, one cell's corner of the ring lifted by 2 m: found")
	ow.free()


func _initialize() -> void:
	_run.call_deferred()


## `wet`, a byte a sample, n a side, grown by r samples.
static func _grown(wet: PackedByteArray, n: int, r: int) -> PackedByteArray:
	var a := PackedByteArray()
	a.resize(n * n)
	for j in n:
		for i in n:
			if wet[j * n + i] == 0:
				continue
			for b in range(maxi(j - r, 0), mini(j + r, n - 1) + 1):
				for c in range(maxi(i - r, 0), mini(i + r, n - 1) + 1):
					if (b - j) * (b - j) + (c - i) * (c - i) <= r * r:
						a[b * n + c] = 1
	return a


## What the far cell of a sample IS, by the design alone and never by the mesh: "falls" (it lies at one of the design's own
## records of a falls), "shore" (some of its corners stand in water and some on dry ground), "open" (all in water) or "none".
## And its corners' water over ground, metres.
static func _cell_is(d: RegionDesign, r: Rect2, x: float, z: float) -> Array:
	var C := RegionPager.FAR_CELL
	var cx := r.position.x + floorf((x - r.position.x) / C) * C
	var cz := r.position.y + floorf((z - r.position.y) / C) * C
	var xs := PackedFloat64Array([cx, cx + C, cx + C, cx])
	var zs := PackedFloat64Array([cz, cz, cz + C, cz + C])
	var hs: PackedFloat64Array = d.native.call(&"heights", xs, zs)
	var wet := 0
	var told := ""
	for k in 4:
		var w := d.water_at(xs[k], zs[k])
		var deep := w - hs[k] if w > RegionDesign.NO_WATER + 1.0 else -99.0
		wet += 1 if deep > 0.0 else 0
		told += "%.2f " % deep
	for f: Dictionary in d.falls:
		var off: Vector2 = Vector2(cx + C * 0.5, cz + C * 0.5) - (f["pos"] as Vector2)
		var dir := (f["dir"] as Vector2).normalized()
		if absf(off.dot(dir)) < C and absf(off.dot(dir.orthogonal())) < float(f["half_width"]) + C:
			return ["falls", told]
	return ["open" if wet == 4 else ("none" if wet == 0 else "shore"), told]


## [samples of water, of them with no far water near them, far water with none near it, samples of open water, of them with the
## surface out of place by over 0.3 m, the worst of those, the same in a cell at
## one of the design's falls, in a cell at the shore, far water past the near in such a cell, the worst
## of the shore cells and where it is]
static func _page(d: RegionDesign, p: Vector2i, arrays: Array) -> Array:
	var r := RegionGrid.page_rect(p)
	var n := int(RegionGrid.PAGE_M / STEP)
	var near := PackedByteArray()
	var far := PackedByteArray()
	near.resize(n * n)
	far.resize(n * n)
	var level := PackedFloat32Array()
	level.resize(n * n)
	var up := PackedFloat32Array()
	up.resize(n * n)
	up.fill(NAN)
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for q0 in n * n:
		xs.append(r.position.x + (float(q0 % n) + 0.5) * STEP)
		zs.append(r.position.y + (floorf(float(q0) / float(n)) + 0.5) * STEP)
	var hs: PackedFloat64Array = d.native.call(&"heights", xs, zs)
	for j in n:
		for i in n:
			var x := r.position.x + (float(i) + 0.5) * STEP
			var z := r.position.y + (float(j) + 0.5) * STEP
			var w := d.water_at(x, z)
			level[j * n + i] = w
			if w > RegionDesign.NO_WATER + 1.0 and maxf(absf(x), absf(z)) > RegionDesign.HALF_B:
				near[j * n + i] = 1 if w > hs[j * n + i] + 0.05 else 0
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var t: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var t2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for q in range(0, v.size(), 4):
		if maxf(maxf(t2[q].x, t2[q + 1].x), maxf(t2[q + 2].x, t2[q + 3].x)) <= 0.0:
			continue
		var per := int(round((v[q + 1].x - v[q].x) / STEP))      # a cell, or a 2 m quad of one with water between its corners
		var ci := int(round((v[q].x - r.position.x) / STEP))
		var cj := int(round((v[q].z - r.position.y) / STEP))
		for b in per:
			for a in per:
				var fx := (float(a) + 0.5) / float(per)
				var fz := (float(b) + 0.5) / float(per)
				var k := Vector4(1.0 - fx, fx - fz, fz, 0.0) if fx >= fz else Vector4(1.0 - fz, 0.0, fx, fz - fx)     # the quad's two triangles
				var at := (cj + b) * n + ci + a
				if t2[q].x * k.x + t2[q + 1].x * k.y + t2[q + 2].x * k.z + t2[q + 3].x * k.w > 0.03:
					far[at] = 1
				up[at] = (v[q].y + t[q].y) * k.x + (v[q + 1].y + t[q + 1].y) * k.y + (v[q + 2].y + t[q + 2].y) * k.z + (v[q + 3].y + t[q + 3].y) * k.w - RegionPager.FAR_KIND
	var g := int(NEAR_M / STEP)
	var far_g := _grown(far, n, g)
	var near_g := _grown(near, n, g)
	var dry := PackedByteArray()
	dry.resize(n * n)
	for q2 in n * n:
		dry[q2] = 1 - near[q2]
	var dry_g := _grown(dry, n, g)
	var out: Array = [0, 0, 0, 0, 0, 0.0, 0, 0, 0, 0.0, ""]
	for j in range(g, n - g):                                   # its neighbour's water is not looked at from here
		for i in range(g, n - g):
			var k3 := j * n + i
			if near[k3] == 1:
				out[0] += 1
				out[1] += 1 - far_g[k3]
				if far_g[k3] == 0:
					print("       no far water near (%.0f, %.0f): level %.2f, ground %.2f, %s" % [xs[k3], zs[k3], level[k3], hs[k3], str(_cell_is(d, r, xs[k3], zs[k3]))])
				if dry_g[k3] == 0 and not is_nan(up[k3]):
					out[3] += 1
					var off := absf(up[k3] - level[k3])
					if off <= 0.3:
						continue
					var what := _cell_is(d, r, xs[k3], zs[k3])
					if what[0] == "falls":
						out[6] += 1
					elif what[0] == "shore":
						out[7] += 1
						if off > out[9]:
							out[9] = off
							out[10] = "at (%.0f, %.0f): water %.2f, far %.2f, ground %.2f, corners %s" % [xs[k3], zs[k3], level[k3], up[k3], hs[k3], what[1]]
					else:
						out[4] += 1
						out[5] = maxf(out[5], off)
						if int(out[4]) <= 4:
							print("       off its level at (%.0f, %.0f): water %.2f, far %.2f, ground %.2f, corners %s" % [xs[k3], zs[k3], level[k3], up[k3], hs[k3], what[1]])
			elif far[k3] == 1 and near_g[k3] == 0:
				var is_at := _cell_is(d, r, xs[k3], zs[k3])
				if is_at[0] == "none":
					out[2] += 1
				else:
					out[8] += 1
				print("       far water past the near at (%.0f, %.0f): %s cell, ground %.2f, corners %s" % [xs[k3], zs[k3], is_at[0], hs[k3], is_at[1]])
	return out


func _run() -> void:
	var seeds: PackedStringArray = ["1", "2", "5"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=").split(",")
	var edge_seeds: PackedStringArray = ["3", "4", "6", "7", "8", "9", "10"]      # with the three, ten worlds for the pages' edge
	if OS.get_cmdline_user_args().has("edge"):
		edge_seeds = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
		seeds = []
	var cols := PackedColorArray()                            # the height bands: not looked at here
	cols.resize(64)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1, &"temperate_meadow", false)
	await process_frame
	for s: String in seeds:
		var d := RegionDesign.new()
		d.setup(bel, int(s), RegionDesign.make_plan(int(s)), true)
		var look := RegionBiomeLook.new()                       # only its presence counts: the ground is told, not coloured
		var sum: Array = [0, 0, 0, 0, 0, 0.0, 0, 0, 0, 0.0, ""]
		var pages := 0
		var planted := [0, 0]
		var t0 := Time.get_ticks_msec()
		for p: Vector2i in d.open_pages():
			var arrays := RegionPager.far_ground_arrays(d, p, cols, look)
			if (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
				continue
			var got := _page(d, p, arrays)
			if int(got[0]) + int(got[2]) == 0:
				continue
			pages += 1
			for k in 5:
				sum[k] = int(sum[k]) + int(got[k])
			sum[5] = maxf(sum[5], got[5])
			sum[6] = int(sum[6]) + int(got[6])
			sum[7] = int(sum[7]) + int(got[7])
			sum[8] = int(sum[8]) + int(got[8])
			if float(got[9]) > float(sum[9]):
				sum[9] = got[9]
				sum[10] = got[10]
			if int(got[1]) + int(got[2]) + int(got[4]) > 20:
				print("     world %s page %s: %s" % [s, p, str(got)])
			if planted[0] == 0 and int(got[0]) > 500:
				var none: PackedVector2Array = (arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).duplicate()
				for k2 in none.size():
					none[k2].x = -4.0
				arrays[Mesh.ARRAY_TEX_UV2] = none
				var bad := _page(d, p, arrays)
				planted = [int(bad[0]), int(bad[1])]
		var n := maxf(float(sum[0]), 1.0)
		print("     world %s: %d pages with water, %.0f m2 of it, %d ms" % [s, pages, float(sum[0]) * STEP * STEP, Time.get_ticks_msec() - t0])
		_ok(pages > 0 and float(sum[1]) / n < 0.005, "world %s: water of the near ground with no far water within %.0f m of it: %d of %d samples" % [s, NEAR_M, sum[1], sum[0]])
		_ok(float(sum[2]) / n < 0.005, "world %s: far water with no near water within %.0f m of it: %d samples" % [s, NEAR_M, sum[2]])
		_ok(int(sum[3]) > 0 and float(sum[4]) / maxf(float(sum[3]), 1.0) < 0.01, "world %s: open water lies at its level where no block stands: %d of %d samples are over 0.3 m off (worst %.2f m)" % [s, sum[4], sum[3], sum[5]])
		print("     world %s: besides these, off their level in a cell at a named falls %d, in a cell at the shore %d; far water past the near in a shore's or falls' cell %d; the worst of the shore cells %.2f m, %s" % [s, sum[6], sum[7], sum[8], sum[9], sum[10]])
		_past_edge(d, String(s))
		_ring_whole(d, look, String(s))
		_ok(planted[0] > 0 and planted[1] == planted[0], "planted, a far page without its water: %d of %d samples are missed" % [planted[1], planted[0]])
	for es: String in edge_seeds:
		var de := RegionDesign.new()
		de.setup(bel, int(es), RegionDesign.make_plan(int(es)), true)
		_past_edge(de, es)
	print("FAR WATER: %s (%d checks)" % ["PASS" if fails == 0 else "%d FAILED" % fails, passes + fails])
	quit(0 if fails == 0 else 1)
