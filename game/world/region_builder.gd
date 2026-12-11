class_name RegionBuilder
extends SliceBuilder
## The slice tile grown into a 48 x 44 m region. The original tile (0..320 on x and z) is generated
## exactly as before and sits in the north-west corner; everything new lies east and south of it:
##
##   north   pine plateau, standing stones, a stream that falls off the cliff
##   east    dense mixed forest (oak, birch, pine, snags) with a lumber clearing
##   south   farm fields with a well, cart and haystacks
##   s-east  a lake: beach, rocky and reedy shores, a dock with a rowboat, an island
##
## Roads link the cottage to the dock, the farm and a stone bridge over the stream.

const RX := 768
const RZ := 704
const RY := 256
const CORE := 320                                  # the original tile's extent
const LAKE_C := Vector2(500, 552)
const LAKE_R := Vector2(190, 112)
const ISLAND := Vector3(586, 596, 22)              # x, z, radius
const STREAM := [Vector2(618, 4), Vector2(614, 48), Vector2(607, 92), Vector2(602, 132), Vector2(620, 192),
	Vector2(604, 252), Vector2(574, 312), Vector2(556, 372), Vector2(562, 428), Vector2(568, 468)]
const FALL_X := 606.0                              # the cliff is sheer around the waterfall
const ROADS := [
	[Vector2(321, 232), Vector2(362, 238), Vector2(410, 252), Vector2(468, 278), Vector2(520, 298), Vector2(574, 318), Vector2(640, 336), Vector2(767, 352)],
	[Vector2(468, 278), Vector2(474, 340), Vector2(480, 400), Vector2(482, 436)],
	[Vector2(362, 238), Vector2(350, 300), Vector2(330, 350), Vector2(262, 366)],
]
const FARM := Rect2i(60, 356, 190, 92)
const CLEARING := Vector3(420, 172, 34)
const STONES := Vector3(690, 40, 22)
const DOCK_ZONE := Rect2i(440, 380, 100, 130)
## v2 (docs/SCALE.md F1-F3): footpaths through the forest. A trail is a 2 m wide earth path inside a
## 2.5 m clear corridor (no trunk, log or boulder), so the player can walk the wood; off the trails the
## trees keep a capsule-width gap and the undergrowth (leafy, walk-through) keeps the wood dense.
const TRAILS := [
	[Vector2(468, 278), Vector2(462, 246), Vector2(458, 214), Vector2(456, 190)],            # road to the clearing (east of the tent)
	[Vector2(456, 190), Vector2(490, 180), Vector2(530, 214), Vector2(542, 256), Vector2(530, 296)],  # clearing loop back to the road
	[Vector2(640, 336), Vector2(676, 372), Vector2(704, 420), Vector2(712, 470), Vector2(700, 520)],  # east wood to the lake
]
const TRAIL_CLEAR := 16.0                          # trunk centres stay this far from a trail's centre line
const TREE_GAP := 17.0                             # v2: least distance between two trunk centres off the trails
## v2: each species' trunk radius at body height (with an oak's root flare, a pine's base); two trunks
## stand at least r1 + r2 + PASS apart (PASS = the capsule's 9 and a voxel each side), never under TREE_GAP.
const TRUNK_R := {oak = 7.0, birch = 3.0, pine = 3.5, dead = 4.0}
const PASS := 11.0
const WALL_STEP := 4                               # v2: a ground step taller than this is a wall (the rig's step-up)
## v2: extra clearance from a terrain wall: by a drop or a rise of a storey or more the capsule cannot stand
## within its radius of the edge (the harness's feasibility rule), so the walkable line starts ~5 out.
const WALL_MARGIN := 5.0

var water := PackedFloat32Array()                  # liquid surface height per column (voxels), -1 = none
var farm_h := 0
var stones_h := 0
var stream_pts: Array[Vector2] = []                # stream centre line, 1 voxel apart
var stream_lvl := PackedInt32Array()               # water level (voxels) at each centre point
var sdist := PackedFloat32Array()                  # per column: distance to the stream centre
var slevel := PackedInt32Array()                   # per column: level of the nearest stream point
var swidth := PackedFloat32Array()                 # per column: channel half-width there
var flora: Flora
var v2 := false                                    # docs/SCALE.md: walkable forest (the reference region is v1)
var trails: Array = []                             # v2: each trail as a dense list of Vector2i points
var _struct_boxes: Array[Rect2i] = []              # RegionStructures' footprints (v2 trees keep clear of what stands in them)


func _init() -> void:
	nx = RX
	nz = RZ
	ny = RY
	paths = PATHS + ROADS


func build() -> void:
	farm_h = roundi(base_h(FARM.get_center().x, FARM.get_center().y))
	stones_h = roundi(base_h(STONES.x, STONES.y) + cliff_h(STONES.x, STONES.y))
	_trace_stream()
	if v2:
		paths = PATHS + ROADS + TRAILS
		for tl: Array in TRAILS:
			var pts: Array[Vector2i] = []
			for i in tl.size() - 1:
				var a: Vector2 = tl[i]
				var b: Vector2 = tl[i + 1]
				var n := ceili(a.distance_to(b))
				for k in n:
					pts.append(Vector2i(a.lerp(b, float(k) / n).round()))
			pts.append(Vector2i(tl[-1]))
			trails.append(pts)
	super.build()                                   # tile + region terrain, cottage, camp, meadow grass
	flora = Flora.new(volume, pal)
	var st := RegionStructures.new(self)
	st.build()
	_struct_boxes = st.solid_boxes
	_forest()
	_shore()
	_water_levels(st.dry_cells)


# ---------- shape ----------

static func lake_d(x: float, z: float) -> float:
	var q := Vector2((x - LAKE_C.x) / LAKE_R.x, (z - LAKE_C.y) / LAKE_R.y)
	return q.length() + 0.22 * (VoxelVolume.fbm(x / 70.0, z / 70.0, 71) - 0.45)


static func in_core(x: float, z: float, margin := 0.0) -> bool:
	return x < CORE + margin and z < CORE + margin


func height(x: float, z: float) -> float:
	if in_core(x, z):
		return raw_h(x, z)  # the original tile stays exactly as it was
	var sharp := lerpf(1.0, 0.1, sstep(46.0, 12.0, absf(x - FALL_X)))
	var h := base_h(x, z) + cliff_h(x, z, sharp) - 30.0 * sstep(62.0, 14.0, _pond_dist(x, z))
	var ld := lake_d(x, z)
	if ld < 1.4:
		var bottom := WL - 9.0 - 10.0 * sstep(0.95, 0.55, ld) - 13.0 * sstep(0.7, 0.2, ld)  # shelving shore, 2 m middle (volume floor)
		h = lerpf(h, bottom, sstep(1.34, 0.86, ld))
	var di := Vector2(x - ISLAND.x, z - ISLAND.y).length() / ISLAND.z
	if di < 1.7:
		h = maxf(h, WL + 6.0 - 13.0 * di * di + 3.0 * vnoise(x / 9.0, z / 9.0, 5))
	var fd := Vector2(maxf(maxf(FARM.position.x - x, 0.0), x - FARM.end.x), maxf(maxf(FARM.position.y - z, 0.0), z - FARM.end.y)).length()
	h += (farm_h - h) * (1.0 - sstep(0.0, 26.0, fd))
	h += (stones_h - h) * (1.0 - sstep(STONES.z + 4.0, STONES.z + 16.0, Vector2(x, z).distance_to(Vector2(STONES.x, STONES.y))))
	return h


func _final_height(x: int, z: int, h: float) -> float:
	var i := z * nx + x
	var d := sdist[i]
	var w := swidth[i]
	if d > w + 14.0:
		return h
	var lvl := float(slevel[i])
	var carved := (lvl - 3.0 - 2.0 * (1.0 - d / w)) if d < w else (lvl - 1.0 + (d - w) * 1.1)
	return minf(h, carved)


## Walks the stream from its spring to the lake. The water level only ever falls; it holds flat in
## pools and drops in steps, so the sheer cliff makes one tall waterfall.
func _trace_stream() -> void:
	stream_pts.clear()
	for i in STREAM.size() - 1:
		var a: Vector2 = STREAM[i]
		var b: Vector2 = STREAM[i + 1]
		var n := int(a.distance_to(b))
		for k in n:
			stream_pts.append(a.lerp(b, float(k) / n))
	stream_lvl.resize(stream_pts.size())
	var lvl := 1e9
	for i in stream_pts.size():
		var p := stream_pts[i]
		lvl = minf(lvl, height(p.x, p.y) - 3.0)
		stream_lvl[i] = maxi(WL, floori(lvl / 3.0) * 3)
	var total := nx * nz
	sdist.resize(total)
	slevel.resize(total)
	swidth.resize(total)
	sdist.fill(1e9)
	for i in stream_pts.size():
		var p := stream_pts[i]
		var w := 5.0 + 5.0 * sstep(0.7, 1.0, float(i) / stream_pts.size())
		var r := int(w + 15.0)
		for oz in range(-r, r + 1):
			var z := int(p.y) + oz
			if z < 0 or z >= nz:
				continue
			for ox in range(-r, r + 1):
				var x := int(p.x) + ox
				if x < 0 or x >= nx:
					continue
				var d := Vector2(x + 0.5, z + 0.5).distance_to(p)
				var c := z * nx + x
				if d < sdist[c]:
					sdist[c] = d
					slevel[c] = stream_lvl[i]
					swidth[c] = w
	# Waterfall: the biggest single drop along the stream.
	var best := 1
	for i in range(1, stream_lvl.size()):
		if stream_lvl[i - 1] - stream_lvl[i] > stream_lvl[best - 1] - stream_lvl[best]:
			best = i
	var top := stream_pts[best - 1]
	anchors[&"fall_top"] = Vector3i(int(top.x), stream_lvl[best - 1], int(top.y))
	var low := stream_pts[mini(best + 3, stream_pts.size() - 1)]
	anchors[&"fall_base"] = Vector3i(int(low.x), stream_lvl[best], int(low.y))


# ---------- surface ----------

## 0..1: how much a column belongs to the forest (also used for the forest-floor material).
func forest(x: float, z: float) -> float:
	var f := maxf(sstep(338.0, 380.0, x), sstep(470.0, 520.0, z))
	if f <= 0.0:
		return 0.0
	f *= 0.75 + 0.5 * VoxelVolume.fbm(x / 46.0, z / 46.0, 81)
	f *= sstep(1.1, 1.36, lake_d(x, z))
	f *= sstep(0.0, 18.0, Vector2(x, z).distance_to(Vector2(ISLAND.x, ISLAND.y)) - ISLAND.z * 1.4) if lake_d(x, z) < 1.6 else 1.0
	var i := clampi(int(z), 0, nz - 1) * nx + clampi(int(x), 0, nx - 1)
	f *= sstep(swidth[i] + 4.0, swidth[i] + 14.0, sdist[i])
	f *= sstep(5.0, 13.0, dist_path(x, z))
	f *= sstep(CLEARING.z - 4.0, CLEARING.z + 10.0, Vector2(x, z).distance_to(Vector2(CLEARING.x, CLEARING.y)))
	var fb: Vector3i = anchors[&"fall_base"]
	f *= sstep(26.0, 44.0, Vector2(x, z).distance_to(Vector2(fb.x, fb.z)))  # glade at the plunge pool
	f *= sstep(STONES.z + 6.0, STONES.z + 18.0, Vector2(x, z).distance_to(Vector2(STONES.x, STONES.y)))
	if Rect2(DOCK_ZONE).grow(10).has_point(Vector2(x, z)) or Rect2(FARM).grow(22).has_point(Vector2(x, z)):
		return 0.0
	return clampf(f, 0.0, 1.0)


func _material(x: int, z: int, h: int, slope: int, dp: float) -> int:
	if in_core(x, z):
		return super(x, z, h, slope, dp)
	var i := z * nx + x
	if sdist[i] < swidth[i] + 1.5 and h < slevel[i]:
		return 6                                     # pebbly stream bed
	if slope >= 5:
		return 4
	var ld := lake_d(x, z)
	var isle := Vector2(x, z).distance_to(Vector2(ISLAND.x, ISLAND.y)) < ISLAND.z * 1.25
	if (ld < 1.24 or isle) and h <= WL + 4:
		if h < WL - 1:
			return 8                                 # lake bed
		if isle:
			return 9
		if z < LAKE_C.y - LAKE_R.y * 0.4 and absf(x - 485.0) < 120.0:
			return 9                                 # the beach below the dock
		if x < LAKE_C.x - 70.0:
			return 2                                 # reedy west shore
		return 6                                     # pebble shore
	if slope >= 3:
		return 3
	if dp < 4.2:
		return 1
	if Rect2i(FARM).grow(-3).has_point(Vector2i(x, z)):
		return 7
	if forest(x, z) > 0.42:
		return 5
	return 0


func _surface_voxel(m: int, x: int, y: int, z: int) -> int:
	match m:
		5: return pal.ppick(&"litter", x, y, z, 6.0)
		6: return pal.pick(&"pebble", x, y, z)
		7: return pal.pick(&"soil", x, y, z) if posmod(z - FARM.position.y, 5) < 3 else pal.groups[&"soil"][1]
		8: return pal.ppick(&"mud", x, y, z, 5.0)
		9: return pal.ppick(&"sand", x, y, z, 6.0)
	return super(m, x, y, z)


func _subsurface_voxel(m: int, x: int, y: int, z: int) -> int:
	if m == 6 or m == 8 or m == 9:
		return pal.pick(&"sand", x, y, z)
	return super(m, x, y, z)


# ---------- life ----------

func _forest() -> void:
	# Forest floor first (ferns, mushrooms, saplings, rocks), so trunks and logs land on top of it.
	# A fern's fronds reach up to 6 rows away and a row tests its own columns for what is already there,
	# so the order rows run in decides the forest floor. The reference ran every row at once on
	# WorkerThreadPool and its ferns raced (a different floor each build; docs/M0_PERF.md). Here rows run
	# in ascending z, one after another: deterministic, and the order the reference's pool *mostly* takes
	# (its workers claim rows in ascending order), so this floor sits inside the reference's own
	# run-to-run spread (tools/region_race.gd measures that; ~0.6 s slower than the racing pass).
	var row := func(z: int) -> void:
		for x in nx:
			var i := z * nx + x
			if mat[i] != 5:
				continue
			var h := ground[i]
			if volume.get_voxel(x, h + 1, z) != 0:
				continue
			var r := vhash(x, 51, z)
			if r < 0.022 * (0.4 + vnoise(x / 20.0, z / 20.0, 52)):
				flora.fern(x, h, z, x * 7 + z * 13)
			elif r > 0.985:
				var g: Array = pal.groups[&"tuft"]
				volume.set_voxel(x, h + 1, z, g[0])
				if r > 0.993:
					volume.set_voxel(x, h + 2, z, g[1])
	for z in nz:
		row.call(z)

	var cell := 21
	var count := 0
	var trunks: Array[Vector2] = []
	var trunk_r: Array[float] = []
	flora.v2 = v2
	# v2: terrain walls, columns with a neighbour more than a step higher or lower (the plateau's scarp,
	# a stream bank, a ramp's sides). A trunk keeps PASS clear of them as it does of another trunk: a
	# trunk standing by a scarp closed the only walkable line along it (WALKABILITY.md: two sampled
	# routes failed with the trees in and passed with them removed).
	var wall := PackedByteArray()
	if v2:
		wall.resize(nx * nz)
		for z in range(0, nz - 1):
			for x in range(0, nx - 1):
				var i := z * nx + x
				if absi(ground[i] - ground[i + 1]) > WALL_STEP or absi(ground[i] - ground[i + nx]) > WALL_STEP:
					wall[i] = 1
					wall[i + 1] = 1
					wall[i + nx] = 1
	# v2: what the structures put in a body's way (a column with something solid between a step and head
	# height over the ground: the lumber camp's log pile, its chopping block and stumps, the signpost). A
	# trunk keeps PASS clear of it as of another trunk (an oak stood 1.6 from the log pile and a birch 7.0:
	# the two trunk pairs under the capsule in 0.2's region report, SCALE.md T1).
	var obst := PackedByteArray()
	if v2:
		obst.resize(nx * nz)
		var sol := PackedByteArray()
		sol.resize(256)
		var ent: Array = pal.get("_entries")
		for i in range(1, mini(256, ent.size())):
			sol[i] = 1 if float(ent[i][1]) <= 0.0 else 0
		for bb: Rect2i in _struct_boxes:
			var b := bb.intersection(Rect2i(0, 0, nx, nz))
			for z in range(b.position.y, b.end.y):
				for x in range(b.position.x, b.end.x):
					var g := gh(x, z)
					for y in range(g + 1 + WALL_STEP, g + 27):
						if sol[volume.get_voxel(x, y, z)] == 1:
							obst[z * nx + x] = 1
							break
	for cz in range(0, nz, cell):
		for cx in range(0, nx, cell):
			var s := cx * 92821 + cz * 68917
			var x := cx + int(Flora.rnd(s, 1) * cell)
			var z := cz + int(Flora.rnd(s, 2) * cell)
			if x >= nx or z >= nz:
				continue
			var f := forest(x, z)
			if f <= 0.05 or Flora.rnd(s, 3) > f * 1.05:
				continue
			var y := gh(x, z)
			if mat[z * nx + x] == 4 or y <= WL:
				continue
			var plateau := cliff_h(x, z) > 20.0
			var k := Flora.rnd(s, 4)
			var lakeside := lake_d(x, z) < 1.55
			var kind := &"dead"
			if plateau:
				kind = &"pine" if k < 0.72 else (&"birch" if k < 0.92 else &"dead")
			else:
				kind = &"oak" if k < (0.25 if lakeside else 0.4) else (&"birch" if k < (0.7 if lakeside else 0.66) else (&"pine" if k < 0.95 else &"dead"))
			if v2:
				if _trail_d(x, z) < TRAIL_CLEAR + TRUNK_R[kind] - 3.0:
					continue
				var crowded := false
				var rk: float = TRUNK_R[kind]
				crowded = _near_wall(wall, x, z, rk + PASS + WALL_MARGIN) or _near_wall(obst, x, z, rk + PASS)
				for ti in (0 if crowded else trunks.size()):
					var need := maxf(TREE_GAP, rk + trunk_r[ti] + PASS)
					if trunks[ti].distance_squared_to(Vector2(x, z)) < need * need:
						crowded = true
						break
				if crowded:
					# Too close to a trunk or a terrain wall for the player to pass: a leafy thicket
					# instead (walk-through, so the wood stays dense to the eye).
					flora.bush(x, y, z, s, 1.0 + Flora.rnd(s, 5) * 0.5)
					continue
				trunks.append(Vector2(x, z))
				trunk_r.append(rk)
			match kind:
				&"oak": flora.oak(x, y, z, s)
				&"birch": flora.birch(x, y, z, s)
				&"pine": flora.pine(x, y, z, s)
				_: flora.dead(x, y, z, s)
			count += 1
	# Undergrowth and deadfall between the trunks.
	var solids: Array = []                               # v2: [p0, p1, radius] of the logs, boulders, stumps placed
	for cz in range(0, nz, 13):
		for cx in range(0, nx, 13):
			var s := cx * 7919 + cz * 104729 + 5
			var x := cx + int(Flora.rnd(s, 1) * 13)
			var z := cz + int(Flora.rnd(s, 2) * 13)
			if x >= nx or z >= nz or mat[z * nx + x] != 5:
				continue
			var y := gh(x, z)
			var k := Flora.rnd(s, 3)
			if v2 and k < 0.31 and _trail_d(x, z) < (12.0 if k < 0.22 else 30.0):
				continue                                 # no bush on a trail, no log, boulder or stump across one
			if v2 and k >= 0.22 and k < 0.31:
				var fp := _footprint(k, x, z, s)
				if _steep(x, z) or not _clear_of(fp, trunks, trunk_r, solids):
					continue                             # a log or boulder hard by a trunk closes the gap between
				var by_wall := false
				var nseg := maxi(1, ceili((fp[0] as Vector2).distance_to(fp[1]) / 4.0))
				for j in nseg + 1:
					var q: Vector2 = (fp[0] as Vector2).lerp(fp[1], float(j) / nseg)
					if _near_wall(wall, roundi(q.x), roundi(q.y), float(fp[2]) + PASS + WALL_MARGIN) or _near_wall(obst, roundi(q.x), roundi(q.y), float(fp[2]) + PASS):
						by_wall = true
						break
				if by_wall:
					continue                             # nor by a scarp or a bank (the same rule as a trunk)
				solids.append(fp)
			if k < 0.22:
				flora.bush(x, y, z, s, 0.7 + Flora.rnd(s, 4) * 0.6)
			elif k < 0.255:
				flora.fallen_log(x, y, z, s)
			elif k < 0.285:
				flora.boulder(x, y, z, s, 0.7)
			elif k < 0.31:
				flora.stump(x, y, z, s)
			elif k < 0.36:
				flora.mushrooms(x, y, z, s)
	# Hedge of bushes along the forest edge, where the meadow meets the trees.
	for cz in range(0, nz, 9):
		for cx in range(0, nx, 9):
			var s := cx * 31 + cz * 977 + 11
			var x := cx + int(Flora.rnd(s, 1) * 9)
			var z := cz + int(Flora.rnd(s, 2) * 9)
			if x >= nx or z >= nz or in_core(x, z, 6):
				continue
			var f := forest(x, z)
			if v2 and _trail_d(x, z) < 12.0:
				continue
			if f > 0.15 and f < 0.42 and mat[z * nx + x] == 0 and Flora.rnd(s, 3) < 0.35:
				flora.bush(x, gh(x, z), z, s, 0.6 + Flora.rnd(s, 4) * 0.5)
	print("Region: %d trees" % count)


## v2: a terrain wall column (see _forest) within `r` of (x, z).
func _near_wall(wall: PackedByteArray, x: int, z: int, r: float) -> bool:
	var ri := ceili(r)
	for dz in range(-ri, ri + 1):
		var zz := z + dz
		if zz < 0 or zz >= nz:
			continue
		for dx in range(-ri, ri + 1):
			var xx := x + dx
			if xx < 0 or xx >= nx or dx * dx + dz * dz > r * r:
				continue
			if wall[zz * nx + xx] == 1:
				return true
	return false


func _trail_d(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 1e9
	for tl: Array in TRAILS:
		for i in tl.size() - 1:
			d = minf(d, _dist_seg(p, tl[i], tl[i + 1]))
	return d


func _shore() -> void:
	# Lily pads in the reedy west bay, boulders along the pebble shore.
	for i in 46:
		var a := PI * 0.55 + vhash(i, 1, 9) * PI * 0.9
		var rr := 0.62 + vhash(i, 2, 9) * 0.3
		var x := roundi(LAKE_C.x + cos(a) * LAKE_R.x * rr)
		var z := roundi(LAKE_C.y + sin(a) * LAKE_R.y * rr)
		if gh(x, z) < WL - 1:
			for oz in range(-2, 3):
				for ox in range(-2, 3):
					if ox * ox + oz * oz <= 5 and not (ox > 0 and oz == 0):
						volume.set_voxel(x + ox, WL + 1, z + oz, pal.pick(&"lily", ox, 0, oz))
			if vhash(i, 3, 9) > 0.7:
				volume.set_voxel(x, WL + 2, z, pal.groups[&"flower"][3])
	for i in 34:
		var a := -PI * 0.45 + vhash(i, 4, 9) * PI * 1.2
		var x := roundi(LAKE_C.x + cos(a) * LAKE_R.x * 1.0)
		var z := roundi(LAKE_C.y + sin(a) * LAKE_R.y * 1.0)
		if not Rect2(DOCK_ZONE).has_point(Vector2(x, z)) and mat[clampi(z, 0, nz - 1) * nx + clampi(x, 0, nx - 1)] == 6:
			flora.boulder(x, gh(x, z) - 2, z, i * 17 + 3, 0.6 + vhash(i, 5, 9) * 0.8, vhash(i, 6, 9) > 0.5)
	# Plunge pool rocks under the waterfall.
	var fb: Vector3i = anchors[&"fall_base"]
	for i in 7:
		var a := i * TAU / 7.0 + 0.4
		flora.boulder(fb.x + roundi(cos(a) * 15.0), fb.y - 1, fb.z + roundi(sin(a) * 13.0), 400 + i, 0.6, true)
	# The island's lone oak and a few reeds.
	flora.oak(int(ISLAND.x), gh(ISLAND.x, ISLAND.y), int(ISLAND.y), 7771)


func _water_levels(dry: Dictionary) -> void:
	water.resize(nx * nz)
	water.fill(-1.0)
	for z in nz:
		for x in nx:
			var i := z * nx + x
			if dry.has(i):
				continue
			var g := ground[i]
			if sdist[i] < swidth[i] + 2.0 and g < slevel[i] and slevel[i] > WL:
				water[i] = slevel[i] + 0.85
			elif g <= WL - 1:
				water[i] = WL + 0.85


## v2: the ground footprint of a fallen log, boulder or stump (the same draws Flora makes): [p0, p1, r].
static func _footprint(k: float, x: int, z: int, s: int) -> Array:
	if k < 0.255:
		var a := Flora.rnd(s, 1) * TAU
		var l := 34.0 + Flora.rnd(s, 2) * 22.0
		var r := 3.5 + Flora.rnd(s, 3) * 1.5
		var d := Vector2(cos(a), sin(a)) * l * 0.5
		return [Vector2(x, z) - d, Vector2(x, z) + d, r]
	if k < 0.285:
		return [Vector2(x, z), Vector2(x, z), (5.0 + Flora.rnd(s, 1) * 6.0) * 0.7 * 1.2]
	return [Vector2(x, z), Vector2(x, z), 5.0 + Flora.rnd(s, 1) * 2.0 + 1.0]


## v2: true when the footprint leaves PASS (a capsule and a voxel each side) to every trunk and every
## other log, boulder or stump, so the walker can always go round it.
static func _clear_of(fp: Array, trunks: Array[Vector2], trunk_r: Array[float], solids: Array) -> bool:
	var a: Vector2 = fp[0]
	var b: Vector2 = fp[1]
	var r: float = fp[2]
	for i in trunks.size():
		var q := Geometry2D.get_closest_point_to_segment(trunks[i], a, b)
		if q.distance_to(trunks[i]) < r + trunk_r[i] + PASS:
			return false
	for o: Array in solids:
		var n := maxi(1, ceili(a.distance_to(b) / 4.0))
		for j in n + 1:
			var p := a.lerp(b, float(j) / n)
			var q := Geometry2D.get_closest_point_to_segment(p, o[0], o[1])
			if q.distance_to(p) < r + float(o[2]) + PASS:
				return false
	return true


## v2: ground that rises more than a step over 8 voxels somewhere round the point: a hillside or the
## plateau's ramp, where the walkable line is narrow and deadfall would close it.
func _steep(x: int, z: int) -> bool:
	var y := gh(x, z)
	for o: Vector2i in [Vector2i(8, 0), Vector2i(-8, 0), Vector2i(0, 8), Vector2i(0, -8)]:
		var xx := clampi(x + o.x, 0, nx - 1)
		var zz := clampi(z + o.y, 0, nz - 1)
		if absi(gh(xx, zz) - y) > 6:
			return true
	return false
