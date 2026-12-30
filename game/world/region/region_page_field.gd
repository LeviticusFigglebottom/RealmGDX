class_name RegionPageField
extends VoxelTerrainField
## One region page's cell field. The cells follow Belorgard's rules (VoxelTerrainField.cells_of) over a design grid
## that runs past the border, so a page never reads a neighbour and any border strip is a pure function:
## `border_strip` of page A's side equals the cells page B builds there (test_region_pages).
##
## What a page has that Belorgard has not (docs/slice/b1/PLAN_WORLD.md):
##   d_water   the river's level at each design node (RegionDesign.NO_WATER away from it): a river that falls along
##             its course has no single level, so `water_level` is not used by a page;
##   d_dry, d_rock, d_moss   what the plan's biomes make of the ground, beside d_forest.
## The design grids come from RegionDesign.node, or from RegionDesignKernel doing the same arithmetic; the cells from
## `cells_of` here, or from RegionKernel. Both pairs are held bit for bit equal by the test.
##
## The last BUMP_APRON cells inside a border are never bump-fixed (that pass looks across tiles in a fixed order); every
## other rule is local.

const DESIGN_APRON := 6
const BUMP_APRON := APRON                 # cells inside a border that are never bump-fixed: what a neighbour computes of this page
const _Kernel := &"RegionKernel"          # the native cells and mesher (gdx/src/region); GDScript without it
const D := preload("res://world/region/region_design.gd")
const KERNEL_ABI := 15                    # RegionKernel::abi() of the kernel these scripts match (6: river banks)
const TERRACE_NEAR_M := 6.0               # terraces are cut as Belorgard cuts them this near its border,
const TERRACE_FAR_M := 56.0               # ... and broken up in full from here on (`_cells_gd`)
const TERRACE_WANDER := 0.11              # how far a step line's height wanders, m per cell of its step (0.25 m)
const TERRACE_RAMP := 0.42                # the patch noise above 1 - this: a ramp of 0.25 m steps
const TERRACE_HALF := 0.42                # ... below this: terraces on the odd quarter metres
const TERRACE_SLOPE := 0.34               # patches only on ground gentler than this: clear of the 1 m terraces (slope over 0.42),
                                          # beside which an odd level or a ramp would make a 0.75 m step
## The five numbers above as the cell pass and the kernel read them; empty cuts every terrace on the one set of levels
## (as before the shape lane's second round: tools measure against it).
var terrace := PackedFloat64Array([TERRACE_NEAR_M, TERRACE_FAR_M, TERRACE_WANDER, TERRACE_RAMP, TERRACE_HALF])
const TERRACE_PAD_SKIRT_M := 28.0        # ... nor on a hamlet pad or within this of its edge (the design's skirt is 26 m)
const LIP_SCALE := 0.31                   # grass over the lip (VoxelTerrainMesher.lip_drape): patches some 3 m across,
const LIP_SHARE := 0.55                   # ... and the noise under this (times the ease from Belorgard's border) drapes it
## The mesher's turf lips: [near, far, noise scale, share, seed] (`setup_page` fills the seed); empty meshes every lip as
## Belorgard does, one voxel of grass over earth. The pager hands it to the kernel in the field's dictionary.
var lip := PackedFloat64Array()

var page := Vector2i.ZERO
var native: Object = null
var native_design := true                 # false: the design grids from GDScript even with the kernel (A/B runs)
var native_pads := true                   # false: padded rectangles from GDScript even with the kernel (A/B runs)
var native_bumps := true                  # false: the bump scan from GDScript even with the kernel (A/B runs)
var serial := false                       # true: design rows (and, with the kernel, the cells) run in the calling thread:
                                          # a strip built inside a group task must not wait for a group of its own, and
                                          # the pager's page task with the kernel needs no slot of the pool at all
var timings := {}
var cell_x := 0                         # the region cell of this page's cell 0 (shade fields run on region cells)
var cell_z := 0
var d_forest := PackedFloat32Array()      # how much the ground is woodland floor, 0..1, on the design grid
var d_water := PackedFloat32Array()       # the river's level by the node, NO_WATER where there is none
var d_dry := PackedFloat32Array()         # -1 lush .. 1 dry turf
var d_rock := PackedFloat32Array()        # 0..1 outcrops
var d_moss := PackedFloat32Array()        # 0..1 moss patches
var _window := Rect2i(0, 0, 1 << 20, 1 << 20)   # design nodes to fill (a border strip needs a few hundred)
## Level pads under this page's sites, as world data (docs/slice/b1/PADS.md): 8 numbers a pad, [x, z, radius,
## height (m), material or -1, half x, half z, apron (m)], in the world's order (a later pad is laid over an earlier
## one). Every pad that can reach this page or the strip a neighbour reads of it is here, whichever page its centre
## is on: a cell is a pure function of world position, so both sides of a border level it alike.
var world_pads := PackedFloat64Array():
	set(v):
		world_pads = v
		pad_cells = pad_index(v)               # the index follows the list, whoever sets it
const PAD_N := 8


## True when the loaded library's kernel is the one this script was written against (an older library, such as a
## DLL built before the plan lane, is left alone and the GDScript runs).
static func kernel_ok() -> bool:
	return ClassDB.class_exists(_Kernel) and ClassDB.class_exists(&"RegionDesignKernel") \
		and ClassDB.class_has_method(_Kernel, &"abi") and int(ClassDB.class_call_static(_Kernel, &"abi")) == KERNEL_ABI


## The shore's sand and the road's verge end in tongues: ground 4. A journey begun before it keeps its page's cells to the last.
var ragged := true


## The page's frame; cheap, call before anything else. `use_native`: false forces GDScript (A/B runs).
func setup_page(design: RegionDesign, p: Vector2i, p_seed: int, use_native := true) -> void:
	landscape = design
	page = p
	seed_val = p_seed
	ragged = design.bel.land_rev >= SPRAY_REV
	lip = PackedFloat64Array([TERRACE_NEAR_M, TERRACE_FAR_M, LIP_SCALE, LIP_SHARE, float(p_seed + 977)])
	# The design's hamlet pads (x, z, radius, y) with their 26 m skirts: no terrace is broken up there.
	terrace = PackedFloat64Array([TERRACE_NEAR_M, TERRACE_FAR_M, TERRACE_WANDER, TERRACE_RAMP, TERRACE_HALF])
	for k in range(0, design._pads.size(), 4):
		terrace.append_array(PackedFloat64Array([design._pads[k], design._pads[k + 1], design._pads[k + 2] + TERRACE_PAD_SKIRT_M]))
	water_level = D.NO_WATER              # no one level: see d_water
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
	set_world_pads(design.site_pads, design.pad_cells)
	lanes = []
	for rec: Dictionary in design.settlement_recs:
		for q: Dictionary in rec.get("quarters", []):
			for ln: Dictionary in q.get("lanes", []):
				if (ln["box"] as Rect2).intersects(r.grow(4.0)):
					lanes.append(ln)
	if use_native and kernel_ok():
		native = ClassDB.instantiate(_Kernel)
	native_design = use_native


## True when the library's kernel levels pads (a library built before the pads lane does not: its padded rectangles
## are then cut by the GDScript, which gives the same cells).
static func kernel_pads_ok() -> bool:
	return ClassDB.class_has_method(_Kernel, &"cells_padded")


## The world's pads this page can feel: those within reach of its rectangle (apron, the 4-cell margin of the
## neighbour passes). `list` is the whole world's, 8 numbers a pad.
func set_world_pads(list: PackedFloat64Array, index := {}) -> void:
	world_pads = pads_in(list, x0, z0, x0 + float(N) * CELL, z0 + float(N) * CELL, index)


## Where a list's pads reach: square of PAD_CELL metres -> the offsets of the pads that can change a cell in it, in laying order.
## Towns lay thousands of pads, and a cell, a far cell or a walker's step wants the few under it.
const PAD_CELL := 8.0
var pad_cells := {}


static func pad_index(list: PackedFloat64Array) -> Dictionary:
	var out := {"n": list.size()}           # which list it is of: never read for another
	for p in range(0, list.size(), PAD_N):
		var r := RegionSites.pad_reach(list, p)
		for i in range(int(floor((list[p] - r.x) / PAD_CELL)), int(floor((list[p] + r.x) / PAD_CELL)) + 1):
			for j in range(int(floor((list[p + 1] - r.y) / PAD_CELL)), int(floor((list[p + 1] + r.y) / PAD_CELL)) + 1):
				var k := Vector2i(i, j)
				var a: PackedInt32Array = out.get(k, PackedInt32Array())
				a.append(p)
				out[k] = a
	return out


## The offsets of the pads that may reach a rectangle, each once, in laying order.
static func pads_near(index: Dictionary, ax: float, az: float, bx: float, bz: float) -> PackedInt32Array:
	var seen := {}
	for i in range(int(floor(ax / PAD_CELL)), int(floor(bx / PAD_CELL)) + 1):
		for j in range(int(floor(az / PAD_CELL)), int(floor(bz / PAD_CELL)) + 1):
			for p: int in index.get(Vector2i(i, j), PackedInt32Array()):
				seen[p] = true
	var out := PackedInt32Array(seen.keys())
	out.sort()
	return out


## The pads of `list` that can change a cell of the rectangle (world metres), in the list's order.
static func pads_in(list: PackedFloat64Array, ax: float, az: float, bx: float, bz: float, index := {}) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for p: int in (range(0, list.size(), PAD_N) if int(index.get("n", -1)) != list.size() else pads_near(index, ax, az, bx, bz)):
		var reach := maxf(list[p + 2], 0.0) + list[p + 7] + float(MARGIN) * CELL + 1.0
		var hx := list[p + 5] + reach
		var hz := list[p + 6] + reach
		if list[p] + hx > ax and list[p] - hx < bx and list[p + 1] + hz > az and list[p + 1] - hz < bz:
			out.append_array(list.slice(p, p + PAD_N))
	return out


## The roads' beds are the design's own (RegionDesign._setup_roads): a page has nothing to prepare.
func _prepare_road_beds() -> void:
	pass


func _forest_floor(x: float, z: float) -> float:
	return design(d_forest, x, z)


## The river's level at a world point of this page (the nearest design node's), NO_WATER away from the river.
func water_at(x: float, z: float) -> float:
	var ix := clampi(int(floor(x - dx0 + 0.5)), 0, dg - 1)
	var iz := clampi(int(floor(z - dz0 + 0.5)), 0, dg - 1)
	return d_water[iz * dg + ix]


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
	if is_instance_valid(native):
		_native_setup()
	if is_instance_valid(native) and serial:
		# With the kernel a page is half a second of one thread: done here, it waits for no slot of the pool.
		for t in TILES * TILES:
			_tile_task(t)
	else:
		var grp := WorkerThreadPool.add_group_task(_tile_task, TILES * TILES, -1, false, "region page cells")
		WorkerThreadPool.wait_for_group_task_completion(grp)
	timings["cells_ms"] = (Time.get_ticks_usec() - t0) / 1000
	t0 = Time.get_ticks_usec()
	_fix_bumps()
	timings["bumps_ms"] = (Time.get_ticks_usec() - t0) / 1000
	t0 = Time.get_ticks_usec()
	make_bends()
	timings["bends_ms"] = (Time.get_ticks_usec() - t0) / 1000


## Lets go of what only the build needed (the pager calls it once the page stands): the design grids the cells were
## cut from. What the flora scatter, the water and the queries read stays: road and river edges, slope, woods, water
## level. About 7 MB of a page's 38.
func trim() -> void:
	d_h = PackedFloat32Array()
	d_bed = PackedFloat32Array()
	d_hw = PackedFloat32Array()
	d_dry = PackedFloat32Array()
	d_rock = PackedFloat32Array()
	d_moss = PackedFloat32Array()
	d_kind = PackedByteArray()
	d_dir = PackedByteArray()
	if is_instance_valid(native):
		native.call(&"setup", {"dg": dg, "dx0": dx0, "dz0": dz0, "d_max": d_max, "x0": x0, "z0": z0, "seed": seed_val,
			"h": d_h, "road": d_road, "bed": d_bed, "kind": d_kind, "river": d_river, "slope": d_slope, "hw": d_hw, "dir": d_dir,
			"forest": d_forest, "water": d_water, "dry": d_dry, "rock": d_rock, "moss": d_moss, "cell_x": cell_x, "cell_z": cell_z, "terrace": terrace, "ragged": ragged})


func _find_bumps(only: Array = []) -> Array:
	if is_instance_valid(native) and native_bumps:
		var ids := PackedInt32Array(only)
		if ids.is_empty():
			ids = PackedInt32Array(range(TILES * TILES))
		var flat: PackedInt32Array = native.call(&"find_bumps", tiles_h, ids, BUMP_APRON)
		var out: Array = []
		out.resize(flat.size() / 3)
		for k in out.size():
			out[k] = Vector3i(flat[k * 3], flat[k * 3 + 1], flat[k * 3 + 2])
		return out
	return super._find_bumps(only).filter(func(b: Vector3i) -> bool:
		return b.x >= BUMP_APRON and b.y >= BUMP_APRON and b.x < N - BUMP_APRON and b.y < N - BUMP_APRON)


func _native_setup() -> void:
	native.call(&"setup", {"dg": dg, "dx0": dx0, "dz0": dz0, "d_max": d_max, "x0": x0, "z0": z0, "seed": seed_val,
		"h": d_h, "road": d_road, "bed": d_bed, "kind": d_kind, "river": d_river,
		"slope": d_slope, "hw": d_hw, "dir": d_dir, "forest": d_forest, "water": d_water, "dry": d_dry, "rock": d_rock,
		"moss": d_moss, "cell_x": cell_x, "cell_z": cell_z, "terrace": terrace, "ragged": ragged})


## The APRON-deep strip of this page's own cells along `side`, as the neighbour page there needs it:
## [heights, road flags]. On a page that is not built it samples only the design under the strip.
func border_strip(side: Vector2i) -> Array:
	var o := Vector2i(N - APRON if side.x > 0 else 0, N - APRON if side.y > 0 else 0)
	var size := Vector2i(N if side.x == 0 else APRON, N if side.y == 0 else APRON)
	if d_h.is_empty():
		var lo := Vector2i(int(o.x / 4.0), int(o.y / 4.0))                          # 4 cells to a node; node DESIGN_APRON is cell 0
		_window = Rect2i(lo, Vector2i(int(size.x / 4.0), int(size.y / 4.0)) + Vector2i.ONE * (DESIGN_APRON * 2 + 1))
		_build_design_grids()
		if is_instance_valid(native):
			_native_setup()
	var c := cells_of(o.x, o.y, size.x, size.y, [])
	return [c[0], c[2]]


# ------------------------------------------------------------------ the design grids

func _float_grids() -> Array:
	return [d_h, d_road, d_bed, d_river, d_slope, d_hw, d_forest, d_water, d_dry, d_rock, d_moss]


## The design grids, filled over `_window` only. Slope is taken over a 4 m baseline inside the window.
func _build_design_grids() -> void:
	var total := dg * dg
	for a: PackedFloat32Array in _float_grids():
		assert(a.is_empty())
	var i0 := clampi(_window.position.x, 0, dg)
	var i1 := clampi(_window.end.x, 0, dg)
	var j0 := clampi(_window.position.y, 0, dg)
	var j1 := clampi(_window.end.y, 0, dg)
	design_i0 = i0
	design_i1 = i1
	var L := landscape as RegionDesign
	if is_instance_valid(L.native) and is_instance_valid(native) and native_design:
		# The kernel owns the grids while its rows are filled on the pool, then hands them over.
		native.call(&"design_begin", L.native, dg, dx0, dz0, i0, i1, j0, j1)
		var nat := native
		var chunk := 16
		if serial:
			nat.call(&"design_rows", j0, j1)
		else:
			var grp := WorkerThreadPool.add_group_task(func(k: int) -> void:
				nat.call(&"design_rows", j0 + k * chunk, mini(j0 + (k + 1) * chunk, j1)),
				int(ceil(float(j1 - j0) / float(chunk))), -1, high_priority, "region page design")
			WorkerThreadPool.wait_for_group_task_completion(grp)
		var g: Array = native.call(&"design_end")
		d_h = g[0]; d_road = g[1]; d_bed = g[2]; d_river = g[3]; d_slope = g[4]; d_hw = g[5]; d_forest = g[6]
		d_water = g[7]; d_dry = g[8]; d_rock = g[9]; d_moss = g[10]; d_kind = g[11]; d_dir = g[12]
		_clear_the_floor(L, i0, i1, j0, j1)
		return
	d_h.resize(total)
	d_road.resize(total)
	d_bed.resize(total)
	d_river.resize(total)
	d_slope.resize(total)
	d_hw.resize(total)
	d_forest.resize(total)
	d_water.resize(total)
	d_dry.resize(total)
	d_rock.resize(total)
	d_moss.resize(total)
	d_kind.resize(total)
	d_dir.resize(total)
	var rows: Array = []
	rows.resize(dg)
	if serial:
		for j in range(j0, j1):
			rows[j] = _design_row(j, i0, i1)
	else:
		var grp2 := WorkerThreadPool.add_group_task(func(k: int) -> void:
			rows[j0 + k] = _design_row(j0 + k, i0, i1),
			j1 - j0, -1, high_priority, "region page design")
		WorkerThreadPool.wait_for_group_task_completion(grp2)
	var dsts := _float_grids()
	for j in range(j0, j1):
		var r: Array = rows[j]
		var base := j * dg
		for q in 11:
			if q == 4:
				continue
			var src: PackedFloat32Array = r[q]
			var dst: PackedFloat32Array = dsts[q]
			for i in range(i0, i1):
				dst[base + i] = src[i]
		var rk: PackedByteArray = r[11]
		var rd: PackedByteArray = r[12]
		for i in range(i0, i1):
			d_kind[base + i] = rk[i]
			d_dir[base + i] = rd[i]
	for j in range(j0, j1):
		var ja := maxi(j0, j - 2)
		var jb := mini(j1 - 1, j + 2)
		for i in range(i0, i1):
			var ia := maxi(i0, i - 2)
			var ib := mini(i1 - 1, i + 2)
			var gx := (d_h[j * dg + ib] - d_h[j * dg + ia]) / float(ib - ia)
			var gz := (d_h[jb * dg + i] - d_h[ja * dg + i]) / float(jb - ja)
			d_slope[j * dg + i] = sqrt(gx * gx + gz * gz)


## No woodland floor where a town has cut its woods back (RegionDesign.cleared): the kernel knows nothing of that. A node every four
## metres is asked, and those between take the mean of them; pages without a town near them are not looked at.
func _clear_the_floor(L: RegionDesign, i0: int, i1: int, j0: int, j1: int) -> void:
	if L._clear_box.size == Vector2.ZERO or not L._clear_box.intersects(Rect2(dx0 + i0, dz0 + j0, i1 - i0, j1 - j0)):
		return
	const EVERY := 4
	var w := (i1 - i0 - 1) / EVERY + 2
	var h := (j1 - j0 - 1) / EVERY + 2
	var at := PackedFloat32Array()
	at.resize(w * h)
	for b in h:
		for a in w:
			at[b * w + a] = L.cleared(dx0 + float(i0 + a * EVERY), dz0 + float(j0 + b * EVERY))
	for j in range(j0, j1):
		var fz := float(j - j0) / EVERY
		var b0 := int(fz)
		fz -= float(b0)
		for i in range(i0, i1):
			var fx := float(i - i0) / EVERY
			var a0 := int(fx)
			fx -= float(a0)
			var q := b0 * w + a0
			var c := lerpf(lerpf(at[q], at[q + 1], fx), lerpf(at[q + w], at[q + w + 1], fx), fz)
			if c > 0.0:
				d_forest[j * dg + i] *= 1.0 - c


## One row of design nodes, in the order of `_float_grids` (slope left empty), then kind and dir.
func _design_row(j: int, i0: int, i1: int) -> Array:
	var out: Array = []
	for q in 11:
		var a := PackedFloat32Array()
		a.resize(dg)
		out.append(a)
	var rk := PackedByteArray()
	var rd := PackedByteArray()
	rk.resize(dg)
	rd.resize(dg)
	var rh: PackedFloat32Array = out[0]
	var rr: PackedFloat32Array = out[1]
	var rb: PackedFloat32Array = out[2]
	var rv: PackedFloat32Array = out[3]
	var rw: PackedFloat32Array = out[5]
	var rf: PackedFloat32Array = out[6]
	var ra: PackedFloat32Array = out[7]
	var ry: PackedFloat32Array = out[8]
	var rc: PackedFloat32Array = out[9]
	var rm: PackedFloat32Array = out[10]
	var L := landscape as RegionDesign
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	var z := float(j) + dz0
	for i in range(i0, i1):
		var x := float(i) + dx0
		rh[i] = L.node(x, z, o)
		rr[i] = o[D.O_ROAD]
		rb[i] = o[D.O_BED]
		rv[i] = minf(o[D.O_EDGE], 60.0)
		rw[i] = o[D.O_RHW]
		rf[i] = o[D.O_FOREST] * (1.0 - L.cleared(x, z))
		ra[i] = o[D.O_WATER]
		ry[i] = o[D.O_DRY]
		rc[i] = o[D.O_ROCK]
		rm[i] = o[D.O_MOSS]
		rk[i] = int(o[D.O_KIND])
		rd[i] = int(o[D.O_DIR])
	out.append(rk)
	out.append(rd)
	return out


# ------------------------------------------------------------------ the cells (reference for RegionKernel.cells)

func cells_of(ci0: int, cj0: int, nw: int, nh: int, _my_pads: Array) -> Array:
	var pd := PackedFloat64Array()
	if not world_pads.is_empty():
		pd = pads_in(world_pads, x0 + float(ci0) * CELL, z0 + float(cj0) * CELL, x0 + float(ci0 + nw) * CELL, z0 + float(cj0 + nh) * CELL, pad_cells)
	if is_instance_valid(native):
		if pd.is_empty():
			return native.call(&"cells", ci0, cj0, nw, nh)
		if native_pads and kernel_pads_ok():
			return _trodden(_ways(native.call(&"cells_padded", ci0, cj0, nw, nh, pd), ci0, cj0, nw, nh, pd), ci0, cj0, nw, nh)
	return _trodden(_ways(_cells_gd(ci0, cj0, nw, nh, pd), ci0, cj0, nw, nh, pd), ci0, cj0, nw, nh)


## A pad laid as a way (a town's street: its material number and a half, WAY) is graded like a road: its cells carry the road
## flag, and the mesher draws them as a slope instead of a stair (VoxelTerrainMesher._road_grade). The passes read the
## material's whole part, so only this looks at the half.
const WAY := 0.5
## A way of a country of quarters: smooth out to its very edge. (WAY leaves its outer half metre in steps of a quarter metre, and those
## stand beside a trodden lane as loose slabs.)
const SOFT := 0.75
## The same, and it lies as its land does: a field, a green, a worn line. No cart's grade is asked of it (RegionSites._ease_ways).
const LAND := 0.875


## How far out from its middle a way pad's cells lie smooth.
static func smooth_r(pads: PackedFloat64Array, p: int) -> float:
	return pads[p + 2] - (0.5 if pads[p + 4] - floorf(pads[p + 4]) < 0.7 else 0.0)


static func is_way(pads: PackedFloat64Array, p: int) -> bool:
	return pads[p + 4] >= 0.0 and pads[p + 4] - floorf(pads[p + 4]) > 0.25


## How much a way pad's height counts at `d` metres from its middle: all of it there, none at its edge.
static func way_weight(d: float, r: float) -> float:
	var t := 1.0 - d / r
	return t * t + 0.0001


## The cells of the ways: they carry the road flag, and stand at the weighted mean of the way pads round them (RegionDesign.
## pads_height has the same rule). Laid one over the other as flat discs, the last on top, a rise meant for ten metres came down to
## the two or three where one disc ended. Worked on the pads' half-metre lattice; a road's own cells stay as they are, and
## what is laid over a street later (a square) keeps its level.
func _ways(c: Array, ci0: int, cj0: int, nw: int, nh: int, pd: PackedFloat64Array) -> Array:
	var li0 := ci0 >> 1
	var lj0 := cj0 >> 1
	var lw := ((ci0 + nw - 1) >> 1) - li0 + 1
	var lh := ((cj0 + nh - 1) >> 1) - lj0 + 1
	var sw := PackedFloat32Array()
	var sy := PackedFloat32Array()
	var top := PackedByteArray()                        # 1: a way lies here, 3: and its road flag; 0: none, or something over it
	for p in range(0, pd.size(), PAD_N):
		var way := is_way(pd, p)
		if sw.is_empty():
			if not way:
				continue
			sw.resize(lw * lh)
			sy.resize(lw * lh)
			top.resize(lw * lh)
		var r := pd[p + 2]
		var flag_r := smooth_r(pd, p)
		var hx := pd[p + 5]
		var hz := pd[p + 6]
		var cx := (pd[p] - x0) * 2.0 - float(li0) - 0.5   # in lattice steps, from the first node
		var cz := (pd[p + 1] - z0) * 2.0 - float(lj0) - 0.5
		var ex := (hx if hx > 0.0 else r) * 2.0
		var ez := (hz if hx > 0.0 else r) * 2.0
		var y := pd[p + 3]
		for j in range(maxi(ceili(cz - ez), 0), mini(floori(cz + ez), lh - 1) + 1):
			var dz := (float(j) - cz) * 0.5
			var ix := ex
			if hx <= 0.0:
				var q := r * r - dz * dz
				if q <= 0.0:
					continue
				ix = sqrt(q) * 2.0
			for i in range(maxi(ceili(cx - ix), 0), mini(floori(cx + ix), lw - 1) + 1):
				var k := j * lw + i
				if not way:
					top[k] = top[k] & 2                    # the flag stays, the height is the other's
					continue
				var dx := (float(i) - cx) * 0.5
				var d := sqrt(dx * dx + dz * dz)
				var w := way_weight(d, r)
				sw[k] += w
				sy[k] += w * y
				top[k] = top[k] | (3 if d < flag_r else 1)
	if sw.is_empty():
		return c
	var hq: PackedInt32Array = c[0]
	var mm: PackedByteArray = c[1]
	var rr: PackedByteArray = c[2]
	for lj in lh:
		for li in lw:
			var k := lj * lw + li
			var t := top[k]
			if t == 0:
				continue
			var q := roundi(sy[k] / sw[k] * INV_CELL)
			for j in range(maxi((lj + lj0) * 2 - cj0, 0), mini((lj + lj0) * 2 - cj0 + 1, nh - 1) + 1):
				for i in range(maxi((li + li0) * 2 - ci0, 0), mini((li + li0) * 2 - ci0 + 1, nw - 1) + 1):
					var at := j * nw + i
					if t & 2 and (mm[at] >> 2) == VERGE_M:
						mm[at] = (DIRT_M << 2) | (mm[at] & 3)      # a road's cut end has a grass shoulder too: not across the way
					if rr[at] == LIES_WAY:
						continue                           # the region's own road
					if t & 1:
						hq[at] = q
					if t & 2:
						rr[at] = LIES_WAY
	c[0] = hq
	c[1] = mm
	c[2] = rr
	return c


## What feet and wheels have made of a village's ways (Quarter.lanes, the only place that has any): earth in a colour of its own, two ruts where
## carts go, a darker middle, its edges frayed in tufts; what the road's bed or a pad has over and above its width the turf takes back.
## Each lane: points, half (its half width at each), warm (0 at its far end, where it is the country's road again), reach (how far out it
## has a say), ruts, box.
var lanes: Array = []
const EARTHEN := {Mat.DIRT: true, Mat.RUT: true, Mat.VERGE: true, Mat.GRAVEL: true}

func _trodden(c: Array, ci0: int, cj0: int, nw: int, nh: int) -> Array:
	if lanes.is_empty():
		return c
	var here := Rect2(x0 + float(ci0) * CELL, z0 + float(cj0) * CELL, float(nw) * CELL, float(nh) * CELL)
	var mm: PackedByteArray = c[1]
	var out_of := PackedFloat32Array()                  # how far outside the nearest lane's edge a cell lies (inside: under 0)
	var mid := PackedFloat32Array()                     # and from its middle
	var warm := PackedFloat32Array()
	var ruts := PackedByteArray()
	for ln: Dictionary in lanes:
		if not (ln["box"] as Rect2).intersects(here):
			continue
		if out_of.is_empty():
			out_of.resize(nw * nh)
			out_of.fill(INF)
			mid.resize(nw * nh)
			warm.resize(nw * nh)
			ruts.resize(nw * nh)
		var pts: PackedVector2Array = ln["points"]
		var half: PackedFloat32Array = ln["half"]
		var ws: PackedFloat32Array = ln["warm"]
		var reach := float(ln["reach"])
		var rut := 1 if bool(ln["ruts"]) else 0
		for k in range(1, pts.size()):
			var a := pts[k - 1]
			var ab := pts[k] - a
			var box := Rect2(a, Vector2.ZERO).expand(pts[k]).grow(reach)
			if not box.intersects(here):
				continue
			var l2 := maxf(ab.length_squared(), 0.0001)
			for j in range(maxi(int((box.position.y - here.position.y) * INV_CELL), 0), mini(int((box.end.y - here.position.y) * INV_CELL), nh - 1) + 1):
				var z := here.position.y + (float(j) + 0.5) * CELL
				for i in range(maxi(int((box.position.x - here.position.x) * INV_CELL), 0), mini(int((box.end.x - here.position.x) * INV_CELL), nw - 1) + 1):
					var p := Vector2(here.position.x + (float(i) + 0.5) * CELL, z)
					var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
					var d := p.distance_to(a + ab * t)
					if d > reach:
						continue
					var at := j * nw + i
					var e := d - lerpf(half[k - 1], half[k], t)
					if e < out_of[at]:
						out_of[at] = e
						mid[at] = d
						warm[at] = lerpf(ws[k - 1], ws[k], t)
						ruts[at] = rut
	if out_of.is_empty():
		return c
	for j2 in nh:
		for i2 in nw:
			var at2 := j2 * nw + i2
			if out_of[at2] == INF or not EARTHEN.has(mm[at2] >> 2):
				continue
			var gi := cell_x + ci0 + i2
			var gj := cell_z + cj0 + j2
			var dice := NatureDesign.h2(gi, gj, 7301)
			if dice > warm[at2] * 1.2:
				continue
			var x := here.position.x + (float(i2) + 0.5) * CELL
			var z2 := here.position.y + (float(j2) + 0.5) * CELL
			var e2 := out_of[at2] + (ValleyLandscapeBuilder._vnoise(x * 0.9, z2 * 0.9, 7303) - 0.5) * 0.9
			var tuft := NatureDesign.h2(gi, gj, 7305)
			if e2 > 0.2 or e2 > -0.35 and tuft < 0.5 + e2:
				mm[at2] = (Mat.MEADOW << 2) | int(NatureDesign.h2(gi, gj, 7307) * 3.99)
				continue
			var tone := int(ValleyLandscapeBuilder._vnoise(x * 1.7, z2 * 1.7, 7309) * 1.99)
			var side := mid[at2] + (ValleyLandscapeBuilder._vnoise(x * 0.5, z2 * 0.5, 7311) - 0.5) * 0.35
			if ruts[at2] == 1 and absf(side - 0.8) < 0.19:
				tone = 3
			elif side < 0.5:
				tone = 2
			mm[at2] = (Mat.YARD << 2) | tone
	c[1] = mm
	return c


const VERGE_M: int = Mat.VERGE
const DIRT_M: int = Mat.DIRT


## VoxelTerrainField.cells_of for a page: the same rules without Belorgard's hand-drawn places, with the water level
## read per cell, and the page's own ground materials. `pd`: the pads that reach the rectangle (8 numbers each, see
## world_pads), levelled exactly as Belorgard's field levels its own; a road keeps its bed across a pad.
func _cells_gd(ci0: int, cj0: int, nw: int, nh: int, pd: PackedFloat64Array = PackedFloat64Array()) -> Array:
	var w := nw + MARGIN * 2
	var wh := nh + MARGIN * 2
	var hq := PackedInt32Array()
	hq.resize(w * wh)
	var mm := PackedByteArray()
	mm.resize(nw * nh)
	var rr := PackedByteArray()
	rr.resize(nw * nh)
	var terr := terrace.size() >= 5
	for lj in wh:
		var cj := cj0 + lj - MARGIN
		var z := (float(cj) + 0.5) * CELL + z0
		var fz := clampf(z - dz0, 0.0, d_max)
		var iz := int(fz)
		var tz := fz - float(iz)
		var inner_j := lj >= MARGIN and lj < MARGIN + nh
		for li in w:
			var ci := ci0 + li - MARGIN
			var x := (float(ci) + 0.5) * CELL + x0
			var fx := clampf(x - dx0, 0.0, d_max)
			var ix := int(fx)
			var tx := fx - float(ix)
			var r := iz * dg + ix
			var h := lerpf(lerpf(d_h[r], d_h[r + 1], tx), lerpf(d_h[r + dg], d_h[r + dg + 1], tx), tz)
			var road := lerpf(lerpf(d_road[r], d_road[r + 1], tx), lerpf(d_road[r + dg], d_road[r + dg + 1], tx), tz)
			var river := lerpf(lerpf(d_river[r], d_river[r + 1], tx), lerpf(d_river[r + dg], d_river[r + dg + 1], tx), tz)
			var slope := lerpf(lerpf(d_slope[r], d_slope[r + 1], tx), lerpf(d_slope[r + dg], d_slope[r + dg + 1], tx), tz)
			var nr := r + (dg if tz > 0.5 else 0) + (1 if tx > 0.5 else 0)
			var wl: float = d_water[nr]
			var unit := 1
			var on_road := false
			if road < 6.0 and river > 2.0:
				var bed := lerpf(lerpf(d_bed[r], d_bed[r + 1], tx), lerpf(d_bed[r + dg], d_bed[r + dg + 1], tx), tz)
				h = lerpf(bed, h, _sstep(0.9, 6.0, road))
				on_road = road < 0.9
			if not on_road:
				if h < wl - 0.2:
					unit = 2
				elif slope > 1.0:
					unit = 6
				elif slope > 0.42:
					unit = 4
				elif slope > 0.11:
					unit = 2
			var pad_mat := -1
			var padded := false
			var on_pad := false
			for p in range(0, pd.size(), PAD_N):
				# Distance on a 0.5 m lattice, so a pad's rim is square-stepped like everything else.
				var pdx := (floorf(x * 2.0) + 0.5) * 0.5 - pd[p]
				var pdz := (floorf(z * 2.0) + 0.5) * 0.5 - pd[p + 1]
				var dd := 0.0
				var pr := pd[p + 2]
				if pd[p + 5] > 0.0:
					var ox := maxf(absf(pdx) - pd[p + 5], 0.0)
					var oz := maxf(absf(pdz) - pd[p + 6], 0.0)
					dd = sqrt(ox * ox + oz * oz)
					pr = 0.0
				else:
					dd = sqrt(pdx * pdx + pdz * pdz)
				var ap := pd[p + 7]
				if dd < pr + ap and not on_road:
					padded = true
					h = lerpf(pd[p + 3], h, _sstep(pr, pr + ap, dd))
					if dd <= pr:
						on_pad = true
						unit = 1
						if dd <= pr - 0.5 or pr == 0.0:
							pad_mat = int(pd[p + 4])
			# Terrace steps broken up (docs/slice/b1/PLAN_WORLD.md section 5e): a 0.5 m terrace cut on one set of levels
			# runs along its contour as one even band for hundreds of metres. Away from Belorgard's border, in patches some
			# 9 m across with ragged edges, the levels are the odd quarter metres (a half step where two patches meet) or the
			# ground is cut in 0.25 m steps (a ramp, whose risers are turf alone); the step line itself wanders by a noise
			# of a metre or so. Steep ground (1 m steps and more) keeps its levels and only its lines wander: a half step
			# there would be a stair up a slope that is closed to walkers, so the patches keep to slopes under TERRACE_SLOPE. Nothing within TERRACE_NEAR_M of Belorgard, on
			# a road's grade, on a pad or under water changes.
			var half_up := false
			var hc := h                    # the height that is cut into steps
			if terr and (unit == 2 or unit == 4) and not padded and road >= 6.0 and h >= wl - 0.2:
				var bdx := maxf(absf(x) - 256.0, 0.0)
				var bdz := maxf(absf(z) - 256.0, 0.0)
				var tf := _sstep(terrace[0], terrace[1], sqrt(bdx * bdx + bdz * bdz))
				# Hamlet pads and their skirts are cut as they were: pads win (`setup_page` lists them after the five).
				for k in range(5, terrace.size() - 2, 3):
					var qx := x - terrace[k]
					var qz := z - terrace[k + 1]
					if qx * qx + qz * qz < terrace[k + 2] * terrace[k + 2]:
						tf = 0.0
						break
				if tf > 0.0:
					hc = h + (ValleyLandscapeBuilder._vnoise(x * 0.83 + 5.5, z * 0.83 - 2.5, seed_val + 709) - 0.5) * terrace[2] * float(unit) * tf
					if unit == 2 and slope < TERRACE_SLOPE:
						var pp := ValleyLandscapeBuilder._vnoise(x * 0.11 + 17.0, z * 0.11 - 29.0, seed_val + 701) * 0.78 + ValleyLandscapeBuilder._vnoise(x * 0.47 - 3.0, z * 0.47 + 13.0, seed_val + 703) * 0.22
						if pp > 1.0 - terrace[3] * tf:
							unit = 1
						elif pp < terrace[4] * tf:
							half_up = true
			var q := int(round(hc * INV_CELL / float(unit))) * unit
			if half_up:
				q = int(round(hc * 2.0 + 0.5)) * 2 - 1
			hq[lj * w + li] = q
			if inner_j and li >= MARGIN and li < MARGIN + nw:
				var forest := lerpf(lerpf(d_forest[r], d_forest[r + 1], tx), lerpf(d_forest[r + dg], d_forest[r + dg + 1], tx), tz)
				var dry := lerpf(lerpf(d_dry[r], d_dry[r + 1], tx), lerpf(d_dry[r + dg], d_dry[r + dg + 1], tx), tz)
				var rock := lerpf(lerpf(d_rock[r], d_rock[r + 1], tx), lerpf(d_rock[r + dg], d_rock[r + dg + 1], tx), tz)
				var moss := lerpf(lerpf(d_moss[r], d_moss[r + 1], tx), lerpf(d_moss[r + dg], d_moss[r + dg + 1], tx), tz)
				# How the land lies: the ground five metres off, all round, over this one (above 0 a hollow, under 0 a shoulder).
				# The design's own ground, before pads; on a pad and its apron the land is level and nothing breaks through.
				var cv := 0.0 if padded else (_bil(d_h, r + 5, tx, tz) + _bil(d_h, r - 5, tx, tz) + _bil(d_h, r + 5 * dg, tx, tz) + _bil(d_h, r - 5 * dg, tx, tz)) * 0.25 - _bil(d_h, r, tx, tz)
				var mb := _page_material(ci + cell_x, cj + cell_z, x, z, h, road, river, 0.0 if padded else slope, unit, d_kind[nr], d_hw[nr], wl, forest, dry, 0.0 if padded else rock, moss, cv)
				if pad_mat >= 0 and road > 0.4:
					var paved := pad_mat == Mat.COBBLE or pad_mat == Mat.COBBLE_Z or pad_mat == Mat.FLAG or pad_mat == Mat.KERB
					mb = pad_mat * 4 + (0 if paved else (mb & 3))
				mm[(lj - MARGIN) * nw + (li - MARGIN)] = mb
				if road < 1.5 and river > 2.0 and not padded:
					rr[(lj - MARGIN) * nw + (li - MARGIN)] = LIES_WAY
				elif (river > 2.0 or (river > 0.6 and h > wl + 1.4)) and not on_pad:
					rr[(lj - MARGIN) * nw + (li - MARGIN)] = bend_flag(mb >> 2)
	# Neighbour passes (Jacobi, so the result does not depend on which tile computes a cell).
	for _pass in MARGIN - 1:
		var src := hq.duplicate()
		for lj in range(1, wh - 1):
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
	out.resize(nw * nh)
	for j in nh:
		var srow := (j + MARGIN) * w + MARGIN
		var drow := j * nw
		for i in nw:
			out[drow + i] = hq[srow + i]
	return [out, mm, rr]


func _bil(a: PackedFloat32Array, r: int, tx: float, tz: float) -> float:
	return lerpf(lerpf(a[r], a[r + 1], tx), lerpf(a[r + dg], a[r + dg + 1], tx), tz)


## A page cell's material and shade. Roads, banks and beds as Belorgard's. The open ground's cover follows the land: bare rock
## where it is steep and on the shoulders of rocky country, a skirt of scree round it, lush grass and moss in hollows and by
## water, dry turf on slopes and shoulders, woodland floor under the woods. `cv`: how far the ground round about lies over this
## (m). Every edge is broken by the same three noises, down to tufts of half a metre, so two covers mix where they meet. (It was
## one round noise patch a cover: with the steps gone, a hillside wore camouflage.)
func _page_material(ci: int, cj: int, x: float, z: float, h: float, road: float, river: float, slope: float, unit: int, kind: int, hw: float, wl: float, forest: float, dry: float, rock: float, moss: float, cv: float) -> int:
	var s := seed_val
	var drift := ValleyLandscapeBuilder._vnoise(x * 0.035 + 11.0, z * 0.035 - 5.0, s + 401)
	var blob := ValleyLandscapeBuilder._vnoise(float(ci >> 1) * 0.0775 + 3.0, float(cj >> 1) * 0.0775 - 7.0, s + 77)
	var pr := blob * 0.7 + drift * 0.3
	var shade := clampi(int((pr - 0.2) * 6.6), 0, 3)
	var mat := Mat.MEADOW
	var wet := river > 0.5 and h < wl + 0.1
	# The shore's sand and the road's verge end in bays and tongues, a metre in one place and three in another, never along a
	# ruled line. Colour only: what was rock stays rock and what was not does not become it, for rock moves the bend (bend_flag).
	var sandy := false
	var verge := false
	var fr := 0.5
	var ff := 0.0
	if river > 0.5 and ((river < 4.0 and h < wl + 1.3) or (road >= 0.0 and road < 1.7)):
		fr = ValleyLandscapeBuilder._vnoise(x * 0.33 + 2.0, z * 0.33 - 9.0, s + 61)
		ff = ValleyLandscapeBuilder._vnoise(x * 1.3 + 4.0, z * 1.3 - 7.0, s + 911) - 0.5
		sandy = river < 1.0 + 2.6 * fr + 0.7 * ff and h < wl + 0.2 + 0.9 * fr + 0.3 * ff
		verge = road < 0.3 + 1.1 * fr + 0.5 * ff and unit < 4 and slope <= 0.95
	var by_shore := river < 2.5 and h < wl + 0.6
	var by_road := road < 0.9 and river > 0.5 and unit < 4 and slope <= 0.95
	if not ragged:                        # the ruled lines of a journey begun before ground 4
		sandy = by_shore
		verge = by_road
		ff = 0.0
	if river <= 0.5 and h < wl + 0.05:
		mat = Mat.SILT if h < wl - 1.1 else Mat.GRAVEL
		shade = 1 + (shade >> 1)
	elif road < 0.0 and river > 0.5:
		var lat := road + hw
		var edge := ValleyLandscapeBuilder._vnoise(x * 0.33 + 2.0, z * 0.33 - 9.0, s + 61)
		if kind == 1:
			var worn := ValleyLandscapeBuilder._vnoise(x * 0.11, z * 0.11, s + 909)
			var fray := ValleyLandscapeBuilder._vnoise(x * 1.3 + 4.0, z * 1.3 - 7.0, s + 911)
			var way := lat + (ValleyLandscapeBuilder._vnoise(x * 0.16 - 2.0, z * 0.16 + 5.0, s + 913) - 0.5) * 0.7 + (fray - 0.5) * 0.55
			if road > -0.05 - 1.1 * edge * edge - 0.9 * fray * fray:
				mat = Mat.VERGE                               # the grass eats into the road, never along a line
			elif absf(way - 1.0) < 0.14 + 0.18 * worn:
				mat = Mat.RUT                                 # ruts wander, widen and thin out
			elif way < 0.30 + 0.5 * fray and worn > 0.30 and fray > 0.30:
				mat = Mat.VERGE                               # tufts on the crown between them
			else:
				mat = Mat.DIRT
				shade = 1 + (shade >> 1)
		else:
			if road > -0.5 - 0.6 * edge:
				mat = Mat.VERGE
			elif lat < 0.75 and edge < 0.34:
				mat = Mat.RUT
			else:
				mat = Mat.DIRT
				shade = 1 + (shade >> 1)
	elif wet or (sandy and by_shore) or (river <= 0.5 and h < wl + 0.6):
		mat = Mat.SAND if (h > wl + 0.3 + 0.5 * ff or blob > 0.5) else Mat.GRAVEL
		shade = 1 + (shade >> 1)
	elif dry > 1.0 and road >= 0.0 and dry - 1.0 > 0.15 + 0.7 * ValleyLandscapeBuilder._vnoise(x * 0.19 + 2.5, z * 0.19 - 7.5, s + 625) + (_h2(ci, cj, s + 627) - 0.5) * 0.2:
		mat = Mat.SAND                                    # a beach (RegionDesign._height): turf comes into its sand in tongues and tufts
	elif verge and by_road and not by_shore:
		mat = Mat.VERGE
	else:
		var hol := clampf(cv / 0.35, -1.0, 1.0)
		var sh := -hol if hol < 0.0 else 0.0
		var hw2 := hol if hol > 0.0 else 0.0
		var nw := 1.0 - _sstep(3.0, 14.0, river) if river < 14.0 and h < wl + 4.0 else 0.0
		var e := (ValleyLandscapeBuilder._vnoise(x * 0.9 + 1.5, z * 0.9 - 4.5, s + 601) - 0.5) * 0.24 + (ValleyLandscapeBuilder._vnoise(x * 0.23 - 6.0, z * 0.23 + 2.0, s + 603) - 0.5) * 0.36 + (_h2(ci >> 1, cj >> 1, s + 607) - 0.5) * 0.12
		if slope > 0.5:
			# On a bank the map's noise runs down it in stripes: there its beds answer, level and uneven.
			e += (ValleyLandscapeBuilder._vnoise(h * 1.3 + x * 0.25, z * 0.25 - 8.0, s + 621) - 0.5) * 0.7 * _sstep(0.5, 1.1, slope)
		shade = clampi(int((pr + e * 0.25 - 0.2) * 6.6), 0, 3)     # the tones melt into each other as the covers do
		var bare := _sstep(0.35, 0.95, slope) * 0.95 + rock * 0.55 + sh * (0.12 + rock * 0.3) - hw2 * 0.45 + e
		var moist := hw2 * 0.55 + nw * 0.6 + (drift - 0.5) * 0.55 - dry * 0.25 - slope * 0.3 + e
		var parched := sh * 0.45 + slope * 0.6 + dry * 0.42 - (drift - 0.5) * 0.7 - hw2 * 0.4 - nw * 0.5 + e
		if unit >= 6:
			mat = Mat.ROCK
		elif slope > 1.0 + e * 0.8 or bare > 0.62:
			# Rock breaks in ledges along its own beds, uneven, with scree, earth and grass lying on the treads between.
			var warp := (ValleyLandscapeBuilder._vnoise(x * 0.07 + 4.0, z * 0.07 - 6.0, s + 615) - 0.5) * 5.0
			var ledge := ValleyLandscapeBuilder._vnoise(h * 0.85 + warp, 7.5, s + 617) * 0.6 + ValleyLandscapeBuilder._vnoise(x * 0.31, z * 0.31, s + 619) * 0.4
			var hold := 0.50 + 0.28 * _sstep(0.9, 1.9, slope) + rock * 0.12
			if ledge < hold:
				mat = Mat.ROCK
			elif ledge < hold + 0.05:
				mat = Mat.SCREE
		elif bare > 0.52:
			mat = Mat.SCREE
		if mat == Mat.ROCK and (by_shore or by_road):
			mat = Mat.SCREE
		elif mat != Mat.ROCK and (sandy or verge):
			return (int(Mat.SAND) if sandy else int(Mat.VERGE)) * 4 + (1 + (shade >> 1) if sandy else shade)
		if mat == Mat.ROCK or mat == Mat.SCREE:
			# Its greys lie in beds, one over the other, never in squares.
			var bed := h * 0.31 + (ValleyLandscapeBuilder._vnoise(x * 0.021 + 7.0, z * 0.021 - 3.0, s + 611) - 0.5) * 4.0 + e * 0.6
			return mat * 4 + mini(1 + int(ValleyLandscapeBuilder._vnoise(bed, 3.5, s + 613) * 2.99), 3)
		var blotch := ValleyLandscapeBuilder._vnoise(x * 0.07 - 3.0, z * 0.07 + 8.0, s + 517)
		if moss > 0.02 and moss * 0.55 + moist * 0.5 > 0.5:
			mat = Mat.MOSS
		# Needles and litter lie where the wood stands level: on a cut bank they slide off, and grass and earth hold it. The
		# edge between the two frays by a cell or two, so that no patch lies on a slope like a cut cloth.
		elif forest * (1.0 - 0.7 * _sstep(0.35, 0.9, slope)) + e * 0.7 + (_h2(ci, cj, s + 623) - 0.5) * 0.09 > 0.3 + blotch * 0.45:
			mat = Mat.FOREST
		elif moist > 0.26:
			mat = Mat.LUSH
		elif parched > 0.3:
			mat = Mat.DRY
	return mat * 4 + shade
