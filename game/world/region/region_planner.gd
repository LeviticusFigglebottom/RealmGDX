extends RefCounted
## The region planner: (seed, Chronicle settlements, knobs, registries) -> one frozen region plan.
## Format and rules: docs/slice/region/PLAN_FORMAT.md. Inputs: region_plan_inputs.gd.
##
## Pure and deterministic. No scene tree, no clock, no files, no global RNG: every random choice is a RealmRng
## draw. Double arithmetic is limited to + - * /, sqrt, floor and round so that Windows and Linux agree bit for
## bit (no sin/cos/pow/exp/atan2). Every name written into the plan comes from the inputs.
##
## Use: const RegionPlanner := preload("res://world/region/region_planner.gd"); RegionPlanner.plan(inputs).

const P := preload("res://world/region/region_plan.gd")

var seed: int = 1
var knobs: Dictionary = {}
var rules: Dictionary = {}
var basin: Dictionary = {}
var biome_defs: Array = []
var poi_defs: Array = []
var _overlays: Array = []
var settlements: Array = []
var focus_id: int = 0

var size_m: float = 2000.0
var half: float = 1000.0
var cell: float = 20.0
var n: int = 101                      # samples per side
var basin_half: float = 256.0
var near_half: float = 1000.0         # half the side the size knob alone asks for: home's own hamlets stand inside it
var relief: float = 1.0               # from world.mountainousness

# River (north to south), quantised.
var r_pts := PackedVector2Array()
var r_hw := PackedFloat32Array()
var r_sy := PackedFloat32Array()
var r_basin_first: int = 0
var r_basin_last: int = 0
# Per grid row j: the river's x, half width and surface at that row's z.
var row_x := PackedFloat64Array()
var row_hw := PackedFloat64Array()
var row_sy := PackedFloat64Array()
var row_sy_smooth := PackedFloat64Array()

# Grids (n * n, index j * n + i).
var g_elev := PackedFloat64Array()
var g_redge := PackedFloat64Array()   # horizontal distance to the river's edge (negative in the water)

var g_t := PackedFloat64Array()        # climate per node: temperature (C), rainfall (0..1), effective altitude (m)
var g_r := PackedFloat64Array()
var g_e := PackedFloat64Array()
var g_dom := PackedInt32Array()        # index into sel_defs of the leading biome per node
var sel_defs: Array = []               # the plan's biomes (registry records), sorted by id
var hamlet_nodes := PackedInt32Array() # grid node of each outlying hamlet, in plan order

# Road planning: the grid graph.
var g_block := PackedByteArray()       # 1 = no road may pass (basin, edge margin)
var g_water := PackedByteArray()       # 1 = river band
var g_pad := PackedFloat64Array()      # extra cost on hamlet pads
var g_mul := PackedFloat64Array()      # step cost multiplier (seeded wander, shyness of the basin's border)
var g_net := PackedByteArray()         # 1 = a road passes here
var edges: Dictionary = {}             # edge key -> rank
var adj: Dictionary = {}               # node -> Array of neighbour nodes
var special: Dictionary = {}           # node -> {id, kind, ref}: graph nodes that have a name
var v_pos: Array[Vector2] = []         # virtual nodes (gates, edge ends): id = n * n + index
var v_dir: Array[Vector2] = []
var portals := PackedInt32Array()      # grid nodes joined to each other through the basin's own roads
var portal_cost: float = 0.0
var edge_count: int = 0
var _hc := PackedFloat64Array()
var _hn := PackedInt32Array()
var _pop_c: float = 0.0
var _pop_n: int = 0
var _route_cost: float = 0.0

var stats: Dictionary = {}

# The wide country (rules `far`; empty without it): the Chronicle's places beyond home's own hamlets, each with the spot its true
# bearing and its rank by distance ask for.
var the_seat: Dictionary = {}          # {rec, as}: the place a realm is ruled from (_choose_seat)
var far_places: Array = []             # {rec, role ("town", "city", "village"), at: Vector2, lo, hi, window}
var near_places: Array = []            # home's own hamlets' records
var trunk_edge := {}                   # exit id -> Array of nodes its highroad passes through, in order


## Plans one valley. Returns the frozen plan, or {"error": "..."} when the inputs are unusable.
static func plan(inputs: Dictionary) -> Dictionary:
	var script: GDScript = load("res://world/region/region_planner.gd")
	var planner: RefCounted = script.new()
	return planner.call("run", inputs)


func run(inputs: Dictionary) -> Dictionary:
	if inputs.has("error") and String(inputs["error"]) != "":
		return {"error": String(inputs["error"])}
	for key: String in ["knobs", "rules", "basin", "biomes"]:
		if not inputs.has(key):
			return {"error": "inputs.%s missing" % key}
	seed = int(inputs.get("seed", 1))
	knobs = inputs["knobs"]
	rules = inputs["rules"]
	basin = inputs["basin"]
	biome_defs = inputs["biomes"]
	poi_defs = inputs.get("pois", [])
	_overlays = inputs.get("overlays", [])
	settlements = inputs.get("settlements", [])
	focus_id = int(inputs.get("focus_settlement_id", 0))
	_reach_in = inputs.get("basin_reach", {})

	_setup_extent()
	_build_river()
	_build_elevation()
	var biome_field := _build_biomes()
	var hamlets := _place_hamlets(biome_field)
	var net := _build_roads(hamlets)
	var sites := _place_sites(biome_field, hamlets, net)
	_finish_roads(net)
	return _assemble(inputs, biome_field, hamlets, net, sites)


# ===================================================================== Helpers

func _f01(stream: int, entity: int, key: int, idx: int = 0) -> float:
	return RealmRng.draw_f01(seed, entity, stream, key, idx)


static func _sstep(e0: float, e1: float, x: float) -> float:
	if e1 == e0:
		return 1.0 if x >= e1 else 0.0
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _v2(a: Variant) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


static func _v2a(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e: Variant in list:
		out.append(_v2(e))
	return out


static func _unit(dx: float, dz: float) -> Vector2:
	var l := sqrt(dx * dx + dz * dz)
	if l < 1.0e-9:
		return Vector2(1.0, 0.0)
	return Vector2(dx / l, dz / l)


func _gx(i: int) -> float:
	return -half + float(i) * cell


## Seeded value noise on a lattice of `wavelength` metres, in 0..1. Lattice values are RealmRng draws, kept in a
## table so that a sample costs four reads.
class LatticeNoise extends RefCounted:
	var origin: float
	var inv: float
	var w: int
	var vals := PackedFloat64Array()

	func _init(p_seed: int, stream: int, entity: int, half_m: float, wavelength: float) -> void:
		origin = -half_m - wavelength
		inv = 1.0 / wavelength
		w = int(ceilf((2.0 * half_m) / wavelength)) + 4
		vals.resize(w * w)
		for j in w:
			for i in w:
				vals[j * w + i] = RealmRng.draw_f01(p_seed, entity, stream, j * 4096 + i)

	func at(x: float, z: float) -> float:
		var gx := clampf((x - origin) * inv, 0.0, float(w) - 1.001)
		var gz := clampf((z - origin) * inv, 0.0, float(w) - 1.001)
		var i0 := int(gx)
		var j0 := int(gz)
		var fx := gx - float(i0)
		var fz := gz - float(j0)
		var ux := fx * fx * (3.0 - 2.0 * fx)
		var uz := fz * fz * (3.0 - 2.0 * fz)
		var o := j0 * w + i0
		var a := vals[o] + (vals[o + 1] - vals[o]) * ux
		var b := vals[o + w] + (vals[o + w + 1] - vals[o + w]) * ux
		return a + (b - a) * uz


# ===================================================================== Extent

func _setup_extent() -> void:
	var rs: Dictionary = rules["size"]
	var km := float(knobs.get("size_km", 4.0))
	var raw := clampf(float(rs["base_m"]) + float(rs["per_km_m"]) * km, float(rs["min_m"]), float(rs["max_m"]))
	var snap := float(rs["snap_m"])
	size_m = roundf(raw / snap) * snap
	near_half = size_m * 0.5
	if rules.has("far"):
		size_m = maxf(size_m, 2.0 * snap * ceilf(_choose_far(km) / snap))
	half = size_m * 0.5
	cell = float(rules["grid"]["cell_m"])
	n = int(roundf(size_m / cell)) + 1
	basin_half = float(basin["half_m"])
	relief = 0.3 + 0.7 * clampf(float(knobs.get("mountainousness", 1.0)), 0.0, 3.0)


# ===================================================================== River

func _basin_step(steps: Array, z: float, key: String) -> float:
	for s: Variant in steps:
		if z < float((s as Dictionary)["z_below"]):
			return float((s as Dictionary)[key])
	return float((steps[steps.size() - 1] as Dictionary)[key])


func _build_river() -> void:
	var br: Dictionary = basin["river"]
	var rr: Dictionary = rules["river"]
	var segs := int(basin["segs_per_span"])
	var bpts := P.catmull_rom(_v2a(br["ctrl"]), segs)
	var step := float(rr["ctrl_step_m"])
	var meander := float(rr["meander_m"])
	var max_x := half * float(rr["max_abs_x_frac"])

	# Upstream control points, walked north from the basin's first point. The first one is straight along the
	# basin river's own heading so the join has no kink.
	var first := bpts[0]
	var head_in := _unit(float(bpts[1].x) - float(first.x), float(bpts[1].y) - float(first.y))
	var up: Array[Vector2] = []
	var x := float(first.x) - head_in.x * step * 0.5
	var z := float(first.y) - head_in.y * step * 0.5
	up.append(Vector2(x, z))
	var drift := 0.0
	var k := 0
	while z > -half - step:
		z -= step
		drift = drift * 0.5 + (_f01(RealmRng.STREAM_WG_RIVERS, 1, k) * 2.0 - 1.0) * meander
		x = clampf(x + drift, -max_x, max_x)
		up.append(Vector2(x, z))
		k += 1
	var up_ctrl := PackedVector2Array()
	for i in range(up.size() - 1, -1, -1):
		up_ctrl.append(up[i])
	up_ctrl.append(first)
	var up_pts := P.catmull_rom(up_ctrl, segs)
	up_pts.remove_at(up_pts.size() - 1)          # the basin's own first point follows

	# Downstream, walked south from the basin's last point along its heading.
	var last := bpts[bpts.size() - 1]
	var prev := bpts[bpts.size() - 2]
	var head_out := _unit(float(last.x) - float(prev.x), float(last.y) - float(prev.y))
	var down_ctrl := PackedVector2Array()
	down_ctrl.append(last)
	x = float(last.x) + head_out.x * step * 0.5
	z = float(last.y) + head_out.y * step * 0.5
	down_ctrl.append(Vector2(x, z))
	drift = head_out.x * step * 0.5
	k = 0
	while z < half + step:
		z += step
		drift = drift * 0.5 + (_f01(RealmRng.STREAM_WG_RIVERS, 2, k) * 2.0 - 1.0) * meander
		x = clampf(x + drift, -max_x, max_x)
		down_ctrl.append(Vector2(x, z))
		k += 1
	var down_pts := P.catmull_rom(down_ctrl, segs)
	down_pts.remove_at(0)                        # the basin's own last point precedes

	# Clip both tails at the valley's edge and quantise them (the basin's points stay as the builder makes them).
	var up_q := PackedVector2Array()
	for i in up_pts.size():
		var p := up_pts[i]
		if float(p.y) <= -half:
			if i + 1 < up_pts.size() and float(up_pts[i + 1].y) > -half:
				var q := up_pts[i + 1]
				var t := (-half - float(p.y)) / (float(q.y) - float(p.y))
				up_q.append(Vector2(P.q16(float(p.x) + (float(q.x) - float(p.x)) * t), -half))
			continue
		var pq := P.qv(p)
		if up_q.is_empty() or float(pq.y) > float(up_q[up_q.size() - 1].y):
			up_q.append(pq)
	while up_q.size() > 0 and float(up_q[up_q.size() - 1].y) >= float(first.y):
		up_q.remove_at(up_q.size() - 1)
	var down_q := PackedVector2Array()
	var last_z := float(last.y)
	for i in down_pts.size():
		var p := down_pts[i]
		if float(p.y) >= half:
			var q := down_pts[i - 1] if i > 0 else last
			var t := (half - float(q.y)) / (float(p.y) - float(q.y))
			down_q.append(Vector2(P.q16(float(q.x) + (float(p.x) - float(q.x)) * t), half))
			break
		var pq := P.qv(p)
		if float(pq.y) > last_z:
			down_q.append(pq)
			last_z = float(pq.y)

	r_pts = PackedVector2Array()
	r_pts.append_array(up_q)
	r_basin_first = r_pts.size()
	r_pts.append_array(bpts)
	r_basin_last = r_pts.size() - 1
	r_pts.append_array(down_q)

	# Half width and water surface per point.
	var hw_steps: Array = br["half_width_steps"]
	var sy_steps: Array = br["surface_steps"]
	var hw_first := _basin_step(hw_steps, float(first.y), "half_width")
	var hw_last := _basin_step(hw_steps, float(last.y), "half_width")
	var sy_first := _basin_step(sy_steps, float(first.y), "surface_y")
	var sy_last := _basin_step(sy_steps, float(last.y), "surface_y")
	var grade_up := float(rr["grade_up"]) * relief
	var grade_down := float(rr["grade_down"])
	# Belorgard's reach above its falls (planner_rev 3): the water covers the highest bed from each point down to
	# the falls by reach_depth_m, so it only falls, and the river above comes in at that level.
	_setup_reach_cover(_reach_in, float(rr.get("reach_depth_m", P.REACH_DEPTH_M)))
	sy_first = maxf(sy_first, _reach_cover(float(first.y)))
	r_hw.resize(r_pts.size())
	r_sy.resize(r_pts.size())
	for i in r_pts.size():
		var pz := float(r_pts[i].y)
		if i < r_basin_first:
			var t := clampf((float(first.y) - pz) / maxf(float(first.y) + half, 1.0), 0.0, 1.0)
			r_hw[i] = P.q16(hw_first + (float(rr["half_width_north_edge"]) - hw_first) * t)
			r_sy[i] = P.q16(sy_first + grade_up * (float(first.y) - pz))
		elif i <= r_basin_last:
			r_hw[i] = P.q16(_basin_step(hw_steps, pz, "half_width"))
			r_sy[i] = P.q16(maxf(_basin_step(sy_steps, pz, "surface_y"), _reach_cover(pz)))
		else:
			var t := clampf((pz - float(last.y)) / maxf(half - float(last.y), 1.0), 0.0, 1.0)
			r_hw[i] = P.q16(hw_last + (float(rr["half_width_south_edge"]) - hw_last) * t)
			r_sy[i] = P.q16(sy_last - grade_down * (pz - float(last.y)))

	# The river at each grid row.
	row_x.resize(n)
	row_hw.resize(n)
	row_sy.resize(n)
	var seg := 0
	for j in n:
		var gz := _gx(j)
		var info := _river_at_z(gz, seg)
		seg = int(info[3])
		row_x[j] = info[0]
		row_hw[j] = info[1]
		row_sy[j] = info[2]
	# A smoothed surface for the ground away from the water (the falls are a step in the river, not in the hills).
	row_sy_smooth = row_sy.duplicate()
	for _pass in 2:
		var src := row_sy_smooth.duplicate()
		for j in n:
			var total := 0.0
			var count := 0
			for d in range(-8, 9):
				var jj := clampi(j + d, 0, n - 1)
				total += src[jj]
				count += 1
			row_sy_smooth[j] = total / float(count)


## Suffix maxima of the reach's beds plus the depth: _cover_y[k] is the level that covers every bed from station k
## down to the falls. Empty when the inputs carry no reach (then nothing is lifted).
var _reach_in: Variant = {}
var _cover_z := PackedFloat64Array()
var _cover_y := PackedFloat64Array()


func _setup_reach_cover(reach: Variant, depth: float) -> void:
	_cover_z = PackedFloat64Array()
	_cover_y = PackedFloat64Array()
	if not (reach is Dictionary) or not (reach as Dictionary).has("z"):
		return
	var zs: PackedFloat64Array = PackedFloat64Array((reach as Dictionary)["z"])
	var beds: PackedFloat64Array = PackedFloat64Array((reach as Dictionary)["bed"])
	if zs.size() == 0 or zs.size() != beds.size():
		return
	_cover_z = zs
	_cover_y.resize(zs.size())
	var run := -1.0e9
	for k in range(zs.size() - 1, -1, -1):
		run = maxf(run, beds[k] + depth)
		_cover_y[k] = ceilf(run * 16.0) / 16.0        # up to the plan's 1/16 m, so the depth is never short


## The level that covers the reach's beds from latitude `z` down to the falls; -INF past the reach (or none).
func _reach_cover(z: float) -> float:
	var n_c := _cover_z.size()
	if n_c == 0 or z > _cover_z[n_c - 1]:
		return -INF
	var lo := 0
	var hi := n_c - 1
	while lo < hi:
		var mid := (lo + hi) >> 1
		if _cover_z[mid] >= z:
			hi = mid
		else:
			lo = mid + 1
	return _cover_y[lo]


## [x, half_width, surface_y, segment] of the river where it crosses latitude `z` (z rises along the river).
func _river_at_z(z: float, from_seg: int = 0) -> Array:
	var last := r_pts.size() - 2
	var s := clampi(from_seg, 0, last)
	while s < last and float(r_pts[s + 1].y) < z:
		s += 1
	while s > 0 and float(r_pts[s].y) > z:
		s -= 1
	var az := float(r_pts[s].y)
	var bz := float(r_pts[s + 1].y)
	var t := 0.0
	if bz > az:
		t = clampf((z - az) / (bz - az), 0.0, 1.0)
	return [
		float(r_pts[s].x) + (float(r_pts[s + 1].x) - float(r_pts[s].x)) * t,
		float(r_hw[s]) + (float(r_hw[s + 1]) - float(r_hw[s])) * t,
		float(r_sy[s]) + (float(r_sy[s + 1]) - float(r_sy[s])) * t,
		s,
	]


# ===================================================================== Elevation

func _build_elevation() -> void:
	var rt: Dictionary = rules["terrain"]
	var wl := float(rt["hill_wavelength_m"])
	var hill1 := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 1, half, wl)
	var hill2 := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 2, half, wl * 0.5)
	var hill3 := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 3, half, wl * 0.25)
	var rim_n := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 4, half, 340.0)
	var floor_n := LatticeNoise.new(seed, RealmRng.STREAM_WG_HEIGHT, 5, half, 400.0)
	var floor_min := float(rt["floor_min_m"])
	var floor_max := float(rt["floor_max_m"])
	var side := float(rt["side_rise_m"]) * relief
	var side_far := float(rt["side_rise_far_m"]) * relief
	var hill_amp := float(rt["hill_amp_m"]) * relief
	var rim_rise := float(rt["rim_rise_m"]) * relief
	var rim_w := float(rt["rim_width_m"])
	var bank := float(rt["bank_m"])
	g_elev.resize(n * n)
	g_redge.resize(n * n)
	_river_distance_field()
	for j in n:
		var z := _gx(j)
		var sy := row_sy[j]
		var sys := row_sy_smooth[j]
		for i in n:
			var x := _gx(i)
			var d := maxf(g_redge[j * n + i], 0.0)
			var base := sy + (sys - sy) * _sstep(4.0, 90.0, d)
			var floor_w := floor_min + (floor_max - floor_min) * floor_n.at(x, z)
			var rise := side * _sstep(floor_w, 480.0, d) + side_far * _sstep(380.0, 1000.0, d)
			var fbm := (hill1.at(x, z) * 4.0 + hill2.at(x, z) * 2.0 + hill3.at(x, z)) / 7.0
			var away := _sstep(30.0, 240.0, d)
			var hills := hill_amp * (fbm * 2.0 - 1.0) * away
			var cheb := maxf(absf(x), absf(z))
			var rim := rim_rise * _sstep(half - rim_w, half, cheb) * (0.4 + 0.6 * rim_n.at(x, z)) * away
			g_elev[j * n + i] = maxf(base + bank + rise + hills + rim, base + bank)


## Fills g_redge with the distance from every node to the river's edge (negative in the water): exact within
## 80 m of the river, carried outward from there by a two-pass chamfer sweep (within a few percent of true).
func _river_distance_field() -> void:
	var reach := 80.0
	var dist := PackedFloat64Array()
	dist.resize(n * n)
	dist.fill(1.0e30)
	for s in range(r_pts.size() - 1):
		var ax := float(r_pts[s].x)
		var az := float(r_pts[s].y)
		var bx := float(r_pts[s + 1].x) - ax
		var bz := float(r_pts[s + 1].y) - az
		var l2 := bx * bx + bz * bz
		if l2 < 1.0e-9:
			continue
		var i0 := maxi(int(floorf((minf(ax, ax + bx) - reach + half) / cell)), 0)
		var i1 := mini(int(ceilf((maxf(ax, ax + bx) + reach + half) / cell)), n - 1)
		var j0 := maxi(int(floorf((minf(az, az + bz) - reach + half) / cell)), 0)
		var j1 := mini(int(ceilf((maxf(az, az + bz) + reach + half) / cell)), n - 1)
		var hw0 := float(r_hw[s])
		var hw1 := float(r_hw[s + 1])
		for j in range(j0, j1 + 1):
			var z := _gx(j)
			for i in range(i0, i1 + 1):
				var x := _gx(i)
				var t := clampf(((x - ax) * bx + (z - az) * bz) / l2, 0.0, 1.0)
				var dx := x - (ax + bx * t)
				var dz := z - (az + bz * t)
				var e := sqrt(dx * dx + dz * dz) - (hw0 + (hw1 - hw0) * t)
				if e < dist[j * n + i]:
					dist[j * n + i] = e
	var diag := cell * DIAG
	for _sweep in 2:
		for j in n:
			for i in n:
				var o := j * n + i
				var d := dist[o]
				if i > 0:
					d = minf(d, dist[o - 1] + cell)
				if j > 0:
					d = minf(d, dist[o - n] + cell)
					if i > 0:
						d = minf(d, dist[o - n - 1] + diag)
					if i < n - 1:
						d = minf(d, dist[o - n + 1] + diag)
				dist[o] = d
		for j in range(n - 1, -1, -1):
			for i in range(n - 1, -1, -1):
				var o := j * n + i
				var d := dist[o]
				if i < n - 1:
					d = minf(d, dist[o + 1] + cell)
				if j < n - 1:
					d = minf(d, dist[o + n] + cell)
					if i < n - 1:
						d = minf(d, dist[o + n + 1] + diag)
					if i > 0:
						d = minf(d, dist[o + n - 1] + diag)
				dist[o] = d
	g_redge = dist


## Slope (rise over run) of the design ground at grid node (i, j): the steepest step to a 4-neighbour.
func _slope(i: int, j: int) -> float:
	var h := g_elev[j * n + i]
	var m := 0.0
	if i > 0:
		m = maxf(m, absf(h - g_elev[j * n + i - 1]))
	if i < n - 1:
		m = maxf(m, absf(h - g_elev[j * n + i + 1]))
	if j > 0:
		m = maxf(m, absf(h - g_elev[(j - 1) * n + i]))
	if j < n - 1:
		m = maxf(m, absf(h - g_elev[(j + 1) * n + i]))
	return m / cell


# ===================================================================== Biomes

## Score of one biome at every `stride`-th node: lerp(patchwork noise, climate fit, fidelity) x weight.
## Writes into `into` when given (stride 1). With `fits` it appends the climate fit alone, 0..1, a value per node visited, and
## to `quality` the score before its weight.
func _biome_scores(d: Dictionary, w: float, fidelity: float, patch_wl: float, stride: int, into: Variant, fits: Variant = null, quality: Variant = null) -> void:
	var rb: Dictionary = rules["biomes"]
	var req_m := float(rb["river_required_m"])
	var pref_m := float(rb["river_prefer_m"])
	var pref_gain := float(rb["river_prefer_gain"])
	var patch := LatticeNoise.new(seed, RealmRng.STREAM_WG_BIOMES, RealmRng.hash_string(String(d["id"])), half, patch_wl)
	var tr: Array = d["temperature_c"]
	var rr: Array = d["rainfall"]
	var er: Array = d["elevation_m"]
	var t_lo := float(tr[0])
	var t_hi := float(tr[1])
	var r_lo := float(rr[0])
	var r_hi := float(rr[1])
	var e_lo := float(er[0])
	var e_hi := float(er[1])
	var t_fall := 0.15 * (t_hi - t_lo) + 0.0001
	var r_fall := 0.15 * (r_hi - r_lo) + 0.0001
	var e_fall := 0.15 * (e_hi - e_lo) + 0.0001
	var river_mode := String(d.get("river", "any"))
	var mode := 1 if river_mode == "required" else (2 if river_mode == "prefer" else 0)
	var hold := float(rb.get("fit_hold", 0.0))      # the wide country: how far a land's own climate bounds its patches
	var out: PackedFloat64Array = into if into != null else PackedFloat64Array()
	for j in range(0, n, stride):
		var z := _gx(j)
		for i in range(0, n, stride):
			var o := j * n + i
			var fit := 1.0
			var v := g_t[o]
			if v < t_lo:
				fit = 1.0 / (1.0 + 3.0 * ((t_lo - v) / t_fall) * ((t_lo - v) / t_fall))
			elif v > t_hi:
				fit = 1.0 / (1.0 + 3.0 * ((v - t_hi) / t_fall) * ((v - t_hi) / t_fall))
			v = g_r[o]
			if v < r_lo:
				fit *= 1.0 / (1.0 + 3.0 * ((r_lo - v) / r_fall) * ((r_lo - v) / r_fall))
			elif v > r_hi:
				fit *= 1.0 / (1.0 + 3.0 * ((v - r_hi) / r_fall) * ((v - r_hi) / r_fall))
			v = g_e[o]
			if v < e_lo:
				fit *= 1.0 / (1.0 + 3.0 * ((e_lo - v) / e_fall) * ((e_lo - v) / e_fall))
			elif v > e_hi:
				fit *= 1.0 / (1.0 + 3.0 * ((v - e_hi) / e_fall) * ((v - e_hi) / e_fall))
			if mode == 1:
				var q := maxf(g_redge[o], 0.0) / req_m
				fit *= 1.0 / (1.0 + q * q)
			elif mode == 2:
				var q2 := maxf(g_redge[o], 0.0) / pref_m
				fit *= 1.0 + pref_gain / (1.0 + q2 * q2)
			var sb := patch.at(_gx(i), z)
			var s := (sb + (fit - sb) * fidelity) * w
			if hold > 0.0:
				s *= 1.0 - hold * (1.0 - minf(fit, 1.0))
			if into != null:
				out[o] = s
			if fits != null:
				(fits as Array).append(fit)
				(quality as Array).append(s / w)


## The share of the map a land must lead on to be worth walking to: an area, so less of a greater country.
func _least_share() -> float:
	var rb: Dictionary = rules["biomes"]
	return clampf(float(rb["min_km2"]) * 1.0e6 / (4.0 * half * half), float(rb["min_share_valid"]) * 1.25, float(rb["min_share"]))


## A value by [[at, value], ...], straight between and level beyond.
static func _along(by: Array, at: float) -> float:
	var v := float(by[0][1])
	for q in range(1, by.size()):
		var a := float(by[q - 1][0])
		if at > a:
			v = lerpf(float(by[q - 1][1]), float(by[q][1]), minf((at - a) / (float(by[q][0]) - a), 1.0))
	return v


## Which lands this world has, as indices into `elig`: the basin's own first, then again and again the one that adds most to
## what is already there. What a land adds is how far its score rises over the best so far, on the mean over the map, so
## that strong ground in one corner counts and an all-rounder that is second everywhere does not; among those that add nearly as
## much a draw decides, weighted by it, so that worlds differ. A land the climate has too little ground for is not asked. The
## strange ones (rules biomes.strange) are places and no usual country: a draw says how many a world has, mostly one or none.
const LANDS_KEY := 60                  # these draws' keys in the biome stream

func _choose_lands(elig: Array, elig_w: PackedFloat64Array, fidelity: float, patch_wl: float, basin_biome: String, all: bool) -> Array:
	var rb: Dictionary = rules["biomes"]
	var ne := elig.size()
	var want := int(knobs.get("biome_target_count", 0))
	var auto := want <= 0
	if auto:                               # by the length of a side: [[km, lands]], straight between
		want = int(floorf(_along(rb["auto_count"], half * 2.0 / 1000.0) + _f01(RealmRng.STREAM_WG_BIOMES, LANDS_KEY, 0)))
	want = clampi(want, 1, ne)
	var step := maxi(3, n / 60)
	var fits: Array = []
	var quality: Array = []
	for b in ne:
		fits.append([])
		quality.append([])
		_biome_scores(elig[b], elig_w[b], fidelity, patch_wl, step, null, fits[b], quality[b])
	var m := (fits[0] as Array).size()
	var strange: Array = rb["strange"]
	var odd := want                        # how many strange ones may come: no bound where the player named the lands
	if all and auto:
		var u := _f01(RealmRng.STREAM_WG_BIOMES, LANDS_KEY, 1)
		var p: Array = rb["strange_p"]
		odd = 0 if u < float(p[0]) else (1 if u < float(p[0]) + float(p[1]) or want < 7 else 2)
	var pool: Array = []
	var sel: Array = []
	var best := PackedFloat64Array()
	best.resize(m)
	var add := func(b: int) -> void:
		sel.append(b)
		pool.erase(b)
		var qb: Array = quality[b]
		for o in m:
			best[o] = maxf(best[o], qb[o])
	for b2 in ne:
		if String(elig[b2]["id"]) == basin_biome:
			add.call(b2)
	if all and auto:                       # a wet side has its fen or its lakes now and then, by a draw of its own: a wood is as good a
		var wet := 0                       # score there, and they would hardly ever come
		var seen := 0
		for j in range(0, n, step):
			for i in range(0, n, step):
				seen += 1
				wet += 1 if g_r[j * n + i] >= float(rb["wet_rain"]) else 0
		var by: Dictionary = rb["wet_p"]
		var u2 := _f01(RealmRng.STREAM_WG_BIOMES, LANDS_KEY, 3)
		if float(wet) >= 0.2 * float(seen):
			for id: String in by:
				if u2 < float(by[id]):
					for bw in ne:
						if String(elig[bw]["id"]) == id and not sel.has(bw) and sel.size() < want:
							var good := 0
							for v: float in fits[bw]:
								good += 1 if v >= float(rb["strong_fit"]) else 0
							if float(good) >= _least_share() * float(m):
								add.call(bw)
					break
				u2 -= float(by[id])
	for b3 in ne:
		if sel.has(b3):
			continue
		var strong := 0
		for v: float in fits[b3]:
			strong += 1 if v >= float(rb["strong_fit"]) else 0
		if not all or not auto or float(strong) >= _least_share() * float(m):
			pool.append(b3)
	var usual := 0
	for b6: int in pool + sel:
		usual += 0 if strange.has(String(elig[b6]["id"])) else 1
	stats["lands_fit"] = usual             # so many usual lands this world has ground for: a dry or frozen one honestly has few
	if all and auto and want >= usual and usual >= 6:      # room for every one of them: it does without one or two, or all such worlds were alike
		var without := int(_f01(RealmRng.STREAM_WG_BIOMES, LANDS_KEY, 4) * (3.0 if usual >= 8 else 2.0))
		var least := 7 if float(knobs.get("climate_c", 9.0)) >= 4.0 else 5
		want = maxi(mini(want, maxi(usual - without, mini(usual, least)) + odd), sel.size())
	for turn in range(sel.size(), want):
		var left := want - turn
		var gains := {}
		var top := 0.0
		for b4: int in pool:
			var is_odd := strange.has(String(elig[b4]["id"]))
			if is_odd and odd <= 0 or not is_odd and odd >= left and odd < want:
				continue                   # the strange ones come last, when the usual country is chosen
			var g := 0.0
			var q2: Array = quality[b4]
			for o2 in m:
				g += maxf(float(q2[o2]) - best[o2], 0.0)
			g *= sqrt(elig_w[b4])
			gains[b4] = g
			top = maxf(top, g)
		if gains.is_empty():
			if odd > 0 and odd < want:
				odd = 0                    # none of them fits here
				continue
			break
		var near: Array = []
		var ws: Array = []
		for b5: int in pool:
			if gains.has(b5) and float(gains[b5]) >= top * float(rb["near_equal"]):
				near.append(b5)
				ws.append(float(gains[b5]) + 1.0e-9)
		var pick: int = near[clampi(RealmRng.pick_weighted_index(ws, seed, 0, RealmRng.STREAM_WG_BIOMES, LANDS_KEY + 2, turn), 0, near.size() - 1)]
		if strange.has(String(elig[pick]["id"])) and odd < want:
			odd -= 1
		add.call(pick)
	return sel


## A land that still holds more than its most gives up the ground it holds least firmly, to the land that is next best there and has
## room; so it draws back from its edges and keeps its heart. The basin's own land takes none (it would be Belorgard again).
func _give_back(win: PackedInt32Array, scores: Array, bias: PackedFloat64Array, most: Array, odd_ones: PackedByteArray, basin_idx: int, hold: PackedByteArray) -> void:
	var k := scores.size()
	var full := float(n * n)
	var counts := PackedInt32Array()
	counts.resize(k)
	for o in n * n:
		counts[win[o]] += 1
	for si in k:
		var over := counts[si] - int(float(most[si]) * full)
		if over <= 0 or si == basin_idx or k <= 4 and odd_ones[si] == 0:
			continue
		var own: PackedFloat64Array = scores[si]
		var firm := PackedFloat64Array()       # how much better it is here than the next best, node by node
		firm.resize(n * n)
		firm.fill(INF)
		var next := PackedInt32Array()
		next.resize(n * n)
		var alone := 0                     # ground where no other land of this world can stand at all
		for o in n * n:
			if win[o] != si or hold[o] == 1:
				continue
			var s2 := 0.0
			var other := false
			for sj in k:
				if sj != si and sj != basin_idx and float((scores[sj] as PackedFloat64Array)[o]) > 0.0:
					other = true
				if sj == si or sj == basin_idx or float(counts[sj]) > float(most[sj]) * full * 0.95:
					continue
				var s := float((scores[sj] as PackedFloat64Array)[o]) * bias[sj]
				if s > s2:
					s2 = s
					next[o] = sj
			alone += 0 if other else 1
			if s2 > 0.0:
				firm[o] = own[o] / s2
		(stats.get_or_add("lands_alone", {}) as Dictionary)[String(sel_defs[si]["id"])] = float(alone) / full
		var line := firm.duplicate()
		line.sort()
		var cut := line[mini(over, line.size()) - 1]
		for o in n * n:
			if firm[o] <= cut and firm[o] < INF and over > 0 and win[o] == si:
				win[o] = next[o]
				counts[si] -= 1
				counts[next[o]] += 1
				over -= 1


## A land whose largest piece was cut small again (by another's patch, an overlay) grows from that piece, node by node at its rim,
## out of the lands that have plenty.
func _whole_pieces(win: PackedInt32Array, k: int, basin_idx: int, hold: PackedByteArray, odd_ones: PackedByteArray, rich: float) -> void:
	var whole := int(ceilf(float((rules["biomes"] as Dictionary)["piece_km2"]) * 1.0e6 / (cell * cell)))
	if (rules["biomes"] as Dictionary).has("scrap_km2"):      # its scraps are gone, so its one piece is all it has: that must be a land's worth
		whole = maxi(whole, int(ceilf(_least_share() * 1.05 * float(n * n))))
	var sizes := _pieces(win, k)
	var counts := PackedInt32Array()
	counts.resize(k)
	for o in n * n:
		counts[win[o]] += 1
	for si in k:
		if si == basin_idx or odd_ones[si] == 2 or sizes[si] >= whole or sizes[si] == 0:
			continue
		var seen := PackedByteArray()
		seen.resize(n * n)
		var rim: Array[int] = []
		for o in n * n:                    # the first node of a piece of that size is in the largest one
			if win[o] != si or seen[o] == 1:
				continue
			var piece: Array[int] = [o]
			seen[o] = 1
			var head := 0
			while head < piece.size():
				for e: int in _beside(piece[head]):
					if seen[e] == 0 and win[e] == si:
						seen[e] = 1
						piece.append(e)
				head += 1
			if piece.size() == sizes[si]:
				rim = piece
				break
		var at := 0
		var has := rim.size()
		while at < rim.size() and has < whole:
			for e2: int in _beside(rim[at]):
				var from := win[e2]
				if from == si or odd_ones[from] == 2 or from == basin_idx or hold[e2] == 1 or float(counts[from]) < float(whole) * rich or has >= whole:
					continue
				win[e2] = si
				counts[from] -= 1
				counts[si] += 1
				has += 1
				rim.append(e2)
			at += 1
		stats["lands_grown"] = int(stats.get("lands_grown", 0)) + 1


## How many degrees the world's mean lies outside a land's own temperatures.
func _off_climate(d: Dictionary) -> float:
	var tr: Array = d["temperature_c"]
	var c := float(knobs.get("climate_c", 9.0))
	return maxf(maxf(float(tr[0]) - c, c - float(tr[1])), 0.0)


## What balancing by weight could not bring down is worn back from its rim, layer by layer, by the lands that lie beside it: a
## strange land to a place in its country, any other (where four lands and more have come) to under half of it.
func _wear_back(win: PackedInt32Array, k: int, basin_idx: int, hold: PackedByteArray, odd_ones: PackedByteArray, less := PackedInt32Array()) -> void:
	var rb: Dictionary = rules["biomes"]
	var counts := PackedInt32Array()
	counts.resize(k)
	for o in n * n:
		counts[win[o]] += 1
	var most := PackedInt32Array()
	for si in k:
		most.append(int(float(rb["worn_strange" if odd_ones[si] == 1 else "worn_most"]) * float(n * n)) - (less[si] if not less.is_empty() else 0))
	var near := basin_half * float(rb["basin_reach_frac"])      # the basin's own land is worn too, but not round the basin
	for si in k:
		if k < 4 and odd_ones[si] == 0 or odd_ones[si] == 2:
			continue
		while counts[si] > most[si]:
			var src := win.duplicate()
			var before := counts[si]
			for o2 in n * n:
				if src[o2] != si or hold[o2] == 1 or counts[si] <= most[si]:
					continue
				var ax := _gx(o2 % n)
				var az := _gx(o2 / n)
				if si == basin_idx and ax * ax + az * az < near * near:
					continue
				for e: int in _beside(o2):
					var to := src[e]
					if to != si and odd_ones[to] == 0 and counts[to] < most[to]:
						win[o2] = to
						counts[to] += 1
						counts[si] -= 1
						break
			if counts[si] == before:
				stats["lands_stuck"] = [si, basin_idx, Array(counts), Array(most), Array(odd_ones)]
				break
			stats["lands_worn"] = int(stats.get("lands_worn", 0)) + 1


func _beside(o: int) -> Array[int]:
	var out: Array[int] = []
	if o % n > 0:
		out.append(o - 1)
	if o % n < n - 1:
		out.append(o + 1)
	if o >= n:
		out.append(o - n)
	if o < n * n - n:
		out.append(o + n)
	return out


## Which of five heats a land is of (rules biomes.heat_steps: cold, cool, mild, warm, hot), by the middle of its own temperatures; -1 for
## one that stands in any (a strange one, or laid over others).
static func heat_of(d: Dictionary, steps: Array) -> int:
	var tr: Variant = d.get("temperature_c")
	if not (tr is Array) or float(tr[1]) - float(tr[0]) > 26.0:
		return -1
	var mid := (float(tr[0]) + float(tr[1])) * 0.5
	var out := 0
	for s: Variant in steps:
		out += 1 if mid >= float(s) else 0
	return out


## Whether two lands may lie side by side: at most one step apart in heat, and no bog beside a desert.
static func lands_agree(a: Dictionary, b: Dictionary, rb: Dictionary) -> bool:
	var ha := heat_of(a, rb["heat_steps"])
	var hb := heat_of(b, rb["heat_steps"])
	if ha >= 0 and hb >= 0 and absi(ha - hb) > 1:
		return false
	var ra: Variant = a.get("rainfall")
	var rn: Variant = b.get("rainfall")
	return not (ra is Array and rn is Array) or maxf(float(ra[0]) - float(rn[1]), float(rn[0]) - float(ra[1])) <= float(rb["rain_apart"])


## The wide country: where two lands meet that do not agree, a third that agrees with both lies between them, `between_m` wide: the one
## of this world that suits the ground there best. Where this world has none, they stay (stats.lands_at_odds, in nodes).
func _neighbours_agree(win: PackedInt32Array, k: int, hold: PackedByteArray, odd_ones: PackedByteArray) -> void:
	var rb: Dictionary = rules["biomes"]
	var ok := []
	for a in k:
		var row := PackedByteArray()
		for b in k:
			row.append(1 if a == b or odd_ones[a] == 2 or odd_ones[b] == 2 or lands_agree(sel_defs[a], sel_defs[b], rb) else 0)
		ok.append(row)
	var steps := int(ceilf(float(rb["between_m"]) * 0.5 / cell))
	var at_odds := 0
	var keep := int(ceilf(_least_share() * float(n * n)))      # what a land needs to be one: no band takes it below that
	var counts := PackedInt32Array()
	counts.resize(k)
	for o in n * n:
		counts[win[o]] += 1
	for turn in 3:                         # a third land's own far side may meet a fourth
		var links := {}                    # pair -> the nodes on both sides of where they meet
		for o in n * n:
			for e: int in [o + 1 if o % n < n - 1 else -1, o + n if o < n * n - n else -1]:
				if e >= 0 and (ok[win[o]] as PackedByteArray)[win[e]] == 0:
					var pair := mini(win[o], win[e]) * k + maxi(win[o], win[e])
					var list: Array = links.get_or_add(pair, [])
					list.append(o)
					list.append(e)
		at_odds = 0
		if links.is_empty():
			break
		var pairs: Array = links.keys()
		pairs.sort()
		var src := win.duplicate()
		for pair2: int in pairs:
			var a2 := pair2 / k
			var b2 := pair2 % k
			var seeds: Array = links[pair2]
			var best := -1
			var best_s := -1.0
			for m in k:
				if m == a2 or m == b2 or odd_ones[m] != 0 or (ok[a2] as PackedByteArray)[m] == 0 or (ok[b2] as PackedByteArray)[m] == 0:
					continue
				var s := 0.0
				for o2: int in seeds:
					s += _own_fit(sel_defs[m], o2)
				if s > best_s:
					best_s = s
					best = m
			if best < 0:
				at_odds += seeds.size() / 2
				continue
			var seen := {}
			var open: Array = []
			for o3: int in seeds:
				if not seen.has(o3):
					seen[o3] = 0
					open.append(o3)
			var head := 0
			while head < open.size():
				var c: int = open[head]
				head += 1
				if hold[c] == 0 and (win[c] == a2 or win[c] == b2) and counts[win[c]] > keep:
					counts[win[c]] -= 1
					counts[best] += 1
					win[c] = best
				if int(seen[c]) >= steps:
					continue
				for e2: int in _beside(c):
					if not seen.has(e2) and (src[e2] == a2 or src[e2] == b2):
						seen[e2] = int(seen[c]) + 1
						open.append(e2)
	stats["lands_at_odds"] = at_odds


## How near a node's climate is to the middle of a land's own, 0..1: which land lies best between two others.
func _own_fit(d: Dictionary, o: int) -> float:
	var tr: Array = d["temperature_c"]
	var rr: Array = d["rainfall"]
	var dt := absf(g_t[o] - (float(tr[0]) + float(tr[1])) * 0.5) / maxf(float(tr[1]) - float(tr[0]), 1.0)
	var dr := absf(g_r[o] - (float(rr[0]) + float(rr[1])) * 0.5) / maxf(float(rr[1]) - float(rr[0]), 0.1)
	return 1.0 / (1.0 + dt * dt + dr * dr)


## The wide country: a piece of a land smaller than this goes to the land it touches most, unless it is the largest of its kind or was
## laid over the land on purpose (an oasis). So a rider crosses a few wide lands and not a quilt.
func _no_scraps(win: PackedInt32Array, k: int, hold: PackedByteArray, odd_ones: PackedByteArray, km2: float) -> void:
	var least := int(km2 * 1.0e6 / (cell * cell))
	var largest := _pieces(win, k)
	var seen := PackedByteArray()
	seen.resize(n * n)
	var gone := 0
	for o in n * n:
		if seen[o] == 1:
			continue
		var b := win[o]
		var piece := PackedInt32Array([o])
		seen[o] = 1
		var touch := PackedInt32Array()
		touch.resize(k)
		var held := hold[o] == 1
		var head := 0
		while head < piece.size():
			var c := piece[head]
			head += 1
			held = held or hold[c] == 1
			for e: int in _beside(c):
				if win[e] != b:
					touch[win[e]] += 1
				elif seen[e] == 0:
					seen[e] = 1
					piece.append(e)
		if piece.size() >= least or held or odd_ones[b] == 2 or piece.size() == largest[b]:
			continue
		var to := -1
		for si in k:
			if touch[si] > 0 and odd_ones[si] == 0 and (to < 0 or touch[si] > touch[to]):
				to = si
		if to < 0:
			continue
		for c2 in piece:
			win[c2] = to
		gone += 1
	stats["scraps"] = gone


## How many nodes the largest whole piece of each of `k` lands has.
func _pieces(win: PackedInt32Array, k: int) -> PackedInt32Array:
	var most := PackedInt32Array()
	most.resize(k)
	var seen := PackedByteArray()
	seen.resize(n * n)
	var q := PackedInt32Array()
	q.resize(n * n)
	for o in n * n:
		if seen[o] == 1:
			continue
		var b := win[o]
		var tail := 1
		var head := 0
		q[0] = o
		seen[o] = 1
		while head < tail:
			var c := q[head]
			head += 1
			var i := c % n
			if i > 0 and seen[c - 1] == 0 and win[c - 1] == b:
				seen[c - 1] = 1
				q[tail] = c - 1
				tail += 1
			if i < n - 1 and seen[c + 1] == 0 and win[c + 1] == b:
				seen[c + 1] = 1
				q[tail] = c + 1
				tail += 1
			if c >= n and seen[c - n] == 0 and win[c - n] == b:
				seen[c - n] = 1
				q[tail] = c - n
				tail += 1
			if c < n * n - n and seen[c + n] == 0 and win[c + n] == b:
				seen[c + n] = 1
				q[tail] = c + n
				tail += 1
		most[b] = maxi(most[b], tail)
	return most


func _build_biomes() -> Dictionary:
	var rb: Dictionary = rules["biomes"]
	var rc: Dictionary = rules["climate"]
	var basin_biome := String(basin["biome"])
	var enabled: Array = knobs.get("biomes_enabled", ["*"])
	var all := enabled.has("*")
	var user_w: Dictionary = knobs.get("biome_weights", {})

	# Eligible biomes (registry order = sorted by id). An inland valley has no coast.
	var elig: Array = []
	var elig_w := PackedFloat64Array()
	for def: Variant in biome_defs:
		var d: Dictionary = def
		var id := String(d["id"])
		var w := float(d["default_weight"]) * clampf(float(user_w.get(id, 1.0)), 0.0, 10.0)
		var is_basin := id == basin_biome
		if String(d.get("coast", "any")) == "required" and not is_basin:
			continue
		if is_basin:
			elig.append(d)
			elig_w.append(maxf(w, 0.5))
		elif all and not enabled.has(id) and _off_climate(d) > float((rules["biomes"] as Dictionary)["step_of_warmth_c"]):
			continue                       # no savanna in a frozen world, however warm a valley of it
		elif (all or enabled.has(id)) and w > 0.0:
			elig.append(d)
			elig_w.append(w)
	if elig.is_empty():
		var data1 := PackedByteArray()
		data1.resize(n * n)
		data1.fill(P.WEIGHT_SUM)
		g_dom.resize(n * n)
		g_dom.fill(0)
		sel_defs = [{"id": basin_biome, "habitability": 1.0, "pois": []}]
		return {"ids": [basin_biome], "cell_m": cell, "n": n, "origin": -half, "data": data1, "share": [1.0]}

	# Climate per node.
	var spread := clampf(float(knobs.get("climate_spread", 1.0)), 0.0, 3.0)
	var mean_c := float(knobs.get("climate_c", 9.0))
	var axis := String(knobs.get("climate_axis", "north_south"))
	var rain_mul := clampf(float(knobs.get("rainfall", 1.0)), 0.0, 3.0)
	var fidelity := clampf(float(knobs.get("biome_climate_fidelity", 0.75)), 0.0, 1.0)
	var alt_base := float(rc["altitude_base_m"])
	var alt_scale := float(rc["altitude_scale"])
	var lapse := float(rc["lapse_c_per_km"])
	var temp_n := LatticeNoise.new(seed, RealmRng.STREAM_WG_CLIMATE, 1, half, float(rc.get("warmth_wave_m", 700.0)))
	var rain_n := LatticeNoise.new(seed, RealmRng.STREAM_WG_CLIMATE, 2, half, float(rc.get("rain_wave_m", 600.0)))
	var h_ref := float(r_sy[r_sy.size() - 1])
	# The longer the country, the further apart its ends in warmth and rain; how wet a world is goes by its climate and a draw,
	# and another says which side lies in the rain shadow.
	var ends := _along(rc["ends_by_km"], half * 2.0 / 1000.0)
	var rain_mean := _along(rc["rain_by_c"], mean_c) + float(rc["rain_draw"]) * (_f01(RealmRng.STREAM_WG_CLIMATE, 1, 1) * 2.0 - 1.0)
	var lee := float(rc["rain_gradient"]) * ends * (1.0 if _f01(RealmRng.STREAM_WG_CLIMATE, 1, 2) < 0.5 else -1.0)
	g_t.resize(n * n)
	g_r.resize(n * n)
	g_e.resize(n * n)
	for j in n:
		var z := _gx(j)
		for i in n:
			var x := _gx(i)
			var o := j * n + i
			var e := alt_base + maxf(g_elev[o] - h_ref, 0.0) * alt_scale
			var g := z / half
			if axis == "radial":
				g = 1.0 - 2.0 * minf(sqrt(x * x + z * z) / half, 1.0)
			elif axis == "noise":
				g = temp_n.at(z, x) * 2.0 - 1.0
			g_e[o] = e
			g_t[o] = mean_c + spread * (float(rc["gradient_c"]) * ends * g + float(rc["noise_c"]) * (temp_n.at(x, z) * 2.0 - 1.0)) \
					- lapse * (e - alt_base) / 1000.0
			g_r[o] = clampf(rain_mean * rain_mul
					+ spread * (float(rc["rain_noise"]) * (rain_n.at(x, z) * 2.0 - 1.0) - lee * x / half)
					+ float(rc["rain_orographic"]) * clampf((e - alt_base) / 600.0, 0.0, 1.0), 0.0, 1.0)

	# Score of every eligible biome at every node: lerp(patchwork noise, climate fit, fidelity) x weight.
	var patch_wl := clampf(float(knobs.get("biome_patch_scale_km", 1.0)), 0.25, 8.0) * 1000.0 * float(rb["patch_wavelength_frac"])
	var sel := _choose_lands(elig, elig_w, fidelity, patch_wl, basin_biome, all)
	var k := sel.size()
	sel.sort()
	sel_defs = []
	var basin_idx := 0
	var scores: Array = []                 # PackedFloat64Array per chosen biome
	for si in k:
		sel_defs.append(elig[int(sel[si])])
		if String(elig[int(sel[si])]["id"]) == basin_biome:
			basin_idx = si
		var sc := PackedFloat64Array()
		sc.resize(n * n)
		_biome_scores(elig[int(sel[si])], elig_w[int(sel[si])], fidelity, patch_wl, 1, sc)
		scores.append(sc)

	# Winner per node, with a bias raised for biomes that would otherwise have no meaningful area.
	var hold := PackedByteArray()          # 1 where the basin's own look rules
	hold.resize(n * n)
	var hold_gain := PackedFloat64Array()  # the basin's biome is favoured out to a little beyond the basin
	hold_gain.resize(n * n)
	var hold_r := basin_half * float(rb["basin_core_frac"])
	var hold_out := basin_half * float(rb["basin_reach_frac"])
	var hold_n := LatticeNoise.new(seed, RealmRng.STREAM_WG_BIOMES, 0, half, 180.0)
	for j in n:
		for i in n:
			var rad_m := sqrt(_gx(i) * _gx(i) + _gx(j) * _gx(j))
			hold[j * n + i] = 1 if rad_m < hold_r else 0
			hold_gain[j * n + i] = 1.0 + float(rb["basin_gain"]) * (1.0 - _sstep(hold_r, hold_out * (0.8 + 0.4 * hold_n.at(_gx(i), _gx(j))), rad_m))
	var bias := PackedFloat64Array()
	bias.resize(k)
	bias.fill(1.0)
	var win := PackedInt32Array()
	win.resize(n * n)
	var min_share := minf(_least_share(), 0.6 / float(k))
	var most: Array = []                   # no land takes the whole country, and a strange one stays a place in it
	for si in k:
		most.append(float(rb["strange_most"] if (rb["strange"] as Array).has(String(sel_defs[si]["id"])) and all else rb["most_share"]))
	var odd_ones := PackedByteArray()
	for si in k:
		odd_ones.append(1 if float(most[si]) < float(rb["most_share"]) else 0)
	var counts := PackedInt32Array()
	var tally := PackedInt32Array()
	tally.resize(k)
	for _round in int(rb["balance_rounds"]) + 1:
		var top_s := PackedFloat64Array()      # land by land, so that each one's scores are fetched once and not once a node
		top_s.resize(n * n)
		top_s.fill(-1.0)
		win.fill(basin_idx)
		for si in k:
			var own_s: PackedFloat64Array = scores[si]
			var own_b := bias[si]
			var home := si == basin_idx
			for o in n * n:
				var s := own_s[o] * own_b
				if home:
					s *= hold_gain[o]
				if s > top_s[o]:
					top_s[o] = s
					win[o] = si
		for o in n * n:
			if hold[o] != 0:
				win[o] = basin_idx
		# Remove specks: a node that is nearly alone among its 8 neighbours takes their majority.
		for _pass in int(rb["speck_passes"]):
			var src := win.duplicate()
			for j in range(1, n - 1):
				for i in range(1, n - 1):
					var o := j * n + i
					if hold[o] == 1:
						continue
					var own := src[o]              # with three beside it of its own kind it is no speck, and most nodes have eight
					if int(src[o - 1] == own) + int(src[o + 1] == own) + int(src[o - n] == own) + int(src[o + n] == own) \
							+ int(src[o - n - 1] == own) + int(src[o - n + 1] == own) + int(src[o + n - 1] == own) + int(src[o + n + 1] == own) > 2:
						continue
					tally.fill(0)
					for dj in range(-1, 2):
						for di in range(-1, 2):
							tally[src[o + dj * n + di]] += 1
					if tally[src[o]] <= 3:
						var best := src[o]
						for si in k:
							if tally[si] > tally[best]:
								best = si
						win[o] = best
		# A biome left without a meaningful area gets a stronger bias and the field is decided again.
		counts = PackedInt32Array()
		counts.resize(k)
		for o in n * n:
			counts[win[o]] += 1
		var low := false
		for si in k:
			if float(counts[si]) / float(n * n) < min_share:
				bias[si] *= float(rb["balance_gain"])
				low = true
			elif (k > 4 or odd_ones[si] == 1) and si != basin_idx and float(counts[si]) / float(n * n) > float(most[si]):
				bias[si] /= 1.0 + (float(rb["balance_gain"]) - 1.0) * 0.5
				low = true
		if not low:
			break
	_give_back(win, scores, bias, most, odd_ones, basin_idx, hold)

	# Guarantee: a biome that still leads on too little ground, or on scraps none of which is a walk of its own, gets one
	# coherent patch where it fits best.
	var need := int(ceilf(min_share * float(n * n)))
	var locked := hold.duplicate()
	var reach_m := sqrt(float(need)) * cell
	var whole := float(rb["piece_km2"]) * 1.0e6 / (cell * cell)
	for _iter in 2 * k:
		counts = PackedInt32Array()
		counts.resize(k)
		for o in n * n:
			counts[win[o]] += 1
		var pieces := _pieces(win, k)
		var poor := -1
		var least := 1.0
		for si in k:
			var has := minf(float(counts[si]) / float(need), float(pieces[si]) / whole if si != basin_idx else 1.0)
			if has < least:
				least = has
				poor = si
		if poor < 0:
			break
		var sc: PackedFloat64Array = scores[poor]
		var seed_o := -1
		var top := -1.0
		for o in n * n:
			if locked[o] == 0 and sc[o] > top:
				top = sc[o]
				seed_o = o
		if seed_o < 0:
			break
		var sx := _gx(seed_o % n)
		var sz := _gx(seed_o / n)
		var rank := PackedFloat64Array()
		rank.resize(n * n)
		var open_count := 0
		for j in n:
			for i in n:
				var o := j * n + i
				if locked[o] != 0:
					rank[o] = 1.0e30
					continue
				var dx := _gx(i) - sx
				var dz := _gx(j) - sz
				rank[o] = sqrt(dx * dx + dz * dz) / reach_m * (1.3 - 0.6 * sc[o] / maxf(top, 1.0e-9))
				open_count += 1
		var sorted := rank.duplicate()
		sorted.sort()
		var cut := sorted[mini(need, open_count) - 1]
		for o in n * n:
			if rank[o] <= cut:
				win[o] = poor
				locked[o] = 1
		stats["biomes_patched"] = int(stats.get("biomes_patched", 0)) + 1

	var usual_k := k
	k = _lay_overlays(win, k, all, enabled, user_w)
	# With an overlay every land may have another number (they stay sorted by id): what is known of each goes with it.
	basin_idx = _moved[basin_idx] if basin_idx >= 0 and k > usual_k else basin_idx
	var kind_of := PackedByteArray()                # 0 a land like others, 1 a strange one, 2 laid over them
	kind_of.resize(k)
	kind_of.fill(2)
	for si in usual_k:
		kind_of[_moved[si] if k > usual_k else si] = odd_ones[si]
	odd_ones = kind_of
	_wear_back(win, k, basin_idx, hold, odd_ones)
	if rb.has("scrap_km2"):
		_no_scraps(win, k, hold, odd_ones, float(rb["scrap_km2"]))
	_whole_pieces(win, k, basin_idx, hold, odd_ones, 3.0)
	if rb.has("between_m"):
		_neighbours_agree(win, k, hold, odd_ones)
	_whole_pieces(win, k, basin_idx, hold, odd_ones, 1.6)   # what is still cut short may ask of the smaller lands too

	# Blend: box blur of the one-hot field over biomes.edge_blend_m, then bytes that add up to 255. Ragged small lands lose ground
	# in it to the wide one round them: when that takes more than half a country so, it is worn back by as much, and blended again.
	var rad := maxi(1, int(roundf(clampf(float(knobs.get("biome_edge_blend_m", 48.0)), 8.0, 256.0) / (2.0 * cell))))
	var data := PackedByteArray()
	var lead := PackedInt32Array()
	var less := PackedInt32Array()
	less.resize(k)
	for turn in 4:
		data = _blend(win, k, rad, lead)
		var wide := false
		for si in k:
			if k > 4 and odd_ones[si] == 0 and lead[si] * 2 > n * n:
				less[si] += lead[si] - n * n / 2 + n
				wide = true
		if not wide or turn == 3:
			break
		stats["lands_reblended"] = turn + 1
		_wear_back(win, k, basin_idx, hold, odd_ones, less)
	var ids: Array = []
	var share: Array = []
	for si in k:
		ids.append(String(sel_defs[si]["id"]))
		share.append(P.q1024(float(lead[si]) / float(n * n)))
	return {"ids": ids, "cell_m": cell, "n": n, "origin": -half, "data": data, "share": share}


## The share of each of `k` lands at every node (bytes that add up to P.WEIGHT_SUM), the one that leads there into g_dom, and how
## many nodes each leads on into `lead`.
func _blend(win: PackedInt32Array, k: int, rad: int, lead: PackedInt32Array) -> PackedByteArray:
	lead.resize(k)
	lead.fill(0)
	var acc := PackedFloat64Array()
	acc.resize(n * n * k)
	var tmp := PackedInt32Array()
	tmp.resize(n * n * k)
	for j in n:
		for i in n:
			var o := (j * n + i) * k
			for d in range(-rad, rad + 1):
				tmp[o + win[j * n + clampi(i + d, 0, n - 1)]] += 1
	for j in n:
		for i in n:
			var o := (j * n + i) * k
			for d in range(-rad, rad + 1):
				var so := (clampi(j + d, 0, n - 1) * n + i) * k
				for si in k:
					acc[o + si] += float(tmp[so + si])
	var data := PackedByteArray()
	data.resize(n * n * k)
	g_dom.resize(n * n)
	var full := (2 * rad + 1) * (2 * rad + 1)
	for o in n * n:
		var base := o * k
		var used := 0
		var best := 0
		for si in k:
			var wv := int(acc[base + si]) * P.WEIGHT_SUM / full
			data[base + si] = wv
			used += wv
			if acc[base + si] > acc[base + best]:
				best = si
		data[base + best] = int(data[base + best]) + (P.WEIGHT_SUM - used)
		g_dom[o] = best
		lead[best] += 1
	return data


## Overlay biomes (inputs.overlays) laid over their hosts, one ragged patch each: whether one comes is a draw against
## OVERLAY_P x biomes.overlay_rate cubed (none at 0, now and then a wide valley has one at 1, nearly every valley one or
## two at 2); some have a chance of their own (rules biomes.overlay_p: a desert mostly has its oasis). A patch keeps out of the
## basin's reach and off the bounds, and is made to fit between the two. Returns the new count of biomes.
const OVERLAY_P := 0.12
const OVERLAY_KEY := 40                # this draw's keys in the biome stream
var _moved := PackedInt32Array()              # the last overlays' new number for each land there was

func _lay_overlays(win: PackedInt32Array, k: int, all: bool, enabled: Array, user_w: Dictionary) -> int:
	var rate := clampf(float(knobs.get("biome_overlay_rate", 1.0)), 0.0, 4.0)
	if rate <= 0.0:
		return k
	var taken := {}                        # node -> overlay index
	var come: Array = []
	var own_p: Dictionary = (rules["biomes"] as Dictionary).get("overlay_p", {})
	var clear_m := basin_half * float((rules["biomes"] as Dictionary)["basin_reach_frac"]) + 80.0
	for oi in (_overlays as Array).size():
		var ov: Dictionary = _overlays[oi]
		var id := String(ov["def"]["id"])
		if bool(ov.get("asked", false)) and rate <= 1.0:
			continue
		var w := clampf(float(user_w.get(id, 1.0)), 0.0, 10.0)
		if (not all and not enabled.has(id)) or _f01(RealmRng.STREAM_WG_BIOMES, OVERLAY_KEY, oi) >= float(own_p.get(id, OVERLAY_P)) * rate * rate * rate * w:
			continue
		var hosts: Array = ov["hosts"]
		var host_ok := PackedByteArray()
		for si in k:
			host_ok.append(1 if hosts.has("*") or hosts.has(String(sel_defs[si]["id"])) else 0)
		var want := int(ceilf(maxf(float(ov["max_share"]), 0.035) * float(n * n)))
		var reach := sqrt(float(want) / 3.14159265) * cell
		if reach > (half - clear_m) * 0.34:
			reach = maxf((half - clear_m) * 0.34, 60.0)
			want = int(3.14159265 * reach * reach / (cell * cell))
		var fray := LatticeNoise.new(seed, RealmRng.STREAM_WG_BIOMES, OVERLAY_KEY + 1 + oi, half, 160.0)
		for t in 40:
			var c := Vector2(_f01(RealmRng.STREAM_WG_BIOMES, OVERLAY_KEY + 1 + oi, 1, t), _f01(RealmRng.STREAM_WG_BIOMES, OVERLAY_KEY + 1 + oi, 2, t)) * 2.0 - Vector2.ONE
			c *= half - reach * 1.6
			if maxf(absf(c.x), absf(c.y)) < clear_m + reach:
				continue
			var cells: Array = []
			var ok := true
			for j in n:
				for i in n:
					var dx := _gx(i) - c.x
					var dz := _gx(j) - c.y
					var dr := sqrt(dx * dx + dz * dz)
					if dr < reach * (0.75 + 0.5 * fray.at(_gx(i), _gx(j))):
						var o := j * n + i
						if taken.has(o) or (host_ok[win[o]] == 0 and dr < reach * 0.5):
							ok = false
							break
						if host_ok[win[o]] == 1:
							cells.append(o)
				if not ok:
					break
			if not ok or cells.size() < want / 2:
				continue
			for o2: int in cells:
				taken[o2] = come.size()
			come.append(ov["def"])
			break
	if come.is_empty():
		return k
	# The plan's biomes stay sorted by id: every index moves with its record.
	var was := sel_defs.duplicate()
	was.append_array(come)
	var order: Array = range(was.size())
	order.sort_custom(func(a: int, b: int) -> bool: return String(was[a]["id"]) < String(was[b]["id"]))
	var to := PackedInt32Array()
	to.resize(was.size())
	sel_defs = []
	for q in order.size():
		to[int(order[q])] = q
		sel_defs.append(was[int(order[q])])
	for o3 in n * n:
		win[o3] = to[k + int(taken[o3])] if taken.has(o3) else to[win[o3]]
	_moved = to
	stats["overlays"] = come.size()
	return was.size()


# ===================================================================== Hamlets

## The Chronicle settlement that is home: the one asked for, else the lowest id. Sets focus_id.
func _focus() -> Dictionary:
	var focus := {}
	for s: Variant in settlements:
		if int((s as Dictionary)["id"]) == focus_id:
			focus = s
	if focus.is_empty() and not settlements.is_empty():
		focus = settlements[0]
		for s: Variant in settlements:
			if int((s as Dictionary)["id"]) < int(focus["id"]):
				focus = s
	focus_id = int(focus.get("id", 0))
	return focus


## Every other settlement, the nearest to `focus` first.
func _by_distance(focus: Dictionary) -> Array:
	var others: Array = []
	for s: Variant in settlements:
		if int((s as Dictionary)["id"]) != focus_id:
			others.append(s)
	var fx := int(focus.get("x", 0))
	var fz := int(focus.get("z", 0))
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := (int(a["x"]) - fx) * (int(a["x"]) - fx) + (int(a["z"]) - fz) * (int(a["z"]) - fz)
		var db := (int(b["x"]) - fx) * (int(b["x"]) - fx) + (int(b["z"]) - fz) * (int(b["z"]) - fz)
		if da != db:
			return da < db
		return int(a["id"]) < int(b["id"]))
	return others


func _place_hamlets(biome_field: Dictionary) -> Array:
	var kinds: Dictionary = rules["kinds"]
	var hr: Dictionary = rules["hamlets"]
	var ids: Array = biome_field["ids"]

	# The hub and the Chronicle settlements nearest to it.
	var focus := _focus()
	var others := _by_distance(focus)
	var fx := int(focus.get("x", 0))
	var fz := int(focus.get("z", 0))
	if rules.has("far"):
		others = near_places
	var area_factor := (near_half / 1000.0) * (near_half / 1000.0)
	var count := int(hr["min_outlying"])
	if float(knobs.get("settlement_density", 1.0)) * area_factor >= float(hr["density_for_max"]):
		count = int(hr["max_outlying"])

	var out: Array = [{
		"id": "hub", "kind": String(kinds["hamlet"]), "hub": true, "settlement_id": focus_id,
		"name": String(focus.get("name", "")), "synthetic": focus_id == 0, "pos": Vector2.ZERO,
		"radius_m": P.q16(float(basin.get("hub_radius_m", 54.0))), "ground_y": P.q16(float(basin.get("hub_ground_y", 0.0))),
		"biome": String(ids[g_dom[(n >> 1) * n + (n >> 1)]]), "culture": String(focus.get("culture", "")),
		"population": int(focus.get("population", 0)), "tier": int(focus.get("tier", 0)), "node": "hub",
	}]

	var scale := minf(1.0, near_half / 1000.0)
	var spacing := float(hr["min_spacing_m"]) * scale
	var max_slope := float(hr["max_slope"])
	var edge_margin := float(hr["edge_margin_m"]) * scale
	var basin_clear := float(hr["basin_clear_m"]) * scale
	var river_clear := float(hr["river_clear_m"])
	var used_biomes := {}
	var seats_used := {}
	var placed_pos: Array[Vector2] = []
	var unplaced := 0
	var off := int(roundf((half - near_half) / cell))      # home's own hamlets are sought in home's own square
	for hk in count:
		var rec: Dictionary = others[hk] if hk < others.size() else {}
		var radius := 0.0
		var bx := float(int(rec.get("x", 0)) - fx)
		var bz := float(int(rec.get("z", 0)) - fz)
		if rec.is_empty() or (bx == 0.0 and bz == 0.0):
			bx = _f01(RealmRng.STREAM_WG_SITE_FOUNDING, hk + 1, 1) * 2.0 - 1.0
			bz = _f01(RealmRng.STREAM_WG_SITE_FOUNDING, hk + 1, 2) * 2.0 - 1.0
		var bearing := _unit(bx, bz)
		var shaped := hr.has("seats")                          # a country with the villages' own shapes (village_shapes.json, RegionSwitch.GROUNDED)
		var ring := float(hr["ring_frac"]) * near_half * (1.0 + float(hr["ring_jitter_frac"]) * (_f01(RealmRng.STREAM_WG_SITE_FOUNDING, hk + 1, 3) * 2.0 - 1.0))
		# Where such a place is founded: on level land, on a bank, on a slope, under a hill. Not two running alike while others wait.
		# Only a village lays itself out by such ground (VillageShape), and a hamlet that is a quarter (Quarter.lay); a town needs the level.
		var seat := _draw_seat(hk, seats_used) if shaped and (tool_villages.has(hk) or (hr["seat_tiers"] as Array).has(float(int(rec.get("tier", 0))))) else "level"
		var best := -1
		var best_s := -1.0e30
		var relax := 1.0
		for attempt in (5 if seat != "level" else 4):
			var lies: Dictionary = (hr["seats"] as Dictionary)[seat] if shaped else {}
			var full := P.q16(clampf(float(hr["radius_base_m"]) + float(hr["radius_per_tier_m"]) * float(int(rec.get("tier", 0)))
					+ sqrt(float(maxi(int(rec.get("population", 0)), 0))) * 0.5, float(hr["radius_base_m"]), float(hr["radius_max_m"])))
			radius = P.q16(minf(full, float(lies.get("level_m", 999.0))))       # so much of it is levelled; the rest follows the land
			river_clear = float(lies.get("river_clear_m", hr["river_clear_m"]))
			var wants := lies.has("river_m") or lies.has("slope") or lies.has("hill_m")
			for j in range(off, n - off):
				var z := _gx(j)
				for i in range(off, n - off):
					var x := _gx(i)
					var cheb := maxf(absf(x), absf(z))
					if cheb + radius + edge_margin > near_half or cheb - radius < basin_half + basin_clear:
						continue
					var o := j * n + i
					if g_redge[o] < radius + river_clear:
						continue
					if not wants and _slope(i, j) > max_slope * relax:
						continue
					if wants and not _seat_ok(lies, i, j, o):
						continue
					var near := false
					for pp: Vector2 in placed_pos:
						if (pp.x - x) * (pp.x - x) + (pp.y - z) * (pp.y - z) < spacing * spacing / (relax * relax):
							near = true
							break
					if near:
						continue
					var rough := _pad_range(i, j, radius) / (2.0 * radius)
					if rough > (float(lies["rough"]) if lies.has("rough") else max_slope * relax):
						continue
					var r := sqrt(x * x + z * z)
					var def: Dictionary = sel_defs[g_dom[o]]
					var wet := g_redge[o] - radius - river_clear
					var water := 1.0 if wet <= 200.0 else 1.0 / (1.0 + ((wet - 200.0) / 200.0) * ((wet - 200.0) / 200.0))
					var s := 1.6 * (x * bearing.x + z * bearing.y) / maxf(r, 1.0) \
							- 2.0 * absf(r - ring) / near_half \
							- (0.0 if wants else 0.8 * rough / max_slope) \
							+ 0.5 * water \
							+ 0.6 * float(def.get("habitability", 0.5)) \
							+ (0.0 if used_biomes.has(g_dom[o]) else 0.5) \
							+ 0.25 * _f01(RealmRng.STREAM_WG_SITE_FOUNDING, hk + 1, 100 + o)
					if s > best_s:
						best_s = s
						best = o
			if best >= 0:
				break
			if attempt == 0 and wants:              # no such ground where it could stand: level land, then
				seat = "level"
			else:
				relax *= 1.5
		if best < 0:
			unplaced += 1
			continue
		var bi := best % n
		var bj := best / n
		var pos := Vector2(_gx(bi), _gx(bj))
		var ground := P.q16(_level_pad(bi, bj, radius, float((hr["seats"][seat] as Dictionary).get("feather_cells", 3.0)) * cell if shaped else 0.0))
		seats_used[seat] = int(seats_used.get(seat, 0)) + 1
		placed_pos.append(pos)
		used_biomes[g_dom[best]] = true
		var hid := "hamlet_%d" % (out.size())
		out.append({
			"id": hid, "kind": String(kinds["hamlet"]), "hub": false, "settlement_id": int(rec.get("id", 0)),
			"name": String(rec.get("name", "")), "synthetic": int(rec.get("id", 0)) == 0, "pos": pos, "radius_m": radius,
			"ground_y": ground, "biome": String(ids[g_dom[best]]), "culture": String(rec.get("culture", "")),
			"population": int(rec.get("population", 0)), "tier": int(rec.get("tier", 0)), "node": hid,
		})
		if shaped:
			(out[-1] as Dictionary)["seat"] = seat
		hamlet_nodes.append(best)
	if unplaced > 0:
		stats["hamlets_unplaced"] = unplaced
	if rules.has("far"):
		_place_far(out, placed_pos, ids)
		if not the_seat.is_empty():
			for h: Dictionary in out:
				if not bool(h["hub"]) and int(h["settlement_id"]) == int(the_seat["rec"].get("id", 0)):
					h["ruled_by"] = String(the_seat["as"])
					h["realm_share"] = float((the_seat["rec"] as Dictionary).get("realm_share", 0.0))
	if hr.has("outlying") and not tool_alone:
		_place_outlying(out, ids)
	return out


## A country of quarters (rules hamlets.outlying): the souls of a place are those of its parish, and some of them live by their work in
## hamlets of their own round it: on the bank if there is one, under a hill, on a slope, on level land. Each is a place like another,
## with `of`: the id of the one it belongs to, whose Chronicle settlement it shares. A place whose ground has no room for one has fewer.
func _place_outlying(out: Array, ids: Array) -> void:
	var hr: Dictionary = rules["hamlets"]
	var ru: Dictionary = hr["outlying"]
	var seats: Dictionary = hr["seats"]
	var max_slope := float(hr["max_slope"])
	var clear := basin_half + float(hr["basin_clear_m"]) * minf(1.0, near_half / 1000.0)
	var span: Array = ru["off_m"]
	var reach := int(ceilf((float(hr["radius_max_m"]) + float(span[1])) / cell))
	for pi in range(1, out.size()):
		var home: Dictionary = out[pi]
		var most: Array = ru["by_tier"][mini(int(home["tier"]), (ru["by_tier"] as Array).size() - 1)]
		var want := int(most[0]) + int(_f01(RealmRng.STREAM_WG_SITE_FOUNDING, 300 + pi, 0) * float(int(most[1]) - int(most[0]) + 1))
		var souls := int(home["population"])
		var share := clampi(int(float(souls) * float(ru["share"])), int(ru["souls"][0]), int(ru["souls"][1]))
		want = mini(want, int(float(souls) * 0.5 / float(share)))      # half the parish at least lives at its middle
		var at: Vector2 = home["pos"]
		var ci := hamlet_nodes[pi - 1] % n
		var cj := hamlet_nodes[pi - 1] / n
		var taken: Array[Vector2] = []           # which way its hamlets lie so far
		for seat: String in ru["seats"]:
			if taken.size() >= want:
				break
			var lies: Dictionary = seats[seat]
			var radius := P.q16(minf(float(ru["radius_m"]), float(lies.get("level_m", 999.0))))
			var river_clear := float(lies.get("river_clear_m", hr["river_clear_m"]))
			var wants := lies.has("river_m") or lies.has("slope") or lies.has("hill_m")
			var best := -1
			var best_s := -1.0e30
			for j in range(maxi(cj - reach, 0), mini(cj + reach + 1, n)):
				for i in range(maxi(ci - reach, 0), mini(ci + reach + 1, n)):
					var p := Vector2(_gx(i), _gx(j))
					var far_m := p.distance_to(at)
					var o := j * n + i
					if far_m < float(home["radius_m"]) + float(span[0]) or far_m > float(home["radius_m"]) + float(span[1]):
						continue
					var cheb := maxf(absf(p.x), absf(p.y))
					if cheb + radius + float(ru["edge_m"]) > near_half and not rules.has("far") or cheb + radius + float(ru["edge_m"]) > half or cheb - radius < clear:
						continue
					if g_redge[o] < radius + river_clear or (_seat_ok(lies, i, j, o) if wants else _slope(i, j) <= max_slope) == false:
						continue
					if _pad_range(i, j, radius) / (2.0 * radius) > float(lies.get("rough", max_slope)):
						continue
					var way := (p - at) / far_m
					if taken.any(func(w: Vector2) -> bool: return w.dot(way) > float(ru["apart_cos"])):
						continue
					if out.any(func(h: Dictionary) -> bool: return h != home and (h["pos"] as Vector2).distance_to(p) < float(h["radius_m"]) + radius + float(ru["clear_m"])):
						continue
					var s := -far_m / float(span[1]) + float(ru["wander"]) * _f01(RealmRng.STREAM_WG_SITE_FOUNDING, 300 + pi, 100 + o)
					if s > best_s:
						best_s = s
						best = o
			if best < 0:
				continue
			var pos := Vector2(_gx(best % n), _gx(best / n))
			taken.append((pos - at).normalized())
			var hid := "hamlet_%d" % out.size()
			out.append({
				"id": hid, "kind": String((rules["kinds"] as Dictionary)["hamlet"]), "hub": false, "settlement_id": int(home["settlement_id"]),
				"name": String(home["name"]), "synthetic": bool(home["synthetic"]), "pos": pos, "radius_m": radius,
				"ground_y": P.q16(_level_pad(best % n, best / n, radius, float(lies.get("feather_cells", 1.5)) * cell)),
				"biome": String(ids[g_dom[best]]), "culture": String(home["culture"]),
				"population": share, "tier": 0, "node": hid, "seat": seat, "of": String(home["id"]),
			})
			hamlet_nodes.append(best)
			home["population"] = int(home["population"]) - share
		if taken.size() < want:
			stats["outlying_unplaced"] = int(stats.get("outlying_unplaced", 0)) + want - taken.size()


## The wide country's choice (rules `far`), from the Chronicle alone: home's own hamlets (the nearest places below a town, as many as
## ever), the nearest real town and the nearest real city by their own tier, whatever lies between, and villages along and round
## the way. Nothing is invented: a world without a town or a city sends its greatest place in that part (stats.far_stands_in).
## Bearings are true; distances are shorter than the Chronicle's, but their order is kept: of town and city the nearer one stands
## in the first band and the farther one in the second, and a village stands between those it lies between.
## Returns the least half side that holds town and city.
func _choose_far(km: float) -> float:
	var fr: Dictionary = rules["far"]
	var hr: Dictionary = rules["hamlets"]
	var focus := _focus()
	var others := _by_distance(focus)
	var fx := int(focus.get("x", 0))
	var fz := int(focus.get("z", 0))
	var town_tier := int(fr["town_tier"])
	var ends: Array = [{}, {}]                # the town, the city
	the_seat = _choose_seat(others) if fr.has("seat") else {}
	if not the_seat.is_empty() and int(the_seat["rec"].get("tier", 0)) >= town_tier:
		ends[1 if int(the_seat["rec"].get("tier", 0)) > town_tier else 0] = the_seat["rec"]
	var roles: Array = ["town", "city"]
	for part2: int in [1, 0]:                # the city first: in a world without one its greatest town takes that part, and is not the town too
		for r: Dictionary in others:
			var t := int(r.get("tier", 0))
			if (ends[part2] as Dictionary).is_empty() and r != ends[1 - part2] and (t > town_tier if part2 == 1 else t == town_tier):
				ends[part2] = r
		if not (ends[part2] as Dictionary).is_empty():
			continue
		var great := {}                      # the greatest of what is left: by tier, then people, then nearness
		for r2: Dictionary in others:
			if r2 == ends[1 - part2]:
				continue
			if great.is_empty() or int(r2.get("tier", 0)) > int(great.get("tier", 0)) \
					or int(r2.get("tier", 0)) == int(great.get("tier", 0)) and int(r2.get("population", 0)) > int(great.get("population", 0)):
				great = r2
		ends[part2] = great
		if not great.is_empty():
			(stats.get_or_add("far_stands_in", {}) as Dictionary)[String(roles[part2])] = int(great["id"])
	# Home's own: the nearest that are neither and no towns themselves; where there are too few, whatever is nearest.
	var area := near_half / 1000.0 * near_half / 1000.0
	var count := int(hr["max_outlying"]) if float(knobs.get("settlement_density", 1.0)) * area >= float(hr["density_for_max"]) else int(hr["min_outlying"])
	near_places = []
	for small: bool in [true, false]:
		for r3: Dictionary in others:
			if near_places.size() < count and not near_places.has(r3) and not ends.has(r3) and (int(r3.get("tier", 0)) < town_tier or not small):
				near_places.append(r3)
	near_places.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return others.find(a) < others.find(b))
	# Town and city, by their rank. How far within its band is by the size of the world, and a little by a draw.
	var f := _along(fr["band_by_km"], km)
	var order: Array = [0, 1]
	if others.find(ends[1]) < others.find(ends[0]):
		order = [1, 0]
	far_places = []
	var need := near_half
	var marks: Array = []                    # [the Chronicle's distance, the country's]
	var last_near := 0.0
	for r4: Dictionary in near_places:
		last_near = maxf(last_near, _far_off(r4, fx, fz))
	marks.append([last_near, float(fr["first_village_m"])])
	for rank in 2:
		var rec: Dictionary = ends[order[rank]]
		var band: Array = fr["bands_m"][rank]
		var u := clampf(f + (_f01(RealmRng.STREAM_WG_SITE_FOUNDING, 41 + rank, 1) - 0.5) * float(fr["band_draw"]), 0.0, 1.0)
		var at_m := float(band[0]) + (float(band[1]) - float(band[0])) * u
		var b := _far_bearing(rec, fx, fz, 41 + rank)
		var at := Vector2(float(b.x) * at_m, float(b.y) * at_m)
		far_places.append({"rec": rec, "role": roles[order[rank]], "at": at, "lo": float(band[0]), "hi": float(band[1])})
		need = maxf(need, maxf(absf(at.x), absf(at.y)) + float((fr["seat"] if _is_great_seat(rec) else fr)["edge_m"]))
		marks.append([_far_off(rec, fx, fz), at_m])
	marks.append([float(marks[2][0]) * 2.0 + 1.0, need * 1.3])
	# Villages: the nearest first, each at its own bearing and between its neighbours in distance, as thick as `village_apart_m` lets
	# them stand; beyond the city too, where the square has room.
	var apart := float(fr["village_apart_m"]) / sqrt(clampf(float(knobs.get("settlement_density", 1.0)), 0.4, 2.0))
	var spots: Array[Vector2] = [far_places[0]["at"], far_places[1]["at"]]
	var room := need - float(fr["village_edge_m"])
	var most := int(fr["villages_max"])
	var row: Array = others
	if not the_seat.is_empty() and not ends.has(the_seat["rec"]) and not near_places.has(the_seat["rec"]):      # a ruler who lives in a village: it is chosen before every other
		row = [the_seat["rec"]] + others.filter(func(o: Dictionary) -> bool: return o != the_seat["rec"])
	for r5: Dictionary in row:
		var rules_here: bool = r5 == the_seat.get("rec")
		if most <= 0:
			break
		if near_places.has(r5) or ends.has(r5) or int(r5.get("tier", 0)) >= town_tier:
			continue
		var d5 := _far_off(r5, fx, fz)
		var m5 := float(marks[3][1])
		for q in range(1, marks.size()):
			if d5 <= float(marks[q][0]):
				var wide := maxf(float(marks[q][0]) - float(marks[q - 1][0]), 1.0)
				m5 = float(marks[q - 1][1]) + (float(marks[q][1]) - float(marks[q - 1][1])) * clampf((d5 - float(marks[q - 1][0])) / wide, 0.0, 1.0)
				break
		var b5 := _far_bearing(r5, fx, fz, 60)
		if rules_here:
			m5 = clampf(m5, near_half * float(hr["ring_frac"]) + apart * 0.6, room)
		var at5 := Vector2(float(b5.x) * m5, float(b5.y) * m5)
		if maxf(absf(at5.x), absf(at5.y)) > room or m5 < near_half * float(hr["ring_frac"]) + apart * 0.6:
			continue
		var free := true
		for sp: Vector2 in spots:
			if (sp.x - at5.x) * (sp.x - at5.x) + (sp.y - at5.y) * (sp.y - at5.y) < apart * apart:
				free = false
		if not free and not rules_here:
			continue
		spots.append(at5)
		most -= 1
		far_places.append({"rec": r5, "role": "village", "at": at5, "lo": 0.0, "hi": need * 2.0})
	return need


## The place from which a realm is ruled that he can ride to (rules `far.seat`, from country number 5 on; the rows say which places are
## one, RegionPlanInputs.with_rulers): his own realm's capital, else the nearest of a foreign one that is a town at least, else any
## that near. `reach_k`: near is as far as this many times the farther of the nearest town and the nearest city. Where no capital lies so
## near, the greatest place of his own realm (of any, where home is all there is of it) has a governor. {rec, "as": "realm" or "governor"}; {} where nobody lives.
func _choose_seat(others: Array) -> Dictionary:
	var focus := _focus()
	var fx := int(focus.get("x", 0))
	var fz := int(focus.get("z", 0))
	var town_tier := int(rules["far"]["town_tier"])
	var reach := 0.0
	for t: int in [town_tier, town_tier + 1]:
		for r: Dictionary in others:
			if int(r.get("tier", 0)) == t or t > town_tier and int(r.get("tier", 0)) > t:
				reach = maxf(reach, _far_off(r, fx, fz))
				break
	reach = reach * float(rules["far"]["seat"]["reach_k"]) if reach > 0.0 else INF
	for pass_: int in 3:
		for r2: Dictionary in others:                  # the nearest first
			if not bool(r2.get("seat", false)) or _far_off(r2, fx, fz) > reach:
				continue
			if bool(r2.get("own", false)) if pass_ == 0 else (int(r2.get("tier", 0)) >= town_tier if pass_ == 1 else true):
				return {"rec": r2, "as": "realm"}
	for own: bool in [true, false]:
		var best := {}
		for r3: Dictionary in others:
			if own and not bool(r3.get("own", false)) or _far_off(r3, fx, fz) > reach or bool(r3.get("seat", false)):
				continue
			if best.is_empty() or int(r3.get("tier", 0)) > int(best.get("tier", 0)):
				best = r3
		if not best.is_empty() and (int(best.get("tier", 0)) >= town_tier or not own):
			return {"rec": best, "as": "governor"}
	return {}


## Is this place laid with a great seat (SeatPlan.GREAT): it wants a hill, and room for the town at its foot.
func _is_great_seat(rec: Dictionary) -> bool:
	return not the_seat.is_empty() and rec == the_seat["rec"] and String(the_seat["as"]) == "realm" and int(rec.get("tier", 0)) > int(rules["far"]["town_tier"])


func _far_off(rec: Dictionary, fx: int, fz: int) -> float:
	var dx := float(int(rec.get("x", 0)) - fx)
	var dz := float(int(rec.get("z", 0)) - fz)
	return sqrt(dx * dx + dz * dz)


func _far_bearing(rec: Dictionary, fx: int, fz: int, key: int) -> Vector2:
	var bx := float(int(rec.get("x", 0)) - fx)
	var bz := float(int(rec.get("z", 0)) - fz)
	if rec.is_empty() or bx == 0.0 and bz == 0.0:
		bx = _f01(RealmRng.STREAM_WG_SITE_FOUNDING, key, 5) * 2.0 - 1.0
		bz = _f01(RealmRng.STREAM_WG_SITE_FOUNDING, key, 6) * 2.0 - 1.0
	return _unit(bx, bz)


## Finds the ground for each far place, near the spot its bearing and rank ask for. A town or a city always finds one: where no
## ground is level enough it takes the most level there is.
func _place_far(out: Array, placed: Array[Vector2], ids: Array) -> void:
	var fr: Dictionary = rules["far"]
	var hr: Dictionary = rules["hamlets"]
	var kinds: Dictionary = rules["kinds"]
	var max_slope := float(hr["max_slope"])
	var river_clear := float(hr["river_clear_m"])
	var spacing := float(hr["min_spacing_m"])
	var clear := basin_half + float(hr["basin_clear_m"])
	for fk in far_places.size():
		var fp: Dictionary = far_places[fk]
		var rec: Dictionary = fp["rec"]
		var tier := int(rec.get("tier", 0))
		var most: Array = fr["radius_max_by_tier"]
		var t_i := mini(tier, most.size() - 1)
		var outline := float(fr["outline_by_tier"][t_i])      # how far its houses and wall may reach, and how much the land may rise and fall in there
		var relief := float(fr["relief_by_tier"][t_i])
		var seat_ground := _is_great_seat(rec)
		if seat_ground:
			outline = float(fr["seat"]["great_outline_m" if float(rec.get("realm_share", 0.0)) >= float(fr["seat"]["great_share"]) else "outline_m"])
			relief = float(fr["seat"]["relief_m"])
		var radius := P.q16(clampf(float(hr["radius_base_m"]) + float(fr["radius_per_tier_m"]) * float(tier)
				+ sqrt(float(maxi(int(rec.get("population", 0)), 0))) * 0.5, float(hr["radius_base_m"]), float(most[mini(tier, most.size() - 1)])))
		var at: Vector2 = fp["at"]
		var great := String(fp["role"]) != "village"
		var best := -1
		var best_s := -1.0e30
		var relax := 1.0
		var window := float(fr["window_m"])
		var why := ""
		for ask_why: String in (_whys(fk, rec, String(fp["role"]), out) if fr.has("on_river") and great else []):
			if best >= 0:
				break
			why = ask_why
			if not BY_BANK.has(why):
				for ask2: Array in ([[outline, relief]] if seat_ground else []) + [[float(fr["outline_by_tier"][t_i]), float(fr["relief_by_tier"][t_i])]]:
					best = _why_site(why, fk, fp, float(ask2[0]), float(ask2[1]), placed)
					if best >= 0:
						outline = float(ask2[0])
						break
				continue
			var bank: Dictionary = fr["on_river"]
			var small := P.q16(radius * float(bank["pad_share"]))      # its level middle is less, so that its lower houses stand on the bank
			for ask: Array in ([[outline, relief]] if seat_ground else []) + [[float(fr["outline_by_tier"][t_i]), float(fr["relief_by_tier"][t_i])]]:
				best = _bank_site(fp, small, float(ask[0]), float(ask[1]), placed, bank)
				if best >= 0:
					radius = small
					outline = float(ask[0])
					break
		var on_bank := best >= 0 and BY_BANK.has(why)
		if best < 0:
			why = ""
		for turn in (0 if best >= 0 else 5):
			var last := turn == 4                # whatever its slope: the most level ground in the widest window
			if last and not great:
				break
			if seat_ground and turn == 3:        # no such hill far and wide: a city's own ground does
				outline = float(fr["outline_by_tier"][t_i])
				relief = float(fr["relief_by_tier"][t_i])
			var ci := int(roundf((float(at.x) + half) / cell))
			var cj := int(roundf((float(at.y) + half) / cell))
			var w := int(ceilf(window / cell))
			for j in range(maxi(cj - w, 0), mini(cj + w, n - 1) + 1):
				var z := _gx(j)
				for i in range(maxi(ci - w, 0), mini(ci + w, n - 1) + 1):
					var x := _gx(i)
					var away := sqrt((x - float(at.x)) * (x - float(at.x)) + (z - float(at.y)) * (z - float(at.y)))
					if away > window:
						continue
					var cheb := maxf(absf(x), absf(z))
					if cheb + outline + float(hr["edge_margin_m"]) > half or cheb - outline < clear:
						continue
					var r := sqrt(x * x + z * z)
					if r < float(fp["lo"]) or r > float(fp["hi"]):
						continue
					var o := j * n + i
					if g_redge[o] < outline + river_clear:
						continue
					if not last and _slope(i, j) > max_slope * relax:
						continue
					var near := false
					for pp: Vector2 in placed:
						if (pp.x - x) * (pp.x - x) + (pp.y - z) * (pp.y - z) < spacing * spacing:
							near = true
							break
					if near:
						continue
					var rough := _pad_range(i, j, outline) / relief      # 1 = as much as a town of this size can be built on, in terraces
					if not last and rough > relax:
						continue
					var wet := g_redge[o] - outline - river_clear
					var water := 1.0 if wet <= 200.0 else 1.0 / (1.0 + ((wet - 200.0) / 200.0) * ((wet - 200.0) / 200.0))
					var s := -2.0 * away / window - (8.0 if last else 0.8) * rough + 0.5 * water \
							+ 0.6 * float((sel_defs[g_dom[o]] as Dictionary).get("habitability", 0.5)) \
							+ 0.15 * _f01(RealmRng.STREAM_WG_SITE_FOUNDING, 100 + fk, 100 + o)
					if s > best_s:
						best_s = s
						best = o
			if best >= 0:
				break
			relax *= 1.35
			window *= 1.35
		if best < 0:
			stats["far_unplaced"] = int(stats.get("far_unplaced", 0)) + 1
			fp["node"] = -1
			continue
		fp["node"] = best
		var ground := P.q16(_level_pad(best % n, best / n, radius, maxf(3.0 * cell, radius * float(fr["feather_of_radius"])), on_bank))
		var pos := Vector2(_gx(best % n), _gx(best / n))
		placed.append(pos)
		var hid := "hamlet_%d" % out.size()
		out.append({
			"id": hid, "kind": String(kinds["hamlet"]), "hub": false, "settlement_id": int(rec.get("id", 0)),
			"name": String(rec.get("name", "")), "synthetic": int(rec.get("id", 0)) == 0, "pos": pos, "radius_m": radius,
			"ground_y": ground, "biome": String(ids[g_dom[best]]), "culture": String(rec.get("culture", "")),
			"population": int(rec.get("population", 0)), "tier": tier, "node": hid, "part": String(fp["role"]),
		})
		if fr.has("on_river") and great:
			(out[-1] as Dictionary)["founded_on"] = why if why != "" else "market"
		hamlet_nodes.append(best)


const BY_BANK: Array[String] = ["ford", "harbour"]      # whose houses go down to the river's bank: at its bridge, at its landing


## Why a town or a city may lie where it does, the likeliest first (rules far.on_river.why, from country number 5 on): a ford with its bridge, a
## harbour, a mill beside the river, a crossroads, a pass, a mine or a quarry, a spring on a hill, a shrine. What the Chronicle says of its founding
## weighs heavily (`told`), and no two places of a country have the same reason.
func _whys(fk: int, rec: Dictionary, role: String, out: Array) -> Array:
	if tool_dry:
		return []
	var on: Dictionary = rules["far"]["on_river"]
	var told: Dictionary = (on["told"] as Dictionary).get(String(rec.get("founded_for", "")), {})
	var had: Array = out.map(func(h: Dictionary) -> String: return String(h.get("founded_on", "")))
	var row: Array = []
	var kinds: Dictionary = on["why"][role]
	var ids: Array = kinds.keys()
	ids.sort()
	for k in ids.size():
		var w := float(kinds[ids[k]]) * float(told.get(ids[k], 1.0))
		if w > 0.0 and not had.has(ids[k]):
			row.append([-log(maxf(_f01(RealmRng.STREAM_WG_SITE_FOUNDING, 100 + fk + 16 * (int(rec.get("id", 0)) % 1000003), 20 + k), 1.0e-9)) / w, ids[k]])
	row.sort()
	return row.map(func(r: Array) -> String: return r[1])


## How the land lies round node `o`: the heights `m` metres off in the eight directions, over its own.
func _round_about(o: int, m: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for d: int in 8:
		var far := m / (cell * (DIAG if d % 2 == 1 else 1.0))
		var i := clampi(o % n + int(roundf(DI[d] * far)), 0, n - 1)
		var j := clampi(o / n + int(roundf(DJ[d] * far)), 0, n - 1)
		out.append(g_elev[j * n + i] - g_elev[o])
	return out


## Does the land here give a town that reason? 0 = no; more = the better.
func _gives(why: String, o: int, outline: float) -> float:
	match why:
		"mill":                              # the river runs along one side, a stone's throw off
			return 1.0 if g_redge[o] < outline * 0.62 + 60.0 else 0.0
		"pass":                              # high ground on both hands, and a way through between them
			var by := _round_about(o, outline + 60.0)
			var best := 0.0
			for k in 4:
				var flank := minf(by[k], by[k + 4])
				var through := maxf(by[(k + 2) % 8], by[(k + 6) % 8])
				best = maxf(best, flank - maxf(through, 0.0) - 4.0)
			return clampf(best / 8.0, 0.0, 1.5)
		"mine", "quarry":                    # at the foot of a steep slope that has what is dug, open ground on the other hand
			var up := _round_about(o, outline)
			var most := 0.0
			for d in 8:
				if up[(d + 4) % 8] < 3.0:
					most = maxf(most, up[d] - 6.0)
			return clampf(most / 8.0, 0.0, 1.5)
		"spring":                            # a hill that looks down on most of what lies round it
			var low := 0
			for y: float in _round_about(o, outline + 40.0):
				low += int(y < -3.0)
			return maxf(float(low - 4) / 3.0, 0.0)
	return 1.0


## The place for a town that is founded for `why`, off the river's own bank: in its band of distances from home, as near its bearing as may be. -1: none.
func _why_site(why: String, fk: int, fp: Dictionary, outline: float, relief: float, placed: Array[Vector2]) -> int:
	var hr: Dictionary = rules["hamlets"]
	var at: Vector2 = fp["at"]
	var spacing := float(hr["min_spacing_m"])
	var clear := outline * (0.5 if why == "mill" else 1.0) + float(hr["river_clear_m"])
	var max_slope := float(hr["max_slope"]) * (1.35 if why in ["mine", "quarry", "spring", "pass"] else 1.0)
	var rows: Array = []                     # [-score, node]
	for j in range(0, n, 2):                 # (every second node is near enough for a town)
		for i in range(0, n, 2):
			var o := j * n + i
			var x := _gx(i)
			var z := _gx(j)
			var cheb := maxf(absf(x), absf(z))
			var r := sqrt(x * x + z * z)
			if r < float(fp["lo"]) or r > float(fp["hi"]) or cheb + outline + float(hr["edge_margin_m"]) > half or cheb - outline < basin_half + float(hr["basin_clear_m"]):
				continue
			if g_redge[o] < clear or _slope(i, j) > max_slope:
				continue
			var gives := _gives(why, o, outline)
			if gives <= 0.0 or placed.any(func(p: Vector2) -> bool: return p.distance_squared_to(Vector2(x, z)) < spacing * spacing):
				continue
			var away := sqrt((x - float(at.x)) * (x - float(at.x)) + (z - float(at.y)) * (z - float(at.y)))
			rows.append([1.6 * away / maxf(at.length(), 1.0) - 1.2 * gives - 0.6 * float((sel_defs[g_dom[o]] as Dictionary).get("habitability", 0.5))
					- 0.15 * _f01(RealmRng.STREAM_WG_SITE_FOUNDING, 100 + fk, 100 + o), o])
	rows.sort()
	for row: Array in rows:                  # the best that a town of this size can be built on, in terraces
		if _pad_range(int(row[1]) % n, int(row[1]) / n, outline) <= relief * (1.35 if why in ["mine", "quarry", "spring", "pass"] else 1.0):
			return int(row[1])
	return -1


## Where roads cross a road goes on to either hand: a town that is there for its crossing has four ways at least, or as many as the country gives.
func _cross_ways(node: int) -> void:
	var at := _node_pos(node)
	var has: Array = []
	for o: int in adj.get(node, []):
		has.append((_node_pos(o) - at).normalized())
	for side in 8:
		if has.size() >= 4:
			return
		var dir := Vector2.from_angle(TAU * float((side * 3) % 8) / 8.0)
		if has.any(func(d: Vector2) -> bool: return d.dot(dir) > 0.35):
			continue
		var targets := PackedByteArray()
		targets.resize(n * n)
		for o2 in n * n:
			if g_net[o2] != 0:
				var off := _node_pos(o2) - at
				if off.length() > 220.0 and off.normalized().dot(dir) > 0.75:
					targets[o2] = 1
		var path := _route(node, targets, true, false, false, 2600.0)
		if path.size() < 4:
			continue
		var goes := (_node_pos(path[1]) - at).normalized()
		if has.any(func(d2: Vector2) -> bool: return d2.dot(goes) > 0.6):
			continue
		_add_path(path, RANK_LINK)
		has.append(goes)


## The bank where a far place is founded: within its own band of distances from home, wherever the river crosses it, as near its bearing as may be;
## its houses down to the water, the bridge and the landing before them. -1: no such place.
func _bank_site(fp: Dictionary, radius: float, outline: float, relief: float, placed: Array[Vector2], bank: Dictionary) -> int:
	var hr: Dictionary = rules["hamlets"]
	var at: Vector2 = fp["at"]
	var b := _unit(at.x, at.y)
	var gap: Array = bank["gap_m"]
	var spacing := float(hr["min_spacing_m"])
	var best := -1
	var best_s := -1.0e30
	for ask in 2:                            # the second time a rougher bank will do
		for j in n:
			for i in n:
				var o := j * n + i
				if g_redge[o] < radius + float(gap[0]) or g_redge[o] > radius + float(gap[1]):
					continue
				var x := _gx(i)
				var z := _gx(j)
				var cheb := maxf(absf(x), absf(z))
				var r := sqrt(x * x + z * z)
				if cheb + minf(outline, 180.0) + float(hr["edge_margin_m"]) > half or cheb - outline < basin_half + float(hr["basin_clear_m"]) or r < float(fp["lo"]) or r > float(fp["hi"]):
					continue
				if placed.any(func(p: Vector2) -> bool: return p.distance_squared_to(Vector2(x, z)) < spacing * spacing):
					continue
				var rough := _pad_range(i, j, outline) / relief
				var above := g_elev[o] - float(_river_at_z(z)[2])
				if rough > 1.0 + 0.35 * ask or above < 1.0 or above > float(bank["above_m"]):
					continue
				var s := 1.6 * (x * b.x + z * b.y) / maxf(r, 1.0) - 0.8 * rough - 0.4 * absf(r - at.length()) / maxf(float(fp["hi"]) - float(fp["lo"]), 1.0) \
						+ 0.6 * float((sel_defs[g_dom[o]] as Dictionary).get("habitability", 0.5))
				if s > best_s:
					best_s = s
					best = o
		if best >= 0:
			break
	return best


## A town on the river has a bridge: where no road crosses near it, its own lane does, and goes on to the next road beyond. A bank with no road
## beyond it that a lane could reach has its landing only.
func _town_bridges(hamlets: Array) -> void:
	var bank: Dictionary = rules["far"]["on_river"]
	for hi in range(1, hamlets.size()):
		var why := String((hamlets[hi] as Dictionary).get("founded_on", ""))
		if ["crossroads", "market"].has(why):
			_cross_ways(hamlet_nodes[hi - 1])
		if why != "ford":                    # (a harbour has its landing)
			continue
		var node := hamlet_nodes[hi - 1]
		var at := _node_pos(node)
		var side := signf(at.x - float(_river_at_z(at.y)[0]))
		var crossed := false
		var head := -1
		var least := INF
		var w := int(ceilf(float(bank["bridge_m"]) / cell))
		for dj in range(-w, w + 1):
			for di in range(-w, w + 1):
				var i := node % n + di
				var j := node / n + dj
				if i < 0 or j < 0 or i >= n or j >= n:
					continue
				var o := j * n + i
				var d := _node_pos(o).distance_to(at)
				if g_water[o] != 0:
					crossed = crossed or g_net[o] != 0 and d < float(bank["bridge_m"])
				elif signf(_node_pos(o).x - float(_river_at_z(_node_pos(o).y)[0])) != side and g_redge[o] > float(bank["head_m"]) and g_block[o] == 0 and d < least:
					least = d
					head = o
		if crossed or head < 0:
			hamlets[hi]["bridge"] = crossed
			if not crossed:
				hamlets[hi]["founded_on"] = "harbour"      # nothing to cross to: its landing is why it is there
			continue
		var over := PackedByteArray()
		over.resize(n * n)
		var any := g_net[head] != 0
		for o2 in n * n:
			if g_net[o2] != 0 and g_water[o2] == 0 and signf(_node_pos(o2).x - float(_river_at_z(_node_pos(o2).y)[0])) != side:
				over[o2] = 1
		var on := PackedInt32Array() if any else _route(head, over, false, false, false, float(bank["on_m"]))
		var to := _route_to(node, head)
		if to.size() < 2 or on.size() < 2 and not any:
			hamlets[hi]["bridge"] = false
			hamlets[hi]["founded_on"] = "harbour"
			continue
		_add_path(to, RANK_LINK)
		if on.size() >= 2:
			_add_path(on, RANK_LINK)
		hamlets[hi]["bridge"] = true


## Tools and tests only: these outlying places (0, 1, ...) are founded as villages are, whatever their records say; empty in the game.
static var tool_villages: Array = []
static var tool_dry := false            # tests: true = no town asks for the river
static var tool_alone := false          # tools: true = no hamlets round the villages, to see what they cost


## The seat a place is founded on (region_rules.json hamlets.seats): by weight, one not yet taken in this country while any is left.
func _draw_seat(hk: int, used: Dictionary) -> String:
	var seats: Dictionary = (rules["hamlets"] as Dictionary)["seats"]
	var ids: Array = seats.keys()
	ids.sort()
	var fresh: Array = ids.filter(func(id: String) -> bool: return not used.has(id))
	if fresh.is_empty():
		fresh = ids
	var sum := 0.0
	for id: String in fresh:
		sum += float((seats[id] as Dictionary)["weight"])
	var u := _f01(RealmRng.STREAM_WG_SITE_FOUNDING, hk + 1, 4) * sum
	for id2: String in fresh:
		u -= float((seats[id2] as Dictionary)["weight"])
		if u < 0.0:
			return id2
	return String(fresh[fresh.size() - 1])


## Does the ground at node (i, j) offer what the seat asks: a bank so near, a slope so steep, a hill so high beside it?
func _seat_ok(lies: Dictionary, i: int, j: int, o: int) -> bool:
	if lies.has("river_m"):
		var span: Array = lies["river_m"]
		if g_redge[o] < float(span[0]) or g_redge[o] > float(span[1]):
			return false
	if lies.has("slope"):
		var s2: Array = lies["slope"]
		var sl := _slope(i, j)
		if sl < float(s2[0]) or sl > float(s2[1]):
			return false
	if lies.has("hill_m"):
		var hs: Array = lies["hill_m"]
		var up := 0.0
		var reach := int(ceilf(64.0 / cell))
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				var d := sqrt(float(di * di + dj * dj)) * cell
				if d < 38.0 or d > 64.0 or i + di < 0 or j + dj < 0 or i + di >= n or j + dj >= n:
					continue
				up = maxf(up, g_elev[(j + dj) * n + i + di] - g_elev[o])
		if up < float(hs[0]) or up > float(hs[1]):
			return false
	return true


## Highest minus lowest design ground among the grid nodes within `radius` of node (i, j).
func _pad_range(i: int, j: int, radius: float) -> float:
	var reach := int(ceilf(radius / cell))
	var lo := 1.0e30
	var hi := -1.0e30
	for dj in range(-reach, reach + 1):
		for di in range(-reach, reach + 1):
			if float(di * di + dj * dj) * cell * cell > radius * radius:
				continue
			var h := g_elev[clampi(j + dj, 0, n - 1) * n + clampi(i + di, 0, n - 1)]
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return hi - lo


## Levels the design ground under a hamlet pad to its mean height and feathers it out; returns that height.
## `bank`: the river keeps the banks it has.
func _level_pad(i: int, j: int, radius: float, feather := 0.0, bank := false) -> float:
	var reach := int(ceilf(radius / cell))
	var total := 0.0
	var count := 0
	for dj in range(-reach, reach + 1):
		for di in range(-reach, reach + 1):
			if float(di * di + dj * dj) * cell * cell <= radius * radius:
				total += g_elev[clampi(j + dj, 0, n - 1) * n + clampi(i + di, 0, n - 1)]
				count += 1
	var ground := roundf(total / float(maxi(count, 1)) * P.Q_POS) / P.Q_POS
	if feather <= 0.0:
		feather = 3.0 * cell
	var reach2 := int(ceilf((radius + feather) / cell))
	for dj in range(-reach2, reach2 + 1):
		for di in range(-reach2, reach2 + 1):
			var jj := j + dj
			var ii := i + di
			if ii < 0 or jj < 0 or ii >= n or jj >= n:
				continue
			var d := sqrt(float(di * di + dj * dj)) * cell
			var t := 1.0 - _sstep(radius, radius + feather, d)
			if bank:
				t *= _sstep(2.0, 14.0, g_redge[jj * n + ii])
			if t > 0.0:
				var o := jj * n + ii
				g_elev[o] = g_elev[o] + (ground - g_elev[o]) * t
	return ground


# ===================================================================== Roads

const RANK_TRUNK := 0
const RANK_LINK := 1
const RANK_TRAIL := 2
const DI := [1, 1, 0, -1, -1, -1, 0, 1]
const DJ := [0, 1, 1, 1, 0, -1, -1, -1]
const DIAG := 1.4142135623730951


func _node_pos(id: int) -> Vector2:
	if id >= n * n:
		return v_pos[id - n * n]
	return Vector2(_gx(id % n), _gx(id / n))


func _edge_key(a: int, b: int) -> int:
	return mini(a, b) * 4194304 + maxi(a, b)


func _nearest_open_node(p: Vector2) -> int:
	var ci := clampi(int(roundf((float(p.x) + half) / cell)), 0, n - 1)
	var cj := clampi(int(roundf((float(p.y) + half) / cell)), 0, n - 1)
	var best := -1
	var best_d := 1.0e30
	for dj in range(-3, 4):
		for di in range(-3, 4):
			var i := ci + di
			var j := cj + dj
			if i < 0 or j < 0 or i >= n or j >= n or g_block[j * n + i] != 0 or g_water[j * n + i] != 0:
				continue
			var dx := _gx(i) - float(p.x)
			var dz := _gx(j) - float(p.y)
			var d := dx * dx + dz * dz
			if d < best_d:
				best_d = d
				best = j * n + i
	return best


func _heap_push(c: float, node: int) -> void:
	_hc.append(c)
	_hn.append(node)
	var i := _hc.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if _hc[p] < c or (_hc[p] == c and _hn[p] <= node):
			break
		_hc[i] = _hc[p]
		_hn[i] = _hn[p]
		i = p
	_hc[i] = c
	_hn[i] = node


func _heap_pop() -> void:
	# Leaves the popped entry in _pop_c / _pop_n.
	_pop_c = _hc[0]
	_pop_n = _hn[0]
	var last := _hc.size() - 1
	var c := _hc[last]
	var node := _hn[last]
	_hc.remove_at(last)
	_hn.remove_at(last)
	if last == 0:
		return
	var i := 0
	while true:
		var l := 2 * i + 1
		if l >= last:
			break
		var r := l + 1
		var m := l
		if r < last and (_hc[r] < _hc[l] or (_hc[r] == _hc[l] and _hn[r] < _hn[l])):
			m = r
		if _hc[m] < c or (_hc[m] == c and _hn[m] < node):
			_hc[i] = _hc[m]
			_hn[i] = _hn[m]
			i = m
		else:
			break
	_hc[i] = c
	_hn[i] = node


## Cheapest path over the grid from `source` to the first node with targets[node] != 0.
## water: may cross the river band (at a cost). net_only: walk existing road edges only (path length).
## discount: existing road edges are cheap. Returns the node list source..target, or empty.
func _route(source: int, targets: PackedByteArray, water: bool, net_only: bool, discount: bool, limit: float) -> PackedInt32Array:
	var rr: Dictionary = rules["roads"]
	var slope_cost := float(rr["slope_cost"])
	var river_cost := float(rr["river_cost_m"])
	var disc := float(rr["network_discount"])
	var total := n * n
	var dist := PackedFloat64Array()
	dist.resize(total)
	dist.fill(1.0e30)
	var prev := PackedInt32Array()
	prev.resize(total)
	prev.fill(-1)
	_hc = PackedFloat64Array()
	_hn = PackedInt32Array()
	dist[source] = 0.0
	_heap_push(0.0, source)
	var found := -1
	while not _hc.is_empty():
		_heap_pop()
		var cur := _pop_n
		var cc := _pop_c
		if cc > dist[cur]:
			continue
		if targets[cur] != 0 and cur != source:
			found = cur
			break
		if cc > limit:
			break
		var ci := cur % n
		var cj := cur / n
		var ch := g_elev[cur]
		for d in 8:
			var i := ci + int(DI[d])
			var j := cj + int(DJ[d])
			if i < 0 or j < 0 or i >= n or j >= n:
				continue
			var nb := j * n + i
			var step := cell if (d & 1) == 0 else cell * DIAG
			var c := step
			if net_only:
				if not edges.has(_edge_key(cur, nb)):
					continue
			else:
				if g_block[nb] != 0 and targets[nb] == 0:
					continue
				# Never cross an existing road's diagonal without a shared node (planner_rev 2).
				if (d & 1) == 1 and edges.has(_edge_key(cj * n + i, j * n + ci)):
					continue
				var wet := g_water[nb] != 0
				if wet and not water:
					continue
				c = step * g_mul[nb] + slope_cost * absf(g_elev[nb] - ch) + g_pad[nb]
				if wet:
					c += river_cost
				if discount and edges.has(_edge_key(cur, nb)):
					c = step * disc
			var nc := cc + c
			if nc < dist[nb]:
				dist[nb] = nc
				prev[nb] = cur
				_heap_push(nc, nb)
		if net_only and portals.has(cur):
			for other: int in portals:
				if other != cur and cc + portal_cost < dist[other]:
					dist[other] = cc + portal_cost
					prev[other] = cur
					_heap_push(cc + portal_cost, other)
	var path := PackedInt32Array()
	if found < 0:
		return path
	var at := found
	while at >= 0:
		path.append(at)
		at = prev[at]
	path.reverse()
	_route_cost = dist[found]
	return path


## Cheapest dry-or-bridged path from `source` to the one node `goal`, as `_route` prices it, sought towards the goal: on a wide
## country's grid a search all round it costs seconds. `along`: lanes there are cheap, as roads are in `_route`; a highroad is not.
func _route_to(source: int, goal: int, along := false) -> PackedInt32Array:
	var rr: Dictionary = rules["roads"]
	var slope_cost := float(rr["slope_cost"])
	var river_cost := float(rr["river_cost_m"])
	var disc := float(rr["network_discount"])
	var least := disc if along else 1.0
	var total := n * n
	var dist := PackedFloat64Array()
	dist.resize(total)
	dist.fill(1.0e30)
	var prev := PackedInt32Array()
	prev.resize(total)
	prev.fill(-1)
	var done := PackedByteArray()
	done.resize(total)
	_hc = PackedFloat64Array()
	_hn = PackedInt32Array()
	dist[source] = 0.0
	_heap_push(0.0, source)
	var gi := goal % n
	var gj := goal / n
	while not _hc.is_empty():
		_heap_pop()
		var cur := _pop_n
		if done[cur] != 0:
			continue
		done[cur] = 1
		if cur == goal:
			break
		var cc := dist[cur]
		var ci := cur % n
		var cj := cur / n
		var ch := g_elev[cur]
		for d in 8:
			var i := ci + int(DI[d])
			var j := cj + int(DJ[d])
			if i < 0 or j < 0 or i >= n or j >= n:
				continue
			var nb := j * n + i
			if done[nb] != 0 or g_block[nb] != 0 and nb != goal:
				continue
			if (d & 1) == 1 and edges.has(_edge_key(cj * n + i, j * n + ci)):
				continue
			var step := cell if (d & 1) == 0 else cell * DIAG
			var c := step * g_mul[nb] + slope_cost * absf(g_elev[nb] - ch) + g_pad[nb]
			if g_water[nb] != 0:
				c += river_cost
			if along and int(edges.get(_edge_key(cur, nb), RANK_TRUNK)) != RANK_TRUNK:
				c = step * disc
			if cc + c < dist[nb]:
				dist[nb] = cc + c
				prev[nb] = cur
				var hx := float(absi(i - gi))
				var hz := float(absi(j - gj))
				_heap_push(cc + c + least * cell * (maxf(hx, hz) + (DIAG - 1.0) * minf(hx, hz)), nb)
	var path := PackedInt32Array()
	if prev[goal] < 0:
		return path
	var at := goal
	while at >= 0:
		path.append(at)
		at = prev[at]
	path.reverse()
	_route_cost = dist[goal]
	return path


func _path_length(path: PackedInt32Array) -> float:
	var total := 0.0
	for i in range(path.size() - 1):
		total += _node_pos(path[i]).distance_to(_node_pos(path[i + 1]))
	return total


func _add_path(path: PackedInt32Array, rank: int) -> void:
	for i in range(path.size() - 1):
		var key := _edge_key(path[i], path[i + 1])
		if not edges.has(key):
			edges[key] = rank
			for id: int in [path[i], path[i + 1]]:
				if not adj.has(id):
					adj[id] = []
			(adj[path[i]] as Array).append(path[i + 1])
			(adj[path[i + 1]] as Array).append(path[i])
	for id: int in path:
		if id < n * n:
			g_net[id] = 1
			if _shy.has(id):
				g_mul[id] = _shy[id]


var _shy := {}                         # round a town: node -> what a step there costs for whoever finds a road there already

## Whoever comes to a town joins one of its great ways before the gate, instead of coming in beside it by a gate of his own.
func _keep_to_great_ways(hamlets: Array) -> void:
	var near := float(rules["far"]["on_river"]["join_m"])
	var w := int(ceilf(near / cell))
	for hi in range(1, hamlets.size()):
		if not (hamlets[hi] as Dictionary).has("founded_on") or hamlet_nodes[hi - 1] < 0:
			continue
		_winds[hamlet_nodes[hi - 1]] = float(WINDS.get(String(hamlets[hi]["founded_on"]), 1.0))
		_wind_m[hamlet_nodes[hi - 1]] = clampf(float(hamlets[hi]["radius_m"]) * 1.25, 80.0, WIND_M)
		if String(hamlets[hi]["founded_on"]) == "crossroads":
			continue
		var c := hamlet_nodes[hi - 1]
		for dj in range(-w, w + 1):
			for di in range(-w, w + 1):
				var i := c % n + di
				var j := c / n + dj
				if i < 0 or j < 0 or i >= n or j >= n or (di * di + dj * dj) * cell * cell > near * near:
					continue
				var o := j * n + i
				if not _shy.has(o):
					_shy[o] = g_mul[o]
					if g_net[o] == 0:
						g_mul[o] *= 5.0


## The basin's own roads, bridge and exits, as plan records.
func _basin_network() -> Dictionary:
	var kinds: Dictionary = rules["kinds"]["node"]
	var segs := int(basin["segs_per_span"])
	var nodes: Array = [{"id": "hub", "kind": String(kinds["hub"]), "pos": Vector2.ZERO, "ref": "hub"}]
	var roads: Array = []
	var exits: Array = []
	for rd: Variant in basin["roads"]:
		var d: Dictionary = rd
		var pts := P.catmull_rom(_v2a(d["ctrl"]), segs)
		roads.append({
			"id": String(d["id"]), "kind": String(d["kind"]), "half_width": P.q16(float(d["half_width"])),
			"points": pts, "length_m": P.q16(P.polyline_length(pts)), "from": String(d["from"]), "to": String(d["to"]),
			"basin": true, "bridges": [],
		})
	var bridges: Array = []
	for bd: Variant in basin["bridges"]:
		var d: Dictionary = bd
		bridges.append({
			"id": String(d["id"]), "road": String(d["road"]), "pos": P.qv(_v2(d["pos"])), "dir": P.qdir(_v2(d["dir"])),
			"length_m": P.q16(float(d["length_m"])), "half_width": P.q16(float(d["half_width"])),
			"water_y": P.q16(float(d["water_y"])), "deck_y": P.q16(float(d["deck_y"])), "basin": true,
		})
		(P.find_by_id(roads, String(d["road"]))["bridges"] as Array).append(String(d["id"]))
	for ed: Variant in basin["exits"]:
		var d: Dictionary = ed
		var kind := String(d["kind"])
		var pos := Vector2.ZERO
		var dir := Vector2(1.0, 0.0)
		if kind == "road":
			var pts: PackedVector2Array = P.find_by_id(roads, String(d["ref"]))["points"]
			pos = pts[pts.size() - 1]
			var back := pts[pts.size() - 2]
			dir = _unit(float(pos.x) - float(back.x), float(pos.y) - float(back.y))
			nodes.append({"id": String(d["id"]), "kind": String(kinds["gate"]), "pos": pos, "ref": String(d["id"])})
		elif kind == "river_in":
			pos = r_pts[r_basin_first]
			var nxt := r_pts[r_basin_first + 1]
			dir = _unit(float(pos.x) - float(nxt.x), float(pos.y) - float(nxt.y))
		else:
			pos = r_pts[r_basin_last]
			var back := r_pts[r_basin_last - 1]
			dir = _unit(float(pos.x) - float(back.x), float(pos.y) - float(back.y))
		exits.append({"id": String(d["id"]), "kind": kind, "pos": pos, "dir": P.qdir(dir), "ref": String(d["ref"])})
	return {"nodes": nodes, "roads": roads, "bridges": bridges, "exits": exits}


func _prepare_road_grids(hamlets: Array) -> void:
	var rr: Dictionary = rules["roads"]
	var margin := float(rr["edge_margin_m"])
	var band := float(rr["river_band_m"])
	var pad_cost := float(rr["pad_cost_m"])
	var total := n * n
	g_block.resize(total)
	g_water.resize(total)
	g_pad.resize(total)
	g_net.resize(total)
	g_net.fill(0)
	g_mul.resize(total)
	var wander := LatticeNoise.new(seed, RealmRng.STREAM_WG_ROADS, 1, half, float(rr["wander_wavelength_m"]))
	var shy_m := float(rr["basin_shy_m"])
	for j in n:
		for i in n:
			var o := j * n + i
			var cheb := maxf(absf(_gx(i)), absf(_gx(j)))
			g_mul[o] = 1.0 + float(rr["wander_cost"]) * wander.at(_gx(i), _gx(j)) \
					+ float(rr["basin_shy_cost"]) * (1.0 - _sstep(0.0, shy_m, cheb - basin_half - cell))
			g_block[o] = 1 if (cheb < basin_half + cell + 0.5 or cheb > half - margin + 0.5) else 0
			g_water[o] = 1 if g_redge[o] < band else 0
			g_pad[o] = 0.0
	for hi in range(1, hamlets.size()):
		var h: Dictionary = hamlets[hi]
		var centre := hamlet_nodes[hi - 1]
		var reach := int(ceilf(float(h["radius_m"]) / cell))
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				var i := centre % n + di
				var j := centre / n + dj
				if i < 0 or j < 0 or i >= n or j >= n or (di == 0 and dj == 0):
					continue
				if float(di * di + dj * dj) * cell * cell <= float(h["radius_m"]) * float(h["radius_m"]):
					g_pad[j * n + i] = pad_cost


func _build_roads(hamlets: Array) -> Dictionary:
	var net := _basin_network()
	var rr: Dictionary = rules["roads"]
	_prepare_road_grids(hamlets)
	if rules.has("far"):
		_lead_highroads(net["exits"], hamlets)
	var total := n * n
	var margin := float(rr["edge_margin_m"])

	# Gates: a virtual node at each road exit, joined to the nearest open grid node ahead of it. Then a trunk
	# road from each gate on to the valley's edge, the way its basin road was heading.
	var basin_through := 0.0
	var shut := PackedInt32Array()          # the wide country's highroads so far: they stay apart, so that each gate's leads on to an edge
	for e: Variant in net["exits"]:
		var ex: Dictionary = e
		if String(ex["kind"]) != "road":
			continue
		var pos: Vector2 = ex["pos"]
		var dir: Vector2 = ex["dir"]
		var start := _nearest_open_node(Vector2(float(pos.x) + float(dir.x) * cell * 2.2, float(pos.y) + float(dir.y) * cell * 2.2))
		if start < 0:
			continue
		var vid := total + v_pos.size()
		v_pos.append(pos)
		v_dir.append(dir)
		special[vid] = {"id": String(ex["id"]), "kind": "gate", "ref": String(ex["id"])}
		_add_path(PackedInt32Array([vid, start]), RANK_TRUNK)
		portals.append(start)
		basin_through += float(P.find_by_id(net["roads"], String(ex["ref"]))["length_m"]) + cell * 2.2
		var targets := PackedByteArray()
		targets.resize(total)
		var along_x := absf(float(dir.x)) >= absf(float(dir.y))
		var edge_idx := int(roundf(margin / cell))
		for t in n:
			var o := -1
			if along_x:
				o = t * n + ((n - 1 - edge_idx) if float(dir.x) > 0.0 else edge_idx)
			else:
				o = (((n - 1 - edge_idx) if float(dir.y) > 0.0 else edge_idx)) * n + t
			if g_water[o] == 0 and absf(_gx(t)) < half - margin - 0.5 and _leaves_dry(o, along_x, float(dir.x if along_x else dir.y) > 0.0):
				targets[o] = 1
		for via: int in trunk_edge.get(String(ex["id"]), []):      # the wide country: the highroad runs through town and city
			_shut_highroads(shut, start)            # it never runs into itself, nor into the other gate's
			var leg := _route_to(start, via)
			_open_highroads()
			if leg.is_empty():
				leg = _route_to(start, via)
			if leg.size() >= 2:
				_add_path(leg, RANK_TRUNK)
				shut.append_array(leg)
				start = via
				special[via] = far_special[via]
		if start != portals[portals.size() - 1]:
			targets = _edge_beyond(start, margin)
		_shut_highroads(shut, start)
		var trunk := _route(start, targets, true, false, false, 1.0e30)
		_open_highroads()
		if trunk.is_empty() and not shut.is_empty():
			trunk = _route(start, targets, true, false, false, 1.0e30)
		if rules.has("far"):
			shut.append_array(trunk)
		if trunk.size() >= 2:
			_add_path(trunk, RANK_TRUNK)
			var endn := trunk[trunk.size() - 1]
			var ep := _node_pos(endn)
			var edge_pos := Vector2((half if float(dir.x) > 0.0 else -half), ep.y) if along_x else Vector2(ep.x, (half if float(dir.y) > 0.0 else -half))
			if start != portals[portals.size() - 1]:
				edge_pos = Vector2(half if ep.x > 0.0 else -half, ep.y) if absf(_node_pos(start).x) >= absf(_node_pos(start).y) else Vector2(ep.x, half if ep.y > 0.0 else -half)
			var eid := total + v_pos.size()
			v_pos.append(edge_pos)
			v_dir.append(Vector2.ZERO)
			special[eid] = {"id": "edge_%d" % (edge_count + 1), "kind": "edge", "ref": ""}
			edge_count += 1
			_add_path(PackedInt32Array([endn, eid]), RANK_TRUNK)
	portal_cost = basin_through
	if rules.has("far") and (rules["far"] as Dictionary).has("on_river"):
		_keep_to_great_ways(hamlets)

	# Each hamlet joins the nearest road, closest hamlet first.
	var order: Array = []
	for hi in range(1, hamlets.size()):
		order.append(hi)
	order.sort_custom(func(a: int, b: int) -> bool:
		if hamlets[a].has("of") != hamlets[b].has("of"):
			return not hamlets[a].has("of")            # the village first: the way to its hamlets leaves from its road
		var da := (hamlets[a]["pos"] as Vector2).length_squared()
		var db := (hamlets[b]["pos"] as Vector2).length_squared()
		if da != db:
			return da < db
		return a < b)
	for hi: int in order:
		var node := hamlet_nodes[hi - 1]
		special[node] = {"id": String(hamlets[hi]["id"]), "kind": "hamlet", "ref": String(hamlets[hi]["id"])}
		if g_net[node] != 0:
			continue
		var path := _route(node, g_net, true, false, false, 1.0e30)
		if path.size() >= 2:
			_add_path(path, RANK_LINK)
		else:
			stats["hamlets_unroaded"] = int(stats.get("hamlets_unroaded", 0)) + 1

	# Link lanes: where the way round by road between two hamlets is much longer than a direct lane would be.
	var cands: Array = []
	for a in range(1, hamlets.size()):
		for b in range(a + 1, hamlets.size()):
			if hamlets[a].has("of") or hamlets[b].has("of"):
				continue
			var na := hamlet_nodes[a - 1]
			var nb := hamlet_nodes[b - 1]
			var tgt := PackedByteArray()
			tgt.resize(total)
			tgt[nb] = 1
			var by_road := _route(na, tgt, true, true, false, 1.0e30)
			if by_road.is_empty():
				continue
			var road_len := _route_cost
			var direct := (hamlets[a]["pos"] as Vector2).distance_to(hamlets[b]["pos"] as Vector2)
			if rules.has("far") and direct > float(rules["far"]["link_reach_m"]):
				continue
			cands.append([road_len / maxf(direct, 1.0), a, b, direct])
	cands.sort_custom(func(x: Array, y: Array) -> bool:
		if float(x[3]) != float(y[3]):
			return float(x[3]) < float(y[3])
		return int(x[1]) * 16 + int(x[2]) < int(y[1]) * 16 + int(y[2]))
	var links := 0
	for c: Array in cands:
		if links >= int(rr["max_links"]):
			break
		var na := hamlet_nodes[int(c[1]) - 1]
		var nb := hamlet_nodes[int(c[2]) - 1]
		var tgt := PackedByteArray()
		tgt.resize(total)
		tgt[nb] = 1
		var by_road := _route(na, tgt, true, true, false, 1.0e30)
		if by_road.is_empty():
			continue
		var road_len := _route_cost
		var path := _route(na, tgt, true, false, true, 1.0e30)
		if path.size() < 2:
			continue
		if road_len / maxf(_path_length(path), 1.0) < float(rr["link_ratio"]):
			continue
		_add_path(path, RANK_LINK)
		links += 1
	if rules.has("far"):
		_second_way(hamlets)
	if rr.has("through_share"):
		_go_on(hamlets, float(rr["through_share"]))
	if rules.has("far") and (rules["far"] as Dictionary).has("on_river"):
		_town_bridges(hamlets)
	return net


## A country of quarters: of its hamlets and villages so many lie on a road that goes on, not at its end. One that has too few such leads a lane
## out of a hamlet on the far side from where its road comes in, to the next road it meets there.
func _go_on(hamlets: Array, share: float) -> void:
	var ends: Array = []
	var own := 0
	for hi in range(1, hamlets.size()):
		if ["town", "city"].has(String((hamlets[hi] as Dictionary).get("part", ""))) or hamlet_nodes[hi - 1] < 0 or hamlets[hi].has("of"):
			continue                             # (these have the highroads)
		own += 1
		if (adj.get(hamlet_nodes[hi - 1], []) as Array).size() == 1:
			ends.append(hi)
	var want := int(ceilf(float(own) * share)) - (own - ends.size())
	var from := int(_f01(RealmRng.STREAM_WG_SITE_FOUNDING, 7, 6) * float(maxi(ends.size(), 1)))
	for k in ends.size():
		if want <= 0:
			return
		var node := hamlet_nodes[int(ends[(from + k) % ends.size()]) - 1]
		var at := _node_pos(node)
		var arm := PackedInt32Array([node])       # its road, as far as it comes in
		while arm.size() < 14 and arm[arm.size() - 1] < n * n:
			var next := -1
			for o: int in adj[arm[arm.size() - 1]]:
				if not arm.has(o):
					next = o
					break
			if next < 0 or next >= n * n:
				break
			arm.append(next)
		if arm.size() < 3:
			continue
		var back := (_node_pos(arm[mini(4, arm.size() - 1)]) - at).normalized()
		var targets := PackedByteArray()
		targets.resize(n * n)
		for o2 in n * n:
			if g_net[o2] != 0:
				var off := _node_pos(o2) - at
				if off.length() > 140.0 and off.normalized().dot(back) < 0.5:
					targets[o2] = 1
		var was := g_block.duplicate()
		for a in range(1, arm.size()):
			g_block[arm[a]] = 1
		var path := _route(node, targets, true, false, false, 2600.0)
		g_block = was
		if path.size() < 4 or (_node_pos(path[mini(4, path.size() - 1)]) - at).normalized().dot(back) > 0.3:
			continue
		_add_path(path, RANK_LINK)
		want -= 1


## The way back that is not the way there: lanes from the city to the town where each has a highroad of its own, else from the farther
## of the two to home's nearest hamlet, by the villages that lie on it. It keeps off the highroads and may cross them.
func _second_way(hamlets: Array) -> void:
	var fr: Dictionary = rules["far"]
	var ends: Array = []                     # [pos, node] of town and city, the nearer first
	var stops: Array = []                    # the villages
	var own: Array = []                      # home's hamlets
	for hi in range(1, hamlets.size()):
		if hamlets[hi].has("of"):
			continue
		var row := [hamlets[hi]["pos"], hamlet_nodes[hi - 1]]
		match String((hamlets[hi] as Dictionary).get("part", "")):
			"town", "city":
				ends.append(row)
			"village":
				stops.append(row)
			_:
				own.append(row)
	if ends.size() < 2:
		return
	ends.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).length_squared() < (b[0] as Vector2).length_squared())
	var from: Array = ends[1]
	var to: Array = ends[0]
	for g: String in trunk_edge:
		if (trunk_edge[g] as Array).size() == 2 and not own.is_empty():      # one highroad through both
			to = own[0]
			for h: Array in own:
				if (h[0] as Vector2).distance_squared_to(from[0]) < (to[0] as Vector2).distance_squared_to(from[0]):
					to = h
	var a0: Vector2 = from[0]
	var run := (to[0] as Vector2) - a0
	var len2 := maxf(float(run.x) * float(run.x) + float(run.y) * float(run.y), 1.0)
	var by: Array = []
	for v: Array in stops:
		var d := (v[0] as Vector2) - a0
		var t := (float(d.x) * float(run.x) + float(d.y) * float(run.y)) / len2
		var side := absf(float(d.x) * float(run.y) - float(d.y) * float(run.x)) / len2      # as a share of the way
		if t > 0.12 and t < 0.88 and side < float(fr["byway_reach"]):
			by.append([t, v[1]])
	by.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]) if float(x[0]) != float(y[0]) else int(x[1]) < int(y[1]))
	var was := g_mul.duplicate()
	var off := int(roundf(float(fr["byway_off_m"]) / cell))
	for key: int in edges:
		if int(edges[key]) != RANK_TRUNK:
			continue
		var o := key / 4194304
		if o >= n * n:
			continue
		for dj in range(-off, off + 1):
			for di in range(-off, off + 1):
				var i := o % n + di
				var j := o / n + dj
				if i >= 0 and j >= 0 and i < n and j < n:
					g_mul[j * n + i] = was[j * n + i] * float(fr["byway_shy"])
	var at := int(from[1])
	var halts: Array = by.map(func(x: Array) -> int: return int(x[1]))
	halts.append(int(to[1]))
	for next: int in halts:
		var leg := _route_to(at, next, true)
		if leg.size() >= 2:
			_add_path(leg, RANK_LINK)
			at = next
	g_mul = was


var _shut_now := PackedInt32Array()


func _shut_highroads(nodes: PackedInt32Array, but: int) -> void:
	_shut_now = PackedInt32Array()
	for o in nodes:
		if o != but and o < n * n and g_block[o] == 0:
			g_block[o] = 1
			_shut_now.append(o)


func _open_highroads() -> void:
	for o in _shut_now:
		g_block[o] = 0


var far_special := {}                  # node of a far place -> its entry in `special`


## Which gate's highroad runs through the town and the city, and in what order. One highroad takes both when the way by the first is
## no great way round to the second; else each gate leads to one of them.
func _lead_highroads(exits: Array, hamlets: Array) -> void:
	var gates: Array = []
	for e: Variant in exits:
		if String((e as Dictionary)["kind"]) == "road":
			gates.append(e)
			trunk_edge[String((e as Dictionary)["id"])] = []
	var stops: Array = []                    # [pos, node], the nearer first
	for hi in range(1, hamlets.size()):
		var h: Dictionary = hamlets[hi]
		if ["town", "city"].has(String(h.get("part", ""))):
			var node := hamlet_nodes[hi - 1]
			stops.append([h["pos"], node])
			far_special[node] = {"id": String(h["id"]), "kind": "hamlet", "ref": String(h["id"])}
	if stops.is_empty() or gates.is_empty():
		return
	stops.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).length_squared() < (b[0] as Vector2).length_squared())
	var lean := func(g: Dictionary, p: Vector2) -> float:
		var u := _unit(float(p.x), float(p.y))
		return u.x * (g["dir"] as Vector2).x + u.y * (g["dir"] as Vector2).y
	var first: Vector2 = stops[0][0]
	var one: Dictionary = gates[0]
	for g: Dictionary in gates:
		if float(lean.call(g, first)) > float(lean.call(one, first)):
			one = g
	(trunk_edge[String(one["id"])] as Array).append(stops[0][1])
	if stops.size() < 2:
		return
	var second: Vector2 = stops[1][0]
	var other := one
	if gates.size() > 1 and first.length() + first.distance_to(second) > float(rules["far"]["way_round"]) * second.length():
		for g2: Dictionary in gates:
			if g2 != one and (other == one or float(lean.call(g2, second)) > float(lean.call(other, second))):
				other = g2
	(trunk_edge[String(other["id"])] as Array).append(stops[1][1])


## The bounds a highroad runs out to from its last town: the side that lies nearest behind it, seen from home.
func _edge_beyond(from: int, margin: float) -> PackedByteArray:
	var p := _node_pos(from)
	var along_x := absf(p.x) >= absf(p.y)
	var idx := int(roundf(margin / cell))
	var at := (n - 1 - idx) if (p.x if along_x else p.y) > 0.0 else idx
	var targets := PackedByteArray()
	targets.resize(n * n)
	for t in n:
		var o := t * n + at if along_x else at * n + t
		if g_water[o] == 0 and absf(_gx(t)) < half - margin - 0.5 and _leaves_dry(o, along_x, (p.x if along_x else p.y) > 0.0):
			targets[o] = 1
	return targets


## From where a highroad's search ends it runs straight on to the country's edge: not where the river leaves by the same way (country number 5).
func _leaves_dry(o: int, along_x: bool, up: bool) -> bool:
	if not rules.has("far") or not (rules["far"] as Dictionary).has("on_river"):
		return true
	var step := (1 if along_x else n) * (1 if up else -1)
	var at := o
	while true:
		if g_redge[at] < 24.0:
			return false
		var i := at % n if along_x else at / n
		if i == 0 or i == n - 1:
			return true
		at += step
	return true


# ===================================================================== Sites

func _pick_poi(def: Dictionary, k: int, used: Dictionary) -> String:
	var tags: Array = rules["dungeons"]["poi_tags"]
	var tagged := {}
	for p: Variant in poi_defs:
		for t: Variant in (p as Dictionary)["tags"]:
			if tags.has(String(t)):
				tagged[String((p as Dictionary)["id"])] = true
	var names: Array = []
	var weights: Array = []
	for e: Variant in def.get("pois", []):
		var id := String((e as Dictionary)["poi"])
		if tagged.has(id):
			names.append(id)
			weights.append(float((e as Dictionary)["weight"]) * (0.25 if used.has(id) else 1.0))
	var fresh := false
	for nm: Variant in names:
		fresh = fresh or not used.has(String(nm))
	if not fresh:
		# Nothing new in this biome's table: look in the tables of the valley's other biomes, then the registry.
		for other: Variant in sel_defs:
			for e: Variant in (other as Dictionary).get("pois", []):
				var id := String((e as Dictionary)["poi"])
				if tagged.has(id) and not used.has(id) and not names.has(id):
					names.append(id)
					weights.append(float((e as Dictionary)["weight"]))
	if names.is_empty():
		for p: Variant in poi_defs:
			var id := String((p as Dictionary)["id"])
			if tagged.has(id):
				names.append(id)
				weights.append(0.25 if used.has(id) else 1.0)
	if names.is_empty():
		return ""
	var total := 0.0
	for w: float in weights:
		total += w
	var roll := _f01(RealmRng.STREAM_WG_LAIRS, k + 1, 2) * total
	for i in names.size():
		roll -= float(weights[i])
		if roll < 0.0:
			return String(names[i])
	return String(names[names.size() - 1])


func _place_sites(biome_field: Dictionary, hamlets: Array, _net: Dictionary) -> Array:
	var dr: Dictionary = rules["dungeons"]
	var kind := String(rules["kinds"]["site"]["dungeon"])
	var ids: Array = biome_field["ids"]
	var area_km2 := (size_m / 1000.0) * (size_m / 1000.0)
	var want := mini(int(roundf(float(dr["per_km2"]) * area_km2 * clampf(float(knobs.get("dungeon_density", 1.0)), 0.0, 4.0))), int(dr["max"]))
	var out: Array = []
	if want <= 0:
		return out
	var total := n * n
	# Distance to the nearest road (grid steps, 8-connected), by breadth-first flood from the road nodes.
	var rdist := PackedInt32Array()
	rdist.resize(total)
	rdist.fill(1 << 20)
	var queue := PackedInt32Array()
	for o in total:
		if g_net[o] != 0:
			rdist[o] = 0
			queue.append(o)
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for d in 8:
			var i := cur % n + int(DI[d])
			var j := cur / n + int(DJ[d])
			if i < 0 or j < 0 or i >= n or j >= n:
				continue
			if rdist[j * n + i] > rdist[cur] + 1:
				rdist[j * n + i] = rdist[cur] + 1
				queue.append(j * n + i)
	# Dry reach (planner_rev 2): grid steps to the nearest road without entering the river band or a blocked cell.
	# A trail can only be laid where this is within trail_max_m (a path of N steps is at least N * cell long).
	var ddist := PackedInt32Array()
	ddist.resize(total)
	ddist.fill(1 << 20)
	queue = PackedInt32Array()
	for o in total:
		if g_net[o] != 0:
			ddist[o] = 0
			queue.append(o)
	head = 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for d in 8:
			var i := cur % n + int(DI[d])
			var j := cur / n + int(DJ[d])
			if i < 0 or j < 0 or i >= n or j >= n:
				continue
			var o2 := j * n + i
			if g_water[o2] != 0 or g_block[o2] != 0:
				continue
			if ddist[o2] > ddist[cur] + 1:
				ddist[o2] = ddist[cur] + 1
				queue.append(o2)
	var trail_max := float(dr["trail_max_m"])
	var spacing := float(dr["min_spacing_m"])
	var used_poi := {}
	var placed: Array[Vector2] = []
	var refused := {}
	# The cells a site may stand in at all, and what each is worth but for its draw: they are the same for every site, so they are
	# asked once. A draw is under 1, so a cell that could not win even with the highest is not drawn for.
	var cells := PackedInt32Array()
	var worth := PackedFloat64Array()
	for j in n:
		var z := _gx(j)
		for i in n:
			var x := _gx(i)
			var o := j * n + i
			var cheb := maxf(absf(x), absf(z))
			if cheb > half - float(dr["edge_margin_m"]) or cheb < basin_half + float(dr["basin_clear_m"]):
				continue
			if g_redge[o] < float(dr["river_clear_m"]) or g_water[o] != 0:
				continue
			var road_m := float(rdist[o]) * cell
			if road_m < float(dr["road_clear_m"]):
				continue
			var ok := true
			for hi in range(1, hamlets.size()):
				var hp: Vector2 = hamlets[hi]["pos"]
				var lim := float(hamlets[hi]["radius_m"]) + float(dr["hamlet_clear_m"])
				if (float(hp.x) - x) * (float(hp.x) - x) + (float(hp.y) - z) * (float(hp.y) - z) < lim * lim:
					ok = false
					break
			if not ok:
				continue
			var def: Dictionary = sel_defs[g_dom[o]]
			cells.append(o)
			worth.append(0.8 * minf(_slope(i, j) / 0.15, 1.0) \
					+ 0.6 * (1.0 - float(def.get("habitability", 0.5))) \
					- maxf(road_m - float(dr["road_far_m"]), 0.0) / 400.0)
	for k in want:
		# Try the best reachable cells first; a cell whose trail cannot be laid is refused and the next best tried.
		# After trail_attempts refusals (or with no reachable cell left) the best cell is taken without a trail.
		var attempt := 0
		var tries := maxi(int(dr["trail_attempts"]), 1)
		while true:
			var fallback := attempt >= tries
			var best := -1
			var best_s := -1.0e30
			for q in cells.size():
				if worth[q] + 1.0 <= best_s:
					continue
				var o := cells[q]
				if not fallback and (refused.has(o) or float(ddist[o]) * cell > trail_max):
					continue
				var x := _gx(o % n)
				var z := _gx(o / n)
				var ok := true
				for pp: Vector2 in placed:
					if (pp.x - x) * (pp.x - x) + (pp.y - z) * (pp.y - z) < spacing * spacing:
						ok = false
						break
				if not ok:
					continue
				var s := worth[q] + _f01(RealmRng.STREAM_WG_LAIRS, k + 1, 100 + o)
				if s > best_s:
					best_s = s
					best = o
			if best < 0:
				if not fallback:
					attempt = tries
					continue
				stats["sites_unplaced"] = want - out.size()
				break
			var sid := "site_%d" % (out.size() + 1)
			# A trail to the nearest road, if one can be had without a bridge.
			var node_id := ""
			var trail := _route(best, g_net, false, false, false, trail_max * 3.0)
			if trail.size() >= 2 and _path_length(trail) <= trail_max:
				_add_path(trail, RANK_TRAIL)
				special[best] = {"id": sid, "kind": "site", "ref": sid}
				node_id = sid
			elif not fallback:
				refused[best] = true
				attempt += 1
				continue
			else:
				# Last resort: a longer trail that may cross the river (it gets a bridge like any road).
				trail = _route(best, g_net, true, false, false, trail_max * 6.0)
				if trail.size() >= 2 and _path_length(trail) <= trail_max * 2.0:
					_add_path(trail, RANK_TRAIL)
					special[best] = {"id": sid, "kind": "site", "ref": sid}
					node_id = sid
				else:
					stats["sites_untrailed"] = int(stats.get("sites_untrailed", 0)) + 1
			var pos := Vector2(_gx(best % n), _gx(best / n))
			placed.append(pos)
			var def2: Dictionary = sel_defs[g_dom[best]]
			var poi := _pick_poi(def2, k, used_poi)
			used_poi[poi] = true
			out.append({
				"id": sid, "kind": kind, "poi": poi, "pos": pos, "ground_y": P.q16(g_elev[best]),
				"biome": String(ids[g_dom[best]]),
				"seed": RealmRng.draw_int_range(seed, k + 1, RealmRng.STREAM_WG_LAIRS, 1, 0, 1, 0x7FFFFFFE),
				"node": node_id, "basin": false,
			})
			break
		if out.size() < k + 1:
			break
	if rules.has("far"):
		_ways_into_the_wild(out, placed, used_poi, hamlets, ids, rdist)
	return out


## Ground with no way near it is given one (rules far.wild_m): from the spot farthest from any way a trail runs to the nearest road,
## over the river if it must, with a dungeon's mouth at its end; and again, until nowhere is farther than that. `rdist`: grid steps to
## the nearest road, as `_place_sites` counted them; it is kept true as the trails come.
func _ways_into_the_wild(out: Array, placed: Array[Vector2], used_poi: Dictionary, hamlets: Array, ids: Array, rdist: PackedInt32Array) -> void:
	var fr: Dictionary = rules["far"]
	var dr: Dictionary = rules["dungeons"]
	var spacing := float(dr["min_spacing_m"])
	var margin := float(fr["wild_edge_m"])
	var made := 0
	var refused := {}
	_nearer(rdist, _net_nodes())
	while made < int(fr["wild_max"]):
		var far := 0
		var free := PackedInt32Array()
		for o in n * n:
			if rdist[o] <= far and float(rdist[o]) * cell < float(fr["wild_m"]):
				continue
			if float(rdist[o]) * cell < float(fr["wild_m"]) or g_redge[o] < float(dr["river_clear_m"]) or g_water[o] != 0 or g_block[o] != 0 or refused.has(o):
				continue
			var x := _gx(o % n)
			var z := _gx(o / n)
			if maxf(absf(x), absf(z)) > half - margin:
				continue
			far = maxi(far, rdist[o])
			free.append(o)
		if free.is_empty():
			break
		var best := -1
		var best_s := -1.0e30
		for o in free:
			if float(rdist[o]) < 0.85 * float(far):
				continue
			var p := Vector2(_gx(o % n), _gx(o / n))
			var ok := true
			for pp: Vector2 in placed:
				if pp.distance_squared_to(p) < spacing * spacing:
					ok = false
			for hi in range(1, hamlets.size()):
				var lim := float(hamlets[hi]["radius_m"]) + float(dr["hamlet_clear_m"])
				if (hamlets[hi]["pos"] as Vector2).distance_squared_to(p) < lim * lim:
					ok = false
			if not ok:
				continue
			var s := 0.5 * minf(_slope(o % n, o / n) / 0.15, 1.0) + _f01(RealmRng.STREAM_WG_LAIRS, 200 + made, 100 + o)
			if s > best_s:
				best_s = s
				best = o
		if best < 0:
			for o in free:
				if float(rdist[o]) >= 0.85 * float(far):
					refused[o] = true
			continue
		var trail := _route(best, g_net, true, false, false, 1.0e30)
		if trail.size() < 2:
			refused[best] = true
			continue
		_add_path(trail, RANK_TRAIL)
		_nearer(rdist, trail)
		made += 1
		var sid := "site_%d" % (out.size() + 1)
		special[best] = {"id": sid, "kind": "site", "ref": sid}
		var at := Vector2(_gx(best % n), _gx(best / n))
		placed.append(at)
		var poi := _pick_poi(sel_defs[g_dom[best]], 200 + made, used_poi)
		used_poi[poi] = true
		out.append({
			"id": sid, "kind": String(rules["kinds"]["site"]["dungeon"]), "poi": poi, "pos": at, "ground_y": P.q16(g_elev[best]),
			"biome": String(ids[g_dom[best]]), "seed": RealmRng.draw_int_range(seed, 200 + made, RealmRng.STREAM_WG_LAIRS, 1, 0, 1, 0x7FFFFFFE),
			"node": sid, "basin": false,
		})
	stats["wild_sites"] = made


func _net_nodes() -> PackedInt32Array:
	var out := PackedInt32Array()
	for o in n * n:
		if g_net[o] != 0:
			out.append(o)
	return out


## Lowers a field of grid steps to where these nodes are now ways.
## The living places of the Chronicle that have no ground here, by their true bearing from home, the nearest first (at most 24): what a road
## that leaves the country leads to, for the fingerposts (RegionRoadside).
func _beyond(used: Array) -> Array:
	var focus := {}
	for s: Dictionary in settlements:
		if int(s["id"]) == focus_id:
			focus = s
	var out: Array = []
	for s2: Dictionary in settlements:
		var dx := int(s2["x"]) - int(focus.get("x", 0))
		var dz := int(s2["z"]) - int(focus.get("z", 0))
		if int(s2["id"]) == focus_id or int(s2["id"]) in used or int(s2["population"]) <= 0 or String(s2["name"]) == "" or (dx == 0 and dz == 0):
			continue
		out.append({"settlement_id": int(s2["id"]), "name": String(s2["name"]), "x": dx, "z": dz})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := int(a["x"]) * int(a["x"]) + int(a["z"]) * int(a["z"])
		var db := int(b["x"]) * int(b["x"]) + int(b["z"]) * int(b["z"])
		return da < db if da != db else int(a["settlement_id"]) < int(b["settlement_id"]))
	return out.slice(0, 24)


func _nearer(rdist: PackedInt32Array, nodes: PackedInt32Array) -> void:
	var queue := PackedInt32Array()
	for o in nodes:
		if o < n * n:
			rdist[o] = 0
			queue.append(o)
	var head := 0
	while head < queue.size():
		var cur := queue[head]
		head += 1
		var next := rdist[cur] + 1
		for d in 8:
			var i := cur % n + int(DI[d])
			var j := cur / n + int(DJ[d])
			if i >= 0 and j >= 0 and i < n and j < n and rdist[j * n + i] > next:
				rdist[j * n + i] = next
				queue.append(j * n + i)


# ===================================================================== Road geometry

## Turns the grid edges into road records (node to node), bridges and graph nodes, appended to `net`.
func _finish_roads(net: Dictionary) -> void:
	var rr: Dictionary = rules["roads"]
	var kinds: Dictionary = rules["kinds"]
	var rank_kind := [String(kinds["road"]["trunk"]), String(kinds["road"]["link"]), String(kinds["road"]["trail"])]
	var total := n * n
	if rules.has("far"):
		_bend_roads()
	# Key nodes: named ones and every node where the road does not simply pass through.
	var keys: Array = adj.keys()
	keys.sort()
	var junctions := 0
	for id: int in keys:
		if special.has(id):
			continue
		if (adj[id] as Array).size() != 2:
			junctions += 1
			special[id] = {"id": "junction_%d" % junctions, "kind": "junction", "ref": ""}
	var node_kinds: Dictionary = kinds["node"]
	for id: int in keys:
		if special.has(id):
			var sp: Dictionary = special[id]
			if String(sp["kind"]) == "gate":
				continue                      # the basin network already has the gate nodes
			(net["nodes"] as Array).append({"id": String(sp["id"]), "kind": String(node_kinds[String(sp["kind"])]),
					"pos": P.qv(_road_pos(id)), "ref": String(sp["ref"])})
	# Chains between key nodes.
	var done := {}
	var road_no := 0
	for id: int in keys:
		if not special.has(id):
			continue
		var nbrs: Array = adj[id]
		for first: int in nbrs:
			if done.has(_edge_key(id, first)):
				continue
			var chain := PackedInt32Array([id])
			var rank := RANK_TRAIL
			var prev := id
			var cur := first
			while true:
				var key := _edge_key(prev, cur)
				done[key] = true
				rank = mini(rank, int(edges[key]))
				chain.append(cur)
				if special.has(cur):
					break
				var nx: Array = adj[cur]
				var nxt := int(nx[0]) if int(nx[0]) != prev else int(nx[1])
				prev = cur
				cur = nxt
			road_no += 1
			_emit_road(net, "road_%d" % road_no, chain, rank_kind[rank], rr)


## What the field left straight on a highroad is bowed out, the longest run first, to the side a draw names if there is room, else to the
## other: until no run is longer than `ruler_m`, or the last ones have no room (a road beside a river, or another road).
func _bow_straights(pos: Array[Vector2], chain: PackedInt32Array) -> void:
	var fr: Dictionary = rules["far"]
	var limit := float(fr["ruler_m"])
	var own := {}
	for c: int in chain:
		own[c] = true
	var stuck := {}
	for turn in 24:
		var from := -1
		var to := -1
		var most := limit
		var a := 0
		for b in range(1, pos.size()):
			while a < b - 1 and _strays(pos, a, b) > 7.5:
				a += 1
			var l := pos[a].distance_to(pos[b])
			if l > most and not stuck.has(a * 65536 + b):
				most = l
				from = a
				to = b
		if from < 0:
			return
		var key := from * 65536 + to
		var out_to := _at_bounds(pos[to])                  # a way out of the country keeps its end; what lies before it can bow,
		var out_from := _at_bounds(pos[from])              # and over as long a stretch as any other
		while out_to and to > 3 and _at_bounds(pos[to]):
			to -= 1
		while out_from and from < pos.size() - 4 and _at_bounds(pos[from]):
			from += 1
		while out_to and from > 0 and not _at_bounds(pos[from - 1]) and pos[from].distance_to(pos[to]) < limit:
			from -= 1
		while out_from and to < pos.size() - 1 and not _at_bounds(pos[to + 1]) and pos[from].distance_to(pos[to]) < limit:
			to += 1
		if to - from < 3:
			stuck[key] = true
			continue
		var side := 1.0 if _f01(RealmRng.STREAM_WG_ROADS, chain[0] + 7, 31, turn) < 0.5 else -1.0
		var done := false
		# The whole stretch, or the part of it that has room (a town's ground at one end kept all of it straight).
		for part: Array in [[0.0, 1.0], [0.0, 0.7], [0.3, 1.0], [0.0, 0.5], [0.5, 1.0], [0.25, 0.75]]:
			var a1 := from + int(roundf(float(to - from) * float(part[0])))
			var b1 := from + int(roundf(float(to - from) * float(part[1])))
			if b1 - a1 < 3:
				continue
			done = _bow(pos, a1, b1, side, own)
			if done:
				break
		if not done:
			stuck[key] = true


## Bows the road between two of its points to one side, if there is room for it.
func _bow(pos: Array[Vector2], from: int, to: int, side: float, own: Dictionary) -> bool:
	var most := pos[from].distance_to(pos[to])
	var along := pos[to] - pos[from]
	var nrm := _unit(float(along.y), -float(along.x))
	for try: Array in [[side, 0.1], [-side, 0.1], [side, 0.06], [-side, 0.06]]:
		var bow := most * float(try[1]) * float(try[0])
		var next: Array[Vector2] = []
		var room := true
		for i in range(from, to + 1):
			var t := pos[from].distance_to(pos[i]) / most
			var up := 4.0 * t * (1.0 - t)
			var p := pos[i] + nrm * (bow * up * up * (3.0 - 2.0 * up))
			next.append(p)
			room = room and (i == from or i == to or _room_for_road(p, own, pos[i]))
		if room:
			for q in next.size():
				pos[from + q] = next[q]
			return true
	return false


static func _strays(pos: Array[Vector2], a: int, b: int) -> float:
	var u := _unit(float(pos[b].x) - float(pos[a].x), float(pos[b].y) - float(pos[a].y))
	var far := 0.0
	for q in range(a + 1, b):
		far = maxf(far, absf((float(pos[q].x) - float(pos[a].x)) * u.y - (float(pos[q].y) - float(pos[a].y)) * u.x))
	return far


func _at_bounds(p: Vector2) -> bool:
	return maxf(absf(p.x), absf(p.y)) > half - 3.5 * cell


## Whether a highroad may be moved to run by `p`: dry, off the basin, the bounds and the towns, and no nearer to the river
## and to a road within two cells than where it runs now (`was`: by a junction the others are always near).
func _room_for_road(p: Vector2, own: Dictionary, was := Vector2.INF) -> bool:
	var ci := int(roundf((float(p.x) + half) / cell))
	var cj := int(roundf((float(p.y) + half) / cell))
	if ci < 3 or cj < 3 or ci >= n - 3 or cj >= n - 3:
		return false
	var o := cj * n + ci
	var dry := 45.0
	if was.is_finite():                    # by a bridge the bank is near already: no nearer, that is all
		dry = clampf(g_redge[int(roundf((float(was.y) + half) / cell)) * n + int(roundf((float(was.x) + half) / cell))], 30.0, 45.0)
	if g_redge[o] < dry or g_block[o] != 0 or g_pad[o] > 0.0 or maxf(absf(p.x), absf(p.y)) < basin_half + 30.0:
		return false
	for dj in range(-2, 3):
		for di in range(-2, 3):
			var e := (cj + dj) * n + ci + di
			if g_net[e] != 0 and not own.has(e):
				var q := Vector2(_gx(ci + di), _gx(cj + dj))
				if not was.is_finite() or p.distance_squared_to(q) < was.distance_squared_to(q) - 1.0:
					return false
	return true


var _bent := {}                        # node -> where the wide country's roads run by it


func _road_pos(id: int) -> Vector2:
	return _bent[id] if _bent.has(id) else _node_pos(id)


## A smooth wave of period 1 between -1 and 1 (no sine: PLAN_FORMAT.md section 3).
static func _wave(t: float) -> float:
	var f := t - floorf(t)
	var up := 2.0 * f if f < 0.5 else 2.0 - 2.0 * f
	return 2.0 * up * up * (3.0 - 2.0 * up) - 1.0


## The search walks a grid, and over open ground its roads came out ruler-straight for half a kilometre. So the whole net is bent by one
## smooth field, `bend_m` at most either way: every road, junction and trail alike, so that nothing that met parts and nothing that did not
## meet crosses. Towns, dungeons, the river with its bridges, the basin and the bounds keep their places: the field is still there.
func _bend_roads() -> void:
	var fr: Dictionary = rules["far"]
	var most := float(fr["bend_m"])
	# A slow wave across each axis and each diagonal, of another length for each, its phase wandering by a noise and its height by another: noise alone lay
	# flat now and then for half a kilometre. A road along x is bent by the wave that runs along x, and so for z and what lies between.
	var phase: Array[LatticeNoise] = []
	for q in 4:
		phase.append(LatticeNoise.new(seed, RealmRng.STREAM_WG_ROADS, 11 + q, half, 700.0))
	var height := LatticeNoise.new(seed, RealmRng.STREAM_WG_ROADS, 13, half, 520.0)
	var wave: Array = fr["bend_wave_m"]
	var still: Array = []                    # [pos, how far round it nothing moves]
	for id: int in special:
		if id < n * n:
			still.append([_node_pos(id), 14.0])
	for fk in far_places.size():
		var node := int((far_places[fk] as Dictionary).get("node", -1))
		if node >= 0:
			still.append([_node_pos(node), float(fr["outline_by_tier"][mini(int((far_places[fk]["rec"] as Dictionary).get("tier", 0)), 4)]) * 0.75])
	for id2: int in adj:
		if id2 >= n * n:
			continue
		var p := _node_pos(id2)
		var cheb := maxf(absf(p.x), absf(p.y))
		var k := _sstep(20.0, 100.0, g_redge[id2]) * _sstep(20.0, 100.0, cheb - basin_half) * _sstep(60.0, 140.0, half - cheb)
		for s: Array in still:
			if k <= 0.0:
				break
			var dx := float(p.x) - float((s[0] as Vector2).x)
			var dz := float(p.y) - float((s[0] as Vector2).y)
			var d := sqrt(dx * dx + dz * dz) - float(s[1])
			if d < 80.0:
				k *= _sstep(0.0, 80.0, d)
		if k > 0.0:
			var tall := 0.7 + 0.3 * height.at(p.x, p.y)
			var bx := tall * _wave(float(p.y) / float(wave[0]) + 1.1 * phase[0].at(p.x, p.y))
			var bz := tall * _wave(float(p.x) / float(wave[1]) + 1.1 * phase[1].at(p.x, p.y))
			# The grid's other straight ways are its diagonals, and along one the two above may cancel: two more waves run along those.
			var du := tall * _wave((float(p.x) + float(p.y)) / float(wave[2]) + 1.1 * phase[2].at(p.x, p.y)) * 0.6
			var dv := tall * _wave((float(p.x) - float(p.y)) / float(wave[3]) + 1.1 * phase[3].at(p.x, p.y)) * 0.6
			bx = bx * 0.8 + du + dv
			bz = bz * 0.8 - du + dv
			_bent[id2] = Vector2(float(p.x) + bx * most * k, float(p.y) + bz * most * k)


func _emit_road(net: Dictionary, id: String, chain: PackedInt32Array, kind: String, rr: Dictionary) -> void:
	var total := n * n
	var m := chain.size()
	var pos: Array[Vector2] = []
	for c: int in chain:
		pos.append(_road_pos(c))
	# Relax the staircase of grid steps (ends fixed).
	for _pass in int(rr["relax_passes"]):
		var src := pos.duplicate()
		for i in range(1, m - 1):
			pos[i] = (src[i - 1] + src[i] * 2.0 + src[i + 1]) * 0.25
	if rules.has("far") and kind == String(rules["kinds"]["road"]["trunk"]):
		_bow_straights(pos, chain)
	var ctrl := PackedVector2Array()
	var every := int(rr["ctrl_every"])
	ctrl.append(pos[0])
	if chain[0] >= total and v_dir[chain[0] - total] != Vector2.ZERO:
		ctrl.append(pos[0] + v_dir[chain[0] - total] * (cell * 1.1))
	for i in range(1, m - 1):
		if i % every == 0 and i < m - 2 and i > 1:
			ctrl.append(pos[i])
	if chain[m - 1] >= total and v_dir[chain[m - 1] - total] != Vector2.ZERO:
		ctrl.append(pos[m - 1] + v_dir[chain[m - 1] - total] * (cell * 1.1))
	ctrl.append(pos[m - 1])
	var raw := P.catmull_rom(ctrl, int(rr["samples_per_span"])) if ctrl.size() > 2 else ctrl
	var pts := PackedVector2Array()
	for i in raw.size():
		var q := P.qv(raw[i])
		if i == 0:
			q = pos[0] if chain[0] >= total else P.qv(pos[0])
		elif i == raw.size() - 1:
			q = pos[m - 1] if chain[m - 1] >= total else P.qv(pos[m - 1])
		if pts.is_empty() or pts[pts.size() - 1] != q:
			pts.append(q)
	# planner_rev 2: a spline can overshoot a node it ends on and hook back; a road never turns more than a right
	# angle at one vertex, so such vertices go (ends kept).
	var k := 1
	while k < pts.size() - 1:
		var din := pts[k] - pts[k - 1]
		var dout := pts[k + 1] - pts[k]
		if float(din.x) * float(dout.x) + float(din.y) * float(dout.y) < 0.0:
			pts.remove_at(k)
			k = maxi(k - 1, 1)
		else:
			k += 1
	for end: int in [0, m - 1]:
		if _winds.has(chain[end]):
			pts = _winding(pts, end == 0, chain[end], chain[1 if end == 0 else m - 2])
	var hw := P.q16(float(rr["half_width"].get(kind, 2.5)))
	var bridge_ids: Array = []
	pts = _bridge_crossings(net, id, pts, hw, rr, bridge_ids)
	if (rules["hamlets"] as Dictionary).has("outlying"):      # a country of quarters
		pts = _round_corners(pts, net["bridges"], bridge_ids)
	(net["roads"] as Array).append({
		"id": id, "kind": kind, "half_width": hw, "points": pts, "length_m": P.q16(P.polyline_length(pts)),
		"from": String(special[chain[0]]["id"]), "to": String(special[chain[m - 1]]["id"]), "basin": false,
		"bridges": bridge_ids,
	})


const WIND_M := 118.0                  # so far out of a town's middle its great ways wind (a small town's gate is nearer: _wind_m),
const WIND_FROM_M := 14.0              # ... from so near it,
const WIND_BY_M := 11.0                # ... and so far aside: a house's front and half the street, so that nobody sees out of the gate from the square
const WINDS := {"pass": 0.35, "mill": 0.45, "crossroads": 0.6}      # these stay straighter
var _winds := {}                       # a town's node -> how much of that
var _wind_m := {}                      # ... and how far out

## A great way comes into its town in a slow bend, not along a ruler: it swings out to one side and back; near the river to the side away from it.
func _winding(pts: PackedVector2Array, from_start: bool, node: int, next: int) -> PackedVector2Array:
	var src := pts.duplicate()
	if not from_start:
		src.reverse()
	var by := float(_winds[node]) * WIND_BY_M * (1.0 if _f01(RealmRng.STREAM_WG_ROADS, node, 37, next % 4096) < 0.5 else -1.0)
	var far_m := float(_wind_m[node])
	var fine := PackedVector2Array([src[0]])      # in short pieces as far as it winds
	var at := 0.0
	for i in range(1, src.size()):
		var l := src[i - 1].distance_to(src[i])
		var parts := maxi(int(ceilf(l / 7.0)), 1) if at < far_m else 1
		for k in range(1, parts + 1):
			fine.append(src[i - 1].lerp(src[i], float(k) / float(parts)))
		at += l
	if at < far_m * 1.3:                      # too short a way to swing out and back so far: it does so nearer
		far_m = at / 1.3
		if far_m < 60.0:
			return pts
	var out := _swung(fine, by, far_m)
	# The gate may stand on the bend's far flank, itself aside: from the square to it the way is a ruler again. It swings back before the gate then.
	var gate_m := far_m * GATE_AT
	if absf(by) > BENT_M and _past_gate(out, far_m) < BENT_M + 0.5:      # (or the way's own bend takes the swing back: then to the other side)
		for other: Array in [[by, gate_m], [-by, far_m], [-by, gate_m], [by * 1.6, gate_m], [-by * 1.6, gate_m], [by * 1.6, far_m], [-by * 1.6, far_m]]:
			if _past_gate(out, far_m) >= BENT_M + 0.5:
				break
			var one := _swung(fine, other[0], other[1])
			if _past_gate(one, far_m) > _past_gate(out, far_m):
				out = one
	if not from_start:
		out.reverse()
	return out


## ... seen from the square to wherever the gate may stand: a small town's is nearer, a grown one's farther out.
## Measured on the way as it will be, its corners rounded: that takes more than a metre off a sharp bend.
func _past_gate(raw: PackedVector2Array, far_m: float) -> float:
	var way := _round_corners(raw, [], [])
	var worst := INF
	for k in 8:                               # every few metres: a way that swings to one side and the other is a ruler to the place between
		worst = minf(worst, _aside(way, far_m * lerpf(GATE_AT, GATE_OUT, float(k) / 7.0)))
	return worst


const GATE_OUT := 1.0
const GATE_AT := 0.72                  # where the gate stands in the length of a way that winds
const BENT_M := 4.5                    # so far off the straight line to it a way goes at the least,
const OFF_SQUARE_M := 26.0             # ... past its square: a hook on the square itself hides no gate

## How far a way goes aside of the straight line from its start to the place `far` along it, once off the square.
static func _aside(way: PackedVector2Array, far: float) -> float:
	var on := PackedVector2Array([way[0]])
	var at := 0.0
	for i in range(1, way.size()):
		at += way[i - 1].distance_to(way[i])
		on.append(way[i])
		if at >= far:
			break
	var d := _unit(float(on[-1].x) - float(on[0].x), float(on[-1].y) - float(on[0].y))
	var most := 0.0
	at = 0.0
	for i2 in range(1, on.size()):
		var p := on[i2]
		at += on[i2 - 1].distance_to(p)
		if at < OFF_SQUARE_M:
			continue
		most = maxf(most, absf((float(p.x) - float(on[0].x)) * float(d.y) - (float(p.y) - float(on[0].y)) * float(d.x)))
	return most


## A way in short pieces, swung `by` aside between WIND_FROM_M and `far_m` along it.
func _swung(fine: PackedVector2Array, by: float, far_m: float) -> PackedVector2Array:
	var side := _off_river(fine, far_m)
	if side != 0.0:
		by = absf(by) * side
	var out := PackedVector2Array([fine[0]])
	var at := 0.0
	for i2 in range(1, fine.size()):
		at += fine[i2 - 1].distance_to(fine[i2])
		var p := fine[i2]
		if at > WIND_FROM_M and at < far_m and i2 < fine.size() - 1:
			var u := (at - WIND_FROM_M) / (far_m - WIND_FROM_M)
			var up := 4.0 * u * (1.0 - u)
			var d := _unit(float(fine[i2 + 1].x) - float(fine[i2 - 1].x), float(fine[i2 + 1].y) - float(fine[i2 - 1].y))
			var o := clampi(int(roundf((float(p.y) + half) / cell)), 0, n - 1) * n + clampi(int(roundf((float(p.x) + half) / cell)), 0, n - 1)
			var k2 := by * up * up * (3.0 - 2.0 * up) * (_sstep(12.0, 45.0, g_redge[o]) if side == 0.0 else _sstep(6.0, 18.0, g_redge[o]))
			p = Vector2(float(p.x) - float(d.y) * k2, float(p.y) + float(d.x) * k2)
		out.append(P.qv(p) if i2 < fine.size() - 1 else p)
	return out


## Which side of a way lies away from the river, where that runs within 60 m of it: 1, -1, or 0 where there is none near or it lies ahead.
func _off_river(way: PackedVector2Array, far_m: float) -> float:
	var at := 0.0
	var near := 60.0
	var out := 0.0
	for i in range(1, way.size() - 1):
		at += way[i - 1].distance_to(way[i])
		if at < WIND_FROM_M or at > far_m:
			continue
		var d := _unit(float(way[i + 1].x) - float(way[i - 1].x), float(way[i + 1].y) - float(way[i - 1].y))
		var e: Array[float] = []
		for s: float in [1.0, -1.0]:
			var x := float(way[i].x) - float(d.y) * 24.0 * s
			var y := float(way[i].y) + float(d.x) * 24.0 * s
			e.append(g_redge[clampi(int(roundf((y + half) / cell)), 0, n - 1) * n + clampi(int(roundf((x + half) / cell)), 0, n - 1)])
		if minf(e[0], e[1]) < near and absf(e[0] - e[1]) > 8.0:
			near = minf(e[0], e[1])
			out = 1.0 if e[0] > e[1] else -1.0
	return out


const CORNER_COS := 0.94               # a way that turns more than this (20 degrees) at one point has a corner ...
const CORNER_M := 15.0                 # ... which carts have rounded, from so far before it

## No way turns on the spot: each sharp corner of it becomes a bend. Its ends and what a bridge carries stay as they are.
func _round_corners(pts: PackedVector2Array, bridges: Array, own: Array) -> PackedVector2Array:
	var out := pts
	for _pass in 2:
		var src := out
		out = PackedVector2Array([src[0]])
		for i in range(1, src.size() - 1):
			var a := src[i - 1] - src[i]
			var b := src[i + 1] - src[i]
			var la := sqrt(float(a.x) * float(a.x) + float(a.y) * float(a.y))
			var lb := sqrt(float(b.x) * float(b.x) + float(b.y) * float(b.y))
			var turn := -(float(a.x) * float(b.x) + float(a.y) * float(b.y)) / maxf(la * lb, 0.001)
			var ra := minf(la * (1.0 if i == 1 else 0.5), CORNER_M)
			var rb := minf(lb * (1.0 if i == src.size() - 2 else 0.5), CORNER_M)
			var land := 0                                    # by a bridge's head: 1 the bank lies before this point, -1 after it
			for br: Dictionary in bridges:                    # the straight over the water keeps its length
				if own.has(br["id"]):
					var d := src[i].distance_to(br["pos"]) - float(br["length_m"]) * 0.5
					if d < 1.0:
						ra = 0.0
						land = 1 if src[i - 1].distance_to(br["pos"]) > src[i + 1].distance_to(br["pos"]) else -1
			if land != 0 and turn < CORNER_COS and (la if land > 0 else lb) > 8.0:      # the bend is all on the bank: it comes in along the bridge's own line
				var arm := a if land > 0 else b
				var deck := b if land > 0 else a
				var lr := la if land > 0 else lb
				var ld := lb if land > 0 else la
				var bend := PackedVector2Array()
				for k3 in 5:
					var t3 := float(k3) / 4.0
					var w0 := (1.0 - t3) * (1.0 - t3) * 0.9
					var w1 := 2.0 * t3 * (1.0 - t3) * minf(lr * 0.45, 9.0) / ld
					bend.append(P.qv(Vector2(float(src[i].x) + float(arm.x) * w0 - float(deck.x) * w1, float(src[i].y) + float(arm.y) * w0 - float(deck.y) * w1)))
				if land < 0:
					bend.reverse()
				for q3: Vector2 in bend:
					if out[out.size() - 1] != q3 and q3 != src[src.size() - 1]:
						out.append(q3)
				continue
			if turn >= CORNER_COS or minf(ra, rb) < 2.0:
				out.append(src[i])
				continue
			for k in 5:
				var t := float(k) / 4.0
				var wa := (1.0 - t) * (1.0 - t) * ra / la
				var wb := t * t * rb / lb
				var q := P.qv(Vector2(float(src[i].x) + float(a.x) * wa + float(b.x) * wb, float(src[i].y) + float(a.y) * wa + float(b.y) * wb))
				if out[out.size() - 1] != q and q != src[src.size() - 1]:
					out.append(q)
		out.append(src[src.size() - 1])
	return out


## Finds where a road polyline crosses the river's centre line, straightens the road square across the water
## there and records a bridge. Returns the reshaped polyline.
func _bridge_crossings(net: Dictionary, road_id: String, pts_in: PackedVector2Array, hw: float, rr: Dictionary, bridge_ids: Array) -> PackedVector2Array:
	var pts := pts_in
	var guard := 0
	var from_i := 1
	while guard < 6:
		guard += 1
		var hit := -1
		var hit_p := Vector2.ZERO
		var hit_seg := 0
		for i in range(from_i, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			var lo := minf(a.y, b.y)
			var hi := maxf(a.y, b.y)
			var s := int(_river_at_z(lo)[3])
			while s < r_pts.size() - 1 and float(r_pts[s].y) <= hi:
				var c := r_pts[s]
				var d := r_pts[s + 1]
				var rx := float(b.x) - float(a.x)
				var rz := float(b.y) - float(a.y)
				var sx := float(d.x) - float(c.x)
				var sz := float(d.y) - float(c.y)
				var den := rx * sz - rz * sx
				if absf(den) > 1.0e-9:
					var t := ((float(c.x) - float(a.x)) * sz - (float(c.y) - float(a.y)) * sx) / den
					var u := ((float(c.x) - float(a.x)) * rz - (float(c.y) - float(a.y)) * rx) / den
					if t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0:
						hit = i
						hit_seg = s
						hit_p = Vector2(float(c.x) + sx * u, float(c.y) + sz * u)
						break
				s += 1
			if hit >= 0:
				break
		if hit < 0:
			break
		var c0 := r_pts[hit_seg]
		var c1 := r_pts[hit_seg + 1]
		var tangent := _unit(float(c1.x) - float(c0.x), float(c1.y) - float(c0.y))
		var normal := Vector2(tangent.y, -tangent.x)
		var travel := pts[hit] - pts[hit - 1]
		if travel.x * normal.x + travel.y * normal.y < 0.0:
			normal = -normal
		var info := _river_at_z(float(hit_p.y), hit_seg)
		var span_half := float(info[1]) + float(rr["bridge_abutment_m"])
		var reach := span_half + float(rr["bridge_approach_m"])
		var centre := P.qv(hit_p)
		# Drop the road's points within reach of the crossing and lay the straight bridge line in their place.
		var lo_i := hit - 1
		while lo_i > 0 and pts[lo_i].distance_to(hit_p) < reach + 4.0:
			lo_i -= 1
		var hi_i := hit
		while hi_i < pts.size() - 1 and pts[hi_i].distance_to(hit_p) < reach + 4.0:
			hi_i += 1
		var out := PackedVector2Array()
		for i in range(0, lo_i + 1):
			out.append(pts[i])
		# planner_rev 2: when a road's end node lies within reach of the crossing, the straight line stops short of
		# it instead of running past the node and hooking back.
		var e_lo := (float(pts[0].x) - float(centre.x)) * normal.x + (float(pts[0].y) - float(centre.y)) * normal.y
		var e_hi := (float(pts[pts.size() - 1].x) - float(centre.x)) * normal.x + (float(pts[pts.size() - 1].y) - float(centre.y)) * normal.y
		var line := []
		for off: float in [-reach, -span_half, 0.0, span_half, reach]:
			if absf(off) > span_half and ((off < 0.0 and lo_i == 0 and off <= e_lo + 2.0) or (off > 0.0 and hi_i == pts.size() - 1 and off >= e_hi - 2.0)):
				continue
			line.append(off)
		for off: float in line:
			var q := P.qv(Vector2(float(centre.x) + normal.x * off, float(centre.y) + normal.y * off))
			if out[out.size() - 1] != q:
				out.append(q)
		from_i = out.size()
		for i in range(hi_i, pts.size()):
			if out[out.size() - 1] != pts[i]:
				out.append(pts[i])
		pts = out
		var bid := "bridge_%d" % ((net["bridges"] as Array).size())
		(net["bridges"] as Array).append({
			"id": bid, "road": road_id, "pos": centre, "dir": P.qdir(normal), "length_m": P.q16(2.0 * span_half),
			"half_width": P.q16(hw + 0.5), "water_y": P.q16(float(info[2])),
			"deck_y": P.q16(float(info[2]) + float(rr["bridge_clearance_m"])), "basin": false,
		})
		bridge_ids.append(bid)
	return pts


# ===================================================================== Assembly

func _assemble(inputs: Dictionary, biome_field: Dictionary, hamlets: Array, net: Dictionary, sites: Array) -> Dictionary:
	var elev := PackedFloat32Array()
	elev.resize(n * n)
	var lo := 1.0e30
	var hi := -1.0e30
	for i in n * n:
		var h := P.q16(g_elev[i])
		elev[i] = h
		lo = minf(lo, h)
		hi = maxf(hi, h)
	var used_ids: Array = []
	for h: Variant in hamlets:
		used_ids.append(int((h as Dictionary)["settlement_id"]))
	var data_digest := P._sha256_hex(P.canonical_text([inputs["biomes"], inputs.get("pois", []), rules, basin]).to_utf8_buffer())
	stats["hamlets"] = hamlets.size()
	stats["roads"] = (net["roads"] as Array).size()
	stats["bridges"] = (net["bridges"] as Array).size()
	stats["sites"] = sites.size()
	stats["biomes"] = (biome_field["ids"] as Array).size()
	var plan := {
		"format": P.FORMAT,
		"version": P.VERSION,
		"planner_rev": P.PLANNER_REV,
		"seed": seed,
		"inputs": {
			"knobs": knobs.duplicate(true),
			"focus_settlement_id": focus_id,
			"settlement_ids": used_ids,
			"data_digest": data_digest,
		},
		"bounds": {"size_m": size_m, "half_m": half},
		"basin": {
			"id": String(basin["id"]), "half_m": basin_half, "skirt_m": float(basin["skirt_m"]),
			"biome": String(basin["biome"]), "exits": net["exits"],
		},
		"elevation": {"cell_m": cell, "n": n, "origin": -half, "min_y": lo, "max_y": hi, "data": elev},
		"biomes": biome_field,
		"river": {
			"id": String(basin["river"]["id"]), "points": r_pts, "half_width": r_hw, "surface_y": r_sy,
			"basin_range": [r_basin_first, r_basin_last], "depth_m": P.q16(float(rules["river"]["depth_m"])),
		},
		"hamlets": hamlets,
		"nodes": net["nodes"],
		"roads": net["roads"],
		"bridges": net["bridges"],
		"sites": sites,
		"stats": stats,
	}
	if rules.has("far"):
		plan["wide"] = {"rev": 1, "places": (rules["far"]["places"] as Dictionary).duplicate(true), "pois": (rules["far"]["pois"] as Dictionary).duplicate(true),
			"dens": (rules["far"]["dens"] as Dictionary).duplicate(true), "clearing": (rules["far"]["clearing"] as Dictionary).duplicate(true),
			"beyond": _beyond(used_ids)}
	plan["digest"] = P.compute_digest(plan)
	return plan
