extends SceneTree
## The land's pads before a dungeon's mouth (RegionSites._mouth_at): the walk is graded like a street and the forecourt is trodden
## ground, so neither ends in a block and none sinks away from the sill. The hard edge is counted cell by cell as the mesher draws it (corner heights of the bend
## and the grade), in metres of drawn riser of STEP_M or more on the walk and the forecourt and to the ground beside them:
##   MP1  in a journey of number 3 no mouth has more than HARD_M of it; the same mouths in number 2 have (the plant)
##   MP2  a journey of number 2 lays the very pads it always did: material numbers whole, heights in quarter metres
##   MP3  along the walk, as drawn, no metre rises more than the track's grade allows with a hand's breadth to spare
## SEEDS=1,2,3 asks other countries.
##
## Run: godot --headless --path game --script res://world/region/tests/test_mouth_pads.gd

const D := preload("res://world/region/region_design.gd")
const Mesher := preload("res://world/grammar/voxel_terrain_mesher.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const STEP_M := 0.12
const HARD_M := 1.0

var _good := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(good: bool, what: String) -> void:
	_good += 1 if good else 0
	_bad += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


func _design(sv: int, rev: int) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sv)
	var d := D.new()
	d.country_rev = rev
	d.setup(bel, sv, D.make_plan(sv, [], 0, {}, "?", rev), true)
	return d


## [metres of hard edge on the mouth's own pads, steepest metre of the walk, what lies on either side of the edges]
func _measure(d: RegionDesign, page: RegionPageField, st: Dictionary, tiles: Dictionary) -> Array:
	var pads: PackedFloat64Array = st["pads"]
	var c: Vector2 = st["pos"]
	var half: Vector2 = st["half"]
	var body := Rect2(c - half, half * 2.0)
	var mine := {}                                        # the cells of the walk and the forecourt, off the piece's own floor
	for p in range(0, pads.size(), 8):
		if pads[p + 5] > 0.0:
			continue
		var r := pads[p + 2]
		for j in range(int(floor((pads[p + 1] - r - page.z0) * 4.0)), int(ceil((pads[p + 1] + r - page.z0) * 4.0)) + 1):
			for i in range(int(floor((pads[p] - r - page.x0) * 4.0)), int(ceil((pads[p] + r - page.x0) * 4.0)) + 1):
				var q := Vector2(page.x0 + (float(i) + 0.5) * 0.25, page.z0 + (float(j) + 0.5) * 0.25)
				if q.distance_to(Vector2(pads[p], pads[p + 1])) <= r and not body.has_point(q) and i > 1 and j > 1 and i < F.N - 2 and j < F.N - 2:
					mine[Vector2i(i, j)] = true
	var dug := Rect2()
	for p in range(8, pads.size(), 8):
		if pads[p + 5] > 0.0 and pads[p + 4] < 0.0 and pads[p + 7] == RegionSites.CUT_APRON:
			dug = Rect2(pads[p] - pads[p + 5], pads[p + 1] - pads[p + 6], pads[p + 5] * 2.0, pads[p + 6] * 2.0).grow(0.25)
	var hard := 0.0
	var kinds := {}                                       # how the cells on either side lie (VoxelTerrainField.LIES_*) and whose the other is: metres
	for k: Vector2i in mine:
		for s: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n := k + s
			if mine.has(n) and (s.x < 0 or s.y < 0):
				continue                                    # each edge once
			var a := _corners(page, k, tiles)
			var b := _corners(page, n, tiles)
			var pair := [[1, 0], [3, 2]] if s.x == 1 else ([[0, 1], [2, 3]] if s.x == -1 else ([[2, 0], [3, 1]] if s.y == 1 else [[0, 2], [1, 3]]))
			if dug.has_point(Vector2(page.x0 + (float(n.x) + 0.5) * 0.25, page.z0 + (float(n.y) + 0.5) * 0.25)):
				continue                                    # the cut under the stair: the piece's own sill lies over it
			var gap := maxf(absf(a[pair[0][0]] - b[pair[0][1]]), absf(a[pair[1][0]] - b[pair[1][1]])) * 0.25
			if gap >= STEP_M:
				hard += 0.25
				var what := "%d>%d%s" % [page.cell_r(k.x, k.y), page.cell_r(n.x, n.y), "" if mine.has(n) else (" piece" if body.has_point(Vector2(page.x0 + (float(n.x) + 0.5) * 0.25, page.z0 + (float(n.y) + 0.5) * 0.25)) else " land")]
				kinds[what] = float(kinds.get(what, 0.0)) + 0.25
	var steep := 0.0
	var walk: Array[Vector2] = []
	for p in range(0, pads.size(), 8):
		if is_equal_approx(pads[p + 2], RegionSites.TRACK_R):
			walk.append(Vector2(pads[p], pads[p + 1]))
	var last := NAN
	for q: Vector2 in walk:
		var ci := int(floor((q.x - page.x0) * 4.0))
		var cj := int(floor((q.y - page.z0) * 4.0))
		if ci < 2 or cj < 2 or ci >= F.N - 2 or cj >= F.N - 2:
			continue
		var y: float = _corners(page, Vector2i(ci, cj), tiles)[0] * 0.25
		if not is_nan(last):
			steep = maxf(steep, absf(y - last))
		last = y
	return [hard, steep, kinds]


## The drawn corner heights (units) of a cell: the grade's or the bend's where the mesher uses them, else its own top.
func _corners(page: RegionPageField, k: Vector2i, tiles: Dictionary) -> Array[float]:
	var t := Vector2i(k.x >> 8, k.y >> 8)
	if not tiles.has(t):
		var gi0 := t.x * F.TILE
		var gj0 := t.y * F.TILE
		var hh := PackedInt32Array()
		var W := F.TILE + 2
		hh.resize(W * W)
		for j in W:
			for i in W:
				hh[j * W + i] = page.cell_h(gi0 - 1 + i, gj0 - 1 + j)
		var g: Array = Mesher._road_grade(page, gi0, gj0, hh)
		var b: Array = Mesher._bend_cells(page, gi0, gj0, hh, g[0], g[1])
		tiles[t] = [hh, b[0], b[1]]
	var got: Array = tiles[t]
	var W2 := F.TILE + 2
	var i2 := k.x - t.x * F.TILE + 1
	var j2 := k.y - t.y * F.TILE + 1
	var h := float((got[0] as PackedInt32Array)[j2 * W2 + i2])
	if (got[1] as PackedByteArray)[j2 * W2 + i2] == 0:
		return [h, h, h, h]
	var ch: PackedFloat32Array = got[2]
	var q := j2 * (W2 + 1) + i2
	return [ch[q], ch[q + 1], ch[q + W2 + 1], ch[q + W2 + 2]]


func _run() -> void:
	var seeds: Array = [1, 2, 3]
	if OS.get_environment("SEEDS") != "":
		seeds = Array(OS.get_environment("SEEDS").split(",", false)).map(func(x: String) -> int: return int(x))
	var hard := {2: 0.0, 3: 0.0}
	var worst := 0.0
	var steep := 0.0
	var mouths := 0
	var whole := true
	for sv: int in seeds:
		for rev: int in [2, 3]:
			var d := _design(sv, rev)
			var pages := {}
			for st: Dictionary in d.sites:
				if String(st["kind"]) != "entrance":
					continue
				if rev == 2:
					for p in range(0, (st["pads"] as PackedFloat64Array).size(), 8):
						whole = whole and st["pads"][p + 4] == floorf(st["pads"][p + 4]) and is_equal_approx(st["pads"][p + 3], snappedf(st["pads"][p + 3], 0.25))
				var pg := RegionGrid.page_at((st["pos"] as Vector2).x, (st["pos"] as Vector2).y)
				if not pages.has(pg):
					var f := RegionPageField.new()
					f.setup_page(d, pg, sv)
					f.build_page()
					pages[pg] = [f, {}]
				var m := _measure(d, pages[pg][0], st, pages[pg][1])
				print("       seed %d number %d %s: %.2f m of hard edge, steepest metre of the walk %.2f m %s" % [sv, rev, st["id"], m[0], m[1], m[2]])
				hard[rev] = float(hard[rev]) + float(m[0])
				if rev == 3:
					mouths += 1
					worst = maxf(worst, m[0])
					steep = maxf(steep, m[1])
	_check(mouths > 0 and worst <= HARD_M, "MP1 the pads of %d mouths run out into the land: %.2f m of hard edge at the worst" % [mouths, worst])
	_check(float(hard[2]) > HARD_M * 4.0, "MP1 the plant: number 2's pads have %.1f m of it in all (number 3: %.1f m)" % [hard[2], hard[3]])
	_check(whole, "MP2 number 2's pads are the ones it always had")
	_check(steep <= 0.5, "MP3 no metre of a walk rises more than %.2f m" % steep)
	print("MOUTH PADS: %s (%d passed, %d failed)" % ["PASS" if _bad == 0 else "FAILED", _good, _bad])
	quit(0 if _bad == 0 else 1)
