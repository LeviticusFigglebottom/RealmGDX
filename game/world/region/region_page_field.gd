class_name RegionPageField
extends VoxelTerrainField
## One region page's cell field. The cells come from the same code as Belorgard's (VoxelTerrainField.cells_of), over a
## design grid that runs past the border, so a page never reads a neighbour and any border strip is a pure function:
## `border_strip` of page A's side equals the cells page B builds there (test_region_pages).
##
## The last APRON cells inside a border are never bump-fixed (that pass looks across tiles in a fixed order); every
## other rule is local.

const DESIGN_APRON := 6
const _Kernel := &"RegionKernel"          # the native cells and mesher (gdx/src/region); GDScript without it

var page := Vector2i.ZERO
var native: Object = null
var timings := {}
var cell_x := 0                         # the region cell of this page's cell 0 (shade fields run on region cells)
var cell_z := 0
var d_forest := PackedFloat32Array()      # how much the ground is woodland floor, 0..1, on the design grid
var _window := Rect2i(0, 0, 1 << 20, 1 << 20)   # design nodes to fill (a border strip needs a few hundred)


## The page's frame and roads; cheap, call before anything else. `use_native`: false forces GDScript (A/B runs).
func setup_page(design: RegionDesign, p: Vector2i, p_seed: int, use_native := true) -> void:
	landscape = design
	page = p
	seed_val = p_seed
	water_level = RegionDesign.MERE_LEVEL
	causeway_y = RegionDesign.MERE_LEVEL + 1.75
	var r := RegionGrid.page_rect(p)
	x0 = r.position.x
	z0 = r.position.y
	dg = DG + DESIGN_APRON * 2
	dx0 = x0 - float(DESIGN_APRON)
	dz0 = z0 - float(DESIGN_APRON)
	d_max = float(dg) - 1.001
	cell_x = p.x * N
	cell_z = p.y * N
	high_priority = false
	_prepare_road_beds()
	if use_native and ClassDB.class_exists(_Kernel):
		native = ClassDB.instantiate(_Kernel)


func _forest_floor(x: float, z: float) -> float:
	return design(d_forest, x, z)


func _material(ci: int, cj: int, x: float, z: float, h: float, road: float, river: float, slope: float, unit: int, s: int, kind: int, hw: float, along_z: int) -> int:
	return super._material(ci + cell_x, cj + cell_z, x, z, h, road, river, slope, unit, s, kind, hw, along_z)


## Builds the whole page. Runs inside one worker task; its groups go to the pool at low priority.
func build_page() -> void:
	var t0 := Time.get_ticks_usec()
	_set_pads([])
	_build_design_grids()
	timings["design_ms"] = (Time.get_ticks_usec() - t0) / 1000
	t0 = Time.get_ticks_usec()
	tiles_h.resize(TILES * TILES)
	tiles_m.resize(TILES * TILES)
	tiles_r.resize(TILES * TILES)
	if native != null:
		_native_setup()
	var grp := WorkerThreadPool.add_group_task(_tile_task, TILES * TILES, -1, false, "region page cells")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	timings["cells_ms"] = (Time.get_ticks_usec() - t0) / 1000
	t0 = Time.get_ticks_usec()
	_fix_bumps()
	timings["bumps_ms"] = (Time.get_ticks_usec() - t0) / 1000


func _find_bumps(only: Array = []) -> Array:
	return super._find_bumps(only).filter(func(b: Vector3i) -> bool:
		return b.x >= APRON and b.y >= APRON and b.x < N - APRON and b.y < N - APRON)


func cells_of(ci0: int, cj0: int, nw: int, nh: int, my_pads: Array) -> Array:
	if native != null:
		return native.call(&"cells", ci0, cj0, nw, nh)
	return super.cells_of(ci0, cj0, nw, nh, my_pads)


func _native_setup() -> void:
	native.call(&"setup", {"dg": dg, "dx0": dx0, "dz0": dz0, "d_max": d_max, "x0": x0, "z0": z0, "seed": seed_val,
		"water_level": water_level, "h": d_h, "road": d_road, "bed": d_bed, "kind": d_kind, "river": d_river,
		"slope": d_slope, "hw": d_hw, "dir": d_dir, "forest": d_forest, "cell_x": cell_x, "cell_z": cell_z})


## The APRON-deep strip of this page's own cells along `side`, as the neighbour page there needs it:
## [heights, road flags]. On a page that is not built it samples only the design under the strip.
func border_strip(side: Vector2i) -> Array:
	var o := Vector2i(N - APRON if side.x > 0 else 0, N - APRON if side.y > 0 else 0)
	var size := Vector2i(N if side.x == 0 else APRON, N if side.y == 0 else APRON)
	if d_h.is_empty():
		var lo := Vector2i(o / 4)                          # 4 cells to a node; node DESIGN_APRON is cell 0
		_window = Rect2i(lo, Vector2i(size / 4) + Vector2i.ONE * (DESIGN_APRON * 2 + 1))
		_build_design_grids()
		if native != null:
			_native_setup()
	var c := cells_of(o.x, o.y, size.x, size.y, [])
	return [c[0], c[2]]


## The design grids (VoxelTerrainField's, plus the woodland floor), filled over `_window` only.
func _build_design_grids() -> void:
	var total := dg * dg
	for a: PackedFloat32Array in [d_h, d_road, d_bed, d_river, d_slope, d_hw, d_forest]:
		assert(a.is_empty())
	d_h.resize(total)
	d_road.resize(total)
	d_bed.resize(total)
	d_river.resize(total)
	d_slope.resize(total)
	d_hw.resize(total)
	d_forest.resize(total)
	d_kind.resize(total)
	d_dir.resize(total)
	var i0 := clampi(_window.position.x, 0, dg)
	var i1 := clampi(_window.end.x, 0, dg)
	var j0 := clampi(_window.position.y, 0, dg)
	var j1 := clampi(_window.end.y, 0, dg)
	design_i0 = i0
	design_i1 = i1
	var rows: Array = []
	rows.resize(dg)
	var woods: Array = []
	woods.resize(dg)
	var grp := WorkerThreadPool.add_group_task(func(k: int) -> void:
		_design_row_task(j0 + k, rows)
		woods[j0 + k] = _woods_row(j0 + k, i0, i1),
		j1 - j0, -1, high_priority, "region page design")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for j in range(j0, j1):
		var r: Array = rows[j]
		var rh: PackedFloat32Array = r[0]
		var rr: PackedFloat32Array = r[1]
		var rb: PackedFloat32Array = r[2]
		var rk: PackedByteArray = r[3]
		var rv: PackedFloat32Array = r[4]
		var rw: PackedFloat32Array = r[5]
		var rd: PackedByteArray = r[6]
		var wr: PackedFloat32Array = woods[j]
		var base := j * dg
		for i in range(i0, i1):
			d_h[base + i] = rh[i]
			d_road[base + i] = rr[i]
			d_bed[base + i] = rb[i]
			d_kind[base + i] = rk[i]
			d_river[base + i] = rv[i]
			d_hw[base + i] = rw[i]
			d_dir[base + i] = rd[i]
			d_forest[base + i] = wr[i]
	for j in range(j0, j1):
		var ja := maxi(j0, j - 2)
		var jb := mini(j1 - 1, j + 2)
		for i in range(i0, i1):
			var ia := maxi(i0, i - 2)
			var ib := mini(i1 - 1, i + 2)
			var gx := (d_h[j * dg + ib] - d_h[j * dg + ia]) / float(ib - ia)
			var gz := (d_h[jb * dg + i] - d_h[ja * dg + i]) / float(jb - ja)
			d_slope[j * dg + i] = sqrt(gx * gx + gz * gz)


func _woods_row(j: int, i0: int, i1: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(dg)
	var L := landscape as RegionDesign
	var z := float(j) + dz0
	for i in range(i0, i1):
		var x := float(i) + dx0
		var t := RegionDesign.own_weight(x, z)
		var own := L.woods(x, z)
		out[i] = own if t >= 1.0 else lerpf(super._forest_floor(x, z), own, t)
	return out
