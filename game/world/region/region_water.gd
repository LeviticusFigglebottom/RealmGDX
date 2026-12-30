extends RefCounted
## The river on a region page, on the 0.5 m lattice as Belorgard's water is, its level read from the page
## (RegionPageField.d_water). That level goes down in steps of 0.25 m, which the bed and the banks are cut to; the surface goes
## down evenly between them (RegionDesign.river_fall) and breaks where it is steep: each step used to stand in the river as a
## pale bar from bank to bank. A fall is still a fall. The mesh itself is WaterSurface's. Water is drawn only where the ground lies under the local level, so it
## never stands above its banks; its bed is carved 2 m and more below it, so it never floats.
## Use: const RegionWater := preload("res://world/region/region_water.gd").

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const DRY := -1000.0
const L := 128                         # lattice cells per tile side
const G := WaterSurface.G              # the ring of neighbours the mesh reads
const RISE_M := WaterSurface.RISE_M    # a flood stands this far over the river as drawn; the banks are 0.55 m and more over it
const RISES_IN := 12.0                 # from the river's edge out: where the river has a level at all (RegionDesign.water_at)
const EVEN_M := 60.0                   # over so far outside Belorgard the rise and the pull come in: its own river keeps its level


## The share of the river's rise and quickening the water at (x, z) takes, 0..1: all of it in the open country's river, none
## in a lake, a pool or a mire, and none in Belorgard. The one answer for the drawn water (COLOR.b) and for whoever stands in it.
static func share(x: float, z: float, d: RegionDesign) -> float:
	var out := maxf(absf(x), absf(z)) - RegionDesign.HALF_B
	if out <= 0.0:
		return 0.0
	var o := PackedFloat64Array()
	o.resize(RegionDesign.O_N)
	d._river(x, z, o)
	return smoothstep(0.0, EVEN_M, out) if o[RegionDesign.O_EDGE] < RISES_IN else 0.0


## The height of the water at (x, z) whose cells are cut to the level `w` (DRY stays DRY): the one answer for the mesh's
## corners and for whoever swims, wades, floats, drinks or freezes there (RegionPager.water_y, reach_water_y).
static func level(d: RegionDesign, x: float, z: float, w: float) -> float:
	return d.river_fall(x, z, w) if w > -999.0 and is_instance_valid(d) else w


## `level` as the sheet has it at a point within its half metre: between the cell's corners, over the two triangles WaterSurface.mesh lays
## there. Where the stream bends sharply over a riffle that is a hand off the level asked for at the point itself.
static func drawn(d: RegionDesign, x: float, z: float, w: float) -> float:
	if w < -999.0 or not is_instance_valid(d):
		return w
	var x0 := floorf(x * 2.0) * 0.5
	var z0 := floorf(z * 2.0) * 0.5
	var u := (x - x0) * 2.0
	var v := (z - z0) * 2.0
	var a := d.river_fall(x0, z0, w)
	var c := d.river_fall(x0 + 0.5, z0 + 0.5, w)
	if u > v:
		var b := d.river_fall(x0 + 0.5, z0, w)
		return a + (b - a) * u + (c - b) * v
	var e := d.river_fall(x0, z0 + 0.5, w)
	return a + (c - e) * u + (e - a) * v


## Water top (m) of lattice cell (li, lj) of the page (terrain cells 2li..2li+1), or DRY.
static func top(f: RegionPageField, li: int, lj: int) -> float:
	var x := (float(li) + 0.5) * 0.5 + f.x0
	var z := (float(lj) + 0.5) * 0.5 + f.z0
	var w := level(f.landscape as RegionDesign, x, z, f.water_at(x, z))
	if w < -999.0:
		return DRY
	var lo := 1 << 30
	for dj in 2:
		for di in 2:
			lo = mini(lo, f.cell_h(li * 2 + di, lj * 2 + dj))
	return w if float(lo) * 0.25 < w - 0.1 else DRY


## The level of a lattice cell that is dry as drawn and that a flood covers, or DRY.
static func brim(f: RegionPageField, li: int, lj: int, d: RegionDesign) -> float:
	var x := (float(li) + 0.5) * 0.5 + f.x0
	var z := (float(lj) + 0.5) * 0.5 + f.z0
	var w := level(d, x, z, f.water_at(x, z))
	if w < -999.0:
		return DRY
	var lo := 1 << 30
	for dj in 2:
		for di in 2:
			lo = mini(lo, f.cell_h(li * 2 + di, lj * 2 + dj))
	var y := float(lo) * 0.25
	if y < w - 0.1 or y >= w + RISE_M:
		return DRY
	return w if y < w + RISE_M * share(x, z, d) else DRY


## Mesh arrays of the water over tile `t`, or [] when the tile is dry.
static func tile(f: RegionPageField, t: int, flow: WaterFlow = null) -> Array:
	var ti := t % F.TILES
	var tj := t / F.TILES
	# A tile with no river node near it is skipped without looking at its cells.
	var any_node := false
	var n0 := RegionPageField.DESIGN_APRON
	for j in range(tj * 64 + n0, tj * 64 + n0 + 65, 4):
		for i in range(ti * 64 + n0, ti * 64 + n0 + 65, 4):
			if f.d_water[j * f.dg + i] > -999.0:
				any_node = true
				break
		if any_node:
			break
	if not any_node:
		return []
	var side := L + G * 2
	var tops := PackedFloat32Array()
	tops.resize(side * side)
	var any := false
	for j in side:
		for i in side:
			var w := top(f, ti * L + i - G, tj * L + j - G)
			tops[j * side + i] = w
			if w > -999.0 and i >= G and j >= G and i < G + L and j < G + L:
				any = true
	if not any:
		return []
	var d: RegionDesign = f.landscape as RegionDesign
	if not is_instance_valid(d):
		return WaterSurface.mesh(f, tops, ti * L, tj * L, L, L, flow)
	var up := PackedFloat32Array()
	up.resize(side * side)
	for j in side:
		for i in side:
			up[j * side + i] = brim(f, ti * L + i - G, tj * L + j - G, d) if tops[j * side + i] < -999.0 else DRY
	return WaterSurface.mesh(f, tops, ti * L, tj * L, L, L, flow, Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), share.bind(d), up, func(x: float, z: float, w: float) -> float: return level(d, x, z, w))


## The region's water in Belorgard's own upper channel (RegionDesign.bel_reach: from its border down to where its
## own water begins), as mesh arrays, or [] when there is none. `f` is Belorgard's field: read, never changed. A
## lattice cell is wet where it lies within 3 m of the river's edge (Belorgard's own rule for its upper water) and
## its ground is under the reach's level there.
static func reach(d: RegionDesign, f: VoxelTerrainField, flow: WaterFlow = null) -> Array:
	if d.bel_reach.is_empty():
		return []
	var r: Rect2 = d.bel_reach["rect"]
	var li0 := int(floor((r.position.x - f.x0) * 2.0))
	var lj0 := int(floor((r.position.y - f.z0) * 2.0))
	var lw := int(ceil(r.size.x * 2.0))
	var lh := int(ceil(r.size.y * 2.0))
	var side := lw + G * 2
	var tops := PackedFloat32Array()
	tops.resize(side * (lh + G * 2))
	var any := false
	for j in lh + G * 2:
		for i in side:
			# Past Belorgard's border the river runs on: its last cells stand for it, or the border would be a bank, dark and foaming.
			tops[j * side + i] = reach_top(d, f, clampi(li0 + i - G, 0, F.N / 2 - 1), clampi(lj0 + j - G, 0, F.N / 2 - 1), true)
			if tops[j * side + i] > -999.0:
				any = true
	if not any:
		return []
	# Belorgard's own water goes on below it (VoxelOverworld._water_task): known here, drawn there.
	var skip := func(z: float, _w: float) -> bool: return f.land_rev >= F.SPRAY_REV and z >= VoxelOverworld.UPPER_FOOT_Z
	var bare := func(x: float, z: float) -> bool: return VoxelOverworld.cliff_bare(f, x, z)
	# Where the two waters meet both are as white (VoxelOverworld._water_task, RUN_OUT_M): the foam was cut there in a straight line.
	var churn := func(_x: float, z: float, _w: float) -> float: return 0.62 * smoothstep(-6.0, 0.0, z - VoxelOverworld.UPPER_FOOT_Z) if f.land_rev >= F.SPRAY_REV else 0.0
	return WaterSurface.mesh(f, tops, li0, lj0, lw, lh, flow, churn, skip, bare, Callable(), Callable(), Callable(), Callable(), PackedFloat32Array(),
			func(x: float, z: float, w: float) -> float: return level(d, x, z, w))


## Water top (m) of lattice cell (li, lj) of Belorgard's field in the reach, or DRY. `beyond`: past its foot the level of the water it runs into.
static func reach_top(d: RegionDesign, f: VoxelTerrainField, li: int, lj: int, beyond := false) -> float:
	if li < 0 or lj < 0 or li >= F.N / 2 or lj >= F.N / 2:
		return DRY
	var x := (float(li) + 0.5) * 0.5 + f.x0
	var z := (float(lj) + 0.5) * 0.5 + f.z0
	if f.river_edge_at(x, z) >= VoxelOverworld.upper_reach(f) or VoxelOverworld.lip_rock(x, z):
		return DRY
	var past := beyond and f.land_rev >= F.SPRAY_REV and z >= VoxelOverworld.UPPER_FOOT_Z and z < VoxelOverworld.FALLS_TOP_Z
	var w := VoxelOverworld.UPPER_WATER_Y if past else level(d, x, z, d.bel_reach_level(x, z))
	if w < -999.0:
		return DRY
	var lo := 1 << 30
	for dj in 2:
		for di in 2:
			lo = mini(lo, f.cell_h(li * 2 + di, lj * 2 + dj))
	return w if float(lo) * 0.25 < w - 0.1 or VoxelOverworld.runs_out(f, li, lj, w) else DRY


## The current of the country's river (RegionDesign: its points, half widths and surface); lakes and pools lie still.
static func flow_of(d: RegionDesign) -> WaterFlow:
	var pts := PackedVector2Array()
	var hw := PackedFloat32Array()
	for i in d._rx.size():
		pts.append(Vector2(d._rx[i], d._rz[i]))
		hw.append(d._rw[i])
	if d._rs.size() > 1 and d._rs[0] < d._rs[d._rs.size() - 1]:
		pts.reverse()
		hw.reverse()
	return WaterFlow.of_river(pts, hw, 1.15, 7.0)
