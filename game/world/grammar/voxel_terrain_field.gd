class_name VoxelTerrainField
extends RefCounted
## The valley's voxel ground: the landscape builder's smooth design field turned into deliberate terraces of
## 0.25 m macro voxels (docs/VOXEL_WORLD_OVERHAUL_SPEC.md section 2).
##
## Pipeline (all deterministic, no RNG state; hashes only):
##   1. design grids at 1 m (height, road edge/bed/kind, river edge, slope), sampled on worker threads;
##   2. per 64 m tile: bilinear design values per 0.25 m cell, road beds cut flat, heights quantised with a
##      step that grows with slope (0.25 m meadow terraces, 0.5 m banks, 1 m+ cliff strata), then three
##      neighbour passes that remove every single-cell spike, pit, ridge and groove;
##   3. a material and shade per cell (2 m shade patches, never per-cell speckle).
## Heights are integers in units of 0.25 m. Thread model: every task writes only its own slot.

const CELL := 0.25
const INV_CELL := 4.0
const HALF := 256.0
const N := 2048                 # cells per axis
const TILE := 256               # cells per tile (64 m)
const TILES := 8
const TILE_M := 64.0
const DG := 513                 # design nodes per axis (1 m spacing)
const MARGIN := 4
const VERSION := 4
const SETT_SHADE: Array[int] = [1, 1, 2, 2, 1, 2, 0, 3]

# Material ids (cell byte = id * 4 + shade).
enum Mat { MEADOW, LUSH, DRY, FOREST, DIRT, RUT, VERGE, COBBLE, FLAG, GRAVEL, SAND, SILT, ROCK, SCREE, SOIL, STUBBLE, MUD, YARD, MOSS }

var landscape: ValleyLandscapeBuilder
var seed_val := 1
var water_level := -1.6

var d_h := PackedFloat32Array()
var d_road := PackedFloat32Array()      # road edge distance (m), 99 = none near
var d_bed := PackedFloat32Array()       # road bed height at the nearest centreline point
var d_kind := PackedByteArray()         # road kind at the nearest road (1 highroad, 2 trail)
var d_river := PackedFloat32Array()     # river edge distance (m)
var d_slope := PackedFloat32Array()

var tiles_h: Array = []                 # TILES*TILES PackedInt32Array (TILE*TILE)
var tiles_m: Array = []                 # TILES*TILES PackedByteArray
var min_h := 0.0
var max_h := 0.0
var build_ms := 0
## Level pads under buildings and vignettes: [x, z, radius, height (m), material or -1]. Set with add_pads().
var pads: Array = []
var _tile_pads: Array = []

var _seg_a := PackedVector2Array()
var _seg_b := PackedVector2Array()
var _seg_hw := PackedFloat32Array()
var _seg_kind := PackedByteArray()
var _seg_ha := PackedFloat32Array()
var _seg_hb := PackedFloat32Array()


func build(p_landscape: ValleyLandscapeBuilder, p_seed: int) -> void:
	var t0 := Time.get_ticks_msec()
	landscape = p_landscape
	seed_val = p_seed
	water_level = ValleyLandscapeBuilder.WATER_LEVEL
	_prepare_road_beds()
	_build_design_grids()
	tiles_h.resize(TILES * TILES)
	tiles_m.resize(TILES * TILES)
	var grp := WorkerThreadPool.add_group_task(_tile_task, TILES * TILES, -1, true, "voxel terrain field")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	_fix_bumps()
	var lo := 1 << 30
	var hi := -(1 << 30)
	for t in TILES * TILES:
		var arr: PackedInt32Array = tiles_h[t]
		for i in range(0, arr.size(), 37):
			lo = mini(lo, arr[i])
			hi = maxi(hi, arr[i])
	min_h = float(lo) * CELL - 1.0
	max_h = float(hi) * CELL + 1.0
	build_ms = Time.get_ticks_msec() - t0


## Levels the ground under each pad (a 3 m stepped apron outside the radius) and rebuilds only the tiles touched.
## Pad height is the ground at its centre as first built. p: [Vector2 centre, radius, material or -1].
func add_pads(list: Array) -> void:
	var touched := {}
	if _tile_pads.is_empty():
		_tile_pads.resize(TILES * TILES)
		for t in TILES * TILES:
			_tile_pads[t] = []
	for p: Array in list:
		var c: Vector2 = p[0]
		var r := float(p[1])
		var rec := [c.x, c.y, r, roundf(height_at(c.x, c.y) * 4.0) / 4.0, int(p[2])]
		pads.append(rec)
		var reach := r + 3.0 + float(MARGIN) * CELL
		for tj in range(int(floor((c.y - reach + HALF) / TILE_M)), int(floor((c.y + reach + HALF) / TILE_M)) + 1):
			for ti in range(int(floor((c.x - reach + HALF) / TILE_M)), int(floor((c.x + reach + HALF) / TILE_M)) + 1):
				if ti >= 0 and tj >= 0 and ti < TILES and tj < TILES:
					(_tile_pads[tj * TILES + ti] as Array).append(rec)
					touched[tj * TILES + ti] = true
	var ids: Array = touched.keys()
	if ids.is_empty():
		return
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void: _tile_task(int(ids[i])), ids.size(), -1, true, "voxel terrain pads")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	_fix_bumps()


# ------------------------------------------------------------------ queries (main thread or workers)

## Height units (0.25 m) of the cell at global cell coords; clamped at the basin edge.
func cell_h(ci: int, cj: int) -> int:
	ci = clampi(ci, 0, N - 1)
	cj = clampi(cj, 0, N - 1)
	return (tiles_h[(cj >> 8) * TILES + (ci >> 8)] as PackedInt32Array)[(cj & 255) * TILE + (ci & 255)]


func cell_m(ci: int, cj: int) -> int:
	ci = clampi(ci, 0, N - 1)
	cj = clampi(cj, 0, N - 1)
	return (tiles_m[(cj >> 8) * TILES + (ci >> 8)] as PackedByteArray)[(cj & 255) * TILE + (ci & 255)]


## Top of the ground voxel at a world position (m).
func height_at(x: float, z: float) -> float:
	return float(cell_h(int(floor((x + HALF) * INV_CELL)), int(floor((z + HALF) * INV_CELL)))) * CELL


func mat_at(x: float, z: float) -> int:
	return cell_m(int(floor((x + HALF) * INV_CELL)), int(floor((z + HALF) * INV_CELL))) >> 2


## True when every cell under the rectangle (centre, half extents in m) has one height: a plateau a prop can sit on.
func is_flat(x: float, z: float, hx: float, hz: float) -> bool:
	var i0 := int(floor((x - hx + HALF) * INV_CELL))
	var i1 := int(floor((x + hx + HALF) * INV_CELL - 0.001))
	var j0 := int(floor((z - hz + HALF) * INV_CELL))
	var j1 := int(floor((z + hz + HALF) * INV_CELL - 0.001))
	var h := cell_h(i0, j0)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if cell_h(i, j) != h:
				return false
	return true


## Lowest and highest cell top (m) under a rectangle, as Vector2(min, max).
func height_range(x: float, z: float, hx: float, hz: float) -> Vector2:
	var i0 := int(floor((x - hx + HALF) * INV_CELL))
	var i1 := int(floor((x + hx + HALF) * INV_CELL - 0.001))
	var j0 := int(floor((z - hz + HALF) * INV_CELL))
	var j1 := int(floor((z + hz + HALF) * INV_CELL - 0.001))
	var lo := 1 << 30
	var hi := -(1 << 30)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var h := cell_h(i, j)
			lo = mini(lo, h)
			hi = maxi(hi, h)
	return Vector2(float(lo) * CELL, float(hi) * CELL)


func design(arr: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf(x + HALF, 0.0, 511.999)
	var fz := clampf(z + HALF, 0.0, 511.999)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var r := iz * DG + ix
	return lerpf(lerpf(arr[r], arr[r + 1], tx), lerpf(arr[r + DG], arr[r + DG + 1], tx), tz)


func road_edge_at(x: float, z: float) -> float:
	return design(d_road, x, z)


func river_edge_at(x: float, z: float) -> float:
	return design(d_river, x, z)


func slope_at(x: float, z: float) -> float:
	return design(d_slope, x, z)


## Collision heights on a 0.5 m node grid (1025 x 1025): each node is the mean of the four cells that meet
## there, so a 0.25 m step becomes a short ramp a capsule walks up, and a 1 m cliff stays a wall.
func collision_heights() -> PackedFloat32Array:
	const NODES := 1025
	var out := PackedFloat32Array()
	out.resize(NODES * NODES)
	var rows: Array = []
	rows.resize(NODES)
	var grp := WorkerThreadPool.add_group_task(func(nj: int) -> void:
		var row := PackedFloat32Array()
		row.resize(NODES)
		var cj := nj * 2
		for ni in NODES:
			var ci := ni * 2
			row[ni] = float(cell_h(ci - 1, cj - 1) + cell_h(ci, cj - 1) + cell_h(ci - 1, cj) + cell_h(ci, cj)) * (CELL * 0.25)
		rows[nj] = row,
		NODES, -1, true, "voxel terrain collision")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for nj in NODES:
		var row: PackedFloat32Array = rows[nj]
		var base := nj * NODES
		for ni in NODES:
			out[base + ni] = row[ni]
	return out


## Single-cell bumps in the whole basin (the ground_confetti "terrain bumps" definition). Must be 0.
func count_bumps() -> int:
	return _find_bumps().size()


## Cells standing above, or sunk below, all four neighbours: [Vector3i(ci, cj, replacement height)].
func _find_bumps() -> Array:
	var found: Array = []
	found.resize(TILES * TILES)
	var grp := WorkerThreadPool.add_group_task(func(t: int) -> void:
		var ti := t % TILES
		var tj := t / TILES
		var out: Array = []
		for j in TILE:
			var cj := tj * TILE + j
			if cj == 0 or cj == N - 1:
				continue
			for i in TILE:
				var ci := ti * TILE + i
				if ci == 0 or ci == N - 1:
					continue
				var h := cell_h(ci, cj)
				var a := cell_h(ci - 1, cj)
				var b := cell_h(ci + 1, cj)
				var d := cell_h(ci, cj - 1)
				var e := cell_h(ci, cj + 1)
				if h > a and h > b and h > d and h > e:
					out.append(Vector3i(ci, cj, maxi(maxi(a, b), maxi(d, e))))
				elif h < a and h < b and h < d and h < e:
					out.append(Vector3i(ci, cj, mini(mini(a, b), mini(d, e))))
		found[t] = out,
		TILES * TILES, -1, true, "voxel terrain bumps")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var all: Array = []
	for t in TILES * TILES:
		all.append_array(found[t] as Array)
	return all


## The tile passes leave a handful of single-cell bumps where two rules meet; level them (in a fixed order).
func _fix_bumps() -> void:
	for _round in 6:
		var list := _find_bumps()
		if list.is_empty():
			return
		for b: Vector3i in list:
			var t := (b.y / TILE) * TILES + (b.x / TILE)
			var arr: PackedInt32Array = tiles_h[t]
			arr[(b.y % TILE) * TILE + (b.x % TILE)] = b.z
			tiles_h[t] = arr


func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for t in TILES * TILES:
		ctx.update((tiles_h[t] as PackedInt32Array).to_byte_array())
		ctx.update(tiles_m[t] as PackedByteArray)
	return ctx.finish().hex_encode().substr(0, 16)


# ------------------------------------------------------------------ design grids

func _prepare_road_beds() -> void:
	var segs: Array = landscape._road_segments
	var n := segs.size()
	_seg_a.resize(n)
	_seg_b.resize(n)
	_seg_hw.resize(n)
	_seg_kind.resize(n)
	_seg_ha.resize(n)
	_seg_hb.resize(n)
	var si := 0
	for rid: String in landscape.road_splines:
		var poly: PackedVector2Array = landscape.road_splines[rid]
		var hs := PackedFloat32Array()
		hs.resize(poly.size())
		for k in poly.size():
			var p := poly[k]
			var redge := landscape._query_river_info(p.x, p.y).x
			hs[k] = ValleyLandscapeBuilder.BRIDGE_END_Y if redge < 6.0 else landscape.sample_height(p.x, p.y)
		for _pass in 3:
			var prev := hs.duplicate()
			for k in range(1, poly.size() - 1):
				hs[k] = prev[k - 1] * 0.25 + prev[k] * 0.5 + prev[k + 1] * 0.25
		for k in poly.size() - 1:
			var seg: Dictionary = segs[si]
			_seg_a[si] = seg["a"]
			_seg_b[si] = seg["b"]
			_seg_hw[si] = float(seg["hw"])
			_seg_kind[si] = int(seg["kind"])
			_seg_ha[si] = hs[k]
			_seg_hb[si] = hs[k + 1]
			si += 1


func _build_design_grids() -> void:
	var rows: Array = []
	rows.resize(DG)
	var grp := WorkerThreadPool.add_group_task(_design_row_task.bind(rows), DG, -1, true, "voxel terrain design")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	d_h.resize(DG * DG)
	d_road.resize(DG * DG)
	d_bed.resize(DG * DG)
	d_kind.resize(DG * DG)
	d_river.resize(DG * DG)
	d_slope.resize(DG * DG)
	for j in DG:
		var r: Array = rows[j]
		var rh: PackedFloat32Array = r[0]
		var rr: PackedFloat32Array = r[1]
		var rb: PackedFloat32Array = r[2]
		var rk: PackedByteArray = r[3]
		var rv: PackedFloat32Array = r[4]
		var base := j * DG
		for i in DG:
			d_h[base + i] = rh[i]
			d_road[base + i] = rr[i]
			d_bed[base + i] = rb[i]
			d_kind[base + i] = rk[i]
			d_river[base + i] = rv[i]
	# Slope over a 4 m baseline, so the step class changes in broad zones, not cell by cell.
	for j in DG:
		var j0 := maxi(0, j - 2)
		var j1 := mini(DG - 1, j + 2)
		for i in DG:
			var i0 := maxi(0, i - 2)
			var i1 := mini(DG - 1, i + 2)
			var gx := (d_h[j * DG + i1] - d_h[j * DG + i0]) / float(i1 - i0)
			var gz := (d_h[j1 * DG + i] - d_h[j0 * DG + i]) / float(j1 - j0)
			d_slope[j * DG + i] = sqrt(gx * gx + gz * gz)


func _design_row_task(j: int, rows: Array) -> void:
	var rh := PackedFloat32Array()
	var rr := PackedFloat32Array()
	var rb := PackedFloat32Array()
	var rk := PackedByteArray()
	var rv := PackedFloat32Array()
	rh.resize(DG)
	rr.resize(DG)
	rb.resize(DG)
	rk.resize(DG)
	rv.resize(DG)
	var z := float(j) - HALF
	var buckets: Dictionary = landscape._road_buckets
	for i in DG:
		var x := float(i) - HALF
		rh[i] = landscape.sample_height(x, z)
		rv[i] = minf(landscape._query_river_info(x, z).x, 60.0)
		var best := 99.0
		var bed := 0.0
		var kind := 0
		var key := ValleyLandscapeBuilder._bucket_coord(z) * 16 + ValleyLandscapeBuilder._bucket_coord(x)
		if buckets.has(key):
			var p := Vector2(x, z)
			var list: PackedInt32Array = buckets[key]
			for si in list:
				var a := _seg_a[si]
				var ab := _seg_b[si] - a
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
				var edge := p.distance_to(a + ab * t) - _seg_hw[si]
				if edge < best:
					best = edge
					bed = lerpf(_seg_ha[si], _seg_hb[si], t)
					kind = _seg_kind[si]
		rr[i] = minf(best, 99.0)
		rb[i] = bed
		rk[i] = kind
	rows[j] = [rh, rr, rb, rk, rv]


# ------------------------------------------------------------------ tiles

static func _h2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


static func _sstep(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _tile_task(t: int) -> void:
	var ti := t % TILES
	var tj := t / TILES
	var w := TILE + MARGIN * 2
	var hq := PackedInt32Array()
	hq.resize(w * w)
	var mm := PackedByteArray()
	mm.resize(TILE * TILE)
	var s := seed_val
	var my_pads: Array = _tile_pads[t] if not _tile_pads.is_empty() else []
	for lj in w:
		var cj := tj * TILE + lj - MARGIN
		var z := (float(cj) + 0.5) * CELL - HALF
		var fz := clampf(z + HALF, 0.0, 511.999)
		var iz := int(fz)
		var tz := fz - float(iz)
		var inner_j := lj >= MARGIN and lj < MARGIN + TILE
		for li in w:
			var ci := ti * TILE + li - MARGIN
			var x := (float(ci) + 0.5) * CELL - HALF
			var fx := clampf(x + HALF, 0.0, 511.999)
			var ix := int(fx)
			var tx := fx - float(ix)
			var r := iz * DG + ix
			var h := lerpf(lerpf(d_h[r], d_h[r + 1], tx), lerpf(d_h[r + DG], d_h[r + DG + 1], tx), tz)
			var road := lerpf(lerpf(d_road[r], d_road[r + 1], tx), lerpf(d_road[r + DG], d_road[r + DG + 1], tx), tz)
			var river := lerpf(lerpf(d_river[r], d_river[r + 1], tx), lerpf(d_river[r + DG], d_river[r + DG + 1], tx), tz)
			var slope := lerpf(lerpf(d_slope[r], d_slope[r + 1], tx), lerpf(d_slope[r + DG], d_slope[r + DG + 1], tx), tz)
			var unit := 1
			var on_road := false
			if road < 6.0 and river > 2.0:
				var bed := lerpf(lerpf(d_bed[r], d_bed[r + 1], tx), lerpf(d_bed[r + DG], d_bed[r + DG + 1], tx), tz)
				h = lerpf(bed, h, _sstep(0.9, 6.0, road))
				on_road = road < 0.9
			if not on_road:
				if h < water_level - 0.2:
					unit = 2
				elif slope > 1.0:
					unit = 6
				elif slope > 0.42:
					unit = 4
				elif slope > 0.11:
					unit = 2
			var pad_mat := -1
			for pd: Array in my_pads:
				# Distance on a 0.5 m lattice, so a pad's rim is square-stepped like everything else.
				var pdx := (floorf(x * 2.0) + 0.5) * 0.5 - float(pd[0])
				var pdz := (floorf(z * 2.0) + 0.5) * 0.5 - float(pd[1])
				var pr := float(pd[2])
				var d2 := pdx * pdx + pdz * pdz
				if d2 < (pr + 3.0) * (pr + 3.0) and not on_road:
					var dd := sqrt(d2)
					h = lerpf(float(pd[3]), h, _sstep(pr, pr + 3.0, dd))
					if dd <= pr:
						unit = 1
						if dd <= pr - 0.5:
							pad_mat = int(pd[4])
			var q := int(round(h * INV_CELL / float(unit))) * unit
			hq[lj * w + li] = q
			if inner_j and li >= MARGIN and li < MARGIN + TILE:
				mm[(lj - MARGIN) * TILE + (li - MARGIN)] = _material(ci, cj, x, z, h, road, river, slope, unit, s, d_kind[r + (DG if tz > 0.5 else 0) + (1 if tx > 0.5 else 0)])
				if pad_mat >= 0 and road > 0.4:
					mm[(lj - MARGIN) * TILE + (li - MARGIN)] = pad_mat * 4 + (mm[(lj - MARGIN) * TILE + (li - MARGIN)] & 3)
	# Neighbour passes (Jacobi, so the result does not depend on which tile computes a cell).
	for _pass in MARGIN - 1:
		var src := hq.duplicate()
		for lj in range(1, w - 1):
			var row := lj * w
			for li in range(1, w - 1):
				var c := src[row + li]
				var a := src[row + li - 1]
				var b := src[row + li + 1]
				var d := src[row + li - w]
				var e := src[row + li + w]
				if c > a and c > b:
					var m1 := maxi(a, b)
					if c > d and c > e:
						c = maxi(m1, maxi(d, e))
					else:
						c = m1
				elif c > d and c > e:
					c = maxi(d, e)
				elif c < a and c < b:
					var m2 := mini(a, b)
					if c < d and c < e:
						c = mini(m2, mini(d, e))
					else:
						c = m2
				elif c < d and c < e:
					c = mini(d, e)
				hq[row + li] = c
	var out := PackedInt32Array()
	out.resize(TILE * TILE)
	for j in TILE:
		var srow := (j + MARGIN) * w + MARGIN
		var drow := j * TILE
		for i in TILE:
			out[drow + i] = hq[srow + i]
	tiles_h[t] = out
	tiles_m[t] = mm


func _material(ci: int, cj: int, x: float, z: float, h: float, road: float, river: float, slope: float, unit: int, s: int, kind: int) -> int:
	# Shade: one value per 2 m patch, drifting over ~30 m so meadows have light and dark fields.
	var pi := ci >> 3
	var pj := cj >> 3
	var drift := ValleyLandscapeBuilder._vnoise(x * 0.035 + 11.0, z * 0.035 - 5.0, s + 401)
	# Shade fields: soft 5-9 m blobs with cell-stepped edges (never a per-patch checkerboard).
	var blob := ValleyLandscapeBuilder._vnoise(float(pi) * 0.31 + 3.0, float(pj) * 0.31 - 7.0, s + 77)
	var pr := blob * 0.7 + drift * 0.3
	var shade := clampi(int((pr - 0.2) * 6.6), 0, 3)
	var mat := Mat.MEADOW
	var vr := sqrt(x * x + z * z)
	var wet := river > 0.5 and h < water_level + 0.1
	if river <= 0.5 and h < water_level + 0.05:
		mat = Mat.SILT if h < water_level - 1.4 else Mat.GRAVEL
	elif road < 0.0 and river > 0.5:
		var lat := road + (3.4 if kind == 1 else 2.4)      # distance from the centre line (about)
		if kind == 1:
			if vr < 66.0:
				# Setts in 0.5 m stones; the shade comes from the stone, not the 2 m patch.
				mat = Mat.COBBLE
				shade = SETT_SHADE[int(_h2(ci >> 1, (cj + ((ci >> 1) & 1)) >> 1, s + 5) * 7.99)]
			else:
				var rut := absf(lat - 1.0) < 0.3
				var worn := ValleyLandscapeBuilder._vnoise(x * 0.11, z * 0.11, s + 909)
				if rut:
					mat = Mat.RUT
				elif lat < 0.42 and worn > 0.38:
					mat = Mat.VERGE
				else:
					mat = Mat.DIRT
		else:
			mat = Mat.DIRT if road < -0.7 else Mat.VERGE
			if mat == Mat.DIRT and _h2(ci >> 2, cj >> 2, s + 37) > 0.9:
				mat = Mat.RUT
	elif vr < 13.5:
		mat = Mat.COBBLE
		shade = SETT_SHADE[int(_h2(ci >> 1, (cj + ((ci >> 1) & 1)) >> 1, s + 5) * 7.99)]
	elif wet or (river < 2.5 and h < water_level + 0.6):
		mat = Mat.SAND if _h2(pi, pj, s + 3) > 0.45 else Mat.GRAVEL
	elif unit >= 4 or slope > 0.95:
		mat = Mat.ROCK if (unit >= 6 or _h2(pi >> 1, pj >> 1, s + 9) > 0.35) else Mat.MOSS
	elif road < 0.9 and river > 0.5:
		mat = Mat.VERGE
	else:
		var q_d := Vector2(x - 12.0, z + 148.0).length()
		var ty_d := Vector2(x - 34.0, z - 16.0).length()
		if q_d < 19.0:
			mat = Mat.SCREE if _h2(pi, pj, s + 13) > 0.3 else Mat.ROCK
		elif ty_d < 7.5:
			mat = Mat.YARD
		elif x > 74.0 and x < 176.0 and z > 22.0 and z < 84.0 and slope < 0.2:
			# Strip fields: 6 m lands running east-west, alternating crop and fallow, with a grass balk between.
			var land := int(floor((z - 22.0) / 6.0))
			var in_land := fposmod(z - 22.0, 6.0)
			if in_land < 0.5:
				mat = Mat.VERGE
			elif (land & 1) == 0:
				mat = Mat.STUBBLE
				shade = (cj >> 1) & 1
			else:
				mat = Mat.SOIL
				shade = ((cj >> 1) & 1) * 2
		else:
			var moss_dw := _sstep(58.0, 108.0, x) * _sstep(74.0, 122.0, z)
			var moss_n := _sstep(-85.0, -140.0, z)
			var moss_w := _sstep(-115.0, -165.0, x)
			var forest := maxf(maxf(moss_dw, moss_n * 0.85), moss_w * 0.8)
			var blotch := ValleyLandscapeBuilder._vnoise(x * 0.07 - 3.0, z * 0.07 + 8.0, s + 517)
			if forest > 0.3 + blotch * 0.45:
				mat = Mat.FOREST
			elif slope > 0.4:
				mat = Mat.DRY
			elif drift > 0.62:
				mat = Mat.LUSH
			elif drift < 0.3:
				mat = Mat.DRY
	return mat * 4 + shade
